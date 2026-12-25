# Marca blanca

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/branding.md).*

Un administrador puede hacer que el portal parezca un producto propio del cliente: **Ajustes → Marca**.

| Ajuste | Efecto |
|---|---|
| Nombre del producto | Título de la pestaña del navegador, cabecera, página de inicio de sesión, informe impreso. Hasta 40 caracteres. |
| Color de acento | Botones, pestañas seleccionadas, gráficos, títulos de los informes. El texto que va encima pasa a negro o blanco automáticamente para que se lea bien. «Usar el azul predeterminado» lo restablece. |
| Tema predeterminado | **auto** sigue el ajuste claro/oscuro del dispositivo, **Día** y **Noche** fuerzan uno. Se aplica a las personas que no han elegido un tema por su cuenta; el botón ◐/☀/☾ de la cabecera siempre tiene prioridad en ese navegador. |
| Idioma predeterminado | El idioma de la consola para las personas que no han elegido ninguno (vea más abajo). |
| Mensaje de inicio de sesión | Sustituye el lema que aparece bajo el nombre en la página de inicio de sesión (hasta 300 caracteres). |
| Logotipo | PNG, JPEG, GIF o WebP, de 256 KB como máximo. Se muestra en la cabecera, en la página de inicio de sesión y en el informe impreso. |

## Idiomas

La consola habla **inglés, alemán (Deutsch), francés (Français), español y eslovaco (Slovenčina)**.
El inglés es el predeterminado. Cada persona puede cambiar el idioma con el selector de la cabecera (o en la página de
inicio de sesión); la elección se recuerda en ese navegador. Un administrador fija el **idioma predeterminado** en
*Ajustes → Marca*: se aplica a las personas que no han elegido ninguno. La documentación integrada sigue el idioma de la
consola en su menú y su cabecera; las páginas en sí están en inglés.

Qué está traducido: todos los menús, botones, etiquetas, cuadros de diálogo y mensajes, las reglas de detección y sus
ajustes, los hallazgos y qué hacer al respecto, los consejos que acompañan a las alertas, la vista de cumplimiento y los
tipos de dispositivo y nombres de iconos. Qué no lo está: el texto de una alerta en sí (por ejemplo, «Entrance camera
contacted known-bad address …») y sus líneas de «Por qué esta puntuación», porque se registran en inglés cuando se
genera la alerta y así permanecen en la base de datos, en el registro de auditoría y en lo que se envía a Slack, al
correo o a un SIEM; los nombres que usted escribe; y los mensajes de error de la API, de los que los habituales se
traducen en la consola. Las fechas y los números siguen el idioma.

## Cosas que conviene saber

* **Los logotipos SVG se rechazan.** Un SVG puede contener código ejecutable y el logotipo se sirve desde la propia
  dirección del portal, así que solo se aceptan imágenes de mapa de bits reales. El tipo de archivo se determina por
  su contenido, no por su nombre.
* La marca **se puede leer sin iniciar sesión** (la página de inicio de sesión la necesita) y no contiene nada más que
  los elementos anteriores. Solo los administradores pueden cambiarla, y cada cambio se escribe en el registro de
  auditoría.
* Todos los valores se muestran como texto sin formato, nunca como HTML.
* Un color de acento muy claro en el tema de noche (o uno muy oscuro en el de día) puede ser difícil de leer; elija un
  color de tono medio si permite los dos.
* API: `GET /api/branding` (público), `PUT /api/branding` (administrador, JSON), `PUT|DELETE /api/branding/logo`
  (administrador, cuerpo con la imagen sin procesar). Vea la [referencia de la API](api.md).

<!-- source-sha256: eea1dc7b8bc19ffe0e2efb4ef492a5039f8a4d9a18bd06e19dc1d85f463bbb2c -->
