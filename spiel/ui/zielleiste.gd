class_name Zielleiste
extends Control
## Zielleiste links im HUD: Kapitel, ein Auftrag mit einem Satz warum, höchstens vier Schritte (der laufende leuchtet,
## Fertiges ist durchgestrichen), Richtung und Meter, darunter gedimmt die eine Sache nebenher. Am Ziel selbst ein Ring
## in der Welt. Rechnen tut der Grubenplan (ui/grubenplan.gd), die Leiste zeichnet nur. Unten links über den Punkten
## stehen Schlüssel, Bosskerne und die Abholung (erst in den letzten Minuten).

const LINKS := 30.0
const OBEN := 96.0
const BREITE := 340.0
const GOLD := Color("ffc479")
const HELL := Color("f4efe4")
const GRAU := Color("a9b2ad")
const DUNKEL := Color("6c7772")
const TUERKIS := Color("58d2c0")
const RUHE := 60.0                     ## so lange ohne neues Ziel, dann blendet die Leiste auf halbe Stärke ab
const ABHOLUNG_ZEIGEN := 300.0         ## Countdown der Abholung erst in den letzten fünf Minuten
const SCHRIFT := preload("res://assets/schriften/barlow_semi_condensed_semibold.ttf")

var plan: Grubenplan
var b: Bunker
var _letzter_titel := ""
var _seit := 0.0
var _deckung := 1.0


func _init(bunker: Bunker, grubenplan: Grubenplan) -> void:
	b = bunker
	plan = grubenplan
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	var titel: String = plan.titel
	if titel != _letzter_titel:
		_letzter_titel = titel
		_seit = 0.0
	_seit += delta
	var ziel_deckung := 1.0 if _seit < RUHE else 0.8
	_deckung = move_toward(_deckung, ziel_deckung, delta * 0.8)
	queue_redraw()


## Was die Leiste gerade zeigt (für Tests): Kapitel, Titel, Hinweis, Schritte, Nebenher.
func inhalt() -> Dictionary:
	return {"kapitel": plan.kapitel, "titel": plan.titel, "hinweis": plan.hinweis, "schritte": plan.schritte,
		"neben": plan.neben_titel, "sichtbar": zeigt()}


func zeigt() -> bool:
	return plan.sichtbar and Steuerung.guide and String(plan.titel) != "" and not _verdeckt()


func _verdeckt() -> bool:
	return (b.klub != null and b.klub.feld.visible) or (b.hud != null and b.hud.ruhig)


func _draw() -> void:
	if not plan.sichtbar:
		return
	_vorrat()
	if not zeigt():
		if not _verdeckt():
			_funk(OBEN)   # Funk auch ohne Ziele
		return
	var a := _deckung
	var y := OBEN
	if plan.kapitel != "":
		_s(SCHRIFT, Vector2(LINKS, y + 12), String(plan.kapitel).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, BREITE, 17, Color(Color("b9e86f"), a))
		y += 20
	y = _zeilen(String(plan.titel), y + 26, 28, Color(HELL, a), SCHRIFT, 2)
	if plan.warum != "":
		y = _zeilen(String(plan.warum), y + 27, 18, Color(GRAU, a * 0.95), get_theme_default_font(), 3)
	y += 6
	for s: Array in plan.schritte:
		var zustand: int = s[1]
		var farbe := DUNKEL if zustand == Grubenplan.FERTIG else (GOLD if zustand == Grubenplan.JETZT else GRAU)
		var kasten := Rect2(LINKS + 1, y + 6, 10, 10)
		if zustand == Grubenplan.OFFEN:
			draw_rect(kasten, Color(DUNKEL, a), false, 1.5)
		else:
			draw_rect(kasten, Color(farbe, a))
		var font := SCHRIFT if zustand == Grubenplan.JETZT else get_theme_default_font()
		_s(font, Vector2(LINKS + 20, y + 17), String(s[0]), HORIZONTAL_ALIGNMENT_LEFT, BREITE - 20, 18, Color(farbe, a))
		if zustand == Grubenplan.FERTIG:
			var breite := font.get_string_size(String(s[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_line(Vector2(LINKS + 20, y + 11), Vector2(LINKS + 20 + breite, y + 11), Color(DUNKEL, a), 1.5)
		y += 24
	# Hinweis (was genau zu tun ist) und Richtung
	if plan.hinweis != "":
		y = _zeilen(String(plan.hinweis), y + 22, 20, Color(HELL, a), get_theme_default_font(), 2)
	y = _richtung(y + 8, a)
	if plan.neben_titel != "" and not b.regie is RunRegie:
		draw_line(Vector2(LINKS, y + 8), Vector2(LINKS + BREITE * 0.8, y + 8), Color(1, 1, 1, 0.13 * a), 1)
		var neben := tr("GESCHICHTE") if plan.zeigt_neben else tr("NEBENHER")
		_s(SCHRIFT, Vector2(LINKS, y + 28), neben, HORIZONTAL_ALIGNMENT_LEFT, 900.0, 13, Color(TUERKIS, a))
		var breite := SCHRIFT.get_string_size(neben, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		_s(get_theme_default_font(), Vector2(LINKS + breite + 10, y + 28), String(plan.neben_titel), HORIZONTAL_ALIGNMENT_LEFT, BREITE - breite - 10, 14, Color(GRAU, a * 0.9))
		_s(get_theme_default_font(), Vector2(LINKS, y + 47), tr("%s · Ziel wechseln") % Steuerung.taste("ziel"), HORIZONTAL_ALIGNMENT_LEFT, 900.0, 12, Color(DUNKEL, a))
		y += 50
	_funk(y + 14)
	_ring()


## Mehrzeiliger Text mit Umbruch; gibt die Grundlinie der letzten Zeile zurück.
func _zeilen(text: String, y: float, groesse: int, farbe: Color, font: Font, hoechstens: int) -> float:
	var zeilen := _zeilen_cache(text, font, groesse, BREITE)
	for i in mini(zeilen.size(), hoechstens):
		_s(font, Vector2(LINKS, y + i * (groesse + 5)), zeilen[i], HORIZONTAL_ALIGNMENT_LEFT, BREITE, groesse, farbe)
	return y + (mini(zeilen.size(), hoechstens) - 1) * (groesse + 5)


# Pro Schriftgröße und Breite nur den letzten Text halten.
var _umbruch := {}

func _zeilen_cache(text: String, font: Font, groesse: int, breite: float) -> PackedStringArray:
	var key := Vector2(groesse,breite)
	if _umbruch.has(key):
		var alt: Array = _umbruch[key]
		if alt[0] == text and alt[1] == font:
			return alt[2]
	var neu := _umbrechen(text,font,groesse,breite)
	_umbruch[key] = [text,font,neu]
	return neu

static func _umbrechen(text: String, font: Font, groesse: int, breite: float) -> PackedStringArray:
	var zeilen := PackedStringArray()
	var zeile := ""
	for wort in text.split(" ", false):
		var probe := wort if zeile == "" else zeile + " " + wort
		if zeile != "" and font.get_string_size(probe, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x > breite:
			zeilen.append(zeile)
			zeile = wort
		else:
			zeile = probe
	if zeile != "":
		zeilen.append(zeile)
	return zeilen


## Pfeil und Meter zum nächsten Wegpunkt (oder „Ziel ansehen“, wenn man davor steht).
func _richtung(y: float, a: float) -> float:
	var ziel: Vector3 = plan.ziel
	var etappe: Vector3 = plan.etappenziel
	if not ziel.is_finite() or not etappe.is_finite() or b.spieler.platz != null:
		return y
	var ort: Vector3 = plan.ort
	var richtung := Vector2(etappe.x - ort.x, etappe.z - ort.z)
	var blick: Vector2 = plan.blick
	var winkel := blick.angle_to(richtung.normalized()) if richtung.length() > 0.01 else 0.0
	var meter := roundi(Vector2(ziel.x - ort.x, ziel.z - ort.z).length())
	var text := tr("geradeaus")
	if meter < 3 and absf(winkel) < 0.6:
		text = tr("Ziel ansehen")
		var k := b.spieler.kaufpunkt
		if is_instance_valid(k) and k.aktiv and k.global_position.distance_to(ziel) < 1.5:
			text = tr("%s · benutzen") % Steuerung.taste("benutzen")
	elif absf(winkel) > 2.45:
		text = tr("umdrehen")
	elif absf(winkel) > 0.34:
		text = tr("links") if winkel < 0 else tr("rechts")
	var mitte := Vector2(LINKS + 8, y + 10)
	var v := Vector2.UP.rotated(winkel)
	draw_colored_polygon(PackedVector2Array([mitte + v * 9, mitte - v * 7 + v.orthogonal() * 6, mitte - v * 4,
		mitte - v * 7 - v.orthogonal() * 6]), Color(GOLD, a))
	if absf(ziel.y - ort.y) > 6.0:
		text += "  ·  " + (tr("nach oben") if ziel.y > ort.y else tr("nach unten"))
	_s(SCHRIFT, Vector2(LINKS + 24, y + 16), "%s · %d m" % [text, meter], HORIZONTAL_ALIGNMENT_LEFT, BREITE - 24, 16, Color(GOLD, a))
	return y + 22


## Ring um das Ziel in der Welt, mit Metern darunter (nur wenn es vor der Kamera liegt).
func _ring() -> void:
	var ziel: Vector3 = plan.ziel
	var kamera := get_viewport().get_camera_3d()
	if not ziel.is_finite() or kamera == null or b.spieler.platz != null:
		return
	var punkt := ziel + Vector3(0, 1.1, 0)
	if kamera.is_position_behind(punkt):
		return
	var flaeche := get_viewport_rect()
	var p := Optik.bildort(kamera.unproject_position(punkt), flaeche.size)
	if flaeche.size.x < 200 or flaeche.size.y < 200 or not flaeche.grow(-40).has_point(p):
		return
	var meter := kamera.global_position.distance_to(ziel)
	if meter < 1.6:
		return
	var r := clampf(22.0 - meter * 0.25, 11.0, 20.0)
	draw_arc(p, r, 0, TAU, 28, Color(GOLD, 0.85), 2.0, true)
	_s(SCHRIFT, p + Vector2(-30, r + 16), "%d m" % roundi(meter), HORIZONTAL_ALIGNMENT_CENTER, 60, 13, Color(GOLD, 0.9))


## Funk: Lejla von der Hängebank (Geschichte „Der Chor“) geht vor, sonst die Notrufe (Lejla, Mirza, Vera); kurz unter
## der Leiste.
func _funk(y: float) -> void:
	var text := ""
	var kopf := ""
	if b.chor != null and b.chor.funk_laeuft():
		text = b.chor.funk_text
		kopf = tr("LEJLA · FUNKSTELLE HÄNGEBANK")
	elif b.klub and b.nebenraeume.notnetz and Time.get_ticks_msec() < b.nebenraeume.notnetz.bis:
		text = b.nebenraeume.notnetz.nachricht
	if text == "":
		return
	var zeilen := _zeilen_cache(text, get_theme_default_font(), 14, BREITE - 16)
	var oben := 20.0 if kopf != "" else 0.0
	var h := 14.0 + oben + zeilen.size() * 19.0
	draw_rect(Rect2(LINKS - 4, y, BREITE, h), Color("0b1114d0"))
	draw_rect(Rect2(LINKS - 4, y, 3, h), TUERKIS)
	if kopf != "":
		_s(get_theme_default_font(), Vector2(LINKS + 8, y + 17), kopf, HORIZONTAL_ALIGNMENT_LEFT, BREITE - 16, 11, Color(TUERKIS, 0.95))
	for i in zeilen.size():
		_s(get_theme_default_font(), Vector2(LINKS + 8, y + oben + 19 + i * 19), zeilen[i], HORIZONTAL_ALIGNMENT_LEFT, BREITE - 16, 14, Color("e8e4da"))


## Vorrat über den Punkten: Schlüssel, Bosskerne, Abholung.
func _vorrat() -> void:
	if not b.nebenraeume or b.regie is RunRegie:
		return
	var teile := PackedStringArray()
	if b.nebenraeume.reliquien.kerne > 0:
		teile.append(tr("Bosskerne × %d") % b.nebenraeume.reliquien.kerne)
	if Steuerung.modus == Steuerung.WELLEN and not BunkerPlan.kolonie:   # in der Kolonie gibt es keine Abholung
		var sek := maxi(0, ceili(Regie.ABHOLUNG - float(b.regie.statistik.zeit)))
		if sek == 0 and b.regie.ausfahrt and not b.regie.endkampf:
			teile.append(tr("Abholung bereit"))
		elif sek > 0 and sek <= ABHOLUNG_ZEIGEN:
			teile.append(tr("Abholung in %d:%02d") % [floori(sek / 60.0), sek % 60])
	if teile.is_empty():
		return
	var unten := get_viewport_rect().size.y
	_s(get_theme_default_font(), Vector2(46, unten - 312), "   ·   ".join(teile), HORIZONTAL_ALIGNMENT_LEFT, 900.0, 18, Color(GOLD, 0.98))


## Schrift mit dunkler Kontur, damit sie auch vor hellen Lampen lesbar bleibt.
func _s(font: Font, pos: Vector2, text: String, ausrichtung: HorizontalAlignment, breite: float, groesse: int, farbe: Color) -> void:
	draw_string_outline(font, pos, text, ausrichtung, breite, groesse, 5, Color(0, 0, 0, 0.92 * farbe.a))
	draw_string(font, pos, text, ausrichtung, breite, groesse, farbe)
