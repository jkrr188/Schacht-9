class_name Waffeneditor
extends Control
## Waffeneditor im Hauptmenü: Startwaffe wählen, Aufsätze an die sechs Plätze setzen und eine Resonanz mit Stufe wählen.
## Die Waffe steht groß in der Mitte über die ganze Fläche (mit der Maus oder dem rechten Stick drehen, Mausrad oder
## LT/RT zoomen); Marken an der Waffe zeigen die Plätze und lassen sich anklicken. Links die Waffen nach Art, rechts
## die Plätze als Kacheln: ein Klick öffnet darunter die Aufsätze, die an diese Waffe passen (Halterungen.WAFFEN), mit
## ihrer Wirkung. Unten die Werte als Balken im Vergleich zur nackten Waffe; zeigt man auf einen Aufsatz, sieht man
## vorab, was er ändert.
## Gespeichert wird bei jeder Änderung (Steuerung.setze_ausruestung); im freien Modus spawnt man so in jeder Map.

signal geschlossen

const LINKS := 380.0                 ## Breite der Waffenliste links (Pixel)
const RECHTS := 540.0                ## Breite der Spalte mit den Plätzen rechts
const OBEN := 212.0                  ## darüber: Name der Waffe (und rechts der Schalter des Menüs)
const UNTEN := 250.0                 ## darunter: Werte
const PENDEL := 0.35                 ## so weit schwenkt die Waffe von selbst hin und her (Bogenmaß), solange niemand zieht
const KAMERA := Vector3(0.0, 0.32, 3.6)
const FOV := 30.0
const HINTERGRUND := """
shader_type canvas_item;

void fragment() {
	vec2 ort = (UV - vec2(0.46, 0.45)) * vec2(1.5, 1.0);
	float licht = pow(max(1.0 - length(ort) * 1.25, 0.0), 2.2);
	vec3 grund = vec3(0.016, 0.018, 0.022);
	// feiner Boden-Schimmer unter der Waffe
	float boden = smoothstep(0.35, 0.0, abs(UV.y - 0.72)) * smoothstep(0.5, 0.1, abs(UV.x - 0.46)) * 0.05;
	COLOR = vec4(grund + licht * vec3(0.12, 0.13, 0.145) + boden, 1.0);
}
"""
const GRUPPEN := [["pistole", "Pistolen"], ["schrot", "Schrotflinten"], ["mp", "Dauerfeuer"], ["gewehr", ""],
	["sonder", "Sonderwaffen"]]
## Werte im Vergleich: Name, Feld, Einheit, größer ist besser?, Nachkommastellen, Balken voll bei
const WERTE := [
	["Schaden", "schaden", "", true, 0, 100.0],
	["Feuerrate", "feuerrate", " / s", true, 1, 16.0],
	["Magazin", "magazin", "", true, 0, 100.0],
	["Reserve", "reserve", "", true, 0, 400.0],
	["Nachladen", "nachladezeit", " s", false, 2, 4.0],
	["Streuung Hüfte", "streuung_huefte", "°", false, 2, 4.0],
	["Volle Wirkung bis", "reichweite_voll", " m", true, 0, 60.0],
	["Rückstoß", "rueckstoss_hoch", "", false, 2, 7.0],
]
const GRUEN := Color(0.45, 0.9, 0.5)
const ROT := Color(1.0, 0.45, 0.35)

var menue: Hauptmenue
var vorschau: Waffe                  ## die Waffe in der Vorschau (echte Waffe ohne Spieler, steht still)
var kennung := ""
var eintrag: Dictionary = {}
var aktiver_platz := ""              ## Platz, dessen Aufsätze rechts zur Wahl stehen
var waffen_name: Label
var waffen_knoepfe := {}             ## Kennung → Knopf in der Liste links
var reihen := {}                     ## Platz → Kachel
var optionen: Array[Button] = []     ## Aufsätze des aktiven Platzes („ohne“ zuerst)
var resonanz_knopf: Button
var stufen: Array[Button] = []
var fertig: Button
var _namen := {}                     ## Platz → Label mit dem Namen des Aufsatzes auf der Kachel
var _optionen_titel: Label
var _optionen_liste: VBoxContainer
var _resonanz_info: Label
var _waffen_info: Label
var sammlung: Control
var _finish: Button
var _meister: Button
var _werte_zeilen := {}              ## Feld → [Label Wert, Label Unterschied, Balken]
var _schrot_hinweis: Label
var _modus_hinweis: Label
var tarnungen := {}                  ## Tarnung (Kennung aus Herausforderungen.LACKIERUNGEN) → Feld links unten
var _tarn_text: Label
var _sonder_hinweis: Label
var _aufsatzgruppe: VBoxContainer
var _sonder_gruppe: Control
var _rahmen: SubViewportContainer
var _kamera: Camera3D
var _dreher: Node3D
var _marken: Marken
var _ziehen := false
var _gezogen := 0.0
var _blick := Vector2(PI / 2.0 - 0.25, 0.1)   ## Drehung der Vorschau (Gier, Nick): von der Seite, Lauf nach links
var _pendel := 0.0
var _zoom := 1.0
var _masse := Vector2.ONE            ## Länge und Höhe der Waffe samt Aufsätzen (vor dem Einpassen)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var grund := ColorRect.new()
	var stoff := ShaderMaterial.new()
	stoff.shader = Shader.new()
	stoff.shader.code = HINTERGRUND
	grund.material = stoff
	grund.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grund.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grund)
	_buehne()
	_marken = Marken.new()
	_marken.editor = self
	_marken.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marken.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_marken)
	_seitenschatten()
	_links()
	_mitte()
	_rechts()
	kennung = Steuerung.startwaffe
	_waffe_laden()
	_startfokus.call_deferred()


func _startfokus() -> void:
	var b: Button = waffen_knoepfe.get(kennung)
	if b:
		b.grab_focus()


func _process(delta: float) -> void:
	if is_instance_valid(sammlung): return
	if not _ziehen:
		_pendel += delta * 0.45
	if _dreher == null:
		return
	# Gamepad: rechter Stick dreht die Waffe, RT holt sie näher, LT schiebt sie weg
	var stick := Input.get_vector("blick_links", "blick_rechts", "blick_hoch", "blick_runter")
	_blick.x += stick.x * delta * 2.4
	_blick.y = clampf(_blick.y + stick.y * delta * 2.4, -1.2, 1.2)
	var abzug := Gamepad.achse(JOY_AXIS_TRIGGER_RIGHT) - Gamepad.achse(JOY_AXIS_TRIGGER_LEFT)
	if absf(abzug) > 0.1:
		_zoom = clampf(_zoom * exp(abzug * delta * 1.4), 0.6, 2.4)
	_dreher.rotation = Vector3(_blick.y, _blick.x + sin(_pendel) * PENDEL, 0.0)
	# Waffe in die freie Mitte zwischen den Spalten rücken und so groß wie möglich zeigen
	var flaeche := _rahmen.size
	if flaeche.y <= 0.0:
		return
	var px := (flaeche.y / 2.0) / (KAMERA.length() * tan(deg_to_rad(FOV / 2.0)))   # Pixel je Meter in der Bildmitte
	var mitte := Vector2((LINKS + flaeche.x - RECHTS) / 2.0, (OBEN + flaeche.y - UNTEN) / 2.0) - flaeche / 2.0
	_kamera.h_offset = -mitte.x / px
	_kamera.v_offset = mitte.y / px
	var frei := Vector2(maxf(flaeche.x - LINKS - RECHTS, 200.0), maxf(flaeche.y - OBEN - UNTEN, 200.0))
	var g := minf(frei.x * 0.9 / (px * _masse.x), frei.y * 0.86 / (px * _masse.y)) * _zoom
	_dreher.scale = Vector3.ONE * g
	_marken.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		if is_instance_valid(sammlung):
			sammlung.queue_free()
			get_viewport().set_input_as_handled()
			return
		schliessen()
		get_viewport().set_input_as_handled()


func schliessen() -> void:
	geschlossen.emit()
	queue_free()


# --- Bedienung (auch für die Tests) --------------------------------------------------------------

## Nächste (1) oder vorige (-1) Waffe des Modus; sie wird zur Startwaffe.
func waffe_waehlen(schritt: int) -> void:
	var waffen := Arsenal.startwahl(Steuerung.frei)
	waffe_setzen(waffen[posmod(waffen.find(kennung) + schritt, waffen.size())])


func waffe_setzen(neu: String) -> void:
	kennung = neu
	Steuerung.setze_startwaffe(kennung)
	_waffe_laden()


## Platz rechts aufklappen: darunter stehen die Aufsätze, die dort an diese Waffe passen.
func platz_waehlen(platz: String) -> void:
	aktiver_platz = platz
	_optionen_zeigen()
	_uebernehmen(false)


## Aufsatz an einen Platz setzen ("" = abnehmen).
func aufsatz_setzen(platz: String, id: String) -> void:
	eintrag.aufsaetze = Ausruestung.belegen(eintrag.aufsaetze, platz, id)
	aktiver_platz = platz
	_uebernehmen()


## Durch die Resonanzen blättern („keine“ gehört dazu); eine neue Resonanz beginnt mit Stufe I.
func resonanz_waehlen(schritt: int) -> void:
	var neu := Ausruestung.blaettern(Resonanz.ARTEN.keys(), eintrag.resonanz, schritt)
	eintrag.resonanz = neu
	eintrag.stufe = 0 if neu == "" else maxi(int(eintrag.stufe), 1)
	_uebernehmen()


func stufe_setzen(stufe: int) -> void:
	if eintrag.resonanz == "":
		return
	eintrag.stufe = clampi(stufe, 1, Waffenleiter.STUFEN)
	_uebernehmen()


## Tarnung für die aktuelle Waffe wählen (nur freie; im freien Modus sind alle frei). Die Vorschau zeigt sie sofort.
func tarnung_setzen(id: String) -> bool:
	var ok := Steuerung.herausforderungen.setze_lackierung(id, kennung)
	if ok:
		Steuerung.herausforderungen.meisterlack.erase(kennung)
		Steuerung._speichern()
		_waffe_laden()
	_tarnungen_zeigen(id)
	return ok


## Felder auf den Stand bringen; unter den Feldern steht die Tarnung „zeigen“ (Maus oder Fokus) samt Weg zum Freischalten.
func _tarnungen_zeigen(zeigen := "") -> void:
	var h := Steuerung.herausforderungen
	for id: String in tarnungen:
		var b: Button = tarnungen[id]
		b.set_pressed_no_signal(id == h.lack_fuer(kennung))
		(b.get_child(0) as CanvasItem).modulate = Color.WHITE if h.lackierung_frei(id) else Color(0.25, 0.25, 0.25)
	var id := zeigen if zeigen != "" else h.lack_fuer(kennung)
	var e: Dictionary = Herausforderungen.LACKIERUNGEN[id]
	var name := tr(e.name)
	var stil := tr("Material") if e.get("stil", "") == "material" else (tr("Illustration") if e.has("stil") else tr("einfarbig"))
	if id == h.lack_fuer(kennung):
		_tarn_text.text = tr("%s · %s · gewählt") % [name, stil]
	elif h.lackierung_frei(id):
		_tarn_text.text = tr("%s · %s") % [name, stil]
	else:
		_tarn_text.text = tr("%s · gesperrt: Herausforderung „%s“") % [name, tr(Herausforderungen.LISTE[Herausforderungen.quelle(id)].titel)]


## Ein Feld mit dem Muster der Tarnung.
func _tarnfeld(id: String, gruppe: ButtonGroup) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = gruppe
	b.custom_minimum_size = Vector2(28, 28)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = str(Herausforderungen.LACKIERUNGEN[id].name)
	for zustand: String in ["normal", "hover", "focus", "pressed", "hover_pressed"]:
		var rahmen := StyleBoxFlat.new()
		rahmen.bg_color = Color(0, 0, 0, 0.6)
		rahmen.border_color = Color.WHITE if zustand.contains("pressed") else (Hauptmenue.KNOCHEN if zustand != "normal" else Color(1, 1, 1, 0.15))
		rahmen.set_border_width_all(2)
		b.add_theme_stylebox_override(zustand, rahmen)
	var muster := TextureRect.new()
	muster.texture = Tarnmuster.textur(id)
	muster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	muster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	muster.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	muster.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	muster.offset_left = 3
	muster.offset_top = 3
	muster.offset_right = -3
	muster.offset_bottom = -3
	muster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(muster)
	b.pressed.connect(tarnung_setzen.bind(id))
	b.mouse_entered.connect(_tarnungen_zeigen.bind(id))
	b.focus_entered.connect(_tarnungen_zeigen.bind(id))
	b.mouse_exited.connect(_tarnungen_zeigen)
	return b


func alles_abnehmen() -> void:
	eintrag = Ausruestung.bereinigen(kennung, {})
	_uebernehmen()


# --- Ablauf --------------------------------------------------------------------------------------

func modus_gewechselt() -> void:
	kennung = Steuerung.startwaffe
	_waffe_laden()


func _meisterstand() -> void:
	var h := Steuerung.herausforderungen
	_finish.text = "FINISH   /   "+h.FINISH[h.finish(kennung)]+"   ›"
	_finish.disabled = not (h.lack_offen(kennung,1) or h.siegel9)
	_finish.tooltip_text = "150 Foundry · 1500 Black Site · 5000 Event Horizon · DEFCON 9 Obsidian"
	_meister.text = "%s   /   %s   ›" % [h.fortschritt(kennung),h.modultext(kennung)]
	_meister.disabled = int(h.abschuesse.get(kennung,0)) < 10
	_meister.tooltip_text = "10 Relay · 25 Focus · 50 Spin · click to switch" if Sprache.englisch() else "10 Relais · 25 Fokus · 50 Drall · zum Wechseln klicken"


func _modul_weiter() -> void:
	Steuerung.herausforderungen.wechseln(kennung)
	Steuerung._speichern()
	_meisterstand()
	_uebernehmen(false)


func _waffe_laden() -> void:
	eintrag = Steuerung.ausruestung_von(kennung)
	if vorschau:
		vorschau.get_parent().remove_child(vorschau)
		vorschau.queue_free()
	vorschau = Waffe.new()
	_dreher.add_child(vorschau)
	vorschau.einrichten(Arsenal.daten(kennung), null, null)
	vorschau.set_process(false)
	vorschau.set_physics_process(false)
	vorschau.set_process_unhandled_input(false)
	var d := vorschau.daten
	waffen_name.text = d.name
	_waffen_info.text = d.beschreibung
	_meisterstand()
	_sonder_gruppe.visible = Steuerung.frei
	for k: String in waffen_knoepfe:
		var b: Button = waffen_knoepfe[k]
		b.set_pressed_no_signal(k == kennung)
	# ersten Platz aufklappen, der etwas zur Wahl hat (oder den bisherigen, wenn er hier auch geht)
	if aktiver_platz == "" or Ausruestung.auswahl(aktiver_platz, d).is_empty():
		aktiver_platz = ""
		for platz: String in Aufsaetze.PLAETZE:
			if not Ausruestung.auswahl(platz, d).is_empty():
				aktiver_platz = platz
				break
	_optionen_zeigen()
	_uebernehmen(false)


## Eintrag speichern, an die Vorschau setzen und alles neu beschriften.
func _uebernehmen(speichern := true) -> void:
	if speichern:
		Steuerung.setze_ausruestung(kennung, eintrag)
	eintrag = Steuerung.ausruestung_von(kennung) if speichern else Ausruestung.bereinigen(kennung, eintrag)
	Ausruestung.anwenden(vorschau, eintrag)
	_einpassen()
	var d := vorschau.daten
	var sonder := d.art == "sonder"
	_aufsatzgruppe.visible = not sonder
	_sonder_hinweis.visible = sonder
	for platz: String in Aufsaetze.PLAETZE:
		var id := Ausruestung.am_platz(eintrag.aufsaetze, platz)
		var moeglich := Ausruestung.auswahl(platz, d)
		var kachel: Button = reihen[platz]
		var name_label: Label = _namen[platz]
		kachel.disabled = moeglich.is_empty()
		kachel.set_pressed_no_signal(platz == aktiver_platz and not kachel.disabled)
		name_label.text = Aufsaetze.name_von(id) if id != "" else ("passt nicht" if moeglich.is_empty() else "leer")
		name_label.add_theme_color_override("font_color",
			Hauptmenue.KNOCHEN if id != "" else Color(1, 1, 1, 0.22 if moeglich.is_empty() else 0.4))
		kachel.tooltip_text = str(Aufsaetze.ALLE[id].info) if id != "" else ("Keine Halterung an dieser Waffe" if moeglich.is_empty()
			else tr("%d Aufsätze passen") % moeglich.size())
	for b in optionen:
		b.set_pressed_no_signal(b.get_meta("id") == Ausruestung.am_platz(eintrag.aufsaetze, aktiver_platz))
	var art: String = eintrag.resonanz
	var farbe := Resonanz.farbe_von(art)
	resonanz_knopf.text = Resonanz.name_von(art) if art != "" else "keine"
	resonanz_knopf.add_theme_color_override("font_color", farbe if art != "" else Color(Hauptmenue.KNOCHEN, 0.8))
	resonanz_knopf.add_theme_color_override("font_focus_color", farbe if art != "" else Hauptmenue.KNOCHEN)
	resonanz_knopf.add_theme_color_override("font_hover_color", farbe if art != "" else Hauptmenue.KNOCHEN)
	_resonanz_info.text = str(Resonanz.ARTEN[art].info) if art != "" else "Magie aus der Resonanzkammer: stärker plus Spezialeffekt"
	resonanz_knopf.tooltip_text = tr(_resonanz_info.text)
	if art != "":
		# Was die Stufe kann: ab V der zweite Effekt, auf X die Krone (sonst als Ausblick, gedämpft)
		var st := int(eintrag.stufe)
		var zeilen: Array[String] = [tr(Resonanz.ARTEN[art].info)]
		zeilen.append(("" if st >= Resonanz.AB_ZWEI else "· ") + tr("Ab V · %s: %s") % [Resonanz.zwei_name(art), Resonanz.zwei_info(art)])
		zeilen.append(("" if st >= Resonanz.KRONE_AB else "· ") + tr("Auf X · %s: %s") % [Resonanz.krone_name(art), Resonanz.krone_info(art)])
		_resonanz_info.text = "\n".join(zeilen)
	_resonanz_info.add_theme_color_override("font_color", Color(farbe, 0.85) if art != "" else Color(1, 1, 1, 0.35))
	for i in stufen.size():
		stufen[i].disabled = art == ""
		stufen[i].set_pressed_no_signal(art != "" and i + 1 == int(eintrag.stufe))
	_werte_zeigen()
	_modus_hinweis.visible = not Steuerung.frei
	_tarnungen_zeigen()


## Aufsätze des aktiven Platzes als Liste („ohne“ zuerst).
func _optionen_zeigen() -> void:
	for b in optionen:
		b.get_parent().remove_child(b)
		b.queue_free()
	optionen.clear()
	var d := vorschau.daten if vorschau else Arsenal.daten(kennung)
	var moeglich := Ausruestung.auswahl(aktiver_platz, d) if aktiver_platz != "" else ([] as Array[String])
	var anzahl := tr("1 Aufsatz passt") if moeglich.size() == 1 else tr("%d Aufsätze passen") % moeglich.size()
	_optionen_titel.text = tr("%s · %s an %s") % [tr(Aufsaetze.PLATZ_NAMEN.get(aktiver_platz, "")), anzahl, tr(d.name)] \
		if not moeglich.is_empty() else ""
	if moeglich.is_empty():
		return
	var gruppe := ButtonGroup.new()
	for id: String in [""] + moeglich:
		var b := _option(id, gruppe)
		_optionen_liste.add_child(b)
		optionen.append(b)


## Werte der Vorschau; mit probe (Aufsatz-Kennung) so, als säße er schon dran.
func _werte_zeigen(probe := "", probe_platz := "") -> void:
	var nackt := Arsenal.daten(kennung)
	var w := vorschau.werte
	if probe_platz != "":
		w = Aufsaetze.werte(nackt, Ausruestung.belegen(eintrag.aufsaetze, probe_platz, probe))
		Waffenleiter.verstaerken(w, eintrag.resonanz, int(eintrag.stufe))
	for zeile: Array in WERTE:
		var feld: String = zeile[1]
		var stellen: int = zeile[4]
		var jetzt := float(w.get(feld))
		var vorher := float(nackt.get(feld))
		var labels: Array = _werte_zeilen[feld]
		(labels[0] as Label).text = _zahl(jetzt, stellen) + str(zeile[2])
		var balken: Balken = labels[2]
		balken.setzen(vorher / float(zeile[5]), jetzt / float(zeile[5]), bool(zeile[3]))
		var unterschied := jetzt - vorher
		var unterschied_label: Label = labels[1]
		if absf(unterschied) < 0.005:
			unterschied_label.text = ""
			continue
		var besser := (unterschied > 0.0) == bool(zeile[3])
		unterschied_label.text = ("+" if unterschied > 0.0 else "−") + _zahl(absf(unterschied), stellen)
		unterschied_label.add_theme_color_override("font_color", GRUEN if besser else ROT)
	_schrot_hinweis.text = tr("Schaden pro Schrotkugel, %d Kugeln pro Schuss") % w.schrot if w.schrot > 1 else ""


static func _zahl(wert: float, stellen: int) -> String:
	return str(roundi(wert)) if stellen == 0 else String.num(wert, stellen)


## Waffe in die Mitte der Bühne rücken; die Größe stellt _process aus Länge und Höhe ein.
func _einpassen() -> void:
	vorschau.position = Vector3.ZERO
	vorschau.rotation = Vector3.ZERO
	var dreh := _dreher.transform
	_dreher.transform = Transform3D.IDENTITY
	var box := AABB()
	var erste := true
	var zurueck := _dreher.global_transform.affine_inverse()
	for netz in vorschau.find_children("*", "MeshInstance3D", true, false):
		var m := netz as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree() or m == vorschau._laserstrahl or m == vorschau._laserpunkt:
			continue
		var teil := (zurueck * m.global_transform) * m.get_aabb()
		box = teil if erste else box.merge(teil)
		erste = false
	_dreher.transform = dreh
	if erste or box.get_longest_axis_size() <= 0.0:
		return
	vorschau.position = -box.get_center()
	_masse = Vector2(maxf(box.size.z, box.size.x), maxf(box.size.y, 0.05))


## Wo die Marke eines Platzes auf dem Bildschirm sitzt (Vector2.INF = keine Marke).
func marke(platz: String) -> Vector2:
	if vorschau == null or vorschau.daten.art == "sonder" or Ausruestung.auswahl(platz, vorschau.daten).is_empty():
		return Vector2.INF
	var p := Halterungen.platz_ort(kennung, platz)
	if p == Vector3.INF:
		return Vector2.INF
	var welt := vorschau.ort_am_modell(p)
	if _kamera.is_position_behind(welt):
		return Vector2.INF
	return _rahmen.position + _kamera.unproject_position(welt)


# --- Aufbau --------------------------------------------------------------------------------------

## 3D-Bühne über die ganze Fläche: eigene Welt, Kamera von der Seite, Licht von oben, warmer Gegenschein.
func _buehne() -> void:
	_rahmen = SubViewportContainer.new()
	_rahmen.stretch = true
	_rahmen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rahmen.mouse_default_cursor_shape = Control.CURSOR_MOVE
	_rahmen.gui_input.connect(_maus_auf_buehne)
	add_child(_rahmen)
	var ansicht := SubViewport.new()
	ansicht.own_world_3d = true
	ansicht.transparent_bg = true
	ansicht.msaa_3d = Viewport.MSAA_4X
	_rahmen.add_child(ansicht)
	var u := Environment.new()
	u.background_mode = Environment.BG_CLEAR_COLOR
	u.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	u.ambient_light_color = Color(0.62, 0.68, 0.78)
	u.ambient_light_energy = 0.67
	u.tonemap_mode = Environment.TONE_MAPPER_AGX
	var welt := WorldEnvironment.new()
	welt.environment = u
	ansicht.add_child(welt)
	_kamera = Camera3D.new()
	_kamera.fov = FOV
	_kamera.position = KAMERA
	ansicht.add_child(_kamera)
	_kamera.look_at(Vector3.ZERO)
	var sonne := DirectionalLight3D.new()
	sonne.light_color = Color(1.0, 0.93, 0.82)
	sonne.light_energy = 1.6
	sonne.rotation_degrees = Vector3(-50, 30, 0)
	ansicht.add_child(sonne)
	var gegen := OmniLight3D.new()
	gegen.light_color = Color(1.0, 0.62, 0.38)
	gegen.light_energy = 2.2
	gegen.omni_range = 5.0
	gegen.position = Vector3(-1.8, 0.6, -1.6)
	ansicht.add_child(gegen)
	var kalt := OmniLight3D.new()
	kalt.light_color = Color(0.55, 0.7, 1.0)
	kalt.light_energy = 1.4
	kalt.omni_range = 5.0
	kalt.position = Vector3(1.8, -0.4, 1.8)
	ansicht.add_child(kalt)
	_dreher = Node3D.new()
	ansicht.add_child(_dreher)


## Ziehen dreht, Mausrad zoomt, ein Klick auf eine Marke klappt ihren Platz auf.
func _maus_auf_buehne(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var e := event as InputEventMouseButton
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_ziehen = true
				_gezogen = 0.0
			else:
				_ziehen = false
				if _gezogen < 6.0:
					var platz := _marke_bei(e.position + _rahmen.position)
					if platz != "":
						platz_waehlen(platz)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = minf(_zoom * 1.1, 2.4)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = maxf(_zoom / 1.1, 0.6)
	elif event is InputEventMouseMotion and _ziehen:
		var r: Vector2 = event.relative
		_gezogen += r.length()
		_blick.x += r.x * 0.01
		_blick.y = clampf(_blick.y + r.y * 0.01, -1.2, 1.2)


func _marke_bei(ort: Vector2) -> String:
	var best := ""
	var nah := 26.0
	for platz: String in Aufsaetze.PLAETZE:
		var p := marke(platz)
		if p != Vector2.INF and p.distance_to(ort) < nah:
			nah = p.distance_to(ort)
			best = platz
	return best


## Dunkle Verläufe hinter den Spalten, damit Schrift auf der großen Bühne lesbar bleibt.
func _seitenschatten() -> void:
	for seite in [0, 1]:
		var rand := TextureRect.new()
		var verlauf := GradientTexture2D.new()
		verlauf.gradient = Gradient.new()
		verlauf.gradient.set_color(0, Color(0, 0, 0, 0.55))
		verlauf.gradient.set_color(1, Color(0, 0, 0, 0.0))
		verlauf.fill_from = Vector2(0, 0) if seite == 0 else Vector2(1, 0)
		verlauf.fill_to = Vector2(1, 0) if seite == 0 else Vector2(0, 0)
		rand.texture = verlauf
		rand.stretch_mode = TextureRect.STRETCH_SCALE
		rand.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rand.anchor_top = 0.0
		rand.anchor_bottom = 1.0
		if seite == 0:
			rand.anchor_left = 0.0
			rand.anchor_right = 0.0
			rand.offset_right = LINKS + 60
		else:
			rand.anchor_left = 1.0
			rand.anchor_right = 1.0
			rand.offset_left = -RECHTS - 80
		add_child(rand)


## Links: Überschrift, Waffen nach Art, Knöpfe.
func _links() -> void:
	var spalte := VBoxContainer.new()
	spalte.anchor_bottom = 1.0
	spalte.offset_left = 48
	spalte.offset_right = LINKS - 20
	spalte.offset_top = 46
	spalte.offset_bottom = -40
	spalte.add_theme_constant_override("separation", 4)
	add_child(spalte)
	spalte.add_child(menue._text("WAFFENEDITOR", 40, Hauptmenue.KNOCHEN))
	spalte.add_child(menue._text("Startwaffe, Aufsätze, Resonanz, Tarnung", 16, Color(Hauptmenue.KNOCHEN, 0.5)))
	spalte.add_child(menue._abstand(18))
	var gruppe := ButtonGroup.new()
	for g: Array in GRUPPEN:
		var art: String = g[0]
		var block := VBoxContainer.new()
		block.add_theme_constant_override("separation", 3)
		spalte.add_child(block)
		if str(g[1]) != "":
			block.add_child(menue._abstand(6))
			block.add_child(menue._text(str(g[1]), 15, Color(Hauptmenue.AKZENT, 0.95).lightened(0.25)))
		if art == "sonder":
			_sonder_gruppe = block
		for k: String in Arsenal.ALLE + Arsenal.SONDER:
			var d := Arsenal.daten(k)
			if d.art != art:
				continue
			var b := menue._knopf(d.name, 19, Vector2(LINKS - 68, 36))
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.toggle_mode = true
			b.button_group = gruppe
			b.tooltip_text = d.beschreibung
			b.pressed.connect(waffe_setzen.bind(k))
			block.add_child(b)
			waffen_knoepfe[k] = b
	var platz := Control.new()
	platz.size_flags_vertical = Control.SIZE_EXPAND_FILL
	platz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spalte.add_child(platz)
	spalte.add_child(menue._text("Tarnung dieser Waffe", 15, Color(Hauptmenue.AKZENT, 0.95).lightened(0.25)))
	var felder := GridContainer.new()
	felder.columns = 10
	felder.add_theme_constant_override("h_separation", 3)
	felder.add_theme_constant_override("v_separation", 3)
	spalte.add_child(felder)
	var tarn_gruppe := ButtonGroup.new()
	for id: String in Herausforderungen.LACKIERUNGEN:
		var feld := _tarnfeld(id, tarn_gruppe)
		felder.add_child(feld)
		tarnungen[id] = feld
	var standard := Button.new()
	standard.text = "↺"
	standard.tooltip_text = tr("Standardlackierung übernehmen")
	standard.custom_minimum_size = Vector2(28, 28)
	standard.add_theme_font_size_override("font_size", 14)
	standard.pressed.connect(func():
		if Steuerung.herausforderungen.meisterlack.erase(kennung) or Steuerung.herausforderungen.waffenlack.has(kennung):
			Steuerung.herausforderungen.waffenlack.erase(kennung)
			Steuerung._speichern()
			_waffe_laden())
	felder.add_child(standard)
	_tarn_text = menue._text("", 14, Color(Hauptmenue.KNOCHEN, 0.65))
	_tarn_text.custom_minimum_size.y = 36
	_tarn_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spalte.add_child(_tarn_text)
	spalte.add_child(menue._abstand(6))
	spalte.add_child(menue._text("Ziehen: drehen · Mausrad: zoomen\nMarken an der Waffe: Platz wählen", 14, Color(1, 1, 1, 0.32)))
	spalte.add_child(menue._abstand(8))
	var knoepfe := HBoxContainer.new()
	knoepfe.add_theme_constant_override("separation", 10)
	spalte.add_child(knoepfe)
	fertig = menue._knopf("Fertig", 22, Vector2(130, 46))
	fertig.pressed.connect(schliessen)
	knoepfe.add_child(fertig)
	var ab := menue._knopf("Alles abnehmen", 18, Vector2(160, 46))
	ab.pressed.connect(alles_abnehmen)
	knoepfe.add_child(ab)


## Mitte: Name der Waffe oben, Werte als Balken unten.
func _mitte() -> void:
	var kopf := VBoxContainer.new()
	kopf.anchor_right = 1.0
	kopf.offset_left = LINKS
	kopf.offset_right = -RECHTS
	kopf.offset_top = 50
	kopf.add_theme_constant_override("separation", 2)
	kopf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kopf)
	waffen_name = menue._text("", 46, Hauptmenue.KNOCHEN)
	waffen_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kopf.add_child(waffen_name)
	_waffen_info = menue._text("", 18, Color(1, 1, 1, 0.5))
	_waffen_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kopf.add_child(_waffen_info)
	_meister = menue._knopf("",15,Vector2(0,34))
	_meister.pressed.connect(_modul_weiter)
	kopf.add_child(_meister)
	_finish = menue._knopf("",15,Vector2(0,32))
	_finish.pressed.connect(func():
		Steuerung.herausforderungen.lack_weiter(kennung)
		Steuerung._speichern()
		_waffe_laden())
	var galerieleiste := HBoxContainer.new()
	kopf.add_child(galerieleiste)
	_finish.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	galerieleiste.add_child(_finish)
	var galerie := menue._knopf("Archive" if Sprache.englisch() else "Sammlung",15,Vector2(110,32))
	galerieleiste.add_child(galerie)
	galerie.pressed.connect(_sammlung)

	var fuss := VBoxContainer.new()
	fuss.anchor_top = 1.0
	fuss.anchor_bottom = 1.0
	fuss.anchor_right = 1.0
	fuss.offset_left = LINKS + 30
	fuss.offset_right = -RECHTS - 30
	fuss.offset_top = -UNTEN + 20
	fuss.offset_bottom = -34
	fuss.add_theme_constant_override("separation", 6)
	fuss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fuss)
	fuss.add_child(_ueberschrift("Werte"))
	var tabelle := GridContainer.new()
	tabelle.columns = 2
	tabelle.add_theme_constant_override("h_separation", 34)
	tabelle.add_theme_constant_override("v_separation", 4)
	tabelle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fuss.add_child(tabelle)
	for zeile: Array in WERTE:
		var reihe := HBoxContainer.new()
		reihe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reihe.add_theme_constant_override("separation", 10)
		reihe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tabelle.add_child(reihe)
		var titel := menue._text(str(zeile[0]), 15, Color(1, 1, 1, 0.5))
		titel.custom_minimum_size.x = 128
		reihe.add_child(titel)
		var balken := Balken.new()
		balken.custom_minimum_size = Vector2(90, 10)
		balken.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		balken.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		reihe.add_child(balken)
		var wert := menue._text("", 17, Hauptmenue.KNOCHEN)
		wert.custom_minimum_size.x = 68
		wert.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		reihe.add_child(wert)
		var plus := menue._text("", 15, Color.WHITE)
		plus.custom_minimum_size.x = 52
		reihe.add_child(plus)
		_werte_zeilen[zeile[1]] = [wert, plus, balken]
	_schrot_hinweis = menue._text("", 14, Color(1, 1, 1, 0.35))
	fuss.add_child(_schrot_hinweis)


## Rechts: sechs Plätze als Kacheln, darunter die Aufsätze des gewählten Platzes, dann die Resonanz.
func _sammlung() -> void:
	if is_instance_valid(sammlung): return
	sammlung = preload("res://ui/sammlung.gd").new()
	add_child(sammlung)
	_rahmen.hide()
	sammlung.tree_exited.connect(_rahmen.show)


func _rechts() -> void:
	var spalte := VBoxContainer.new()
	spalte.anchor_left = 1.0
	spalte.anchor_right = 1.0
	spalte.anchor_bottom = 1.0
	spalte.offset_left = -RECHTS + 10
	spalte.offset_right = -40
	spalte.offset_top = 186
	spalte.offset_bottom = -34
	spalte.add_theme_constant_override("separation", 8)
	add_child(spalte)
	_aufsatzgruppe = VBoxContainer.new()
	_aufsatzgruppe.add_theme_constant_override("separation", 8)
	spalte.add_child(_aufsatzgruppe)
	_aufsatzgruppe.add_child(_ueberschrift("Aufsätze"))
	var kacheln := GridContainer.new()
	kacheln.columns = 2
	kacheln.add_theme_constant_override("h_separation", 8)
	kacheln.add_theme_constant_override("v_separation", 8)
	_aufsatzgruppe.add_child(kacheln)
	var gruppe := ButtonGroup.new()
	gruppe.allow_unpress = false
	for platz: String in Aufsaetze.PLAETZE:
		var k := menue._knopf("", 18, Vector2((RECHTS - 66) / 2.0, 60))
		k.toggle_mode = true
		k.button_group = gruppe
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k.pressed.connect(platz_waehlen.bind(platz))
		var inhalt := VBoxContainer.new()
		inhalt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inhalt.offset_left = 18
		inhalt.offset_right = -10
		inhalt.alignment = BoxContainer.ALIGNMENT_CENTER
		inhalt.add_theme_constant_override("separation", 0)
		inhalt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		k.add_child(inhalt)
		inhalt.add_child(menue._text(str(Aufsaetze.PLATZ_NAMEN[platz]), 14, Color(Hauptmenue.KNOCHEN, 0.5)))
		var name_label := menue._text("", 20, Hauptmenue.KNOCHEN)
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		inhalt.add_child(name_label)
		kacheln.add_child(k)
		reihen[platz] = k
		_namen[platz] = name_label
	_optionen_titel = menue._text("", 15, Color(Hauptmenue.KNOCHEN, 0.55))
	_aufsatzgruppe.add_child(menue._abstand(2))
	_aufsatzgruppe.add_child(_optionen_titel)
	_optionen_liste = VBoxContainer.new()
	_optionen_liste.add_theme_constant_override("separation", 4)
	_aufsatzgruppe.add_child(_optionen_liste)
	_sonder_hinweis = menue._text("Sonderwaffe aus der Rohrpost:\neigene Technik, keine Aufsätze.", 18, Color(1, 1, 1, 0.45))
	spalte.add_child(_sonder_hinweis)
	spalte.add_child(menue._abstand(10))
	spalte.add_child(_ueberschrift("Resonanz"))
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", 8)
	spalte.add_child(reihe)
	var zurueck := menue._knopf("<", 22, Vector2(40, 44))
	zurueck.pressed.connect(resonanz_waehlen.bind(-1))
	reihe.add_child(zurueck)
	resonanz_knopf = menue._knopf("", 20, Vector2(190, 44))
	resonanz_knopf.pressed.connect(resonanz_waehlen.bind(1))
	reihe.add_child(resonanz_knopf)
	var vor := menue._knopf(">", 22, Vector2(40, 44))
	vor.pressed.connect(resonanz_waehlen.bind(1))
	reihe.add_child(vor)
	# Stufen I bis X der Waffenleiter in einer eigenen Reihe (früher nur die zwei Formen I und II)
	var stufen_reihe := HBoxContainer.new()
	stufen_reihe.add_theme_constant_override("separation", 4)
	spalte.add_child(stufen_reihe)
	var stufen_gruppe := ButtonGroup.new()
	stufen_gruppe.allow_unpress = false
	for i in Waffenleiter.STUFEN:
		var b := menue._knopf(Waffenleiter.roemisch(i + 1), 17, Vector2(44, 40))
		b.toggle_mode = true
		b.button_group = stufen_gruppe
		b.pressed.connect(stufe_setzen.bind(i + 1))
		b.tooltip_text = tr("Stufe %s") % Waffenleiter.roemisch(i + 1)
		stufen_reihe.add_child(b)
		stufen.append(b)
	_resonanz_info = menue._text("", 15, Color(1, 1, 1, 0.35))
	_resonanz_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spalte.add_child(_resonanz_info)
	_modus_hinweis = menue._text("Modus „Normal“: du startest mit der nackten Waffe", 16, Color(1.0, 0.75, 0.35, 0.85))
	_modus_hinweis.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spalte.add_child(_modus_hinweis)


## Ein Aufsatz in der Liste: Name links, Wirkung rechts. Zeigen = Werte vorab, Klick = anbauen.
func _option(id: String, gruppe: ButtonGroup) -> Button:
	var b := menue._knopf("", 18, Vector2(RECHTS - 50, 40))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.toggle_mode = true
	b.button_group = gruppe
	b.set_meta("id", id)
	var platz := aktiver_platz
	b.pressed.connect(aufsatz_setzen.bind(platz, id))
	b.mouse_entered.connect(func(): _werte_zeigen(id, platz))
	b.focus_entered.connect(func(): _werte_zeigen(id, platz))
	b.mouse_exited.connect(func(): _werte_zeigen())
	var inhalt := HBoxContainer.new()
	inhalt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inhalt.offset_left = 18
	inhalt.offset_right = -14
	inhalt.add_theme_constant_override("separation", 12)
	inhalt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(inhalt)
	var name_label := menue._text(Aufsaetze.name_von(id) if id != "" else "ohne", 18,
		Hauptmenue.KNOCHEN if id != "" else Color(1, 1, 1, 0.5))
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inhalt.add_child(name_label)
	var info := menue._text(str(Aufsaetze.ALLE[id].info) if id != "" else "Platz frei lassen", 14, Color(1, 1, 1, 0.42))
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	inhalt.add_child(info)
	b.tooltip_text = info.text
	return b


func _ueberschrift(text: String) -> Control:
	var kasten := VBoxContainer.new()
	kasten.add_theme_constant_override("separation", 2)
	kasten.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kasten.add_child(menue._text(text, 22, Hauptmenue.KNOCHEN))
	var linie := ColorRect.new()
	linie.color = Color(Hauptmenue.AKZENT, 0.8)
	linie.custom_minimum_size = Vector2(180, 2)
	linie.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	linie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kasten.add_child(linie)
	return kasten


## Balken eines Werts: hell bis zum kleineren Wert, dazwischen grün (besser) oder rot (schlechter) als die nackte Waffe.
class Balken extends Control:
	var vorher := 0.0
	var jetzt := 0.0
	var mehr_ist_besser := true

	func setzen(v: float, j: float, mehr: bool) -> void:
		vorher = clampf(v, 0.0, 1.0)
		jetzt = clampf(j, 0.0, 1.0)
		mehr_ist_besser = mehr
		queue_redraw()

	func _draw() -> void:
		var h := size.y
		draw_rect(Rect2(0, 0, size.x, h), Color(1, 1, 1, 0.08))
		var klein := minf(vorher, jetzt)
		draw_rect(Rect2(0, 0, size.x * klein, h), Color(Hauptmenue.KNOCHEN, 0.72))
		if absf(jetzt - vorher) > 0.002:
			var besser := (jetzt > vorher) == mehr_ist_besser
			var farbe := Waffeneditor.GRUEN if besser else Waffeneditor.ROT
			draw_rect(Rect2(size.x * klein, 0, size.x * absf(jetzt - vorher), h), Color(farbe, 0.85))


## Marken an der Waffe: ein Punkt je Platz mit Namen; gefüllt = Aufsatz dran, Ring = frei, rot = aufgeklappt.
class Marken extends Control:
	var editor: Waffeneditor

	func _draw() -> void:
		if editor == null or editor.vorschau == null:
			return
		var schrift := get_theme_default_font()
		for platz: String in Aufsaetze.PLAETZE:
			var p := editor.marke(platz)
			if p == Vector2.INF:
				continue
			var aktiv := platz == editor.aktiver_platz
			var belegt := Ausruestung.am_platz(editor.eintrag.aufsaetze, platz) != ""
			var farbe := Hauptmenue.AKZENT.lightened(0.2) if aktiv else Color(Hauptmenue.KNOCHEN, 0.9)
			draw_circle(p, 9.0 if aktiv else 7.0, Color(0, 0, 0, 0.55))
			if belegt:
				draw_circle(p, 5.5 if aktiv else 4.5, farbe)
			draw_arc(p, 9.0 if aktiv else 7.0, 0.0, TAU, 24, farbe, 2.0, true)
			var text := tr(Aufsaetze.PLATZ_NAMEN[platz])
			var ort := p + Vector2(14, 5)
			draw_string_outline(schrift, ort, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.8))
			draw_string(schrift, ort, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, farbe)
