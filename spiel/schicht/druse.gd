class_name Druse
extends StaticBody3D
## Eine Kristalldruse an der Felswand, aus der man Rohkristalle bricht: Schüsse oder Schläge (Ebene 4,
## Schiessding.melden ruft beschossen) lassen sie singen und knistern, nach Zweige.DRUSE_TREFFER bricht sie, ein Stumpf
## bleibt, und Rohkristalle springen heraus (Schichtwerk.kristall_fallen). Das Splittern lockt Zombies. Zur nächsten
## Welle wächst sie nach (Schichtwerk._welle_beginnt). Die Kristallgrube setzt sie über Grubenbau._druse auf die
## leuchtenden Drusen am Steg des Kraters und im Alten Stollen; Spieler und Zombies gehen durch (nur Ebene 4).

const GRUPPE := &"drusen"
const STUMPF := 0.35         ## so viel bleibt nach dem Bruch
const LAERM := 12.0

var bunker: Bunker
var treffer := 0
var kaputt := false
var brueche := 0              ## wie oft sie in dieser Partie gebrochen ist (Tests)
var _netz: Node3D             ## der Kristall (Modell der Druse)
var _schein: OmniLight3D
var _schein_voll := 1.0
var _masz := 1.0
var _wackeln: Tween


## Stellt die Druse auf: netz und schein sind das Modell und sein Glimmen (schon in der Welt), ort ist der Fuß an der Wand,
## vorn zeigt aus der Wand.
func aufstellen(b: Bunker, netz: Node3D, schein: OmniLight3D, ort: Vector3, vorn: Vector3, masz: float) -> Druse:
	bunker = b
	_netz = netz
	_schein = schein
	_schein_voll = schein.light_energy if schein else 1.0
	_masz = masz
	add_to_group(GRUPPE)
	collision_layer = Schiessding.EBENE
	collision_mask = 0
	var form := CollisionShape3D.new()
	var kasten := BoxShape3D.new()
	kasten.size = Vector3(1.0, 1.1, 0.75) * masz
	form.shape = kasten
	form.position = Vector3(0, 0.55, 0.38) * masz
	add_child(form)
	b.add_child(self)
	var n := Vector3(vorn.x, 0, vorn.z).normalized()
	global_transform = Transform3D(Basis(Vector3.UP.cross(n).normalized(), Vector3.UP, n), ort)
	return self


## Wo die Kristalle herausspringen (vor der Druse, auf halber Höhe).
func mitte() -> Vector3:
	return global_transform * (Vector3(0, 0.55, 0.6) * _masz)


## Ein Schuss oder Schlag (Schiessding.melden).
func beschossen(punkt: Vector3, _richtung: Vector3, _wucht: float) -> void:
	if kaputt:
		Wirkung._funken(bunker, punkt, Color(0.6, 0.6, 0.62), 4)
		return
	treffer += 1
	Wirkung._funken(bunker, punkt, Grubenbau.KRISTALL, 10)
	Effekte.klang_bei(bunker, Klang.maschine("druse"), punkt, -4.0, 0.9 + treffer * 0.08)
	if treffer >= Zweige.DRUSE_TREFFER:
		brechen()
		return
	# der Kristall zittert und flackert
	if _schein:
		_schein.light_energy = _schein_voll * 2.4
	if _netz and _netz.is_inside_tree():
		if _wackeln and _wackeln.is_valid():
			_wackeln.kill()
		_netz.scale = Vector3.ONE * _masz * 1.06
		_wackeln = _netz.create_tween().set_parallel()
		_wackeln.tween_property(_netz, "scale", Vector3.ONE * _masz * (1.0 - treffer * 0.06), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if _schein:
			_wackeln.tween_property(_schein, "light_energy", _schein_voll, 0.4)


## Die Druse bricht: Ein Stumpf bleibt, die Kristalle springen heraus.
func brechen() -> void:
	if kaputt:
		return
	kaputt = true
	brueche += 1
	if _wackeln and _wackeln.is_valid():
		_wackeln.kill()
	var ort := mitte()
	if _netz:
		_netz.scale = Vector3.ONE * STUMPF * _masz
	if _schein:
		_schein.light_energy = _schein_voll * 0.15
	Effekte.klang_bei(bunker, Klang.maschine("bruch"), ort, 0.0)
	Effekte.lichtblitz(bunker, ort, Grubenbau.KRISTALL, 4.0, 6.0, 0.35)
	Wirkung._funken(bunker, ort, Grubenbau.KRISTALL, 26)
	var sp: Spieler = bunker.spieler if bunker else null
	Tarnung.locken(get_tree(), ort, LAERM * (sp.drusen_laerm if sp else 1.0))
	var schicht: Schichtwerk = bunker.schicht if bunker else null
	if schicht:
		var vorn := global_basis.z
		for k in schicht.kristall_fallen(ort, Zweige.DRUSE_KRISTALLE + (sp.drusen_extra if sp else 0)):
			k.springen((vorn * 2.2 + Vector3(randf_range(-0.6, 0.6), 1.2, 0)))


## Wächst nach (neue Welle): wieder voll und leuchtend.
func nachwachsen() -> void:
	if not kaputt:
		return
	kaputt = false
	treffer = 0
	if _netz:
		_netz.scale = Vector3.ONE * _masz
	if _schein:
		_schein.light_energy = _schein_voll
