# Objetivos silenciosos (Experimental)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/quiet-targets.md).*

Un objetivo silencioso es una dirección que ningún dispositivo tiene, o un puerto TCP de un dispositivo que nada
debería usar. Usted lo nombra; desde entonces DENIS le avisa cuando alguien pregunta por él. Un programa que busca
dispositivos en la red encuentra una dirección así preguntando por todas ellas, y quien se equivoca al escribir una
dirección pregunta por ella sin querer.

**DENIS no responde nada ni cambia nada en la red por un objetivo silencioso.** Solo se da cuenta de la solicitud.
Nunca inicia una acción por una de ellas: una dirección de remitente la puede poner quien envía la trama, así que una
solicitud no es prueba de qué dispositivo la envió.

Los objetivos silenciosos llegaron con la 4.11.0. Son experimentales y están desactivados de forma predeterminada:
probados con tráfico grabado y hecho a mano, todavía no en redes de clientes.

## Activarlos

1. *Ajustes → Captura → Objetivos silenciosos → Activar…*. DENIS pide su contraseña. Solo un administrador de toda la
   instalación ve esta tarjeta; la lista no se muestra a nadie más.
2. La regla *Objetivo silencioso tocado* es nueva, así que espera en la página *Reglas* hasta que usted la active. La
   tarjeta lo dice mientras espera.
3. *Añadir un objetivo silencioso*.

## Elegir un objetivo

* **Una dirección.** Debe estar en una red que DENIS supervise en ese sitio, y ningún dispositivo puede tenerla. DENIS
  rechaza las direcciones propias de la red, su propia dirección, la de un router y la de un agente. **Elija una fuera
  de todo rango DHCP:** DENIS no conoce los rangos. Cuando un dispositivo recibe la dirección más tarde, el objetivo
  deja de vigilarse y la lista lo dice. Mientras DENIS no puede leer su lista de dispositivos, no sabe quién tiene la
  dirección: no informa de nada y cuenta la solicitud.
* **Un puerto.** Elija el dispositivo y un puerto TCP que nada use en él. DENIS ve conexiones entre dispositivos
  locales solo mientras las registra (*Ajustes → Captura → Interfaz de red*), y solo donde le llega el tráfico, por ejemplo
  por un puerto espejo. Cuando fusiona el dispositivo con otro, el objetivo pasa al dispositivo que queda.
* **IPv6.** Necesita `--ipv6`. Nadie busca en toda una red IPv6, así que elija una dirección que alguien pueda
  adivinar (una baja) o leer en algún sitio. Un switch puede pasar una solicitud IPv6 solo a los puertos que la
  pidieron; un sensor en un puerto corriente no la ve entonces, un puerto espejo sí (mejor estimación, no probado en
  switches reales).

Puede nombrar 32 objetivos. Nombre los dispositivos que buscan a otros a propósito, como una herramienta de
inventario, en *Dispositivos que pueden preguntar sin alerta*, o use *Permitir este dispositivo para este objetivo* en
una alerta.

## Qué dice la alerta

| Qué se vio | Puntuación |
|---|---|
| Se preguntó por la dirección (ARP, o descubrimiento de vecinos IPv6) | 40 |
| Se intentó una conexión al puerto | 50 |
| El dispositivo aceptó una conexión al puerto | 60 |

La puntuación nunca llega a «alto», tenga el peso que tenga la regla. Un canal que solo envía alertas importantes la
envía de todos modos. Hay como máximo cinco alertas por objetivo en una hora, una por cada remitente, y como máximo
veinte en total; el resto se cuenta.

La alerta nombra el dispositivo que la solicitud dio como remitente, con la interfaz y la VLAN donde se conocen. Nunca
forma parte de un incidente. Un incidente del mismo dispositivo la muestra en *También visto*; cerrar el incidente no
cierra la alerta.

## Quién nunca genera una alerta

El propio DENIS y sus agentes, la puerta de enlace, los routers y los puntos de acceso, y los dispositivos que usted
permitió. Se cuentan en la tarjeta. Una solicitud de un router significa que quien preguntó está más allá de él, y
DENIS no puede saber quién. Aquí un dispositivo es un punto de acceso, un router o un cortafuegos solo cuando una
persona introdujo ese tipo; la propia suposición de DENIS no cuenta, porque se apoya en lo que el dispositivo dice de
sí mismo. En una instalación de [alta disponibilidad](high-availability.md) DENIS no conoce la dirección de hardware
del otro nodo: permita ese dispositivo si pregunta por un objetivo.

Una dirección de hardware para la que DENIS aún no tiene dispositivo se cuenta y no se comunica.

## Qué puede ver DENIS

Para cada objetivo la tarjeta dice **Solicitudes**, **Conexiones** o **No se puede determinar**. *No se puede
determinar* significa que DENIS no vio allí ninguna solicitud, o ninguna conexión, de ningún tipo en el último día.
Entonces «no se vio nada» no dice nada.

* Por una dirección solo se pregunta en su propio segmento de red. Una solicitud de otro segmento llega como una del
  router.
* Una solicitud cuya interfaz no se conoce, o que viene de un agente anterior a la 4.11.0, se cuenta y no genera
  alerta.
* Una dirección pertenece a una red de un sitio. La misma dirección en otra [red separada](multi-tenancy.md) es otra
  dirección.
* Quien envía muchísimas solicitudes puede ocultar una: DENIS sigue como máximo 128 direcciones (32 en IPv6) de un
  remitente en cinco segundos, 50 000 remitentes a la vez y 1 000 observaciones entre dos evaluaciones.
* La parte de un cliente en una instalación no tiene captura propia; sus objetivos se vigilan a través de sus agentes.
* Con el peso de la regla en 0 no se mira nada y no se cuenta nada.
* Los recuentos se guardan en memoria y empiezan de nuevo cuando DENIS arranca.

## Quién ve qué

La lista es para administradores de la instalación. No está en ninguna exportación, no se puede leer con un token de
API, no es una herramienta para asistentes de IA, y un MSP no puede leerla por su vínculo. Una alerta nombra el único
objetivo del que trata y va a donde van sus alertas: a sus canales, a su SIEM y, si los usa, a un MSP y a las
funciones de IA. Cada cambio consta en el registro de auditoría con el número del objetivo, sin su dirección.

<!-- source-sha256: 602d4fd4545ffa90b2973c7a00c15cecf67db078fe71f723fed5975a4254171b -->
