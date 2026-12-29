# Entrada de syslog

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/syslog-input.md).*

**Experimental** (4.8.0, desactivada de forma predeterminada). DENIS puede recibir las líneas de registro (syslog) que
sus switches, cortafuegos y equipos Linux ya envían, conservarlas un tiempo, mostrarlas en una lista y generar una
alerta cuando un equipo **notifica** una ráfaga de inicios de sesión fallidos o un cambio de configuración. Todavía no
se ha verificado nada en equipo real: las pruebas propias de DENIS solo envían líneas desde 127.0.0.1.

Lo segura que es cada afirmación de esta página:

* **documentado**: lo dice un RFC o un documento de un fabricante (se nombra);
* **verificado**: leído en el código fuente de DENIS, o comprobado por las pruebas propias de DENIS en 127.0.0.1; en
  equipo real solo cuando se nombran la fecha, el dispositivo y la versión (todavía ninguno);
* **mejor estimación**: ninguna de las dos; aún hay que comprobarlo en el banco de pruebas.

Esta página trata del syslog que **entra**. Enviar los eventos propios de DENIS a un SIEM es la otra dirección y se
describe en [Exportación y SIEM](export.md).

## Qué es y qué no es

* **Una línea es notificada, no observada.** Una línea de syslog es lo que un remitente *dice*. DENIS no la vio en la
  red. Por eso una línea nunca añade, cambia ni marca un dispositivo del inventario, nunca hace que un dispositivo se
  considere «visto», nunca completa un paso de la guía de configuración, nunca cuenta para una licencia y nunca es el
  desencadenante ni el objetivo de una acción (verificado).
* **Solo una línea reconocida puede alertar.** DENIS lee un conjunto pequeño y fijo de formas de línea (vea *Equipos
  reconocidos* más abajo). Solo una línea que una de ellas leyó recibe un tipo (inicio de sesión fallido, inicio de
  sesión correcto, configuración cambiada, enlace activo, enlace caído, uso de derechos de administrador) y campos con
  tipo. Todo lo demás se guarda como línea no leída: puede enumerarla, buscarla y exportarla, y nunca se juzga
  (verificado).
* **Dos reglas la usan**, ambas Experimental: [`syslog_login_failures`](detection-rules.md#syslog_login_failures-fallos-de-inicio-de-sesión-comunicados-por-syslog-necesita-la-entrada-syslog-experimental)
  (al menos 10 inicios de sesión fallidos notificados para un dispositivo en 5 minutos) y
  [`syslog_config_change`](detection-rules.md#syslog_config_change-un-cambio-de-configuración-comunicado-por-syslog-necesita-la-entrada-syslog-experimental)
  (retenida hasta que un administrador la acepta). Ninguna es nunca origen de una acción automática: las respuestas de
  reglas, la aplicación automática y Autopilot la rechazan con el código `reported_evidence`. Una persona puede seguir
  actuando a mano desde la alerta (verificado).
* **Nunca es una alerta por sí sola:** una línea no leída, el campo de gravedad de syslog (un remitente puede escribir
  `emerg`), un solo inicio de sesión fallido, enlace activo y enlace caído (se guardan y se muestran; de las
  oscilaciones se ocupa la salud de puertos por SNMP), una línea no asociada a ningún dispositivo, y un remitente que
  dejó de enviar (eso es una advertencia de Estado) (verificado).
* **No se usa el reloj del remitente.** La hora del encabezado de la línea se guarda y nunca se usa: las horas de RFC
  3164 no tienen año ni zona (documentado) y los relojes de los equipos se desvían. Toda ventana y todo «cuándo» es la
  hora en que DENIS recibió la línea (verificado).
* **Solo la instalación principal.** Los inquilinos alojados no tienen receptor y su consola lo dice; un agente no
  recibe ni reenvía syslog en 4.8.0: los equipos del sitio de un agente envían al maestro (TLS es la elección sensata
  por una WAN) o a un relé que reenvía (verificado).
* **No está en 4.8.0:** líneas de DHCP, VPN, asociación Wi-Fi y tráfico de cortafuegos, líneas que un administrador
  enseñe a leer a DENIS, listas de revocación para certificados de cliente, RELP, y la combinación de las líneas de
  enlace de syslog con la salud de puertos.

## Configuración

*Red → Mensajes de registro → Configuración* (un administrador de toda la instalación; antes de 4.9.0 era *Ajustes →
Integraciones → Entrada de syslog*, y `#settings/syslog-input` sigue llevando allí). La pestaña *Mensajes* de la misma
página enumera las líneas para toda persona con sesión iniciada: ven los sitios que pueden leer, y los nombres de
usuario solo si pueden ver nombres (la regla de *Red → Inicios de sesión*). Todo está también en la
[API](api.md#entrada-de-syslog-sobre-tls-480-experimental).

1. **Elija la dirección de escucha.** Permanece vacía hasta que la elija; el formulario propone la dirección propia de
   este equipo. Escuchar en todas las direcciones (`0.0.0.0` o `::`) solo se acepta si marca *Escuchar en todas las
   direcciones* (verificado).
2. **Elija los transportes y sus puertos.** UDP queda activado cuando enciende el receptor por primera vez; TCP y TLS
   están desactivados. Los puertos predeterminados son **5514** (UDP), **5514** (TCP) y **6514** (TLS; 6514 es el
   puerto registrado para syslog sobre TLS, documentado: RFC 5425). Puede cambiar cada uno (de 1 a 65535). El puerto
   TCP y el puerto TLS deben ser distintos (ambos son TCP). Un puerto que tenga un receptor del propio DENIS (la
   consola, la conexión de agentes, el receptor de contabilidad RADIUS en UDP) se rechaza indicando cuál. Un puerto
   inferior a 1024 se acepta con una advertencia: el servicio no tiene derecho a abrirlo, así que la apertura se
   rechaza salvo que usted lo conceda (verificado en la unidad del servicio; DENIS no añade el derecho).
3. **Enumere los remitentes.** Solo se leen los remitentes listados (vea más abajo).
4. **Encienda.** Al encender se vuelve a pedir su contraseña; a una cuenta que inicia sesión con inicio de sesión único
   o solo con su clave de acceso no se le pide contraseña, sino que necesita un inicio de sesión de los últimos diez
   minutos. Apagar es un solo paso sin ella.

Estado muestra entonces, para cada transporte, si escucha. **Un transporte que no puede abrir su puerto se detiene
solo; los demás siguen recibiendo**, y DENIS vuelve a intentarlo cada 5 segundos (verificado).

### Remitentes

Una entrada de remitente es una dirección o una red (como mínimo /8 en IPv4, /32 en IPv6, nunca /0; como máximo 64
entradas), el sitio al que pertenece, un nombre y un tipo:

* **El propio equipo** (`device`): la línea se asocia al dispositivo por la **dirección del remitente** (exactamente un
  dispositivo del sitio tiene ahora esa dirección). El nombre de host de la línea se guarda y se muestra, pero nunca se
  usa para asociar, porque lo eligió el remitente.
* **Un servidor de registros que reenvía** (`relay`): la dirección del remitente es la del relé; la línea se asocia por
  el **nombre de host de su encabezado**, comparado como DENIS compara nombres en otros sitios (un nombre completo
  exacto, o un nombre corto que sea único en ambos lados).

Gana la entrada más específica que contiene una dirección, así que las entradas pueden anidarse; la misma red dos veces
se rechaza. Una línea desde una dirección que no está listada se descarta **antes de analizar un solo octeto de ella** y
antes de iniciar un protocolo de enlace TLS; DENIS la cuenta y muestra las últimas ocho direcciones de ese tipo en
Estado (verificado). Una entrada puede marcarse como **Solo TLS**: sus líneas por UDP y por TCP sin cifrar se descartan
y se cuentan.

Una línea que no coincide con ningún dispositivo, o con más de uno, se guarda sin dispositivo y se cuenta; Estado lo
dice cuando más de la mitad de las líneas de un remitente no coinciden con ninguno. Un dispositivo que es miembro de
otro se sustituye por su principal. La asociación dice qué dispositivo tenía la dirección **cuando llegó la línea**;
nunca se revisa después (verificado). Un datagrama suplantado desde dentro de una red listada puede asociarse a
cualquier dispositivo de esa red: por eso nada de aquí actúa a partir de una línea.

## Los tres puertos y la redirección desde el 514

Muchos dispositivos solo pueden enviar al puerto 514. El puerto 514 está por debajo de 1024, así que DENIS no lo abre.
Redirijalo en el equipo de DENIS al puerto en el que escucha DENIS. **La redirección solo cambia el puerto de destino;
la dirección del remitente se conserva**, así que la lista de remitentes y la asociación siguen funcionando
(documentado: `redirect` de nftables e iptables es NAT de destino; mejor estimación de que es correcto en su
distribución, compruébelo con `logger` más abajo).

```
# nftables (UDP 514 to 5514; repeat with tcp for TCP)
nft add table ip denis_syslog
nft 'add chain ip denis_syslog pre { type nat hook prerouting priority dstnat; }'
nft add rule ip denis_syslog pre udp dport 514 redirect to :5514

# iptables
iptables -t nat -A PREROUTING -p udp --dport 514 -j REDIRECT --to-ports 5514
```

Haga la regla permanente como lo haga su distribución. La alternativa es un relé: un equipo Linux con rsyslog que
reciba en el 514 y reenvíe a DENIS.

Para probar, desde cualquier equipo Linux (documentado: `logger` de util-linux; `-T` es TCP):

```
logger -n <address of DENIS> -P 5514 -d "denis test"
logger -n <address of DENIS> -P 5514 -T "denis test"
```

La línea aparece enseguida en *Líneas de syslog* si el remitente está listado. *Líneas de prueba y ajustes de remitente
para copiar*, en la consola, muestra lo mismo con su dirección y sus puertos ya rellenados.

## Cómo se leen las líneas

* **Encuadre** (documentado: RFC 5426, RFC 6587, RFC 5425): por UDP un datagrama es un mensaje. Por TCP una trama es con
  *recuento de octetos* (`LEN SP MESSAGE`) cuando el primer octeto es un dígito y, en caso contrario, termina en salto
  de línea (un NUL también la termina). **Por TLS solo se acepta el recuento de octetos** (RFC 5425): una trama TLS que
  empiece de otro modo cierra la conexión. Configure el recuento de octetos en el remitente (rsyslog:
  `TCP_Framing="octet-counted"`).
* **Formatos:** RFC 5424 y RFC 3164 tal como los escriben los remitentes. DENIS guarda los campos del encabezado
  (facility, severity, host name, app name, process id, message id) recortados a las longitudes de RFC 5424 y, en una
  línea reconocida, los campos con tipo.
* **Límites** (verificado, `src/syslog_in/limits.rs`): se leen como máximo 8192 octetos de un mensaje y se guardan
  como máximo 1024 caracteres (una línea más larga se marca como cortada); una trama TCP que anuncie más de 65 536
  octetos cierra la conexión; como máximo 64 conexiones TCP y 64 TLS, 8 por dirección, y una entrada de remitente como
  máximo la mitad de ellas cuando hay varias listadas; 10 minutos de inactividad cierran una conexión TCP o TLS (30
  segundos para una que aún no ha enviado nada, mientras al menos la mitad de las conexiones de su entrada estén
  abiertas); una entrada de remitente puede enviar 1000 líneas por segundo (una ráfaga de 4000) y el receptor entero
  5000 (20 000). **Por encima del presupuesto, las líneas UDP se descartan y se cuentan; TCP y TLS se ralentizan** (el
  búfer del propio remitente retiene las líneas), así que elija TCP o TLS para un cortafuegos con mucha actividad.

## Equipos reconocidos

Diecisiete declaraciones leen estas formas de línea. Cada una dice lo seguro que está su autor, por separado para el
**nombre del mensaje** (el identificador `%FACILITY-SEVERITY-MNEMONIC` o el nombre del campo) y para el **texto** que lo
rodea. **Nada está verificado**: todavía no se ha leído ninguna línea de un equipo real.

| Equipo | Forma de la línea | Tipo | Nombre | Texto |
|---|---|---|---|---|
| Cisco IOS, IOS XE | `%LINK-3-UPDOWN: Interface X, changed state to up/down` | enlace activo, enlace caído | documentado (guías de mensajes del sistema de Cisco) | mejor estimación |
| Cisco IOS, IOS XE | `%LINEPROTO-5-UPDOWN: Line protocol on Interface X, changed state to ...` | enlace activo, enlace caído | documentado | mejor estimación |
| Cisco IOS, IOS XE | `%SYS-5-CONFIG_I: Configured from ... by ...` | configuración cambiada | documentado | mejor estimación |
| Cisco IOS, IOS XE | `%PARSER-5-CFGLOG_LOGGEDCMD: User:... logged command:...` (la orden nunca se guarda) | configuración cambiada | documentado | mejor estimación |
| Cisco IOS, IOS XE | `%SEC_LOGIN-4-LOGIN_FAILED: ... [user: ...] [Source: ...]` | inicio de sesión fallido | documentado | mejor estimación |
| Cisco IOS, IOS XE | `%SEC_LOGIN-5-LOGIN_SUCCESS: ... [user: ...] [Source: ...]` | inicio de sesión correcto | documentado | mejor estimación |
| MikroTik RouterOS | `login failure for user X from A via V` | inicio de sesión fallido | mejor estimación | mejor estimación |
| MikroTik RouterOS | `user X logged in from A via V` | inicio de sesión correcto | mejor estimación | mejor estimación |
| MikroTik RouterOS | `<interface> link up` y `link down` | enlace activo, enlace caído | mejor estimación | mejor estimación |
| MikroTik RouterOS | `... changed by X`, `added by X`, `removed by X` | configuración cambiada | mejor estimación | mejor estimación |
| FortiGate | clave=valor, `type="event" subtype="system" action="login" status="failed"` o `"success"` | inicio de sesión fallido, inicio de sesión correcto | documentado (referencia de registros de Fortinet) | mejor estimación |
| FortiGate | clave=valor, `type="event" subtype="system" action="add"/"edit"/"delete"` con `cfgpath` (`cfgattr`, lo que se fijó, nunca se guarda) | configuración cambiada | documentado | mejor estimación |
| Linux (OpenSSH) | `Failed password for [invalid user] X from A port P` | inicio de sesión fallido | documentado (código fuente de OpenSSH) | mejor estimación |
| Linux (OpenSSH) | `Invalid user X from A` | inicio de sesión fallido | documentado | mejor estimación |
| Linux (OpenSSH) | `Accepted <method> for X from A` | inicio de sesión correcto | documentado | mejor estimación |
| Linux (sudo) | `pam_unix(sudo:auth): authentication failure; ... ruser=...` | inicio de sesión fallido | documentado (salida de PAM y sudo) | mejor estimación |
| Linux (sudo) | `X : TTY=... ; PWD=... ; USER=... ; COMMAND=...` (la orden nunca se guarda) | uso de derechos de administrador | documentado | mejor estimación |

Cosas que conviene saber:

* Las líneas `SEC_LOGIN` de Cisco solo aparecen cuando se indica al dispositivo que las registre
  (`login on-failure log`, `login on-success log`; documentado). Un miembro de una pila o algunas versiones de IOS
  escriben una gravedad distinta o un número de switch dentro del nombre (`%LINK-SW1-3-UPDOWN`): una línea así **no se
  lee** y se guarda como línea no leída (verificado).
* Un nombre de usuario de un inicio de sesión fallido de Cisco solo se conserva cuando parece un nombre de usuario
  (letras, dígitos y `._@-$`, como máximo 64); Cisco escribe lo que se tecleó en el cuadro del nombre, así que puede ser
  una contraseña. Cualquier otra cosa se guarda como `[unknown user]`. Lo mismo para el usuario de una línea
  `invalid user` de `sshd` (verificado).
* La redacción de FortiGate y MikroTik difiere entre versiones. Hasta que se haya leído una línea de su equipo, trate
  una regla silenciosa como «nada coincidió», no como «no pasó nada».
* Un nombre de aplicación `sshd-session` (OpenSSH 9.8 y posteriores) se lee como `sshd` (verificado en las pruebas).
* Una frase de `sshd` cuenta solo al principio del mensaje: un nombre de usuario que escribió un extraño no puede
  decir que alguien inició sesión (4.10.1, verificado en las pruebas).

## TLS y certificados

TLS se activa por separado (desactivado de forma predeterminada). Es syslog sobre TLS según **RFC 5425**: solo TLS 1.3 y
1.2, solo encuadre con recuento de octetos, sin reanudación de sesión (documentado). El remitente se sigue juzgando
primero por su dirección, antes de que empiece cualquier protocolo de enlace.

* **Qué certificado presenta DENIS.** *El certificado de la consola* (predeterminado): el que sirve la consola (la CA
  local propia de DENIS y un certificado para los nombres y direcciones de este equipo, o el certificado que cargó para
  la consola, o los archivos indicados con `--tls-cert` y `--tls-key`). Se renueva solo y DENIS vuelve a leerlo cada
  hora. Con la consola arrancada con `--no-tls` no hay ninguno, y TLS necesita entonces *Mi propio certificado*. *Mi
  propio certificado*: usted carga la cadena (primero el certificado del servidor) y su clave, ambos en PEM, la clave sin
  frase de contraseña. DENIS comprueba que la clave corresponde, que el certificado es válido ahora, que no es un
  certificado de CA y que la clave es RSA de al menos 2048 bits o EC P-256, P-384 o Ed25519. **La clave se guarda sellada
  y no está en la copia de seguridad**: tras una restauración TLS queda desactivado, Estado lo dice y usted vuelve a
  cargar el certificado y la clave (verificado). El campo del certificado solo admite certificados: un archivo con la
  cadena y la clave juntas se rechaza (`key_in_certificate`); pegue la clave en el campo de la clave. Del texto del
  certificado solo se guardan sus bloques `CERTIFICATE` (verificado por pruebas).
* **Cómo confía en él un remitente.** Dé al remitente la CA de DENIS (la página *Certificados* de la consola la ofrece
  para descargar) o, con su propio certificado, la CA de su empresa. Un remitente que fije una huella puede copiar la
  huella SHA-256 del certificado desde la tarjeta.
* **Certificados de cliente (opcional).** *No se piden* es lo predeterminado: TLS da entonces confidencialidad y
  demuestra a DENIS ante el remitente, y el remitente se sigue juzgando por su dirección. *Obligatorio*: el remitente
  debe presentar un certificado que encadene a uno de los certificados de CA que usted pegue (como máximo 8) **o**
  cuya huella SHA-256 usted liste (como máximo 64). Obligatorio con ambas listas vacías se rechaza. Un certificado
  caducado se rechaza; una CA listada que ha caducado desde entonces sigue en la lista sin retener otro cambio (desde
  la 4.10.1). Una línea que llegó por TLS de un remitente que demostró un certificado se muestra como «el remitente
  demostró su certificado». **Sigue siendo una línea notificada**: un remitente legítimo puede equivocarse o estar
  tomado.
* **No hay lista de revocación.** Para dejar de confiar en un certificado, quite su CA o su huella. Guardar la lista de
  CA la *sustituye*, y DENIS no vuelve a mostrar los textos de las CA, así que pegue de nuevo todas las CA que aún
  quiera.
* **Límites.** Como máximo 16 protocolos de enlace a la vez, una entrada de remitente como máximo la mitad de ellos
  cuando hay varias listadas, 10 segundos para cada uno. Los protocolos de enlace fallidos se cuentan por motivo (sin
  certificado de cliente, CA desconocida, huella no listada, caducado, protocolo, tiempo agotado, límite) y Estado
  avisa a partir de 10 en una hora.
* **El bloque rsyslog de un remitente** está en la consola (*Líneas de prueba y ajustes de remitente para copiar*). Está
  documentado para `omfwd` de rsyslog con el controlador de flujo `gtls` y **no** se ha probado contra este receptor con
  un rsyslog real.

## Privacidad y censura de secretos

* **Antes de guardar, se enmascaran los secretos.** Una línea que leyó un reconocedor conserva sus partes literales y
  sus campos comprobados; todo lo demás, y toda línea no leída, pasa por el censor: los valores tras palabras como
  `password`, `secret`, `key`, `community`, `psk`, `pre-shared-key`, `passphrase`, `key-string` y `enable`, los valores
  de `Authorization`, las formas `key=`, los prefijos de clave conocidos y las secuencias largas parecidas a tokens pasan
  a ser `[redacted]`. Un carácter de control entre una palabra y su valor (un salto de línea guardado como `\x0a`, o el
  `#011` de rsyslog para una tabulación) los separa como lo hace un espacio. La censura se aplica sobre algo más que los
  1024 caracteres guardados y el corte viene después, así que un token que cruce el final se censura entero. Se acepta
  censurar de más (verificado por pruebas; las palabras exactas están en el código fuente).
* **Nunca se guarda:** la orden de ninguna línea, leída o no: todo lo que sigue a `COMMAND=` (sudo) o a `logged
  command:` (Cisco) pasa a ser `[not stored]`; un valor `cfgattr` de FortiGate; el usuario de un usuario no válido (el
  de sshd y, desde la 4.10.1, un inicio de sesión de FortiGate con `reason="name_invalid"`) (verificado por pruebas).
* **Los caracteres de control y de dirección** se guardan como secuencias de escape visibles (`\x1b`, `\u202e`) y la
  consola dibuja cada línea como texto, nunca como HTML. Una barra invertida que el remitente escribió delante de algo
  que se leería como una secuencia así se duplica (4.10.1), para poder distinguir las dos; cualquier otra barra
  invertida se queda como se envió. El texto de una línea **nunca se escribe en el registro propio de DENIS**, en una
  fila de auditoría, en una respuesta de error ni en un paquete de diagnóstico (verificado). El texto en bruto de una
  línea nunca entra en un prompt de IA.
* **Nombres de usuario.** Quién puede ver un nombre de usuario es el ajuste de la contabilidad RADIUS (*quién ve los
  nombres de usuario*, un editor de forma predeterminada). Un token de API y el técnico remoto del MSP nunca. Para ellos
  la consola y la API muestran el usuario como **oculto** (`identity_hidden: true`), el nombre se sustituye por
  `[hidden]` en el texto y una búsqueda de texto no coincide con un nombre (verificado). Su búsqueda lee una copia del
  texto de cada línea que DENIS guarda con el nombre ya sustituido (4.8.0, esquema V81), nunca el texto con el nombre,
  así que un nombre adivinado no encuentra nada y un nombre nunca acorta una página de resultados. Lo que esto oculta y
  lo que no:
  * **Oculto:** el nombre de usuario que un reconocedor leyó de la línea (el campo `user`), dondequiera que aparezca
    en el texto de esa línea como palabra completa, en mayúsculas o minúsculas (desde la 4.10.1; una línea guardada
    antes se busca tal como se guardó). Buscar `[hidden]` encuentra esas líneas.
  * **No oculto:** un nombre dentro de una línea que ningún reconocedor leyó, un nombre de una línea reconocida que no
    sea su campo `user` (por ejemplo, una segunda cuenta nombrada en el mensaje, o un nombre de host que contenga el
    nombre de una persona), y los campos de remitente, host y programa. Son texto como cualquier otro y se buscan y se
    muestran tal cual.
  * **Las líneas guardadas antes de la V81** aún no tienen la copia. La pasada de retención de cada hora la añade por
    lotes (hasta 200 000 líneas por hora), las más nuevas primero. Hasta que una línea la tenga, la búsqueda de alguien
    que no puede ver nombres encuentra esa línea solo cuando DENIS no leyó de ella ningún campo con tipo; una línea con
    campos con tipo queda fuera de su búsqueda, no se muestra con su nombre.
  Un inicio de sesión fallido conserva el nombre que se tecleó, y a veces es una contraseña tecleada en la petición del
  nombre.
* **El texto de las alertas** solo lleva campos comprobados (interfaz, cómo, dirección remota), nunca texto syslog en
  bruto y **nunca un nombre de usuario**: una alerta llega a tokens de API, al técnico del MSP, a las notificaciones, a
  la exportación SIEM, a los prompts de IA y a MCP. La alerta dice «un usuario con nombre» y cuenta los nombres
  (`user_count`); abra las líneas que hay detrás (`message_ids`) para ver quién, según la regla anterior (verificado por
  pruebas).

## Conservación y recorte de líneas

* **Cuánto tiempo, cuántas.** Las líneas se conservan **7 días** y como máximo **500 000** filas de forma
  predeterminada. Puede fijar ambos: de 1 a 90 días, de 10 000 a 5 000 000 filas. Las líneas más antiguas salen
  primero cuando se supera el periodo. Por encima del tope de filas salen primero las líneas más antiguas de la
  entrada de remitente que tiene más de su parte (4.10.1; su parte: el tope dividido entre las entradas que tienen
  líneas, al menos 10 000), y después las más antiguas de todas: un remitente que inunda, o cuya dirección UDP se
  falsifica, expulsa sus propias líneas y no las de los demás. El tope de filas se mantiene conforme llegan líneas:
  cuando la tabla supera el tope en más de 10 000 filas, el receptor borra líneas en ese orden en lotes de 10 000 (una
  transacción cada uno) justo después de guardar, de modo que incluso lo máximo que acepta el receptor (5000 líneas
  por segundo) mantiene la tabla dentro del tope más unas 10 000 filas. La pasada de retención de cada hora elimina
  hasta el final el resto por encima del tope y del periodo, durante 10 minutos como máximo por pasada (verificado por
  pruebas).
* **Nunca un disco lleno.** Mientras el disco de la base de datos tiene menos de 1 GiB libre (un límite absoluto; la
  advertencia de disco de Estado llega antes, también con menos del 10 % libre, de modo que un disco grande con un 10 %
  restante sigue guardando), el receptor no guarda líneas nuevas: se descartan y se cuentan como *no se pudo guardar*
  (`syslog_in_store_failing` en Estado, junto a la advertencia de disco), y vuelve a guardar cuando hay espacio (se
  comprueba cada 10 segundos). En PostgreSQL DENIS no puede conocer el disco del servidor, así que allí solo el tope de
  filas contiene la tabla.
* **Cuánto ocupa.** Unos 700 bytes por fila es la **mejor estimación** que usa DENIS mientras la tabla está vacía.
  Después mide el texto guardado de las 1000 filas más nuevas y añade 250 bytes fijos por las demás columnas y los
  cuatro índices (mejor estimación; aún no medido en una tabla grande). La tarjeta muestra la estimación en el tope
  frente al espacio libre del disco de la base de datos, y avisa cuando es más del **20 %** de él (una advertencia, no
  un rechazo). En PostgreSQL DENIS no puede conocer el disco del servidor, así que la tarjeta lo dice.
* **Bajar cualquiera de los valores borra líneas.** Antes de guardar, la consola le dice cuántas (*«123,456 syslog
  lines will be deleted. This cannot be undone.»*) y usted lo confirma e introduce de nuevo su contraseña. Entonces
  DENIS borra en lotes de 10 000, una transacción cada uno, así que un recorte grande nunca retiene la base de datos
  mucho tiempo; una fila de auditoría registra el motivo, el recuento (desde la 4.10.1 también tras un reinicio a medias) y quién. Subir un valor no requiere
  confirmación, y mientras DENIS todavía borra se detiene en el valor subido (desde la 4.10.1): lo que aún no se ha
  borrado se queda.
* **Copias de seguridad y restauración.** Las líneas están en la base de datos y por tanto en una copia de seguridad; la
  clave sellada de su propio certificado no (vea más arriba). La tabla la crea el esquema V80; volver atrás se describe
  en [Operaciones › Volver atrás de la V80](operations.md#volver-atrás-de-la-v80).

## Estado

La página Estado tiene una fila *Entrada de syslog* (Supervisión) con el estado de cada transporte, las cifras de la
última hora y cada advertencia; las advertencias también están en Problemas. Cada una dice qué se perdió y dónde
cambiarlo.

| Código | Cuándo | Qué significa |
|---|---|---|
| `syslog_in_port_busy` | un transporte no puede abrir su puerto, lo usa otro programa | no se recibe nada por ese protocolo; los demás siguen recibiendo. Elija otro puerto o detenga el otro programa |
| `syslog_in_port_denied` | el sistema rechaza el puerto (inferior a 1024 sin el derecho) | elija 1024 o superior, o redirija el 514 (arriba) |
| `syslog_in_listen_failed` | cualquier otro motivo | el motivo está en el texto |
| `syslog_in_unknown_sender` | al menos 10 líneas o conexiones desde direcciones no listadas en la última hora | descartadas sin leer; liste el equipo o haga que deje de enviar (una sugerencia) |
| `syslog_in_rate_limited` | líneas UDP por encima del presupuesto de un remitente | perdidas; envíe por TCP o envíe menos |
| `syslog_in_queue_full` | la cola hacia la base de datos estaba llena | perdidas; puede que la base de datos sea demasiado lenta |
| `syslog_in_store_failing` | no se pudieron guardar líneas, o una parada no las esperó | perdidas; mire las advertencias de la base de datos |
| `syslog_in_sender_silent` | una entrada que envió en los últimos 7 días no ha enviado nada en 24 horas | compruebe el equipo (una sugerencia) |
| `syslog_in_unbound` | más de la mitad de las líneas de un remitente no coinciden con ningún dispositivo | guardadas sin dispositivo, no pueden alertar; compruebe el sitio y el tipo de la entrada (una sugerencia) |
| `syslog_in_near_cap` | 90 % del tope de filas | suba el tope o acorte el historial (una sugerencia) |
| `syslog_in_disk` | la estimación en el tope es superior al 20 % del espacio libre en disco | baje el tope o haga sitio (una sugerencia) |
| `syslog_in_conn_limit` | se rechazaron conexiones porque había demasiadas abiertas | busque un remitente que abre conexiones y no las cierra |
| `syslog_in_tls_handshakes` | al menos 10 protocolos de enlace fallidos en la última hora | por motivo; vea TLS más arriba |
| `syslog_in_tls_cert_expiring` | su propio certificado vence en menos de 30 días | cargue uno nuevo (el de la consola se renueva solo); uno caducado detiene el transporte TLS, también en marcha (su estado pasa a *no puede escuchar*, `certificate_expired`, hasta que un guardado lo sustituya) |
| `syslog_in_tls_no_key` | falta la clave sellada (tras una restauración) | TLS no arranca; vuelva a cargar el certificado y la clave |
| `syslog_in_tls_client_ca_expiring` | una CA de cliente vence en menos de 30 días | sustitúyala |

`/metrics` añade los contadores `denis_syslog_in_received_total`, `denis_syslog_in_dropped_total{reason}`,
`denis_syslog_in_stored_total`, `denis_syslog_in_recognised_total`, `denis_syslog_in_queue_depth`,
`denis_syslog_in_connections{transport}`, `denis_syslog_in_tls_handshakes_total{result}`, `denis_syslog_in_listening{transport}`
y `denis_syslog_in_rows`, mientras la entrada está en uso. No se envía nada mientras está desactivada y no hay ningún
remitente listado.

## Solución de problemas

* **No llega nada.** Estado: ¿dice cada transporte *escuchando*? ¿Está listado el remitente con la dirección desde la
  que realmente llega la línea (detrás de NAT es la dirección del NAT)? ¿Hay un cortafuegos entre ellos? Pruebe
  `logger` desde la red del remitente. La línea *Direcciones que enviaron sin estar en la lista* de la tarjeta nombra
  una dirección que lo intentó.
* **Llegan líneas pero nada alerta.** Una línea no leída nunca alerta. Mire la lista con *Solo las líneas que leyó un
  reconocedor*; si la línea está ahí como no leída, la redacción de su versión no es una de las que DENIS lee (vea
  *Equipos reconocidos*). Una línea no asociada a ningún dispositivo tampoco puede alertar: compruebe el sitio y el tipo
  de la entrada.
* **Todo está «sin asociar a ningún dispositivo».** En un equipo que envía él mismo, la dirección debe ser la que DENIS
  conoce para el dispositivo; en un relé, el nombre de host de la línea debe coincidir con el nombre del dispositivo.
* **Una regla se disparó pero el usuario aparece oculto.** La alerta nunca nombra al usuario; abra sus líneas. Si
  muestran el usuario como oculto, su rol está por debajo del ajuste de los nombres de usuario, o usó un token de API.
* **Se rechaza un guardado.** Cada rechazo lleva un `code` estable (la lista está en la
  [API](api.md#entrada-de-syslog-sobre-tls-480-experimental)): por ejemplo `syslog_in_port_used_by_denis` (con el
  receptor), `syslog_in_loop` (la dirección y el puerto de escucha son el destino de su propia exportación SIEM),
  `syslog_in_trim_not_confirmed` (con el recuento), `syslog_in_tls_no_certificate`, `syslog_in_tls_no_key`,
  `syslog_in_tls_bad_certificate` (con un motivo como `key_mismatch` o `expired`).
* **Los remitentes TLS no pueden conectarse.** Compruebe los recuentos de protocolos de enlace fallidos por motivo en la
  tarjeta y en Estado: *sin certificado de cliente* y *CA desconocida* significan que el certificado o la confianza del
  remitente están mal; *protocolo* a menudo significa que el remitente habla TCP sin cifrar al puerto TLS, o envía
  encuadre por saltos de línea.
* **Tras una restauración TLS está desactivado.** La clave sellada no estaba en la copia de seguridad; vuelva a cargar el
  certificado y la clave.

## Límites

* Experimental: desactivada de forma predeterminada, y una línea es una afirmación, no una observación.
* UDP no tiene autenticación (documentado: RFC 5426, RFC 3164). Cualquiera que pueda enviar desde una red listada puede
  escribir cualquier línea; liste solo las direcciones que envían, use TCP o TLS donde el equipo pueda y lea
  [Seguridad](security.md#la-entrada-de-syslog-experimental).
* Un receptor para la instalación, en el nodo líder de un par (mejor estimación de que esto basta; no probado en un
  par).
* Como máximo 64 remitentes, 8 certificados de CA de cliente y 64 huellas de cliente.
* Las líneas se conservan como máximo 90 días y 5 000 000 de filas.
* La lista muestra como máximo 500 líneas por página y una exportación CSV como máximo 50 000 líneas (10 000 con un
  token de API), escritas de 500 en 500; la búsqueda de texto mira como máximo 7 días atrás.

<!-- source-sha256: d9c1e8e105885eb8971eaafac6f0b03bd458f639af633dc77f0cdb8352fef218 -->
