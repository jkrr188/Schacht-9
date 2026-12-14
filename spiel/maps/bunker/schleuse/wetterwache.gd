class_name Wetterwache
extends Node3D
## Hängt an jedem Schott (Kind des Schotts, lokal wie das Schott: +Z zeigt in den einen Bereich, x läuft die Wand
## entlang) und macht das Rausgehen sicherer, sobald das Schott offen ist:
##   Wetterlampe je Seite: zeigt, wie viele Zombies auf der ANDEREN Seite stehen.
##   Wetterdüse: Wer durchgeht, bläst alles vor sich weg (Schleusen.DUESE_*); danach lädt sie nach (Lampe am Rahmen).
##   Notschott: Hebel neben dem Rahmen (beide Seiten), fährt die Platte für Schleusen.NOTSCHOTT_DAUER herunter.
## Im Run steuert die RunRegie die Schotte: Düse und Lampen gehen, das Notschott nicht.

var bunker: Bunker
var schott: Schott
var lampen: Array[Wetterlampe] = []
var hebel: Array[Kaufpunkt] = []
var notschott_dauer := Schleusen.NOTSCHOTT_DAUER   ## Tests kürzen das
var stoesse := 0                    ## so oft hat die Düse geblasen

var _uhr := 0.0
var _duese_ab := 0.0                ## ab dann ist die Düse wieder bereit
var _hebel_ab := 0.0
var _seiten := {}                   ## Spieler-Id → letzte Seite (+1/-1)
var _bereit: Array[StandardMaterial3D] = []
var _wolken: Array[CPUParticles3D] = []
var _takt := 0.0
var _ruhe := 0.0

const BEREIT := Color(0.27, 0.92, 0.85)


func anbauen(b: Bunker, s: Schott, ebene: int) -> Wetterwache:
	bunker = b
	schott = s
	name = "Wetterwache"
	s.add_child(self)
	var dunkel := Stoffe.metall(Color(0.16, 0.16, 0.16), 0.6, 0.8)
	var rot := Stoffe.metall(Color(0.62, 0.1, 0.07), 0.45, 0.6)
	for seite: float in [-1.0, 1.0]:
		var z := seite * (Schott.DICKE / 2.0 + 0.17)
		# Wetterlampe auf Augenhöhe am Rahmenpfosten gegenüber dem Notschott-Hebel; zählt die andere Seite
		var l := Wetterlampe.new().bauen(b, ebene)
		add_child(l)
		l.position = Vector3(-seite * (s.breite / 2.0 + 0.12), 2.05, z + seite * 0.04)
		l.rotation.y = 0.0 if seite > 0 else PI
		lampen.append(l)
		# Düsen oben an beiden Pfosten, mit Bereitschaftslampe
		var licht := Stoffe.leucht(BEREIT, 2.5)
		_bereit.append(licht)
		for x: float in [-1.0, 1.0]:
			var px := x * (s.breite / 2.0 + 0.12)
			Geheimtuer._teil(self, Vector3(px, s.hoehe - 0.25, z + seite * 0.06), Vector3(0.16, 0.16, 0.12), dunkel, ebene, false)
			Geheimtuer._teil(self, Vector3(px, s.hoehe - 0.25, z + seite * 0.13), Vector3(0.08, 0.08, 0.03), licht, ebene, false)
			_wolken.append(_wolke(Vector3(px - x * 0.12, s.hoehe - 0.3, z + seite * 0.14), seite, ebene))
		# Notschott-Hebel rechts neben dem Rahmen (aus Sicht dieser Seite)
		var hx := seite * (s.breite / 2.0 - 0.12)
		Geheimtuer._teil(self, Vector3(hx, 1.3, z - seite * 0.05), Vector3(0.22, 0.5, 0.1), dunkel, ebene, false)
		var griff := Geheimtuer._teil(self, Vector3(hx, 1.42, z + seite * 0.04), Vector3(0.05, 0.36, 0.05), rot, ebene, false)
		griff.rotation.z = deg_to_rad(-22.0 * seite)
		var schild := Label3D.new()
		schild.text = "NOTSCHOTT"
		schild.font_size = 64
		schild.pixel_size = 0.0022
		schild.position = Vector3(hx, 0.98, z + seite * 0.01)
		schild.rotation.y = 0.0 if seite > 0 else PI
		schild.layers = ebene
		Schilder.gestalten(schild, "schablone", Color(0.95, 0.35, 0.25))
		add_child(schild)
		var k := Kaufpunkt.new().einrichten("Notschott · 10 s zu", 0, null, 2.0)
		k.position = Vector3(hx, 1.35, z + seite * 0.25)
		k.pruefung = _hebel_pruefen
		k.benutzt.connect(notschliessen)
		add_child(k)
		hebel.append(k)
	_lampen_setzen()
	return self


func _wolke(ort: Vector3, seite: float, ebene: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = 22
	p.lifetime = 0.8
	p.explosiveness = 0.85
	var stoff := StandardMaterial3D.new()
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.vertex_color_use_as_albedo = true
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var netz := BoxMesh.new()
	netz.size = Vector3.ONE * 0.2
	netz.material = stoff
	p.mesh = netz
	p.direction = Vector3(0, -0.45, seite)
	p.spread = 22.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 9.0
	p.damping_min = 6.0
	p.damping_max = 8.0
	p.gravity = Vector3(0, 0.6, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 2.0
	var weiss := Gradient.new()
	weiss.set_color(0, Color(0.92, 0.97, 1.0, 0.55))
	weiss.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = weiss
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.layers = ebene
	p.position = ort
	add_child(p)
	return p


func _physics_process(delta: float) -> void:
	_uhr += delta
	_takt -= delta
	_ruhe -= delta
	if _ruhe > 0.0:
		return
	var nah := false
	for sp in Wetterlampe.spieler_von(bunker):
		var lokal := to_local(sp.global_position)
		var weit := Vector2(lokal.x, lokal.z).length()
		if weit > 6.0 or absf(lokal.y) > 3.0:
			_seiten.erase(sp.get_instance_id())
			continue
		nah = true
		var jetzt := 1 if lokal.z > 0.35 else (-1 if lokal.z < -0.35 else 0)
		if jetzt == 0:
			continue
		var vorher: int = _seiten.get(sp.get_instance_id(), jetzt)
		_seiten[sp.get_instance_id()] = jetzt
		if vorher != jetzt and schott.offen and not schott.not_zu and bereit():
			durchgang(float(jetzt))
	if _takt <= 0.0:
		_takt = 0.25
		_lampen_setzen()
	# ist keiner in der Nähe, reicht ein Blick viermal je Sekunde
	if not nah:
		_ruhe = 0.25


func bereit() -> bool:
	return _uhr >= _duese_ab


## Ein Spieler ist eben auf die Seite seite (+1/-1, lokal z) getreten: bläst alles vor ihm weg, wenn dort etwas steht.
func durchgang(seite: float) -> bool:
	var vorne := global_transform.basis.z.normalized() * seite
	var mitte := global_position
	var getroffen := blasen(bunker, mitte, vorne, Schleusen.DUESE_WEITE)
	if getroffen == 0:
		return false
	stoesse += 1
	_duese_ab = _uhr + Schleusen.DUESE_PAUSE
	for i in _wolken.size():
		var w := _wolken[i]
		var auf_der_seite := (i < _wolken.size() / 2) == (seite < 0)
		if auf_der_seite:
			w.restart()
	_lampen_setzen()
	return true


## Druckstoß ohne Schott (Ankunft aus einer Schleuse, Kammertür): schiebt alle Zombies im Umkreis weite um mitte weg,
## mit vorne nur die auf dieser Seite. Gibt zurück, wie viele es getroffen hat.
static func blasen(welt: Node, mitte: Vector3, vorne: Vector3, weite: float) -> int:
	var regie: Node = welt.get("regie")
	if regie == null:
		return 0
	var ids: Array[int] = []
	for z: Zombie in regie.lebend:
		if not is_instance_valid(z) or z.ist_tot() or z.boss:
			continue
		if not Schleusen.im_bereich(z.global_position, mitte, weite, vorne):
			continue
		var weg := z.global_position - mitte
		weg.y = 0.0
		if weg.length() < 0.2:
			weg = vorne if vorne != Vector3.ZERO else Vector3.FORWARD
		z.wegblasen(weg, Schleusen.DUESE_TEMPO)
		ids.append(z.get_instance_id())
	if ids.is_empty():
		return 0
	Effekte.klang_bei(welt, Kleinklang.dampf(), mitte + Vector3(0, 2.2, 0), -2.0, 1.35)
	Tarnung.laerm(welt.get_tree(), mitte, 12.0)
	# kurz danach stehen sie benommen (Instanz-Ids: ein Zombie kann bis dahin frei werden)
	welt.get_tree().create_timer(0.45, false, true).timeout.connect(Wetterwache._benommen.bind(ids))
	return ids.size()


## Druckstoß etwas später (Kammertür: erst wenn die Platte halb unten ist). Über die Instanz-Id der Map, weil der
## Timer die Map überleben kann.
static func blasen_spaeter(welt: Node, sekunden: float, mitte: Vector3, vorne: Vector3, weite: float) -> void:
	welt.get_tree().create_timer(sekunden, false, true).timeout.connect(
			Wetterwache._blasen_id.bind(welt.get_instance_id(), mitte, vorne, weite))


static func _blasen_id(id: int, mitte: Vector3, vorne: Vector3, weite: float) -> void:
	var welt := instance_from_id(id) as Node
	if is_instance_valid(welt) and welt.is_inside_tree():
		blasen(welt, mitte, vorne, weite)


static func _benommen(ids: Array[int]) -> void:
	for id in ids:
		var z := instance_from_id(id) as Zombie
		if is_instance_valid(z) and not z.ist_tot():
			z.festnieten(Schleusen.DUESE_STARRE)


func _lampen_setzen() -> void:
	var offen := schott.offen
	var vorne := global_transform.basis.z.normalized()
	for i in lampen.size():
		var seite := -1.0 if i == 0 else 1.0
		# die Lampe auf Seite „seite“ zählt die andere Seite
		lampen[i].zielen(global_position, -vorne * seite)
		lampen[i].aktiv = offen
		hebel[i].aktiv = schott.offen and not bunker.regie is RunRegie
	var an := offen and bereit()
	for l in _bereit:
		l.emission_energy_multiplier = 2.5 if an else 0.1


func _hebel_pruefen(sp: Spieler) -> String:
	if not schott.offen or bunker.regie is RunRegie:
		return "-"
	if schott.not_zu:
		return "Notschott ist unten"
	if _uhr < _hebel_ab:
		return tr("Notschott lädt (%d s)") % ceili(_hebel_ab - _uhr)
	if _belegt(sp):
		return "Durchgang belegt"
	return ""


## Steht jemand im Türrahmen (Spieler oder Zombie)? Dann fährt die Platte nicht herunter.
func _belegt(_wer: Spieler = null) -> bool:
	var orte: Array[Vector3] = []
	for sp in Wetterlampe.spieler_von(bunker):
		orte.append(sp.global_position)
	for z: Zombie in bunker.regie.lebend:
		if is_instance_valid(z) and not z.ist_tot():
			orte.append(z.global_position)
	for o in orte:
		var p := to_local(o)
		if absf(p.x) < schott.breite / 2.0 + 0.1 and absf(p.z) < 0.75 and absf(p.y) < 2.5:
			return true
	return false


func notschliessen(_sp: Spieler = null) -> void:
	_hebel_ab = _uhr + notschott_dauer + Schleusen.NOTSCHOTT_PAUSE
	schott.notschliessen(notschott_dauer)
	Effekte.klang_bei(bunker, Kleinklang.knack(), hebel[0].global_position, -6.0)
