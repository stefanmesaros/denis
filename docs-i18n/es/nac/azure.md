# Aplicación: grupos de seguridad de red (NSG) de Microsoft Azure

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/azure.md).*

Estado: **Experimental.** Todo lo que sigue se construyó a partir de la referencia REST publicada por Microsoft de Azure Resource Manager (ARM) y se comprobó contra un ARM simulado en las propias pruebas de DENIS. Nunca se ha ejecutado contra una suscripción real. Nada de lo que hay aquí figura como validado en hardware.

Uso de laboratorio: la cuarentena (el intercambio que se llamaba «bloqueo» antes de la 4.1) solo se permite mientras un administrador tenga activado *Permitir conectores experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*. Las acciones nuevas de la 4.1 (bloqueo de host mediante el grupo de aislamiento, bloqueo de flujo) necesitan además *Permitir acciones experimentales (uso de laboratorio)*. Liberar una acción y retirar lo que DENIS creó siempre funciona.

Además de los rechazos propios del conector, toda acción a través de él se rechaza para una dirección de bucle local, sin especificar, de difusión o multicast, para el propio DENIS y para la puerta de enlace, para una máquina de la lista protegida de este conector, para una dirección en una alerta `arp_conflict` abierta (salvo que el administrador marque una casilla para aceptarlo), antes de que se envíe nada. Liberar nunca se rechaza por estos motivos.

## Qué es en realidad el antiguo «bloqueo»

Antes de la 4.1, el bloqueo de este conector trasladaba todas las interfaces de red de una VM a un grupo de seguridad de red (NSG) que usted creaba para la cuarentena. Eso siempre fue una **cuarentena de la máquina**, no el bloqueo de una dirección, y ahora DENIS lo llama así (*Cuarentena*, método `nsg_swap`). Las rutas antiguas ya no existen (*Bloquear…* desde la 4.7.0, *Desbloquear…* desde la 4.9.0). Una acción rechaza un nombre de VM que la lista de dispositivos de DENIS no conozca (por la importación de la nube de Azure o por un nombre de host): sin él, DENIS no puede comprobar que la VM no sea el propio DENIS, la puerta de enlace o un dispositivo protegido. Ejecute antes la importación de la nube para la suscripción.

## Qué puede hacer DENIS en Azure

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Cuarentena** (`nsg_swap`) | Cada interfaz de red de la máquina se apunta al NSG que usted creó para la cuarentena. DENIS recuerda el NSG que tenía cada interfaz (o ninguno) y etiqueta cada interfaz (vea más abajo). | Nunca crea ni edita una regla. Lo que puede alcanzar una máquina en cuarentena lo deciden las reglas de su NSG (DHCP, DNS, un servidor de remediación). DENIS no las comprueba. |
| **Bloquear dispositivo** (`isolation_nsg`) | El mismo intercambio, en un segundo NSG que usted creó **sin ninguna regla de permiso**, de modo que la máquina no puede ni enviar ni recibir. | Lo mismo: DENIS nunca crea ni comprueba una regla en él. Una regla en él que permita tráfico deja pasar ese tráfico. |
| **Bloquear flujo** (`deny_rule`) | Una regla de denegación **entrante** y otra **saliente** para un origen, destino, protocolo y puerto, en el NSG que usted nombró para las reglas de DENIS: `denis-<tag>-<id>` (entrante) y `denis-<tag>-<id>-o` (saliente), y `-r` y `-ro` para el camino de vuelta cuando se piden ambos sentidos. | Solo con el interruptor por instancia *Permitir que DENIS cree reglas de denegación en este cortafuegos*. Solo `access: Deny`: ningún camino del código construye una regla de permiso. Nunca `*` ni una red como origen o destino. No vincula el NSG a ningún sitio. Las conexiones abiertas pueden continuar durante un breve tiempo. |
| Finalizar sesiones | No disponible: Azure no tiene ninguna llamada que DENIS use para terminar sesiones. | |
| Desactivar puerto | No disponible: una instancia en la nube no tiene puerto de switch. | |

Por qué una regla entrante y una saliente: DENIS no puede saber si su NSG está vinculado a la interfaz o subred del origen o del destino. Una regla saliente cubre el primero, una entrante el segundo. Un flujo en ambos sentidos son cuatro reglas.

## Configuración

1. **Registro de la aplicación.** En Entra ID (Azure AD), registre una aplicación (entidad de servicio) para DENIS y cree un secreto de cliente.
2. **Rol.** Dé a la entidad de servicio un rol en el **único grupo de recursos** en el que trabaja DENIS. Los permisos mínimos se enumeran más abajo. El rol integrado *Network Contributor* los cubre (y más); un rol personalizado es mejor.
3. **NSG de cuarentena** y, si quiere el bloqueo de host, un **NSG de aislamiento**: créelos y dé a DENIS sus identificadores de recurso completos. DENIS nunca crea ni edita sus reglas.
4. **NSG para las reglas de denegación de DENIS (solo para bloqueos de flujo).** Cree un NSG destinado a las reglas de DENIS, **vincúlelo** a las interfaces de red o subredes de las máquinas que deba proteger y dé a DENIS su identificador de recurso completo. DENIS usa en él una banda de 100 números de prioridad (por defecto desde 100, configurable de 100 a 3997 como *Primer número de prioridad para las reglas de DENIS* en los ajustes del conector): los números libres más bajos de la banda. **DENIS rechaza cuando una regla suya que permite tráfico tiene un número más bajo** que el que usaría, porque esa regla todavía podría dejar pasar el tráfico. Ponga sus propias reglas de permiso en números más altos (a partir de 300 por defecto está bien).
5. Rellene el conector: *tenant id*, *client id*, *Secreto de cliente* (secreto), *subscription id*, *resource group*, *quarantine NSG*, opcionalmente *isolation NSG* y *NSG for DENIS deny rules*, y los nombres de VM que nunca se deben bloquear.
6. **Bloqueos de flujo:** marque *Permitir que DENIS cree reglas de denegación en este cortafuegos* solo si acepta que DENIS escriba reglas en ese NSG. Está desactivado de forma predeterminada, y DENIS no creará ninguna regla mientras esté desactivado; una regla creada antes se retira igualmente al liberar su acción. Necesita el identificador del NSG anterior. Cambiarlo necesita su contraseña. Una regla de denegación equivocada puede cortar tráfico.

## Permisos mínimos

| Necesario para | La entidad de servicio debe tener permiso para (en el grupo de recursos) |
|---|---|
| Todos los intercambios y encontrar una máquina por su dirección | `Microsoft.Compute/virtualMachines/read`, `Microsoft.Network/networkInterfaces/read`, `Microsoft.Network/networkInterfaces/write` (la escritura cubre también las etiquetas) |
| Bloquear flujo | `Microsoft.Network/networkSecurityGroups/read`, `Microsoft.Network/networkSecurityGroups/securityRules/read`, `.../write`, `.../delete` sobre el único NSG para las reglas de DENIS |
| Escrituras asíncronas | `Microsoft.Network/locations/operations/read` (para seguir una respuesta `202`) |

**[verify]** los nombres exactos de las acciones con su versión de RBAC de Azure. DENIS nunca crea ni edita él mismo un NSG, y nunca escribe en un recurso que no figure aquí.

## Cómo se encuentra una máquina

Las rutas antiguas toman un nombre de VM. Las acciones nuevas toman la **dirección IP privada** de la máquina: DENIS enumera las interfaces de red del grupo de recursos, encuentra las que tienen esa dirección y toma la VM a la que están vinculadas. Si ninguna máquina, o más de una, tiene la dirección, DENIS rechaza y lo dice. Después ejecuta la protección genérica de direcciones sobre **todas** las direcciones privadas de esa VM (una segunda interfaz puede llevar el propio DENIS o la puerta de enlace) y aplica la lista protegida al nombre de la VM.

## Marcas en las interfaces de red

Cada interfaz que DENIS cambia con las acciones nuevas recibe cuatro etiquetas: `denis-owner` (la etiqueta de propietario de esta instalación), `denis-action` (el identificador de la acción), `denis-prior-nsg` (el NSG que tenía, o `none`) y `denis-nsg` (el NSG que DENIS puso ahí). Sus propias etiquetas se conservan. Se quitan solas cuando la acción termina. Las etiquetas hacen visible un intercambio en el portal y permiten a DENIS encontrar un intercambio cuya acción ha terminado o cuyo registro se perdió (un huérfano, que figura en *Estado*). DENIS devuelve un huérfano solo a partir de su propio registro de la acción, y solo mientras siga llevando el grupo que DENIS intercambió. Si el registro se perdió, DENIS rechaza y muestra lo que dice la etiqueta `denis-prior-nsg`: compruébela y devuelva el grupo usted mismo, porque cualquiera que pueda escribir etiquetas puede cambiarla. Las reglas de NSG no pueden llevar etiquetas, así que una regla lleva `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` en su descripción (como máximo 140 caracteres) y el nombre `denis-<tag>-<id>`. El texto que usted escribió como motivo nunca se envía a Azure. DENIS solo elimina reglas que llevan su propia marca de propietario. Una regla con un nombre al estilo de DENIS que no la lleve nunca se toca, y la acción se rechaza.

**Una restauración nunca sobrescribe el cambio de otra persona.** Cuando una acción termina, DENIS devuelve una interfaz a su estado anterior solo mientras siga llevando el NSG que DENIS intercambió. Si un administrador la apuntó a otro sitio entretanto, DENIS la deja tranquila, quita solo sus propias etiquetas y lo anota en los pasos de la acción.

## Comportamiento de la nube

* **Consistencia eventual.** Azure responde a una escritura mientras el recurso todavía está en `Updating`. DENIS vuelve a leer la interfaz o las reglas, como máximo cuatro veces con una pausa, hasta que `provisioningState` es `Succeeded` y el contenido es lo que escribió. Un `Updating` que no termina deja la acción como *no confirmado*, nunca como «aplicada». Una escritura aceptada (`202`) se consulta durante hasta 30 segundos.
* **Cambios simultáneos.** Cada escritura de una interfaz lleva el `etag` leído antes (`If-Match`). Si otra persona cambió la interfaz entretanto, Azure responde `412`, el cambio no se hace, y una restauración se repite desde una lectura nueva (como máximo tres veces).
* **Limitación de peticiones.** Azure responde `429` (y `503` con `Retry-After`) cuando una suscripción pregunta demasiado deprisa. DENIS espera, como máximo 10 segundos cada vez, y repite la petición hasta tres veces. Una petición que sigue rechazada no cambió nada.
* **Colisiones de prioridad.** Si otro que escribe toma el número que DENIS eligió, Azure responde con un rechazo que nombra la prioridad. DENIS vuelve a leer las reglas y elige de nuevo, como máximo tres veces, y después rechaza.
* **Límite de reglas.** Un NSG admite como máximo 1000 reglas. DENIS se niega a crear reglas en uno que esté casi lleno.
* **Región y suscripción.** Un conector trabaja en una suscripción y un grupo de recursos. No se encuentra una VM fuera de él.

## Rechazos que no se pueden desactivar

* Un flujo que tenga como uno de sus extremos una dirección de plataforma de Azure (168.63.129.16, el wire server, y 169.254.169.254, el servicio de metadatos): una regla de denegación para ellas rompería la VM.
* Un flujo ICMP entre direcciones IPv6: DENIS no puede verificar que una regla de Azure coincida con él.
* Una máquina con una interfaz que ya lleva el grupo de cuarentena o de aislamiento, o una etiqueta que empiece por `denis-owner`: DENIS nunca se apropia.

## Qué está verificado

Solo contra el ARM simulado de `src/nac_azure/tests.rs`: el intercambio de cada interfaz con sus marcas y `etag`, la restauración exacta de lo que había (un grupo o ninguno; sus propias etiquetas conservadas), encontrar la máquina por dirección (ninguna, dos, una enumeración en páginas), la lista protegida sobre el nombre y sobre cada dirección de la VM, un intercambio ya hecho, una escritura rechazada, una carrera perdida (`412`), la limitación de peticiones (acotada), las lecturas en `Updating` (acotadas), las escrituras asíncronas (consultadas, fallidas, dejadas como *aplicada parcialmente*), las reglas de flujo (ambos sentidos, TCP, UDP, ICMP, IPv6, en la banda, colisiones, reglas de permiso por delante, una banda llena, un NSG casi lleno, una regla guardada con otro número, una regla rechazada, una respuesta perdida, la segunda de dos rechazada) y su retirada, los huérfanos encontrados por marca y retirados solo cuando la llevan, las reglas de otra instalación de DENIS que se dejan tranquilas, las rutas antiguas (mismas llamadas, mismo efecto, filas de versiones anteriores), los rechazos por falta de consentimiento expreso y de interruptor de laboratorio, y la caducidad. **No verificado en ninguna suscripción real.**

Comportamientos que son datos del fabricante no demostrados (marcados como **[verify]** en el código):

* El `PUT` de una interfaz de red acepta `If-Match` con el `etag` del `GET` y responde `412` si no coincide, y acepta el objeto `tags` devuelto con los cuatro de DENIS añadidos.
* `GET .../networkInterfaces` en un grupo de recursos enumera `properties.ipConfigurations[].properties.privateIPAddress` y `properties.virtualMachine.id`.
* `PUT .../networkSecurityGroups/{nsg}/securityRules/{name}` crea una regla y responde `201`, o `202` con `Azure-AsyncOperation`, y el `GET` del NSG enumera sus reglas con su `provisioningState`.
* Las prioridades de las reglas son únicas por sentido (DENIS las mantiene únicas en ambos sentidos para mayor seguridad).
* Una colisión de prioridad se responde con un `4xx` cuyo texto nombra la prioridad.
* El protocolo de regla `Icmp` cubre solo ICMPv4.
* Una regla de denegación en un NSG vinculado a una interfaz de red detiene también el tráfico dentro de una subred.
* Los nombres de las acciones de RBAC de Azure de la tabla anterior.

## Límites

* Tanto IPv4 como IPv6 para flujos; la cuarentena y el bloqueo de host encuentran una máquina por una dirección privada de cualquiera de los dos tipos.
* Los NSG son **con estado**: las conexiones nuevas se detienen enseguida, pero una conexión que ya estaba abierta puede continuar un breve tiempo. DENIS no puede terminarla.
* Una regla de flujo funciona solo donde está vinculado el NSG. DENIS no comprueba dónde.
* Un NSG en una subred y un NSG en una interfaz de red se evalúan los dos, en serie: una denegación en cualquiera deniega. El intercambio cambia solo el grupo de la interfaz.
* NAT: un NSG ve las direcciones privadas de la interfaz.

## Credenciales

OAuth2 solo de aplicación de Azure AD, concesión de credenciales de cliente: `tenant_id` y `client_id` son configuración sin secreto, y el secreto de cliente se guarda solo en el almacén de secretos cifrado (`nac.azure.client_secret`). Se obtiene un token nuevo para cada llamada y nunca se guarda en caché. El secreto nunca se escribe en el libro, en el registro de auditoría ni en una notificación.

## Instancias existentes

Las instancias de versiones anteriores siguen funcionando y nada cambia para ellas: el mismo intercambio de cada interfaz por nombre de VM, las mismas llamadas (sin etiquetas, sin `If-Match`), la misma restauración del grupo original de cada interfaz. Una diferencia en el registro: los grupos originales de una interfaz se escriben ahora en los datos para deshacer del registro, antes del primer cambio, y ya no en su objetivo; un registro hecho por una versión anterior los conserva en su objetivo y todavía se libera. La antigua solicitud *Bloquear…* se retiró en la 4.7.0 y la antigua *Desbloquear* en la 4.9.0 (ambas responden `410 retired`): DENIS ya no libera un bloqueo que hicieron; libérelo en el dispositivo y después cierre el registro con *Resuelto a mano…* ([Aplicación](../enforcement.md)). Los registros de las acciones nuevas se liberan desde la lista de acciones.

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Id de recurso del NSG de aislamiento (opcional)**: el grupo de seguridad de red que usted creó para el bloqueo de host: sin ninguna regla de permiso, de modo que una máquina cuyas interfaces de red lo lleven no puede enviar ni recibir. DENIS solo cambia el grupo de la interfaz y vuelve a poner el antiguo, y nunca crea ni edita una regla en él. Déjelo vacío para desactivar el bloqueo de host.
- **NSG para las reglas de denegación de DENIS (opcional)**: el grupo de seguridad de red que usted nombró para las reglas de denegación de DENIS, como su identificador de recurso completo. Vincúlelo a la interfaz de red o a la subred de las máquinas que deba proteger. DENIS solo añade y elimina en él sus propias reglas y nunca edita el grupo. Solo es necesario para «Permitir que DENIS cree reglas de denegación».
- **Permitir que DENIS cree reglas de denegación en este cortafuegos**: desactivado de forma predeterminada. Cuando está activado, DENIS puede crear reglas de denegación para un bloqueo de flujo en el grupo nombrado arriba (una regla entrante y otra saliente por cada sentido), llamadas denis-... y marcadas DENIS managed en la descripción, y eliminarlas de nuevo cuando la acción termina. Nunca crea una regla de permiso. Una regla de denegación equivocada puede cortar tráfico.
- **Primer número de prioridad de las reglas de DENIS (opcional)**: DENIS usa los 100 números de prioridad a partir de este (de 100 a 3997, por defecto 100) para sus reglas de denegación en el grupo anterior, tomando los libres más bajos. Rechaza cuando una regla suya que permite tráfico tiene un número más bajo, así que mantenga sus propias reglas de permiso en números más altos.

## 4.5.0: comprobaciones y liberaciones

* **Antes de un intercambio, DENIS pregunta a Azure** si la entidad de servicio puede vincular cada NSG que quita (y el que
  pone): `Microsoft.Network/networkSecurityGroups/join/action`, leído de
  `{nsg}/providers/Microsoft.Authorization/permissions`. Cuando Azure dice que no, el plan se rechaza y no se cambia nada
  («DENIS could isolate this VM but not put it back»); una lista de permisos que DENIS no puede leer no cambia nada (mejor estimación:
  la forma de esa respuesta está documentada, no se ha probado en un tenant real).
* **«En vigor» se refiere al NSG.** Una interfaz de red que lleva el NSG de DENIS pero está `Failed` o todavía `Updating` en
  Azure mantiene la acción activa con un aviso que nombra su estado; ya no se registra como retirada. Algunas
  interfaces a las que se devolvió su NSG mientras otras siguen llevando el de DENIS, y una interfaz vinculada a la VM después del
  bloqueo, mantienen también la acción activa con un aviso.
* **Un NSG de reglas eliminado a mano** permite que se cierre la liberación de un bloqueo de flujo: no queda en él nada de DENIS.
* **Dos escrituras a un NSG a la vez** (`409 AnotherOperationInProgress`) se esperan y se repiten hasta tres veces; una
  escritura que todavía se encuentre con ello se rechaza con una frase sobre el NSG, no sobre una interfaz de red.
* **La ruta antigua rechaza** una VM alguna de cuyas interfaces lleve el NSG de cuarentena o de aislamiento o una marca de DENIS
  de otra acción.

## 4.6.2: bloqueos de flujo, otros directorios y respuestas de estado

Documentado a partir del código; no probado en Azure.

* Un bloqueo de flujo al que le falta una regla, con una editada, sin terminar o superada por una regla de permiso, mientras otra de sus reglas
  sigue ahí, es una desviación, nunca algo «desaparecido». La liberación sigue retirando lo que queda.
* Una acción registra la dirección de Resource Manager y el directorio en los que se hizo. Cuando el conector usa otros, una
  interfaz o un NSG que no se encuentra es «no determinable»: la liberación no retira nada y la acción sigue abierta.
* Una respuesta de estado de `Azure-AsyncOperation` sin estado no es «succeeded»: DENIS sigue consultando, y una consulta que se agota es
  desconocida.
* Las rutas antiguas escriben una interfaz con su `etag`, de modo que un cambio hecho desde que DENIS la leyó se rechaza, no se sobrescribe.

## 4.10.1: escrituras aceptadas y liberaciones

Documentado a partir del código; no probado en Azure.

* Una escritura que Azure aceptó (`202`) y que termina en *Fallida* o *Canceled*, o cuyo estado no se puede consultar,
  es «no conocida», nunca «rechazada, no se cambió nada»: Azure puede dejar la interfaz en el NSG nuevo. La acción
  sigue abierta y se puede liberar.
* Una liberación prueba todas las interfaces de la máquina. Una que no se puede devolver mantiene la acción abierta y
  se nombra; las demás se devuelven.
* Cuando el NSG que tenía una interfaz antes de la cuarentena se borró entretanto, la liberación lo dice y no cambia
  nada en esa interfaz: póngale otro NSG en Azure y libere de nuevo.
* **Liberar sin NSG.** Tras un rechazo así, la acción ofrece *Liberar sin NSG…*. Necesita una marca y su contraseña,
  se escribe en el registro de auditoría y quita de esa interfaz el grupo de DENIS sin poner otro. Entonces solo
  filtra la máquina el NSG de la subred, si lo hay, y puede quedar abierta a Internet. DENIS lo hace solo en una
  interfaz cuyo NSG anterior Azure dice que está borrado, solo para la única liberación que pidió la persona, y nunca
  cuando se acaba el tiempo, con *Reintentar ahora* ni en la automatización.

<!-- source-sha256: 966d560176861ea3785605992c49bbfa66818fe33e376f239b8c22844ee0f305 -->
