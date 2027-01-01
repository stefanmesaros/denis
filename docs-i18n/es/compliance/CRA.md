# Preparación para el Reglamento de Ciberresiliencia

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/compliance/CRA.md).*

Esta página describe cómo se está preparando DENIS para el **Reglamento de Ciberresiliencia** (Cyber Resilience Act,
Reglamento (UE) 2024/2847, el «CRA»). Está escrita para clientes, sus revisores de seguridad y auditores. Dice qué existe
hoy, dónde están las pruebas y qué sigue pendiente. Nada en esta página es una declaración de conformidad.

**DENIS no cumple el CRA, no está certificado y no lleva marcado CE.** Está diseñado para alinearse con los requisitos
del CRA y se está preparando para la evaluación de conformidad. Cuando esta página dice «pruebas», señala un archivo o
un documento que el lector puede abrir y comprobar.

## Finalidad y alcance

* **Producto.** DENIS (Device Enumeration & Network Inventory Security) es software de detección y respuesta en la red
  con una función opcional de control de acceso a la red (aplicación): descubre dispositivos de forma pasiva y activa,
  genera alertas y, cuando un administrador lo permite, bloquea o pone en cuarentena dispositivos a través de
  cortafuegos, switches y controladores. Es un producto con elementos digitales en el sentido del CRA: software con
  conexión de datos que se ejecuta en el propio hardware del cliente o en un contenedor. Un agente remoto es el mismo
  programa ejecutado en otro modo.
* **Desarrollado en la Unión Europea (Eslovaquia).**
* **Fabricante:** Štefan Mesároš, por ahora una persona física. DENIS todavía no se vende y no existe ninguna entidad
  jurídica; se constituirá una antes de la primera venta y entonces esta página la nombrará. Contacto de seguridad:
  mail@usedenis.com. La dirección postal para la declaración UE de conformidad **la debe indicar el fabricante** cuando
  se prepare la declaración.
* **Qué cubre esta página:** la edición Community y la licencia comercial, que son el mismo programa, en todos sus modos
  (autónomo, maestro, agente), el instalador, el mecanismo de actualización y la imagen de contenedor.
* **Qué no cubre:** las herramientas de licencias exclusivas del proveedor (`license_issuer`, `license_portal`, que nunca
  se distribuyen), los servicios de terceros con los que habla DENIS y su propio despliegue (red, endurecimiento del
  equipo, copias de seguridad).

## Situación actual

* DENIS **no se vende actualmente.** Las licencias se emiten manualmente a petición. La edición Community se publica en
  GitHub bajo la DENIS Community License.
* El CRA entró en vigor el **10 de diciembre de 2024.** Las obligaciones de notificación de los fabricantes
  (vulnerabilidades explotadas activamente e incidentes graves, artículo 14) se aplican desde el **11 de septiembre de
  2026**, y el reglamento se aplica en su totalidad a partir del **11 de diciembre de 2027.**
* La fecha de notificación ya ha pasado. Si se aplica a un producto que no se vende pero se distribuye como edición
  gratuita es una cuestión para un asesor jurídico; **esta página supone que sí** y el proceso de abajo está construido
  para poder seguirse desde el primer día (vea
  [Gestión y notificación de vulnerabilidades](#gestión-y-notificación-de-vulnerabilidades)).
* Las fechas y los números de artículo de esta página son del reglamento tal como lo lee el mantenedor. Son una ayuda de
  lectura, no asesoramiento jurídico. Compruébelos en el texto oficial antes de fiarse de ellos.

## Clasificación del producto (suposición)

El CRA reparte los productos en una clase por defecto, la **Clase I** y la **Clase II** (anexo III). Entre otros, el
anexo III incluye los cortafuegos y los sistemas de detección y prevención de intrusiones en la Clase II, y los sistemas
de gestión de redes y los sistemas de gestión de información y eventos de seguridad (SIEM) en la Clase I.

DENIS hace detección y respuesta en la red, y su función de aplicación actúa sobre cortafuegos, switches y
controladores. Por eso **se supone, de forma prudente, que entra en la Clase II**, que requiere una **evaluación de
conformidad por un tercero** (un organismo notificado) en lugar de la propia evaluación del fabricante.

La **clasificación definitiva y la vía de evaluación de conformidad deben confirmarse con un organismo notificado o un
asesor jurídico.** Hasta entonces, DENIS no afirma cumplimiento, certificación, marcado CE ni conformidad alguna.

## Cómo se corresponde DENIS con los requisitos esenciales (anexo I)

La parte I del anexo I enumera las propiedades de seguridad que debe tener un producto; la parte II enumera cómo deben
gestionarse las vulnerabilidades. La tabla las agrupa por temas. «Pruebas» es dónde se describe el mecanismo o dónde se
puede comprobar. «Estado» es la lectura honrada del mantenedor; «parcial» significa que falta una parte concreta.

### Parte I: propiedades del producto

| Requisito (tema) | Mecanismo de DENIS | Pruebas | Estado |
|---|---|---|---|
| Seguro desde el diseño, basado en el riesgo | Modelo de amenazas con una tabla de controles activo por activo; revisiones de diseño y de código antes de las versiones; el modelo de seguridad de la aplicación está por escrito | [docs/security.md](../security.md) (Modelo de amenazas), [NAC.md](../../../NAC.md), registros de revisión, que guarda el responsable del proyecto y se entregan a los auditores a petición | parcial: todavía sin evaluación independiente |
| Seguro por defecto | La consola escucha en loopback de forma predeterminada; HTTPS activado por defecto con un certificado generado; sin credenciales predeterminadas: la primera contraseña de administrador es aleatoria, se escribe una vez en un archivo que solo puede leer la cuenta del servicio (nunca en el registro) y hay que cambiarla; la aplicación está desactivada hasta que un administrador la activa; los conectores y las acciones experimentales están tras interruptores de laboratorio desactivados en una instalación nueva y que una actualización nunca activa; Autopilot y las acciones de reglas desactivados de forma predeterminada | [docs/security.md](../security.md), [docs/deployment.md](../deployment.md), [docs/enforcement.md](../enforcement.md), `src/nac_lab.rs` | hecho para los puntos enumerados |
| Sin vulnerabilidades explotables conocidas al comercializarse | `cargo audit` y `cargo deny` diarios contra la base de datos RustSec; tarea de auditoría en CI; un aviso aceptado necesita una justificación escrita (ninguno desde la 4.9.0) | `.github/workflows/dependency-audit.yml`, `.github/workflows/ci.yml`, `.cargo/audit.toml`, `deny.toml` | hecho: ambos se ejecutan en GitHub, la auditoría cada día; desde la 4.9.0 no se acepta ningún aviso (RUSTSEC-2023-0071 salió del árbol con las bibliotecas de inicio de sesión único) |
| Control de acceso y autenticación | Roles (lector, editor, administrador), permisos por sitio, hashes de contraseña Argon2id, bloqueo y límites de frecuencia, claves de acceso, códigos de aplicación de autenticación, inicio de sesión único opcional (OpenID Connect), tokens de sesión almacenados solo como SHA-256, tokens de API ligados a la cuenta que los crea y revocables; las acciones de aplicación necesitan un permiso aparte y la contraseña de la persona | [docs/security.md](../security.md) (Límites de inicio de sesión, Claves de acceso, TOTP), `src/auth.rs`, `src/access.rs`, `src/nac_perm.rs` | hecho; el inicio de sesión único no se ha probado contra un proveedor de identidad real (lo dice docs/security.md) |
| Confidencialidad de los datos | HTTPS para la consola y el canal de agentes (TLS 1.2/1.3; los agentes fijan la CA del maestro, sin opción de saltarse la comprobación); las credenciales de integración y los secretos de las aplicaciones de autenticación se almacenan cifrados con AES-256-GCM bajo una clave fuera de la base de datos; los secretos no van en las copias de seguridad de forma predeterminada | [docs/security.md](../security.md), `src/secrets.rs` | parcial: **sin cifrado en reposo** para la base de datos del inventario (use cifrado de disco); el archivo de la base de datos se protege con permisos solo para el propietario (modo 0600) |
| Integridad de los datos y los programas | Las versiones se comprueban con dos firmas sobre `SHA256SUMS` (Ed25519 y, desde la 4.11.0, SLH-DSA; claves incorporadas en el programa); el instalador verifica la firma antes de instalar; el mecanismo de actualización la verifica antes de sustituir el programa; los planes de aplicación almacenados se gastan una sola vez; cada acción de aplicación se anota en un libro antes de tocar el dispositivo | [docs/updates.md](../updates.md), [RELEASING.md](../../../RELEASING.md), `packaging/install.sh`, `src/update.rs`, `src/nac_plan.rs` | hecho |
| Minimización de datos | Observación pasiva; sin telemetría; las peticiones salientes que hace por sí sola una instalación predeterminada están enumeradas y cada una se puede desactivar | [docs/security.md](../security.md) (Conexiones salientes) | hecho |
| Disponibilidad y resiliencia | El supervisor de captura reintenta por sí solo las interfaces de captura que faltan o fallan; los trabajos de larga duración se supervisan y reinician; tablas acotadas y límites por petición; límites de frecuencia de inicio de sesión y de tokens; alta disponibilidad de dos nodos en PostgreSQL | `src/capture_supervisor.rs`, `src/supervisor.rs`, [docs/high-availability.md](../high-availability.md) | parcial: la alta disponibilidad se ha medido en un solo equipo; todavía no hay barrera por época en las escrituras de la base de datos (previsto) |
| Superficie de ataque limitada | Se ejecuta como usuario sin privilegios con solo `CAP_NET_RAW` y `CAP_NET_ADMIN`, `NoNewPrivileges`, `ProtectSystem=strict` en el archivo de servicio; todos los analizadores de paquetes comprueban los límites y se prueban con fuzzing; Content-Security-Policy estricta; cada ruta tiene un rol y una clase remota, y una prueba hace fallar la compilación si falta alguno | `packaging/install.sh`, [docs/security.md](../security.md) (Verificación realizada), `src/web/policy.rs`, `src/web/remote_policy.rs`, `fuzz/` | hecho; las ejecuciones de fuzzing fueron cortas (lo dice docs/security.md) |
| Reducir el impacto de un incidente | Interruptor de emergencia de la aplicación y límite por hora; redes protegidas y lista «No tocar»; las acciones con plazo se revierten; un conector nunca actúa sobre su propio dispositivo; las acciones automáticas solo por vías restringidas y experimentales con un periodo de prueba; aislamiento de inquilinos (una base de datos por cliente) | [docs/enforcement.md](../enforcement.md), [NAC.md](../../../NAC.md), [docs/multi-tenancy.md](../multi-tenancy.md) | hecho en simulación; **la mayoría de las capacidades de aplicación todavía no están validadas en equipos reales** (vea más abajo) |
| Registro y supervisión | Registro de auditoría de inicios de sesión, configuración y cada acción de aplicación con los valores antiguos y nuevos; centro de notificaciones; exportación de eventos, hallazgos y el registro de auditoría a un SIEM (syslog CEF/LEEF/JSON) | [docs/export.md](../export.md), [docs/alerting.md](../alerting.md), `src/notice.rs` | hecho; el registro de auditoría no está firmado ni es de una sola escritura |
| Eliminación segura de datos y ajustes | `denis erase`, *Borrar todos los datos* en la consola, `--uninstall --purge` del instalador (y `--purge-storage` para otros discos) | [docs/deployment.md](../deployment.md), [docs/operations.md](../operations.md) | hecho |
| Actualizaciones de seguridad | **Las actualizaciones de seguridad automáticas están activadas por defecto, con posibilidad de desactivarlas** (4.2): una versión estable y firmada de la línea menor en ejecución se instala sola, con los mismos pasos de firma, suma de comprobación, copia de seguridad y vuelta atrás que una instalación manual, nunca mientras se ejecuta una acción de aplicación; las nuevas versiones menores o mayores esperan al administrador. Un ajuste las desactiva (administradores, auditado con el valor antiguo y el nuevo); mientras están desactivadas, Estado muestra un aviso permanente. Una instalación que existía antes de la 4.2 conserva su comportamiento y se le pregunta una vez. La consola comprueba cada 6 horas e instala cualquier otra cosa por acción de un administrador o a la hora elegida; los agentes remotos siguen la elección del maestro dentro de su línea de versión salvo que se guarde para ellos un modo | [docs/updates.md](../updates.md#actualizaciones-de-seguridad-automáticas), `src/update/auto.rs`, `src/update.rs`, `src/agent_update.rs` | hecho en código y pruebas (4.2); las instalaciones existentes lo tienen activado solo cuando el administrador lo acepta |

### Parte II: gestión de vulnerabilidades

| Requisito (tema) | Mecanismo de DENIS | Pruebas | Estado |
|---|---|---|---|
| Identificar y documentar componentes (SBOM) | Listas de materiales CycloneDX y SPDX a partir de `Cargo.lock` más libpcap y musl estáticas, adjuntas a cada versión | [SBOM.md](SBOM.md), `tools/sbom.sh`, `tools/sbom-extra.json` | hecho: la tarea de publicación las adjunta (verificado en las versiones publicadas desde la 4.2.0) |
| Corregir sin demora; actualizaciones de seguridad | Las correcciones se publican como versiones de parche de la línea menor afectada a través de la vía de actualización firmada, y se instalan automáticamente donde están activadas las actualizaciones de seguridad automáticas; una versión que corrige un problema de seguridad se marca (`SECURITY-RELEASE`, listada en su lista firmada de sumas de comprobación; en usedenis.com en el manifiesto firmado; una etiqueta solo para la consola, [RELEASING.md](../../../RELEASING.md)) y se anuncia con un aviso de prioridad alta donde no se instala sola | `CHANGELOG.md`, [docs/updates.md](../updates.md#actualizaciones-de-seguridad-automáticas), [RELEASING.md](../../../RELEASING.md) | hecho; no hay un canal de versiones separado solo de seguridad |
| Pruebas y revisiones periódicas | Alrededor de 12 700 pruebas automáticas, objetivos de fuzzing para los analizadores de entrada no fiable, clippy con las advertencias como errores, un script previo a la publicación que se detiene al primer fallo, revisiones de código antes de las versiones | `tools/pre-release.sh`, `.github/workflows/ci.yml`, `fuzz/`, [RELEASING.md](../../../RELEASING.md) | parcial: **todavía sin prueba de penetración independiente** |
| Divulgar públicamente las vulnerabilidades corregidas | Avisos de seguridad de GitHub para problemas confirmados; se reconoce a quienes informan salvo que prefieran que no | [SECURITY.md](../../../SECURITY.md) | el proceso existe; todavía no se ha publicado ningún aviso con este proceso |
| Política de divulgación coordinada de vulnerabilidades | Notificación privada a través de GitHub; acuse de recibo en 3 días laborables; evaluación y un plan de corrección o mitigación en 30 días para los problemas graves; hasta 90 días antes de la publicación | [SECURITY.md](../../../SECURITY.md) | hecho |
| Dirección de contacto para informes | Notificación privada de vulnerabilidades de GitHub en la pestaña Security del repositorio, o mail@usedenis.com | [SECURITY.md](../../../SECURITY.md) | hecho: notificación privada de vulnerabilidades de GitHub, o correo a mail@usedenis.com para quienes no tengan cuenta de GitHub |
| Distribución segura de las actualizaciones | Lista firmada de sumas de comprobación, HTTPS, un segundo servidor de descarga que solo se usa cuando no se puede llegar a GitHub (las mismas reglas de firma, sin redirecciones) | [docs/updates.md](../updates.md), `tools/mirror-hosting.md` | hecho |
| Parches de seguridad con avisos | Las correcciones se publican en versiones normales; la barra de actualización y el registro de cambios le dicen al administrador qué ha cambiado | [docs/updates.md](../updates.md), `CHANGELOG.md` | hecho como compromiso: las correcciones de seguridad son siempre gratuitas (vea el periodo de soporte); no hay un canal de versiones separado solo de seguridad |

## Gestión y notificación de vulnerabilidades

**Recibir informes (hoy).** Los informes llegan por la notificación privada de vulnerabilidades de GitHub o por correo a
mail@usedenis.com ([SECURITY.md](../../../SECURITY.md)). El mantenedor acusa recibo en 3 días laborables y da una
evaluación y un plan de corrección o mitigación en 30 días para los problemas graves.

**Encontrarlas nosotros.** Cada día se ejecuta una comprobación de dependencias (`cargo audit`, `cargo deny`); GitHub
notifica una ejecución fallida al propietario del repositorio (según la configuración de notificaciones del propietario).
La lista de materiales permite a los clientes ejecutar sus propios analizadores (vea [SBOM.md](SBOM.md)).

**Notificación a las autoridades (artículo 14).** El CRA pide a los fabricantes que notifiquen las vulnerabilidades
explotadas activamente y los incidentes graves mediante una plataforma única de notificación que gestionan ENISA y el
CSIRT nacional: una alerta temprana en las 24 horas siguientes a tener conocimiento, una notificación en 72 horas y un
informe final después (14 días después de que haya una corrección disponible para una vulnerabilidad, un mes después de
la notificación para un incidente; confirme los plazos exactos en el texto oficial). **Decidido:** el fabricante
(Štefan Mesároš) presenta estos informes y decide si una vulnerabilidad se está explotando activamente. El proceso:

1. Un informe o un hallazgo (comprobación propia, auditoría de dependencias, informe externo) se evalúa el día en que
   llega.
2. El fabricante decide si hay pruebas de que la vulnerabilidad se está explotando en el mundo real. Si las hay, ese
   momento inicia el plazo de 24 horas; la decisión y su hora se dejan por escrito.
3. La alerta temprana, la notificación de 72 horas y el informe final se presentan en la plataforma de notificación de
   ENISA.
4. Se informa a los usuarios afectados mediante la barra de actualización y `CHANGELOG.md`, y mediante un aviso de
   seguridad de GitHub.

**Todavía pendiente, a decidir por el fabricante:**

* un suplente con nombre para cuando el fabricante no esté disponible;
* el CSIRT nacional coordinador y el registro en la plataforma de notificación de ENISA cuando esté disponible;
* si se ofrecerá una lista de correo para avisos de seguridad (no existe ninguna).

**Informar a los usuarios.** Una vulnerabilidad corregida se describe en `CHANGELOG.md` y, cuando está confirmada y es
grave, en un aviso de seguridad de GitHub. La barra de actualización de la consola informa a los administradores de que
hay una versión nueva.

## Periodo de soporte

**Periodo de soporte decidido:**

* Cada versión mayor (por ejemplo, 4.x) recibe correcciones de seguridad durante **al menos cinco años** desde su primera
  versión.
* Las funciones nuevas solo van a la versión más reciente.
* La línea menor actual y la anterior reciben siempre correcciones de seguridad.
* Las correcciones de seguridad son **siempre gratuitas**.

Hasta que [SECURITY.md](../../../SECURITY.md) y la página de descarga se actualicen para decir lo mismo, siguen
describiendo la redacción anterior, más estrecha («solo la última versión y la rama `main`» mientras el proyecto es
joven); esta página expresa el compromiso previsto. **Pendiente:** indicar la fecha de fin de soporte de cada versión en
la página de descarga y en la consola, y decidir qué abarca «con soporte» además de las correcciones de seguridad.

## Carencias conocidas y siguientes pasos

1. **Evaluación de conformidad.** Confirmar la clase y elegir un organismo notificado para la evaluación por un tercero;
   no se ha contactado con ninguno. Todavía no hay normas armonizadas para el CRA, así que la evaluación se hará
   directamente contra los requisitos esenciales (o contra una especificación común, si se publica).
2. **Prueba de penetración independiente.** Prevista, por personas independientes, una vez congelado el conjunto de funciones; todavía no hecha. Después se publicará un resumen sin detalles técnicos ([SECURITY.md](../../../SECURITY.md), [docs/security.md](../security.md)).
3. **Validación de la aplicación en hardware.** De los 22 tipos de conector, 25 capacidades (en switches SNMP, Omada,
   MikroTik, UniFi, FortiGate, Palo Alto, AWS y Cisco FTD) se han validado en equipos reales, en el sandbox del
   fabricante o en una cuenta de laboratorio, cada una con el nivel que se indica en
   [validación](../nac/validation.md); todo lo demás está probado contra simulaciones de la interfaz
   documentada del fabricante y etiquetado como experimental
   ([NAC_HARDWARE_VALIDATION.md](../../../NAC_HARDWARE_VALIDATION.md)).
4. **Periodo de soporte:** decidido (vea arriba); publicar las fechas de fin de soporte y alinear SECURITY.md.
5. **Actualizaciones de seguridad automáticas por defecto**: disponibles desde la 4.2 para instalaciones nuevas (se
   pueden desactivar); a una instalación que existía antes se le pregunta una vez y se queda como estaba hasta que el
   administrador elige (vea la tabla).
6. **Paquete de documentación técnica** (anexo VII): descripción del diseño y el desarrollo, evaluación de riesgos,
   pruebas, lista de normas aplicadas. Las piezas existen repartidas por el repositorio; todavía no están reunidas en un
   único paquete controlado.
7. **Declaración UE de conformidad y marcado CE:** no emitidos; vienen después de una evaluación superada.
8. **Plataforma única de notificación:** registro y proceso interno (vea arriba).
9. **Cifrado en reposo** de la base de datos del inventario: DENIS no lo ofrece; se recomienda el cifrado de disco.
   (Las credenciales de integración y, desde la 4.2, los secretos de las aplicaciones de autenticación se almacenan
   sellados con una clave guardada fuera de la base de datos.)
10. **Registro de auditoría firmado:** el registro de auditoría se puede exportar a un SIEM, pero por sí solo no es a
    prueba de manipulaciones.
11. **SBOM y auditoría diaria:** la tarea de publicación adjunta los archivos SBOM a cada versión (verificado en las
    versiones publicadas desde la 4.2.0), y la comprobación diaria de dependencias se ejecuta según su programación; el
    mantenedor lee y responde una ejecución fallida.
12. **Datos del fabricante** para la declaración: el nombre y el contacto están fijados (vea Finalidad y alcance); quedan
    pendientes la entidad jurídica que se constituirá antes de la primera venta y la dirección postal.

## Información para auditores

| Qué | Dónde |
|---|---|
| Descripción del producto, funciones, límites de las ediciones | [README.md](../../../README.md), [docs/index.md](../index.md), [docs/licensing.md](../licensing.md) |
| Arquitectura, dónde vive cada subsistema, qué está verificado | [ARCHITECTURE.md](../../../ARCHITECTURE.md) |
| Modelo de amenazas, controles, limitaciones conocidas, verificación realizada | [docs/security.md](../security.md) |
| Modelo de seguridad de la aplicación | [NAC.md](../../../NAC.md), [docs/enforcement.md](../enforcement.md) |
| Estado de la validación en hardware | [NAC_HARDWARE_VALIDATION.md](../../../NAC_HARDWARE_VALIDATION.md), la matriz generada en [docs/enforcement.md](../enforcement.md) |
| Multiinquilino y aislamiento | [docs/multi-tenancy.md](../multi-tenancy.md) |
| Alta disponibilidad | [docs/high-availability.md](../high-availability.md), [HA_DEPLOYMENT.md](../../../HA_DEPLOYMENT.md) |
| Política de notificación de vulnerabilidades | [SECURITY.md](../../../SECURITY.md) |
| Mecanismo de actualización y firma | [docs/updates.md](../updates.md), [RELEASING.md](../../../RELEASING.md), `SHA256SUMS`, `SHA256SUMS.sig` y `SHA256SUMS.sig2` en cada versión |
| Lista de materiales de software | [SBOM.md](SBOM.md); los archivos se adjuntan a cada versión desde la 4.2.0 |
| Licencias de terceros | [THIRD-PARTY-LICENSES.md](../../../THIRD-PARTY-LICENSES.md), `deny.toml` |
| Comprobaciones de dependencias | `.github/workflows/dependency-audit.yml`, `.github/workflows/ci.yml`, `.cargo/audit.toml` |
| Proceso de publicación y comprobaciones previas | [RELEASING.md](../../../RELEASING.md), `tools/pre-release.sh`, `.github/workflows/release.yml` |
| Pruebas | `src/` (pruebas unitarias junto al código), `tests/` (pruebas de integración), `fuzz/` (objetivos de fuzzing) |
| Historial de cambios | `CHANGELOG.md` |
| Trabajo pendiente | [ROADMAP.md](../../../ROADMAP.md) |

Las revisiones de código internas no se publican. Los registros de revisión y los archivos que solo están en el repositorio de código (diseños antiguos en `archive/`) se entregan a los auditores a petición, bajo un acuerdo de confidencialidad. En la
sección siguiente hay un resumen público de la práctica de revisión.

## Práctica de revisión

* **Pruebas automáticas:** alrededor de 12 700 funciones de prueba en el árbol de código fuente (pruebas unitarias en
  `src/`, pruebas de integración en `tests/`, contadas el 2027-01-01), unos 130 scripts de prueba de la consola y 43
  objetivos de fuzzing para los analizadores de entrada no fiable. Clippy se ejecuta con las advertencias como errores
  y
  `tools/pre-release.sh` se detiene al primer fallo.
* **Revisiones de código antes de las versiones.** La versión 4.2 tuvo una revisión de máximo esfuerzo de los cambios de
  la 4.2 por varios revisores independientes, y las de la 4.6.0 a la 4.6.2 tuvieron cada una una revisión de todo el
  código (la 4.6.2 además una revisión de ingeniería independiente). Cada hallazgo se verificó y se corrigió con una
  prueba de regresión o se anotó para una versión posterior.
* **Dependencias:** se comprueban cada día contra la base de datos RustSec; cada versión va acompañada de una lista de
  materiales.
* **No publicados:** los informes completos de las revisiones. Se entregan a los auditores a petición, bajo un acuerdo de
  confidencialidad.
* **Prueba de penetración independiente:** prevista, por personas independientes, una vez congelado el conjunto de
  funciones; después se publicará un resumen sin detalles técnicos.

## Resumen de decisiones

Decidido por el fabricante: fabricante y lugar de desarrollo (arriba); contacto de seguridad mail@usedenis.com y
notificación privada de GitHub; los informes del artículo 14 los presenta el fabricante; cinco años de soporte de
seguridad por versión mayor, correcciones de seguridad siempre gratuitas; las revisiones internas no se publican, hay un
resumen aquí; prueba de penetración prevista. Las actualizaciones de seguridad automáticas están activadas por defecto en
las instalaciones nuevas y se pueden desactivar (la sección del mecanismo de actualización describe la implementación).
Todavía pendiente: suplente para las notificaciones, registro ante el CSIRT, entidad jurídica y dirección postal,
clasificación definitiva y organismo notificado.

<!-- source-sha256: 7cce8776fdd08790056f9007cc1469e0bcd8873d00fd0ba4266da293181524f9 -->
