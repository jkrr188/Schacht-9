class_name Stimmpult
extends Node3D
## Das Stimmpult vor der Resonanzkammer (Blender-Modell „stimmpult“): ein Bogen um das Stimmwerk mit sechs Fassungen.
## In jeder schwebt der Kristall einer Resonanz (Modelle „resonanzkristall_<art>“, je Resonanz eine eigene Form) und
## dreht sich langsam zwischen drei Krallen. Davor steht der Kaufpunkt (Resonanzwahl).
##   - Blick auf einen Kristall: er hebt sich, dreht schneller, glüht auf, ein gläserner Ton in seiner Stimmung klingt,
##     und das ganze Stimmwerk (Licht, Leuchtrinne, Resonanzkreis) färbt sich in seine Farbe.
##   - Kauf: der Kristall entlädt sich in Blitzen auf die Waffe, die zur Gabel schwebt, und lädt danach langsam nach.
##   - Ohne Strom sinken die Kristalle in die Fassungen und werden dunkel; kommt der Strom, steigen sie nacheinander auf.
## Liegt am Ursprung der Kammer (gleiche Lage), läuft nur, solange ihr Bereich wach ist (Raumschlaf).

const R := 1.75              ## Bogen der Kristalle um die Mitte des Stimmwerks (wie blender/bunker/stimmwerk.py)
const SCHRITT := 12.0        ## Grad zwischen zwei Kristallen
const OBEN := 1.05           ## Oberkante des Pults
const SCHWEBE := 0.2         ## Mitte eines Kristalls über dem Pult
const HEBEN := 0.04          ## so weit hebt sich der Kristall im Blick
const LADEN := 4.0           ## Sekunden, bis ein entladener Kristall wieder voll glüht

var kammer: Resonanzkammer
var arten: Array[String] = []
var kristalle: Array[Node3D] = []      ## Halter je Kristall (schwebt, dreht)
var fokus := -1                         ## Kristall im Blick (-1 = keiner)
var _kern: Array[StandardMaterial3D] = []
var _fassung: Array[StandardMaterial3D] = []
var _hell := PackedFloat32Array()      ## Anteil Fokus je Kristall (0..1)
var _leer := PackedFloat32Array()      ## Entladung je Kristall (1 = gerade entladen)
var _hoch := PackedFloat32Array()      ## Anteil aufgestiegen (Strom) je Kristall
var _blitze := PackedFloat32Array()    ## Restzeit der Entladungsblitze je Kristall
var _blitz_takt := 0.0
var _strom := true
var _zeit := 0.0


## Ort eines Kristalls (i von 0 bis 5) im Raum der Kammer: Fassung auf dem Bogen, Schwebehöhe.
static func ort(i: int, anzahl := 6) -> Vector3:
	var w := deg_to_rad(-90.0 + (i - (anzahl - 1) / 2.0) * SCHRITT)
	return Vector3(R * cos(w), OBEN + SCHWEBE, -R * sin(w))


## Pult, Fassungen und Kristalle aufstellen (bau: Pult fest; ort, grad: Lage der Kammer).
func bauen(bau: Bau, ort_kammer: Vector3, grad: float, k: Resonanzkammer, konto: Konto, ebene: int) -> void:
	kammer = k
	arten.assign(Resonanz.ARTEN.keys())
	var farben := {}
	for i in arten.size():
		var farbe := Resonanz.farbe_von(arten[i])
		var f := StandardMaterial3D.new()
		f.albedo_color = Color(0.04, 0.04, 0.045)
		f.emission_enabled = true
		f.emission = farbe
		f.emission_energy_multiplier = 1.0
		_fassung.append(f)
		farben["leucht-f%d" % (i + 1)] = f
	Requisit.stellen(bau, "stimmpult", ort_kammer, grad, farben, false)
	var b := Basis(Vector3.UP, deg_to_rad(grad))
	for w in [-115.0, -90.0, -65.0]:   # Kollision in drei Stücken entlang des Bogens
		var a := deg_to_rad(w)
		var mitte := Vector3(1.735 * cos(a), 0.53, -1.735 * sin(a))
		bau.kollision(Transform3D(b * Basis(Vector3.UP, a + PI / 2.0), ort_kammer + b * mitte), Vector3(0.9, 1.06, 0.48))
	for i in arten.size():
		var art := arten[i]
		var farbe := Resonanz.farbe_von(art)
		var kern := StandardMaterial3D.new()
		kern.albedo_color = farbe.lerp(Color.WHITE, 0.35)
		kern.emission_enabled = true
		kern.emission = farbe
		kern.emission_energy_multiplier = 1.6
		kern.roughness = 0.2
		kern.rim_enabled = true
		kern.rim = 0.6
		_kern.append(kern)
		var halter := Node3D.new()
		halter.name = "Kristall_" + art
		halter.position = ort(i, arten.size())
		add_child(halter)
		var netz := Requisit.teil("resonanzkristall_" + art, {"leucht-kern": kern}, ebene)
		if netz:
			netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			halter.add_child(netz)
		kristalle.append(halter)
		# Name auf dem dunklen Feld vorn am Pult
		var w := deg_to_rad(-90.0 + (i - (arten.size() - 1) / 2.0) * SCHRITT)
		var schrift := Label3D.new()
		schrift.font = Schilder.schrift("druck")
		schrift.text = Resonanz.name_von(art)
		schrift.font_size = 40
		schrift.pixel_size = 0.00072
		schrift.modulate = farbe.lerp(Color.WHITE, 0.45)
		schrift.outline_size = 0
		schrift.position = Vector3(1.986 * cos(w), 0.95, -1.986 * sin(w))
		schrift.rotation.y = atan2(cos(w), -sin(w))
		schrift.layers = ebene
		schrift.shaded = false
		schrift.double_sided = false
		add_child(schrift)
		var wahl := Resonanzwahl.new().fuer_resonanz(art, kammer, konto)
		wahl.position = ort(i, arten.size()) + Vector3(0, -0.05, 0)
		add_child(wahl)
		kammer.wahlen.append(wahl)
	_hell.resize(arten.size())
	_leer.resize(arten.size())
	_hoch.resize(arten.size())
	_blitze.resize(arten.size())
	_hoch.fill(1.0)


## Kauf: Kristall art entlädt sich (Blitze zur Waffe, Funken, Klang) und lädt danach in LADEN Sekunden nach.
func entladen(art: String) -> void:
	var i := arten.find(art)
	if i < 0:
		return
	_leer[i] = 1.0
	_blitze[i] = 0.7
	if not is_inside_tree():
		return
	var da := kristalle[i].global_position
	Wirkung._funken(kammer.get_parent(), da, Resonanz.farbe_von(art), 14)
	Effekte.klang_bei(kammer.get_parent(), Klang.kammer("entladung"), da, -3.0,
		float(Resonanzkammer.STIMMTON.get(art, 1.0)))


## Ein Kristall ist im Blick: hebt sich und färbt das Stimmwerk (Tests und Fotos).
func helligkeit(i: int) -> float:
	return _hell[i] if i >= 0 and i < _hell.size() else 0.0


func entladung(i: int) -> float:
	return _leer[i] if i >= 0 and i < _leer.size() else 0.0


func _process(delta: float) -> void:
	_zeit += delta
	var strom := not kammer.strom_da.is_valid() or bool(kammer.strom_da.call())
	if strom != _strom:
		_strom = strom
		if strom and is_inside_tree():
			Effekte.klang_bei(kammer.get_parent(), Klang.kammer("wahl"), global_position + global_basis * Vector3(0, 1.2, 1.75),
				-12.0, 0.75)
	# Kristall im Blick des Spielers
	var neu := -1
	var sp := kammer.spieler_von()
	if sp and _strom and not kammer.beschaeftigt and sp.kaufpunkt is Resonanzwahl:
		neu = kammer.wahlen.find(sp.kaufpunkt as Resonanzwahl)
	if neu != fokus:
		fokus = neu
		if fokus >= 0 and is_inside_tree():
			Effekte.klang_bei(kammer.get_parent(), Klang.kammer("wahl"), kristalle[fokus].global_position, -9.0,
				float(Resonanzkammer.STIMMTON.get(arten[fokus], 1.0)))
	var hell_max := 0.0
	var farbe_blick := Resonanzkammer.RUHE_FARBE
	for i in kristalle.size():
		_hell[i] = move_toward(_hell[i], 1.0 if i == fokus else 0.0, delta * 3.5)
		_leer[i] = move_toward(_leer[i], 0.0, delta / LADEN)
		# ohne Strom sinken sie, mit Strom steigen sie nacheinander auf
		if not _strom:
			_hoch[i] = move_toward(_hoch[i], 0.0, delta * 0.9)
		elif i == 0 or _hoch[i - 1] > 0.35:
			_hoch[i] = move_toward(_hoch[i], 1.0, delta * 1.4)
		var h := _hell[i]
		var auf := smoothstep(0.0, 1.0, _hoch[i])
		var k := kristalle[i]
		k.position.y = OBEN + lerpf(0.11, SCHWEBE, auf) + sin(_zeit * 1.3 + i * 1.7) * 0.008 * auf + HEBEN * h
		k.rotation.y += delta * (0.45 + 2.6 * h) * (1.0 - 0.8 * _leer[i]) * auf
		k.rotation.z = sin(_zeit * 0.9 + i) * 0.06 * auf
		k.scale = Vector3.ONE * (1.0 + 0.18 * h)
		var puls := 1.0 + 0.18 * sin(_zeit * 2.1 + i * 2.3)
		var glanz := (0.06 + auf * (1.5 * puls + 4.0 * h)) * (1.0 - 0.85 * _leer[i])
		_kern[i].emission_energy_multiplier = glanz
		_fassung[i].emission_energy_multiplier = (0.05 + auf * (0.9 + 3.0 * h)) * (1.0 - 0.7 * _leer[i])
		if h > hell_max:
			hell_max = h
			farbe_blick = Resonanz.farbe_von(arten[i])
		# Entladung: Blitze vom Kristall zur Waffe in der Kammer
		if _blitze[i] > 0.0:
			_blitze[i] -= delta
			_blitz_takt -= delta
			if _blitz_takt <= 0.0 and is_inside_tree():
				_blitz_takt = randf_range(0.05, 0.09)
				var nach := kammer.schwebe_ort() + Vector3(randf_range(-0.2, 0.2), randf_range(-0.1, 0.1), 0)
				Wirkung.blitz(kammer.get_parent(), k.global_position, nach, Resonanz.farbe_von(arten[i]).lerp(Color.WHITE, 0.3), 0.08)
	if not kammer.beschaeftigt and not kammer.is_processing():
		kammer.ruhe_faerben(farbe_blick, hell_max, _strom, _zeit)
