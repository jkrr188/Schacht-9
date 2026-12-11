class_name Schildtraeger
extends Node
## Schildträger (mittlere Etage): ein schwerer Wachmann mit einem Stück Schott als Schild vor der Brust. Kugeln von vorn
## prallen funkensprühend ab (Schwachstelle „schild“, hält alles); frei liegen der Kopf über dem Sehschlitz, die Beine
## und die Seiten. Aus ein paar Metern rammt er los: Wer getroffen wird, fliegt zurück. Verliert er ein Bein oder den
## linken Arm, fällt das Schild.

const TAKT := 0.2
const RAMMEN_WEITE := Vector2(3.0, 7.5)
const RAMMEN_PAUSE := Vector2(6.0, 9.0)
const AUSHOLEN := 0.55
const RAMMEN_TEMPO := 7.0
const RAMMEN_DAUER := 0.75
const RAMMEN_TREFFER := 1.5
const RAMMEN_ANTEIL := 0.8          ## Schaden als Anteil seines Schlags

enum Zug { NICHTS, AUSHOLEN, RAMMEN }

var zombie: Zombie
var zug := Zug.NICHTS
var abgewehrt := 0                  ## so viele Treffer hat das Schild schon abgehalten
var hat_schild := true

var _takt := 0.0
var _zeit := 0.0
var _bis := 3.0
var _richtung := Vector3.FORWARD
var _getroffen := false


func _ready() -> void:
	zombie = get_parent() as Zombie
	if zombie == null:
		return
	_bis = randf_range(2.0, 4.0)
	zombie.gestorben.connect(func(_z, _zone): _schild_weg(Vector3.ZERO))
	_aufbauen.call_deferred()


func _aufbauen() -> void:
	var s := schild()
	if s:
		s.getroffen.connect(_schild_getroffen)


func schild() -> Schwachstelle:
	return zombie._figur.schwachstellen.get("schild") if is_instance_valid(zombie._figur) else null


func _schild_getroffen(_s: Schwachstelle, _menge: float, _punkt: Vector3, _richtung: Vector3) -> void:
	abgewehrt += 1


func _physics_process(delta: float) -> void:
	if zombie == null or zombie.ist_tot() or zombie.zustand == Zombie.Zustand.AUFTAUCHEN:
		return
	_bis -= delta
	_zeit += delta
	_takt -= delta
	if _takt <= 0.0:
		_takt = TAKT
		if hat_schild and (zombie.kriecht or "arm_L" in zombie.glieder_ab):
			_schild_weg(-zombie.global_basis.z)
	var ziel := zombie.ziel
	if ziel == null or ziel.tot:
		return
	var weg := ziel.global_position - zombie.global_position
	weg.y = 0.0
	match zug:
		Zug.NICHTS:
			if not hat_schild or zombie.zustand != Zombie.Zustand.JAGEN or _bis > 0.0:
				return
			var d := weg.length()
			if d > RAMMEN_WEITE.x and d < RAMMEN_WEITE.y and absf(ziel.global_position.y - zombie.global_position.y) < 1.0 \
					and zombie.sieht_frei(zombie.global_position + Vector3(0, Zombie.AUGEN, 0)):
				zug = Zug.AUSHOLEN
				_zeit = 0.0
				zombie.festnieten(AUSHOLEN + 0.1)
				zombie._spiele("Idle_Attack", 1.3)
				zombie._rufen(Klang.zombie_angriff(), 1.0)
		Zug.AUSHOLEN:
			zombie.festnieten(0.2)
			if weg.length() > 0.1:
				zombie.rotation.y = lerp_angle(zombie.rotation.y, atan2(weg.x, weg.z), 1.0 - exp(-8.0 * delta))
			if _zeit >= AUSHOLEN:
				_richtung = weg.normalized() if weg.length() > 0.1 else zombie.global_basis.z
				zug = Zug.RAMMEN
				_zeit = 0.0
				_getroffen = false
				zombie._spiele("Run_Arms", 1.5)
		Zug.RAMMEN:
			zombie.festnieten(0.2)
			var zeit: float = zombie.get_meta(Wirkung.ZEITLUPE_META) if zombie.has_meta(Wirkung.ZEITLUPE_META) else 1.0
			zombie.velocity = _richtung * RAMMEN_TEMPO * zeit + Vector3(0, -0.5, 0)
			zombie.rotation.y = atan2(_richtung.x, _richtung.z)
			zombie.move_and_slide()
			if not _getroffen and weg.length() < RAMMEN_TREFFER and absf(ziel.global_position.y - zombie.global_position.y) < 1.2:
				_getroffen = true
				ziel.schaden_nehmen(zombie.schaden * RAMMEN_ANTEIL, zombie.global_position)
				ziel.rueckstoss_geben(Vector2(randf_range(-1.5, 1.5), 2.2))
				Effekte.klang_bei(zombie.get_parent(), Klang.datei("impactPlate_heavy_000.ogg"), zombie.global_position + Vector3(0, 1.2, 0), 0.0, 0.9)
			var gegen_wand := false
			for i in zombie.get_slide_collision_count():
				var n := zombie.get_slide_collision(i).get_normal()
				if absf(n.y) < 0.5 and n.dot(_richtung) < -0.6:
					gegen_wand = true
			if gegen_wand:
				Effekte.klang_bei(zombie.get_parent(), Klang.datei("impactMetal_heavy_000.ogg"), zombie.global_position + Vector3(0, 1.2, 0), 0.0, 0.8)
			if gegen_wand or _getroffen or _zeit >= RAMMEN_DAUER:
				zug = Zug.NICHTS
				_bis = randf_range(RAMMEN_PAUSE.x, RAMMEN_PAUSE.y)
				zombie._festgenietet = 0.0
				zombie.festnieten(0.6 if gegen_wand else 0.25)


func _schild_weg(tempo: Vector3) -> void:
	if not hat_schild:
		return
	hat_schild = false
	var s := schild()
	if s:
		s.abschalten()
		Montur.abwerfen(s.stueck, zombie.get_parent(), tempo * 1.5)
	zug = Zug.NICHTS
