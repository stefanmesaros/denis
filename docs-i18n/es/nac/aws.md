# Aplicación: grupos de seguridad de Amazon Web Services (AWS)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/aws.md).*

Estado: **verificado en una cuenta de AWS de laboratorio (eu-central-1), 3 de noviembre de 2026: el bloqueo de host mediante el grupo de seguridad de aislamiento y la cuarentena, encontrando la instancia por dirección IP privada, con las etiquetas `denis-owner`, `denis-action`, `denis-prior-groups` y `denis-sg`, la liberación al caducar, el rechazo para una dirección que ninguna instancia tiene y los rechazos para identificadores de instancia protegidos y redes protegidas.** El resto se construyó a partir de la referencia de la API de EC2 y se comprobó contra un EC2 simulado en las propias pruebas de DENIS.

Uso de laboratorio: ambas acciones están verificadas y no necesitan ningún ajuste de laboratorio. Liberar una acción y retirar lo que DENIS creó siempre funciona.

Además de los rechazos propios del conector, toda acción a través de él se rechaza para una dirección de bucle local, sin especificar, de difusión o multicast, para el propio DENIS y para la puerta de enlace, para una instancia de la lista protegida de este conector, para una dirección en una alerta `arp_conflict` abierta (salvo que el administrador marque una casilla para aceptarlo), antes de que se envíe nada. Liberar nunca se rechaza por estos motivos.

## Qué es en realidad el antiguo «bloqueo»

Antes de la 4.1, el bloqueo de este conector trasladaba todas las interfaces de red de una instancia EC2 a un grupo de seguridad que usted creaba para la cuarentena. Eso siempre fue una **cuarentena de la instancia**, no el bloqueo de una dirección, y ahora DENIS lo llama así (*Cuarentena*, método `security_group_swap`). Las rutas antiguas ya no existen (*Bloquear…* desde la 4.7.0, *Desbloquear…* desde la 4.9.0). Una acción rechaza un identificador de instancia que la lista de dispositivos de DENIS no conozca (la importación de la nube de AWS no lo ha enumerado): sin él, DENIS no puede comprobar que la instancia no sea el propio DENIS, la puerta de enlace o un dispositivo protegido. Ejecute antes la importación de la nube para la cuenta.

## Qué puede hacer DENIS en AWS

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Cuarentena** (`security_group_swap`) | Cada interfaz de red de la instancia recibe exactamente un grupo de seguridad: el que usted creó para la cuarentena. DENIS recuerda los grupos que tenía cada interfaz y etiqueta cada interfaz (vea más abajo). | Nunca crea ni edita un grupo de seguridad ni una regla. Lo que puede alcanzar una instancia en cuarentena lo deciden las reglas de su grupo (DHCP, DNS, un servidor de remediación). DENIS no las comprueba. |
| **Bloquear dispositivo** (`isolation_sg`) | El mismo intercambio, en un segundo grupo que usted creó **sin ninguna regla**, ni entrante ni saliente, de modo que la instancia no puede enviar ni recibir conexiones nuevas. | Lo mismo: DENIS nunca crea ni comprueba una regla en él. Una regla en él deja pasar ese tráfico. |
| Bloquear flujo | **No disponible, y no lo estará.** | Un grupo de seguridad solo permite tráfico: no tiene regla de denegación, así que no puede bloquear un flujo. Una ACL de red puede denegar, pero abarca toda la subred y es de usted: DENIS no la toca. |
| Finalizar sesiones | No disponible: AWS no tiene ninguna llamada que DENIS use para terminar sesiones. | |
| Desactivar puerto | No disponible: una instancia en la nube no tiene puerto de switch. | |

## Configuración

1. **Usuario o rol de IAM.** Cree un usuario de IAM dedicado para DENIS con una clave de acceso y la política mínima de más abajo.
2. **Grupo de seguridad de cuarentena** y, si quiere el bloqueo de host, un **grupo de seguridad de aislamiento**: créelos en la VPC de las instancias y dé a DENIS sus identificadores. En el grupo de aislamiento, **quite además la regla saliente predeterminada que permite todo**, o la instancia todavía podrá abrir conexiones. DENIS nunca crea ni edita sus reglas.
3. Rellene el conector: *ID de clave de acceso de IAM*, *clave de acceso secreta* (secreto), *region*, *quarantine security group id*, opcionalmente *isolation security group id*, y los identificadores de instancia que nunca se deben bloquear.

## Permisos mínimos de IAM

```json
{
  "Version": "2012-10-17",
  "Statement": [
    { "Effect": "Allow",
      "Action": ["ec2:DescribeNetworkInterfaces"],
      "Resource": "*" },
    { "Effect": "Allow",
      "Action": ["ec2:ModifyNetworkInterfaceAttribute", "ec2:CreateTags", "ec2:DeleteTags"],
      "Resource": "arn:aws:ec2:<region>:<account>:network-interface/*" },
    { "Effect": "Allow",
      "Action": ["ec2:ModifyNetworkInterfaceAttribute"],
      "Resource": "arn:aws:ec2:<region>:<account>:security-group/*" }
  ]
}
```

**Por qué todos los grupos de seguridad de la cuenta y la región, y no solo los dos que usted creó.** AWS comprueba `ModifyNetworkInterfaceAttribute` contra
cada grupo de seguridad que se *da* a una interfaz. Poner la interfaz en el grupo de cuarentena o de aislamiento necesita esos dos, pero **devolverla
necesita el grupo que tenía antes**, y ese es cualquier grupo que use una instancia suya. Una política que nombre solo los dos grupos de DENIS saca la
instancia y después no puede devolverla (AWS responde `UnauthorizedOperation` sobre el grupo antiguo; se descubrió en la primera ejecución contra una cuenta
real de AWS, el 3 de noviembre de 2026, región eu-central-1). Si no quiere `security-group/*`, enumere todos los grupos que puedan llevar sus instancias. Nunca limite esta
sentencia a los dos grupos de DENIS.

**Deshacer una acción a medias (4.10.1).** Cuando AWS rechaza el cambio de una interfaz posterior, DENIS solo devuelve las interfaces que cambió en esa acción, y solo mientras tengan el grupo que DENIS les dio o los que tenían antes: un cambio que otra persona hizo entretanto se queda. Cuando no se pueden enumerar las interfaces de la instancia, la comprobación periódica dice «no determinable», nunca «en vigor».

**DENIS lo comprueba antes de aislar nada.** Para cada interfaz de red de la instancia envía un *ensayo* del cambio (`ModifyNetworkInterfaceAttribute` con `DryRun`: AWS responde `DryRunOperation` cuando la llamada estaría permitida y no cambia nada), una vez para devolver la interfaz a los grupos que tiene ahora y otra para darle el grupo de cuarentena o de aislamiento. Si AWS fuera a rechazar cualquiera de los dos, DENIS lo dice con palabras sencillas y no toca la instancia: nunca aísla una instancia que no podría liberar. Los ensayos son dos peticiones adicionales por interfaz, solo cuando se aplica una acción, y cuentan para el ritmo de peticiones de la cuenta como cualquier otra llamada (una limitada se espera como se describe más abajo).

`DescribeNetworkInterfaces` no se puede limitar a recursos en EC2. **[verify]** en su cuenta los ARN de recurso exactos contra los que se comprueba `ModifyNetworkInterfaceAttribute` (la interfaz y cada grupo de seguridad que se le da). `ec2:CreateTags` y `ec2:DeleteTags` solo los necesitan las acciones nuevas (las rutas antiguas no escriben etiquetas): sin `CreateTags`, una acción nueva se rechaza y deshace su intercambio, de modo que nunca hay un intercambio sin marca. DENIS nunca necesita `AuthorizeSecurityGroup*`, `RevokeSecurityGroup*`, `CreateSecurityGroup`, `DeleteSecurityGroup` ni ningún permiso de ACL de red, y una prueba fija que el código nunca los llama. Una condición sobre la etiqueta `denis-owner` puede restringir más `DeleteTags`.

## Cómo se encuentra una instancia

Las rutas antiguas toman un identificador de instancia. Las acciones nuevas toman la **dirección IP privada** de la instancia: DENIS pide a EC2 las interfaces de red con esa dirección en la región del conector, encuentra la instancia a la que están vinculadas y rechaza cuando ninguna instancia, o más de una (dos redes que usan un mismo rango), la tiene. Después ejecuta la protección genérica de direcciones sobre **todas** las direcciones de todas las interfaces de esa instancia (una segunda interfaz puede llevar el propio DENIS o la puerta de enlace) y aplica la lista protegida al identificador de la instancia.

## Marcas en las interfaces de red

Cada interfaz que DENIS cambia con las acciones nuevas recibe cuatro etiquetas: `denis-owner` (la etiqueta de propietario de esta instalación), `denis-action` (el identificador de la acción), `denis-prior-groups` (los grupos que tenía, separados por comas, o `unknown` cuando no caben en los 256 caracteres que puede tener el valor de una etiqueta) y `denis-sg` (el grupo que DENIS puso ahí). Sus propias etiquetas se conservan. DENIS quita las suyas cuando la acción termina. Las etiquetas hacen visible un intercambio en la consola y permiten a DENIS encontrar un intercambio cuya acción ha terminado o cuyo registro se perdió (un huérfano, que figura en *Estado*). DENIS devuelve un huérfano solo a partir de su propio registro de la acción, y solo mientras siga llevando el grupo que DENIS intercambió. Si el registro se perdió, DENIS rechaza y muestra lo que dice la etiqueta `denis-prior-groups`: compruébela y devuelva los grupos usted mismo, porque cualquiera que pueda escribir etiquetas puede cambiarla.

**Una restauración nunca sobrescribe el cambio de otra persona.** Cuando una acción termina, DENIS devuelve una interfaz a su estado anterior solo mientras siga llevando únicamente el grupo que DENIS intercambió. Si un administrador le dio otros grupos entretanto, DENIS la deja tranquila, quita solo sus propias etiquetas y lo dice en el resultado de la liberación: qué interfaz, qué grupos llevaba en lugar del grupo que DENIS había puesto (la etiqueta `denis-sg`), y que DENIS no los volvió a cambiar. Una liberación así nunca se comunica como un simple «retirado»: se pide a la persona que mire esa interfaz en AWS.

## Mientras una acción está activa

* **El aislamiento se mantiene solo mientras ningún otro administrador cambie los grupos.** Un cambio a mano del grupo de seguridad (por ejemplo, añadir un grupo abierto a la interfaz aislada) quita el aislamiento, y AWS no tiene forma de prohibirlo. DENIS no lucha contra ello.
* **El barrido.** El trabajo de conciliación vuelve a leer de AWS cada acción activa al menos una vez cada hora y una vez después de cada arranque. Si una interfaz de una instancia aislada lleva el grupo de DENIS **y** otro, DENIS mantiene la acción activa (de modo que sigue terminando a su hora), escribe el hallazgo en la verificación de la acción, registra `nac.drift_partial` en el registro de auditoría y lanza un único aviso de gravedad alta que nombra la interfaz y los grupos. El mismo hallazgo no se anuncia de nuevo en el siguiente barrido. Si el grupo de DENIS ha desaparecido del todo, la acción se registra como retirada por otra persona, como en todos los conectores. **DENIS no lo arregla por sí mismo:** volver a poner los grupos sobrescribiría un cambio que hizo una persona, posiblemente a propósito, y le corresponde a ella decidir cuál de los dos es el correcto. El botón *Comprobar ahora* de la acción ejecuta enseguida la misma lectura.
* **La liberación puede retrasarse.** El trabajo de caducidad empieza una liberación 30 segundos después de la hora de fin (tarde, nunca pronto), y después vuelve a leer de AWS hasta que ve los grupos antiguos, de modo que los grupos regresan unos 30 a 45 segundos después de la hora mostrada (en la cuenta de laboratorio se vieron 45 segundos, antes de la 4.7.0; desde la 4.7.0 el trabajo se despierta en el segundo debido en lugar de mirar cada 10 segundos, aún no medido en AWS). Pulsar *Liberar* no espera los 30 segundos.

## Conexiones que ya estaban abiertas

Un grupo de seguridad decide sobre las conexiones **nuevas**. AWS mantiene vivas las conexiones que ya sigue después de que cambien los grupos de una interfaz, así que un `ping` o una sesión SSH que estuviera en marcha antes de la acción puede seguir funcionando un rato, y una conexión nueva se rechaza inmediatamente. Esto se vio en la primera ejecución contra una cuenta real de AWS (3 de noviembre de 2026, eu-central-1): un `ping` en marcha continuó tras el intercambio; detenerlo y empezar uno nuevo mostró el bloqueo. Si una conexión en curso debe terminar enseguida, termínela también en la instancia, o use el grupo de aislamiento, que además no tiene regla saliente, y empiece la acción antes de la sesión que le importa.

## Comportamiento de la nube

* **Consistencia eventual.** EC2 es de consistencia eventual: una lectura justo después de una escritura todavía puede mostrar los grupos antiguos. DENIS vuelve a leer, como máximo cuatro veces con una pausa, hasta que ve lo que escribió y las marcas de DENIS. Una lectura que todavía discrepe deja la acción como *no confirmado*, nunca como «aplicada».
* **Limitación de peticiones.** EC2 responde `RequestLimitExceeded` (HTTP 503) o `Throttling` cuando una cuenta pregunta demasiado deprisa. DENIS espera con un retroceso de 0,5, 1 y 2 segundos y repite la petición, como máximo tres veces. Una petición que sigue rechazada no cambió nada.
* **Sin comparar e intercambiar.** `ModifyNetworkInterfaceAttribute` sustituye la lista de grupos sin ninguna revisión. Un cambio que un administrador haga en el momento entre la lectura y la escritura de DENIS se sobrescribe; DENIS comprueba justo antes de la primera escritura que las interfaces siguen teniendo lo que leyó, y rechaza si no es así.
* **Región.** Un conector trabaja en una región. No se encuentra una instancia de otra región.

## Qué está verificado

**En una cuenta de AWS de laboratorio (eu-central-1), 3 de noviembre de 2026:** el bloqueo de host mediante el grupo de aislamiento y la cuarentena por dirección IP privada, las cuatro etiquetas, la liberación al caducar, el rechazo para una dirección que ninguna instancia tiene, el rechazo para identificadores de instancia protegidos y redes protegidas, y (vea arriba *Conexiones que ya estaban abiertas*) que una conexión en marcha sobrevive al intercambio mientras una nueva se rechaza. No se probó allí: IPv6, una instancia con varias interfaces de red, una instancia detrás de un equilibrador de carga, una segunda región, la limitación de peticiones.

**Contra el EC2 simulado de `src/nac_aws/tests.rs`:** el intercambio de cada interfaz con sus marcas, la restauración exacta de lo que había (sus propias etiquetas conservadas), el bloqueo de host con su grupo de aislamiento, encontrar la instancia por dirección (ninguna, dos, una enumeración en páginas), la lista protegida sobre el identificador y sobre cada dirección de la instancia, un intercambio ya hecho, una escritura rechazada, una etiqueta rechazada (se deshace el intercambio), una respuesta perdida, la segunda interfaz rechazada (la acción queda aplicada parcialmente hasta que se libera), la limitación de peticiones (acotada), una lectura rezagada (acotada), una restauración que deja tranquila una interfaz cambiada, grupos anteriores demasiado largos para una etiqueta, las rutas antiguas (mismas llamadas, mismo efecto, filas de versiones anteriores), los huérfanos encontrados por marca y devueltos solo cuando la llevan, los rechazos del ensayo (un grupo antiguo que DENIS no puede devolver, un grupo de intercambio que no puede dar), un grupo añadido a mano durante el bloqueo (la liberación lo dice y no cambia nada, el barrido lo advierte una vez y mantiene la acción) y la caducidad.

Comportamientos que no se probaron en la cuenta de laboratorio y siguen siendo datos del fabricante no demostrados (marcados como **[verify]** en el código):

* El filtro IPv6 `ipv6-addresses.ipv6-address` de `DescribeNetworkInterfaces` y el filtro `tag:<key>` que DENIS usa para encontrar un huérfano por su marca.
* Una llamada limitada se responde con el código de error `RequestLimitExceeded` o `Throttling`.
* Los ARN de recurso de IAM de la política anterior, aparte de `security-group/*`.

## Límites

* Los grupos de seguridad son **con estado**: una conexión ya seguida puede continuar hasta que quede inactiva, y DENIS no puede terminarla.
* Una instancia con más interfaces de las que la región informa en una sola enumeración se lee en páginas, hasta 20 de ellas.
* Una instancia con un grupo de seguridad por interfaz conserva un grupo por interfaz tras el intercambio (el grupo introducido, en cada interfaz).
* Las instancias detrás de un equilibrador de carga o una puerta de enlace NAT se encuentran por su propia dirección privada, no por la dirección que ve un cliente.

## Credenciales

Un identificador de clave de acceso de IAM de larga duración (configuración sin secreto) y una clave de acceso secreta (`nac.aws.secret_access_key`), firmados con AWS Signature Version 4. Se consideró un rol asumido y se descartó: solo aleja un salto el secreto de larga duración. El secreto nunca se escribe en el libro, en el registro de auditoría ni en una notificación.

## Instancias existentes

Las instancias de versiones anteriores siguen funcionando y nada cambia para ellas: el mismo intercambio de cada interfaz por identificador de instancia, las mismas llamadas (sin etiquetas, sin búsqueda por dirección), la misma restauración de los grupos originales de cada interfaz. Una diferencia en el registro: los grupos originales de una interfaz se escriben ahora en los datos para deshacer del registro, antes del primer cambio, y ya no en su objetivo; un registro hecho por una versión anterior los conserva en su objetivo y todavía se libera. La antigua solicitud *Bloquear…* se retiró en la 4.7.0 y la antigua *Desbloquear* en la 4.9.0 (ambas responden `410 retired`): DENIS ya no libera un bloqueo que hicieron; libérelo en el dispositivo y después cierre el registro con *Resuelto a mano…* ([Aplicación](../enforcement.md)). Los registros de las acciones nuevas se liberan desde la lista de acciones.

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Id del grupo de seguridad de aislamiento (opcional)**: el grupo de seguridad que usted creó para el bloqueo de host: sin ninguna regla, ni entrante ni saliente (quite también la regla saliente predeterminada que permite todo), de modo que una instancia cuyas interfaces lleven solo este grupo no puede enviar ni recibir conexiones nuevas. DENIS solo cambia los grupos de las interfaces y vuelve a poner los antiguos, y nunca crea ni edita una regla en él. Déjelo vacío para desactivar el bloqueo de host.

## 4.5.0: comprobaciones y liberaciones

* **La región y la clave de acceso se registran** en el registro de la acción (`region`, `access_key_id`). Su liberación y
  relectura firman para la región en la que se hizo la acción, incluso después de que cambie la región del conector. Las interfaces se
  piden por identificador: entonces EC2 dice si una no existe. Mientras el conector use la clave de acceso con la que se hizo la
  acción, una interfaz que no existe se ha ido (una instancia terminada), como antes; con otra clave (quizá
  otra cuenta), DENIS no puede determinarlo, así que la comprobación queda *desconocido* y la liberación se rechaza con una frase que
  dice por qué («vuelva a poner la clave de acceso antigua, o compruebe la interfaz y resuelva la acción a mano»). Una acción hecha
  antes de la 4.5.0 usa la región y la clave de hoy, como antes.
* **«En vigor» se refiere a los grupos.** Una interfaz que todavía lleva solo el grupo de DENIS está aislada, tengan o no
  las etiquetas de DENIS todavía: las etiquetas retiradas por un script de limpieza mantienen la acción activa con un aviso («DENIS's tags were
  removed ... the block is still in force»), y la liberación vuelve a poner los grupos antiguos tal como se registraron. Algunas interfaces
  a las que se devolvieron sus grupos mientras otras siguen llevando el grupo de DENIS, y una interfaz vinculada a la instancia después del
  bloqueo sin el grupo de DENIS, mantienen también la acción activa con un aviso. Solo cuando ninguna interfaz registrada lleva
  ya el grupo se registra la acción como retirada en otro sitio.
* **Un deshacer justo después de un paso rechazado** (una etiqueta rechazada, una segunda interfaz rechazada) lee hasta que ve el propio
  intercambio de DENIS y vuelve a poner los grupos antiguos incluso cuando la respuesta de EC2 aún va rezagada.
* **La ruta antigua rechaza** una instancia alguna de cuyas interfaces lleve el grupo de cuarentena o de aislamiento o una etiqueta de DENIS
  de otra acción: de lo contrario, su liberación volvería a poner el grupo de esa acción.

## 4.6.2: solo el «not found» de EC2 demuestra que una interfaz ha desaparecido

Documentado a partir del código. Una respuesta correcta que no enumera una interfaz registrada (una respuesta vacía o cortada, otra
forma) es «no determinable»; solo el `InvalidNetworkInterfaceID.NotFound` de EC2, preguntado donde se hizo la acción, demuestra que ha desaparecido. Una
respuesta sin el conjunto de interfaces es un error, nunca una lista vacía. La acción registra además el punto de acceso a través del cual se hizo;
cuando el conector usa otro, «not found» es también «no determinable».

## 4.10.1: errores de la pasarela y liberaciones

Documentado a partir del código.

* Un error sin código de error de EC2 (un `502` o `504` de una pasarela) deja abierto el resultado de un cambio: la
  acción queda sin confirmar y se puede liberar. Antes se registraba como rechazada.
* Una liberación prueba todas las interfaces de la instancia. Una que no se puede devolver (su grupo de seguridad
  anterior se borró, la clave no puede quitar etiquetas) mantiene la acción abierta y se nombra; las demás se
  devuelven.

<!-- source-sha256: 2be8184a0450821c892b0a3eace237a37cbd423371ab55a564a77f85692d0f4d -->
