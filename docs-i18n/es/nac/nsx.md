# Aplicación: VMware NSX-T Data Center (NSX-T)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/nsx.md).*

Estado: **Experimental.** Todo lo que sigue se construyó a partir de la referencia publicada por VMware de la Policy API de NSX-T y se comprobó contra un NSX Manager simulado en las propias pruebas de DENIS. Nunca se ha ejecutado contra un NSX Manager real. Nada de lo que hay aquí figura como validado en hardware.

Uso de laboratorio: el bloqueo de host (grupo) solo se permite mientras un administrador tenga activado *Permitir conectores experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*. Las acciones nuevas de la 4.1 (cuarentena, bloqueo de flujo) necesitan además *Permitir acciones experimentales (uso de laboratorio)*. Liberar una acción y retirar lo que DENIS creó siempre funciona.

Además de los rechazos propios del conector, toda acción a través de él se rechaza para una dirección de bucle local, sin especificar, de difusión o multicast, para el propio DENIS y para la puerta de enlace, para las direcciones de la lista protegida de este conector, para una dirección en una alerta `arp_conflict` abierta (salvo que el administrador marque una casilla para aceptarlo) y para la dirección del propio NSX Manager, antes de que se envíe nada. Liberar nunca se rechaza por estos motivos.

Se dirige a **NSX-T 3.x y 4.x** a través de la Policy API de un único NSX Manager sin Federation (un «Local Manager»), no a un Global Manager que esté delante de varios sitios.

## Qué puede hacer DENIS en NSX-T

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Bloquear dispositivo** (grupo) | Una dirección IPv4, añadida a la `IPAddressExpression` estática del grupo que usted creó para los bloqueos. La escritura lleva la `_revision` del grupo y después espera a que NSX informe de que el cambio se ha realizado. | Nunca crea ni edita la regla que usa el grupo, la política o el dominio. Las conexiones abiertas no se cortan: el cortafuegos distribuido conserva su tabla de estados, así que el bloqueo detiene las conexiones nuevas. |
| **Cuarentena** (grupo de cuarentena) | Lo mismo, en un segundo grupo que usted creó para la cuarentena. **Solo pertenencia.** | Nunca crea una regla de permiso ni edita sus reglas. Lo que puede alcanzar un dispositivo en cuarentena lo deciden sus propias reglas del cortafuegos distribuido para ese grupo (DHCP, DNS, NTP, un servidor de remediación). DENIS no las comprueba. |
| **Bloquear flujo** (regla de denegación) | Una regla del cortafuegos distribuido por sentido en la política de seguridad que usted nombre, `denis-<tag>-<id>` (y `-r`): acción `DROP`, en ambos sentidos, con registro, para exactamente un origen, destino, protocolo y puerto, con los números de secuencia libres más bajos de esa política. Después DENIS vuelve a leer las reglas y comprueba que la regla está en su sitio y por delante de toda regla que no sea de DENIS. | Solo con el interruptor por instancia *Permitir que DENIS cree reglas de denegación en este cortafuegos*. Solo denegación: ningún camino del código construye una regla de permiso. Nunca `ANY` como origen o destino, nunca un grupo ni una red. Una regla nueva no corta las conexiones que ya están abiertas. |
| Finalizar sesiones | No disponible. | NSX Manager no tiene ninguna llamada que termine las conexiones abiertas de una dirección. Eso solo se puede hacer en la línea de órdenes propia del host ESXi, a la que DENIS no llega. |
| Desactivar puerto | No disponible: NSX no tiene un puerto de switch que DENIS pueda apagar. | |

Cada regla que DENIS crea tiene el identificador y el nombre visible `denis-<tag>-<id>`, dos etiquetas de NSX (`denis-owner` con la etiqueta de propietario de esta instalación y `denis-action` con el identificador de la acción) y la descripción `denis-<tag>-<id>; DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>`. El texto que usted escribió como motivo nunca se envía a NSX. DENIS solo elimina reglas que llevan su propia etiqueta `denis-owner`. Una regla con un nombre al estilo de DENIS que no lleve la etiqueta nunca se toca, y la acción se rechaza. Una entrada de un grupo no puede llevar etiqueta, así que una entrada de grupo nunca figura como huérfana: si se pierde el registro de una, retire la dirección del grupo a mano.

## Configuración

1. **Grupo de bloqueo.** En NSX Manager cree un **grupo** (*Inventory, Groups*) dedicado a DENIS, con una expresión estática de direcciones IP (puede empezar vacío; cuando DENIS saca la última dirección, quita la expresión entera, porque NSX pide al menos una dirección en ella: mejor estimación, no comprobada en un manager), y una **regla de denegación** del cortafuegos distribuido que use el grupo, cerca del principio de una política de seguridad. Reserve el grupo para DENIS. Una dirección que usted le añada a mano se queda: DENIS añade y quita solo su propia dirección y vuelve a escribir todo lo demás del grupo tal como lo leyó. Un grupo cuya lista de direcciones está unida a otra condición con **AND** se rechaza para un bloqueo, porque una dirección en él no quedaría bloqueada por sí sola.
2. **Grupo de cuarentena (opcional).** Cree un segundo grupo del mismo tipo y sus propias reglas para él (permita DHCP, DNS, NTP y el servidor de remediación, deniegue el resto). Dé a DENIS su identificador. Deje el ajuste vacío para desactivar la cuarentena.
3. **Política de seguridad para las reglas de denegación (solo para bloqueos de flujo).** Cree una política de seguridad (*Security, Distributed Firewall*) destinada a las reglas de DENIS, en el mismo dominio, y dé a DENIS su identificador:
   * su **applied to** debe ser todo el cortafuegos distribuido (`DFW`). DENIS rechaza una política con un ámbito restringido, porque una regla en ella no cubriría todas las cargas de trabajo. Cuando el ámbito se restringe después de hacer un bloqueo, la comprobación periódica dice que el bloqueo está debilitado (4.10.1);
   * debe ser la **primera política de su categoría**. DENIS rechaza una política que tenga delante otra política de la misma categoría. La categoría **Emergency** se evalúa antes que todas las demás y es el lugar adecuado. Una política de una categoría anterior (Ethernet, Emergency, Infrastructure y Environment van antes que Application) se evalúa primero y todavía puede decidir primero: DENIS solo puede advertirlo;
   * DENIS pone sus reglas en los números de secuencia libres más bajos por debajo de toda regla que no sea de DENIS. Si sus propias reglas de esa política empiezan en el número 0, o no dejan ningún número libre delante de ellas, DENIS rechaza. La política más sencilla es la que no contiene nada más que reglas de DENIS.
4. **Cuenta de NSX Manager.** Cree una cuenta para DENIS y dele un rol que pueda leer y escribir grupos y políticas de seguridad del dominio. **[verify]** El rol integrado *Security Engineer* lo hace; es más amplio de lo que DENIS necesita, y NSX-T no tiene forma de construir a mano un rol más restringido. Para un conector que solo bloquea y pone en cuarentena mediante grupos (sin reglas), se necesita el mismo rol para la escritura del grupo. Leer, probar y liberar necesitan la misma cuenta.
5. **ID del dominio.** El valor predeterminado de NSX-T de un solo sitio es `default`. Cada acción registra el dominio en el que se hizo, y su liberación
   y relectura van allí. Mientras el conector tenga acciones activas, un cambio del identificador de dominio necesita la misma confirmación
   que un cambio de los grupos o de la política.
6. Rellene el conector: *URL base*, *usuario*, *contraseña* (secreto), *domain id*, *block group id*, opcionalmente *quarantine group id* y *security policy for DENIS deny rules*, y las direcciones IP que nunca se deben bloquear. Si NSX Manager tiene un certificado autofirmado, deje marcado *Verificar el certificado TLS* y péguelo como PEM en *Certificado fijado*.
7. **Bloqueos de flujo:** marque *Permitir que DENIS cree reglas de denegación en este cortafuegos* solo si acepta que DENIS escriba reglas en este NSX Manager. Está desactivado de forma predeterminada, y DENIS no creará ninguna regla mientras esté desactivado; una regla creada antes se retira igualmente al liberar su acción. Necesita el identificador de la política de seguridad anterior. Cambiarlo necesita su contraseña. Una regla de denegación equivocada puede cortar tráfico.

## Realización y qué significa «hecho»

NSX guarda lo que DENIS escribe como *intención* y después lo realiza en los hosts, un momento más tarde. Por eso DENIS registra **esperar la realización** como un paso propio después de cada escritura y pregunta por el estado realizado del grupo o de la política, con un segundo de separación, como máximo 30 veces:

* `success` es hecho;
* `partial_success` deja la acción *sin confirmar*: NSX informa de algunos hosts sin el cambio;
* `failed` es una acción rechazada: el cambio que DENIS guardó se deshace, la acción termina como *fallido*, y si esa limpieza tampoco se puede realizar, la acción queda *aplicada parcialmente* y sigue activa hasta que se libera;
* una consulta que se agota sin respuesta deja la acción como *no confirmado*: el cambio está guardado en NSX y bien puede estar en vigor, pero DENIS no lo dice. Todavía se puede liberar, y el trabajo de conciliación vuelve a mirar.

La relectura posterior a una escritura vuelve a leer el grupo o la lista de reglas, unas cuantas veces con una breve pausa (un gestor que responde desde una réplica puede ir un momento por detrás), y cuenta el cambio como vigente solo cuando lo ve y el paso de realización de la propia acción terminó.

## Ediciones simultáneas y límites de ritmo

* **La escritura de un grupo lleva la `_revision` que se leyó.** Si otra persona cambió el grupo entretanto, NSX rechaza la escritura (`409` o `412`), y DENIS vuelve a leer el grupo y repite el cambio, como máximo tres veces, en lugar de sobrescribir la otra edición. Tras el tercer intento rechaza y lo dice; el grupo no cambia.
* **Límites de ritmo.** NSX Manager responde `429` con un `Retry-After` cuando un cliente pregunta demasiado deprisa. DENIS espera (como máximo 10 segundos cada vez) y repite la petición, como máximo tres veces. Un `429` que no desaparece es un rechazo que no cambió nada.

## Permisos mínimos

| Necesario para | Qué debe tener permitido la cuenta de NSX Manager |
|---|---|
| Bloquear dispositivo, Cuarentena | Lectura y escritura en los dos grupos (`GET` y `PATCH /policy/api/v1/infra/domains/{domain}/groups/{group}`) y lectura del estado realizado (`GET /policy/api/v1/infra/realized-state/status`) |
| Bloquear flujo | Además: leer la política de seguridad y enumerar las políticas del dominio; enumerar, crear y eliminar reglas de esa única política (`GET`, `PUT`, `DELETE .../security-policies/{policy}/rules/{rule}`) |

**[verify]** los nombres de los roles y si en su versión de NSX-T es posible un ámbito limitado a un dominio. DENIS nunca crea un grupo ni una política, y nunca cambia los ajustes propios de la política.

## Qué está verificado

Solo contra el NSX Manager simulado de `src/nac_nsx/tests.rs`: la escritura del grupo con la revisión, una carrera perdida (reintentada y después rechazada), las esperas por `429` (acotadas), una relectura rezagada (acotada), el paso del estado realizado con su fallo, su consulta agotada y su compensación, el grupo de cuarentena (solo `PATCH` del grupo, nunca se envía nada más), la creación, la búsqueda por nombre, la comprobación de la posición y la eliminación de la regla (ambos sentidos, TCP, UDP e ICMP para IPv4 e IPv6, rangos de puertos, una enumeración en varias páginas), una regla rechazada (sin dejar nada), una respuesta perdida sobre la regla (la acción queda *no confirmado* y aún se puede liberar), la segunda regla de un flujo rechazada (se deshace la primera), un gestor que renumera la regla detrás de las suyas, las comprobaciones de la política (ausente, ámbito restringido, no la primera de su categoría, sin número de secuencia libre), los rechazos por falta de consentimiento expreso y de interruptor de laboratorio, los huérfanos encontrados por etiqueta y retirados solo cuando la llevan, las reglas de otra instalación de DENIS que se dejan tranquilas y la caducidad. **No verificado en ningún NSX Manager real.**

Comportamientos que son datos del fabricante no demostrados (marcados como **[verify]** en el código):

* `PUT /infra/domains/{d}/security-policies/{p}/rules/{id}` crea una regla con ese identificador, y `GET .../rules` enumera las reglas de una política (con un `cursor` para la página siguiente).
* `source_groups` y `destination_groups` aceptan una única dirección IP (IPv4 e IPv6), `service_entries` acepta una `L4PortSetServiceEntry` (`l4_protocol`, `destination_ports`) y una `ICMPTypeServiceEntry` (`protocol` `ICMPv4` o `ICMPv6`), y `services: ["ANY"]` significa todos los servicios.
* Una `sequence_number` menor se evalúa primero dentro de una política, y la `category` y la `sequence_number` de la política ordenan las políticas tal como las lee DENIS.
* Un `PATCH` de un grupo con la `_revision` leída antes responde `409` o `412` cuando el grupo cambió entretanto.
* La consulta del estado realizado responde para una ruta de política de seguridad y para una ruta de grupo, con `state` `success`, `partial_success`, `failed` u otro valor mientras está en curso.
* Una regla nueva no termina las conexiones que ya están abiertas (el cortafuegos distribuido conserva su tabla de estados).
* Un `PATCH` de la `expression` de un grupo sustituye la lista (JSON merge patch) y deja tranquilos los demás campos.

## Límites

* El grupo de bloqueo y el de cuarentena contienen solo direcciones **IPv4** (una acción de grupo rechaza una dirección IPv6). Un flujo puede ser IPv4 o IPv6.
* El cortafuegos distribuido filtra también el tráfico entre dos máquinas de una misma subred (se aplica en la tarjeta de red virtual del host), así que una regla de flujo aquí puede detener tráfico este-oeste que un cortafuegos de puerta de enlace nunca ve.
* Una regla de flujo es la primera dentro de su política, no la primera de todas las políticas. Vea la configuración anterior.
* Una regla de denegación para un flujo en ambos sentidos son dos reglas (`denis-<tag>-<id>` y `denis-<tag>-<id>-r`).
* NAT: el cortafuegos distribuido ve las direcciones de la interfaz propia de la máquina virtual, antes de cualquier NAT de una puerta de enlace de borde.
* Los hosts IPv4 se bloquean y ponen en cuarentena por su dirección, no por la máquina virtual: una máquina cuya dirección cambie escapa hasta la siguiente acción.

## Credenciales

El nombre de usuario es configuración sin secreto. La contraseña se guarda solo en el almacén de secretos cifrado (`nac.nsx.password`) y se envía como autenticación HTTP Basic en cada petición. Nunca se escribe en el libro, en el registro de auditoría ni en una notificación.

## Instancias existentes

Las instancias de versiones anteriores siguen funcionando y nada cambia para ellas: el mismo grupo de bloqueo, la misma lectura y `PATCH` de su `expression`, la misma consulta de realización que es solo una nota, las mismas filas del libro. La antigua solicitud *Bloquear…* se retiró en la 4.7.0 y la antigua *Desbloquear* en la 4.9.0 (ambas responden `410 retired`): DENIS ya no libera un bloqueo que hicieron; libérelo en el dispositivo y después cierre el registro con *Resuelto a mano…* ([Aplicación](../enforcement.md)). Los registros de las acciones nuevas se liberan desde la lista de acciones.

## Dónde está conectado (4.4)

Con **Leer las máquinas virtuales de este host (solo lectura)** marcado (marcado en un conector nuevo; un conector creado antes de la 4.4 permanece desactivado hasta que lo marque), DENIS lee de NSX Manager las máquinas virtuales, sus interfaces virtuales, los puertos lógicos y los segmentos, y dibuja cada máquina virtual bajo el host (nodo de transporte) en el que se ejecuta, con su segmento como puerto. Solo se envían peticiones `GET`, con la misma dirección, usuario, contraseña y ajuste de certificado que el resto de este conector. Basta una cuenta de solo lectura (Auditor). Etiquetas de evidencia:

* **documentado** (comprobado el 2026-11-02, guía de la API de NSX de Broadcom): una respuesta de lista se pagina con un `cursor` que se devuelve para la página siguiente, con `result_count`. HTTP Basic es lo que este conector ya usa.
* **mejor estimación** (las rutas de los puntos de acceso las nombran herramientas de terceros, por ejemplo la matriz NSX-T de IP Fabric; no se pudieron obtener las listas de campos, están en el archivo OpenAPI de un gestor en marcha en `/api/v1/spec/openapi/nsx_api.json`): `GET /api/v1/fabric/virtual-machines` (`external_id`, `display_name`, `host_id`, `power_state` = `VM_RUNNING`), `GET /api/v1/fabric/vifs` (`owner_vm_id`, `mac_address`, `lport_attachment_id`), `GET /api/v1/logical-ports` (`attachment.id`, `logical_switch_id`, `address_bindings[]` con `ip_address` y `vlan`), `GET /policy/api/v1/infra/segments` (`unique_id`, `display_name`, `vlan_ids`), y los enlaces entre ellos (`external_id` de la VM = `owner_vm_id` de la interfaz; `lport_attachment_id` de la interfaz = `attachment.id` del puerto; `logical_switch_id` del puerto = `unique_id` del segmento).
* **verificado**: nada todavía. Ningún NSX Manager ha respondido estas llamadas para DENIS.

Límites y lo que se deja fuera:

* Como máximo 5000 filas de cada lista de máquinas, interfaces y puertos (y 4000 segmentos), leídas en páginas de 1000, una petición cada vez, dentro de un límite de tiempo; se leen cada 5 minutos. Una lista más larga se detiene en el límite (desde la 4.6.2: antes se leían hasta 20 páginas y se descartaban sin decir nada todas las filas salvo 5000); una lista más larga, una página que falta o el límite de tiempo hacen que la lectura sea parcial, de modo que una máquina cortada nunca se marca como desaparecida. Cada lista se reduce a lo que DENIS conserva antes de leer la siguiente.
* Las listas de máquinas virtuales e interfaces son necesarias; si falta la lista de puertos o de segmentos, la lectura es parcial y no muestra direcciones ni segmentos.
* El host se muestra por su `host_id` de NSX (no se lee su nombre visible). Solo se muestra el primer enlace de dirección IPv4 de un puerto; una VLAN se muestra a partir de ese enlace o, si no, de un segmento con exactamente un identificador de VLAN.
* Solo el inventario del Local Manager; no se leen Federation, contenedores (Kubernetes), servidores físicos ni nodos Edge.

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Id del grupo de cuarentena (opcional)**: el grupo que usted creó para la cuarentena. DENIS mete una dirección en él y la vuelve a sacar, y nada más (una dirección que usted añadió a mano se queda): lo que puede alcanzar el grupo lo deciden sus propias reglas del cortafuegos distribuido. DENIS nunca crea una regla de permiso. Déjelo vacío para desactivar la cuarentena.
- **Política de seguridad para las reglas de denegación de DENIS (opcional)**: la política de seguridad que usted creó para las reglas de denegación de DENIS, en el mismo dominio, aplicada a todo el cortafuegos distribuido y la primera de su categoría. DENIS solo añade y elimina en ella sus propias reglas y nunca edita la política. Solo es necesaria para «Permitir que DENIS cree reglas de denegación».
- **Permitir que DENIS cree reglas de denegación en este cortafuegos**: desactivado de forma predeterminada. Cuando está activado, DENIS puede crear una regla de descarte por cada bloqueo de flujo en la política de seguridad nombrada arriba, con los números de secuencia más bajos de esa política, llamada denis-... y etiquetada denis-owner, y eliminarla de nuevo cuando la acción termina. Nunca crea una regla de permiso. Una regla de denegación equivocada puede cortar tráfico.

## 4.5.0: comprobaciones y liberaciones

* **Un grupo eliminado a mano** permite que se cierre la liberación de un bloqueo de host o de una cuarentena: no queda en él nada de DENIS
  (antes se rechazaba para siempre). Desde la 4.6.1 esto vale en el dominio en el que se hizo la acción (el plan lo registra); la
  liberación y la relectura van a ese dominio aunque el dominio del conector se haya editado desde entonces. Una acción de la antigua vía de
  bloqueo no registra ningún dominio: un grupo que no se encuentra allí es «no determinable», y la acción sigue abierta para que usted la compruebe y la resuelva
  a mano.
* **4.6.1: nunca se escribe encima de una lectura de grupo que DENIS no puede leer.** Una respuesta que no es un grupo con su revisión es un
  error, no un grupo vacío; cada edición de grupo lleva la revisión a partir de la cual se construyó (NSX la rechaza cuando el grupo cambió
  entretanto: mejor estimación según la documentación, no verificado en un NSX Manager real), y DENIS edita un grupo de uno en uno.
* **`partial_success` no es «realizado».** NSX Manager comunica algunos hosts sin el cambio; el paso queda *desconocido* con
  «realized on some hosts only», y la acción queda *no confirmado* hasta que NSX comunica éxito completo.

### 4.10.1

* **Un bloqueo de flujo cuyas reglas se movieron, desactivaron o editaron en NSX Manager, o que perdió una de sus dos
  reglas, es una desviación:** la acción sigue abierta con un aviso. Solo se cierra como desaparecida cuando ninguna
  de las reglas está ya en la política, o la propia política ya no está en el dominio de la acción.
* **La política para las reglas de DENIS necesita un número de secuencia menor que el de cualquier otra política de su
  categoría.** También se rechaza un número igual, porque NSX no dice cuál de las dos aplica primero (mejor
  estimación, no verificada en un NSX Manager real). Cuando más tarde se pone otra política delante, la comprobación
  periódica muestra una desviación.

<!-- source-sha256: 4baf93bde3fe9072caa86eaef7f2b5ef3f59da3a0a63eb5667cde8f6ba50c649 -->
