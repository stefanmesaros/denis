# Asistentes de IA (MCP) (Experimental)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/mcp.md).*

DENIS 4.8.0 puede permitir que un asistente de IA **lea** los datos de su red mediante el Model Context Protocol (MCP):
qué incidentes graves están abiertos, qué se sabe de un dispositivo, las alertas de la última hora, los huecos de
cobertura. El asistente pregunta; DENIS responde con sus propios datos, como un token de API que puede leer y no puede
hacer nada más.

Es **Experimental** y está **desactivado de forma predeterminada**: un administrador de toda la instalación lo activa por
instalación (por cliente en una instalación con varios clientes) con una frase escrita y la contraseña. Es una forma de
leer, no una función de detección ni de respuesta: nada de lo que pida un asistente puede cambiar nada en DENIS ni en la
red, y la consola sigue siendo el lugar de referencia.

**No es lo mismo que las funciones de IA propias de DENIS.** Con «Activar funciones de IA» (Ajustes, Funciones de IA),
DENIS llama a un proveedor con su clave para explicar una alerta o un incidente. MCP es la dirección contraria: un
asistente que usted ejecuta pregunta a DENIS, y DENIS no llama a nadie. Los dos tienen interruptores separados en
tarjetas separadas de Ajustes, Funciones de IA; «Activar funciones de IA» nunca activa ni desactiva MCP, y MCP no
necesita ningún proveedor de IA en DENIS.

## Qué sale de su instalación

> Lo que devuelve una herramienta lo envía su asistente a su proveedor, que puede estar en otro país y puede conservarlo
> según sus propias condiciones. DENIS no lo envía a ninguna parte por sí mismo, no puede recuperarlo y no puede ver lo
> que el asistente hace con ello. Si eso está permitido en su organización es decisión suya.

La consola muestra esta declaración y un ejemplo de los campos que puede devolver cada herramienta antes de que se
active el interruptor (**Ajustes, Funciones de IA, Asistentes que leen DENIS (MCP)**). En resumen:

* **Escrito por DENIS** (con tipo): identificadores, horas, gravedades, estados, recuentos, puntuaciones, direcciones
  (se vuelven a leer como una dirección IP o MAC y se descartan cuando no lo son), el sitio de cada fila (`local` o el
  identificador del sitio).
* **Escrito por la red o por una persona** (texto observado, siempre bajo `observed`): nombres de dispositivos,
  fabricantes, suposiciones de sistema operativo, nombres de puertos y switches, interlocutores, títulos y
  resúmenes de alertas, notas de estado, etiquetas, ubicaciones, el nombre visible de la consola. Cada valor se limpia
  (se eliminan los caracteres invisibles y de control, los secretos se sustituyen por `[redacted]`, se corta a 128
  caracteres); un valor que parece una instrucción se sustituye por `[hidden: this text looked like an instruction]` y la
  fila se marca `suspicious: true`. En un texto largo (el resumen de una alerta, una línea de factor), las palabras
  `http`, `json` y `previous` y los signos `<` y `>` por sí solos no cuentan, ya que esos textos los llevan como datos;
  un enlace (`://`), un enlace markdown y los marcadores de turno de las plantillas de chat (`<|`, `</`) sí cuentan
  (verificado con pruebas).
* **Nunca**: contraseñas, tokens, claves, sesiones, claves de licencia, ajustes guardados, propietarios, departamentos,
  las notas de un dispositivo, precios, direcciones de correo, los nombres de usuario de las personas (quién creó o editó
  un dispositivo, reconoció o cerró una alerta o un incidente, inició o liberó una respuesta, decidió sobre una
  sugerencia) ni el porqué, qué cambió una edición (los valores antiguos y nuevos), conversaciones entre dispositivos,
  nombres de directorio, textos de error, rutas de archivos.
* **El historial de un dispositivo** (`device_history`): cada frase de la cronología solo deja pasar los huecos que
  tiene listados en `docs/mcp-tools.json` (identificadores, tipos, palabras de estado, VLAN, direcciones y los nombres
  observados de switches, puertos, interlocutores, alertas y dispositivos). Todos los demás huecos quedan vacíos,
  por ejemplo «Incident #12 resolved by {actor}» o «{user} changed {changes}»; una frase que no esté listada no deja
  pasar ningún hueco (verificado con pruebas).

La lista exacta por herramienta es `docs/mcp-tools.json` (generada a partir del programa, documentada).

## Activarlo y desactivarlo

1. **Ajustes, Funciones de IA, Asistentes que leen DENIS (MCP)**: actívelo. El cuadro de diálogo muestra la declaración
   anterior y el ejemplo, y le pide que escriba la frase `tool results leave this installation` y su contraseña. Una
   cuenta que inicia sesión con inicio de sesión único o con una clave de acceso solo lo confirma, en su lugar, con un
   inicio de sesión de los últimos diez minutos. Solo un administrador de toda la instalación puede hacerlo (no un
   administrador limitado a algunos sitios, ni un token, ni un MSP).
2. Cree un token para el asistente (abajo).
3. Conecte el asistente (abajo).

Desactivarlo no necesita contraseña, desde la misma tarjeta o con `POST /api/mcp/disable`; un técnico de un MSP con el
nivel Admin también puede desactivarlo, nunca activarlo. Mientras está desactivado, `POST /api/mcp` responde
`404 {"code": "mcp_off"}` antes de leer la petición, y no se ejecuta ninguna herramienta. Los dos cambios quedan en el
registro de auditoría (`mcp.settings.updated`, `mcp.disabled`). Mientras está activado, Estado muestra el aviso
«Los asistentes pueden leer DENIS mediante MCP (Experimental)».

## El token para un asistente

**Usuarios, Tokens de API**, un token nuevo con el área **mcp** marcada y nada más:

* `mcp:read` **solo**: el token puede llamar a `POST /api/mcp` y a ninguna otra ruta de la API. DENIS rechaza un token
  que nombre otra área junto a ella (`400 token_scopes`, `mcp_alone`).
* **Lector**: el rol se deriva de la lista; un token por encima de lector no puede usar MCP.
* **Como máximo 90 días**: una vida más larga se rechaza (`400 token_lifetime`, `mcp_max_days`). Rótelo para un uso más
  largo; la rotación conserva la etiqueta y los sitios.
* **Actuando como una cuenta limitada a los sitios que el asistente debe ver**: el token lee lo que lee esa cuenta, fila
  a fila; un dispositivo de otra sitio no se muestra, ni siquiera por su identificador exacto.

Una sesión, un token antiguo sin lista de ámbitos, el canal de gestión del MSP y todas las rutas de administrador se
rechazan. Revocar el token detiene al asistente en su siguiente llamada.

## Conectar un asistente

**Admitido en la 4.8.0: un asistente que arranca servidores MCP locales en su equipo** (Claude Desktop es el cliente con
el que se prueba). Arranca el puente que forma parte del programa DENIS:

```
denis mcp --url https://<your console>:8443 --ca <the console's CA file>
```

con el token en la variable de entorno `DENIS_MCP_TOKEN` (o en un archivo indicado con `--token-file`, que solo pueda
leer usted, `chmod 600`). El token **nunca** es un argumento: otros en el mismo equipo pueden leer los argumentos, así
que el puente lo rechaza. `--ca` nombra la autoridad de certificación de la consola (por ejemplo, el propio `ca.pem` de
DENIS); sin ella, el puente confía en las autoridades públicas incorporadas en él, **no** en el almacén del equipo, así
que la CA de una empresa debe indicarse con `--ca`. El `http://` sin cifrar solo se acepta para una consola del mismo
equipo (`127.0.0.1`, `[::1]` o `localhost` cuando se resuelve solo a esas). El puente lee un mensaje por línea en la
entrada estándar, escribe cada respuesta como una línea en la salida estándar, registra en la salida de error, no abre
ningún puerto de escucha y no guarda ningún estado.

Para Claude Desktop, la entrada en su configuración de MCP (`claude_desktop_config.json`, `mcpServers`; documentada por
el fabricante, la ubicación del archivo se comprueba en la etapa 0 antes de la publicación):

```json
{
  "mcpServers": {
    "denis": {
      "command": "/usr/local/bin/denis",
      "args": ["mcp", "--url", "https://denis.example.com:8443", "--ca", "/path/to/ca.pem"],
      "env": { "DENIS_MCP_TOKEN": "dnt_..." }
    }
  }
}
```

El archivo de configuración contiene entonces el token: manténgalo legible solo por usted, o use `--token-file`.

**No admitido en la 4.8.0: los asistentes que se ejecutan en la nube de un proveedor** (ChatGPT, conectores añadidos por
una URL). Necesitarían que la consola fuera accesible desde internet y un flujo de inicio de sesión (OAuth) que DENIS no
ofrece; lo decidirá una versión posterior. El HTTP directo desde otro programa a `POST /api/mcp` funciona (el puente lo
usa), pero no es una vía documentada.

## Las herramientas

Quince herramientas de solo lectura, cada una un `GET` ya existente de la [API](api.md) ejecutado como el
token y recortado a una lista de campos permitidos. Ninguna herramienta escribe, actúa, exporta ni lee dos rutas.

<!-- mcp-tools:begin (generated from src/mcp/tools.rs) -->
| Herramienta | Qué es | Lee (una ruta) | Argumentos | Una pregunta que responde |
|---|---|---|---|---|
| `denis_overview` | Visión general de DENIS | `GET /api/status` | ninguno | ¿Está funcionando DENIS y cuánto espera a que alguien lo atienda? |
| `health_notes` | Notas de estado | `GET /api/system` | ninguno | ¿Le pasa algo al propio DENIS? |
| `list_devices` | Dispositivos | `GET /api/assets` | `site`, `type`, `q`, `seen_since`, `management`, `limit`, `cursor` | ¿Qué dispositivos hay en la red y cuáles son nuevos esta semana? |
| `get_device` | Un dispositivo | `GET /api/assets/{id}` | `id` | ¿Qué se sabe de este dispositivo y cuándo se vio por última vez? |
| `device_context` | Por qué importa un dispositivo | `GET /api/assets/{id}/context` | `id` | ¿Por qué importa este dispositivo y qué se sabe que tiene mal? |
| `device_history` | El historial de un dispositivo | `GET /api/assets/{id}/timeline` | `id`, `from`, `to`, `kinds`, `limit`, `cursor` | ¿Qué le pasó a este dispositivo y cuándo? |
| `device_locations` | Dónde está conectado un dispositivo | `GET /api/assets/{id}/locations` | `id` | ¿Dónde está conectado este dispositivo? |
| `lookup_address` | Quién tuvo una dirección | `GET /api/lookup/address` | `ip`, `at` | ¿Qué dispositivo tenía esta dirección en ese momento? |
| `list_alerts` | Alertas | `GET /api/alerts` | `since`, `until`, `device_id`, `unacknowledged`, `kind`, `limit`, `cursor` | ¿Qué alertas llegaron desde ayer y cuáles siguen abiertas? |
| `alert_context` | Alrededor de una alerta | `GET /api/events/{id}/investigate` | `id`, `window` | ¿Qué más pasó en este dispositivo en torno a esta alerta? |
| `list_incidents` | Incidentes | `GET /api/incidents` | `status`, `priority`, `since`, `site`, `limit`, `cursor` | ¿Qué incidentes graves están abiertos desde ayer? |
| `get_incident` | Un incidente | `GET /api/incidents/{id}` | `id` | ¿Qué hay en este incidente y qué cerraría resolverlo? |
| `coverage_summary` | Cobertura de las herramientas de seguridad | `GET /api/coverage` | `control`, `state`, `site`, `criticality`, `limit`, `cursor` | ¿Qué dispositivos críticos no tienen EDR o no se analizan? |
| `list_exposures` | Principales exposiciones de hoy | `GET /api/exposures` | `limit`, `cursor` | ¿Qué dispositivos habría que mirar primero hoy? |
| `planned_device_counts` | Dispositivos previstos | `GET /api/planned-devices/counts` | ninguno | ¿Cómo de avanzado está el plan de dispositivos? |
<!-- mcp-tools:end -->

Toda respuesta es un solo sobre: `tool`, un `notice` constante, `as_of` (la hora de la lectura, en UTC), `item` o
`items`, `rows`, `total` cuando la lectura lo conoce, `truncated`, `next_cursor`, `suspicious` y `console_path` (dónde
está el registro en la consola). Una página contiene 25 filas de forma predeterminada y 100 como máximo; un resultado
ocupa como máximo 32 KiB (la respuesta entera, que lo lleva dos veces, 80 KiB). Una página que sobrepasaría un límite
termina en la última fila que cabe y dice `truncated: true` con un cursor para la página siguiente; las filas nunca se
descartan en silencio. `list_alerts` pagina por hora e identificador (el `before_id` de la ruta, 4.9.0), así que sigue
a través de un segundo que contenga más de 1000 alertas; `truncated: true` sin cursor queda para el caso de que la
propia ruta corte una lectura (acote la pregunta con `since`, `until`, `kind` o `device_id`). Un texto de más de 128
caracteres se corta y termina en `…`; su fila lleva entonces `shortened: true`. Un cursor está ligado a su
herramienta, sus argumentos y su token, y caduca cuando DENIS se reinicia o el par conmuta («empiece de nuevo»).

## Qué no está disponible nunca

Ninguna escritura de ningún tipo (ni siquiera reconocer una alerta), ninguna acción, aplicación, aprobación, liberación,
cambio de puerto ni bloqueo, ninguna decisión de Autopilot, ningún ajuste, usuario ni token, ningún registro de
auditoría ni registro de llamadas, ninguna exportación, copia de seguridad, informe ni métrica, ningún archivo de
configuración guardado ni lista de ellos, nada a nivel de paquete
ni registros de flujo, ninguna ruta de IA, ninguna vista propia de una persona, nada entre clientes, nada que obtenga
una dirección ni envíe nada a ninguna parte.

## Límites y códigos

* **Por token**: una llamada a una herramienta cuenta 5 en la ventana de API del token de 300 por minuto (así que como
  máximo 60 llamadas a herramientas por minuto, y las demás peticiones del token comparten el mismo presupuesto). Por
  encima: `429 rate_limited`. Una llamada rechazada por ocupado (abajo) cuenta igualmente.
* **Por proceso**: como máximo se ejecutan 4 llamadas a herramientas a la vez en todo el programa, 8 esperan y la
  siguiente es `503 mcp_busy`. El límite lo comparten todos los clientes de una instalación con varios clientes; un
  cliente puede ocupar como máximo 2 de los 4 puestos en ejecución.
* **Tiempo**: una llamada a una herramienta termina a los 10 segundos con `mcp_timeout`.
* **Origen**: una petición con una cabecera `Origin` que no sea la de la propia consola (`localhost`, `127.0.0.1`,
  `[::1]`, los nombres dados con `--allowed-host` o `--public-url`, el nombre registrado de un cliente) es
  `403 mcp_origin`. Esto rechaza envíos desde otros sitios web; no puede detener una página a cuyo nombre se le dijo a
  la consola que respondiera (DNS rebinding). La defensa contra una página web es el token, que una página no puede ni
  averiguar ni adjuntar.

| Código | Dónde | Significado |
|---|---|---|
| `mcp_off` | 404 | MCP está desactivado. |
| `unauthenticated` | 401 | Sin token, o uno erróneo, caducado o revocado. |
| `mcp_token_only` | 403 | Una sesión, un operador o el canal del MSP: solo vale un token creado para MCP. |
| `mcp_token_rules` | 403 | El token no es solo `mcp:read`, de lector y con caducidad de 90 días como máximo. |
| `token_scope` | 403 | Un token con ámbitos sin el área `mcp`. |
| `mcp_origin` | 403 | Un `Origin` que no es el de la propia consola. |
| `rate_limited` | 429 | El presupuesto del token para este minuto está gastado. |
| `mcp_busy` | 503 | Demasiadas llamadas a herramientas a la vez en DENIS. |
| `mcp_bad_argument` | error de herramienta | Un argumento es desconocido, de tipo erróneo o fuera de sus límites. |
| `mcp_not_found` | error de herramienta | No existe ese registro, o no es uno que este token pueda leer. |
| `mcp_too_large` | error de herramienta | Una sola fila supera el límite: use la herramienta más concreta o un filtro. |
| `mcp_timeout` | error de herramienta | La lectura tardó más de 10 segundos. |
| `mcp_unavailable` | error de herramienta | La lectura falló. |
| `mcp_cursor_invalid`, `mcp_cursor_expired` | error de herramienta | El cursor es de otra pregunta o token, o DENIS se reinició: empiece de nuevo. |
| `mcp_log_unavailable` | error de herramienta | No se pudo escribir el registro de la llamada, así que no se envió ningún resultado. |

**Métricas** (`/metrics`): `denis_mcp_enabled`, `denis_mcp_calls_total{tool,outcome}`, `denis_mcp_refused_total{code}`,
`denis_mcp_result_bytes_total`, `denis_mcp_truncated_total`, `denis_mcp_suspicious_values_total`, `denis_mcp_in_flight`,
`denis_mcp_log_write_failures_total`.

Los errores de protocolo llevan los números de la especificación con el código de DENIS en `error.data`
(`mcp_bad_request`, `mcp_header_mismatch`, `mcp_unsupported_version`, `mcp_unknown_method`, `mcp_bad_params`).

## El registro de cada llamada

Cada llamada que llegó a una herramienta es una línea en el **registro de llamadas**, escrita **antes** de enviar la
respuesta: una línea que no se puede escribir hace que se descarte el resultado, el asistente recibe
`mcp_log_unavailable`, Estado muestra un aviso y el registro de auditoría recibe una fila `mcp.log_write_failed` cada
5 minutos. Una llamada con un argumento erróneo también es una línea (resultado `mcp_bad_argument`); el descubrimiento,
la lista de herramientas y los rechazos anteriores a que se ejecute una herramienta (desactivado, el token, el origen,
los límites) no son líneas, sino que quedan donde siempre han estado (las filas de rechazo del registro de auditoría,
las métricas).

Una línea contiene la hora, el identificador y la etiqueta del token, la herramienta, los **nombres** de los argumentos,
como máximo 8 identificadores numéricos (un dispositivo, una alerta, un incidente), las filas, los bytes, si se cortó,
cuántos valores se ocultaron, el código de resultado, la duración y el nombre del cliente. **Nunca** un valor devuelto,
un texto de búsqueda, una dirección, un cursor, un token ni la dirección de quien llama.

* **Dónde**: `<data directory>/tenants/<customer id>/mcp-calls/` (`default` en una instalación sin clientes; carpeta en
  modo 700, archivos en modo 600), un archivo por cada arranque de DENIS, por cada día UTC y por cada 8 MiB:
  `calls-<day>-<start>-<random>.jsonl`.
* **No está en una copia de seguridad de la base de datos.** Añada la carpeta a su copia de seguridad de archivos si
  quiere conservarla más allá del equipo.
* **Se conserva** 90 días de forma predeterminada (de 7 a 730, en la tarjeta); pasados 256 MiB por cliente, los archivos
  más antiguos salen primero. Cada borrado es una fila de auditoría `mcp.log_pruned`.
* **A prueba de manipulaciones frente a un cambio solo del archivo**: cada línea lleva el hash de la anterior y, cada
  5 minutos con llamadas, el registro de auditoría recibe una fila `mcp.calls` por token con el hash de la última
  línea. **Ajustes, IA, Asistentes que leen DENIS (MCP), Llamadas a herramientas** lista los archivos, muestra sus
  líneas y comprueba un archivo: `ok`, `broken_at` (la primera línea que no cuadra), `no_anchor` (ninguna fila de
  auditoría lo nombra todavía) o `cannot_tell` (lo escribió el otro equipo de un par de alta disponibilidad). Quien
  pueda cambiar los archivos y la base de datos puede cambiar ambos; enviar el registro de auditoría a un SIEM
  mantiene las anclas fuera del equipo. Las líneas posteriores a la última ancla (como máximo 5 minutos) se pueden
  recortar sin que se note hasta la siguiente; la fila que cierra un archivo (`mcp.log_closed`, escrita en una parada
  normal, o en el siguiente arranque tras un fallo) también es un ancla (4.10.1).
* **Exportación**: un administrador del cliente puede descargar un archivo tal cual (auditado como `mcp.log_exported`;
  cuando esa fila de auditoría no se puede escribir, la descarga se rechaza, `503 mcp_audit_failed`). Un técnico de un
  MSP puede listar y comprobar los archivos, no leer sus líneas ni exportarlos (`403 mcp_remote_never`).

## Riesgos que permanecen (en palabras sencillas)

* **Un texto oculto puede engañar a un modelo.** Los nombres de dispositivos, los banners y las notas los escribe quien
  controla el dispositivo. DENIS los pone bajo `observed`, los limpia y oculta lo que parece una instrucción; eso reduce
  la probabilidad de que un modelo siga un texto oculto, no la elimina (mejor estimación: no medido para estas
  herramientas).
* **Otras herramientas del mismo asistente** pueden enviar a otra parte lo que respondió DENIS o actuar en función de
  ello. DENIS no puede verlas ni limitarlas; decida qué herramientas conviven con DENIS en el mismo asistente.
* **El resumen de un asistente no es una prueba.** Puede ser erróneo, antiguo o incompleto; las respuestas dicen cuándo
  se leyeron (`as_of`) y cuándo se cortaron (`truncated`). Compruebe en la consola lo que importe.
* **Un token filtrado lee hasta que se revoca o caduca** (como máximo 90 días), dentro de sus sitios. Guárdelo en un
  archivo privado o en la configuración del cliente, legible solo por usted.

## Solución de problemas

| Lo que ve | Qué hacer |
|---|---|
| `mcp_off` | Actívelo en Ajustes, Funciones de IA, Asistentes que leen DENIS (MCP). |
| `unauthenticated` | El token es erróneo, ha caducado o se ha revocado: cree uno nuevo. |
| `mcp_token_rules` / `mcp_token_only` | Use un token solo con `mcp:read`, de lector, de 90 días como máximo. |
| `mcp_log_unavailable` | No se puede escribir en la carpeta de llamadas: espacio libre, propietario y modo de `mcp-calls/` (Estado lo dice). |
| `mcp_busy`, `rate_limited` | Espere un momento; un asistente que pregunta en bucle gasta el minuto del token. |
| El puente dice `--url must be ...` | Use `https://`, o `http://127.0.0.1:<port>` para una consola en el mismo equipo. |
| El puente dice `localhost does not resolve ...` | Su equipo asigna `localhost` a otro sitio: indique `127.0.0.1`. |
| Un error de certificado | Indique la CA de la consola con `--ca`. |

## Qué quita la etiqueta Experimental

Todo esto, escrito aquí con sus pruebas: una persona lo ha usado con dos clientes de IA reales en equipos corrientes
(uno es Claude Desktop); se ha verificado, no supuesto, cómo trata el puente la revisión del protocolo del cliente; el
corpus de inyección se ha ejecutado a través de un cliente real y está escrito lo que hizo el modelo; la revisión de
seguridad no encontró nada abierto; y se ha usado una versión con él activado.

<!-- source-sha256: bfefe20bd1ad34d6fa5a7012d725b660d5f3e7043049ec167365bb3acc2db68c -->
