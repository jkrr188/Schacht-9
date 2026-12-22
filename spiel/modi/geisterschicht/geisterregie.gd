class_name Geisterregie
extends Regie
## Regie der Geisterschicht, des Gruselmodus aus dem Hauptmenü: Wellen wie im Bunker, aber das Licht ist tot.
## Grundlicht und Notlicht sind heruntergedreht, die Akku-Scheinwerfer leer, im Schacht glimmt nur noch das Arbeitslicht.
## Man trägt eine Kopflampe (kopflampe.gd), deren Licht die Zombies sehen. Der Generator gibt nur noch wenig Spannung,
## und ist der Strom einmal an, fällt er immer wieder aus: Die Lampen gehen von den fernsten her aus, bis die Dunkelheit
## beim Spieler ist; mittendrin zuckt das Netz einmal auf und zeigt, wer schon im Raum steht; dann kommt das Licht vom
## Generator aus zurück. In ruhigen Momenten spukt es (Schritte hinter einem, Klopfen in der Wand, Flüstern, ein fernes
## Heulen, ein Radio springt an, die Lampe setzt aus) und weit vorn im Dunkeln steht manchmal der Schemen (schemen.gd).
## Zombies schlagen härter zu, sind etwas schneller und rufen kaum (Geisterschicht.zombie_werte); tote lassen
## manchmal einen Ersatzakku fallen. Die Tonspur liest grusel und ausfall (Musik.lage_von).

var grusel := true              ## für die Tonspur: unheimlich statt laut
var ausfall := false            ## gerade ist der Strom weg
var ausfaelle := 0
var lampe: Kopflampe
var anzeige: Akkuanzeige
var schemen: Schemen
var spuk_zuletzt := ""
var _ausfall_in := INF
var _ausfall_rest := 0.0
var _blitz_bei := -1.0
var _spuk_in := 0.0
var _schemen_in := 0.0
var _laut: AudioStreamPlayer


func _init(b: Bunker) -> void:
	super(b)
	statistik["geister"] = true


func _ready() -> void:
	super._ready()
	_laut = AudioStreamPlayer.new()
	_laut.volume_db = -3.0
	add_child(_laut)
	verdunkeln()
	# Wer die Kopflampe schon als Anzugmodul trägt, behält sie (aufgerüstet), nur hat sie jetzt einen Akku
	var sp := bunker.spieler
	lampe = sp.kopflampe if sp.kopflampe and is_instance_valid(sp.kopflampe) else Kopflampe.new().einrichten(sp)
	lampe.mit_akku = true
	if not lampe.is_inside_tree():
		sp.add_child(lampe)
	sp.kopflampe = lampe
	var dunst := sp.get_node_or_null("Bodennebel") as Bodennebel
	if dunst:
		dunst.staerke = 1.6
	for s in get_tree().get_nodes_in_group(Spuk.GRUPPE):
		(s as Spuk).pausen = Geisterschicht.SPUK_PAUSEN
	bunker.licht.strom_ist_an.connect(_strom_da)
	kill.connect(_akku_fallen)
	_spuk_in = _zufall.randf_range(Geisterschicht.SPUK_ABSTAND.x, Geisterschicht.SPUK_ABSTAND.y)
	_schemen_in = Geisterschicht.SCHEMEN_ERSTER + _zufall.randf_range(0.0, 20.0)
	_hud_verbinden.call_deferred()


## Licht aus dem Bunker nehmen: wenig Grundlicht, mehr Staub in der Luft, schwaches Netz, Notlicht gedämpft und
## flackernd, Scheinwerfer leer, im Schacht nur noch ein glimmendes Arbeitslicht.
func verdunkeln() -> void:
	var u := bunker.umgebung
	if u:
		u.set_meta("grundlicht", Geisterschicht.GRUNDLICHT)   # gilt auch nach F2 (Grafik.anwenden)
		u.ambient_light_energy *= Geisterschicht.GRUNDLICHT
		u.ambient_light_color = Color(0.24, 0.3, 0.44)
		u.background_color = Color(0.004, 0.005, 0.007)
		u.volumetric_fog_density = Geisterschicht.NEBEL
		u.volumetric_fog_albedo = Color(0.6, 0.65, 0.72)
		u.glow_intensity = 0.85
	var licht := bunker.licht
	licht.spannung(Geisterschicht.SPANNUNG)
	licht.notlicht_setzen(Geisterschicht.NOTLICHT, 3)
	licht.akku_setzen(0.0, "scheinwerfer")
	licht.akku_setzen(0.3, "schacht", true)


func _hud_verbinden() -> void:
	var hud := bunker.hud
	if hud == null or not is_instance_valid(hud):
		return
	anzeige = Akkuanzeige.new()
	anzeige.verbinden(lampe)
	hud.add_child(anzeige)
	hud.ansage(tr("Schacht 9 · Geisterschicht"), Color(0.72, 0.84, 1.0))
	Steuerung.melden(Steuerung.tasten_einsetzen(tr("{lampe}: Kopflampe · {lampe} halten: kurbeln")))


func zombie_werte(werte: Dictionary) -> Dictionary:
	return Geisterschicht.zombie_werte(werte)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if vorbei:
		return
	_strom_tick(delta)
	_spuk_tick(delta)


# --- Strom -------------------------------------------------------------------------------------

func _strom_da() -> void:
	if _ausfall_in == INF:
		_ausfall_in = _zufall.randf_range(Geisterschicht.AUSFALL_ERSTER.x, Geisterschicht.AUSFALL_ERSTER.y)


func _strom_tick(delta: float) -> void:
	if not bunker.licht.strom:
		return
	if ausfall:
		_ausfall_rest -= delta
		if _blitz_bei >= 0.0 and _ausfall_rest <= _blitz_bei:
			_blitz_bei = -1.0
			_blitz()
		if _ausfall_rest <= 0.0:
			strom_zurueck()
		return
	_ausfall_in -= delta
	if _ausfall_in <= 0.0:
		stromausfall()


## Das Netz bricht zusammen: Die Lampen gehen von den fernsten her aus, die Dunkelheit kommt auf den Spieler zu.
func stromausfall() -> void:
	if ausfall or not bunker.licht.strom:
		return
	ausfall = true
	ausfaelle += 1
	var dauer := _zufall.randf_range(Geisterschicht.AUSFALL_DAUER.x, Geisterschicht.AUSFALL_DAUER.y)
	var weg := bunker.licht.spannung(0.0, bunker.spieler.global_position, true)
	_ausfall_rest = dauer + weg
	_blitz_bei = dauer * (1.0 - Geisterschicht.BLITZ)
	_spielen(Kleinklang.abschalten(), -2.0)


## Mitten im Ausfall zuckt das Netz einmal hell auf: Für einen Wimpernschlag sieht man, wer schon da ist.
func _blitz() -> void:
	bunker.licht.spannung(1.3)
	_spielen(Klang.strom(), -10.0, 1.6)
	var t := create_tween()
	t.tween_interval(0.14)
	t.tween_callback(bunker.licht.spannung.bind(0.0))


## Der Generator fängt sich: Das Licht kommt vom Generatorraum aus zurück, mit dem schwachen Netz.
func strom_zurueck() -> void:
	if not ausfall:
		return
	ausfall = false
	_blitz_bei = -1.0
	bunker.licht.spannung(Geisterschicht.SPANNUNG, bunker.licht.generator)
	Effekte.klang_bei(bunker, Klang.strom(), bunker.licht.generator, -4.0)
	_ausfall_in = _zufall.randf_range(Geisterschicht.AUSFALL_ABSTAND.x, Geisterschicht.AUSFALL_ABSTAND.y)


# --- Spuk --------------------------------------------------------------------------------------

func _spuk_tick(delta: float) -> void:
	_spuk_in -= delta
	_schemen_in -= delta
	if _spuk_in <= 0.0:
		if ruhig():
			spuken(Geisterschicht.SPUK_ARTEN[_zufall.randi() % Geisterschicht.SPUK_ARTEN.size()])
			_spuk_in = _zufall.randf_range(Geisterschicht.SPUK_ABSTAND.x, Geisterschicht.SPUK_ABSTAND.y)
		else:
			_spuk_in = 4.0
	if _schemen_in <= 0.0:
		if ruhig() and not is_instance_valid(schemen):
			schemen = Schemen.erscheinen(bunker, bunker.spieler, lampe, _zufall)
			_schemen_in = _zufall.randf_range(Geisterschicht.SCHEMEN_ABSTAND.x, Geisterschicht.SCHEMEN_ABSTAND.y) if schemen else 6.0
		else:
			_schemen_in = 5.0


## Spukt es gerade nicht zu sehr? Kein Zombie jagt den Spieler in der Nähe, und er lebt.
func ruhig() -> bool:
	var sp := bunker.spieler
	if sp == null or sp.tot:
		return false
	for z in lebend:
		if is_instance_valid(z) and z.zustand in [Zombie.Zustand.JAGEN, Zombie.Zustand.ANGRIFF] \
				and z.global_position.distance_to(sp.global_position) < 25.0:
			return false
	return true


## Ein Spukereignis um den Spieler herum (art aus Geisterschicht.SPUK_ARTEN). Nur Stimmung, außer dem Radio:
## Das lockt Zombies an.
func spuken(art: String) -> void:
	var sp := bunker.spieler
	var kopf := sp.kopf.global_position if sp.kopf else sp.global_position + Vector3(0, 1.6, 0)
	var hinten := sp.kamera.global_basis.z if sp.kamera else Vector3.BACK
	hinten.y = 0.0
	hinten = hinten.normalized() if hinten.length() > 0.1 else Vector3.BACK
	var seite := hinten.cross(Vector3.UP) * (1.0 if _zufall.randf() < 0.5 else -1.0)
	spuk_zuletzt = art
	match art:
		"schritte":
			# vier Schritte hinter einem, die näher kommen und dann aufhören
			var t := create_tween()
			for i in 4:
				var ort := sp.global_position + hinten * (3.6 - i * 0.35) + seite * 0.4
				t.tween_callback(_klang.bind(Klang.schritt(), ort, -9.0, _zufall.randf_range(0.78, 0.9)))
				t.tween_interval(_zufall.randf_range(0.42, 0.55))
		"klopfen":
			var raum := sp.get_world_3d().direct_space_state
			var treffer := raum.intersect_ray(PhysicsRayQueryParameters3D.create(kopf, kopf + seite * 7.0, 1))
			var ort: Vector3 = treffer.position if not treffer.is_empty() else kopf + seite * 5.0
			var t := create_tween()
			for i in 3:
				t.tween_callback(_klang.bind(Kleinklang.schlag(), ort, -6.0, _zufall.randf_range(0.6, 0.75)))
				t.tween_interval(_zufall.randf_range(0.35, 0.6))
		"fluestern":
			Effekte.klang_bei(bunker, Kleinklang.fluestern(), kopf + hinten * 1.2 + seite * 0.5, -7.0, _zufall.randf_range(0.8, 1.0))
		"heulen":
			var richtung := Vector3.FORWARD.rotated(Vector3.UP, _zufall.randf() * TAU)
			Effekte.klang_bei(bunker, Klang.zombie_laut("heulen"), kopf + richtung * 22.0, -2.0, _zufall.randf_range(0.6, 0.72))
		"radio":
			var radio := _radio_nahe(sp.global_position)
			if radio:
				radio.schalten()
			else:
				spuken("fluestern")
		"lampe":
			# die Lampe setzt aus; wenn sie wiederkommt, steht vielleicht etwas da
			if is_instance_valid(lampe) and lampe.an:
				lampe.stoeren(1.6)
				_spielen(Kleinklang.knack(), -10.0, 0.7)
				_schemen_in = minf(_schemen_in, 1.6)


## Ein stilles, heiles Radio in der Nähe, dessen Bereich wach ist (sonst null).
func _radio_nahe(ort: Vector3) -> Radio:
	for r: Radio in bunker.find_children("*", "Radio", true, false):
		if r.an or r.kaputt or r.global_position.distance_to(ort) > 18.0 or absf(r.global_position.y - ort.y) > 4.0:
			continue
		if bunker.raumschlaf and not bunker.raumschlaf.ist_wach(BunkerPlan.bereich_von(r.global_position)):
			continue
		return r
	return null


# --- Ersatzakkus -------------------------------------------------------------------------------

func _akku_fallen(z: Zombie, _zone: StringName) -> void:
	if is_instance_valid(z) and is_instance_valid(lampe) and _zufall.randf() < Geisterschicht.AKKU_CHANCE:
		Ersatzakku.fallen_lassen(bunker, z.global_position, lampe)


func _klang(strom: AudioStream, ort: Vector3, db: float, tonhoehe: float) -> void:
	if is_instance_valid(bunker):
		Effekte.klang_bei(bunker, strom, ort, db, tonhoehe)


func _spielen(strom: AudioStream, db: float, tonhoehe := 1.0) -> void:
	if strom == null or _laut == null:
		return
	_laut.stream = strom
	_laut.volume_db = db
	_laut.pitch_scale = tonhoehe
	_laut.play()
