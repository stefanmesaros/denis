# Cobertura de controles e historial de postura

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/coverage.md).*

**Hallazgos → Cobertura** muestra cuáles de sus dispositivos conocen sus herramientas de gestión, de directorio, de
análisis y de protección de endpoints, emparejados por nombre o dirección. **Hallazgos → Postura** guarda una vez al
día las cifras que DENIS ya muestra en otros sitios, para que pueda ver si las cosas mejoran, y permite a un
administrador fijar un objetivo para cualquiera de ellas.

DENIS no instala agentes, no comprueba si un producto de protección de endpoints funciona de verdad y no decide su
política. Muestra dónde no llegan las herramientas por las que ya paga, y es explícito sobre los casos en los que no
puede saberlo. Esa distinción es el sentido de toda la página:

* **Sin gestionar** significa que DENIS buscó este dispositivo en esa herramienta y no lo encontró. La celda siempre
  dice qué se buscó: «No device called reception-pc in Intune (synced 3 hours ago)».
* **Sin coincidencia** significa que DENIS no tenía nada con lo que buscar el dispositivo (ningún nombre utilizable,
  ninguna dirección). *No* es un hueco y nunca genera un hallazgo sobre un control ausente; es algo que corregir en
  sus registros.

Todas las integraciones en las que se apoya esta página son **Experimental** (vea la etiqueta *Experimental* en cada
tarjeta de fuente). Qué se comprobó, y contra qué, está en [lo que se verificó](nac/validation.md).

## Controles y fuentes

| Control | Lo responde | Cubierto cuando el registro emparejado… | Con fallos cuando… | Se aplica a |
|---|---|---|---|---|
| **MDM** | Intune, Jamf Pro | existe y es reciente | Intune lo declara no conforme (no se cuenta un dispositivo que Intune aún no ha evaluado o que está en su periodo de gracia) | ordenadores, portátiles, mini PC, clientes ligeros, teléfonos, tabletas |
| **Directorio** | Entra ID, Active Directory | existe y es reciente | el registro de Entra solo está *registrado*, no unido | ordenadores, portátiles, mini PC, clientes ligeros, servidores, máquinas virtuales, servidores de bases de datos, hipervisores |
| **Análisis de vulnerabilidades** | Nessus / Tenable.io | el escáner tiene un análisis reciente de la dirección del dispositivo, también uno que no encontró nada (4.11.0) | el análisis más nuevo es más antiguo que el límite (30 días de forma predeterminada) | todos los dispositivos con dirección, excepto los dispositivos industriales (abajo) |
| **Protección de endpoints (EDR)** | Microsoft Defender for Endpoint | existe, es reciente y está incorporado | el sensor no está activo | ordenadores, portátiles, mini PC, clientes ligeros, servidores, máquinas virtuales, servidores de bases de datos |

El inventario de la nube (Azure, AWS, GCP) se muestra como contexto en un dispositivo, pero no es un control. El
responsable y el estado de revisión de un dispositivo siguen siendo hallazgos (`critical_no_owner`, `unreviewed`), no
columnas de la matriz.

**Defender y el inicio de sesión compartido (4.10.1).** Cuando la importación de Defender usa el inicio de sesión de
la fuente Entra ID, su dirección de API debe ser un host de Microsoft Defender (`*.securitycenter.microsoft.com`,
`*.security.microsoft.com` o los mismos nombres bajo `microsoft.us`); un ajuste guardado con otra dirección deja de
sincronizar y lo dice. Con credenciales propias se puede usar cualquier dirección `https://`.

**Cómo se ejecutan las importaciones (4.5.0).** Cada importación (Active Directory, Jamf Pro, Defender for Endpoint,
Azure, AWS, GCP y, desde 4.6.2, también la importación de Entra ID / Intune, tanto para *Sincronizar ahora* como solo
en el líder de HA) guarda el registro de su última ejecución: cuándo se intentó por última vez, cuándo tuvo éxito por
última vez, su último error y cuántas ejecuciones seguidas fallaron. La API de ajustes de la importación lo devuelve
(`last_run`, vea [API](api.md)), de modo que una sincronización que falla continuamente se puede ver y no
solo en el registro del servidor. Solo se ejecuta una sincronización de una fuente a la vez; un *Sincronizar ahora*
mientras se ejecuta la programada responde «A sync of this source is already running». La sincronización programada
toca un intervalo después de la última ejecución correcta, también cuando esa ejecución no encontró nada (antes volvía
a empezar cada hora), y se vuelve a intentar en la siguiente comprobación horaria tras un fallo. Se ejecuta solo en el
líder de HA. Un listado que se detiene antes de tiempo no se da por completo: una página sin filas que aún indica una
página siguiente se sigue; un listado más largo que el límite de páginas, una página de Jamf vacía antes del total
declarado y un enlace de página siguiente hacia una dirección distinta de la configurada terminan la sincronización
con un error, y no se importa ni se elimina nada de esa fuente. La dirección del servidor Jamf debe ser `https://`, y
un archivo de clave de GCP debe indicar el propio punto de conexión de tokens `https://…googleapis.com` de Google.
Desde 4.6.2 la búsqueda de Active Directory está paginada (500 objetos por página), así que se importa un dominio con
más equipos de los que el controlador de dominio devuelve en una sola respuesta (1000 de forma predeterminada); más de
200 000 objetos de equipo bajo el DN base terminan la sincronización con un error. Desde 4.7.0 se acepta una dirección
`ldap://` (no `ldaps://`) con una advertencia en la consola: la contraseña de enlace cruza la red en claro en cada
sincronización. El ajuste **Acepto una dirección ldap:// sin cifrar** solo oculta esa advertencia; no cambia nada más.
Las importaciones escriben en la tabla compartida de una en una, de modo que una importación nunca elimina filas que
otra está guardando en ese momento.

Una fuente gestiona solo algunas plataformas: Jamf, Apple; Active Directory, Windows; Defender, todo menos Android.
DENIS lee la plataforma de su suposición del sistema operativo (o del que usted introdujo). Cuando la plataforma se
conoce y ninguna herramienta activada para el control la gestiona, la celda indica **Desactivado**, no Sin gestionar.
Cuando la plataforma es desconocida, cuentan todas las herramientas.

Los dispositivos que quedan fuera de la matriz son el propio equipo de DENIS, los duplicados fusionados y los
dispositivos cuyo estado es *retirado*, *perdido* o *robado*.

## Los nueve estados de una celda

Se evalúan en este orden; gana el primero que se aplique.

| Estado | Significado |
|---|---|
| **n/d** | el control no se aplica a este tipo de dispositivo (una cámara no tiene MDM) |
| **Desactivado** | no hay ninguna herramienta activada para este control, o ninguna gestiona la plataforma de este dispositivo |
| **Desconocido** | todas las herramientas activadas para el control están desactualizadas (nada sincronizado durante el doble de su intervalo más una hora) o nunca han sincronizado. La celda dice desde cuándo. En el análisis, también cuando el escáner tiene el dispositivo pero no da la fecha del análisis (4.11.0): importar otra vez el mismo resultado no convierte el análisis en reciente |
| **Cubierto** | una herramienta reciente tiene un registro que coincide con el dispositivo |
| **Con fallos** | cubierto, pero la herramienta dice que algo va mal (vea la tabla anterior). Cuando coinciden varias herramientas (Intune y Jamf), gana cualquier Cubierto |
| **Exento** | un administrador aceptó el riesgo del hallazgo que esta celda generaría, así que la celda se muestra como tal y se cuenta aparte |
| **Ambiguo** | el nombre por el que se conoce el dispositivo corresponde a más de un dispositivo o registro en al menos una herramienta reciente, así que no se emparejó con ninguno |
| **Sin coincidencia** | el dispositivo no tiene ningún nombre utilizable (solo uno automático, un UUID, `localhost` o un valor predeterminado del fabricante) ni dirección con la que buscarlo |
| **Sin gestionar** | DENIS pudo buscar el dispositivo y ningún registro coincidió |

El **porcentaje de cobertura** de un control es cubiertos ÷ (cubiertos + con fallos + sin gestionar). Sin
coincidencia, ambiguo, desconocido, exento y n/d quedan fuera de él y se muestran a su lado, nunca ocultos: la cifra
trata de lo que se pudo comprobar.

Los dispositivos industriales (OT) indican **n/d** en el análisis a menos que un administrador marque *Contar los
dispositivos industriales (OT) en el análisis de vulnerabilidades* en *Ajustes de cobertura*, en la página Cobertura:
el análisis activo puede alterar controladores frágiles. En el mismo cuadro se fija la antigüedad máxima de un
análisis (de 1 a 365 días).

## Cómo se empareja un dispositivo con un registro

Un solo mecanismo de emparejamiento sirve a la vista de cobertura y a todas las importaciones, así que la página CMDB,
el panel del dispositivo y la matriz coinciden. Gana la primera regla que decide:

1. **Dirección** (para registros que la incluyen, como un equipo del escáner): la tiene ahora exactamente un
   dispositivo. Los registros de Defender son distintos desde la 4.10.1: su dirección es donde estuvo el equipo por
   última vez, que puede ser una red doméstica, así que primero deciden sus nombres, y la dirección solo cuenta cuando
   ningún nombre encuentra un dispositivo y Defender vio allí el equipo en el último día.
2. **Nombre completo**, exacto (sin distinguir mayúsculas y sin contar un punto final): exactamente un dispositivo y
   exactamente un registro en esa herramienta.
3. **Nombre corto**: la primera etiqueta de un nombre (`reception-pc` de `reception-pc.contoso.local`), cuando lo
   tienen un solo dispositivo y un solo registro. Una coincidencia así se etiqueta como «coincidencia por nombre
   corto». Active Directory guarda nombres completos y DHCP suele anunciar el corto, así que sin esta regla una fuente
   AD casi nunca coincidiría.
4. Un nombre que tienen varios dispositivos o registros es **ambiguo**, y el registro no se empareja con ninguno.
5. En cualquier otro caso, no hay coincidencia.

Nada es aproximado: ni distancia de edición, ni subcadena, ni prefijo más allá de la primera etiqueta. Los nombres de
un dispositivo son los que anuncia (DHCP, mDNS) y, en último lugar, el nombre introducido en el registro. Un nombre
tecleado en el registro nunca es la única base para «Sin gestionar»: un dispositivo que no anuncia un nombre propio
indica Sin coincidencia. Los registros que no coinciden con ningún dispositivo se enumeran en **En sus herramientas,
no vistos por DENIS** (para los usuarios que pueden ver todos los sitios); a menudo son legítimos (un portátil que no
está, una red que DENIS no vigila) y nunca se cuentan como huecos.

## No gestionado por ninguna herramienta

La pregunta que un responsable de seguridad hace primero: *¿qué hay en mi red que nada gestiona?* En Dispositivos, el
botón **No gestionado por ninguna herramienta** (y un mosaico en el Panel, y el primer paso de la guía de
configuración) la responde con lo que DENIS ya sabe. No se pide nada nuevo a la red ni a sus herramientas.

![No gestionado por ninguna herramienta](../../docs/img/not-managed.png)

Cada dispositivo recibe una de cinco respuestas, obtenidas a partir de sus celdas y de lo que además lo gestiona:

| Respuesta | Qué significa |
|---|---|
| **Gestionado** | Un control tiene el dispositivo (cubierto, o una herramienta informa de un problema con él), o alguien lo introdujo a mano, o el propio DENIS lo lee a través de un switch o conector que respondió en los últimos 7 días. |
| **Sin gestionar** | Se preguntó a todos los controles a los que se podía preguntar y el dispositivo no está. Al menos un control lo buscó y no lo encontró, y ninguno de los demás se quedó sin poder buscar. |
| **No se puede determinar** | Al menos un control no pudo buscar (sin nombre utilizable, un nombre compartido con otro dispositivo, una fuente desactualizada), o un switch o conector vinculado al dispositivo no se ha leído últimamente. DENIS nunca lo llama gestionado, y nunca «sin gestionar». Se muestra tan grande como «sin gestionar»: corregir un nombre suele ser el paso siguiente. |
| **Ninguna herramienta conectada** | No hay ninguna herramienta activada para ningún control que se aplique al dispositivo. La respuesta honrada en una instalación sin integraciones. |
| **No se aplica ninguna herramienta** | Ninguno de los cuatro controles se aplica a este tipo de dispositivo (un PLC, por ejemplo). |

Un riesgo aceptado (una celda *Exento*) se juzga por lo que ocultaba: un «sin gestionar» aceptado sigue siendo «sin
gestionar» y se cuenta como *riesgo aceptado*; un informe de problema aceptado sigue significando que una herramienta
tiene el dispositivo. Un dispositivo que una persona marcó como **revisado** (Dispositivos, «Marcar todos los
mostrados como conocidos») sale de la lista y se cuenta aparte; «incluir revisados» lo devuelve.

Cada dispositivo tiene una ficha de pruebas (en la lista y en la parte superior del panel del dispositivo): desde
cuándo y cómo lo vio DENIS (DHCP, mDNS, dirección, puerto de switch con cuánto hace, VLAN, análisis activo), qué
parece y por qué, con quién habla (o que DENIS no tiene registro, lo que no es lo mismo que «con nadie»; se leen las 500
conexiones más recientes, así que para un dispositivo con más el número es «al menos» y un contacto con Internet que no
estaba entre ellas es «no se sabe», un `talks_to_internet` vacío en el CSV), una línea
por control que dice qué se buscó y cuándo, qué podría gestionarlo (qué herramientas conectar y si el dispositivo se
puede leer como equipo de red) y su responsable. Asigne un responsable a los dispositivos seleccionados desde la
lista; es el campo de responsable habitual. La lista se puede filtrar por respuesta, texto, responsable (o sin
responsable), sitio y revisado, y exportarse a CSV para un ticket.

Como todas las fuentes de aquí, esto es Experimental: compruebe algunas de las respuestas antes de fiarse de ellas.

## Hallazgos

| Hallazgo | Gravedad | Se genera para |
|---|---|---|
| `critical_unmanaged` | media | un dispositivo calificado como alto o crítico que está *sin gestionar* o *con fallos* en MDM o EDR |
| `not_vulnerability_scanned` | baja | un dispositivo *sin gestionar* o *con fallos* en el análisis |
| `coverage_unmatched` | informativa | un dispositivo *sin coincidencia* o *ambiguo* en alguna parte: nombres que corregir |

No se genera ninguno a partir de Desconocido, Desactivado o n/d, y un nombre que falta nunca crea un hueco. Como
todos los hallazgos, tienen una instancia por dispositivo, pueden llevar un elemento de trabajo y se puede aceptar su
riesgo: la celda de la matriz indica entonces **Exento**. No crean ninguna exposición.

Uno de estos abierto sigue abierto mientras la celda es **Desconocido**: una herramienta que no ha sincronizado no es
una corrección, así que el hallazgo no se resuelve (y un elemento de trabajo sobre él no se verifica) hasta que una
sincronización reciente lo diga. Del mismo modo, cualquier hallazgo al que espere un elemento de trabajo sigue abierto
mientras su dispositivo no se vea durante una semana: un dispositivo apagado no es un dispositivo corregido. (Sin
elemento de trabajo, un hallazgo de un dispositivo que no se ve durante una semana se resuelve como antes.) Desde 4.5,
además: un elemento de trabajo comprobado contra el registro solo se verifica mientras su dispositivo está en línea
(un dispositivo fuera de línea sigue *pendiente*, como ya hacía la comprobación de comportamiento); desde la 4.10.1, una comprobación de comportamiento de un
contacto con otro dispositivo local solo se verifica cuando DENIS registró tráfico del dispositivo con dispositivos locales en el
último día, porque el tráfico hacia Internet no dice nada al respecto; desde la 4.11.0 los días de una comprobación de
comportamiento cuentan solo el tiempo en que el dispositivo estaba en línea y DENIS registraba su tráfico, y volver a
analizar una dirección que el dispositivo ya no tiene no demuestra nada (se repite en la nueva); una lectura de
banner que no devuelve nada mientras el puerto del banner sigue abierto (un tiempo de espera agotado) conserva los
banners leídos antes, de modo que `eol_software`, `kev_software`, `ai_server_open` y similares no se resuelven por una
lectura fallida;
y un dispositivo con varios CVE de explotación conocida tiene una instancia de `kev_software` por CVE (cada una se
abre y se corrige por separado; las instancias de 4.4 y anteriores, una por dispositivo, se resuelven una vez y en su
lugar se abren las de cada CVE). El «desde» de la página Hallazgos es el comienzo de la instancia abierta más antigua
de ese tipo en los dispositivos enumerados.

A la importación de Entra ID / Intune le toca según su propia última sincronización: Active Directory, Jamf, Defender
y las nubes guardan sus filas en la misma tabla pero sincronizan con sus propios intervalos y no la retrasan. La
importación del escáner de vulnerabilidades primero obtiene todo y solo lo guarda cuando toda la descarga ha
funcionado, así que una sincronización que falla a medias conserva las filas anteriores (y se vuelve a intentar en la
siguiente comprobación horaria); un hallazgo se cierra solo cuando **el mismo análisis** se ha ejecutado de nuevo y ya
no lo incluye (4.10.1; antes, el análisis más reciente de cualquier tipo que incluía el equipo lo reemplazaba todo).
Por eso un análisis de descubrimiento, o de un solo complemento, ya no hace que los resultados de un análisis completo
parezcan corregidos. La consecuencia: un problema que usted ha corregido sigue abierto hasta que el análisis que lo
encontró se ejecute de nuevo, o hasta que usted elimine ese análisis en el escáner. Un hallazgo que incluyen varios
análisis se muestra una vez, con la fecha del más reciente. DENIS lee los 20 análisis completados más recientemente;
los hallazgos de un análisis incluido que está en marcha o no se leyó quedan como estaban.

## Historial de postura

Una vez al día, poco después de medianoche (después de las 00:15, hora local de la consola), DENIS escribe una fila
por cada sitio que tiene dispositivos, más una para todos los sitios juntos, cada una calculada a partir de sus
propios dispositivos (una mediana o un porcentaje no es una suma). Si la consola estaba apagada a medianoche, toma la
muestra en la primera oportunidad de ese día; un día en el que estuvo apagada por completo no tiene fila y el gráfico
muestra un hueco. El historial empieza cuando empieza la función y nunca se reconstruye. Las filas se conservan 1100
días. Los administradores pueden pulsar *Tomar una muestra ahora* para sustituir las filas de hoy, por ejemplo tras
una gran limpieza. Cuando el trabajo de hallazgos no se ha completado durante más de una hora (la página Estado lo
nombra), la muestra diaria espera en lugar de guardar las cifras del día en que se estropeó. Los datos de
demostración solo cuentan en las filas de los sitios de demostración (vea
[datos de demostración](operations.md#datos-de-demostración-y-empezar-de-cero-borrar-todos-los-datos)).

Una cifra que no se aplica en un día está **ausente**, nunca es 0: ninguna corrección verificada en 30 días, o un
control para el que no hay nada activado. No hay una puntuación compuesta y ninguna cifra se pondera frente a otra.

| Métrica | Significado | Mejor |
|---|---|---|
| Dispositivos | dispositivos del registro (sin contar este equipo, los fusionados ni los retirados) | – |
| Dispositivos que no se pudieron identificar / que nadie ha revisado / críticos sin responsable | hallazgos abiertos de ese tipo, riesgo no aceptado | más bajo |
| Dispositivos con un hallazgo de gravedad alta | dispositivos con un hallazgo abierto alto o crítico | más bajo |
| Dispositivos con una vulnerabilidad de explotación conocida | dispositivos de la lista de exposición por una vulnerabilidad de explotación conocida | más bajo |
| Dispositivos que ejecutan software sin soporte | hallazgos `eol_software` abiertos | más bajo |
| Dispositivos en la lista de exposición | vea el Panel | más bajo |
| Incidentes abiertos | aún sin confirmar | más bajo |
| Infracciones de segmentación en los últimos 7 días | alertas por encima de informativa | más bajo |
| Elementos de trabajo abiertos / vencidos | todos menos los verificados / pasada la fecha límite | más bajo |
| Mediana de días hasta una corrección verificada | sobre los elementos verificados en los últimos 30 días | más bajo |
| Cobertura por control (MDM, directorio, análisis, EDR) | el porcentaje de cobertura | más alto |
| Sin gestionar / no se pudo buscar, por control | las celdas en esos estados (sin coincidencia y ambiguas juntas) | más bajo |

Cuando cambia la definición de una cifra (o se añade una), DENIS sube su versión de métricas y los gráficos marcan el
primer día contado de la nueva forma, para que un cambio de definición nunca se confunda con una tendencia.

## Objetivos

Un administrador puede fijar una meta para una métrica en un sitio (o en todos), opcionalmente antes de una fecha. Un
objetivo se **cumple** cuando el valor es igual o menor que la meta (en una cifra en la que menos es mejor) o igual o
mayor (cuando más es mejor). Junto a cada objetivo, DENIS muestra el valor de hoy, si se cumple, el cambio en 7 y 30
días y, cuando hay una fecha límite, una frase sencilla sobre el ritmo a partir de la recta ajustada a las últimas 30
muestras (hacen falta al menos 7): «At the current pace (−0.4 a day) this reaches 5 around 12 November, after the due
date of 1 November.», o «Moving away from the target.», o «Not enough history yet». No hay probabilidades. Los
objetivos son solo informativos: no se notifica nada cuando uno deja de cumplirse. Una cifra que mide un tamaño (el
número de dispositivos) no puede tener objetivo.

Los objetivos y la fila de todos los sitios solo son visibles para quienes pueden ver todos los sitios; los demás ven
los sitios que pueden leer.

## API

Los puntos de conexión se enumeran en [la referencia de la API](api.md): `GET /api/coverage`,
`GET /api/coverage/unmatched`, `GET /api/assets/{id}/coverage`, `GET /api/unmanaged`, `GET /api/export/unmanaged.csv`, `GET /api/assets?management=`, `GET`/`PUT /api/coverage/settings`,
`GET /api/posture`, `POST /api/posture/sample` y los puntos de conexión de objetivos en `/api/posture/goals`.
Los hallazgos de detección se enumeran en [Reglas de detección](detection-rules.md).

<!-- source-sha256: cd5cf80f70ccfbc831f6e41c9da3059fa39adfe35e2f83bff439d93c04e02a9f -->
