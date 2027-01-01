# Lista de materiales de software (SBOM)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/compliance/SBOM.md).*

Un SBOM enumera todos los componentes de software que forman parte de una versión de DENIS, con su versión y su
licencia, para que pueda contrastarlo con bases de datos de vulnerabilidades y reglas de licencias sin tener que fiarse
de nuestra palabra. Esta página dice dónde encontrar el SBOM de DENIS, qué contiene, cómo analizarlo y qué no cubre.

**Disponibilidad:** el flujo de trabajo de publicación genera los archivos SBOM a partir de la primera versión publicada
después del 2026-10-20. Las versiones anteriores no los tienen; para ellas puede generar usted mismo los mismos archivos
a partir del árbol de código fuente (vea [Genérelo usted mismo](#genérelo-usted-mismo)). Las versiones desde la 4.2.0 los
incluyen (verificado en las versiones publicadas 4.2.0, 4.3.0, 4.4.0, 4.5.0 y 4.6.2).

## Dónde encontrarlo

Cada versión incluye junto a los programas dos archivos SBOM y un archivo de sumas de comprobación:

| Archivo | Formato |
|---|---|
| `denis-<version>.cdx.json` | CycloneDX 1.6, JSON |
| `denis-<version>.spdx.json` | SPDX 2.3, JSON |
| `SBOM.sha256` | SHA-256 de los dos archivos anteriores (`sha256sum -c SBOM.sha256`) |

* En GitHub: la página de la versión en <https://github.com/stefanmesaros/denis/releases>, en *Assets*.
* En el servidor de descarga de reserva: `https://usedenis.com/releases/<version>/` (los mismos archivos, copiados
  cuando el espejo está configurado; el espejo es solo una reserva, GitHub es el lugar principal).

**Integridad.** La lista de programas va firmada (`SHA256SUMS`, con `SHA256SUMS.sig` y, desde la 4.11.0,
`SHA256SUMS.sig2`; vea
[Actualizaciones](../updates.md)). Los archivos SBOM **no** forman parte de esa lista firmada: el mecanismo de
actualización trata cada entrada `denis-*` de la lista firmada como un programa para una plataforma, así que los
archivos SBOM se comprueban con el `SBOM.sha256` aparte, que no está firmado con la clave de publicación. Descárguelos
de la página de la versión por HTTPS y compárelos con la suma de comprobación.

## Qué contiene

* **Todos los crates de Rust** de `Cargo.lock`: nombre, versión exacta, expresión de licencia, URL del paquete
  (`pkg:cargo/...`), URL del proyecto y del repositorio cuando el crate las declara, y las relaciones de dependencia
  entre crates. Unos 410 crates, para todas las plataformas admitidas y todas las características opcionales juntas
  (así que puede incluir un crate solo de Windows o solo de macOS que el programa de Linux no contiene: describe la
  versión del código fuente, no un binario concreto).
* **Componentes que no son crates de Rust** y que los dos programas estáticos de Linux
  (`denis-x86_64-unknown-linux-musl`, `denis-aarch64-unknown-linux-musl`) incorporan: la biblioteca de captura de
  paquetes **libpcap** y la biblioteca de C **musl**, tal como figuran en `tools/sbom-extra.json`. Sus versiones son
  las de los paquetes de Alpine de la imagen de compilación `rust:1-alpine` el día de la compilación; este repositorio
  no las fija, así que el SBOM lo dice y no indica ninguna versión. Los programas de Linux con glibc y los de macOS no
  incorporan libpcap: cargan la libpcap del sistema en el que se ejecutan, que por lo tanto no figura en el SBOM y
  debe actualizar usted.
* El propio producto como componente principal (`denis`, la versión de la publicación, licencia: vea `LICENSE`).

## Qué no contiene

* El sistema operativo, las capas de la imagen base de Docker, su servidor de base de datos (PostgreSQL en la
  instalación de alta disponibilidad) ni el JavaScript/CSS de la consola: la consola son archivos simples escritos
  para DENIS y no carga ningún script de terceros desde internet.
* Los hashes de cada crate: están en `Cargo.lock`, que forma parte del código fuente. La herramienta del SBOM no los
  copia.
* Los campos `licenseConcluded` de CycloneDX/SPDX son `NOASSERTION` para los crates: la licencia que se muestra es la
  que declara el crate, no una revisión jurídica. El resumen revisado está en `THIRD-PARTY-LICENSES.md`.

## Analícelo

Sirve cualquier analizador que lea CycloneDX o SPDX. Ejemplos (instale el analizador desde su propio proyecto):

```sh
# Grype
grype sbom:./denis-4.11.0.cdx.json

# Trivy
trivy sbom ./denis-4.11.0.cdx.json

# OSV-Scanner
osv-scanner --sbom=denis-4.11.0.cdx.json
```

(Sustituya la versión por la que haya descargado.) Una coincidencia es una versión de un crate que corresponde a un
aviso de seguridad. Por sí sola no demuestra que DENIS esté afectado: el aviso puede referirse a una función que DENIS
no llama, o a una plataforma en la que no se ejecuta. DENIS comprueba cada día sus propias dependencias contra la base
de datos de avisos RustSec (`cargo audit` y `cargo deny`, el flujo de trabajo `dependency-audit.yml`); un aviso que
DENIS aceptara se justificaría en `.cargo/audit.toml`; desde la 4.9.0 no se acepta ninguno. Si un analizador informa de
algo que usted cree importante, notifíquelo como se describe en [SECURITY.md](../../../SECURITY.md).

## Genérelo usted mismo

A partir de una copia del código fuente de una versión (hacen falta la cadena de herramientas de Rust y `python3`). El
script está en el árbol de código fuente, en `tools/`; los archivos de la versión y esta documentación pública no lo
contienen:

```sh
sh tools/sbom.sh            # writes target/sbom/denis-<version>.cdx.json and .spdx.json
```

El script instala `cargo-sbom` en una versión fijada si falta, lee `Cargo.lock`, fusiona `tools/sbom-extra.json` y
comprueba que las dos salidas sean JSON válido con el número de entradas esperado. La salida lleva cada vez un número de
serie aleatorio y una marca de tiempo nuevos, así que dos ejecuciones solo difieren en esos campos.

<!-- source-sha256: 8c7e523696c800540f8e09ee24968a38c4e742b1038c1c771aaf97e032de9e7a -->
