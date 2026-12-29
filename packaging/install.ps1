<#
.SYNOPSIS
  Install denis as a Windows Service, from a `denis.exe` you already built or downloaded.

.DESCRIPTION
  UNVERIFIED on a real Windows machine (see WINDOWS.md — this whole script is written against
  documented PowerShell/Windows behaviour, the same honesty bar as every other Windows-only piece
  of this project before it was run for real, not run for real itself yet).

  Unlike packaging/install.sh, this script does **not** download a release: DENIS does not yet
  build or sign a Windows binary in CI (see WINDOWS.md's "genuinely missing" list) — the Npcap SDK
  needed even just to link `denis.exe` is not available in CI yet. Point -ExePath at a `denis.exe`
  you built yourself (`cargo build --release`, see WINDOWS.md's "Verified on a real Windows
  machine" section for exactly how) or downloaded and checked by hand. Once a signed Windows
  release exists, this script should gain the same Ed25519/SHA-256 verification install.sh already
  has for Linux — that is a deliberate gap here, not an oversight.

  What it does:
    1. Copies denis.exe to -InstallDir (default: Program Files\DENIS), after stopping and removing an
       installed service, and lets only Administrators and SYSTEM change that folder: the service runs
       what is in it.
    2. Creates -DataDir (default: ProgramData\DENIS) and restricts it to Administrators and
       SYSTEM only; a folder that is there already and belongs to another account is refused — the Windows equivalent of the systemd unit's
       StateDirectoryMode=0700 (SECURITY_ARCHITECTURE_REVIEW.md M10).
    3. Registers the service (`denis.exe service install`) and starts it. Over an installed service it keeps
       the options that service runs with (service-args.json in -InstallDir), and stops before it changes
       anything when it cannot keep them.
    4. Optionally opens the listen port in Windows Firewall (-OpenFirewall), for a non-loopback
       -Listen address only — never done silently.

.PARAMETER ExePath
  The denis.exe to install. Required unless -Uninstall.

.PARAMETER InstallDir
  Where the program is copied. Default: "$env:ProgramFiles\DENIS". With -Uninstall: where it was
  installed, when that was another folder.

.PARAMETER DataDir
  Where the database and TLS certificate live. Default: "$env:ProgramData\DENIS".

.PARAMETER Listen
  The web console's listen address, passed straight to `denis run --listen`. Default:
  "127.0.0.1:8443" (loopback only — use an SSH/RDP tunnel, or pass a routable address and
  -OpenFirewall to reach it from the network); over an installed service, the address it has now.

.PARAMETER OpenFirewall
  Add a Windows Firewall rule for -Listen's port. Refused (with a warning) if -Listen is a
  loopback address, since there would be nothing useful to open.

.PARAMETER Uninstall
  Stop and remove the service, the program's files and its firewall rules; other files in -InstallDir stay. -Purge also deletes -DataDir; without it, the database and
  certificate are left in place (the same "keep the data unless told otherwise" default
  install.sh uses).

.EXAMPLE
  .\install.ps1 -ExePath .\target\release\denis.exe -Listen 0.0.0.0:8443 -OpenFirewall

.EXAMPLE
  .\install.ps1 -Uninstall -Purge
#>
[CmdletBinding(DefaultParameterSetName = 'Install')]
param(
    [Parameter(ParameterSetName = 'Install', Mandatory = $true)]
    [string]$ExePath,

    [Parameter(ParameterSetName = 'Install')]
    [Parameter(ParameterSetName = 'Uninstall')]
    [string]$InstallDir = "$env:ProgramFiles\DENIS",

    [Parameter(ParameterSetName = 'Install')]
    [Parameter(ParameterSetName = 'Uninstall')]
    [string]$DataDir = "$env:ProgramData\DENIS",

    [Parameter(ParameterSetName = 'Install')]
    [string]$Listen = "127.0.0.1:8443",

    [Parameter(ParameterSetName = 'Install')]
    [switch]$OpenFirewall,

    [Parameter(ParameterSetName = 'Uninstall', Mandatory = $true)]
    [switch]$Uninstall,

    [Parameter(ParameterSetName = 'Uninstall')]
    [switch]$Purge
)

$ErrorActionPreference = 'Stop'

function Assert-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $p = New-Object Security.Principal.WindowsPrincipal($id)
    if (-not $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw "Run this from an elevated (Administrator) PowerShell prompt."
    }
}

# $ErrorActionPreference does not look at the exit code of a program
function Assert-Exit([string]$What) {
    if ($LASTEXITCODE -ne 0) { throw "$What failed (exit code $LASTEXITCODE). Nothing after this step was done." }
}

# Stop the service, wait for it (Windows does not let the file of a running program be replaced or
# deleted) and take its registration away. Does nothing when there is no service.
function Remove-DenisService {
    $svc = Get-Service -Name denis -ErrorAction SilentlyContinue
    if (-not $svc) { return }
    if ($svc.Status -ne 'Stopped') {
        Stop-Service -Name denis -Force
        $svc.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(60))
    }
    sc.exe delete denis | Out-Null
    Assert-Exit 'Removing the service'
    $svc.Dispose()
    for ($i = 0; $i -lt 15 -and (Get-Service -Name denis -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Seconds 1 }
    if (Get-Service -Name denis -ErrorAction SilentlyContinue) {
        throw "Windows still holds the old service. Close the Services console and run this again."
    }
}

# Stops, before anything is changed, on a folder that is there already and is not an administrator's: every user may
# make a folder in ProgramData, and whoever owns it could read or change what DENIS puts there. A link is refused too:
# the permissions would be set where it points.
function Assert-OwnFolder([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return }
    $item = Get-Item -LiteralPath $Path -Force
    if (-not $item.PSIsContainer) { throw "$Path is a file, not a folder. Nothing was changed." }
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw "$Path is a link to another folder. Name the folder itself, or remove the link. Nothing was changed."
    }
    $owner = (Get-Acl -LiteralPath $Path).GetOwner([Security.Principal.SecurityIdentifier]).Value
    $me = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    # Administrators, SYSTEM, TrustedInstaller, and the administrator who runs this
    $trusted = @('S-1-5-32-544', 'S-1-5-18', 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464', $me)
    if ($trusted -notcontains $owner) {
        throw "$Path is there already and belongs to another account ($owner), who could read or change what DENIS keeps in it. Look at what is in it, remove or rename it, and run this again. Nothing was changed."
    }
}

# Administrators own the folder, and only they and SYSTEM may change or read what is in it; -Read also lets everyone else
# look into the folder itself, not into the files in it. The whole list is replaced, so that no entry somebody made for
# himself stays.
function Protect-Folder([string]$Path, [switch]$Read) {
    $acl = New-Object Security.AccessControl.DirectorySecurity
    $acl.SetAccessRuleProtection($true, $false)
    $acl.SetOwner((New-Object Security.Principal.SecurityIdentifier 'S-1-5-32-544'))
    $grants = @(@('S-1-5-32-544', 'FullControl'), @('S-1-5-18', 'FullControl'))
    foreach ($g in $grants) {
        $sid = New-Object Security.Principal.SecurityIdentifier $g[0]
        $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($sid, $g[1], 'ContainerInherit, ObjectInherit', 'None', 'Allow')))
    }
    if ($Read) {
        $users = New-Object Security.Principal.SecurityIdentifier 'S-1-5-32-545'
        $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($users, 'ReadAndExecute', 'None', 'None', 'Allow')))
    }
    Set-Acl -LiteralPath $Path -AclObject $acl
}

# Everyone may run the program. The service's log and its options, which are beside it, are for administrators only.
function Grant-Run([string]$Path) {
    $acl = Get-Acl -LiteralPath $Path
    $users = New-Object Security.Principal.SecurityIdentifier 'S-1-5-32-545'
    $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($users, 'ReadAndExecute', 'None', 'None', 'Allow')))
    Set-Acl -LiteralPath $Path -AclObject $acl
}

# What DENIS puts into the program folder; nothing else in it is removed.
$ProgramFiles = @('denis.exe', 'service-args.json', 'service.log', 'service.log.1', 'service-error.log')

# What the installed service runs with (service-args.json, written by `denis service install`): its listen address, unless
# this run names one, and every other option but --db, which must be the database of this run. Changes nothing.
function Get-KeptArgs([string]$ArgsFile, [string]$Db, [string]$Listen, [bool]$ListenGiven, [bool]$Installed) {
    $kept = @()
    if (-not (Test-Path $ArgsFile)) {
        if ($Installed) {
            throw "A denis service is installed, but $ArgsFile, which holds its options, is not there. Name its folder with -InstallDir, or remove the service first (-Uninstall). Nothing was changed."
        }
        return @{ Listen = $Listen; Options = $kept }
    }
    [string[]]$old = Get-Content -Raw -Encoding UTF8 -Path $ArgsFile | ConvertFrom-Json
    for ($i = 0; $i -lt $old.Count; $i++) {
        $a = $old[$i]
        if ($a -cmatch '^(--db|--listen|-l)$') { $name = $a; $i++; $value = $old[$i] }
        elseif ($a -cmatch '^(--db|--listen)=(.*)$') { $name = $Matches[1]; $value = $Matches[2] }
        else { $kept += $a; continue }
        if ($name -ceq '--db') {
            if ($value -ne $Db) {
                throw "The installed service uses the database $value, and this run would use $Db. Name its folder with -DataDir, or remove the service first (-Uninstall). Nothing was changed."
            }
        } elseif (-not $ListenGiven) { $Listen = $value }
    }
    # Windows PowerShell does not hand these over to a program unchanged
    if (@($kept | Where-Object { $_ -match '"|^$|\s.*\\$' }).Count -gt 0) {
        throw "An option of the installed service in $ArgsFile is empty, has a quotation mark, or has a space and ends with a backslash: this script cannot carry it over. Nothing was changed."
    }
    return @{ Listen = $Listen; Options = $kept }
}

Assert-Admin

if ($Uninstall) {
    $exe = Join-Path $InstallDir 'denis.exe'
    Write-Host "==> Stopping and removing the service"
    Remove-DenisService
    Get-NetFirewallRule -DisplayName 'DENIS (*/tcp)' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    if (Test-Path $exe) {
        foreach ($f in $ProgramFiles) {
            $p = Join-Path $InstallDir $f
            if (Test-Path -LiteralPath $p) { Remove-Item -Force -LiteralPath $p }
        }
        if (Get-ChildItem -Force -LiteralPath $InstallDir | Select-Object -First 1) {
            Write-Host "    $InstallDir stays: there is something in it that DENIS did not put there."
        } else {
            Remove-Item -Force -LiteralPath $InstallDir
        }
    } else {
        Write-Warning "denis.exe is not in ${InstallDir}: no program was removed. If it was installed elsewhere, name the folder with -InstallDir."
    }
    if ($Purge) {
        if (Test-Path $DataDir) { Remove-Item -Recurse -Force $DataDir }
        Write-Host "==> Everything removed, including the data in $DataDir."
    } else {
        Write-Host "==> Removed. Your data is still in $DataDir (pass -Purge to delete it too)."
    }
    return
}

if (-not (Test-Path $ExePath)) {
    throw "$ExePath does not exist. Build it first (see WINDOWS.md) or point -ExePath at a denis.exe you already have."
}

Assert-OwnFolder $InstallDir
Assert-OwnFolder $DataDir
# its permissions are changed for everybody, so the program folder is DENIS's own
if ((Test-Path -LiteralPath $InstallDir) -and -not (Test-Path -LiteralPath (Join-Path $InstallDir 'denis.exe')) -and
    (Get-ChildItem -Force -LiteralPath $InstallDir | Select-Object -First 1)) {
    throw "$InstallDir is not empty and has no denis.exe in it. Name a folder of its own with -InstallDir. Nothing was changed."
}

$db = Join-Path $DataDir 'denis.db'
$installed = [bool](Get-Service -Name denis -ErrorAction SilentlyContinue)
$before = Get-KeptArgs (Join-Path $InstallDir 'service-args.json') $db $Listen $PSBoundParameters.ContainsKey('Listen') $installed
$Listen = $before.Listen
[string[]]$options = $before.Options

Write-Host "==> Installing to $InstallDir"
Remove-DenisService
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
Protect-Folder $InstallDir -Read
Copy-Item -Force $ExePath (Join-Path $InstallDir 'denis.exe')
$exe = Join-Path $InstallDir 'denis.exe'
Grant-Run $exe

Write-Host "==> Preparing $DataDir (restricted to Administrators and SYSTEM)"
New-Item -ItemType Directory -Force -Path $DataDir | Out-Null
# The Windows equivalent of StateDirectoryMode=0700 / UMask=0077 on the systemd units: the folder
# holds the database and secrets.key, the key that seals the stored credentials and authenticator secrets.
Protect-Folder $DataDir

# an upgrade over an existing installation: its database keeps its administrator, so no one-time password is made
$dbExisted = Test-Path $db
Write-Host "==> Registering the service (listening on $Listen)"
if ($options.Count -gt 0) {
    # the names only: a value may be private
    Write-Host "    keeping its options: $(($options | Where-Object { $_ -like '-*' } | ForEach-Object { ($_ -split '=')[0] }) -join ' ')"
}
& $exe service install -- --db $db --listen $Listen @options
Assert-Exit 'Registering the service'
& $exe service start
Assert-Exit 'Starting the service'

if ($OpenFirewall) {
    $portPart = ($Listen -split ':')[-1]
    $addrPart = $Listen.Substring(0, $Listen.Length - $portPart.Length - 1)
    if ($addrPart -in @('127.0.0.1', 'localhost', '::1')) {
        Write-Warning "-Listen is loopback-only ($Listen): no firewall rule opened, since nothing outside this machine could reach it anyway."
    } else {
        Write-Host "==> Opening TCP $portPart in Windows Firewall"
        Get-NetFirewallRule -DisplayName "DENIS ($portPart/tcp)" -ErrorAction SilentlyContinue | Remove-NetFirewallRule
        New-NetFirewallRule -DisplayName "DENIS ($portPart/tcp)" -Direction Inbound -Protocol TCP -LocalPort $portPart -Action Allow | Out-Null
    }
}

# From 4.7.0 the one-time administrator password of a fresh database goes to a file in the data folder (which
# inherits the folder's Administrators-and-SYSTEM-only permissions), never to service.log. The file is removed
# when the password is changed at the first sign-in. It can come a few seconds after the service starts.
$pwFile = Join-Path $DataDir 'first-admin-password'
# an upgrade (the database was there before this run) makes no file: no wait. A file that exists but is still empty
# (created, not yet written) is waited for like a missing one, and never read as a line that is not there.
$pw = ''
if (-not $dbExisted) {
    for ($i = 0; $i -lt 15; $i++) {
        if (Test-Path $pwFile) {
            $first = Get-Content -Path $pwFile -TotalCount 1 -ErrorAction SilentlyContinue
            if ($first) { $pw = "$first".Trim() }
            if ($pw) { break }
        }
        Start-Sleep -Seconds 1
    }
}
Write-Host ""
if ($pw) {
    Write-Host "==> Installed. Sign in as   admin   with this one-time password (you must change it at first sign-in):"
    Write-Host "    $pw"
    Write-Host "    (kept in $pwFile, readable by Administrators and SYSTEM only, until you change it)"
} elseif ($dbExisted) {
    Write-Host "==> Upgraded. The database was already there, so it keeps its administrator and no one-time password is made."
    Write-Host "    A new one-time password for admin, if you need one:  & '$exe' user reset admin --db '$db'"
} else {
    Write-Host "==> Installed. No one-time password file appeared in $pwFile within 15 seconds: the database"
    Write-Host "    already has its administrator, or the service did not start (see $(Join-Path $InstallDir 'service.log'))."
    Write-Host "    A new one-time password for admin:  & '$exe' user reset admin --db '$db'"
}
Write-Host "==> Open https://$($Listen -replace '^0\.0\.0\.0','localhost') to sign in."
