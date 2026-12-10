class_name Zahlenschloss
extends Node3D
## Zahlenpad an der Wand: E öffnet die Eingabe (ui/zahlenpad.gd), drei Stellen, Tasten 0 bis 9. Stimmt der Code,
## meldet es „geknackt“ (einmal) und bleibt grün; ein falscher Code schnarrt, das hören Zombies in der Nähe.
## Die Anzeige am Gerät zeigt mit, was getippt wird.

signal geknackt
## zustand: TIPPT, FALSCH oder RICHTIG
signal geaendert(eingabe: String, zustand: int)

enum {TIPPT, FALSCH, RICHTIG}

const STELLEN := 3
const ROT := Color(1.0, 0.2, 0.12)
const GRUEN := Color(0.3, 1.0, 0.45)
const BERNSTEIN := Color(1.0, 0.7, 0.25)

var code := "000"
var eingabe := ""
var zustand := TIPPT
var offen := false
var punkt: Kaufpunkt
var bunker: Node3D

var _ziffern: Array[Label3D] = []
var _lampe: StandardMaterial3D
var _pad: Zahlenpad


## wand = Punkt am Boden auf der Wandlinie, normale zeigt in den Raum. Das Gerät hängt in Brusthöhe.
func bauen(b: Node3D, wand: Vector3, normale: Vector3, geheim: String, ebene := 1) -> void:
	bunker = b
	code = geheim
	position = wand + Vector3(0, 1.38, 0)
	rotation.y = atan2(normale.x, normale.z)
	var gehaeuse := Stoffe.metall(Color(0.2, 0.22, 0.22), 0.5, 0.7)
	var dunkel := Stoffe.metall(Color(0.06, 0.065, 0.07), 0.6, 0.4)
	Geheimtuer._teil(self, Vector3(0, 0, 0.035), Vector3(0.34, 0.52, 0.07), gehaeuse, ebene)
	Geheimtuer._teil(self, Vector3(0, 0.17, 0.072), Vector3(0.27, 0.1, 0.01), dunkel, ebene, false)
	# zwölf Tasten wie am Nummernblock: 7 8 9 / 4 5 6 / 1 2 3 / ← 0 ✕
	var taste := Stoffe.metall(Color(0.42, 0.43, 0.42), 0.45, 0.5)
	for reihe in 4:
		for spalte in 3:
			Geheimtuer._teil(self, Vector3(-0.085 + spalte * 0.085, 0.06 - reihe * 0.075, 0.075), Vector3(0.062, 0.052, 0.014), taste, ebene, false)
	for i in STELLEN:
		var l := Label3D.new()
		l.text = "_"
		l.font_size = 64
		l.pixel_size = 0.0011
		l.modulate = BERNSTEIN
		l.outline_size = 0
		l.shaded = false
		l.double_sided = false
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.position = Vector3(-0.075 + i * 0.075, 0.17, 0.079)
		l.layers = ebene
		add_child(l)
		_ziffern.append(l)
	_lampe = Stoffe.leucht(ROT, 2.0).duplicate()
	Geheimtuer._teil(self, Vector3(0.125, 0.235, 0.072), Vector3(0.03, 0.02, 0.012), _lampe, ebene, false)
	punkt = Kaufpunkt.new()
	punkt.einrichten("Zahlenpad bedienen", 0, null, 2.0)
	punkt.position = Vector3(0, 0, 0.3)
	punkt.benutzt.connect(_bedienen)
	add_child(punkt)


func _bedienen(_sp: Spieler) -> void:
	if offen or is_instance_valid(_pad):
		return
	_pad = Zahlenpad.new()
	add_child(_pad)
	_pad.oeffnen(self)


## Eine Ziffer tippen. Nach der dritten wird geprüft; nach einem falschen Code beginnt die nächste Ziffer von vorn.
func eingeben(ziffer: int) -> void:
	if offen or ziffer < 0 or ziffer > 9:
		return
	if zustand == FALSCH:
		eingabe = ""
		zustand = TIPPT
	eingabe += str(ziffer)
	_ton(Kleinklang.taste(ziffer), -14.0)
	if eingabe.length() >= STELLEN:
		if eingabe == code:
			offen = true
			zustand = RICHTIG
			punkt.aktiv = false
			_ton(Kleinklang.richtig(), -8.0)
			_zeigen()
			geknackt.emit()
			return
		zustand = FALSCH
		_ton(Kleinklang.falsch(), -6.0)
		if is_inside_tree():
			Tarnung.laerm(get_tree(), global_position, 14.0)
	_zeigen()


## Letzte Ziffer zurücknehmen (oder die falsche Eingabe leeren).
func loeschen() -> void:
	if offen:
		return
	eingabe = "" if zustand == FALSCH else eingabe.left(maxi(eingabe.length() - 1, 0))
	zustand = TIPPT
	_zeigen()


func _zeigen() -> void:
	var farbe: Color = [BERNSTEIN, ROT, GRUEN][zustand]
	for i in _ziffern.size():
		_ziffern[i].text = eingabe[i] if i < eingabe.length() else "_"
		_ziffern[i].modulate = farbe
	if _lampe:
		var an := GRUEN if offen else ROT
		_lampe.albedo_color = an
		_lampe.emission = an
	geaendert.emit(eingabe, zustand)


func _ton(strom: AudioStream, laut: float) -> void:
	if is_inside_tree() and is_instance_valid(bunker):
		Effekte.klang_bei(bunker, strom, global_position, laut)
