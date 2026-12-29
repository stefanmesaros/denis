# Aplicación: Cisco Meraki

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/meraki.md).*

Estado: **Experimental.** Todo lo que sigue se construyó a partir de la documentación publicada de la Dashboard API de Meraki y se comprobó contra un Dashboard simulado en las propias pruebas de DENIS. Nada de lo que hay aquí figura como validado, ni en hardware ni en un entorno de pruebas.

Comprobaciones de solo lectura contra un Dashboard real (entorno de pruebas Meraki de Cisco DevNet, 2 de diciembre de 2026, DENIS 4.6.2): se verificaron *Probar conexión*, la comprobación de red y organización, la lista de directivas de grupo y las listas de dispositivos y clientes. También se verificaron los rechazos para un cliente desconocido, un identificador de red erróneo, un identificador de organización erróneo, una directiva de grupo ausente, una dirección IP en lugar de una MAC y un puerto troncal. **No se ejecutó ningún bloqueo, cuarentena ni acción de puerto.** El entorno de pruebas no tenía clientes, y cada puerto de switch era un troncal que la cuenta del entorno no podía cambiar. Bloquear dispositivo, Cuarentena y Desactivar puerto siguen siendo Experimental. Vea más abajo *Qué está verificado*.

Uso de laboratorio: el bloqueo de cliente (la acción anterior a la 4.1) solo se permite mientras un administrador tenga activado *Permitir conectores experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*. Las acciones nuevas de la 4.1 (cuarentena por directiva de grupo, apagar un puerto de switch) necesitan además *Permitir acciones experimentales (uso de laboratorio)*. Liberar una acción siempre funciona.

Además de los rechazos propios de este conector, toda acción a través de él pasa por las protecciones comunes de DENIS antes de que se envíe nada: se rechazan las direcciones de bucle local, sin especificar, de difusión y multicast, el propio DENIS, la puerta de enlace y una dirección o MAC en una alerta `arp_conflict` abierta, y una lista que DENIS no pueda leer hace que se rechace la acción.

## Las tres opciones de Meraki

Meraki da a DENIS tres formas distintas de actuar, y no son iguales. DENIS usa las dos primeras y deliberadamente no usa la tercera.

| Opción | Se usa para | Qué escribe DENIS | Qué no hace |
|---|---|---|---|
| **1. Directiva de cliente** `Blocked` | **Bloquear dispositivo** | `PUT /networks/{id}/clients/{mac}/policy` con `devicePolicy = "Blocked"`. La directiva que tenía el cliente (incluido un identificador de directiva de grupo) se registra y se vuelve a poner cuando la acción termina. | Bloquea por dirección MAC, no por dirección IP. No corta en todas las líneas de producto una conexión que ya está abierta (vea más abajo). |
| **2. Directiva de grupo** | **Cuarentena** | El mismo punto de acceso con `devicePolicy = "Group policy"` y el `groupPolicyId` de la directiva de grupo que **usted** creó para la cuarentena. La directiva anterior se vuelve a poner cuando la acción termina. | Nunca crea ni edita una directiva de grupo. Lo que permite la directiva de grupo es su propia definición, y DENIS no lo comprueba. Se rechaza un cliente que esté bloqueado (trasladarlo a cuarentena aflojaría el bloqueo). |
| **3. Reglas de cortafuegos de capa 3 del MX** | nada | nada | **No están construidas, ni para un bloqueo de flujo ni para un bloqueo de host.** `PUT .../appliance/firewall/l3FirewallRules` sustituye toda la lista de reglas en una sola llamada sin número de revisión. Dos escritores pierden las reglas del otro, y una lista que salga mal puede dejar la red bloqueada. DENIS tendría que leer toda la lista, añadir una regla etiquetada y volver a escribirla entera, y nada en la API le permite rechazar cuando la lista cambió entretanto. Se sopesó un bloqueo de host mediante una regla de denegación `/32` y se dejó fuera por el mismo motivo. |

Dos cosas más, ambas en **switches MS**:

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Desactivar puerto** | `PUT /devices/{serial}/switch/ports/{portId}` con `enabled = false` en un puerto de un switch MS de la red configurada, y después vuelve a leer el puerto. Se libera con `enabled = true`, solo cuando el puerto sigue apagado y el switch sigue en la red en la que se apagó (4.10.1; si no, una persona comprueba el puerto y marca la acción como *resuelta a mano*). | Nunca un enlace ascendente (el puerto por el que el Dashboard llega al switch), un troncal, un miembro de una agregación de enlaces, un puerto con un vecino LLDP o CDP, ni un puerto que DENIS no pueda demostrar que es un puerto de acceso simple. También se rechaza cuando el puerto ya está apagado. |
| Cuarentena por VLAN (`access_vlan`) | No construida en esta versión. | |
| Finalizar sesiones | No disponible: Meraki no documenta ninguna forma de terminar una sesión en un MX o MS. | |

Un bloqueo de flujo (una regla de denegación para dos hosts) **no está admitido** en Meraki, por el motivo de la opción 3. Se muestra atenuado con ese motivo.

## Configuración

1. **Clave de API.** En el Dashboard cree una clave de API para una **cuenta de administrador dedicada** (Organization → Settings → Dashboard API access, y después el perfil propio del usuario → API access). El rol es *Network admin* (lectura y escritura) en la única red que DENIS gestiona. *Read-only* basta para probar y leer pero no puede bloquear. No use un administrador de organización. Mantenga la clave fuera de todo salvo DENIS: la clave se envía como cabecera `X-Cisco-Meraki-API-Key` en cada llamada y se guarda solo en el almacén de secretos cifrado (`nac.meraki.api_key`).
2. **Organización y red.** Anote el **identificador de organización** y el **identificador de red** (ambos están en las URL del Dashboard; un identificador de red tiene el aspecto `L_646829496481099333`). DENIS comprueba que la red pertenece a la organización (`GET /networks/{id}` devuelve `organizationId`) y rechaza las acciones nuevas cuando no es así, y una acción de puerto necesita una red con switches.
3. **Directiva de grupo de cuarentena (opcional).** En el Dashboard cree una directiva de grupo (Network-wide → Group policies) y establezca lo que puede hacer un cliente en cuarentena: DHCP, DNS, un servidor de remediación, nada más. DENIS nunca la crea ni la edita. Escriba su **nombre o identificador** en *Quarantine group policy*. Déjelo vacío para desactivar la cuarentena en esta red.
4. *Red → Equipos* → **Cisco Meraki** → **Añadir…**: la dirección de la Dashboard API (`https://api.meraki.com`; un fragmento regional como `api.meraki.cn` o `api.gov-meraki.com` solo si su organización está allí), el identificador de organización, el identificador de red, la clave de API, las MAC que nunca se deben bloquear (el propio DENIS, la puerta de enlace, sus puntos de acceso y switches) y la directiva de grupo de cuarentena.
5. **Para una acción de puerto:** el objetivo es el **número de serie** del switch y el **identificador de puerto** tal como lo muestra el Dashboard (por ejemplo `7`). Solo se acepta un switch MS de la red configurada.

## Límites de ritmo

La Dashboard API permite unas diez peticiones por segundo y organización, y responde `429` con un `Retry-After` (segundos) cuando se supera. Un `429` significa que la petición **no se procesó**, así que DENIS espera el tiempo indicado (como máximo 10 segundos, como máximo tres veces) y la vuelve a enviar. Cuando se agota la espera, la acción se rechaza sin haber cambiado nada, y nunca se registra como «desconocido». Las rutas antiguas usan la misma espera. Una acción de puerto hace de cuatro a seis llamadas de lectura antes de escribir; una acción de cliente, dos.

## Desbloqueo y liberación

* **Bloqueo de cliente:** la directiva anterior se lee **antes** del bloqueo y se escribe en la fila del libro **antes** de tocar el Dashboard, de modo que una respuesta perdida no puede dejar un cliente bloqueado con su directiva antigua olvidada. La liberación vuelve a poner exactamente esa directiva (incluido un identificador de directiva de grupo). Si el cliente ya no está bloqueado (alguien lo cambió), DENIS lo deja tranquilo y lo dice en los pasos. DENIS se niega a retirar un bloqueo del que no tiene registro.
* **Cuarentena:** lo mismo, solo mientras el cliente siga en la directiva de grupo de DENIS.
* **Puerto:** solo mientras el puerto siga apagado.
* La antigua solicitud *Bloquear…* se retiró en la 4.7.0 y la antigua *Desbloquear* en la 4.9.0 (ambas responden `410 retired`): DENIS ya no libera un bloqueo que hicieron; libérelo en el dispositivo y después cierre el registro con *Resuelto a mano…* ([Aplicación](../enforcement.md)).

### Cambios desde la 4.5

* Un cliente en la directiva de grupo de cuarentena no se bloquea encima: libere primero la cuarentena. De lo contrario, la liberación de cualquiera de las dos
  devolvería al cliente el estado de la otra.
* Una liberación cuya directiva de grupo anterior se eliminó en el Dashboard da al cliente la directiva Normal, y un paso lo dice.
* Un cliente que el Dashboard ya no conoce (404) no es una lectura de un bloqueo: la comprobación horaria mantiene la acción en efecto.
* Una liberación no la detiene una MAC puesta en la lista protegida después del bloqueo.
* Un bloqueo de una dirección MAC privada (aleatorizada) dice en el plan que el dispositivo puede volver con otra.

## Huérfanos, y por qué una directiva de cliente no se puede enumerar

Una directiva de cliente no tiene nombre y no puede llevar un marcador, así que DENIS no puede encontrar, solo desde el Dashboard, un cliente que haya dejado bloqueado. El registro es el libro: los datos del objetivo y para deshacer de la fila contienen la MAC, la directiva anterior y la directiva de grupo anterior, y un cliente que DENIS bloqueó sigue visible en *Respuestas activas* hasta que se libera o caduca. El único objeto de Meraki con nombre es una directiva de grupo, y DENIS no crea ninguna. Por eso la comprobación de huérfanos enumera directivas de grupo llamadas `denis-<tag>-...` (un nombre que afirma haber sido creado por esta instalación) y nunca elimina ninguna: retírela en el Dashboard si no está en uso.

## Qué está verificado

Solo contra el Dashboard simulado de `src/nac_meraki/orch_tests.rs` (y las pruebas anteriores de `src/nac_meraki.rs`): las rutas antiguas hacen las mismas llamadas y la misma fila del libro que el código anterior a la 4.1; el bloqueo y la liberación con la directiva anterior (normal, en lista blanca, directiva de grupo); el rechazo de un cliente desconocido, ya bloqueado o protegido y de una dirección IP; la cuarentena por nombre e identificador de directiva de grupo, la restauración de una directiva de grupo anterior, el rechazo de un cliente bloqueado, de un cliente que ya está allí y de una directiva de grupo ausente; una liberación que deja tranquilo un cliente que otra persona cambió; respuestas perdidas, escrituras rechazadas y errores del servidor; una red en la organización equivocada; desactivar un puerto (releído, liberado, dejado tranquilo cuando alguien lo encendió), cada rechazo estricto (enlace ascendente, troncal, LLDP, CDP, agregación de enlaces, ya apagado, no es un switch, el switch de otra red, puerto desconocido, identificador de puerto erróneo, estados ilegibles); un puerto que cambia entre el plan y la aplicación; las esperas por `429` y un `429` sin fin; los rechazos de laboratorio que envían cero peticiones. **No se verificó ninguna escritura en ninguna organización real de Meraki.**

**Verificado solo en lectura contra un Dashboard real** (entorno de pruebas Meraki de Cisco DevNet, 2 de diciembre de 2026, DENIS 4.6.2; un MX100, un
MS350-48LP, un MR52 y un MV12W, sin clientes):

* Se acepta la clave de API en `X-Cisco-Meraki-API-Key`, y *Probar conexión* responde.
* `GET /networks/{id}/clients/{mac}/policy` responde `404` para un cliente que la red no conoce. DENIS dice que no tiene
  registro del cliente.
* `GET /networks/{id}` devuelve `organizationId` como cadena. Se rechaza una red de otra organización, y un
  identificador de red desconocido responde `404` y se rechaza.
* `GET /networks/{id}/groupPolicies` se puede leer. Se rechaza un nombre de directiva de grupo que no existe.
* La lectura de clientes: `GET /organizations/{id}/devices?networkIds[]=...` (la forma de matriz funciona) enumeró los cuatro dispositivos,
  y `GET /networks/{id}/clients` dio una lista vacía.
* Desactivar puerto se rechaza para los puertos troncales del switch.

No se ejecutó allí: ninguna escritura (bloqueo, cuarentena, puerto, liberación, ampliación, caducidad), las esperas por `429` ni el retraso antes de que un
cambio surta efecto. Todo esto sigue como se ha descrito arriba, comprobado solo contra el Dashboard simulado.

Esa ejecución mostró además que el Dashboard responde `404` tanto para un cliente desconocido como para una red desconocida. Por eso *Probar
conexión* pasó con un identificador de red erróneo. La siguiente versión lee además la red cuando la lectura del cliente
responde `404`, de modo que un identificador de red o de organización erróneo hace fallar la prueba.

Comportamientos que son datos del fabricante no demostrados (marcados como **[verify]** en el código):

* `GET /networks/{id}` devuelve `productTypes`; `GET /networks/{id}/groupPolicies` enumera `groupPolicyId` y `name` (que se devuelve `organizationId` y que la lista se puede leer está verificado arriba).
* `GET /devices/{serial}` devuelve `networkId` y `model` (`MS...` para un switch).
* `GET` y `PUT /devices/{serial}/switch/ports/{portId}` leen y cambian `enabled` y `type` (`access` o `trunk`), y un `PUT` responde el puerto tal como está ahora. DENIS trata un `PUT` que responde sin el puerto como desconocido, no como hecho.
* `GET /devices/{serial}/clients?timespan=86400` enumera los clientes que un switch vio en el último día, cada uno con su `mac` y su `switchport`. DENIS lo lee antes de una acción de puerto para saber qué dispositivos hay detrás del puerto ([dispositivos «No tocar»](../enforcement.md#dispositivos-no-tocar)). Cuando el Dashboard no tiene esa lista para el switch, o no nombra ningún cliente en el puerto, el plan tiene una advertencia que marcar.
* `GET /devices/{serial}/switch/ports/statuses` informa `isUplink`, `lldp` y `cdp` por puerto. Un puerto sin `isUplink` es desconocido y se rechaza.
* `GET /networks/{id}/switch/linkAggregations` enumera el `serial` y el `portId` de los miembros de cada agregación.
* Que la directiva de cliente `Blocked` termine una conexión que ya está abierta depende de la línea de producto: un punto de acceso retira del SSID a un cliente bloqueado, y un switch o un appliance aplican una directiva de tráfico que detiene el tráfico nuevo pero no está documentado que derribe una sesión abierta.
* El límite de ritmo de unas diez peticiones por segundo y la cabecera `Retry-After` en segundos.

## Límites

* Una red por instancia de conector.
* Un cliente se nombra por su **dirección MAC**. Se rechaza un objetivo que solo tenga una dirección IP. El tráfico dentro de la propia subred del cliente no pasa por un MX y no se ve afectado por una directiva aplicada allí.
* Los puntos de acceso MR se bloquean mediante la directiva de cliente; sus puertos no son puertos.
* Puertos de switch solo en switches MS de la red configurada. Se acepta un identificador de puerto apilado o modular tal como lo muestra el Dashboard.

## Credenciales

Una única clave de API del Dashboard (`nac.meraki.api_key`), enviada como cabecera `X-Cisco-Meraki-API-Key` en cada llamada: no hay sesión y nada se conserva entre llamadas. Nunca se escribe en el libro, en el registro de auditoría ni en una notificación.

## Visibilidad de clientes (solo lectura, 4.3, Experimental)

Con **Leer los clientes que ve esta red** marcado (activado de forma predeterminada en un conector Meraki nuevo), DENIS enumera los clientes de
la única red del conector y los muestra en *Red → Mapa* (un cliente Wi-Fi bajo su punto de acceso con su SSID
y VLAN, un cliente cableado en su switch MS y puerto cuando ningún switch que DENIS lea lo ubica), en el panel de dispositivo del mapa y como
*N clientes vistos · Experimental* en la fila de Equipos. **Nunca escribe**: toda petición es un `GET`, nada se bloquea
ni se cambia en el Dashboard, y nada de lo que lee decide ni afloja una respuesta.

* **Qué se lee**, cada 5 minutos (el Dashboard actualiza su lista de clientes como máximo cada cinco minutos), solo por el nodo
  líder: `GET /api/v1/organizations/{organizationId}/devices?networkIds[]={networkId}` (nombres y tipos de producto de
  los puntos de acceso, switches y appliances) y `GET /api/v1/networks/{networkId}/clients?perPage=1000&timespan=86400`
  (MAC, IP, descripción, primera y última vez visto, VLAN, SSID, puerto de switch, dispositivo en el que se vio, cableado o inalámbrico,
  en línea o sin conexión). Ambas listas se paginan con la cabecera `Link` (`rel=next`); nunca se sigue un enlace a otro host.
  `GET /devices/{serial}/clients` no se necesita ni se usa; `GET /networks/{id}/devices` está obsoleto según Cisco y no se
  usa.
* **Dónde está conectado un punto de acceso (4.4):** para cada punto de acceso (como máximo 30 por lectura, una petición cada vez)
  `GET /api/v1/devices/{serial}/lldpCdp` da el vecino LLDP o CDP de su puerto cableado. Cuando ese vecino es exactamente
  otro dispositivo de la red (primero por dirección de gestión, después por nombre), el punto de acceso se dibuja bajo él en el
  mapa, con el puerto del vecino. Un vecino desconocido o un nombre ambiguo no dibuja nada.
  Para cada switch (como máximo 20 por lectura, después de los puntos de acceso) se lee `GET /api/v1/devices/{serial}/switch/ports/statuses`
  y solo se usa el puerto con `isUplink` verdadero: su vecino LLDP o CDP es el padre, cuando es exactamente otro dispositivo
  de la red. Ningún puerto marcado, dos o más marcados (una agregación, un enlace ascendente doble) o un vecino desconocido no dibujan nada;
  DENIS nunca toma un enlace descendente por el ascendente. Documentado: la respuesta tiene `isUplink`, `lldp` y `cdp` por puerto (no tiene
  ningún campo llamado `uplink`). Mejor estimación: que el vecino del puerto marcado siempre venga rellenado. Si no se pudo preguntar
  a un switch (límite de llamadas, presupuesto de tiempo, respuesta rechazada), la instantánea lleva una nota que dice que la lectura fue parcial.
  **No verificado** en una organización real.
* **Permisos:** basta con una clave de API de un administrador de organización con acceso de **solo lectura** para la lectura.
* **Límites de ritmo:** el Dashboard permite unas diez peticiones por segundo y organización, compartidas con las demás herramientas de la
  organización. Una lectura de 2000 clientes necesita tres peticiones, más una por punto de acceso (como máximo 30). Un `429` se espera durante el `Retry-After` que da (como
  máximo 10 s, como máximo tres veces por petición); después la lectura falla y la siguiente espera más (hasta 30 minutos).
* **Límites acotados:** como máximo 6 páginas y 5000 clientes, 1000 dispositivos, 8 MB por respuesta, 20 s por petición, y cada texto recortado a 96
  caracteres. Una lista cortada por un límite es *parcial* y nunca se usa para concluir que un cliente ha desaparecido. Tras tres lecturas
  fallidas, Estado dice que no se pudo leer el Dashboard; la última lista sigue mostrada, marcada como *no actual*.
* **Verificado con:** solo un simulador (`src/controller_clients/tests.rs`): 2000 clientes en dos páginas, dispositivos de
  otra red excluidos, esperas por `429` y un `429` sin fin, un `Link` a otro host, respuestas mal formadas. Comprobado
  contra la referencia actual de la API de Cisco (2026-10-28). **No verificado** en una organización real: la unidad de `firstSeen` y
  `lastSeen` (leída como segundos Unix, según los ejemplos de la referencia) y la forma de matriz del parámetro `networkIds[]`.

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Política de grupo de cuarentena (nombre o identificador, opcional)**: la directiva de grupo que usted creó en el Dashboard para la cuarentena. DENIS pone como directiva de un cliente esa y vuelve a poner la anterior, y nada más: lo que permite la directiva de grupo es su propia definición, y DENIS nunca crea ni edita una directiva de grupo. Déjelo vacío para desactivar la cuarentena en esta red.

## 4.6.2: la red del bloqueo, clientes desconocidos y directivas que no se pueden devolver

Documentado a partir del código; no probado en un Dashboard.

* Una liberación y su relectura miran en la red en la que se hizo el bloqueo (registrada con la acción), no en la red que el
  conector nombra hoy.
* La liberación de un cliente que el Dashboard no conoce allí (404: olvidado, o la clave de API no puede verlo) es «no determinable»,
  nunca «liberado»: la acción sigue abierta. Compruebe la directiva del cliente y marque la acción como resuelta a mano.
* Una lista de agregaciones de enlaces que no es una lista hace que se rechace un puerto; una lista de directivas de grupo que no se puede leer hace que se rechace un bloqueo de un
  cliente que está en una directiva de grupo.
* Un bloqueo de un cliente cuya directiva DENIS no puede volver a escribir tal como está (cualquiera que no sea Normal, Whitelisted o una directiva de grupo,
  como una directiva por SSID) se rechaza en el plan, para que una liberación nunca falle para siempre.
* Un puerto que DENIS apagó se encuentra por el número de serie del switch (4.10.1), así que su liberación funciona
  después de que el conector se apunte a otra red o el switch se mueva a una. Una acción nueva sigue necesitando que
  el switch esté en la red del conector.

<!-- source-sha256: 0f4918ed6de44a0a6c99b9f7ba9144196b66764a058b1692c9b7a5049a66b4be -->
