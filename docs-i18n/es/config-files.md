# Archivos de configuración (guardar una copia de la configuración de un dispositivo)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/config-files.md).*

Desde la 4.11.0 puede guardar archivos de configuración junto a sus equipos: la configuración en ejecución de un
switch, la exportación de un cortafuegos, el archivo de copia de seguridad de un controlador. Usted mismo guarda el
archivo desde el dispositivo y lo almacena en DENIS en *Red → Equipos*; cuando lo necesite, lo descarga de nuevo.

* **DENIS no obtiene el archivo del dispositivo y nunca envía uno a un dispositivo.** Es un lugar seguro para un
  archivo que usted hizo. Para restaurar una configuración, descargue el archivo y use el propio modo de cargarlo del
  dispositivo.
* **DENIS no mira dentro del archivo.** Muestra su nombre, tamaño, hora y quién lo guardó, y dice cuándo un archivo
  tiene el mismo contenido que uno anterior del mismo equipo. No muestra ninguna diferencia entre dos archivos.
* Ser avisado de *que* una configuración cambió es otra función: [Cambios de configuración](config-changes.md).

## Quién puede leer los archivos

Un archivo de configuración contiene a menudo contraseñas, comunidades SNMP, claves de VPN y hashes. Trate el derecho
a descargarlo como el derecho a conocerlos.

| Quién | Listar | Guardar | Descargar, eliminar |
|---|---|---|---|
| Administrador de toda la instalación | sí | sí | sí, con la contraseña otra vez (o la prueba que la cuenta tenga en su lugar) |
| Administrador de sitio, editor, lector | no | no | no |
| Token de API, asistente de IA (MCP) | no | no | no |
| **Un MSP con Acceso completo** | **sí** | **sí** | **sí**, con un segundo factor de los últimos 10 minutos |
| Un MSP con Solo lectura, o Lectura y escritura | sí (la lista, no los contenidos) | no | no |
| Una consola iniciada con `--insecure-no-auth` | sí (la lista) | no | no |

**Si una empresa gestiona su DENIS por el vínculo con el MSP y usted le dio Acceso completo, puede leer las
configuraciones guardadas, con todas las contraseñas que contienen.** No hay un interruptor aparte para esto. Si no lo
quiere, baje el [nivel](msp-management.md#niveles) o no guarde aquí archivos así. Un MSP que aloja su consola en su
propio DENIS puede abrir esa consola como administrador, y entonces tiene los mismos derechos.

**Cada descarga consta en el registro de auditoría**, con el nombre de la persona (o `msp:<MSP>:<technician>`), el
equipo, el nombre del archivo y su SHA-256. La entrada se escribe antes de que salga el archivo: si no se puede
escribir, no hay archivo. También se registran el guardado y la eliminación. Nada del contenido de un archivo está
nunca en el registro de auditoría, en un archivo de registro, en el [paquete de diagnóstico](operations.md), en un
informe ni en una exportación.

## Guardar un archivo

1. Guarde la configuración desde el dispositivo (por ejemplo `show running-config`, una exportación o la función de
   copia de seguridad de la página web). Si el dispositivo puede omitir o cifrar los secretos que contiene, prefiera
   eso.
2. *Red → Equipos*, el menú **⋯** de la fila, **Archivos de configuración…**. Cuando ya hay archivos, la fila muestra
   cuántos; al pulsar ahí se abre la misma ventana.
3. Elija el archivo, escriba una nota si quiere («antes del cambio de VLAN»), **Guardar el archivo**.

Límites:

| Qué | Límite |
|---|---|
| Un archivo | 8 MB (8 388 608 bytes) |
| Archivos de un equipo | 20. El más antiguo nunca se quita por sí solo: DENIS rechaza el siguiente hasta que usted elimine uno |
| Archivos de una instalación (o de un inquilino) | 2 000, y 1 GB tal como se guardan (comprimidos) |
| Nombre del archivo, nota | 120 y 200 caracteres |

Un MSP guarda archivos del mismo tamaño por el vínculo. Eso necesita la 4.11.0 en ambos lados: cuando el DENIS del
cliente es más antiguo, un archivo de más de 2 MB se rechaza con una frase que lo dice. A un cliente solo se le envía
un archivo así cada vez.

## Descargar y eliminar

**Descargar…** y **Eliminar…** piden su contraseña. Una cuenta que inicia sesión con inicio de sesión único, o solo
con una clave de acceso, necesita en su lugar un inicio de sesión de los últimos 10 minutos; el técnico de un MSP
necesita un segundo factor de los últimos 10 minutos.

Cuando usted elimina un switch o un conector, sus archivos se quedan, y el cuadro de diálogo lo dice. Entonces
aparecen bajo la tabla, como archivos de equipos que ya no están configurados, hasta que un administrador los elimine.
Los archivos no se quitan por antigüedad, ni porque un dispositivo se fusione o se elimine. *Borrar todos los datos*
los conserva, igual que conserva los demás ajustes y los propios equipos.

## Cómo se guardan

Cada archivo se comprime y se cifra (AES-256-GCM) en la propia base de datos de DENIS, con una clave hecha solo para
estos archivos. Esa clave está cifrada como cualquier otro secreto, así que al final la abre `secrets.key` ([Gestión
de claves](key-management.md)).

* Las **copias de seguridad** de DENIS contienen los archivos y su clave, ambos cifrados, también una copia hecha sin
  secretos: nadie podría volver a introducir un archivo así. Tras una restauración se abren solo con el mismo
  `secrets.key`. Los archivos hacen más grande cada copia de seguridad.
* **Cambiar la clave de datos o la clave maestra** funciona como antes; los archivos en sí no se reescriben.
* **Cuando `secrets.key` no es el correcto**, DENIS arranca, la lista se muestra, y guardar y descargar se rechazan
  con el motivo. No se quita nada: vuelva a poner el `secrets.key` correcto. Eliminar sigue funcionando. Hasta
  entonces también se rechaza un cambio de las claves. Si se perdió la clave correcta, los archivos están perdidos:
  elimínelos, y con el último desaparece también la clave inservible, de modo que se pueden guardar archivos nuevos.
  Lo mismo vale tras `denis tenant import` de un inquilino de otra instalación sin su clave: los archivos vinieron con
  él, y nada aquí puede abrirlos.
* **Volver a la 4.10.** Una versión más antigua no muestra los archivos y los deja en paz. Se niega a cambiar o
  convertir las claves mientras esté la clave de los archivos, porque no conoce esa fila; el rechazo no daña nada. Vea
  [Volver atrás de la V91](operations.md#volver-atrás-de-la-v91) para quitar antes los archivos.

## API

Las rutas están en la [referencia de la API](api.md#archivos-de-configuración-4110). Necesitan un administrador con la
sesión iniciada; un token de API se rechaza.

<!-- source-sha256: 1ead06c2026dced4fd4081faee8fc75d440621a41873b971f9e69d7fe8dbc17f -->
