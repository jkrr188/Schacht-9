class_name Wuehler
extends Node
## Wühler (untere Etage): ein Hauer mit Grubenhelm und Spitzhacke, der sich durch den Boden gräbt. Steht der Spieler
## weiter weg, hackt er sich in den Boden, wühlt unsichtbar und unverwundbar auf ihn zu – eine Staubspur und Poltern
## verraten ihn – und bricht ein paar Meter neben ihm wieder heraus, am liebsten in seinem Rücken. An der Stelle
## staubt es kurz vorher (Zeit zum Umdrehen). Danach braucht er eine Atempause.

enum Phase { OBEN, GRABEN, UNTEN, AUFTAUCHEN }

const WEITE := Vector2(7.0, 26.0)        ## so weit muss der Spieler weg sein, damit er gräbt
const PAUSE := Vector2(8.0, 13.0)
const ERSTE_PAUSE := Vector2(2.5, 5.0)
const GRABEN := 0.9                      ## so lange hackt er sich hinein
const TEMPO_UNTEN := 6.5                 ## m/s unter der Erde
const UNTEN_MIN := 1.2                   ## so lange bleibt er mindestens unten
const UNTEN_MAX := 7.0
const ABSTAND := Vector2(2.4, 3.6)       ## so weit vom Spieler bricht er heraus
const VORWARNUNG := 0.75                 ## so lange staubt es, bevor er herauskommt
const HERAUS := 0.35
const TIEFE := 2.3
const SPUR_TAKT := 0.32
const STEIN := Color(0.32, 0.29, 0.25)

var zombie: Zombie
var phase := Phase.OBEN
var gegraben := 0                        ## so oft war er schon unten

var _bis := 4.0
var _zeit := 0.0
var _ziel := Vector3.ZERO
var _spur := 0.0
var _zufall := RandomNumberGenerator.new()


func _ready() -> void:
	zombie = get_parent() as Zombie
	if zombie == null:
		return
	_zufall.randomize()
	_bis = _zufall.randf_range(ERSTE_PAUSE.x, ERSTE_PAUSE.y)
	zombie.gestorben.connect(_gestorben)


func _physics_process(delta: float) -> void:
	if zombie == null or zombie.ist_tot() or zombie.zustand == Zombie.Zustand.AUFTAUCHEN:
		return
	var ziel := zombie.ziel
	_zeit += delta
	if phase != Phase.OBEN:
		zombie.steckt_seit = zombie._jetzt()   # gräbt mit Absicht, steckt nicht fest (Regie)
	match phase:
		Phase.OBEN:
			_bis -= delta
			if _bis > 0.0 or ziel == null or ziel.tot or zombie.zustand != Zombie.Zustand.JAGEN or zombie.kriecht:
				return
			var weg := ziel.global_position - zombie.global_position
			if absf(weg.y) > 1.5:
				return
			weg.y = 0.0
			if weg.length() > WEITE.x and weg.length() < WEITE.y:
				eingraben()
		Phase.GRABEN:
			zombie.festnieten(0.3)
			_figur_hoehe(-TIEFE * smoothstep(0.3, GRABEN, _zeit))
			if _zeit >= 0.3 and zombie._form and not zombie._form.disabled:
				_verbergen(true)
			if _zeit >= GRABEN:
				phase = Phase.UNTEN
				_zeit = 0.0
				_spur = 0.0
				if ziel:
					_ziel = ziel_bei(ziel)
		Phase.UNTEN:
			zombie.festnieten(0.3)
			if ziel == null or ziel.tot:
				return
			if _ziel.distance_to(ziel.global_position) > ABSTAND.y + 3.0:
				_ziel = ziel_bei(ziel)   # der Spieler ist weitergelaufen
			var weg := _ziel - zombie.global_position
			weg.y = 0.0
			var schritt := TEMPO_UNTEN * delta
			if weg.length() > schritt:
				zombie.global_position += weg.normalized() * schritt
			else:
				zombie.global_position = Vector3(_ziel.x, zombie.global_position.y, _ziel.z)
			_spur -= delta
			if _spur <= 0.0:
				_spur = SPUR_TAKT
				_staub(zombie.global_position, 6, 0.6)
			if (weg.length() <= schritt and _zeit >= UNTEN_MIN) or _zeit >= UNTEN_MAX:
				zombie.global_position = _ziel
				zombie.reset_physics_interpolation()
				phase = Phase.AUFTAUCHEN
				_zeit = 0.0
				_staub(_ziel, 22, 1.2)
				Effekte.klang_bei(zombie.get_parent(), Klang.datei("stoneDrag2.ogg"), _ziel, 0.0, 0.7)
				Tarnung.laerm(zombie.get_tree(), _ziel, 7.0)
		Phase.AUFTAUCHEN:
			zombie.festnieten(0.3)
			if ziel:
				var blick := ziel.global_position - zombie.global_position
				zombie.rotation.y = atan2(blick.x, blick.z)
			if _zeit < VORWARNUNG:
				if fmod(_zeit, 0.2) < delta:
					_staub(_ziel, 8, 1.0)
				return
			if zombie._form.disabled:
				_verbergen(false)
				zombie._spiele("Run_Attack", 1.2)
				zombie._rufen(Klang.zombie_angriff(), 2.0)
				Effekte.splitter(zombie.get_parent(), _ziel + Vector3(0, 0.2, 0), Vector3.UP, STEIN, 26, 4.5)
				Effekte.klang_bei(zombie.get_parent(), Klang.datei("impactSoft_heavy_000.ogg"), _ziel, 2.0, 0.8)
				if ziel:
					ziel.erschuettern(0.25)
			var t := clampf((_zeit - VORWARNUNG) / HERAUS, 0.0, 1.0)
			_figur_hoehe(-TIEFE * (1.0 - t))
			if t >= 1.0:
				_auftauchen_fertig()


## Hackt sich in den Boden (öffentlich für Tests).
func eingraben() -> void:
	phase = Phase.GRABEN
	_zeit = 0.0
	gegraben += 1
	zombie.festnieten(0.3)
	zombie._spiele("Punch", 0.8)
	var ort := zombie.global_position
	_staub(ort, 20, 1.2)
	Effekte.splitter(zombie.get_parent(), ort + Vector3(0, 0.1, 0), Vector3.UP, STEIN, 18, 3.0)
	Effekte.klang_bei(zombie.get_parent(), Klang.datei("stoneDrag1.ogg"), ort, 0.0, 0.9)
	Tarnung.laerm(zombie.get_tree(), ort, 8.0)


## Wo er beim Spieler herausbricht: ein freier Punkt im Navigationsnetz, ABSTAND entfernt, bevorzugt hinter seinem Blick.
func ziel_bei(sp: Spieler) -> Vector3:
	var hinten := sp.kamera.global_basis.z if sp.kamera else -zombie.global_basis.z
	hinten.y = 0.0
	hinten = hinten.normalized() if hinten.length() > 0.01 else Vector3.BACK
	var karte := zombie.agent.get_navigation_map()
	var bester := sp.global_position
	for versuch in 8:
		var winkel := deg_to_rad(_zufall.randf_range(-60.0, 60.0) + (180.0 if versuch >= 5 else 0.0))
		var richtung := hinten.rotated(Vector3.UP, winkel)
		var punkt := sp.global_position + richtung * _zufall.randf_range(ABSTAND.x, ABSTAND.y)
		if not karte.is_valid():
			return punkt
		var netz := NavigationServer3D.map_get_closest_point(karte, punkt)
		var flach := Vector2(netz.x - sp.global_position.x, netz.z - sp.global_position.z).length()
		if absf(netz.y - sp.global_position.y) < 0.8 and flach > ABSTAND.x * 0.7 and netz.distance_to(punkt) < 1.2:
			return netz
		bester = netz
	return bester


func _auftauchen_fertig() -> void:
	phase = Phase.OBEN
	_zeit = 0.0
	_bis = _zufall.randf_range(PAUSE.x, PAUSE.y)
	_figur_hoehe(0.0)
	zombie._festgenietet = 0.0
	zombie.entdecken(false)
	zombie._angriff_pause = 0.0
	zombie._gehen()


## Unter der Erde: unsichtbar für Kugeln, ohne Körper (Spieler und Zombies gehen darüber hinweg).
func _verbergen(an: bool) -> void:
	ZombieKoerper.zonen_schalten(zombie._zonen, not an)
	zombie._form.set_deferred("disabled", an)
	zombie.agent.avoidance_enabled = not an
	zombie.collision_layer = 0 if an else 8


func _figur_hoehe(y: float) -> void:
	if is_instance_valid(zombie._figur):
		zombie._figur.position.y = y


func _staub(ort: Vector3, menge: int, tempo: float) -> void:
	var welt := zombie.get_parent()
	if welt == null:
		return
	Effekte._partikel(welt, ort + Vector3(0, 0.05, 0), Vector3.UP, Effekte._staub(), menge, tempo, 0.9, Vector3(0.12, 0.12, 0.12))


func _gestorben(_z: Zombie, _zone: StringName) -> void:
	# unter der Erde erwischt (Granate, Resonanz): wieder hoch, damit man ihn fallen sieht
	if phase != Phase.OBEN:
		_figur_hoehe(0.0)
		phase = Phase.OBEN
