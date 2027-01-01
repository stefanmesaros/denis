# Gestión de claves (4.4)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/key-management.md).*

DENIS cifra todos los secretos almacenados: las credenciales de las integraciones, las contraseñas de los canales de
notificación, las claves de IA, las comunidades SNMP, las aplicaciones de autenticación de sus usuarios, las claves de
Autopilot y las suscripciones push. Esta página es para la persona que cuida de esas claves: qué claves hay, cómo
cambiarlas, cómo conservar una copia que sobreviva a la pérdida de un disco y cómo mover un inquilino a otra
instalación con sus secretos.

**Actualizar desde la 4.3 no tiene vuelta atrás automática para los secretos.** El primer arranque de la 4.4 cambia el
formato de los secretos almacenados (`enc1:` a `enc2:`); una versión anterior no puede leerlo. Haga antes su propia
copia de seguridad. Las vías de vuelta son `denis secrets downgrade-envelope` o restaurar la copia hecha antes de la
actualización ([Seguridad](security.md#actualizar-el-formato-de-los-secretos-44)); para un par PostgreSQL, la lista
completa está en [Actualizar un par a la 4.4](high-availability.md#actualizar-un-par-a-la-44).

No hace falta hacer nada de esta página para que DENIS funcione. Está aquí para el día en que una clave haya podido
filtrarse, se marche un administrador que conocía una clave o se pierda un disco.

## Las dos claves

| Clave | Dónde está | Qué protege | Si se pierde |
|---|---|---|---|
| **Clave maestra** | El archivo `secrets.key` en el directorio de datos, modo `0600`, fuera de toda base de datos | Abre la clave de datos de cada inquilino, y unos pocos valores que sella ella misma (las aplicaciones de autenticación de los operadores y las claves de vínculo del MSP en el almacén de control, el token de retransmisión del vínculo del MSP) | Hay que volver a introducir todas las credenciales de integración y aplicaciones de autenticación de todos los inquilinos. El inventario y el historial no se ven afectados. |
| **Clave de datos** (una por inquilino) | En la propia base de datos de ese inquilino, cifrada con la clave maestra | Todos los secretos de ese inquilino | No se puede recuperar sin la clave maestra; con la clave maestra está en la base de datos |

La clave de los [archivos de configuración](config-files.md) guardados (4.11.0) es uno de esos secretos: cambiar la
clave de datos o la clave maestra vuelve a cifrar esa única clave y deja los archivos como están. Cuando no se abre
con el `secrets.key` presente, DENIS la conserva junto con los archivos, lo dice donde se muestran los archivos y
rechaza un cambio de las claves hasta que vuelva el `secrets.key` correcto o se eliminen los archivos.

Guarde `secrets.key` separada de las copias de seguridad de la base de datos (no en el mismo sitio ni en el mismo
archivo). Perderla es la única pérdida que DENIS no puede reparar. Vea los formatos en
[Seguridad](security.md#actualizar-el-formato-de-los-secretos-44).

**Desde la 4.7.0, un inquilino que ha pasado a su clave de datos ya no acepta ningún secreto en el formato antiguo.**
El arranque que mueve los secretos a la clave de datos (o el primer arranque de la 4.7.0 sobre una base de datos que
movió una versión anterior) registra, en la misma transacción, que la base de datos ya no contiene ningún secreto
`enc1:`. A partir de entonces, un secreto en el formato antiguo que aparezca en ella (solo puede haberse puesto a mano o
copiado desde otra base de datos) se rechaza en lugar de abrirse: el arranque dice cuál y por qué (código
`secret_old_format`), el arranque de un inquilino lo descarta y lo lista en *enter again* (volver a introducir), y la
migración de arranque y el cambio de clave de datos tampoco lo adoptan. Vuelva a introducir el secreto en la consola.
`denis secrets downgrade-envelope` elimina el registro junto con la clave de datos, de modo que la vuelta al formato
antiguo funciona como antes.

`denis secrets status` (con los mismos `--db`, `--data-dir` y, en PostgreSQL, `--database-url` que `denis run`)
muestra el identificador de la clave maestra, la clave de datos de cada inquilino, una rotación sin terminar, una clave
anterior conservada y la copia en depósito (escrow). El identificador de clave es una etiqueta corta e inofensiva (no se
puede convertir de nuevo en la clave); es lo que usa el registro de auditoría.

## Cambiar la clave de datos de un inquilino

```
denis secrets rotate --tenant acme            # one tenant
denis secrets rotate --tenant default         # the installation's own database
denis secrets rotate --all                    # the installation's own database and every registered tenant
denis secrets rotate --tenant acme --dry-run  # only count
```

Se crea una clave de datos nueva y todos los secretos de ese inquilino se cifran con ella, en **una sola transacción**
(todos o ninguno; un valor que haya cambiado entretanto la hace fallar sin cambiar nada, y entonces se vuelve a
ejecutar). La clave antigua se conserva unos segundos (`--grace-seconds`, 5 de forma predeterminada) para que un
guardado que estaba en curso hace un instante todavía se lea; después, los valores escritos en esos segundos se cifran
con la clave nueva y la antigua se borra. No se toca nada fuera de ese inquilino.

* **Es seguro mientras DENIS está en marcha.** Sin reinicio y sin interrupción. Hágalo en un momento tranquilo si
  puede; una segunda ejecución es inofensiva.
* **Si se interrumpe** (se mata la orden, se detiene el equipo), ejecútela de nuevo: primero termina la rotación
  anterior (ve la clave antigua conservada) y luego rota una vez más. `denis secrets status` dice cuándo hay una sin
  terminar.
* **Se niega** ante una base de datos que todavía no tiene clave de datos (ejecute `denis secrets migrate`, o arranque
  DENIS 4.4 una vez) y ante una base de datos marcada para un inquilino distinto del que ha indicado.
* El registro de auditoría recibe una entrada `secrets.rotate_dek` con el inquilino, los recuentos y el identificador
  de la clave nueva, nunca un valor.

Cuándo hacerlo: después de que se marche una persona que podía leer la base de datos, o después de que se haya expuesto
una copia de seguridad de la base de datos de seguridad desconocida. Rotar la clave de datos no ayuda contra alguien que
además tenga `secrets.key` y una copia de la base de datos de **antes** de la rotación.

## Cambiar la clave maestra

```
denis secrets rotate-master --dry-run
# stop DENIS (on a pair: stop both nodes)
denis secrets rotate-master --confirm-stopped
```

Solo se vuelven a cifrar las pequeñas filas de las claves de datos (una escritura por inquilino; los secretos en sí no
se tocan), más los pocos valores que la clave maestra sella ella misma. Por orden:

1. Primero se comprueba todo con las dos claves. Un almacén que no se abre con ninguna, un `secrets.key.new` sobrante
   sin registro o una clave anterior que no se ha retirado detienen la orden **antes de escribir nada**.
2. La clave nueva se escribe en `secrets.key.new` (modo `0600`) y se escribe un pequeño diario `secrets.rotation`. El
   diario solo contiene valores de comprobación, nunca una clave.
3. Cada base de datos se vuelve a cifrar en su propia transacción; el almacén de control también. Cada valor se prueba
   con la clave antigua y, si no se abre, con la nueva, así que volver a ejecutar la orden tras cualquier interrupción
   simplemente continúa.
4. Se vuelve a leer todo con la clave nueva.
5. Solo entonces se sustituye `secrets.key` (de forma atómica). La clave anterior queda como **`secrets.key.old`**: las
   copias de seguridad hechas antes de la rotación solo se abren con ella. Se actualiza el valor de comprobación del par
   en la base de datos compartida.

Si algo falla, `secrets.key` sigue siendo la clave antigua y las bases de datos siguen con ella o están en parte con
la nueva; **ejecute la orden de nuevo** (no borre `secrets.key.new` ni el diario). Hasta entonces, un inquilino cuya
clave de datos ya está bajo la nueva clave maestra no se abre con la antigua, y no se cambia nada en su base de datos.
`denis secrets status` dice cuándo hay una rotación sin terminar.

Cuando ya no necesite copias de seguridad de antes de la rotación, y después de que un arranque haya demostrado que
todo funciona:

```
denis secrets retire-old-key --confirm
```

Comprueba que nada de la instalación siga necesitando la clave antigua, sobrescribe el archivo y lo borra.

**Un inquilino sin su base de datos** (4.10.1). Cuando la base de datos de un inquilino registrado no está (un disco
sin montar, un archivo apartado), `rotate-master` y `retire-old-key` lo nombran y se detienen: sus secretos quedarían
bajo la clave antigua y se perderían con ella. Vuelva a poner la base de datos, o añada `--without-missing` cuando ese
inquilino no tenga ninguna. Un inquilino cuya clave de datos no se abre con el `secrets.key` actual no se abre, y no
se cambia nada en su base de datos.

Con SQLite, `rotate-master`, `migrate` y `downgrade-envelope` se rechazan mientras DENIS está en marcha sobre la base
de datos, y DENIS no arranca hasta que terminan (4.10.1). Desde la 4.11.0 también se rechazan en un sistema de archivos sin
bloqueo de archivos (algunas unidades de red), donde DENIS no puede saber si está en marcha: consulte
[Operaciones](operations.md#datos-de-demostración-y-empezar-de-cero-borrar-todos-los-datos).

**En un par PostgreSQL** (el par es Experimental, como se indica en [Alta disponibilidad](high-availability.md)):

1. Detenga DENIS en el nodo en espera y después en el líder
   ([las órdenes](high-availability.md#detener-los-dos-nodos-para-una-herramienta-de-línea-de-órdenes)).
2. En el líder: `denis secrets rotate-master --confirm-stopped` con su `--database-url` y `--data-dir`.
3. Copie el nuevo `secrets.key` al directorio de datos del nodo en espera (modo `0600`, propiedad del usuario del
   servicio). No copie `secrets.key.old` al nodo en espera salvo que quiera que allí se abran las mismas copias de
   seguridad.
4. Arranque el líder y después el nodo en espera. Un nodo en espera que todavía tenga el archivo antiguo se niega a
   arrancar con el mensaje habitual sobre la clave, que es la protección funcionando.

Por qué DENIS debe estar detenido: un proceso en marcha tiene la clave antigua en memoria y dejaría de poder leer sus
secretos en cuanto cambien las filas de las claves de datos. Rotar la clave de datos (arriba) no tiene esta limitación.

## Conservar una copia de la clave maestra que sobreviva a la pérdida de un disco

```
denis secrets key-export --to /safe/place/denis-master-key.json
```

Se le pide dos veces una frase de contraseña (al menos 12 caracteres). Se escribe en el terminal, nunca se toma de un
argumento, un archivo o el entorno, y DENIS no la almacena. El archivo contiene la clave maestra cifrada con
AES-256-GCM con una clave derivada de la frase de contraseña mediante Argon2id (64 MiB, 3 pasadas). Sin la frase de
contraseña no sirve de nada, y **nadie puede recuperar una frase de contraseña olvidada**, tampoco nosotros.

* `denis secrets key-check --file ...` pide la frase de contraseña y dice si abre el archivo y si la clave que contiene
  es la que usa ahora esta instalación. No cambia nada. Hágalo una vez después de crear el archivo.
* `denis secrets key-import --from ...` vuelve a poner `secrets.key` en un equipo nuevo (se niega a sustituir un
  `secrets.key` existente). Después restaure la base de datos y arranque.
* Tras `rotate-master` el archivo contiene la clave **antigua**. Cree uno nuevo.

### Depósito (escrow) opcional

Una copia en depósito es ese mismo archivo, que otra persona o en otro lugar guarda a propósito (una caja fuerte, un
segundo administrador), para que perder `secrets.key` no sea el fin de todas las credenciales. **Está desactivado de
forma predeterminada.** Para indicar que existe una, añada `--escrow`:

```
denis secrets key-export --to /safe/place/denis-master-key.json --escrow
```

Entonces DENIS registra una nota (la hora y el identificador de la clave, nunca la frase de contraseña), y
`denis secrets status` dice si la copia está al día o ha quedado anticuada tras una rotación. DENIS nunca envía el
archivo a ninguna parte y no tiene forma de abrirlo sin la frase de contraseña. La frase de contraseña la debe guardar
la persona o el lugar que usted elija; no la guarde junto con el archivo.

## Mover un inquilino con sus secretos

Una exportación de inquilino normalmente lleva secretos que solo esta instalación puede abrir (la instalación que
importa los vuelve a pedir). Para llevarlos consigo:

```
denis tenant export acme --to acme.db --with-secrets     # on the source: you type a passphrase twice
denis tenant import acme --from acme.db --name "Acme" --with-secrets   # on the target: you type it once
```

La exportación contiene la clave de datos del inquilino cifrada con la frase de contraseña (el mismo Argon2id y
AES-256-GCM de arriba) y todos los secretos del inquilino bajo esa clave de datos. La importación abre la clave de datos
con la frase de contraseña, la cifra con la clave maestra del destino y continúa como en cualquier importación. Una
frase de contraseña incorrecta **no** detiene la importación: los secretos se vuelven a pedir en la consola del
inquilino, exactamente igual que sin la opción, y la orden lo dice. La frase de contraseña solo hace falta hasta que
termina la importación; no queda nada de ella en ninguno de los dos lados.

El inquilino activo del origen no cambia. El archivo de exportación sigue siendo sensible (quien lo tenga junto con la
frase de contraseña puede abrir los secretos): muévalo como movería los secretos.

## Qué no hace esto

* No protege contra alguien con acceso de root en el equipo de DENIS, un volcado de memoria del proceso en marcha o
  alguien que tenga a la vez la clave maestra y la base de datos.
* No vuelve a cifrar las copias de seguridad hechas antes. Conserve `secrets.key.old` mientras pueda tener que
  restaurar alguna.
* Todavía no hay ningún botón en la consola para estas órdenes. Se ejecutan en el equipo de DENIS.
* Escribir una frase de contraseña funciona en Linux y macOS.

## Pruebas realizadas

Probado en SQLite y en PostgreSQL 16: una rotación vuelve a leer todos los valores (credenciales de conectores, claves
de IA, canales de notificación, comunidades SNMP, claves de Autopilot, suscripciones push, aplicaciones de
autenticación), un fallo a mitad no cambia nada, la rotación de la clave maestra se puede interrumpir y terminar, y los
estados inseguros se rechazan antes de escribir nada. No probado: una rotación de una instalación muy grande (mejor
estimación: segundos) ni el procedimiento del par en dos nodos reales.

<!-- source-sha256: b976f462f0d68697c5a7fd893c948d8d5f5eefaa8aafe68b413929bf8f8aaee8 -->
