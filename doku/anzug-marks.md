# Anzug Mark II bis V

Der Anzug steigt in einer Partie von Mark I bis Mark V. Jede Stufe gibt eine neue Bewegung oder Taste, nicht nur
Prozente, und man sieht sie an den Ärmeln und im HUD. Gekauft wird im Anzugraum: ins Anzuggerüst stellen, zur
Mark-Leiter an der rechten Säule schauen, benutzen. Die Werkzeugarme bauen den Ausbausatz an, danach sitzt die Stufe.

| Stufe | Technik | Rohkristalle | Punkte | Bosskern | Stand |
|---|---|---|---|---|---|
| Mark II | Schubdüsen | 10 | 3000 | – | gebaut |
| Mark III | Schulterdrohne | 20 | 6000 | – | gebaut |
| Mark IV | Schildkuppel | 35 | 10000 | – | gebaut |
| Mark V | Überladung | 60 | – | 1 | gebaut |

## Aufbau im Code

- `spieler/marks.gd` (`Marks`): Namen, Kosten, alle Zahlen und Regeln ohne Szene. `GEBAUT` sagt, bis zu welcher Stufe
  man kaufen kann.
- `spieler/anzug.gd`: `mark`, `mark_setzen(stufe)`, Signal `mark_gestiegen`.
- `spieler/anzugtechnik.gd` (`Anzugtechnik`): hängt am Spieler, baut je Stufe ihre Technik an und trägt das eigene
  HUD-Zeichen (`ui/anzugzeiger.gd`). Je Spieler eins, damit es im Koop trägt.
- `kaufen/markkauf.gd` (`Markkauf`): Kaufpunkt an der Mark-Leiter (`Anzuggeruest.markkauf`). Punkte über das Konto,
  Rohkristalle über das Schichtwerk, Bosskern über die Reliquien. Ohne Konto (freier Modus) ist alles frei.
- `kaufen/anzugstation.gd`: `_mark_gekauft` startet die Show, `_mark_fertig` vergibt die Stufe und schaltet Leiter
  und Röhre um.

## Mark II: Schubdüsen (`spieler/schubduesen.gd`)

- **Ausweichsprung:** eine Richtung doppelt tippen oder die Taste „Schubdüsen“ (ab Werk Alt, frei belegbar; am Gamepad
  den Stick doppelt antippen). Trägt etwa drei Meter, währenddessen trifft kein Schlag.
- **In der Luft noch einmal:** genau ein Schub je Sprung, er hebt etwas an.
- **Sturzflug und Stampfer:** in der Luft ducken wirft den Spieler nach unten. Wer nach einem Schub in der Luft oder
  im Sturzflug hart landet, stampft: Zombies im Umkreis nehmen Schaden und fliegen weg.
- **Ladungen:** zwei Schübe, jede Ladung füllt sich in 2,4 s. Das HUD zeigt sie als Balken neben der Mark-Raute.
- **Nachbrenner:** Wer die Prüfstrecke im Anzugraum mit Schubdüsen unter 1,05 s schafft, bekommt eine dritte Ladung.
- Beim Kauf zündet der Schubstand einen Probelauf. Schub und Stampfer machen Lärm (Tarnung).

## Mark III: Schulterdrohne (`spieler/schulterdrohne.gd`)

- Kommt beim Kauf aus dem Drohnen-Dock und schwebt über der rechten Schulter.
- **Von selbst:** markiert bis zu drei Zombies in Sicht mit einer Raute, die man auch durch Wände sieht, und schießt
  alle 1,3 s auf den nächsten. Der Schaden wächst mit der Welle.
- **Neue Taste „Schulterdrohne: Angriffsbefehl“** (ab Werk Z): Die Drohne fliegt dorthin, wohin man schaut (ein Zombie
  im Fadenkreuz wird ihr erstes Ziel), hält dort 8 s die Stellung und feuert viermal so schnell. Danach lädt der
  Befehl 20 s. Das HUD zeigt die Drohne mit Ladering neben den Schub-Balken.
- Varianten (Heil-, Flammendrohne) sind noch nicht gebaut.

## Mark IV: Schildkuppel (`spieler/schildkuppel.gd`)

- **Taste „Schildkuppel“ halten** (ab Werk N, 0,35 s): Eine Wabenkuppel mit 3,2 m Radius steht fünf Sekunden an der
  Stelle. Wer darin steht, auch Mitspieler, den trifft kein Schlag. Zombies, die hineinlaufen, prallen am Rand ab.
  Hinausschießen geht. Danach lädt sie 45 s.
- Bild: der Waben-Shader des Prallschilds auf einer Halbkugel, Ring am Boden. Am rechten Handrücken sitzt der Geber.

## Mark V: Überladung (`spieler/ueberladung.gd`)

- Kills mit der Waffe in der Hand laden sie (40 Kills). Der Ring um die Mark-Raute im HUD füllt sich und pulst, wenn
  sie bereit ist.
- **Taste „Überladung zünden“** (ab Werk mittlere Maustaste): zehn echte Sekunden Zeitlupe (die Welt läuft halb so
  schnell, der Träger läuft normal), um den Träger brennt blaues Feuer (4,5 m, Schaden im Takt, wächst mit der Welle)
  und die Waffe in der Hand verbraucht keine Munition. Im Koop gilt die Zeitlupe für alle.

Sichtkontrolle: `foto.gd anzugraum=drohne|kuppel|ueber`, `foto.gd anzugraum=duesen` (Ich-Sicht beim Schub) und `anzugraum=stampf` (Druckring).
