# Aplicación: Microsoft Hyper-V

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/hyperv.md).*

Estado: **Experimental.** Todo lo que sigue se construyó a partir de la referencia de PowerShell de Hyper-V y del formato de transporte de WS-Management, y se comprobó contra un servidor WinRM simulado en las propias pruebas de DENIS, que interpreta los scripts que DENIS envía. Nunca se ha ejecutado contra un host Hyper-V real. Nada de lo que hay aquí figura como validado en hardware.

Uso de laboratorio: el aislamiento de VM (el bloqueo que existía antes de la 4.1) solo se permite mientras un administrador tenga activado *Permitir conectores experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*. Las acciones nuevas de la 4.1 (bloqueo de flujo, VLAN de cuarentena, desconexión) necesitan además *Permitir acciones experimentales (uso de laboratorio)*. Liberar una acción y retirar lo que DENIS creó siempre funciona.

Además de los rechazos propios del conector, toda acción a través de él se rechaza para una dirección de bucle local, sin especificar, de difusión o multicast, para el propio DENIS y para la puerta de enlace, para las direcciones de la lista protegida de este conector, para una VM que tenga una de esas direcciones, para la dirección propia del host Hyper-V, para una VM de la lista **No poner nunca en cuarentena estos nombres de VM** (por nombre o por identificador) y para una dirección en una alerta `arp_conflict` abierta (salvo que el administrador marque una casilla para aceptarlo), antes de que se envíe nada. Liberar nunca se rechaza por estos motivos.

## Qué puede hacer DENIS en un host Hyper-V

La ruta antigua nombra una VM por su **nombre**. Las acciones nuevas nombran un dispositivo por su **dirección** (se encuentra la VM que la posee) o, para las acciones sobre un adaptador de red virtual, por el **identificador** de la VM y el nombre del adaptador como `<VM id>/<adapter name>`. Toda escritura de la vía nueva se dirige a la VM por su identificador (`Get-VM -Id`), nunca por su nombre.

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Bloquear dispositivo** (aislar la VM) | Dos ACL de puerto con `Add-VMNetworkAdapterAcl`: denegar todo IPv4 (`0.0.0.0/0`) y denegar todo IPv6 (`::/0`), en ambos sentidos. Se retiran de nuevo con `Remove-VMNetworkAdapterAcl` usando exactamente esos parámetros. | No cambia ni reordena ninguna otra ACL: las ACL que tenía antes la VM no se tocan y son lo que queda cuando la acción termina. |
| **Cuarentena** (VLAN de acceso) | Se pone un adaptador de red virtual en la **VLAN de cuarentena que usted construyó**: `Set-VMNetworkAdapterVlan -Access -VlanId <n>`. Se registra el modo anterior del adaptador (sin etiquetar o de acceso, y su identificador de VLAN) y se restablece exactamente. | Nunca crea una VLAN, un ámbito DHCP, una puerta de enlace ni una ACL, y **nunca escribe una ACL de permiso**. Lo que puede alcanzar la VLAN lo decide su propia red. Un dispositivo con dirección estática pierde la conexión hasta que se restaura la VLAN. |
| **Bloquear flujo** (ACL de denegación) | Una ACL extendida por sentido con `Add-VMNetworkAdapterExtendedAcl`, acción `Deny`, en la VM que posee un extremo del flujo: una dirección local y otra remota, protocolo y puerto, un peso de la banda reservada de DENIS, sin estado. Releída. | Solo con el interruptor por instancia *Permitir que DENIS cree reglas de denegación en este host de Hyper-V*. Solo denegación: ningún camino del código construye una ACL de permiso. Nunca `any`, nunca una red, nunca un nombre. Una ACL no tiene nombre ni comentario, así que el marcador de propietario es el peso y los campos exactos (vea más abajo). |
| **Desactivar puerto** (desconectar) | `Disconnect-VMNetworkAdapter` para un adaptador de red virtual. Se registra el nombre del switch anterior; `Connect-VMNetworkAdapter -SwitchName` lo vuelve a conectar. | Solo un adaptador de red virtual de una VM: nunca una interfaz de red del host y nunca un adaptador del sistema operativo de administración. No toca los ajustes de VLAN ni de ACL del adaptador. |
| Finalizar sesiones | No disponible: Hyper-V no tiene ninguna llamada que DENIS pueda usar para terminar las sesiones de una VM. | |

## El peso de la ACL de flujo es su marcador de propietario

Una ACL extendida no tiene nombre ni comentario, así que DENIS no puede escribir en ella su marcador de propietario. Por eso DENIS **reserva los pesos 60000 a 64999**: la ACL que crea para la fila `n` del libro tiene el peso `60000 + (n mod 5000)`. Identifica la ACL por sus **campos exactos** (sentido, acción, dirección local y remota, protocolo, puerto local y remoto, peso), la vuelve a leer y la retira solo por esos campos exactos. Una ACL de usted nunca se toca.

* Se rechaza una VM que ya tenga una ACL con un peso de 60000 a 64999 que ninguna acción activa de DENIS explique (*«Those weights are reserved for DENIS»*). Dé a sus propias ACL otro peso.
* También se rechaza una VM que tenga una ACL propia con un peso de 65000 o más: Hyper-V puede evaluarla antes que la ACL de denegación de DENIS **[verify]**. Mantenga sus propias ACL por debajo de 60000.
* Una ACL de denegación de la banda que ninguna acción activa explique es un **huérfano** cuando los registros propios de DENIS, incluidos los terminados, muestran que un bloqueo de flujo la creó en esa VM entre esos dos extremos (4.10.1): el trabajo de conciliación la enumera, y un administrador puede retirarla, por sus campos exactos. Una ACL de la banda que ningún registro explique (tras un registro perdido, o una a la que un administrador dio ese peso) no se enumera ni se retira: retírela en Hyper-V.
* Un dispositivo que guarde la ACL nueva con un peso distinto del que envió DENIS se detecta en la relectura: la acción falla y DENIS retira la ACL por los campos que mostró el dispositivo.
* **Deje que solo una instalación de DENIS gestione un host Hyper-V.** El rango y los números son los mismos en todas las instalaciones, así que un segundo DENIS rechaza una VM que tiene ACL del primero.

## Cómo se encuentra una VM

La vía de acciones nombra un dispositivo por su dirección IP (y por la dirección de hardware cuando la petición la trae). DENIS lee `Get-VM | Get-VMNetworkAdapter` y actúa solo cuando **exactamente una** VM posee la dirección:

* ninguna VM la tiene: rechazado. Las direcciones proceden de los servicios de integración de una VM en ejecución, así que una VM apagada, o sin servicios de integración, no tiene ninguna **[verify]**; la dirección de hardware siempre se conoce;
* más de una VM la tiene: rechazado, DENIS no actúa sobre ninguna;
* la dirección y la dirección de hardware pertenecen a VM distintas: rechazado;
* más de 2000 adaptadores de red: rechazado (demasiados para buscar por dirección).

Nunca se actúa sobre una VM que tenga una dirección del propio DENIS, de la puerta de enlace, de un servidor DNS o de directorio o de una red protegida, o la dirección propia del host Hyper-V, sea cual sea la de sus direcciones que se nombró.

**Identidad.** Toda escritura nombra la VM por su identificador. Antes de una liberación, DENIS comprueba que la VM que hay tras el identificador todavía tiene las direcciones de hardware que tenía cuando se planificó la acción: si el identificador pertenece ahora a otra máquina, DENIS no la toca, y la liberación sigue abierta y visible. Una VM que ya no existe no tiene nada que restaurar, y la liberación lo dice. Un cambio de nombre no importa.

**Migración en caliente y clústeres.** Un conector llega a un host. Una VM que se haya movido a otro host, o a un nodo del clúster, no se encuentra por identificador en este host: la acción se rechaza, y la liberación de una acción cuya VM ya no está en este host no tiene nada que restaurar y se cierra. Para un clúster de conmutación por error, añada un conector por host y ponga en la lista protegida las VM que se mueven, o acepte los rechazos.

## Configuración

1. **WinRM.** Active WinRM en el host Hyper-V, sobre **HTTPS** (puerto 5986). **DENIS solo habla autenticación Basic de WinRM**, no NTLM ni Kerberos: actívela en el host (`Set-Item WSMan:\localhost\Service\Auth\Basic $true`). HTTP (5985) funciona solo si el host ha activado aparte `AllowUnencrypted`, lo que enviaría la contraseña en claro en cada acción: no lo haga. Kerberos y NTLM son la respuesta correcta a largo plazo y son una limitación conocida de este conector.
2. **Una cuenta de Windows para DENIS** que pueda gestionar los adaptadores de red de las VM: un miembro de Administradores de Hyper-V, o una cuenta delegada más restringida que pueda leer las VM y sus adaptadores de red y escribir sus ACL de puerto, ACL extendidas, ajustes de VLAN y conexiones (`Get-VM`, `Get-VMNetworkAdapter*`, `Add/Remove-VMNetworkAdapterAcl`, `Add/Remove-VMNetworkAdapterExtendedAcl`, `Set-VMNetworkAdapterVlan`, `Disconnect/Connect-VMNetworkAdapter`). Con autenticación Basic tiene que ser una cuenta **local** del host, o una cuenta de dominio que el host acepte para Basic **[verify]**.
3. **Ajustes del conector** en *Red → Equipos* → **Microsoft Hyper-V** → **Añadir…**: el **host WinRM**, el **puerto**, el **usuario** (por ejemplo `Administrator`), la **contraseña**, si **usar HTTPS**, si **verificar el certificado TLS** (lo habitual es un certificado autofirmado del agente de escucha de WinRM: péguelo como PEM en *Certificado fijado* y deje marcada la comprobación) y *No poner nunca en cuarentena estos nombres de VM*: nombres tal como los muestra Hyper-V, o identificadores de VM. **Ponga en esta lista la VM en la que se ejecuta el propio DENIS y cualquier VM de router o cortafuegos.**
4. **VLAN de cuarentena (opcional).** Construya usted mismo la VLAN, con su ámbito DHCP, puerta de enlace y ACL: permita lo que necesita una VM en cuarentena (DHCP, DNS, NTP, un servidor de remediación) y deniegue el resto. DENIS nunca crea nada de ello. Escriba su identificador (de 1 a 4094) en *Identificador de VLAN de cuarentena*. Déjelo vacío para desactivar la cuarentena. El switch virtual tiene que transportar esa VLAN en su puerto externo.
5. **Bloqueos de flujo:** marque *Permitir que DENIS cree reglas de denegación en este host de Hyper-V* solo si acepta que DENIS escriba ACL en sus VM. Está desactivado de forma predeterminada, y DENIS no creará ninguna ACL mientras esté desactivado; una ACL creada antes se retira igualmente al liberar su acción. Cambiarlo necesita su contraseña. Una ACL de denegación equivocada puede cortar tráfico.

## Rechazos que protegen la VM y el host

* La cuarentena y la desconexión rechazan un adaptador que **no está conectado** a un switch (no hay nada que hacer), y una cuarentena rechaza un adaptador que es un **troncal** o usa una **VLAN privada** (pertenece a una VM que transporta varias redes), y uno que ya esté en la VLAN de cuarentena.
* Una liberación nunca mueve una VLAN o un switch que otra persona cambió: si el adaptador no está en el estado en que DENIS lo dejó (una tercera VLAN, otro switch), el cambio de DENIS ya no está. DENIS deja el adaptador como está, lo dice y cierra la acción. Si alguien ya lo ha devuelto a su estado, la liberación solo cierra el registro. Un adaptador que todavía tiene la VLAN de DENIS pero ahora está en otro switch virtual también se deja como está, y la liberación se rechaza y lo dice (4.10.1): la VLAN anterior pertenece al switch anterior. Un switch que solo se renombró se reconoce por su id, y la VLAN se devuelve; para una cuarentena puesta antes de la 4.10.1, o cuando el host no informa el id, solo se compara el nombre.
* Solo una acción de DENIS retiene un adaptador de red virtual cada vez.

## Qué está verificado

Solo contra el servidor WinRM simulado de `src/nac_hyperv/connector/tests.rs` (los sobres SOAP son reales, el PowerShell se interpreta): encontrar la VM (una dirección, una dirección de hardware, ambigüedad, una discrepancia, una lista que no se puede leer), el aislamiento antiguo con los mismos cmdlets que antes, el aislamiento dirigido por identificador, la VLAN y la desconexión con restauración exacta (sin etiquetar, de acceso), la ACL extendida (crear, identificar por campos exactos, retirar, ambos sentidos, dos VM), la banda de pesos y la lista de huérfanos, los rechazos por falta de consentimiento expreso y de laboratorio, respuestas perdidas y descartadas (una orden que nunca llega a su estado terminado queda *no confirmado* y aún se puede liberar), un cmdlet rechazado (compensado, sin dejar nada, o *aplicada parcialmente* y aún liberable), una VM sustituida o desaparecida, una VLAN o un switch que otra persona cambió, huérfanos, caducidad y que la contraseña nunca aparece en el libro ni en el registro de auditoría.

Comportamientos que son datos del fabricante no demostrados (marcados como **[verify]** en el código):

* `Get-VM -Id '<guid>' | Add-VMNetworkAdapterAcl ...` (la VM desde la canalización) se comporta como `-VMName`, y sin nombrar un adaptador las ACL se aplican a todos los adaptadores de red de la VM. (El módulo antiguo suponía un adaptador por VM.)
* `Get-VMNetworkAdapter` informa `VMId`, `VMName`, `Name`, `Id`, `MacAddress`, `SwitchName`, `SwitchId` (mejor estimación: el mismo id después de renombrar el switch), `Connected` e `IPAddresses`; `IPAddresses` solo se rellena para una VM en ejecución con servicios de integración.
* `Add-VMNetworkAdapterExtendedAcl` acepta `-Action Deny -Direction Inbound|Outbound -LocalIPAddress -RemoteIPAddress -Protocol -LocalPort -RemotePort -Weight -Stateful`, y `Remove-VMNetworkAdapterExtendedAcl` con los mismos parámetros retira exactamente esa ACL. Una ACL con **mayor peso se evalúa primero**. `Get-VMNetworkAdapterExtendedAcl` devuelve los campos, escribiendo «any» como `*` o dejándolo vacío.
* `Set-VMNetworkAdapterVlan -Access -VlanId` y `-Untagged` dejan un adaptador como estaba; `Get-VMNetworkAdapterVlan` informa `OperationMode`, `AccessVlanId`, `NativeVlanId` y la lista permitida.
* `Disconnect-VMNetworkAdapter` conserva los ajustes de VLAN y ACL del adaptador, y `Connect-VMNetworkAdapter -SwitchName` lo vuelve a conectar.
* Una ACL o VLAN nueva detiene el tráfico nuevo del adaptador. **Que una ACL corte una conexión que ya está abierta no está verificado.** Se espera que la ACL descarte el siguiente paquete que envíe cualquiera de los lados, porque el switch ve cada paquete del puerto y una ACL simple no tiene excepción de «permitir establecidas», pero no se ha probado, y puede diferir según la versión de Windows Server y según las demás extensiones de switch del host. La relectura confirma lo que informan los cmdlets; nada confirma que el estado de filtrado compilado del switch se haya puesto al día.
* Una orden que sigue en marcha tras cinco consultas cortas es un resultado desconocido, nunca un fallo: aún puede terminar en el host.

## Límites

* Un host por conector; una VM que se ha movido se rechaza.
* Se aceptan tanto IPv4 como IPv6 para las acciones sobre hosts y los flujos.
* El tráfico entre dos VM del mismo switch del host lo filtra una ACL en la VM que posee el extremo; DENIS pone una ACL en cada extremo que sea una VM de este host.
* El aislamiento antiguo se aplica a la VM en su conjunto; la cuarentena y la desconexión, a un adaptador.
* Finalizar sesiones no está disponible.

## Credenciales

La contraseña de WinRM se guarda solo en el almacén de secretos cifrado (`nac.hyperv.password`) y se envía como credencial HTTP Basic de la petición WinRM. Nunca se escribe en el libro, en el registro de auditoría ni en una notificación.

## Instancias existentes

Las instancias de versiones anteriores siguen funcionando: el mismo nombre de VM como objetivo y los mismos cmdlets (leer la lista de ACL, añadir ambas entradas en un solo script, releerla). Desde la 4.6.2 la ruta antigua resuelve el nombre a la única VM que lo tiene (dos VM con un mismo nombre se rechazan), registra el identificador de esa VM con el bloqueo y dirige las escrituras, la relectura y la liberación por ese identificador (`Get-VM -Id`): una VM renombrada más tarde, u otra VM a la que se dé su nombre antiguo, no hace que la liberación llegue a otra máquina. Un bloqueo registrado antes de la 4.6.2 no tiene identificador; su liberación va por el nombre y se rechaza mientras dos VM tengan ese nombre. La antigua solicitud *Bloquear…* se retiró en la 4.7.0 y la antigua *Desbloquear* en la 4.9.0 (ambas responden `410 retired`): DENIS ya no libera un bloqueo que hicieron; libérelo en el dispositivo y después cierre el registro con *Resuelto a mano…* ([Aplicación](../enforcement.md)). La prueba de conexión solo comprueba que la configuración está completa: no hay ninguna petición WinRM inofensiva que no nombre una VM, así que se contacta por primera vez con el host cuando usted planifica un bloqueo. Los registros de las acciones nuevas se liberan desde la lista de acciones. Lo único que cambió es quién escribe el registro: la fila del libro la escribe ahora el orquestador de la aplicación, que además aplica el límite horario y el interruptor de emergencia y marca la fila con la instancia del conector.

## Dónde está conectado (4.4)

Con **Leer las máquinas virtuales de este host (solo lectura)** marcado (marcado en un conector nuevo; un conector creado antes de la 4.4 permanece desactivado hasta que lo marque), DENIS ejecuta una única orden PowerShell fija y de solo lectura a través del canal WinRM propio de este conector (mismo host, usuario, contraseña, regla HTTPS y política de salida) y dibuja cada máquina virtual bajo el host, con el switch virtual de cada adaptador de red como puerto y su VLAN cuando es una sola VLAN de acceso. La orden no contiene ningún cmdlet que escriba ni ningún texto de un usuario o de un dispositivo. Basta una cuenta que pueda ejecutar `Get-VM` y `Get-VMNetworkAdapter` (el grupo Administradores de Hyper-V, o un derecho de lectura delegado). Etiquetas de evidencia:

* **documentado** (comprobado el 2026-11-02, Microsoft Learn, Get-VMNetworkAdapter): la canalización `Get-VM | Get-VMNetworkAdapter` (la VM se acepta desde la canalización) y `ConvertTo-Json`.
* **mejor estimación** (la página de Learn no enumera las propiedades de salida; los scripts anteriores del conector se apoyan en los mismos nombres): `VMId`, `VMName`, `Name`, `MacAddress` como 12 dígitos hexadecimales sin separadores, `SwitchName`, `Connected`, `IPAddresses`, `VlanSetting.OperationMode` y `VlanSetting.AccessVlanId`, y el `State` de la VM. Que `ConvertTo-Json` escribe un objeto, no una matriz, para un solo elemento: la orden envuelve la lista en un objeto y el analizador acepta ambas formas.
* **verificado**: nada todavía. Ningún host Hyper-V ha respondido esta orden para DENIS.

Límites y lo que se deja fuera:

* Como máximo 2000 adaptadores, una respuesta de como máximo 8 MB, todos los textos recortados. Se lee cada 5 minutos. Una lista más larga hace que la lectura sea parcial (lo que no se leyó conserva lo que se leyó antes).
* Solo el host con el que habla este conector: no se ve una VM de otro nodo del clúster y no se lee el clúster.
* Solo se muestra una dirección para una VM en ejecución con servicios de integración, y solo una dirección IPv4 que no sea de enlace local; una VM sin servicios de integración no muestra ninguna. Se omite un adaptador que todavía no tiene dirección de hardware (dinámica, VM nunca arrancada).
* Un adaptador troncal, de VLAN privada o sin etiquetar no muestra VLAN. No se leen los adaptadores propios del sistema operativo de administración.
* El host no tiene ninguna dirección de hardware conocida; aparece como una caja con el nombre del host (`COMPUTERNAME`).

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **No poner nunca en cuarentena estos nombres de VM**: nombres de VM tal como los muestra Hyper-V, o identificadores de VM. Ponga en esta lista la VM en la que se ejecuta el propio DENIS y cualquier VM de router o cortafuegos.
- **Id de la VLAN de cuarentena (opcional)**: la VLAN que usted construyó para la cuarentena (de 1 a 4094), con su propio DHCP, puerta de enlace y ACL. DENIS mete un adaptador de red virtual en ella y lo vuelve a sacar, y nada más: lo que puede alcanzar la VLAN lo decide su propia red. DENIS nunca crea una ACL de permiso. Déjelo vacío para desactivar la cuarentena.
- **Permitir que DENIS cree reglas de denegación en este host de Hyper-V**: desactivado de forma predeterminada. Cuando está activado, DENIS puede crear una ACL de denegación por cada bloqueo de flujo en la VM que posee un extremo del flujo, con un peso de 60000 a 64999 que DENIS reserva, y eliminarla de nuevo cuando la acción termina. Nunca crea una ACL de permiso. Una ACL de denegación equivocada puede cortar tráfico.

## 4.5.0: comprobaciones y liberaciones

* **El host se registra** en el registro de la acción (`host`). Una VM que ya no está en el host ha desaparecido solo cuando el
  conector sigue apuntando a ese host y el host no es un nodo de clúster de conmutación por error en marcha (`ClusSvc`). En un nodo de
  clúster, la VM puede haberse movido a otro nodo con las ACL o la VLAN de DENIS encima, así que la comprobación queda *desconocido* y la
  liberación se rechaza con una frase: libérela en el nodo donde se ejecuta ahora y después resuelva la acción a mano.
* **Una liberación encuentra la VM por su identificador y una dirección de hardware registrada.** Un adaptador añadido a una VM en cuarentena, o una
  dirección dinámica que cambió, ya no hace que la liberación falle para siempre; el resultado dice que cambiaron los adaptadores.
  Una VM cuyo identificador pertenece ahora a una máquina que no comparte ninguna de las direcciones registradas sigue sin tocarse nunca. El plan
  y la aplicación mantienen la comprobación exacta.
* **Un adaptador añadido tras un aislamiento** (las entradas de denegación se añadieron por cada adaptador que existía entonces) mantiene la acción
  activa con un aviso.
* **Una VLAN que otra persona cambió** después de que DENIS la pusiera: la liberación la deja, lo dice y cierra la acción (antes
  se rechazaba para siempre). La VLAN de DENIS ya no está ahí.
* **WinRM en un host ocupado.** DENIS pide al host que responda cada consulta en 15 segundos (`OperationTimeout`); un host que
  todavía está ejecutando la orden responde con un fallo de tiempo de espera, y DENIS vuelve a preguntar durante hasta un minuto en total. Un host
  ocupado ya no parece inaccesible. A una escritura que agota ese minuto se la deja terminar en el host (su shell no
  se termina); una lectura que lo agota se termina.

## 4.6.2: la lista de ACL de puerto, medio bloqueo y el registro de acciones

Documentado a partir del código; una ejecución en laboratorio en el host aclara qué imprime `ConvertTo-Json` para los dos campos.

* La lista de ACL de puerto se lee con sus dos campos enumerados convertidos a texto, y una respuesta que DENIS no puede leer es un error, nunca «no hay
  entradas»: la liberación entonces no retira nada y lo dice, y la comprobación periódica es «no determinable».
* La mitad de un aislamiento (una de las dos entradas de denegación) o de un bloqueo de flujo es una desviación, nunca algo «desaparecido».
* Cuando DENIS no puede leer su propio registro de acciones, las comprobaciones de «ya retenido» rechazan y la lista de huérfanos falla en lugar de
  nombrar como huérfanas todas las ACL de DENIS.

## 4.10.1: respuestas perdidas, varios adaptadores

Documentado a partir del código; no probado en un host Hyper-V.

* Una respuesta que llega en varias partes se decodifica parte por parte. Una respuesta que no se puede decodificar,
  una orden que termina sin código de salida y un host que no enumera ninguna VM son «no determinable», nunca
  «desaparecido» ni «rechazado».
* Un bloqueo que falló después de que el primero de varios adaptadores aceptara la entrada está *Sin confirmar* y se
  puede liberar; antes se registraba como rechazado.
* Una liberación quita todas las entradas que puede y nombra la que no pudo.
* Una cuarentena o una desconexión cuyo adaptador se quitó de la VM se puede liberar: no hay nada que devolver.
  Mientras otro adaptador de la VM esté desconectado o en la VLAN de cuarentena, DENIS no puede determinar si es el
  mismo, y la acción sigue abierta para una persona.
* El aislamiento se juzga adaptador por adaptador: un adaptador en el que se hizo el bloqueo y que perdió sus entradas
  es una desviación, porque la VM puede comunicarse por él. La liberación quita las entradas de los adaptadores que
  las tienen. Esto necesita el id del adaptador en la respuesta a la lectura de las ACL de puerto (mejor estimación
  para un host real); sin él, y en las acciones hechas antes de la 4.10.1, la VM se juzga en conjunto.

### Entradas de denegación que no hizo DENIS (4.10.1)

Una ACL de puerto no tiene nombre ni comentario, así que una entrada suya que deniega todo el tráfico se ve
exactamente igual que la de DENIS. DENIS se guía por su propio registro y por el adaptador, y quita solo lo que puede
demostrar que es suyo. Documentado a partir del código; no probado en un host Hyper-V.

* **Antes del bloqueo** DENIS vuelve a leer las entradas. Si la VM recibió una entrada así, u otro adaptador de red,
  desde el plan, el bloqueo se rechaza y no se cambia nada. Un bloqueo de flujo se rechaza del mismo modo cuando ya
  hay una ACL con su peso y sus campos.
* **El paso de cada entrada consta en el registro**, también que se vio desaparecida después de quitarla. Si la otra
  entrada no se pudo quitar y usted crea entretanto una propia, el siguiente intento deja la suya.
* **Una entrada en un adaptador añadido después del bloqueo** es suya: la liberación la deja, no espera por ella y
  dice que la VM puede seguir aislada.
* **Cuando DENIS no puede determinarlo**, no quita nada de esa entrada y la acción sigue abierta: el registro no
  muestra que la enviara DENIS, un adaptador la enumera dos veces, o el adaptador en el que se hizo el bloqueo ya no
  está y la tiene uno desconocido. Compruebe las ACL de puerto de la VM y cierre después la acción con *Resuelto a
  mano*.
* Hay un caso que no se puede distinguir: usted quita a mano la entrada de DENIS y crea la misma en el mismo adaptador
  mientras el bloqueo está en vigor. La liberación la quita. Libere primero la acción y cree después su propia
  entrada.

### Dos máquinas virtuales con un mismo nombre (4.10.1)

* DENIS permite un solo bloqueo con entradas de acceso por máquina virtual a la vez, porque un segundo mezclaría sus
  datos de deshacer. Ahora distingue las máquinas por su id. Antes bastaba el nombre, así que un bloqueo de `WEB01` en
  un host rechazaba el bloqueo de otra `WEB01` en otro host.
* El id se compara también entre hosts: una máquina virtual que pasó a otro host por migración en vivo sigue siendo la
  misma. Una copia importada con el id de la original cuenta como la original, y se rechaza mientras la original esté
  bloqueada.
* **Acciones hechas antes.** No se convierte nada. Toda acción hecha en el diálogo de respuesta desde la 4.1, y con el
  botón de bloqueo antiguo desde la 4.6.2, ya tiene el id. Una acción del botón antiguo anterior a la 4.6.2 solo tiene
  el nombre: cuenta para el host en el que se hizo, y para otro conector solo cuando su propio conector ya no se
  conoce (DENIS no puede determinarlo entonces y rechaza el segundo bloqueo). Libere esa acción para continuar.

<!-- source-sha256: 28b345e52ec33ec19d452bb2220b73379cafbd9d6800ea26ecefa0f55e5f59b7 -->
