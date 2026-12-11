class_name Musik
extends Node
## Autoload „Tonspur“: der Soundtrack (Musikstueck, gebacken in klang/gebacken/musik_*.wav). Im Hauptmenü läuft das
## Thema, in jeder Map die Spielmusik: fünf Schichten, die synchron als Schleifen laufen (AudioStreamSynchronized) und
## je nach Spannung ein- und ausblenden. Fünfmal pro Sekunde liest die Tonspur die Lage aus der Map (lage_von: Welle,
## jagende Zombies und wie nah sie sind, Spezialgegner, Reaktorwesen, Gesundheit des Spielers), Spannung macht daraus
## die Lautstärken. Dazu Einwürfe: eine Welle beginnt oder der Boss erwacht (welle), Tod (ende), Run geschafft (sieg).
## Beim Wechsel zwischen Menü und Map blendet die Musik über; solange die Map lädt, spielt das Menüthema leise weiter.
## Eigener Bus „Musik“ mit Hall (Regler in den Einstellungen, Einstellungen.BUSSE); in der Pause klingt sie gedämpft.
## Die Maps wissen davon nichts: gelesen werden nur ihre Felder regie, bude und spieler.

const BUS := &"Musik"
const TAKT := 0.2             ## so oft wird die Lage gelesen (s)
const MENUE_DB := -7.0        ## Lautstärke der Stücke auf dem Bus
const SPIEL_DB := -9.0
const EINWURF_DB := -11.0
const EINBLENDEN := 3.0       ## s von still bis voll
const AUSBLENDEN := 1.5
const LADEN_ANTEIL := 0.45    ## so laut läuft das Menüthema weiter, während die Map lädt
const TOT_ANTEIL := 0.35      ## Spielmusik nach dem Tod
const PAUSE_DB := -6.0
const WEIT := 30.0            ## so nah zählt ein jagender Zombie (m, waagerecht)
const NAH := 7.0
const HOEHE := 5.0            ## höher oder tiefer zählt nicht (andere Etage)
const SCHWER := 1.5           ## ab dieser Zombie.groesse ist es ein Boss (Reaktorwesen)
const BOSSWELLE := 3          ## so viele Spezialgegner auf einmal zählen wie ein Boss
const PAUSE_HZ := 900.0       ## Tiefpass in der Pause
const OFFEN_HZ := 20000.0

var spannung := Spannung.new()
var lage := {}
var stueck := ""              ## "menue", "spiel" oder "" (keine Szene)
var letzter_einwurf := ""
var menue_spieler: AudioStreamPlayer
var spiel_spieler: AudioStreamPlayer
var einwurf_spieler: AudioStreamPlayer
var schichten: AudioStreamSynchronized
var _menue_anteil := 0.0
var _spiel_anteil := 0.0
var _gedaempft := 0.0
var _szene: Node
var _takt := 0.0
var _einwuerfe := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bus()
	menue_spieler = _spieler(laden("menue"))
	schichten = AudioStreamSynchronized.new()
	schichten.stream_count = Musikstueck.SCHICHTEN.size()
	for i in Musikstueck.SCHICHTEN.size():
		schichten.set_sync_stream(i, laden(Musikstueck.SCHICHTEN[i]))
		schichten.set_sync_stream_volume(i, Spannung.STILL)
	spiel_spieler = _spieler(schichten)
	einwurf_spieler = _spieler(null)
	for name: String in Musikstueck.EINWUERFE:
		_einwuerfe[name] = laden(name)


## Ein gebackenes Stück; Schleifen bekommen ihre Schleifenpunkte (ganze Takte). null, wenn es nicht gebacken ist.
static func laden(name: String) -> AudioStream:
	var strom := Klang.datei_unter(Musikstueck.pfad(name)) as AudioStreamWAV
	if strom == null or not Musikstueck.ist_schleife(name):
		return strom
	strom = strom.duplicate() as AudioStreamWAV
	strom.loop_mode = AudioStreamWAV.LOOP_FORWARD
	strom.loop_begin = 0
	strom.loop_end = Musikstueck.proben(name)
	return strom


## Bus „Musik“ (legt ihn beim ersten Mal an): Hall für Raum und Breite, Tiefpass für die Pause, Begrenzer.
static func bus() -> StringName:
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, BUS)
		AudioServer.set_bus_send(i, &"Master")
		var hall := AudioEffectReverb.new()
		hall.room_size = 0.75
		hall.damping = 0.55
		hall.wet = 0.22
		hall.dry = 0.9
		hall.spread = 1.0
		hall.hipass = 0.2
		hall.predelay_msec = 40.0
		AudioServer.add_bus_effect(i, hall)
		var tief := AudioEffectLowPassFilter.new()
		tief.cutoff_hz = OFFEN_HZ
		tief.resonance = 0.5
		AudioServer.add_bus_effect(i, tief, 1)
		AudioServer.set_bus_effect_enabled(i, 1, false)
		var grenze := AudioEffectHardLimiter.new()
		grenze.ceiling_db = -1.0
		AudioServer.add_bus_effect(i, grenze)
	return BUS


func _spieler(strom: AudioStream) -> AudioStreamPlayer:
	var s := AudioStreamPlayer.new()
	s.stream = strom
	s.bus = BUS
	s.volume_db = Spannung.STILL
	add_child(s)
	return s


func _process(delta: float) -> void:
	var d := minf(delta, 0.1)   # nach dem Laden einer Map nicht auf einen Schlag springen
	_takt -= d
	if _takt <= 0.0:
		_takt = TAKT
		umsehen()
	var menue_soll := 0.0
	var spiel_soll := 0.0
	if stueck == "menue":
		menue_soll = LADEN_ANTEIL if is_instance_valid(_szene) and _szene.get("startet") == true else 1.0
	elif stueck == "spiel":
		spiel_soll = TOT_ANTEIL if lage.get("tot", false) else 1.0
	_menue_anteil = move_toward(_menue_anteil, menue_soll, d / (EINBLENDEN if menue_soll > _menue_anteil else AUSBLENDEN))
	_spiel_anteil = move_toward(_spiel_anteil, spiel_soll, d / (EINBLENDEN if spiel_soll > _spiel_anteil else AUSBLENDEN))
	if stueck == "spiel":
		spannung.schritt(lage, d)
		var db := Spannung.lautstaerken(spannung.wert, spannung.boss)
		for i in Musikstueck.SCHICHTEN.size():
			schichten.set_sync_stream_volume(i, db[Musikstueck.SCHICHTEN[i]])
	var pause := stueck == "spiel" and get_tree().paused
	_gedaempft = move_toward(_gedaempft, 1.0 if pause else 0.0, d * 2.5)
	_daempfen()
	_stellen(menue_spieler, _menue_anteil, MENUE_DB)
	_stellen(spiel_spieler, _spiel_anteil, SPIEL_DB)


func _stellen(s: AudioStreamPlayer, anteil: float, db: float) -> void:
	if anteil <= 0.001 or s.stream == null:
		if s.playing:
			s.stop()
		return
	if not s.playing:
		s.play()
	s.volume_db = db + linear_to_db(anteil) + PAUSE_DB * _gedaempft


## In der Pause: Tiefpass zu, im Spiel aus (kostet dann nichts).
func _daempfen() -> void:
	var i := AudioServer.get_bus_index(BUS)
	if i < 0 or AudioServer.get_bus_effect_count(i) < 2:
		return
	var an := _gedaempft > 0.001
	if AudioServer.is_bus_effect_enabled(i, 1) != an:
		AudioServer.set_bus_effect_enabled(i, 1, an)
	if an:
		(AudioServer.get_bus_effect(i, 1) as AudioEffectLowPassFilter).cutoff_hz = OFFEN_HZ * pow(PAUSE_HZ / OFFEN_HZ, _gedaempft)


## Welche Szene läuft, und wie ist die Lage dort?
func umsehen() -> void:
	var szene := get_tree().current_scene
	if szene != _szene:
		_szene = szene
		_neue_szene(szene)
	lage = lage_von(szene) if stueck == "spiel" else {}


func _neue_szene(szene: Node) -> void:
	if szene == null:
		stueck = ""
		return
	if szene.is_in_group(Steuerung.GRUPPE_MENUE):
		stueck = "menue"
		menue_spieler.stop()   # Thema beginnt von vorn
		_menue_anteil = 0.0
		return
	stueck = "spiel"
	spannung = Spannung.new()
	spiel_spieler.stop()
	_spiel_anteil = 0.0
	var regie: Variant = szene.get("regie")
	if regie is Node:
		_verbinden(regie, &"welle_beginnt", _welle_beginnt)
		_verbinden(regie, &"boss_erscheint", _boss_erscheint)
		_verbinden(regie, &"partie_vorbei", _partie_vorbei)


func _verbinden(quelle: Node, signal_name: StringName, ziel: Callable) -> void:
	if quelle.has_signal(signal_name) and not quelle.is_connected(signal_name, ziel):
		quelle.connect(signal_name, ziel)


func _welle_beginnt(_nummer: int) -> void:
	einwurf("welle")


func _boss_erscheint(_boss: Node) -> void:
	einwurf("welle")


func _partie_vorbei(statistik: Dictionary) -> void:
	einwurf("sieg" if statistik.get("geschafft", false) else "ende")


## Einen Einwurf über die laufende Musik legen (Musikstueck.EINWUERFE).
func einwurf(name: String) -> void:
	var strom: AudioStream = _einwuerfe.get(name)
	letzter_einwurf = name
	if strom == null:
		return
	einwurf_spieler.stream = strom
	einwurf_spieler.volume_db = EINWURF_DB
	einwurf_spieler.play()


## Lage in einer Map: Bunker (regie), Zombie-Grube (bude), sonst nur der Spieler (Schießstand).
static func lage_von(szene: Node) -> Dictionary:
	var l := {}
	if szene == null:
		return l
	var zombies: Array = []
	var regie: Variant = szene.get("regie")
	var bude: Variant = szene.get("bude")
	if regie is Node and is_instance_valid(regie):
		zombies = regie.get("lebend")
		l.kampf = regie.get("laeuft") == true or not zombies.is_empty()
		l.welle = int(regie.get("welle"))
		var boss: Variant = regie.get("boss")
		if is_instance_valid(boss) and boss is Zombie and not (boss as Zombie).ist_tot():
			l.boss = true
	elif bude is Node and is_instance_valid(bude):
		zombies = bude.get("lebend")
		l.kampf = not zombies.is_empty()
		l.harmlos = true
	var sp: Variant = szene.get("spieler")
	if not is_instance_valid(sp) or not (sp is Spieler) or not (sp as Spieler).is_inside_tree():
		return l
	var spieler := sp as Spieler
	l.leben = spieler.gesundheit.wert / maxf(spieler.gesundheit.maximum, 1.0)
	l.tot = spieler.tot
	var ort := spieler.global_position
	var jagen := 0
	var nah := 0
	var spezial := 0
	for z: Variant in zombies:
		if not is_instance_valid(z) or not (z is Zombie):
			continue
		var zombie := z as Zombie
		if zombie.ist_tot() or not zombie.is_inside_tree():
			continue
		if zombie.spezial != "":
			spezial += 1
		if zombie.groesse >= SCHWER:
			l.boss = true
		var d := zombie.global_position - ort
		var weite := Vector2(d.x, d.z).length()
		if absf(d.y) > HOEHE or weite > WEIT:
			continue
		if zombie.zustand == Zombie.Zustand.JAGEN or zombie.zustand == Zombie.Zustand.ANGRIFF:
			jagen += 1
			if weite < NAH:
				nah += 1
	l.jagen = jagen
	l.nah = nah
	l.spezial = spezial
	if spezial >= BOSSWELLE:
		l.boss = true
	return l
