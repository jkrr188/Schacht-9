class_name Wandel
extends Node
## Die wandelnde Kolonie (doku/kolonie.md, bunker.anker.wandel): Räume melden hier an, was sich mit dem Akt ändert, der
## Schichtwechsel ruft akt_setzen, sobald das Tor aufgeht. Jede Angabe gilt je Mk (Akte.mk: Akt I, II, ab III), so wird
## aus der Armory 09 Mk I die Mk II und die Mk III. Was angemeldet wird, steht sofort im Zustand des laufenden Akts
## (ohne Wellenmodus bleibt es beim ersten). Lampen am Netz stellt Beleuchtung.umstellen um, damit die Spannung sie nicht
## zurücksetzt. Knoten, die erst später kommen, haben keine Kollision: Das Navigationsnetz bleibt, wie es ist.

signal gewandelt(akt: int)

var akt := 1
var licht_netz: Beleuchtung
## Gruppe, unter der die nächsten Anmeldungen stehen (brand, kristall …): Ein Schichtbefehl kann sie vorziehen.
var gruppe := ""
var _teile: Array[Dictionary] = []


## Knoten (oder Kaufpunkt) nur in den Akten ab … bis zeigen.
func sichtbar(k: Node3D, ab: int, bis := 99) -> void:
	_dazu({"art": "sichtbar", "knoten": k, "ab": ab, "bis": bis})


## Lampe: Farbe und Energie je Mk (je drei Einträge).
func licht(l: Light3D, farben: Array, energien: Array) -> void:
	_dazu({"art": "licht", "knoten": l, "farben": farben, "werte": energien})


## Lampe: Farbe je Mk, Helligkeit als Faktor auf ihre Grundhelligkeit (so bleibt die Lichtstimmung erhalten).
func licht_faktor(l: Light3D, farben: Array, faktoren: Array) -> void:
	var grund := licht_netz.energie_von(l) if licht_netz else l.light_energy
	var energien := []
	for f in faktoren:
		energien.append(grund * float(f))
	licht(l, farben, energien)


## Leuchtender Stoff: Farbe und Stärke je Mk. Ohne staerken nur die Farbe (Stoffe, deren Stärke das Netz stellt, etwa
## das Glas der Laternen). Ein Stoff wird nur einmal angemeldet (Fenster teilen sich ihr Material über viele Häuser).
## dunkler: so viel dunkler als das Leuchten ist die Grundfarbe (0 = wie Stoffe.leucht).
func stoff(s: StandardMaterial3D, farben: Array, staerken := [], dunkler := 0.6) -> void:
	for t in _teile:
		if t.get("stoff") == s:
			return
	_dazu({"art": "stoff", "stoff": s, "farben": farben, "werte": staerken, "dunkler": dunkler})


## Schrift: Text und Farbe je Mk (Texte werden übersetzt).
func text(l: Label3D, texte: Array, farben: Array) -> void:
	l.set_meta("texte", texte)   # der Fels daneben lässt Platz für den längsten (Felshaut.schriftfeld)
	_dazu({"art": "text", "knoten": l, "texte": texte, "farben": farben})


func akt_setzen(neu: int) -> void:
	var anders := neu != akt
	akt = neu
	for t in _teile:
		_anwenden(t)
	if anders:
		gewandelt.emit(akt)


## Alles einer Gruppe kommt einen Akt früher (Schichtbefehl, Akte.BEFEHLE): sichtbar ab/bis einen Akt vor, Licht,
## Stoff und Schrift zeigen in Mk I schon das Bild von Mk II.
func vorziehen(name: String) -> void:
	for t in _teile:
		if t.get("gruppe", "") != name:
			continue
		if t.art == "sichtbar":
			t.ab = maxi(1, int(t.ab) - 1)
			if int(t.bis) < 99:
				t.bis = maxi(1, int(t.bis) - 1)
		else:
			for feld in ["farben", "werte", "texte"]:
				var a: Array = t.get(feld, [])
				if a.size() == 3:
					t[feld] = [a[1], a[2], a[2]]
		_anwenden(t)


func _dazu(t: Dictionary) -> void:
	t["gruppe"] = gruppe
	_teile.append(t)
	_anwenden(t)


func _anwenden(t: Dictionary) -> void:
	var i := Akte.mk(akt) - 1
	match t.art:
		"sichtbar":
			var k: Node3D = t.knoten
			if not is_instance_valid(k):
				return
			var an: bool = akt >= int(t.ab) and akt <= int(t.bis)
			if k is Kaufpunkt:
				(k as Kaufpunkt).aktiv = an
			k.visible = an
		"licht":
			var l: Light3D = t.knoten
			if not is_instance_valid(l):
				return
			if licht_netz:
				licht_netz.umstellen(l, float(t.werte[i]), t.farben[i])
			else:
				l.light_color = t.farben[i]
				l.light_energy = float(t.werte[i])
		"stoff":
			var s: StandardMaterial3D = t.stoff
			s.emission = t.farben[i]
			var werte: Array = t.werte
			var dunkler: float = t.dunkler
			if werte.is_empty():
				s.albedo_color = Color(t.farben[i]).darkened(dunkler)
				return
			s.albedo_color = Color(t.farben[i]).darkened(dunkler if float(werte[i]) > 0.5 else 0.9)
			s.emission_energy_multiplier = float(werte[i])
		"text":
			var l: Label3D = t.knoten
			if not is_instance_valid(l):
				return
			l.text = Sprache.t(String(t.texte[i]))
			l.modulate = t.farben[i]
			if l.outline_size > 0:
				l.outline_modulate = Color(Color(t.farben[i]), 0.5)
