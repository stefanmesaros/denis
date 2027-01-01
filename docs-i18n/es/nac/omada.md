# Aplicación: TP-Link Omada

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/omada.md).*

Controla los clientes de un sitio de un controlador TP-Link Omada SDN (los puntos de acceso, switches y puertas de enlace que gestiona) y los lee para el mapa.

Estado: **ya no es Experimental (4.4.2).** El 5 de noviembre de 2026 se probaron en un Omada Controller 5.15.24.19 real, con un ER605 y un EAP110, la conexión, el inicio de sesión, el sitio, los dispositivos, los clientes y la marca `blocked` propia de un cliente, y la llamada de bloqueo del propio controlador desconectó un cliente Wi-Fi en unos dos segundos. Lo que el registro todavía no contiene es un bloqueo hecho por DENIS en un cliente cableado y el efecto medido en su tráfico (vea más abajo *Verificado y no verificado*); esas partes están etiquetadas en esta página como todavía no probadas. El resto de esta página se construyó a partir de lo que TP-Link publica sobre la Open API, el propio archivo OpenAPI del controlador y el código de integraciones de otras personas, y se comprueba contra un controlador Omada simulado en las propias pruebas de DENIS.

Uso de laboratorio: ninguno. El bloqueo de cliente es una acción como cualquier otra validada: necesita el interruptor de emergencia (*Permitir que los administradores bloqueen dispositivos desde DENIS*), el permiso de la cuenta y la contraseña al Aplicar. Este conector es nuevo en la 4.4 y no tiene ningún botón de bloqueo antiguo. Todo pasa por el diálogo Responder: un plan que usted lee, una confirmación, un plazo (una hora de forma predeterminada) y una liberación que DENIS también hace por su cuenta cuando se acaba el tiempo. Liberar una acción siempre funciona.

Además de los rechazos propios del conector, toda acción a través de él se rechaza para una dirección de bucle local, sin especificar, de difusión o multicast, para el propio DENIS y para la puerta de enlace, para cualquier cosa de la lista «No tocar» y de *No bloquear nunca estas direcciones MAC*, y para una dirección en una alerta `arp_conflict` abierta (salvo que el administrador marque una casilla para aceptarlo), antes de que se envíe nada. El conector añade: se rechaza un dispositivo que el propio controlador gestiona en el sitio (un punto de acceso, un switch o la puerta de enlace), y también un cliente que tenga la propia dirección del controlador o una de las direcciones del propio DENIS.

## Etiquetas de evidencia

Cada afirmación de esta página sobre la interfaz o el equipo de TP-Link lleva una de estas tres etiquetas:

* **documentado**: comprobado en una página que TP-Link publica (leída el 2 de noviembre de 2026).
* **mejor estimación**: de memoria, de una respuesta de la comunidad o del código de otras personas; no comprobado en nada que TP-Link publique.
* **verificado**: comprobado en equipo real, con la fecha. Lo que está verificado figura al final, en [Verificado y no verificado](#verificado-y-no-verificado); ninguna otra línea lo está.

## Qué puede hacer DENIS en un controlador Omada

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Bloquear dispositivo** (`client_block`) | `POST .../clients/{mac}/block` para un cliente del sitio configurado (mejor estimación), releído en la lista de clientes bloqueados del controlador. | No bloquea una dirección, solo una MAC. No termina una sesión abierta de un cliente que el controlador no gestiona. |
| Liberación | `POST .../clients/{mac}/unblock`, solo mientras el controlador siga enumerando al cliente como bloqueado. | Nunca desbloquea un cliente que no haya bloqueado. |
| Cuarentena, bloquear un flujo, desactivar un puerto, finalizar una sesión | **No se ofrece.** | Vea *Qué no se ofrece y por qué*. |

DENIS nombra a un cliente por su **dirección MAC**; una dirección IP no puede nombrar a un cliente de Omada, así que se rechaza una petición que solo nombre una dirección. El texto que usted escribió (el motivo) nunca se envía al controlador.

## Qué no se ofrece y por qué

* **Finalizar una sesión / reconectar (Wi-Fi).** Integraciones de terceros usan `POST .../clients/{mac}/reconnect` (mejor estimación). Las páginas de TP-Link que DENIS pudo comprobar no lo documentan, así que no se ofrece.
* **Bloquear un flujo.** El controlador bloquea clientes y tiene sus propias reglas de cortafuegos de puerta de enlace; DENIS no escribe reglas en él.
* **Cuarentena a otra red y desactivación de un puerto de switch.** La Open API tiene llamadas de switch y de puerto (mejor estimación), pero aquí no se comprobó nada, así que figuran como no construidas.

## Bloquear dominio: no se ofrece (4.5)

Omada tiene **URL Filtering** (reglas de puerta de enlace y reglas EAP) en los ajustes del controlador (documentado en las preguntas frecuentes de TP-Link), con entradas de dominios comodín. DENIS no encontró ninguna llamada documentada de la Open API que cree una regla así (mejor estimación: no se publica ninguna), así que *Bloquear dominio* **no se ofrece** en Omada. No se probó nada. En su lugar, bloquee en un cortafuegos las direcciones a las que se resuelve el nombre (*solo direcciones, pueden cambiar*), o cree usted mismo la regla de filtrado de URL en el controlador.

## Configuración en el controlador

1. **Una app de Open API.** En la vista *Global* del controlador: *Settings → Platform Integration → Open API → Add New App* (documentado). Elija el modo **Client**, pensado para el uso entre sistemas sin que inicie sesión un usuario (documentado). Dé a la app un rol (vea *Permisos*). El controlador muestra entonces el **Client ID** y el **Client Secret** (el secreto tras un icono de ojo), el **Omada ID** y la **Interface Access Address** (documentado).
2. **La dirección.** Un controlador de software responde por defecto en el puerto 8043 (mejor estimación), por ejemplo `https://192.0.2.10:8043`. La Open API no se ofrece para un controlador al que se llega a través de la nube de TP-Link (documentado: la opción no se muestra para un controlador local al que se accede por la nube). Escriba la *Interface Access Address* que muestra el controlador.
3. **En DENIS** (*Red → Equipos → Añadir un conector → TP-Link Omada*): **Dirección del controlador**, **Omada ID**, **Client ID**, **Secreto de cliente** (se guarda sellado como `nac.omada.client_secret`), el **sitio** (nombre o identificador), las MAC que nunca se deben bloquear y los ajustes TLS siguientes.

![Red, Equipos con conectores para TP-Link Omada, Cisco Catalyst 9800 y MikroTik](../../../docs/img/network-equipment-connectors.png)

![El diálogo del conector para TP-Link Omada: dirección, Omada ID, Client ID, secreto, sitio y la opción de solo lectura](../../../docs/img/equipment-omada.png)

## Permisos

La app necesita leer sitios, dispositivos y clientes, y bloquear y desbloquear clientes. Que un rol de nivel lector pueda hacer las lecturas, y qué rol pueda bloquear, es la **mejor estimación**: una integración de terceros informa de que una app de solo lectura no puede controlar dispositivos. Si *Probar conexión* pasa pero un bloqueo se rechaza con HTTP 403, dé a la app un rol que pueda gestionar clientes.

## TLS

* **Certificado fijado (recomendado).** Un controlador de software suele tener un certificado autofirmado. Deje marcado *Verificar el certificado TLS* y pegue el certificado del controlador (PEM) en *Certificado del controlador fijado (PEM, para un certificado autofirmado)*; entonces solo se confía en él si es ese.
* **Verificación desactivada.** Desmarque *Verificar el certificado TLS* para un laboratorio. La conexión está cifrada pero no autenticada.

Nunca se siguen redirecciones: el secreto viaja solo a la dirección de los ajustes. Cambiar la dirección, los ajustes TLS o el certificado fijado mientras se conserva el secreto guardado necesita su contraseña de DENIS (la misma regla que para todos los conectores).

## Cómo inicia sesión DENIS

DENIS inicia sesión como la app con el flujo de credenciales de cliente de OAuth2: `POST /openapi/authorize/token?grant_type=client_credentials` con el cuerpo JSON `{omadacId, client_id, client_secret}` (mejor estimación: una respuesta de la comunidad de TP-Link), y envía el token de acceso en la cabecera `Authorization: AccessToken=<token>` (documentado: el artículo de soporte de TP-Link dice que el prefijo debe ser `AccessToken=`). La respuesta es un sobre `{errorCode, msg, result}`; `errorCode` 0 es éxito y `-44106` es «client id or secret invalid» (mejor estimación). El token vive solo en memoria, lo comparten todas las llamadas de este conector, se renueva cuando el controlador dice que ha caducado (error `-44112`/`-44113` o HTTP 401, mejor estimación) y nunca se escribe en el almacén, en el libro ni en la auditoría.

## Qué pregunta DENIS al controlador

| Llamada | Por qué | Etiqueta |
|---|---|---|
| `GET /api/info` (sin inicio de sesión) | Comparar el `omadacId` del controlador con el Omada ID de los ajustes; leer su versión. Un controlador que no responde se prueba sin la comparación. | mejor estimación |
| `GET /openapi/v1/{omadacId}/sites` | Encontrar el sitio por nombre o identificador. Dos sitios con el mismo nombre se rechazan. | mejor estimación |
| `GET .../sites/{siteId}/devices` | Los dispositivos gestionados, para que DENIS nunca bloquee uno. | mejor estimación |
| `POST /openapi/v2/{omadacId}/sites/{siteId}/clients` con `{page, pageSize, scope, filters}` | La lista de clientes v2 (una consulta, no un cambio): `scope` 0 todos los clientes, 3 clientes bloqueados. DENIS lee hasta 10 páginas de 1000. | mejor estimación |
| `POST .../clients/{mac}/block`, `.../unblock` | Los únicos cambios. La MAC se escribe como la enumera el controlador (`AA-BB-CC-DD-EE-FF`). | mejor estimación |

**El bloqueo se comprueba releyéndolo.** Con la lista de clientes v2, DENIS lee la lista de clientes bloqueados (`scope` 3). Un controlador sin esa lista (el controlador 5.15.24.19 responde HTTP 404, **verificado** el 5 de noviembre de 2026) se comprueba a través del registro propio del cliente, `GET .../clients/{mac}`, cuya marca `blocked` figura en el archivo OpenAPI del propio controlador (**documentado**; DENIS la lee igual antes y después del cambio). Si no hay ninguna de las dos, o el registro no lleva la marca, DENIS se niega a bloquear. Se rechaza un cliente que el controlador ya bloquea (DENIS no se apropia de un bloqueo que no hizo), y también un cliente que el controlador no conoce.

## Probar conexión

*Probar conexión* inicia sesión, compara el Omada ID, encuentra el sitio, cuenta los dispositivos gestionados y los clientes bloqueados y **no escribe nada**. Los únicos `POST` que envía son el inicio de sesión y la consulta de la lista de clientes.

**Un controlador que cuenta más de lo que enumera (4.11.0).** Algunas listas llegan con un total mayor que las filas que da el
controlador (mejor estimación: filas que la aplicación no puede ver). DENIS comprueba un bloqueo contra los
dispositivos que el controlador enumera y no puede reconocer los que faltan como propios del controlador. Desde la
4.11 la vista previa lo dice en una advertencia que una persona tiene que confirmar, y nada automático bloquea a un
cliente en un controlador así. *Probar conexión* dice los dos números. Ponga sus puntos de acceso, switches y puertas
de enlace en *No bloquear nunca estas direcciones MAC*. Una liberación no se ve afectada. Una lista de dispositivos
más larga de lo que DENIS lee (10 páginas) sigue rechazando el
bloqueo, y también una lista de clientes bloqueados más corta que su total (como antes), porque el bloqueo no se podría volver a leer.

## Leer los clientes (opcional)

Con *Leer los clientes y dispositivos que ve este controlador (solo lectura)* marcado, DENIS enumera en el mapa y en las páginas de los dispositivos los clientes del sitio (MAC, dirección, nombre, Wi-Fi o cable, SSID, señal, VLAN, punto de acceso o switch y puerto) y los dispositivos gestionados, cada tres minutos, con esperas crecientes tras un fallo. Nunca cambia nada en el controlador; las peticiones son el inicio de sesión, los `GET` anteriores y las dos consultas de lista. Las listas están acotadas (5000 clientes, 1000 dispositivos, 10 páginas), y una lista cortada por un límite se marca como parcial. El padre de cada dispositivo gestionado (su enlace ascendente) procede de `uplinkDeviceMac` y `uplinkDevicePort` de la lista de dispositivos o, cuando faltan, de `POST .../devices/uplink-info` con `{deviceMacs}` (mejor estimación); un padre que el controlador no nombra queda desconocido. El `lastSeen` de un cliente se lee como milisegundos cuando es muy grande y como segundos en caso contrario (mejor estimación). Un controlador sin la lista v2 se lee con `GET .../clients` (los clientes en línea; mejor estimación).

## Cuando el controlador ya no devuelve un cliente bloqueado (4.5)

A un controlador sin la lista de clientes v2 (5.15.24.19) se le pregunta por el registro propio de un cliente. Un cliente bloqueado que el
controlador no devuelve (errorCode -41011, un cliente sin conexión que ha caducado en él) no es una lectura del bloqueo: la comprobación horaria
mantiene la acción en efecto, y la liberación pide igualmente al controlador que lo desbloquee (una respuesta de que el cliente no
existe cuenta como que no queda nada que desbloquear). Una fila cuyo registro carece del sitio o del cliente dice que se desbloquee el cliente en
el controlador y se marque la acción como resuelta. Un bloqueo de una dirección MAC privada (aleatorizada) dice en el plan que el
dispositivo puede volver con otra.

## Qué registra DENIS

La fila del libro se escribe antes de que cambie nada (`unconfirmed`), la entrada de auditoría antes de tocar el conector, y cada petición que cambia algo es un paso. La fila contiene la MAC, la dirección del controlador y el sitio; los datos para deshacer contienen el identificador del sitio y cómo escribe la MAC el controlador. Una liberación o un final automático desbloquean solo mientras el controlador siga enumerando al cliente como bloqueado; si un administrador lo desbloqueó a mano, DENIS no escribe nada y registra un paso omitido. DENIS no crea ningún objeto en el controlador, así que no hay nada que buscar ni limpiar como huérfano.

## Retirarlo todo a mano

En el controlador, *Clients*: busque el cliente y elija *Unblock* (o retírelo de la lista de bloqueados).

## Verificado y no verificado

* **documentado**: la Open API existe con un modo Client para el uso entre sistemas; la app se crea en *Settings → Platform Integration → Open API*; el controlador muestra Client ID, Client Secret, Omada ID e Interface Access Address; la cabecera `Authorization` necesita el prefijo `AccessToken=` (artículo de soporte de TP-Link 109315). La referencia con todas las rutas y cuerpos la sirve el propio controlador (*Online API Document* en el mismo menú) y no está en una página pública, así que **ninguna de las rutas pudo comprobarse allí**.
* **mejor estimación**: todo lo demás de lo anterior: la llamada del token y su cuerpo, los campos de la respuesta, los códigos de error, todas las rutas, la lista de clientes v2 con `scope`, la forma de escribir la MAC, la página de identidad del controlador, los nombres de los campos de dispositivos y clientes, el puerto 8043, los roles. Fuentes: un hilo de la comunidad de TP-Link sobre la llamada del token y el código de dos integraciones de terceros (una integración de Home Assistant y un servidor MCP para Omada), leídos el 2 de noviembre de 2026.
* **verificado**, 5 de noviembre de 2026, TP-Link Omada Controller 5.15.24.19 (software, Docker) con un ER605 v2.30 (firmware 2.4.5) y un EAP110(EU) v4.0 (firmware 5.1.2): la página de identidad del controlador (`/api/info`, `omadacId`, `controllerVer`), el inicio de sesión (credenciales de cliente) y la cabecera `AccessToken=`, la lista de sitios, la prueba de conexión, la lectura de los dispositivos y de los clientes (la lista de clientes v1, porque este controlador responde 404 a la lista v2), un cliente Wi-Fi con su dirección, SSID y punto de acceso. **Todavía no verificado en este controlador:** el bloqueo y la liberación en sí, el efecto en el tráfico, un cliente cableado.
* **Verificado contra un controlador local simulado sobre TLS, en el conjunto de pruebas**: el inicio de sesión y su cabecera, un solo inicio de sesión compartido por todas las llamadas, un token renovado tras caducar (error y HTTP 401), un secreto erróneo, una redirección del inicio de sesión que no se sigue, el sitio por nombre o identificador, la paginación, los rechazos que no deben enviar nada (un dispositivo gestionado, la propia dirección del controlador, una MAC protegida, un cliente ya bloqueado, un cliente desconocido, un controlador sin la lista v2), el bloqueo con su relectura, la liberación (también cuando se desbloqueó el cliente a mano), un controlador que dice que no, una respuesta perdida tras el cambio y que el secreto no está en ninguna ruta, fila ni paso.

## Qué hardware lo verificaría

Un controlador Omada de cualquier tipo (un controlador de software en un PC, o un controlador de hardware OC200/OC300) con un punto de acceso (un EAP) y un cliente en él. Después: *Probar conexión*; bloquear y liberar un cliente Wi-Fi por MAC con tráfico en marcha (¿pierde el cliente su conexión, y con qué rapidez?); bloquear un cliente cableado detrás de un switch Omada; comprobar que la lista de clientes bloqueados coincide; comprobar qué puede hacer un rol con menos permisos.

## Límites

* Un sitio por conector. Un controlador con varios sitios necesita un conector por sitio.
* Solo una MAC; sin dirección IP, sin flujo, sin cuarentena.
* No se sabe con qué rapidez el controlador descarta un cliente bloqueado, ni si se corta un cliente cableado detrás de un switch no gestionado.
* Los clientes que no aparecen en la lista de clientes del controlador no se pueden bloquear. Un cliente que se acaba de conectar puede tardar un momento en aparecer: espere un poco y elija después *Comprobar de nuevo* en el plan.

## Cambios de configuración (4.6.0, Experimental)

Desactivado hasta que marque *Avisarme cuando se registre un cambio en el registro de auditoría de este sitio (Experimental)* en este conector. Cada
15 minutos DENIS lee la entrada más reciente del registro de auditoría del sitio (`GET /openapi/v1/{omadacId}/sites/{siteId}/audit-logs?page=1&pageSize=1`)
con la app de Open API del conector (solo GET, no se escribe nada) y toma solo su hora. Dice **que se registró un cambio
en el registro de auditoría del controlador para este sitio**, nunca qué cambió ni quién lo hizo: el texto de la entrada, sus valores antiguos y
nuevos y el nombre de la persona se descartan sin leerlos. No se usa el registro de auditoría global del controlador (se mueve con los inicios de sesión
web). Los bloqueos y desbloqueos del propio DENIS se escriben en el mismo registro del sitio y se marcan como de DENIS. No se midió cuánto tiempo
conserva el controlador su registro de auditoría; un registro que se haya podado o borrado es un punto de partida nuevo, nunca un
cambio. Medido en un controlador de software Omada con un ER605 y un EAP110 (verificado; no se registró la versión del
controlador); detalles, límites y lo que sigue abierto: [Cambios de configuración](../config-changes.md#omada-el-registro-de-auditoría-del-sitio).

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Omada ID**: se muestra junto a la app de Open API en el controlador (Settings, Platform Integration, Open API).
- **Sitio (nombre o id)**: el único sitio del controlador sobre el que actúa este conector.
- **No bloquear nunca estas direcciones MAC**: enumere el propio DENIS, su puerta de enlace, el controlador y cualquier dispositivo que nunca se deba cortar. De todos modos se rechaza un punto de acceso, switch o puerta de enlace gestionados del sitio.
- **Leer los clientes y dispositivos que ve este controlador**: solo lectura. Activado de forma predeterminada en un conector nuevo. Un conector creado antes de la 4.3 lee los clientes solo después de que un administrador lo marque.
- **Avisarme cuando se registre un cambio en el registro de auditoría de este sitio (Experimental)** (4.6.0): desactivado de forma predeterminada. Solo lectura: cada 15 minutos DENIS lee solo la hora de la entrada más reciente del registro de auditoría del sitio, con la misma app de Open API, y dice cuándo apareció una entrada nueva. Nunca conserva lo que dice la entrada, sus valores antiguos o nuevos ni quién la hizo. Los bloqueos y desbloqueos del propio DENIS se escriben en el mismo registro y se marcan como de DENIS. Vea [Cambios de configuración](../config-changes.md#omada-el-registro-de-auditoría-del-sitio).

## 4.6.2: un cliente que el controlador ya no conoce

Documentado a partir del código; no probado en un controlador. La liberación de un cliente cuyo registro el controlador ya no responde
(un cliente sin conexión puede seguir bloqueado) es «no determinable», nunca «liberado»: DENIS sigue pidiendo al controlador que lo desbloquee,
y cuando el controlador responde que no conoce al cliente, la acción sigue abierta con la frase *The Omada
controller has no record of this client any more*. Compruebe los clientes bloqueados en el controlador y marque la acción como resuelta
a mano. Una respuesta de registro de cliente que no es un registro es un error, nunca «cliente desconocido».

<!-- source-sha256: 0d4a08c2e23f5d512599d300be8b6cb0918c09c21097056a7e52eb63fcb17440 -->
