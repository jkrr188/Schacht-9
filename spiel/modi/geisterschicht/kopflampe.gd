class_name Kopflampe
extends Node3D
## Kopflampe der Geisterschicht: sitzt am Helm knapp über den Augen und folgt dem Blick mit etwas Nachlauf, ihr Kegel
## steht im Staub der Luft. Aktion „lampe“ (ab Werk T, am Gamepad Steuerkreuz ↑) schaltet sie, halten dreht den Dynamo: Das lädt den Akku, surrt aber, und
## das hören Zombies. Der Akku hält gut zwei Minuten; unter gut einem Fünftel wird das Licht trüb und zuckt.
## Zombies sehen das Licht: Mit brennender Lampe ist man auch im Dunkeln weithin zu sehen (Spieler.eigenlicht).
## Kommt ein Zombie nah, zuckt die Lampe – eine Warnung, wenn man ihn nicht sieht (Geisterschicht.flacker_rate).
## Leuchtet nur den eigenen Bereich und die Nachbarn aus (Geisterschicht.lampen_ebenen); Schatten wie die Lampen der Map.
## Mit Schatten wirft sie das Bild ihres alten Reflektors (KEGEL_BILD: heller Fleck, Hof, breiter schwacher Saum), ohne
## (Stufe „Leistung“, dort kann Godot kein Bild werfen) einen schlichten engeren Kegel. Was sie trifft, wirft Licht zurück
## in den Raum (rueck): Dicht vor einer Wand wird es ringsum heller.
## Hängt am Spieler, damit der Lichtmesser sie nicht als fremde Lampe zählt; die Werte rechnet Geisterschicht.
## Auch als Anzugmodul (Anzugstation, Spieler.kopflampe_anlegen): Dann hat sie keinen Akku (mit_akku = false), schaltet nur,
## und ihr Licht verrät einen trotzdem. Das Modul macht eine Lampe der Geisterschicht stärker (aufruesten: heller, weiter,
## breiter, halber Verbrauch). Beim Schalten greift die linke Hand an den Helm (Anzug.helmgriff, Haende).

signal geschaltet(an: bool)

const HALTEN := 0.3                ## so lange T gedrückt: kurbeln statt schalten
const NACHLAUF := 13.0             ## wie schnell der Kegel dem Blick folgt (1/s)
const VERSATZ := Vector3(-0.1, 0.11, -0.05)  ## Sitz am Helm, vom Auge aus (links: dort greift die linke Hand hin)
const NEIGUNG := 3.0               ## Grad: so weit zeigt sie unter den Blick, damit man den Boden vor sich sieht
const ENERGIE := 7.5
const REICHWEITE := 24.0
const WINKEL := 27.0
const FARBE := Color(1.0, 0.92, 0.78)
const TAKT := 0.25                 ## so oft werden Bereich und nächster Zombie neu bestimmt
## Anzugmodul: so viel stärker brennt die Lampe (Energie, Reichweite, Winkel in Grad) und so viel weniger zehrt sie
const AUFGERUESTET := {"energie": 1.35, "reichweite": 1.3, "winkel": 7.0, "verbrauch": 0.5}
## Grubenlampe (Spieler.grubenlampe_nehmen, vom Start weg am Helm): die einfache Lampe, schwächer und enger, bis man eine
## Schichtmarke nimmt (voll) oder das Anzugmodul einbaut
const GRUBENLAMPE := {"energie": 0.9, "reichweite": 0.85, "winkel": -2.0}
## Kegel mit Bild: So viel weiter ist er offen (der Rand des Bildes ist nur ein schwacher Saum) und so viel mehr Energie
## bekommt er (das Bild schluckt das meiste davon).
const KEGEL_BILD := preload("res://assets/licht/lampenkegel.png")
const KEGEL_WEITER := 1.6
const KEGEL_ENERGIE := 5.0
const STREU := 0.38                ## Licht auf Hände und Waffe (der Kegel selbst trifft sie nicht)
const RUECK_TAKT := 0.05           ## so oft sucht sie, was sie gerade anstrahlt
const RUECK_HELL := 0.018          ## Anteil ihrer Energie, den eine angestrahlte Fläche zurückwirft
const RUECK_WEITE := 7.0           ## so weit reicht dieses Licht

var spieler: Spieler
var akku := Geisterschicht.AKKU_VOLL
var an := true
var mit_akku := true               ## Geisterschicht: Akku und Kurbel; als Anzugmodul im normalen Spiel ohne
var stufe := 0                     ## 1 = mit Anzugmodul (aufruesten)
var einfach := false               ## Grubenlampe: schwächer, bis die erste Marke oder das Anzugmodul sie besser macht
var energie := ENERGIE
var winkel := WINKEL               ## halber Öffnungswinkel, in dem sie wirklich hell ist (Lauernde wachen darin auf)
var fern := Vector2.ONE            ## Ausbau des Moduls (Modulausbau): mal Energie, mal Reichweite
var kurbelt := false
var stoerung := 0.0                ## Sekunden, die die Lampe noch aussetzt (Spuk)
var licht: SpotLight3D
var streu: OmniLight3D             ## schwaches Licht auf Hände und Waffe
var rueck: OmniLight3D             ## Licht, das die angestrahlte Fläche in den Raum zurückwirft
var naechster := INF               ## Abstand des nächsten Zombies (m)
var bereich := -1

var _gedrueckt := -1.0
var _zuck := 0.0
var _zuck_wert := 1.0
var _laerm := 0.0
var _takt := 0.0
var _rueck_takt := 0.0
var _rueck_ziel := Vector3.ZERO
var _rueck_hell := 0.0             ## Anteil 0 … 1 nach dem Abstand der Fläche (weich nachgeführt)
var _rueck_soll := 0.0
var _mit_bild := false
var _surren: AudioStreamPlayer
var _klick: AudioStreamPlayer
var _zufall := RandomNumberGenerator.new()


func einrichten(sp: Spieler) -> Kopflampe:
	spieler = sp
	return self


func _ready() -> void:
	top_level = true
	_zufall.randomize()
	licht = SpotLight3D.new()
	licht.light_color = FARBE
	licht.light_energy = energie
	licht.spot_range = REICHWEITE
	licht.spot_angle = WINKEL
	licht.spot_angle_attenuation = 0.8
	licht.spot_attenuation = 0.9
	licht.light_size = 0.04
	licht.light_specular = 0.6
	licht.light_volumetric_fog_energy = 0.28
	licht.shadow_bias = 0.04
	licht.shadow_normal_bias = 1.2
	licht.shadow_caster_mask = 0xFFFFF & ~(1 | 2)   # Waffe und Effekte vor dem Auge werfen keinen Schatten in den Raum
	licht.shadow_enabled = Steuerung.grafik_stufe <= Grafik.MITTEL
	licht.light_cull_mask = 0xFFFFF & ~2   # nicht auf die Waffe dicht vor dem Auge, die überstrahlt sonst (dafür: streu)
	licht.light_bake_mode = Light3D.BAKE_DISABLED   # ihr Rückwurf kommt von rueck; die Lichtsonden hinkten dem Blick hinterher
	licht.add_to_group(Grafik.GRUPPE_SCHATTEN)
	add_child(licht)
	rueck = OmniLight3D.new()
	rueck.top_level = true
	rueck.light_color = FARBE
	rueck.light_energy = 0.0
	rueck.omni_range = RUECK_WEITE
	rueck.omni_attenuation = 1.1
	rueck.light_specular = 0.0
	rueck.light_volumetric_fog_energy = 0.0
	rueck.light_bake_mode = Light3D.BAKE_DISABLED
	rueck.visible = false
	add_child(rueck)
	streu = OmniLight3D.new()
	streu.light_color = FARBE
	streu.light_energy = STREU
	streu.omni_range = 2.2
	streu.light_specular = 0.2
	streu.light_volumetric_fog_energy = 0.0
	streu.light_cull_mask = 2   # nur Hände und Waffe
	streu.position = Vector3(-0.12, 0.05, -0.25)
	add_child(streu)
	_surren = AudioStreamPlayer.new()
	_surren.stream = Kleinklang.kurbel()
	_surren.volume_db = -14.0
	add_child(_surren)
	_klick = AudioStreamPlayer.new()
	_klick.stream = Kleinklang.knack()
	_klick.volume_db = -12.0
	add_child(_klick)
	_staerke_setzen()
	if spieler:
		_bereich_pruefen()
		_folgen(1.0)


func _process(delta: float) -> void:
	if not is_instance_valid(spieler):
		return
	var taste := Input.is_action_pressed("lampe") and Steuerung.ist_gefangen() and not spieler.tot
	tick(delta, taste)
	_folgen(delta)


## Ein Schritt: Taste auswerten (kurz = schalten, halten = kurbeln), Akku, Flackern, Licht und was die Zombies sehen.
func tick(delta: float, taste: bool) -> void:
	if not mit_akku:
		# ohne Akku nichts zu kurbeln: Drücken schaltet sofort
		if taste and _gedrueckt < 0.0:
			schalten()
		_gedrueckt = 0.0 if taste else -1.0
	elif taste:
		_gedrueckt = maxf(_gedrueckt, 0.0) + delta
		if _gedrueckt >= HALTEN and not kurbelt:
			kurbeln(true)
	elif _gedrueckt >= 0.0:
		if not kurbelt:
			schalten()
		kurbeln(false)
		_gedrueckt = -1.0
	if spieler and spieler.tot:
		kurbeln(false)
	var vorher := akku
	if mit_akku:
		akku = Geisterschicht.akku_nach(akku, delta, an, kurbelt, AUFGERUESTET["verbrauch"] if stufe > 0 else 1.0)
	if an and akku <= 0.0 and vorher > 0.0:
		an = false
		_klick.play()
		Steuerung.melden(Steuerung.tasten_einsetzen(tr("Akku leer · {lampe} halten: kurbeln")))
		geschaltet.emit(false)
	if kurbelt:
		_laerm -= delta
		if _laerm <= 0.0:
			_laerm = 0.5
			Tarnung.laerm(get_tree(), spieler.global_position, Geisterschicht.KURBEL_LAERM)
	stoerung = maxf(stoerung - delta, 0.0)
	_takt -= delta
	if _takt <= 0.0:
		_takt = TAKT
		naechster = _naechster_zombie()
		_bereich_pruefen()
		if licht.shadow_enabled != _mit_bild:   # Grafikstufe gewechselt
			_staerke_setzen()
	# Flackern: kurze Einbrüche, häufiger bei schwachem Akku und wenn einer nah ist
	_zuck -= delta
	if _zuck <= 0.0:
		_zuck_wert = 1.0
		if mit_akku and _zufall.randf() < Geisterschicht.flacker_rate(akku, naechster) * delta:
			_zuck = _zufall.randf_range(0.04, 0.13)
			_zuck_wert = _zufall.randf_range(0.04, 0.45)
	var hell := helligkeit()
	licht.light_energy = energie * hell
	licht.visible = hell > 0.01
	streu.light_energy = STREU * hell
	streu.visible = licht.visible
	_zurueckwerfen(delta, hell)
	if spieler:
		spieler.eigenlicht = Geisterschicht.eigenlicht(an and stoerung <= 0.0, akku)
		spieler.anzug.lampe_an = licht.visible


## Wie hell sie gerade brennt (0 = aus), samt Flackern und Störung.
func helligkeit() -> float:
	if not an or stoerung > 0.0:
		return 0.0
	return Geisterschicht.helligkeit(akku) * _zuck_wert


func schalten() -> void:
	if not an and akku <= 0.0:
		_klick.play()
		Steuerung.melden(Steuerung.tasten_einsetzen(tr("Akku leer · {lampe} halten: kurbeln")))
		return
	an = not an
	_klick.play()
	if spieler:
		spieler.anzug.helmgriff.emit()
	geschaltet.emit(an)


## Anzugmodul eingebaut: heller, weiter, breiter, und in der Geisterschicht hält der Akku doppelt so lange.
func aufruesten() -> void:
	stufe = 1
	einfach = false
	if licht:
		_staerke_setzen()


## Ausbau des Moduls (Fernlicht, Brennstrahl): so viel heller und weiter als das Modul allein; 1, 1 = ohne.
func fernlicht(heller: float, weiter: float) -> void:
	fern = Vector2(heller, weiter)
	aufruesten()


func _staerke_setzen() -> void:
	var a := AUFGERUESTET if stufe > 0 else (GRUBENLAMPE if einfach else {"energie": 1.0, "reichweite": 1.0, "winkel": 0.0})
	energie = ENERGIE * float(a["energie"]) * fern.x
	licht.spot_range = REICHWEITE * float(a["reichweite"]) * fern.y
	winkel = WINKEL + float(a["winkel"])
	licht.spot_angle = winkel
	_mit_bild = licht.shadow_enabled
	licht.light_projector = KEGEL_BILD if _mit_bild else null
	if _mit_bild:
		energie *= KEGEL_ENERGIE
		licht.spot_angle = winkel * KEGEL_WEITER
	licht.spot_angle_attenuation = 3.0 if _mit_bild else 0.8


## Grubenlampe durch die volle Lampe ersetzen (erste Schichtmarke). false, wenn sie schon voll ist.
func voll_machen() -> bool:
	if not einfach:
		return false
	einfach = false
	if licht:
		_staerke_setzen()
	return true


## Die angestrahlte Fläche leuchtet zurück in den Raum: ein weiches Licht kurz vor der Stelle, die der Kegel trifft.
## Nah vor der Wand ist es am hellsten. Es bleibt im Bereich der getroffenen Stelle, sonst schiene es durch Wände.
func _zurueckwerfen(delta: float, hell: float) -> void:
	_rueck_takt -= delta
	if _rueck_takt <= 0.0 and hell > 0.01 and licht.is_inside_tree():
		_rueck_takt = RUECK_TAKT
		var von := licht.global_position
		var vorn := -licht.global_basis.z
		var frage := PhysicsRayQueryParameters3D.create(von, von + vorn * licht.spot_range, 1)
		var fund := licht.get_world_3d().direct_space_state.intersect_ray(frage)
		if fund.is_empty():
			_rueck_soll = 0.0
		else:
			var weit := von.distance_to(fund.position)
			var ort: Vector3 = fund.position - vorn * minf(0.5, weit * 0.4) + (fund.normal as Vector3) * 0.15
			_rueck_ziel = ort if _rueck_hell < 0.02 else _rueck_ziel.lerp(ort, 0.4)
			_rueck_soll = pow(1.0 - weit / licht.spot_range, 1.5)
			var ebene := Bunker.ebene_bei(ort) if spieler and spieler.get_parent() is Bunker else 0
			rueck.light_cull_mask = (ebene | Beleuchtung.ALLGEMEIN) if ebene != 0 else licht.light_cull_mask
	_rueck_hell = lerpf(_rueck_hell, _rueck_soll, 1.0 - exp(-10.0 * delta))
	rueck.global_position = _rueck_ziel
	rueck.light_color = licht.light_color   # bunt gestellt oder Brennstrahl: Hände und Raum bekommen dieselbe Farbe
	streu.light_color = licht.light_color
	rueck.light_energy = energie * RUECK_HELL * hell * _rueck_hell
	rueck.visible = licht.visible and rueck.light_energy > 0.01


func kurbeln(ja: bool) -> void:
	if ja == kurbelt:
		return
	kurbelt = ja
	_laerm = 0.0
	if ja:
		_surren.play()
	else:
		_surren.stop()


## Ersatzakku eingelegt (Prozent).
func laden(menge: float) -> void:
	akku = minf(akku + menge, Geisterschicht.AKKU_VOLL)


## Spuk: die Lampe setzt für ein paar Sekunden aus.
func stoeren(sekunden: float) -> void:
	stoerung = maxf(stoerung, sekunden)


## Kegel folgt dem Blick mit Nachlauf (anteil 1 = sofort).
func _folgen(delta: float) -> void:
	var kamera := spieler.kamera
	if kamera == null or not kamera.is_inside_tree():
		return
	var ziel := kamera.global_transform.orthonormalized()
	var b := global_basis.orthonormalized().slerp(ziel.basis.rotated(ziel.basis.x, deg_to_rad(-NEIGUNG)), clampf(1.0 - exp(-NACHLAUF * delta), 0.0, 1.0))
	global_transform = Transform3D(b, ziel.origin + ziel.basis * VERSATZ)


## Die Lampe leuchtet den Bereich, in dem man steht, und seine Nachbarn aus.
func _bereich_pruefen() -> void:
	var b := BunkerPlan.bereich_von(spieler.global_position)
	if b < 0 or b == bereich:
		return
	bereich = b
	licht.light_cull_mask = (Geisterschicht.lampen_ebenen(b) | Beleuchtung.ALLGEMEIN) & ~2


func _naechster_zombie() -> float:
	var beste := INF
	var ort := spieler.global_position
	for z in get_tree().get_nodes_in_group(Tarnung.GRUPPE_HOERER):
		var zombie := z as Zombie
		if zombie == null or zombie.ist_tot() or absf(zombie.global_position.y - ort.y) > 4.0:
			continue
		beste = minf(beste, zombie.global_position.distance_to(ort))
	return beste
