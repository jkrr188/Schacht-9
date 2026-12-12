class_name Lauern
extends Node
## Hängt an einem Zombie, der lauert (Zombie.lauern): Der Liegende stellt sich tot und springt auf, wenn jemand an ihm
## vorbeigeht; der Stehende steht reglos im Dunkeln und stürmt los, sobald ihn das Licht einer Helmlampe trifft oder
## jemand zu nah kommt. Lärm ganz in der Nähe und Treffer wecken beide (Zombie.hoeren, Zombie.treffer).
## Zahlen in Grusel (grusel/grusel.gd).

var zombie: Zombie
var spieler := Callable()        ## liefert die Liste der Spieler, die ihn wecken können (Koop: alle)
var _takt := 0.0
var _zoegern := -1.0             ## läuft, sobald er ausgelöst ist: die Schrecksekunde davor
var _sturm := false


func einrichten(z: Zombie, wer: Callable) -> Lauern:
	zombie = z
	spieler = wer
	return self


func _physics_process(delta: float) -> void:
	if not is_instance_valid(zombie) or not zombie.lauert:
		queue_free()
		return
	if _zoegern >= 0.0:
		_zoegern -= delta
		if _zoegern <= 0.0:
			zombie.aufwachen(_sturm)
		return
	_takt -= delta
	if _takt > 0.0:
		return
	_takt = Grusel.LAUER_TAKT
	for sp: Spieler in spieler.call():
		if not is_instance_valid(sp) or sp.tot:
			continue
		var grund := Grusel.weckt(zombie.liegt, zombie.global_position, sp.global_position, sp.tarnung.duckt, _lampe_trifft(sp))
		if grund != "":
			ausloesen(grund == "licht")
			return


## Löst ihn aus: Nach einer Schrecksekunde (der Liegende zuckt erst) wacht er auf. sturm: Er rennt los.
func ausloesen(sturm: bool) -> void:
	if _zoegern >= 0.0:
		return
	_sturm = sturm
	_zoegern = Grusel.ZOEGERN_LIEGT if zombie.liegt else Grusel.ZOEGERN_STEHT


## Fällt der Kegel der Helmlampe dieses Spielers auf den Zombie (an, in Reichweite, freie Sicht)?
func _lampe_trifft(sp: Spieler) -> bool:
	var lampe := sp.kopflampe
	if lampe == null or not is_instance_valid(lampe) or not lampe.an or lampe.licht == null or not lampe.licht.visible:
		return false
	var von := lampe.licht.global_position
	var brust := zombie.global_position + Vector3(0, 1.1, 0)
	if not Grusel.im_kegel(von, -lampe.licht.global_basis.z, brust, lampe.licht.spot_range, lampe.licht.spot_angle):
		return false
	var raum := zombie.get_world_3d().direct_space_state
	return raum.intersect_ray(PhysicsRayQueryParameters3D.create(von, brust, 1)).is_empty()
