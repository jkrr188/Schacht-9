class_name Bossverhalten
extends Node
## Gemeinsames der Etagen-Bosse (Grubenvogt, Schaltwaerter, Gastgeber; Werte in Bosse): Hängt wie das Spezialverhalten am
## Zombie. Laufen, Faustschlag, Treffer und Tod macht der Zombie selbst; hier kommen dazu: immer auf der Spur des
## Spielers, Helfer bei zwei Dritteln und einem Drittel des Lebens, Lichter, die nur im eigenen Bereich leuchten, und
## Schwachstellen, die den Boss stärker treffen (Bosse.ARTEN „stelle_faktor“). Die eigenen Angriffe stehen in zug().

signal helfer_rufen(anzahl: int, art: String)
signal betaeubt(sekunden: float)

const TAKT := 0.25

var zombie: Zombie
var art := ""
var stufe := Wellen.Stufe.NORMAL
var gerufen := 0                    ## so oft hat er schon Helfer gerufen
var spuert := true                  ## weiß immer, wo der Spieler ist (der Grubenvogt verliert das ohne Scheinwerfer)
var lichter: Array[Light3D] = []
var verborgen := false              ## im Fels oder in der Leitung: seine Lichter bleiben aus

var _takt := 0.0
var _betaeubt := 0.0


func _ready() -> void:
	zombie = get_parent() as Zombie
	if zombie == null:
		return
	zombie.gestorben.connect(_gestorben)
	_aufbauen.call_deferred()   # der Zombie baut gerade selbst noch seine Kinder auf


func daten() -> Dictionary:
	return Bosse.ARTEN.get(art, {})


func farbe() -> Color:
	return daten().get("farbe", Color.WHITE)


## Lichter und Schwachstellen anschließen (nachdem der Zombie seine Figur gebaut hat).
func _aufbauen() -> void:
	if not is_instance_valid(zombie) or zombie.ist_tot() or not is_instance_valid(zombie._figur):
		return
	for name_stelle: String in zombie._figur.schwachstellen:
		var s: Schwachstelle = zombie._figur.schwachstellen[name_stelle]
		s.getroffen.connect(_stelle_getroffen)
		s.zerstoert.connect(_stelle_zerstoert)
	aufbauen()


## Für die Bosse: eigene Lichter, Startwerte.
func aufbauen() -> void:
	pass


func _physics_process(delta: float) -> void:
	if zombie == null or zombie.ist_tot() or zombie.zustand == Zombie.Zustand.AUFTAUCHEN:
		return
	var ziel := zombie.ziel
	if ziel == null or ziel.tot:
		return
	_helfer_pruefen()
	_takt -= delta
	if _takt <= 0.0:
		_takt = TAKT
		if not verborgen:
			for l in lichter:
				Gegnerlicht.ausrichten(l, zombie)
		if spuert:
			# immer auf der Spur: wer ihn verloren hat, wird sofort wieder gefunden
			if zombie.zustand == Zombie.Zustand.SUCHEN:
				zombie.entdecken(false)
			elif zombie.zustand == Zombie.Zustand.JAGEN:
				zombie.spur = ziel.global_position
	if _betaeubt > 0.0:
		_betaeubt -= delta
		zombie.festnieten(0.2)
		return
	zug(delta, ziel)


## Die eigenen Angriffe des Bosses (je Bild, solange er lebt, jagt und nicht betäubt ist).
func zug(_delta: float, _ziel: Spieler) -> void:
	pass


## Betäubt: steht still, schwankt, nimmt keine Züge auf (z. B. Schwachstellen zerschossen).
func betaeuben(sekunden: float) -> void:
	_betaeubt = maxf(_betaeubt, sekunden)
	zombie.festnieten(0.2)
	zombie._spiele("HitReact", 0.5)
	Effekte.klang_bei(zombie.get_parent(), Klang.zombie_tod(), zombie.global_position + Vector3(0, 2.4, 0), 2.0, 0.5)
	betaeubt.emit(sekunden)


func ist_betaeubt() -> bool:
	return _betaeubt > 0.0


func _helfer_pruefen() -> void:
	var bei: Array = daten().get("helfer_bei", [])
	if gerufen >= bei.size():
		return
	var anteil := zombie.leben / maxf(zombie.max_leben, 1.0)
	if anteil <= float(bei[gerufen]):
		gerufen += 1
		bruellen(4.0)
		var b := zombie.get_parent() as Bunker
		if b and b.grusel and b.spieler and b.spieler.global_position.distance_squared_to(zombie.global_position)<484.0:
			b.grusel.bildrauschen(0.35,0.32)
			ring(b,zombie.global_position,farbe(),3.2,0.56)
		helfer_rufen.emit(int(daten().get("helfer", 3)), String(daten().get("helfer_art", "")))


## Ein Treffer auf eine Schwachstelle trifft auch den Boss, stärker als am Körper.
func _stelle_getroffen(stelle: Schwachstelle, menge: float, punkt: Vector3, richtung: Vector3) -> void:
	if zombie.ist_tot() or stelle.haelt:
		return
	var echt := menge * float(daten().get("stelle_faktor", 1.5))
	zombie.treffer(echt, &"koerper", punkt, richtung)
	Effekte.schadenszahl(zombie.get_parent(), punkt, echt, true)


## Für die Bosse: eine Schwachstelle ist zerbrochen.
func _stelle_zerstoert(_stelle: Schwachstelle) -> void:
	pass


func stelle(name_stelle: String) -> Schwachstelle:
	return zombie._figur.schwachstellen.get(name_stelle) if is_instance_valid(zombie._figur) else null


func bruellen(lautstaerke: float) -> void:
	Effekte.klang_bei(zombie.get_parent(), Klang.zombie_angriff(), zombie.global_position + Vector3(0, 2.4 * zombie.groesse * 0.6, 0),
		lautstaerke, 0.55)
	for l in lichter:
		if is_instance_valid(l):
			# Grundhelle merken: Brüllt er zweimal kurz hintereinander, bliebe das Licht sonst zu hell
			if not l.has_meta("grundhell"):
				l.set_meta("grundhell", l.light_energy)
			var hell: float = l.get_meta("grundhell")
			if l.has_meta("bruellt"):
				(l.get_meta("bruellt") as Tween).kill()
			var t := l.create_tween()
			l.set_meta("bruellt", t)
			t.tween_property(l, "light_energy", hell * 3.0, 0.12)
			t.tween_property(l, "light_energy", hell, 0.7)


func drehen(weg: Vector3, delta: float, schnell := 6.0) -> void:
	if weg.length() > 0.1:
		zombie.rotation.y = lerp_angle(zombie.rotation.y, atan2(weg.x, weg.z), 1.0 - exp(-schnell * delta))


func _gestorben(_z: Zombie, _zone: StringName) -> void:
	for l in lichter:
		Gegnerlicht.aus(l, 2.0)


## Leuchtender Ring am Boden, der sich ausbreitet (Druckwelle, Entladung, Glüher).
static func ring(welt: Node, ort: Vector3, farbe_ring: Color, weite: float, dauer := 0.45) -> void:
	if welt == null or not welt.is_inside_tree():
		return
	var r := MeshInstance3D.new()
	var form := TorusMesh.new()
	form.inner_radius = 0.85
	form.outer_radius = 1.0
	form.rings = 24
	form.ring_segments = 6
	r.mesh = form
	var stoff := StandardMaterial3D.new()
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stoff.albedo_color = Color(farbe_ring, 0.85)
	r.material_override = stoff
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.layers = Zombie.EBENE_ZOMBIE
	welt.add_child(r)
	r.global_position = ort + Vector3(0, 0.1, 0)
	r.scale = Vector3(0.4, 0.3, 0.4)
	var t := r.create_tween().set_parallel()
	t.tween_property(r, "scale", Vector3(weite, 0.3, weite), dauer).set_ease(Tween.EASE_OUT)
	t.tween_property(stoff, "albedo_color:a", 0.0, dauer + 0.05)
	t.chain().tween_callback(r.queue_free)


## Schaden im Umkreis am Spieler: innen voll, am Rand rand_anteil davon. Gibt true zurück, wenn er getroffen wurde.
static func umkreis_treffer(ziel: Spieler, mitte: Vector3, weite: float, menge: float, rand_anteil := 0.5) -> bool:
	if ziel == null or ziel.tot:
		return false
	var d := Vector2(ziel.global_position.x - mitte.x, ziel.global_position.z - mitte.z).length()
	if d >= weite or absf(ziel.global_position.y - mitte.y) > 1.8:
		return false
	ziel.schaden_nehmen(menge * lerpf(1.0, rand_anteil, d / weite), mitte)
	return true
