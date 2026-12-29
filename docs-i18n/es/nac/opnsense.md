# Aplicación: OPNsense

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/opnsense.md).*

Estado: **Experimental.** Todo lo que sigue se construyó a partir de la documentación publicada de la API REST de OPNsense y de las fuentes de sus controladores, y se comprobó contra un OPNsense simulado en las propias pruebas de DENIS. Nunca se ha ejecutado contra un OPNsense real. Nada de lo que hay aquí figura como validado en hardware.

Uso de laboratorio: el bloqueo de un host (alias) solo se permite mientras un administrador tenga activado *Permitir conectores experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*. Las acciones nuevas de la 4.1 (bloqueo de flujo, cuarentena, finalizar sesiones) necesitan además *Permitir acciones experimentales (uso de laboratorio)*. Liberar una acción y retirar lo que DENIS creó siempre funciona.

Además de los rechazos propios del conector, toda acción a través de él se rechaza para una dirección de bucle local, sin especificar, de difusión o multicast, para el propio DENIS y para la puerta de enlace, para las direcciones de la lista protegida de este conector, para una dirección en una alerta `arp_conflict` abierta (salvo que el administrador marque una casilla para aceptarlo) y para cualquier dirección que pertenezca al propio OPNsense, antes de que se envíe nada. Liberar nunca se rechaza por estos motivos.

## Qué puede hacer DENIS en un OPNsense

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Bloquear dispositivo** (alias) | Una dirección, añadida al alias que usted creó para los bloqueos, después **apply** del filtro del cortafuegos y después termina los estados abiertos del dispositivo (según se pueda). | Nunca crea ni edita la regla que usa el alias. Se rechaza una dirección que ya está en el alias: una entrada de alias no tiene nombre, así que DENIS no podría distinguir la suya de la de usted, y nunca se apropia de la de usted. |
| **Cuarentena** (alias de cuarentena) | Lo mismo, en un segundo alias que usted creó para la cuarentena. | Nunca crea una regla de permiso ni edita sus reglas. Lo que puede alcanzar un dispositivo en cuarentena lo deciden sus propias reglas para ese alias (DHCP, DNS, NTP, un servidor de remediación). DENIS no las comprueba. |
| **Bloquear flujo** (regla de denegación) | Una regla de denegación **flotante** por sentido, `denis-<tag>-<id>` (y `-r`), para exactamente un origen, destino, protocolo y puerto: acción `block`, `quick`, entrante, con registro, secuencia 1, creada mediante la API de filtros, comprobada como anterior a cualquier otra regla flotante que DENIS pueda leer, y después **aplicada**. | Solo con el interruptor por instancia *Permitir que DENIS cree reglas de denegación en este cortafuegos*. Solo denegación: ningún camino del código construye una regla de permiso. Nunca `any` como origen o destino, nunca una red ni un nombre. Una regla nueva no corta las conexiones que ya están abiertas (pf conserva sus estados): detiene las nuevas. |
| **Finalizar sesiones** (eliminar estados) | Los estados abiertos de una dirección: se leen primero y solo se terminan cuando cada estado leído contiene exactamente esa dirección, como máximo 2000. | No se puede deshacer. El dispositivo puede abrir sesiones nuevas enseguida. Si la lista de estados contiene además estados de otras direcciones (una coincidencia de texto libre como `10.1.1.5` también coincide con `10.1.1.50`), DENIS no termina ninguno y lo dice. |
| Desactivar puerto | No disponible: un cortafuegos no tiene un puerto de acceso que DENIS pueda apagar. | |

Cada regla que DENIS crea lleva `denis-<tag>-<id>; DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` en su descripción (las reglas de OPNsense no tienen campo de nombre, así que la descripción empieza por el nombre). El texto que usted escribió como motivo nunca se envía al OPNsense. DENIS solo elimina reglas que llevan su propio marcador de propietario. Una regla con un nombre al estilo de DENIS que no lleve el marcador nunca se toca, y la acción se rechaza. Las entradas de un alias no tienen nombre y no pueden llevar marcador: nunca se enumeran como huérfanas. Si se pierde el registro de una, retire la dirección del alias a mano.

## El paso de aplicar forma parte de la acción

Las llamadas `addRule`, `delRule` y las de alias solo cambian lo que OPNsense ha guardado. Por eso DENIS registra **aplicar el filtro** como un paso propio:

* una aplicación rechazada es una acción rechazada: la regla que DENIS guardó se retira (y el filtro se aplica de nuevo), la acción termina como *fallido* y no queda nada de DENIS; si esa limpieza tampoco se puede aplicar, la acción queda *aplicada parcialmente* y sigue activa hasta que se libera;
* una aplicación cuya respuesta se pierde deja la acción como *no confirmado*;
* la relectura vuelve a leer la tabla de reglas y cuenta la regla como vigente solo cuando la aplicación de la propia acción no falló;
* toda retirada también aplica, incluso cuando la regla ya no está en la configuración guardada, de modo que una retirada cuya aplicación falló antes se publica en el siguiente intento.

OPNsense aplica **todos** los cambios guardados en sus reglas a la vez. Un cambio que otra persona haya guardado en la interfaz web y todavía no haya aplicado también se aplica. El plan lo dice.

## Configuración

1. **Alias de bloqueo.** En OPNsense cree un alias de cortafuegos de tipo *Host(s)* (*Firewall → Aliases*) dedicado a los bloqueos de DENIS, y una **regla de bloqueo** que lo use (como origen o destino, según necesite), arriba en las reglas. DENIS nunca crea ni edita esta regla. El alias puede estar vacío; tiene que existir.
2. **Alias de cuarentena (opcional).** Cree un segundo alias de tipo *Host(s)* y **sus propias reglas** para él: permita lo que necesita un dispositivo en cuarentena (DHCP, DNS, NTP, el servidor de remediación) y deniegue el resto. DENIS nunca las crea. Escriba el nombre del alias en *Nombre del alias de cuarentena (opcional)*. Déjelo vacío para desactivar la cuarentena.
3. **Usuario de la API.** Cree un usuario para DENIS (*System → Access → Users*) y dele solo los privilegios que necesita; después cree su clave y secreto de API. Lectura y escritura: *Firewall: Alias: Edit* (entradas de alias) y, para los bloqueos de flujo, *Firewall: Rules: Edit* y *Firewall: Automation: Filter*. Lectura: *Diagnostics: Interfaces* (para leer las direcciones propias del cortafuegos) y *Diagnostics: Firewall* (estados). Aplicar el filtro necesita el privilegio *Firewall: Rules*. Permita el usuario de la API solo desde la dirección de DENIS si su OPNsense puede restringirlo.
4. *Red → Equipos* → **OPNsense** → **Añadir…**: URL base, clave de API, secreto de API, nombre del alias de bloqueo, *No bloquear nunca estas direcciones IP* (el propio DENIS, la puerta de enlace, el OPNsense) y, opcionalmente, el alias de cuarentena. OPNsense suele tener un certificado autofirmado: deje marcado *Verificar el certificado TLS* y péguelo como PEM en *Certificado fijado*.
5. **Bloqueos de flujo:** marque *Permitir que DENIS cree reglas de denegación en este cortafuegos* solo si acepta que DENIS escriba reglas en este OPNsense. Está desactivado de forma predeterminada, y DENIS no creará ninguna regla mientras esté desactivado; una regla creada antes se retira igualmente al liberar su acción. Cambiarlo necesita su contraseña. Una regla de denegación equivocada puede cortar tráfico.

## Cómo se coloca un bloqueo de flujo

OPNsense evalúa las reglas flotantes antes que las reglas de las interfaces, y una regla `quick` termina la evaluación en la primera coincidencia. DENIS crea su regla flotante (sin interfaz), `quick`, entrante, con secuencia 1, el valor más bajo, y después relee las reglas: si otra regla flotante activada que pueda leer tiene una secuencia de 1 o inferior (o una secuencia que DENIS no puede leer), DENIS lo rechaza en el plan y, si la comprobación falla después de creada la regla, la retira de nuevo. Dé a sus propias reglas flotantes una secuencia superior a 1. DENIS no puede ver una regla de las páginas clásicas *Firewall → Rules*, ni una que la API de filtros no enumere.

## Qué está verificado

Solo contra el servidor OPNsense simulado de `src/nac_opnsense/tests.rs`: la adición y la eliminación en el alias con la aplicación, el alias de cuarentena, la creación, la búsqueda por nombre, la comprobación de la posición y la eliminación de la regla (ambos sentidos, TCP, UDP e ICMP para IPv4 e IPv6, rangos de puertos), la aplicación como paso con su rechazo, su respuesta perdida y su compensación, las respuestas perdidas en cada escritura (la acción queda *no confirmado* y aún se puede liberar), un paso rechazado (compensado, sin dejar nada, o *aplicada parcialmente* y aún liberable), los rechazos por falta de consentimiento expreso y de interruptor de laboratorio, un alias ausente o vacío, las direcciones propias del cortafuegos, los huérfanos encontrados por el marcador de propietario y retirados solo cuando lo llevan, y el final acotado de las sesiones (coincidencia sin límite, tabla ilegible, más de 2000 estados, nada abierto). **No verificado en ningún OPNsense real.**

Comportamientos que son datos del fabricante no demostrados (marcados como **[verify]** en el código):

* `POST /api/firewall/filter/addRule` con `{"rule": {...}}`, `GET searchRule`, `POST delRule/<uuid>` y `POST apply` existen y se comportan como está documentado. Pertenecen a OPNsense 24.1 y posteriores; las versiones anteriores no tienen API REST de filtros, y DENIS rechaza entonces un bloqueo de flujo y lo dice.
* Una regla **sin interfaz** es una regla flotante, y una regla flotante `quick` se evalúa antes que las reglas de interfaz.
* `searchRule` devuelve `sequence`, `interface`, `enabled`, `description` y los campos de coincidencia de cada regla, y una `sequence` menor se evalúa primero, con 1 como valor más bajo.
* `filter/apply` responde `{"status": "OK"}` si tiene éxito.
* `alias/getAliasUUID/<name>` responde un `uuid` para un alias que existe (DENIS lo usa solo para distinguir un alias ausente de uno vacío; cuando no puede responder, se rechaza un alias vacío).
* `alias_util/add` y `delete` cambian la tabla activa, y no está verificado si la entrada se guarda también en la configuración del alias y sobrevive a un reinicio. La relectura posterior a la aplicación muestra si la aplicación la descartó.
* `diagnostics/interface/getInterfaceConfig` enumera las direcciones propias del cortafuegos en `ipv4[].ipaddr` y `ipv6[].ipaddr`. Cuando no se puede leer, se rechaza un bloqueo de flujo; una acción sobre un host sigue adelante (en ese caso solo la lista protegida resguarda la dirección del propio cortafuegos).
* `diagnostics/firewall/query_states` acepta `{"filter": ...}` y responde filas con `src_addr` y `dst_addr`, y `kill_states` con el mismo filtro termina exactamente los estados que mostró la primera llamada.
* `description` acepta el marcador de 255 caracteres.
* pf conserva los estados establecidos: una regla de bloqueo nueva no termina las conexiones abiertas. **Finalizar sesiones** es la forma de cortarlas, para todas las sesiones de la dirección.
* OPNsense no ofrece un «aplicar y revertir salvo confirmación» seguro en el que DENIS se apoye. (Las versiones más nuevas tienen una llamada de punto de guardado para el filtro; DENIS no la usa.)

## Límites

* Tanto IPv4 como IPv6 para flujos y acciones sobre hosts (un alias admite cualquiera de los dos).
* El tráfico entre dos dispositivos de la misma subred no pasa por el cortafuegos, y ninguna regla en él lo detiene.
* Una regla de flujo es flotante y entrante: solo se coloca la primera entre las reglas flotantes. No se ofrece ninguna otra posición.
* Una regla de denegación para un flujo en ambos sentidos son dos reglas (`denis-<tag>-<id>` y `denis-<tag>-<id>-r`).
* NAT: OPNsense filtra sobre el origen original, antes del NAT de salida, y después de que una redirección de puertos haya traducido el destino.

## Credenciales

El secreto de API se guarda solo en el almacén de secretos cifrado (`nac.opnsense.api_secret`) y se envía como autenticación HTTP Basic con la clave de API. Nunca se escribe en el libro, en el registro de auditoría ni en una notificación.

## Instancias existentes

Las instancias de versiones anteriores siguen funcionando y nada cambia para ellas: el mismo alias de bloqueo, la misma entrada de dirección sin más, la misma aplicación y la misma llamada `kill_states` laxa, las mismas filas del libro. La antigua solicitud *Bloquear…* se retiró en la 4.7.0 y la antigua *Desbloquear* en la 4.9.0 (ambas responden `410 retired`): DENIS ya no libera un bloqueo que hicieron; libérelo en el dispositivo y después cierre el registro con *Resuelto a mano…* ([Aplicación](../enforcement.md)). Los registros de las acciones nuevas se liberan desde la lista de acciones. Mientras haya registros abiertos de la vía antigua, no se puede cambiar el ajuste *Alias de bloqueo* (4.6.2).

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Nombre del alias de cuarentena (opcional)**: el alias que usted creó para la cuarentena. DENIS mete una dirección en él y la vuelve a sacar, y nada más: lo que puede alcanzar el alias lo deciden sus propias reglas en el OPNsense. DENIS nunca crea una regla de permiso. Déjelo vacío para desactivar la cuarentena.
- **Permitir que DENIS cree reglas de denegación en este cortafuegos**: desactivado de forma predeterminada. Cuando está activado, DENIS puede crear una regla de denegación flotante por cada bloqueo de flujo en este OPNsense, la primera en el orden de reglas, con nombre denis-... y etiquetada DENIS managed, aplicar las reglas y eliminar la regla de nuevo cuando la acción termina. Nunca crea una regla de permiso. Una regla de denegación equivocada puede cortar tráfico.

## 4.5.0: comprobaciones y la retención del dispositivo

* **Una regla de denegación que alguien movió** por debajo de otra regla flotante, desactivó o editó mantiene la acción activa con un aviso;
  la liberación la retira. Solo las reglas que han desaparecido cierran la acción.
* Solo las reglas de **bloqueo** de DENIS cuentan como «reglas de DENIS por delante de esta».
* Todo camino de escritura toma la retención del dispositivo (un cambio cada vez por OPNsense), como en FortiGate y PAN-OS. El alias
  de bloqueo es solo de DENIS: una dirección que otra persona haya añadido en él la retira la liberación de DENIS de esa misma dirección.

## 4.10.1: una regla cuya descripción se editó

Documentado a partir del código; no probado en un OPNsense real.

* La regla de denegación de DENIS renombrada en el cortafuegos, con el texto *DENIS managed* todavía en su
  descripción, es una desviación; la liberación la quita.
* Cuando ese texto tampoco está, la regla mantiene la acción abierta: DENIS la conoce por el id que le dio OPNsense,
  pero sin el texto no la borra. Una regla de bloqueo que usted mismo añadió para el mismo tráfico tiene otro id y no
  retiene la liberación. Solo cuando DENIS nunca supo el id (se perdió la respuesta) mantiene abierta la acción
  cualquier regla de bloqueo para el mismo tráfico que no estaba en el momento del plan. Bórrela en OPNsense, aplique
  y libere la acción de nuevo; para conservar la regla, cierre la acción con *Resuelto a mano*. Las acciones hechas
  antes de la 4.10.1 no tienen lista de las reglas de entonces y se juzgan como antes.

<!-- source-sha256: 8af6f5722b58249ff70ab77c7756d855dd913b335760fc4e81ec80f824467ee5 -->
