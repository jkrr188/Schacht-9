class_name Sammlung
extends Node
## Zählt, was der Spieler in der Map findet oder abschießt, in Sätzen (Grubenwichtel, Notizen, Schießbude).
## Jeder Fund wird angesagt; ist ein Satz voll, gibt es einmal den Lohn in Punkten.

signal voll(name: String)
signal fortschritt(id: String, anzahl: int, gesamt: int)

var bunker: Node3D
var saetze := {}   ## name -> {titel, gesamt, stand, lohn, fertig}


func satz(name: String, titel: String, lohn: int) -> void:
	saetze[name] = {"titel": titel, "gesamt": 0, "stand": 0, "lohn": lohn, "fertig": false}


## Ein weiteres Stück gehört zum Satz (beim Bauen der Map).
func teil(name: String) -> void:
	saetze[name].gesamt += 1


## Ein Stück gefunden. Gibt true zurück, wenn der Satz damit voll ist.
func gefunden(name: String) -> bool:
	var s: Dictionary = saetze.get(name, {})
	if s.is_empty() or s.fertig:
		return false
	s.stand = mini(s.stand + 1, s.gesamt)
	fortschritt.emit(name,s.stand,s.gesamt)
	var hud = bunker.get("hud") if is_instance_valid(bunker) else null
	if s.stand < s.gesamt:
		if hud:
			hud.ansage(tr("%s: %d von %d") % [tr(s.titel), s.stand, s.gesamt])
		return false
	s.fertig = true
	var konto: Konto = bunker.get("konto") if is_instance_valid(bunker) else null
	if konto:
		konto.gutschrift(s.lohn)
	if hud:
		hud.ansage(tr("%s vollständig: +%d Punkte") % [tr(s.titel), s.lohn], Color(1.0, 0.85, 0.35))
	voll.emit(name)
	return true


## Für Schiessding.getroffen: Jedes Ding zählt beim ersten Treffer.
func treffer(ding: Schiessding, name: String) -> void:
	if ding.treffer <= 1:
		gefunden(name)


func stand(name: String) -> int:
	return saetze[name].stand if saetze.has(name) else 0


func gesamt(name: String) -> int:
	return saetze[name].gesamt if saetze.has(name) else 0
