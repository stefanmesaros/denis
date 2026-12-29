# Aplicación: RADIUS Change of Authorization / Disconnect, RFC 5176 (CoA)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/radius_coa.md).*

Estado: **Experimental.** Todo lo que sigue se construyó a partir de las RFC 2865, 2866, 2869 y 5176 y se comprobó contra un dispositivo de acceso simulado sobre UDP en las propias pruebas de DENIS. Nunca se ha ejecutado contra un controlador inalámbrico, un switch, un Cisco ISE, un Aruba ClearPass o un FreeRADIUS reales. Nada de lo que hay aquí figura como validado en hardware.

Uso de laboratorio: terminar una sesión (la acción anterior a la 4.1 de este conector) solo se permite mientras un administrador tenga activado *Permitir conectores experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*. Es el «bloqueo» anterior a la 4.1 con un nombre nuevo, así que no se necesita el segundo interruptor de las acciones nuevas. Liberar siempre funciona. *Finalizar este inicio de sesión en la red* es una acción nueva, así que necesita **ambos** interruptores: ese y *Permitir acciones experimentales (uso de laboratorio)*.

Además de los rechazos propios de este conector, toda acción a través de él pasa por las protecciones comunes de DENIS antes de que se envíe nada: se rechazan las direcciones de bucle local, sin especificar, de difusión y multicast, el propio DENIS, la puerta de enlace y una dirección o MAC en una alerta `arp_conflict` abierta, y una lista que DENIS no pueda leer hace que se rechace la acción.

**Un protocolo, no un fabricante.** DENIS habla con lo que ya haya autenticado la sesión: un controlador inalámbrico, un switch con RADIUS delante, Cisco ISE, Aruba ClearPass, FreeRADIUS o cualquier otra cosa que implemente la RFC 5176.

## Qué hace cada acción y qué no hace

| Acción | Qué hace DENIS | Qué no hace |
|---|---|---|
| **Finalizar sesiones** (`radius_disconnect`) | Envía un **Disconnect-Request** por UDP al dispositivo de acceso que autenticó la sesión y lee su respuesta. | Termina **una sesión** y no deja nada en el dispositivo. El dispositivo puede volver a iniciar sesión enseguida, y lo que la propia política del dispositivo de acceso le dé entonces no lo decide DENIS. **No es un bloqueo.** |
| **Finalizar este inicio de sesión en la red** (`radius_disconnect_session`, desde la 4.10.0) | Envía un **Disconnect-Request** para **un inicio de sesión registrado** del dispositivo ([contabilidad RADIUS](../radius-accounting.md)) y después espera el registro propio del dispositivo de acceso sobre el final. Vea [más abajo](#finalizar-este-inicio-de-sesión-en-la-red-una-sesión-registrada). | Como arriba: una sesión, no queda nada en el dispositivo, no es un bloqueo. Nunca es automático: ninguna regla ni Autopilot lo usa. |
| Bloquear dispositivo | **No admitido.** Un Disconnect de RADIUS termina una sesión. No es un bloqueo. | |
| Bloquear una conexión | **No admitido.** RADIUS no puede filtrar tráfico. | |
| Cuarentena | **No admitido.** El servidor RADIUS vuelve a aplicar una cuarentena por CoA en el siguiente inicio de sesión. La cuarentena de verdad corresponde a su servidor de políticas (ISE, ClearPass, FreeRADIUS). | |
| Desactivar puerto | **No admitido.** RADIUS no controla ningún puerto de switch. | |

**El CoA-Request de la RFC 5176 no está construido.** Cambia los atributos de una sesión sin terminarla, por ejemplo para moverla a una VLAN de cuarentena. Los atributos que lo hacen son específicos de cada fabricante (`Filter-Id` y pares AV de Cisco, VSA de Aruba y HPE), necesitan una ACL o VLAN que ya exista en el dispositivo de acceso, y el servidor RADIUS vuelve a aplicar su propia política en la siguiente autenticación. Construirlo aquí pondría el conector de un fabricante bajo la etiqueta de «un protocolo, no un fabricante». Si lo necesita, corresponde a su propio conector de fabricante o a su servidor de políticas.

### No hay nada que revertir

Un Disconnect no tiene deshacer y no deja estado en el dispositivo. Por eso:

* su **durabilidad es ninguna**: no queda nada en el dispositivo;
* el registro se cierra como **completado** en cuanto el dispositivo de acceso confirma (Disconnect-ACK); no hay hora de fin ni nada que hacer para el trabajo de caducidad;
* una **liberación no envía nada** y no tiene nada que restaurar. En la vía de acciones, una acción completada no se puede liberar («not active»). La antigua solicitud *Desbloquear* se retiró en la 4.9.0 (`410 retired`); un registro de la vía antigua se cierra con *Resuelto a mano…*, que tampoco envía ningún paquete.

## Finalizar este inicio de sesión en la red: una sesión registrada

**Experimental, nunca se ha ejecutado contra equipo real.** Con la [contabilidad RADIUS](../radius-accounting.md), DENIS sabe qué sesión tiene un dispositivo en un dispositivo de acceso. El botón **Finalizar este inicio de sesión en la red…** de un inicio de sesión actual en la ventana del dispositivo (*Inicios de sesión en la red*) abre el plan habitual para exactamente esa sesión. El botón se muestra solo cuando se cumple todo lo que sigue y usted puede hacerlo.

**Cuándo DENIS rechaza (y no envía nada).** La comprobación se ejecuta en el plan, de nuevo al Aplicar y una vez más en el mismo paso que marca la sesión justo antes del paquete:

| Código | Significado |
|---|---|
| `session_not_current` | El inicio de sesión ha terminado, o el dispositivo de acceso no lo ha comunicado dentro de su ventana de tiempo; o el receptor está apagado o se retiró la fuente. |
| `session_unclear` | Sus registros se contradicen entre sí (por ejemplo, un registro Interim de otro dispositivo con el mismo número). |
| `session_not_this_device` | No está ligado por su dirección de hardware a exactamente este dispositivo. |
| `session_incomplete` | El dispositivo de acceso no envió un número de sesión y un Calling-Station-Id que DENIS conserve exactamente como se envió. |
| `nas_mismatch` | La dirección NAS del conector no es el dispositivo de acceso que comunicó el inicio de sesión. Detrás de un repetidor (por ejemplo FreeRADIUS) cuenta la NAS-IP-Address del registro, no el repetidor. |
| `session_changed` | Desde el plan se ha convertido en otra sesión: otro número, usuario, dispositivo o dispositivo de acceso. |
| `disconnect_pending` | DENIS ya pidió el final de este inicio de sesión y esa acción sigue abierta. |
| `protected_connector` | Su dirección de hardware, nombre de usuario, dirección o número de sesión está en la lista del conector de objetivos que nunca se deben desconectar. |
| `session_needed`, `session_value`, `session_unreadable` | La petición no nombra ninguna sesión, o trae un valor tecleado; o DENIS no pudo leer sus propios registros. |

Las protecciones comunes de DENIS (la puerta de enlace, el propio DENIS, la lista «No tocar», etc.) se aplican como en todas las acciones.

**Qué se envía.** Acct-Session-Id y Calling-Station-Id exactamente como los escribió el dispositivo de acceso, NAS-IP-Address cuando el registro tiene una IPv4, Event-Timestamp y un Message-Authenticator firmado. Dos casillas de los ajustes del conector, ambas desactivadas de forma predeterminada, añaden el *audit-session-id* de Cisco y el User-Name. El dispositivo de acceso debe encontrar una sesión que coincida con todos ellos (documentado: RFC 5176, sección 3). El plan enumera los atributos; dice que se envía un User-Name, nunca cuál.

**Un acuse de recibo no es una prueba.** Tras un Disconnect-ACK, DENIS busca durante hasta 10 segundos una de estas cosas, y solo ellas hacen que la acción quede **completada**:

* el registro Stop propio del dispositivo de acceso para esa sesión, en el momento de la petición o después (se permiten 5 segundos de diferencia de reloj; hasta 5 minutos cuando DENIS recibió el registro después de la petición);
* un registro Start de una sesión nueva de la misma dirección de hardware en el mismo dispositivo de acceso después de la petición.

En caso contrario la acción queda **sin confirmar**: «El equipo de acceso confirmó la solicitud, pero aún no ha notificado el final de la sesión.» Cuando el registro llega más tarde, la acción pasa a completada por sí sola. Si el dispositivo de acceso sigue comunicando la sesión, la acción lo dice. Tras 10 minutos sin prueba, el registro se cierra como nunca confirmado. Un Disconnect-NAK es **fallido**, el silencio o una respuesta que no es genuina es **sin confirmar**; los reintentos y las respuestas son los mismos que se describen más abajo. Una sesión que solo se quedó callada, un dispositivo de acceso que se reinició o una sesión que el propio DENIS cerró como caducada no prueban nada. Si el reloj del dispositivo de acceso va más de 5 segundos atrasado, un nuevo inicio de sesión por sí solo no cuenta como prueba, y la acción puede quedar sin confirmar: mantenga activado NTP.

**Una liberación no envía nada** y cierra el registro; después se puede volver a intentar el inicio de sesión.

**Privacidad.** El nombre de usuario de la sesión se escribe en la entrada del registro de auditoría de la petición (`nac.radius_coa.session_disconnect`) y en ningún otro sitio: ni en el plan, ni en el registro de la acción, ni en sus pasos, ni en una notificación.

## El otro método no tiene datos de sesión, así que el plan dice qué envía

*Finalizar sesiones* (`radius_disconnect`) no usa **ningún dato de sesión RADIUS**, ni siquiera cuando DENIS recibe contabilidad. Un Disconnect-Request tiene que nombrar la sesión por un atributo que el dispositivo de acceso haya registrado, así que DENIS la nombra por **un atributo**, el que esté puesto en el conector como *atributo de sesión*:

| Atributo de sesión | Se envía como | De dónde obtiene DENIS el valor |
|---|---|---|
| `calling_station_id` | Calling-Station-Id (31) | la **dirección MAC** del dispositivo, escrita en el formato puesto en *MAC address format in Calling-Station-Id* (`dash_upper` `AA-BB-CC-DD-EE-FF` de forma predeterminada, `dash_lower`, `colon_upper`, `colon_lower`, `dot_lower` `aabb.ccdd.eeff`, `plain_lower`). Use el formato que registra su dispositivo de acceso; compara el atributo tal como lo guardó. |
| `framed_ip_address` | Framed-IP-Address (8) | la **dirección IPv4** del dispositivo |
| `user_name` | User-Name (1) | **usted lo teclea** (DENIS no conoce ningún nombre de usuario de un dispositivo) |
| `acct_session_id` | Acct-Session-Id (44) | **usted lo teclea** (DENIS no conoce ninguna sesión de contabilidad) |

* Un valor tecleado es el `params.value` de la acción (API) y se envía exactamente como se tecleó. Sin él, `user_name` y `acct_session_id` se **rechazan con el motivo** y no se envía nada. Para `calling_station_id` y `framed_ip_address`, una acción desde un dispositivo no necesita ningún valor tecleado.
* Cada paquete lleva además **NAS-IP-Address** (solo cuando el conector pone una) y un **Message-Authenticator** firmado con el secreto compartido. Nada más.
* El **plan** enumera exactamente esto: el Disconnect-Request, la dirección y el puerto del dispositivo de acceso, el atributo y su valor, la NAS-IP-Address, el número de intentos y la espera, y que no queda nada por deshacer. El secreto compartido nunca se muestra.
* Un dispositivo de acceso que no tiene ninguna sesión con ese valor responde con un Disconnect-NAK (`Session Context Not Found`, 503): la acción entonces **falla** con esa causa y no ha cambiado nada.

## Reintentos y respuestas

Un envío UDP y después como máximo **5** intentos más del **mismo** paquete (el mismo Identifier: una retransmisión, no una petición nueva), cada uno esperando como máximo **30 segundos** (los ajustes: *Reintentos* de 0 a 5, *Timeout* de 100 a 30000 ms). La espera está acotada y nunca es indefinida.

* **Disconnect-ACK**: se terminó la sesión. Completado.
* **Disconnect-NAK**: el dispositivo de acceso lo rechazó. Fallido, con su Error-Cause en el mensaje. No se reintenta. Desde la 4.5, un
  NAK con Error-Cause 503 (Session Context Not Found) que responde a una copia **reenviada** queda **sin confirmar**, no fallido: puede que la
  primera copia haya terminado la sesión y se haya perdido su respuesta.
* **Respuestas firmadas** (desde la 4.1.3): cuando una respuesta lleva un Message-Authenticator, debe coincidir con el secreto compartido, o la respuesta cuenta como no genuina (**sin confirmar**). Una respuesta **sin** él se acepta solo por su Response Authenticator, porque muchos dispositivos de acceso no firman sus respuestas; así que la comprobación de firma solo protege contra una respuesta firmada falsificada. Si su dispositivo de acceso firma todas las respuestas, marque **Exigir una respuesta firmada (Message-Authenticator)**: una respuesta sin firma se trata entonces también como no genuina. Desde la 4.1.4, DENIS además recuerda, por conector, que el dispositivo ha firmado una respuesta: a partir de entonces una respuesta sin firma cuenta como no genuina sin ninguna casilla, así que nadie en el camino puede colar una sin firma. Un dispositivo que nunca firma sigue funcionando como antes. Si un dispositivo realmente dejó de firmar (firmware nuevo, otro dispositivo en la misma dirección), marque **Mi dispositivo de acceso dejó de firmar sus respuestas**: se vuelven a aceptar respuestas sin firma.
* **Ninguna respuesta utilizable tras todos los intentos**, o una respuesta cuyo autenticador no coincide con el secreto: **sin confirmar**. DENIS no sabe si el dispositivo de acceso actuó. Una respuesta que no pasa la comprobación del autenticador no se lee ni se reintenta (significa un secreto erróneo, o una respuesta que no es del dispositivo configurado).
* No se envía nada en absoluto cuando se rechaza el plan, cuando un interruptor de laboratorio está desactivado o cuando falta el valor de la sesión.

**Cada copia pregunta primero a la compuerta (4.6.0).** El primer paquete y cada retransmisión salen solo con un
billete del permiso de la compuerta para esa acción, y el billete vuelve a preguntar, justo antes de la copia, si este
DENIS sigue siendo el autorizado a actuar (el arrendamiento de alta disponibilidad). Si no lo es, no se envía nada:
antes de la primera copia la acción falla con «DENIS sent nothing to the device»; entre dos copias se detiene y queda
**sin confirmar**, porque puede que la primera copia haya terminado la sesión. Esto no cambia nada más: el mismo
paquete, los mismos intentos, las mismas respuestas (documentado; comprobado con pruebas contra el dispositivo de
acceso simulado y con análisis del código fuente, no en equipo real).

## Configuración

1. En el dispositivo de acceso active la **Dynamic Authorization de la RFC 5176** (CoA / Disconnect) para la dirección de DENIS, y anote su puerto de escucha (UDP 3799, o 1700 en algunos) y el **secreto compartido** que DENIS debe usar. El dispositivo de acceso debe aceptar Disconnect-Requests de DENIS **[verify per vendor]**.
2. Decida qué atributo identifica una sesión en su dispositivo de acceso: **User-Name**, **Calling-Station-Id** (una dirección MAC en la mayoría), **Acct-Session-Id** (el más preciso, pero DENIS no lo conoce) o **Framed-IP-Address**. Prefiera `calling_station_id` o `framed_ip_address`: DENIS puede tomarlos de un dispositivo.
3. *Red → Equipos* → **RADIUS CoA** → **Añadir…**: la **dirección NAS** (una dirección IP sin más, sin nombre de host), el **puerto**, una **NAS-IP-Address** opcional, el **secreto compartido** (un secreto sellado), el **atributo de sesión**, el **formato de la dirección MAC**, los objetivos que nunca se deben desconectar (el propio DENIS, sus dispositivos de gestión; las MAC se comparan sea cual sea el separador que usen), un **tiempo de espera** y un **número de reintentos**, y si todas las respuestas deben ir firmadas.

## Huérfanos y el secreto

Un Disconnect no crea ningún objeto en el dispositivo de acceso, así que no hay nada que enumerar ni retirar. El **secreto compartido** se lee del almacén de secretos cifrado para esa única acción y nunca se escribe en el libro, en el registro de auditoría, en un paso ni en una notificación.

## Qué está verificado

Solo contra el dispositivo de acceso simulado de `src/nac_radius_coa/orch_tests.rs` (y las pruebas del autenticador de `src/nac_radius_coa.rs`, que comprueban el HMAC-MD5 de la RFC 2202 y un Request y un Response Authenticator derivados a mano): el Calling-Station-Id en todos los formatos, el Framed-IP-Address, User-Name y Acct-Session-Id tecleados; el rechazo cuando DENIS no tiene valor para el atributo, para un dispositivo sin MAC o sin dirección IPv4 y para un valor protegido; la declaración del plan sobre lo que se envía; NAK con su causa, silencio tras los intentos idénticos acotados, un primer paquete perdido repetido, una respuesta con el secreto erróneo; una liberación que no envía nada; el secreto en ninguna fila, paso o entrada de auditoría; los rechazos de laboratorio que envían cero paquetes; cada acción no admitida rechazada con cero paquetes; solo se construyen Disconnect-Requests. **No verificado en ningún dispositivo de acceso real.**

*Finalizar este inicio de sesión en la red* (`src/nac_radius_coa/session_tests.rs`, `src/radius/target_tests.rs`, `src/radius/confirm_tests.rs`): el paquete byte a byte contra una referencia calculada fuera de DENIS, cada rechazo con cero paquetes, una sesión que cambia entre el plan y el Aplicar, cada respuesta con y sin el registro de contabilidad, el registro tardío, el arrendamiento de alta disponibilidad perdido, la liberación y que el nombre de usuario está solo en el registro de auditoría. **No verificado en ningún dispositivo de acceso real**: si acepta estos atributos juntos, si envía el registro Stop después de un Disconnect y con qué causa.

Comportamientos que son datos del fabricante no demostrados (marcados como **[verify]**):

* Si un dispositivo de acceso dado exige el Message-Authenticator (DENIS siempre lo envía) y si acepta Disconnect-Requests para el atributo que usted eligió.
* Cómo escribe un fabricante el Calling-Station-Id (de ahí el ajuste de formato) y si lo compara sin distinguir mayúsculas y minúsculas.
* Si un dispositivo de acceso realmente descarta la sesión con un Disconnect-ACK, y cuánto tarda el suplicante en volver a autenticarse.
* IPv6: NAS-IPv6-Address (RFC 3162) no está implementado, así que la NAS-IP-Address es solo IPv4. Framed-IP-Address es solo IPv4.

## Límites

* Transitorio: termina una sesión; el dispositivo puede volver a iniciar sesión enseguida.
* Un dispositivo de acceso por instancia de conector.
* Una dirección MAC en un formato que el dispositivo de acceso no reconoce no nombra ninguna sesión; el NAK lo dice.
* Para mantener fuera a un cliente de forma permanente, recházelo en la política de su servidor RADIUS; vale también para un controlador inalámbrico Cisco Catalyst 9800 (el [conector Catalyst 9800](../nac/ciscowlc.md) también solo termina una sesión y no escribe ningún bloqueo).

## Credenciales

Un único secreto compartido RADIUS (`nac.radius_coa.shared_secret`), en el almacén de secretos cifrado.

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **MAC address format in Calling-Station-Id (dash_upper, dash_lower, colon_upper, colon_lower, dot_lower o plain_lower)**: cómo escribe DENIS la dirección MAC de un dispositivo en Calling-Station-Id cuando usted termina una sesión desde un dispositivo. Su dispositivo de acceso compara el atributo como lo registró, así que use su formato: AA-BB-CC-DD-EE-FF es dash_upper (el predeterminado), aabb.ccdd.eeff es dot_lower. Un valor que usted teclea se envía exactamente como lo teclea.
- **Exigir una respuesta firmada (Message-Authenticator)**: márquelo cuando su switch o punto de acceso firme todas las respuestas con un Message-Authenticator. DENIS trata entonces una respuesta sin firma como falsificada, de modo que nadie en el camino puede comunicar que una sesión terminó. Desmarcado, se acepta una respuesta sin firma.
- **Mi dispositivo de acceso dejó de firmar sus respuestas**: una vez que su switch o punto de acceso ha firmado una respuesta, DENIS espera que todas las posteriores estén firmadas y trata una sin firma como falsificada. Márquelo solo si el dispositivo realmente dejó de firmar (firmware nuevo, otro dispositivo en la misma dirección): se vuelven a aceptar respuestas sin firma hasta que firme una: la primera respuesta firmada después desmarca de nuevo la casilla (auditado como `nac.radius.signing_resumed`). Apuntar el conector a otro dispositivo de acceso, o retirarlo, olvida que el anterior firmaba.
- **Enviar también el identificador de sesión de auditoría de Cisco**: solo para *Finalizar este inicio de sesión en la red*. Márquelo cuando un dispositivo de acceso Cisco responda que no encuentra la sesión (Error-Cause 503). DENIS añade entonces el `audit-session-id` con el que se comunicó el inicio de sesión, cuando lo había.
- **Enviar también el nombre de usuario**: solo para *Finalizar este inicio de sesión en la red*. Márquelo cuando su dispositivo de acceso quiera el User-Name en un Disconnect-Request. DENIS añade el nombre con el que se comunicó el inicio de sesión; un nombre más largo que el que DENIS conserva íntegro hace que se rechace la acción.
- **Enviar también la hora (Event-Timestamp)** (4.10.1): desactivado de forma predeterminada. DENIS pone entonces la hora también en el Disconnect-Request ordinario, para que quien grabe uno no pueda volver a enviarlo más tarde; solo ayuda cuando el dispositivo de acceso comprueba la hora (RFC 5176, sección 6.3). Un dispositivo con el reloj mal puesto ignora entonces todas las solicitudes, sin responder (la acción queda *sin confirmar*), así que configure NTP en él y pruebe primero con un dispositivo. *Finalizar este inicio de sesión en la red* siempre envía la hora.

<!-- source-sha256: 9def2964211e316d072d426de6c992707cf4b50c1208b6fc8c196f6b41ef1cf9 -->
