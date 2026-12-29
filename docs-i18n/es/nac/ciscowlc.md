# Aplicación: controlador inalámbrico Cisco Catalyst 9800 (WLC)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/ciscowlc.md).*

Lee para el mapa los clientes y los puntos de acceso de un controlador inalámbrico Cisco Catalyst 9800 (IOS XE), y puede terminar la sesión de un cliente inalámbrico. **No** bloquea un cliente de forma permanente: para eso, rechace el cliente en la política del servidor que lo identifica (RADIUS), o bloquéelo en un cortafuegos. El [conector RADIUS CoA](../nac/radius_coa.md) también termina una sesión; no deja fuera a un cliente.

Estado: **Experimental.** Nada de lo que hay aquí figura como validado en hardware (vea [Validación de la aplicación](../nac/validation.md)).

Uso de laboratorio: terminar una sesión solo se permite mientras un administrador tenga activados tanto *Permitir conectores experimentales (uso de laboratorio)* como *Permitir acciones experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*. Este conector es nuevo en la 4.4 y no tiene ningún botón de bloqueo antiguo. Todo pasa por el diálogo Responder: un plan que usted lee, una confirmación y un registro en el libro. Terminar una sesión no deja nada que devolver, así que liberarla no escribe nada.

Además de los rechazos propios del conector, toda acción a través de él se rechaza para una dirección de bucle local, sin especificar, de difusión o multicast, para el propio DENIS y para la puerta de enlace, para cualquier cosa de la lista «No tocar» y de *No actuar nunca sobre estas direcciones MAC*, y para una dirección en una alerta `arp_conflict` abierta (salvo que el administrador marque una casilla para aceptarlo), antes de que se envíe nada. El conector añade: se rechaza un punto de acceso del controlador, así como un cliente que no aparezca como cliente inalámbrico (se rechazan los clientes cableados y de la LAN de invitados), un cliente que el controlador no enumere y un cliente que tenga la propia dirección del controlador o una de las direcciones del propio DENIS.

## Etiquetas de evidencia

Cada afirmación de esta página sobre la interfaz o el equipo de Cisco lleva una de estas tres etiquetas:

* **documentado**: comprobado en una página o un archivo que Cisco publica (leído el 2 de noviembre de 2026): los archivos YANG públicos `vendor/cisco/xe/17151` del repositorio YangModels y el capítulo RESTCONF de la *Programmability Configuration Guide, Cisco IOS XE 17.18.x*.
* **mejor estimación**: de memoria, de informes de campo o del código de otras personas; no comprobado en nada que Cisco publique.
* **verificado**: comprobado en equipo real, con la fecha. **Nada de este conector está verificado todavía.**

## Qué puede hacer DENIS en un Catalyst 9800

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Finalizar sesiones** (`client_delete`) | Una llamada RESTCONF, `POST /restconf/operations/Cisco-IOS-XE-wireless-client-rpc:apf-ms-delete-all` con la MAC del cliente (la llamada está documentada; la forma de su URL y su cuerpo son la mejor estimación). Después mira una vez la tabla de clientes. | No es un bloqueo. El cliente puede volver a unirse enseguida, y muchos lo hacen. No toca la configuración del controlador. |
| Bloquear dispositivo, bloquear un flujo, cuarentena, desactivar un puerto | **No se ofrece.** | Vea *Qué no se ofrece y por qué*. |

DENIS nombra a un cliente por su **dirección MAC**; se rechaza una dirección IP. El texto que usted escribió (el motivo) nunca se envía al controlador.

Después de la llamada, DENIS lee una vez la entrada del cliente en la tabla de clientes (a los 3 segundos aproximadamente) y registra una de tres notas: el controlador ya no enumera al cliente, el cliente está conectado de nuevo (se dice claramente que es normal en muchos dispositivos) o no se pudo leer la tabla. Ninguna de las tres cambia el resultado: la llamada se aceptó.

## Qué no se ofrece y por qué

* **Un bloqueo permanente.** En un Catalyst 9800, un bloqueo duradero por MAC es un cambio de la configuración del controlador (una entrada de exclusión o denegación guardada con la configuración en ejecución); la única llamada por cliente que Cisco publica en los modelos que DENIS comprobó es la eliminación anterior. DENIS no escribe la configuración del controlador. **Para mantener fuera a un cliente, ponga en el servidor RADIUS una política que lo rechace, o bloquéelo en un cortafuegos.** El [conector RADIUS CoA](../nac/radius_coa.md) solo termina la sesión en curso (el 9800 acepta Disconnect de RFC 5176 de un cliente dynamic-author configurado: mejor estimación); sin esa política el cliente puede iniciar sesión de nuevo enseguida.
* **La CLI.** `clear wireless client mac-address <mac>` existe como orden, pero DENIS nunca construye una línea de órdenes ni envía texto a un intérprete: si no hay ninguna llamada en los modelos, la función no se construye. En IOS XE anterior a 17.14, el RPC no está en los modelos públicos (documentado: la revisión del módulo 2024-03-01, versión 1.3.0, «Added RPC for client deauthentication», aparece por primera vez en los archivos de 17.14.1), así que esos controladores se leen pero no se desconectan, y *Probar conexión* lo dice.
* **Cuarentena, flujos, puertos.** DENIS no cambia la VLAN ni la política de un cliente en el controlador, no escribe reglas en él, y un controlador inalámbrico no tiene un puerto de switch que apagar a través de él.

## Configuración en el controlador

Active RESTCONF sobre HTTPS con autenticación local y cree un usuario dedicado:

```
aaa new-model
aaa authentication login default local
aaa authorization exec default local
username denis-wlc privilege 15 secret <a long password>
restconf
ip http secure-server
ip http authentication local
```

* `restconf` e `ip http secure-server` están **documentados**. AAA está **documentado** como requisito para RESTCONF (la guía muestra `aaa new-model`, `aaa authentication login default ... local` y `aaa authorization exec default ... local`). `ip http authentication local` es la **mejor estimación** (aparece en configuraciones de campo, no en la página de la guía).
* **Nivel de privilegio.** La guía menciona usuarios «definidos con acceso de nivel de privilegio 15» (documentado) y no muestra ninguna forma de leer los datos inalámbricos con menos. Que un **usuario de solo lectura** (por ejemplo `privilege 1`, o privilegio 15 limitado por autorización de órdenes o por un rol) pueda leer los datos operativos inalámbricos por RESTCONF es la **mejor estimación**: pruebe primero `privilege 1`, y si *Probar conexión* responde HTTP 401 o 403, el usuario necesita más. DENIS en sí solo lee (`GET`) y envía el único `POST` descrito arriba, pero la cuenta que usted cree puede hacer todo lo que permita su privilegio, así que dele una contraseña larga, no la use para nada más y limite quién puede llegar al servidor HTTPS, por ejemplo con una lista de acceso en el servidor HTTP (`ip http access-class`; la sintaxis exacta de su versión es la mejor estimación).
* La dirección es `https://<controller>` (puerto 443). RESTCONF se sirve en `/restconf` (documentado).
* Un conector nuevo lee los clientes de forma predeterminada; vea *Leer los clientes* más abajo.

En DENIS (*Red → Equipos → Añadir un conector → Controlador inalámbrico Cisco Catalyst 9800 (WLC)*): **Dirección del controlador**, **Usuario**, **Contraseña** (se guarda sellada como `nac.cisco_wlc.password`), las MAC que nunca se deben tocar y los ajustes TLS siguientes.

## TLS

* **Certificado fijado (recomendado).** El certificado del controlador suele ser autofirmado. Deje marcado *Verificar el certificado TLS* y pegue el certificado del controlador (PEM) en *Certificado del controlador fijado (PEM, para un certificado autofirmado)*; entonces solo se confía en él si es ese.
* **Verificación desactivada.** Desmarque *Verificar el certificado TLS* para un laboratorio. La conexión está cifrada pero no autenticada.

Nunca se siguen redirecciones: la contraseña viaja solo a la dirección de los ajustes. Cambiar la dirección, los ajustes TLS o el certificado fijado mientras se conserva la contraseña guardada necesita su contraseña de DENIS (la misma regla que para todos los conectores).

## Cómo inicia sesión DENIS

HTTP Basic en cada petición (`Authorization: Basic base64(user:password)`), nada se conserva entre llamadas, JSON en ambos sentidos (`Accept` y `Content-Type: application/yang-data+json`, documentado). La contraseña nunca se escribe en el almacén, en el libro ni en la auditoría.

## Qué pregunta DENIS al controlador

Todas las lecturas son `GET /restconf/data/<module>:<container>/<list>` (raíz y tipo de medio documentados). Los nombres de módulo y de hoja están **documentados** (los archivos YANG públicos); que el controlador los sirva al usuario configurado con la forma JSON habitual de RESTCONF es la **mejor estimación**.

| Datos | Por qué | Etiqueta |
|---|---|---|
| `Cisco-IOS-XE-wireless-access-point-oper`: `ap-name-mac-map` (`wtp-name`, `wtp-mac`, `eth-mac`) | Los puntos de acceso, sus MAC de radio y Ethernet; DENIS nunca actúa sobre uno. | documentado |
| mismo módulo: `capwap-data` (`wtp-mac`, `name`, `wtp-ip`, `ap-state`, `device-detail/static-info/ap-models/model`) | Nombre, dirección y modelo de cada punto de acceso. | documentado |
| mismo módulo: `lldp-neigh` (`wtp-mac`, `neigh-mac`, `port-id`) | El switch y el puerto del que cuelga un punto de acceso. | documentado (significado de `neigh-mac`: mejor estimación) |
| `Cisco-IOS-XE-wireless-client-oper`: `common-oper-data` (`client-mac`, `ap-name`, `client-type`, `co-state`, `username`) | Los clientes, su punto de acceso y su estado. | documentado |
| mismo módulo: `dot11-oper-data` (`vap-ssid`, `ap-mac-address`), `traffic-stats` (`most-recent-rssi`), `policy-data` (`res-vlan-id`), `sisf-db-mac` (`ipv4-binding/ip-key/ip-addr`) | SSID, señal, VLAN y dirección de un cliente. | documentado |
| `Cisco-IOS-XE-native:native/version`, `/hostname` | La versión y el nombre de host para *Probar conexión* y la versión mostrada. Opcional: un usuario que no pueda leerlos funciona igualmente. | mejor estimación |
| `POST /restconf/operations/Cisco-IOS-XE-wireless-client-rpc:apf-ms-delete-all` | El único cambio (vea más arriba). | RPC y entradas documentado; forma de la URL y respuesta 204 mejor estimación |

Una lista se lee con el selector documentado `fields` cuando la respuesta sería grande; si el controlador responde HTTP 400, se le vuelve a preguntar sin él. Los parámetros de consulta `offset` y `limit` **no están documentados** para IOS XE y no se usan: una lista se lee en una sola petición, limitada a 16 MB y a 6000 filas, y una lista cortada por un límite es una lectura parcial, nunca una suposición.

## Probar conexión

*Probar conexión* lee la lista de puntos de acceso, la lista de clientes y, si el usuario puede, la versión y el nombre de host. **No escribe nada** (solo envía `GET`). Dice si la versión es anterior a 17.14.

## Leer los clientes (opcional)

Con *Leer los clientes y dispositivos que ve este controlador (solo lectura, experimental)* marcado, DENIS enumera en el mapa y en las páginas de los dispositivos los clientes del controlador (MAC, dirección, Wi-Fi o cable, SSID, señal, VLAN, punto de acceso) y los puntos de acceso (nombre, modelo, dirección), cada dos minutos, con esperas crecientes tras un fallo. Nunca cambia nada en el controlador. Las listas están acotadas (5000 clientes, 1000 puntos de acceso), y una lista cortada por un límite o rechazada se marca como parcial. Una lista de detalle que el usuario no pueda leer (señal, VLAN, dirección) omite ese detalle.

* **Enlace ascendente de un punto de acceso.** DENIS dibuja un punto de acceso bajo el switch solo cuando el punto de acceso lo informa en su tabla de vecinos **LLDP** (`lldp-neigh`): la MAC del vecino y su puerto. La tabla CDP (`cdp-cache-data`) nombra a un vecino por identificador de dispositivo y dirección, no por MAC, así que no se usa. Un punto de acceso necesita tener LLDP activado (mejor estimación: en su perfil AP join) y un switch que lo envíe. Un punto de acceso que no informa de ningún vecino no tiene enlace ascendente; DENIS no lo adivina. El padre de todos los puntos de acceso es el propio controlador.
* La MAC del punto de acceso es su MAC **Ethernet** de `ap-name-mac-map` cuando el controlador la da (la dirección que el punto de acceso muestra en el cable); si no, su MAC de radio.

## Qué registra DENIS

La fila del libro se escribe antes de que cambie nada (`unconfirmed`), la entrada de auditoría antes de tocar el conector, y la llamada es un paso con la nota posterior sobre la tabla de clientes. La fila contiene la MAC y la dirección del controlador. DENIS no crea ningún objeto en el controlador, así que no hay nada que buscar ni limpiar como huérfano.

## Retirarlo todo a mano

DENIS no crea nada en el controlador. Retire el usuario que creó y, si ya no necesita RESTCONF, `no restconf`.

## Verificado y no verificado

* **documentado**: la raíz RESTCONF y el tipo de medio JSON; `restconf` e `ip http secure-server`; AAA como requisito; los parámetros `fields` y `depth`; los modelos, listas y hojas de la tabla anterior; el RPC `apf-ms-delete-all` con sus entradas (`mac-addr`, `ip-addr` o `user-name`, y `zone-id`), y que está en los modelos desde los archivos de 17.14.1.
* **mejor estimación**: `ip http authentication local`; que un usuario de privilegio 1 (solo lectura) pueda leer los datos inalámbricos; la URL, el cuerpo y la respuesta exactos de la llamada RPC; que `native/version` y `native/hostname` se puedan leer; que se respete el selector `fields` con esas rutas; el significado de `neigh-mac`; que los vecinos CDP y LLDP estén presentes cuando los puntos de acceso los tienen activados; el comportamiento de `ip http access-class`.
* **verificado**: nada. No se ha usado ningún Catalyst 9800 real.
* **Comprobado contra un controlador local simulado sobre TLS, en el conjunto de pruebas**: inicio de sesión Basic en cada petición, una contraseña errónea, una redirección que no se sigue, un selector `fields` rechazado, una lista ausente, vacía, prohibida, hostil o demasiado larga, la lectura de clientes, puntos de acceso y enlace ascendente LLDP, los rechazos que no deben enviar nada (un punto de acceso, un cliente cableado, un cliente desconocido, la propia dirección del controlador, una MAC protegida, una dirección IP), la desconexión con su nota sobre la tabla de clientes, un controlador sin la llamada, un controlador que dice que no, una respuesta perdida, y que la contraseña no está en ninguna ruta, fila ni paso.

## Qué hardware lo verificaría

Un Catalyst 9800 (una máquina virtual 9800-CL basta para los modelos y el inicio de sesión; **los clientes y los vecinos de los puntos de acceso necesitan un punto de acceso real y un cliente**, por ejemplo un punto de acceso de la serie Catalyst 9100 y un teléfono) con IOS XE 17.14 o posterior. Después: *Probar conexión* con un usuario de solo lectura y con un usuario de privilegio 15; leer los clientes y puntos de acceso y comparar con la vista propia del controlador; comprobar el enlace ascendente LLDP con LLDP activado y desactivado; terminar la sesión de un cliente Wi-Fi y observar si vuelve a unirse; probarlo en una versión de IOS XE anterior a 17.14; comprobar el conector RADIUS CoA contra el mismo controlador para el bloqueo duradero.

## Límites

* Solo terminar una sesión; sin bloqueo permanente, sin dirección IP, sin flujo, sin cuarentena.
* Que un cliente vuelva a unirse enseguida es normal; terminar su sesión no es una forma de mantenerlo fuera.
* Solo clientes inalámbricos. Se rechazan los clientes cableados y de la LAN de invitados.
* Un controlador con IOS XE anterior a 17.14 se lee pero no se desconecta.
* Un controlador por conector. A un par de alta disponibilidad se llega por su dirección de gestión; no se sabe qué ocurre en una conmutación durante una lectura.

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Usuario**: un usuario local del controlador; dele solo los derechos que esto necesita.
- **No actuar nunca sobre estas direcciones MAC**: enumere el propio DENIS, su puerta de enlace, el controlador y cualquier dispositivo que nunca se deba cortar. De todos modos se rechaza un punto de acceso del controlador.
- **Leer los clientes y dispositivos que ve este controlador**: solo lectura. Activado de forma predeterminada en un conector nuevo. Un conector creado antes de la 4.3 lee los clientes solo después de que un administrador lo marque.

## 4.6.2: respuestas que no se pueden leer

Documentado a partir del código; no probado en un controlador. Una respuesta 200 que no sea JSON, o que no sea un objeto que contenga la lista,
es un error: la comprobación de puntos de acceso rechaza en lugar de leer «no hay puntos de acceso», y la mirada tras la desconexión dice
que no se pudo leer la tabla en lugar de «el cliente ya no está».

<!-- source-sha256: fb2e15e25a387dbe11448c6e3165c76ffa2ee9df2a7f55d7f99c5254f6210895 -->
