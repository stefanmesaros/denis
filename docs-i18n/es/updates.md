# Actualizaciones

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/updates.md).*

DENIS puede avisarle cuando sale una versión nueva, mostrarle qué ha cambiado e instalarla por usted: **ahora o a la
hora que elija**, con una copia de seguridad previa y sin tocar sus datos. **Las actualizaciones de seguridad se
instalan solas** (activado de forma predeterminada en una instalación nueva desde la 4.2, un solo interruptor para
desactivarlo): consulte [Actualizaciones de seguridad automáticas](#actualizaciones-de-seguridad-automáticas).

## Cómo funciona para usted

1. Cada pocas horas DENIS pregunta a GitHub si existe una **versión publicada** más nueva. Si la hay, aparece una barra
   bajo la cabecera: *«DENIS 4.11.0 está disponible. Novedades»* (todos la ven; solo los administradores pueden instalar).
2. **Novedades** abre el registro de cambios y sus opciones:
   * **Instalar ahora**: una lista de progreso muestra cada paso; la página se recarga con la versión nueva.
   * **Programar**: elija una hora (por ejemplo, esta noche a las 03:00); DENIS instala entonces.
   * **Recordármelo en 3 días**, o **Omitir esta versión**.
3. **Ajustes → Sistema → Actualizaciones** muestra la versión actual, cuándo comprobó DENIS por última vez y **Buscar actualizaciones ahora**.

## Qué ocurre durante una instalación y por qué es segura

| Paso | Detalle |
|---|---|
| Verificar | La lista de sumas de comprobación de la versión debe llevar una **firma** válida de una de las [dos claves de publicación](#las-dos-claves-de-publicación) del proyecto (las claves públicas están integradas en su DENIS). Un archivo que no coincide con la suma firmada se rechaza. Una cuenta de GitHub comprometida no basta por sí sola para enviarle código. |
| Probar | Antes de sustituir nada, se pide al programa nuevo su versión; si no puede ejecutarse en esta máquina, la actualización se detiene sin cambiar nada. |
| Copiar | **Desde la 4.6.0, en SQLite la copia forma parte de la migración:** el programa nuevo, en su primer arranque y antes de cambiar nada, escribe una copia verificada de cada base de datos que está a punto de actualizar en la carpeta `backups` (`denis-before-<version>-<time>.db`, solo para el propietario; se conservan las cinco más recientes por carpeta; los inquilinos en `backups/tenants/<id>/`). Eso cubre todas las formas de actualizar (este botón, un paquete, una imagen de contenedor, una persona que sustituye el programa), y nada puede escribirse entre la copia y la actualización. El instalador solo comprueba antes que las copias quepan y, si no, no inicia la actualización: el doble del tamaño de cada base de datos (con su registro de escritura anticipada) que actualiza el programa nuevo, sumado para todas las bases de datos cuyas copias van al mismo disco; una base de datos que el programa nuevo no actualiza no necesita espacio. El programa nuevo vuelve a comprobarlo antes de cada copia: el doble del tamaño de la base de datos, o una vez cuando una actualización instalada por la 4.5.x ya tiene una copia de esa base de datos (consulte [Espacio libre para una actualización](#espacio-libre-para-una-actualización)). Si la copia no puede hacerse al arrancar, la base de datos **no** se actualiza y el arranque falla (el programa anterior sigue abriendo el archivo intacto); `DENIS_MIGRATE_WITHOUT_COPY=1` actualiza sin la copia, por su cuenta y riesgo (Estado lo indica). En PostgreSQL el instalador sigue haciendo un `pg_dump` antes del cambio (inquilinos: un archivo cada uno al lado; si uno de ellos falla, la actualización no empieza); una actualización hecha fuera del actualizador integrado no lo hace, así que hágalo usted. Las actualizaciones instaladas por la 4.5.x hacían la copia en el programa antiguo, como antes. |
| Cambiar | El programa antiguo se conserva como `denis.previous`, el nuevo ocupa su lugar y DENIS se reinicia **en el mismo sitio** (mismo proceso, mismos argumentos). |
| Confirmar | La actualización se da por hecha cuando la versión nueva lleva al menos un minuto en ejecución **y** sus partes obligatorias funcionan (consulte [Cómo se confirma una actualización](#cómo-se-confirma-una-actualización)); el tiempo por sí solo no la confirma. Hasta entonces (como máximo unos once minutos después de que la versión nueva haya terminado de arrancar) DENIS no inicia ninguna respuesta automática por sí mismo; consulte [Nunca en mitad de una acción de aplicación](#nunca-en-mitad-de-una-acción-de-aplicación). Si la versión nueva no arranca dos veces, **la versión anterior vuelve automáticamente**. Desde la 4.6.0 la base de datos se restaura desde su copia solo cuando la versión anterior no puede usar la actualizada ([Volver atrás sin restaurar](#volver-atrás-sin-restaurar-desde-la-460)); la consola le dice qué ha pasado. |

### Dos firmas (4.11.0)

Desde la 4.11.0 una versión lleva **dos** firmas en su lista de sumas de comprobación: la firma Ed25519 del proceso de
publicación (`SHA256SUMS.sig`) y una poscuántica, **SLH-DSA-SHA2-256s** (FIPS 205; `SHA256SUMS.sig2`), que el creador
de DENIS añade en una máquina propia después de compilar la versión. Las listas firmadas y la lista de versiones de
usedenis.com reciben una copia con ambas (`lists-v2.json`, `latest-v2.json`).

* **En la 4.11.0 decide la primera firma, como antes.** DENIS comprueba la segunda de cada versión que instala y dice
  el resultado: en *Ajustes → Sistema → Actualizaciones*, en el registro y en `GET /api/update` (`second_signature`:
  `good`, `missing`, `unread` o `bad`). Una versión que aún no la tiene, o cuya segunda firma no se verifica, se
  instala igualmente. Si DENIS dice que una no se verificó, avise por favor al proyecto DENIS.
* La 4.11.0 comprueba la primera firma de las listas y de la lista de versiones, y no lee las copias con ambas.
* **Una versión posterior exigirá ambas**, de modo que ni un secreto de compilación filtrado ni la ruptura de un
  algoritmo basten para darle un programa. Está previsto para la 4.11.1.
* **El instalador informa de la segunda firma y nunca la exige**, y solo la comprueba cuando la máquina tiene OpenSSL
  3.5 o posterior (las anteriores no conocen el algoritmo). Por eso instalar a mano siempre sigue siendo posible.
* Mientras a la versión más reciente le falta aún alguno de sus archivos, la comprobación de actualizaciones ofrece la
  última completa anterior, de modo que una versión que se está terminando no retiene la que usted puede instalar.
* DENIS 4.10 y anteriores comprueban solo la primera firma y se actualizan a la 4.11.0 como siempre.
* **Una copia propia de los archivos de la versión** (un espejo dentro de su red) no necesita nada nuevo para la
  4.11.0. Añada `SHA256SUMS.sig2`, `lists-v2.json` y `latest-v2.json` antes de instalar una versión que los exija.

### Las dos claves de publicación

Desde la 4.10.1 un DENIS acepta una firma de cualquiera de las dos claves integradas en él. La **clave principal**
firma todas las versiones. La **clave de reserva** no firma nada mientras la clave principal está a salvo; su mitad
privada se guarda sin conexión. Si alguna vez se pierde o se filtra la clave principal, la siguiente versión se firma
con la clave de reserva y se instala como cualquier otra, y ya no acepta la clave principal antigua. Todo lo que esta
documentación dice de «la clave de publicación» vale para las dos: el botón de actualización, las actualizaciones
automáticas, el servidor alternativo, los agentes remotos, las listas firmadas y el instalador. Un DENIS anterior a la
4.10.1 conoce solo la clave principal y entonces habría que actualizarlo a mano con el instalador. Las claves que
firman las licencias son otras.

La actualización no cambia sus datos: la versión nueva migra la base de datos hacia delante exactamente igual que en
cualquier actualización manual, después de que exista la copia. Solo se ofrecen versiones más nuevas; nunca se instala
una versión anterior.

## Cuando no es posible una reversión automática

### Volver atrás sin restaurar (desde la 4.6.0)

Cada base de datos lleva un **suelo de compatibilidad**: el DENIS más antiguo que todavía puede usarla (la fila de ajustes
`schema.min_reader`, por ejemplo `{"schema": 65, "version": "4.6.0"}`). La mayoría de los cambios de formato solo añaden
cosas (una tabla, una columna con valor predeterminado) que un DENIS más antiguo simplemente no mira; esos dejan el
suelo donde está. Solo lo sube un cambio que un DENIS más antiguo leería mal, y las notas de la versión lo dicen cuando
una versión lo hace. Un DENIS igual o superior al suelo abre una base de datos aunque su número de formato sea más
nuevo que el propio: no se migra nada, no se cambia el número, un aviso en el registro lo indica y `GET /api/health`
muestra el formato de la base de datos, el del programa y el suelo (campo `ha.schema`).

Así, cuando una actualización no subió el suelo y la versión nueva tiene que volver atrás, **solo se cambia el programa:
no se restaura nada y no se pierde nada de lo registrado desde la actualización** (alertas, ajustes, el registro de los
bloqueos que siguen en los dispositivos). Cuando sí subió el suelo, se restaura como antes la copia hecha antes de la
actualización; todo lo registrado después de esa copia no está en la base de datos restaurada. La decisión se toma por
base de datos (la principal y la de cada inquilino), y la nota de reversión dice de cada una si se conservó o se
restauró. Mientras una actualización no está confirmada, el estado de actualización de la API dice cuál sería
(`rollback_kind`: `swap`, `restore` con `copy_at`, la hora de la copia, o `manual`; el cuadro de actualización de la
consola todavía no lo muestra en la 4.6.0).

En la 4.7.0, dos tipos de datos suben el suelo en la misma transacción que los escribe (nada más de la 4.7.0 lo hace):
un secreto de cliente de inicio de sesión único sellado, y una lista de amenazas puesta en prueba (un DENIS más antiguo
no conoce ninguna prueba y dejaría que esa lista bloqueara por sí sola cada coincidencia). Una base de datos que no
tiene ninguno de los dos conserva su suelo, y la 4.6.x sigue usándola en SQLite; una que tiene cualquiera de los dos se
restaura desde la copia cuando la actualización vuelve atrás. Sin restaurar: detenga DENIS y ejecute
`denis secrets undo-v77` ([Operaciones](operations.md#volver-atrás-de-la-v77)).

La 4.10.0 no sube el suelo, pero una versión anterior rechaza los códigos de recuperación de la aplicación de
autenticación que la 4.10.0 convirtió o creó (el inicio de sesión con la propia aplicación no se ve afectado):
[Códigos de recuperación después de volver atrás](operations.md#códigos-de-recuperación-después-de-volver-atrás-4100).

Límites, dichos claramente:

* Esto funciona entre dos versiones que conocen el suelo: **4.6.0 y posteriores, en SQLite**. Volver de la 4.6.0 a la
  4.5.x funciona como antes (se restaura la copia), porque la 4.5.x rechaza cualquier número de formato más nuevo. La
  primera actualización que puede volver atrás sin restaurar es de la 4.6.0 a la versión siguiente.
* **PostgreSQL:** sin cambios en la 4.6.0. El suelo se registra y un programa por debajo de él se rechaza con un mensaje
  que nombra la versión necesaria, pero un programa más antiguo sigue rechazando un número de esquema más nuevo, y **no
  hay retorno automático tras un cambio de esquema** (consulte el primer punto de abajo).
* Que un DENIS más antiguo funcione sobre una base de datos aditiva más nueva está **probado con pruebas automatizadas**
  (la lista completa de contratos del almacén se ejecuta contra una base de datos así), todavía no en una instalación
  real: el primer caso real es la 4.6.0 y la versión siguiente.

### Cuando no puede volver atrás por sí mismo

Los arranques se cuentan una vez que el programa nuevo ha leído sus opciones, tomado su bloqueo y encontrado sus
datos. Una versión que falla antes de eso (por ejemplo, rechaza una opción que usted usa) no se cuenta: vuelva a poner
a mano el programa antiguo.

Tras un cambio, el programa nuevo debe ejecutarse al menos un minuto y demostrar que funciona (consulte más abajo). Si
no arranca dos veces, el tercer arranque restaura el programa anterior (y, en SQLite, la base de datos previa a la
actualización cuando su formato había cambiado). Desde la 4.6.1 un arranque cuenta como arranque fallido solo dentro de
las 24 horas siguientes a la instalación, y no mientras un agente está en ejecución y espera a su maestro (estado
*confirmado a la espera del maestro*): los reinicios tras un corte de energía o un reinicio durante una caída larga ya
no traen de vuelta la versión anterior. Una versión juzgada degradada (consulte
[Cómo se confirma una actualización](#cómo-se-confirma-una-actualización)) sigue volviendo atrás en su siguiente arranque.
Desde la 4.5.0 dos casos (y desde la 4.5.2 un tercero, el último de esta lista) se rechazan en lugar de quedar a
medias, y el programa nuevo sigue arrancando:

* **PostgreSQL, se migró el esquema.** El programa antiguo rechaza un esquema más nuevo que él mismo (también en la
  4.6.0, diga lo que diga el suelo de compatibilidad: PostgreSQL todavía no usa el suelo), así que restaurarlo dejaría
  a ambos nodos sin poder arrancar. DENIS registra la versión de esquema anterior a la actualización y la que encontró
  el programa nuevo tras abrir la base de datos; cuando difieren, no restaura el programa antiguo. La nota (en el
  cuadro de actualización de la consola y en el registro en cada arranque) nombra ambas versiones y el volcado previo
  a la actualización. Para volver atrás a mano: detenga DENIS en ambos nodos, restaure ese volcado con `pg_restore
  --clean` y luego inicie la versión anterior. El volcado contiene el esquema principal y el esquema de control. Desde
  la 4.10.1 cada esquema de inquilino tiene un archivo propio al lado, en la carpeta
  `denis-before-<version>-<time>.db.tenants` (de la 4.5 a la 4.10.0 estaban en el propio volcado). Con inquilinos,
  restaure en una base de datos nueva y vacía: primero el volcado como el usuario con el que se conecta DENIS, después
  cada `t_<id>.dump` como administrador de la base de datos con `pg_restore --dbname=<new database>`: sus tablas
  pertenecen al rol del inquilino, que debe existir (en el mismo servidor existe). Una versión nueva que falla antes
  de abrir la base de datos se revierte como antes.
* **Falta `denis.previous`.** No se cambia nada (tampoco la base de datos), y la nota lo dice.
* **No se puede hacer una copia de restauración o no supera la comprobación** (sin espacio, copia de seguridad dañada,
  falta la copia de una base de datos cuyo formato cambió). Desde la 4.5.2 la copia de restauración de cada base de
  datos (la predeterminada y la de cada inquilino) se escribe junto a la base de datos, se sincroniza y se comprueba
  con la verificación de integridad de SQLite *antes* de cambiar nada; si alguna falla, no se cambia nada, el programa
  no se restaura y la nota nombra la base de datos. Desde la 4.10.1 un motivo que puede pasar (falta de espacio, una
  base de datos en la que escribe otro programa) no es definitivo: los siguientes arranques lo intentan de nuevo,
  cinco veces en total.

Cuando las copias están listas, el marcador se reescribe como «restaurando» y se restaura el programa; después cada base
de datos se cambia con un solo cambio de nombre (la sustituida, con su registro de escritura anticipada, queda a su lado
como `...failed-<time>`; la base de datos restaurada nunca se encuentra con el registro antiguo). La reversión se da por
hecha, y el marcador se elimina, solo cuando todas las bases de datos están confirmadas de vuelta. Desde la 4.6.1 la
nota y el registro que impide que una actualización automática vuelva a instalar la misma versión se escriben (y se
sincronizan) antes de eliminar el marcador, y el instalador sincroniza el programa nuevo y `denis.previous` en el disco
antes de cambiar, de modo que un corte de energía en el peor momento no puede dejar un archivo de programa vacío. Si se
interrumpe, o no se puede cambiar un inquilino, el marcador permanece y el siguiente arranque termina la restauración; la
nota dice qué sigue pendiente. El marcador también registra qué bases de datos pretende restaurar la reversión y el
formato que tenía cada una entonces, y el reintento se atiene a eso:

* Una base de datos se restaura solo si sigue en el formato que tenía cuando empezó la reversión. Una que ha avanzado
  desde entonces (un programa más nuevo la migró) nunca se sustituye por la copia anterior a la actualización.
* Una base de datos ausente se restaura solo si la propia reversión la había apartado, lo cual prueba el archivo apartado
  (el marcador nombra el archivo bajo el que se aparta la base de datos antes del cambio de nombre, y el reintento
  restaura una base de datos ausente solo cuando ese archivo existe y es exactamente el previsto); un inquilino
  eliminado, o una base de datos que desapareció por otro motivo, sigue ausente y la nota lo dice, con la copia desde la
  que restaurarla a mano.
* Una reversión que empieza toma solo una base de datos que la actualización migró: su formato debe ser superior al de
  antes de la actualización y no superior al que escribe el programa que se está revirtiendo. Una más antigua, o una que
  migró un programa posterior, se deja exactamente como está y la nota lo dice. Inmediatamente antes de apartar una base
  de datos se comprueba una vez más (formato e identidad del archivo); una base de datos que cambió desde el plan se deja
  intacta.
* El programa antiguo se inicia solo después de verificar el cambio: el marcador registra el hash de `denis.previous`, y
  el archivo en la ruta del programa debe tenerlo. A un cambio fallido (incluso junto con una escritura fallida del
  marcador) nunca le sigue un arranque del programa que se acaba de revertir, y la sola ausencia de `denis.previous` no
  prueba que el programa antiguo esté en su sitio; el siguiente arranque lo vuelve a intentar.
* Solo el programa que se revirtió y la versión a la que se revirtió terminan una reversión. Cuando se está ejecutando
  una tercera versión (una actualización de paquete o de imagen hecha entre medias), el marcador se descarta con una nota
  y las bases de datos se quedan como están; las copias hechas antes de la actualización permanecen en la carpeta de
  copias.
* Si el programa nuevo sigue siendo el que está en su sitio (no se pudo restaurar el antiguo, por ejemplo por un disco
  lleno), sigue en ejecución en lugar de reiniciarse; tras el tercer arranque fallido la reversión se abandona con una
  nota, como una reversión sin `denis.previous`.
* **Cuando una base de datos no ha vuelto tras una reversión** (4.11.0). Una base de datos que se apartó y cuya copia aún
  no se pudo poner en su sitio (un disco lleno, una copia que ya no está) detiene todo arranque, también cuando es la base
  de datos de un solo inquilino: DENIS crearía allí una vacía. La nota nombra el sitio y el archivo con el que se conserva
  la base de datos más nueva (`...failed-<time>`). Elimine la causa (libere espacio, vuelva a poner la copia donde la nota
  la nombra) e inicie DENIS: la reversión continúa. Si la copia se ha perdido definitivamente, detenga DENIS y, o bien
  ponga otra copia hecha por la versión anterior en el sitio de la base de datos, o bien siga con la versión más nueva:
  devuelva su nombre al archivo conservado (y a su archivo `-wal`, si lo hay) e instale de nuevo el programa de la versión
  más nueva.
* **Revertir a una versión anterior a la 4.5.2.** Esos programas no conocen el marcador «restaurando» y lo eliminan en su
  primer arranque. Una base de datos que no se pudo devolver (la nota la nombra junto con su copia) no se reintenta
  entonces: restáurela a mano desde la copia nombrada en la nota antes de iniciar el programa antiguo.

En ambos casos la actualización deja de contar para los arranques siguientes; cuando la versión se confirma, la nota
desaparece. Un nodo de un par que vuelve como en espera tras una actualización se confirma cuando responde su
respondedor de estado (tras al menos un minuto), así que los reinicios mientras lidera el otro nodo ya no revierten una
versión que funciona.

**Qué comprueba y comunica una reversión (4.5.3).**

* *Una lectura por base de datos.* La reversión lee cada archivo de base de datos una vez (dispositivo e inodo, tamaño,
  hora de modificación y `user_version` de SQLite, tomados juntos) y decide si es apto, hace la copia de restauración,
  escribe su plan en el marcador e, inmediatamente antes del cambio, compara con esa misma instantánea. Un archivo que
  haya ocupado la ruta desde entonces (otro programa, una actualización de paquete, una restauración a mano) es una
  instantánea distinta y se deja intacto, conservando el marcador. Tras el cambio de nombre, el archivo bajo el nombre
  apartado se compara una vez más; si se coló un archivo distinto, se devuelve. Una base de datos vista como ausente se
  restaura solo con la prueba del archivo apartado de la propia reversión, y solo mientras la ruta siga vacía. Lo que
  queda es el tiempo entre dos llamadas al sistema (el propio cambio de nombre no puede hacerse condicional); no ejecute
  otro programa sobre el directorio de datos mientras hay una reversión en curso.
* *El programa antiguo es el registrado.* La instalación registra el SHA-256 del programa que conservó como
  `denis.previous`; la reversión rechaza un `denis.previous` con otro hash, y uno idéntico al programa en ejecución (no
  hay a qué volver). La suma registrada nunca se sustituye por una lectura más reciente, tampoco en una reversión
  reanudada. El programa se vuelve a calcular justo antes de iniciarlo y debe seguir siendo el verificado.
* *El programa y las bases de datos se comunican por separado.* La nota dice que el programa se restauró y, por separado,
  qué bases de datos se restauraron, y enumera las que la reversión no tocó porque no pudo probar que fueran de la
  actualización (`DATABASES LEFT FOR MANUAL RESTORATION`, cada una con su copia). La lista se guarda también en
  `update-manual-restore.txt` en la carpeta de copias. Restáurelas a mano con DENIS detenido.
* *Límite.* Un DENIS anterior a la 4.5.2 no conoce un plan en el marcador y descarta el marcador en su primer arranque
  (consulte más arriba). Revertir a uno de ellos requiere el procedimiento de restauración manual.

### Cómo se confirma una actualización

Desde la 4.5.3 el temporizador de un minuto es solo un mínimo. El marcador de una actualización se elimina (la
actualización queda confirmada) cuando la versión en ejecución ha demostrado que sus partes obligatorias funcionan:

| Modo | Se confirma cuando |
|---|---|
| Recolector (consola) | la consola responde a una petición en su propia dirección (desde la 4.10.1; hasta entonces bastaba un puerto abierto) con una respuesta HTTP completa, por HTTPS cuando la sirve (desde la 4.11.0; una conexión que solo se cierra no es una respuesta), la base de datos acepta una escritura y la captura no está caída en todas las interfaces. Una red silenciosa está sana: no se mira ningún recuento de tráfico. |
| En espera de un par | responde el respondedor de estado. |
| Agente | el primer informe se entregó al maestro. |

* **Un maestro al que no se puede llegar** (conexión rechazada, tiempo de espera agotado, sin ruta: una caída de la WAN)
  no es culpa de la versión nueva. El estado del agente es **confirmado a la espera del maestro** (campo `update` de
  `/api/health`, la nota de la consola y `update-status.json` en la carpeta de copias). El marcador permanece, **no se
  revierte nada** por mucho que dure la caída, y la versión se confirma con el primer informe entregado. Desde la 4.6.1 un
  reinicio del agente en este estado (un corte de energía, un reinicio) tampoco cuenta como arranque fallido. (Mejor
  estimación: desde el agente, DENIS no puede saber si el maestro está caído por un motivo propio; trata todos los fallos de
  transporte por igual.) Un maestro que respondió y rechazó el informe (un lote rechazado, HTTP 500, un token rechazado)
  es un envío fallido: degradado.
* **Degradado** es una parte obligatoria que falló después del primer minuto, o una que sigue sin estar lista tras diez
  minutos. La nota de la consola, el registro y el campo de estado `update: degraded` dicen cuál. Con el retorno
  automático **activado** (el predeterminado), la actualización se trata entonces como un arranque fallido: DENIS se
  reinicia una vez y la protección de arranque restaura la versión anterior. Con `--auto-rollback off` no se reinicia ni
  se restaura nada; decida a mano si volver atrás (la nota indica los pasos). Una versión que se recupera más tarde se
  confirma.
* La confirmación está ligada a la actualización para la que se inició (ambas versiones y las sumas registradas del
  programa antiguo y del nuevo); nunca elimina el marcador de otra actualización. Un marcador que está ahí y no se
  puede leer no se toma por una actualización terminada (4.11.0): se queda y se vuelve a mirar. Un estado que no se
  pudo escribir en `update-status.json` se escribe la próxima vez que se mira.
* **Hasta la confirmación, DENIS no inicia ninguna respuesta automática por sí mismo** (retención (b), consulte
  [Nunca en mitad de una acción de aplicación](#nunca-en-mitad-de-una-acción-de-aplicación)); las liberaciones y los
  vencimientos se ejecutan, y una persona puede seguir bloqueando salvo que volver atrás desde la actualización vaya a
  restaurar la base de datos desde su copia (entonces un bloqueo nuevo a mano también espera, desde la 4.6.1). La
  retención termina con la confirmación o, como muy tarde, once minutos después de que empezara la confirmación (los diez
  minutos del plazo más un margen). Esos minutos se cuentan desde el momento en que la versión nueva ha terminado de
  arrancar (sus bases de datos copiadas y actualizadas, todos los inquilinos cargados), el mismo momento desde el que se
  cuenta el plazo de diez minutos: hasta la revisión de la 4.6.0 la retención se contaba desde el inicio del proceso, así
  que un arranque de más de un minuto (bases de datos grandes que copiar y actualizar) terminaba la retención antes del
  plazo, mientras la versión aún podía revertirse y su base de datos restaurarse desde la copia, lo que perdería el
  registro de una respuesta iniciada entre medias. Una versión que nunca llega tan lejos (un arranque que se cuelga)
  termina la retención 30 minutos después de su inicio.

### Espacio libre para una actualización

Cada base de datos que una actualización modifica se copia antes (en SQLite, consulte *Copiar* más arriba). Antes de
cambiar, el instalador pide que haya libre **el doble** del tamaño de cada una de esas bases de datos y de su registro de
escritura anticipada (el archivo `-wal` que tiene al lado), sumado para todas las bases de datos cuyas copias van al
mismo disco; una base de datos cuyo formato el programa nuevo no cambia no necesita espacio (el programa nuevo dice a
qué formato actualiza). El doble, porque la copia de una base de datos en la que todavía se escribe puede crecer mientras
se hace, y el disco debe seguir teniendo después espacio para la propia base de datos.

En su primer arranque el programa nuevo vuelve a comprobarlo, base de datos por base de datos: el doble del tamaño, o
**una vez** cuando la actualización en curso la instaló DENIS 4.5.x y su instalador ya tiene una copia completa de
exactamente esta base de datos en su formato actual. Motivo: un instalador 4.5.x hacía esa copia antes del cambio sin
comprobar el espacio, así que un disco con entre una y tres veces la base de datos libre haría fallar de otro modo cada
arranque de la versión nueva, y la protección de arranque restauraría la 4.5.x. Con la regla de una vez, la copia que
hace este arranque todavía tiene sitio; si el disco se llena durante la copia, la copia se elimina y la base de datos no
se actualiza (falla de forma segura). (Verificado por las pruebas de esta compilación, con un espacio libre simulado.)

### Desactivar el retorno automático

Algunos operadores quieren restaurar a mano. `denis run --auto-rollback off` (también `denis agent`; variable de entorno
`DENIS_AUTO_ROLLBACK=off`) desactiva el retorno automático a la versión anterior. **El valor predeterminado es activado**
(las instalaciones desatendidas dependen de él). Desactivado: cuando una versión recién instalada no arranca dos veces,
no se restaura nada ni se inicia ningún programa antiguo; el marcador de actualización se queda exactamente como lo
escribió la instalación, el registro y la consola muestran una nota (en cada arranque) con los pasos para volver atrás a
mano (detener DENIS, volver a poner `denis.previous` como programa, restaurar la copia de la base de datos, que la nota
nombra), y la versión nueva sigue arrancando. Una reversión que ya ha empezado se termina de todos modos, para que
ninguna base de datos quede restaurada a medias. Quite el ajuste y reinicie para dejar que DENIS vuelva atrás por sí
mismo. El ajuste se lee de la línea de órdenes o del entorno porque la protección se ejecuta antes de abrir la base de
datos.

## Actualizaciones de seguridad automáticas

**Las actualizaciones de seguridad automáticas están activadas de forma predeterminada, y puede desactivarlas:** *Ajustes
→ Sistema → Actualizaciones → Instalar automáticamente las actualizaciones de seguridad* (solo administradores, un único
ajuste para toda la instalación, auditado como `update.auto` con el valor anterior y posterior).

Las actualizaciones de seguridad son siempre gratuitas.

**Qué se instala por sí solo.** Una versión estable **de la línea de versión que se ejecuta**: en la 4.2.1, las versiones
4.2.2, 4.2.3 y así sucesivamente; en la 4.1.6, la 4.1.7. Son las versiones que llevan correcciones para la línea,
incluidas las de seguridad. **Nunca por sí solas:** una nueva versión menor o mayor (4.3.0, o una nueva versión mayor),
una versión preliminar (incluso con las preliminares activadas; una versión cuenta como tal cuando su etiqueta tiene un
`-` o GitHub la marca como preliminar), una versión que usted omitió, o una versión que hubo que revertir después de
instalarla (automáticamente o a mano). Esas se ofrecen en la barra de actualización como antes y le esperan.

**Exactamente la versión que eligió.** La instalación automática pone en su sitio la versión que escogió y nada más. Si
GitHub no puede entregar los archivos de esa versión, usedenis.com se usa solo cuando ofrece exactamente esa versión; en
caso contrario, el intento falla sin cambiar nada y se reintenta más tarde. Nunca toma en su lugar otra versión del
servidor alternativo.

**Omitir un parche.** *Omitir esta versión* en la ventana de actualización se aplica a la versión que se ofrece allí.
Cuando la barra de actualización ofrece una línea más nueva (4.3.0) y el parche de la línea en ejecución (4.2.4) es el que
se instalaría solo, ese parche no puede omitirse por sí solo: desactive las actualizaciones de seguridad automáticas, o
elija una franja diaria, para retenerlo.

**Cómo.** Exactamente los pasos de una instalación manual, sin saltarse ni debilitar ninguno: la firma de `SHA256SUMS`
debe verificarse con la clave de publicación integrada en el programa, la lista firmada debe ser la de la versión que se
instala (desde la 4.6.1 su primera línea es `# denis-release <version>`; una lista de la 4.6.1 o posterior sin esa línea,
o que nombre otra versión, se rechaza, mientras que una lista de una versión anterior, firmada antes de que existiera la
línea, todavía se acepta), el archivo debe coincidir con la suma firmada, el programa nuevo debe comunicar su versión, se
hace una copia de la base de datos, se conserva el programa antiguo, y la versión anterior vuelve sola si la nueva no
arranca. DENIS busca una versión con su comprobación periódica (cada seis horas, y de inmediato cuando activa el ajuste);
cuando la versión más reciente de GitHub es una versión menor nueva, lee la lista de versiones de GitHub para encontrar
la más reciente de la línea en ejecución (en usedenis.com solo está disponible la versión estable más reciente, así que
cuando no se puede llegar a GitHub, un parche de una línea anterior se encuentra en la siguiente comprobación que llegue a
GitHub).

**Cuándo.** De forma predeterminada, una versión apta se instala **en cuanto se encuentra**. En *Cuándo* puede elegir en
su lugar **Solo dentro de una franja horaria diaria** e indicar las horas (desde, hasta; hora local de este servidor, por
ejemplo de 2 a 5; una franja puede pasar de medianoche, de 22 a 4): una versión encontrada fuera de la franja espera a su
próxima apertura. La franja cuenta solo para las actualizaciones de seguridad automáticas. (El botón *Programar* de la
ventana de actualización, que ya existía, instala una versión ofrecida una sola vez a la hora que elija; se mantiene como
está y es la forma de fijar el momento de una versión menor nueva.) Cambiar *Cuándo* se audita como `update.auto_timing`
con el valor anterior y posterior. Un cambio del interruptor y de *Cuándo* en un mismo guardado se comprueba como un todo
y se guarda junto, o no se guarda. La noche en que empieza el horario de verano, una franja cuya hora se salta con el
cambio de reloj (de 2 a 3 en Europa central) se abre en la hora siguiente al salto; la noche en que termina, la hora
repetida es simplemente una hora más.

### Nunca en mitad de una acción de aplicación

Una actualización retiene la aplicación de dos maneras, con nombres distintos (4.6.0):

| | Retención (a): el cambio | Retención (b): sin confirmar |
|---|---|---|
| Duración | segundos: desde justo antes de sustituir el programa hasta que funciona el nuevo | minutos: desde que el instalador comprueba el espacio hasta el cambio, y en la versión nueva desde su arranque hasta que se confirma la actualización, **como máximo unos once minutos después de que haya terminado el arranque** (30 minutos tras el inicio si el arranque nunca termina) |
| Qué espera | toda escritura en un dispositivo: un bloqueo, una cuarentena, un cambio de puerto, su retirada, un vencimiento, una prórroga, *Activar puerto*, la prueba de escritura del switch | lo que DENIS inicia por sí mismo y que no sea deshacer: un bloqueo automático por una regla o por Autopilot, una prórroga automática de un bloqueo, el nuevo registro en Palo Alto. Desde la 4.6.1 también un bloqueo, cuarentena o puerto apagado **nuevo** hecho por una persona, pero solo mientras volver atrás desde la actualización restauraría la base de datos desde su copia (el estado de actualización dice `rollback_kind: restore`) |
| Qué se ejecuta siempre | las lecturas | **una liberación, un vencimiento, *Activar puerto*, una prórroga, una comprobación de un dispositivo**, y un cambio nuevo de una persona mientras volver atrás solo cambiaría el programa |
| Acciones en curso | se esperan, hasta un minuto (un bloqueo nuevo, una cuarentena o un puerto apagado a mano espera entretanto, una liberación no, 4.10.1); si no, la actualización se detiene sin cambiar nada. Una actualización automática lo intenta de nuevo a los 15 minutos, una programada 10 minutos después (tres intentos en total); una iniciada a mano se vuelve a iniciar a mano | no se esperan: solo detiene las nuevas |
| Qué ve usted | «DENIS está instalando una actualización y se reinicia en un momento» (código `updating`) | para una respuesta automática: «DENIS se actualizó hace unos minutos y todavía no ha confirmado la versión nueva. Hasta entonces no inicia respuestas por sí mismo. Una persona todavía puede aplicar esto a mano, salvo que volver atrás desde la actualización restaurase la base de datos desde su copia.» (código `update_unconfirmed`); para un cambio nuevo de una persona mientras volver atrás restauraría la copia: «... Si la actualización se revierte ahora, DENIS restaura su base de datos desde la copia hecha antes de la actualización y olvidaría este cambio mientras el dispositivo lo conserva, así que los bloqueos, las cuarentenas y los puertos apagados nuevos esperan hasta que se confirme la actualización (como máximo unos once minutos). Las liberaciones y los vencimientos se siguen ejecutando. No se cambió nada; vuelva a intentarlo tras la confirmación.» (código `update_unconfirmed_restore`) |

La retención (a) es la retención de las versiones anteriores; una liberación rechazada en esos segundos se vuelve a
ejecutar en la siguiente pasada de la tarea de vencimientos. La retención (b) existe para que una versión que no ha
demostrado que funciona no cambie su red por sí misma: si se revierte, no habrá iniciado ninguna respuesta automática.
Una respuesta automática que rechaza no se pone en cola; queda registrada como no aplicada, y la siguiente coincidencia
tras la confirmación actúa. Termina cuando se confirma la actualización, cuando ya no puede producirse un retorno
automático, o en cualquier caso unos once minutos después de que termine el arranque (30 minutos tras el inicio si nunca
termina); en los dos últimos casos Estado indica que las respuestas automáticas se reanudaron aunque la actualización no
está confirmada. `GET /api/health` muestra la retención activa (`ha.update_hold`: `swap` o `unconfirmed`), y también el
estado de actualización (`update_hold`). Ninguna de las dos retenciones afecta a las alertas ni a las notificaciones.

**Por qué el bloqueo nuevo de una persona también espera (4.6.1).** Cuando la versión nueva ha actualizado una base de
datos, volver atrás restaura esa base de datos desde la copia hecha justo antes de la actualización. Todo lo registrado
después de la copia desaparece de DENIS, pero un bloqueo, una cuarentena o un puerto apagado en esos minutos permanece en
el dispositivo: DENIS ya no lo conocería, no lo mostraría ni lo terminaría. Hasta la 4.6.0 el texto de rechazo solo
advertía de ello; desde la 4.6.1 un cambio así se rechaza sin cambiar nada (ni registro ni petición al dispositivo)
mientras esa reversión siga siendo posible, y puede volver a hacerse en cuanto se confirme la actualización. Una
liberación, un vencimiento, *Activar puerto* y una prórroga nunca se retienen: deshacer siempre debe ser posible.
Mientras volver atrás solo cambie el programa (el formato de la base de datos no cambió, o la versión anterior puede leer
la actualizada), no se pierde nada al volver atrás y el cambio de una persona se ejecuta como antes. Hay dos casos sin
cubrir: con `--auto-rollback off`, después de terminada la retención (b), una reversión iniciada a mano que restaure la
copia todavía olvida lo aplicado entre medias (compruebe después el dispositivo); y una instalación PostgreSQL cuyo
esquema cambió se restaura a mano desde su volcado (`rollback_kind: manual`), así que allí se aplica lo mismo.
(Verificado por las pruebas de esta compilación; no probado en una actualización real.)

(La 4.6.0 añade la retención (b) y sus dos clases; qué llamada de aplicación es automática y cuál es de una persona lo
decide la puerta de aplicación según quién la inició: una regla, Autopilot o una prórroga automática es automática, la
aplicación o aprobación de una persona no lo es; verificado leyendo el código de esta compilación.)

**Qué se le comunica** (la campana y sus canales de notificación según su nivel mínimo):

| Qué ha pasado | Aviso |
|---|---|
| Instalada | *Se instaló la actualización X* (informativo), con la versión anterior y «instalada automáticamente» |
| Falló antes de sustituir nada (descarga, firma, prueba del programa nuevo) | *Falló la actualización automática a X* (alta), con el motivo. No se cambió nada; se reintenta al cabo de un día |
| La versión nueva no arrancó y volvió la anterior | *La actualización X no arrancó y se revirtió* (alta); desde la 4.10.1 *La actualización X no funcionó y se revirtió* cuando arrancó y se juzgó [degradada](#cómo-se-confirma-una-actualización), con el motivo. Esa versión no se vuelve a intentar automáticamente; instálela a mano cuando se conozca la causa |
| La versión nueva no arrancó y la anterior no pudo volver | El cuadro de actualización de la consola y el registro dicen por qué (consulte [Cuando no es posible una reversión automática](#cuando-no-es-posible-una-reversión-automática)); la versión nueva sigue en ejecución |
| Una versión marcada como corrección de seguridad que no se instala por sí sola (actualizaciones automáticas desactivadas, o inicia una línea nueva) | *La actualización de seguridad X está disponible* (alta). También para una versión de seguridad de la línea en ejecución mientras la barra de actualización ofrece una línea más nueva |

**Una instalación nueva y una existente.** Una base de datos creada por DENIS 4.2 o posterior empieza con las
actualizaciones de seguridad automáticas **activadas**. Una instalación que existía antes conserva su comportamiento:
siguen **desactivadas** hasta que un administrador elija, y DENIS pregunta una vez (un aviso en la campana, una franja y
la pregunta con *Activar* y *Mantener desactivado* en *Ajustes → Sistema → Actualizaciones*). No se activa nada sin esa
elección. El valor predeterminado se decide en el primer arranque que busca actualizaciones: un programa iniciado con
`--no-update-check` no decide ni guarda nada (salvo que se indique `--auto-security-updates`), muestra las actualizaciones
de seguridad automáticas como desactivadas y no pide a sus agentes que se actualicen por ellas. Si la elección guardada no
puede leerse en un arranque (error de base de datos), no se decide ni se guarda nada y no se instala nada hasta que pueda
leerse; un valor guardado que no se entiende cuenta como desactivado hasta que un administrador vuelva a elegir.

**Mientras están desactivadas,** la página Estado muestra un aviso, «Las actualizaciones de seguridad no se aplican
automáticamente», con un enlace al ajuste; *Ocultar durante 30 días* lo oculta 30 días. También lo dice cuando están
activadas pero esta instalación no puede sustituir su propio programa (consulte los requisitos más abajo).
`--no-update-check` sigue significando que no se contacta con nada, y entonces tampoco se instala nada; el aviso no se
muestra en una compilación así.

**Versiones de seguridad.** El mantenedor marca una versión que corrige un problema de seguridad (el proceso de
publicación del mantenedor): lleva entonces un archivo `SECURITY-RELEASE`, y la consola la muestra como actualización de
seguridad. En usedenis.com la marca forma parte de la lista firmada de lo que contiene el servidor; en GitHub es la
presencia de ese archivo entre los archivos de la versión, que no se comprueba con una firma. En cualquier caso la marca
es solo una etiqueta: hace el aviso más llamativo y nunca decide qué se instala; que una versión se instale sola depende
solo de su línea de versión, y toda instalación se verifica con la clave de publicación como siempre.

**Los agentes remotos** siguen la elección del maestro mediante sus propios modos de actualización (consulte
[Actualizar los agentes remotos](#actualizar-los-agentes-remotos)): mientras no se haya guardado un modo para ellos, siguen al
maestro dentro de su línea de versión mientras las actualizaciones de seguridad automáticas estén activadas, y esperan a
que usted actúe mientras estén desactivadas.

**Para instalaciones automatizadas con scripts:** `denis run --auto-security-updates on|off` (o
`DENIS_AUTO_SECURITY_UPDATES`) fija la elección al arrancar mientras ningún administrador haya elegido en la consola: a
una instalación existente iniciada con él no se le pregunta, y un arranque posterior con el otro valor la cambia. **Una vez
que un administrador guarda la elección en la consola, prevalece la elección guardada**, como en los demás ajustes que se
conservan en la base de datos (`--update-channel` funciona igual). Sin la opción, una instalación nueva empieza con ellas
activadas y a una existente se le pregunta.

**Un par de nodos (PostgreSQL).** Solo el líder instala por sí mismo. Un nodo en espera no ejecuta el actualizador
mientras espera: conserva la versión antigua hasta que usted lo actualiza a mano (`denis update` en ese ordenador), o
hasta que se convierte en líder, cuando sigue una versión que el otro nodo ha ejecutado seis horas. Actualice el nodo
en espera poco después del líder: una versión que cambió la base de datos puede impedir que un nodo en espera más
antiguo tome el relevo. En el par se inicia como máximo una instalación automática cada seis horas, sea cual sea su
versión, y el inicio se registra con una comparación y asignación en la base de datos compartida, de modo que los dos
nodos nunca pueden iniciar una a la vez. Este orden está cubierto por pruebas; no se ha probado en un par real.

**Clientes de un MSP.** El ajuste pertenece a la instalación, como los demás ajustes de actualización (la consola de un
cliente no puede cambiarlo). Los agentes de un cliente lo siguen igual que los agentes propios de la instalación hasta que
el administrador del cliente guarde un modo en su consola; su modo guardado siempre prevalece, y la consola muestra qué
modo heredan mientras no haya ninguno guardado.

## Actualizar a la 4.11

* **Haga primero una copia de seguridad.** La base de datos recibe dos tablas nuevas (esquema 92). En SQLite la 4.6.0
  y posteriores todavía la abren ([Volver atrás sin restaurar](#volver-atrás-sin-restaurar-desde-la-460)); en
  PostgreSQL una versión más antigua la rechaza hasta que se hayan hecho los pasos de
  [Operaciones](operations.md#volver-atrás-de-la-v92).
* **MSP: primero su propia consola, después los clientes y los agentes.** Un cliente con la 4.11.0 empareja solo con
  una invitación (`dml3.`) y solo por `https://`. `denis msp customer add` crea ahora una invitación: un script que
  lea su salida encuentra otro código. Los vínculos que existen siguen funcionando ([Gestión de
  MSP](msp-management.md)).
* **Un MSP con Acceso completo puede leer los [archivos de configuración](config-files.md) guardados**, con las
  contraseñas que contienen.
* **Agentes:** actualícelos también, para que sus sitios tengan el reconocimiento de DNS y de los demás protocolos por
  el contenido y la vigilancia de los objetivos silenciosos.
* **Las puntuaciones EPSS ya no vienen con DENIS.** No hay ninguna hasta la primera descarga diaria
  ([detalles](detection-rules.md#versiones-de-software-fin-de-soporte-y-exploits-conocidos)).
* **Desactivado hasta que usted lo active:** la regla `bittorrent_use`, los [objetivos silenciosos](quiet-targets.md)
  (Experimental) y las [copias cifradas](operations.md#copia-de-seguridad-y-restauración).

## Actualizar a la 4.4

Haga una copia de la base de datos de DENIS y del archivo `secrets.key` antes de actualizar; la actualización hace también
su propia copia, pero haga la suya. En el primer arranque la 4.4 cambia en un solo paso el formato de las contraseñas y
claves almacenadas, y la 4.3 no puede leerlo, así que la forma habitual de volver (restaurar la copia que hizo la
actualización) es la segura. Las órdenes para las otras formas de volver, y el orden de los pasos para un par PostgreSQL,
están en [Alta disponibilidad](high-availability.md#actualizar-un-par-a-la-44) y
[Operaciones](operations.md); `denis secrets migrate --dry-run` muestra qué se convertiría sin hacerlo. Lea esto
antes de actualizar una instalación de producción:

* **Los secretos almacenados cambian de formato (en un solo sentido).** Cada cliente obtiene su propia clave de datos bajo
  la clave maestra; consulte [Gestión de claves](key-management.md). Rotar la clave de datos o la clave maestra,
  y guardar una copia de la clave maestra con frase de contraseña, funciona con DENIS en marcha.
* **El esquema de la base de datos pasa a la versión 60.** Un programa más antiguo rechaza una base de datos para la que no
  se ha compilado.
* **Las detecciones nuevas llegan desactivadas.** Tras la actualización, las reglas nuevas esperan en la página Reglas a
  que usted decida; nada nuevo alerta hasta que lo active ([reglas de detección](detection-rules.md)). Los
  recuentos y secuencias en sus propias reglas son Experimental y están desactivados de forma predeterminada.
* **Las licencias cuentan los dispositivos vistos en los últimos 30 días**, en los niveles DENIS 500, DENIS 5000 y DENIS
  20000 ([Licencias](licensing.md)).
* **La gestión de MSP ya no está marcada como Experimental.** Las reglas que le envía un MSP están *no permitidas*
  hasta que cambie el ajuste (las otras opciones son *preguntarme* y *aceptar las reglas nuevas enseguida*; llegan
  desactivadas) ([Gestión de MSP](msp-management.md)).
* **Las listas incluidas pueden actualizarse solas; esto está desactivado de forma predeterminada.** Las listas de abuse.ch
  usan las interfaces actuales de ThreatFox y URLhaus con su Auth-Key.
* **Las alertas y los avisos pasan por una cola duradera.** Un receptor caído, un reinicio o una conmutación por error ya no
  pierden un mensaje; puede llegar dos veces, nunca cero veces ([Alta disponibilidad](high-availability.md#la-entrega-es-al-menos-una-vez-no-exactamente-una-vez)).
* **Los espacios de direcciones los declara usted.** Nada cambia hasta que los declare en *Ajustes → Captura*
  ([conceptos](concepts.md#qué-es-un-dispositivo-sitio-vlan-mac)).

## Límites conocidos en la 4.4.0

Lo que la 4.4.0 no hace, o no ha demostrado, para que nada de esto le sorprenda:

* **PostgreSQL y la alta disponibilidad son Experimental.** El par, la barrera de escritura y los inquilinos en PostgreSQL
  se probaron con PostgreSQL 16 en contenedores, con dos procesos en una máquina y en un laboratorio local de fallos. No se
  ejecutaron en un servicio PostgreSQL gestionado, ni durante muchas horas, y no se midió nada con 10, 50 o 100
  inquilinos. Dos escenarios de laboratorio (un enlace medio abierto a la base de datos) están corregidos pero aún sin
  confirmar en el laboratorio ([detalles](high-availability.md#en-qué-punto-estamos)).
* **Los conectores nuevos son Experimental:** TP-Link Omada, MikroTik Wi-Fi y Cisco Catalyst 9800 no se probaron en equipo
  real en la 4.4.0. Desde la 4.4.2 TP-Link Omada está verificado en un controlador real y no lleva etiqueta. Azure sigue
  siendo Experimental. El bloqueo Wi-Fi de UniFi, los cortafuegos Cisco FDM y FMC (virtuales) y AWS se probaron en un
  laboratorio y no llevan etiqueta ([validación](nac/validation.md)). Hyper-V y NSX son de solo lectura.
* **Tres detecciones nuevas son Experimental** (envenenamiento de nombres y redes industriales), igual que los recuentos y
  secuencias en sus propias reglas.
* **La división de una dirección de hardware** la confirma un administrador; las alertas, líneas base y flujos por
  dispositivo dividido todavía no están hechos.
* **Dimensionamiento:** todavía no hay una tabla de dimensionamiento medida; cualquier cifra es una estimación.
* **La página de inicio** no ha sido cronometrada por evaluadores externos, así que no se afirma cuánto tarda.

## Actualizar a la 4.3

DENIS hace antes la copia habitual y migra la base de datos hacia delante cuando arranca; una base de datos actualizada por
la 4.3 puede no abrirse con un programa más antiguo, así que, para volver atrás, restaure la copia que hizo la
actualización. Lea esto antes de actualizar una instalación de producción:

* **Los administradores limitados a algunos sitios pasan a ser administradores de sitio.** Antes de la 4.3, el acceso a
  sitios de un administrador no cambiaba nada. Desde el primer arranque de la 4.3, un administrador con *solo lectura* o
  *sin acceso* en un sitio es un **administrador de sitio**: gestiona solo los sitios que puede cambiar, y ya no ve
  *Usuarios*, *Registro de auditoría* ni los ajustes de toda la instalación. Ocurre automáticamente. La página *Usuarios*
  marca esas cuentas como *solo sus sitios*, y Estado las nombra durante 30 días. Siempre queda al menos un administrador
  de toda la instalación: si todos los administradores activos se hubieran convertido en administradores de sitio, el más
  antiguo conserva toda la instalación (se eliminan sus límites y el registro de auditoría lo dice). Si alguna vez se queda
  sin ninguno (una copia restaurada, una edición de la base de datos), Estado avisa, y en el servidor
  `denis user sites-clear <name>` elimina los límites de sitio de una cuenta
  ([detalles](tour.md#usuarios-administradores), [orden](deployment.md#usuarios-y-roles)). Revise la página
  *Usuarios* tras la actualización.
* **La lectura de los clientes de un controlador está activada solo para los conectores nuevos.** Un conector UniFi o
  Meraki nuevo lee los clientes que ve su controlador (solo lectura) y los muestra en el mapa. Un conector UniFi creado
  antes de la 4.3 no lee nada hasta que un administrador marque *Leer los clientes que ve este controlador* en los ajustes
  del conector ([UniFi](nac/unifi.md#visibilidad-de-clientes-solo-lectura-43), [Meraki](nac/meraki.md#visibilidad-de-clientes-solo-lectura-43-experimental)).
* **La lista de dominios maliciosos conocidos necesita una clave gratuita de abuse.ch.** ThreatFox ahora incluye también
  dominios de malware, y abuse.ch pide una Auth-Key para esas descargas. Cree una en su cuenta de abuse.ch y péguela en
  *Ajustes → Datos → Fuentes de listas de amenazas*; se guarda cifrada y no vuelve a mostrarse. Sin clave, ThreatFox no se
  descarga (las listas que ya tiene se conservan) y el cuadro lo dice. Las demás listas no necesitan clave.
* **El contacto con un nodo de salida de Tor es ahora una alerta propia**, `anonymizer_contact` (media), y ya no un
  `threat_list_match`. Una excepción que hiciera para la alerta antigua no cubre la nueva.
* **Los tokens de API conservan lo que tenían.** Un token creado antes de la 4.3 conserva todas las áreas que permite su
  rol. Restrínjalo en *Usuarios → Tokens de API* si quiere; los tokens nuevos se limitan a las áreas que marque y caducan a
  los 90 días salvo que elija otra cosa ([API](api.md#tokens-de-api-para-scripts-e-integraciones)).
* **El menú Red cambió.** *Topología*, *Switches* y los conectores son ahora *Red → Mapa*, *Equipos*, *Respuesta* y
  *Configuración*; las direcciones antiguas siguen abriendo la página correcta. *Ajustes → Red* es *Ajustes → Captura*, y
  *Ajustes → Aplicación* es *Ajustes → Política de respuesta*.
* **La importación CSV comprueba el acceso a sitios.** Cada fila de una importación se comprueba con los sitios que puede
  cambiar la cuenta que importa.
* **Las detecciones nuevas aprenden primero.** Varias de las 40 detecciones nuevas aprenden qué es normal durante un día
  antes de alertar, y algunas necesitan algo además de la regla (análisis de tráfico, DNS pasivo, un puerto espejo, un
  horario): consulte [las reglas añadidas en la 4.3](detection-rules.md#las-reglas-añadidas-en-la-43-de-un-vistazo).

## Límites conocidos en la 4.3.0

Lo que la 4.3.0 no hacía o no había demostrado. Versiones posteriores cambiaron varias de estas cosas (el conector
Cisco Catalyst 9800 y los espacios de direcciones declarados llegaron con la 4.4, por ejemplo); la página de cada
función dice lo que vale ahora.

* **No está en la 4.3.0:** Cisco Catalyst 9800 y otros controladores inalámbricos (solo se leen UniFi y Meraki); espacios
  de direcciones y VRF (la misma dirección en dos dominios de enrutamiento: *Redes separadas* cubre solo las interfaces de
  captura, y una dirección de hardware vista en dos redes se marca, no se divide); la ficha de capa 2 en el panel de un
  dispositivo.
* **Meraki es de solo lectura y solo se ha probado contra un simulador.** Su lectura de clientes está marcada como
  *Experimental*. De UniFi, la dirección de hardware del cliente y su indicador de cableado o inalámbrico se comprobaron en
  un controlador real; los campos de punto de acceso, SSID, VLAN, señal, switch y puerto no.
* **El control SNMP genérico es Experimental.** Cualquier switch gestionado puede leerse con SNMP estándar; apagar un
  puerto y moverlo a la VLAN de cuarentena en un switch que no sea un Cisco Catalyst están desactivados de forma
  predeterminada, necesitan antes una prueba de escritura y solo se han probado contra switches simulados. Ningún modelo
  de switch está validado.
* **La validación de la aplicación no cambia:** lo que se probó en equipo real está en la
  [página de validación](nac/validation.md); todos los demás conectores son Experimental.
* **PostgreSQL:** el código PostgreSQL de la 4.3 (las tablas y ajustes nuevos en una base de datos compartida) está
  compilado y revisado, todavía no ejecutado contra una base de datos de producción. Pruebe la 4.3.0 en un par de pruebas
  antes que en uno de producción ([Alta disponibilidad](high-availability.md)).
* **Lo que DENIS no puede ver** no recibe en esta versión los contadores de captura de los sitios remotos; para ellos dice
  *no medido* ([detalles](visibility.md#sitios-remotos)).
* **Los administradores de sitio** no añaden ni editan equipos en la consola, y no pueden cambiar los ajustes de toda la
  instalación.
* **Detecciones:** la lista de puertos de las herramientas de acceso remoto no se contrastó con la documentación de los
  fabricantes; la regla industrial fuera de horario no hace nada hasta que se fija un horario; no se ven las cargas
  S7comm-plus (TIA Portal).

## Requisitos y límites

* El programa debe estar en una carpeta en la que pueda escribir el usuario de DENIS. `install.sh` lo deja preparado: el
  programa vive en `/usr/local/lib/denis/denis` (propiedad del usuario `denis`, con un enlace simbólico práctico en
  `/usr/local/bin/denis`), y `ReadWritePaths` de la unidad systemd permite escribir allí y en ningún otro sitio. Eso es lo
  que hace posible la actualización con un clic de arriba con `ProtectSystem=strict`. Una instalación anterior a esta
  disposición (el programa directamente en `/usr/local/bin/denis`, propiedad de root) todavía no puede actualizarse sola:
  la consola lo dice y enlaza la versión para una actualización manual; ejecute `sudo bash install.sh` **una vez** para
  pasarla a la disposición nueva (consulte
  [Implementación](deployment.md#instalación-en-un-servidor-linux-un-servicio-permanente)); toda actualización
  posterior es de un clic.
* Una instalación PostgreSQL (la compilación `denis-pg-*` de una versión, para alta disponibilidad, desde la 4.2.1) se
  actualiza al archivo `denis-pg-*` de la versión nueva, verificado con la misma lista firmada, y nunca a la compilación
  estándar: el nombre del archivo lleva la variante. `denis --version` muestra `(postgresql)` para ella. Una instalación
  estándar nunca elige el archivo PostgreSQL. Un programa PostgreSQL que usted haya compilado a partir del código 4.2.1 en
  otra plataforma que Linux estático no tiene archivo de versión y no recibe ofertas de actualización (la consola lo dice y
  remite a `install.sh --postgres`). **Una instalación PostgreSQL compilada a mano a partir de la 4.2.0 o anterior no debe
  usar el botón Actualizar de la consola:** ese programa antiguo no conoce la variante, tomaría la compilación estándar de
  la versión nueva y luego rechazaría `--database-url` hasta que la protección de arranque la revierta. Cambie una vez con
  `sudo bash install.sh --postgres`; toda actualización posterior puede ser de un clic. La compilación PostgreSQL hace una
  copia de la base de datos con `pg_dump` antes de actualizarse: sin ese programa (el cliente PostgreSQL de la versión de
  su servidor) la consola lo dice y no ofrece la actualización.
* Una compilación sin clave de publicación (una que usted compiló antes de configurarla) puede *ver* versiones nuevas pero
  no instalarlas.
* Los agentes de sitios remotos son programas independientes. Se actualizan desde el maestro, en el modo que elija (hasta
  que elija, siguen las actualizaciones de seguridad automáticas del maestro), o a mano
  ([Actualizar los agentes remotos](#actualizar-los-agentes-remotos)). El maestro muestra la versión de cada agente en **Sitios**.
* Las actualizaciones proceden de `https://github.com/<owner>/<repo>/releases`. Solo si no se puede llegar a GitHub, DENIS
  prueba en su lugar `https://usedenis.com` ([más abajo](#si-no-se-puede-llegar-a-github)); en ningún otro sitio.

## Versiones preliminares (para evaluadores)

DENIS se publica en dos tipos de versiones. Una versión **estable** es la que recibe todo el mundo. Antes de que una
versión sea estable se publica como **preliminar** (una *candidata a versión final*, etiquetada como `v4.1.0-rc.1`, o una
*beta*): el mismo código que pasará a ser estable si se comporta, para quienes quieren probarlo antes. **De forma
predeterminada su instalación solo ofrece versiones estables**, y nada de lo que sigue cambia eso.

Los evaluadores pueden apuntarse: **Ajustes → Sistema → Actualizaciones → Incluir versiones preliminares (beta/candidatas
a versión final)** (solo administradores, desactivado de forma predeterminada, un único ajuste para toda la instalación;
la consola registra quién lo cambió y cuándo, en el registro de auditoría como `update.channel`). Se aplica en la
siguiente comprobación (o pulse **Buscar actualizaciones ahora**). Mientras está activado, o mientras hay una versión
preliminar instalada, el cuadro muestra **Canal beta**, y una versión preliminar en la ventana de actualización se marca
como **versión preliminar** junto a su número, con sus notas de versión de GitHub y una advertencia.

**Quién debería activarlo:** quienes prueban DENIS y están dispuestos a informar de lo que encuentren (consulte la
[guía de pruebas de la comunidad](community-testing.md)); no una red de producción en la que no pueda permitirse
un problema.

**La advertencia, completa:**

* una versión preliminar es para pruebas y puede contener errores;
* una base de datos actualizada por una versión preliminar se abre con un programa más antiguo desde la 4.6.0 **salvo que
  la versión preliminar haya subido el suelo de compatibilidad** (las notas de la versión dicen cuándo lo hace;
  [Volver atrás sin restaurar](#volver-atrás-sin-restaurar-desde-la-460)); con un programa anterior a la 4.6.0 no se abre;
* la copia automática que DENIS hace antes de cada actualización es el camino de vuelta (más abajo);
* informe de los problemas en GitHub.

**Todo lo demás es idéntico a una actualización estable:** la firma la misma clave de publicación, se ejecutan las
mismas comprobaciones (firma, suma de comprobación, se pide la versión al programa nuevo, copia verificada de la base
de datos, reversión automática si no arranca), y posponer, omitir y programar funcionan por versión. Cuando sale una
versión más nueva antes de la hora programada, el plan se cancela y un aviso lo dice; un intento que falló porque
había una acción de red en curso o la descarga no respondía se repite diez minutos después, tres intentos en total
(4.10.1).

**Cómo se elige la versión más nueva.** Con el ajuste desactivado, DENIS pide a GitHub la versión *latest*, exactamente
como antes, y nunca se ofrece una preliminar. Con él activado, DENIS lee la lista de versiones, ignora los borradores y
ofrece la más nueva según el orden de versiones: `4.1.0` es más nueva que `4.1.0-rc.2`, que es más nueva que
`4.1.0-rc.1` (y `rc.10` es más nueva que `rc.2`). Una versión solo cuenta cuando se ha publicado su lista firmada de sumas
de comprobación. Nunca se ofrece una versión anterior.

**Cuando llega la versión estable final.** Si usa `4.1.0-rc.2` y se publica la `4.1.0`, se ofrece la `4.1.0` como una
actualización normal, **esté activado o no el ajuste**: una versión estable siempre es más nueva que sus propias
candidatas. Instálela y volverá al canal estable. Después, con el ajuste desactivado, no se ofrecen más versiones
preliminares.

**Volver a la estable sin una estable más nueva.** Desactive el ajuste (una versión preliminar ofrecida se retira de
inmediato y se cancela una instalación programada para ella). Un programa ya instalado permanece hasta que lo sustituya:
detenga DENIS, restaure la copia automática de la carpeta `backups` (`denis-before-<version>-<time>.db`, hecha justo antes
de instalar la versión preliminar; consulte [Operaciones](operations.md#copia-de-seguridad-y-restauración)), vuelva a poner el
programa anterior (la actualización lo guardó como `denis.previous`, o reinstale la versión estable con `install.sh`) e
inicie DENIS. Los datos recogidos mientras se ejecutaba la versión preliminar no están en esa copia.

**Línea de órdenes:** `denis run --update-channel prerelease` (o `DENIS_UPDATE_CHANNEL=prerelease`; el valor
predeterminado es `stable`) activa el ajuste al arrancar en una instalación nueva. Una vez que un administrador ha
guardado el ajuste en la consola, **prevalece la elección guardada**, como en los demás ajustes que se conservan en la base
de datos.

**Agentes.** El canal no se aplica por sí solo a los agentes: un agente se lleva a la versión de su maestro, nunca más
allá, así que un maestro con una versión preliminar lleva a sus agentes a esa versión preliminar solo cuando usted lo pide
(o cuando está activo el modo automático). Consulte [Actualizar los agentes remotos](#actualizar-los-agentes-remotos).

## Si no se puede llegar a GitHub

Algunas redes bloquean GitHub, y una dirección compartida puede sufrir su límite de peticiones. Si la comprobación normal
de versión o la descarga fallan, DENIS prueba un segundo servidor, `https://usedenis.com`. Se usa **solo cuando falla
GitHub**, tanto para la comprobación de versión como para la descarga, y nunca mientras GitHub responde.

Al segundo servidor se le exigen exactamente las mismas reglas que a GitHub:

* **Decide la clave de publicación.** El servidor publica una lista de lo que contiene (`latest.json`) firmada con la misma
  clave de publicación, y los mismos `SHA256SUMS` firmados de cada versión. DENIS verifica ambos con la clave integrada en
  el programa. Un archivo que no se verifica, o cuya suma no es la firmada, se rechaza; un servidor comprometido no puede
  enviar código, igual que no puede una cuenta de GitHub comprometida.
* **Solo versiones más nuevas**, **solo HTTPS**, un límite de tamaño para todo y **sin redirecciones**: una respuesta que
  redirige a otro servidor se rechaza, no se sigue.
* **Se respetan las reglas de salida de un cliente.** En una instalación de MSP la conexión se hace bajo la política de
  salida propia del inquilino (`egress.allow`, consulte [Multiinquilino](multi-tenancy.md)), como cualquier otra
  conexión que DENIS haga en nombre de un cliente.

Si la versión más nueva del servidor es anterior a la que ha ofrecido GitHub, DENIS no la instala: la consola muestra
«usedenis.com va por detrás de GitHub», para que un espejo desactualizado se note en lugar de no hacer nada en silencio.
(Al servidor se le pregunta su versión solo después de que falle GitHub, así que esto se muestra cuando GitHub respondió
una vez y falló después, por ejemplo en la descarga.)

**El ajuste:** *Ajustes → Sistema → Actualizaciones → Si GitHub no está disponible, probar usedenis.com*, solo
administradores, **activado de forma predeterminada**, un único ajuste para toda la instalación (auditado como
`update.mirror`). La actualización a la 4.1 muestra un aviso único sobre él; leer el aviso o elegir lo descarta.
`--update-mirror ""` (o `DENIS_UPDATE_MIRROR=`) elimina por completo la alternativa; `--no-update-check` sigue significando
que no se contacta con nada.

Cuando respondió la alternativa, la consola lo dice («No se pudo contactar con GitHub, así que respondió usedenis.com») y
la ventana de actualización muestra de dónde vino la versión.

## Actualizar los agentes remotos

Un agente es un programa independiente en otra red, con su propia copia de la clave de publicación. **Nunca se cambia a sí
mismo salvo que el administrador del maestro lo permita**, y verifica él mismo cada versión, diga lo que diga el maestro.
La respuesta del maestro al informe del agente es el único lugar del que se lee una orden: la misma conexión que el agente
ya usa, hacia la dirección del maestro con la que se inició, con la CA y el token que ya tiene. No se abre nada en el
agente.

**Ajustes → Sistema → Actualizaciones de los agentes remotos** (administradores; una elección por cliente en una
instalación de MSP):

| Modo | Qué ocurre |
|---|---|
| **Manualmente** | En **Sitios**, un agente más antiguo que el maestro muestra **desactualizado**, su último resultado de actualización y, para un administrador, un botón **Actualizar** (y **Actualizar todos los desactualizados** encima de la tabla). El maestro recuerda la petición y responde al siguiente informe del agente (en aproximadamente un minuto) con «actualizar a la versión X». |
| **Automáticamente** | El maestro da la misma orden a todos los agentes más antiguos que él, sin ningún clic. Vuelva a *Manualmente* para detenerlo. Un intento fallido se deja durante un día antes de reintentarlo. |
| **Solo actualizaciones de seguridad** (4.2) | La misma orden, pero solo a un agente de la propia línea de versión del maestro (un agente en 4.2.1 cuando el maestro ejecuta la 4.2.3; no uno en 4.1.x), y solo mientras el maestro ejecuta una versión estable. Un intento fallido espera un día, como arriba. |

**Hasta que guarde un modo,** los agentes propios de la instalación siguen las
[actualizaciones de seguridad automáticas](#actualizaciones-de-seguridad-automáticas) del maestro: *Solo actualizaciones de seguridad*
mientras estén activadas, *Manualmente* mientras estén desactivadas (así, una instalación anterior a la 4.2 que no las haya
activado se comporta exactamente como antes). Cuando guarda un modo, se mantiene tal como se guardó, y la consola dice qué
modo se hereda mientras no haya ninguno guardado. Esto vale también para la consola de un cliente en una instalación de
MSP: sus agentes siguen la elección de la instalación hasta que el administrador del cliente guarde un modo propio, que
siempre prevalece. La orden que recibe un agente es la misma en todos los modos, así que los agentes de la 4.1 la
entienden.

Los agentes se llevan siempre a **la versión del maestro**, nunca más allá: actualice primero el maestro y luego sus
agentes. Desde la 4.10.1 esto vale también cuando no se puede llegar a GitHub y el agente usa usedenis.com: si ese
servidor no ofrece exactamente la versión, no se instala nada y el intento se muestra como fallido. Una instalación
programada queda ligada a su versión del mismo modo.

**De dónde obtiene el agente la versión nueva** (misma página):

| Origen | Qué ocurre |
|---|---|
| **Desde Internet** (predeterminado) | El agente descarga él mismo la versión firmada: de GitHub y, si está activado el ajuste de alternativa anterior, de usedenis.com cuando no se puede llegar a GitHub. |
| **Desde este maestro** | Para sitios sin acceso a Internet. El maestro descarga la versión él mismo, la verifica exactamente como en su propia actualización, la conserva y la entrega solo a los agentes que usted pidió actualizar, autenticados con su propio token, por la misma conexión. No se sirve nada a un agente al que no se le pidió, a un agente de otro cliente, ni para una plataforma distinta de la que comunicó el agente. El agente vuelve a comprobar la firma antes de instalar. Cada agente puede recoger unas pocas compilaciones por hora, y el maestro conserva solo su propia versión por cliente (como máximo 1,5 GB). |

**Qué hace el agente**, con el mismo código que la actualización del maestro: descarga los archivos, comprueba la firma de
`SHA256SUMS` contra la clave de publicación integrada en el agente, comprueba el SHA-256 del programa contra esa lista, pide
al programa nuevo su versión, guarda una copia del programa antiguo y de su propia base de datos, cambia, se reinicia en el
mismo sitio y vuelve a poner la versión antigua por sí mismo si la nueva no arranca. **Rechaza**:

* cualquier versión que no sea estrictamente más nueva que la suya (una orden nunca puede bajar de versión);
* cualquier cosa cuya firma o suma no se verifique, o que esté compilada para otra plataforma;
* todo, si se inició con `--no-self-update` (el interruptor propio del sitio, también `DENIS_AGENT_NO_SELF_UPDATE=1`).

Si una actualización falla, el agente sigue ejecutando su versión antigua y comunica el error; el maestro lo muestra en
**Sitios** y no vuelve a enviar la misma versión. Si el agente se detuvo o se reinició mientras todavía descargaba o
comprobaba la versión nueva (antes de sustituir su programa), lo dice tras el arranque («no terminó ... no se cambió
nada»), y la actualización puede volver a pedirse (desde la 4.6.1; antes se leía como «instalada pero todavía ejecutando la
versión antigua»).

**Hace falta una actualización manual.** Cuando un agente no puede sustituir su propio programa, lo dice en lugar de
intentarlo, y la consola muestra **Hace falta una actualización manual** con el motivo:

* el usuario del agente no puede escribir en la carpeta del programa, por ejemplo una unidad systemd con
  `ProtectSystem=strict` y sin una entrada `ReadWritePaths=` para esa carpeta (la disposición que `install.sh` prepara para
  el maestro lo permite; un agente instalado de otra forma puede que no);
* el programa lleva capacidades de archivo (`setcap`), que un archivo actualizado perdería (use en su lugar
  `AmbientCapabilities` de systemd);
* no hay ninguna versión firmada publicada para la plataforma (Windows, por ejemplo) o la compilación no tiene clave de
  publicación.

Una petición hecha antes de que el agente lo dijera se retira con su siguiente informe, sea cual sea el origen de la
compilación, para que el agente no aparezca como **solicitado** para siempre (desde la 4.6.1; antes una petición de
descarga desde Internet se quedaba hasta que alguien pulsaba Cancelar).

Un agente anterior a la 4.1 no comunica este estado y no puede aceptar una orden: el maestro muestra «anterior a la 4.1» y
usted lo actualiza a mano una vez; toda actualización posterior puede hacerse desde la consola.

## Privacidad y cómo desactivarlo

La comprobación envía una petición HTTPS anónima a `api.github.com` cada seis horas (la lista de versiones en lugar de la
última versión cuando las preliminares están activadas); GitHub ve su dirección y nada sobre su red ni sus datos. **Solo si
no se puede llegar a GitHub**, la misma comprobación, o la descarga, va a `usedenis.com`, que entonces ve igualmente su
dirección y nada más. Un agente al que se le pide actualizar contacta una vez con los mismos servidores para esa
actualización (o solo con su propio maestro, cuando el origen es el maestro). Para no contactar nunca con GitHub ni con el
servidor alternativo (sistemas aislados, o si prefiere actualizar a mano; entonces tampoco se instala nada
automáticamente):

```bash
denis run --no-update-check      # or DENIS_NO_UPDATE_CHECK=1
```

## A mano

Descargue `denis-<platform>` y `SHA256SUMS` de la versión, compare `sha256sum`, haga una copia (`denis backup FILE`),
detenga DENIS, sustituya el binario e inícielo. Consulte [Operaciones](operations.md#actualización).

## Detalles de la consola

Explicaciones que antes se imprimían en las pantallas de la consola. La consola muestra una versión corta detrás del
pequeño botón (i) junto a la etiqueta que explica; «Más en la documentación» en ella lleva aquí.

* Los agentes de otras redes son programas independientes. Hasta que elija aquí un modo, siguen las actualizaciones de
  seguridad automáticas de este maestro: activadas, un agente de la línea de versión de este maestro se lleva a su versión;
  desactivadas, no les pasa nada hasta que pulse Actualizar para un agente en Sitios. Un agente siempre se lleva a la
  versión de este maestro, nunca más allá, y comprueba él mismo la firma de cada versión antes de instalar nada.

<!-- source-sha256: f013a9a5813a87243a5ea4725d78ca5cf316137a34e71327f2cbb8660e2c0f51 -->
