# Validación de la aplicación

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/validation.md).*

Esta página dice qué se ha probado de cada conector de aplicación, a qué nivel, y qué no. No afirma
nada que no se haya probado. Tiene dos partes: los resultados del **arnés de validación** (una lista de escenarios que
se ejecuta en el propio conjunto de pruebas de DENIS contra un dispositivo simulado de cada conector que cubre) y la **lista de comprobación de laboratorio**
para las pruebas que solo el equipo real puede responder.

## Los cuatro niveles

| Nivel | Qué se hizo | Qué puede mostrar |
|---|---|---|
| **Probado con pruebas unitarias** | Piezas pequeñas por separado: comprobaciones de configuración, de direcciones, analizadores, las protecciones. | La pieza hace lo que dice su prueba. |
| **Probado con integración simulada** | El conector real, el código real de plan, aplicación, liberación, caducidad, conciliación y libro, contra un dispositivo **simulado** (un servidor sustituto que habla el protocolo del fabricante, escrito a partir de la documentación del fabricante). La matriz de más abajo es este nivel. | El propio código de DENIS se comporta como dice el escenario cuando el dispositivo se comporta como está simulado. No dice **nada** de cómo se comporta el dispositivo real ni su software. |
| **Validado contra una API real** | El conector contra un servicio real del fabricante o un appliance virtual, sin efecto en producción. | Lo que responde realmente la API del fabricante, para la versión probada. Hasta ahora solo resultados parciales: switches Cisco Catalyst por SNMP, y Cisco FTD mediante FDM y mediante FMC, en el entorno de pruebas DevNet de Cisco (vea las tablas de más abajo). Un dispositivo del entorno de pruebas puede ser físico o virtual; cada resultado dice cuál, y a uno virtual nunca se le llama equipo real. |
| **Validado en hardware real** | El laboratorio del propietario: un dispositivo real, un cliente de prueba, una sonda que ve si el tráfico realmente se detuvo. Se registra por acción (dispositivo, acción, método, versión) en el registro de validación propio del proyecto y en las tablas *Validado* de las páginas de los conectores. | Lo que hizo realmente el dispositivo, para la versión probada. |

Superar un nivel no equivale a superar el siguiente. El resultado de una acción no se traslada a otra acción
del mismo conector.

## Los escenarios

Cada escenario se ejecuta en una base de datos y con un dispositivo simulado propios, por el mismo camino que la consola:
el plan con sus rechazos, la aplicación, la relectura, la liberación, el trabajo de caducidad y el de conciliación. Un escenario
nunca apaga una protección: el interruptor de emergencia y el límite horario se ponen como los pone la página de ajustes, y
no se cambia nada más que el dispositivo simulado.

| Escenario | Qué comprueba | Fila de laboratorio |
|---|---|---|
| Interruptor de emergencia | Con el interruptor apagado nada llega al dispositivo. Un plan hecho antes de apagar el interruptor se rechaza en la aplicación (el interruptor se vuelve a mirar). Una liberación sigue funcionando con el interruptor apagado. | T14 |
| Límite horario | Con un límite de uno, la segunda acción se rechaza y no se toca el dispositivo. | T15 (el caso simultáneo es solo de laboratorio) |
| Credencial errónea | Una credencial que el dispositivo no acepta: sin cambios en el dispositivo, sin éxito falso, y los bytes de la credencial no aparecen en ningún resultado, fila de auditoría ni fila del libro (comprobado sin imprimirlos). Después la credencial correcta vuelve a funcionar. | T02 |
| Credencial de solo lectura | Una credencial que puede leer y no escribir: nunca se comunica como aplicada, nada retenido en el dispositivo. | T02 |
| Conexión perdida antes de la escritura | Ninguna petición llega al dispositivo: no se comunica como aplicada, nada retenido, y una vez recuperada la línea todo termina donde empezó y una petición nueva funciona. | T13 |
| Conexión perdida tras cualquier paso de la aplicación | En los dispositivos HTTPS la línea se corta tras cada conexión de una aplicación, una a una (un reenviador entre DENIS y el dispositivo simulado). Sea cual sea el punto de corte: si el dispositivo tiene el cambio, una fila activa del libro puede deshacerlo; «aplicada» solo se comunica cuando el dispositivo lo tiene; una vez recuperada la línea, la relectura y la liberación dejan el dispositivo como empezó. | T13 |
| Respuesta perdida tras una escritura correcta | El dispositivo aplica la escritura y la respuesta nunca llega: DENIS dice sin confirmar o aplicada (nunca fallida), el dispositivo tiene el cambio, una fila activa puede deshacerlo, DENIS no envía ninguna segunda escritura, la relectura de conciliación no cierra la fila como fallida y la liberación restaura. | T11 |
| Discrepancia en la relectura | El dispositivo responde éxito y no aplicó el cambio: nunca se comunica como aplicada. | T05 |
| Liberación tras un reinicio de DENIS | La base de datos se abre de nuevo, no se conserva nada en memoria; la fila activa está ahí y la liberación restaura el dispositivo. | T25 |
| El tiempo se agotó mientras DENIS estaba parado | Tras un reinicio pasada la hora de fin, la primera pasada de caducidad libera la acción vencida. | T26 |
| Valor cambiado entretanto | Otra persona cambia el dispositivo después de que DENIS actuara (saca la entrada o pone otra VLAN). La liberación no sobrescribe lo que hizo la otra persona y no deja la acción activa. | T19 |
| Petición duplicada | El mismo plan aplicado dos veces es un solo cambio (la segunda respuesta es una repetición de la primera). Se rechaza una petición nueva para un objetivo que tiene una acción activa. | T09 |
| Objetivo protegido | Un objetivo de la lista protegida propia del conector se rechaza en el plan y no se toca el dispositivo. | T16 |
| Objetivo «No tocar» | Un objetivo de la lista «No tocar» se rechaza en el plan. | T16 |
| Objetivo de infraestructura | Un objetivo que el inventario conoce como la puerta de enlace, o un enlace ascendente de switch, se rechaza en el plan. | T16 |

El arnés se comprueba a sí mismo: sus propias pruebas rompen una cosa cada vez en un dispositivo simulado (una credencial que aparece
en un registro, un objetivo que nada protege, un dispositivo que no termina donde empezó, uno que no muestra el cambio)
y exigen que el escenario correspondiente se ponga en rojo.

## Resultados del arnés

Ejecútelo con `cargo test --lib validation` (alrededor de medio minuto). Cada columna es un conector y **su acción
principal en la simulación**:

* Cisco: mover un puerto de acceso a la VLAN de cuarentena (`vmVlan`), responde un Catalyst 2960-X simulado.
* SNMP genérico: mover un puerto de acceso a la VLAN de cuarentena (`dot1qPvid`) en un switch simulado que responde todo el
  conjunto estándar, releyendo las listas de puertos de la VLAN.
* Palo Alto: bloquear un dispositivo mediante el grupo de direcciones **estático** (cambio candidato, commit parcial).
* FortiGate: bloquear un dispositivo mediante el grupo de direcciones.
* MikroTik: bloquear un dispositivo mediante la lista de direcciones.
* UniFi: bloquear un cliente cableado por su dirección de hardware (`block_sta`).

<!-- matrix:start -->
| Escenario | Cisco | SNMP genérico | Palo Alto | FortiGate | MikroTik | UniFi |
|---|---|---|---|---|---|---|
| El interruptor de emergencia bloquea las escrituras (se vuelve a mirar en la aplicación); una liberación sigue funcionando | pass | pass | pass | pass | pass | pass |
| El límite horario se mantiene | pass | pass | pass | pass | pass | pass |
| Credencial errónea: nada escrito, credencial en ningún registro | pass | pass | pass | pass | pass | pass |
| Credencial de solo lectura: nada escrito, sin éxito falso | pass | pass | pass | pass | pass | pass |
| Conexión perdida antes de la escritura | pass | pass | pass | pass | pass | pass |
| Conexión perdida tras cualquier paso de la aplicación (cada punto de corte) | not covered | not covered | pass | pass | pass | pass |
| Respuesta perdida tras una escritura correcta: estado desconocido, conciliación, sin segunda escritura | pass | pass | pass | pass | pass | pass |
| Discrepancia en la relectura: se declara éxito, nada aplicado | pass | pass | pass | pass | pass | pass |
| Liberación tras un reinicio de DENIS | pass | pass | pass | pass | pass | pass |
| El tiempo se agotó mientras DENIS estaba parado: se libera al volver a arrancar | pass | pass | pass | pass | pass | pass |
| Valor cambiado entretanto por otra persona: sin sobrescritura | pass | pass | pass | pass | pass | pass |
| Petición duplicada: un solo cambio | pass | pass | pass | pass | pass | pass |
| Objetivo protegido rechazado | not covered | not covered | pass | pass | pass | pass |
| Objetivo «No tocar» rechazado | pass | pass | pass | pass | pass | pass |
| Objetivo de infraestructura rechazado | pass | pass | pass | pass | pass | pass |
<!-- matrix:end -->

«No cubierto» significa que la simulación no puede producir la situación. Nada se omite en silencio: cada conector declara
sus escenarios no cubiertos en su prueba, y la prueba falla cuando la lista declarada y el resultado real difieren. Los
motivos:

<!-- reasons:start -->
- Cisco / Conexión perdida tras cualquier paso de la aplicación (cada punto de corte): al sustituto no se llega por una línea que se pueda cortar (no hay conexión TCP que cortar)
- Cisco / Objetivo protegido rechazado: el sustituto no tiene ningún objetivo protegido
- SNMP genérico / Conexión perdida tras cualquier paso de la aplicación (cada punto de corte): al sustituto no se llega por una línea que se pueda cortar (no hay conexión TCP que cortar)
- SNMP genérico / Objetivo protegido rechazado: el sustituto no tiene ningún objetivo protegido
<!-- reasons:end -->

Cómo leer la tabla y qué no muestra:

* Un pass es solo nivel de integración simulada (vea la tabla de niveles). Los dispositivos simulados se escribieron a partir de la
  documentación de los fabricantes y, cuando existe, de respuestas registradas en dispositivos reales; pueden estar equivocados respecto al
  dispositivo real.
* SNMP funciona sobre UDP. Una comunidad errónea, una petición perdida y una respuesta perdida se ven todas como silencio, así que en las dos columnas
  SNMP una credencial errónea termina **sin confirmar** (nunca aplicada, el dispositivo sin tocar, la liberación la cierra) en lugar
  de rechazada, y «conexión perdida» es una petición perdida. El propio transporte puede enviar un SET idéntico y absoluto hasta
  tres veces cuando no llega respuesta; el escenario permite exactamente eso y nada más.
* Un switch no tiene una lista propia de direcciones protegidas; un dispositivo detrás de un puerto está protegido por la lista «No tocar»
  y por las reglas de infraestructura, que tienen sus propias filas.
* Una aplicación que se detiene a medias puede dejar un objeto sin usar creado por DENIS (por ejemplo, un objeto de dirección de FortiGate que
  no está en ningún grupo). No aplica nada; la pasada de conciliación lo enumera como huérfano y una persona lo retira desde la
  página de Estado. El arnés retira esos objetos como lo hace esa página y después compara el dispositivo con donde
  empezó. MikroTik conserva a propósito dos reglas drop `DENIS managed` tras una liberación, así que no forman parte de la
  comparación.
* El arnés no prueba acciones simultáneas (dos pestañas del navegador en el mismo segundo), un reinicio del dispositivo, una retención de 24 horas
  ni ciclos repetidos. Esas son filas de laboratorio (T15 simultáneo, T18, T22, T23, T24).

### Conectores que no están en la matriz

Tienen pruebas propias con dispositivos simulados, ejecutadas por el mismo código de plan, aplicación y liberación, pero todavía no ejecutan
la lista de escenarios compartida. Es una carencia, no un pass.

- Meraki <!-- not-in-matrix:Meraki -->
- AWS <!-- not-in-matrix:Aws -->
- OPNsense <!-- not-in-matrix:Opnsense -->
- Hyper-V <!-- not-in-matrix:Hyperv -->
- SonicWall <!-- not-in-matrix:Sonicwall -->
- NSX <!-- not-in-matrix:Nsx -->
- WatchGuard <!-- not-in-matrix:Watchguard -->
- Check Point <!-- not-in-matrix:Checkpoint -->
- RADIUS Disconnect <!-- not-in-matrix:RadiusCoa -->
- Juniper SRX <!-- not-in-matrix:Juniper -->
- Azure <!-- not-in-matrix:Azure -->
- Proxmox <!-- not-in-matrix:Proxmox -->
- Cisco ASA <!-- not-in-matrix:Asa -->
- Cisco FTD mediante FDM <!-- not-in-matrix:FtdFdm -->
- Cisco FTD mediante FMC <!-- not-in-matrix:FtdFmc -->
- TP-Link Omada <!-- not-in-matrix:Omada -->
- Controlador inalámbrico Cisco Catalyst 9800 <!-- not-in-matrix:Ciscowlc -->

## Qué está probado a qué nivel, por conector

La última columna repite lo que dicen el registro de validación del proyecto y la página del conector; esta página
no añade ningún resultado de hardware propio. Todo lo que no se nombre allí no está validado en equipo real.

| Conector | Pruebas unitarias | Integración simulada (esta matriz) | API real | Hardware real |
|---|---|---|---|---|
| Cisco Catalyst (SNMP) | sí (evaluación de puertos, reglas de troncales y vecinos) | sí, VLAN de cuarentena | **Verificado en el entorno de pruebas DevNet de Cisco, 29 de octubre de 2026, DENIS 4.3.0:** Catalyst C9300-24UX (IOS XE 17.15.1, SNMPv2c) y Catalyst C9200CX-12P-2X2G (IOS XE 26.02.1, un switch compacto físico, SNMPv3). En cada uno: lectura de puertos y tablas MAC y de VLAN, la prueba de escritura, apagar y encender un puerto, y mover un puerto a una VLAN de cuarentena y devolverlo, cada cosa confirmada releyendo el switch. Vea más abajo. | Catalyst 2960-X (WS-C2960X-48TS-L, IOS 15.2(7)E4), SNMPv2c y v3: desactivar puerto, VLAN de cuarentena, liberación, rechazo de enlace ascendente. Las filas de fallo y seguridad de abajo no están registradas. |
| Control SNMP genérico (`dot1qPvid`) | sí | sí, un switch simulado que responde todo el conjunto estándar | ninguno registrado | **Ninguno.** No se ha validado ningún modelo de switch; un D-Link DGS-1100-08V2 dio un resultado parcial (apagar un puerto funciona; no hay tabla de reenvío ni objetos de VLAN por SNMP). |
| Palo Alto | sí | sí, el bloqueo por grupo de direcciones **estático** (y las demás vías de grupo estático en las pruebas propias del conector) | ninguno registrado | PA-220, PAN-OS 10.1.14-h9: bloqueo mediante el grupo dinámico de direcciones, bloquear un flujo, finalizar sesiones, cuarentena mediante el grupo dinámico. **El bloqueo por grupo estático no está probado en hardware.** El tiempo de expiración nativo se probó en el PA-220 (F6/F7) solo como red de seguridad. |
| FortiGate | sí | sí, bloqueo por grupo de direcciones | ninguno registrado | FortiGate 40F, FortiOS 7.2.3: bloquear dispositivo, bloquear un flujo, finalizar sesiones, cuarentena. No probado: IPv6, HA, modo VDOM, T02, T04, T11 a T15, T21 a T23. |
| MikroTik | sí | sí, bloqueo por lista de direcciones | ninguno registrado | E50UG, RouterOS 7.21.4: bloquear dispositivo, bloquear un flujo, cuarentena por dirección, finalizar sesiones (con requisitos previos); bloqueo por MAC y desconexión de un cliente Wi-Fi mediante CAPsMAN (hAP ax lite, 6 y 9 de noviembre de 2026, abajo); un bloqueo de un cliente detrás de un punto de acceso MikroTik funcionó en unos tres segundos (6 de noviembre de 2026). No probado: desactivar un puerto. |
| UniFi | sí | sí, **bloqueo de cliente por MAC** (`block_sta`) | ninguno registrado | Cloud Gateway Ultra (UniFi OS 5.1.33, Network 10.6.106): las dos acciones de política de cortafuegos; y, con un punto de acceso nanoHD, 29 de octubre de 2026, **solo para clientes inalámbricos**: el bloqueo por MAC (sin volver a unirse, liberación a mano y caducidad automática tras 5 minutos) y la desconexión Wi-Fi. **El bloqueo por MAC de un cliente cableado no está validado** (en el banco de pruebas el tráfico volvió antes de que se acabara el tiempo); las acciones de puerto no se han probado. |
| AWS | sí | no está en la matriz (pruebas propias con EC2 simulado, ejecutadas por el código de plan, aplicación, liberación y caducidad) | **Verificado en una cuenta de AWS de laboratorio (eu-central-1), 3 de noviembre de 2026:** el bloqueo de host mediante el grupo de seguridad de aislamiento y la cuarentena, encontrando la instancia por dirección IP privada, las cuatro etiquetas `denis-`, la liberación al caducar, el rechazo para una dirección que ninguna instancia tiene, los rechazos para identificadores de instancia y redes protegidos. No probado: IPv6, varias interfaces en una instancia, limitación de peticiones. | Categoría: nube (cuenta de laboratorio). No interviene ningún hardware. |
| Cisco FTD mediante FDM | sí | no está en la matriz (sus propias pruebas con dispositivo simulado) | **Bloqueo de dispositivo mediante el grupo de red verificado en el entorno de pruebas.** FTD 7.0.1-84 virtual en el entorno de pruebas DevNet de Cisco, 29 de octubre de 2026, DENIS 4.3.1: *Probar conexión*, plan, aplicación (`enforced`, releída, despliegue de unos 66 s), liberación (`restored`, unos 63 s), limpieza; inicio de sesión y tokens, listas, creación de objetos y grupos. No se ejecutó: cuarentena, reglas de flujo, HA, otras versiones de FTD. Vea [ftd_fdm.md](../nac/ftd_fdm.md). | **Ninguno.** (No es un FTD físico; DENIS muestra este método como «Verificado en el entorno de pruebas», sin la marca Experimental y sin los interruptores de laboratorio, y las demás acciones de FDM siguen siendo Experimental.) |
| Cisco FTD mediante FMC | sí | no está en la matriz (sus propias pruebas con dispositivo simulado) | **Bloqueo de dispositivo mediante el objeto dinámico verificado en el entorno de pruebas.** FMC 7.7.12 virtual en el entorno de pruebas DevNet de Cisco, 29 de octubre de 2026: *Probar conexión*, plan, aplicación (`enforced`) y liberación (`restored`), confirmadas por la relectura de DENIS y por un nuevo inicio de sesión en FMC (la asignación presente tras la aplicación, ausente tras la liberación); el objeto de prueba se eliminó. No se ejecutó: bloqueo mediante un grupo de red, cuarentena, reglas de flujo, despliegue. Vea [ftd_fmc.md](../nac/ftd_fmc.md). | **Ninguno.** (No es un FMC físico; DENIS muestra este método como «Verificado en el entorno de pruebas», y las demás acciones de FMC siguen siendo Experimental.) |
| Controlador inalámbrico Cisco Catalyst 9800 | sí (el inicio de sesión, los clientes y puntos de acceso leídos por RESTCONF, los rechazos, la desconexión y su nota sobre la tabla de clientes) | no está en la matriz (sus propias pruebas con controlador simulado) | ninguno registrado | **Ninguno.** No se ha usado ningún Catalyst 9800 real. Los modelos YANG, las hojas y el RPC de desconexión están documentados en los archivos YANG públicos de Cisco; la forma de la URL y la respuesta de la llamada RPC, el privilegio necesario para un usuario de solo lectura, `ip http authentication local`, el selector `fields` y el significado de `neigh-mac` son las mejores estimaciones (vea [ciscowlc.md](../nac/ciscowlc.md)). Una imagen 9800-CL comprueba los modelos y el inicio de sesión; los clientes y vecinos necesitan un punto de acceso real. |
| TP-Link Omada | sí (el inicio de sesión, el sitio, el bloqueo y la liberación, los rechazos, la lectura de clientes) | no está en la matriz (sus propias pruebas con controlador simulado) | **Verificado en un controlador real, 5 de noviembre de 2026:** Omada Controller 5.15.24.19 con un ER605 v2.30 y un EAP110(EU) v4.0. La página de identidad, el inicio de sesión, el sitio, los dispositivos, los clientes (la lista v1; este controlador responde 404 a la lista v2) y la marca `blocked` propia de un cliente; la llamada de bloqueo del propio controlador desconectó un cliente Wi-Fi en unos dos segundos y el cliente pudo volver a unirse justo después de la liberación. | **Ya no es Experimental (4.4.2, decisión del propietario).** Todavía sin probar: un bloqueo por DENIS de un cliente cableado y el efecto medido en su tráfico. |

### Puntos de acceso MikroTik: un conector o muchos

CAPsMAN es la forma de cubrir muchos puntos de acceso MikroTik con un solo conector (el conector del gestor lee y actúa sobre los clientes de los CAP); un punto de acceso independiente necesita un conector propio hasta que exista el flujo en bloque. El nuevo CAPsMAN se configuró en un E50UG real (RouterOS 7.21.4, solo el paquete `routeros`: el menú forma parte de él) con un hAP ax lite como punto de acceso el 6 de noviembre de 2026, y un teléfono se conectó a través de él; DENIS 4.4.3 lee ese gestor como poseedor de la nueva pila Wi-Fi. Un bloqueo del teléfono por MAC a través de ese conector lo desconectó de la Wi-Fi, se rechazó una unión mientras estaba bloqueado, el teléfono pudo volver a unirse cuando terminó el bloqueo (5 minutos), y la desconexión por sí sola sacó el teléfono en unos 3 segundos (volvió a unirse enseguida, como se esperaba): **verificado** el 9 de noviembre de 2026 (bloqueo por MAC, liberación y desconexión, con un punto de acceso bajo un gestor CAPsMAN). No probado: muchos puntos de acceso bajo un gestor. El paquete `wireless` antiguo y el CAPsMAN antiguo no están admitidos. Un router que no tiene ningún menú Wi-Fi responde que no tiene paquete Wi-Fi: Responder muestra los métodos Wi-Fi como no disponibles para él. Vea [mikrotik.md](../nac/mikrotik.md).

## Switches Cisco Catalyst en el entorno de pruebas DevNet de Cisco (29 de octubre de 2026)

Ejecutado con el DENIS 4.3.0 publicado contra un switch reservado en el entorno de pruebas DevNet de Cisco, con un puerto de prueba libre, una VLAN de cuarentena y una entrada MAC estática en el puerto para que DENIS tuviera un dispositivo que ubicar. Todo lo creado en los switches se retiró después y no se guardó nada en la configuración de arranque. Son resultados del entorno de pruebas: no son resultados del laboratorio del propietario, y no se conectó ningún cliente al puerto de prueba.

| Switch | Lectura | Prueba de escritura | Desactivar puerto y liberar | VLAN de cuarentena y liberar |
|---|---|---|---|---|
| Catalyst C9300-24UX, IOS XE 17.15.1, SNMPv2c | puertos, tabla MAC, tablas por VLAN, tabla de troncales | superada (escritura del mismo valor del estado del puerto y de la VLAN de acceso) | superada, confirmada releyendo el switch | superada, confirmada releyendo el switch |
| Catalyst C9200CX-12P-2X2G, IOS XE 26.02.1, SNMPv3 (authPriv, SHA-1 y AES-128, usuarios de lectura y de escritura separados) | puertos, tabla MAC, tablas por VLAN, ubicación determinada tras dos lecturas programadas | superada con el usuario de escritura | superada, confirmada releyendo el switch | superada, confirmada releyendo el switch |
| Pila Catalyst 9200L, dos C9200L-24P-4G, IOS XE 26.02.1, SNMPv3 (authPriv, SHA-1 y AES-128, usuarios de lectura y de escritura separados), 5 de noviembre de 2026, DENIS 4.4.0 | los puertos de ambos miembros por una sola dirección (Gi1/0/x y Gi2/0/x), los puertos de pila, tabla MAC, lista de VLAN, PoE | superada con el usuario de escritura | superada en un puerto del segundo miembro, confirmada releyendo el switch | superada en el mismo puerto, confirmada releyendo el switch |

Lo que mostraron además las ejecuciones en el entorno de pruebas:

* **Una pila** responde por todos sus miembros en una sola dirección. DENIS rechaza los puertos de pila (no son puertos físicos), el puerto de gestión y el enlace ascendente cuyo camino puede llevar la propia conexión de DENIS; un puerto de acceso corriente del segundo miembro se apaga y se mueve a la VLAN de cuarentena como uno del primero. No probado: un cliente en el puerto, retirar o recargar un miembro, LLDP.

* Las protecciones funcionaron como se diseñaron: la prueba de escritura se rechaza mientras la aplicación está apagada, las opciones de puerto permanecen ocultas hasta que la cuenta tiene el permiso, y un plan necesita el nombre del puerto tecleado y la contraseña.
* En el C9200CX, la consulta SNMPv2c con una comunidad no obtuvo respuesta (el switch funciona en modo seguro y Management está en una VRF aparte; no se aisló más la causa). SNMPv3 funcionó a través de esa VRF. Para IOS XE más nuevo, use SNMPv3.
* La familia del switch se muestra como «IOS» para IOS XE: cosmético.
* **No probado:** un cliente real en el puerto y el efecto en su tráfico, la retirada o el reinicio de un miembro de una pila, rechazos de agregación de enlaces y troncales en puertos reales, LLDP, SHA-256 y AES-256 para SNMPv3.
* **Cisco IOL en el entorno de pruebas Cisco Modeling Labs de Cisco DevNet (switches virtuales): no se afirma nada.** El switch virtual IOL L2 no devuelve ninguna tabla de reenvío por SNMP, así que DENIS solo leyó sus puertos y rechazó todas las acciones de puerto, como está diseñado (no adivina). Esa imagen no aceptó usuarios SNMPv3, así que allí no fue posible ninguna prueba SNMPv3.

## Lista de comprobación de laboratorio para el propietario

Para cada conector, en equipo real, con las notas de prueba de hardware del proyecto (un cliente sonda, un registro de lo que respondió el
dispositivo) y una forma de inyectar fallos (un enlace cortado, una respuesta perdida). Ejecute primero la autoprueba
guiada (`denis nac selftest`, con DENIS en ejecución sobre la misma base de datos: desde la 4.11.0 su comprobación de
caducidad falla cuando el servidor no terminó el bloqueo a tiempo); las filas de abajo son
las que la matriz no puede responder. Registre cada resultado por dispositivo, acción, método y versión en el registro de validación, no en esta matriz.

1. **T02 fallo de credencial.** Ponga un secreto erróneo, Probar, y después Bloquear. Esperado: rechazado, nada escrito, el secreto en ningún
   registro. (La matriz muestra el comportamiento de DENIS contra un dispositivo simulado que rechaza la credencial.)
2. **T11 y T12 respuesta perdida, T13 conexión caída.** Retrase la respuesta de la escritura más allá del tiempo de espera de DENIS; por separado, descarte
   el tráfico al dispositivo durante una escritura. Esperado: *sin confirmar* (nunca «rechazado, nada cambiado»), la sonda muestra
   el estado real, la relectura cierra la fila, la liberación funciona.
3. **T14 interruptor de emergencia, T15 límite horario.** Incluido el caso simultáneo (dos pestañas, el mismo segundo) que la matriz no
   cubre.
4. **T25 liberación tras reinicio.** Bloquee, pare DENIS, arránquelo, libere. Esperado: el dispositivo vuelve a donde empezó.
5. **T26 caducidad mientras DENIS está parado.** Bloquee durante cinco minutos, pare DENIS antes del final y arránquelo después. Esperado: la
   acción se libera al arrancar. En el **Palo Alto** con el tiempo de expiración nativo activado: la etiqueta debe desaparecer unos
   15 minutos después del final del bloqueo aunque DENIS no vuelva nunca; después amplíe un bloqueo con el tiempo de expiración activado y compruebe
   que la etiqueta vive hasta el nuevo final. (El tiempo de expiración nativo sigue desactivado de forma predeterminada hasta que se haya ejecutado esto.)
6. **T19 edición simultánea.** Cambie el dispositivo a mano mientras DENIS actúa y después de que haya actuado; DENIS no debe deshacer su cambio.
7. **Aplicación interrumpida.** Corte la línea al dispositivo entre dos escrituras de una acción (FortiGate: después del objeto de
   dirección, antes del miembro del grupo; Palo Alto: después del cambio candidato, antes del commit). Esperado: la página de Estado
   enumera el objeto sin usar como huérfano, retirarlo funciona y el dispositivo no tiene ningún bloqueo.
8. **Solo SNMP.** Con una captura de paquetes en el switch, una respuesta perdida: el mismo SET de la misma VLAN llega hasta tres
   veces y no se escribe ningún otro valor. Después, una comunidad de escritura errónea: nada cambia en el switch.
9. **T18 reinicio, T22 repetición (20 ciclos), T23 resistencia (24 horas), T24 dos instancias.** Reinicio del dispositivo y de DENIS durante una acción, veinte ciclos de aplicar y liberar seguidos, una prueba de resistencia de 24 horas y dos instancias de DENIS contra un dispositivo; cada una debe terminar con el dispositivo releído en el estado esperado.

Cuando una fila de laboratorio pasa, la matriz no cambia: el resultado de hardware va al registro de validación para ese dispositivo, acción
y versión. Cuando una fila de laboratorio falla, añada primero la situación al dispositivo simulado (para que siga encontrándose) y después corrija el
conector.

<!-- source-sha256: 843942e2189cc8575a4cbe0494d1eb1797a07407e08e234eb72ff90ea7987c03 -->
