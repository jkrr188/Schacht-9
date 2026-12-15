class_name Geber
extends Node3D
## Bajos Geber und Stammgäste im Spielsaal: Zombies ohne Verstand an der Kette (keine Zombies der Regie). Rumpf, Kopf
## und Arme kommen aus Blender (blender/bunker/spielsaal.py: saal_geber, saal_gast, saal_geber_kopf, saal_geber_arm_*),
## Kopf und Arme bewegen sich einzeln: Der Kopf folgt dem nächsten Spieler, die Arme greifen zu, wenn gegeben wird.
## Das Netz zeichnet auf der Ebene des Bereichs und schläft mit ihm (Raumschlaf hält _process an).

const BLICK := 4.5           ## so nah muss ein Spieler sein, damit der Kopf ihm folgt
const KOPF_GRENZE := 1.1     ## Bogenmaß, weiter dreht der Hals nicht

var sitzt := false
var kopf: MeshInstance3D
var arme: Array[MeshInstance3D] = []
var spieler_holen: Callable   ## gibt die Spieler zurück, denen der Kopf folgen kann
var _ruhe := 0.0              ## Neigung der Arme in Ruhe (sitzend höher, damit die Hände auf dem Tisch liegen)
var _zeit := 0.0
var _zucken := 0.0
var _gier := 0.0
var _los := RandomNumberGenerator.new()


## sitzend = Stammgast im Sessel, sonst Geber hinter dem Tisch. weste färbt die Weste (Stoff „stoff-weste“).
func bauen(sitzend: bool, ebene: int, weste: Color, saat := 0) -> Geber:
	sitzt = sitzend
	name = "Gast" if sitzend else "Geber"
	_los.seed = saat
	_zeit = _los.randf_range(0.0, 20.0)
	var farben := {"stoff-weste": weste}
	add_child(Requisit.teil("saal_gast" if sitzend else "saal_geber", farben, ebene))
	kopf = Requisit.teil("saal_geber_kopf", {}, ebene)
	add_child(kopf)
	kopf.position = Vector3(0, 1.17 if sitzend else 1.49, 0)
	_ruhe = deg_to_rad(-30.0) if sitzend else 0.0
	for i in 2:
		var arm := Requisit.teil(["saal_geber_arm_r", "saal_geber_arm_l"][i], {}, ebene)
		add_child(arm)
		arm.position = Vector3(-0.25 if i == 0 else 0.25, 1.06 if sitzend else 1.38, 0)
		arm.rotation.x = _ruhe
		arme.append(arm)
	return self


func _process(delta: float) -> void:
	_zeit += delta
	_zucken = maxf(0.0, _zucken - delta * 3.0)
	if _los.randf() < delta * 0.12:
		_zucken = 1.0
	var ziel := _ziel_gier()
	_gier = lerpf(_gier, ziel, minf(1.0, delta * 2.5))
	var t := _zeit
	kopf.rotation = Vector3(sin(t * 0.7) * 0.06 + _zucken * 0.18 * sin(t * 40.0), _gier + sin(t * 0.43) * 0.08,
			sin(t * 0.9) * 0.05 + _zucken * 0.12)


## Wohin der Kopf schaut: zum nächsten Spieler in BLICK Metern, sonst geradeaus.
func _ziel_gier() -> float:
	if not spieler_holen.is_valid():
		return 0.0
	var beste := BLICK
	var gier := 0.0
	for sp: Node3D in spieler_holen.call():
		if not is_instance_valid(sp):
			continue
		var d := global_position.distance_to(sp.global_position)
		if d < beste:
			beste = d
			var lokal := to_local(sp.global_position)
			gier = clampf(atan2(lokal.x, lokal.z), -KOPF_GRENZE, KOPF_GRENZE)
	return gier


## Ein Arm (0 rechts, 1 links) greift zu einem Ort (Welt) und kommt zurück: Karte geben, Chips einstreichen.
func greifen(ort: Vector3, arm := 0, dauer := 0.45) -> void:
	if not is_inside_tree() or arme.is_empty():
		return
	var a := arme[clampi(arm, 0, 1)]
	var lokal := to_local(ort) - a.position
	var neigung := _ruhe - clampf((lokal.length() - 0.6) * 1.2, -0.3, 0.7)
	var dreh := clampf(atan2(lokal.x, lokal.z), -0.9, 0.9)
	var t := a.create_tween()
	t.tween_property(a, "rotation", Vector3(neigung, dreh, 0.0), dauer * 0.5).set_trans(Tween.TRANS_SINE)
	t.tween_property(a, "rotation", Vector3(_ruhe, 0.0, 0.0), dauer * 0.5).set_trans(Tween.TRANS_SINE)


## Kurzes Nicken (die Bank nimmt an).
func nicken() -> void:
	if not is_inside_tree():
		return
	_zucken = 0.6
	var t := kopf.create_tween()
	t.tween_property(kopf, "position:y", kopf.position.y - 0.04, 0.15)
	t.tween_property(kopf, "position:y", kopf.position.y, 0.25)
