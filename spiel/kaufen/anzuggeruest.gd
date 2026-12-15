class_name Anzuggeruest
extends Node3D
## Anzuggerüst vor der Anzugstation: Man stellt sich auf die Plattform unter den Ring, vier Werkzeugarme (Schweißer,
## Greifer, Taster, Schrauber) fahren von oben herab und arbeiten am eigenen Anzug. Hier lädt man den Prallschild; die
## Stufen Mark II bis V (Paket „Anzug Mark II–V“) setzen hier auf:
##   aufruesten(spieler, art)  startet die Show (DAUER Sekunden), danach kommt show_fertig(art)
##   mark_setzen(stufe)        Mark-Leiter an der rechten Säule (und, über die Anzugstation, die Röhren an der Wand)
##   markkauf                  Kaufpunkt an der Mark-Leiter (Markkauf): die nächste Stufe, schaltet die Anzugstation scharf
##   im_geruest(spieler)       steht er auf der Plattform?
## Modell: blender/bunker/anzugraum.py (anzug_geruest, anzug_arm_*, anzug_werkzeug_*, anzug_marklampe), Klänge:
## Anzugklang. Die Arme sind zwei Glieder mit Drehkopf, gestellt über die Winkel aus _greifen (kein Skelett).
## Ohne zusätzliche Schattenlampe: Der Schweißblitz ist eine Lampe ohne Schatten, Funken sind Partikel.
## Lokales +z zeigt zum Eingang (wie bei der Anzugstation in den Raum).

signal show_fertig(art: String)
signal mark_gesetzt(stufe: int)

const ARM_OBER := 1.15                     ## wie in blender/bunker/anzugraum.py
const ARM_UNTER := 1.0
const RING_RADIUS := 1.45
const RING_HOEHE := 3.0
const SCHULTER := 0.24                     ## das Gelenk liegt so weit unter dem Ansatz am Ring
const WINKEL := [45.0, 135.0, 225.0, 315.0]
const WERKZEUGE := ["schweisser", "greifer", "taster", "schrauber"]
const HOEHEN := [1.42, 1.12, 1.62, 1.02]   ## dort setzt jedes Werkzeug am Körper an
const RADIUS := 1.25                       ## wer so nah an der Mitte steht, steht im Gerüst
const ABSTAND := 0.55                      ## so weit vom Körper bleiben die Werkzeuge
const SAEULE := 1.78
const MARK_MAX := 5
const DAUER := 2.8
const AUSFAHREN := 0.55
const EINFAHREN := 0.6
const RUHE := Vector2(0.04, 2.92)          ## Winkel von Oberarm und Ellbogen, wenn der Arm gefaltet unter dem Ring hängt
const GRUSS := 0.14                        ## so weit senken sich die Arme, wenn jemand ins Gerüst tritt
const LEITER := Vector3(1.78, 1.13, 0.262) ## unterstes Feld der Mark-Leiter
const LEITER_SCHRITT := 0.26
const ZIFFERN := ["I", "II", "III", "IV", "V"]
const LICHT_RUHE := Color(1.0, 0.62, 0.22)
const LICHT_ARBEIT := Color(0.8, 0.92, 1.0)
const LICHT_FERTIG := Color(0.3, 1.0, 0.45)
## Wann in der Show welcher Klang kommt (Sekunden, Art, Arm)
const TAKTE := [[0.0, "servo", 0], [0.1, "servo", 2], [0.5, "riegel", 1], [0.7, "schweissen", 0], [1.0, "schrauber", 3],
	[1.3, "schweissen", 0], [1.6, "schrauber", 3], [1.9, "schweissen", 0], [2.2, "servo", 1]]
## In diesen Fenstern brennt der Lichtbogen
const BOGEN := [Vector2(0.7, 1.15), Vector2(1.3, 1.75), Vector2(1.9, 2.2)]

var mark := 1
var laeuft := false
var markkauf: Markkauf
var _ebene := 1
var _welt: Node
var _arme: Array[Dictionary] = []
var _leiste: StandardMaterial3D
var _spitze: StandardMaterial3D
var _lampen: Array[StandardMaterial3D] = []
var _blitz: OmniLight3D
var _zeit := 0.0
var _art := ""
var _kunde := Vector3.ZERO                 ## wo der steht, an dem gearbeitet wird (lokal, am Boden)
var _auszug := 0.0                         ## 0 = gefaltet, 1 = am Anzug
var _gestellt := -1.0
var _takt := 0
var _funke := 0.0
var _nah := false
var _nachglimmen := 0.0


## Baut das Gerüst an seinem Ort auf (der Knoten hängt schon im Baum). spule = Leuchtstoff des Rings im Boden; die
## Anzugstation lässt ihn mit dem Prallschild glühen.
func bauen(bau: Bau, welt: Node, ebene: int, maske: int, spule: StandardMaterial3D) -> void:
	_ebene = ebene
	_welt = welt
	_leiste = Stoffe.leucht(LICHT_RUHE, 1.3)
	_spitze = Stoffe.leucht(LICHT_ARBEIT, 0.4)
	var m := Requisit.teil("anzug_geruest", {"leucht-geruest": _leiste, "leucht-spule": spule}, ebene)
	if m:
		add_child(m)
	for s in [-1.0, 1.0]:
		bau.kollision(Transform3D(global_basis, to_global(Vector3(s * SAEULE, 1.6, 0))), Vector3(0.5, 3.2, 0.62))
	for i in WINKEL.size():
		_arm_bauen(i)
	for i in MARK_MAX:
		var stoff := Stoffe.leucht(LICHT_RUHE, 0.0)
		var lampe := Requisit.teil("anzug_marklampe", {"leucht-mark": stoff}, ebene)
		if lampe:
			lampe.position = LEITER + Vector3(0, i * LEITER_SCHRITT, 0)
			lampe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(lampe)
		_lampen.append(stoff)
		var z := Label3D.new()
		z.font = Schilder.schrift("druck")
		z.text = ZIFFERN[i]
		z.font_size = 64
		z.pixel_size = 0.0019
		z.modulate = Color(0.05, 0.05, 0.05)
		z.outline_size = 0
		z.shaded = false
		z.double_sided = false
		z.layers = ebene
		z.position = LEITER + Vector3(0, i * LEITER_SCHRITT, 0.024)
		add_child(z)
	_blitz = OmniLight3D.new()
	_blitz.position = Vector3(0, 1.5, 0.4)
	_blitz.light_color = Color(0.7, 0.85, 1.0)
	_blitz.light_energy = 0.0
	_blitz.omni_range = 7.0
	_blitz.light_cull_mask = maske
	_blitz.shadow_enabled = false
	_blitz.visible = false
	add_child(_blitz)
	markkauf = Markkauf.new().fuer(self, null)
	markkauf.position = LEITER + Vector3(-0.25, 0.5, 0.15)   # an der Mark-Leiter der rechten Säule
	markkauf.aktiv = false
	add_child(markkauf)
	mark_setzen(mark)
	_arme_stellen()


## Steht der Spieler auf der Plattform?
func im_geruest(sp: Node3D) -> bool:
	if sp == null:
		return false
	var p := to_local(sp.global_position)
	return Vector2(p.x, p.z).length() < RADIUS and absf(p.y) < 1.0


## Startet die Show: Die Arme fahren aus und arbeiten am Anzug dessen, der im Gerüst steht (sonst in der Mitte).
## false, solange noch eine läuft.
func aufruesten(sp: Node3D, art := "mark") -> bool:
	if laeuft:
		return false
	laeuft = true
	_art = art
	_zeit = 0.0
	_takt = 0
	_funke = 0.0
	_kunde = Vector3.ZERO
	if im_geruest(sp):
		var p := to_local(sp.global_position)
		_kunde = Vector3(p.x, 0, p.z).limit_length(0.4)
	return true


## Mark-Leiter: Felder bis zur Stufe leuchten grün, das nächste glimmt, der Rest ist dunkel.
func mark_setzen(stufe: int) -> void:
	mark = clampi(stufe, 1, MARK_MAX)
	for i in _lampen.size():
		var m := _lampen[i]
		var f := LICHT_FERTIG if i < mark else (LICHT_RUHE if i == mark else Color(0.1, 0.1, 0.1))
		m.albedo_color = f
		m.emission = f
		m.emission_energy_multiplier = 2.4 if i < mark else (0.7 if i == mark else 0.0)
	mark_gesetzt.emit(mark)


func _process(delta: float) -> void:
	var kamera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var nah := false
	if kamera:
		var k := to_local(kamera.global_position)
		nah = Vector2(k.x, k.z).length() < RADIUS and k.y > 0.0 and k.y < 2.6
	if nah and not _nah and not laeuft:
		Effekte.klang_bei(_welt, Anzugklang.klang("erkannt"), global_position + Vector3(0, 2.6, 0), -12.0)
	_nah = nah
	if laeuft:
		_zeit += delta
		_show(delta)
	else:
		_auszug = move_toward(_auszug, GRUSS if nah else 0.0, delta * 0.5)
		_nachglimmen = maxf(_nachglimmen - delta, 0.0)
		var f := LICHT_RUHE.lerp(LICHT_FERTIG, minf(_nachglimmen, 1.0))
		_leiste.albedo_color = f
		_leiste.emission = f
		_leiste.emission_energy_multiplier = (2.2 if nah else 1.3) + _nachglimmen
	if laeuft or not is_equal_approx(_auszug, _gestellt):
		_arme_stellen()


func _show(delta: float) -> void:
	if _zeit < DAUER - EINFAHREN:
		_auszug = minf(_auszug + delta / AUSFAHREN, 1.0)
	else:
		_auszug = maxf(_auszug - delta / EINFAHREN, 0.0)
	while _takt < TAKTE.size() and _zeit >= float(TAKTE[_takt][0]):
		var t: Array = TAKTE[_takt]
		Effekte.klang_bei(_welt, Anzugklang.klang(t[1]), _werkzeug_ort(int(t[2])), -5.0, randf_range(0.94, 1.06))
		_takt += 1
	var bogen := false
	for b: Vector2 in BOGEN:
		bogen = bogen or (_zeit >= b.x and _zeit < b.y)
	_spitze.emission_energy_multiplier = randf_range(4.0, 9.0) if bogen else 0.4
	_blitz.visible = bogen
	_blitz.light_energy = randf_range(1.2, 3.6) if bogen else 0.0
	if bogen:
		_blitz.position = to_local(_werkzeug_ort(0))
		_funke -= delta
		if _funke <= 0.0:
			_funke = 0.08
			var ort := _werkzeug_ort(0)
			Effekte.funken(_welt, ort, (ort - to_global(_kunde + Vector3(0, HOEHEN[0], 0))).normalized(), 5)
	# Der Schrauber dreht, solange er ansteht
	var schrauber: Node3D = _arme[3].kopf
	if _auszug > 0.9:
		schrauber.rotation.z += delta * 26.0
	var arbeit := smoothstep(0.0, 0.3, _zeit) * (1.0 - smoothstep(DAUER - 0.4, DAUER, _zeit))
	var f := LICHT_RUHE.lerp(LICHT_ARBEIT, arbeit)
	_leiste.albedo_color = f
	_leiste.emission = f
	_leiste.emission_energy_multiplier = 1.3 + 2.2 * arbeit
	if _zeit >= DAUER:
		laeuft = false
		_auszug = 0.0
		_blitz.visible = false
		_spitze.emission_energy_multiplier = 0.4
		_nachglimmen = 1.6
		Effekte.klang_bei(_welt, Anzugklang.klang("fertig"), global_position + Vector3(0, 2.0, 0), -3.0)
		show_fertig.emit(_art)


## Hält die laufende Show an der Stelle zeit an (Sichtkontrolle mit foto.gd): Arme, Licht und Lichtbogen stehen so.
func vorspulen(zeit: float) -> void:
	_zeit = clampf(zeit, 0.0, DAUER - 0.01)
	_takt = TAKTE.size()
	_auszug = clampf(minf(_zeit / AUSFAHREN, (DAUER - _zeit) / EINFAHREN), 0.0, 1.0)
	_arme_stellen()
	_show(0.0)
	_arme_stellen()
	set_process(false)


func _arm_bauen(i: int) -> void:
	var w := deg_to_rad(float(WINKEL[i]))
	var gier := Node3D.new()
	gier.position = Vector3(RING_RADIUS * cos(w), RING_HOEHE, RING_RADIUS * sin(w))
	add_child(gier)
	_teil(gier, "anzug_arm_schulter")
	var ober := Node3D.new()
	ober.position = Vector3(0, -SCHULTER, 0)
	gier.add_child(ober)
	_teil(ober, "anzug_arm_ober")
	var unter := Node3D.new()
	unter.position = Vector3(0, 0, ARM_OBER)
	ober.add_child(unter)
	_teil(unter, "anzug_arm_unter")
	var kopf := Node3D.new()
	kopf.position = Vector3(0, 0, ARM_UNTER)
	unter.add_child(kopf)
	_teil(kopf, "anzug_werkzeug_" + String(WERKZEUGE[i]), {"leucht-werkzeug": _spitze})
	_arme.append({"gier": gier, "ober": ober, "unter": unter, "kopf": kopf, "richtung": Vector3(cos(w), 0, sin(w))})


func _teil(eltern: Node3D, name: String, farben := {}) -> void:
	var m := Requisit.teil(name, farben, _ebene)
	if m:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eltern.add_child(m)


## Ort der Werkzeugspitze von Arm i in der Welt.
func _werkzeug_ort(i: int) -> Vector3:
	return (_arme[i].kopf as Node3D).to_global(Vector3(0, 0, 0.25))


## Stellt alle Arme: gefaltet (Auszug 0) bis am Anzug (1), dazwischen über die Gelenkwinkel geblendet.
func _arme_stellen() -> void:
	_gestellt = _auszug
	var k := smoothstep(0.0, 1.0, _auszug)
	for i in _arme.size():
		var arm := _arme[i]
		var gier: Node3D = arm.gier
		var richtung: Vector3 = arm.richtung
		# die Werkzeuge kommen schräg von vorn und hinten (wer nach vorn oder hinten schaut, sieht zwei vor sich)
		var ziel := _kunde + Vector3(richtung.x * 0.5, 0, richtung.z).normalized() * ABSTAND + Vector3(0, HOEHEN[i], 0)
		if laeuft:
			ziel += Vector3(sin(_zeit * 6.1 + i * 2.0) * 0.04, sin(_zeit * 4.3 + i * 1.3) * 0.09, cos(_zeit * 5.2 + i) * 0.04)
		var winkel := greifen(gier.position + Vector3(0, -SCHULTER, 0), ziel)
		# gefaltet liegt der Oberarm unter dem Ring auf der Sehne zum nächsten Ansatz (ein Viereck über dem Kopf)
		var sehne := Vector3(-richtung.z, 0, richtung.x) - richtung
		var ruhe_gier := atan2(sehne.x, sehne.z)
		gier.rotation.y = lerp_angle(ruhe_gier, winkel.x, k)
		(arm.ober as Node3D).rotation.x = lerpf(RUHE.x, winkel.y, k)
		(arm.unter as Node3D).rotation.x = lerpf(RUHE.y, winkel.z, k)


## Gelenkwinkel, mit denen ein Arm von schulter aus ziel erreicht: (Gier, Neigung des Oberarms, Beugung des Ellbogens),
## der Ellbogen bleibt oben. Zu ferne Ziele erreicht der gestreckte Arm so weit wie möglich.
static func greifen(schulter: Vector3, ziel: Vector3) -> Vector3:
	var d := ziel - schulter
	var flach := Vector2(d.x, d.z).length()
	var weite := clampf(Vector2(flach, d.y).length(), absf(ARM_OBER - ARM_UNTER) + 0.05, ARM_OBER + ARM_UNTER - 0.01)
	var hinab := atan2(-d.y, flach)
	var an_schulter := acos(clampf((ARM_OBER * ARM_OBER + weite * weite - ARM_UNTER * ARM_UNTER) / (2.0 * ARM_OBER * weite), -1.0, 1.0))
	var am_ellbogen := acos(clampf((ARM_OBER * ARM_OBER + ARM_UNTER * ARM_UNTER - weite * weite) / (2.0 * ARM_OBER * ARM_UNTER), -1.0, 1.0))
	return Vector3(atan2(d.x, d.z), hinab - an_schulter, PI - am_ellbogen)


## Wo die Spitze eines Arms mit diesen Winkeln landet (für Tests): Gegenstück zu greifen, ohne das Werkzeug.
static func spitze(schulter: Vector3, winkel: Vector3) -> Vector3:
	var vor := Vector3(sin(winkel.x), 0, cos(winkel.x))
	var a := winkel.y
	var b := winkel.y + winkel.z
	return schulter + (vor * cos(a) + Vector3.DOWN * sin(a)) * ARM_OBER + (vor * cos(b) + Vector3.DOWN * sin(b)) * ARM_UNTER
