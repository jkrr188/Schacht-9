class_name Grubenrad
extends Node3D
## Das Grubenrad an der Nordwand des Spielsaals: ein Glücksrad aus einer alten Seilscheibe, 20 Felder (Saalplan.RAD_*).
## Gesetzt wird mit Kristallchips auf die drei Mulden des Münzbretts (Rot, Grün, Schwarz), angeworfen am Pfosten.
## Das Rad läuft RAD_DAUER Sekunden Spielzeit aus, die Birnen jagen im Kreis, dann zahlt Bajo aus.
## Ursprung = Mitte der Rückwand am Boden, Blick nach +z (wie das Modell saal_rad).

signal gedreht(feld: int, auszahlung: int)

const MULDEN_X := [-0.38, 0.0, 0.38]
const MULDE_Y := 0.912
const MULDE_Z := 0.62
const FARBEN := {"rot": Color(1.0, 0.3, 0.22), "gruen": Color(0.3, 1.0, 0.55), "schwarz": Color(0.85, 0.88, 0.92)}

var bunker: Bunker
var scheibe: MeshInstance3D
var winkel := 0.0                ## Grad, wie die Scheibe gerade steht
var einsaetze := {}              ## Farbe → Rohkristalle in der laufenden Runde
var laeuft := false
var wurf_fest := -1.0            ## Tests: so fällt das Feld (0 bis 1)
var mulden: Array[Kaufpunkt] = []
var anwerfen: Kaufpunkt
var los := RandomNumberGenerator.new()
var _stapel := {}                ## Farbe → Node3D mit den Chips
var _birnen: StandardMaterial3D
var _licht: OmniLight3D
var _ebene := 1
var _zeit := 0.0


func bauen(b: Bunker, ebene: int) -> Grubenrad:
	bunker = b
	_ebene = ebene
	name = "Grubenrad"
	los.randomize()
	_birnen = Stoffe.leucht(Color(1.0, 0.72, 0.32), 2.4).duplicate()
	add_child(Requisit.teil("saal_rad", {"leucht-rad": _birnen}, ebene))
	scheibe = Requisit.teil("saal_rad_scheibe", {"kristall-chip": Color(0.45, 0.95, 0.8)}, ebene)
	add_child(scheibe)
	scheibe.position = Vector3(0, Saalplan.RAD_ACHSE_Y, 0.3)
	_licht = OmniLight3D.new()
	_licht.light_color = Color(1.0, 0.75, 0.45)
	_licht.light_energy = 1.2
	_licht.omni_range = 4.5
	_licht.omni_attenuation = 1.4
	_licht.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN
	add_child(_licht)
	_licht.position = Vector3(0, 1.6, 1.1)
	for i in 3:
		var farbe: String = Saalplan.RAD_FARBEN[i]
		var halter := Node3D.new()
		add_child(halter)
		halter.position = Vector3(MULDEN_X[i], MULDE_Y, MULDE_Z)
		_stapel[farbe] = halter
		var k := Kaufpunkt.new().einrichten("", 0, null, 1.6)
		add_child(k)
		k.position = Vector3(MULDEN_X[i], MULDE_Y + 0.08, MULDE_Z + 0.05)
		k.pruefung = _setzen_pruefen.bind(farbe, k)
		k.benutzt.connect(_setzen.bind(farbe))
		mulden.append(k)
	anwerfen = Kaufpunkt.new().einrichten(Sprache.t("Rad anwerfen"), 0, null, 1.8)
	add_child(anwerfen)
	anwerfen.position = Vector3(0.86, 1.45, 0.25)
	anwerfen.pruefung = _anwerfen_pruefen
	anwerfen.benutzt.connect(func(_sp: Spieler): drehen())
	return self


func summe() -> int:
	var s := 0
	for f: String in einsaetze:
		s += int(einsaetze[f])
	return s


func _setzen_pruefen(_sp: Spieler, farbe: String, k: Kaufpunkt) -> String:
	var alt := int(einsaetze.get(farbe, 0))
	var neu := _naechster(farbe)
	k.text = Sprache.t("%s setzen · %d ◆ → %d ◆ · zahlt %d×") % [Sprache.t(_name(farbe)), alt, neu, int(Saalplan.RAD_QUOTE[farbe])]
	if laeuft:
		return Sprache.t("Das Rad läuft")
	if neu == alt:
		return Sprache.t("Zu wenig Rohkristalle") if bunker.schicht.kristalle < 1 else Sprache.t("Höchstens %d ◆ je Runde") % Saalplan.EINSATZ_MAX
	return ""


static func _name(farbe: String) -> String:
	return {"rot": "Rot", "gruen": "Grün", "schwarz": "Schwarz"}[farbe]


## Nächster Einsatz auf diese Mulde: eine Stufe höher, solange Kristalle und die Grenze der Runde reichen; danach
## wieder von vorn (der Rest kommt zurück).
func _naechster(farbe: String) -> int:
	var alt := int(einsaetze.get(farbe, 0))
	var platz := alt + mini(bunker.schicht.kristalle, Saalplan.EINSATZ_MAX - summe())
	var neu := Saalplan.naechster_einsatz(alt, platz)
	return neu if neu > 0 else alt


func _setzen(_sp: Spieler, farbe: String) -> void:
	setzen(farbe)


## Einsatz auf eine Farbe eine Stufe weiter (Tests rufen das direkt).
func setzen(farbe: String) -> void:
	if laeuft:
		return
	var alt := int(einsaetze.get(farbe, 0))
	var neu := _naechster(farbe)
	if neu > alt and not bunker.schicht.kristall_ausgeben(neu - alt):
		return
	if neu < alt:
		bunker.schicht.kristall_nehmen(alt - neu)
	einsaetze[farbe] = neu
	if neu == 0:
		einsaetze.erase(farbe)
	_chips(farbe)
	Effekte.klang_bei(bunker, Klang.saal("chip"), global_position + global_basis * Vector3(0, 1.0, 0.7), -6.0, los.randf_range(0.9, 1.1))


## Chips auf einer Mulde neu stapeln (je Kristall ein Chip, höchstens zwei Stapel).
func _chips(farbe: String) -> void:
	var halter: Node3D = _stapel[farbe]
	for c in halter.get_children():
		halter.remove_child(c)
		c.queue_free()
	var n := int(einsaetze.get(farbe, 0))
	for i in n:
		var chip := Requisit.teil("saal_chip", {"kristall-chip": FARBEN[farbe]}, _ebene)
		halter.add_child(chip)
		var stapel := i / 10
		chip.position = Vector3(-0.03 + stapel * 0.055, (i % 10) * 0.0072, (stapel - 0.5) * 0.02)
		chip.rotation.y = i * 0.7


func _anwerfen_pruefen(_sp: Spieler) -> String:
	if laeuft:
		return Sprache.t("Das Rad läuft")
	return Sprache.t("Erst auf eine Mulde setzen") if summe() == 0 else ""


## Wirft das Rad an. Das Feld steht vorher fest (Wurf), das Rad läuft dorthin aus.
func drehen() -> void:
	if laeuft or summe() == 0:
		return
	laeuft = true
	var feld := Saalplan.rad_feld(wurf_fest if wurf_fest >= 0.0 else los.randf())
	var ziel := Saalplan.rad_winkel(feld) + los.randf_range(-5.5, 5.5)
	var ende := winkel + Saalplan.RAD_RUNDEN * 360.0 + fposmod(ziel - winkel, 360.0)
	var t := scheibe.create_tween()
	t.tween_property(scheibe, "rotation:z", deg_to_rad(ende), Saalplan.RAD_DAUER).from(deg_to_rad(winkel)) \
			.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.finished.connect(_steht.bind(ende))
	Effekte.klang_bei(bunker, Klang.saal("rad"), scheibe.global_position, -2.0)


func _steht(ende: float) -> void:
	winkel = fposmod(ende, 360.0)
	scheibe.rotation.z = deg_to_rad(winkel)
	var feld := Saalplan.feld_bei(winkel)
	var lohn := Saalplan.rad_auszahlung(einsaetze, feld)
	laeuft = false
	if lohn > 0:
		bunker.schicht.kristall_nehmen(lohn)
	var farbe := Saalplan.rad_farbe(feld)
	einsaetze.clear()
	for f: String in _stapel:
		_chips(f)
	Effekte.klang_bei(bunker, Klang.saal("gewinn" if lohn > 0 else "verloren"), scheibe.global_position, -3.0)
	if bunker.hud:
		bunker.hud.ansage((Sprache.t("%s · %d ◆") % [Sprache.t(_name(farbe)), lohn]) if lohn > 0 else Sprache.t("%s · die Bank nimmt") % Sprache.t(_name(farbe)),
				FARBEN[farbe])
	gedreht.emit(feld, lohn)


func _process(delta: float) -> void:
	_zeit += delta
	if laeuft:
		var w := wrapf(rad_to_deg(scheibe.rotation.z), 0.0, 360.0)
		var feld := Saalplan.feld_bei(w)
		var farbe := Saalplan.rad_farbe(feld)
		_licht.light_color = (FARBEN[farbe] as Color).lerp(Color(1.0, 0.75, 0.45), 0.45)
		_birnen.emission_energy_multiplier = 1.4 + 1.6 * (0.5 + 0.5 * sin(_zeit * 26.0))
	else:
		_licht.light_color = Color(1.0, 0.75, 0.45)
		_birnen.emission_energy_multiplier = 2.0 + 0.4 * sin(_zeit * 1.3)
