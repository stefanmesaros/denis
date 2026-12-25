# Aplicación: API de gestión de Check Point

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/checkpoint.md).*

Estado: **Experimental.** Todo lo que sigue se construyó a partir de la referencia publicada de la API de gestión de Check Point y se comprobó contra un Management Server simulado en las propias pruebas de DENIS. Nunca se ha ejecutado contra un Security Management Server real. Los comportamientos del fabricante que aún no están demostrados se enumeran más abajo, en *Verificado y no verificado*.

Uso de laboratorio: el bloqueo antiguo (*Bloquear dispositivo*, el grupo de direcciones) solo se permite mientras un administrador tenga activado *Permitir conectores experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*. La cuarentena y los bloqueos de flujo son nuevos en la 4.1 y necesitan ese interruptor y además *Allow experimental enforcement actions*. Un bloqueo de flujo necesita además que esté marcado *Permitir que DENIS cree reglas de denegación en este cortafuegos* en este conector. Probar, leer y liberar siempre funcionan.

Además de los rechazos propios del conector, toda acción a través de él se rechaza para una dirección de bucle local, sin especificar, de difusión o multicast, para el propio DENIS y para la puerta de enlace, para los servidores DNS y de directorio, para cualquier cosa de *No bloquear nunca estas direcciones IP* y para la dirección que usted está usando para llegar a la consola. La liberación nunca se rechaza por estos motivos.

## Qué puede hacer DENIS en un Check Point

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Bloquear dispositivo** (grupo) | Un objeto de host (`denis-<tag>-<id>` en la vía nueva, `denis-block-<ip>` en las rutas antiguas), añadido al grupo que usted creó para los bloqueos, y después una publicación y una instalación del paquete de políticas. | No crea la regla que hace que el grupo bloquee algo: eso lo hace **su propia regla de denegación** que se refiere al grupo. No termina las conexiones abiertas. |
| **Cuarentena** (grupo) | El mismo objeto de host, añadido a un segundo grupo que usted creó para la cuarentena, y después publicación e instalación. | No crea **ninguna regla**, y nunca una regla de permiso. Lo que puede alcanzar un dispositivo en cuarentena lo deciden sus propias reglas. |
| **Bloquear flujo** (regla de denegación) | Dos objetos de host (`denis-<tag>-<id>-src` y `-dst`), un objeto de servicio TCP o UDP `denis-<tag>-<id>-svc` para un protocolo y puerto, y una regla de acceso `denis-<tag>-<id>` con acción **Drop**, colocada al principio de la capa de acceso, y después publicación e instalación. Con ambos sentidos: una segunda regla `denis-<tag>-<id>-r`. | Nunca escribe una regla Accept ni otra regla de permiso, nunca una red, un origen o destino `Any`, ni una regla para las direcciones propias de la puerta de enlace. ICMP se rechaza (DENIS no construye objetos de servicio ICMP). Solo con *Permitir que DENIS cree reglas de denegación en este cortafuegos* marcado. |
| Finalizar sesiones | **No es posible mediante la API de gestión.** | La API de gestión no documenta ninguna llamada que termine una conexión abierta. Las órdenes SAM propias de la puerta de enlace son otra superficie de producto que DENIS no usa. |
| Desactivar puerto | No es posible en un cortafuegos. | |

Cada objeto que DENIS crea lleva el marcador en su comentario (`DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>`), de modo que la retirada es exacta: DENIS solo retira lo que lleva su propio marcador, por nombre, y nunca toca un objeto con la etiqueta de otra instalación. El texto que usted escribió (el motivo) nunca se escribe en el Check Point.

## La publicación y la instalación forman parte de la acción

Las ediciones de una sesión de gestión son privadas de esa sesión hasta que se **publica**, y una puerta de enlace solo aplica lo que ha enviado una **instalación** de políticas. Por eso DENIS hace lo siguiente, y registra cada cosa como un paso que puede leer en el detalle de la acción:

1. **Inicia sesión** (una sesión por acción).
2. **Lee primero.** El grupo (debe existir y ya debe tener un miembro, así que ponga en él un relleno) y, para una regla, la capa de acceso. **DENIS rechaza cuando otro administrador tiene cambios sin publicar**: lee las sesiones abiertas, y si una de otra persona tiene cambios, el plan dice quién y no se escribe nada. Si su versión no puede darle a DENIS esa lista, DENIS rechaza también, salvo que marque *No comprobar los cambios sin publicar de otros administradores* (desactivado de forma predeterminada; lea su advertencia).
3. **Hace las ediciones** en la sesión.
4. **Para una regla: relee la base de reglas dentro de la sesión y comprueba que la regla está arriba, antes de publicar nada.** Si no lo está, la sesión se descarta y nunca se publica nada.
5. **Publica** y espera su tarea.
6. **Instala el paquete de políticas en las puertas de enlace** que usted nombró y espera su tarea. El número de tarea se conserva en el paso, de modo que una comprobación posterior puede volver a preguntar a Check Point.
7. **Cierra la sesión.**

* **Si algo falla antes de la publicación, DENIS descarta la sesión** (`discard`), de modo que nada a medio hacer se publica y ningún otro administrador lo ve.
* **Si se pierde la respuesta de la publicación,** no se descarta nada (puede que se haya publicado): la acción queda *sin confirmar* y DENIS vuelve a preguntar.
* **Un cambio publicado pero no instalado no se aplica.** DENIS dice *sin confirmar* hasta que una relectura muestra el cambio y la tarea de instalación ha tenido éxito. Un *Comprobar ahora* posterior pregunta a Check Point si la tarea de instalación terminó.
* **Una instalación envía todo lo que ya está publicado en el paquete**, incluidos los cambios publicados por otros administradores que todavía no se hayan instalado. DENIS lo muestra en cada plan (y se mantiene la advertencia existente de que la instalación también publica cualquier otro cambio de política pendiente del paquete).
* Una publicación y una instalación pueden tardar minutos cada una. El plazo de una acción empieza cuando la instalación ha terminado.

Una liberación retira el miembro (y el objeto de host), publica e instala. Una liberación cuyo intento anterior publicó pero no instaló solo instala. Si Check Point rechaza, o los cambios sin publicar de otro administrador estorban, la acción sigue activa y DENIS lo vuelve a intentar, con esperas crecientes, y se lo dice.

## Configuración en el Check Point

Compruebe esto con la documentación de Check Point para su versión antes de fiarse de ello.

1. **El grupo de bloqueo y su propia regla.** Cree un **grupo** dedicado a los bloqueos de DENIS (con un miembro de relleno, por ejemplo un objeto de host para `192.0.2.255`) y una **regla Drop** que se refiera a él al principio de la base de reglas. DENIS nunca crea ni edita esta regla.
2. **Cuarentena (opcional).** Un segundo grupo (con un miembro de relleno) y **sus propias reglas** que lo usen: permita lo que necesita un dispositivo en cuarentena (DHCP, DNS, NTP, el servidor de remediación) y descarte el resto. DENIS nunca crea, comprueba ni edita estas reglas. El tráfico dentro de la propia subred del dispositivo no pasa por la puerta de enlace y no se ve afectado.
3. **Bloqueos de flujo (opcional).** Marque *Permitir que DENIS cree reglas de denegación en este cortafuegos* solo si acepta que DENIS escriba aquí reglas de acceso. Está desactivado de forma predeterminada; activarlo necesita de nuevo su contraseña, como activar la aplicación. Indique la **capa de acceso** (predeterminada `Network`) donde DENIS pone sus reglas arriba. Una regla de una capa superior, o una regla heredada de una política superior, todavía puede dejar pasar tráfico antes de que se mire la regla de DENIS, y DENIS no puede verla.
4. **Un administrador para DENIS** (o una **clave de API**, R81.20 y posteriores), con un perfil de permisos que pueda leer y editar los objetos y la capa de acceso, publicar, instalar la política en las puertas de enlace y **leer las sesiones de otros administradores** (para la comprobación anterior; si un perfil puede leer sesiones es **[verify]**). Use una cuenta propia y active la API de gestión (*Manage & Settings → Blades → Management API*).
5. **El paquete de políticas y las puertas de enlace.** Indique el paquete de políticas y los objetos de puerta de enlace o clúster a los que apunta la instalación (al menos uno).
6. **En DENIS** (*Red → Equipos → Añadir un conector → Check Point*): **URL base**, **modo de autenticación**, **usuario** (modo contraseña), el **secreto** (se guarda sellado como `nac.checkpoint.password` o `nac.checkpoint.api_key`), el **dominio** (solo Multi-Domain), el **paquete de políticas**, las **puertas de enlace**, el **grupo de bloqueo**, el **grupo de cuarentena** y la **capa de acceso** opcionales, y las direcciones que no se deben bloquear nunca. Mientras el conector tenga acciones activas, un cambio del dominio se rechaza como un cambio de la URL base: su liberación miraría en el otro dominio.

## Qué registra DENIS

La fila del libro se escribe antes de que cambie nada (`unconfirmed`), la entrada de auditoría antes de tocar el conector, y cada petición que cambia algo es un paso (host creado, miembro añadido, regla creada y su posición comprobada, publicación e instalación con sus números de tarea y horas, descarte). Una liberación o un final automático retiran por nombre y marcador.

Los objetos y reglas que llevan el marcador de su instalación de DENIS pero no pertenecen a ninguna acción activa (por ejemplo, después de restaurar la base de datos) se enumeran como huérfanos, con un botón para retirarlos. Retirar uno lo saca de los grupos, lo elimina, publica e instala, así que lo retiene la misma comprobación de cambios sin publicar de otros administradores. Los objetos con la etiqueta de otra instalación, y todo lo que no lleve el marcador, nunca se enumeran como de DENIS ni se retiran.

## Las rutas antiguas

La antigua solicitud *Bloquear…* se retiró en la 4.7.0 y la antigua *Desbloquear* en la 4.9.0 (ambas responden `410 retired`): DENIS ya no libera un bloqueo que hicieron; libérelo en el dispositivo y después cierre el registro con *Resuelto a mano…* ([Aplicación](../enforcement.md)).

## Retirarlo todo a mano

En SmartConsole, retire primero el miembro de su grupo, elimine los objetos de host y de servicio llamados `denis-...` y las reglas llamadas `denis-...`, y después publique e instale la política.

## Verificado y no verificado

* **Verificado (contra un Management Server local simulado sobre TLS, en el conjunto de pruebas):** la secuencia de peticiones y que es la misma que en las rutas antiguas, el rechazo mientras otro administrador tiene cambios sin publicar (y cuando las sesiones no se pueden leer, y con la comprobación desactivada), el descarte tras cualquier rechazo anterior a la publicación, ningún descarte tras la respuesta perdida de una publicación, que se comprueba dentro de la sesión que una regla está arriba y que una regla que no quedó allí se descarta y nunca se publica, que solo se construyen reglas Drop, que la cuarentena solo envía llamadas de pertenencia, una instalación que nunca termina (sin confirmar, y después resuelta volviendo a preguntar por su tarea), una instalación fallida, una liberación que solo instala, la enumeración y retirada de huérfanos solo por marcador, un objeto ajeno bajo un nombre de DENIS que se deja tranquilo, y que los rechazos no envían nada.
* **No verificado: nada en un Security Management Server real.** En particular, estos comportamientos son datos del fabricante no demostrados (marcados como **[verify]** en el código):
  * `login` responde `sid` y el `uid` de la sesión; `X-chkp-sid` se acepta en todas las demás llamadas; el inicio de sesión con clave de API funciona en R81.20 y posteriores.
  * **`show-sessions` (con `view-published-sessions` false) enumera las sesiones abiertas con `user-name`, `uid` y un recuento `changes`**, y una sesión de otro administrador con cambios es trabajo sin publicar. Si su versión responde de otra forma, DENIS rechaza hasta que marque la opción anterior.
  * `add-host`, `add-service-tcp` y `add-service-udp` aceptan un texto `comments`, y `set-group` acepta `members.add` y `members.remove`; `delete-host` se rechaza mientras un grupo todavía se refiera al objeto; un **grupo vacío se acepta** (DENIS nunca crea uno: se niega a añadir a un grupo vacío).
  * `add-access-rule` con `position` `top` y `action` `Drop` pone la regla la primera en la capa; **`show-access-rulebase` muestra las ediciones sin publicar de la propia sesión** y anida las reglas en entradas `access-section` (DENIS las recorre). DENIS comprueba la posición leyendo él mismo la base de reglas, de modo que una versión que coloque la regla en otro sitio hace que la acción falle en lugar de publicarla.
  * `publish` e `install-policy` responden un `task-id`, y `show-task` informa `succeeded`, `failed`, `partially succeeded` o `in progress`. La API de Check Point no tiene ninguna llamada que lea lo que una puerta de enlace está aplicando en este momento, así que *aplicada* significa que la tarea de instalación tuvo éxito y la base de datos muestra el cambio, no que DENIS haya visto a una puerta de enlace descartar tráfico.
  * Si `discard` no deja nada atrás en todos los casos; si una sesión de la que nunca se sale sigue manteniendo bloqueos (DENIS siempre cierra la sesión).

## Límites

* Solo IPv4.
* Un cambio está en vigor solo después de la instalación, minutos más tarde. Elija un plazo de al menos varios minutos.
* El bloqueo de dispositivo y la cuarentena no hacen nada hasta que **su propia** regla se refiera al grupo.
* Un bloqueo detiene las conexiones nuevas; las conexiones abiertas siguen abiertas. No detiene el tráfico dentro de una subred.
* Las capas por encima de la capa de DENIS, las reglas heredadas y las reglas de otros paquetes de políticas no son visibles para DENIS.

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Nombre del grupo de cuarentena (opcional)**: el grupo que usted creó para la cuarentena. DENIS mete un dispositivo en él y lo vuelve a sacar, y nada más: lo que puede alcanzar el grupo lo deciden sus propias reglas en el Check Point. DENIS nunca crea una regla de permiso. Déjelo vacío para desactivar la cuarentena en este Check Point.
- **Capa de acceso para las reglas de denegación (predeterminada Network)**: la capa de acceso de su paquete de políticas donde DENIS pone una regla de denegación arriba cuando usted bloquea un flujo. Déjelo vacío para usar Network.
- **Permitir que DENIS cree reglas de denegación en este cortafuegos**: desactivado de forma predeterminada. Cuando está activado, DENIS puede crear una regla Drop por cada bloqueo de flujo al principio de la capa de acceso, llamada denis-... y etiquetada DENIS managed, y eliminarla de nuevo cuando la acción termina. Nunca crea una regla de permiso y nunca usa ninguna dirección que no sean los dos hosts del flujo. Una regla de denegación equivocada puede cortar tráfico: actívelo solo si lo acepta.
- **No comprobar los cambios sin publicar de otros administradores**: desactivado de forma predeterminada. Instalar una política envía todo lo ya publicado en el paquete, y DENIS se niega a publicar e instalar mientras otro administrador tenga cambios sin publicar en una sesión abierta, o cuando no puede leer las sesiones abiertas. Márquelo solo si su versión no puede darle a DENIS esa lista y usted acepta que DENIS actúe mientras otra persona está editando.

## 4.5.0: comprobaciones, instalaciones y sesiones

* **Publicado pero no instalado.** Una acción cuyo host o regla está en el Management Server como se planeó, pero cuya
  instalación falló, sigue activa y sin confirmar («... not installed on the gateways yet») en lugar de cerrarse; una instalación
  que todavía se ejecuta es «no determinable». Una regla que ya no es la primera o ya no es como se planeó mantiene la acción activa con un
  aviso.
* **«install started»** se registra con el identificador de tarea antes de que DENIS espere, de modo que una comprobación posterior pregunta por la tarea tras una parada.
* **La retirada de un bloqueo que nunca se instaló** no necesita una instalación propia: sin reintentos de solo instalación de todo el
  paquete.
* **La liberación de un flujo** cuyo objeto de servicio o de host no se puede eliminar (lo usa una regla de un administrador) igualmente retira y
  publica las reglas; los objetos se enumeran como dejados atrás.
* **La propia sesión anterior de DENIS.** DENIS llama «DENIS» a sus sesiones de gestión. Una sesión anterior de la propia cuenta de DENIS
  con ese nombre que todavía tenga cambios (una respuesta de publicación perdida, una parada) se descarta por su identificador antes de la
  siguiente escritura; la que no se puede descartar se nombra como de DENIS («An earlier Management session of DENIS ...»).
  Desde la 4.6.0 esto ocurre solo cuando DENIS escribe (una aplicación, una liberación, una retirada), como primer paso registrado de esa
  acción; hacer un plan solo lee las sesiones y no cambia nada en el Management Server.
  **[verify]** en un servidor real que `show-sessions` devuelve el nombre de la sesión.

## 4.6.2: un grupo renombrado y un host editado

Documentado a partir del código. Un grupo de bloqueo que no se encuentra con su nombre mientras el objeto de host de DENIS sigue ahí es «no determinable»:
la liberación no retira nada y sigue abierta, y la comprobación muestra que no puede determinarlo. El host de DENIS en el grupo con un
comentario o una dirección editados es una desviación, no algo desaparecido; la liberación lo saca del grupo.

Un grupo respondido sin su lista de miembros es una respuesta que DENIS no puede leer, nunca un grupo vacío (también para una fila de la vía
antigua: su liberación entonces no retira nada y no está «liberada»). Una regla drop de un bloqueo de flujo renombrada en SmartConsole (todavía lleva el comentario de DENIS y nombra los
hosts propios de la acción) es una desviación, nunca algo «desaparecido»; la liberación la retira.

<!-- source-sha256: 2765b4605a3eff947fa59d087d32815748f61bbbd9925df59ced21bb697bdfcf -->
