# Aplicación: Cisco Secure Firewall Management Center (FMC)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/ftd_fmc.md).*

Controla cortafuegos Cisco Secure Firewall Threat Defense (FTD) que se gestionan de forma centralizada (antes Firepower Management Center).

Estado: **el bloqueo de dispositivo mediante el objeto dinámico está verificado en el entorno de pruebas DevNet de Cisco, en un FMC 7.7.12 virtual, el 29 de octubre de 2026. Todo lo demás de este conector es Experimental.** «Verificado» significa exactamente lo que se ejecutó: *Probar conexión*; el plan; la aplicación, que terminó `enforced` (la asignación de dirección se añadió al objeto dinámico, confirmado por la relectura de DENIS y por un inicio de sesión independiente y nuevo en el FMC); la liberación, que terminó `restored` (la asignación había desaparecido de nuevo, confirmado del mismo modo); y el objeto de prueba se eliminó después. Fue un FMC virtual, no un dispositivo físico, y DENIS no lo llama equipo real. Todavía Experimental, comprobado solo contra un FMC simulado en las propias pruebas de DENIS: el bloqueo mediante un grupo de red (con despliegue), la cuarentena (objeto dinámico y grupo de red) y el bloqueo de flujo con una regla de denegación. Finalizar sesiones no es posible mediante la API REST de FMC.

Uso de laboratorio: el bloqueo de dispositivo mediante el objeto dinámico no necesita ningún interruptor de laboratorio. Todas las demás acciones de este conector necesitan los dos interruptores de *Ajustes → Política de respuesta*: *Permitir conectores experimentales (uso de laboratorio)* y *Permitir acciones experimentales (uso de laboratorio)*, y llevan la marca Experimental. Liberar una acción y retirar lo que DENIS creó siempre funciona.

Esta página es para un dispositivo FTD gestionado por un FMC. Un dispositivo FTD gestionado en el propio equipo (FDM) es otro conector.

## Dos formas de actuar y cuál elegir

| | Objetos dinámicos | Grupos de red y despliegues |
|---|---|---|
| Se usa para | Bloquear dispositivo, Cuarentena | Bloquear dispositivo, Cuarentena, **Bloquear flujo** |
| Qué escribe DENIS | Una dirección añadida a (y más tarde retirada de) las *asignaciones* de un objeto dinámico que usted creó | Un objeto de host, añadido a un grupo de red que usted creó (o, para un flujo, una regla de acceso de denegación al principio de la política de acceso), y después un **despliegue** |
| Despliegue | **Ninguno.** FMC envía el cambio a los dispositivos (necesita FMC 7.0 o posterior, **[verify]**) | **Sí.** Un trabajo que tarda desde unos segundos hasta unos diez minutos |
| Cambios pendientes de otras personas | No se tocan | Un despliegue lleva consigo todos los cambios pendientes de los dispositivos indicados, así que DENIS **rechaza** mientras otro administrador tenga alguno |
| Velocidad | Segundos | Minutos |

Use objetos dinámicos cuando pueda. Use grupos de red cuando su versión de FMC no tenga API de objetos dinámicos, o cuando quiera bloquear un solo flujo. En un FMC en el que también trabajan otras personas, prefiera los objetos dinámicos: un despliegue publica los cambios pendientes de todos en los dispositivos indicados, y DENIS se niega a desplegar mientras haya alguno.

## Qué puede hacer DENIS

| Acción | Método | Qué escribe DENIS | Qué no hace |
|---|---|---|---|
| **Bloquear dispositivo** | `dynamic_object` | La dirección del dispositivo, como una asignación del objeto dinámico que usted indicó para los bloqueos. | Nunca crea ni edita la regla de acceso que usa el objeto. Retira solo una dirección que él mismo puso, y rechaza una dirección que ya está en el objeto. |
| **Bloquear dispositivo** | `network_group` | Un objeto de host `denis-<tag>-<id>`, añadido al grupo de red que usted indicó para los bloqueos, y después un despliegue a los dispositivos que enumeró. | Nunca crea ni edita la regla que usa el grupo. Rechaza un grupo vacío y nunca saca el último miembro de un grupo. |
| **Cuarentena** | `quarantine_dynamic_object`, `quarantine_network_group` | Lo mismo, en un segundo objeto dinámico o grupo de red que usted creó para la cuarentena. | Nunca crea una regla de permiso y nunca edita sus reglas. Lo que puede alcanzar un dispositivo en cuarentena lo deciden sus propias reglas de acceso para ese objeto o grupo (DHCP, DNS, un servidor de remediación). DENIS no las comprueba. |
| **Bloquear flujo** | `deny_rule` | Una regla de acceso de **bloqueo** `denis-<tag>-<id>` para exactamente un host de origen, un host de destino y, opcionalmente, un protocolo y puerto o rango de puertos, colocada al principio de la política de acceso que usted indicó y comprobada allí, más un objeto de host para cada dirección, y después un despliegue. En ambos sentidos: una segunda regla `denis-<tag>-<id>-r`. | Solo con el interruptor por instancia *Permitir que DENIS cree reglas de denegación en este cortafuegos*. Solo denegación: ningún camino del código construye una regla allow, trust o monitor. Nunca una red, un nombre ni una dirección que no sean los dos hosts. No se construye ICMP. |
| Desactivar puerto | No disponible | | Un cortafuegos no tiene ningún puerto de acceso que DENIS pueda apagar. |
| Finalizar sesiones | No disponible | | FMC no tiene ninguna llamada REST que termine las conexiones de una dirección. |

Cada objeto que DENIS crea lleva `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` en su descripción (un objeto de host) o en su comentario (una regla de acceso). El texto que usted escribió como motivo nunca se envía al FMC. DENIS solo elimina objetos que llevan su propia etiqueta de propietario. Un objeto con un nombre al estilo de DENIS que no lleve la etiqueta nunca se toca, y la acción se rechaza.

Una asignación de objeto dinámico es solo una dirección: no tiene nombre ni descripción, así que no lleva marcador. DENIS registra en los datos de deshacer de la acción que la dirección no estaba antes en el objeto, y la vuelve a sacar solo gracias a ese registro. Por eso las asignaciones no se enumeran como huérfanas.

## El despliegue

Un cambio en la configuración del FMC no hace nada en un dispositivo hasta que un trabajo de despliegue lo envía, y **un despliegue lleva consigo todos los cambios pendientes de los dispositivos que nombra, sin importar quién los hiciera, y afecta a todos los dispositivos que incluye.** Es el dato más importante sobre grupos de red y reglas en un FMC, y DENIS trata el despliegue como parte de la acción, no como una nota al pie:

* **DENIS se niega a desplegar mientras otra persona tiene cambios pendientes.** Antes de la primera escritura lee los cambios pendientes de los dispositivos que usted enumeró (`deployabledevices` y `pendingchanges`, quién hizo cada uno) y rechaza cuando alguno pertenece a otra cuenta. Si no puede leer quién los hizo, rechaza también. Los vuelve a leer justo antes de desplegar. Su propio trabajo anterior de DENIS sin terminar, hecho con la misma cuenta de FMC, no cuenta.
* **El despliegue se espera.** DENIS inicia el trabajo y consulta su estado durante hasta diez minutos, también para una liberación. El cuadro Responder, el plan y la liberación lo dicen (4.11.0). La acción permanece *pendiente* mientras espera, y los pasos registran cuánto tardó.
* **Nunca se da por hecho un despliegue.** La acción está *aplicada* solo cuando el trabajo informó éxito, los dispositivos indicados no muestran nada pendiente y la configuración se relee como DENIS la escribió. Un trabajo que sigue en marcha cuando termina la espera, o cuya respuesta se pierde, deja la acción *sin confirmar*: sigue activa, caduca como cualquier otra, y una comprobación o liberación posterior la resuelve.
* **Un despliegue que falla no publica nada.** DENIS elimina sus propios objetos pendientes (no hace falta un despliegue para eso, porque no se desplegó nada). La acción termina *fallida*. Si incluso esa retirada se rechaza, termina *parcial* y se puede liberar.
* **Liberar** despliega de nuevo la retirada cuando algo de la acción pudo haber llegado a los dispositivos (un despliegue que terminó sin una respuesta utilizable cuenta). Una liberación que necesita un despliegue mientras otro administrador tiene cambios pendientes **no cambia nada y sigue activa**, de forma bien visible, y se vuelve a intentar más tarde.
* **Qué dispositivos.** El despliegue va a los dispositivos indicados en los ajustes del conector, por nombre o identificador, y solo a ellos. Una política de acceso asignada también a otros dispositivos deja en esos dispositivos un cambio pendiente que nadie despliega; asígnela solo a los dispositivos indicados.
* **Interrupción.** Según qué más esté pendiente, un despliegue puede interrumpir brevemente la inspección de tráfico en un dispositivo (FMC reinicia el proceso de inspección para algunos cambios, **[verify]**). El plan lo dice en toda acción que despliega.

Los cambios de objetos dinámicos no necesitan nada de esto y no los retienen los cambios pendientes de otras personas.

## Configuración

1. **Una cuenta de FMC dedicada** para DENIS, con acceso a la API REST. Su rol necesita leer y escribir objetos (objetos de red, grupos de red y, para los objetos dinámicos, objetos dinámicos), leer y escribir la política de acceso (solo para los bloqueos de flujo), leer dispositivos y desplegar configuración (solo para grupos de red y bloqueos de flujo). Un rol personalizado con exactamente esos derechos es mejor que Administrator (**[verify]** los nombres exactos de los permisos de su versión de FMC). Restrinja el inicio de sesión de la cuenta a la máquina de DENIS si su FMC lo permite. Use una cuenta distinta de las que usan las personas en la interfaz web: los cambios pendientes se distinguen por el nombre de la cuenta, y los propios de DENIS son los que no le importan. Un nuevo inicio de sesión con la misma cuenta también puede terminar el token de la sesión anterior (visto en FMC 7.7.12: «Access token invalid» mientras una persona había iniciado sesión con la cuenta de DENIS).
2. **Objeto de bloqueo (modo de objeto dinámico).** En FMC cree un objeto dinámico de tipo IP (*Objects → Object Management → Dynamic Objects*) y **su propia regla de acceso** que bloquee el tráfico desde o hacia él, arriba en la política. Escriba su nombre en *Nombre del objeto dinámico de bloqueo*.
3. **Grupo de bloqueo (modo de grupo de red, opcional).** Cree un grupo de red con **al menos un miembro** (un host de relleno como 192.0.2.255, una dirección de documentación que nunca se enruta) y su propia regla que lo bloquee. FMC no conserva un grupo vacío, y DENIS se niega a usar uno vacío. Escriba su nombre en *Nombre del grupo de red de bloqueo*.
4. **Objeto o grupo de cuarentena (opcional).** Lo mismo, para la cuarentena, y **sus propias reglas de acceso** que permitan lo que necesita un dispositivo en cuarentena (DHCP, DNS, NTP, el servidor de remediación) y bloqueen el resto. Déjelo vacío para desactivar la cuarentena.
5. **Dispositivos en los que desplegar** (modos de grupo de red y de flujo): los dispositivos FTD por nombre o identificador, como los muestra FMC.
6. **Política de acceso** (solo bloqueos de flujo): el nombre de la política de acceso en la que DENIS escribe sus reglas de denegación.
7. *Red → Equipos* → **Cisco Secure Firewall Management Center (FMC)** → **Añadir…**: URL base, usuario, contraseña, opcionalmente el dominio, los objetos y grupos de arriba, los dispositivos, la política, *No bloquear nunca estas direcciones IP* (el propio DENIS, la puerta de enlace, el FMC, las direcciones de gestión del FTD). Con un certificado autofirmado del FMC, pegue el certificado en *Certificado del FMC fijado (PEM, para un certificado autofirmado)* en lugar de desactivar la verificación.
8. **Bloqueos de flujo:** marque *Permitir que DENIS cree reglas de denegación en este cortafuegos* solo si acepta que DENIS escriba reglas de acceso en este cortafuegos. Está desactivado de forma predeterminada, y DENIS no creará ninguna regla mientras esté desactivado; una regla creada antes se retira igualmente al liberar su acción. Activarlo necesita de nuevo su contraseña y queda escrito en el registro de auditoría. Una regla de denegación equivocada puede cortar tráfico.

## Qué forma tiene un bloqueo de flujo

La regla es `denis-<tag>-<id>`, acción **BLOCK** (no block-with-reset), origen un objeto de host `denis-<tag>-<id>-src`, destino `denis-<tag>-<id>-dst` y, para un protocolo, el literal de puerto de destino (TCP es el protocolo 6, UDP el 17, un solo puerto o un rango, o el protocolo entero cuando no se da ningún puerto), registrada al inicio de la conexión. Se crea en la sección obligatoria con *insertar antes de la regla 1*, así que queda la primera. Después DENIS vuelve a leer las reglas: solo las reglas propias de DENIS (misma etiqueta de propietario) pueden estar antes. Si no quedó arriba, DENIS la retira y la acción termina *fallida*. Tras el despliegue vuelve a comprobar lo mismo. Una política vacía no acepta posición. La comprobación periódica de las acciones activas lee las reglas en la política de acceso en la que la acción las escribió (su identificador queda registrado), no en la que hoy nombran los ajustes; un FMC al que no se puede llegar, que rechaza el inicio de sesión o responde un error es *no determinable*, nunca *retirada* (4.6.1).

Las reglas que la política hereda de una política de acceso superior, y las reglas de prefiltro, se evalúan antes que las reglas de esta política y todavía pueden permitir el flujo. DENIS no puede verlas; el plan lo dice. Las reglas de acceso de FTD comparan las direcciones reales (sin traducir), así que un destino detrás de un NAT estático se compara por su dirección real, no por la pública: indique la dirección real en el bloqueo (documentado por Cisco para el ASA y mostrado en sus ejemplos para el FTD; no verificado por nosotros en un dispositivo). Las conexiones que ya están abiertas pueden continuar hasta que el dispositivo las reevalúe.

## Tokens, dominios y límites de la API

* **Inicio de sesión.** DENIS inicia sesión con el nombre y la contraseña de la cuenta (autenticación Basic, una petición de token) al comienzo de cada acción y no conserva ningún token después. Use una cuenta solo para DENIS: otro inicio de sesión con la misma cuenta puede terminar el token de DENIS en mitad de una acción. Un token dura 30 minutos; cuando uno caduca en mitad de una acción, DENIS lo renueva (hasta tres renovaciones) y después vuelve a iniciar sesión. La contraseña solo va en la cabecera `Authorization` de la petición de token, se lee del almacén de secretos cifrado y nunca se registra ni se escribe en el libro.
* **Dominios.** Sin un nombre de dominio se usa el dominio predeterminado de la cuenta. Un dominio dado por nombre o UUID se busca en la lista que devuelve FMC al iniciar sesión, y DENIS se niega a ejecutarse cuando la cuenta no tiene acceso a él. Mientras el conector tiene acciones activas, se rechaza un cambio de dominio igual que un cambio de dirección (*acciones de aplicación activas*): su liberación buscaría en el otro dominio. Lo mismo vale para el dominio de un servidor Check Point Multi-Domain.
* **Límite de peticiones.** La API de FMC acepta unas 120 peticiones por minuto desde una dirección (**[verify]**). DENIS se regula por debajo de ese límite. Cuando FMC responde 429, espera el `Retry-After` que se le da (como máximo 30 segundos, como máximo tres veces) y repite la petición, que no se procesó. Cuando se agota la espera, la acción se rechaza sin cambiar nada, nunca se marca como «desconocida».
* **Listas** se leen página a página, como máximo 40 páginas de 200.
* **Respuestas perdidas.** Una escritura que FMC aceptó pero cuya respuesta se perdió es *desconocida*: DENIS vuelve a leer el resultado, y los nombres de los objetos son deterministas, así que un reintento encuentra lo que ya está ahí en lugar de crear un segundo.
* **De una en una.** Para un grupo de red (que se sustituye entero) y para las reglas, DENIS mantiene un cerrojo por conector mientras trabaja, vuelve a leer el grupo justo antes de escribir y comprueba después que no falta nada de lo que había en el grupo. Si otra persona cambió el grupo en ese momento y se perdió una entrada, DENIS la vuelve a poner y se detiene.

## Huérfanos

DENIS enumera los objetos de host y las reglas de acceso que llevan su etiqueta de propietario pero no pertenecen a ninguna acción activa, y retira uno solo cuando usted lo pide, y solo cuando lleva la etiqueta. Un objeto de host retirado se saca primero de sus grupos de bloqueo y de cuarentena (nunca dejando un grupo vacío). Retirar un huérfano despliega cuando hay dispositivos indicados, con el mismo rechazo mientras otro administrador tenga cambios pendientes. Los objetos con otra etiqueta de propietario pertenecen a otra instalación de DENIS y se ignoran.

## Qué está verificado

**Contra un FMC activo, 29 de octubre de 2026.** Secure Firewall Management Center 7.7.12 en el entorno de pruebas DevNet de Cisco (un FMC compartido con un FTD 7.2.9 virtual gestionado), con el DENIS 4.3.0 publicado. Fue una prueba de la API REST: allí no se desplegó nada, y no es una prueba en hardware.

* `POST /api/fmc_platform/v1/auth/generatetoken` con autenticación Basic responde 204 con el token de acceso, el token de renovación y `DOMAIN_UUID` en cabeceras cuyos nombres llegan en otra combinación de mayúsculas que la documentada (DENIS lee los nombres de cabecera sin distinguir mayúsculas).
* Listados de la versión del servidor, dispositivos, grupos de red, hosts, redes, objetos dinámicos y políticas de acceso; creación y eliminación de un objeto dinámico.
* Las llamadas de asignación. DENIS 4.3.0 enviaba `POST .../object/dynamicobjects/{id}/mappings?action=add` (y `?action=remove`), que FMC 7.7.12 rechaza con HTTP 400 («Invalid query parameter for the POST operation»): FMC no tiene ningún parámetro `action`, y también se rechaza todo `DELETE` sobre las asignaciones. Las formas que funcionan, y que DENIS usa ahora:
  * añadir: `POST .../object/dynamicobjects/{id}/mappings` con `{"mappings": ["192.0.2.77"]}` (201);
  * retirar: `POST .../object/dynamicobjectmappings` con `{"remove": [{"mappings": ["192.0.2.77"], "dynamicObject": {"id": "...", "name": "...", "type": "DynamicObject"}}]}` (201); el mismo punto de acceso admite `{"add": [...]}`;
  * releer: `GET .../object/dynamicobjects/{id}/mappings` (DENIS lee `items[]` como direcciones sueltas u objetos con `mapping`, y `mappings[]`).
* Un plan de un bloqueo mediante un objeto dinámico.

**Contra el FMC simulado** de `src/nac_ftd_fmc/tests.rs` y `src/nac_ftd_fmc/tests/orch_tests.rs` (el simulado rechaza el parámetro `action` como el real): el inicio de sesión, la búsqueda del dominio, la renovación y el reemplazo del token, la paginación, la regulación del ritmo, el tratamiento del 429 y el certificado fijado; *Probar conexión* de la consola (solo lectura); las asignaciones de objetos dinámicos (añadir, retirar por el punto de acceso masivo, la relectura de presencia y ausencia, una dirección que ya está, un objeto ausente o de tipo erróneo, respuestas perdidas); los bloqueos y la cuarentena por grupo de red con un despliegue (objeto de host, escritura del grupo, despliegue, liberación con un segundo despliegue); los cambios pendientes de otro administrador (en el momento del plan, entre el plan y la aplicación, ilegibles y en la liberación); un despliegue lento, que falla, que se rechaza o que nunca termina; un grupo vacío y el último miembro; un grupo que pierde un miembro durante la escritura; objetos ajenos con nombres al estilo de DENIS; reglas de flujo (posición, ambos sentidos, puerto, política vacía, una regla que no queda arriba, creación rechazada, respuesta perdida); huérfanos por marcador.

**No verificado:** si los dispositivos gestionados aplican después la asignación del objeto dinámico; la cuarentena; el modo de grupo de red y las reglas de flujo (necesitan un despliegue, que no se hizo en el FMC compartido del entorno de pruebas); los huérfanos; la alta disponibilidad.

Comportamientos que todavía son datos del fabricante no demostrados (marcados como **[verify]** en el código):

* Los dispositivos reciben un cambio de asignación de un objeto dinámico **sin un despliegue** (FMC 7.0 o posterior).
* Un `PUT` de grupo de red sustituye la lista `objects` y acepta el cuerpo tal como se leyó, sin `links` ni `metadata`. FMC no conserva un grupo vacío.
* `POST .../policy/accesspolicies/{id}/accessrules?section=mandatory&insertBefore=1` pone la regla la primera; al listar las reglas se devuelven en orden de evaluación; `newComments` vuelve como `commentHistoryList`. El nombre de una regla puede tener 50 caracteres (los de DENIS tienen como máximo 40).
* `GET .../deployment/deployabledevices` enumera los dispositivos con cambios pendientes; `GET .../deployabledevices/{id}/pendingchanges` nombra quién los hizo (`lastUser`); `POST .../deployment/deploymentrequests` responde con una tarea cuyo estado informa `GET .../job/taskstatuses/{id}` (éxito, en curso, fallida).
* Crear o eliminar un objeto de host que ninguna política usa no hace que un dispositivo muestre cambios pendientes.
* El número de peticiones que permite la API (120 por minuto), la vida del token (30 minutos) y las tres renovaciones.
* Que un despliegue reinicie el proceso de inspección, y qué pasa con el tráfico entretanto, depende de los cambios que lleve y de sus ajustes de FTD.

## Límites

* Solo objetos y grupos de red, reglas de acceso y objetos dinámicos. No se lee ni escribe ninguna política NAT, de prefiltro, de intrusión ni de archivos.
* La colocación de reglas es el principio de la sección obligatoria de una sola política de acceso. No se ofrece otro anclaje.
* Hosts IPv4 e IPv6, nunca una red, un rango ni un nombre.
* El tráfico entre dos dispositivos de la misma subred no pasa por el cortafuegos, y ninguna regla en él lo detiene.
* Una asignación de objeto dinámico no tiene marcador, así que DENIS no puede ni enumerar ni limpiar las asignaciones de las que perdió el rastro.
* No hay lógica de herencia de dominios hijos Multi-Domain: los objetos se leen y escriben en el único dominio que usted nombre.

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Nombre de dominio Multi-Domain (opcional)**: el dominio de FMC en el que trabaja DENIS, por nombre o UUID. Déjelo vacío para usar el dominio predeterminado de esta cuenta. La cuenta debe tener permiso para leer y escribir objetos en este dominio.
- **Nombre del objeto dinámico de bloqueo**: el objeto dinámico que usted creó para los bloqueos. DENIS añade una dirección bloqueada a sus asignaciones y la vuelve a sacar. FMC envía el cambio a los dispositivos sin un despliegue (necesita FMC 7.0 o posterior). Usted escribe la regla de acceso que bloquea el tráfico desde o hacia este objeto; DENIS nunca la crea ni la edita. Déjelo vacío para desactivar esta forma de bloqueo.
- **Nombre del objeto dinámico de cuarentena (opcional)**: el objeto dinámico que usted creó para la cuarentena. DENIS mete un dispositivo en él y lo vuelve a sacar, y nada más: lo que puede alcanzar lo deciden sus propias reglas de acceso. DENIS nunca crea una regla de permiso. Déjelo vacío para desactivar esta forma de cuarentena.
- **Nombre del grupo de red de bloqueo (opcional)**: un grupo de red que usted creó para los bloqueos, usado con un despliegue en lugar de un objeto dinámico. DENIS le añade un objeto de host y después despliega a los dispositivos indicados más abajo. El grupo ya debe tener al menos un miembro. Un despliegue lleva consigo todos los cambios pendientes de esos dispositivos, así que DENIS se niega a escribir mientras otro administrador tenga allí cambios pendientes.
- **Nombre del grupo de red de cuarentena (opcional)**: un grupo de red que usted creó para la cuarentena, usado con un despliegue. DENIS le añade un objeto de host y lo vuelve a sacar, y despliega cada vez. Lo que puede alcanzar el grupo lo deciden sus propias reglas de acceso. El grupo ya debe tener al menos un miembro.
- **Dispositivos de despliegue (nombres o identificadores)**: los dispositivos FTD que reciben un despliegue tras un cambio en modo de grupo de red o de regla de acceso. Un despliegue cambia todos los elementos pendientes en estos dispositivos, no solo los de DENIS, y puede tardar unos diez minutos. No se usa con objetos dinámicos.
- **Política de acceso para reglas de bloqueo (opcional)**: la política de acceso en la que DENIS escribe sus reglas de denegación de flujo, al principio. Solo hace falta para los bloqueos de flujo. Debe estar asignada a los dispositivos indicados arriba, o esos dispositivos conservan un cambio pendiente que nadie despliega.
- **Permitir que DENIS cree reglas de denegación en este cortafuegos**: desactivado de forma predeterminada. Cuando está activado, DENIS puede crear una regla de acceso de denegación por cada bloqueo de flujo (dos para ambos sentidos) al principio de la política de acceso indicada arriba, marcada denis-... y DENIS managed, desplegarla y eliminarla de nuevo cuando la acción termina. Nunca crea una regla de permiso y nunca usa ninguna dirección que no sean los dos hosts del flujo. Un despliegue afecta a todos los dispositivos que incluye y puede tardar unos diez minutos. Una regla de denegación equivocada puede cortar tráfico: actívelo solo si lo acepta.

## 4.5.0: comprobaciones, despliegues y el token

* **Configurado pero todavía no desplegado.** Para el grupo de red y el bloqueo de flujo, la comprobación horaria mantiene activa y sin confirmar, en lugar de cerrarla, una acción que
  está en el FMC como se planeó pero sin desplegar; los cambios pendientes sobre el
  grupo o la política de acceso cuentan como de esta acción solo cuando no terminó ningún despliegue suyo. Una regla de flujo que
  ya no es la primera o ya no es como se planeó mantiene la acción activa con un aviso.
* **Una parada durante la espera del despliegue**: «deploy started» se registra antes de la espera, así que la liberación despliega su
  retirada.
* **Un despliegue fallido a varios dispositivos** puede haber llegado a algunos de ellos: la acción sigue abierta
  (sin confirmar) y su liberación despliega la retirada («The FMC reported that the deployment failed, on at least one
  of the devices ...»). Con un solo dispositivo, un despliegue fallido sigue siendo «no se desplegó nada».
* **Un token por FMC y usuario.** Los clientes de DENIS comparten un token en el proceso (mejor estimación a partir del
  comportamiento documentado de que un nuevo inicio de sesión del mismo usuario puede terminar el token anterior), así que una relectura ya no termina
  el token de una acción que espera su despliegue. La ventana de regulación sigue siendo por cliente.

## 4.6.2: objetos renombrados y respuestas ilegibles

Documentado a partir del código; no probado en un FMC.

* El objeto dinámico y el grupo de red de una acción se buscan por su nombre y después por el identificador que registró la acción, de modo que la
  liberación sigue un cambio de nombre en FMC. Si no se encuentra por ninguno de los dos mientras el host de DENIS sigue ahí, es «no determinable»:
  no se retira nada y la acción sigue abierta.
* El host de DENIS en el grupo con otra dirección o una descripción editada es una desviación, no algo desaparecido; un host que se deja en su sitio
  porque su descripción se editó no frena la liberación.
* Una respuesta 200 cuyo cuerpo no se puede leer, una lista de asignaciones ausente de una respuesta que no dice que esté vacía
  (`paging.count` 0) y una asignación cuya dirección DENIS no puede leer son errores, nunca «sin asignación».

* Una regla de denegación de un bloqueo de flujo renombrada en FMC (todavía lleva el marcador de DENIS y nombra los hosts propios de la acción) es una
  desviación, nunca algo «desaparecido»; la liberación la retira. Un host del flujo cuya descripción se editó lo deja la liberación y
  ya no frena su relectura.
* «Nunca desplegado» ya no se decide solo a partir de los pasos propios de DENIS. Cuando no registran ningún despliegue pero el bloqueo cambió
  el grupo o la política de acceso, la liberación (o el deshacer de un bloqueo fallido) lee primero los cambios pendientes: si el
  cambio del bloqueo ya no está pendiente en ningún dispositivo, lo publicó un despliegue que DENIS no hizo. DENIS lo registra
  (*publicado por otro despliegue*), despliega la retirada tras la comprobación habitual de los cambios de otras personas, y la
  liberación se confirma solo cuando ya no queda nada de ella pendiente. Desde la 4.6.2, la comprobación de los cambios de otras personas detiene
  una liberación así antes de cambiar nada solo cuando el cambio del bloqueo con certeza no está pendiente en ninguna parte (leída la
  lista de pendientes de cada dispositivo). Cuando DENIS no puede saberlo (una lista que no puede leer, un dispositivo que no muestra nada sobre el bloqueo), saca
  de todos modos su propio cambio de la configuración pendiente, para que el siguiente despliegue de nadie ponga el bloqueo en
  vigor; su despliegue espera entonces como ante los cambios de otras personas y la liberación sigue abierta hasta que se despliega. Mejor
  estimación: no se probó lo que un FMC enumera como pendiente tras un alta y una retirada que nunca se desplegaron.
* Un bloqueo de flujo cuya política de acceso (la registrada con la acción) se eliminó en el FMC: sus reglas se fueron con ella. La
  comprobación lee el bloqueo como desaparecido (cerrado tras la segunda lectura, como siempre), y una liberación retira los hosts y se
  confirma. Cualquier otro fallo al leer la política sigue siendo «no determinable» y un rechazo. Desde la 4.6.2 la acción registra además
  el dominio de FMC en el que se hizo: una política que no se encuentra mientras DENIS inicia sesión en otro dominio (cambió el ajuste
  *Domain* del conector, o cambió el dominio predeterminado de la cuenta) es «no determinable», porque las reglas todavía pueden denegar en
  el primer dominio. Un bloqueo hecho antes de la 4.6.2 no registra ningún dominio y se lee como «desaparecido» solo mientras DENIS inicia sesión en el
  dominio predeterminado de la cuenta; en otro dominio es «no determinable» con su propia frase (no hace falta que haya cambiado nada:
  DENIS no puede saber en qué dominio se hizo el bloqueo), y una persona comprueba en el FMC y marca la acción como resuelta.

## 4.10.1: lo que espera un despliegue, dispositivos y políticas renombrados

Documentado a partir del código; no probado en un FMC real salvo que arriba se diga lo contrario.

* **Una eliminación que no está desplegada no es una liberación.** Cuando DENIS se detuvo durante un despliegue y el
  despliegue de la eliminación falla después o no termina, la acción sigue abierta, por muchas veces que se intente la
  liberación. Mientras un cambio del grupo o de la política de acceso espera aún el despliegue, la comprobación
  periódica responde «no determinable», nunca «desaparecido».
* **Nada que desplegar justo después de un cambio.** Cuando el FMC no enumera ningún cambio por desplegar aunque DENIS
  acaba de cambiar el grupo o la política, DENIS vuelve a leer la lista unas cuantas veces. Si sigue vacía, el
  resultado queda abierto (sin confirmar), no hecho: o la lista llega tarde, o ninguno de los dispositivos de los
  ajustes usa ese grupo o esa política.
* **Los dispositivos** se recuerdan por su id, así que un dispositivo renombrado en el FMC no impide una liberación.
  Cuando el FMC ya no enumera uno de los dispositivos de la acción, la liberación quita el bloqueo y despliega en los
  demás, pero la acción sigue abierta y nombra el dispositivo que falta: DENIS no puede determinar si ese todavía
  bloquea. Compruébelo, cierre después la acción con *Resuelto a mano* y marque que lo ha quitado; el registro de
  auditoría deja constancia de que DENIS no pudo comprobar el dispositivo. Las acciones hechas antes de la 4.10.1 solo
  tienen los nombres.
* **Un grupo o una política de acceso renombrados** se encuentran por su id, y el cambio pendiente propio de DENIS se
  reconoce con el nombre nuevo.
* **El host de DENIS renombrado en el FMC** sigue en el grupo y sigue bloqueando. DENIS lo encuentra allí por la marca de su
  descripción, muestra una desviación que lo nombra, y la liberación lo saca del grupo, lo elimina y despliega. Mejor
  estimación (no probado en un FMC): el grupo enumera el host con su nombre nuevo.
* **Objetos huérfanos:** cuando falla el despliegue de un objeto quitado, el objeto sigue en la lista como «eliminación sin
  desplegar», y quitarlo otra vez repite el despliegue. Sin una lista de dispositivos no se quita una regla ni un host
  que esté en el grupo. Desde la 4.11.0 se rechaza mientras un cambio hecho por DENIS (de este objeto o de otra acción:
  el FMC muestra ambos bajo el mismo grupo o política) espere el despliegue en un dispositivo que no está en la lista del
  conector. Despliegue en ese dispositivo o añádalo, y vuelva a intentarlo.

<!-- source-sha256: c88260b9582815b22544408461691c6c1edcc3bc3486190ce6aa342de27ba93e -->
