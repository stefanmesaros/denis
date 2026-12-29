# Aplicación: Fortinet FortiGate

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/fortigate.md).*

Estado: **Verificado en FortiGate 40F, FortiOS 7.2.3: bloqueo de dispositivo (grupo de direcciones), liberación, caducidad, ampliación, bloqueo de un flujo, Finalizar sesiones (una sesión SSH abierta se cortó en 1-2 s) y cuarentena mediante el grupo de direcciones de cuarentena (bloquea el acceso web; lo que puede alcanzar un dispositivo en cuarentena lo deciden sus propias políticas); no probado: IPv6, HA, modo VDOM.** Probado en ese FortiGate (del 2026-10-15 al 2026-10-21): bloqueo de dispositivo y su liberación (a mano en 3 s), caducidad tras 5 minutos, ampliación del tiempo, un bloqueo de flujo con relectura y tráfico real detenido (efecto y liberación inmediatos), Finalizar sesiones (un canal SSH activo se cortó en 1 a 2 s), cuarentena mediante el grupo de direcciones de cuarentena (el dispositivo entró en el grupo enseguida, relectura correcta, el acceso web quedó bloqueado, y tras 5 minutos se liberó automáticamente y el tráfico volvió en 1 s), y limpieza de todo lo que creó DENIS. Todavía sin probar en el dispositivo: IPv6, HA, modo VDOM, una respuesta perdida o un reinicio durante una acción, una edición simultánea de otro administrador, una retención de 24 horas, ciclos repetidos de bloqueo y liberación, y otras versiones o modelos de FortiOS. Las cuatro acciones no llevan la marca *Experimental* y no necesitan ningún ajuste de laboratorio.

Uso de laboratorio: ninguna de las acciones de FortiGate (*Bloquear dispositivo*, *Bloquear una conexión*, *Cuarentena*, *Finalizar sesiones*) necesita un ajuste de laboratorio: las cuatro están validadas en equipo real. Liberar una acción y retirar lo que DENIS creó siempre funciona.

## Configuración rápida (unos 10 minutos)

Probado en un FortiGate 40F con FortiOS 7.2.3 (bloqueo, liberación, caducidad, ampliación, bloqueo de flujo, finalización de sesiones y cuarentena). Otras
versiones FortiOS 7.x usan la misma API REST y se espera que funcionen; no se han probado.

**Antes de empezar:**

* El FortiGate debe estar **en el camino del tráfico** (vea más abajo), y su dirección de gestión HTTPS debe ser accesible desde
  el servidor de DENIS (por ejemplo la interfaz `wan` o una de gestión con `https` en *Administrative access*).
* Necesita un administrador de FortiOS que pueda cambiar la configuración del cortafuegos, y la dirección IP del servidor de DENIS.
* Planifique la primera prueba: un cliente inofensivo detrás del FortiGate y 5 minutos libres.

**Qué necesita:** el FortiGate debe estar **en el camino del tráfico** que quiere detener (el dispositivo detrás de él, enrutado a través
de él). DENIS llega a la dirección de gestión HTTPS del FortiGate desde el servidor de DENIS; la API REST por sí sola no puede detener el tráfico que
no pasa por el cortafuegos.

1. **Objetos y la política de denegación** (una vez; DENIS nunca los crea). En la CLI de FortiGate (*>_* en la consola web), adapte los
   nombres de interfaz `lan` y `wan`:
   ```
   config firewall address
       edit "denis-placeholder"
           set subnet 192.0.2.255 255.255.255.255
       next
   end
   config firewall addrgrp
       edit "DENIS-BLOCK"
           set member "denis-placeholder"
       next
   end
   config firewall policy
       edit 0
           set name "DENIS-BLOCK-deny"
           set srcintf "lan"
           set dstintf "wan"
           set srcaddr "DENIS-BLOCK"
           set dstaddr "all"
           set action deny
           set schedule "always"
           set service "ALL"
           set logtraffic all
       next
   end
   ```
   Mueva `DENIS-BLOCK-deny` al **principio** de la tabla de políticas (*Policy & Objects → Firewall Policy*, arrástrela, o bien
   `config firewall policy` y después `move <id> before <first id>`).
2. **El usuario de la API** (privilegios mínimos, restringido al servidor de DENIS). Sustituya `<DENIS address>`:
   ```
   config system accprofile
       edit "denis-api"
           set sysgrp read-write
           set netgrp read
           set fwgrp custom
           config fwgrp-permission
               set policy read-write
               set address read-write
               set service read-write
           end
       next
   end
   config system api-user
       edit "denis"
           set accprofile "denis-api"
           config trusthost
               edit 1
                   set ipv4-trusthost <DENIS address> 255.255.255.255
               next
           end
       next
   end
   execute api-user generate-key denis
   ```
   La última orden muestra el **token una sola vez**: cópielo directamente en DENIS (paso 3), no lo pegue en ningún otro sitio. Si lo pierde,
   ejecute la orden de nuevo; el token antiguo deja de funcionar.
   * **¿Por qué System lectura y escritura?** Finalizar sesiones (la parte *Finalizar sesiones* de un bloqueo y la acción del mismo nombre) necesita
     `System: Read/Write` en FortiOS 7.2.3; con solo *Read*, FortiOS responde 401/403 a esa llamada. **System lectura y escritura es un
     permiso fuerte**: restrinja el administrador de la API REST al servidor de DENIS con *Trusted Hosts* (hecho arriba) y mantenga el
     token en privado. Todos los demás permisos quedan en *None*; nunca use `super_admin`.
   * *Bloquear dispositivo* y *Cuarentena* necesitan el permiso de direcciones de *Firewall* (lectura y escritura); *Bloquear flujo* añade política y servicio
     (lectura y escritura); la lectura de *Network* hace falta para la consulta de enrutamiento de un bloqueo de flujo.
   * **Los hosts de confianza no son opcionales en la práctica.** Como el perfil es amplio, el administrador de la API REST solo debería poder
     usarse desde la dirección del servidor de DENIS (`trusthost` arriba). Si DENIS informa 401 o 403 en todas las llamadas, probablemente la dirección
     *desde la que* se conecta DENIS no sea la que usted escribió.
3. **En DENIS:** *Red → Equipos → + Añadir un conector…* → *Fortinet FortiGate (grupo de direcciones)*: **URL base**
   `https://<FortiGate address>`, **VDOM (dejar en blanco para el modo global)** (vacío si las VDOM están desactivadas), **Nombre del grupo de direcciones de bloqueo**
   `DENIS-BLOCK`, **Token de API**, **Nombre del grupo de direcciones de cuarentena (opcional)** (déjelo vacío salvo que haya construido ese grupo), y en
   **No bloquear nunca estas direcciones IP** las direcciones propias del FortiGate, la puerta de enlace y DENIS. Deje marcado **Verificar el certificado TLS**
   y haga que el certificado del FortiGate sea de confianza si puede (el certificado predeterminado es autofirmado: desmárquelo solo en un
   laboratorio). Pulse **Probar conexión**: debe tener éxito y no escribe nada.
   Después, en *Ajustes → Política de respuesta* marque *Permitir que los administradores bloqueen dispositivos desde DENIS*. Las cuatro acciones
   (bloqueo de dispositivo, bloqueo de flujo, cuarentena, finalización de sesiones) están validadas y no necesitan ningún ajuste de laboratorio.
4. **Pruébelo en un dispositivo inofensivo:** *Responder → Bloquear dispositivo* para un cliente de prueba detrás del FortiGate durante 5 minutos. El cliente debe
   perder su conexión y recuperarla al final (DENIS elimina todo lo que creó). Marque *Permitir que DENIS cree reglas de denegación*
   solo si quiere *Bloquear flujo*.

Si algo falla: HTTP 401/403 al finalizar sesiones significa que *System* no es de lectura y escritura o que el host de confianza no incluye el
servidor de DENIS; «sin efecto» con un bloqueo aceptado significa que la política de denegación no es la primera o que el tráfico no pasa por este
FortiGate (compruebe las interfaces, el NAT y el orden de las políticas); un bloqueo rechazado con «el grupo no tiene ningún miembro» significa
que falta el relleno en `DENIS-BLOCK` (FortiOS no conserva un grupo de direcciones vacío).

### Qué ocurre en el FortiGate, en orden

* **Bloquear dispositivo** durante un tiempo: DENIS crea un objeto de dirección para el dispositivo (`denis-<tag>-<id>`, con el marcador
  de DENIS en su comentario), lo añade a `DENIS-BLOCK`, termina las sesiones abiertas del dispositivo y relee el grupo. La política de
  denegación que usted hizo descarta entonces el tráfico. **Liberar** (o el final del tiempo) saca el objeto del grupo y lo elimina,
  y relee el grupo. No se toca nada más del FortiGate.
* **Ampliar** añade tiempo a lo que queda o fija un nuevo final a partir de ahora ([cómo](../enforcement.md#respuestas-activas)); necesita su contraseña. El trabajo de caducidad espera unos 30
  segundos tras el final y entonces libera.
* **Bloquear flujo** (necesita *Permitir que DENIS cree reglas de denegación en este cortafuegos*) crea una política de denegación `denis-<tag>-<id>` para un
  origen, destino, protocolo y puerto al principio de la tabla, relee la tabla para comprobar su posición y la elimina
  al final. Un flujo introducido sin protocolo y puerto se bloquea para **todos** los protocolos y puertos entre las dos direcciones;
  el plan lo dice.
* **Persistencia:** los cambios por la API REST se escriben en la configuración del FortiGate de inmediato; DENIS elimina lo que creó al
  final. Un objeto que alguien haya eliminado entretanto se registra como eliminado en otro lugar (use **Comprobar ahora**).

### Comportamiento conocido que cabe esperar

* **Finalizar sesiones** lo acepta el FortiGate con *System: Read/Write*; no se puede deshacer y el dispositivo puede volver a conectarse
  enseguida. Una nueva política de denegación o un nuevo miembro del grupo puede no cortar las sesiones que ya están abiertas, según el ajuste
  global `firewall-session-dirty` (`check-all` de forma predeterminada, que sí las corta); DENIS no lo cambia.
* Un cambio cada vez en un FortiGate: una segunda acción espera hasta dos minutos y después se rechaza sin cambiar nada.

## Qué puede hacer DENIS en un FortiGate

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Bloquear dispositivo** (grupo de direcciones) | Un objeto de dirección para el dispositivo, añadido al grupo de direcciones que usted creó para los bloqueos. Termina las sesiones abiertas del dispositivo. | Nunca crea ni edita la política de denegación que usa el grupo. |
| **Cuarentena** (grupo de cuarentena) | Lo mismo, en un segundo grupo de direcciones que usted creó para la cuarentena. | Nunca crea una regla de permiso y nunca edita sus políticas. Lo que puede alcanzar un dispositivo en cuarentena lo deciden sus propias políticas para ese grupo (DHCP, DNS, NTP, un servidor de remediación). DENIS no las comprueba. |
| **Bloquear flujo** (regla de denegación) | Una política de denegación `denis-<tag>-<id>` para exactamente un origen, destino, protocolo y puerto, colocada al principio de la tabla de políticas, más objetos de dirección de un solo host (y un servicio personalizado cuando se da un puerto) con nombres derivados de ella. | Solo con el interruptor por instancia *Permitir que DENIS cree reglas de denegación en este cortafuegos*. Solo denegación: ningún camino del código construye una regla allow, accept o permit. Nunca `any` para una interfaz o una dirección, nunca una red ni un nombre. |
| **Finalizar sesiones** (borrado de sesiones) | `firewall/session/close-multiple` para la dirección del dispositivo, una vez como origen y una vez como destino: como máximo dos llamadas, nunca una llamada sin filtro. | No se puede deshacer. El dispositivo puede abrir sesiones nuevas enseguida. Solo IPv4. |
| Desactivar puerto | No disponible: un cortafuegos no tiene ningún puerto de acceso que DENIS pueda apagar. | |

Cada objeto que DENIS crea lleva `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` en su comentario. El texto que usted escribió como motivo nunca se envía al FortiGate. DENIS solo elimina objetos que llevan su propia etiqueta de propietario. Un objeto con un nombre al estilo de DENIS que no lleve la etiqueta nunca se toca, y la acción se rechaza.

## Bloquear dominio (4.5, Experimental)

Etiquetas de evidencia de esta sección: **documentado** (en las páginas publicadas del fabricante), **mejor estimación** (del producto o del código de otras personas, no comprobado en una página publicada), **verificado** (probado en equipo real, con la fecha). **Nada de esta sección está verificado**; se construyó y probó solo contra el dispositivo simulado de DENIS, así que la acción es Experimental y necesita los dos interruptores de laboratorio.

**Qué escribe DENIS** (método `fqdn_group`): un objeto de dirección `denis-<tag>-<id>` de tipo `fqdn` con el nombre (documentado: el tipo de dirección de cortafuegos «FQDN» de FortiOS), y con *y lo de debajo* un segundo objeto `denis-<tag>-<id>-w` de tipo `wildcard-fqdn` con `*.name` (documentado: el tipo FQDN comodín; mejor estimación que un objeto comodín no coincide con el nombre sin prefijo, así que se crean los dos). Ambos se añaden al **grupo de direcciones de bloqueo de dominios** que usted mismo crea y nombra en los ajustes del conector (*Nombre del grupo de direcciones de bloqueo de dominios (opcional)*). La liberación los saca del grupo y elimina los objetos. Cada objeto lleva `DENIS managed; owner <tag>; ...` en su comentario; un objeto con el mismo nombre que no lo lleve nunca se toca y la acción se rechaza.

**Qué configura usted primero:** el grupo (con un miembro de relleno, FortiOS no conserva un grupo vacío) y una **política de denegación propia que use el grupo como destino**, por encima de sus políticas de permiso. Un bloqueo «no hace nada» si esa política falta o está por debajo de una de permiso: eso queda fuera de DENIS, como con los demás grupos. El grupo debe ser distinto del grupo de bloqueo y del grupo de cuarentena (esos se usan como origen).

**Las direcciones a las que se resuelve el nombre.** FortiOS convierte un objeto FQDN en las direcciones a las que se resuelve el nombre, y la política de denegación bloquea entonces esas direcciones para todo lo que hay detrás del cortafuegos. El plan resuelve ahora el nombre y **rechaza** el bloqueo cuando alguna respuesta es una dirección que DENIS nunca bloquea (privada, interna o especial, una dirección o red protegida, la dirección de DENIS, de la sesión del administrador o del cortafuegos, o un resolutor DNS), enumerando las direcciones. **Advertencia:** las direcciones pueden cambiar después de aplicar el bloqueo, y FortiOS sigue el nombre, no la comprobación de DENIS: un nombre que más tarde se resuelva a una dirección interna bloquearía esa dirección. Desde la 4.6.2 se rechaza un nombre que DENIS no puede resolver al planificar o aplicar, y la comprobación horaria de DENIS vuelve a resolver los nombres de los bloqueos de nombre activos: un bloqueo cuyo nombre se resuelve ahora a una dirección así se anuncia (una vez por cada conjunto de direcciones) y permanece en vigor hasta que una persona lo libere, lo hiciera quien lo hiciera (vea [Bloqueo por nombre de dominio](../enforcement.md#bloqueo-por-nombre-de-dominio-45-experimental)). Hasta que se libere, el cortafuegos sigue el nombre, así que use el bloqueo por nombre solo para nombres que espera que sigan en direcciones públicas.

**Qué hace:** todos los dispositivos detrás de este FortiGate quedan impedidos de llegar al nombre, no solo el dispositivo que lo visitó. El plan lo dice.

**Qué no hace:** FortiOS resuelve él mismo el nombre, así que un dispositivo que lo resuelva en otro sitio (DoH/DoT) o se conecte por dirección puede pasar (mejor estimación). No termina ninguna sesión abierta. La resolución IPv4 e IPv6 es la propia de FortiOS (no probada). Aquí no se ofrece una dirección web con ruta (sin objeto URL).

**Qué probamos:** el FortiGate simulado de las pruebas de DENIS: crear o reutilizar los objetos, añadir al grupo, releer, liberar, caducidad, un objeto ajeno con el nombre (rechazado), el último miembro (rechazado), retirada de huérfanos, un grupo ausente y un grupo vacío (rechazados). Nada en un FortiGate real.

## Configuración

1. **Grupo de bloqueo.** En FortiOS cree un grupo de direcciones para los bloqueos de DENIS (*Policy & Objects → Addresses*) y una **política de denegación** que lo use como origen, al principio de la tabla de políticas. FortiOS no conserva un grupo de direcciones sin miembros, así que ponga en el grupo una dirección de relleno (por ejemplo un objeto de dirección para `192.0.2.255/32`, una dirección de documentación que nunca se enruta). DENIS se niega a usar un grupo sin miembros y lo dice.
2. **Grupo de cuarentena (opcional).** Cree un segundo grupo de direcciones, de nuevo con un miembro de relleno, y **sus propias políticas** para él: permita lo que necesita un dispositivo en cuarentena (DHCP, DNS, NTP, el servidor de remediación) y deniegue el resto. DENIS nunca las crea. Escriba el nombre del grupo en *Nombre del grupo de direcciones de cuarentena*. Déjelo vacío para desactivar la cuarentena.
3. **Usuario de la API.** Créelo como en la configuración rápida de arriba (*System → Administrators → REST API Admin*, o las órdenes de la CLI de allí): un perfil de administrador con *System* de lectura y escritura (necesario para finalizar sesiones en FortiOS 7.2.3), política, direcciones y servicios de *Firewall* de lectura y escritura, *Network* de lectura, todo lo demás *None*, y hosts de confianza limitados a la máquina de DENIS. Genere su token.
4. **VDOM.** Si las VDOM están activadas, nombre la que contiene los grupos; en caso contrario déjelo vacío.
5. *Red → Equipos* → **+ Añadir un conector…** → **Fortinet FortiGate (grupo de direcciones)**: URL base, VDOM, Nombre del grupo de direcciones de bloqueo, Token de API, *No bloquear nunca estas direcciones IP* (el propio DENIS, la puerta de enlace, el FortiGate) y, opcionalmente, el nombre del grupo de direcciones de cuarentena.
6. **Bloqueos de flujo:** marque *Permitir que DENIS cree reglas de denegación en este cortafuegos* solo si acepta que DENIS escriba políticas en este FortiGate. Está desactivado de forma predeterminada, y DENIS no creará ninguna política mientras esté desactivado; una política creada antes se retira igualmente al liberar su acción. Una regla de denegación equivocada puede cortar tráfico.

## Ejemplo de políticas de cuarentena

DENIS solo mueve un dispositivo al grupo de direcciones de cuarentena; las políticas de ese grupo son suyas. Esto es lo que funcionó en
el FortiGate 40F (adapte los nombres de interfaz `lan` y `wan` y la dirección del miembro; el miembro es un relleno que evita que
el grupo quede vacío, igual que en el grupo de bloqueo):

```
config firewall address
    edit "denis-q-placeholder"
        set subnet 192.0.2.254 255.255.255.255
    next
end
config firewall addrgrp
    edit "DENIS-QUARANTINE"
        set member "denis-q-placeholder"
    next
end
config firewall policy
    edit 0
        set name "DENIS-Q-allow"
        set srcintf "lan"
        set dstintf "wan"
        set srcaddr "DENIS-QUARANTINE"
        set dstaddr "all"
        set action accept
        set schedule "always"
        set service "DNS" "NTP" "PING"
        set nat enable
    next
    edit 0
        set name "DENIS-Q-deny"
        set srcintf "lan"
        set dstintf "any"
        set srcaddr "DENIS-QUARANTINE"
        set dstaddr "all"
        set action deny
        set schedule "always"
        set service "ALL"
    next
end
```

Ambas políticas deben quedar **por encima** de sus políticas de permiso normales (use *move* en la CLI o arrástrelas en *Policy & Objects →
Firewall Policy*), con `DENIS-Q-allow` primero y `DENIS-Q-deny` justo después. Si el servidor DNS está en otra red
a la que el dispositivo en cuarentena llega a través del FortiGate (por ejemplo un servidor de laboratorio), puede necesitar una política de permiso propia
sin NAT. Escriba `DENIS-QUARANTINE` como *Nombre del grupo de direcciones de cuarentena*.

## Cómo encuentra un bloqueo de flujo sus interfaces

Una política de FortiOS necesita una interfaz de origen y otra de destino. DENIS nunca usa `any`: no está verificado que su compilación de FortiOS acepte `any` ahí, así que DENIS busca la interfaz de cada dirección. Primero busca entre las interfaces del FortiGate la red conectada directamente (la más específica) y después consulta la tabla de rutas (`monitor/router/lookup`). Si una interfaz es miembro de una zona, la política nombra la zona. Si DENIS no puede saberlo, o las dos direcciones están detrás de la misma interfaz, rechaza y dice por qué. Un rechazo es una respuesta normal, no un error.

## Qué está verificado

**En un FortiGate 40F real (FortiOS 7.2.3):** bloqueo de dispositivo con relectura, liberación (a mano en 3 s), caducidad tras 5 minutos, ampliación del tiempo, un bloqueo de flujo con relectura y tráfico real detenido (un cliente a una dirección pública en el puerto 443; efecto y liberación inmediatos), finalización de sesiones (aceptada con *System: Read/Write*; un canal SSH activo se cortó en 1 a 2 s), cuarentena mediante el grupo de direcciones de cuarentena (dentro enseguida y releído, acceso web bloqueado, liberado automáticamente tras 5 minutos con el tráfico de vuelta en 1 s) y una limpieza que no dejó nada en el dispositivo. La primera ejecución de laboratorio también superó los rechazos de objetivos protegidos. **No demostrado:** IPv6, HA, modo VDOM, respuestas perdidas, comportamiento ante reinicios y ediciones simultáneas, una retención de 24 horas y ciclos repetidos. Resultado: las cuatro acciones validadas por acción (decisión del propietario, 4.2 y 2026-10-21).

**En las propias pruebas de DENIS, contra un FortiGate simulado:** crear, encontrar por nombre, mover y eliminar la política, los objetos de dirección y el servicio; el movimiento a cuarentena y la restauración; la finalización de sesiones; respuestas perdidas (la acción queda *sin confirmar* y aún se puede liberar); un paso rechazado tras pasos anteriores (compensado, sin dejar nada, o *parcial* y aún liberable); los rechazos por falta de consentimiento expreso y de laboratorio; huérfanos encontrados por etiqueta de propietario y retirados solo cuando la llevan.

Comportamientos que son datos del fabricante no demostrados (marcados como **[verify]** en el código):

* `PUT cmdb/firewall/policy/<id>?action=move&before=<id>` coloca una política al principio, y una política nueva obtiene el siguiente identificador libre. DENIS comprueba la posición tras el movimiento y retira la política si no quedó arriba.
* `GET monitor/router/lookup?destination=<ip>` responde con la interfaz en `results.interface`.
* Los miembros de zona se enumeran en `cmdb/system/zone` como `interface[].interface-name`, y un miembro de zona debe referenciarse a través de su zona.
* Los servicios predefinidos `ALL`, `ALL_TCP`, `ALL_UDP` y `ALL_ICMP` existen.
* FortiOS no conserva un grupo de direcciones sin miembros (así que hace falta un relleno). DENIS no retira su propia entrada si es el único miembro y le dice que añada un relleno.
* `firewall/session/close-multiple` con los parámetros de consulta `saddr` o `daddr` cierra las sesiones de esa dirección.
* Que las sesiones ya abiertas se corten con una nueva política de denegación depende del ajuste global `firewall-session-dirty` (`check-all` de forma predeterminada). DENIS no lo cambia.
* FortiOS compara la dirección de origen original (antes del NAT de origen). Un destino detrás de una IP virtual se compara por la IP virtual.
* Los campos `comments` de política y `comment` de dirección aceptan el marcador de 255 caracteres.

**Qué informa Finalizar sesiones.** DENIS dice lo que respondió FortiOS, y solo eso:

* **Completado** significa que FortiOS *aceptó* la petición (`status: success`) al menos en un sentido y no rechazó
  ninguno (el otro sentido puede no haber tenido nada que cerrar). No es una comprobación independiente de que todas las sesiones
  abiertas terminaran; DENIS no lee después la tabla de sesiones.
* **Completado, nada abierto**: FortiOS respondió en ambos sentidos que ninguna sesión coincidía (solo se lee así una respuesta que lo dice).
  No se cerró nada porque no había nada abierto; el mensaje lo dice, y desde la 4.2 no cuenta
  para el límite horario (antes de la 4.2 se informaba como fallido y contaba).
* **Fallido** con «HTTP 401 o 403»: el token de API es erróneo o ha caducado, el host de confianza no incluye el servidor de
  DENIS o el perfil de administrador carece de *System* de lectura y escritura. «HTTP 424»: el filtro de sesiones faltaba o no se
  aceptó. En ambos casos no se cerró nada.
* **Sin confirmar** cuando FortiOS aceptó un sentido pero no el otro (el mensaje nombra ambos), o no dio una respuesta
  utilizable (sin conexión, un tiempo de espera, un error de servidor sin explicación o un código de éxito sin confirmación): las sesiones
  pueden haberse cerrado o no. Compruébelo en el FortiGate (*Dashboard → FortiView Sessions*, o bien
  `diagnose sys session filter src <ip>` y `diagnose sys session list`).

La misma petición se envía cuando se aplica un *Bloquear dispositivo*; allí su respuesta se registra como una nota en los
pasos de la acción y nunca cambia el resultado del propio bloqueo.

## Límites

* Solo IPv4. FortiOS conserva los objetos IPv6 en puntos de conexión de la API separados que DENIS no usa.
* El tráfico entre dos dispositivos de la misma subred no pasa por el cortafuegos, y ninguna regla en él lo detiene.
* La colocación de políticas es solo el principio de la tabla. No se ofrece otro anclaje.
* Una política de denegación para un flujo en ambos sentidos son dos políticas (`denis-<tag>-<id>` y `denis-<tag>-<id>-r`).
* Un cambio cada vez en un FortiGate (4.1.2): un bloqueo, una liberación o una retirada de huérfano retiene el cortafuegos durante
  toda su ejecución; otro espera hasta dos minutos y después se rechaza sin cambiar nada. Finalizar sesiones no lo
  retiene.

## Dónde está conectado (4.4)

Con **Leer lo que gestiona este cortafuegos (solo lectura)** marcado (está marcado en un conector nuevo; un conector creado antes de la 4.4 permanece desactivado hasta que lo marque), DENIS lee qué unidades FortiAP y FortiSwitch gestiona este FortiGate y los clientes Wi-Fi de sus FortiAP. El mapa dibuja entonces una unidad gestionada bajo el FortiGate, con la interfaz que nombra el FortiGate, en lugar de dejarla flotando, y la página de dispositivo de un cliente Wi-Fi dice en qué FortiAP está, el SSID y la señal. DENIS solo envía peticiones `GET`, con el mismo token de API, dirección, VDOM y ajuste de certificado que el resto de este conector. Basta un perfil de administrador de solo lectura (acceso de lectura a Wireless, Switch controller y System). Cada afirmación sobre FortiOS de abajo lleva una etiqueta:

* **documentado** (comprobado el 2026-11-02): el objeto de configuración de switch `GET /api/v2/cmdb/switch-controller/managed-switch` y sus campos `switch-id`, `name`, `sn` y `fsw-wan1-peer` (la interfaz del FortiGate por la que está conectado el switch), y el sobre de respuesta con `results`. La referencia de respuestas propia de Fortinet para las llamadas de monitorización está detrás de un inicio de sesión de desarrollador de Fortinet que no estaba disponible.
* **mejor estimación** (a partir de informes de campo, **no comprobado**): las llamadas de monitorización `GET /api/v2/monitor/wifi/managed_ap` (`wtp_id`, `name`, `connecting_from`, `connecting_interface`, `mesh_uplink`), `GET /api/v2/monitor/switch-controller/managed-switch/status` (`serial`, `name`, `connecting_from`, `fgt_peer_port_name`, `peer_device_name`, `peer_port_name`) y `GET /api/v2/monitor/wifi/client` (`mac`, `ip`, `ssid`, `wtp_id`, `wtp_name`, `signal`, `vlan`), y que la interfaz de un FortiAP la nombra `connecting_interface`.
* **verificado**: nada todavía. Ningún FortiGate ha respondido estas llamadas para DENIS.

Qué muestra el mapa y qué no:

* Una unidad se dibuja bajo el FortiGate solo cuando la respuesta nombra una interfaz para ella. Un FortiSwitch cuya respuesta nombra otro switch gestionado como su par se dibuja bajo ese switch, con el puerto del par. Un FortiAP que dice estar en un enlace mesh no se dibuja bajo nada (no se nombra su punto de acceso padre).
* La respuesta nombra la interfaz por la que se conecta una unidad, no el cable que hay detrás: un FortiAP enchufado a un FortiSwitch se sigue dibujando bajo el FortiGate hasta que DENIS averigüe el puerto a partir del propio switch: cuando ese FortiSwitch es además uno de los switches que DENIS lee por SNMP, el puerto lo completa la [unión de puertos](../switches.md#unión-de-puertos-el-puerto-de-un-punto-de-acceso-o-switch-que-un-controlador-no-nombró) (la línea dice entonces *port learned from ... by LLDP* o *by the MAC table*); en caso contrario, la línea dice *indicado por el controlador*.
* Los clientes cableados detrás de un FortiSwitch no se leen en esta versión. Si una de las tres listas no se responde, se muestra lo respondido y la lectura cuenta como parcial.
* La dirección de hardware propia del FortiGate no se conoce, así que es la caja del conector en el mapa de la que cuelgan las unidades.

## Credenciales

El token de API se guarda solo en el almacén de secretos cifrado (`nac.fortigate.api_token`) y se envía como `Authorization: Bearer <token>`. Nunca se escribe en el libro, en el registro de auditoría ni en una notificación.

## Instancias existentes

Las instancias de versiones anteriores siguen funcionando y nada cambia para ellas: el mismo grupo de bloqueo, los mismos objetos de dirección (`denis-block-<ip>`), las mismas filas del libro. La antigua solicitud *Bloquear…* se retiró en la 4.7.0 y la antigua *Desbloquear* en la 4.9.0 (ambas responden `410 retired`): DENIS ya no libera un bloqueo que hicieron; libérelo en el dispositivo y después cierre el registro con *Resuelto a mano…* ([Aplicación](../enforcement.md)). Los registros de las acciones nuevas se liberan desde la lista de acciones.

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Nombre del grupo de direcciones de cuarentena (opcional)**: el grupo de direcciones que usted creó para la cuarentena. DENIS mete un dispositivo en él y lo vuelve a sacar, y nada más: lo que puede alcanzar el grupo lo deciden sus propias políticas en el FortiGate. DENIS nunca crea una regla de permiso. Déjelo vacío para desactivar la cuarentena en este FortiGate.
- **Permitir que DENIS cree reglas de denegación en este cortafuegos**: desactivado de forma predeterminada. Cuando está activado, DENIS puede crear una política de denegación por cada bloqueo de flujo en este FortiGate, al principio de la tabla de políticas, llamada denis-... y etiquetada DENIS managed, y eliminarla de nuevo cuando la acción termina. Nunca crea una regla de permiso y nunca usa cualquier interfaz ni cualquier dirección. Una regla de denegación equivocada puede cortar tráfico: actívelo solo si lo acepta.
- **Avisarme cuando cambien partes vigiladas de su configuración (Experimental)**: desactivado de forma predeterminada. Solo lectura: cada 15 minutos DENIS lee la marca `revision` de 16 partes de la configuración (políticas, direcciones, servicios, interfaces, rutas, VPN IPsec, DHCP, usuarios, administradores, ajustes del sistema) con el mismo token de API y dice cuándo cambió una de ellas, nunca qué cambió. No se ve un cambio en ninguna otra parte. Vea [Cambios de configuración](../config-changes.md#fortigate-una-vigilancia-parcial).

## 4.5.0: comprobaciones y liberaciones

* **La VDOM se registra** en el registro de la acción (`vdom`); su liberación y relectura van a esa VDOM incluso después de que cambie
  el ajuste de VDOM del conector. Una acción hecha antes de la 4.5.0 usa el ajuste actual, como antes.
* **Una política de denegación que alguien movió** por debajo de una de permiso, desactivó o editó mantiene la acción activa con un aviso
  («DENIS's policy ... is still on the FortiGate, but no longer on top ...»); la liberación la retira. Solo una política que
  ha desaparecido cierra la acción.
* Una liberación de flujo que no puede eliminar o leer sus objetos de servicio o de dirección los enumera enseguida como dejados atrás.

## 4.10.1: objetos cambiados

* **El objeto de DENIS que sigue en el grupo con otra dirección u otro tipo, o uno de los dos objetos de un bloqueo
  por nombre que se sacó, es una desviación:** la acción sigue abierta con un aviso. Solo la cierra un grupo que no
  contiene ninguno de los objetos de la acción.
* Un bloqueo de flujo que perdió una de sus dos políticas también es una desviación, no «no determinable». También lo es uno cuyos objetos de dirección o
  cuyo servicio ya no contienen las dos direcciones y el puerto.
* **Una copia no se toca.** Una copia de la política de DENIS con otro nombre no se elimina mientras la propia de DENIS esté ahí, ni
  después de que la liberación la haya eliminado. Solo cuando falta el nombre de DENIS se toma la otra por la política renombrada.
* **Un objeto renombrado se encuentra por la marca de DENIS.** Cuando la política o el objeto de dirección que creó
  DENIS se renombró en el FortiGate, la comprobación periódica muestra una desviación y la liberación lo quita con el
  nombre que tiene ahora. Que FortiOS muestre el nombre nuevo en el grupo está documentado, no verificado.

<!-- source-sha256: 15ca4a6d9c364820910c7b0d378134603b9193d33df34dbd2bdbac8625bd5a16 -->
