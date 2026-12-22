class_name Klang
extends RefCounted
## Klänge: Kleines (Klicks, Treffer) wird prozedural als AudioStreamWAV erzeugt; Schüsse (Schussklang), Zombie-Stimmen
## und Fernes (Stimme, Atmo) sind gebacken (klang/gebacken/), Schritte je Boden baut Boden,
## Geräusche der Umgebung kommen aus den Kenney-Paketen in assets/klang/ (CC0). Hall je Raum und die
## Atmo im Bunker steuert die Klangregie. Ergebnisse werden zwischengespeichert, jeder Klang wird nur einmal
## berechnet bzw. geladen.

const RATE := 44100
const ORDNER := "res://assets/klang/"
## Zombie-Stimmen nach Abstand zum Spieler: näher als NAH knurrt es, weiter als FERN heult es.
const NAH := 5.0
const FERN := 16.0
## Höchstens so viele Leerlauf-Rufe in STIMMEN_FENSTER Sekunden (ferne zählen strenger), sonst wird es ein Chor.
const STIMMEN_HOECHSTENS := 3
const STIMMEN_FENSTER := 2.0
## Schussklänge je Waffenart (Werte der Schichten in Schussklang.ARTEN, gebacken in klang/gebacken/).
const SCHUSS := Schussklang.ARTEN
## Bus der Schüsse: eigener Hall (kräftiger als bei „Raum“) und ein Begrenzer, damit Dauerfeuer nicht übersteuert.
const BUS_SCHUSS := &"Schuss"
## Bus für alles hinter einer Wand: dumpf und leiser, läuft danach in den Hall von „Raum“.
const BUS_DUMPF := &"Dumpf"
const DUMPF_HZ := 650.0
const DUMPF_DB := -5.0

## Hall der Schüsse ohne Klangregie (Grube, Schießstand).
const SCHUSS_GRUNDHALL := {"room_size": 0.7, "damping": 0.4, "wet": 0.3, "dry": 1.0, "spread": 0.9, "hipass": 0.18,
	"predelay_msec": 35.0, "predelay_feedback": 0.15}

static var _cache := {}
static var _rufe: Array[float] = []   ## Zeitpunkte der letzten Leerlauf-Rufe (s)
static var _schuesse := {}            ## Schussklänge (AudioStream → true), damit ihre Spieler auf den Bus „Schuss“ kommen


## Erzeugt alle Klänge vorab, damit der erste Schuss nicht ruckelt.
static func vorbereiten() -> void:
	for k in [klick(), treffer(), kopfschuss(), kill(), magazin_raus(), magazin_rein(), schlitten(), einschlag(),
			kaufen(), absage(), pumpe(), patrone()]:
		pass
	for art in SCHUSS:
		schuss(art)
	for art in Stimme.ARTEN:
		for v in Stimme.VARIANTEN:
			datei_unter(Stimme.pfad(art, v))
	for art in Atmo.ARTEN:
		atmo(art)
	for art in Kammerklang.ARTEN:
		datei_unter(Kammerklang.pfad(art))
	for art in Bahnklang.ARTEN:
		bahn(art)
	schuss_bus()
	schuss_hall_setzen(SCHUSS_GRUNDHALL)
	# Wer einen Schussklang spielt (Waffe), kommt auf den Bus „Schuss“ – ohne dass die Waffe davon wissen muss.
	var baum := Engine.get_main_loop() as SceneTree
	if baum and not baum.node_added.is_connected(_knoten_neu):
		baum.node_added.connect(_knoten_neu)


static func _knoten_neu(knoten: Node) -> void:
	var spieler := knoten as AudioStreamPlayer
	if spieler and spieler.stream and _schuesse.has(spieler.stream) and spieler.bus == &"Master":
		spieler.bus = schuss_bus()


## Bus „Schuss“ (legt ihn beim ersten Mal an): Hall wie der Raum, nur kräftiger, dahinter ein Begrenzer.
static func schuss_bus() -> StringName:
	if AudioServer.get_bus_index(BUS_SCHUSS) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, BUS_SCHUSS)
		AudioServer.set_bus_send(i, &"Master")
		AudioServer.add_bus_effect(i, AudioEffectReverb.new())
		var grenze := AudioEffectHardLimiter.new()
		grenze.ceiling_db = -0.5
		AudioServer.add_bus_effect(i, grenze)
		schuss_hall_setzen(SCHUSS_GRUNDHALL)
	return BUS_SCHUSS


## Der Hall auf dem Bus „Schuss“ (null, solange es ihn nicht gibt).
static func schuss_effekt() -> AudioEffectReverb:
	var i := AudioServer.get_bus_index(BUS_SCHUSS)
	if i < 0 or AudioServer.get_bus_effect_count(i) == 0:
		return null
	return AudioServer.get_bus_effect(i, 0) as AudioEffectReverb


static func schuss_hall_setzen(werte: Dictionary) -> void:
	var hall := schuss_effekt()
	if hall:
		for wert in werte:
			hall.set(wert, werte[wert])


## Bus „Dumpf“ (legt ihn beim ersten Mal an): Tiefpass für Geräusche hinter Wänden, geht weiter in „Raum“.
static func dumpf_bus() -> StringName:
	if AudioServer.get_bus_index(BUS_DUMPF) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, BUS_DUMPF)
		AudioServer.set_bus_send(i, &"Raum" if AudioServer.get_bus_index(&"Raum") >= 0 else &"Master")
		AudioServer.set_bus_volume_db(i, DUMPF_DB)
		var tief := AudioEffectLowPassFilter.new()
		tief.cutoff_hz = DUMPF_HZ
		tief.resonance = 0.5
		AudioServer.add_bus_effect(i, tief)
	return BUS_DUMPF


## Bus „Raum“ mit Hall für alle Geräusche in einer Map (Schritte der Zombies, Schotte, Tropfen …). Legt ihn einmal
## an und stellt den Hall auf den Grundwert zurück; im Bunker führt die Klangregie ihn danach Raum für Raum nach.
static func raum_hall() -> void:
	if AudioServer.get_bus_index(&"Raum") < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, &"Raum")
		AudioServer.set_bus_send(i, &"Master")
		AudioServer.add_bus_effect(i, AudioEffectReverb.new())
	var hall := raum_effekt()
	hall.room_size = 0.7
	hall.damping = 0.45
	hall.wet = 0.28
	hall.dry = 0.9
	hall.spread = 0.8
	hall.hipass = 0.1
	hall.predelay_msec = 30.0
	hall.predelay_feedback = 0.12
	schuss_bus()
	schuss_hall_setzen(SCHUSS_GRUNDHALL)


## Der Hall auf dem Bus „Raum“ (null, solange es ihn nicht gibt).
static func raum_effekt() -> AudioEffectReverb:
	var i := AudioServer.get_bus_index(&"Raum")
	if i < 0 or AudioServer.get_bus_effect_count(i) == 0:
		return null
	return AudioServer.get_bus_effect(i, 0) as AudioEffectReverb


## Wo der Spieler hört: Ort der aktiven Kamera (Vector3.INF ohne Kamera).
static func hoerer() -> Vector3:
	var baum := Engine.get_main_loop() as SceneTree
	var kamera := baum.root.get_camera_3d() if baum and baum.root else null
	if kamera == null or not kamera.is_inside_tree():
		return Vector3.INF
	return kamera.global_position


## Schussklang einer Waffenart: die gebackenen Varianten, bei jedem Schuss eine andere (Schussklang).
## Fehlt eine gebackene Datei, wird der Schuss hier gerechnet.
static func schuss(art := "pistole") -> AudioStream:
	if not SCHUSS.has(art):
		art = "pistole"
	var schluessel := StringName("schuss_" + art)
	if not _cache.has(schluessel):
		var wahl := AudioStreamRandomizer.new()
		wahl.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
		for v in Schussklang.VARIANTEN:
			var strom := datei_unter(Schussklang.pfad(art, v))
			if strom:
				wahl.add_stream(-1, strom)
		if wahl.streams_count == 0:
			wahl.add_stream(-1, Schussklang.rechnen(art, 0))
		_cache[schluessel] = wahl
		_schuesse[wahl] = true
	return _cache[schluessel]


## Stimmwerk der Resonanzkammer (Kammerklang.ARTEN: einzug, anschlag, einschwingen, ueberschwingen), gebacken;
## fehlt die Datei, wird der Klang hier gerechnet.
static func kammer(art: String) -> AudioStream:
	var strom := datei_unter(Kammerklang.pfad(art))
	if strom == null:
		strom = _hole(StringName("kammer_" + art), func(): return Kammerklang.rechnen(art))
	return strom


## Grubenbahn und Seilbahn (Bahnklang.ARTEN), gebacken; fehlt die Datei, wird der Klang hier gerechnet.
## Die Schleifen (Bahnklang.SCHLEIFEN) laufen rund: eigene Kopie mit Schleifenmarken.
static func bahn(art: String) -> AudioStream:
	var schluessel := StringName("bahn_" + art)
	if not _cache.has(schluessel):
		var strom: AudioStreamWAV = null
		var datei := datei_unter(Bahnklang.pfad(art)) as AudioStreamWAV
		if datei != null:
			strom = datei.duplicate() if art in Bahnklang.SCHLEIFEN else datei
			if art in Bahnklang.SCHLEIFEN:
				strom.loop_mode = AudioStreamWAV.LOOP_FORWARD
				strom.loop_begin = 0
				strom.loop_end = int(float(Bahnklang.ARTEN[art]) * strom.mix_rate)
		else:
			strom = Bahnklang.rechnen(art)
		_cache[schluessel] = strom
	return _cache[schluessel]


## Stationsmaschinen und Markentafel (Maschinenklang.ARTEN), gebacken; fehlt die Datei, wird der Klang hier gerechnet.
static func maschine(art: String) -> AudioStream:
	var strom := datei_unter(Maschinenklang.pfad(art))
	if strom == null:
		strom = _hole(StringName("maschine_" + art), func(): return Maschinenklang.rechnen(art))
	return strom


## Rüstwerk der Grubenwehr (Ruestklang.ARTEN), gebacken; fehlt die Datei, wird der Klang hier gerechnet.
static func ruest(art: String) -> AudioStream:
	var strom := datei_unter(Ruestklang.pfad(art))
	if strom == null:
		strom = _hole(StringName("ruest_" + art), func(): return Ruestklang.rechnen(art))
	return strom


## Bajos Spielsaal (Saalklang.ARTEN), gebacken; fehlt die Datei, wird der Klang hier gerechnet. Schleifen
## (Saalklang.SCHLEIFEN) laufen rund.
static func saal(art: String) -> AudioStream:
	var schluessel := StringName("saal_" + art)
	if not _cache.has(schluessel):
		var datei := datei_unter(Saalklang.pfad(art)) as AudioStreamWAV
		var strom: AudioStreamWAV = datei if datei != null else Saalklang.rechnen(art)
		if art in Saalklang.SCHLEIFEN:
			strom = strom.duplicate()
			strom.loop_mode = AudioStreamWAV.LOOP_FORWARD
			strom.loop_begin = 0
			strom.loop_end = int(float(Saalklang.ARTEN[art]) * strom.mix_rate)
		_cache[schluessel] = strom
	return _cache[schluessel]


## Aufgewertete Zeche-Räume (Zecheklang.ARTEN), gebacken; fehlt die Datei, wird der Klang hier gerechnet. Schleifen
## (Zecheklang.SCHLEIFEN) laufen rund.
## Kolonie (Kolonieklang.ARTEN), gebacken; Schleifen laufen rund.
static func kolonie(art: String) -> AudioStream:
	var schluessel := StringName("kolonie_" + art)
	if not _cache.has(schluessel):
		var datei := datei_unter(Kolonieklang.pfad(art)) as AudioStreamWAV
		var strom: AudioStreamWAV = datei if datei != null else Kolonieklang.rechnen(art)
		if art in Kolonieklang.SCHLEIFEN:
			strom = strom.duplicate()
			strom.loop_mode = AudioStreamWAV.LOOP_FORWARD
			strom.loop_begin = 0
			strom.loop_end = int(float(Kolonieklang.ARTEN[art]) * strom.mix_rate)
		_cache[schluessel] = strom
	return _cache[schluessel]


static func zeche(art: String) -> AudioStream:
	var schluessel := StringName("zeche_" + art)
	if not _cache.has(schluessel):
		var datei := datei_unter(Zecheklang.pfad(art)) as AudioStreamWAV
		var strom: AudioStreamWAV = datei if datei != null else Zecheklang.rechnen(art)
		if art in Zecheklang.SCHLEIFEN:
			strom = strom.duplicate()
			strom.loop_mode = AudioStreamWAV.LOOP_FORWARD
			strom.loop_begin = 0
			strom.loop_end = int(float(Zecheklang.ARTEN[art]) * strom.mix_rate)
		_cache[schluessel] = strom
	return _cache[schluessel]


## Geheimquest „Die letzte Schicht“ (Questklang.ARTEN), gebacken; fehlt die Datei, wird der Klang hier gerechnet.
static func quest(art: String) -> AudioStream:
	var strom := datei_unter(Questklang.pfad(art))
	if strom == null:
		strom = _hole(StringName("quest_" + art), func(): return Questklang.rechnen(art))
	return strom


## Grusel der Kristallgrube (Gruselklang.ARTEN), gebacken; fehlt die Datei, wird der Klang hier gerechnet.
static func grusel(art: String) -> AudioStream:
	var strom := datei_unter(Gruselklang.pfad(art))
	if strom == null:
		strom = _hole(StringName("grusel_" + art), func(): return Gruselklang.rechnen(art))
	return strom


## Elite mit Kristallpanzer (Eliteklang.ARTEN), gebacken; fehlt die Datei, wird der Klang hier gerechnet.
static func elite(art: String) -> AudioStream:
	var strom := datei_unter(Eliteklang.pfad(art))
	if strom == null:
		strom = _hole(StringName("elite_" + art), func(): return Eliteklang.rechnen(art))
	return strom


## Klänge der Resonanzen: sog, blitz, echo, splitter, seele, zeit, implosion und schuss_<art> (Schicht über dem Schuss).
static func resonanz_klang(art: String) -> AudioStreamWAV:
	return _hole(StringName("resonanz_" + art), func():
		match art:
			"sog":
				return _gleiten(1.4, 90.0, 40.0, 0.6)
			"blitz":
				return _mischen(_klick(0.25, 2400.0, 0.8), _gleiten(0.35, 3000.0, 600.0, 0.3))
			"echo":
				return _gleiten(0.25, 900.0, 1500.0, 0.25)
			"splitter":
				return _mischen(_klick(0.3, 3200.0, 0.9), _gleiten(0.4, 2200.0, 1200.0, 0.25))
			"seele":
				return _gleiten(0.6, 300.0, 700.0, 0.3)
			"zeit":
				return _gleiten(1.2, 500.0, 120.0, 0.4)
			"implosion":
				return _mischen(_gleiten(0.55, 70.0, 260.0, 0.6), _zweimal(_gleiten(0.4, 120.0, 40.0, 0.01), _klick(0.25, 700.0, 0.9), 0.4))
			# Klangschicht über dem Schuss einer Resonanzwaffe (ResonanzOptik)
			"schuss_singularitaet":
				return _mischen(_gleiten(0.35, 170.0, 45.0, 0.55), _gleiten(0.25, 900.0, 200.0, 0.12))
			"schuss_ueberspannung":
				return _mischen(_klick(0.12, 2600.0, 0.6), _gleiten(0.2, 2800.0, 900.0, 0.25))
			"schuss_echo":
				return _zweimal(_gleiten(0.16, 1300.0, 1050.0, 0.22), _gleiten(0.16, 1300.0, 1050.0, 0.1), 0.09)
			"schuss_kristallsaat":
				return _mischen(_ton(0.35, 2900.0, 0.3, 12.0), _ton(0.35, 4350.0, 0.16, 16.0))
			"schuss_seelenfaden":
				return _mischen(_gleiten(0.32, 230.0, 140.0, 0.4), _ton(0.25, 520.0, 0.12, 9.0))
			"schuss_zeitriss":
				return _mischen(_zweimal(_klick(0.05, 1800.0, 0.45), _klick(0.05, 1350.0, 0.35), 0.11), _gleiten(0.4, 700.0, 480.0, 0.14))
		return _ton(0.3, 600.0, 0.3, 8.0))


## Gleitender Ton von f1 nach f2 (Hz) mit leichtem Schimmer, weich ein- und ausgeblendet.
static func _gleiten(dauer: float, f1: float, f2: float, staerke: float) -> AudioStreamWAV:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(f1, f2, t / dauer)
		phase += TAU * f / RATE
		var huelle := smoothstep(0.0, 0.02, t) * (1.0 - smoothstep(dauer * 0.5, dauer, t))
		p[i] = (sin(phase) * 0.7 + sin(phase * 2.01) * 0.2 + sin(phase * 0.5) * 0.25) * huelle * staerke
	return _zu_wav(_weich(p))


## Zwei Klänge übereinander.
static func _mischen(a: AudioStreamWAV, b: AudioStreamWAV) -> AudioStreamWAV:
	var na := a.data.size() / 2
	var nb := b.data.size() / 2
	var p := PackedFloat32Array()
	p.resize(maxi(na, nb))
	for i in na:
		p[i] += a.data.decode_s16(i * 2) / 32767.0
	for i in nb:
		p[i] += b.data.decode_s16(i * 2) / 32767.0
	return _zu_wav(p)


## Pumpgun durchladen: Vorderschaft zurück und wieder vor.
static func pumpe() -> AudioStreamWAV:
	return _hole(&"pumpe", func(): return _zweimal(_klick(0.09, 700.0, 0.65), _klick(0.1, 1100.0, 0.7), 0.13))


## Eine Schrotpatrone rutscht ins Röhrenmagazin.
static func patrone() -> AudioStreamWAV:
	return _hole(&"patrone", func(): return _klick(0.07, 1650.0, 0.45))


static func klick() -> AudioStreamWAV:
	return _hole(&"klick", func(): return _klick(0.035, 3200.0, 0.5))


static func treffer() -> AudioStreamWAV:
	return _hole(&"treffer", func(): return _ton(0.06, 1900.0, 0.35, 70.0))


static func kopfschuss() -> AudioStreamWAV:
	return _hole(&"kopfschuss", func(): return _kopfschuss())


static func kill() -> AudioStreamWAV:
	return _hole(&"kill", func(): return _ton(0.16, 220.0, 0.55, 18.0))


static func magazin_raus() -> AudioStreamWAV:
	return _hole(&"magazin_raus", func(): return _klick(0.08, 1400.0, 0.45))


static func magazin_rein() -> AudioStreamWAV:
	return _hole(&"magazin_rein", func(): return _klick(0.1, 900.0, 0.7))


static func schlitten() -> AudioStreamWAV:
	return _hole(&"schlitten", func(): return _klick(0.14, 2400.0, 0.6))


static func einschlag() -> AudioStreamWAV:
	return _hole(&"einschlag", func(): return _einschlag())


## Zombie ruft im Leerlauf. Mit ort klingt es nach Abstand zum Spieler (nah knurrt, fern heult) und es gibt
## null, wenn gerade schon genug Zombies gerufen haben. Ohne ort: Stöhnen.
static func zombie_stimme(ort := Vector3.INF) -> AudioStream:
	if ort == Vector3.INF:
		return zombie_laut("stoehnen")
	var ohr := hoerer()
	if ohr == Vector3.INF:
		return zombie_laut("stoehnen")
	var abstand := ort.distance_to(ohr)
	if not stimme_frei(abstand, Time.get_ticks_msec() / 1000.0):
		return null
	return zombie_laut("knurren" if abstand < NAH else ("heulen" if abstand > FERN else "stoehnen"))


## Darf jetzt noch ein Zombie rufen? Höchstens STIMMEN_HOECHSTENS in STIMMEN_FENSTER Sekunden, ferne nur, wenn
## es gerade still ist. Ein freier Ruf wird gleich gezählt.
static func stimme_frei(abstand: float, jetzt: float) -> bool:
	while not _rufe.is_empty() and jetzt - _rufe[0] > STIMMEN_FENSTER:
		_rufe.pop_front()
	var grenze := 1 if abstand > FERN else STIMMEN_HOECHSTENS
	if _rufe.size() >= grenze:
		return false
	_rufe.append(jetzt)
	return true


## Kurzer, rauer Schrei vor dem Schlag.
static func zombie_angriff() -> AudioStream:
	return zombie_laut("schrei")


## Absterbendes Röcheln.
static func zombie_tod() -> AudioStream:
	return zombie_laut("tod")


## Ein gebackener Zombie-Laut (Stimme.ARTEN: stoehnen, knurren, heulen, schrei, tod), zufällige Variante.
static func zombie_laut(art: String) -> AudioStream:
	return datei_unter(Stimme.pfad(art, randi() % Stimme.VARIANTEN))


## Ein gebackenes Geräusch der Ferne (Atmo.ARTEN); der Grundton läuft als Schleife.
static func atmo(art: String) -> AudioStream:
	if art == "grundton":
		var schluessel := "atmo_grundton"
		if not _cache.has(schluessel):
			var strom := datei_unter(Atmo.pfad("grundton")) as AudioStreamWAV
			if strom:
				strom = strom.duplicate() as AudioStreamWAV
				strom.loop_mode = AudioStreamWAV.LOOP_FORWARD
				strom.loop_begin = 0
				strom.loop_end = int(Atmo.ARTEN["grundton"] * Atmo.RATE)
			_cache[schluessel] = strom
		return _cache[schluessel]
	return datei_unter(Atmo.pfad(art, randi() % Atmo.VARIANTEN))


## Kaufen hat geklappt: zwei helle Töne nacheinander.
static func kaufen() -> AudioStreamWAV:
	return _hole(&"kaufen", func(): return _zweiklang(880.0, 1320.0))


## Geht nicht (zu wenig Punkte): tiefes Brummen.
static func absage() -> AudioStreamWAV:
	return _hole(&"absage", func(): return _ton(0.22, 110.0, 0.45, 9.0))


## Spieler wird getroffen.
static func spieler_treffer() -> AudioStream:
	return datei(["impactPunch_heavy_000.wav", "impactPunch_heavy_001.wav", "impactPunch_medium_000.wav"][randi() % 3])


## Kugel schlägt in einen Körper ein.
static func fleisch() -> AudioStream:
	return datei("impactSoft_heavy_00%d.wav" % (randi() % 2))


## Arm eines Zombies saust durch die Luft.
static func hieb() -> AudioStream:
	return datei("woosh%d.wav" % (1 + randi() % 3))


## Etwas zwängt sich aus einem Rohr (schleimig) bzw. durch Blech (Schacht, Gitter).
static func einstieg(art: String) -> AudioStream:
	if art == "rohr":
		return datei("slime_00%d.ogg" % (randi() % 2))
	return datei("impactMetal_000.ogg")


## Schott rastet oben ein.
static func schott_ende() -> AudioStream:
	return datei("doorClose_000.ogg")


## Schritt des Spielers: der Boden unter der Kamera entscheidet (Beton, nass, Fliesen, Metall; siehe Boden).
static func schritt() -> AudioStream:
	return Boden.schritt(Boden.unter_hoerer())


## Panzerschott fährt hoch: schweres Schleifen.
static func schott() -> AudioStream:
	return datei("stoneDrag1.ogg")


## Hauptschalter: tiefer Schlag, wenn der Strom anspringt.
static func strom() -> AudioStream:
	return datei("lowFrequency_explosion_000.ogg")


## Ogg aus assets/klang/ (zwischengespeichert).
static func datei(name: String) -> AudioStream:
	return datei_unter(ORDNER + name)


## Beliebige Klangdatei (zwischengespeichert, null wenn es sie nicht gibt).
static func datei_unter(pfad: String) -> AudioStream:
	if not _cache.has(pfad):
		_cache[pfad] = load(pfad) if ResourceLoader.exists(pfad) else null
	return _cache[pfad]


## Ogg als Endlosschleife (eigene Kopie, damit die Vorlage nicht mitläuft).
static func schleife(pfad: String) -> AudioStream:
	var schluessel := "schleife:" + pfad
	if not _cache.has(schluessel):
		var strom := load(pfad) as AudioStream
		if strom:
			strom = strom.duplicate()
			if "loop" in strom:
				strom.set("loop", true)
		_cache[schluessel] = strom
	return _cache[schluessel]


static func _hole(name: StringName, macher: Callable) -> AudioStreamWAV:
	if not _cache.has(name):
		_cache[name] = macher.call()
	return _cache[name]


static func _zu_wav(proben: PackedFloat32Array) -> AudioStreamWAV:
	var daten := PackedByteArray()
	daten.resize(proben.size() * 2)
	for i in proben.size():
		daten.encode_s16(i * 2, int(clampf(proben[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = daten
	return wav


## Zwei Klänge nacheinander (mit Pause in Sekunden) zu einem zusammengesetzt.
static func _zweimal(a: AudioStreamWAV, b: AudioStreamWAV, pause: float) -> AudioStreamWAV:
	var na := a.data.size() / 2
	var nb := b.data.size() / 2
	var versatz := int(RATE * pause)
	var p := PackedFloat32Array()
	p.resize(maxi(na, versatz + nb))
	for i in na:
		p[i] += a.data.decode_s16(i * 2) / 32767.0
	for i in nb:
		p[versatz + i] += b.data.decode_s16(i * 2) / 32767.0
	return _zu_wav(p)


## Kurzes metallisches Klicken (Abzug leer, Magazin, Schlitten).
static func _klick(dauer: float, frequenz: float, staerke: float) -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = int(frequenz)
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	for i in n:
		var t := float(i) / RATE
		var huelle := exp(-t * 90.0)
		var nach := exp(-maxf(t - dauer * 0.45, 0.0) * 120.0) * (1.0 if t > dauer * 0.45 else 0.0)
		var ton := sin(TAU * frequenz * t) * 0.5 + sin(TAU * frequenz * 1.53 * t) * 0.3
		p[i] = (ton * huelle + z.randf_range(-1, 1) * huelle * 0.6 + ton * nach * 0.5) * staerke
	return _zu_wav(p)


## Gedämpfter Ton mit Abklingen (Trefferanzeige, Kill).
static func _ton(dauer: float, frequenz: float, staerke: float, abklingen: float) -> AudioStreamWAV:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := frequenz * (1.0 - 0.3 * t / dauer)
		p[i] = sin(TAU * f * t) * exp(-t * abklingen) * staerke * smoothstep(0.0, 0.002, t)
	return _zu_wav(p)


## Kopfschuss: heller „Ping“ plus knackiger Aufprall – soll sich belohnend anhören.
static func _kopfschuss() -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = 3
	var n := int(RATE * 0.35)
	var p := PackedFloat32Array()
	p.resize(n)
	for i in n:
		var t := float(i) / RATE
		var ping := (sin(TAU * 2600.0 * t) + 0.5 * sin(TAU * 3900.0 * t)) * exp(-t * 16.0) * 0.35
		var knack := z.randf_range(-1, 1) * exp(-t * 80.0) * 0.6
		var dumpf := sin(TAU * 140.0 * t) * exp(-t * 25.0) * 0.5
		p[i] = ping + knack + dumpf
	return _zu_wav(p)


static func _einschlag() -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = 5
	var n := int(RATE * 0.18)
	var p := PackedFloat32Array()
	p.resize(n)
	var tp := 0.0
	for i in n:
		var t := float(i) / RATE
		var r := z.randf_range(-1, 1)
		tp += (r - tp) * 0.25
		p[i] = tp * exp(-t * 40.0) * 0.8
	return _zu_wav(p)


static func _zweiklang(a: float, b: float) -> AudioStreamWAV:
	var n := int(RATE * 0.32)
	var p := PackedFloat32Array()
	p.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := a if t < 0.09 else b
		var t0 := t if t < 0.09 else t - 0.09
		p[i] = (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)) * exp(-t0 * 14.0) * 0.3 * smoothstep(0.0, 0.003, t0)
	return _zu_wav(_weich(p))


## Weiches Ein- und Ausblenden gegen Knackser.
static func _weich(p: PackedFloat32Array) -> PackedFloat32Array:
	var rand := mini(200, p.size() / 4)
	for i in rand:
		p[p.size() - 1 - i] *= float(i) / rand
	return p
