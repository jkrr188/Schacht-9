class_name Spieler
extends CharacterBody3D
## Ich-Perspektive: Gehen, Sprinten, Rutschen (aus dem Sprint ducken), Ducken, Springen (mit Kojotenzeit und
## Sprungpuffer), Umsehen, Kopfwippen. Rückstoß der Kamera als Feder mit Erholung: Was man beim Dauerfeuer nicht
## selbst nach unten zieht, holt der Blick nach dem Feuern zum Teil zurück. Erschütterung bei Schlägen und harten
## Landungen, Hitstop bei Kills (Trefferpause), Sichtfeld weiter beim Sprinten und Rutschen.
## Die Waffenhaltung (Schwanken, Lehnen, Atmen, Landen) rechnet Haltung, die Waffe übernimmt sie.
## Dazu Leben (heilt nach kurzer Ruhe), Tod und die Benutzen-Taste E für Kaufpunkte.
## Tarnung: Der Lichtmesser schätzt, wie hell es am Spieler ist; daraus, aus Ducken und Tempo wird die Sichtbarkeit.
## Schritte machen Lärm (geduckt keinen), auf den Zombies hören.
## Nahkampf auf V (waffen/nahkampf.gd) hängt wie das Arsenal an der Kamera; die Waffe in der Hand geht dabei aus dem Bild.

signal verletzt(menge: float, von: Vector3)
signal gestorben
signal waffe_gewechselt(waffe: Waffe)

const TEMPO_GEHEN := 4.5
const TEMPO_SPRINT := 7.0
const TEMPO_DUCKEN := 2.5
const TEMPO_ZIELEN := 3.0
const BESCHLEUNIGUNG := 11.0
const BREMSEN := 13.0
const LUFTSTEUERUNG := 2.5
const SPRUNG := 4.6
const KOPF_STEHEN := 1.62
const KOPF_DUCKEN := 1.0
const KOPF_RUTSCHEN := 0.82
const KOJOTENZEIT := 0.12      ## so lange nach dem Verlassen einer Kante darf man noch springen
const SPRUNG_PUFFER := 0.12    ## so früh vor der Landung gedrückt, springt man beim Aufsetzen
const ERHOLUNG_PAUSE := 0.14   ## nach dieser Feuerpause holt der Blick den Rückstoß zurück
const ERHOLUNG_ANTEIL := 0.7   ## Teil des bleibenden Rückstoßes, der zurückgeholt wird
const ERHOLUNG_TEMPO := 7.0    ## 1/s
const RUECKSTOSS_ROLLEN := 0.35   ## Grad Rollen der Kamera je Grad Rückstoß nach oben
const ZITTERN_MAX := Vector3(2.4, 2.4, 3.2)   ## Grad bei voller Erschütterung (Nick, Gier, Rollen)
const EBENE_SPERRE := 16       ## unsichtbare Sperren nur für den Spieler (Schüsse und Zombies gehen hindurch)
const ANTEIL_BLEIBT := 0.35   ## Teil des Rückstoßes, der die Blickrichtung dauerhaft hebt
const BLICK_WINKEL := 0.55    ## Kaufpunkt gilt als „im Blick“ ab diesem Skalarprodukt (etwa 57°)

@export var start_waffe: WaffenDaten

var kopf: Node3D
var kamera: Camera3D
var optik: Optik                  ## Linse der Helmkamera (nur mit Forward+, sonst null)
var waffe: Waffe                  ## die Waffe in der Hand (aus dem Arsenal)
var arsenal: Arsenal              ## alle getragenen Waffen (höchstens zwei)
var nahkampf: Nahkampf            ## Nahkampfwaffe auf V (immer dabei, ab Start das gewählte Stück)
var schritt_phase := 0.0
var anzug := Anzug.new()
var nachlade_faktor := 1.0
var kopfschuss_faktor := 1.0     ## Skilltree (Ruhige Hand)
var schaden_faktor := 1.0        ## Skilltree (Glaskanone): mal jedem Schuss
var sprint_faktor := 1.0         ## Skilltree (Lange Beine)
var block_tempo := 1.0           ## Armschild offen: so viel langsamer (Anzugtechnik)
var arme_weg := 0.0              ## Armschau im Anzuggerüst, Spieltisch: so weit ist die Waffe unten (0..1), solange schießt, schlägt und wirft man nicht
var streu_faktor := 1.0          ## … und so viel mehr streut die Waffe
var tempo_faktor := 1.0          ## Stellschraube von außen: mal jedem Tempo (Wasser der Grube)
var ueber_tempo := 1.0           ## Überladung (Mark V): gleicht die Zeitlupe aus, unabhängig vom Wasser
var block_streu := 1.0           ## Armschild offen: so viel mehr streut die Waffe (getrennt von den Implantaten)
var nahkampf_faktor := 1.0       ## Schicht (Hauer, Scharfer Schliff): mal jedem Schlag
var durchschlag_bonus := 0       ## Schicht (Stahlmantel): so viele Zombies mehr durchschlägt jede Kugel
var sicht_faktor := 1.0          ## Schicht (Rußgesicht): mal der Sichtbarkeit …
var sicht_geduckt := 1.0         ## … und geduckt noch einmal
var marke := ""                  ## Marke von der Markentafel (schicht/marken.gd), "" = keine
var schub_bis := -1.0            ## Notfallinjektor: bis zu dieser Spielzeit (tarnung.uhr) schneller
var _letzter_treffer := -100.0   ## Spielzeit des letzten Schlags (Panzerplatte)
var nacht: Langnacht
var phantom_bis := 0.0
var drusen_extra := 0            ## Implantat Wünschelrute: so viele Rohkristalle mehr je gebrochener Druse
var drusen_laerm := 1.0          ## … und mal so viel Lärm beim Brechen
var gesundheit := Gesundheit.new()
var granaten := Granaten.new()   ## Handgranaten (G) und Resonanzkerne (Q) am Gürtel
var haltung := Haltung.new()      ## Waffenhaltung (Waffe._bewegung)
var rutschen := Rutschen.new()
var tarnung := Tarnung.new()
var lichtmesser: Lichtmesser
var eigenlicht := 0.0             ## Licht, das der Spieler selbst trägt und das Zombies sehen (Kopflampe)
var kopflampe: Kopflampe          ## Lampe am Helm: im Bunker jeder vom Start weg (stufe > 0 = mit Anzugmodul), sonst null
var prallschild: Prallschild      ## Prallschild im Bild (entsteht beim ersten Laden)
var technik: Anzugtechnik         ## Mark II bis V (spieler/anzugtechnik.gd): baut je Stufe ihre Technik an
var duesen: Schubduesen           ## Schubdüsen (Mark II), sonst null
var unverwundbar_bis := -1.0      ## Stellschraube: bis zu dieser Spielzeit trifft kein Schlag (Ausweichsprung)
var tot := false
## Kaufpunkt, auf den der Spieler gerade schaut und der nah genug ist (oder null)
var kaufpunkt: Kaufpunkt
var platz: Platz                  ## Platz auf einem Fahrzeug (fahrzeuge/platz.gd): steht fest darauf und fährt mit

var _blick := Vector2.ZERO        ## x = Gier (Grad), y = Nick (Grad)
var _kamera_feder := Feder.new(160.0, 18.0)   ## Rückstoß und Stöße der Kamera (Grad: Nick, Gier, Rollen)
var _rueckzug := Vector2.ZERO     ## bleibender Rückstoß, den der Blick nach dem Feuern zurückholt (Grad)
var _seit_rueckstoss := 10.0
var _trauma := 0.0                ## Erschütterung 0..1, wirkt im Quadrat
var _zitter_zeit := 0.0
var _blick_dreh := Vector2.ZERO   ## Blickdrehung seit dem letzten Bild (für die Waffenhaltung)
var _boden_zeit := 0.0            ## Zeit seit dem letzten Bodenkontakt
var _sprung_wunsch := 0.0
var _duckt := false
var _form: CapsuleShape3D
var _schwerkraft: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _landung := 0.0
var _war_am_boden := true
var _kopf_hoehe := KOPF_STEHEN
var _schritt_nr := 0
var _geraeusch: AudioStreamPlayer
var _schritte: AudioStreamPlayer
var _messen := 0.0
var _kauf_suche := 0.0
var _wurf_pause := 0.0
var _pad_voll := 0.0              ## so lange liegt der rechte Stick schon waagerecht am Anschlag (Gamepad.blick)
var _sprint_fest := false         ## Gamepad: L3 rastet den Sprint ein, bis man langsamer wird oder sich duckt


func _ready() -> void:
	Steuerung.fangen()
	collision_layer = 2
	collision_mask = 1 | 8 | EBENE_SPERRE
	floor_snap_length = 0.3
	_form = CapsuleShape3D.new()
	_form.radius = 0.38
	_form.height = 1.8
	var huelle := CollisionShape3D.new()
	huelle.shape = _form
	huelle.position.y = 0.9
	add_child(huelle)
	# Der Kopf folgt dem (interpolierten) Körper selbst und dreht sofort mit der Maus:
	# weich bei jeder Bildrate und ohne Eingabeverzögerung durch die Physik-Interpolation.
	kopf = Node3D.new()
	kopf.top_level = true
	kopf.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(kopf)
	kopf.global_position = global_position + Vector3(0, KOPF_STEHEN, 0)
	kamera = Camera3D.new()
	kamera.fov = Waffe.FOV_HUEFTE
	kamera.near = 0.02
	kamera.far = 300.0
	kamera.current = true
	if Optik.moeglich():
		# Bild der Helmkamera: Linse als Schritt der Grafikkarte, gestellt von ui/linse.gd (die Belichtungsautomatik
		# bekommt die Kamera von der Map: Sie muss zu deren Licht passen, siehe Bunker und Lichtstimmung.automatik)
		optik = Optik.new()
		var schritte := Compositor.new()
		schritte.compositor_effects = [optik]
		kamera.compositor = schritte
	kopf.add_child(kamera)
	_blick = Vector2(rotation_degrees.y, 0.0)
	rotation = Vector3.ZERO
	arsenal = Arsenal.new()
	kamera.add_child(arsenal)
	arsenal.einrichten(self, kamera)
	arsenal.gewechselt.connect(func(w: Waffe):
		waffe = w
		if not w.getroffen.is_connected(_getroffen):
			w.getroffen.connect(_getroffen)
		waffe_gewechselt.emit(w))
	if start_waffe:
		Steuerung.ausruesten(arsenal.geben(start_waffe, false))   # freier Modus: Aufsätze und Resonanz aus dem Editor
	nahkampf = Nahkampf.new()
	kamera.add_child(nahkampf)
	nahkampf.einrichten(self, kamera, Steuerung.nahkampf_start())
	var vorrat := Granaten.fuer_start(Steuerung.frei and Steuerung.modus != Steuerung.RUN)   # freier Modus: Gürtel voll
	granaten.hand = vorrat.hand
	granaten.kerne = vorrat.kerne
	_geraeusch = AudioStreamPlayer.new()
	_geraeusch.max_polyphony = 3
	add_child(_geraeusch)
	_schritte = AudioStreamPlayer.new()
	add_child(_schritte)
	lichtmesser = Lichtmesser.new()
	add_child(lichtmesser)
	anzug.schild_geladen.connect(_schild_geladen)
	technik = Anzugtechnik.new().einrichten(self)
	add_child(technik)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Steuerung.ist_gefangen() and not tot:
		var e := Steuerung.empfindlichkeit * zielruhe()
		var hoch: float = event.relative.y if Steuerung.blick_umkehren else -event.relative.y
		blick_drehen(Vector2(event.relative.x, hoch) * e * 57.2958)


## So viel ruhiger läuft der Blick gerade (Maus und Gamepad): beim Zielen um den Faktor aus den Einstellungen, mit einer
## vergrößernden Optik im selben Verhältnis langsamer, wie das Bild größer wird.
func zielruhe() -> float:
	var zielt := waffe.zielen if waffe else 0.0
	var f := lerpf(1.0, Steuerung.visier_faktor, zielt)
	if waffe and waffe.werte.fov_visier < Waffe.FOV_VISIER:
		f *= lerpf(1.0, tan(deg_to_rad(waffe.werte.fov_visier) / 2.0) / tan(deg_to_rad(Waffe.FOV_VISIER) / 2.0), zielt)
	return f


## Umsehen mit dem rechten Stick (kern/gamepad.gd): Tempo aus den Einstellungen, beim Zielen ruhiger wie die Maus,
## über einem Gegner etwas langsamer (Zielhilfe, abschaltbar).
func _pad_blick(delta: float) -> void:
	var stick := Input.get_vector("blick_links", "blick_rechts", "blick_hoch", "blick_runter") if Steuerung.ist_gefangen() and not tot else Vector2.ZERO
	if stick == Vector2.ZERO:
		_pad_voll = 0.0
		return
	_pad_voll = _pad_voll + delta if absf(stick.x) > 0.95 else 0.0
	var faktor := Steuerung.pad_stufe * zielruhe()
	if Steuerung.zielhilfe and Steuerung.pad_aktiv:
		faktor *= Gamepad.zielhilfe(kamera.global_position, -kamera.global_basis.z, get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE))
	blick_drehen(Gamepad.blick(stick, _pad_voll, Steuerung.blick_umkehren) * faktor * delta)


## Blick um dreh Grad drehen (x = nach rechts, y = nach oben).
func blick_drehen(dreh: Vector2) -> void:
	_blick.x -= dreh.x
	_blick.y = clampf(_blick.y + dreh.y, -88.0, 88.0)
	_blick_dreh += dreh
	# Wer den Rückstoß selbst nach unten zieht, bekommt ihn nicht noch einmal zurückgeholt
	if dreh.y < 0.0:
		_rueckzug.y = maxf(_rueckzug.y + dreh.y, 0.0)
	_rueckzug.x = move_toward(_rueckzug.x, 0.0, absf(dreh.x))


var _lehnen := 0.0


func _lehnen_pruefen(delta: float) -> void:
	var ziel := 0.0
	if platz == null and not tot and waffe and waffe.zielen > 0.5 and Steuerung.ist_gefangen():
		ziel = Input.get_axis("lehne_l", "lehne_r") * waffe.zielen
	_lehnen = move_toward(_lehnen, ziel, delta * 6.5)
	if not is_zero_approx(_lehnen):
		var start := global_position + Vector3.UP * _kopf_hoehe
		var ende := start + kopf.global_basis.x * signf(_lehnen) * 0.43
		var strahl := PhysicsRayQueryParameters3D.create(start, ende, 1, [get_rid()])
		var kontakt := get_world_3d().direct_space_state.intersect_ray(strahl)
		if not kontakt.is_empty():
			_lehnen = signf(_lehnen) * minf(absf(_lehnen), maxf(0, start.distance_to(kontakt.position) - 0.11) / 0.32)


func _physics_process(delta: float) -> void:
	_lehnen_pruefen(delta)
	tarnung.uhr += delta
	if platz != null:
		_mitfahren(delta)
		return
	var steuert := Steuerung.ist_gefangen() and not tot
	var eingabe := Input.get_vector("links", "rechts", "vor", "zurueck") if steuert else Vector2.ZERO
	# Gamepad: Sprint einrasten (Stick gedrückt halten und zugleich laufen ist unbequem); löst sich, wenn man langsamer wird
	if steuert and Steuerung.pad_aktiv and Input.is_action_just_pressed("sprinten"):
		_sprint_fest = true
	elif eingabe.y > -0.5 or not steuert:
		_sprint_fest = false
	# aus dem Sprint ducken startet das Rutschen; Loslassen beendet es (man steht wieder auf)
	var lief := sprintet_mit(eingabe)
	var ducken := Input.is_action_pressed("ducken") and steuert
	if lief and steuert and Input.is_action_just_pressed("ducken"):
		rutschen_starten()
		_sprint_fest = false
	if rutschen.aktiv and ((steuert and not ducken) or _boden_zeit > 0.15 or tot):
		rutschen.beenden()
	_duckt = ducken or rutschen.aktiv
	var richtung := (Basis(Vector3.UP, deg_to_rad(_blick.x)) * Vector3(eingabe.x, 0, eingabe.y)).normalized()
	var ziel_tempo := TEMPO_GEHEN
	if _duckt:
		ziel_tempo = TEMPO_DUCKEN
	elif sprintet_mit(eingabe):
		ziel_tempo = TEMPO_SPRINT * sprint_faktor * (Anzug.SCHUB if tarnung.uhr < schub_bis else 1.0)
	elif waffe and waffe.zielen > 0.5:
		ziel_tempo = TEMPO_ZIELEN
	var ziel := richtung * ziel_tempo * tempo_faktor * block_tempo * ueber_tempo
	var horizontal := Vector3(velocity.x, 0, velocity.z)
	var rutsch := rutschen.tick(delta, richtung)
	if rutschen.aktiv:
		horizontal = rutsch
	else:
		_duckt = ducken   # Rutschen ist gerade zu Ende gegangen: wieder stehen, wenn Ducken nicht gehalten wird
		var rate := (BESCHLEUNIGUNG if richtung != Vector3.ZERO else BREMSEN) if is_on_floor() else LUFTSTEUERUNG
		horizontal = horizontal.lerp(ziel, 1.0 - exp(-rate * delta))
	if duesen:
		horizontal = duesen.tick(delta, eingabe, steuert, _blick.x, horizontal)   # Schubdüsen: der Schub bestimmt das Tempo
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	_boden_zeit = 0.0 if is_on_floor() else _boden_zeit + delta
	if steuert and Input.is_action_just_pressed("springen"):
		_sprung_wunsch = SPRUNG_PUFFER
	else:
		_sprung_wunsch = maxf(_sprung_wunsch - delta, 0.0)
	if _sprung_wunsch > 0.0 and steuert and kann_springen():
		springen()
	elif not is_on_floor():
		velocity.y -= _schwerkraft * delta
	var fall := velocity.y
	move_and_slide()
	if rutschen.aktiv and horizontal_tempo() < Rutschen.ENDE_TEMPO * 0.5:
		rutschen.beenden()   # gegen eine Wand gerutscht
	if is_on_floor() and not _war_am_boden:
		_landung = clampf(-fall / 8.0, 0.0, 1.0)
		haltung.landen(_landung)
		if duesen:
			duesen.gelandet(fall)
		if fall < -7.5:
			erschuettern(0.15 + clampf((-fall - 7.5) / 10.0, 0.0, 0.45))
		if fall < -4.0:
			Tarnung.laerm(get_tree(), global_position, Tarnung.LAERM_LANDUNG * _trittlautstaerke())
	_war_am_boden = is_on_floor()
	_form.height = move_toward(_form.height, 1.2 if _duckt else 1.8, delta * (9.0 if rutschen.aktiv else 4.0))
	get_child(0).position.y = _form.height / 2.0
	var tempo := horizontal_tempo()
	if is_on_floor() and tempo > 0.3:
		schritt_phase += delta * tempo * 1.9
		var nr := int(schritt_phase / PI)
		if nr != _schritt_nr:
			_schritt_nr = nr
			if not _duckt:
				var rennt := tempo >= TEMPO_SPRINT * 0.8
				_spiele(Klang.schritt(), -15.0 if rennt else -20.0, randf_range(0.9, 1.1), _schritte)
				Tarnung.laerm(get_tree(), global_position, (Tarnung.LAERM_SPRINT if rennt else Tarnung.LAERM_GEHEN) * _trittlautstaerke())


func _process(delta: float) -> void:
	_pad_blick(delta)
	if not tot:
		gesundheit.tick(delta)
		var benutzen := Input.is_action_just_pressed("benutzen") and Steuerung.ist_gefangen()
		_kauf_suche -= delta
		if benutzen or _kauf_suche <= 0.0:
			_kaufpunkt_suchen()
			_kauf_suche = 0.05
		_messen -= delta
		if _messen <= 0.0:
			_messen = Lichtmesser.TAKT
			tarnung_messen()
		if kaufpunkt and benutzen:
			if not kaufpunkt.benutzen(self):
				_spiele(Klang.absage(), -8.0)
		_wurf_pause -= delta
		if Steuerung.ist_gefangen() and arme_weg <= 0.0:   # Arme anderweitig beschäftigt (Armschau, Spieltisch): kein Wurf
			if Input.is_action_just_pressed("granate"):
				granate_werfen("hand")
			elif Input.is_action_just_pressed("kern"):
				granate_werfen("kern")
	var stoss := _kamera_feder.tick(delta)
	_rueckstoss_erholen(delta)
	var zittern := _zittern(delta)
	_landung = move_toward(_landung, 0.0, delta * 4.0)
	var rutsch := rutschen.anteil()
	var hoehe := 0.35 if tot else (KOPF_RUTSCHEN if rutschen.aktiv else (KOPF_DUCKEN if _duckt else KOPF_STEHEN))
	if platz != null and platz.kopf >= 0.0 and not tot:
		hoehe = platz.kopf
	var zielt := waffe.zielen if waffe else 0.0
	var wipp := clampf(horizontal_tempo() / TEMPO_GEHEN, 0.0, 1.6) * lerpf(1.0, 0.25, zielt) * (1.0 - rutsch) if am_boden() else 0.0
	_kopf_hoehe = lerpf(_kopf_hoehe, hoehe, 1.0 - exp(-delta * (2.5 if tot else (16.0 if rutschen.aktiv else 12.0))))
	var fuesse := get_global_transform_interpolated().origin
	kopf.global_position = fuesse + Vector3(0, _kopf_hoehe - absf(sin(schritt_phase)) * 0.009 * wipp - ease(_landung, 0.5) * 0.032, 0)
	kopf.rotation_degrees = Vector3(_blick.y + stoss.x + zittern.x, _blick.x + stoss.y + zittern.y, 0.0)
	kamera.position.x = 0.32 * _lehnen
	# Die Horizontale bleibt beim Laufen stabil. Nur bewusstes Lehnen kippt die Sicht.
	kamera.rotation_degrees.z = -9.0 * _lehnen + stoss.z + zittern.z + (_todes_neigung if tot else 0.0)
	# Waffenhaltung und Sichtfeld folgen der Bewegung
	var lokal := Basis(Vector3.UP, deg_to_rad(_blick.x)).inverse() * Vector3(velocity.x, 0.0, velocity.z)
	if Einstellungen.helmkamera == Einstellungen.KAMERA_BODYCAM and not tot and platz == null:
		_bodycam_federn(delta, lokal.x, wipp, zielt)
	haltung.tick(delta, _blick_dreh, lokal, am_boden(), zielt, 1.0 if sprintet() else 0.0, rutsch, schritt_phase)
	_blick_dreh = Vector2.ZERO


## Nur in der Stufe „Bodycam“: Die Kamera sitzt am Gurt und federt mit. Sie wippt mit den Schritten, kippt beim seitlichen
## Gehen und schwingt nach schnellen Drehungen nach; beim Zielen kaum. In der Stufe „Helmkamera“ bleibt die Sicht ruhig.
func _bodycam_federn(delta: float, seitlich: float, wipp: float, zielt: float) -> void:
	var ruhe := 1.0 - 0.8 * zielt
	var soll := clampf(-seitlich * 0.28, -1.8, 1.8) + clampf(_blick_dreh.x / maxf(delta, 0.001) * 0.011, -2.6, 2.6)
	_gurt = lerpf(_gurt, soll, 1.0 - exp(-7.0 * delta))
	_atem += delta
	kamera.rotation_degrees.z += (_gurt + sin(schritt_phase) * 0.7 * wipp) * ruhe
	kopf.rotation_degrees.x += (sin(schritt_phase * 2.0) * 0.32 * wipp + sin(_atem * 1.35) * 0.16) * ruhe
	kopf.rotation_degrees.y += (sin(schritt_phase) * 0.28 * wipp + sin(_atem * 0.8 + 1.0) * 0.12) * ruhe
	kopf.global_position.y -= absf(sin(schritt_phase)) * 0.022 * wipp * ruhe


var _todes_neigung := 0.0
var _gurt := 0.0                  ## Kippen der Bodycam (Grad)
var _atem := 0.0


## Licht an Hüfte und Kopf messen und daraus die Sichtbarkeit für die Zombies bestimmen.
func tarnung_messen() -> void:
	var huefte := global_position + Vector3(0, 0.5, 0)
	var augen := kopf.global_position if kopf else global_position + Vector3(0, KOPF_STEHEN, 0)
	tarnung.umgebungslicht = lichtmesser.messen([huefte, augen])
	tarnung.aktualisieren(tarnung.umgebungslicht + eigenlicht, _duckt and not rutschen.aktiv, horizontal_tempo())
	tarnung.sichtbarkeit *= sicht_faktor * (sicht_geduckt if tarnung.duckt else 1.0)
	if phantom_bis > tarnung.uhr or (platz != null and platz.verbirgt):
		tarnung.sichtbarkeit = 0.0


## Wirft eine Handgranate ("hand") oder einen Resonanzkern ("kern"); null, wenn keine da ist oder gerade geworfen wurde.
func granate_werfen(art: String) -> Granate:
	if tot or _wurf_pause > 0.0 or (nahkampf and nahkampf.art() != ""):
		return null
	if not granaten.nehmen(art):
		_spiele(Klang.absage(), -10.0)
		return null
	_wurf_pause = Granate.PAUSE
	haltung.stoss(0.6)
	_kamera_feder.versetzen(Vector3(-1.4, 0.8, 1.2))
	return Granate.werfen(self, art)


## Schlag eines Zombies. von = Ort des Angreifers (für die Richtungsanzeige im HUD).
func schaden_nehmen(menge: float, von: Vector3) -> void:
	if tot or menge <= 0.0 or tarnung.uhr < unverwundbar_bis:
		return
	# Armschild, perfekter Block: nichts kommt durch, keine Ladung des Prallschilds geht drauf
	var armschild: Armschild = technik.schild if technik else null
	if armschild and armschild.perfekt(von):
		return
	# Prallschild: fängt den Schlag ganz ab und stößt den Schlagenden zurück
	if anzug.schild_faengt(tarnung.uhr, von):
		_abgeprallt(von)
		return
	# Armschild offen: Schläge von vorn kommen nur zum Teil durch
	if armschild:
		menge = armschild.faengt(menge, von)
	# Panzerplatte: nach einer Weile Ruhe fängt sie den ersten Schlag zum Teil ab
	if anzug.hat("panzerplatte") and tarnung.uhr - _letzter_treffer >= anzug.platte_ruhe():
		menge *= 1.0 - anzug.platte_anteil()
		anzug.platte_faengt.emit()
		if anzug.stufe("panzerplatte") >= Anzug.AUSBAU_MAX:
			anzug.splittert.emit(von)   # Kristallpanzer: Splitter auf alle ringsum (Modulausbau)
	_letzter_treffer = tarnung.uhr
	var toedlich := gesundheit.schaden(menge)
	# Kopf ruckt vom Schlag weg, das Bild bebt, die Waffe wird zur Seite gestoßen
	var seite := clampf((Basis(Vector3.UP, deg_to_rad(_blick.x)).inverse() * (von - global_position)).x, -1.0, 1.0)
	_kamera_feder.versetzen(Vector3(randf_range(0.55, 1.0), randf_range(-0.5, 0.5), -seite * 0.35))
	erschuettern(clampf(0.1 + menge / 240.0, 0.0, 0.28))
	haltung.stoss(-seite)
	_spiele(Klang.spieler_treffer(), -4.0, randf_range(0.9, 1.05))
	verletzt.emit(menge, von)
	if toedlich:
		if nacht and nacht.retten():
			return
		if anzug.injektor_bereit:
			anzug.injektor_bereit = false
			gesundheit.tot = false
			var serum := clampi(anzug.stufe("injektor"), 1, Anzug.AUSBAU_MAX)
			anzug.injektor_kills = 0
			gesundheit.heilen(gesundheit.maximum * Anzug.SERUM_HEILUNG[serum])
			schub_bis = maxf(schub_bis, tarnung.uhr + Anzug.SERUM_DAUER[serum])
			anzug.injiziert.emit()
			Steuerung.melden("Notfallinjektor verbraucht")
		else:
			sterben()


## Der Prallschild hat einen Schlag abgefangen: Der Blick zuckt nur leicht, der nächste Zombie am Ort des Schlags
## (Zombie oder Riese) wird zurückgestoßen. Bild und Klang macht Prallschild.
func _abgeprallt(von: Vector3) -> void:
	var seite := clampf((Basis(Vector3.UP, deg_to_rad(_blick.x)).inverse() * (von - global_position)).x, -1.0, 1.0)
	_kamera_feder.versetzen(Vector3(randf_range(0.8, 1.4), randf_range(-1.0, 1.0), -seite * 1.2))
	erschuettern(0.12)
	var bester: Zombie = null
	var abstand := 1.2
	for z in get_tree().get_nodes_in_group(Tarnung.GRUPPE_HOERER):
		var zombie := z as Zombie
		if zombie == null or zombie.ist_tot():
			continue
		var d := zombie.global_position.distance_to(von)
		if d < abstand:
			abstand = d
			bester = zombie
	if bester:
		bester.stossen(bester.global_position - global_position, Anzug.SCHILD_STOSS)


## Grubenlampe (Bunker, vom Start weg): die einfache Lampe am Helm, ohne Akku. Wer schon eine trägt (Geisterschicht),
## behält seine. Die erste Schichtmarke macht sie voll (Kopflampe.voll_machen), das Anzugmodul „Kopflampe“ stärker.
func grubenlampe_nehmen() -> bool:
	if kopflampe != null and is_instance_valid(kopflampe):
		return false
	kopflampe = Kopflampe.new().einrichten(self)
	kopflampe.mit_akku = false
	kopflampe.einfach = true
	add_child(kopflampe)
	return true


## Kopflampe am Helm anlegen (Anzugmodul): Gibt es schon eine (Geisterschicht), wird sie stärker.
func kopflampe_anlegen() -> void:
	if kopflampe == null or not is_instance_valid(kopflampe):
		kopflampe = Kopflampe.new().einrichten(self)
		kopflampe.mit_akku = false
		add_child(kopflampe)
		Steuerung.melden(Steuerung.tasten_einsetzen(tr("{lampe}: Kopflampe an/aus")))
	kopflampe.aufruesten()


func _schild_geladen() -> void:
	if prallschild == null or not is_instance_valid(prallschild):
		prallschild = Prallschild.new().einrichten(self)
		add_child(prallschild)
	prallschild.laden()


func _trittlautstaerke() -> float:
	return 0.25 if anzug.hat("leisesohlen") else 1.0


func modul_einsetzen(id: String) -> void:
	if not anzug.einsetzen(id):
		return
	match id:
		"panzerplatte":
			gesundheit.maximum += 30.0
			gesundheit.heilen(30.0)
		"handschuh":
			nachlade_faktor *= 0.75
		"kopflampe":
			kopflampe_anlegen()
	Steuerung.melden(tr("%s eingebaut · %d/%d") % [tr(Anzug.MODULE[id][0]), anzug.belegt.size(), anzug.plaetze])


func sterben() -> void:
	if tot:
		return
	tot = true
	gesundheit.tot = true
	gesundheit.wert = 0.0
	kaufpunkt = null
	_todes_neigung = randf_range(-35.0, 35.0)
	if platz != null and is_instance_valid(platz):
		platz.freigeben()
	platz = null
	if waffe:
		waffe.visible = false
	gestorben.emit()


## Sucht den nächsten Kaufpunkt in Reichweite, auf den die Kamera ungefähr zeigt.
## Auf einem Platz (Grubenbahn, Gondel): Der Spieler steht fest darauf und fährt mit. Gehen, Springen und Ducken ruhen;
## das Fahrzeug liest die Tasten selbst (Fahrhebel, Platz wechseln, absteigen).
func _mitfahren(delta: float) -> void:
	if not is_instance_valid(platz) or platz.spieler != self:
		platz = null
		return
	if rutschen.aktiv:
		rutschen.beenden()
	_duckt = false
	_sprint_fest = false
	_sprung_wunsch = 0.0
	velocity = Vector3.ZERO
	global_position = platz.fuss(delta)
	_blick.x += platz.gier_schritt()
	_boden_zeit = 0.0
	_war_am_boden = true
	_form.height = move_toward(_form.height, 1.8, delta * 4.0)
	get_child(0).position.y = _form.height / 2.0


## Steht der Spieler (auf dem Boden oder auf einem Platz)? Für Waffenhaltung und Streuung.
func am_boden() -> bool:
	return platz != null or is_on_floor()


func _kaufpunkt_suchen() -> void:
	kaufpunkt = null
	if platz and platz.ohne_kaufpunkte:
		return
	var auge := kamera.global_position
	var blick := -kamera.global_basis.z
	var bester := -1.0
	for k in get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE):
		var p := k as Kaufpunkt
		if not p.aktiv:
			continue
		var weg := p.global_position - auge
		var quadrat := weg.length_squared()
		if quadrat > p.reichweite * p.reichweite:
			continue
		var abstand := sqrt(quadrat)
		var winkel := blick.dot(weg / maxf(abstand, 0.001))
		# nahe Punkte auch mit etwas schrägem Blick, damit man nicht genau zielen muss
		var schwelle := BLICK_WINKEL - 0.25 * (1.0 - abstand / p.reichweite)
		var wert := winkel - abstand * 0.05
		if winkel >= schwelle and wert > bester:
			bester = wert
			kaufpunkt = p


func _spiele(strom: AudioStream, lautstaerke: float, tonhoehe := 1.0, spieler: AudioStreamPlayer = null) -> void:
	var s := spieler if spieler else _geraeusch
	if strom == null or s == null:
		return
	s.stream = strom
	s.volume_db = lautstaerke
	s.pitch_scale = tonhoehe
	s.play()


## Wird von der Waffe pro Schuss aufgerufen (Grad, x = seitlich, y = hoch). Ein Teil hebt den Blick (davon holt
## der Blick nach dem Feuern ERHOLUNG_ANTEIL zurück), der Rest ist ein Kick der Kamerafeder mit etwas Rollen.
func rueckstoss_geben(kick: Vector2) -> void:
	var bleibt := kick * ANTEIL_BLEIBT
	_blick.y = clampf(_blick.y + bleibt.y, -88.0, 88.0)
	_blick.x -= bleibt.x
	_rueckzug += bleibt * ERHOLUNG_ANTEIL
	_seit_rueckstoss = 0.0
	var rest := kick * (1.0 - ANTEIL_BLEIBT)
	_kamera_feder.versetzen(Vector3(rest.y, -rest.x, randf_range(-1.0, 1.0) * kick.y * RUECKSTOSS_ROLLEN))
	_kamera_feder.stoss(Vector3(rest.y * 5.0, 0.0, 0.0))


## Nach einer kurzen Feuerpause wandert der Blick um den gemerkten Rückstoß zurück.
func _rueckstoss_erholen(delta: float) -> void:
	_seit_rueckstoss += delta
	if _seit_rueckstoss < ERHOLUNG_PAUSE or _rueckzug == Vector2.ZERO or tot:
		return
	var schritt := _rueckzug * (1.0 - exp(-ERHOLUNG_TEMPO * delta))
	_blick.y = clampf(_blick.y - schritt.y, -88.0, 88.0)
	_blick.x += schritt.x
	_rueckzug -= schritt
	if _rueckzug.length() < 0.01:
		_rueckzug = Vector2.ZERO


## Kurzer Stoß der Kamera (Grad: Nick nach oben, Gier nach links, Rollen), z. B. beim Ausholen und Treffen im Nahkampf.
func kamera_stoss(grad: Vector3) -> void:
	_kamera_feder.versetzen(grad)


## Rest des Rückstoßes, den der Blick noch zurückholt (Grad).
func rueckzug() -> Vector2:
	return _rueckzug


## Bild beben lassen (staerke 0..1, addiert sich, klingt in gut einer halben Sekunde ab). Für Schläge, harte
## Landungen und alles Laute in der Nähe (Explosionen, Stampfen).
func erschuettern(staerke: float) -> void:
	_trauma = clampf(_trauma + staerke, 0.0, 1.0)


func erschuetterung() -> float:
	return _trauma


func _zittern(delta: float) -> Vector3:
	if _trauma <= 0.0:
		return Vector3.ZERO
	_trauma = maxf(_trauma - delta * 1.6, 0.0)
	_zitter_zeit += delta
	var t := _zitter_zeit * 22.0
	var welle := Vector3(sin(t) + 0.5 * sin(t * 2.3 + 1.0), sin(t * 1.3 + 2.0) + 0.5 * sin(t * 2.9), sin(t * 0.9 + 4.0) + 0.5 * sin(t * 2.1 + 3.0))
	return welle / 1.5 * ZITTERN_MAX * _trauma * _trauma


## Festes Sichtfeld nach Einstellung, beim Zielen gilt die Optik.
func fov_zusatz() -> float:
	var zielt := waffe.zielen if waffe else 0.0
	return Einstellungen.sichtfeld_versatz() * (1.0 - zielt) + (technik.fov() if technik else 0.0) \
		+ (platz.sichtfeld if platz != null and is_instance_valid(platz) else 0.0)


## Treffermeldung der Waffe in der Hand: Kills halten die Welt kurz an.
func _getroffen(art: int) -> void:
	if art == Waffe.KILL and technik and technik.ueber:
		technik.ueber.kill()   # Überladung (Mark V) lädt mit jedem Kill
	if art == Waffe.KILL:
		anzug.kill()   # Injektor ab Stufe 2 lädt sich mit Kills wieder
	if art == Waffe.KILL and not tot:
		Trefferpause.ausloesen(get_tree())
		_kamera_feder.stoss(Vector3(6.0, 0.0, randf_range(-1.0, 1.0) * 10.0))


func kann_springen() -> bool:
	return not tot and _boden_zeit <= KOJOTENZEIT and (not _duckt or rutschen.aktiv) and velocity.y <= 0.5


## Absprung; aus dem Rutschen bleibt der Schwung erhalten.
func springen() -> void:
	velocity.y = SPRUNG
	_sprung_wunsch = 0.0
	_boden_zeit = KOJOTENZEIT + 1.0
	if rutschen.aktiv:
		rutschen.beenden()
		_duckt = false
	haltung.springen()


## Rutschen aus vollem Lauf starten (sonst false). Für Tests auch direkt aufrufbar.
func rutschen_starten() -> bool:
	if tot or not is_on_floor() or horizontal_tempo() < TEMPO_GEHEN * 0.8:
		return false
	if not rutschen.starten(Vector3(velocity.x, 0.0, velocity.z), horizontal_tempo(), sprint_faktor):
		return false
	_duckt = true
	velocity.x = rutschen.richtung.x * rutschen.tempo
	velocity.z = rutschen.richtung.z * rutschen.tempo
	_spiele(Klang.hieb(), -10.0, randf_range(0.7, 0.8))
	_spiele(Klang.schritt(), -11.0, 0.65, _schritte)
	Tarnung.laerm(get_tree(), global_position, Tarnung.LAERM_SPRINT * _trittlautstaerke())
	erschuettern(0.12)
	return true


func rutscht() -> bool:
	return rutschen.aktiv


func sprintet() -> bool:
	if tot:
		return false
	var eingabe := Input.get_vector("links", "rechts", "vor", "zurueck") if Steuerung.ist_gefangen() else Vector2.ZERO
	return sprintet_mit(eingabe) and horizontal_tempo() > TEMPO_GEHEN * 0.8


func sprintet_mit(eingabe: Vector2) -> bool:
	return (Input.is_action_pressed("sprinten") or _sprint_fest) and eingabe.y < -0.5 and not _duckt and is_on_floor()


## Steht etwas zum Benutzen in Reichweite und wurde gerade gedrückt? Dann lädt derselbe Knopf nicht nach (Gamepad: X).
func benutzt_gerade() -> bool:
	return kaufpunkt != null and Input.is_action_just_pressed("benutzen")


func horizontal_tempo() -> float:
	return Vector2(velocity.x, velocity.z).length()
