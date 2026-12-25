# White-Label-Erscheinungsbild

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/branding.md).*

Ein Administrator kann das Portal wie das eigene Produkt des Kunden aussehen lassen: **Einstellungen → Erscheinungsbild**.

| Einstellung | Wirkung |
|---|---|
| Produktname | Titel des Browser-Tabs, Kopfzeile, Anmeldeseite, gedruckter Bericht. Bis zu 40 Zeichen. |
| Akzentfarbe | Schaltflächen, ausgewählte Registerkarten, Diagramme, Berichtsüberschriften. Text darauf wird zur Lesbarkeit automatisch schwarz oder weiß. „Standardblau verwenden“ setzt sie zurück. |
| Standard-Design | **auto** folgt der Hell-/Dunkel-Einstellung des Geräts, **Tag** und **Nacht** erzwingen eines. Es gilt für Personen, die selbst noch kein Design gewählt haben; die Schaltfläche ◐/☀/☾ in der Kopfzeile überschreibt es für diesen Browser immer. |
| Standardsprache | Die Sprache der Konsole für Personen, die keine gewählt haben (siehe unten). |
| Anmeldehinweis | Ersetzt den Slogan unter dem Namen auf der Anmeldeseite (bis zu 300 Zeichen). |
| Logo | PNG, JPEG, GIF oder WebP, höchstens 256 KB. Wird in der Kopfzeile, auf der Anmeldeseite und im gedruckten Bericht gezeigt. |

## Sprachen

Die Konsole spricht **Englisch, Deutsch, Französisch (Français), Spanisch (Español) und Slowakisch (Slovenčina)**.
Englisch ist der Standard. Jeder kann die Sprache mit der Auswahl in der Kopfzeile (oder auf der Anmeldeseite) ändern;
die Wahl wird in diesem Browser gemerkt. Ein Administrator legt die **Standardsprache** unter *Einstellungen → Erscheinungsbild* fest:
Sie gilt für Personen, die keine gewählt haben. Die eingebaute Dokumentation folgt bei Menü und Kopfzeile der Sprache der
Konsole; die Seiten selbst sind auf Englisch.

Übersetzt ist: jedes Menü, jede Schaltfläche, Beschriftung, jeder Dialog, jede Meldung, die Erkennungsregeln und ihre
Einstellungen, Befunde und was dagegen zu tun ist, die zu Warnungen gezeigten Empfehlungen, die Compliance-Ansicht sowie
die Gerätetypen und Symbolnamen. Nicht übersetzt ist: der Text einer Warnung selbst (zum Beispiel „Entrance camera contacted
known-bad address …“) und ihre Zeilen „Warum diese Bewertung“, weil sie beim Auslösen der Warnung auf Englisch festgehalten
werden und so in der Datenbank, im Audit-Protokoll und in dem bleiben, was an Slack, E-Mail oder ein SIEM gesendet wird;
Namen, die Sie eingeben; und die Fehlermeldungen der API, von denen die häufigen in der Konsole übersetzt sind. Datumsangaben
und Zahlen folgen der Sprache.

## Wissenswertes

* **SVG-Logos werden abgelehnt.** Ein SVG kann Skript enthalten, und das Logo wird von der eigenen Adresse des Portals
  ausgeliefert, daher werden nur echte Rasterbilder akzeptiert. Der Dateityp wird aus dem Inhalt der Datei bestimmt, nicht
  aus ihrem Namen.
* Das Erscheinungsbild ist **ohne Anmeldung lesbar** (die Anmeldeseite braucht es) und enthält nichts außer den oben
  genannten Punkten. Nur Administratoren können es ändern, und jede Änderung wird ins Audit-Protokoll geschrieben.
* Alle Werte werden als reiner Text angezeigt, nie als HTML.
* Eine sehr helle Akzentfarbe im Nacht-Design (oder eine sehr dunkle im Tag-Design) kann schwer lesbar sein;
  wählen Sie eine mittlere Farbe, wenn Sie beides zulassen.
* API: `GET /api/branding` (öffentlich), `PUT /api/branding` (Administrator, JSON), `PUT|DELETE /api/branding/logo`
  (Administrator, rohe Bilddaten im Anfragekörper). Siehe die [API-Referenz](api.md).

<!-- source-sha256: eea1dc7b8bc19ffe0e2efb4ef492a5039f8a4d9a18bd06e19dc1d85f463bbb2c -->
