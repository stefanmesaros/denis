# Comprobaciones de servicio (disponibilidad desde este servidor)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/service-checks.md).*

**Experimental** (4.6.0). Un administrador enumera servicios y DENIS consulta cada uno de ellos una y otra vez desde el
servidor de DENIS: un ping, un puerto TCP, una consulta DNS o una página web. Cada respuesta se convierte en uno de
cuatro estados sencillos, y un servicio que deja de responder genera un aviso. Solo se ha probado contra servicios
simulados en 127.0.0.1 y con las pruebas propias de DENIS. **Todavía no se ha ejecutado en la red de un cliente.**

Lo segura que es cada afirmación de esta página:

* **documentado**: lo dice un RFC o un documento de un fabricante (se nombra);
* **verificado**: leído en el código fuente de DENIS o comprobado por las pruebas propias de DENIS en 127.0.0.1, nunca en
  equipo real;
* **mejor estimación**: ninguna de las dos; aún hay que comprobarlo en una red real.

## Qué hace y qué no hace

* **Solo lo que teclea un administrador.** DENIS consulta el equipo, puerto o servidor DNS escrito en una comprobación y
  nada más. Nunca barre una red, nunca toma un destino del inventario, de una página web, de una redirección ni de una
  respuesta DNS que no sea la resolución del nombre tecleado (verificado).
* **Solo desde este servidor.** Todo estado es «visto desde el servidor de DENIS». Una comprobación no dice lo que ve un
  usuario en otro lugar (verificado). La lectura por un agente remoto no forma parte de 4.6.0.
* **Solo lectura, sin credenciales.** Una comprobación web envía un `GET`, sin cuerpo, sin encabezados adicionales y sin
  inicio de sesión; una URL con nombre de usuario o contraseña se rechaza. Una comprobación que necesite iniciar sesión
  no es posible en 4.6.0 (verificado).
* **Ninguna alerta, ningún incidente, ninguna acción.** Una comprobación que falla es un aviso (la campana y sus canales
  de notificación), nunca una alerta de seguridad, y ninguna regla, respuesta ni Autopilot parte de ella (verificado).
* **Solo la instalación principal.** Un inquilino alojado recibe `404 not_available_here` (verificado).
* **No se ejecuta con `--passive-only`.** Un servidor arrancado solo en modo pasivo no ejecuta comprobaciones, y Estado
  lo dice (verificado). Solo el nodo activo de un par de alta disponibilidad las ejecuta; el de reserva no consulta nada
  (verificado).

## Los cuatro estados, y «este servidor no puede comprobar»

Una comprobación está siempre en uno de los cuatro estados descritos en
[Qué significan los cuatro estados](operations.md#qué-significan-los-cuatro-estados): *En buen estado*, *Degradado*,
*No accesible desde este servidor* y *No se sabe*. Dos casos requieren atención.

| Qué pasó | Estado | Por qué |
|---|---|---|
| El servicio respondió como se esperaba | En buen estado | |
| Respondió, pero más despacio que «lento por encima de», con un estado que no esperaba, sin el texto que pidió, con un certificado caducado, a punto de caducar o no fiable, o con una respuesta DNS sin el valor que esperaba | Degradado | respondió a este servidor y algo en la respuesta está mal |
| No respondió nada: ninguna respuesta de eco, la conexión agotó el tiempo o fue rechazada, ninguna línea de estado HTTP, ninguna respuesta DNS, o el nombre no existe | No accesible desde este servidor | salió una pregunta de este servidor y no volvió nada. Nunca dice «caído» ni «desconectado» |
| Este servidor no pudo preguntar: sin permiso para enviar un ping, falló su propio resolutor, la interfaz de red principal no tiene enlace o falta, la pila de red local se negó a enviar, o la dirección de destino no está permitida | No se sabe | no salió ninguna pregunta, o DENIS sabe que el fallo está de su lado, así que no dice nada sobre el servicio |

**«No accesible desde este servidor» y «Este servidor no puede comprobar en este momento» son dos cosas distintas**
(verificado). La primera significa que se envió una pregunta y no volvió nada. La segunda significa que no se envió
ninguna pregunta, o que este servidor sabe que el fallo está de su lado; el estado es entonces *No se sabe* y DENIS
genera **un** aviso, «Este servidor no puede ejecutar sus comprobaciones en este momento», en lugar de uno por
comprobación. DENIS decide esto solo a partir de pruebas positivas de un fallo local (un error de la pila de red de
este servidor, el estado de su interfaz principal, su propio resolutor). No supone que «ha fallado todo a la vez, así
que debe de ser este servidor»: eso es exactamente lo que parece una caída real de la red de destino. Solo un fallo de
este servidor en su conjunto (su interfaz principal sin enlace o ausente, o el fallo de su propio resolutor) genera
ese único aviso. El resolutor cuenta como en fallo cuando falló con dos nombres distintos sin respuesta para ningún
nombre entre medias; con un solo nombre pueden ser los servidores propios de ese dominio, y solo su comprobación pasa
a *No se sabe* (4.10.1). Una captura que falla es asunto de Estado, no de las comprobaciones: estas siguen
preguntando. Un fallo del camino hacia un solo destino (no hay ruta a esa dirección, por ejemplo un destino IPv6 en un
servidor sin IPv6, o un envío que la pila de red rechazó) hace que solo esa comprobación sea *No se sabe*, con su
motivo, para que una sola comprobación así no abra y cierre el aviso por todas las demás.

Una comprobación que está deshabilitada, o que todavía no se ha ejecutado, es *No se sabe*, se muestra en gris como «No
supervisado» o «No se sabe», nunca como un fallo y nunca como desconectada (verificado). Una comprobación cuyo último
juicio es más antiguo que tres intervalos más su tiempo de espera también se lee como *No se sabe*, así que una tarea
detenida nunca muestra un antiguo «En buen estado» (verificado).

Un estado necesita **dos ejecuciones malas seguidas** para abrirse y **dos ejecuciones buenas seguidas** para cerrarse,
la misma regla que la salud de puertos (verificado). Un certificado a punto de caducar se abre tras una ejecución, porque
una fecha no oscila.

## Los cuatro tipos de comprobación

| Tipo | Qué hace una ejecución | Ajustes |
|---|---|---|
| Ping (ICMP) | hasta 3 peticiones de eco, separadas 1 segundo, con 16 bytes de datos | «lento por encima de» (milisegundos) |
| Puerto TCP | abre una conexión al puerto y la cierra | el puerto; «lento por encima de» |
| Consulta DNS | hace a un servidor DNS (tecleado como dirección IP, puerto 53 de forma predeterminada) una consulta del tipo A, AAAA, CNAME, MX, TXT o NS; opcionalmente espera un valor en la respuesta | el servidor, el nombre, el tipo, «esperar» |
| Página web (HTTP o HTTPS) | un `GET` de una ruta en el equipo y puerto tecleados, con el `User-Agent` `DENIS-check`; no se sigue ninguna redirección (una redirección es un estado como otro); sin proxy | la ruta (como máximo 1024 bytes, puede llevar una consulta: no ponga en ella un token, pues todo el que pueda leer el sitio de la comprobación ve la ruta), estado esperado (por ejemplo `200-399`, `200` o `200,204`), un texto que buscar, «verificar el certificado», «avisar con estos días de antelación antes de que caduque el certificado», «lento por encima de» |

En una página web por HTTPS, DENIS lee el certificado del servidor de la misma conexión que lleva la petición y muestra
su fecha de caducidad, su sujeto y su emisor (limpios y recortados a 200 caracteres). Sin «verificar el certificado» se
acepta cualquier certificado y solo se juzga su fecha de caducidad; con ella, los certificados raíz públicos que DENIS
lleva deciden si es fiable y si el nombre coincide. Por tanto, una autoridad de certificación privada es «no fiable» en
4.6.0 (verificado en el código; cómo se comporta esto con una autoridad interna real es una mejor estimación).

DENIS no conserva nada de lo que escribió un destino, excepto ese texto del certificado. Una ejecución guarda números y
un código de motivo.

## Límites

Todos son constantes del programa, que `GET /api/checks` (`limits`) muestra a la consola (verificado):

| Límite | Valor |
|---|---|
| Comprobaciones en una instalación | 100 (mejor estimación para un servidor, no medido) |
| Intervalo | de 30 segundos a 24 horas; 5 minutos de forma predeterminada |
| Tiempo de espera | de 1 a 10 segundos, nunca más de un tercio del intervalo; 5 segundos de forma predeterminada. Cuenta desde el inicio de la ejecución, incluida la resolución de un nombre, y acota cada paso (también un protocolo de enlace TLS y una respuesta que llegan byte a byte); un ping espera ese tiempo por cada eco |
| Ejecuciones en curso | 8 en total, 1 por comprobación, 2 por destino tal como se tecleó (un nombre y su dirección cuentan como dos destinos) |
| Respuesta web leída | línea de estado y encabezados, como máximo 16 KiB; cuerpo, como máximo 64 KiB, y solo cuando hay que buscar un texto |
| Texto que buscar o valor que esperar | como máximo 200 bytes; un texto que buscar se compara como bytes, un valor DNS como lo escribe DNS (una dirección en cualquiera de sus formas, un nombre en cualquier combinación de mayúsculas y con o sin su punto final, un valor TXT como bytes) |
| Respuesta DNS | como máximo 4 KiB |
| Nombre de una comprobación | de 1 a 80 caracteres |
| «Ejecutar ahora» | se rechaza durante 30 segundos tras la última ejecución (`409 too_soon`) y para una comprobación apagada (`409 check_disabled`) |
| Una cadena de dependencias | como máximo 4 niveles |

En el intervalo más corto, 100 comprobaciones son unas 3 ejecuciones por segundo (aritmética, verificado). Las
comprobaciones guardadas juntas no se ejecutan todas a la vez: el calendario de cada una recibe un pequeño desfase de
hasta el 10 % de su intervalo, y una comprobación nueva se ejecuta por primera vez en un máximo de 10 segundos
(verificado).

## Qué direcciones puede consultar una comprobación

Las direcciones privadas son el sentido de la función, así que están permitidas. Las reglas se aplican al guardar una
comprobación y de nuevo **en cada ejecución, en cada dirección a la que resuelve el nombre** (un nombre puede cambiar)
(verificado):

* Nunca, se marque lo que se marque: las direcciones propias de este equipo, loopback, link-local (con la dirección de
  metadatos de la nube), las demás direcciones de metadatos de la nube, la no especificada, multidifusión, difusión,
  `0.0.0.0/8` y `240.0.0.0/4`. Lo mismo vale para una dirección IPv4 así escrita dentro de una IPv6 (NAT64 `64:ff9b::/96`
  y `64:ff9b:1::/48`, 6to4 `2002::/16`, el antiguo formato compatible con IPv4 `::a.b.c.d`). El rechazo es
  `target_denied`.
* Una **dirección pública** necesita la marca *fuera de mis redes* en esa comprobación, y pedirlo exige de nuevo su
  contraseña (`target_outside`, `reauth_required`, `bad_password`).
* Un nombre se resuelve una vez por ejecución, toda respuesta debe pasar y la conexión va a la dirección comprobada,
  nunca otra vez al nombre, así que un nombre que cambia entre la comprobación y la conexión no puede alcanzar una
  dirección rechazada. El nombre se sigue enviando en el encabezado `Host` y para TLS.
* Una comprobación DNS se protege en su **servidor** (que debe ser una dirección IP); el nombre que consulta es un dato,
  no un destino.
* También se consulta la política de salida del inquilino.

Una ejecución que la protección rechaza es *No se sabe* (motivo `target_denied` o `target_outside`): DENIS no preguntó,
así que no dice nada sobre el destino.

## Redes industriales: apagado hasta que usted lo active

Una comprobación es un sondeo activo, y DENIS mantiene el tráfico activo lejos del equipo industrial. Una comprobación se
trata como industrial, y queda **retenida**, cuando (verificado):

* su dirección de destino pertenece a un dispositivo que DENIS identificó como industrial (cuando varios dispositivos
  tienen ahora la dirección, basta uno de ellos), o
* el nivel Purdue del propio dispositivo, o el de su zona, es 3 o inferior (el nivel 3.5 no es industrial según esta
  regla), o
* la instalación se arrancó con `--profile ot --active` (entonces toda comprobación es industrial; con `--profile ot` sin
  `--active` no se ejecuta ninguna comprobación).

Una comprobación retenida no envía nada. Muestra «No ejecutado: el destino es un equipo industrial y las comprobaciones
no están activadas para su sitio o zona», con el estado *No se sabe*. El ajuste que permite a las comprobaciones llegar
al equipo industrial está vacío en toda instalación y ninguna actualización lo rellena nunca. Un administrador de toda la
instalación enumera los sitios y zonas en *Comprobaciones a equipos industriales*, en la consola
(`PUT /api/checks/ot-policy`), de nuevo con la contraseña; el cambio se audita. Una comprobación por ping a una dirección
de una red en la que el ping está desactivado también se retiene. Si DENIS no puede leer el inventario, las zonas o el
ajuste, la ejecución se retiene (`ot_unknown`): nunca recurre a «permitido».

Se consulta el inventario de **todos** los sitios, no solo el del sitio de la comprobación: cuando algún dispositivo que
tiene ahora la dirección de destino es industrial, la comprobación se retiene, para que un controlador visto por un agente
de otro sitio no se sondee nunca. El sitio de la comprobación solo decide qué entrada de *Comprobaciones a equipos
industriales* la deja pasar. Cuando dos sitios usan las mismas direcciones privadas, una comprobación puede por tanto
retenerse por un dispositivo del otro sitio; liste el sitio o la zona para que se ejecute.

Un destino que no está en el inventario no es industrial según esta regla, porque DENIS no puede saberlo. No liste la
dirección de un controlador que DENIS todavía no haya visto.

## Dependencias y «afectado»

Sin ayuda, un servidor DNS que deja de responder generaría un aviso por sí mismo y otro por cada una de las treinta
comprobaciones que lo necesitan. Por eso una comprobación puede nombrar **un** padre: otra comprobación del mismo sitio, o
un switch que DENIS lee (verificado: sin bucles, como máximo cuatro niveles; borrar un padre vacía el campo de sus
dependientes).

* Un dependiente que falla **mientras su padre está fallando** no genera un aviso propio. Sigue pasando por sus propios
  estados, así que su historial es verdadero, y la consola muestra «Afectado por *padre*» a su lado.
* Una comprobación superior que **respondió**, solo que despacio o con un certificado que caduca, caducó o no es de
  confianza, no es una causa: las que dependen de ella generan sus propios avisos (4.10.1). Una comprobación superior
  con un estado HTTP o un texto incorrecto, una respuesta DNS incorrecta o un protocolo de enlace TLS fallido puede
  ser la causa, y retiene a las que dependen de ella como una que no responde.
* Una dependiente que falla mientras su superior **no** falla espera la siguiente respuesta de la superior. DENIS
  ejecuta para ello la comprobación superior enseguida, sea cual sea su intervalo (4.10.1).
* El aviso del padre y su elemento en la consola dicen cuántas comprobaciones están afectadas.
* Un dependiente que sigue fallando **después** de que su padre se haya recuperado genera entonces su propio aviso.
* DENIS nunca descubre dependencias: solo se usa lo que usted declaró. Dos comprobaciones que fallan por una causa común
  que nadie declaró generan dos avisos. Para evitarlo, declare la dependencia en la comprobación que prueba la causa
  común.

## Configuración

*Red → Comprobaciones de servicio* en la consola (los administradores de toda la instalación añaden, cambian, eliminan y
ejecutan comprobaciones; toda persona con sesión iniciada que pueda leer el sitio las ve, y un token de API del área Red
las lee). La página se abre con una línea de estado: si la tarea de comprobaciones se ejecuta en este servidor, cuántas
comprobaciones necesitan una revisión, cuándo terminó la última, *Volver a leer* y *Detalles en Estado*. Su pestaña
**Comprobaciones** contiene *Añadir una comprobación* y la lista, con las peores primero; su pestaña **Configuración**
(`#network/checks/setup`) contiene *Comprobaciones a equipos industriales* y dónde se informa de una comprobación que
falla. La lista vacía explica qué es una comprobación y que DENIS solo pregunta donde usted lo apunte; un administrador
puede empezar por un ejemplo (*Hacer ping a un equipo*, *Una consulta DNS a mi servidor DNS*, *Una página web*), que abre
el formulario con ese tipo. El formulario rechaza los valores fuera de los límites antes de enviarlos.

1. Añada una comprobación: un nombre, el tipo, el destino, el intervalo y el tiempo de espera. Al principio deje lo demás
   en su valor predeterminado.
2. Elija el sitio cuyas personas pueden ver la comprobación. Una comprobación sin sitio pertenece a toda la instalación y
   solo la lee quien pueda leer todos los sitios.
3. Pulse *Ejecutar ahora* para ver la primera respuesta (no más a menudo que cada 30 segundos).
4. Para un servicio que está detrás de otro (por ejemplo, detrás del servidor DNS), elija el padre.

## Qué verá

* **La tabla**: nombre, tipo, destino, sitio, el estado en palabras (con «desde este servidor» escrito para *No
  accesible*), desde cuándo, el último tiempo de respuesta y, para HTTPS, los días que quedan al certificado.
* **Un gráfico de historial** por comprobación: 24 horas, 7, 30 y 90 días, y un año, con 300 intervalos como máximo. El
  color y la palabra indican el estado. Los periodos cortos se dibujan a partir de las ejecuciones en bruto y los más
  largos a partir de cifras horarias; la respuesta dice cuáles (`source`) y desde cuándo hay datos (`kept_from`).
* **Un servicio que estaba lento y luego deja de responder** (4.10.1): cuando ya se ha anunciado una condición más
  leve (*Degradado*, un certificado) y dos ejecuciones seguidas no obtienen respuesta, se genera `check_not_reachable`
  y el aviso más leve se cierra. Detrás de una superior que también falla espera como cualquier otra dependiente.
* **Avisos** (categoría *Servicios*): `check_not_reachable` (alta), `check_degraded` (advertencia),
  `check_cert_expiring` (advertencia, para editores y administradores), `check_recovered` (informativo, a los mismos
  lectores que el aviso que cierra; ninguno cuando no había un aviso abierto), `checks_vantage_cannot_check` y
  `checks_vantage_can_check`. Cada uno lleva el nombre de la comprobación y dice «desde este servidor». El aviso se
  deduplica por el identificador de la comprobación y el tipo de problema, nunca por un nombre o una dirección. Un aviso
  se genera al menos una vez, aunque DENIS se detenga entre la escritura y el aviso (verificado).
* **Estado** (como en la consola): una sección para las comprobaciones de servicio, con las advertencias de abajo.

### Advertencias de Estado de las comprobaciones de servicio

Cada advertencia tiene un código estable. Las cuatro primeras son fallos; las dos últimas son consejos.

| Código | Dice | Qué hacer |
|---|---|---|
| `checks_job_stalled` | La tarea de comprobaciones de servicio no ha completado una pasada durante N minutos (más de 2 minutos cuando debería estar en marcha). | Mire el registro del servicio; reinicie DENIS si no se recupera. |
| `checks_late` | N comprobaciones de servicio van retrasadas (debían ejecutarse hace más de 2 minutos). | Demasiadas comprobaciones para las ejecuciones en curso, o una red lenta: aumente los intervalos o elimine comprobaciones. |
| `checks_icmp_not_permitted` | Este servidor no puede enviar peticiones de eco, así que las comprobaciones por ping no pueden ejecutarse. Se muestra durante una hora después de haberlo visto. | En Linux dé al servicio la capacidad `CAP_NET_RAW`, o permita el ping sin privilegios (`net.ipv4.ping_group_range`). |
| `checks_store_failing` | No se han podido leer las comprobaciones de servicio de la base de datos desde cierto momento; entretanto no se ejecuta ninguna. | Compruebe la base de datos y el espacio libre en disco. |
| `checks_passive_only` (consejo) | Las comprobaciones no se ejecutan: este servidor se arrancó en modo solo pasivo. | Arranque sin `--passive-only` si quiere comprobaciones. |
| `checks_near_limit` (consejo) | Hay N de un máximo de 100 comprobaciones listadas (se muestra a partir de 90). | Elimine las comprobaciones que no necesite. |

### Métricas

`/metrics` incluye `denis_checks_runs_total{outcome}`, `denis_checks_state{state}` (recuentos de comprobaciones, sin
etiqueta por comprobación), `denis_checks_skipped_total` y `denis_checks_last_pass_seconds` (verificado en el código;
vea [Operaciones](operations.md#supervisar-el-propio-denis-prometheus)).

## Historial y retención

Cada ejecución guarda una fila pequeña: la hora, el resultado, un código de motivo y números como el tiempo de respuesta.
Las ejecuciones en bruto se conservan `check_history_days` (de 1 a 30, 8 de forma predeterminada) y las cifras horarias
construidas a partir de ellas `check_rollup_days` (de 30 a 800, 400 de forma predeterminada). Ambos se fijan en
*Retención de datos*, en la consola, o mediante `PUT /api/retention` ([Operaciones](operations.md#retención)). Las filas
de una comprobación que usted elimina se borran con ella. *Borrar todos los datos* también las borra.

## Privacidad y seguridad

Una comprobación no contiene ningún secreto, así que se audita la comprobación entera (`checks.created`,
`checks.updated`, `checks.deleted`, `checks.run_now` y `checks.ot_policy` con los sitios y zonas antes y después). La
contraseña pedida para una dirección pública o para el ajuste industrial nunca se guarda, se registra ni se audita. Qué
envía DENIS y adónde está en [Seguridad](security.md#comprobaciones-de-servicio-460-experimental).

## Qué está verificado y qué no

Verificado (pruebas propias de DENIS, contra servicios simulados en 127.0.0.1): la protección en cada dirección resuelta y
el rechazo de un nombre que cambia entre la comprobación y la conexión; la retención industrial; la regla de dos y dos; un
solo aviso para un padre y sus dependientes; que un lado local que falla abre un aviso y ninguno por comprobación; los
límites anteriores.

**No verificado:** ninguna ejecución contra la red de un cliente; una comprobación por ping en un servidor sin derecho a
enviar peticiones de eco (la advertencia está hecha; el comportamiento en cada sistema operativo es una mejor
estimación); una cadena de certificados de una autoridad privada; una red solo IPv6; cómo cargan 100 comprobaciones en el
límite inferior de 30 segundos un servidor pequeño (mejor estimación, no medido); cómo reaccionan un cortafuegos o un
sistema de prevención de intrusiones al ping, a la conexión TCP y a la petición `DENIS-check` (vea
[Herramientas de seguridad que pueden marcar a DENIS](security-tools.md)).

<!-- source-sha256: 2a91d47e9b1ba0d1537b33d2b8c66d9df8006041f35351e38c60d965159313be -->
