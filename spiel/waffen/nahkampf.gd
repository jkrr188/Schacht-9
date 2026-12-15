class_name Nahkampf
extends Node3D
## Nahkampf auf Taste V: Die Schusswaffe geht kurz aus dem Bild, die Nahkampfwaffe holt aus und schlägt zu. Weitere V
## setzen die Schlagfolge der Waffe fort (NahkampfDaten.schwuenge, Bewegungen in Schwung), danach bleibt sie einen
## Moment in Deckung und die Schusswaffe kommt zurück. Hängt wie das Arsenal an der Kamera.
## - Treffer: ein Fächer aus Strahlen über den Bogen des Schlags (Trefferzonen und Welt), Kopf, Rumpf oder Glied je
##   nachdem, wo die Klinge zuerst sitzt; trifft kein Strahl, hilft ein schmaler Kegel nach. Klingen trennen Glieder ab
##   und köpfen, der Hammer zerlegt Tote (Zombie.schrot_nah fragt Nahkampf.schlaegt), die Keilhaue hält fest, die
##   Stimmgabel schickt eine Schallwelle. Jeder Treffer lässt den Zombie taumeln (Zombie.stossen).
## - Sturmschlag: V aus dem Sprint wirft den Spieler ein Stück nach vorn, mit mehr Schaden und Wucht.
## - Meucheln: Ein Zombie, der einen nicht bemerkt hat (sucht noch) und nicht herschaut, stirbt lautlos an einem
##   einzigen Schlag; mit einhändigen Waffen packt die linke Hand zu und die rechte sticht von oben in den Nacken.
## - Gefühl: Zischen beim Durchziehen, Hitstop und Erschütterung beim Treffer, Widerstand im Fleisch, Abprallen mit
##   Funken an der Wand, Blut bleibt an der Schneide.

signal gewechselt(kennung: String)

const ORDNER := "res://waffen/daten/nahkampf/"
## Alle Nahkampfwaffen in der Reihenfolge fürs Menü
const ALLE := ["messer", "machete", "feueraxt", "keilhaue", "vorschlaghammer", "stimmgabel"]
const START := "messer"
const SONDER := ["stimmgabel"]                                    ## nur im freien Modus wählbar, selten aus der Rohrpost
const ROHRPOST := ["machete", "feueraxt", "keilhaue", "vorschlaghammer"]
const NACHLAUF := 0.42        ## so lange bleibt die Waffe nach einem Schlag in Deckung (ein weiteres V setzt die Folge fort)
const WEGSTECKEN := 5.0       ## 1/s: so schnell verschwindet sie danach nach unten
const SENKEN := 14.0          ## 1/s: so schnell geht die Schusswaffe aus dem Bild …
const HEBEN := 5.0            ## … und kommt danach wieder hoch
const STURM_SCHUB := 6.5      ## m/s nach vorn beim Sturmschlag aus dem Sprint
const STURM_FAKTOR := 1.4     ## Schaden und Wucht des Sturmschlags
const STRAHLEN := 9           ## Strahlen je Spalte des Trefferfächers
const ZIELHILFE := 0.45       ## trifft kein Strahl: so viel weiter als die Klinge sucht der Kegel (Meter) …
const ZIELHILFE_KEGEL := 0.8  ## … in diesem Kegel (Kosinus, etwa 37°)
const VON_VORN := 0.5         ## Meucheln nur, wenn der Zombie nicht in diesem Kegel (Kosinus, ±60°) zum Spieler sieht
const BLUT := Color(0.3, 0.02, 0.02)
const SCHULTER_R := Vector3(0.24, -0.42, 0.12)   ## dorthin zeigen die Unterarme (Raum der Kamera)
const SCHULTER_L := Vector3(-0.24, -0.42, 0.12)

## Treffer werden gerade verteilt von diesem Nahkampf (wer schlägt: schlaegt.spieler), sonst null.
static var schlaegt: Nahkampf = null

var spieler: Spieler
var kamera: Camera3D
var kennung := START
var daten: NahkampfDaten
var meuchelt := false         ## der laufende Schlag ist ein Meuchelstoß
var sturm := false            ## der laufende Schlag kommt aus dem Sprint
var treffer_zahl := 0         ## getroffene Zombies seit dem Start (Tests, Statistik)
var kills := 0

var _modell: Node3D
var _halter: Node3D           ## Pose der Waffe (rechte Faust am Ursprung, Stiel nach +Y)
var _haende: Haende
var _lichter: Array[OmniLight3D] = []
var _klingen: Array[StandardMaterial3D] = []
var _klingen_farbe: Array[Color] = []
var _art := ""                ## laufender Schlag ("" = keiner)
var _t := 0.0
var _dauer := 0.5
var _start := {}
var _pose := {}
var _getroffen := false
var _gezischt := false
var _folge := 0               ## Nummer des nächsten Schlags in der Folge
var _nachlauf := 0.0
var _vorgemerkt := false
var _raus := 1.0              ## 0 = in Deckung, 1 = unten außer Sicht
var _weg := 0.0               ## 0 = Schusswaffe oben, 1 = ganz unten
var _zaeh := 0.0              ## so lange läuft der Schlag nach einem Treffer zäh weiter (Widerstand, Abprallen)
var _zaeh_tempo := 1.0
var _blut := 0.0
var _zisch: AudioStreamPlayer        ## Zischen des Schlags
var _ton: AudioStreamPlayer          ## Kill, Kopf, Gabelton


static func laden(id: String) -> NahkampfDaten:
	var pfad := ORDNER + id + ".tres"
	if not ResourceLoader.exists(pfad):
		pfad = ORDNER + START + ".tres"
	return load(pfad) as NahkampfDaten


## Was man im Menü wählen kann: im freien Modus alles, sonst ohne die Sonderstücke.
static func startwahl(frei: bool) -> Array:
	return ALLE if frei else ALLE.filter(func(id): return not id in SONDER)


## Schaden eines Schlags je Trefferzone (ohne Sturm, Skilltree und Meucheln).
static func schaden(d: NahkampfDaten, zone: StringName) -> float:
	match zone:
		&"kopf":
			return d.schaden * d.kopf_faktor
		&"glied":
			return d.schaden * d.glied_faktor
	return d.schaden


## Ein Zombie, der den Spieler noch nicht bemerkt hat (er sucht noch) und ihm nicht entgegensieht, stirbt an einem
## einzigen Schlag. Nicht das Reaktorwesen. von = Ort des Schlagenden (INF: Richtung egal).
static func kann_meucheln(gegner: Object, von := Vector3.INF) -> bool:
	if not (gegner is Zombie):
		return false
	var z := gegner as Zombie
	if z.ist_tot() or z.zustand != Zombie.Zustand.SUCHEN or z.spezial == Reaktorwesen.SORTE:
		return false
	return von == Vector3.INF or not sieht_her(z.rotation.y, z.global_position, von)


## Blickt jemand (Drehung um Y, Blick nach +Z wie die Zombies) an diesem Ort in Richtung von?
static func sieht_her(drehung: float, ort: Vector3, von: Vector3) -> bool:
	var zu := von - ort
	zu.y = 0.0
	if zu.length() < 0.01:
		return false
	return Vector3(sin(drehung), 0.0, cos(drehung)).dot(zu.normalized()) >= VON_VORN


## Wie der laufende Treffer zählt (Konto): 0 = kein Nahkampf, 1 = Nahkampf, 2 = Meucheln.
static func art_des_treffers() -> int:
	if not is_instance_valid(schlaegt):
		return 0
	return 2 if schlaegt.meuchelt else 1


func einrichten(besitzer: Spieler, cam: Camera3D, id := START) -> void:
	spieler = besitzer
	kamera = cam
	_zisch = AudioStreamPlayer.new()
	add_child(_zisch)
	_ton = AudioStreamPlayer.new()
	add_child(_ton)
	_halter = Node3D.new()
	add_child(_halter)
	_haende = Haende.new()
	_haende.anzug = spieler.anzug if spieler else null
	add_child(_haende)
	_haende.einrichten({"oben": 0.05, "unten": -0.05, "vorn": 0.1, "muendung_y": 0.0}, false, Vector3.INF, Waffe.EBENE_WAFFE)
	# eigenes Fülllicht wie an der Schusswaffe (die ist im Nahkampf unten und hat ihres aus)
	for teil: Array in [[Vector3(-0.25, 0.25, 0.1), Color(0.85, 0.9, 1.0), 1.4, 1.0], [Vector3(0.3, 0.28, -0.75), Color(1.0, 0.86, 0.7), 0.9, 1.6]]:
		var l := OmniLight3D.new()
		l.light_cull_mask = Waffe.EBENE_WAFFE
		l.position = teil[0]
		l.light_color = teil[1]
		l.light_energy = teil[2]
		l.light_specular = teil[3]
		l.omni_range = 1.6
		l.shadow_enabled = false
		add_child(l)
		_lichter.append(l)
	geben(id, false)
	_pose = _ruhe_unten()
	visible = false


## Nimmt eine andere Nahkampfwaffe in die Hand (Rohrpost, Tafel, Start). melden = kurze Meldung im HUD.
func geben(id: String, melden := true) -> void:
	kennung = id if id in ALLE else START
	daten = laden(kennung)
	if _modell:
		_halter.remove_child(_modell)
		_modell.queue_free()
	_modell = Nahkampfmodell.bauen(kennung, true)
	for netz in _modell.find_children("*", "MeshInstance3D", true, false):
		(netz as MeshInstance3D).layers = Waffe.EBENE_WAFFE
	_halter.add_child(_modell)
	_klingen.assign(_modell.get_meta("klingen", []))
	_klingen_farbe.clear()
	for k in _klingen:
		_klingen_farbe.append(k.albedo_color)
	_blut = 0.0
	_folge = 0
	if melden:
		Steuerung.melden(Sprache.t("Nahkampf · %s") % Sprache.t(daten.name))
	gewechselt.emit(kennung)


## Die Schusswaffe ist so weit unten (0..1); Waffe senkt sich danach und schießt nicht, solange etwas davon übrig ist.
func weg() -> float:
	return _weg


## Läuft gerade ein Schlag oder steht die Waffe noch in Deckung?
func aktiv() -> bool:
	return _art != "" or _nachlauf > 0.0


## Der laufende Schlag (Schwung.ARTEN) oder "".
func art() -> String:
	return _art


func _process(delta: float) -> void:
	if spieler == null:
		return
	if spieler.tot:
		_art = ""
		_nachlauf = 0.0
		visible = false
		return
	if Steuerung.darf_schiessen() and not spieler.tot and spieler.arme_weg <= 0.0 and Input.is_action_just_pressed("nahkampf"):
		schlagen()
	_ablauf(delta)


## V: Schlag beginnen oder (während eines Schlags) den nächsten vormerken. Gibt true zurück, wenn etwas passiert.
func schlagen() -> bool:
	if spieler == null or spieler.tot or not is_inside_tree():
		return false
	if spieler.waffe and spieler.waffe.in_kammer:
		return false
	if _art != "":
		if _t >= Schwung.treffer_anteil(_art):
			_vorgemerkt = true
			return true
		return false
	_beginnen()
	return true


func _beginnen() -> void:
	if spieler.waffe:
		spieler.waffe.nachladen_abbrechen()
	var ziel := _ziel_im_blick()
	meuchelt = ziel != null and kann_meucheln(ziel, spieler.global_position)
	sturm = not meuchelt and spieler.sprintet()
	if meuchelt:
		_art = "spalten" if daten.zweihaendig else "meucheln"
	elif sturm:
		_art = daten.sturm
		var vorn := -kamera.global_basis.z
		vorn.y = 0.0
		spieler.velocity += vorn.normalized() * STURM_SCHUB
	else:
		if _nachlauf <= 0.0:
			_folge = 0
		_art = daten.schwuenge[_folge % daten.schwuenge.size()]
		_folge += 1
	_dauer = daten.dauer * (1.25 if meuchelt else 1.0)
	_t = 0.0
	_start = _pose.duplicate()
	_getroffen = false
	_gezischt = false
	_vorgemerkt = false
	_nachlauf = 0.0
	_raus = 0.0
	visible = true
	# Ausholen: der Blick geht kaum merklich gegen den Schlag
	var e: Dictionary = Schwung.ARTEN[_art]
	var quer: float = signf(float(e.von.x)) * 0.6 * daten.schwer
	spieler.kamera_stoss(Vector3(0.5 * daten.schwer if _art in ["spalten", "meucheln"] else 0.0, -quer, quer * 0.5))


func _ablauf(delta: float) -> void:
	var zeigen := _art != "" or _nachlauf > 0.0
	if _art != "":
		var tempo := 1.0 / maxf(_dauer, 0.05)
		if _zaeh > 0.0:
			_zaeh -= delta
			tempo *= _zaeh_tempo
		_t += delta * tempo
		var folge: Array = (Schwung.ARTEN[_art] as Dictionary).folge
		if not _gezischt and _t >= float(folge[0][0]):
			_gezischt = true
			_spiele(_zisch, Hiebklang.zischen(), -7.0 + 3.0 * daten.schwer, randf_range(1.15, 1.3) - 0.25 * daten.schwer)
		if not _getroffen and _t >= Schwung.treffer_anteil(_art):
			_getroffen = true
			_treffen()
		var durchzug := float(folge[folge.size() - 1][0])
		if _vorgemerkt and _t >= durchzug:
			_pose = Schwung.pose(_art, _t, _start, _ruhe())
			_art = ""
			_nachlauf = NACHLAUF
			_beginnen()
		elif _t >= 1.0:
			_art = ""
			_nachlauf = NACHLAUF
			_pose = _ruhe()
		else:
			_pose = Schwung.pose(_art, _t, _start, _ruhe())
	elif _nachlauf > 0.0:
		_nachlauf -= delta
		_pose = _ruhe()
		if _nachlauf <= 0.0:
			_folge = 0
	else:
		_raus = minf(_raus + delta * WEGSTECKEN, 1.0)
		var r := _ruhe()
		var u := _ruhe_unten()
		var w := ease(_raus, 1.6)
		_pose = {"o": (r.o as Vector3).lerp(u.o, w), "a": (r.a as Vector3).lerp(u.a, w), "s": (r.s as Vector3).lerp(u.s, w)}
	# Schusswaffe: runter, solange die Nahkampfwaffe zu sehen ist, danach wieder hoch
	var unten := zeigen or _raus < 0.55
	_weg = move_toward(_weg, 1.0 if unten else 0.0, delta * (SENKEN if unten else HEBEN))
	visible = _raus < 1.0
	if _blut > 0.0:
		_blut = maxf(_blut - delta * 0.015, 0.0)
		for i in _klingen.size():
			_klingen[i].albedo_color = _klingen_farbe[i].lerp(BLUT, minf(_blut, 0.85))
	if visible:
		_zeigen(delta)


## Pose in den Halter übertragen, Hände an den Stiel.
func _zeigen(delta: float) -> void:
	position = spieler.haltung.position
	rotation = spieler.haltung.drehung
	var b: Basis = _pose.b if _pose.has("b") else Schwung.basis_von(_pose.a, _pose.s)
	var o: Vector3 = _pose.o + daten.halten
	_halter.transform = Transform3D(b, o)
	var achse := b.y
	var links := Vector3.ZERO
	var achse_l := Vector3.ZERO
	if daten.zweihaendig:
		links = o - achse * daten.griff_abstand
		achse_l = achse
	else:
		var greifen := 0.0
		if _art != "" and Schwung.links(_art) == "greifen":
			greifen = smoothstep(0.08, 0.35, _t) * (1.0 - smoothstep(0.74, 0.95, _t))
		var gegen := (o - Schwung.RUHE.o) * -0.18
		links = (Schwung.LINKS_DECKUNG + gegen).lerp(Schwung.LINKS_GREIFEN, greifen)
		links = links.lerp(links + Vector3(-0.1, -0.35, 0.1), ease(_raus, 1.5))
	_haende.ellbogen_rechts = o + (SCHULTER_R - o).normalized() * 0.3
	_haende.ellbogen_links = links + (SCHULTER_L - links).normalized() * 0.3
	_haende.stiel(delta, o, achse, links, achse_l)


func _ruhe() -> Dictionary:
	return Schwung.RUHE_ZWEI if daten.zweihaendig else Schwung.RUHE


func _ruhe_unten() -> Dictionary:
	return Schwung.UNTEN


## Gegner, auf den das Fadenkreuz in Reichweite zeigt (für Meucheln), sonst null.
func _ziel_im_blick() -> Object:
	if kamera == null or not is_inside_tree():
		return null
	var auge := kamera.global_position
	var q := PhysicsRayQueryParameters3D.create(auge, auge - kamera.global_basis.z * (daten.reichweite + 0.3), Waffe.MASKE_SCHUSS, [spieler.get_rid()])
	q.collide_with_areas = true
	var e := get_world_3d().direct_space_state.intersect_ray(q)
	if e.is_empty() or not (e.collider is Area3D and (e.collider as Area3D).has_meta("zone")):
		return _zielhilfe(auge, -kamera.global_basis.z, daten.reichweite + 0.3)
	return (e.collider as Area3D).get_meta("besitzer")


## Der Schlag sitzt: Strahlen über den Bogen, Gegner treffen, Welt reagieren lassen, Gefühl.
func _treffen() -> void:
	if kamera == null or not is_inside_tree():
		return
	var raum := get_world_3d().direct_space_state
	var welt := get_tree().current_scene
	var auge := kamera.global_position
	var b := kamera.global_basis
	var getroffen := {}          ## Kennung → {gegner, zone, punkt}
	var reihe: Array[int] = []
	var gemeldet := {}           ## Kleinkram, der schon reagiert hat
	var wand := {}
	for r in Schwung.strahlen(_art, STRAHLEN, daten.bogen):
		if reihe.size() >= daten.ziele:
			break
		var richtung := b * r
		var ausnahmen: Array[RID] = [spieler.get_rid()]
		var von := auge
		for schritt in 6:
			var q := PhysicsRayQueryParameters3D.create(von, auge + richtung * daten.reichweite, Waffe.MASKE_SCHUSS, ausnahmen)
			q.collide_with_areas = true
			var e := raum.intersect_ray(q)
			if e.is_empty():
				break
			var ziel: Object = e.collider
			if ziel is Area3D and (ziel as Area3D).has_meta("zone"):
				var gegner: Object = (ziel as Area3D).get_meta("besitzer")
				if not is_instance_valid(gegner) or _tot(gegner):
					ausnahmen.append(e.rid)
					von = e.position
					continue
				var id := gegner.get_instance_id()
				if not getroffen.has(id):
					getroffen[id] = {"gegner": gegner, "zone": (ziel as Area3D).get_meta("zone"), "punkt": e.position}
					reihe.append(id)
				break
			# Welt: Kleinkram (Dosen, Flaschen, Lampen) reagiert einmal je Schlag, an Wänden prallt die Waffe ab
			var kennzahl := ziel.get_instance_id() if ziel else 0
			var antwort: int = gemeldet.get(kennzahl, -1)
			if antwort < 0:
				antwort = Schiessding.melden(ziel, e.position, richtung, schaden(daten, &"koerper"))
				if antwort != 0:
					gemeldet[kennzahl] = antwort
			if antwort == 2:
				ausnahmen.append(e.rid)
				von = e.position
				continue
			if antwort == 0 and wand.is_empty():
				wand = {"punkt": e.position, "normale": e.normal, "richtung": richtung}
			break
	if reihe.is_empty():
		var hilfe := _zielhilfe(auge, -b.z, daten.reichweite + ZIELHILFE)
		if hilfe != null:
			var mitte: Vector3 = (hilfe as Node3D).global_position + Vector3(0, 1.1, 0)
			getroffen[hilfe.get_instance_id()] = {"gegner": hilfe, "zone": &"koerper", "punkt": mitte}
			reihe.append(hilfe.get_instance_id())
	var stoss := (b * Schwung.stossrichtung(_art)).normalized()
	var beste := -1
	var meucheln_frei := meuchelt
	for id in reihe:
		var e: Dictionary = getroffen[id]
		var gegner: Object = e.gegner
		if not is_instance_valid(gegner) or _tot(gegner):
			continue
		var zone: StringName = e.zone
		var punkt: Vector3 = e.punkt
		var menge := schaden(daten, zone) * (STURM_FAKTOR if sturm else 1.0) * spieler.schaden_faktor * spieler.nahkampf_faktor
		if zone == &"kopf":
			menge *= spieler.kopfschuss_faktor
		var lautlos := meucheln_frei and kann_meucheln(gegner, spieler.global_position)
		if lautlos:
			meucheln_frei = false
			menge = maxf(menge, float(gegner.get("leben")) + 1.0)
		schlaegt = self
		var tot: bool = gegner.call("treffer", menge, zone, punkt, stoss)
		schlaegt = null
		treffer_zahl += 1
		if tot:
			kills += 1
		elif gegner is Zombie:
			var z := gegner as Zombie
			z.stossen(stoss, daten.wucht * (STURM_FAKTOR if sturm else 1.0))
			if daten.festhalten > 0.0:
				z.festnieten(daten.festhalten)
		var kopf := zone == &"kopf"
		Effekte.blut(welt, punkt, stoss, kopf or tot)
		if daten.schwer < 1.3 or not tot:
			Effekte.pixelblut(welt, punkt, stoss, 8 if not tot else 16, 2.6)
		Effekte.schadenszahl(welt, punkt, menge, kopf)
		Effekte.klang_bei(welt, Hiebklang.fleisch(daten.zerreisst or kennung == "stimmgabel"), punkt, -2.0 + 2.0 * daten.schwer, randf_range(0.9, 1.1))
		if daten.welle > 0.0:
			_schallwelle(welt, punkt, gegner)
		if not lautlos:
			Tarnung.laerm(get_tree(), punkt, daten.laerm)
		beste = maxi(beste, Waffe.KILL if tot else (Waffe.KOPF if kopf else Waffe.TREFFER))
	if beste >= 0:
		_blut = minf(_blut + 0.3, 1.0)
		_zaeh = 0.05 + 0.05 * daten.schwer
		_zaeh_tempo = 0.3
		Trefferpause.ausloesen(get_tree(), 0.05 + (0.04 if beste == Waffe.KILL else 0.0) + 0.02 * daten.schwer)
		spieler.erschuettern(0.08 + 0.1 * daten.schwer + (0.08 if beste == Waffe.KILL else 0.0))
		var e: Dictionary = Schwung.ARTEN[_art]
		var quer: float = -signf(float(e.von.x)) * 1.6 * daten.schwer
		spieler.kamera_stoss(Vector3(-1.6 * daten.schwer if _art in ["spalten", "meucheln", "stich"] else -0.4, -quer, quer))
		match beste:
			Waffe.KILL:
				_spiele(_ton, Klang.kill(), -2.0, 1.0)
			Waffe.KOPF:
				_spiele(_ton, Klang.kopfschuss(), -4.0, randf_range(0.97, 1.05))
		if meuchelt and beste == Waffe.KILL:
			Steuerung.melden("Lautlos")
	elif not wand.is_empty():
		# Abprallen: Funken, Blech, der Schlag stockt und der Blick ruckt zurück
		Effekte.funken(welt, wand.punkt, wand.normale, 10)
		Effekte.klang_bei(welt, Hiebklang.wand(), wand.punkt, -6.0 + 2.0 * daten.schwer, randf_range(0.9, 1.1))
		Tarnung.laerm(get_tree(), wand.punkt, daten.laerm * 0.6)
		_zaeh = 0.1
		_zaeh_tempo = 0.1
		spieler.erschuettern(0.12 + 0.06 * daten.schwer)
		spieler.kamera_stoss(Vector3(1.2, 0.0, randf_range(-1.5, 1.5)))
	if kennung == "stimmgabel" and (beste >= 0 or not wand.is_empty()):
		_spiele(_ton, Hiebklang.gabel(), -6.0, randf_range(0.98, 1.03))


## Stimmgabel: Schallwelle um den Treffer, alle anderen im Umkreis nehmen Schaden, taumeln weg und stehen kurz still.
func _schallwelle(welt: Node, ort: Vector3, getroffen: Object) -> void:
	var farbe := daten.leuchten if daten.leuchten.a > 0.0 else Color(0.6, 0.88, 1.0)
	Schussspur.ring(welt, ort, Vector3.UP, 0.4, farbe, 0.5, daten.welle * 2.2, 0.45)
	Effekte.lichtblitz(welt, ort, farbe, 2.5, daten.welle * 1.4, 0.3)
	for k: Variant in get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		if k == getroffen or not is_instance_valid(k) or not (k is Node3D) or _tot(k):
			continue
		var weg := (k as Node3D).global_position - ort
		weg.y = 0.0
		if weg.length() > daten.welle:
			continue
		var richtung := weg.normalized() if weg.length() > 0.05 else -kamera.global_basis.z
		schlaegt = self
		var tot: bool = (k as Node).call("treffer", daten.welle_schaden, &"koerper", (k as Node3D).global_position + Vector3(0, 1.1, 0), richtung)
		schlaegt = null
		if not tot and k is Zombie:
			(k as Zombie).stossen(richtung, daten.wucht)
			(k as Zombie).festnieten(0.5)


## Nächster lebender Gegner im schmalen Kegel vor dem Auge, frei sichtbar und in Reichweite (oder null).
func _zielhilfe(auge: Vector3, blick: Vector3, weite: float) -> Object:
	var bester: Object = null
	var nah := INF
	var raum := get_world_3d().direct_space_state
	for k: Variant in get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		if not is_instance_valid(k) or not (k is Node3D) or not (k as Node).has_method("treffer") or _tot(k):
			continue
		var mitte := (k as Node3D).global_position + Vector3(0, 1.1, 0)
		var weg := mitte - auge
		var abstand := weg.length()
		if abstand > weite or abstand < 0.01 or blick.dot(weg / abstand) < ZIELHILFE_KEGEL:
			continue
		var frei := raum.intersect_ray(PhysicsRayQueryParameters3D.create(auge, mitte, 1, [spieler.get_rid()]))
		if not frei.is_empty():
			continue
		if abstand < nah:
			nah = abstand
			bester = k
	return bester


static func _tot(k: Object) -> bool:
	return k.has_method("ist_tot") and bool(k.call("ist_tot"))


func _spiele(spieler_: AudioStreamPlayer, strom: AudioStream, lautstaerke: float, tonhoehe: float) -> void:
	if strom == null or spieler_ == null:
		return
	spieler_.stream = strom
	spieler_.volume_db = lautstaerke
	spieler_.pitch_scale = tonhoehe
	spieler_.play()
