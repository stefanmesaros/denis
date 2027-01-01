# Quiet targets (Experimental)

A quiet target is an address no device has, or a TCP port of a device that nothing should use. You name it; from then on DENIS
tells you when somebody asks for it. A program that looks for devices on the network finds such an address by asking for every
one of them, and somebody who mistypes an address asks for it by accident.

**DENIS answers nothing and changes nothing on the network for a quiet target.** It only notices the request. It never starts an
action because of one: a sender address can be set by whoever sends the frame, so a request is no proof of which device sent it.

Quiet targets came with 4.11.0. They are Experimental and off by default: tried with recorded and hand-made traffic, not yet on
customers' networks.

## Switch it on

1. *Settings → Capture → Quiet targets → Switch on…*. DENIS asks for your password. Only an administrator of the whole
   installation sees this card; the list is not shown to anybody else.
2. The rule *Quiet target touched* is new, so it waits on the *Rules* page until you turn it on. The card says so while it waits.
3. *Add a quiet target*.

## Choose a target

* **An address.** It must lie in a network DENIS monitors at that site, and no device may have it. DENIS refuses the network's own
  addresses, its own address, a router's and an agent's. **Choose one outside every DHCP range:** DENIS does not know the
  ranges. When a device gets the address later, the target is not watched any more and the list says so.
  While DENIS cannot read its device list, it does not know who has the address: it reports nothing and counts the request.
* **A port.** Choose the device and a TCP port nothing uses on it. DENIS sees connections between local devices only while it
  records them (*Settings → Capture → Network interface*), and only where the traffic reaches it, for example through a mirror port.
  When you merge the device with another one, the target goes to the device that stays.
* **IPv6.** Needs `--ipv6`. Nobody searches a whole IPv6 network, so choose an address somebody could guess (a low one) or read
  somewhere. A switch may pass an IPv6 request only to the ports that asked for it; a sensor on an ordinary port then does not see
  it, a mirror port does (best guess, not tried on real switches).

You can name 32 targets. Name the devices that look for others on purpose, such as an inventory tool, under *Devices that may ask
without an alert*, or use *Allow this device for this target* on an alert.

## What the alert says

| What was seen | Score |
|---|---|
| The address was asked for (ARP, or IPv6 neighbour discovery) | 40 |
| A connection to the port was tried | 50 |
| A connection to the port was accepted by the device | 60 |

The score never reaches high, whatever weight the rule has. A channel that sends only important alerts sends it all the same.
There are at most five alerts for a target in an hour, one for each sender, and at most twenty in all; the rest is counted.

The alert names the device the request gave as its sender, with the interface and VLAN where they are known. It is never part of an
incident. An incident of the same device shows it under *Also seen*; closing the incident does not close the alert.

## Who never raises an alert

DENIS itself and its agents, the gateway, routers and access points, and the devices you allowed. They are counted on the card. A
request by a router means that whoever asked is beyond it, and DENIS cannot tell who. A device is an access point, a router or a firewall here
only when a person entered that type; DENIS's own guess does not count, because it rests on what the device says about itself. In a
[high-availability](high-availability.md) installation DENIS does not know the other node's hardware address: allow that
device if it asks for a target.

A hardware address DENIS has no device for yet is counted and not reported.

## What DENIS can see

For each target the card says **Requests**, **Connections** or **Cannot tell**. *Cannot tell* means that DENIS saw no request, or no
connection, of any kind there in the last day. Then "nothing seen" says nothing.

* An address is asked for only on its own network segment. A request from another segment arrives as one by the router.
* A request whose interface is not known, or that comes from an agent older than 4.11.0, is counted and makes no alert.
* An address belongs to one network of a site. The same address in another [separate network](multi-tenancy.md) is another address.
* Somebody who sends very many requests can hide one: DENIS follows at most 128 addresses (32 for IPv6) of one sender in five
  seconds, 50,000 senders at a time, and 1,000 observations between two evaluations.
* A customer's part of an installation has no capture of its own; its targets are watched through its agents.
* With the rule's weight at 0 nothing is looked at and nothing is counted.
* The counts are kept in memory and start again when DENIS starts.

## Who sees what

The list is for administrators of the installation. It is not in an export, not readable with an API token, not a tool for AI
assistants, and an MSP cannot read it over its connection. An alert names the one target it is about and goes where your alerts
go: to your channels, your SIEM and, if you use them, to an MSP and to AI features. Every change is in the audit log with the
number of the target, without its address.
