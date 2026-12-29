# Inicio rápido

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/quickstart.md).*

De cero a un DENIS funcionando y útil en aproximadamente una hora. Cada paso dice *por qué*, así que puede omitir lo que no necesite.

## 1. Qué necesita

* **macOS o Linux** (se recomienda Ubuntu 22.04 o posterior para un servidor). Todavía no hay versión para Windows: se puede
  compilar un `denis.exe` desde el código fuente con el SDK de Npcap y se ha ejecutado en una máquina Windows 11 real, pero no
  hay instalador ni envoltorio de servicio.
* **Permiso para capturar paquetes:**
  * Linux: ejecute como root, o concédalo una vez: `sudo setcap cap_net_raw,cap_net_admin=eip ./denis`
  * macOS: acceso de lectura a `/dev/bpf*` (el *ChmodBPF* de Wireshark lo hace) o ejecute con `sudo`.
* **Dónde ponerlo.** En una red conmutada normal, una máquina ve el tráfico de difusión y el suyo propio. Eso basta para
  descubrir dispositivos. Para ver además quién habla con quién, ejecute DENIS en el router/cortafuegos o en un **puerto
  espejo (SPAN)** ([Conceptos › Visibilidad](concepts.md#visibilidad-qué-se-puede-ver-desde-dónde)).
* El programa precompilado en Linux solo necesita la biblioteca de ejecución libpcap (`libpcap0.8`; `libpcap0.8t64` en Ubuntu
  24.04), que la mayoría de los sistemas tiene. Tenga en cuenta que un programa actualizado desde la consola conserva su permiso
  de captura solo si el actualizador puede sustituir el archivo en su sitio; vuelva a ejecutar `setcap` tras una sustitución
  manual.
* Para compilar desde el código fuente: Rust (estable) y las cabeceras de libpcap (`sudo apt install build-essential libpcap-dev`).

## 2. Obtenerlo y arrancarlo

**En un servidor Linux que deba ejecutar DENIS de forma permanente**, use el instalador: no necesita compilador y lo hace todo
(comprobación de firma, servicio, puerto libre, primera contraseña): consulte [Implementación](deployment.md#instalación-en-un-servidor-linux-un-servicio-permanente).

**Para probarlo en una máquina Mac o Linux**, descargue el programa para su plataforma desde la página de
[versiones](https://github.com/stefanmesaros/denis/releases) (`denis-aarch64-apple-darwin` para un Mac con Apple silicon,
`denis-x86_64-apple-darwin` para Intel, `denis-x86_64-unknown-linux-gnu` o `denis-aarch64-unknown-linux-gnu` para Linux),
compruébelo con `SHA256SUMS` de esa página (`shasum -a 256 denis-…`) y arránquelo:

```bash
chmod +x denis-aarch64-apple-darwin          # your file name
xattr -d com.apple.quarantine denis-aarch64-apple-darwin 2>/dev/null   # macOS: allow a file downloaded in a browser
./denis-aarch64-apple-darwin run
```

(o compílelo usted mismo: `cargo build --release` y después `./target/release/denis run`; un solo archivo, con la consola y la
documentación incluidas.) Solo un programa puede usar un puerto: si el **8080 está ocupado**, DENIS dice `Address already in use`
y se detiene; arránquelo con otro, `./denis run --listen 127.0.0.1:9000`, y abra ese puerto en lugar del 8080 más abajo.

El primer arranque crea un administrador con una **contraseña de un solo uso** y dice dónde está. La contraseña se escribe en el
archivo `first-admin-password` de la carpeta de datos (la carpeta de la base de datos: la carpeta actual en el caso de arriba),
legible solo por su cuenta; el propio DENIS nunca la escribe en la pantalla ni en el registro (los instaladores `install.sh` e
`install.ps1` leen el archivo y la muestran una vez en el terminal de la persona que instala):

```
  FIRST START: created the administrator account   admin
  Its one-time password is in ./first-admin-password (DENIS never writes it to its output or its log).
```

```bash
cat first-admin-password
```

Abra **https://localhost:8080** (DENIS usa HTTPS de forma predeterminada; su navegador avisará una vez sobre el certificado que creó DENIS: consulte [Implementación](deployment.md#acceder-a-la-interfaz-de-forma-segura-https-está-activado-de-forma-predeterminada) para confiar en él o usar el suyo). Inicie sesión como `admin` y elija su propia contraseña (al menos 12 caracteres); DENIS la pide antes que nada y
entonces elimina el archivo. ¿La ha perdido después? `denis user reset admin` en la misma máquina muestra una nueva contraseña de un solo uso.

En una instalación nueva la primera pantalla es la **Guía de configuración**. Es un camino corto, y la sección siguiente lo
describe. En cualquier caso, el **Panel** y la página **Dispositivos** se llenan en segundos.

![La pestaña Dispositivos](../../docs/img/devices.png)

## 2a. La guía de configuración: su primer vistazo a la red

Desde la 4.6.0 el inicio rápido (la página *Inicio* de la 4.4) y la guía de configuración (la lista de comprobación que antes se
abría como ventana) son **una sola página, la guía de configuración**, con una sola lista de comprobación. Es la primera entrada
del menú de un administrador hasta que alguien la marca como hecha, en una instalación nueva y en una actualizada (donde sustituye
a la ventana que se abría sola). A un administrador que inicia sesión y no ha terminado se le lleva a ella, salvo que la dirección
nombre otra página o se haya pulsado *Recordármelo más tarde* en este navegador. Siempre puede abrirla de nuevo en *Ajustes →
Sistema → Guía de configuración → Abrir la guía de configuración*. Los enlaces antiguos (`#start`, `#setup`, `#setup-guide`,
`#quickstart`) la abren todos.

En una instalación nueva empieza con cinco fases: *Instalación*, *Abrir la consola*, *Conectar su red*, *Primer resultado* y
*Primera decisión*, cada una con los minutos que llevó.

![La primera pregunta de la guía de configuración: de dónde obtiene DENIS su red, con controlador, red propia, puerto espejo y datos de ejemplo para marcar](../../docs/img/start-question.png)

1. **¿De dónde obtengo mi red?** (solo instalaciones nuevas; en una actualizada está tras *Cambiar cómo obtiene DENIS
   su red*.) Marque todo lo que tenga: un **controlador o cortafuegos** que DENIS pueda leer (UniFi, Meraki, Omada,
   FortiGate, MikroTik, Proxmox, Hyper-V, un controlador inalámbrico Cisco 9800), la **red propia de la máquina**
   (siempre activada), un **puerto espejo (SPAN)** o **datos de ejemplo** (una empresa inventada, claramente marcada).
   Después responda si DENIS puede preguntar a los dispositivos de esta red quiénes son (ARP y ping cada cinco
   minutos; a los dispositivos industriales nunca se les hace ping). Sus respuestas se conservan si cierra la página.
   Cuando las cambia más tarde, la página parte de lo que DENIS hace ahora (también cuando eso se cambió en Ajustes),
   y el sondeo cambia solo si usted cambia su respuesta (4.10.1).
2. **Leer su controlador** (si lo marcó). Elija el producto, cree una clave o una cuenta de solo lectura como dice la página, pulse
   *Probar conexión* y después *Guardar y leer*. DENIS solo lee la lista de clientes y dispositivos; no cambia nada en el
   controlador, y desde aquí no se puede bloquear nada. Los productos cuya lectura no se ha comprobado en equipo real están marcados
   como *Experimental*. La primera lectura tarda un minuto o dos; después la página muestra lo que se leyó.
3. **¿Quién debe saber de DENIS?** Una dirección de correo electrónico y su servidor de correo. DENIS envía un correo de prueba solo
   cuando usted pulsa el botón, y la contraseña se guarda cifrada. En su lugar puede usar Slack, Teams o un webhook en *Alertas
   externas*.
4. **La lista de comprobación.** DENIS juzga cada paso él mismo a partir de lo que está realmente configurado; nunca toma un clic como
   prueba. Cada paso tiene una frase, un botón y, una vez hecho, la prueba (por ejemplo, «La captura se ejecuta en eth0»). Dice
   *Hecha*, *Pendiente* u *Omitido* en palabras. Un administrador puede omitir un paso (y deshacer la omisión); las omisiones se guardan
   para toda la instalación. Los **primeros pasos**, en este orden y solo los que correspondan:
   * *Eliminar los datos de ejemplo* (solo mientras estén cargados).
   * *DENIS observa su red*: una interfaz de captura está en marcha (no se muestra en una consola que solo ve una copia).
   * *Su lista de dispositivos*: DENIS ha visto al menos un dispositivo real (los dispositivos de ejemplo nunca cuentan).
   * *Recibir avisos de alertas*: un canal de notificación activado (una exportación a syslog o SIEM por sí sola no avisa a nadie).
   * *Leer un switch (solo lectura)*, opcional: un switch añadido y leído una vez, con una comunidad SNMP de solo lectura o un
     usuario SNMPv3. El paso ofrece los **contadores de tráfico y de errores** (*Experimental*, como en *Red → Equipos*): los lee,
     nunca los escribe, este servidor de DENIS desde la dirección de gestión del switch, así que un switch de un sitio remoto necesita
     una ruta o una VPN hasta él. Solo se muestra a un administrador de toda la instalación.
   * *Activar los contadores de tráfico y de errores*: solo mientras haya switches de antes de la 4.6.0 sin decisión todavía sobre los
     contadores.
   * *Su primera investigación*: la primera decisión (una alerta confirmada, un dispositivo marcado como conocido o con responsable).

   Ningún paso pide una credencial con derechos de escritura: una instalación de solo lectura puede completar toda la guía.
   En **Cuando tenga tiempo** (cerrado hasta que los primeros pasos estén hechos u omitidos): lo que nada gestiona, la seguridad de
   inicio de sesión, sus compañeros, las copias de seguridad y los informes, poner nombre a sus tres dispositivos más importantes, leer un
   controlador y un puerto espejo (ambos opcionales) y su marca (opcional).
5. **Su red, primer vistazo.** Tres cifras (dispositivos, dispositivos desconocidos, dispositivos que ninguna
   herramienta de gestión conoce), lo que DENIS **no** está viendo (por ejemplo: sin un puerto espejo ve qué
   dispositivos existen, no con quién hablan) y lo que está activado y desactivado (si DENIS bloquea por sí solo,
   según esté ajustado; está desactivado salvo que un administrador lo haya activado; no se nos envía nada).

![El primer vistazo de la guía de configuración: las cinco fases, la lista de comprobación, tres cifras, lo que DENIS no ve y lo que está activado y desactivado](../../docs/img/start-first-look.png)

En un teléfono la misma página es de una sola columna, con las tarjetas una debajo de otra:

![El primer vistazo de la guía de configuración en un teléfono, de 375 píxeles de ancho](../../docs/img/start-phone.png)

Pulse **Marcar la guía de configuración como hecha** cuando haya terminado; sale entonces del menú y ya no se abre sola (para
todos). Una guía marcada como hecha con una versión anterior cuenta como hecha. Los pasos siguen diciendo lo que ve DENIS cuando la
vuelve a abrir. Una persona que no sea administrador y abra la página (por ejemplo desde el Panel de una instalación sin dispositivos)
ve una versión breve de solo lectura: los primeros pasos y si cada uno está hecho, sin cifras ni botones.

**Después de la guía: la lista «Requiere atención» del Panel.** Cerca de la parte superior del **Panel** hay una lista corta en grupos,
lo más importante primero: incidentes de seguridad abiertos, fallos (un enlace de switch vigilado que está caído), supervisión (un switch o
un sitio que no se puede leer, una interfaz de captura caída), huecos de datos (informes de un sitio que están incompletos) y notas. Se
muestran como máximo tres líneas por grupo y siete en total; **Mostrar todo** abre un grupo. Cada línea dice qué ocurrió, dónde, desde
cuándo, cómo lo sabe DENIS y tiene el botón a la página donde se actúa. Cuando la lista está vacía dice qué se está vigilando y qué no
(switches leídos, cuántos con contadores de tráfico, enlaces vigilados, sitios que informan), no «todo bien». Cada persona ve solo los
sitios que puede leer. Un switch que este servidor no puede leer aparece como *Pérdida de supervisión*: el estado del propio switch
entonces no se conoce. Las líneas de switch proceden del
[estado de los puertos](switches.md#salud-de-puertos-tráfico-errores-y-reinicios-experimental-460) (Experimental).

**El resumen semanal.** Si lo activa (en Inicio o en *Alertas externas*), DENIS envía un correo a la semana con
recuentos: dispositivos nuevos y desconocidos, alertas por gravedad, los incidentes abiertos (como en la página
Incidentes), lo que no pudo ver y lo siguiente que hacer. No contiene direcciones de dispositivos. El enlace que
incluye abre su consola y requiere iniciar sesión. El resumen está **solo en inglés**; la consola sí está traducida.
*Enviar uno ahora* lo envía de inmediato; el día y la hora los fija usted. Las rutas que hay detrás se enumeran en la
[API](api.md#todas-las-rutas).

## 3. Explorar con datos de demostración (opcional)

¿Todavía no está en una red real o quiere echar un vistazo primero? Inicie sesión como administrador, abra **Ajustes** → **Datos** →
**Datos de demostración y restablecimiento** y pulse **Cargar datos de demostración** (o empiece con `denis demo --db demo.db load`, vea el
README). Llena la consola con una empresa ficticia (una oficina, una nave de producción con PLC y HMI, un sitio): 42 dispositivos,
alertas, comunicaciones industriales, tendencias. Cada pantalla tiene algo que mirar.

Los datos de demostración están claramente marcados y nunca se mezclan con sus dispositivos reales: un aviso dice que están cargados, el
recolector y los detectores los ignoran, y **Eliminar datos de demostración** elimina exactamente eso y nada más. Cuando esté listo para
usar DENIS de verdad, quítelos (y, si editó cosas mientras exploraba, use **Borrar todos los datos** en el mismo sitio para empezar desde
cero; consulte [Operaciones](operations.md#datos-de-demostración-y-empezar-de-cero-borrar-todos-los-datos)).

## 4. La primera hora: qué configurar, en este orden

La [guía de configuración](#2a-la-guía-de-configuración-su-primer-vistazo-a-la-red) es la versión breve de esta lista. La lista siguiente es la
misma tarea con más detalle.

1. **Mire lo que se ha encontrado.** Abra **Dispositivos**. Cada fila tiene un icono, una puntuación de riesgo, la dirección, el
   fabricante y un tipo y sistema operativo supuestos. Haga clic en un dispositivo para ver *por qué* lo cree DENIS.
2. **Trabaje la cola de revisión.** Marque **requiere revisión** (arriba a la derecha). Se enumera cada dispositivo que nadie ha mirado.
   Abra los desconocidos; para los demás pulse **Marcar todos los mostrados como conocidos**. A partir de ahora un dispositivo nuevo
   destaca ([detalles](asset-management.md#la-cola-de-revisión)).

   ![La cola de revisión](../../docs/img/review-queue.png)
3. **Describa sus dispositivos importantes.** Abra un servidor, un NAS o una cámara → **Editar dispositivo**: un nombre, un responsable,
   una ubicación, una criticidad (*alta* para las cosas que no puede perder). Corrija un tipo de dispositivo erróneo; su valor prevalece en
   todas partes. O importe una hoja de cálculo: **Devices CSV** → editar → **Importar CSV**.
4. **Reciba las alertas donde las vaya a ver.** *Ajustes → Notificaciones* → añada **Slack**, **Teams**, **correo electrónico**,
   **PagerDuty** o un **webhook**, pulse **Probar** ([detalles](alerting.md)).
5. **Déjelo aprender.** Durante las primeras 24 horas DENIS *aprende*: los dispositivos y destinos nuevos se registran pero no se alerta
   sobre ellos (un aviso muestra el tiempo que queda). No juzgue las alertas antes de que eso termine.
6. **Ajuste el ruido.** Pestaña *Reglas*: cada detección, con su peso y sus umbrales. Una regla que es demasiado ruidosa para usted (por
   ejemplo, destinos nuevos en portátiles) se puede bajar, sin desactivarla ([detalles](detection-rules.md)).
7. **Proteja la consola.** Añada una **clave de acceso** o una aplicación de autenticación (haga clic en su nombre → *Mi cuenta*), cree una
   cuenta con nombre por persona y exija un segundo paso en *Ajustes → Inicio de sesión y seguridad*. HTTPS ya está activado (un certificado
   autofirmado; confíe en la CA de DENIS o instale el suyo, consulte
   [Implementación](deployment.md#acceder-a-la-interfaz-de-forma-segura-https-está-activado-de-forma-predeterminada)).
8. **Mire *Hallazgos* y *Cumplimiento*.** Convierten lo que sabe DENIS en una lista de tareas y en evidencia para una auditoría
   ([recorrido](tour.md#hallazgos)).

## 5. Opciones que usará

```bash
denis run --passive-only            # listen only; never send a single packet (if an IDS or endpoint product flags DENIS as a port scan: security-tools.md)
denis run --flows                   # also analyse traffic (who talks to what)
denis run --profile ot              # industrial network: passive and gentle (see OT guide)
denis run --listen 127.0.0.1:9000   # another port
denis run --db /var/lib/denis/denis.db
denis run --public-url https://denis.example.com   # the address people type; enables passkeys over HTTPS
denis run --threat-list bad-ips.txt --flows        # alert on contact with known-bad addresses
denis serve --db copy.db            # look at a database (a backup, a copy) without capturing anything
sudo -u denis denis backup /safe/place/denis-backup.db --db /var/lib/denis/denis.db   # verified copy, while running (installed server)
denis --help                        # everything
```

Leer datos sin la consola: `denis list`, `denis alerts`, `denis report`. La documentación que está leyendo está también en la consola (el
enlace *Ayuda*), con un cuadro de búsqueda.

**Un segundo sitio.** En la consola abra **Sitios** y pulse **Añadir agente**: DENIS crea el token y muestra las órdenes que copiar, para
Linux (`install.sh --agent`) y para Docker ([Implementación](deployment.md#varios-sitios-agentes)). Para varios agentes, o para evitar copiar
un token, use **Alta en una línea** a su lado: un código, una orden, también para cloud-init, Docker, Ansible y systemd.

**Actualizaciones.** DENIS ofrece solo versiones estables y las instala cuando un administrador pulsa el botón, tras una copia de seguridad
([Actualizaciones](updates.md)). Quien quiera probar puede optar allí a las versiones preliminares.

## 6. Detener y volver a arrancar

Pulse **Ctrl-C**. DENIS lo guarda todo y sale; el siguiente arranque continúa donde lo dejó.
Para ejecutarlo como servicio, consulte [Implementación](deployment.md).

## Detalles de la consola

Explicaciones que antes aparecían en las pantallas de la consola. La consola muestra una versión breve tras el pequeño botón (i) situado después de la etiqueta que explica; «Más en la documentación» dentro de él lleva aquí.

* Una lista de lo que suele necesitar una instalación nueva: su red, la seguridad de inicio de sesión, las notificaciones, los compañeros, las copias de seguridad y su marca. Cada elemento se pone en verde cuando está realmente hecho.

<!-- source-sha256: cdb8a7b1779fa81b8b542a3de04debc7ad1ffe12227c4417825f598af2af84a5 -->
