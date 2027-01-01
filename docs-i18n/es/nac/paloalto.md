# Aplicación: Palo Alto Networks PAN-OS

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/paloalto.md).*

Estado: **Verificado en Palo Alto PA-220, PAN-OS 10.1.14-h9: bloqueo de dispositivo mediante el grupo dinámico, liberación, caducidad automática, ampliación, Finalizar sesiones, cuarentena mediante el grupo dinámico (entrada y salida en unos 10 s), la etiqueta que sobrevive a un reinicio del cortafuegos con un bloqueo activo, bloqueo de un flujo mediante la regla estática y un commit (lento: minutos); no probado: volver a registrar una etiqueta perdida en el hardware, HA, IPv6, el bloqueo por grupo estático de direcciones y el grupo estático de cuarentena.** Un bloqueo por el grupo dinámico cuenta como en vigor solo cuando el grupo del cortafuegos enumera la dirección (`show object dynamic-address-group`); DENIS espera eso durante hasta 20 segundos en total, después termina las sesiones abiertas y muestra la acción como sin confirmar si el grupo nunca enumera la dirección (la etiqueta se queda). A un cortafuegos que rechaza esta lectura no se le vuelve a preguntar: la acción no se confirma, con el texto «DENIS could not read the group membership from this firewall», y la comprobación horaria deja como están solo las filas de ese grupo. La respuesta de la XML API de esta lectura se capturó en el PA-220 (vacía sin un bloqueo, con la dirección bloqueada enumerada durante uno) y las pruebas de DENIS usan esas respuestas; el bloqueo con la espera de la 4.2.1 todavía no se ha ejecutado de principio a fin en el hardware. Se probó Finalizar sesiones: una sesión SSH abierta se cortó y DENIS informó Hecha en 3 segundos. Medido en el banco de pruebas (2026-10-20): *Probar conexión* encontró la coincidencia del grupo dinámico, la regla de denegación la primera y la API User-ID permitida; *Bloquear dispositivo* por el grupo dinámico surtió efecto en 10 segundos (una etiqueta por API, sin commit) y su liberación tardó 8 segundos; *Bloquear una conexión* mediante la regla de denegación estática con un commit funcionó, y su liberación anticipada tardó unos 2,5 minutos (el commit). Las acciones verificadas no llevan la marca *Experimental* y no necesitan ningún ajuste de laboratorio (4.2). Todo lo demás de abajo se construyó a partir de la documentación publicada de la XML API de PAN-OS y se comprobó contra un cortafuegos simulado en las propias pruebas de DENIS, y sigue siendo *Experimental*. Las respuestas de la API User-ID que da el cortafuegos simulado se tomaron del mismo PA-220. Los nombres de los menús de abajo pueden diferir un poco entre versiones de PAN-OS; su primera prueba, como se describe, lo mostrará.

Uso de laboratorio: *Bloquear dispositivo* por el grupo dinámico de direcciones y *Bloquear una conexión* están validados en equipo real y no necesitan ningún ajuste de laboratorio. El bloqueo de host por el grupo estático de direcciones solo se permite mientras un administrador tenga activado *Permitir conectores experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*. Las demás acciones (cuarentena por el grupo estático) necesitan además *Permitir acciones experimentales (uso de laboratorio)*. Liberar una acción y retirar lo que DENIS creó siempre funciona.

## Configuración rápida sin commits (recomendada, 4.2)

DENIS bloquea un dispositivo registrando **su propia etiqueta** para la dirección del dispositivo mediante la **XML API User-ID** de PAN-OS
(`type=user-id`). Un **grupo de direcciones dinámico** que usted crea una vez, cuya única coincidencia es esa etiqueta, recoge la dirección
enseguida, y **su regla de denegación** que usa el grupo hace el bloqueo. Nada entra en la configuración candidata, así que
**no hay commit** para un bloqueo ni para una liberación: el tiempo hasta bloquear son segundos, no los minutos que tarda un commit en un PA-220. Es
el método predeterminado de *Bloquear dispositivo* y *Cuarentena* allí donde está configurado; el grupo estático de direcciones (más abajo) queda como la
alternativa que usted elige expresamente.

**Las etiquetas de DENIS son suyas.** Cada instalación de DENIS usa `denis-blocked-<id>` y `denis-quarantine-<id>`, donde `<id>` es
la etiqueta de propietario de seis caracteres de la instalación; el formulario del conector rellena los nombres al guardar, y *Probar conexión*
los muestra. DENIS guarda en el registro de cada acción exactamente qué dirección y etiqueta registró, lee la lista de
direcciones registradas del cortafuegos antes de cada registro y cada retirada, y **nunca registra ni retira una etiqueta de la que no tenga registro**:
si una dirección ya lleva la etiqueta de DENIS sin una acción de DENIS, el bloqueo se rechaza con la orden para verlo en el
cortafuegos, y DENIS nunca se apropia de ella.

1. *Objects → Tags → Add*: `denis-blocked-<id>` (y `denis-quarantine-<id>` si usa cuarentena). Use los nombres exactos que muestra el
   formulario del conector de DENIS después de guardarlo una vez (paso 7). Todavía no se ha comprobado si el grupo dinámico necesita el objeto de etiqueta o acepta un
   nombre tecleado; el objeto de etiqueta no cuesta nada y permite seleccionarlo.
2. *Objects → Address Groups → Add*: nombre `DENIS-DYN-BLOCK`, *Type* **Dynamic**, *Add Match Criteria* `denis-blocked-<id>`:
   la coincidencia dice `'denis-blocked-<id>'`, y no hay nada más en ella. DENIS rechaza un grupo cuya coincidencia sea algo más
   (por ejemplo `'denis-blocked-<id>' or 'x'`), porque entonces su regla de denegación bloquearía también otras direcciones.
3. *Policies → Security → Add*, y después muévala **arriba del todo**: `DENIS-DYN-BLOCK-deny`, zona de origen su zona interior (o cualquiera),
   dirección de origen `DENIS-DYN-BLOCK`, destino any, application any, service any, acción **Drop**, registrar al final de la sesión.
   Opcionalmente una segunda regla con `DENIS-DYN-BLOCK` como destino. DENIS comprueba antes de cada bloqueo, y cada minuto
   mientras hay un bloqueo activo, que una regla de denegación activada descarta **todo** lo del grupo y que **ninguna regla de permiso activada
   está por encima**. Solo cuenta una regla con el grupo como origen, con destino, application y service `any`,
   zona de origen y de destino `any`, sin origen o destino negados, sin horario y sin source user, categoría de URL ni
   perfil HIP distintos de `any`: una regla que descarta solo parte del tráfico (una zona, `application-default`, una aplicación,
   solo de noche) o solo el tráfico *hacia* el grupo no demuestra el bloqueo, y DENIS rechaza con «No enabled deny rule
   uses ...».
4. Cuarentena (opcional): un grupo dinámico `DENIS-DYN-QUARANTINE` con la coincidencia `'denis-quarantine-<id>'`, y **sus propias**
   reglas para él: reglas de permiso para lo que necesita un dispositivo en cuarentena (DHCP, DNS, NTP, el servidor de remediación), y **debajo de ellas
   una regla de denegación para el resto**: origen `DENIS-DYN-QUARANTINE`, destino any, zonas any, application any, **service any
   (no `application-default`)**, acción Drop. DENIS nunca crea una regla de permiso. Desde la 4.3 comprueba (en *Probar conexión*,
   antes de cada cuarentena y cada minuto mientras hay una activa) que una regla de denegación así descarta **todo lo demás** del
   grupo, con la misma prueba que la regla de denegación del bloqueo. Una regla de denegación con service `application-default` descarta solo los
   puertos predeterminados de las aplicaciones y deja salir a un dispositivo en cuarentena por cualquier otro puerto (visto en el laboratorio del propietario,
   2026-10-21): DENIS la rechaza y dice que service y application deben ser `any`. Sus reglas de permiso para el grupo
   por encima de la regla de denegación se enumeran en *Probar conexión* como «allowed out of quarantine: rule ... (applications ...;
   services ...)», a título informativo. Una regla de permiso activada por encima de la regla de denegación que **no** nombre el grupo (por
   ejemplo una regla de LAN a Internet con origen any) puede dejar salir a un dispositivo en cuarentena, y se rechaza como en el bloqueo.
   Una cuarentena activa cuya regla de denegación ya no pasa se muestra como *sin confirmar* en la siguiente comprobación.
5. *Device → Admin Roles → Add* `denis-api-dag`: XML API **User-ID Agent** (registrar y retirar etiquetas), **Operational
   Requests** (la lista de direcciones registradas, finalizar sesiones, el modelo y el tiempo en marcha del cortafuegos) y **Configuration**
   (DENIS lee el grupo y las reglas de seguridad; no escribe configuración con estos métodos). Añada **Commit** solo si
   usa además el grupo estático o los bloqueos de flujo. Web UI y REST API desactivadas, Command Line None. *Device → Administrators*: la cuenta
   de DENIS con ese rol. Todavía no se ha comprobado si *User-ID Agent* solo basta para las escrituras de etiquetas.
6. **Haga un commit una vez.** Es el único commit que necesita el método.
7. En DENIS (*Red → Equipos → + Añadir un conector… → Palo Alto Networks PAN-OS*): **Nombre del grupo de direcciones dinámico de bloqueo (sin commit, recomendado)**
   `DENIS-DYN-BLOCK`; deje **Etiqueta de bloqueo (propia de DENIS)** vacía y guarde: DENIS rellena `denis-blocked-<id>`. Use ese nombre en los pasos 1 y 2.
   Opcionalmente el par de cuarentena. El **Nombre del grupo de direcciones de bloqueo** estático es ahora opcional. Pulse **Probar conexión**: debe
   decir que se encontró el grupo dinámico con la coincidencia correcta, que la regla de denegación es la primera y que la API User-ID está
   permitida. Para demostrar lo último registra la etiqueta de sonda propia de DENIS `denis-probe-<id>` para `192.0.2.255` (una dirección de
   documentación que nunca se enruta, sin coincidencia con ningún grupo) y la retira de nuevo; no se escribe nada más. Esto funciona también con
   la aplicación apagada, para que pueda probar antes de encenderla; no se hace mientras DENIS instala una actualización
   ni en un nodo de clúster que no sea el líder, y la prueba dice entonces que el permiso User-ID no se probó ahora.
8. Comprobación por la CLI después: `show object registered-ip all` no enumera nada de DENIS. Tras un bloqueo enumera la dirección con
   `denis-blocked-<id>`, y `debug object registered-ip show tag-source ip <address> tag all` muestra la XML API como origen.

Equivalente en la CLI de los pasos 2 y 3 (modo configure; compruebe la sintaxis en su versión):
```
set tag denis-blocked-<id>
set address-group DENIS-DYN-BLOCK dynamic filter "'denis-blocked-<id>'"
set rulebase security rules DENIS-DYN-BLOCK-deny from any to any source DENIS-DYN-BLOCK destination any application any service any action drop log-end yes
move rulebase security rules DENIS-DYN-BLOCK-deny top
commit
```

**Qué hace un bloqueo por el grupo dinámico.** DENIS lee la configuración y las etiquetas de la dirección, registra su etiqueta para la
dirección (una llamada, sin commit), espera hasta que el grupo dinámico enumera la dirección (`show object dynamic-address-group`,
cada segundo durante hasta 20 segundos) y solo entonces termina las sesiones abiertas del dispositivo (`clear session`), porque un cambio de
un grupo dinámico puede no terminar las sesiones ya abiertas, y una sesión abierta antes de que el grupo tenga la dirección
seguiría permitida. La acción cuenta como *aplicada* solo cuando DENIS ha releído la etiqueta del cortafuegos, el grupo enumera
la dirección y la configuración sigue valiendo. Si el grupo no enumera la dirección a tiempo, la acción queda *sin confirmar* (la
etiqueta se queda, las sesiones se terminan una vez, y la siguiente comprobación la confirma cuando el grupo se haya puesto al día; esa comprobación termina antes las sesiones abiertas una vez más, y desde la 4.6.0 lo hace solo mientras la aplicación está encendida, DENIS no se está actualizando y este nodo es el líder: en caso contrario la acción sigue *sin confirmar* hasta una comprobación posterior). Una liberación retira exactamente las etiquetas del registro de la acción que el cortafuegos
todavía enumera y después relee. Una respuesta perdida deja la acción *sin confirmar*; **Comprobar ahora** o una liberación la resuelve (ambas
llamadas se pueden repetir con seguridad). Una liberación, una comprobación y un nuevo registro leen y escriben en el vsys en el que se hizo el bloqueo
(su registro dice cuál), y toda lectura de las direcciones registradas nombra ese vsys.

**Reinicios.** Las etiquetas registradas mediante la API User-ID son datos de ejecución, no configuración. En un PA-220 con PAN-OS
10.1.14-h9 una etiqueta registrada seguía ahí tras un commit y tras un reinicio completo; no se han probado otros modelos y versiones, una conmutación
por error de HA ni un reinicio del plano de datos. Por eso DENIS comprueba el cortafuegos con regularidad y tras cada reinicio que
ve. Si falta la etiqueta de un bloqueo, DENIS muestra la acción como sin confirmar y, tras un reinicio, vuelve a registrar la etiqueta cuando sus ajustes
lo permiten.

**Límites.** Las direcciones registradas de un cortafuegos las comparten todos los orígenes (vigilancia de VM, Panorama, otras
integraciones). Un PA-220 y un PA-820 admiten 1.000, un PA-850 2.500, un PA-3200 200.000 (cifras de Palo Alto). DENIS rechaza un
nuevo bloqueo cuando el cortafuegos está al 95 por ciento del límite de su modelo, y cuando el propio DENIS ya tiene *Como máximo este número de
direcciones registradas* (200 de forma predeterminada). Ambos se comprueban en el plan y de nuevo justo antes del registro, mientras DENIS retiene
el cerrojo de etiquetas del cortafuegos, y la parte de DENIS se cuenta además en la misma transacción de base de datos que registra la acción, de modo
que dos bloqueos aplicados en el mismo momento no pueden pasar juntos los límites. Todos los conectores de DENIS de la misma dirección de cortafuegos
y vsys cuentan como uno: sus bloqueos son de DENIS unos para otros, nunca ajenos, nunca huérfanos. Solo IPv4. Un bloqueo de flujo (un origen, un destino, un puerto) sigue necesitando una regla y
un commit: un grupo dinámico es un conjunto de direcciones y no puede expresar un solo flujo. **Bloquear una conexión, y todo método que
haga commit (los grupos estáticos de bloqueo y de cuarentena), dice en su tarjeta del diálogo Responder y en el diálogo del plan que necesita un
commit y tarda minutos en un PA-220, y remite a *Bloquear dispositivo* con el grupo dinámico (sin commit, segundos) para una contención
rápida (4.2).** Desde la 4.11.0, *Bloquear conexión* lleva «(commit, puede tardar minutos)» en su nombre, como los demás. La
liberación de una acción así también necesita un commit y tarda lo mismo; el diálogo de liberación y la lista de respuestas activas lo
dicen mientras la acción se aplica o se retira.

**Riesgo residual.** Una etiqueta es un nombre: cualquiera con la API puede registrar o retirar `denis-blocked-<id>`. DENIS lo nota en su
siguiente comprobación y nunca retira una etiqueta que no registró. Cuando DENIS encuentra de nuevo ahí su etiqueta perdida puesta por otra persona, la
acción lo dice: sigue *sin confirmar*, nunca la confirma esa etiqueta y su liberación no retira nada. Un registro se
ofrece como un resto de DENIS (un huérfano) solo cuando el registro de una acción terminada se llevó a cabo y ninguna liberación de esa acción
retiró después la etiqueta; una etiqueta que aparece tras la propia liberación de DENIS, o para una acción que falló, no es de DENIS.
Dos conectores de un par HA con direcciones distintas no se reconocen como un solo cortafuegos.

**El método predeterminado.** Cuando está configurado el grupo dinámico, *Bloquear dispositivo* y *Cuarentena* lo preseleccionan en el diálogo Responder,
Autopilot y Protect Me lo usan, y `denis nac selftest` lo prueba. El grupo estático se ofrece en segundo lugar, etiquetado «(commit,
puede tardar minutos)», y se usa automáticamente solo en una instancia que no tenga grupo dinámico. Nunca es una alternativa silenciosa:
un bloqueo fallido por el grupo dinámico se informa, y usted elige la vía estática. Una liberación siempre usa el
método con el que se hizo la acción.

**DENIS comprueba cada minuto (y tras un reinicio).** Una acción activa en la base de datos de DENIS no es prueba de un bloqueo. Cada
minuto, y enseguida cuando el tiempo en marcha del cortafuegos muestra un reinicio, DENIS lee las direcciones registradas del cortafuegos en busca de sus
etiquetas y vuelve a comprobar la configuración del grupo. Todo presente: la acción muestra cuándo se verificó por última vez. Falta una etiqueta, o cambió el
grupo o su regla de denegación: la acción se muestra enseguida como *sin confirmar*, se escribe en el registro de auditoría y se notifica. Con
*Volver a registrar una etiqueta que el firewall perdió* (activado de forma predeterminada), DENIS vuelve entonces a registrar una etiqueta perdida con un reinicio del cortafuegos, como máximo tres
veces por acción y por hora, solo mientras todas las comprobaciones de seguridad de un bloqueo nuevo sigan permitiendo el dispositivo (interruptor de emergencia, interruptores
de laboratorio, direcciones protegidas, «No tocar»), y solo una relectura que muestre la etiqueta vuelve a dar la acción por aplicada. No
cuenta para el límite horario (es la misma acción). Desde la 4.6.0 además espera mientras DENIS instala una actualización
y hasta que la nueva versión se confirma (unos minutos): la acción sigue *sin confirmar* con ese motivo, y la siguiente
comprobación tras la confirmación registra la etiqueta. El interruptor de aplicación y el liderazgo de este nodo se vuelven a preguntar justo
antes del registro. Una
configuración cambiada DENIS nunca la «repara»: corrija el grupo o la regla, y la siguiente comprobación confirma la acción. Cuando
no se puede leer el cortafuegos (tampoco sus reglas de seguridad, por ejemplo sin el permiso Configuration), o DENIS no puede usar
el conector (un conector eliminado, una dirección que la política de salida rechaza, sin clave de API), no cambia nada y la acción
muestra que DENIS no pudo verificar, con la hora de su última prueba. Justo antes de un nuevo registro DENIS vuelve a leer la
acción: una que entretanto se liberó, caducó o cambió no se vuelve a registrar. Un resultado sin cambios se escribe en la acción como
máximo cada diez minutos, y un nuevo registro omitido se escribe en el registro de auditoría cuando su motivo es nuevo, y como máximo cada hora
en caso contrario.

**Para terminar un bloqueo, libérelo en DENIS.** DENIS vuelve a registrar una etiqueta que falta solo cuando el cortafuegos se reinició después de que
DENIS la viera allí por última vez. Sin un reinicio, o cuando DENIS no puede leer cuánto tiempo lleva en marcha el cortafuegos, alguien puede
haber dado de baja la etiqueta a propósito: DENIS la deja así, muestra la acción como *sin confirmar* con ese motivo y le avisa (4.10.1; antes
volvía a registrarla en ambos casos). Libere la acción o planifique de nuevo el bloqueo.

**El tiempo de expiración propio del cortafuegos (4.3, activación expresa, Experimental).** Una etiqueta registrada sin tiempo de expiración se queda hasta que
se retira («never expire» en `show object registered-ip`): si DENIS no está en marcha cuando termina un bloqueo, el bloqueo se queda hasta que
DENIS vuelva (entonces el trabajo de caducidad libera todas las acciones vencidas en aproximadamente medio minuto desde su arranque, y la
notificación dice «released N min late» cuando terminó más de 90 segundos después de su final). Con *Dejar que el cortafuegos quite por sí mismo
una etiqueta con límite de tiempo (experimental)* activado en el conector, un bloqueo o una cuarentena por un grupo dinámico **que
tenga un final** registra la etiqueta de DENIS con el tiempo de expiración propio de PAN-OS (`<member timeout="...">`): la duración más 15 minutos. DENIS
sigue liberando la acción él mismo a su final y su registro sigue siendo lo que cuenta; el cortafuegos quita la etiqueta por sí solo únicamente
cuando DENIS no pudo. Detalles:

* Desactivado de forma predeterminada, y desactivado en los conectores guardados antes de la 4.3. El diálogo del plan dice cuándo un bloqueo llevará el tiempo de expiración, y
  el registro de la acción y sus pasos lo dicen («timeout N s»).
* Una acción permanente nunca recibe un tiempo de expiración. Tampoco una de más de 30 días menos 15 minutos: PAN-OS acepta como máximo 30
  días, y un tiempo más corto terminaría el bloqueo antes del final de DENIS.
* **Ampliar** lo renueva: antes de que DENIS mueva el final en su registro, lee las direcciones registradas del cortafuegos (la etiqueta
  debe estar y ser el registro de DENIS), vuelve a registrar la etiqueta con el nuevo tiempo de expiración (un segundo registro sustituye
  al tiempo: observado en un PA-220, vea más abajo) y relee la etiqueta. Si eso se rechaza, o la respuesta se pierde, la
  ampliación se rechaza y la acción conserva su antiguo final («The end was not moved»). Una acción cuya etiqueta lleva un tiempo de expiración
  no se puede hacer permanente ni ampliar más allá de 30 días desde ahora (el tiempo de expiración no se puede quitar): libérela y
  bloquee de nuevo.
* **La ampliación vuelve a preguntar por su propia operación (4.5.3).** La ampliación lleva la entrada del diario para la que se inició y la
  generación de reclamación de la acción. Tras la espera de las demás escrituras del cortafuegos y tras la lectura de las direcciones registradas, y justo
  antes de la petición de registro, DENIS comprueba que la entrada siga siendo la ampliación abierta de esta acción y la reclamación no haya cambiado; si
  una entrada se resolvió o se sustituyó (un segundo nodo, una nueva ampliación) o una liberación reclamó la acción, no se envía nada. Una petición
  que ya había salido no se puede retirar: la respuesta dice entonces que el cortafuegos aceptó el nuevo tiempo mientras la acción siguió
  adelante, DENIS conserva el final anterior y libera la dirección entonces. El cortafuegos simulado retiene una petición entre «aplicada»
  y «respondida» en las pruebas para esto; no se ha ejecutado en el hardware.
* Un nuevo registro de una etiqueta perdida (la comprobación del minuto) lleva un tiempo de expiración por el tiempo que queda, con las mismas reglas.
* Una caducidad que encuentra la etiqueta ya desaparecida (saltó el tiempo, un reinicio) es una liberación normal: no queda nada que retirar,
  y la relectura lo confirma.
* Qué está probado: en un PA-220 con PAN-OS 10.1.14-h9 (datos D4 F6/F7, 2026-10-19) una etiqueta registrada con un tiempo de expiración de 120
  segundos había desaparecido tras 130 segundos, y volver a registrar la misma etiqueta con un tiempo de 600 la mantuvo más allá del primer
  tiempo. La lista de direcciones registradas no muestra el tiempo restante, así que DENIS no puede releer un tiempo de expiración, solo que la etiqueta
  está ahí. La vía propia de DENIS (registrar con el tiempo de expiración, ampliar, un DENIS parado durante un bloqueo corto) se ha comprobado contra
  el cortafuegos simulado únicamente, y es **Experimental** hasta que se haya ejecutado en el cortafuegos; la tabla de validados no
  cambia por ello. Prueba de laboratorio pendiente: parar DENIS durante un bloqueo de 5 minutos y ver desaparecer la etiqueta unos 15 minutos después del final;
  ampliar un bloqueo con tiempo y ver que la etiqueta sigue más allá del antiguo final.

**Medir el tiempo real hasta bloquear.** El tiempo que cuenta es desde el clic en *Aplicar* hasta que se detiene el tráfico del dispositivo,
no la respuesta de la API. DENIS registra el momento en que llegó la petición de aplicación como primer paso de la acción («apply received», en
milisegundos del servidor). Ejecute `denis nac probe-listen --listen 0.0.0.0:8099 --log probe.tsv` en el servidor de DENIS mientras el cliente de prueba
llama a `http://<denis>:8099/probe?seq=<n>` unas cuantas veces por segundo (un pequeño bucle con `curl` y una pausa de 0,2 segundos, o un
bucle con `curl.exe` en Windows): cada línea de `probe.tsv` es `server_ms`, la dirección de origen y el número de secuencia, con el
mismo reloj. El tiempo hasta bloquear es la última petición de la sonda menos «apply received»; el tiempo hasta que vuelve el flujo tras una liberación es la
primera petición de la sonda tras el inicio de la liberación. `denis nac selftest` mide lo mismo desde el inicio de su propia aplicación
(`--method address_group` ejecuta la vía estática en la misma instancia para comparar).

## Configuración rápida con el grupo estático de direcciones (alternativa, unos 20 minutos, más los commits)

**Qué debe estar en el camino del tráfico.** El cortafuegos debe **enrutar o conmutar el tráfico que quiere detener** (el dispositivo está
detrás de una de sus interfaces y habla a través de él). La XML API no puede detener el tráfico que no pasa por el cortafuegos, y
dos dispositivos de la misma subred en un lado de él nunca se lo encuentran. DENIS llega a la dirección de gestión del cortafuegos por HTTPS
desde el servidor de DENIS.

**Dos cosas que saber primero.** Todo cambio va a la configuración *candidata* y cuenta solo tras un **commit**, que
tarda de unos segundos a varios minutos en un PA-220; por eso un bloqueo tarda notablemente más que en otros dispositivos. Y un commit
normal publica los cambios pendientes de *todo el mundo*, así que DENIS hace commit solo de los cambios de su propia cuenta de administrador (el
*ámbito del commit*, paso 3).

1. **Objetos hechos a mano y la regla de denegación** (una vez; DENIS nunca los crea). En la interfaz web:
   * *Objects → Addresses*: `denis-placeholder`, tipo IP Netmask, `192.0.2.255/32` (una dirección de documentación que nunca se
     enruta). Un grupo estático necesita al menos un miembro.
   * *Objects → Address Groups*: `DENIS-BLOCK`, tipo **Static**, miembro `denis-placeholder`. DENIS rechaza un grupo dinámico
     o un grupo sin miembro estático.
   * *Policies → Security*, **arriba del todo**: `DENIS-BLOCK-deny`, zona de origen su zona interior, dirección de origen `DENIS-BLOCK`,
     zona de destino any, dirección de destino any, application any, service any, acción **Drop** (o Deny), registrar al final de
     la sesión. Por debajo de sus reglas propias que permiten tráfico, esta regla no haría nada, así que debe ser la primera.
   * Commit.
2. **La cuenta de la API.** *Device → Admin Roles → Add* `denis-api-role`: en *XML API* active **Configuration**, **Operational
   Requests** y **Commit**; deje desactivados **Commit for other admins**, Report, Log, Import y Export; *Web UI* todo desactivado; *Command
   Line* None; *REST API* todo desactivado. *Device → Administrators → Add* `denis-api`: *Role Based*, perfil `denis-api-role`, una contraseña
   larga y aleatoria. En *Device → Setup → Interfaces → Management* (o la interfaz que use) añada el servidor de DENIS a
   *Permitted IP Addresses*; la lista se aplica a todos los administradores, así que mantenga en ella sus propias direcciones. Commit.
3. **La clave de API.** Créela con un POST que lee la contraseña de la entrada estándar, para que no quede en una URL, ni en el historial de su shell,
   ni en la lista de procesos en marcha. `fw.pem` es el certificado de la interfaz de gestión del cortafuegos, o de la CA que lo firmó
   (expórtelo en *Device → Certificate Management → Certificates*):
   ```
   read -rs PW
   printf '%s' "$PW" | curl -s --cacert fw.pem -X POST 'https://<firewall address>/api/?type=keygen' \
        --data-urlencode 'user=denis-api' --data-urlencode 'password@-'
   unset PW
   ```
   La respuesta lleva `<key>...</key>`. Péguela directamente en DENIS (paso 4); no la guarde en ningún otro sitio. DENIS la envía en
   la cabecera `X-PAN-KEY` y usa solo la XML API. (No se salte la comprobación del certificado
   con `-k`: la contraseña iría a quienquiera que responda.)
4. **En DENIS:** *Red → Equipos → + Añadir un conector…* → *Palo Alto Networks PAN-OS*: **URL base**
   `https://<firewall address>`, **vsys** (`vsys1` salvo que use otro), **Nombre del grupo de direcciones de bloqueo**
   `DENIS-BLOCK`, **Clave de API**, **No bloquear nunca estas direcciones IP** (las direcciones propias del
   cortafuegos, la puerta de enlace y DENIS), **Limitar los commits solo a este administrador (opcional)** `denis-api`
   (configúrelo siempre; un bloqueo de flujo se niega a ejecutarse sin él), **Nombre del grupo de direcciones de
   cuarentena (opcional)** (vacío salvo que haya construido ese grupo) y **Verificar el certificado TLS** (haga el
   certificado de confianza, o pegue uno autofirmado como PEM en **Certificado fijado**; desmárquelo solo en un
   laboratorio). Pulse **Probar conexión**: lee y no escribe nada, y *Commit → Preview Changes* debe seguir vacío.
5. **Ajustes → Política de respuesta:** marque *Permitir que los administradores bloqueen dispositivos desde DENIS*. El bloqueo por el grupo
   estático de direcciones (la primera prueba de este paso) necesita además *Permitir conectores experimentales (uso de laboratorio)*;
   la cuarentena por el grupo estático necesita además *Permitir acciones experimentales (uso de laboratorio)*. El bloqueo de flujo, la finalización
   de sesiones, la cuarentena por el grupo dinámico y el bloqueo por el grupo dinámico están validados y no necesitan
   ninguno.
6. **Primera prueba, en un dispositivo inofensivo:** *Responder → Bloquear dispositivo* durante **5 minutos** en un cliente de prueba detrás del cortafuegos.
   Cuente con una espera de hasta unos minutos mientras se ejecuta el trabajo de commit (DENIS muestra cuánto tardó en los pasos de la acción; *Monitor →
   Tasks* muestra el trabajo). Entonces el cliente pierde su conexión, `DENIS-BLOCK` contiene un objeto `denis-<tag>-<id>` cuya
   descripción empieza por `DENIS managed; owner`, y al final del tiempo (o al **Liberar**) el objeto se elimina,
   se hace commit y se relee. Después, *Commit → Preview Changes* debe estar vacío.

**Qué hace cada acción y cómo se verifica.** *Bloquear dispositivo* y *Cuarentena* añaden y quitan un objeto de dirección en el
grupo, cada uno con un commit; la acción cuenta como aplicada solo cuando DENIS ha releído la configuración **en ejecución** y ha encontrado
el cambio. *Bloquear flujo* escribe una regla de seguridad de denegación arriba de la base de reglas (y sus objetos de dirección y servicio) con
un commit parcial de `denis-api`. *Finalizar sesiones* ejecuta `clear session` para la dirección y no cambia ninguna configuración. **Ampliar**
añade tiempo a lo que queda o fija un nuevo final a partir de ahora ([cómo](../enforcement.md#respuestas-activas)), y necesita su contraseña. Un commit que sigue en marcha cuando DENIS deja
de esperar deja la acción *sin confirmar*; **Comprobar ahora** o una liberación la resuelve. Cuando el cortafuegos responde a un commit con
«nothing to commit», DENIS vuelve a leer la configuración en ejecución antes de dar el cambio por publicado (4.6.1): si la configuración en
ejecución no muestra el cambio de DENIS (por ejemplo un commit parcial para un administrador bajo el que no figura el
cambio), no se publicó nada, DENIS deshace sus propias ediciones en la configuración candidata y el bloqueo falla o la liberación
sigue abierta; si no puede leer la configuración en ejecución, la acción queda *sin confirmar*.

**Si algo falla**

* *Un rechazo porque otro administrador tiene cambios esperando:* sin el ámbito del commit DENIS rechaza un commit completo que
  publicaría el trabajo de otra persona. Configure el ámbito, o bien haga commit o revierta antes los cambios pendientes.
* *Errores de autenticación o de permisos:* la clave de API pertenece a la cuenta de *Limitar los commits solo a este administrador*; el
  rol necesita XML API Configuration, Operational Requests y Commit; el servidor de DENIS debe estar en las direcciones IP permitidas.
* *«El grupo no tiene ningún miembro estático»:* falta el relleno, o el grupo es dinámico.
* *El bloqueo está aplicado en DENIS pero el tráfico sigue fluyendo:* `DENIS-BLOCK-deny` no es la primera de la base de reglas, o una
  pre-rule de Panorama permite el tráfico (DENIS no puede ver las reglas de Panorama), o «rematch all sessions on config policy change» está desactivado,
  de modo que las sesiones abiertas continúan hasta que terminan (use **Finalizar sesiones**).
* *Un commit atascado o fallido:* *Monitor → Tasks* muestra el trabajo. DENIS retira sus propias ediciones candidatas cuando un commit falla.

## Qué puede hacer DENIS en PAN-OS

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Bloquear dispositivo** (grupo dinámico, el predeterminado cuando está configurado) | La etiqueta `denis-blocked-<id>` de DENIS para la dirección del dispositivo, mediante la API User-ID. Sin commit. Termina las sesiones abiertas del dispositivo. | Nunca crea ni edita el grupo dinámico ni la regla de denegación, nunca registra ni retira otra etiqueta y nunca se apropia de una etiqueta que ya estaba. |
| **Cuarentena** (grupo dinámico de cuarentena, el predeterminado cuando está configurado) | La etiqueta `denis-quarantine-<id>` de DENIS para la dirección del dispositivo. Sin commit. | Nunca crea una regla de permiso. Lo que puede alcanzar un dispositivo en cuarentena lo deciden sus propias reglas para ese grupo. |
| **Bloquear dispositivo** (grupo de direcciones) | Un objeto de dirección para el dispositivo, añadido al grupo estático de direcciones que usted creó para los bloqueos, y después un commit. Termina las sesiones abiertas del dispositivo. | Nunca crea ni edita la regla de denegación que usa el grupo. |
| **Cuarentena** (grupo de cuarentena) | Lo mismo, en un segundo grupo estático de direcciones que usted creó para la cuarentena. | Nunca crea una regla de permiso y nunca edita sus reglas. Lo que puede alcanzar un dispositivo en cuarentena lo deciden sus propias reglas de seguridad para ese grupo (DHCP, DNS, NTP, un servidor de remediación). DENIS no las comprueba. |
| **Bloquear flujo** (regla de denegación) | Una regla de seguridad de denegación `denis-<tag>-<id>` para exactamente un host de origen, un host de destino, protocolo y puerto, colocada arriba de la base de reglas de seguridad y comprobada allí, más objetos de dirección de un solo host (y un objeto de servicio cuando se da un protocolo o puerto) con nombres derivados de ella, y después un commit. | Solo con el interruptor por instancia *Permitir que DENIS cree reglas de denegación en este cortafuegos*, y solo con el commit limitado a un administrador. Solo denegación: ningún camino del código construye una regla de permiso. Nunca una red, un nombre ni una dirección que no sean los dos hosts. |
| **Finalizar sesiones** (borrado de sesiones) | `clear session all filter source <ip>` y `... filter destination <ip>`: como máximo dos llamadas, nunca una llamada sin filtro. | No se puede deshacer. El dispositivo puede abrir sesiones nuevas enseguida. No cambia la configuración y no necesita commit. **Completado** cuando PAN-OS aceptó las dos llamadas (no es una comprobación independiente de que todas las sesiones terminaran). Cuando aceptó solo una, la acción queda *sin confirmar* y dice que algunas sesiones pueden seguir abiertas (4.10.1). **Fallido** cuando rechazó las dos: no se cerró nada, y DENIS no lee un rechazo como «ninguna sesión abierta». **Sin confirmar** cuando no llegó ninguna respuesta utilizable. |
| Desactivar puerto | No disponible: un cortafuegos no tiene ningún puerto de acceso que DENIS pueda apagar. | |

Cada objeto que DENIS crea lleva `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` en su descripción. El texto que usted escribió como motivo nunca se envía al cortafuegos. DENIS solo elimina objetos que llevan su propia etiqueta de propietario. Un objeto con un nombre al estilo de DENIS que no lleve la etiqueta nunca se toca, y la acción se rechaza.

## Bloquear dominio (4.5, Experimental)

Etiquetas de evidencia de esta sección: **documentado** (en las páginas publicadas del fabricante), **mejor estimación** (del producto o del código de otras personas, no comprobado en una página publicada), **verificado** (probado en equipo real, con la fecha). **Nada de esta sección está verificado**; se construyó y probó solo contra el dispositivo simulado de DENIS, así que la acción es Experimental y necesita los dos interruptores de laboratorio.

**Qué escribe DENIS** (método `url_category`): una **categoría de URL personalizada** `denis-<tag>-<id>` de tipo URL List con la entrada `name/` (y con *y lo de debajo* además `*.name/`), o, para una dirección de HTTP en claro con ruta, `name/path` y `name/path/*` (mejor estimación, a partir de las reglas de patrones de categorías de URL de PAN-OS, no comprobado en un cortafuegos: una entrada sin la `/` final también coincide con nombres más largos como `name.au`, y `*.name` es como PAN-OS escribe los nombres de debajo; una dirección web con consulta, o con `*` o `^` en la ruta, se rechaza porque PAN-OS lee esos caracteres como patrones), con una descripción que lleva `DENIS managed; owner <tag>; ...`, y una **regla de seguridad de denegación** `denis-<tag>-<id>` (de zona any a zona any, cualquier origen y destino, esa categoría, acción deny, registrar al final de la sesión) movida **arriba del todo** de la base de reglas y comprobada allí, y después un commit. La liberación elimina la regla y la categoría y hace commit. Necesita *Permitir que DENIS cree reglas de denegación* y el **commit limitado a un administrador**, exactamente como el bloqueo de flujo, y sigue las mismas reglas de commit y de reversión (DENIS deshace sus propias ediciones candidatas cuando un paso falla).

**Qué hace:** todos los dispositivos detrás de este cortafuegos quedan impedidos de llegar al nombre. Una dirección de HTTP en claro con ruta (`http://example.com/a/b`) se convierte en las entradas `example.com/a/b` y `example.com/a/b/*` (mejor estimación); una ruta HTTPS nunca se bloquea.

**Qué no hace:** PAN-OS ve el nombre en la cabecera HTTP Host o en el nombre de servidor de TLS; un nombre de servidor cifrado (ECH) o una conexión por dirección no coinciden. Las pre-rules de Panorama se evalúan antes. **Desconocido:** si una categoría de URL personalizada en una regla de seguridad necesita una licencia de URL Filtering en el cortafuegos (mejor estimación: no, por confirmar en un dispositivo). Necesita un commit, así que minutos en un cortafuegos pequeño.

**Qué probamos:** el cortafuegos simulado de las pruebas de DENIS (crear, releer de la configuración en ejecución, liberar, retirada de huérfanos, una categoría o regla ajena con el nombre rechazada). Nada en un PAN-OS real.

## El modelo de commit y por qué importa aquí

Un cambio hecho mediante la XML API cae en la configuración *candidata* y no hace nada hasta que un commit lo publica. Un commit normal publica **todo lo que está pendiente, incluidas las ediciones sin terminar de otros administradores.** Por eso DENIS trata el commit como la parte más importante de cada acción:

* **Limite el ámbito del commit.** En *Limitar los commits solo a este administrador* escriba la cuenta de PAN-OS a la que pertenece la clave de API de DENIS. Todo commit que hace DENIS es entonces un commit parcial de los cambios propios de esa cuenta. Un bloqueo de flujo (escribe una regla) **se niega a ejecutarse sin ello**.
* **Sin el ámbito**, el bloqueo de dispositivo y la cuarentena siguen funcionando, el plan dice que un commit completo publica todo lo pendiente, y DENIS **rechaza** cuando puede ver que otro administrador tiene cambios esperando (`show config list changes`, **[verify]**). Las ediciones de la cuenta propia de DENIS que un commit anterior no publicó aparecen igual y retienen los bloqueos nuevos. No retienen la liberación de la acción que las dejó (4.10.1): DENIS registra la cuenta con la que figuraban sus ediciones y sigue adelante cuando solo figura esa cuenta y los cambios listados se refieren a los objetos de esa acción (en la medida en que el cortafuegos los nombra; mejor estimación, no comprobado en un cortafuegos). Cuando el cortafuegos no los nombra, la liberación continúa solo después de un commit cuya respuesta se perdió. Indicar la cuenta en los ajustes evita la duda.
* **DENIS espera el trabajo de commit** (hasta tres minutos, consultando cada dos segundos, y nunca más allá de diez minutos desde el inicio de la ejecución de la acción, sean cuales sean los tiempos de respuesta del cortafuegos) y registra en los pasos de la acción cuánto tardó. Un commit tarda de unos segundos a varios minutos en un cortafuegos real.
* **Nunca se da por hecho un commit.** La acción está *aplicada* solo cuando DENIS ha releído la configuración **en ejecución** y ha encontrado el cambio en ella. Un commit que sigue en marcha cuando termina la espera, o cuya respuesta se perdió, deja la acción *sin confirmar* (la fila sigue activa, y una comprobación o liberación posterior la resuelve).
* **Un commit que el cortafuegos rechaza, o cuyo trabajo termina con cualquier cosa que no sea OK, no publica nada.** DENIS retira entonces sus propios objetos candidatos, de modo que no queda nada suyo que publique el commit de otra persona. La acción termina *fallida*; si incluso la retirada se rechaza, termina *parcial* y se puede liberar.
* **Un cambio cada vez en un cortafuegos (4.1.2).** Un bloqueo, una liberación o una retirada de huérfano retiene el cortafuegos durante toda su ejecución, incluido el commit; otro espera hasta dos minutos y después se rechaza sin cambiar nada. Así un commit nunca publica las ediciones a medias de otra acción de DENIS. Finalizar sesiones y leer no lo retienen.
* **Nunca se deja media acción en la candidata (4.1.2).** DENIS mantiene una lista de sus propias ediciones candidatas mientras se ejecuta una acción o una liberación. Cuando un paso se rechaza (una escritura, la eliminación de uno de sus objetos, el commit) o una respuesta se pierde antes de que se enviara un commit, deshace exactamente esas ediciones, las más recientes primero: elimina lo que creó y vuelve a poner lo que eliminó (una regla eliminada o movida vuelve a su sitio entre las mismas vecinas, 4.10.1; cuando ya no está ninguna de las dos vecinas, la acción lo dice). Nunca toca nada que no haya cambiado él mismo en esa ejecución. Un commit cuyo resultado se desconoce conserva las ediciones, porque ese trabajo de commit todavía puede publicarlas; la acción queda entonces *sin confirmar* y la relectura de la configuración en ejecución decide.
* **Liberar** hace commit solo cuando la configuración en ejecución todavía contiene algo de DENIS (o cuando un commit anterior de la acción terminó sin una respuesta utilizable, porque ese trabajo aún puede llegar). Una edición candidata que nunca llegó a la configuración en ejecución sencillamente se elimina. Un objeto que ya no está en la candidata pero sigue en la configuración en ejecución también se enumera como resto, y retirarlo hace un commit (4.10.1).

## Configuración

1. **Grupo de bloqueo.** En PAN-OS cree un **grupo estático de direcciones** para los bloqueos de DENIS (*Objects → Address Groups*) y una **regla de denegación** que lo use como origen (o destino), arriba de la Security Policy. Un grupo estático necesita al menos un miembro, así que ponga en el grupo una dirección de relleno (por ejemplo un objeto de dirección para `192.0.2.255/32`, una dirección de documentación que nunca se enruta). DENIS se niega a usar un grupo que no tenga ningún miembro estático o que sea un grupo dinámico, y lo dice. DENIS nunca crea ni edita esta regla.
2. **Grupo de cuarentena (opcional).** Cree un segundo grupo estático de direcciones, de nuevo con un miembro de relleno, y **sus propias reglas de seguridad** para él: permita lo que necesita un dispositivo en cuarentena (DHCP, DNS, NTP, el servidor de remediación) y deniegue el resto. DENIS nunca las crea. Escriba el nombre del grupo en *Nombre del grupo de direcciones de cuarentena*. Déjelo vacío para desactivar la cuarentena.
3. **Cuenta de API.** Cree un administrador para DENIS (un rol de administrador basado en roles o personalizado) y genere su **clave de API**. El rol necesita la XML API para *Configuration* (leer y escribir los objetos y, para los bloqueos de flujo, la base de reglas de seguridad), *Commit* (y *Commit for other admins* **no** hace falta) y *Operational Requests* (estado de trabajos, borrar sesiones, `show config list changes`). Restrinja el acceso de gestión de la cuenta a la máquina de DENIS.
4. **vsys.** Nombre el vsys que contiene los grupos (PAN-OS siempre tiene al menos `vsys1`).
5. *Red → Equipos* → **Palo Alto Networks PAN-OS** → **Añadir…**: URL base, vsys, nombre del grupo de bloqueo, clave de API, *No bloquear nunca estas direcciones IP* (el propio DENIS, la puerta de enlace, el cortafuegos), *Limitar los commits solo a este administrador* (la cuenta de la clave de API) y, opcionalmente, el grupo de cuarentena.
6. **Bloqueos de flujo:** marque *Permitir que DENIS cree reglas de denegación en este cortafuegos* solo si acepta que DENIS escriba reglas de seguridad en este cortafuegos. Está desactivado de forma predeterminada, y DENIS no creará ninguna regla mientras esté desactivado; una regla creada antes se retira igualmente al liberar su acción. Activarlo necesita de nuevo su contraseña y queda escrito en el registro de auditoría. Una regla de denegación equivocada puede cortar tráfico.

## Qué forma tiene un bloqueo de flujo

La regla es `from any to any`, origen `denis-<tag>-<id>-src` (un único objeto de dirección `/32`), destino `denis-<tag>-<id>-dst`, application `any`, service `any` o el objeto de servicio `denis-<tag>-<id>-svc` (TCP o UDP con el puerto o rango dado, o todo el rango de puertos cuando solo se da un protocolo), acción **deny**, registrar al final de la sesión. Las dos direcciones de host solas hacen la regla exacta, así que DENIS no consulta zonas ni interfaces. En ambos sentidos, una segunda regla `denis-<tag>-<id>-r` intercambia las dos. No se construye ICMP (PAN-OS lo compara mediante una aplicación); DENIS rechaza un flujo con ICMP y dice por qué.

Después de crear la regla, DENIS la mueve arriba de la base de reglas y relee la base: solo las reglas propias de DENIS (misma etiqueta de propietario) pueden estar antes. Si no quedó arriba, DENIS la retira y la acción termina *fallida*. Tras el commit comprueba lo mismo en la configuración en ejecución, y que los objetos de dirección y de servicio de la regla siguen conteniendo las dos direcciones y el puerto (4.10.1).

## Qué está verificado

**En un PA-220 real (PAN-OS 10.1.14-h9), 2026-10-20:** *Probar conexión* (la coincidencia del grupo dinámico, la regla de denegación la primera,
la API User-ID permitida); *Bloquear dispositivo* por el grupo dinámico en efecto en 10 segundos, sin commit, liberado
en 8 segundos; *Bloquear una conexión* mediante la regla de denegación estática con un commit, liberada antes de tiempo tras unos 2,5 minutos (el
commit). **No probado en el cortafuegos:** el bloqueo por el grupo estático de direcciones, la cuarentena por el grupo estático,
el nuevo registro de una etiqueta perdida en el hardware, HA, IPv6. En las propias pruebas de DENIS, contra un cortafuegos simulado: crear, encontrar por nombre, mover y eliminar la regla, los objetos de dirección y el servicio; el movimiento a cuarentena y la restauración; la finalización de sesiones; el commit parcial y el completo y lo que publica cada uno; un commit lento, un commit que falla, un commit que el cortafuegos rechaza, un commit que sigue en marcha o cuya respuesta se pierde (la acción queda *sin confirmar* y aún se puede liberar); un paso rechazado tras pasos anteriores (compensado, sin dejar nada, o *parcial* y aún liberable); los rechazos por falta de consentimiento expreso, de ámbito de commit y de laboratorio; huérfanos encontrados por etiqueta de propietario y retirados solo cuando la llevan.

**Los bloqueos por un grupo dinámico (4.2).** Observado en un PA-220 con PAN-OS 10.1.14-h9, con una etiqueta de prueba que ningún grupo
comparaba (el cortafuegos simulado responde con estas formas): un registro responde éxito; un segundo registro de la misma etiqueta
responde `status="error"` con el mensaje de entrada `... already exists, ignore` (DENIS lo lee como «la etiqueta ya
estaba», nunca como suya); una retirada responde éxito tanto si la etiqueta estaba como si no (así que DENIS relee antes y
después); la lista de direcciones registradas tiene la dirección, `from_agent`, `persistent` y las etiquetas, y ningún tiempo restante;
la cabecera `X-PAN-KEY` funciona para `type=user-id`; un tiempo de expiración por miembro funciona y un segundo registro lo sustituye (DENIS pone uno
solo con el ajuste de activación expresa de la 4.3, vea «El tiempo de expiración propio del cortafuegos»); la etiqueta seguía ahí tras un commit y tras un
reinicio completo. En las propias pruebas de DENIS, contra
el cortafuegos simulado: registro y liberación de exactamente la etiqueta de DENIS, una etiqueta ya presente rechazada y nunca retirada, una etiqueta
que aparece entre el plan y la escritura de la que no se apropia, otra etiqueta de DENIS y direcciones ajenas como advertencias, respuestas
perdidas al registrar y retirar, la comprobación de configuración (grupo ausente, grupo estático, una coincidencia con algo más que la etiqueta, ninguna o una
regla de denegación desactivada, una regla de permiso por encima), el límite del cortafuegos y la parte de DENIS, un cortafuegos que no pagina la lista,
la prueba de conexión con su etiqueta de sonda (primero se retira la que dejó una prueba anterior, y los grupos estáticos se comprueban como los comprueba un bloqueo, 4.10.1), huérfanos de acciones terminadas.

Todavía **[verify]** en el grupo dinámico: el tiempo de principio a fin desde el clic hasta el tráfico bloqueado, si las sesiones abiertas
se cortan sin `clear session`, la paginación de `show object registered-ip` (`limit`, `start-point`; DENIS recurre a una
lectura sin paginar), la forma XML de `show object registered-ip all option count` (DENIS recurre a contar la lista), el
rol de mínimo privilegio (*User-ID Agent* solo para las escrituras de etiquetas), si la coincidencia del grupo necesita el objeto de etiqueta, las direcciones
IPv6, un reinicio del plano de datos, una conmutación por error de HA y otros modelos y versiones.

Comportamientos que son datos del fabricante no demostrados (marcados como **[verify]** en el código):

* `type=config&action=move&where=top` coloca una regla de seguridad la primera, y `type=config&action=get` sobre la base de reglas las enumera en orden de evaluación. DENIS comprueba la posición tras el movimiento y retira la regla si no quedó arriba.
* Se acepta una regla de seguridad con `any` como zona de origen y de destino y coincide con el flujo sean cuales sean las zonas de los dos hosts.
* `get` y `show` sobre un objeto que no existe responden con éxito y un resultado vacío, o con un error que dice que el objeto no existe. DENIS lee ambos como «no está» y cualquier otro error como «no determinable» (nunca como «ausente»).
* Un grupo estático de direcciones necesita al menos un miembro, y `set` en el nodo `static` del grupo fusiona un miembro sin sustituir los demás. DENIS no retira su propia entrada si es el único miembro y le dice que añada un relleno.
* `show config list changes` enumera los cambios pendientes con el administrador que hizo cada uno. Si no se puede leer su respuesta, DENIS no puede determinar de quién son los cambios que publicaría un commit: rechaza la acción antes de escribir nada.
* Un trabajo de commit termina con el resultado `OK`; cualquier otro resultado significa que no se publicó nada.
* Un commit parcial de un administrador publica solo los cambios de ese administrador, incluso cuando son objetos a los que la regla hace referencia.
* `clear session all filter source <ip>` y `... filter destination <ip>` terminan las sesiones de esa dirección. PAN-OS puede responder con un error cuando no coincide ninguna sesión. DENIS informa entonces la acción como fallida (no cambió nada) en lugar de completada.
* Que las sesiones ya abiertas se corten con una nueva regla de denegación depende del ajuste de rematch de sesiones del cortafuegos («rematch all sessions on config policy change»). DENIS no lo cambia.
* Las reglas de seguridad comparan las direcciones antes del NAT y las zonas después del NAT. Un destino detrás de un NAT de destino se compara por su dirección pública (original).
* **Panorama.** Las pre-rules que Panorama envía a este cortafuegos se evalúan antes que la base de reglas propia del cortafuegos, así que todavía pueden permitir un flujo que la regla de DENIS deniega. DENIS habla con el cortafuegos, no con Panorama, y no puede verlas. El plan lo dice en todo bloqueo de flujo. Colocar la regla de DENIS en un grupo de dispositivos de Panorama no está construido.
* Los campos `description` de regla, dirección y servicio aceptan el marcador (muy por debajo de su límite de 1023 caracteres).

## Límites

* Solo IPv4.
* El tráfico entre dos dispositivos de la misma subred no pasa por el cortafuegos, y ninguna regla en él lo detiene.
* La colocación de reglas es solo arriba de la base de reglas de seguridad local. No se ofrece otro anclaje, y no se escriben bases de reglas compartidas ni de Panorama.
* Una regla de denegación para un flujo en ambos sentidos son dos reglas (`denis-<tag>-<id>` y `denis-<tag>-<id>-r`).
* En el grupo estático, el bloqueo de flujo y sus objetos, el marcador de la descripción es lo que identifica los objetos de DENIS. Una
  dirección registrada no tiene descripción: ahí los nombres de etiqueta propios de DENIS y el registro de la acción son lo que identifica los registros
  de DENIS.

## Credenciales

La clave de API se guarda solo en el almacén de secretos cifrado (`nac.panos.api_key`) y se envía como la cabecera `X-PAN-KEY`. Nunca se escribe en el libro, en el registro de auditoría ni en una notificación. DENIS usa solo la XML API, no la REST API: solo la XML API tiene commit y las órdenes operativas que DENIS necesita.

## Instancias existentes

Las instancias de versiones anteriores siguen funcionando y nada cambia para ellas: el mismo grupo de bloqueo, los mismos objetos de dirección (`denis-block-<ip>`), las mismas filas del libro, el mismo commit por bloqueo. La antigua solicitud *Bloquear…* se retiró en la 4.7.0 y la antigua *Desbloquear* en la 4.9.0 (ambas responden `410 retired`): DENIS ya no libera un bloqueo que hicieron; libérelo en el dispositivo y después cierre el registro con *Resuelto a mano…* ([Aplicación](../enforcement.md)). Los registros de las acciones nuevas se liberan desde la lista de acciones.

## Cambios de configuración (4.6.0, Experimental)

Desactivado hasta que marque *Avisarme cuando haya un commit o haya cambios esperando uno (Experimental)* para este cortafuegos. Cada 15
minutos DENIS lee dos órdenes operativas `show` con la clave de API del conector (solo GET, no se escribe nada):
`show system last-commit-info` y `show config list change-summary`. Dice **que hubo un commit** (entre dos
lecturas) y **si hay cambios esperando un commit** («not committed since …», con un aviso tras las horas que haya elegido).
Nunca dice qué cambió ni quién hizo el commit: conserva solo una huella corta de la primera respuesta y «vacía o no»
de la segunda. Medido en un PA-220 con PAN-OS 10.1.14-h9 (verificado); detalles, límites y lo que sigue abierto:
[Cambios de configuración](../config-changes.md#palo-alto-commits-y-cambios-que-esperan-uno).

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Limitar los commits solo a este administrador (opcional)**: la cuenta de administrador de PAN-OS a la que pertenece la clave de API de DENIS. Cuando está configurada, todo commit que hace DENIS es un commit parcial de los cambios propios de ese administrador, así que no se publican los cambios pendientes de otros administradores. Sin ella DENIS hace un commit completo, que publica todo lo pendiente. Un bloqueo de flujo (regla de denegación) la necesita.
- **Nombre del grupo de direcciones de cuarentena (opcional)**: el grupo estático de direcciones que usted creó para la cuarentena. DENIS mete un dispositivo en él y lo vuelve a sacar, y nada más: lo que puede alcanzar el grupo lo deciden sus propias reglas de seguridad. DENIS nunca crea una regla de permiso. Déjelo vacío para desactivar la cuarentena en este cortafuegos.
- **Permitir que DENIS cree reglas de denegación en este cortafuegos**: desactivado de forma predeterminada. Cuando está activado, DENIS puede crear una regla de seguridad de denegación por cada bloqueo de flujo en este cortafuegos, arriba de la base de reglas de seguridad, llamada denis-... y marcada DENIS managed, y eliminarla de nuevo cuando la acción termina. Nunca crea una regla de permiso y nunca usa ninguna dirección que no sean los dos hosts del flujo. Necesita el commit limitado a un administrador. Una regla de denegación equivocada puede cortar tráfico: actívelo solo si lo acepta.
- **Nombre del grupo de direcciones dinámico de bloqueo (sin commit, recomendado)**: el grupo dinámico de direcciones que usted creó para los bloqueos, con exactamente una coincidencia: la etiqueta de bloqueo de DENIS de abajo. DENIS registra esa etiqueta para un dispositivo bloqueado mediante la API User-ID, así que el grupo recoge el dispositivo en segundos sin commit; su regla de denegación que usa el grupo, arriba de las reglas de seguridad, hace el bloqueo. DENIS nunca crea ni edita el grupo ni la regla, y comprueba ambos antes de cada bloqueo.
- **Etiqueta de bloqueo (propia de DENIS)**: déjela vacía: DENIS rellena denis-blocked- y la etiqueta de seis caracteres de esta instalación al guardar. Escriba el nombre guardado, entre comillas simples, como la coincidencia del grupo dinámico en PAN-OS. Un nombre propio debe empezar por denis- (letras minúsculas, dígitos y guiones). DENIS nunca registra ni retira ninguna otra etiqueta.
- **Nombre del grupo de direcciones de bloqueo (estático, con commit)**: opcional cuando está configurado el grupo dinámico. El grupo estático de direcciones al que DENIS añade un dispositivo, seguido de un commit, que puede tardar minutos. Es la alternativa que usted elige expresamente.
- **Nombre del grupo de direcciones dinámico de cuarentena (opcional, sin commit)**: el grupo dinámico de direcciones que usted creó para la cuarentena, con exactamente una coincidencia: la etiqueta de cuarentena de DENIS de abajo. DENIS registra la etiqueta para un dispositivo en cuarentena y la retira cuando la acción termina, sin commit. Lo que puede alcanzar el grupo lo deciden sus propias reglas de seguridad. DENIS nunca crea una regla de permiso. Déjelo vacío para desactivarlo.
- **Etiqueta de cuarentena (propia de DENIS)**: déjela vacía: DENIS rellena denis-quarantine- y la etiqueta de seis caracteres de esta instalación al guardar. Escriba el nombre guardado, entre comillas simples, como la coincidencia del grupo dinámico de cuarentena en PAN-OS.
- **Volver a registrar una etiqueta que el firewall perdió**: activado de forma predeterminada. DENIS lee las direcciones registradas del cortafuegos cada minuto y justo después de ver un reinicio. Cuando falta la etiqueta de un bloqueo o cuarentena activos, la acción se muestra enseguida como sin confirmar, y con esto activado DENIS vuelve a registrar la etiqueta tras un reinicio del cortafuegos, como máximo tres veces por acción y por hora, solo mientras todas las comprobaciones de seguridad sigan permitiendo el dispositivo, y lo escribe en el registro de auditoría. Desactivado: DENIS solo muestra la acción como sin confirmar y le notifica, como siempre que la etiqueta desaparece sin un reinicio.
- **Como máximo este número de direcciones registradas**: DENIS rechaza un nuevo bloqueo o cuarentena por un grupo dinámico cuando ya tiene este número de direcciones registradas en este cortafuegos (200 de forma predeterminada, de 1 a 1000). El límite propio del cortafuegos se comparte con todos los demás orígenes (un PA-220 admite 1000); DENIS también rechaza cuando el cortafuegos está al 95 por ciento de él.
- **Dejar que el cortafuegos quite por sí mismo una etiqueta con límite de tiempo (experimental)** (4.3): desactivado de forma predeterminada. Cuando está activado, un bloqueo o cuarentena por un grupo dinámico que tenga un final registra la etiqueta de DENIS con el tiempo de expiración propio del cortafuegos, el final más 15 minutos, de modo que el cortafuegos retira la etiqueta por sí mismo si DENIS no está en marcha al final. DENIS sigue liberando la acción a su final. Ampliar renueva primero el tiempo y se rechaza (el final no cambia) cuando no puede. Una acción permanente, o de más de 30 días, no recibe tiempo de expiración. Experimental: se vio funcionar el propio tiempo de expiración en un PA-220 con PAN-OS 10.1.14-h9, el uso que DENIS hace de él todavía no se ha ejecutado en un cortafuegos (vea «El tiempo de expiración propio del cortafuegos»).

- **Avisarme cuando haya un commit o haya cambios esperando uno (Experimental)** (4.6.0): desactivado de forma predeterminada. Solo lectura: cada 15 minutos DENIS envía dos órdenes `show` con la misma clave de API, una para el último commit y otra para los cambios que esperan un commit, y dice cuándo hubo un commit y si hay cambios esperando. Nunca lee ni guarda la configuración, ni quién hizo el commit. Vea [Cambios de configuración](../config-changes.md#palo-alto-commits-y-cambios-que-esperan-uno).

## 4.5.0: comprobaciones, el grupo dinámico y los commits

* **El vsys se registra** en todos los métodos (antes: solo en los grupos dinámicos); las liberaciones y relecturas
  van al vsys en el que se hizo la acción. Una acción hecha antes de la 4.5.0 usa el ajuste actual. Desde la 4.10.1, la búsqueda de
  objetos sobrantes de acciones terminadas mira en el vsys y los grupos de los ajustes actuales y en los que nombran los
  registros de DENIS para este conector (probado contra un cortafuegos simulado); en un vsys que ningún registro nombra,
  busque usted mismo los objetos llamados `denis-...`.
* **Varios vsys: no comprobado en equipos.** La orden que termina las sesiones abiertas de una dirección bloqueada no nombra ningún vsys. En
  un cortafuegos con varios vsys que usan las mismas direcciones privadas puede terminar también sesiones de esa dirección en otro vsys
  (mejor suposición: no probado en un cortafuegos así). Allí se pueden abrir de nuevo; el bloqueo en sí permanece en su propio vsys.
* **Una etiqueta que vuelve.** Cuando el trabajo de conciliación vuelve a encontrar la etiqueta de DENIS justo antes de registrarla
  (un reinicio que rellena la tabla, un par HA que sincroniza), se toma como el registro del propio DENIS: no se registra dos veces,
  la confirma la siguiente pasada y la retira la liberación. Se marca como de otra persona (`lost_to_other`) solo cuando
  otra acción activa de esta instalación la explica. Un listado de una página llena o más se comprueba dirección por
  dirección antes de que una dirección cuente como ausente. Una acción marcada por una versión anterior cuyos propios pasos muestran el
  registro de DENIS se libera igualmente.
* **El tiempo de expiración propio del cortafuegos** nunca se sustituye por una etiqueta permanente: un registro con tiempo cuyo registro no tiene final no
  se vuelve a registrar, y una fila pasado su final se deja a la caducidad.
* **Métodos con regla** (flujo, categoría de URL): una regla que sigue en la configuración en ejecución pero ya no es la primera, está desactivada o
  editada mantiene la acción activa con un aviso; una regla que solo está en la candidata es «todavía sin commit»; solo una regla que
  ha desaparecido en ambas cierra la acción. Solo las reglas de denegación propias de esta instalación cuentan por encima de la regla de DENIS.
* **El commit de otra persona.** Cuando el commit de DENIS se rechaza después de que otro commit (el de un administrador, un envío de Panorama)
  ya publicara el cambio a medias de DENIS, la acción sigue abierta (sin confirmar) y su liberación hace commit de la retirada,
  en lugar de cerrarse como «nothing was changed» (mejor estimación sobre el momento; la comprobación lee la configuración en ejecución).
* Cuando no se puede llegar al cortafuegos para preguntar quién tiene cambios pendientes, el rechazo nombra ahora el error de transporte.

## 4.10.1: qué cuenta como desaparecido

* **Grupo de direcciones (estático):** el objeto de DENIS en el grupo en ejecución con otra dirección es una
  desviación; uno que está solo en la configuración candidata está «aún sin commit»; solo cierra la acción un objeto
  que no está en ninguna de las dos.
* **Grupo dinámico:** una etiqueta que sigue registrada mientras el grupo no enumera la dirección, o mientras la regla
  de denegación ya no bloquea, es una desviación. Solo cuenta como perdida una etiqueta que ya no está registrada.
* **Bloqueos de flujo y de dirección web:** que falte una de varias reglas en la configuración en ejecución es una
  desviación.

<!-- source-sha256: 5daa62028f08185d838a96db7994d97796ca0d6a7f3d2672887c0c3f9b1d418a -->
