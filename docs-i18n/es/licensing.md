# Licencias

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/licensing.md).*

La edición Community se distribuye como binarios precompilados y firmados bajo la DENIS Community License.
Los términos completos están en `LICENSE`, en la raíz del repositorio; esta página es un resumen, no sustituye a su
lectura.

## Edición Community

Se puede usar gratis con **fines personales u otros fines no comerciales**, en una sola instalación que supervise
**hasta 100 dispositivos**. Esto cubre una red doméstica o probar DENIS.

## Evaluación por parte de una organización

Una empresa, entidad sin ánimo de lucro, organismo público u otra organización puede usar la edición Community **sin
coste durante 30 días, contados desde la primera instalación**, para evaluar y hacer demostraciones de DENIS, con hasta
100 dispositivos. El periodo no vuelve a empezar si DENIS se instala de nuevo en otra máquina. Es para evaluación, no
para llevar sus operaciones con DENIS: pasados los 30 días, deje de usarlo u obtenga una licencia comercial. DENIS no se
desactiva solo pasados 30 días y la comprobación de licencia no los cuenta: la condición está en la licencia (`LICENSE`,
cláusula 2A).

## Uso comercial

Más allá de la evaluación anterior, cualquier uso por parte o por cuenta de una empresa, entidad sin ánimo de lucro,
organismo público u otra organización (sea cual sea el número de dispositivos), y cualquier instalación que supere el
límite de 100 dispositivos, requiere una **licencia comercial**. Consulte `LICENSE-COMMERCIAL.md`, en la raíz del
repositorio, para saber cómo obtenerla.

## Niveles

| Edición | Dispositivos contados |
| --- | --- |
| Community | 100 |
| DENIS 500 | 500 |
| DENIS 5000 | 5.000 |
| DENIS 20000 | 20.000 |
| Por encima de eso | a petición |

Cualquier licencia puede actuar además como licencia MSP: no hay ninguna edición ni indicador MSP aparte (consulte
[Clientes de un MSP](#clientes-de-un-msp-cubiertos-por-la-licencia-del-msp)).

DENIS todavía no se vende. Las licencias comerciales se emiten de forma individual y sin coste a petición; no hay
compra en autoservicio. No se ofrece soporte como servicio. Si le interesa, póngase en contacto a través del formulario
de <https://usedenis.com/evaluation/>.

## Cómo se cuentan los dispositivos

Un **dispositivo** es un dispositivo físico, no una dirección de hardware: las filas que DENIS ha fusionado en una sola
identidad cuentan una vez (vea los grupos de identidad en Red). Un dispositivo **cuenta mientras está activo**: visto en
los últimos **30 días**. Una licencia puede llevar una ventana distinta (`count_window_days`, de 7 a 365); la consola
muestra la ventana en vigor.

![Ajustes, Sistema, Licencia: el nivel DENIS 500, los dispositivos activos en los últimos 30 días y cuántos se conocen](../../docs/img/settings-license.png)

* Mientras los dispositivos activos quepan en el límite, la lista Dispositivos permanece **completa**: los dispositivos
  que no se han visto desde hace tiempo también aparecen, solo que no cuentan.
* Por encima del límite, la lista (y su CSV, el informe imprimible, el inventario de software y las demás listas que se
  construyen a partir de ella) se recorta al límite. Los dispositivos conservados se eligen siempre del mismo modo:
  **primero los activos**, después por clase, **servidores, luego dispositivos OT/ICS, luego portátiles y equipos de
  sobremesa, luego teléfonos y tabletas, luego todo lo demás** (impresoras, IoT, cámaras, dispositivos de tipo
  desconocido) y **al final la infraestructura de red** (switches, puntos de acceso, routers, cortafuegos: cuentan, pero
  son los primeros que quedan fuera de la lista); después, el id más bajo. El conjunto no cambia de una hora a otra; un
  dispositivo sale de él solo cuando deja de estar activo o aparece otro más importante. Si DENIS se ha equivocado,
  establezca el tipo de un dispositivo en sus datos.
* **La detección, las alertas y la protección nunca se detienen.** Todos los dispositivos se supervisan, figuren o no en
  la lista.

Un aviso muestra los recuentos («Se muestran 100 de 140 dispositivos. 120 estuvieron activos en los últimos 30
días...»), y se genera una vez una alerta de gravedad baja cuando se empieza a superar el límite.

## Qué cambia sin licencia

No se inutiliza nada. La detección, las alertas y todo lo que le mantiene a salvo sigue funcionando exactamente igual,
en todos los dispositivos que DENIS encuentra. Lo que se limita es la **lista que se puede consultar**: pasado el límite
de 100 dispositivos, la página Dispositivos (y su CSV y su informe imprimible) muestra 100 dispositivos, elegidos como
se describe arriba, de modo que son siempre los mismos y no 100 distintos cada vez. Un aviso explica por qué, con los
recuentos, siempre que supere el límite o no se pueda verificar un archivo de licencia (caducado, editado o emitido para
una compilación distinta).

## Instalar una licencia

Una licencia es un pequeño archivo de texto firmado: la licencia, su firma y, desde la 4.11.0, una segunda firma,
poscuántica (SLH-DSA-SHA2-128s), en la tercera línea. Un archivo con dos líneas sigue siendo válido. Decide la primera
firma: cuando la tercera línea está y no se verifica, DENIS lo dice y la licencia sigue contando. DENIS anterior a la
4.11.0 lee solo las dos primeras líneas, y su consola rechaza un texto más largo: pegue allí solo esas dos. La forma
más sencilla: **Ajustes → Sistema →
Licencia** (un administrador), pegue el contenido completo del archivo y guarde: se verifica de inmediato, sin
necesidad de reiniciar, y si
no se verifica la página indica por qué. Es lo que debería usar la mayoría de las instalaciones.

Como alternativa, un archivo en disco funciona igual y surte efecto al arrancar:

```bash
denis serve --db denis.db --license-file /path/to/license.key
# or, for the full discovery/detection mode:
denis run --license-file /path/to/license.key
```

`DENIS_LICENSE_FILE` funciona igual como variable de entorno. Una licencia pegada en Ajustes → Sistema → Licencia
siempre tiene prioridad sobre `--license-file` si ambas están presentes. Desde la 4.5, una licencia pegada que se
verifica pero no está en vigor (caducada más allá de su periodo de gracia, o hecha para otra instalación) se rechaza con
el motivo y no se cambia nada, de modo que pegar un archivo antiguo ya no puede sustituir a uno válido.

El plazo de una licencia cuenta desde la primera vez que esta instalación la verificó (su hora de activación, guardada
en la base de datos). Desde la 4.5 esa hora se escribe una sola vez: un momento en que la base de datos no se puede
leer (un almacén ocupado, una conmutación por error) o un valor guardado que no se puede leer ya no vuelven a iniciar el
plazo.

La licencia corresponde a la instalación de nivel superior que tiene consola: su propia instancia si es una sola
empresa, o el maestro del MSP si es un MSP. Los agentes que informan a un maestro nunca necesitan licencia propia; el
límite y las condiciones se aplican a la instalación en su conjunto, no por agente. Un cliente que ejecuta su propio
maestro y está vinculado a un MSP queda cubierto por la licencia del MSP (más abajo).

La validez de una licencia se cuenta **desde la primera vez que se verifica en esa instalación**, no desde el día en que
se emitió.

**Una licencia se emite para una instalación.** Ajustes → Sistema → Licencia muestra el ID de esta instalación (un
identificador aleatorio que creó una vez; nunca cambia y no es secreto). Envíelo con su pedido, y la licencia que reciba
funciona solo en esa instalación: copiada a otro servidor, allí se rechaza, y ese servidor se queda en la edición
Community. No se envía nada en línea para ello: usted transmite el ID, así que funciona totalmente aislado de la red. El
ID se guarda en la base de datos de DENIS, de modo que restaurar una copia de seguridad en un servidor de sustitución lo
conserva (y con él la licencia). Las licencias emitidas antes de que existieran los ID de instalación no están
vinculadas a ninguno y siguen funcionando exactamente como antes.

La caducidad se juzga con un reloj de licencias que nunca va hacia atrás: atrasar el reloj del sistema no alarga una
licencia. Las pequeñas correcciones (NTP y similares, de hasta 10 minutos) se toleran.

**Cuando el reloj del servidor salta hacia delante** más de 31 días (4.10.1), la fecha puede estar simplemente mal,
por ejemplo tras agotarse la pila del reloj. DENIS no adopta entonces la nueva hora por sí mismo: la licencia se sigue
juzgando con el tiempo que DENIS ha contado, así que un arranque en el año 2030 no hace caducar una licencia válida.
La nueva hora se adopta cuando la confirma uno de estos:

* **Un servidor de hora** que da la misma hora que el servidor (con 10 minutos de diferencia como máximo). Se le
  pregunta por NTP (puerto UDP 123) y solo mientras la hora está en duda, como máximo una vez por hora;
  `time.cloudflare.com`, salvo que escriba otro en el campo, por ejemplo el suyo. Un campo vacío no pregunta a
  ninguno. Nunca se le pregunta con `--passive-only` (tampoco con `--no-capture`, ni en el perfil OT sin `--active`),
  y solo donde lo permite la política de salida. Las respuestas NTP no están firmadas; la respuesta se usa solo para
  la licencia y no cambia el reloj del servidor.
* **Un administrador.** Ajustes, Sistema, Licencia muestra las dos horas y pregunta si la hora del servidor es
  correcta. La respuesta necesita la contraseña del administrador y se escribe en el registro de auditoría.

Si en cambio se corrige el reloj, no queda nada del salto.

Una hora confirmada queda registrada, y el tiempo de la licencia nunca vuelve antes de ella. Si se confirmó una hora
equivocada, hace falta una licencia nueva: sus días cuentan desde que se instala. Una instalación cuyo tiempo de
licencia ya había adelantado una fecha errónea antes de la 4.10.1 se corrige una vez cuando un servidor de hora
confirma la hora actual; sin servidor de hora necesita una licencia nueva. También se pregunta por un servidor que
estuvo realmente apagado más de 31 días; hasta que alguien responde, esos días no cuentan contra la licencia.

**Los dispositivos se cuentan en toda la instalación**: todo lo que alberga esta consola (sus propios dispositivos, los
de cada agente y los sitios que le retransmite otro DENIS con `denis run --report-to`) y cada inquilino dentro de la
instalación (más abajo).

## Clientes de un MSP cubiertos por la licencia del MSP

El maestro propio de un cliente que está **vinculado a un MSP** (emparejado en Ajustes, MSP) **no necesita licencia
propia** mientras la licencia del MSP sea válida. Aparece como **Con licencia a través de <MSP>** en Ajustes, Licencia.

* **Cómo funciona.** Cada 15 minutos el maestro del cliente indica a su MSP, a través del enlace ya autenticado y fijado,
  cuántos dispositivos están activos (un número: no viaja ningún dato de los dispositivos) y recibe a cambio una breve
  **declaración firmada** de que está cubierto. La declaración está firmada con la clave de enlace del MSP, que el
  cliente fijó al emparejar, y lleva un valor aleatorio nuevo del propio cliente, de modo que no se puede reutilizar una
  respuesta antigua. Vale durante **14 días** desde el último intercambio correcto, medidos en el reloj de licencias del
  cliente: si el enlace está caído, la consola sigue cubierta durante dos semanas y muestra un aviso tras un día de
  silencio. La cobertura sigue funcionando cuando el cliente pulsa Desconectar (eso corta la gestión, no la licencia).
  Nada requiere una conexión de red con el proveedor, así que las instalaciones aisladas de la red funcionan.
* **El fabricante confirma al MSP (4.10.1).** La firma del propio MSP solo dice que el MSP cubre al cliente. Un
  cliente **instalado con la 4.10.1 o posterior** necesita además un certificado que el fabricante firmó para la clave
  de vínculo del MSP, con la misma clave con la que se firma cada licencia. Llega con la respuesta del MSP, así que
  aquí tampoco se conecta nada a Internet. Sin él (o pasada su fecha) el cliente tiene la prueba de 30 días de más
  abajo, y Ajustes, Licencia dice que se pregunte al MSP. Una instalación anterior a la 4.10.1 conserva su cobertura
  sin el certificado y solo muestra que el MSP no está confirmado. **El MSP** ejecuta `denis msp coverage` en su
  maestro, envía al fabricante la clave de vínculo que muestra y guarda el archivo que recibe con `denis msp coverage
  --set <file>`. Después de `denis msp key rotate`, los clientes ya confirmados siguen confirmados; los emparejados a
  partir de entonces necesitan un certificado para la clave nueva. Renuévelo con la licencia.
* **Qué cuenta el MSP.** El maestro del MSP suma sus propios dispositivos activos, los dispositivos activos notificados
  por sus clientes cubiertos y los de sus inquilinos, frente a su límite. Un cliente que tiene una **licencia propia
  válida** la usa y no se cuenta en el pool. Si el cliente además replica sus dispositivos con `--report-to`, se usa el
  mayor de entre el número notificado y el recuento propio del espejo, y las filas replicadas no forman parte de la lista
  propia del MSP.
* **Si se supera el límite del pool**, solo se acorta la lista propia del maestro del MSP (nunca por debajo de 100
  dispositivos); **los clientes no se ven afectados**, y nadie paga por otro. El MSP ve un aviso con las cifras. En
  Operador, Clientes, cada cliente muestra sus dispositivos activos notificados y si está cubierto, tiene licencia propia
  o no está cubierto (solo cifras).
* **El cliente** ve solo su propio recuento, nunca el total del pool ni a otros clientes.
* Un MSP en la edición Community no puede cubrir clientes: se necesita una licencia comercial.
* Si la licencia del MSP termina (pasado su periodo de gracia), el siguiente intercambio se lo comunica al cliente, y
  este sigue el camino descrito abajo.

### Dejar un MSP o perder la cobertura

Cuando el cliente se desvincula, el MSP lo elimina, la licencia del MSP termina o pasan 14 días sin contacto, la consola
pasa de inmediato a ser una edición Community, con una **prueba de 30 días**: la lista de dispositivos no se acorta
durante la prueba y un aviso va descontando los días. Tras la prueba, la lista se limita a 100 (primero los activos,
como arriba); la detección continúa, sus datos se conservan y puede pegar su propia licencia en cualquier momento. La
prueba se concede **una vez por instalación cada 365 días** (también cuando la segunda pérdida de cobertura está fechada
antes que la primera; la prueba y su registro se guardan juntos, 4.5). Es independiente de la evaluación de 30 días que
empieza en la primera instalación.

## Inquilinos dentro de una instalación

Los dispositivos de cada inquilino de una instalación (`denis tenant add`) se **suman a los de la consola
predeterminada** frente a la única licencia de la instalación, que es la licencia pegada o indicada con `--license-file`
en la consola predeterminada. Las consolas de los inquilinos se muestran como «Incluido en la licencia de esta
instalación» y nunca se acortan; solo se acorta la lista propia de la consola predeterminada si el total supera el límite
(nunca por debajo de 100 dispositivos). Sin licencia comercial, la consola de un inquilino mantiene el comportamiento
Community.

## Caducidad y un periodo de gracia de 7 días

Nada cambia de repente. Ajustes → Sistema → Licencia muestra siempre cuándo caduca la licencia actual y, cuando se va
acercando, cuántos días quedan:

* **30 días antes de caducar**: todo sigue exactamente como está licenciado. Aparece un aviso en la parte superior de la
  consola y se genera una vez una alerta de gravedad baja (no se repite cada día), para que no pase inadvertido aunque
  nadie abra Ajustes.
* **Después de caducar**: todavía no se oculta nada. Empieza un **periodo de gracia de 7 días**, durante el cual la
  licencia sigue funcionando por completo; es deliberadamente generoso, para que una renovación en curso (una factura en
  trámite, un archivo que aún no se ha vuelto a instalar) no cause nunca una sorpresa en horario laboral. Una alerta de
  mayor gravedad marca el inicio del periodo de gracia.
* **Cuando también pasa el periodo de gracia**, la instalación vuelve a la edición Community (el límite de 100
  dispositivos y todo lo descrito arriba) hasta que se instale de nuevo una licencia válida.

<!-- source-sha256: d67a42e593cca8379b9d124077919120092f73979f66cc28b33584b55290aee4 -->
