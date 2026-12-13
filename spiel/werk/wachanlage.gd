class_name Wachanlage
extends Node
## Die Wachanlage des Werkschutzes (Werk): In der Wache hängt der Alarmkasten. Wer ihn drückt, lässt die Sirene heulen
## und schaltet zwei Selbstschussanlagen unter der Decke scharf. Sie klappen herunter, suchen sich den nächsten Zombie im
## Werkschutz, den sie frei sehen, und schießen Werk.ALARM_DAUER Sekunden lang. Einmal je Welle, braucht Strom.
## So wird der Werkschutz zur Festung vor der Waffenkammer. Ihre Treffer bringen keine Punkte (Konto.ohne_punkte).
## Ein Node ohne Ort: Die Anlage schießt auch, wenn der Werkschutz schläft (Raumschlaf); ihre Köpfe schlafen mit.

signal ausgeloest
signal schuss(kopf: int, ziel: Zombie)

const KLAPPE := -1.35          ## eingeklappt: Läufe zeigen fast senkrecht nach unten (Bogenmaß um x)
const MUENDUNG := Vector3(0, -0.14, -0.76)   ## Mündung im Raum des Kopfs (zwischen beiden Läufen)
const GROESSE := 1.5           ## Maßstab der Modelle (Aufhängung und Kopf)

var bunker: Bunker
var alarm: Kaufpunkt
var scharf := false
var letzte_welle := -1
var bereich := BunkerPlan.WERKSCHUTZ
var koepfe: Array[Node3D] = []
var _bis := 0.0
var _ziele: Array[int] = []          ## Instanz-Id des Ziels je Kopf (0 = keins)
var _takt: Array[float] = []
var _blitze: Array[MeshInstance3D] = []
var _klaenge: Array[AudioStreamPlayer3D] = []
var _suche := 0.0
var _laerm := 0.0
var _sirene := 0.0
var _kasten := Vector3.ZERO
var eigen := false                     ## Geschichte „Der Chor“ (Kapitel 2): die Anlage gehört den Spielern, umsonst, ohne Sperre je Welle


## alarm_ort = Mitte des Alarmkastens an der Wand, normale = Blick von der Wand in den Raum, decke = Orte der Aufhängungen
## (Deckenunterseite), ebene = Render-Ebene des Werkschutzes.
func aufbauen(b: Bunker, wurzel: Node3D, alarm_ort: Vector3, normale: Vector3, decke: Array[Vector3], ebene: int) -> Wachanlage:
	bunker = b
	name = "Wachanlage"
	b.add_child(self)
	b.anker["wachanlage"] = self
	_kasten = alarm_ort
	alarm = Kaufpunkt.new()
	alarm.einrichten("Alarm auslösen: Selbstschussanlagen", Werk.ALARM_PREIS, b.konto, 2.0)
	alarm.position = alarm_ort + normale * 0.2
	alarm.pruefung = func(_sp: Spieler) -> String: return hindernis()
	alarm.benutzt.connect(func(_sp: Spieler) -> void: ausloesen())
	wurzel.add_child(alarm)
	for ort in decke:
		var kopf := Node3D.new()
		kopf.name = "Selbstschuss"
		kopf.position = ort + Vector3(0, -0.72 * GROESSE, 0)
		kopf.rotation.x = KLAPPE
		kopf.scale = Vector3.ONE * GROESSE
		var netz := Requisit.teil("selbstschuss_kopf", {}, ebene)
		if netz:
			kopf.add_child(netz)
		wurzel.add_child(kopf)
		koepfe.append(kopf)
		_ziele.append(0)
		_takt.append(0.0)
		var blitz := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.4, 0.4)
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		fm.albedo_color = Color(1.0, 0.8, 0.45, 0.9)
		fm.albedo_texture = Bordgeschuetz._stern()
		quad.material = fm
		blitz.mesh = quad
		blitz.position = MUENDUNG
		blitz.visible = false
		blitz.layers = ebene
		blitz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kopf.add_child(blitz)
		_blitze.append(blitz)
		var klang := AudioStreamPlayer3D.new()
		klang.stream = Klang.schuss("gewehr")
		klang.max_polyphony = 4
		klang.volume_db = -4.0
		klang.max_distance = 45.0
		if AudioServer.get_bus_index(&"Raum") >= 0:
			klang.bus = &"Raum"
		klang.position = MUENDUNG
		kopf.add_child(klang)
		_klaenge.append(klang)
	return self


func _strom() -> bool:
	return bunker.licht == null or bunker.licht.strom


func _welle() -> int:
	return bunker.regie.welle if bunker.regie else 0


func _uhr() -> float:
	var sp := bunker.spieler
	return sp.tarnung.uhr if is_instance_valid(sp) else Time.get_ticks_msec() / 1000.0


func hindernis() -> String:
	return Werk.hindernis_alarm(_strom(), scharf, _welle(), -1 if eigen else letzte_welle)


## Die Anlage gehört ab jetzt den Spielern: Alarm umsonst und so oft man will (quest/chorwerk.gd).
func uebergeben() -> void:
	eigen = true
	if alarm != null:
		alarm.kosten = 0


## Alarm: Sirene, Durchsage, die Köpfe klappen herunter, die Anlage ist scharf (bezahlt ist schon).
func ausloesen() -> void:
	scharf = true
	letzte_welle = _welle()
	_bis = _uhr() + Werk.ALARM_DAUER
	_sirene = 0.0
	for i in koepfe.size():
		var t := koepfe[i].create_tween()
		t.tween_interval(0.4 + i * 0.25)
		t.tween_property(koepfe[i], "rotation:x", 0.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Effekte.klang_bei(bunker, Klang.maschine("stellmotor"), koepfe[i].global_position, -4.0, 0.95 + i * 0.1)
	if bunker.hud:
		bunker.hud.ansage(tr("Alarm im Werkschutz · Selbstschussanlagen scharf"), Color(1.0, 0.45, 0.3))
	Tarnung.locken(get_tree(), _kasten, 40.0)
	ausgeloest.emit()


func _ende() -> void:
	scharf = false
	for i in koepfe.size():
		_ziele[i] = 0
		_blitze[i].visible = false
		var t := koepfe[i].create_tween()
		t.tween_property(koepfe[i], "rotation:x", KLAPPE, 1.0).set_trans(Tween.TRANS_SINE)
		Effekte.klang_bei(bunker, Klang.maschine("stellmotor"), koepfe[i].global_position, -6.0, 0.85)


## Lebende Zombies im Werkschutz (Etage 1).
func zombies() -> Array[Zombie]:
	var liste: Array[Zombie] = []
	if bunker.regie == null:
		return liste
	for z: Zombie in bunker.regie.lebend:
		if is_instance_valid(z) and not z.ist_tot() and BunkerPlan.etage_von(z.global_position.y) == 1 \
				and BunkerPlan.bereich_nahe(z.global_position) == bereich:
			liste.append(z)
	return liste


## Freie Sicht vom Kopf zur Brust des Zombies (Wände und Brustwehren decken).
func sieht(kopf: Node3D, z: Zombie) -> bool:
	if not kopf.is_inside_tree():
		return false
	var von := kopf.global_position
	var nach := z.global_position + Vector3(0, 1.2, 0)
	if von.distance_to(nach) > Werk.SELBSTSCHUSS_WEITE:
		return false
	var abfrage := PhysicsRayQueryParameters3D.create(von, nach, 1)
	var treffer := kopf.get_world_3d().direct_space_state.intersect_ray(abfrage)
	return treffer.is_empty() or treffer.collider == z


func _physics_process(delta: float) -> void:
	if not scharf:
		return
	if _uhr() >= _bis or not _strom():
		_ende()
		return
	_sirene -= delta
	if _sirene <= 0.0:
		_sirene = Maschinenklang.ARTEN["sirene"] - 0.2
		Effekte.klang_bei(bunker, Klang.maschine("sirene"), _kasten + Vector3(0, 0.6, 0), -2.0)
	# Ziele zweimal je Sekunde neu wählen: jeder Kopf den nächsten, den er sieht
	_suche -= delta
	if _suche <= 0.0:
		_suche = 0.5
		var alle := zombies()
		for i in koepfe.size():
			var bester := 0
			var weite := INF
			for z in alle:
				var d := koepfe[i].global_position.distance_to(z.global_position)
				if d < weite and sieht(koepfe[i], z):
					weite = d
					bester = z.get_instance_id()
			_ziele[i] = bester
	_laerm -= delta
	for i in koepfe.size():
		_takt[i] -= delta
		_blitze[i].visible = _takt[i] > Werk.SELBSTSCHUSS_TAKT - 0.04
		var z := instance_from_id(_ziele[i]) as Zombie if _ziele[i] != 0 else null
		if z == null or not is_instance_valid(z) or z.ist_tot():
			_ziele[i] = 0
			continue
		var kopf := koepfe[i]
		var richtung := z.global_position + Vector3(0, 1.1, 0) - kopf.global_position
		var gier := atan2(-richtung.x, -richtung.z)
		var nick := atan2(richtung.y, Vector2(richtung.x, richtung.z).length())
		var schritt := Werk.SELBSTSCHUSS_DREHEN * delta
		kopf.rotation.y = kopf.rotation.y + clampf(wrapf(gier - kopf.rotation.y, -PI, PI), -schritt, schritt)
		kopf.rotation.x = move_toward(kopf.rotation.x, nick, schritt)
		var fehler := absf(wrapf(gier - kopf.rotation.y, -PI, PI)) + absf(nick - kopf.rotation.x)
		if fehler < 0.12 and _takt[i] <= 0.0:
			_takt[i] = Werk.SELBSTSCHUSS_TAKT
			_feuern(i, z)
	if _laerm <= 0.0:
		_laerm = 0.6
		Tarnung.laerm(get_tree(), koepfe[0].global_position, 26.0)


## Ein Feuerstoß auf den Zombie: Schaden nach dem Leben eines normalen Zombies dieser Welle, Leuchtspur, Blut.
func _feuern(i: int, z: Zombie) -> void:
	var kopf := koepfe[i]
	var muendung := kopf.global_transform * MUENDUNG
	var kopfschuss := randf() < 0.15
	var punkt := z.global_position + Vector3(randf_range(-0.15, 0.15), 1.6 if kopfschuss else randf_range(0.8, 1.3), 0.0)
	var richtung := (punkt - muendung).normalized()
	var normal := Wellen.leben(maxi(_welle(), 1), bunker.regie.stufe) if bunker.regie else 100.0
	var menge := normal * Werk.SELBSTSCHUSS_SCHADEN * (1.6 if kopfschuss else 1.0)
	bunker.konto.ohne_punkte = true
	z.treffer(menge, &"kopf" if kopfschuss else &"koerper", punkt, richtung)
	bunker.konto.ohne_punkte = false
	Effekte.blut(bunker, punkt, richtung, kopfschuss)
	_klaenge[i].pitch_scale = randf_range(0.95, 1.08)
	_klaenge[i].play()
	_blitze[i].rotation.z = randf() * TAU
	_spur(muendung, punkt)
	schuss.emit(i, z)


func _spur(von: Vector3, nach: Vector3) -> void:
	var lang := von.distance_to(nach)
	if lang < 1.0:
		return
	var mi := MeshInstance3D.new()
	var kasten := BoxMesh.new()
	kasten.size = Vector3(0.02, minf(lang, 10.0), 0.02)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.75, 0.4, 0.8)
	kasten.material = m
	mi.mesh = kasten
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = Zombie.EBENE_ZOMBIE
	bunker.add_child(mi)
	var r := (nach - von) / lang
	mi.global_transform = Transform3D(Schussspur.basis_zu(r), von + r * (lang * randf_range(0.35, 0.65)))
	var t := mi.create_tween()
	t.tween_property(m, "albedo_color:a", 0.0, 0.08)
	t.tween_callback(mi.queue_free)
