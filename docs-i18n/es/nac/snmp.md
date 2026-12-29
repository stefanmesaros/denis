# Control de puertos: SNMP v2c y v3 (apagado de puertos y VLAN de cuarentena) en switches (Cisco Catalyst, D-Link y otros)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/snmp.md).*

Estado, por switch:

| Switch | Estado |
|---|---|
| **Cisco Catalyst 2960-X** (probado: WS-C2960X-48TS-L, IOS 15.2(7)E4) | **Validado en equipo real**, con SNMPv2c y con SNMPv3 (SHA-1, AES-128, `authPriv`): lectura, desactivación de un puerto, traslado de un puerto a una VLAN de cuarentena, liberación, ampliación del tiempo, el botón Liberar, el rechazo de enlace ascendente y la ubicación de un dispositivo que se anuncia por LLDP. |
| **D-Link DGS-1100** (probado: DGS-1100-08V2, firmware 1.00.015) | **Probado en parte.** Funcionan la lectura de los puertos y apagar y encender un puerto con `ifAdminStatus`. Este modelo responde a SNMP solo para el grupo system y la tabla de interfaces: sin tabla de reenvío y sin LLDP, así que DENIS no puede ubicar por sí mismo los dispositivos que hay detrás (usted los ubica a mano), y no tiene objetos de VLAN, así que no hay VLAN de cuarentena. Es un límite del modelo. |
| Cualquier otro switch gestionado | La lectura por SNMPv2c y SNMPv3 y `ifAdminStatus` siguen las mismas tablas estándar y se espera que funcionen. **No probado** en otras marcas. El traslado de VLAN en un switch que no es Cisco IOS (`dot1qPvid`) solo pasa por el **[control SNMP genérico experimental](#experimental-control-snmp-genérico-cualquier-switch-que-no-sea-cisco-ios)** (4.3): desactivado de forma predeterminada, tras una prueba de escritura superada. Probado solo contra switches simulados; **todavía no está validado ningún modelo**. |

Se configura por switch, no mediante la lista genérica de *Añadir un conector* (es anterior a ella): *Red → Equipos → + Añadir un
switch…*. Las dos acciones que cambian un switch son **Desactivar puerto** y **Mover el puerto a la VLAN de cuarentena**. La
página tiene una configuración rápida para cada switch probado y después los detalles que se aplican a todos los switches.

* [Configuración rápida: Cisco Catalyst 2960-X](#configuración-rápida-cisco-catalyst-2960-x)
* [Configuración rápida: D-Link DGS-1100](#configuración-rápida-d-link-dgs-1100)
* [Qué hace cada acción en un switch](#qué-hace-cada-acción-en-un-switch)
* [Experimental: control SNMP genérico (cualquier switch que no sea Cisco IOS)](#experimental-control-snmp-genérico-cualquier-switch-que-no-sea-cisco-ios)

## Qué bloquea

Un único puerto de acceso de un switch físico, apagando `ifAdminStatus` (MIB-II, OID `1.3.6.1.2.1.2.2.1.7`) del
`ifIndex` en el que se aprendió la MAC del dispositivo en la última consulta. Todo lo demás enchufado al mismo puerto queda cortado
también: el diálogo enumera lo que DENIS sabe de ello antes de que usted confirme.

## Configuración rápida: Cisco Catalyst 2960-X

**Verificado con:** Cisco Catalyst 2960-X, IOS 15.2, SNMPv3 `authPriv` (SHA-1, AES-128) y SNMPv2c con una comunidad
de escritura; apagar un puerto y moverlo a la VLAN de cuarentena se verificaron en el laboratorio del propietario.

Probado en un Catalyst WS-C2960X-48TS-L con IOS 15.2(7)E4, SNMPv2c y SNMPv3 (SHA-1, AES-128, `authPriv`). Otros
modelos Catalyst y versiones de IOS 15.x usan los mismos MIB y se espera que funcionen; no se han probado.

**Qué debe estar en el camino.** Una acción sobre un puerto de switch actúa sobre el puerto al que está enchufado el dispositivo, así que el dispositivo debe estar
conectado a un **puerto de acceso de este switch** (directamente, o a través de un miniswitch no gestionado, del que DENIS avisa).
DENIS llega a la dirección de gestión del switch por UDP 161 desde el servidor de DENIS. Un dispositivo que llega a la red solo
a través de otro switch necesita que ese switch se añada también. El tráfico no tiene que pasar por un cortafuegos.

1. **En el switch** (ejemplo de servidor de DENIS `192.0.2.10`; sustituya los nombres, las contraseñas y la dirección). Use SNMPv3 donde
   pueda; las líneas de v2c son para un switch que no pueda pasar a v3.

   SNMPv3 (IOS 15.x solo ofrece SHA-1 y AES-128):
   ```
   lldp run
   ip access-list standard DENIS-SNMP
    permit 192.0.2.10
    deny any log
   snmp-server view DENIS-READ iso included
   snmp-server view DENIS-WRITE 1.3.6.1.2.1.2.2.1.7 included
   snmp-server view DENIS-WRITE 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included
   snmp-server group DENIS-RO v3 priv read DENIS-READ access DENIS-SNMP
   snmp-server group DENIS-RO v3 priv context vlan- match prefix read DENIS-READ access DENIS-SNMP
   snmp-server group DENIS-RW v3 priv read DENIS-READ write DENIS-WRITE access DENIS-SNMP
   snmp-server user denis-ro DENIS-RO v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
   snmp-server user denis-rw DENIS-RW v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
   ```
   SNMPv2c:
   ```
   lldp run
   ip access-list standard DENIS-SNMP
    permit 192.0.2.10
    deny any log
   snmp-server view DENIS-WRITE 1.3.6.1.2.1.2.2.1.7 included
   snmp-server view DENIS-WRITE 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included
   snmp-server community <long random read community> RO DENIS-SNMP
   snmp-server community <long random write community> view DENIS-WRITE RW DENIS-SNMP
   ```
   Qué hacen: el usuario o la comunidad de lectura lee todo lo que DENIS consulta (puertos, tabla MAC por VLAN, LLDP, CDP, modo
   troncal, lista de VLAN); el usuario o la comunidad de escritura puede escribir **solo** `ifAdminStatus` (apagar un puerto) y `vmVlan`
   (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`, mover un puerto de acceso a otra VLAN). **La línea de `vmVlan` es necesaria para la VLAN
   de cuarentena**: sin ella se rechaza el traslado. Ambas quedan restringidas a la dirección del servidor de DENIS por la lista de acceso. Omita
   la línea de `vmVlan` si nunca va a usar la VLAN de cuarentena. `lldp run` permite a DENIS ubicar por nombre un dispositivo que se anuncia
   por LLDP (un teléfono, un punto de acceso, un portátil con LLDP); deje CDP activado (es lo predeterminado), porque DENIS lo usa solo para
   rechazar un puerto con equipo de red detrás. `snmp-server ifindex persist` mantiene los mismos números de puerto tras un
   reinicio y es un añadido sensato.

   Las líneas `snmp-server user` no se muestran en `show running-config`; `show snmp user` las enumera. Cambiar
   `snmp-server engineID` las invalida: vuelva a crear los usuarios.
2. **VLAN de cuarentena (solo si la quiere).** Cree la VLAN, dele un ámbito DHCP y los servicios que necesita un dispositivo
   en cuarentena (DNS, NTP, su servidor de remediación), más las reglas que quiera ahí. DENIS nunca crea nada de eso.
   ```
   vlan 99
    name denis-quarantine
   ```
   Ponga a mano un dispositivo de prueba en un puerto de esa VLAN y compruebe que obtiene una dirección y llega a esos servicios.
3. **En DENIS:** *Red → Equipos → + Añadir un switch…*: **Nombre**, **Dirección** (`192.0.2.2`, o `192.0.2.2:1161` para otro
   puerto), **Versión de SNMP**.
   * *SNMPv3:* en **Usuario de lectura (para cada consulta)**: **Nombre de usuario** `denis-ro`, **Nivel de seguridad** `authPriv`, **Protocolo de autenticación**
     *SHA-1* (un `sha` a secas en el switch significa SHA-1, no SHA-256), **Contraseña de autenticación**, **Protocolo de privacidad (cifrado)**
     *AES-128*, **Contraseña de privacidad**. Abra **Permitir que DENIS desactive puertos en este switch** e introduzca el **Usuario de escritura (solo control de puertos)**
     `denis-rw` con el mismo nivel y protocolos y sus contraseñas.
   * *SNMPv2c:* **Comunidad SNMP (solo lectura)**; abra **Permitir que DENIS desactive puertos en este switch** e introduzca la
     **Comunidad SNMP de escritura**.
   * Deje **Cisco: tabla de reenvío por VLAN** en *Automático*. Deje marcado **Leer este switch con regularidad** (el control de puertos
     necesita que se lea el switch; de otro modo DENIS no podría darse cuenta de que un puerto vuelve).
   * Para la cuarentena: abra **Cuarentena por VLAN**, escriba la **VLAN de cuarentena** (`99`) y marque **He probado
     esta VLAN** solo después de que el paso 2 haya funcionado. Sin la marca, el switch no ofrece cuarentena.
   * Guarde y después pulse **Leer ahora**. Debe informar puertos, vecinos y direcciones MAC. Si falta una VLAN distinta de la 1,
     vea *Si algo falla* más abajo.
4. **Ajustes → Política de respuesta:** marque *Permitir que los administradores bloqueen dispositivos desde DENIS* (y mire el límite de
   bloqueos por hora). Desactivar un puerto y el traslado de VLAN están validados en este switch, con SNMPv2c y con SNMPv3 (SHA-1,
   AES-128), y no necesitan ningún interruptor de laboratorio.
5. **Pruébelo en un dispositivo inofensivo.** Abra el panel de un cliente de prueba, *Responder…* → *Desactivar puerto*, duración **5 minutos**, escriba
   el nombre del puerto (por ejemplo `Gi1/0/5`), su motivo y su contraseña. Se espera: el cliente pierde el enlace;
   `show interfaces Gi1/0/5 status` dice *disabled*; `show running-config interface Gi1/0/5` muestra `shutdown`. Tras los cinco
   minutos (más unos 30 segundos) el puerto vuelve solo. Después pruebe **Liberar** antes del final, y **Ampliar…** (añada
   tiempo a lo que queda, o fije un nuevo final a partir de ahora). Para la cuarentena: *Responder…* → mover el puerto a la VLAN de cuarentena;
   `show vlan id 99` enumera el puerto; la liberación lo devuelve a su VLAN exactamente como estaba.

**Si algo falla**

* *El switch rechaza el traslado de cuarentena, o un error de Leer ahora dice que se rechazó la escritura:* la vista de escritura debe
  incluir `1.3.6.1.4.1.9.9.68.1.2.2.1.2` (`vmVlan`, `vmMembershipEntry.2`) además de `ifAdminStatus`
  (`1.3.6.1.2.1.2.2.1.7`). Una vista de escritura con solo `ifAdminStatus` apaga puertos pero falla todos los traslados de cuarentena.
  Compruebe `show snmp group` (qué vista usa el grupo de escritura) y `show snmp view | include DENIS`.
* *Faltan Desactivar puerto y el traslado de cuarentena en el diálogo Responder:* el switch no tiene credencial de escritura en DENIS.
  Con SNMPv2c, las acciones de puerto necesitan la **Comunidad SNMP de escritura**; sin ella sencillamente no aparecen, sin ningún error.
* *«El switch rechazó la autenticación»:* el protocolo de autenticación del switch y el de DENIS deben ser el mismo. IOS
  15.x: solo SHA-1 y AES-128. Una contraseña de **privacidad** errónea suele no dar ninguna respuesta en lugar de un error.
* *«No hay respuesta del dispositivo»:* UDP 161 desde el servidor de DENIS, la lista de acceso, el nombre de usuario o la comunidad.
* *Los dispositivos de la VLAN 20 no se ubican:* con SNMPv3, el grupo de lectura necesita la
  línea `snmp-server group DENIS-RO v3 priv context vlan- match prefix read DENIS-READ ...` de arriba; con v2c, la lectura
  por VLAN usa `<community>@<vlan>`. Pulse **Leer ahora** y mire la tarjeta del switch.
* *La tarjeta del switch nombra VLAN que no respondieron:* una VLAN sin ningún puerto activo no tiene tabla de reenvío en IOS y permanece
  callada (`show spanning-tree vlan 20` dice que la instancia no existe); es normal. DENIS lee las demás VLAN y,
  en la 4.2.4, rechaza una acción de puerto solo en un puerto que lleva una VLAN que no pudo leer.
* La tabla completa (texto de la tarjeta del switch, causa, comprobación, solución) con las órdenes `show` y una prueba con `snmpwalk` está en
  [Switches: solución de problemas de un switch Cisco](../switches.md#solución-de-problemas-de-un-switch-cisco).
* *Se rechaza un puerto:* el puerto tras el que está DENIS o la puerta de enlace, el camino hacia el propio switch, `Fa0`, un puerto espejo; para el
  traslado de VLAN, además, un troncal, un miembro de EtherChannel, más de un dispositivo, una VLAN de voz, autenticación 802.1X o MAC. El
  plan dice el motivo. Un enlace ascendente, un troncal, un miembro de EtherChannel o un puerto con un vecino CDP se puede apagar
  **solo a mano**, con una advertencia que marcar para cada uno (vea [Switches](../switches.md#puertos-que-no-son-puertos-de-acceso-normales-solo-a-mano-con-advertencias-que-marcar)).
* *Un puerto vuelve tras un reinicio del switch:* DENIS cambia solo la configuración en ejecución y nunca la guarda; una recarga devuelve
  el puerto a su estado guardado. DENIS registra el tiempo en marcha del switch (`sysUpTime`) con la aplicación; cuando la relectura descubre que el
  cambio desapareció y el tiempo en marcha es menor, la acción se cierra como retirada con el motivo *the device restarted* (el registro de estados
  dice `device_restarted`).
* *«Confirmar el nuevo ID de motor» en la línea del switch:* el identificador del motor SNMP del switch cambió (sustituido, restablecido, o alguien
  responde en su lugar). Compruébelo y después confírmelo en *Red → Equipos*.

## Configuración rápida: D-Link DGS-1100

Probado en un DGS-1100-08V2, firmware 1.00.015, SNMPv2c. Se espera que otros modelos y firmware DGS-1100 se comporten igual,
pero no se han probado. Esta serie no tiene SNMPv3.

**Qué puede y qué no puede hacer este switch para DENIS.** Por SNMP solo sirve el grupo system y la tabla de interfaces. Así que:

* DENIS lee sus **puertos** (nombres `port1` a `port8`, enlace, encendido o apagado) y puede **apagar y encender** un puerto con
  `ifAdminStatus`. Se probó con la comunidad de escritura: se aceptó el SET y se releyó, y el puerto volvió con
  un SET de nuevo a encendido. Un SET con la comunidad de **lectura** no obtiene ninguna respuesta (silencio, no un error) y no cambia nada.
* No da **ninguna tabla de reenvío, ni LLDP, ni objetos de VLAN**, así que DENIS **no puede ver qué dispositivo está en qué puerto**. Un
  plan desde el panel de un dispositivo se rechaza con «sin tabla de reenvío» hasta que usted ubique el dispositivo en un puerto a mano
  (más abajo). En este switch **no hay VLAN de cuarentena**.

**Qué debe estar en el camino.** El dispositivo debe estar enchufado a este switch, y DENIS debe llegar a la dirección del switch por
UDP 161.

1. **En el switch:** en la interfaz web active SNMP y cree dos comunidades: una de **solo lectura** y otra **aparte de
   lectura y escritura**, largas y aleatorias; si el switch puede limitarlas a la dirección del servidor de DENIS, hágalo. (Los nombres de los menús
   difieren entre versiones de firmware; use la sección SNMP de la interfaz web o el manual de su firmware.) Use una
   VLAN de gestión si puede: SNMPv2c envía las comunidades sin cifrar.
2. **En DENIS:** *Red → Equipos → + Añadir un switch…*: **Nombre**, **Dirección**, **Versión de SNMP** *SNMPv2c*, **Comunidad SNMP
   (solo lectura)**. Deje **Cisco: tabla de reenvío por VLAN** como está (no se aplica). Abra **Permitir que DENIS desactive
   puertos en este switch** e introduzca la **Comunidad SNMP de escritura**. Guarde y pulse **Leer ahora**: informa los puertos y ninguna
   dirección MAC.
3. **Ajustes → Política de respuesta:** marque *Permitir que los administradores bloqueen dispositivos desde DENIS*. El control de puertos (Red → Equipos, la
   tarjeta de puertos del switch) está validado en este switch. Ubicar un dispositivo a mano es **experimental** y necesita *Permitir
   acciones experimentales (uso de laboratorio)*.
4. **Ubique el dispositivo a mano.** Abra el panel del dispositivo, *Ubicación y respuesta* → **Ubicarlo a mano…**: elija el switch y
   el puerto (la lista muestra los puertos de acceso normales que tienen enlace), añada una nota y guarde. El panel dice entonces *ubicado a mano*.
   La ubicación vale **30 días**, o hasta que cambie el enlace del puerto (DENIS lee `ifLastChange`), y se puede cambiar,
   confirmar de nuevo o borrar.
5. **Primera prueba.** *Responder…* → *Desactivar puerto* durante **5 minutos** en un cliente de prueba. El plan muestra una advertencia que se debe
   marcar («DENIS cannot verify what is on this port»); escriba el nombre del puerto (`port3`), su motivo y contraseña. El
   cliente pierde el enlace y lo recupera al final, o con **Liberar**.

**Si algo falla:** «sin tabla de reenvío» significa que el dispositivo no está ubicado; «learned on more than one port» y similares
no se aplican aquí. Una ubicación se rechaza cuando el puerto no tiene enlace, cuando es un enlace ascendente o tiene un vecino, o cuando
otro switch que DENIS lee dice que el dispositivo está en otro sitio. Si un switch responde a una petición más grande con `tooBig`, DENIS pide
menos filas (este switch lo hace).

## Qué hace cada acción en un switch

| Acción | Qué escribe DENIS | Deshacer | Cómo se verifica |
|---|---|---|---|
| **Desactivar puerto** | `ifAdminStatus` de **un** puerto a *down*, tras el nombre del puerto tecleado, la contraseña y una lectura nueva del switch. | El puerto se vuelve a poner en *up* al final del tiempo, con **Liberar** o con **Activar**. Solo se enciende un puerto que DENIS apagó. | DENIS relee el puerto tras la escritura; el trabajo horario lo relee de nuevo. |
| **Mover a la VLAN de cuarentena** (Cisco) | `vmVlan` de **un** puerto de acceso a su VLAN de cuarentena. En un switch que no es Cisco: `dot1qPvid`, solo mediante el [control SNMP genérico experimental](#experimental-control-snmp-genérico-cualquier-switch-que-no-sea-cisco-ios) (no probado en equipo real). | La VLAN anterior del puerto se registra y se vuelve a escribir **solo si el puerto sigue en la VLAN de cuarentena**. | La misma relectura y comprobación horaria. |
| Bloquear un dispositivo, bloquear un flujo, finalizar sesiones | No se ofrece: un switch no puede hacerlo. | | |

* **Una duración** (minutos, horas, días o permanente; el valor predeterminado es una hora). Una acción permanente necesita una marca. Cuando
  se acaba el tiempo, DENIS vuelve a poner el puerto, aunque el control de puertos esté apagado; el trabajo de caducidad espera 30 segundos más
  que el tiempo fijado y solo se ejecuta en el nodo HA activo.
* **Ampliar** añade tiempo a lo que queda o fija un nuevo final a partir de ahora ([cómo](../enforcement.md#respuestas-activas)) y necesita su contraseña. **Liberar** no necesita contraseña.
* **Desviaciones:** un puerto que alguien haya cambiado entretanto (`no shutdown`, otra VLAN) se registra como *eliminado en otro sitio* y
  DENIS nunca lo vuelve a cambiar. Una respuesta que no llegó deja la acción *sin confirmar*: use **Comprobar ahora**.
* **Persistencia:** el cambio está solo en la configuración en ejecución; DENIS nunca la guarda. Un reinicio del switch devuelve el puerto a
  su estado guardado.

## Configuración, en general

1. En el switch, cree una **credencial de escritura aparte**: preferiblemente un **usuario de escritura SNMPv3** (vea
   [switches.md](../switches.md#snmpv3) y los pasos de Cisco IOS de arriba) y, si no, una **comunidad de escritura** aparte (no
   reutilice la de solo lectura para las consultas). Restrínjala a una lista de acceso que permita solo la dirección del servidor de DENIS y, si
   el switch admite vistas SNMP, a escribir solo `ifAdminStatus` (en un switch Cisco también `vmVlan`,
   `1.3.6.1.4.1.9.9.68.1.2.2.1.2`, para el traslado a la VLAN de cuarentena).
2. *Red → Equipos* → edite el switch → abra «Permitir que DENIS desactive puertos en este switch» →
   introduzca el usuario de escritura y sus contraseñas (SNMPv3) o la comunidad de escritura (SNMPv2c).
3. *Ajustes → Política de respuesta*: active «Permitir que los administradores bloqueen dispositivos desde DENIS».

## Credenciales

Por switch, una de dos clases, guardada junto a la credencial de lectura de ese switch:

* **SNMPv3 (recomendado):** un **usuario de escritura** con su propio nivel de seguridad, protocolos y contraseñas, separado del
  usuario de lectura. El mensaje va firmado (y con `authPriv` cifrado), así que nada útil viaja en claro cuando se
  apaga o enciende un puerto. Las contraseñas se guardan cifradas, nunca se devuelven y nunca se registran. A un switch configurado con SNMPv3
  nunca se le escribe con una comunidad.
* **SNMPv2c:** una cadena de comunidad de escritura. Viaja **sin cifrar** cada vez que se apaga o enciende un puerto, exactamente
  como la comunidad de lectura en las consultas; el formulario del switch lo dice.

El control de puertos por SNMPv3 está validado en el Catalyst 2960-X (SHA-1, AES-128, `authPriv`) y ya no es experimental:
desde la 4.2 no necesita *Permitir acciones experimentales (uso de laboratorio)*, igual que SNMPv2c. Los demás modelos de switch siguen como se ha descrito arriba
(se espera que funcionen, no probado).

Si el switch rechaza la credencial antes de mirar la petición (usuario, contraseña o nivel erróneos), DENIS informa un
rechazo y no se cambió nada; si no llega respuesta, el resultado es «sin confirmar» y el puerto se vuelve a leer.

### SNMPv3 en otro switch

Cree un segundo usuario SNMPv3 con `authPriv` (SHA-256 o SHA-512 y AES-128 donde se ofrezcan), póngalo en un grupo cuya vista de
escritura contenga solo `ifAdminStatus` (`1.3.6.1.2.1.2.2.1.7`) y, para el traslado a la VLAN de cuarentena en un switch Cisco, `vmVlan` (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`), permita que lo use solo la dirección del servidor de DENIS e introdúzcalo en
el formulario del switch. DES y MD5 no están admitidos.

## Cisco IOS (Catalyst 2960-X y familia)

* **Ubicación en todas las VLAN.** La tabla de reenvío se lee una vez por VLAN mediante `<community>@<vlan>` (SNMPv3: el
  contexto `vlan-<n>` con el mismo usuario; ajuste *Cisco: tabla de reenvío por VLAN*, automático de forma predeterminada), de modo que se encuentra un dispositivo de la VLAN 20, no solo uno de la VLAN 1.
* **Rechazado, se confirme lo que se confirme:** el propio Port-channel (no es un puerto físico); el puerto de gestión `Fa0`.
* **Solo a mano, con una advertencia que marcar en el plan y de nuevo al aplicar** (4.2; nunca se propone, nunca se automatiza): un
  troncal 802.1Q (CISCO-VTP-MIB `vlanTrunkPortDynamicStatus`), aunque tenga una sola MAC; un puerto cuyo modo troncal el switch no
  informó, salvo que haya exactamente un dispositivo y ningún vecino detrás (un equipo final que se anuncia, como un portátil, es
  el dispositivo, no un vecino); un miembro de EtherChannel; un puerto con un vecino CDP (también el puerto de un teléfono IP de Cisco); más
  de 24 MAC (se puede reducir, `trunk_mac_threshold`).
* **Relectura al confirmar.** Justo antes del SET se vuelve a leer la tabla de reenvío del switch; un dispositivo que se
  desenchufó, sustituyó o movió, o un segundo dispositivo que se unió, detiene el bloqueo sin cambiar nada.
* **Vista de escritura.** `snmp-server community <rw> view <view> RW <acl>` (SNMPv2c) o el grupo de escritura de arriba (SNMPv3), con una
  vista que incluya solo `ifAdminStatus` (`1.3.6.1.2.1.2.2.1.7`) y, para el traslado a la VLAN de cuarentena, `vmVlan` (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`); el SET cambia solo la configuración en ejecución y DENIS nunca la guarda.
* Los objetos MIB de la lista de VLAN, el modo troncal, la agregación de enlaces y CDP respondieron en el 2960-X como se esperaba; en otro
  modelo o versión de IOS, una tabla que no responda hace que DENIS avise sobre el puerto (`class_unknown`) en lugar de adivinar.

## El diálogo de respuesta (4.1): desactivar un puerto o moverlo a la VLAN de cuarentena

Cada switch aparece también en el diálogo de respuesta (Responder, desde un dispositivo, un puerto o un incidente) como el
conector `snmp:<switch id>`. Se han construido dos acciones; los botones de puerto de la tarjeta de puertos del switch (Red → Equipos) funcionan exactamente como
antes y comparten los mismos rechazos. El diálogo añade lo que tiene toda respuesta (vea [Aplicación](../enforcement.md)):

* **Una duración**: minutos, horas, días o permanente. El valor predeterminado es **una hora**. Una acción permanente lleva una
  advertencia adicional y una casilla que marcar. Cuando se acaba el tiempo, DENIS vuelve a poner el puerto **exactamente como estaba**, aunque el control de puertos
  esté apagado; el trabajo de caducidad espera 30 segundos más que el tiempo fijado y solo se ejecuta en el nodo HA activo. Alguien
  puede además liberarlo a mano en cualquier momento (Respuestas activas).
* **Un plan guardado** que se puede usar una vez, en dos minutos, solo por la persona para la que se hizo.
* **Una acción por puerto físico.** Se rechaza un segundo plan sobre un puerto que tiene una acción activa, sea cual sea la
  acción, y también un puerto que desactivaron las rutas antiguas.
* **El nombre del puerto tecleado** para confirmar (es una acción de alto riesgo).
* **Pasos y datos de deshacer**: lo que DENIS leyó antes de escribir (el estado administrativo o la VLAN anterior del puerto) se guarda con la
  acción y es lo que restaura una liberación. DENIS vuelve a leer el puerto justo antes de la escritura.
* **Relectura y desviaciones**: tras la escritura DENIS lee el puerto; el trabajo horario de conciliación lo vuelve a leer. Un puerto que
  alguien cambió entretanto se registra como *eliminado en otro sitio* y **DENIS nunca lo vuelve a cambiar**.

Ambas acciones necesitan la credencial de escritura del switch (usuario de escritura SNMPv3 o comunidad de escritura v2c, como arriba) y el switch debe
leerse con regularidad.

### Desactivar puerto (`if_admin_status`)

Los mismos rechazos, la misma relectura de la tabla de reenvío y las mismas advertencias que marcar (varios
dispositivos, un vecino que no es un switch, nada visto) que el botón antiguo, y desde la 4.10.1 una por un servidor
DNS o de directorio detrás del puerto. Está validado en el Catalyst 2960-X y antes se validó para el SET y la
relectura en el switch D-Link (2026-10-01). Datos de deshacer: el puerto estaba **encendido** (DENIS nunca desactiva
un puerto que ya está apagado).

### Cuarentena por VLAN (`access_vlan`)

DENIS mueve **un puerto de acceso** a una VLAN de cuarentena que **usted** construyó, y lo devuelve. Nunca crea la VLAN, su
ámbito DHCP, su puerta de enlace ni ninguna regla, y nunca edita una lista de VLAN.

Configuración, por switch (*Red → Equipos* → edite el switch → *Cuarentena por VLAN*):

1. En el switch, cree la VLAN (por ejemplo 99) y dele DHCP y los servicios que necesita un dispositivo en cuarentena (DNS,
   NTP, su servidor de remediación), más las reglas que quiera en ella. Nada de esto es asunto de DENIS.
2. Ponga un dispositivo de prueba en un puerto de esa VLAN y compruebe que obtiene una dirección y llega a esos servicios.
3. Escriba el número de VLAN (del 2 al 4094, no del 1002 al 1005) y marque *He probado esta VLAN*. **Sin la marca el switch
   no ofrece cuarentena.** Cambiar el número quita la marca.

Qué escribe DENIS: en un switch **Cisco IOS**, `vmVlan` (CISCO-VLAN-MEMBERSHIP-MIB, `1.3.6.1.4.1.9.9.68.1.2.2.1.2.<ifIndex>`,
INTEGER); en **cualquier otro switch**, `dot1qPvid` (Q-BRIDGE-MIB, `1.3.6.1.2.1.17.7.1.4.5.1.1.<bridge port>`, Gauge32), con el
puerto de puente hallado mediante `dot1dBasePortIfIndex`. En un switch que no es Cisco solo cambia la VLAN del puerto. Algunos switches
necesitan además que el puerto sea miembro sin etiquetar de la nueva VLAN, algo que DENIS no hace (vea la lista de abajo). El traslado en un
switch Cisco está validado en el 2960-X; la escritura de `dot1qPvid` **no** se ha probado en ningún switch real, y desde la 4.3 se ejecuta
solo mediante el [control SNMP genérico experimental](#experimental-control-snmp-genérico-cualquier-switch-que-no-sea-cisco-ios),
con su propia activación expresa, prueba de escritura, comprobaciones y relectura de las listas de puertos de la VLAN.

**Rechazado, se marque lo que se marque** (la misma lista dura que para desactivar un puerto, más esto):

* un puerto troncal o un miembro de EtherChannel o de agregación de enlaces (no hay una única VLAN de acceso que cambiar: apáguelo a mano
  en su lugar), el puerto de gestión, un puerto espejo, el puerto donde está el propio DENIS o la puerta de enlace;
* un enlace ascendente, un puerto con un vecino CDP o un puerto cuyo tipo el switch no dijo lleva las mismas advertencias que marcar
  que para apagar un puerto, y se rechaza de todos modos cuando hay más de un dispositivo detrás (más abajo);
* un puerto con **más de un dispositivo** detrás (un hub, un teléfono con un PC), o con cualquier vecino LLDP (un teléfono o un
  punto de acceso), o con tráfico de más de una VLAN aprendido en él, o tablas que solo se leyeron en parte;
* una **VLAN de voz** en el puerto (Cisco `vmVoiceVlanId`); un switch Cisco que no responde se rechaza también;
* un puerto cuya VLAN no es una VLAN de acceso fija (Cisco `vmVlanType` distinto de static, o sea VMPS o varias VLAN), o
  cuya VLAN el switch no dijo;
* **autenticación 802.1X o MAC** activa en el puerto (IEEE8021-PAE-MIB `dot1xAuthAuthControlledPortControl` se lee *auto*
  mientras `dot1xPaeSystemAuthControl` está activado). Un switch Cisco que no responde se rechaza; en un switch de otro fabricante DENIS
  no puede saberlo, y en su lugar es una advertencia que usted debe marcar;
* una VLAN de cuarentena que **no existe en el switch** (leída de la lista de VLAN del switch, Cisco `vtpVlanState`), o
  que DENIS no pudo consultar;
* un puerto **ya en la VLAN de cuarentena**;
* sin VLAN de cuarentena configurada para el switch, o sin la marca de *probada*.

Una advertencia que debe marcar: un dispositivo **OT** detrás del puerto (perfil de silencio OT), y los casos de arriba
marcados como advertencias. También es una advertencia así un **servidor DNS o de directorio** detrás del puerto, para
la cuarentena y para *Desactivar puerto* (4.10.1, código `server_behind_port`): sale de la red con el puerto.

**Rebote** (desactivado de forma predeterminada). El diálogo puede apagar y encender el puerto una vez tras el traslado (`ifAdminStatus` down y luego up)
para que el dispositivo pida de nuevo una dirección, y hace lo mismo tras el traslado de vuelta. Déjelo apagado para un dispositivo con una
dirección estática o un dispositivo OT: sencillamente queda cortado hasta que se restaura el puerto. Si hay autenticación 802.1X o MAC
activa en el puerto, el switch puede deshacer el cambio por sí mismo; DENIS registra entonces el cambio como eliminado en otro sitio y no
lo repite. Si no se puede volver a encender el puerto tras el rebote, DENIS deshace el traslado e intenta encenderlo.
El rebote no se ha probado en un dispositivo real.

**Deshacer.** La VLAN anterior del puerto se registra. Al liberar o al final del tiempo, DENIS devuelve el puerto **solo si
sigue en la VLAN de cuarentena**; un puerto que otra persona movió se deja donde está. El cambio está solo en la configuración en
ejecución (DENIS nunca la guarda), así que un reinicio del switch devuelve el puerto a su VLAN guardada.

### Liberación y relectura: qué comprueba DENIS (4.5)

Estas reglas se añadieron en la 4.5 (auditoría de estados). Se probaron contra el switch sustituto de las propias pruebas de DENIS, no en un
switch real.

* **Un rebote interrumpido se termina.** Si DENIS se detiene entre «puerto apagado» y «puerto encendido» de un rebote (un reinicio, una actualización,
  un fallo), los pasos de la acción lo dicen. La liberación devuelve la VLAN y vuelve a encender el puerto, con el paso
  «the bounce that DENIS started was not finished». Un puerto que alguien apagó tras un rebote que sí terminó se queda apagado.
  Hasta que se libere, una acción así se muestra como **Hecho en parte**, nunca como en vigor: el puerto está en la VLAN de cuarentena
  pero todavía apagado (4.6.1). Comprobar ahora y la comprobación horaria lo dicen; DENIS no enciende el puerto por su cuenta.
* **Un rebote cuyo «apagado» no ocurrió lo dice** junto al resultado: el dispositivo puede conservar su dirección antigua hasta que la renueve.
* **Mismo switch, misma dirección.** Cada acción registra la dirección del switch. Cuando la entrada del switch en Ajustes apunta
  desde entonces a otra dirección, la liberación y la relectura rechazan («the switch's settings changed») y no envían nada a la
  nueva dirección. Guardar un cambio de dirección así avisa de que DENIS no cambiará esos puertos en la nueva dirección.
* **Una respuesta con error se relee.** Cuando el switch responde un SET con un estado de error, DENIS lee el puerto con
  la credencial de lectura. Si muestra el valor que DENIS pidió, el cambio cuenta como hecho (nota de paso «the switch answered with
  an error but shows the change»). Si muestra el valor anterior, es el rechazo que dijo el switch. `undoFailed`, o
  nada legible, es «sin confirmar», nunca «nothing was changed».
* **Un puerto renumerado se encuentra por su nombre.** Cuando el índice de la acción ya no lleva el nombre del puerto (sin persistencia de
  ifIndex, un miembro de pila renumerado o sustituido), la liberación y la relectura buscan el único puerto con ese nombre
  y actúan allí (paso «port ... moved from index A to index B»). Ningún puerto, o más de uno, con ese nombre: DENIS no cambia
  nada y dice que compruebe el puerto y use *Resuelto a mano*. Para un puerto que apagó el primer control de puertos (antes de la 4.2), el mismo *Resuelto a mano* (4.7.0) es la forma de cerrar un registro que DENIS ya no puede liberar: lee primero el puerto y nunca escribe en el switch. Se rechaza una nueva acción sobre el mismo puerto en su nuevo índice.
* **El puerto de puente debe ser el mismo** (switches que no son Cisco). Cuando el switch asigna al puerto otro puerto de puente distinto
  del que tenía cuando DENIS lo movió, la liberación rechaza y no cambia nada.
* **La liberación genérica se relee con las listas de puertos de la VLAN** también: un puerto que ha vuelto a su VLAN pero sigue siendo miembro
  sin etiquetar de la VLAN de cuarentena no se informa como liberado.
* **Más puertos de gestión.** Además de `Fa0`, `Gi0/0`, `mgmt0` y `Management*`, los nombres `me0`, `me1`, `em0`, `fxp0`,
  `eth0`, `oobm` y `mgmt-intf` son el puerto de gestión del switch y se rechazan. También el puerto que tiene la dirección por la que DENIS
  llega al switch (`ipAdEntIfIndex`, solo IPv4), un puerto enrutado.
* **Una sola secuencia de escritura por switch cada vez.** Un bloqueo, una liberación y la prueba de escritura estándar de un switch se esperan
  unos a otros (un bloqueo o una liberación espera hasta 30 segundos y después se rechaza antes de enviar nada; antes de la 4.6.1 seguía). La prueba de escritura nunca elige un puerto sobre el que haya una
  acción activa de DENIS.
* **Una segunda acción sobre un puerto** se rechaza con lo que DENIS está haciendo ahí: desactivado, movido a la VLAN de cuarentena, o una prueba
  de escritura en curso.
* **Usuario de escritura SNMPv3.** La huella que liga un plan y la prueba de escritura del control genérico a la credencial de escritura abarca ahora
  también el protocolo de autenticación, el protocolo de privacidad y la contraseña de privacidad. Tras actualizar a la 4.5, vuelva a ejecutar la
  prueba de escritura genérica en un switch SNMPv3 que use el control genérico.

DENIS se da cuenta de un reinicio del switch en la siguiente relectura (vea arriba, sobre el puerto que vuelve tras un reinicio del switch); no mira si alguien guardó la configuración en ejecución.

### Qué está verificado y qué no

Probado en un Catalyst WS-C2960X-48TS-L real (IOS 15.2(7)E4), SNMPv2c y SNMPv3 (SHA-1, AES-128): el puerto pasó a
la VLAN de cuarentena (`show vlan id` lo confirmó), volvió al liberar, el tiempo se pudo ampliar, el botón Liberar
funcionó, se rechazó un enlace ascendente y se ubicó por nombre un dispositivo que se anunciaba por LLDP. El resto se probó contra un
switch sustituto en las propias pruebas de DENIS (plan, aplicación, caducidad, desviaciones, cada rechazo, una respuesta o petición perdida, la relectura
antes de la escritura, la regla de una acción por puerto). En el 2960-X:

* `vmVlan` se puede escribir con una comunidad de lectura y escritura o un usuario de escritura SNMPv3, la escritura necesita que la vista incluya
  `1.3.6.1.4.1.9.9.68.1.2.2.1.2`, y la nueva VLAN surte efecto en la configuración en ejecución.
* `vmVlanType` se lee static(1) en un puerto de acceso; `vmVoiceVlanId` responde y se lee «none» (DENIS trata 4095 y 4096
  y todo lo que esté fuera de 1 a 4094 como ninguna) sin VLAN de voz.
* `dot1xPaeSystemAuthControl` y `dot1xAuthAuthControlledPortControl` responden, y un puerto MAB o 802.1X se lee *auto*. (En IOS,
  MAB necesita `dot1x system-auth-control`.) Si no responden, se rechaza una cuarentena en un switch Cisco: es el
  resultado seguro, no un fallo.
* `vtpVlanState` del dominio de gestión 1 indica operational(1) para una VLAN existente (también en un switch VTP transparente).

**No probado:** `dot1qPvid` en un switch que no es Cisco (algunos switches necesitan además la pertenencia de salida); el rebote en un
dispositivo real; si un bloqueo sobrevive a un reinicio del switch en cualquier switch.

## Experimental: control SNMP genérico (cualquier switch que no sea Cisco IOS)

**Experimental (4.3). Probado solo contra switches simulados. Todavía no está validado ningún modelo de switch.** DENIS tiene un adaptador de
fabricante solo para Cisco IOS. En todos los demás switches gestionados, la acción *Mover el puerto a la VLAN de cuarentena* pasa por
el **control SNMP genérico**: una escritura estándar, Q-BRIDGE-MIB `dot1qPvid` (RFC 4363), y nada más. Un switch puede
aceptar esa escritura y hacer otra cosa (cambiar el puerto solo en parte, mantenerlo también en su VLAN antigua, rechazarla salvo
que el puerto ya sea miembro de la nueva VLAN), así que este camino está protegido con más rigor que ningún otro.

*Desactivar puerto* (`ifAdminStatus`) **no** cambia con esto: es la misma escritura estándar en todas las marcas, validada en un
D-Link DGS-1100-08V2, con todas sus protecciones habituales.

### Qué tiene que cumplirse antes de que DENIS mueva un puerto

Todo esto, comprobado cuando se hace el plan y de nuevo justo antes de la escritura:

1. **El control genérico está activado para este switch.** Está **desactivado de forma predeterminada**. *Red → Equipos* → menú ⋯ del
   switch → **Control genérico experimental…** → **Activar…**. El diálogo nombra los riesgos; usted escribe el nombre del switch y
   su contraseña. Queda ligado a la dirección del switch. Desactivarlo es un clic y no necesita nada más. Se audita como
   `nac.generic.control`.
2. **La prueba de escritura genérica se ha superado** en este switch tal como está ahora (más abajo). Una dirección nueva, una credencial de escritura nueva o una
   marca o modelo distintos en las respuestas del switch dejan la prueba obsoleta, y DENIS rechaza hasta que vuelva a superarse. Una prueba nueva
   que no termina, o cuyo resultado no se puede guardar, suspende también la superada antes (4.10.1).
3. **Se permiten las acciones experimentales** (*Ajustes → Política de respuesta*, *Permitir acciones experimentales
   (uso de laboratorio)*), salvo que el modelo esté en la tabla de validados (hoy vacía).
4. **Lo pide una persona.** Una regla o Autopilot nunca usan el control genérico.
5. **DENIS puede demostrar que el puerto es un puerto de acceso**, a partir de lo que responde el propio switch (vea
   [switches.md](../switches.md#cualquier-switch-gestionado-con-snmp-estándar-experimental-43)):
   * el switch se lee en el nivel *puertos, quién está conectado a cada uno y la VLAN de cada dispositivo*;
   * sus listas de puertos de VLAN (`dot1qVlanStaticEgressPorts`/`UntaggedPorts`, o el par `Current`) se leyeron hasta el final y
     su mapa de puertos de puente (`dot1dBasePortIfIndex`) los une con las interfaces;
   * el puerto es miembro sin etiquetar de **exactamente una** VLAN, etiquetado en ninguna, y esa VLAN es la VLAN del puerto
     (`dot1qPvid`); la VLAN activa del puerto justo antes de la escritura es la que se leyó;
   * el lugar del dispositivo se leyó del switch, no se puso a mano ni se adivinó;
   * nada lo marca como otra cosa que un puerto de acceso corriente: ningún enlace ascendente, troncal, agregación, vecino (LLDP o CDP) ni
     otro equipo detrás.
6. Todo lo que ya rechaza la [cuarentena por VLAN](#cuarentena-por-vlan-access_vlan) sigue rechazando (el propio DENIS, la
   puerta de enlace, el camino al switch, el puerto de gestión o espejo, la lista «No tocar», más de un dispositivo, una VLAN de cuarentena desconocida o
   ausente), y el interruptor de emergencia, el límite horario y una acción por puerto se mantienen como para toda acción.

Todo lo que no se pueda demostrar es un rechazo con su motivo en el plan; nada se adivina.

### Qué hace DENIS y cómo lo comprueba

1. El plan registra la VLAN del puerto (el valor que hay que restaurar) en el registro de la acción **antes** de que se escriba nada.
2. DENIS escribe `dot1qPvid.<bridge port> = <quarantine VLAN>` con la credencial de escritura.
3. Relee la VLAN del puerto **y** las listas de puertos de la VLAN: el puerto debe ser miembro sin etiquetar (y de salida) de la
   VLAN de cuarentena y ya no miembro sin etiquetar de su VLAN antigua. Si el switch tomó la VLAN del puerto pero sus listas no
   la siguieron, DENIS devuelve el puerto enseguida y la acción **falla**. Ninguna respuesta, o una relectura que no muestra el
   cambio, deja la acción **sin confirmar**; nunca se informa como aplicada.
4. **La liberación** (a mano, al final del tiempo, tras un reinicio de DENIS) vuelve a escribir **la VLAN registrada**, nunca un
   valor predeterminado, y solo mientras el puerto siga en la VLAN de cuarentena: un puerto que alguien movió entretanto se deja donde está.

El plan, el registro de la acción, la lista *Respuestas activas* y las entradas de auditoría dicen **Experimental** en todo traslado
hecho así en un modelo que no está validado.

### La prueba de escritura (ejecútela en un puerto libre antes de fiarse de un switch)

*Red → Equipos* → menú ⋯ del switch → **Control genérico experimental…** → **Ejecutar la prueba de escritura…**. Necesita
la aplicación activada, el control genérico activado, una credencial de escritura y una VLAN de cuarentena configurada (y existente) en
el switch.

* DENIS elige un **puerto libre**: un puerto físico que está **encendido** pero **sin enlace**, con nada aprendido en él, sin
  vecino, que no es un enlace a otro switch, no es un puerto espejo y no lo usa ninguna acción. (La API también toma el puerto
  que usted elija, `{"ifindex": 7}`, y lo rechaza si no está libre.) Desenchufe un puerto sin usar antes de empezar si no hay
  ninguno.
* A diferencia de *Probar la escritura*, esta prueba **sí cambia de verdad** el puerto libre, por un momento: lo apaga y lo enciende, después lo mueve
  a la VLAN de cuarentena y lo devuelve, releyendo cada paso del switch, incluidas las listas de puertos de la VLAN. Los valores
  originales se escriben en el registro de auditoría (`nac.generic.write_test.start`) antes de la primera escritura; si aparece un enlace en el
  puerto mientras se ejecuta la prueba, DENIS se detiene.
* Desde la 4.3.0, cada clase de escritura (apagar, mover la VLAN) pasa además por **el registro de acciones como una
  acción real**: se escribe una fila con el valor original antes de la escritura, y se cierra solo cuando el puerto se relee como
  estaba. Una fila que se queda abierta (DENIS se detuvo en medio, o el switch no confirmó que el puerto volvió) la termina
  el mismo trabajo de caducidad que cualquier acción, como muy tarde unos diez minutos después y de nuevo tras un reinicio: vuelve a encender
  el puerto y lo devuelve a la VLAN registrada, y deja como está un puerto que otra persona cambió entretanto. Estas
  filas se marcan como **Prueba de escritura** en *Respuestas activas* y `test: true` en el registro de auditoría, no llevan ningún dispositivo y no se
  cuentan una segunda vez para el límite horario (la propia prueba cuenta una vez).
* El resultado dice, con palabras sencillas: si el switch rechazó (una comunidad de solo lectura o errónea, una vista sin
  `ifAdminStatus` o `dot1qPvid`), si el traslado de VLAN fue limpio, si las listas de puertos de la VLAN del switch siguieron a la nueva
  VLAN del puerto y si el puerto está como antes. Si no lo está, compruebe ese puerto en el switch enseguida.

Solo una prueba superada permite actuar al control genérico. El resultado se guarda por switch con la marca, el modelo y el `sysObjectID` contra
los que se ejecutó, y se audita como `nac.generic.write_test`.

### Informar de lo que hizo su switch

Todo resultado ayuda, uno fallido tanto como uno superado: la tabla de validados solo crece con pruebas reales. Informe de él
con la plantilla **Integration testing feedback**, como se describe en la [guía del probador](../community-testing.md#5-cómo-informar-de-lo-que-encuentre):

* la marca, el modelo y la versión de firmware del switch, y lo que dice su tarjeta (*Identificado como …*, el nivel, *Responde con: …*);
* el resultado de la prueba de escritura: las frases que mostró y los valores `admin` y `vlan` (`done`, `refused`, `unconfirmed`,
  `inconsistent`, `skipped`);
* si puede, la salida de las comprobaciones `snmpwalk` de [switches.md](../switches.md#cualquier-switch-gestionado-con-snmp-estándar-experimental-43)
  para `dot1qPvid` y `dot1qVlanStatic` antes y después de la prueba;
* si un dispositivo en cuarentena perdió de verdad su VLAN antigua y obtuvo una dirección en la VLAN de cuarentena.

Quite las comunidades SNMP y las contraseñas SNMPv3 antes de publicar nada (vea *What to remove before sharing* en la
guía del probador).

## Advertencias

Vea [Switches](../switches.md#desactivar-un-puerto) para el modelo de seguridad (nueva consulta antes del plan, radio de impacto, los rechazos
de autobloqueo, las advertencias de enlace ascendente y LAG que marcar, la detección de desviaciones).

## 4.6.2: la prueba de escritura estándar necesita una respuesta a su SET

La prueba de escritura estándar escribe el valor que ya tiene un puerto libre, así que releer el puerto no puede distinguir una escritura aplicada de
una que el switch nunca respondió (un agente SNMPv2c guarda silencio ante una comunidad errónea). Desde la 4.6.2 la prueba se supera solo cuando el
switch respondió el SET sin error; ninguna respuesta, o una respuesta que no confirmó el valor, es «sin confirmar» con la
propia frase del SET (documentado a partir del código; que una comunidad errónea se responda con silencio es un comportamiento documentado de SNMP, mejor estimación
para un switch concreto).

## 4.10.1: un apagado y encendido del puerto que no terminó

Documentado a partir del código; no probado deteniendo DENIS con un switch real.

Una cuarentena o su liberación puede apagar y encender el puerto. Cuando DENIS se detiene, o pierde su concesión,
entre las dos mitades, el puerto queda apagado por culpa de DENIS. Ahora esto se reconoce en una liberación igual que
en la cuarentena: la acción no está «liberada» mientras el puerto está apagado, la comprobación periódica lo muestra
como desviación, y la siguiente liberación enciende el puerto. Un puerto que apagó una persona después de un apagado y
encendido completos sigue apagado, como antes. Cuando el switch no dice si el puerto está encendido, un paso lo dice;
no se registra como «apagado».

## 4.10.1: un servidor DNS o de directorio detrás del puerto

Apagar un puerto y moverlo a la VLAN de cuarentena advierten cuando hay un servidor DNS o de directorio (Active
Directory) detrás del puerto: uno cuyo tipo puso una persona, o uno que solo lo parece por un puerto abierto o un tipo
deducido. Para seguir, marque la advertencia; la automatización nunca lo hace. Cuando no se pueden leer los detalles
de un dispositivo detrás del puerto, el plan rechaza. Un servidor que se conoció entre el plan y la aplicación detiene
la aplicación, y no se envía nada al switch.

<!-- source-sha256: 07a813d13f10a13efee0019fec5bd332cedabeb8cfc08de8b0a11e045608fbde -->
