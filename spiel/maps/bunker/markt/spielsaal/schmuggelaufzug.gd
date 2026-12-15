class_name Schmuggelaufzug
extends Node3D
## Versiegelte Kiste im Spielsaal: Der Einsatz fällt in den Einwurf, die Kette rasselt, hinter der Rollklappe kommt
## eine verplombte Kiste herauf (Saalplan.kiste_inhalt). Der Deckel springt auf, die Kristalle darin leuchten so hell,
## wie es sich gelohnt hat. Ursprung = Mitte der Rückwand am Boden, Blick nach +z (wie das Modell saal_aufzug).

signal geliefert(einsatz: int, inhalt: int)

const FACH := Vector3(0, 0.995, 0.36)
const KLAPPE := Vector3(0, 0.95, 0.69)
const FAHRT := 2.0               ## Sekunden, bis die Kiste oben ist
const ZEIGEN := 2.8              ## so lange steht sie offen da

var bunker: Bunker
var einsatz := 0
var laeuft := false
var wurf_fest := -1              ## Tests: Wurf von 1 bis 100
var wahl: Kaufpunkt
var hebel: Kaufpunkt
var los := RandomNumberGenerator.new()
var _klappe: MeshInstance3D
var _kiste: Node3D
var _deckel: MeshInstance3D
var _glimmen: StandardMaterial3D
var _licht: OmniLight3D
var _inhalt := 0
var _gesetzt := 0


func bauen(b: Bunker, ebene: int) -> Schmuggelaufzug:
	bunker = b
	name = "Schmuggelaufzug"
	los.randomize()
	add_child(Requisit.teil("saal_aufzug", {"kristall-chip": Color(0.45, 0.95, 0.8)}, ebene))
	_kiste = Node3D.new()
	add_child(_kiste)
	_kiste.position = FACH
	_glimmen = Stoffe.leucht(Color(0.55, 0.95, 0.9), 0.4).duplicate()
	_kiste.add_child(Requisit.teil("saal_plombenkiste", {"leucht-plombe": _glimmen}, ebene))
	_deckel = Requisit.teil("saal_plombenkiste_deckel", {}, ebene)
	_kiste.add_child(_deckel)
	_deckel.position = Vector3(0, 0.22, -0.14)
	_kiste.visible = false
	_klappe = Requisit.teil("saal_aufzug_klappe", {}, ebene)
	add_child(_klappe)
	_klappe.position = KLAPPE
	_licht = OmniLight3D.new()
	_licht.light_color = Color(1.0, 0.7, 0.35)
	_licht.light_energy = 0.5
	_licht.omni_range = 2.6
	_licht.omni_attenuation = 1.4
	_licht.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN
	add_child(_licht)
	_licht.position = Vector3(0, 1.3, 0.95)
	wahl = Kaufpunkt.new().einrichten("", 0, null, 1.8)
	add_child(wahl)
	wahl.position = Vector3(0.55, 1.68, 0.78)
	wahl.pruefung = _wahl_pruefen
	wahl.benutzt.connect(func(_sp: Spieler): waehlen())
	hebel = Kaufpunkt.new().einrichten("", 0, null, 1.8)
	add_child(hebel)
	hebel.position = Vector3(-0.1, 1.2, 0.8)
	hebel.pruefung = _hebel_pruefen
	hebel.benutzt.connect(func(_sp: Spieler): bestellen())
	return self


func waehlen() -> void:
	if laeuft:
		return
	einsatz = Saalplan.naechster_einsatz(einsatz, bunker.schicht.kristalle, Saalplan.KISTE_EINSAETZE)
	Effekte.klang_bei(bunker, Klang.saal("chip"), wahl.global_position, -8.0)


func _wahl_pruefen(_sp: Spieler) -> String:
	wahl.text = Sprache.t("Einsatz wählen · jetzt %d ◆") % einsatz
	if laeuft:
		return Sprache.t("Der Aufzug fährt")
	return Sprache.t("Zu wenig Rohkristalle") if bunker.schicht.kristalle < int(Saalplan.KISTE_EINSAETZE[0]) else ""


func _hebel_pruefen(_sp: Spieler) -> String:
	hebel.text = Sprache.t("Kiste bestellen · %d ◆ · halb, gleich oder ×2,5") % einsatz
	if laeuft:
		return Sprache.t("Der Aufzug fährt")
	if einsatz <= 0:
		return Sprache.t("Erst einen Einsatz wählen")
	return Sprache.t("Zu wenig Rohkristalle") if bunker.schicht.kristalle < einsatz else ""


## Einsatz hinein, Kiste herauf. Der Inhalt steht beim Bestellen fest.
func bestellen() -> void:
	if laeuft or einsatz <= 0 or not bunker.schicht.kristall_ausgeben(einsatz):
		return
	laeuft = true
	_gesetzt = einsatz
	_inhalt = Saalplan.kiste_inhalt(einsatz, wurf_fest if wurf_fest > 0 else los.randi_range(1, 100))
	Effekte.klang_bei(bunker, Klang.saal("chip"), wahl.global_position, -4.0)
	Effekte.klang_bei(bunker, Klang.saal("aufzug"), global_position + global_basis * Vector3(0, 1.4, 0.4), -3.0)
	_deckel.rotation.x = 0.0
	_glimmen.emission_energy_multiplier = 0.4
	_kiste.visible = true
	var t := create_tween()
	t.tween_interval(FAHRT)
	t.tween_property(_klappe, "position:y", KLAPPE.y + 0.6, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(_oeffnen)
	t.tween_property(_deckel, "rotation:x", deg_to_rad(-110.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_glimmen, "emission_energy_multiplier", 0.8 + 2.4 * float(_inhalt) / maxf(1.0, _gesetzt), 0.5)
	t.parallel().tween_property(_licht, "light_energy", 0.6 + 1.6 * float(_inhalt) / maxf(1.0, _gesetzt), 0.5)
	t.tween_interval(ZEIGEN)
	t.tween_property(_deckel, "rotation:x", 0.0, 0.3)
	t.tween_property(_klappe, "position:y", KLAPPE.y, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_licht, "light_energy", 0.5, 0.4)
	t.tween_callback(_fertig)


func _oeffnen() -> void:
	bunker.schicht.kristall_nehmen(_inhalt)
	Effekte.klang_bei(bunker, Klang.saal("kiste"), _kiste.global_position, -3.0)
	if _inhalt > _gesetzt:
		Effekte.klang_bei(bunker, Klang.saal("gewinn"), _kiste.global_position, -6.0)
	if bunker.hud:
		bunker.hud.ansage(Sprache.t("Versiegelte Kiste · %d ◆") % _inhalt, Color(0.55, 0.95, 0.9) if _inhalt >= _gesetzt else Color(0.9, 0.75, 0.5))
	geliefert.emit(_gesetzt, _inhalt)


func _fertig() -> void:
	_kiste.visible = false
	laeuft = false
	einsatz = mini(einsatz, bunker.schicht.kristalle)
	if einsatz < int(Saalplan.KISTE_EINSAETZE[0]):
		einsatz = 0
