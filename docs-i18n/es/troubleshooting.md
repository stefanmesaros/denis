# Solución de problemas

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/troubleshooting.md).*

**«cannot open en0 for capture … Permission denied»**
La captura de paquetes necesita privilegios. Linux: `sudo setcap cap_net_raw,cap_net_admin=eip ./denis` (o ejecute como
root / mediante la unidad de systemd). macOS: instale ChmodBPF de Wireshark o ejecute con `sudo`.

**«binding web UI on 127.0.0.1:8080 … Address already in use»**
Otro DENIS (u otro programa) ocupa el puerto; el puerto 8080 en particular es muy usado. Cuando ocurre, no se toma el
control de nada y no se envía nada a la red. Inicie DENIS en un puerto libre: `--listen 127.0.0.1:9000` (o
`0.0.0.0:9443` para llegar a él desde la red). `ss -ltnp` (Linux) o `lsof -nP -iTCP -sTCP:LISTEN` (macOS) muestran quién
ocupa un puerto. Para el servicio de systemd, establezca `DENIS_LISTEN` en `/etc/denis/env` y reinícielo
([Implementación](deployment.md#instalación-en-un-servidor-linux-un-servicio-permanente)).

**No aparece ningún dispositivo**
Compruebe `denis interfaces` e indique `--iface`. En Wi-Fi algunos puntos de acceso aíslan a los clientes (sin difusión
entre ellos). El descubrimiento pasivo solo encuentra los dispositivos que se anuncian; sin `--passive-only`, un barrido
ARP encuentra el resto en segundos. Las interfaces virtuales/VPN (`utun`, `docker0`) no se supervisan de forma
predeterminada.

**He olvidado la contraseña de administrador**
En el servidor: `denis user reset admin`. Muestra una nueva contraseña de un solo uso.

**La interfaz sigue mostrando la página de inicio de sesión**
La sesión caducó (12 h de inactividad / 7 días), se cerró su sesión por un cambio de contraseña en otro sitio, o la cookie
está marcada como `Secure` pero usted está en HTTP sin cifrar (`--secure-cookies` exige HTTPS por delante). Tras la
actualización a la 4.10.0, todas las sesiones de consola terminan una vez: detrás de TLS la cookie de sesión tiene un
nombre nuevo (`__Host-denis_session`); vuelva a iniciar sesión. Lo mismo vale para el inicio de sesión de operador de un
técnico de MSP (`__Host-denis_operator`).

**403 «unexpected Host header»** (`code: unexpected_host`)
DENIS solo responde a las solicitudes cuyo `Host` es `localhost`, `127.0.0.1` o `[::1]` cuando está enlazado al bucle
local (defensa contra el DNS rebinding). Detrás de un proxy inverso, pase el `Host` original
(`proxy_set_header Host $host;`).

**«No traffic baseline yet» / los gráficos de tráfico del Panel y la pestaña OT están vacíos**
El análisis de tráfico necesita `--flows` (o `--profile ot`) y tráfico que llegue al recolector. Consulte
[Conceptos › Visibilidad](concepts.md#visibilidad-qué-se-puede-ver-desde-dónde).

**Demasiadas alertas**
Es normal durante los primeros días en una red concurrida. Use `--rule-weight new_destination=0.5`, suba `--min-score`,
dé preferencia a las reglas en los dispositivos tranquilos y confirme lo que ya haya atendido. Durante las primeras 24
horas las cosas nuevas se aprenden, no se alerta de ellas.

**Un dispositivo tiene el tipo o el sistema operativo equivocado**
Editar dispositivo → Tipo de dispositivo / Sistema operativo. Su valor se usa en todas partes. *Por qué esta suposición*,
en la página del dispositivo, muestra lo que vio DENIS.

**Cada dispositivo aparece dos veces en Sitios (o en la lista de dispositivos de «Todos los sitios»)**
Dos recolectores en el mismo segmento de red, cada uno informando de los mismos dispositivos en su propio sitio. Sitios →
*Misma red que…* en la fila del agente (un administrador; la página Sitios también lo sugiere cuando un agente ve la
mayoría de los mismos dispositivos que la captura local) muestra una vista previa de lo que hace una unión y después
envía los informes futuros de ese agente al sitio local. Las copias que ya había enumerado se quedan en su propio sitio y
dejan de actualizarse hasta que las fusione: marque *fusionar también…* en el cuadro de diálogo de unión o, para una unión
hecha antes, use *Fusionar las copias dejadas atrás…* en la página Sitios (primero muestra una vista previa, se ejecuta en
segundo plano y las ediciones propias de las copias no se trasladan). Un sitio que ha recibido una sincronización por
retransmisión de un MSP no se puede unir.

**Un agente no se conecta**
Compruebe `denis agent-token list` (¿revocado?), la dirección `--ingest-listen` del maestro y el cortafuegos, que el id
del agente coincide con el token y que el agente puede llegar a `https://MASTER:8081/api/v1/ping` con el token (y tiene la
CA del maestro: `--master-ca`). Desde la 4.5.4 el agente distingue los dos casos al arrancar. `the master ... rejected the
token (401)` (o `refused this agent (HTTP 403)`) detiene el arranque: emita un token nuevo en el maestro (Sitios, Añadir
agente). La misma respuesta mientras el agente se ejecuta (un token revocado entretanto) hace que diga `collecting, the
master refuses this agent since ...`: sigue recopilando y conserva sus informes en disco hasta que se arranque con un token
que el maestro acepte. Todo lo demás (`collecting, master unreachable since ...` con el motivo: un nombre que no se
resuelve, conexión rechazada, un tiempo de espera agotado, un error de TLS) no lo detiene: el agente recopila y conserva
sus informes en disco. Un **error de TLS que no desaparece** (`certificate`, `UnknownIssuer`) es un `--master-ca`
erróneo o ausente, no una caída: el agente recopilará durante 72 horas y no entregará nada hasta que se corrija la CA, así
que lea el motivo en la línea del registro.

**Un sitio quedó separado del maestro: qué se conserva y qué se pierde**
Mire `agent-status.json` en la carpeta de datos del agente (`/var/lib/denis-agent/` para el servicio instalado) o el
registro del agente (`journalctl -u denis-agent`): `collecting, master unreachable since ...; N report(s) (X MiB) wait on
disk` se repite cada diez minutos. No se pierde nada mientras la cola esté dentro de sus límites (512 MiB de forma
predeterminada, `DENIS_AGENT_OUTBOX_MAX_MB`, y 72 horas). Cuando se alcanza un límite, el registro dice `report(s) waiting
for the master were dropped, oldest first`; después de recuperarse el enlace, **Estado** en el maestro nombra el sitio con
el número de informes y el intervalo de tiempo, y el registro de auditoría tiene `agent.batches_dropped`. Los registros de
tráfico de ese intervalo no se pueden recuperar. Una vez recuperado el enlace, la cola se vacía a unos un informe por
segundo: una caída de un día tarda aproximadamente veinticinco minutos en ponerse al día (mejor estimación según el
ritmo, no medido). Si el disco del agente está lleno, el registro dice `a report could not be written to the queue on
disk`; el agente mantiene entonces un informe en memoria, como hacía antes de la 4.5.4, hasta que el disco vuelva a tener
sitio. Consulte
[Un sitio sigue recopilando mientras el maestro no está](deployment.md#un-sitio-sigue-recogiendo-datos-mientras-el-maestro-no-está).

**Problemas con la base de datos**
Restaure la última copia de seguridad con `denis restore`, o copiando el archivo, exactamente como describe [Operaciones](operations.md#copia-de-seguridad-y-restauración): dos archivos
junto a la base de datos tienen que desaparecer también, o dañan la copia restaurada. Nunca edite la base de datos.

**El inicio de sesión dice «demasiados intentos», o la cuenta está bloqueada**
Cinco contraseñas o códigos erróneos desde una dirección bloquean esa cuenta para esa dirección: 30 segundos, que se
duplican con cada cinco intentos erróneos más, hasta 15 minutos. Una dirección que inició sesión correctamente en los
últimos 30 días no queda bloqueada por los intentos erróneos de otras personas, pero una que nunca lo ha hecho sí, tras 25
intentos erróneos desde cualquier sitio (espera a que termine el bloqueo). 20 fallos desde una dirección en 10 minutos
responden HTTP 429 hasta que pasa la ventana. Una ráfaga de inicios de sesión en el mismo momento puede responder HTTP 503
con `Retry-After`: espere e inténtelo de nuevo. Detalles: [Seguridad](security.md#límites-de-inicio-de-sesión-y-bloqueo). Un
reinicio lo borra todo.

**«passkey required» después de iniciar sesión**
Un administrador hizo obligatoria una clave de acceso (*Ajustes → Inicio de sesión y seguridad*) y su cuenta no tiene
ninguna. DENIS lo exige ahora él mismo en cada solicitud: añada una clave de acceso en *Mi cuenta* y continúe. Si las
claves de acceso están desactivadas en esta consola, el requisito no se aplica, porque no se podría cumplir. Una cuenta de
solo clave de acceso cuya contraseña restableció un administrador puede seguir iniciando sesión con la clave de acceso.

**Un token de API de repente ve menos sitios, o ha dejado de funcionar**
Un token sigue a la cuenta que lo creó: se detiene mientras esa cuenta está desactivada o eliminada, nunca supera su rol y
adopta los ajustes de acceso por sitio de esa cuenta ([API](api.md#tokens-de-api-para-scripts-e-integraciones)).

**La página Estado dice que el analizador de paquetes se bloqueó, o que se desbordó un búfer de señales**
Ambas cosas significan que algunos paquetes se omitieron y no se analizaron. Conserve el registro del servicio (el
analizador registra una línea, con limitación de frecuencia, por cada bloqueo) y notifíquelo con la hora. Un búfer de
señales lleno suele significar que algo en la red la está barriendo o la está inundando de solicitudes DHCP. Consulte
[Operaciones](operations.md#advertencias-de-estado-que-señalan-datos-que-no-puede-ver).

**Faltan los sucesos o el tráfico de un sitio remoto, y Estado nombra a su agente**
El reloj del agente está mal: los registros con más de 1 hora de adelanto respecto del maestro o con más de 7 días de
antigüedad se descartan. Active NTP allí. Los datos anteriores a la corrección siguen faltando.

**Se eliminó un dispositivo y volvió como un dispositivo nuevo**
Un dispositivo que alguien registró a mano y eliminó después de que el descubrimiento ya lo hubiera encontrado se quita
del inventario en vivo en la siguiente escritura (el registro dice «deleted from the database while discovery still had
them»). Si sigue en la red, se guarda de nuevo como un dispositivo nuevo. Las versiones anteriores dejaban de escribir el
inventario local en ese punto hasta un reinicio.

**El registro dice «two collectors report as agent ...»**
Dos máquinas se ejecutan con la configuración y el token de un mismo agente (una máquina virtual o una imagen copiada).
Sus dispositivos se sobrescriben unos a otros en ese sitio. Dé de alta la copia como un agente propio.

**Un switch parece incompleto, o un dispositivo parece desconectado**
Estado dice que el switch devolvió solo parte de sus tablas SNMP. Una tabla era demasiado grande para leerla dentro de los
límites de seguridad (filas, tiempo o bytes), y la tarjeta del switch la nombra. La topología de ese switch no está
completa.

**«DENIS could not read switch … from this server», o «Pérdida de supervisión» en el Panel**
Este servidor no obtuvo respuesta del switch, o recibió un error; **no** dice que el switch o los dispositivos que hay
detrás estén caídos, y mientras tanto su estado no se conoce. La fila del switch y la tabla *Lecturas de los switches* de
Estado dan el motivo del último intento y los fallos seguidos. Compruebe, desde el propio servidor de DENIS (no desde su
escritorio): la dirección de gestión del switch, la comunidad de lectura o el usuario de lectura SNMPv3 y sus contraseñas
(tras una restauración hay que introducirlas de nuevo), que el switch permite SNMP desde la dirección de este servidor y,
para un switch de un sitio remoto, que este servidor tiene una ruta o una VPN hasta esa dirección y que se deja pasar el
puerto UDP 161. Tras tres lecturas fallidas seguidas, DENIS lee el switch solo cada dos intervalos; **Leer ahora** lo
intenta de inmediato, y una lectura correcta lo devuelve al horario normal y cierra el aviso. Un **Leer ahora** fallido
nunca abre el aviso (vea
[Switches](switches.md#salud-de-puertos-cómo-se-lee-un-switch-y-qué-se-anuncia-460)).

**«Switch … is not read: …» (no permitido)**
La política de salida del inquilino no permite a este servidor llegar a la dirección del switch. Cambie la política o la
dirección; `--passive-only` y el perfil OT no detienen la lectura de un switch que usted añadió.

**«Las lecturas de los switches van con retraso»**
DENIS lee los switches uno tras otro, así que un switch lento, o uno que no responde y espera a su límite de tiempo,
retrasa a los demás. Estado nombra el switch con el mayor retraso. Arregle o pause el switch que no responde, o establezca
un intervalo más largo.

**Los contadores de tráfico aparecen como «Omitido»**
Leer los contadores tardó más de los 5 segundos que se les conceden, así que quedaron fuera de esa lectura; la lista de
puertos y la topología sí se leyeron, y la siguiente lectura mide todo el intervalo. Estado avisa cuando esto ocurre en 3
de las últimas 12 lecturas de un switch. La causa habitual es un switch con muchos puertos o un agente SNMP lento
(mejor estimación); un intervalo más largo no cambia los 5 segundos.

**Un puerto dice «Este switch no lo ofrece»**
El switch no da contadores de bytes para el puerto, o solo de 32 bits, de los que DENIS no se fía en un puerto de más de
10 Mbit/s con un intervalo de 5 minutos (pueden volver a empezar desde cero más de una vez entre dos lecturas sin que se
vea). Compruebe si el firmware o los ajustes SNMP del switch ofrecen los contadores de 64 bits (`ifHCInOctets`); en
SNMPv2c y SNMPv3 forman parte del IF-MIB estándar. DENIS no muestra en su lugar un número adivinado.

**Un puerto dice «No se sabe», o un gráfico tiene un hueco**
El texto de al lado da el motivo: el switch se reinició o sus contadores volvieron a empezar, el switch dio el número del
puerto a otro puerto, la lectura no era plausible, demasiado tiempo desde la lectura anterior, leído en parte u omitido. La
lista *Huecos en este gráfico*, bajo el gráfico del puerto, da cada hueco con su motivo y la hora de la última medición
válida. Una lectura después de la causa, el valor normalmente vuelve («Midiendo: se necesitan dos lecturas» entretanto). Un
hueco largo marcado como «Pérdida de supervisión» significa que entonces no se leyó el switch en absoluto: vea la primera
entrada anterior. Un puerto que no tenía enlace se dibuja como un cero medido, no como un hueco.

**No aparecen los dispositivos IPv6**
IPv6 está desactivado salvo que se indique `--ipv6`. El descubrimiento activo de nuevas direcciones IPv6 no se ejecuta con
`--passive-only` ni en el perfil OT (salvo con `--active`), y solo encuentra los dispositivos que responden desde una
dirección construida a partir de su dirección de hardware. Los flujos IPv6 y el tráfico industrial decodificado necesitan
además `--ipv6-subnet` para sus prefijos. Consulte
[Conceptos](concepts.md#ipv6-opcional).

**Un protocolo industrial no muestra ningún dispositivo GOOSE, Sampled Values o PROFINET**
El tráfico de capa 2 se queda dentro de su switch o VLAN: replique el bus de estación (GOOSE), el bus de proceso (Sampled
Values) o el switch de celda (PROFINET). Sampled Values está desactivado hasta que se active en *Ajustes → Captura →
Interfaz de red* (hace falta reiniciar). Consulte la [Guía de OT](ot-guide.md#tráfico-de-capa-2-goose-sampled-values-profinet).

**Una parada o una descarga de programa de un Siemens S7-1200/1500 no generó ninguna alerta de comando de control**
No se notifica para S7comm-plus, de forma deliberada (vea la [Guía de OT](ot-guide.md#límites-que-conviene-conocer)). S7comm
clásico sí.

**Se rechaza un bloqueo**
La simulación indica por qué. Motivos habituales: el objetivo es el propio DENIS o la pasarela, está en la lista *Never
block these ...* de ese conector, la aplicación está desactivada o se ha alcanzado el límite por hora, o la dirección
aparece en una alerta `arp_conflict` abierta o la tienen ahora dos dispositivos en el inventario (marque la confirmación si
acepta que puede afectarse al dispositivo equivocado). Una liberación nunca se rechaza por estos motivos. Consulte
[Zonas y políticas](segmentation.md#conectores-de-aplicación).

**`--report-to` no hace nada**
Busque «--report-to ignored» en el registro: una dirección `http://` (sin `--report-to-allow-plain-http`) u otra dirección
no aceptable desactiva la retransmisión, y DENIS sigue sin ella.

## El navegador dice que la conexión no es privada / aviso de certificado

DENIS usa HTTPS con un certificado que creó él mismo, que los navegadores no conocen. Confíe una vez en la CA de DENIS (*Ajustes → Inicio de sesión y seguridad → Certificado HTTPS → Descargar el certificado de la CA*, o `tls/ca.pem` junto a la base de datos) o instale allí su propio certificado. Abra la consola por un nombre o dirección que cubra el certificado (`localhost`, el nombre de esta máquina, sus direcciones IP o un `--tls-name`); de lo contrario, el navegador informa de que el nombre no coincide. Un `curl` necesita `--cacert tls/ca.pem`.

## El paquete de diagnóstico (4.8.0)

Cuando alguien le ayude, dele el paquete de diagnóstico en lugar de describir el problema: **Ajustes, Este equipo, Paquete de
diagnóstico** (administradores de toda la instalación). Es un solo archivo, `denis-diagnostics-<date>.json.gz`, creado en
este equipo y no enviado a ningún sitio; usted decide quién lo recibe. **Mostrar lo que contiene el archivo** muestra
exactamente el JSON que guarda **Descargar el archivo**.

Qué contiene (una lista fija; no se lee nunca nada más):

* `version`: la versión del programa, cómo se compiló, el número de esquema de la base de datos y su mínimo de
  compatibilidad;
* `environment` y `host`: las cifras propias del equipo (vea [operaciones](operations.md#las-cifras-propias-del-equipo-480)),
  una muestra y los últimos 10 minutos de los gráficos del procesador;
* `health`: la respuesta de la página Estado, tal como la lee un administrador (las tareas en segundo plano tienen su
  propia sección);
* `capture`: cada interfaz de captura, su estado y contadores, y sus últimos cambios de estado;
* `jobs`: el estado de las tareas en segundo plano y su último error;
* `settings`: una breve lista fija de ajustes (captura, los interruptores de detección, el canal de actualización),
  ningún otro;
* `log`: las últimas 1.000 líneas de aviso y error del programa, cada una recortada a 256 caracteres. Se guardan solo en
  memoria (vacías tras un reinicio) y un valor tras una palabra como password o token se sustituye antes de guardar la
  línea.

Qué no contiene nunca: usuarios, hashes de contraseñas, sesiones, tokens de API, secretos de autenticador, los ajustes de
una integración o de un conector, un canal de notificación, la comunidad SNMP de un switch, la clave de datos, ninguna
fila de dispositivo ni de alerta.

**Direcciones.** De forma predeterminada, cada dirección IPv4 e IPv6, dirección de hardware (MAC) y nombre de host (también
los que aparecen dentro de las frases de Estado y en las líneas del registro) se sustituye por un marcador, `ip-1`,
`mac-3`, `host-2`, siempre el mismo marcador para la misma dirección dentro de un archivo; así un lector puede saber que dos
líneas tratan de un mismo dispositivo, pero no de cuál. Un nombre de host es el nombre de un switch o de un agente que
Estado enumera, o cualquier nombre con puntos que no termine como un archivo (`core.example.net`); la regla toma de más
antes que de menos. Marque **Incluir las direcciones (IP, de hardware y nombres de host)** para conservarlas. Una sección
que no se pudo leer dice `{"available": false, "why": "cannot_tell"}` y el motivo es una línea de aviso en el mismo
archivo.

Cada descarga se escribe en el registro de auditoría como `diagnostics.bundle` (qué secciones, con o sin direcciones,
cuántos bytes). Un token de API no puede crearlo, y el MSP tampoco; la consola de un cliente responde solo a su propio
administrador. Interfaz: `GET /api/diagnostics/preview`, `POST /api/diagnostics/bundle` ([API](api.md)). Mire el archivo
antes de pasarlo. Lo seguros que estamos: *verificado* para los secretos (una prueba construye un paquete a partir de un
almacén que contiene todo tipo de secreto que guarda DENIS), *mejor estimación* para los nombres privados que no son
un nombre de host (no se reconoce un valor de texto libre que usted haya escrito).

<!-- source-sha256: eb735c7fd3666b1915132dbdd5365c7dbdf719be8312e50463f172eb0ccf2596 -->
