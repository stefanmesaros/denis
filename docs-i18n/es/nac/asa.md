# Aplicación: Cisco Adaptive Security Appliance (ASA)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/asa.md).*

Estado: **Experimental.** Todo lo que sigue se construyó a partir de la referencia de órdenes de ASA publicada por Cisco y se comprobó contra un ASA simulado con guion en las propias pruebas de DENIS. Nunca se ha ejecutado contra un ASA real. Los comportamientos del fabricante que aún no están demostrados se enumeran más abajo, en *Verificado y no verificado*.

Uso de laboratorio: toda acción de este conector solo se permite mientras un administrador tenga activados tanto *Permitir conectores experimentales (uso de laboratorio)* como *Permitir acciones experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*. Este conector es nuevo en la 4.1 y no tiene ningún botón de bloqueo antiguo. Todo pasa por el diálogo Responder: un plan que usted lee, una confirmación, un plazo (una hora de forma predeterminada) y una liberación que DENIS también hace por su cuenta cuando se acaba el tiempo.

Además de los rechazos propios del conector, toda acción a través de él se rechaza para una dirección de bucle local, sin especificar, de difusión o multicast, para el propio DENIS y para la puerta de enlace, para los servidores DNS y de directorio, para cualquier cosa de las *protected networks* del conector y de *No bloquear nunca estas direcciones IP*, para la dirección que usted está usando para llegar a la consola y para todas las direcciones del propio ASA (sus interfaces, la interfaz de gestión y la dirección de reserva de un par de conmutación por error, que DENIS lee del ASA cada vez).

## Qué puede hacer DENIS en un ASA

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Bloquear dispositivo** (grupo de objetos) | Un objeto de red `denis-<tag>-<id>` (`host <address>`, con su descripción encabezada por el marcador `DENIS managed; owner <tag>; action <id>; ...`), añadido al `object-group network` que usted creó para los bloqueos, con `network-object object`. | No crea la regla de acceso que hace que el grupo bloquee algo: eso lo hace **su propia regla de acceso** que se refiere al grupo. No termina las conexiones abiertas (use *Finalizar sesiones*). |
| **Cuarentena** (grupo de objetos) | El mismo objeto de red, añadido a un segundo `object-group network` que usted creó para la cuarentena. | No crea **ninguna línea de acceso** y nunca una línea de permiso. Lo que puede alcanzar un dispositivo en cuarentena lo deciden sus propias reglas de acceso. |
| **Bloquear flujo** (línea de denegación) | Dos objetos de red (`denis-<tag>-<id>-src` y `-dst`) y, al principio de la lista de acceso que usted nombre, un comentario `DENIS managed denis-<tag>-<id>` y una línea `extended deny` que se refiere a los dos objetos, para un host de origen, un host de destino, un protocolo y un puerto. Con ambos sentidos: un segundo comentario y línea `denis-<tag>-<id>-r`. | Nunca escribe una línea de permiso, una red o `any`, ni una línea para las direcciones propias del ASA. Solo con *Permitir que DENIS cree reglas de denegación en este cortafuegos* marcado. |
| **Finalizar sesiones** (borrar conexiones) | `clear conn address <address>` para una dirección IPv4, después de contar que no hay más de 2000 conexiones abiertas para ella. | No se puede deshacer y el dispositivo puede abrir conexiones nuevas enseguida. Nunca `clear conn all`, nunca una dirección del propio ASA. |
| Desactivar puerto | No es posible en un cortafuegos. | |

Cada objeto que DENIS crea lleva el marcador en su descripción (y en el comentario de una línea), de modo que la retirada es exacta: DENIS solo retira lo que lleva su propio marcador, por nombre, y nunca toca un objeto con la etiqueta de otra instalación. El texto que usted escribió (el motivo) nunca se escribe en el ASA: el marcador contiene solo la etiqueta propia de DENIS, el número de la acción, su nombre de inicio de sesión y la hora de fin prevista.

## Sin commit ni temporizador de reversión: qué significa

Un ASA no tiene configuración candidata. **Cada orden surte efecto en la configuración en ejecución en el momento en que el ASA la acepta**, y no hay ni bloqueo ni temporizador que la deshaga. Por eso DENIS:

* registra **cada orden** como un paso de la acción (puede leerlos en el detalle de la acción);
* escribe **primero el marcador** (la descripción de un objeto antes que su dirección), de modo que un objeto hecho solo a medias sigue siendo reconocible como de DENIS y se retira de nuevo;
* deshace los pasos que se aceptaron cuando se rechaza un paso posterior, y si eso no se puede hacer, deja la acción activa y marcada como parcial, para que una liberación (o el siguiente intento automático) la termine;
* vuelve a leer la configuración después: el miembro del grupo y el objeto para una acción de pertenencia, y para un bloqueo de flujo la **posición de las líneas en la lista de acceso** (las primeras líneas de la lista deben ser el comentario y la línea propios de DENIS, sin nada más que otras líneas de DENIS por encima). Una línea que no quedó arriba se retira de nuevo y la acción falla. **Los recuentos de coincidencias nunca se usan como prueba.**

### `write memory`

DENIS **no** ejecuta `write memory` de forma predeterminada. Sus cambios viven solo en la configuración en ejecución,
así que una recarga del ASA los elimina, lo que conviene a una acción que termina sola. `write memory` guarda todos
los cambios sin guardar del ASA, incluidos los cambios que otros administradores no han terminado, así que DENIS no lo
hace por usted salvo que lo pida. Tras una liberación DENIS mira la configuración guardada y avisa cuando un reinicio
devolvería el bloqueo: solo cuando un grupo guardado o una línea de denegación guardada y activa sigue usando el
objeto (4.11.0; un objeto por sí solo no bloquea nada).

Si marca *Guardar la configuración tras cada cambio (write memory)*, DENIS ejecuta `write memory` después de un cambio y después de su retirada, y el plan dice que esto guarda además todo lo demás que esté sin guardar. Un guardado que falla no deshace el cambio: la acción sigue en vigor y el guardado fallido es un paso de su detalle. En el modo de contextos múltiples, el guardado es el del propio contexto.

## Contextos, conmutación por error y privilegios

* **Modo de contextos múltiples.** Indique el contexto en *Contexto de seguridad (solo en modo de contexto múltiple)*. DENIS lee `show mode`, cambia con `changeto context <name>` y comprueba que el indicador muestra `hostname/<name>`, que es el indicador predeterminado en modo múltiple. Nunca escribe en el contexto del sistema y rechaza si el indicador no muestra el contexto. En un ASA en modo único, el contexto debe estar vacío.
* **Conmutación por error.** DENIS cambia solo la unidad **activa**; cuando llega a la unidad de reserva, rechaza. Apunte el conector a la dirección de la unidad activa. La unidad activa replica los cambios de configuración en su par.
* **Privilegios.** La cuenta necesita el nivel de privilegio 15 para llegar a `hostname#` tras iniciar sesión (con `aaa authorization exec ... auto-enable`, o un usuario local con privilegio 15 donde su versión de ASA lo haga), o bien usted guarda la contraseña de enable de la cuenta (*Contraseña enable (solo si la cuenta entra en modo usuario)*, sellada como `nac.asa.enable_password`). Sin ninguna de las dos, DENIS rechaza.

## Configuración en el ASA

Las órdenes son de la CLI de ASA; compruébelas con la documentación de Cisco para su versión de software antes de fiarse de ellas.

1. **SSH desde el host de DENIS.** `ssh <DENIS address> 255.255.255.255 <interface name>` (por ejemplo `ssh 192.0.2.5 255.255.255.255 inside`) y `aaa authentication ssh console LOCAL`. El host de DENIS necesita un cliente OpenSSH (`ssh`) y `sshpass` en su ruta, como para el conector Juniper. Los clientes OpenSSH actuales rechazan un ASA que ofrezca solo algoritmos SSH antiguos (por ejemplo `diffie-hellman-group1-sha1`): permita en el ASA un intercambio de claves actual (`ssh key-exchange group dh-group14-sha256`).
2. **Un usuario.** `username denis password <a long random password> privilege 15`. Cisco no tiene ningún rol de lectura y escritura por debajo de 15 que cubra las órdenes que DENIS envía sin autorización de órdenes; si usa autorización de órdenes (TACACS+ o local), permita al menos: `terminal`, `show mode`, `show failover`, `show version`, `show running-config` (object, object-group, access-list, access-group, interface), `show interface ip brief`, `show conn`, `changeto context`, `configure terminal` y, dentro de este, `object network`, `object-group network`, `network-object`, `host`, `description`, `access-list`, `no`, `exit`, `end`, `clear conn`, y `write memory` si marca la opción de guardar.
3. **El grupo de bloqueo y su propia regla.** `object-group network DENIS-BLOCK` (debe tener al menos un miembro antes de que DENIS lo use: DENIS se niega a añadir a un grupo vacío; añada un relleno, por ejemplo un objeto de red para `192.0.2.255`), y **su propia** regla de acceso que deniegue el grupo, arriba en la lista que usa su interfaz: `access-list OUTSIDE_IN extended deny ip object-group DENIS-BLOCK any` (y lo mismo con el grupo como destino, si quiere detener el tráfico hacia él).
4. **Cuarentena (opcional).** Un segundo `object-group network` (con un miembro de relleno) y **sus propias reglas de acceso** que lo usen: permita lo que necesita un dispositivo en cuarentena (DHCP, DNS, NTP, el servidor de remediación) y deniegue el resto. DENIS nunca crea, comprueba ni edita estas reglas.
5. **Bloqueos de flujo (opcional).** Indique la lista de acceso extendida al principio de la cual DENIS puede poner líneas de denegación. Debe estar vinculada a una interfaz con `access-group <list> in interface <name>` (o `global`). DENIS rechaza una lista que no esté vinculada así, y una lista que además esté vinculada con `control-plane`. Una línea solo detiene el tráfico que entra por la interfaz a la que está vinculada la lista, y solo las conexiones **nuevas**: las abiertas siguen abiertas (use también *Finalizar sesiones*). Marque *Permitir que DENIS cree reglas de denegación en este cortafuegos* solo si acepta que DENIS escriba líneas de lista de acceso en este ASA. Está desactivado de forma predeterminada, y DENIS no creará una regla de flujo mientras esté desactivado. Activarlo necesita de nuevo su contraseña, como activar la aplicación.
6. **En DENIS** (*Red → Equipos → Añadir un conector → Cisco ASA*): **Dirección del dispositivo**, **Puerto SSH**, **Nombre de usuario SSH** y **Contraseña SSH** (sellada como `nac.asa.password`), el **grupo de objetos de bloqueo**, el grupo de cuarentena, la lista de acceso y el contexto opcionales, y los ajustes de clave de host siguientes.

## Claves de host

La verificación está **activada** de forma predeterminada: DENIS ejecuta `ssh` con `StrictHostKeyChecking=yes` contra el archivo `known_hosts` que usted indique, de modo que se rechaza una conexión a un dispositivo cuya clave no esté en ese archivo. DENIS nunca acepta una clave en el primer uso. Ponga usted la clave del ASA allí, por ejemplo con `ssh-keyscan -t ecdsa <address>` comprobada contra la huella que muestra el ASA (`show ssh fingerprint` donde su versión lo tenga). Desmarcar *Verificar la clave de host SSH* es solo para un laboratorio: entonces cada conexión acepta la clave que responda.

## Cómo habla DENIS con el ASA

DENIS inicia `ssh` y `sshpass` solo desde una carpeta del sistema, y solo cuando el programa y su carpeta pertenecen a root y nadie más puede escribir en ellos (4.10.1). Un programa instalado en la carpeta propia de un usuario, por ejemplo `sshpass` de Homebrew en macOS, se rechaza con ese motivo.

Cada llamada abre una sesión SSH con el `ssh` propio del host (`-tt`, un solo intento de contraseña, sin agente, sin archivo de configuración de usuario, `TERM=dumb`; tanto `ssh` como `sshpass` deben estar en una carpeta del sistema y pertenecer a root, así que `sshpass` de Homebrew en macOS se rechaza, 4.10.1), inicia sesión, pone `terminal pager 0` y `terminal width 511`, hace su trabajo y cierra. La contraseña se pasa al proceso hijo solo a través de su entorno (`sshpass -e`), nunca en una línea de órdenes. Toda espera tiene un plazo (25 segundos por orden, 60 segundos para `write memory`, 4 minutos para una sesión entera), la respuesta de una orden se corta a los 2 MB, y una sesión que se detiene en una pregunta (`[confirm]`, una contraseña, `--More--`) se termina, nunca se responde. Una línea que DENIS envía contiene solo letras, dígitos y la puntuación de un nombre o una dirección, nunca un signo de interrogación (que pide ayuda a un ASA). Los nombres que llegan a una línea de órdenes (los grupos, la lista, el contexto) se limitan a letras, dígitos, puntos, guiones y guiones bajos al guardar los ajustes.

DENIS ejecuta una sesión cada vez por conector ASA, de modo que dos acciones propias no entrelazan sus lecturas y escrituras.

## Credenciales

Un nombre de usuario (configuración sin secreto), una contraseña (`nac.asa.password`) y, opcionalmente, una contraseña de enable (`nac.asa.enable_password`). Ambas se guardan selladas y nunca se registran, auditan ni devuelven.

## Qué registra DENIS

La fila del libro se escribe antes de que cambie nada (`unconfirmed`), la entrada de auditoría antes de tocar el conector, y cada orden es un paso. Una liberación o un final automático retiran por nombre y marcador y vuelven a leer la configuración; si el ASA rechaza, la acción sigue activa y DENIS lo vuelve a intentar, con esperas crecientes, y se lo dice.

La comprobación periódica de las acciones activas (4.6.1) lee el ASA de la misma forma. Una línea de denegación que
sigue en la lista pero ya no está arriba, o ya no es como DENIS la escribió (por ejemplo con `log` o `inactive`
añadidos), y un objeto de DENIS que sigue en el grupo de bloqueo pero cuya dirección o marcador se cambió, mantienen
la acción activa y se muestran como cambiados fuera de DENIS; desde la 4.11.0 lo mismo vale para una línea de
denegación cuyos objetos de dirección se cambiaron, y un bloqueo así no se comunica como en vigor; la liberación
igualmente los retira. Solo cuando no queda ningún comentario ni línea de denegación de la acción (un flujo), o el
grupo ya no contiene el objeto de DENIS (una pertenencia), se cierra la acción como retirada fuera de DENIS. Una lista
de acceso o un grupo que no se puede leer, o no se encuentra con su nombre, es *no determinable*, nunca *retirado*.

Los objetos y líneas que llevan el marcador de su instalación de DENIS pero no pertenecen a ninguna acción activa (por ejemplo, después de restaurar la base de datos) se enumeran como huérfanos, con un botón para retirarlos. Los objetos con la etiqueta de otra instalación, y todo lo que no lleve el marcador, nunca se enumeran como de DENIS ni se retiran.

## Retirarlo todo a mano

* Objetos: `show running-config object network | include denis-` y `no object network denis-<tag>-<id>` (retírelo primero de su grupo: `object-group network DENIS-BLOCK`, `no network-object object denis-<tag>-<id>`).
* Líneas: `show running-config access-list <list>`, y después `no access-list <list> ...` con el texto de cada línea que lleve `DENIS managed` o se refiera a un objeto `denis-`.
* Las sesiones no se pueden restaurar.

## Verificado y no verificado

* **Verificado (contra un ASA simulado con guion, y la capa SSH contra un script `ssh` sustituto, en el conjunto de pruebas):** la secuencia de órdenes de cada acción, el marcador, el orden (marcador antes que dirección), la pertenencia al grupo, que nunca se escribe una línea de permiso, la comprobación de posición y la retirada de una línea que no quedó arriba, la compensación de un paso fallido y el estado parcial cuando no se puede deshacer, una respuesta perdida resuelta releyendo, los rechazos (direcciones propias, grupo vacío o ausente, una lista de acceso no vinculada, el plano de control, un objeto o línea ajenos bajo un nombre de DENIS, los objetos de otra instalación), los contextos, la unidad de reserva, la contraseña de enable, la política de guardado, la enumeración y retirada de huérfanos, y que los rechazos no envían nada.
* **No verificado: nada en un ASA real.** En particular, estos comportamientos son datos del fabricante no demostrados (marcados como **[verify]** en el código):
  * Los indicadores tras iniciar sesión (`hostname#`, `hostname(config)#`, `hostname(config-network-object)#`, `hostname(config-network-object-group)#`, `hostname/context#`), y que se aceptan `terminal pager 0`, `terminal width 511` y `show mode`.
  * `show running-config object-group id <name>` y `show running-config object network <name>` no imprimen nada (o un error que lo dice) para un objeto que no existe.
  * `show running-config access-list <name>` enumera los comentarios y las líneas extendidas en orden de evaluación, imprime un puerto TCP o UDP por su palabra clave (`eq https` para 443; DENIS conoce unas 80 palabras clave y lee cualquier otra cosa como «no determinable») e imprime una referencia a un objeto como `object <name>`.
  * `access-list <name> line 1 extended deny ... object A object B` y `access-list <name> line 1 remark ...` insertan al principio, un comentario cuenta como una línea propia y `no access-list <name> <the line as shown>` la elimina.
  * `no object network <name>` se rechaza mientras una lista de acceso o un grupo todavía se refiera a él (DENIS retira primero las referencias).
  * `clear conn address <address>` termina las conexiones cuyo origen o destino es esa dirección y responde `N connection(s) deleted.`.
  * Las listas de acceso coinciden con las direcciones reales (sin traducir) en ASA 8.3 y posteriores: un flujo cuyo destino está detrás de un NAT estático coincide por su dirección real.
  * `show failover | include This host` contiene la palabra Standby en la unidad de reserva.
  * Si las reglas de acceso que usan un grupo de objetos recién vaciado lo tratan como usted espera (el motivo por el que DENIS nunca deja un grupo vacío).
  * Si se acepta el texto de un comentario con los caracteres que usa DENIS, y las longitudes máximas de los nombres de objeto (64), descripciones (200) y comentarios (100); el marcador y los nombres de DENIS quedan por debajo de ellas.

## Límites

* Solo IPv4.
* Un bloqueo de flujo cuyas líneas siguen al principio de una lista que ya no está vinculada a una interfaz ni es global (sustituida por otro `access-group`) no detiene nada: desde la 4.6.2 la comprobación lo muestra como una desviación, no en vigor, y la liberación igualmente retira las líneas. Una vinculación que no se puede leer es «no determinable».
* Un bloqueo de flujo que perdió su comentario (remark) o una de sus líneas es una desviación (4.10.1). Una lista que se lee vacía mientras los objetos de DENIS siguen ahí es «no determinable».
* Una regla de flujo detiene las conexiones nuevas que entran por la interfaz a la que está vinculada la lista. No detiene el tráfico dentro de una subred ni corta las conexiones abiertas.
* El bloqueo de dispositivo y la cuarentena no hacen nada hasta que **su propia** regla de acceso se refiera al grupo.
* Un ASA cada vez por conector; un par de conmutación por error es un solo conector apuntado a la unidad activa.

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Contexto de seguridad (solo en modo de contexto múltiple)**: déjelo vacío en un ASA en modo único. En un ASA en modo de contextos múltiples, indique el contexto en el que trabaja DENIS. DENIS comprueba que ha llegado a él y nunca escribe en el contexto del sistema.
- **Nombre del grupo de objetos de bloqueo**: el grupo de objetos (red) que usted creó para los bloqueos. DENIS le añade un objeto de red para el dispositivo y lo vuelve a sacar, y nada más: que el grupo bloquee algo lo decide su propia regla de acceso que se refiere a él. Las conexiones abiertas siguen abiertas hasta que terminan o usted termina también las sesiones.
- **Nombre del grupo de objetos de cuarentena (opcional)**: el grupo de objetos (red) que usted creó para la cuarentena. DENIS mete un dispositivo en él y lo vuelve a sacar, y nada más: lo que puede alcanzar el grupo lo deciden sus propias reglas de acceso en el ASA. DENIS nunca crea una regla de permiso. Déjelo vacío para desactivar la cuarentena en este ASA.
- **Lista de acceso para bloqueos de flujo (opcional)**: la lista de acceso al principio de la cual DENIS pone líneas de denegación cuando usted bloquea un flujo. Debe estar vinculada a una interfaz (in) o ser global. La regla solo detiene el tráfico que entra por la interfaz a la que está vinculada la lista. Déjelo vacío para desactivar los bloqueos de flujo en este ASA.
- **Permitir que DENIS cree reglas de denegación en este cortafuegos**: desactivado de forma predeterminada. Cuando está activado, DENIS puede poner una línea de denegación por cada bloqueo de flujo al principio de la lista de acceso nombrada arriba, precedida de un comentario que dice que la gestiona DENIS, y eliminarla de nuevo cuando la acción termina. Nunca crea una línea de permiso y nunca usa ninguna dirección que no sean los dos hosts del flujo. Una línea de denegación equivocada puede cortar tráfico: actívelo solo si lo acepta.
- **Guardar la configuración tras cada cambio (write memory)**: desactivado de forma predeterminada: DENIS cambia solo la configuración en ejecución, así que una recarga elimina sus cambios. Cuando está activado, DENIS ejecuta write memory después de un cambio y después de su retirada. Write memory guarda todos los cambios sin guardar del ASA, incluidos los cambios que otros administradores no han terminado.

## 4.5.0: liberaciones

* **Configuración guardada.** Con el guardado desactivado, una liberación mira la configuración guardada: cuando el propio
  `write memory` de un administrador guardó el objeto de DENIS, el resultado dice que el bloqueo vuelve tras una recarga («The ASA's saved
  configuration still holds DENIS's object ...»).
* **Un objeto en uso en otro sitio** (se rechaza `no object network`) ya no hace fallar la liberación: la pertenencia o las líneas
  de la ACL son el bloqueo; el objeto se enumera como dejado atrás. La relectura de una liberación solo pregunta por ellas.
* Solo las líneas `extended deny` propias de DENIS cuentan como líneas de DENIS por encima de su regla.

## 4.6.2: un grupo o una lista de acceso que no se encuentran con su nombre

Documentado a partir del código. Una liberación cuyo grupo de bloqueo no se encuentra con el nombre que registró la acción mientras el objeto de DENIS
sigue en el ASA, o cuya lista de acceso se lee vacía mientras los objetos del flujo de DENIS siguen ahí (el grupo o la lista
renombrados o reconstruidos), no retira nada y no queda «liberada»: la acción sigue abierta (*El cortafuegos ya no tiene el grupo …*,
*El cortafuegos ya no tiene la lista de acceso …*). La relectura de una liberación así es «no determinable».

<!-- source-sha256: ed09014ebf9aed0e495d221a4f4c7ed5bfe8b836eeec034be497591baf2e4d23 -->
