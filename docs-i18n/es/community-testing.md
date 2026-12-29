# Guía para probadores: ayude a probar DENIS

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/community-testing.md).*

**[Únase a nuestra comunidad de Discord →](https://discord.gg/QznSz2tCn)** para preguntar, comparar notas y compartir lo que encuentre con otros probadores.

Gracias por probar DENIS. Esta página le explica cómo instalarlo, qué probar primero y cómo informar de lo que
encuentre para que le resulte útil al desarrollador. No necesita experiencia en programación.

**A qué se apunta.** DENIS Community es gratuito para redes personales de hasta 100 dispositivos.
Se aloja en sus instalaciones: se ejecuta en su equipo y el tráfico de su red se queda en su red. No tiene
telemetría. Además de la comprobación de actualizaciones (`api.github.com` cada 6 horas, y `usedenis.com` solo si no se
puede llegar a GitHub; `--no-update-check` la desactiva), descarga algunas listas de datos y consulta nombres de
direcciones externas; nada de ello informa de cómo usa usted DENIS. Vea [Seguridad](security.md#modelo-de-amenazas).

**Estado, con franqueza.** La [tabla del estado de las integraciones del README](https://github.com/stefanmesaros/denis/blob/main/README.md#integration-status-what-is-validado-and-what-is-not) dice qué está validado y qué no. Las integraciones con cortafuegos, switches, servicios en la nube y de directorio se
construyeron a partir de la documentación de los fabricantes y de datos de prueba. Algunas acciones las ha comprobado después el responsable del proyecto en equipo real ([Validación](nac/validation.md) nombra cada una); nadie independiente ha validado ninguna todavía. Si tiene un dispositivo, eso es exactamente lo que queremos
saber, y un informe de «no funcionó» es tan útil como uno de «funcionó».

## 1. Instalación

Compatible: Linux (x86-64 y ARM64, incluido Raspberry Pi OS) y macOS (Intel y Apple silicon).
También hay una [imagen de Docker](docker.md). Todavía no existe un recolector empaquetado para Windows.

* **La forma más rápida de echar un vistazo, sin red real:** descargue el binario de su plataforma de la
  [última versión](https://github.com/stefanmesaros/denis/releases/latest) y ejecute la demo (más abajo).
* **Servicio permanente en Linux:** el instalador firmado, vea [Instalación y despliegue](deployment.md):

  ```bash
  sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/latest/download; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install
  ```

* **Docker:** `docker compose up demo` para la demo; la captura real necesita la red del host, vea
  [Docker](docker.md).

Compruebe la versión que ejecuta (la necesitará en cada informe): `denis --version`, o la cabecera de la
consola.

## 2. Ejecute primero la demo

```bash
./denis demo --db demo.db load && ./denis serve --db demo.db --insecure-no-auth
```

Esto carga una empresa ficticia y sirve la consola solo en su propio equipo, sin inicio de sesión ni captura.
Recorra las páginas de dispositivos, alertas, hallazgos y red para ver lo que muestra DENIS cuando está
funcionando. Nada de lo que haga allí toca una red real. Vea el [recorrido por la consola](tour.md).

## 3. Pruebe en su red real

```bash
./denis run
```

Escribe una contraseña de administrador de un solo uso en `first-admin-password`, junto a la base de datos, y sirve la
consola en `https://localhost:8080` (certificado autofirmado de forma predeterminada).

**¿Necesito un puerto espejo (SPAN)?** Se **recomienda** un puerto espejo (SPAN) o un tap de red, porque es la única
forma de que DENIS vea el tráfico entre *otros* dispositivos. **No es obligatorio**. Sin él, DENIS sigue encontrando
dispositivos mediante el tráfico de difusión y multidifusión que llega a su propia tarjeta de red (ARP, DHCP, mDNS,
SSDP, LLDP) más un barrido activo, lo que basta para descubrir dispositivos. Con un puerto espejo obtiene además las
líneas base de tráfico por dispositivo, quién habla con quién y las conversaciones industriales (OT). Para usarlo,
configure el espejo en su switch, elija la interfaz en *Ajustes → Interfaces de captura* y arranque con `--flows`
(o `--profile ot` en una red industrial). Detalles:
[Conceptos › Visibilidad](concepts.md#visibilidad-qué-se-puede-ver-desde-dónde).

Si no aparece nada, vea [Solución de problemas](troubleshooting.md) (permisos de captura, interfaz equivocada,
aislamiento de clientes Wi-Fi).

## 4. Qué probar en los primeros 30 minutos

1. **Descubrimiento (5 min).** Abra la página de dispositivos. ¿Aparecen todos los dispositivos que conoce? ¿Hay
   dispositivos que no reconoce? Cuéntelos comparándolos con la lista de clientes de su router.
2. **Huellas de identificación (10 min).** En diez dispositivos, compare el tipo, el fabricante y el sistema operativo
   que muestra DENIS con la realidad. Abra la página del dispositivo y lea *Por qué esta suposición*. Informe de los
   erróneos (sección 5).
3. **Hardware poco habitual (5 min).** Fíjese especialmente en IoT, impresoras, cámaras, televisores, videoconsolas,
   concentradores de hogar inteligente, equipos NAS, controladores industriales y cualquier cosa rara. Estos son los
   informes más valiosos.
4. **Mapa de la red (5 min).** Abra Red → Mapa. ¿La imagen coincide con cómo está conectada realmente su red?
   Si tiene VLAN, ¿están separadas como espera? Si usa IPv6, ¿están sus dispositivos IPv6 y asociados al
   dispositivo correcto?
5. **Alertas (5 min).** Mire las primeras alertas. Cada una muestra las razones de su puntuación. ¿Eran sensatas, o
   ruido? (Durante las primeras 24 horas DENIS está aprendiendo qué es normal, así que las alertas están limitadas a
   propósito.)

Pasado el primer día, vuelva a comprobar si hay nuevas falsas alarmas y anote si se le escapó algo que DENIS debería
haber señalado (por ejemplo, un dispositivo nuevo que se une, o un dispositivo que de repente habla con un sitio nuevo).

A más largo plazo, son señales útiles el uso de CPU y memoria durante varios días, si la captura aguanta en una red
con mucho tráfico, y si algo se cae o se reinicia. La página *Estado* muestra los avisos.

## 5. Cómo informar de lo que encuentre

Abra una incidencia en [GitHub Issues](https://github.com/stefanmesaros/denis/issues/new/choose) y elija la
plantilla que corresponda:

| Ha encontrado… | Plantilla |
|---|---|
| Un fallo, un error o algo que no funciona como está documentado | **Bug report** |
| Un dispositivo con el tipo, fabricante, sistema operativo o nombre equivocado | **Incorrect device fingerprint** |
| Una integración de cortafuegos, switch, nube, directorio u otra, funcione o no | **Integration testing feedback** |
| Algo que DENIS debería hacer y no hace | **Feature request** |
| Una vulnerabilidad de seguridad | **No abra una incidencia.** Vea [SECURITY.md](https://github.com/stefanmesaros/denis/blob/main/SECURITY.md) |

**Un falso positivo** (una alerta que no debió saltar) es un informe de error: diga qué tipo de alerta, qué
dispositivo (basta con el tipo), qué enumeraba el panel de pruebas y por qué el comportamiento era normal.
**Una detección que falta** también es un informe de error: diga qué pasó en la red y qué esperaba que dijera
DENIS.

### Información útil sobre hardware y fabricantes

Para una huella errónea o ausente, lo que más ayuda es lo siguiente (todo es opcional, comparta lo que pueda):

* La marca y el modelo reales del dispositivo, y su versión de firmware si la conoce.
* Lo que muestra DENIS: tipo, fabricante, sistema operativo y el texto de *Por qué esta suposición* de la página del
  dispositivo.
* Los **tres primeros bytes de la dirección MAC** (por ejemplo, `3C:5A:B4`). Eso identifica al fabricante sin
  identificar el dispositivo. No necesita compartir la dirección completa.
* Cómo se conecta el dispositivo: Wi-Fi, Ethernet, detrás de un puente o repetidor, VLAN.
* Los puertos abiertos o mensajes de bienvenida (banners) del dispositivo, si la página del dispositivo los muestra.
* Para un protocolo poco habitual: el nombre del protocolo y una descripción breve de lo que hace el dispositivo.

### Qué quitar antes de compartir registros y capturas de pantalla

Quite o difumine lo siguiente antes de publicar nada. **Nunca publique credenciales y no adjunte capturas de paquetes
sin censurar.** Si hace falta una captura, se la pediremos en privado y le diremos cómo recortarla.

* Contraseñas, tokens y claves de API, claves de licencia, comunidades SNMP, cookies de sesión, el contenido de
  `secrets.key` y la contraseña de administrador de un solo uso (el archivo `first-admin-password`; DENIS anterior a la
  4.7.0 la imprimía en el registro)
* Direcciones IP públicas (su dirección WAN, puntos de acceso de VPN, servidores a los que se conecta)
* Direcciones MAC completas (los tres primeros bytes están bien)
* Nombres y contraseñas de redes Wi-Fi, nombres de host y de dispositivos que le identifiquen a usted, a su hogar o a
  su empresa, nombres de usuario y direcciones de correo
* Números de serie, nombres de dominio de servicios internos e identificadores de cuentas o inquilinos en la nube
* Cualquier cosa de la barra de direcciones del navegador o de la cabecera de la consola que muestre un nombre interno

Las direcciones IP privadas (`192.168.x.x`, `10.x.x.x`, `172.16–31.x.x`) se pueden dejar.

Consejo: sustituya los valores por `<redacted>` en lugar de borrar la línea, para que la estructura siga siendo legible.

## Otras formas de ayudar

* Correcciones de traducción: vea [CONTRIBUTING.md](https://github.com/stefanmesaros/denis/blob/main/CONTRIBUTING.md).
* Cuéntenos qué le ha confundido. Las dificultades en la primera instalación son un error válido.
* Únase a la [comunidad de Discord](https://discord.gg/QznSz2tCn) y cuente a otros probadores qué ha funcionado en su
  hardware.

<!-- source-sha256: 1cece139c814d5524ed7a1472baa3743ac4f55c930652dc79ab7dfbc11d65d5d -->
