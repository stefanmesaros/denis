# Aplicación: Cisco Secure Firewall Device Manager (FDM)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/ftd_fdm.md).*

Controla un cortafuegos Cisco Secure Firewall Threat Defense (FTD) que se gestiona en local con su Device Manager.

Estado: **el bloqueo de dispositivo mediante el grupo de red está verificado en el entorno de pruebas DevNet de Cisco, en un FTD 7.0.1-84 virtual, el 29 de octubre de 2026. Todo lo demás de este conector es Experimental.** «Verificado» aquí significa exactamente lo que se ejecutó (más abajo); fue un dispositivo virtual, no un FTD físico, y DENIS no lo llama equipo real. Verificado: el bloqueo de dispositivo mediante el grupo de red (`network_group`), incluidos el despliegue, la liberación y *Probar conexión*. Todavía Experimental, comprobado solo contra un FDM simulado en las propias pruebas de DENIS: el grupo de cuarentena (`quarantine_group`) y el bloqueo de flujo con una regla de denegación (`deny_rule`). Finalizar sesiones no es posible mediante la API REST de FDM. Lo que se verificó y lo que no se enumera más abajo, en *Verificado y no verificado*.

Esta página es para un FTD que usted gestiona **en local con FDM** (el gestor integrado en el dispositivo). Un FTD gestionado por un Firewall Management Center (FMC) es otro conector.

Uso de laboratorio: el bloqueo de dispositivo mediante el grupo de red no necesita ningún interruptor de laboratorio. El grupo de cuarentena y el bloqueo de flujo (regla de denegación) solo se permiten mientras un administrador tenga activados tanto *Permitir conectores experimentales (uso de laboratorio)* como *Permitir acciones experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*, y llevan la marca Experimental. Este conector es nuevo en la 4.1 y no tiene ningún botón de bloqueo antiguo. Todo pasa por el diálogo Responder: un plan que usted lee, una confirmación, un plazo (una hora de forma predeterminada) y una liberación que DENIS también hace por su cuenta cuando se acaba el tiempo.

Además de los rechazos propios del conector, toda acción a través de él se rechaza para una dirección de bucle local, sin especificar, de difusión o multicast, para el propio DENIS y para la puerta de enlace, para los servidores DNS y de directorio, para cualquier cosa de las *protected networks* del conector y de *No bloquear nunca estas direcciones IP*, para la dirección que usted está usando para llegar a la consola, para la dirección de la URL base del conector y para todas las direcciones del propio FTD (sus interfaces y la dirección de reserva de un par de alta disponibilidad, que DENIS lee de FDM cada vez).

## Qué puede hacer DENIS en un FTD

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Bloquear dispositivo** (grupo de red) | Un objeto de red `denis-<tag>-<id>` (`HOST`, con su descripción encabezada por el marcador `DENIS managed; owner <tag>; action <id>; ...`), añadido al grupo de red que usted creó para los bloqueos, y después un despliegue. | No crea la regla de acceso que hace que el grupo bloquee algo: eso lo hace **su propia regla de acceso** que se refiere al grupo. No termina las conexiones abiertas. |
| **Cuarentena** (grupo de red) | El mismo objeto de red, añadido a un segundo grupo de red que usted creó para la cuarentena, y después un despliegue. | No crea **ninguna regla de acceso** y nunca una regla de permiso. Lo que puede alcanzar un dispositivo en cuarentena lo deciden sus propias reglas de acceso. |
| **Bloquear flujo** (regla de denegación) | Dos objetos de red (`denis-<tag>-<id>-src` y `-dst`), un objeto de puerto `denis-<tag>-<id>-svc` para un protocolo y puerto, y una regla de acceso `denis-<tag>-<id>` con acción DENY, colocada al principio de la política de acceso, y después un despliegue. Con ambos sentidos: una segunda regla `denis-<tag>-<id>-r`. | Nunca escribe una regla allow o trust, una red o `any`, ni una regla para las direcciones propias del FTD. ICMP se rechaza (FDM lo compara mediante objetos de protocolo que DENIS no construye). Solo con *Permitir que DENIS cree reglas de denegación en este cortafuegos* marcado. |
| Finalizar sesiones | **No es posible mediante la API REST de FDM.** | DENIS no ejecuta la línea de órdenes para hacerlo. |
| Desactivar puerto | No es posible en un cortafuegos. | |

Cada objeto que DENIS crea lleva el marcador en su descripción, de modo que la retirada es exacta: DENIS solo retira lo que lleva su propio marcador, por nombre, y nunca toca un objeto con la etiqueta de otra instalación. Una regla de acceso no tiene descripción en FDM, así que una regla de flujo se reconoce por su nombre `denis-<tag>-...` junto con el hecho de que se refiere solo a objetos propios de DENIS. Una regla que alguien renombró sigue siendo de DENIS cuando se refiere exactamente a los dos objetos de dirección propios de la acción (4.10.1); una liberación la retira con su nuevo nombre. El texto que usted escribió (el motivo) nunca se escribe en el FTD: el marcador contiene solo la etiqueta propia de DENIS, el número de la acción, su nombre de inicio de sesión y la hora de fin prevista.

## El despliegue forma parte de la acción

FDM conserva cada cambio como un **cambio pendiente** hasta que se ha ejecutado un despliegue, y un despliegue publica **todos** los cambios pendientes de todos los administradores. Tarda de un minuto aproximadamente a varios minutos. Por eso:

* **Un cambio no está en vigor hasta que el despliegue ha terminado.** DENIS inicia el trabajo de despliegue, lo espera (hasta unos diez minutos) y registra el número del trabajo y la hora como un paso. Hasta que ha leído el resultado, la acción está **sin confirmar**. Solo una relectura que muestre el cambio desplegado la hace *aplicada*.
* **DENIS se niega a hacer un cambio mientras otro administrador tiene cambios pendientes.** Lee la lista de cambios pendientes antes de escribir nada; si muestra un cambio que hizo otra persona, o uno que no es demostrablemente de DENIS, el plan lo dice y no se escribe nada, porque un despliegue de DENIS lo publicaría. Vuelve a leer la lista justo antes del despliegue. FTD 7.0.1 no muestra autor en un cambio pendiente, así que ahí DENIS acepta exactamente las entidades que escribió su propia acción (su objeto `denis-<tag>-<id>`, por identificador, y el grupo de bloqueo o de cuarentena mientras la versión del grupo siga siendo la que le dio el último cambio del propio DENIS) y rechaza todo lo demás. Después de que DENIS retirara un cambio que nunca se desplegó, FDM conserva una actualización pendiente del grupo cuyo contenido es igual al desplegado: DENIS la reconoce como suya por esa versión, y su siguiente despliegue la publica. Cuando su versión de FDM nombra al autor de un cambio pendiente, DENIS usa el autor. Pida antes a esa persona que lo despliegue o lo descarte. Una liberación que tiene que desplegar se retiene del mismo modo: la acción sigue activa, DENIS se lo dice y vuelve a intentarlo más tarde. Si su versión de FDM no puede darle a DENIS la lista, DENIS rechaza también, salvo que marque *Implementar sin comprobar los cambios pendientes de otros administradores* (desactivado de forma predeterminada; lea su advertencia).
* **Un despliegue fallido no publica nada.** DENIS retira sus propios objetos y reglas pendientes, no vuelve a desplegar y la acción falla.
* **Un despliegue que sigue en marcha cuando DENIS deja de esperar, o cuya respuesta se pierde,** deja la acción *sin confirmar*. Una liberación (o el siguiente intento automático) despliega entonces la retirada.
* **Tokens.** DENIS inicia sesión con la contraseña del usuario (`POST /fdm/token`) y conserva el token de portador en memoria para todas las llamadas a este FTD (el plan, el cambio, las relecturas y la liberación), renovándolo con el token de renovación antes de que caduque y siempre que FDM responde 401, de modo que un despliegue largo no falle por un token caducado. FDM revoca el token anterior de un usuario cuando el mismo usuario vuelve a iniciar sesión: cuando FDM dice que el token se revocó, DENIS inicia sesión una vez más y repite la petición una vez. Una persona (o un segundo conector) que inicie sesión con el usuario de DENIS termina la sesión de DENIS y al revés, así que dé a DENIS un usuario propio. *Probar conexión* de un conector guardado usa la sesión de ese conector (4.6.0) e inicia sesión con la contraseña solo cuando esa sesión no tiene un token válido, de modo que una prueba no termina la sesión de una acción en curso.
* Un despliegue puede interrumpir brevemente la inspección de tráfico en el FTD, según qué más haya cambiado (el plan lo dice).
* Un cambio que **nunca se desplegó** (el despliegue falló o no se llegó a iniciar) se retira de los cambios pendientes sin un despliegue. Un cambio que se desplegó, o puede que se haya desplegado, se retira y se despliega.

## Configuración en el FTD

Compruebe esto con la documentación de Cisco para su versión de software antes de fiarse de ello.

1. **Un usuario para DENIS.** En FDM, *System Settings → Management Access → AAA* (o *Device → System Settings → Local users*), cree un usuario local con un rol que pueda cambiar objetos y políticas y desplegar (un **Administrator**; que un rol de lectura y escritura pueda desplegar es **[verify]**). **Dé a DENIS un usuario propio**, que no use nadie más: un nuevo inicio de sesión con el mismo usuario revoca en FDM el token de la sesión anterior, así que una persona y DENIS en una misma cuenta se desconectan una y otra vez, y en las versiones que nombran al autor de un cambio pendiente, una persona con la cuenta de DENIS parecería DENIS. Tres contraseñas erróneas seguidas hacen que FDM rechace inicios de sesión durante varios minutos, así que compruebe la contraseña antes de guardarla.
2. **La API REST.** La API REST de FDM la sirve la interfaz web de FDM en su puerto HTTPS (443 de forma predeterminada). Permita la dirección de DENIS en *System Settings → Management Access → Management Interface* / listas de acceso de interfaz de datos para HTTPS.
3. **El grupo de bloqueo y su propia regla.** Cree un grupo de red (por ejemplo `DENIS-BLOCK`) con al menos un miembro (FDM no conserva un grupo vacío; DENIS se niega a añadir a uno vacío, así que ponga en él un objeto de relleno, por ejemplo `192.0.2.255`), y **su propia** regla de acceso que deniegue el grupo, arriba en la política de acceso.
4. **Cuarentena (opcional).** Un segundo grupo de red (con un miembro de relleno) y **sus propias reglas de acceso** que lo usen: permita lo que necesita un dispositivo en cuarentena (DHCP, DNS, NTP, el servidor de remediación) y deniegue el resto. DENIS nunca crea, comprueba ni edita estas reglas.
5. **Bloqueos de flujo (opcional).** Marque *Permitir que DENIS cree reglas de denegación en este cortafuegos* solo si acepta que DENIS escriba reglas de acceso en este FTD. Está desactivado de forma predeterminada, y DENIS no creará una regla de flujo mientras esté desactivado. Activarlo necesita de nuevo su contraseña, como activar la aplicación. Una regla fastpath de prefiltro o una regla trust por encima todavía puede dejar pasar tráfico antes de que se mire la política de acceso, y DENIS no puede ver la política de prefiltro.
6. **En DENIS** (*Red → Equipos → Añadir un conector → Cisco FTD (FDM)*): **URL base** (`https://<FTD address>`, añada `:port` si lo cambió), **Usuario** y **Contraseña** (se guarda sellada como `nac.ftd_fdm.password`), el **nombre del grupo de red de bloqueo**, el grupo de cuarentena y el nombre de la política de acceso opcionales (vacío = la única política de acceso del dispositivo) y los ajustes TLS siguientes.

## TLS

* **Certificado fijado (recomendado).** Deje marcado *Verificar el certificado TLS* y pegue el certificado del FTD (PEM) en *Certificado del dispositivo fijado (PEM, para un certificado autofirmado)*. Se confía en un certificado autofirmado solo si es el fijado.
* **Verificación desactivada.** Desmarque *Verificar el certificado TLS* para un laboratorio. La conexión está cifrada pero no autenticada.

Cambiar la URL base, los ajustes TLS o el certificado fijado mientras se conserva la contraseña guardada necesita su contraseña de DENIS (la misma regla que para todos los conectores).

## Qué registra DENIS

La fila del libro se escribe antes de que cambie nada (`unconfirmed`), la entrada de auditoría antes de tocar el conector, y cada petición que cambia algo es un paso (objeto creado, añadido al grupo, regla creada, despliegue con su número de trabajo y hora). Una liberación o un final automático retiran por nombre y marcador y despliegan; si FDM rechaza, o un cambio pendiente de otra persona estorba, la acción sigue activa y DENIS lo vuelve a intentar, con esperas crecientes, y se lo dice.

Los objetos, objetos de puerto y reglas que llevan el marcador de su instalación de DENIS (o el nombre y los objetos) pero no pertenecen a ninguna acción activa (por ejemplo, después de restaurar la base de datos) se enumeran como huérfanos, con un botón para retirarlos. Retirar uno despliega, así que lo retiene la misma comprobación de cambios pendientes de otros administradores. Los objetos con la etiqueta de otra instalación, y todo lo que no lleve el marcador, nunca se enumeran como de DENIS ni se retiran.

## Retirarlo todo a mano

En FDM, *Objects → Networks* (filtre por `denis-`), retire primero el miembro de su grupo y después elimine los objetos; elimine las reglas llamadas `denis-...` en *Policies → Access Control*; elimine los objetos de puerto llamados `denis-...` en *Objects → Ports*; y después despliegue.

## Verificado y no verificado

* **Verificado en el entorno de pruebas DevNet de Cisco en un FTD 7.0.1-84 virtual, el 29 de octubre de 2026: bloqueo de dispositivo mediante el grupo de red, ciclo completo.** Con las correcciones de la 4.3.1: *Probar conexión* (inicio de sesión, política de acceso, el grupo con su miembro, sin cambios pendientes de otros administradores); el plan de un bloqueo (sin rechazo); la aplicación, que terminó `enforced` («confirmed by reading the device back», 66 s: objeto creado, añadido al grupo, despliegue `DEPLOYED`; FDM mostró entonces el objeto en el grupo y ningún cambio pendiente); la liberación, que terminó `restored` (63 s: el grupo de vuelta a su relleno, el objeto eliminado, sin cambios pendientes); y la limpieza. Esto es lo único verificado, en un dispositivo virtual, no en hardware, y solo en esa versión.
* **Verificado contra un FTD activo (virtual), el 29 de octubre de 2026, primera ronda con el DENIS 4.3.0 publicado.** El mismo FTD virtual, una prueba de la API REST:
  * `POST /fdm/token` con `grant_type` `password` responde `access_token`, `refresh_token`, `expires_in` (1800) y `refresh_expires_in` (2400); el token de portador se acepta en las demás llamadas.
  * Las listas responden `{"items": [...], "paging": {...}}` y respetan `limit`.
  * `POST /object/networks` con `subType` `HOST`, y un grupo de red con `objects` dados como `{id, type, version, name}`.
  * `POST /operational/deploy` inicia un trabajo y `GET /operational/deploy/{id}` responde `QUEUED`, después `DEPLOYING`, después `DEPLOYED`, unos 80 segundos para un cambio pequeño.
  * *Probar conexión* de la consola (inicio de sesión, política de acceso, grupo de bloqueo, cambios pendientes) y un plan de un bloqueo.
  * `GET /operational/pendingchanges` existe, y sus entradas **no llevan autor** en 7.0.1 (`entityId`, `entityName`, `entityType`, `type`, `links`, `referencesAdded`, `valuesAdded`). Por eso DENIS 4.3.0 se negó a desplegar su propio cambio y lo deshizo; ahora DENIS reconoce sus propias entidades como se ha descrito arriba. Tras ese deshacer, FDM todavía conservaba una actualización pendiente del grupo de bloqueo.
  * Un nuevo inicio de sesión del mismo usuario revoca el token anterior («Password-granted access-token has been either revoked or obsolete»); tres contraseñas erróneas bloquean los inicios de sesión durante varios minutos.
* **Verificado contra un FDM local simulado sobre TLS, en el conjunto de pruebas** (el simulado responde los cambios pendientes sin autor y revoca tokens como el real): la secuencia de peticiones, el marcador, que nunca se escribe una regla allow y una regla de flujo va la primera, la comprobación de posición y la retirada de una regla que no quedó arriba, el despliegue (muchas consultas, un trabajo fallido, un trabajo que nunca termina, «nada que desplegar»), el rechazo mientras otro administrador tiene cambios pendientes (con y sin campo de autor, antes de la escritura y entre la escritura y el despliegue, y cuando la lista no se puede leer), la actualización sobrante del grupo tras una retirada, la retirada de un cambio sin desplegar sin un despliegue, una liberación retenida por el cambio pendiente de otro administrador y terminada cuando desaparece, un solo inicio de sesión compartido por FTD, un token revocado sustituido por un nuevo inicio de sesión, la renovación del token antes de caducar y tras un 401, la paginación más allá de 100 objetos con un dispositivo que ignora el filtro, respuestas perdidas, la enumeración y retirada de huérfanos, y que los rechazos no envían nada.
* **Todavía no verificado en un FTD real (ni virtual ni físico).** Cuarentena mediante el grupo de red, reglas de flujo (reglas de acceso), retirada de huérfanos, otras versiones de FDM, alta disponibilidad y estos datos del fabricante (marcados como **[verify]** en el código):
  * El inicio de sesión con `refresh_token` en un dispositivo real, y `offset` y `filter=name:<name>` en las listas (DENIS además compara los nombres él mismo y sigue `paging.next`).
  * `PUT /object/networkgroups/{id}` con el objeto entero y la `version` del grupo responde el grupo con su nueva `version`, `DELETE`, y `POST /object/tcpports` y `/object/udpports` con `port` como número o `from-to`.
  * `POST /policy/accesspolicies/{id}/accessrules?at=0` pone la regla la primera, y la lista de reglas vuelve en orden de evaluación.
  * Un despliegue que falla responde `FAILED`; un despliegue sin nada pendiente responde un error que lo dice.
  * Los cambios pendientes en versiones de FDM distintas de la 7.0.1 (si nombran al autor; los nombres de campo que lee DENIS son `userName`, `username`, `user`, `modifiedBy`, `lastModifiedBy` y `createdBy`).
  * `GET /devices/default/interfaces` muestra la dirección de cada interfaz y la dirección de reserva de un par de alta disponibilidad (DENIS lee todas las direcciones IPv4 de la respuesta salvo las máscaras de red; una dirección que una interfaz aprende por DHCP no está en la configuración y no se ve), y `GET /devices/default/subinterfaces` puede no existir.
  * Las reglas de acceso coinciden con las direcciones reales (sin traducir).
  * Un FTD en un par de alta disponibilidad puede necesitar un despliegue en ambas unidades; DENIS solo habla con la unidad a la que apunta.
  * Si FDM tiene una llamada REST que termine las conexiones abiertas: DENIS no encontró ninguna, así que la capacidad no está admitida, y nunca se simula.

## Límites

* Solo IPv4.
* Un cambio está en vigor solo después del despliegue, minutos más tarde, y una liberación también. El cuadro Responder, el plan y la liberación lo dicen (4.11.0). El plazo de una acción empieza cuando el despliegue ha terminado, así que un plazo corto sigue siendo real, pero elija al menos varios minutos.
* El bloqueo de dispositivo y la cuarentena no hacen nada hasta que **su propia** regla de acceso se refiera al grupo.
* Una regla de flujo detiene las conexiones nuevas; las conexiones abiertas siguen abiertas. No detiene el tráfico dentro de una subred.

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Nombre del grupo de red de bloqueo**: el grupo de red que usted creó para los bloqueos. DENIS le añade un objeto de red para el dispositivo y lo vuelve a sacar, y nada más: que el grupo bloquee algo lo decide su propia regla de acceso que se refiere a él. Un cambio está en vigor solo después del despliegue, que tarda minutos.
- **Nombre del grupo de red de cuarentena (opcional)**: el grupo de red que usted creó para la cuarentena. DENIS mete un dispositivo en él y lo vuelve a sacar, y nada más: lo que puede alcanzar el grupo lo deciden sus propias reglas de acceso en el FTD. DENIS nunca crea una regla de permiso. Déjelo vacío para desactivar la cuarentena en este FTD.
- **Nombre de la política de acceso (opcional)**: la política de acceso al principio de la cual DENIS pone reglas de denegación cuando usted bloquea un flujo. Déjelo vacío para usar la única política de acceso del dispositivo.
- **Permitir que DENIS cree reglas de denegación en este cortafuegos**: desactivado de forma predeterminada. Cuando está activado, DENIS puede crear una regla de denegación por cada bloqueo de flujo al principio de la política de acceso, llamada denis-... , y eliminarla de nuevo cuando la acción termina. Nunca crea una regla de permiso y nunca usa ninguna dirección que no sean los dos hosts del flujo. Una regla de denegación equivocada puede cortar tráfico: actívelo solo si lo acepta.
- **Implementar sin comprobar los cambios pendientes de otros administradores**: desactivado de forma predeterminada. Un despliegue publica todos los cambios pendientes del FTD, incluidos los cambios que otro administrador no ha terminado, así que DENIS se niega a desplegar mientras pueda ver cambios que no son suyos, o cuando no puede leer la lista. Márquelo solo si su versión de FDM no puede darle a DENIS esa lista y usted acepta que un despliegue puede publicar cambios pendientes de otras personas.

## 4.5.0: comprobaciones y liberaciones

* **Configurado pero todavía no desplegado.** La comprobación horaria y *Comprobar* ya no cierran una acción como «ya no está en el dispositivo»
  cuando el objeto o la regla de DENIS está en FDM como se planeó pero sin desplegar: la acción sigue activa y sin confirmar
  («DENIS's change is on FDM as planned but not deployed to the FTD yet»), y se confirma una vez que se ha ejecutado el
  despliegue. Una actualización de grupo que DENIS dejó pendiente tras retirarse otra acción no se toma como la de este bloqueo.
  Una retirada que espera su despliegue, la haya hecho quien la haya hecho, tampoco es «desaparecido» (4.10.1).
* **Una regla que alguien movió.** Una regla de flujo que sigue ahí pero ya no es la primera, o ya no es como la puso DENIS, mantiene
  la acción activa con un aviso; la liberación la retira. Solo una regla que ha desaparecido cierra la acción.
* **Una parada durante la espera del despliegue.** DENIS registra «deploy started» con el identificador del trabajo antes de esperar. Tras una
  actualización o un reinicio en esa ventana, la liberación despliega su retirada (antes de la 4.5.0 podía omitir el despliegue).
  Un trabajo que terminó FAILED se sigue retirando sin un despliegue, como antes.
* Solo las reglas de **denegación** propias de DENIS cuentan como «reglas de DENIS por encima de su regla» (una regla llamada como las de DENIS que permite
  no cuenta).

## 4.6.2: grupos renombrados, objetos editados y prueba de despliegue

Documentado a partir del código; no probado en un FTD.

* Un grupo de bloqueo que no se encuentra con su nombre mientras el objeto de DENIS sigue ahí es «no determinable» para la comprobación y la liberación
  (no se retira nada). El objeto de DENIS en el grupo con otra dirección o una descripción editada es una desviación, no algo desaparecido;
  la liberación lo saca del grupo, deja el objeto y se confirma sin esperar a que el objeto desaparezca.
* Una liberación se confirma por su propio despliegue (o por una lista de pendientes que no contenga nada de DENIS), nunca por el despliegue
  del bloqueo.
* Cuando los pasos propios de DENIS no registran ningún despliegue del bloqueo pero la lista de pendientes contiene la retirada del objeto de DENIS (el
  despliegue de otra persona lo publicó), la liberación o el deshacer de un bloqueo fallido despliega la retirada, tras la comprobación de los
  cambios de otras personas. Una liberación así se confirma solo cuando no hay nada de la acción pendiente; una lista que no se puede leer es
  «no determinable».

* Una regla de denegación de un bloqueo de flujo renombrada en el dispositivo (todavía nombra los objetos propios de la acción) es una desviación, nunca algo «desaparecido»;
  la liberación la retira. Un objeto del flujo cuya descripción se editó lo deja la liberación y ya no frena
  su relectura.
* **Un objeto que algo suyo todavía usa se deja (4.10.1).** Cuando una regla de acceso suya (por ejemplo, una copia de la regla de
  denegación de DENIS) usa un objeto de la acción, o FDM se niega a eliminarlo, la liberación retira la regla o el miembro de grupo
  propios de DENIS, despliega eso y termina. El objeto se queda y se enumera como huérfano. Su copia de una regla de denegación sigue
  bloqueando el flujo hasta que usted la retire. Probado solo contra el FDM simulado del conjunto de pruebas; que un FDM real se
  niegue a eliminar un objeto en uso es la mejor estimación.
* **Un objeto de red renombrado se encuentra por la marca de DENIS.** Cuando el objeto que creó DENIS se renombró en
  el dispositivo, la comprobación muestra una desviación y la liberación lo saca del grupo con el nombre que tiene
  ahora.
* **Una eliminación que no está desplegada no está «desaparecida».** Mientras la eliminación de un bloqueo espera su
  despliegue, o DENIS no puede leer los cambios pendientes, la comprobación responde «no determinable»: el cortafuegos
  puede seguir aplicando el bloqueo.

<!-- source-sha256: 4e641c46de1c435c2a52f8ed8c6eb420235c8b9f6b0f1033dd381d345a64e041 -->
