# Aplicación: SonicWall SonicOS

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/sonicwall.md).*

Estado: **Experimental.** Todo lo que sigue se construyó a partir de la documentación publicada de la API de SonicOS 7 de SonicWall y de artículos de su base de conocimientos, y se comprobó contra un SonicWall simulado en las propias pruebas de DENIS. Nunca se ha ejecutado contra un SonicWall real. Los comportamientos del fabricante que aún no están demostrados se enumeran más abajo, en *Verificado y no verificado*.

**Solo SonicOS Gen7 / SonicOSX 7.x.** Todos los ejemplos de objetos y grupos de direcciones que funcionan y que SonicWall publica están marcados para firmware 7.X. Gen6 no está implementado ni se supone que funcione.

Uso de laboratorio: el bloqueo antiguo (*Bloquear dispositivo*, el grupo de direcciones) solo se permite mientras un administrador tenga activado *Permitir conectores experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*. La cuarentena es nueva en la 4.1 y necesita ese interruptor y además *Permitir acciones experimentales (uso de laboratorio)*. Probar, leer y liberar siempre funcionan.

Además de los rechazos propios del conector, toda acción a través de él se rechaza para una dirección de bucle local, sin especificar, de difusión o multicast, para el propio DENIS y para la puerta de enlace, para los servidores DNS y de directorio, para cualquier cosa de *No bloquear nunca estas direcciones IP* y para la dirección que usted está usando para llegar a la consola. La liberación nunca se rechaza por estos motivos.

## Qué puede hacer DENIS en un SonicWall

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Bloquear dispositivo** (grupo de direcciones) | Un objeto de dirección de host (`denis-<tag>-<id>` en la vía nueva, `denis-block-<ip>` en las rutas antiguas) en la zona que usted indique, añadido al grupo de direcciones que usted creó para los bloqueos, y después un commit. | No crea la regla de acceso que hace que el grupo bloquee algo: eso lo hace **su propia regla de denegación** que se refiere al grupo. No termina las conexiones abiertas. |
| **Cuarentena** (grupo de direcciones) | El mismo objeto de dirección, añadido a un segundo grupo de direcciones que usted creó para la cuarentena, y después un commit. | No crea **ninguna regla de acceso**, y nunca una regla de permiso. Lo que puede alcanzar un dispositivo en cuarentena lo deciden sus propias reglas de acceso. |
| Bloquear un flujo con una regla de denegación | **No es posible, y se muestra como no disponible.** | Las reglas de acceso de SonicOS pertenecen a un par de zonas, y la API REST no documenta una forma de poner una regla nueva la primera en la lista de ese par. DENIS no podría estar seguro de que una regla de denegación se comprobara antes que una de permiso, así que no escribe reglas en un SonicWall. |
| Finalizar sesiones | **No es posible.** | La documentación de SonicWall no muestra ninguna llamada REST que termine las conexiones abiertas de una dirección, y DENIS no adivina ninguna. |
| Desactivar puerto | No es posible en un cortafuegos. | |

En la vía nueva, el objeto de dirección recibe su nombre del número de la acción, de modo que la retirada es exacta: DENIS solo retira un objeto de dirección cuyo nombre lleve la etiqueta de su propia instalación (`denis-<tag>-`), por su nombre. La vía nueva nunca toca un objeto con la etiqueta de otra instalación ni los objetos antiguos `denis-block-<ip>`. DENIS no da descripción a los objetos de dirección de SonicOS (no se envía el campo `comment`, no verificado), así que el nombre es el marcador. El texto que usted escribió (el motivo) nunca se escribe en el SonicWall.

## La sesión de configuración y el commit forman parte de la acción

SonicOS mantiene **una** sesión de configuración cada vez, y un cambio hecho a través de la API solo está *pendiente* hasta que se confirma con un commit. Por eso la vía nueva hace lo siguiente y registra cada cosa como un paso que puede leer en el detalle de la acción:

1. **Primero lee, sin tomar todavía el control de nada.** DENIS lee el grupo (debe existir y ya debe tener un miembro: DENIS no añade a un grupo vacío, así que ponga en él un objeto de dirección de relleno) y los cambios pendientes del cortafuegos.
2. **Lo rechaza mientras haya cambios pendientes.** Un commit aplica **todos** los cambios pendientes, y que DENIS tome el control de la sesión cierra la sesión de un administrador que esté editando. Si el cortafuegos muestra cambios pendientes, o DENIS no puede leerlos, el plan lo dice y no se escribe nada. Pida antes al administrador que los confirme o los descarte. Si su versión de SonicOS no puede darle a DENIS esa lista, marque *No comprobar los cambios pendientes antes de cambiar la configuración* (desactivado de forma predeterminada; lea su advertencia).
3. **Toma el control de la sesión** (`POST auth` con `override`). **Esto cierra la sesión de un administrador que esté en ese momento en la configuración.** Esa advertencia se muestra en cada plan y no ha cambiado respecto a las rutas antiguas.
4. **Hace todas las ediciones y después un solo commit.** Se vuelve a escribir la lista completa de miembros del grupo (véase más abajo) y después hay un commit tras la última edición.
5. **Si se rechaza una edición o el commit, DENIS descarta los cambios pendientes** (`DELETE config/pending`) antes de terminar la sesión, para que nada a medio hacer quede pendiente para el commit del siguiente administrador. Si se perdió la respuesta del commit (puede que se haya aplicado), no se descarta nada: la acción queda *sin confirmar* y DENIS vuelve a leer el cortafuegos.
6. **Termina la sesión.**
7. **Confirmación.** La acción queda *aplicada* solo cuando el grupo releído muestra el objeto **y no queda nada pendiente**. Un cambio hecho pero sin commit no está en vigor, y DENIS dice *sin confirmar*.

Una escritura aceptada que responde con un cuerpo vacío se trata como *desconocido*, no como éxito.

Una liberación retira el objeto del grupo, elimina el objeto y hace un solo commit. Si se rechaza la eliminación (SonicOS la rechaza mientras algo más se refiera todavía al objeto), la liberación tiene éxito igualmente, porque salir del grupo es lo que termina el bloqueo; el objeto sobrante figura como huérfano. Un grupo en el que el objeto de DENIS sea el único miembro nunca se vacía: la liberación se retiene, la acción sigue activa y DENIS se lo dice (añada un miembro de relleno y vuelva a liberar).

## Configuración en el SonicWall

Compruebe esto con la documentación de SonicWall para su versión de firmware antes de fiarse de ello.

1. **El grupo de bloqueo y su propia regla.** Cree un **grupo de direcciones** dedicado a los bloqueos de DENIS (con un miembro de relleno, por ejemplo un objeto de dirección para `192.0.2.255`) y una **regla de acceso de denegación** que se refiera a él al principio de la política. DENIS nunca crea ni edita esta regla. Reserve el grupo para los bloqueos IPv4 de DENIS: DENIS reescribe la lista completa de miembros como objetos de dirección IPv4, así que rechaza un grupo que además contenga objetos IPv6, MAC o FQDN u otro grupo (el plan lo dice y no se escribe nada) en lugar de perder esos miembros.
2. **Cuarentena (opcional).** Un segundo grupo de direcciones (con un miembro de relleno) y **sus propias reglas de acceso** que lo usen: permita lo que necesita un dispositivo en cuarentena (DHCP, DNS, NTP, el servidor de remediación) y deniegue el resto. DENIS nunca crea, comprueba ni edita estas reglas. El tráfico dentro de la propia subred del dispositivo no pasa por el cortafuegos y no se ve afectado.
3. **Una cuenta de administrador para DENIS** en el grupo *SonicWall Administrators*, con la API de SonicOS y la autenticación HTTP Basic de RFC-2617 activadas (*Device | Settings | Administration*). Necesita leer y cambiar objetos y grupos de direcciones y hacer commit. Use una cuenta propia.
4. **Una zona.** SonicOS exige que cada objeto de dirección de host lleve una zona. Use el nombre de una zona existente; no tiene efecto sobre qué tráfico coincide con su regla de denegación.
5. **En DENIS** (*Red → Equipos → Añadir un conector → SonicWall*): **URL base**, **usuario**, **contraseña** (se guarda sellada como `nac.sonicwall.password`), el **nombre del grupo de direcciones de bloqueo**, la **zona**, el **nombre del grupo de direcciones de cuarentena** opcional y las direcciones que no se deben bloquear nunca.

## Qué registra DENIS

La fila del libro se escribe antes de que cambie nada (`unconfirmed`), la entrada de auditoría antes de tocar el conector, y cada petición que cambia algo es un paso (sesión tomada, objeto creado, grupo escrito, commit, descarte, sesión terminada). Una liberación o un final automático retiran por nombre y hacen commit; si SonicOS lo rechaza, o los cambios pendientes estorban, la acción sigue activa y DENIS lo vuelve a intentar, con esperas crecientes, y se lo dice. La liberación de una acción cuya respuesta de commit se perdió no la rechaza por cambios pendientes, ya que pueden ser los suyos propios; una vez que DENIS ha releído el cambio sin nada pendiente, eso termina, y los cambios pendientes de otro administrador retienen la liberación como siempre (4.10.1).

Cuando el commit de una liberación no recibe respuesta, la siguiente liberación vuelve a enviar el commit si la lista de pendientes nombra el objeto de DENIS o el grupo. Mientras haya algo pendiente, un bloqueo que ya no está en el grupo es «no determinable», no «desaparecido», y un bloqueo que sigue en el grupo nunca se lee como quitado. Cuando DENIS no lee los cambios pendientes o no puede, una retirada solo cuenta cuando se aceptó el commit que la siguió (4.10.1; documentado a partir del código, no probado en un SonicWall real).

Los objetos de dirección que llevan la etiqueta de su instalación de DENIS pero no pertenecen a ninguna acción activa (por ejemplo, después de restaurar la base de datos) se enumeran como huérfanos, con un botón para retirarlos. Retirar uno lo saca de los grupos de bloqueo y de cuarentena, lo elimina y hace commit. Los objetos con la etiqueta de otra instalación, los objetos sin etiqueta y los antiguos objetos `denis-block-<ip>` nunca se enumeran como de DENIS ni se retiran con esto.

## Las rutas antiguas

La antigua solicitud *Bloquear…* se retiró en la 4.7.0 y la antigua *Desbloquear* en la 4.9.0 (ambas responden `410 retired`): DENIS ya no libera un bloqueo que hicieron; libérelo en el dispositivo y después cierre el registro con *Resuelto a mano…* ([Aplicación](../enforcement.md)).

## Retirarlo todo a mano

En SonicOS, *Object | Match Objects | Addresses*: retire primero el miembro de su grupo, después elimine los objetos de dirección llamados `denis-...` y después haga commit.

## Verificado y no verificado

* **Verificado (contra un SonicWall local simulado sobre TLS, en el conjunto de pruebas):** la secuencia de peticiones y que es la misma que en las rutas antiguas, un solo commit después de todas las ediciones, el rechazo mientras hay cambios pendientes de otro administrador (y cuando la lista no se puede leer, y con la comprobación desactivada), el descarte tras una edición o un commit rechazados para que nada quede pendiente, ningún descarte tras la respuesta perdida de un commit, una respuesta vacía leída como desconocida, una relectura que exige que el cambio esté confirmado, la liberación tras una respuesta perdida, un objeto sobrante tras una eliminación rechazada, que el último miembro nunca se retira, que los miembros y objetos propios de un administrador no se tocan, la enumeración y retirada de huérfanos solo por etiqueta, que la cuarentena solo envía llamadas de pertenencia, que nunca se envía una regla de acceso y que los rechazos no envían nada.
* **No verificado: todo en un SonicWall real.** En particular, estos comportamientos son datos del fabricante no demostrados (marcados como **[verify]** en el código):
  * `POST auth` con `{"override": true}` inicia la única sesión de configuración y responde `success: true` en algún lugar del cuerpo (DENIS examina el cuerpo entero); `DELETE auth` la termina.
  * **`GET config/pending` responde los cambios pendientes con la misma forma que la configuración, y nada más que `status` cuando no hay nada pendiente.** DENIS trata cualquier otro contenido como cambios pendientes y rechaza (la dirección segura). Si su versión responde de otra forma, DENIS rechaza todas las acciones hasta que marque la opción anterior.
  * **`DELETE config/pending` descarta los cambios pendientes** de la sesión.
  * `PUT address-groups/ipv4/name/<group>` sustituye la lista de miembros (DENIS siempre envía la lista completa), y un grupo que también tiene miembros MAC o FQDN los conserva.
  * `POST address-objects/ipv4` necesita una zona; `DELETE address-objects/ipv4/name/<name>` tiene éxito en la misma sesión una vez que el grupo ya no se refiere al objeto; `GET address-objects/ipv4` enumera cada objeto con su `name` y `host.ip`.
  * SonicOS acepta un grupo de direcciones vacío (DENIS nunca crea uno: se niega a añadir a un grupo vacío y nunca retira el último miembro).
  * Un commit guarda la configuración, de modo que el cambio sobrevive a un reinicio.
  * **Reglas y sesiones:** si SonicOS tiene una forma de colocar una regla de acceso la primera en la lista de un par de zonas, y si una llamada REST termina las conexiones abiertas de una dirección. DENIS no encontró ninguna de las dos y muestra ambas como no disponibles.

## Límites

* Solo IPv4. SonicOS mantiene los objetos y grupos de direcciones IPv6 en puntos de conexión de la API separados que no están implementados.
* El bloqueo de dispositivo y la cuarentena no hacen nada hasta que **su propia** regla de acceso se refiera al grupo.
* Un bloqueo detiene las conexiones nuevas; las conexiones abiertas siguen abiertas.
* El commit aplica todos los cambios pendientes del cortafuegos, y por eso DENIS se niega a empezar mientras pueda ver alguno.

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Nombre del grupo de direcciones de cuarentena (opcional)**: el grupo de direcciones que usted creó para la cuarentena. DENIS mete un dispositivo en él y lo vuelve a sacar, y nada más: lo que puede alcanzar el grupo lo deciden sus propias reglas de acceso en el SonicWall. DENIS nunca crea una regla de permiso. Déjelo vacío para desactivar la cuarentena en este SonicWall.
- **No comprobar los cambios pendientes antes de cambiar la configuración**: desactivado de forma predeterminada. DENIS toma el control de la sesión de configuración del cortafuegos y hace commit, lo que aplica todos los cambios pendientes y cierra la sesión de un administrador que esté editando, así que se niega a empezar mientras pueda ver cambios pendientes, o cuando no puede leerlos. Márquelo solo si su versión de SonicOS no puede darle a DENIS esa lista y usted acepta que un commit puede aplicar cambios pendientes de otras personas.

## 4.5.0: cambios pendientes, el grupo y la retención del dispositivo

* **Los cambios pendientes de otra persona** ya no hacen que un bloqueo activo se lea como retirado: la comprobación horaria dice que no puede
  determinarlo y mantiene la acción. Solo el propio commit perdido de DENIS hace que un bloqueo pendiente «no esté en vigor».
* **La comprobación de pendientes de una liberación** se omite solo después del propio commit perdido de DENIS, no después de cualquier paso sin
  respuesta.
* **El grupo se vuelve a leer dentro de la sesión de configuración** justo antes de escribir la lista completa, de modo que el
  commit de un administrador posterior a la primera lectura de DENIS no se sobrescribe; la regla del último miembro se comprueba también sobre esa lectura.
* Todo camino de escritura toma la misma retención del dispositivo que FortiGate y PAN-OS (por dirección del cortafuegos, no por instancia
  del conector).

## 4.6.2: un grupo renombrado y un objeto de dirección cambiado

Documentado a partir del código. Un grupo de bloqueo que no se encuentra con su nombre mientras el objeto de dirección de DENIS sigue ahí es «no
determinable»: la liberación no retira nada y sigue abierta. La comprobación periódica distingue un miembro cambiado de uno retirado: el nombre de DENIS
en el grupo con otra dirección es una desviación, y solo se da por desaparecido cuando el nombre no está en el grupo. Desde la 4.10.1 ocurre lo mismo con un objeto de
dirección renombrado: cuando el grupo contiene otro objeto con la misma dirección, la liberación no retira nada, nombra ese objeto y sigue
abierta, hasta que usted lo saque del grupo o le devuelva el nombre de DENIS. Dos clases de miembro no se toman por él y se quedan en el grupo
sin tocarse: el que ya tenía la dirección antes del bloqueo (se anota al hacer el bloqueo) y cualquiera que siga ahí cuando DENIS ha sacado él mismo
su propio objeto. Mientras un objeto así esté en el grupo, la dirección sigue bloqueada por él.

## 4.10.1: los commits de una liberación

Después de un commit cuya respuesta se perdió, una liberación solo hace un commit cuando cada cambio que espera en el SonicWall nombra el
objeto propio de DENIS o el grupo. Un cambio de otra persona retiene la liberación, y ni se confirma ni se descarta. Una respuesta sobre
los cambios pendientes que DENIS no puede leer es «no determinable», nunca «no hay nada en espera». Con la comprobación de cambios
pendientes desactivada en los ajustes, DENIS no pregunta.

<!-- source-sha256: e02238abe939a97e506ed90c4548f3610d1dd274063d3af7e02de10e9c98e803 -->
