class_name Zombie
extends CharacterBody3D
## Zombie im Bunker: kriecht aus einem Einstieg, sucht mit der Wegfindung den Weg zum Spieler,
## schlägt zu, zuckt bei Treffern und fällt um. Aussehen und Trefferzonen: Blockmann (ZombieKoerper, Blockfigur).
## Er jagt nur, wen er bemerkt hat (Tarnung): Sehen hängt von Abstand, Blickfeld, freier Sicht und davon ab, wie gut
## der Spieler zu sehen ist (Licht, Ducken); Lärm lockt ihn an. Er weiß nur, was er selbst sieht oder hört: ohne
## freie Sicht und ohne Geräusch verliert er die Spur und sucht dort, wo er den Spieler zuletzt sah. Ohne Spur streift
## er im weiten Umkreis herum (Witterung). Wer im Dunkeln geduckt still hält, an dem läuft er vorbei.
## Im Rudel: Wer jagt, kommt nicht im Gänsemarsch, sondern fächert auf und kreist den Spieler von der Seite ein (Flanke).
## Schnelle springen aus kurzer Entfernung an (Anlauf mit Ausholen, man kann zur Seite weg) und schlagen Haken, wenn man
## auf sie zielt. Treffer bringen ihn erst ins Taumeln, wenn genug Wucht zusammenkommt (Anteil am Leben, Kopf doppelt);
## danach ist er kurz standfest, damit Dauerfeuer ihn nicht festhält. Hängt er fest, tritt er seitlich weg.
## Zeiten (Festhängen, Taumeln) laufen über die eigene Spielzeit, damit die Pause nichts durcheinanderbringt.
## Harmlos (Zombie-Grube): greift nie an, sondern bleibt unter dem Spieler stehen und greift ins Leere.
## Zerlegen: Arme und Beine halten nur einen Teil des Lebens aus und fliegen dann ab. Ohne Arm schlägt er schwächer,
## ohne Bein kriecht er weiter. Beim Tod fällt er in seine Kästen auseinander; eine Schrotladung aus der Nähe zerreißt
## ihn sofort (Blockfigur.zerlegen). Resonanz-Tode und der Zerleger gehen vor, das Reaktorwesen bleibt ganz.

signal verletzt(zombie: Zombie, zone: StringName, menge: float, toedlich: bool)
signal gestorben(zombie: Zombie, zone: StringName)
signal aufgewacht(zombie: Zombie)   ## ein Lauernder (lauern) ist aufgewacht
signal nachwuchs(kind: Zombie)     ## ein Zerfaller ist in kleine Zombies zerfallen (gegner/spezial/)

enum Zustand { AUFTAUCHEN, JAGEN, ANGRIFF, TOT, SUCHEN }
## Warum er sucht: ohne Spur (Witterung), einem Geräusch nach oder dort, wo er den Spieler aus den Augen verlor.
enum Grund { WITTERUNG, GERAEUSCH, VERLOREN }

const EBENE_ZOMBIE := 512          ## Render-Ebene 10: von allen Lampen beleuchtet
const ANGRIFF_ABSTAND := 1.45
const TREFFER_ABSTAND := 1.95
const ANGRIFF_TREFFER := 0.38      ## Sekunden bis der Schlag sitzt
const ANGRIFF_DAUER := 0.85
const ANGRIFF_PAUSE := 0.45       ## Atempause nach einem Schlag, bevor der nächste beginnt
const LIEGEN_BLEIBEN := 6.0
const HALT_HARMLOS := Vector2(2.5, 7.0)   ## harmlos: Abstand zum Spieler, in dem er stehen bleibt (von, bis)
const AUGEN := 1.6                ## Augenhöhe über den Füßen
const WAHRNEHMEN_TAKT := 0.2      ## Sekunden zwischen zwei Blicken
const SUCH_TEMPO := 0.6           ## Anteil des Tempos beim Suchen (alarmiert: volles Tempo)
const UMSEHEN := Vector2(1.2, 2.6)   ## so lange steht er an einer Stelle und sieht sich um
# --- Rudel: Umzingeln ----------------------------------------------------------------------------
const FLANKE_SCHRITT := 38.0      ## Grad, um die jeder weitere Jäger seitlich ausschert (abwechselnd links, rechts)
const FLANKE_MAX := 100.0
const FLANKE_UMKREIS := 20.0      ## Jäger in diesem Umkreis um die Spur zählen zum Rudel
const FLANKE_WEITE := 7.0         ## so weit vom Spieler liegt der Anlaufpunkt höchstens …
const FLANKE_NAH := 2.5           ## … und ab hier geht er direkt auf ihn zu
# --- Anspringen und Haken schlagen (nur Schnelle) --------------------------------------------------
const SPRUNG_WEITE := Vector2(2.4, 4.3)   ## aus diesem Abstand springt er an
const SPRUNG_AUSHOLEN := 0.3      ## duckt sich (Zeit zum Ausweichen) …
const SPRUNG_ZIELEN := 0.6        ## … und legt nach diesem Anteil davon die Richtung fest
const SPRUNG_DAUER := 0.42        ## fliegt
const SPRUNG_FANGEN := 0.4        ## fängt sich danach (Zeit für einen Kopfschuss)
const SPRUNG_TEMPO := 7.5
const SPRUNG_PAUSE := Vector2(4.0, 7.5)
const HAKEN_ZIELEN := 0.985       ## so genau muss der Spieler auf ihn zielen (Kosinus, etwa 10°)
const HAKEN_WEITE := Vector2(4.0, 16.0)
const HAKEN_DAUER := Vector2(0.45, 0.8)
const HAKEN_PAUSE := Vector2(1.0, 2.2)
# --- Treffer --------------------------------------------------------------------------------------
const WUCHT_TAUMELN := 0.14       ## so viel Wucht (Schaden als Anteil am Leben, Kopf doppelt) bringt ihn ins Taumeln
const WUCHT_ABBAU := 0.35         ## Wucht pro Sekunde, die er wegsteckt
const TAUMEL_SPERRE := 0.9        ## danach so lange standfest
const STOSS := 2.4                ## Rückstoß (m/s) bei einem Treffer, der ihn taumeln lässt; doppelte Wucht: mehr
# --- Zerlegen ------------------------------------------------------------------------------------
const GLIED_LEBEN := 0.3          ## so viel Schaden (Anteil am Leben) hält ein Arm oder Bein aus, dann ist es ab
const SCHROT_NAH := 5.5           ## bis zu diesem Abstand zerreißt eine Schrotladung …
const SCHROT_GLIED := 0.5         ## … und Glieder halten nur diesen Anteil aus
const ZERFALL_NACH := 0.55        ## so lange kippt der Tote, dann fällt er in seine Kästen auseinander
const KRIECH_TEMPO := 0.45        ## ohne Bein: Anteil des Tempos (zwischen KRIECH_GRENZEN)
const KRIECH_GRENZEN := Vector2(0.5, 1.5)
const ARM_SCHADEN := 0.7          ## je fehlendem Arm schlägt er nur noch so stark zu
# --- Festhängen ----------------------------------------------------------------------------------
const LAUER_HOEREN := 6.5        ## so nah muss Lärm sein, damit ein Lauernder davon aufwacht
const AUFSTEHEN_TEMPO := 2.6      ## so schnell rappelt sich ein Liegender auf (Death rückwärts)
const STURM_TEMPO := 4.6          ## ein Stehender, den das Licht trifft, stürmt mit mindestens diesem Tempo los …
const STURM_DAUER := 5.0          ## … so lange, dann läuft er wieder wie zuvor

const KLEMMT_NACH := 1.0          ## so lange will er laufen und kommt nicht voran, dann tritt er seitlich weg
const WEGTRETEN := 0.6

var leben := 100.0
var max_leben := 100.0
var zeitlupe := 0.0
var tempo := 1.2
var gang := Wellen.Gang.SCHLURFEN
var schaden := 40.0
var harmlos := false
## Spezialgegner (gegner/spezial/): Art, und was an Sinnen und Körper anders ist. Normale Zombies: "" und 1.0.
var spezial := ""
var sicht_faktor := 1.0            ## 0 = blind (Horcher), über 1 sieht weiter (Nachtwache mit Lampe)
var hoer_faktor := 1.0             ## Lärm wird so viel weiter gehört
var alarm_umkreis := Tarnung.ALARM_UMKREIS   ## wer im Umkreis das Knurren beim Entdecken hört (Schreier: viel weiter)
var stimme := 1.0                  ## Leerlaufrufe: kleiner = seltener und leiser (Geisterschicht)
var groesse := 1.0
## Boss einer Etage (gegner/boss/bosse.gd): verliert keine Glieder, springt nicht, die Regie zieht ihn nie zurück
var boss := false
var ziel: Spieler
## Koop-Vorbereitung: alle Spieler, unter denen er sein Ziel wählt (Zielwahl). Leer: die Gruppe Zielwahl.GRUPPE.
var ziele: Array[Spieler] = []
var zustand := Zustand.AUFTAUCHEN
var agent: NavigationAgent3D
## Zeitpunkt (eigene Spielzeit, siehe steckt()), seit dem der Zombie nicht vorankommt.
var steckt_seit := 0.0

var sorte: String = ZombieKoerper.VARIANTEN[0]
var _figur: Blockfigur
var _anim: AnimationPlayer
var _zonen: Array[Area3D] = []
var _form: CollisionShape3D
var _stimme: AudioStreamPlayer3D
var _schwerkraft: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _pfad_zeit := 0.0
var _naechste_stimme := 2.0
var _angriff_zeit := 0.0
var _schlag_gesetzt := false
var _angriff_pause := 0.0
var _stolpern := 0.0
var _festgenietet := 0.0
var _zeitfelder: Dictionary = {}
var _letzter_ort := Vector3.ZERO
var _ort_pruefen := 2.0
var _versatz := Vector3.ZERO       ## harmlose Zombies verteilen sich um den Punkt unter dem Spieler
var _steht := false
var _halt := 0.0                   ## harmlos: so weit vom Spieler (waagrecht) bleibt er stehen, damit man ihn sieht
## Wie sehr er den Spieler bemerkt hat (0..1); bei 1 jagt er.
var aufmerksamkeit := 0.0
## Wo er den Spieler zuletzt gesehen oder gehört hat bzw. wohin er beim Suchen geht.
var spur := Vector3.ZERO
var alarmiert := false             ## von Lärm angelockt: läuft mit vollem Tempo zur Spur
var such_grund := Grund.WITTERUNG
var _spur_rest := 0                ## so viele Stellen sucht er um die Spur herum ab, bevor er wieder der Witterung folgt
var _zuletzt_gesehen := 0.0
var _wahrnehmen := 0.0
var _umsehen := 0.0
var _umsehen_dreh := 0.0
var _zufall := RandomNumberGenerator.new()
var _uhr := 0.0                    ## eigene Spielzeit (steht in der Pause, folgt Engine.time_scale)
var _ruht := false                 ## steht mit Absicht und spielt dabei Idle (statt im Stand weiterzulaufen)
var _flanke := 0.0                 ## Winkel (Bogenmaß), um den er beim Jagen seitlich ausschert; 0 = direkt
var _angeschossen := false         ## beim Herauskriechen getroffen: weiß danach, wo der Schütze steht
var _wucht := 0.0
var _taumel_ab := 0.0
var _stoss := Vector3.ZERO
var _sprung := false               ## der laufende Angriff ist ein Ansprung
var _sprung_richtung := Vector3.ZERO
var _sprung_ab := 0.0
var _sprung_pruefen := 0.0
var _haken := 0.0                  ## Sekunden, die er noch seitlich ausweicht
var _haken_seite := 1.0
var _haken_ab := 0.0
var _klemmt := 0.0
var _wegtreten := 0.0
var _wegtreten_seite := 1.0
var kriecht := false               ## ein Bein ist ab: kriecht am Boden weiter
var glieder_ab: Array[String] = [] ## abgetrennte Glieder ("arm_L", "bein_R", …)
var _glied_schaden := {}           ## Glied → Schaden, den es schon abbekommen hat
var _zerrissen := false            ## der tödliche Treffer war eine Schrotladung aus der Nähe
var _tod_richtung := Vector3.FORWARD
var _ziel_pruefen := 0.0
## Läuft in einem schlafenden Bereich (Raumschlaf, maps/bunker/raumschlaf.gd): unsichtbar, Animation steht
var schlaeft := false
var verwest := false               ## Belegschaft der Kristallgrube: verwest und zerfetzt (ZombieKoerper.laden)
var lauert := false                ## liegt wie tot oder steht reglos, bis aufwachen() ihn weckt (grusel/lauern.gd)
var liegt := false                 ## der Lauernde liegt am Boden
var bremse := 1.0                  ## Stellschraube von außen: so viel langsamer läuft er gerade (Wasser der Grube)
var chortraeger := false
var _gerufen := false
var chor_bis := 0.0
var krone: MeshInstance3D
var panzer: Kristallpanzer        ## Elite (gegner/elite/): mindert Treffer, solange der Kristallpanzer sitzt
static var _splitternetz: ArrayMesh
var _sturm_bis := 0.0
var _sturm_davor := {}


func einrichten(werte: Dictionary) -> Zombie:
	chortraeger = werte.get("chortraeger",false)
	sorte = werte.get("sorte", sorte)
	max_leben = werte.get("leben", max_leben)
	leben = max_leben
	tempo = werte.get("tempo", tempo)
	gang = werte.get("gang", gang)
	schaden = werte.get("schaden", schaden)
	harmlos = werte.get("harmlos", harmlos)
	spezial = werte.get("spezial", spezial)
	sicht_faktor = werte.get("sicht", sicht_faktor)
	hoer_faktor = werte.get("hoeren", hoer_faktor)
	alarm_umkreis = werte.get("alarm", alarm_umkreis)
	stimme = werte.get("stimme", stimme)
	groesse = werte.get("groesse", groesse)
	boss = werte.get("boss", boss)
	verwest = werte.get("verwest", verwest)
	ziel = werte.get("ziel")
	ziele.assign(werte.get("ziele", []))
	return self


func _ready() -> void:
	add_to_group(Resonanz.GRUPPE_ZIELE)
	collision_layer = 8
	collision_mask = 1 | 2
	floor_snap_length = 0.4
	safe_margin = 0.02
	_form = CollisionShape3D.new()
	var kapsel := CapsuleShape3D.new()
	kapsel.radius = 0.32 * clampf(groesse, 0.8, 1.3)
	kapsel.height = 1.75 * groesse
	_form.shape = kapsel
	_form.position.y = 0.875 * groesse
	add_child(_form)
	_figur = ZombieKoerper.laden(self, sorte, verwest)
	if chortraeger:
		_chorkrone()
	if groesse != 1.0:
		_figur.scale *= groesse
	for v in _figur.find_children("*", "VisualInstance3D", true, false):
		(v as VisualInstance3D).layers = EBENE_ZOMBIE
	_anim = _figur.anim
	if _anim:
		_anim.animation_finished.connect(_animation_fertig)
	_zonen = _figur.zonen(self)
	agent = NavigationAgent3D.new()
	agent.path_desired_distance = 0.7
	agent.target_desired_distance = 1.0
	agent.path_max_distance = 3.0
	agent.radius = 0.42
	agent.height = 1.8
	agent.neighbor_distance = 3.5
	agent.max_neighbors = 8
	agent.max_speed = tempo * 1.3
	agent.avoidance_enabled = true
	agent.velocity_computed.connect(_bewegen)
	add_child(agent)
	_stimme = AudioStreamPlayer3D.new()
	_stimme.position.y = 1.6
	_stimme.unit_size = 3.5
	_stimme.max_distance = 32.0
	_stimme.bus = &"Raum"
	add_child(_stimme)
	_naechste_stimme = randf_range(0.5, 4.0)
	_zufall.randomize()
	_wahrnehmen = randf() * WAHRNEHMEN_TAKT
	_ziel_pruefen = randf() * Zielwahl.TAKT
	if not harmlos:
		add_to_group(Tarnung.GRUPPE_HOERER)
	if harmlos:
		schaden = 0.0
		var winkel := randf() * TAU
		_versatz = Vector3(cos(winkel), 0.0, sin(winkel)) * randf_range(0.5, 2.0)
		_halt = randf_range(HALT_HARMLOS.x, HALT_HARMLOS.y)


## Kriecht aus dem Einstieg bzw. steigt aus dem Gitter. Danach beginnt die Jagd.
func auftauchen(e: Einstieg) -> void:
	zustand = Zustand.AUFTAUCHEN
	global_transform = e.startlage()
	reset_physics_interpolation()
	_form.disabled = true
	agent.avoidance_enabled = false
	var dauer := e.dauer()
	var t := create_tween()
	if e.art == "gitter":
		_spiele("Walk", 1.6)
		t.tween_property(self, "global_position", e.ausgang, dauer).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_spiele("Crawl", 1.3)
		t.tween_property(self, "global_position", e.ausgang, dauer).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_aufgetaucht)
	e.aufwirbeln()
	_rufen(Klang.zombie_stimme(), -2.0)


func _aufgetaucht() -> void:
	if zustand == Zustand.TOT:
		return
	_form.disabled = false
	agent.avoidance_enabled = true
	_letzter_ort = global_position
	steckt_seit = _jetzt()
	if harmlos or ziel == null:
		zustand = Zustand.JAGEN
		_gehen()
	elif zustand == Zustand.AUFTAUCHEN:
		# weiß nicht, wo der Spieler ist: der Witterung nach
		suchen_bei(ziel.tarnung.witterung(ziel.global_position, ziel.tarnung.uhr, _zufall), 0, false)
		if _angeschossen:
			entdecken()   # wurde schon im Einstieg getroffen: weiß, wo der Schütze steht


func _physics_process(delta: float) -> void:
	if zeitlupe > 0:
		zeitlupe -= delta
		delta *= 0.45
	_uhr += delta
	_wucht = maxf(_wucht - WUCHT_ABBAU * delta, 0.0)
	if _sturm_bis > 0.0 and _uhr >= _sturm_bis:
		_sturm_ende()
	if _festgenietet > 0.0 and zustand != Zustand.TOT:
		_festgenietet = maxf(0.0, _festgenietet - delta)
		if _festgenietet <= 0.0 and zustand == Zustand.JAGEN:
			_gehen()   # los: wieder laufen statt im Stand die alte Bewegung weiterzuspielen
		return
	if zustand == Zustand.JAGEN or zustand == Zustand.SUCHEN:
		_ziel_pruefen -= delta
		if _ziel_pruefen <= 0.0:
			_ziel_pruefen = Zielwahl.TAKT
			ziel_waehlen()
	match zustand:
		Zustand.AUFTAUCHEN, Zustand.TOT:
			return
		Zustand.JAGEN:
			_jagen(delta)
		Zustand.ANGRIFF:
			_angreifen(delta)
		Zustand.SUCHEN:
			_suchen(delta)
	if not harmlos and ziel != null and zustand != Zustand.TOT:
		_wahrnehmen -= delta
		if _wahrnehmen <= 0.0:
			_wahrnehmen += WAHRNEHMEN_TAKT
			_wahrnehmung(WAHRNEHMEN_TAKT)
	_naechste_stimme -= delta
	if _naechste_stimme <= 0.0:
		_naechste_stimme = randf_range(2.5, 6.5) / maxf(stimme, 0.05)
		_rufen(Klang.zombie_stimme(global_position), randf_range(-6.0, -1.0) + linear_to_db(clampf(stimme, 0.05, 1.0)))


func _jagen(delta: float) -> void:
	if ziel == null or ziel.tot:
		_am_toten(delta)
		return
	_stolpern = maxf(_stolpern - delta, 0.0)
	_angriff_pause = maxf(_angriff_pause - delta, 0.0)
	_pfad_zeit -= delta
	if _pfad_zeit <= 0.0:
		_pfad_zeit = randf_range(0.2, 0.35) * (3.0 if schlaeft else 1.0)   # unbeobachtet genügt ein gröberer Weg
		# harmlos: immer zum Spieler; sonst dorthin, wo er ihn zuletzt gesehen hat (im Rudel von der Seite)
		agent.target_position = (ziel.global_position + _versatz) if harmlos else anlaufpunkt()
	var zum_spieler := ziel.global_position - global_position
	zum_spieler.y = 0.0
	if harmlos:
		if _harmlos_angekommen(delta, zum_spieler):
			return
	elif zum_spieler.length() < ANGRIFF_ABSTAND and absf(ziel.global_position.y - global_position.y) < 1.2:
		if _angriff_pause <= 0.0:
			_angriff_beginnen()
		else:
			# steht schon am Spieler: stehen bleiben und ihn ansehen, bis der nächste Schlag kommt
			agent.velocity = Vector3.ZERO
			rotation.y = lerp_angle(rotation.y, atan2(zum_spieler.x, zum_spieler.z), 1.0 - exp(-10.0 * delta))
		return
	elif _schnell() and _stolpern <= 0.0:
		_sprung_pruefen -= delta
		if _sprung_pruefen <= 0.0:
			_sprung_pruefen = 0.35
			if kann_springen():
				_sprung_beginnen()
				return
		_haken_pruefen(delta, zum_spieler)
	_laufen(delta, tempo * (1.24 if _uhr < chor_bis else 1.0))


func _chorkrone() -> void:
	if _splitternetz == null:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(-3,4):
			var x := i*0.095
			var fuss := Vector3(x,0,0)
			var spitze := Vector3(x*1.6,0.64-absf(x)*0.66,-0.16)
			for j in 5:
				for k in [j,j+1]:
					s.set_color(Color("391825") if j%2 else Color("8f2f28"))
					s.add_vertex(fuss+Vector3.RIGHT.rotated(Vector3.UP,k*TAU/5.0)*0.085)
				s.set_color(Color("ffb35a"))
				s.add_vertex(spitze)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		s.set_material(mat)
		_splitternetz = s.commit()
	krone = MeshInstance3D.new()
	krone.mesh = _splitternetz
	krone.layers = EBENE_ZOMBIE
	krone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	krone.position = Vector3(0,1.29,-0.16)
	add_child(krone)


# Ein unterbrechbarer Ruf, nur einmal. Die Frist ersetzt den Bonus, er stapelt sich nie.
func _chor_rufen() -> void:
	_gerufen = true
	var b := get_parent() as Bunker
	if not b:
		return
	var ton := Color("ff8242")
	Bossverhalten.ring(b,global_position+Vector3.UP*0.18,ton,1.45,1.35)
	Effekte.klang_bei(b,Klang.grusel("sog"),global_position,-3.0,0.81)
	if b.spieler.global_position.distance_squared_to(global_position)<144.0 and b.hud:
		b.hud.ansage("Choir carrier · stop the call!" if Sprache.englisch() else "Chorträger · Ruf unterbrechen!",ton)
	var t := create_tween()
	t.tween_property(krone,"scale",Vector3(1.12,1.45,1.12),1.35)
	t.tween_callback(_chor_antwort)


func _chor_antwort() -> void:
	var b := get_parent() as Bunker
	if not b or ist_tot():
		return
	krone.scale = Vector3.ONE*0.6
	if _festgenietet > 0.0 or _stolpern > 0.0:
		return
	Bossverhalten.ring(b,global_position+Vector3.UP*0.2,Color("ff8242"),7.0,0.55)
	for z: Zombie in b.regie.lebend:
		if not is_instance_valid(z) or z == self or z.boss or z.ist_tot() or z.harmlos or z.lauert:
			continue
		if z.global_position.distance_squared_to(global_position) <= 49.0:
			z.chor_bis = z._uhr+3.5
			z.alarm(global_position)


## Wohin er beim Jagen läuft: allein direkt zur Spur. Im Rudel zu einem Punkt auf einem Kreis um den Spieler, um den
## Flankenwinkel weitergedreht; der Kreis wird beim Näherkommen enger. So läuft er in einer Spirale um den Spieler
## herum und mehrere kommen von verschiedenen Seiten statt hintereinander. Liegt der Punkt hinter einer Wand (vom
## Spieler aus gesehen), nimmt er einen näheren oder geht direkt.
func anlaufpunkt() -> Vector3:
	var weg := global_position - spur
	weg.y = 0.0
	var d := weg.length()
	if is_zero_approx(_flanke) or d < FLANKE_NAH:
		return spur
	var richtung := weg.normalized().rotated(Vector3.UP, _flanke)
	var r := minf((d - FLANKE_NAH) * 0.7, FLANKE_WEITE)
	var raum := get_world_3d().direct_space_state
	var von := spur + Vector3(0, 0.8, 0)
	for anteil in [1.0, 0.5]:
		var punkt: Vector3 = spur + richtung * r * anteil
		if raum.intersect_ray(PhysicsRayQueryParameters3D.create(von, punkt + Vector3(0, 0.8, 0), 1)).is_empty():
			return punkt
	return spur


## Beim Entdecken: die wievielte im Rudel? Der erste geht direkt, die nächsten scheren abwechselnd links und rechts aus.
func _flanke_waehlen() -> void:
	var andere := 0
	for z in get_tree().get_nodes_in_group(Tarnung.GRUPPE_HOERER):
		if z == self or not z is Zombie:
			continue
		var k := z as Zombie
		if (k.zustand == Zustand.JAGEN or k.zustand == Zustand.ANGRIFF) and k.global_position.distance_to(spur) < FLANKE_UMKREIS:
			andere += 1
	if andere == 0 or sicht_faktor <= 0.0 or groesse > 1.3:
		_flanke = 0.0   # allein (oder blind, oder ein Riese): direkt hin
		return
	var stufe := minf(FLANKE_SCHRITT * ceili(andere / 2.0), FLANKE_MAX)
	_flanke = deg_to_rad(stufe) * (1.0 if andere % 2 == 1 else -1.0)


## Der Spieler ist tot: hingehen, sich über ihn beugen und danach greifen.
func _am_toten(delta: float) -> void:
	if ziel == null:
		_anhalten()
		return
	_pfad_zeit -= delta
	if _pfad_zeit <= 0.0:
		_pfad_zeit = 0.5
		agent.target_position = ziel.global_position + _versatz
	if _versatz == Vector3.ZERO:
		var winkel := _zufall.randf() * TAU
		_versatz = Vector3(cos(winkel), 0.0, sin(winkel)) * _zufall.randf_range(0.9, 1.5)
	var zum_toten := ziel.global_position - global_position
	zum_toten.y = 0.0
	if zum_toten.length() < 1.9 or agent.is_navigation_finished():
		_anhalten("Idle_Attack", 0.7)
		if zum_toten.length() > 0.1:
			rotation.y = lerp_angle(rotation.y, atan2(zum_toten.x, zum_toten.z), 1.0 - exp(-4.0 * delta))
		steckt_seit = _jetzt()
		return
	_laufen(delta, minf(tempo, 1.4))


## Schnelle (Traben, Rennen) springen an und schlagen Haken; Schlurfer, Blinde, Riesen und Harmlose nicht.
func _schnell() -> bool:
	return gang != Wellen.Gang.SCHLURFEN and not harmlos and sicht_faktor > 0.0 and groesse <= 1.3 \
		and spezial != Reaktorwesen.SORTE


## Springt er jetzt an? Spieler im richtigen Abstand, auf gleicher Höhe, eben gesehen und nichts im Weg.
func kann_springen() -> bool:
	if ziel == null or ziel.tot or _uhr < _sprung_ab or not _schnell():
		return false
	var weg := ziel.global_position - global_position
	if absf(weg.y) > 0.6:
		return false
	weg.y = 0.0
	if weg.length() < SPRUNG_WEITE.x or weg.length() > SPRUNG_WEITE.y:
		return false
	if ziel.tarnung.uhr - _zuletzt_gesehen > 0.4:
		return false
	# Kniehöhe frei (kein Geländer, keine Kiste dazwischen)
	var raum := get_world_3d().direct_space_state
	var von := global_position + Vector3(0, 0.5, 0)
	return raum.intersect_ray(PhysicsRayQueryParameters3D.create(von, ziel.global_position + Vector3(0, 0.5, 0), 1)).is_empty()


func _sprung_beginnen() -> void:
	zustand = Zustand.ANGRIFF
	_sprung = true
	_angriff_zeit = 0.0
	_schlag_gesetzt = false
	_haken = 0.0
	_sprung_ab = _uhr + _zufall.randf_range(SPRUNG_PAUSE.x, SPRUNG_PAUSE.y)
	agent.velocity = Vector3.ZERO
	_spiele("Jump", 1.4)
	_rufen(Klang.zombie_angriff(), 1.0)


## Zielt der Spieler auf ihn, schlägt er einen Haken (kurz seitlich), damit ein Kopfschuss schwerer wird.
func _haken_pruefen(delta: float, zum_spieler: Vector3) -> void:
	if _haken > 0.0:
		_haken -= delta
		return
	if _uhr < _haken_ab or ziel.kamera == null:
		return
	var d := zum_spieler.length()
	if d < HAKEN_WEITE.x or d > HAKEN_WEITE.y or ziel.tarnung.uhr - _zuletzt_gesehen > 0.4:
		return
	var blick := -ziel.kamera.global_basis.z
	var zu_mir := (global_position + Vector3(0, 1.2 * groesse, 0)) - ziel.kamera.global_position
	if blick.dot(zu_mir.normalized()) < HAKEN_ZIELEN:
		return
	_haken = _zufall.randf_range(HAKEN_DAUER.x, HAKEN_DAUER.y)
	_haken_seite = 1.0 if _zufall.randf() < 0.5 else -1.0
	_haken_ab = _uhr + _haken + _zufall.randf_range(HAKEN_PAUSE.x, HAKEN_PAUSE.y)


## Dem Weg des Agenten folgen (Ausweichen übernimmt _bewegen) und merken, ob er vorankommt.
## Haken schlagen und Wegtreten (wenn er festhängt) lenken seitlich ab.
func _laufen(delta: float, wie_schnell: float) -> void:
	if zeitlupe > 0: wie_schnell *= 0.45
	wie_schnell *= bremse
	if _ruht:
		_gehen()
	var naechster := agent.get_next_path_position()
	var richtung := naechster - global_position
	richtung.y = 0.0
	var gewollt := Vector3.ZERO
	if richtung.length() > 0.05:
		var vor := richtung.normalized()
		var quer := Vector3(-vor.z, 0.0, vor.x)
		if _wegtreten > 0.0:
			_wegtreten -= delta
			vor = (vor * 0.3 + quer * _wegtreten_seite).normalized()
		elif _haken > 0.0:
			vor = (vor + quer * _haken_seite * 1.1).normalized()
		gewollt = vor * wie_schnell * (0.25 if _stolpern > 0.0 else 1.0)
	agent.velocity = gewollt
	# will laufen, kommt aber nicht voran (Ecke, Kiste, Gedränge an einer Tür): kurz seitlich wegtreten
	var echt := get_real_velocity()
	if gewollt.length() > 0.3 and Vector2(echt.x, echt.z).length() < gewollt.length() * 0.15 \
			and global_position.distance_to(agent.target_position) > FLANKE_NAH:
		_klemmt += delta
		if _klemmt > KLEMMT_NACH:
			_klemmt = 0.0
			_wegtreten = WEGTRETEN
			_wegtreten_seite = 1.0 if _zufall.randf() < 0.5 else -1.0
	else:
		_klemmt = maxf(_klemmt - delta, 0.0)
	_ort_pruefen -= delta
	if _ort_pruefen <= 0.0:
		_ort_pruefen = 2.0
		if global_position.distance_to(_letzter_ort) > 0.6:
			steckt_seit = _jetzt()
		_letzter_ort = global_position


# --- Zielwahl (Koop-Vorbereitung) ------------------------------------------------------------------

## Sucht sich unter mehreren Spielern sein Ziel (Zielwahl). Mit nur einem Spieler ändert sich nichts.
## Wechselt er auf der Jagd, läuft er zum neuen Ziel; beim Suchen muss er das neue Ziel erst selbst bemerken.
func ziel_waehlen() -> void:
	var kandidaten: Array = ziele if not ziele.is_empty() else get_tree().get_nodes_in_group(Zielwahl.GRUPPE)
	if kandidaten.size() < 2 and ziel != null:
		return
	var jagt := zustand == Zustand.JAGEN or zustand == Zustand.ANGRIFF
	var neu := Zielwahl.waehle(global_position, kandidaten, ziel, jagt)
	if neu == null or neu == ziel:
		return
	ziel = neu
	if not harmlos:
		_versatz = Vector3.ZERO   # der Platz am Toten galt dem alten Ziel
	if jagt:
		spur = ziel.global_position
		_zuletzt_gesehen = ziel.tarnung.uhr
		_pfad_zeit = 0.0
		_flanke_waehlen()
	else:
		aufmerksamkeit = 0.0


# --- Suchen, Sehen, Hören --------------------------------------------------------------------------

## Zur Stelle gehen und dort suchen. rest = so viele Stellen in der Nähe sucht er danach noch ab.
## alarmiert: von Lärm angelockt, läuft mit vollem Tempo. grund: wem er folgt (für die Anzeige im HUD).
func suchen_bei(ort: Vector3, rest := 2, ist_alarmiert := false, grund := Grund.WITTERUNG) -> void:
	if zustand == Zustand.TOT or harmlos:
		return
	zustand = Zustand.SUCHEN
	spur = ort
	_spur_rest = rest
	alarmiert = ist_alarmiert
	such_grund = grund
	_umsehen = 0.0
	agent.target_position = spur
	_gehen()


func _suchen(delta: float) -> void:
	_stolpern = maxf(_stolpern - delta, 0.0)
	if aufmerksamkeit > 0.4 and not alarmiert:
		# hat etwas bemerkt: bleibt stehen und starrt hin (die Drehung macht _wahrnehmung)
		_anhalten()
		steckt_seit = _jetzt()
		return
	if _umsehen > 0.0:
		# steht und sieht sich um (mit Absicht, steckt also nicht fest)
		_umsehen -= delta
		agent.velocity = Vector3.ZERO
		steckt_seit = _jetzt()
		rotation.y += sin(_umsehen * 2.2) * _umsehen_dreh * delta
		if _umsehen <= 0.0:
			_naechste_spur()
		return
	var flach := Vector2(spur.x - global_position.x, spur.z - global_position.z)
	if flach.length() < 1.0 or agent.is_navigation_finished() or _jetzt() - steckt_seit > 3.0:
		_umsehen = _zufall.randf_range(UMSEHEN.x, UMSEHEN.y)
		_umsehen_dreh = _zufall.randf_range(1.0, 1.8) * (1.0 if _zufall.randf() < 0.5 else -1.0)
		alarmiert = false
		agent.velocity = Vector3.ZERO
		steckt_seit = _jetzt()
		_spiele("Idle", _zufall.randf_range(0.8, 1.1))
		return
	_laufen(delta, tempo if alarmiert else minf(tempo, maxf(tempo * SUCH_TEMPO, 1.0)))


## Nächste Stelle: erst rund um die Spur, dann wieder der Witterung nach.
func _naechste_spur() -> void:
	if _spur_rest > 0:
		var winkel := _zufall.randf() * TAU
		var ort := spur + Vector3(cos(winkel), 0.0, sin(winkel)) * _zufall.randf_range(2.5, 5.0)
		suchen_bei(ort, _spur_rest - 1, false, such_grund)
	else:
		suchen_bei(ziel.tarnung.witterung(ziel.global_position, ziel.tarnung.uhr, _zufall), 0, false)


## Ein Blick (alle WAHRNEHMEN_TAKT Sekunden): sieht er den Spieler, steigt die Aufmerksamkeit, bis er jagt.
## Wer jagt, verliert den Spieler erst, wenn er ihn VERLIEREN Sekunden lang nicht mehr sieht.
func _wahrnehmung(dt: float) -> void:
	var t := ziel.tarnung
	var jetzt := t.uhr
	if ziel.tot:
		return
	var augen := global_position + Vector3(0, AUGEN, 0)
	var kopf := ziel.kopf.global_position if ziel.kopf else ziel.global_position + Vector3(0, 1.5, 0)
	var abstand := augen.distance_to(kopf)
	var weite := Tarnung.erkennungsweite(t.sichtbarkeit) * sicht_faktor
	if zustand == Zustand.JAGEN or zustand == Zustand.ANGRIFF:
		# nur mit freier Sicht: durch Wände weiß er nichts, und wer sich gut versteckt, ist schneller weg
		# (Blinde spüren nur, wer direkt vor ihnen steht; sonst folgen sie dem, was sie hören)
		if abstand < maxf(Tarnung.halteweite(t.sichtbarkeit) * sicht_faktor, Tarnung.NAHSINN) and sieht_frei(augen):
			_zuletzt_gesehen = jetzt
			spur = ziel.global_position
		elif zustand == Zustand.JAGEN and jetzt - _zuletzt_gesehen > Tarnung.VERLIEREN:
			aufmerksamkeit = 0.5
			suchen_bei(spur, 3, false, Grund.VERLOREN)
			t.melden_spur(false, jetzt)
			return
		t.melden(1.0, true, jetzt)
		return
	var weg := Vector3(kopf.x - global_position.x, 0.0, kopf.z - global_position.z)
	var vorne := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	var im_blick := abstand < Tarnung.NAHSINN or (abstand < weite and vorne.dot(weg.normalized()) > Tarnung.BLICKKEGEL)
	if im_blick and sieht_frei(augen):
		aufmerksamkeit += Tarnung.zunahme(abstand, weite) * dt
		# kurz hinsehen: stehen bleiben und in die Richtung drehen
		if aufmerksamkeit > 0.35 and aufmerksamkeit < 1.0:
			rotation.y = lerp_angle(rotation.y, atan2(weg.x, weg.z), 0.5)
	else:
		aufmerksamkeit = maxf(aufmerksamkeit - Tarnung.ABNAHME * dt, 0.0)
	if aufmerksamkeit >= 1.0:
		entdecken()
		return
	if aufmerksamkeit > 0.0:
		t.melden(aufmerksamkeit, false, jetzt)
	if such_grund != Grund.WITTERUNG:
		t.melden_spur(such_grund == Grund.GERAEUSCH, jetzt)


## Freie Sicht von den Augen auf Kopf oder Brust des Spielers (nur Wände und feste Teile verdecken).
func sieht_frei(augen: Vector3) -> bool:
	var raum := get_world_3d().direct_space_state
	var kopf := ziel.kopf.global_position if ziel.kopf else ziel.global_position + Vector3(0, 1.5, 0)
	var brust := ziel.global_position + Vector3(0, 0.6 if ziel.tarnung.duckt else 1.0, 0)
	for p in [kopf, brust]:
		if raum.intersect_ray(PhysicsRayQueryParameters3D.create(augen, p, 1)).is_empty():
			return true
	return false


## Hat den Spieler bemerkt: knurrt und jagt. Zombies in der Nähe hören das Knurren und kommen nachsehen
## (jagen aber erst, wenn sie den Spieler selbst sehen).
func entdecken(rufen := true) -> void:
	if zustand == Zustand.TOT or zustand == Zustand.AUFTAUCHEN or harmlos:
		return
	var war_jagd := zustand == Zustand.JAGEN or zustand == Zustand.ANGRIFF
	aufmerksamkeit = 1.0
	alarmiert = false
	if ziel:
		_zuletzt_gesehen = ziel.tarnung.uhr
		spur = ziel.global_position
		ziel.tarnung.melden(1.0, true, _zuletzt_gesehen)
	if war_jagd:
		return
	zustand = Zustand.JAGEN
	_umsehen = 0.0
	_pfad_zeit = 0.0
	_flanke_waehlen()
	_gehen()
	if rufen:
		_rufen(Klang.zombie_stimme(), 2.0)
		for z in get_tree().get_nodes_in_group(Tarnung.GRUPPE_HOERER):
			if z != self and (z as Node3D).global_position.distance_to(global_position) < alarm_umkreis:
				z.alarm(spur)


## Ein anderer Zombie hat den Spieler entdeckt: zur Stelle laufen und selbst nachsehen.
func alarm(ort: Vector3) -> void:
	if harmlos or zustand in [Zustand.TOT, Zustand.AUFTAUCHEN, Zustand.JAGEN, Zustand.ANGRIFF]:
		return
	suchen_bei(ort, 2, true, Grund.GERAEUSCH)
	aufmerksamkeit = maxf(aufmerksamkeit, 0.4)


## Lärm gehört. genau: so nah, dass er weiß, wo der Spieler steht; sonst läuft er zur Stelle und sucht.
func hoeren(ort: Vector3, genau: bool) -> void:
	if lauert and global_position.distance_to(ort) < LAUER_HOEREN:
		aufwachen()
	if harmlos or zustand == Zustand.TOT or zustand == Zustand.AUFTAUCHEN:
		return
	if zustand == Zustand.JAGEN or zustand == Zustand.ANGRIFF:
		# wer schon jagt, hört, wohin der Spieler läuft
		if ziel:
			_zuletzt_gesehen = ziel.tarnung.uhr
			spur = ort
		return
	if genau:
		entdecken()
		return
	var ungenau := global_position.distance_to(ort) * 0.08
	var winkel := _zufall.randf() * TAU
	suchen_bei(ort + Vector3(cos(winkel), 0.0, sin(winkel)) * ungenau, 2, true, Grund.GERAEUSCH)
	aufmerksamkeit = maxf(aufmerksamkeit, 0.3)
	if ziel:
		ziel.tarnung.melden_spur(true, ziel.tarnung.uhr)


## Harmlos: ein paar Meter vor dem Spieler (oder am Ende des Wegs) stehen bleiben, hochschauen und ins Leere greifen.
## Erst wenn der Spieler deutlich weitergeht, läuft er nach. Gibt true zurück, solange der Zombie steht.
func _harmlos_angekommen(delta: float, zum_spieler: Vector3) -> bool:
	var weite := zum_spieler.length()
	var da := agent.is_navigation_finished() or weite < _halt + (1.5 if _steht else 0.0) \
		or global_position.distance_to(agent.get_final_position()) < 0.8
	if not da:
		if _steht:
			_steht = false
			_gehen()
		return false
	agent.velocity = Vector3.ZERO
	steckt_seit = _jetzt()   # steht mit Absicht, steckt nicht fest
	if zum_spieler.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(zum_spieler.x, zum_spieler.z), 1.0 - exp(-6.0 * delta))
	if not _steht:
		_steht = true
		_spiele("Idle_Attack", randf_range(0.8, 1.05))
	return true


## Bewegung mit der von der Ausweich-Logik korrigierten Geschwindigkeit.
func _bewegen(sicher: Vector3) -> void:
	# im Angriff bewegt _angreifen ihn selbst (sonst liefe er zweimal pro Bild)
	if zustand == Zustand.TOT or zustand == Zustand.AUFTAUCHEN or zustand == Zustand.ANGRIFF or _festgenietet > 0.0:
		return
	var dt := get_physics_process_delta_time()
	var zeit: float = get_meta(Wirkung.ZEITLUPE_META, 1.0)   # Zeitriss (Resonanz) bremst
	velocity.x = (sicher.x + _stoss.x) * zeit
	velocity.z = (sicher.z + _stoss.z) * zeit
	_stoss = _stoss * exp(-7.0 * dt)
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= _schwerkraft * dt
	move_and_slide()
	var flach := Vector2(sicher.x, sicher.z)
	if flach.length() > 0.2:
		rotation.y = lerp_angle(rotation.y, atan2(sicher.x, sicher.z), 1.0 - exp(-8.0 * dt))


func _angriff_beginnen() -> void:
	zustand = Zustand.ANGRIFF
	_sprung = false
	_angriff_zeit = 0.0
	_schlag_gesetzt = false
	agent.velocity = Vector3.ZERO
	_spiele("Punch", 1.05)
	_rufen(Klang.zombie_angriff(), 0.0)
	Effekte.klang_bei(get_parent(), Klang.hieb(), global_position + Vector3(0, 1.3, 0), -9.0, randf_range(0.8, 1.0))


func _angreifen(delta: float) -> void:
	if _sprung:
		_springen(delta)
		return
	_angriff_zeit += delta
	velocity.x = move_toward(velocity.x, 0.0, delta * 10.0)
	velocity.z = move_toward(velocity.z, 0.0, delta * 10.0)
	velocity.y = -0.5 if is_on_floor() else velocity.y - _schwerkraft * delta
	move_and_slide()
	if ziel == null:
		return
	var zum_spieler := ziel.global_position - global_position
	zum_spieler.y = 0.0
	if zum_spieler.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(zum_spieler.x, zum_spieler.z), 1.0 - exp(-10.0 * delta))
	if not _schlag_gesetzt and _angriff_zeit >= ANGRIFF_TREFFER:
		_schlag_gesetzt = true
		var vorne := Vector3(sin(rotation.y), 0, cos(rotation.y))
		if zum_spieler.length() < TREFFER_ABSTAND and vorne.dot(zum_spieler.normalized()) > 0.3 and not ziel.tot and _freie_bahn():
			ziel.schaden_nehmen(schaden, global_position)
	if _angriff_zeit >= ANGRIFF_DAUER:
		_angriff_ende()


## Kein Schlag durch eine Wand oder eine zugefallene Tür.
func _freie_bahn() -> bool:
	var hoch := Vector3.UP * 1.2
	var strahl := PhysicsRayQueryParameters3D.create(global_position + hoch, ziel.global_position + hoch, 1, [get_rid(), ziel.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(strahl).is_empty()


func _angriff_ende() -> void:
	zustand = Zustand.JAGEN
	_sprung = false
	_angriff_pause = ANGRIFF_PAUSE
	_pfad_zeit = 0.0
	_gehen()


## Ansprung: ausholen (dreht sich zum Spieler), geradeaus fliegen, sich fangen. Wer rechtzeitig zur Seite geht, wird
## nicht getroffen; danach steht er einen Moment ungeschützt.
func _springen(delta: float) -> void:
	_angriff_zeit += delta
	var zeit: float = get_meta(Wirkung.ZEITLUPE_META, 1.0)
	var zum_spieler := Vector3.ZERO
	if ziel:
		zum_spieler = ziel.global_position - global_position
		zum_spieler.y = 0.0
	var flug := _angriff_zeit - SPRUNG_AUSHOLEN
	if flug < 0.0:
		# ausholen: abbremsen und zum Spieler drehen; kurz vor dem Absprung steht die Richtung fest
		if zum_spieler.length() > 0.1 and _angriff_zeit < SPRUNG_AUSHOLEN * SPRUNG_ZIELEN:
			rotation.y = lerp_angle(rotation.y, atan2(zum_spieler.x, zum_spieler.z), 1.0 - exp(-12.0 * delta))
			_sprung_richtung = zum_spieler.normalized()
		velocity.x = move_toward(velocity.x, 0.0, delta * 12.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 12.0)
	elif flug < SPRUNG_DAUER:
		if not _schlag_gesetzt and flug < delta * 1.5:
			_spiele("Run_Attack", 1.6)
		var v := _sprung_richtung * SPRUNG_TEMPO * zeit
		velocity.x = v.x
		velocity.z = v.z
		if not _schlag_gesetzt and ziel and not ziel.tot and zum_spieler.length() < TREFFER_ABSTAND * 0.8 \
				and absf(ziel.global_position.y - global_position.y) < 1.2 and _freie_bahn():
			_schlag_gesetzt = true
			ziel.schaden_nehmen(schaden, global_position)
			velocity.x *= 0.2   # prallt am Spieler ab
			velocity.z *= 0.2
			_angriff_zeit = SPRUNG_AUSHOLEN + SPRUNG_DAUER
	else:
		velocity.x = move_toward(velocity.x, 0.0, delta * 14.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 14.0)
	velocity.y = -0.5 if is_on_floor() else velocity.y - _schwerkraft * delta
	move_and_slide()
	if _angriff_zeit >= SPRUNG_AUSHOLEN + SPRUNG_DAUER + SPRUNG_FANGEN:
		_angriff_ende()


func zeitfeld_setzen(id: int, faktor: float) -> void:
	if faktor >= 1.0:
		_zeitfelder.erase(id)
	else:
		_zeitfelder[id] = faktor
	if _zeitfelder.is_empty():
		if has_meta(Wirkung.ZEITLUPE_META):
			remove_meta(Wirkung.ZEITLUPE_META)
	else:
		set_meta(Wirkung.ZEITLUPE_META, _zeitfelder.values().min())


func festnieten(sekunden: float) -> void:
	if zustand in [Zustand.AUFTAUCHEN, Zustand.TOT]:
		return
	_festgenietet = maxf(_festgenietet, sekunden)
	velocity = Vector3.ZERO
	agent.velocity = Vector3.ZERO
	_stoss = Vector3.ZERO
	_sprung = false
	if zustand == Zustand.SUCHEN:
		entdecken(false)   # wer ihn festnagelt, steht vor ihm
	zustand = Zustand.JAGEN


## Von der Waffe aufgerufen. Gibt true zurück, wenn dieser Treffer tötet.
func treffer(menge: float, zone: StringName, punkt: Vector3, richtung: Vector3) -> bool:
	if zustand == Zustand.TOT:
		return false
	schlafen(false)   # getroffen (Granate, Resonanz durch die Wand): Glieder und Tod brauchen die sichtbare Figur
	if panzer != null:
		menge = panzer.mindern(menge, zone, punkt, richtung)
	leben -= menge
	var toedlich := leben <= 0.0
	var schrot := schrot_nah()
	if zone == &"glied":
		_glied_treffer(menge, punkt, richtung, schrot)
	verletzt.emit(self, zone, menge, toedlich)
	if toedlich:
		_zerrissen = schrot
		_sterben(zone, richtung)
		return true
	if chortraeger and not _gerufen and leben <= max_leben*0.5 and zustand != Zustand.AUFTAUCHEN:
		_chor_rufen()
	if zustand == Zustand.AUFTAUCHEN:
		_angeschossen = true
		if lauert:
			aufwachen()
		return false
	if zustand == Zustand.SUCHEN:
		var wer := schuetze()
		if wer != null and not wer.tot:
			ziel = wer   # Koop: er geht auf den los, der geschossen hat
		entdecken()   # getroffen: jetzt weiß er, wo der Schütze ist
	_wucht += menge / maxf(max_leben, 1.0) * (2.0 if zone == &"kopf" else 1.0)
	if _wucht >= WUCHT_TAUMELN and _uhr >= _taumel_ab:
		_taumeln(zone, richtung)
	return false


## Genug Wucht beisammen: er taumelt zurück (mehr Wucht, weiter) und ist danach kurz standfest. Ein harter Treffer
## unterbricht auch einen Schlag oder Ansprung, solange der noch nicht sitzt.
func _taumeln(zone: StringName, richtung: Vector3) -> void:
	var staerke := clampf(_wucht / WUCHT_TAUMELN, 1.0, 2.5)
	_wucht = 0.0
	_taumel_ab = _uhr + TAUMEL_SPERRE
	_stolpern = 0.5 if zone == &"kopf" else 0.3
	var flach := Vector3(richtung.x, 0.0, richtung.z)
	if flach.length() > 0.01 and _festgenietet <= 0.0:
		_stoss = flach.normalized() * STOSS * staerke
	if zustand == Zustand.ANGRIFF and staerke >= 2.0 and not _schlag_gesetzt:
		_angriff_ende()   # aus dem Schlag gerissen
	if zustand == Zustand.JAGEN and not kriecht:
		_ruht = false
		_spiele("HitReact", 1.3)


## Wetterdüse (maps/bunker/schleuse): Ein Luftstoß schiebt ihn mit tempo (m/s, klingt schnell ab) weg und reißt ihn
## aus einem Schlag, der noch nicht sitzt. Bosse stehen fest.
func wegblasen(richtung: Vector3, tempo: float) -> void:
	if boss or zustand == Zustand.TOT or zustand == Zustand.AUFTAUCHEN:
		return
	var flach := Vector3(richtung.x, 0.0, richtung.z)
	if flach.length() < 0.01:
		return
	_festgenietet = 0.0
	_stoss = flach.normalized() * tempo
	_stolpern = 0.6
	_taumel_ab = _uhr + TAUMEL_SPERRE
	if zustand == Zustand.ANGRIFF and not _schlag_gesetzt:
		_angriff_ende()


## Nahkampf: Ein Schlag lässt ihn taumeln, auch wenn der Schaden allein dafür nicht reicht (wucht 1 = ein harter
## Treffer, mehr stößt weiter). Kurz danach ist er wie sonst standfest.
func stossen(richtung: Vector3, wucht: float) -> void:
	if zustand == Zustand.TOT or zustand == Zustand.AUFTAUCHEN or wucht <= 0.0:
		return
	_wucht = maxf(_wucht, WUCHT_TAUMELN * wucht)
	if _uhr >= _taumel_ab:
		_taumeln(&"koerper", richtung)


# --- Zerlegen --------------------------------------------------------------------------------------

## Wer gerade auf ihn schießt oder schlägt (Waffe.schiesst bzw. Nahkampf.schlaegt zeigen nur während eines Treffers
## darauf), sonst null.
func schuetze() -> Spieler:
	if is_instance_valid(Nahkampf.schlaegt):
		return Nahkampf.schlaegt.spieler
	var waffe := Waffe.schiesst
	if not is_instance_valid(waffe) or not is_instance_valid(waffe.spieler):
		return null
	return waffe.spieler


## Kommt der laufende Treffer aus einer Schrotflinte und steht der Schütze nah genug, dass die Ladung Glieder abreißt
## und Tote zerlegt? Es zählt die Waffe, die schießt – nicht die des Spielers, den er gerade jagt (Koop).
func schrot_nah() -> bool:
	if Granate.zerreisst:
		return true   # Handgranate ganz nah: zerreißt genauso
	if is_instance_valid(Nahkampf.schlaegt):
		return Nahkampf.schlaegt.daten.zerreisst   # Vorschlaghammer: zerlegt wie Schrot aus der Nähe
	var wer := schuetze()
	if wer == null or Waffe.schiesst.werte == null or not Waffe.schiesst.werte.ist_schrot():
		return false
	return wer.global_position.distance_to(global_position) < SCHROT_NAH


## Treffer auf Arm oder Bein: Das getroffene Glied sammelt Schaden und fliegt ab, wenn es genug ist.
func _glied_treffer(menge: float, punkt: Vector3, richtung: Vector3, schrot: bool) -> void:
	if spezial == Reaktorwesen.SORTE or boss or not is_instance_valid(_figur):
		return
	var flaeche := _figur.glied_bei(punkt)
	if flaeche == null:
		return
	var glied := ZombieKoerper.glied_von(flaeche.get_meta("teil"), flaeche.get_meta("seite"))
	var summe: float = float(_glied_schaden.get(glied, 0.0)) + menge
	_glied_schaden[glied] = summe
	if summe >= max_leben * GLIED_LEBEN * (SCHROT_GLIED if schrot else 1.0):
		glied_abtrennen(int(flaeche.get_meta("nummer")), richtung)


## Trennt den Kasten mit dieser Nummer (und was daran hängt) ab. Ohne Arm schlägt er schwächer, ohne Bein kriecht er.
func glied_abtrennen(nummer: int, richtung: Vector3) -> void:
	var welt := get_parent()
	var entfernt := _figur.glied_ab(welt, nummer, richtung)
	if entfernt.is_empty():
		return
	var bein := "bein_u" in entfernt
	var teil: Dictionary = (_figur._bau.teile as Array[Dictionary])[nummer]
	var glied := ZombieKoerper.glied_von(teil.art, teil.seite_lr)
	_glied_schaden[glied] = 0.0
	Effekte.blutlache(welt, global_position + Vector3(0, 0.05, 0), 0.7)
	Effekte.klang_bei(welt, Klang.fleisch(), global_position + Vector3(0, 1.0, 0), -3.0, randf_range(0.6, 0.8))
	if not glied in glieder_ab:
		glieder_ab.append(glied)
		if not bein:
			schaden *= ARM_SCHADEN
	if bein:
		_hinfallen()


## Ein Bein ist ab: Er fällt hin und kriecht langsamer weiter. Springen und Haken schlagen ist vorbei.
func _hinfallen() -> void:
	if kriecht:
		return
	kriecht = true
	_sturm_bis = 0.0   # ein laufender Sturm ist vorbei und gibt das alte Tempo nicht zurück
	_sturm_davor = {}
	tempo = clampf(tempo * KRIECH_TEMPO, KRIECH_GRENZEN.x, KRIECH_GRENZEN.y)
	gang = Wellen.Gang.SCHLURFEN
	agent.max_speed = tempo * 1.3
	var kapsel := _form.shape as CapsuleShape3D
	kapsel.height = maxf(0.8 * groesse, kapsel.radius * 2.0 + 0.05)
	_form.position.y = kapsel.height * 0.5
	_haken = 0.0
	if zustand == Zustand.ANGRIFF:
		_angriff_ende()
	elif zustand == Zustand.JAGEN or zustand == Zustand.SUCHEN:
		_gehen()
	_rufen(Klang.zombie_stimme(), 1.0)


## Der Tote fällt in seine Kästen auseinander (oder fliegt auseinander, wenn ihn eine Schrotladung zerrissen hat).
## Kommt erst nach dem Treffer dran, damit Resonanz-Tode und der Zerleger vorgehen.
func _auseinanderfallen() -> void:
	if not is_inside_tree() or is_queued_for_deletion() or has_meta(Resonanztod.TOD_META):
		return
	if not is_instance_valid(_figur) or not _figur.visible:
		return
	var welt := get_parent()
	if _figur.zerlegen(welt, _tod_richtung, 1.0 if _zerrissen else 0.22) == 0:
		return
	Effekte.blutlache(welt, global_position + Vector3(0, 0.05, 0), 1.4 if _zerrissen else 1.0)
	if _zerrissen:
		Effekte.pixelblut(welt, global_position + Vector3(0, 1.0 * groesse, 0), _tod_richtung, 28, 5.0)
		Effekte.klang_bei(welt, Klang.fleisch(), global_position + Vector3(0, 1.0, 0), 0.0, randf_range(0.5, 0.65))


func _sterben(zone: StringName, richtung: Vector3) -> void:
	schlafen(false)
	if krone: krone.hide()
	zustand = Zustand.TOT
	leben = 0.0
	collision_layer = 0
	_form.set_deferred("disabled", true)
	agent.avoidance_enabled = false
	ZombieKoerper.zonen_schalten(_zonen, false)
	if zone == &"kopf" and _figur.visible:   # verborgen: Trugbild, das zu Rauch zerfällt
		_figur.kopf_ab(get_parent(), richtung)
	if liegt and _anim and _anim.has_animation("Death"):
		_anim.play("Death", 0.05, 1.6)   # lag schon (oder rappelte sich gerade auf): sackt nur zurück
	else:
		_spiele("Death", 1.0)
		var weg := Vector3(richtung.x, 0, richtung.z).normalized() * 0.35
		create_tween().tween_property(self, "global_position", global_position + weg, 0.35).set_ease(Tween.EASE_OUT)
	lauert = false
	_rufen(Klang.zombie_tod(), -1.0)
	gestorben.emit(self, zone)
	_tod_richtung = richtung
	if spezial != Reaktorwesen.SORTE:
		if _zerrissen or kriecht:
			_auseinanderfallen.call_deferred()
		else:
			create_tween().tween_callback(_auseinanderfallen).set_delay(ZERFALL_NACH)
	var t := create_tween()
	t.tween_interval(LIEGEN_BLEIBEN)
	t.tween_property(self, "global_position:y", global_position.y - 1.2, 1.6)
	t.tween_callback(queue_free)


## Sofort mitten im Raum, ohne aus einem Einstieg zu kriechen, und gleich auf der Jagd (Splitter des Zerfallers).
func sofort_da(ort: Vector3) -> void:
	global_position = ort
	reset_physics_interpolation()
	_aufgetaucht()
	entdecken(false)


# --- Lauern (Grusel der Kristallgrube) -----------------------------------------------------------------

## Liegt wie tot am Boden (liegend) oder steht reglos da, bis aufwachen() ihn weckt: keine KI, keine Stimme. Wann er
## aufwacht, entscheidet grusel/lauern.gd (Nähe, Licht der Helmlampe); Lärm ganz in der Nähe und Treffer wecken ihn auch.
func lauern(ort: Vector3, blick: float, liegend: bool) -> void:
	zustand = Zustand.AUFTAUCHEN
	lauert = true
	liegt = liegend
	global_position = ort
	rotation.y = blick
	reset_physics_interpolation()
	_form.disabled = liegend   # über einen Liegenden steigt man hinweg
	agent.avoidance_enabled = false
	var name := "Death" if liegend else "Idle"
	if _anim and _anim.has_animation(name):
		var laenge := _anim.get_animation(name).length
		_anim.play(name, 0.0, 1.0)
		_anim.seek(maxf(laenge - 0.03, 0.0) if liegend else _zufall.randf() * laenge, true)
		_anim.pause()


## Weckt einen Lauernden: Der Liegende rappelt sich auf, der Stehende stürmt sofort los (sturm: mit vollem Tempo).
func aufwachen(sturm := false) -> void:
	if not lauert or zustand == Zustand.TOT:
		return
	lauert = false
	schlafen(false)
	aufgewacht.emit(self)
	_rufen(Klang.zombie_stimme(), 3.0)
	if sturm and not kriecht:
		_sturm_davor = {"tempo": tempo, "gang": gang}
		tempo = maxf(tempo, STURM_TEMPO)
		gang = Wellen.Gang.RENNEN
		agent.max_speed = tempo * 1.3
		_sturm_bis = _uhr + STURM_DAUER
	if liegt and _anim and _anim.has_animation("Death"):
		_anim.play("Death", 0.05, -AUFSTEHEN_TEMPO, true)   # rückwärts: Er steht auf
		var t := create_tween()
		t.tween_interval(_anim.get_animation("Death").length / AUFSTEHEN_TEMPO)
		t.tween_callback(_losstuermen)
	else:
		_losstuermen()


func _losstuermen() -> void:
	if zustand == Zustand.TOT:
		return
	liegt = false
	zustand = Zustand.AUFTAUCHEN
	_aufgetaucht()
	entdecken(false)


func _sturm_ende() -> void:
	_sturm_bis = 0.0
	if _sturm_davor.is_empty() or zustand == Zustand.TOT:
		return
	tempo = _sturm_davor.tempo
	gang = _sturm_davor.gang
	agent.max_speed = tempo * 1.3
	_sturm_davor = {}
	if zustand == Zustand.JAGEN and not _ruht:
		_gehen()


## Aus der Partie nehmen, ohne dass es als Kill zählt (z. B. zu weit weg oder festgesteckt).
func zurueckziehen() -> void:
	zustand = Zustand.TOT
	queue_free()


func zerfallen() -> void:
	if ist_tot() and is_instance_valid(_figur):
		_figur.hide()
		queue_free()


## Läuft er in einem schlafenden Bereich (Raumschlaf), sieht ihn niemand: Er wird nicht gezeichnet und seine Animation
## steht. Er läuft aber weiter seinen Weg und kommt an, hört und ruft wie immer; nur den Weg rechnet er seltener neu.
func schlafen(an: bool) -> void:
	if an == schlaeft or zustand == Zustand.TOT or not is_instance_valid(_figur):
		return
	schlaeft = an
	_figur.visible = not an
	if krone: krone.visible = not an
	if _anim:
		_anim.active = not an


func ist_tot() -> bool:
	return zustand == Zustand.TOT


## Steht mit Absicht still: einmal Idle (oder eine andere Stand-Animation) statt im Stand weiterzulaufen.
func _anhalten(stand := "Idle", tempo_faktor := 1.0) -> void:
	agent.velocity = Vector3.ZERO
	if not _ruht:
		_spiele(stand, tempo_faktor)
		_ruht = true


func _gehen() -> void:
	_ruht = false
	if kriecht:
		_spiele("Crawl", clampf(tempo / 0.6, 0.8, 2.0))
		return
	if zustand == Zustand.SUCHEN and not alarmiert:
		_spiele("Walk", clampf(minf(tempo, maxf(tempo * SUCH_TEMPO, 1.0)) / 0.9, 0.7, 1.7))
		return
	match gang:
		Wellen.Gang.SCHLURFEN:
			_spiele("Walk", clampf(tempo / 0.9, 0.7, 1.7))
		Wellen.Gang.TRABEN:
			_spiele("Run", clampf(tempo / 3.4, 0.6, 1.3))
		_:
			_spiele("Run_Arms", clampf(tempo / 3.9, 0.7, 1.3))


func _animation_fertig(name: StringName) -> void:
	if name == &"HitReact" and (zustand == Zustand.JAGEN or (zustand == Zustand.SUCHEN and _umsehen <= 0.0)):
		_steht = false
		_gehen()


func _spiele(name: String, tempo_faktor := 1.0) -> void:
	if kriecht and name != "Crawl" and name != "Death":
		# am Boden gibt es nur Kriechen: Stehen wird zu langsamem, Schlagen zu hastigem Kriechen
		tempo_faktor = 2.2 if name in ["Punch", "Run_Attack", "Jump"] else (0.2 if name.begins_with("Idle") else 1.0)
		name = "Crawl"
	if _anim and _anim.has_animation(name):
		_anim.play(name, 0.2, tempo_faktor)


func _rufen(strom: AudioStream, lautstaerke: float) -> void:
	if strom == null:
		return
	_stimme.stream = strom
	_stimme.volume_db = lautstaerke
	_stimme.pitch_scale = randf_range(0.85, 1.12)
	_stimme.play()


## Sekunden, die er schon nicht vorankommt (Spielzeit; für die Regie).
func steckt() -> float:
	return _uhr - steckt_seit


## Eigene Spielzeit: steht in der Pause, damit danach niemand als festgesteckt gilt.
func _jetzt() -> float:
	return _uhr
