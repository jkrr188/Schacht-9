class_name Einstellungen
extends RefCounted
## Werte aus dem Einstellungsmenü, die nicht schon in Steuerung stehen: Sichtfeld, Lautstärke je Bus, Vollbild,
## VSync, Bildratengrenze und Sprache (die steht in sprache/sprache.gd). Gespeichert im Abschnitt [einstellungen] von user://einstellungen.cfg (über
## Steuerung._speichern, zusammen mit Maus, Grafikstufe und Ausrüstung). Die Oberfläche dazu: ui/einstellungsmenue.gd.

const ABSCHNITT := "einstellungen"
const SICHTFELD_MIN := 75.0          ## Grad waagerecht (16:9)
const SICHTFELD_MAX := 120.0
const SEITENVERHAELTNIS := 16.0 / 9.0
## Busse, die das Menü zeigt: Master gibt es immer, „Raum“ legt Klang.raum_hall() erst in einer Map an, „Schuss“
## gehört den Waffen (Schussklang), „Musik“ dem Soundtrack (klang/musik.gd). Gibt es einen Bus (noch) nicht, wird sein
## Wert nur gemerkt.
const BUSSE := {"Master": "Gesamt", "Raum": "Welt und Gegner", "Schuss": "Waffen", "Musik": "Musik"}
const GRENZEN := [0, 60, 120, 144, 165, 240]   ## Bildratengrenze (0 = keine)

## Blick durch die Kamera am Helm (Optik, ui/linse.gd): aus, leicht (Standard: etwas Weitwinkel, Rand, feines Korn) oder
## wie eine echte Körperkamera (starker Weitwinkel, dunkler Rand, Zeitstempel, das Bild federt mit).
enum { KAMERA_AUS, KAMERA_HELM, KAMERA_BODYCAM }
const KAMERAS := ["Aus", "Helmkamera", "Bodycam"]

static var helmkamera := KAMERA_HELM
## Läuft überhaupt eine Kamera? (Kurzform; ein- und ausschalten geht auf die Stufe „Helmkamera“.)
static var bodycam: bool:
	get:
		return helmkamera != KAMERA_AUS
	set(an):
		if an != (helmkamera != KAMERA_AUS):
			helmkamera = KAMERA_HELM if an else KAMERA_AUS
static var wischen := true           ## Bewegungsunschärfe beim Umsehen (nur mit Forward+, also nicht auf „Leistung“)
static var visier := true            ## Visier-Rand des Anzugs an den Bildkanten (ab Mark II)
## Waagerechtes Sichtfeld im Stehen; ohne Einstellung genau wie bisher (Waffe.FOV_HUEFTE, senkrecht).
static var sichtfeld := waagerecht(Waffe.FOV_HUEFTE)
static var lautstaerke := {"Master": 1.0, "Raum": 1.0, "Schuss": 1.0, "Musik": 1.0}   ## Bus → 0 … 1
static var vollbild := true
static var vsync := false
static var bildrate := 0
## 3D-Auflösung (Anteil je Achse, einer aus Grafik.AUFLOESUNGEN): unter 1 rechnet FSR 1 hoch, das HUD bleibt scharf.
static var aufloesung := 1.0


## Senkrechtes Sichtfeld (wie Camera3D.fov) zu einem waagerechten in 16:9 und zurück.
static func senkrecht(grad: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(grad) / 2.0) / SEITENVERHAELTNIS))


static func waagerecht(grad: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(grad) / 2.0) * SEITENVERHAELTNIS))


## So viele Grad (senkrecht) legt das Sichtfeld auf das der Hüfte drauf; beim Zielen gilt es nicht (Visier bleibt).
static func sichtfeld_versatz() -> float:
	return senkrecht(sichtfeld) - Waffe.FOV_HUEFTE


static func setze_sichtfeld(grad: float) -> void:
	sichtfeld = clampf(grad, SICHTFELD_MIN, SICHTFELD_MAX)


## Lautstärke 0 … 1 eines Busses; 0 schaltet ihn stumm.
static func setze_lautstaerke(bus: String, wert: float) -> void:
	lautstaerke[bus] = clampf(wert, 0.0, 1.0)
	_bus_anwenden(bus)


static func lautstaerke_von(bus: String) -> float:
	return float(lautstaerke.get(bus, 1.0))


static func setze_vollbild(an: bool) -> void:
	vollbild = an
	_fenster_anwenden()


static func setze_vsync(an: bool) -> void:
	vsync = an
	_fenster_anwenden()


static func setze_helmkamera(art: int) -> void:
	helmkamera = clampi(art, KAMERA_AUS, KAMERA_BODYCAM)
	var baum := Engine.get_main_loop() as SceneTree
	if baum:
		Grafik.anwenden(baum, Steuerung.grafik_stufe)   # Schmutz auf der Linse


static func setze_aufloesung(anteil: float) -> void:
	aufloesung = anteil if Grafik.AUFLOESUNGEN.has(anteil) else 1.0
	Grafik.aufloesung = aufloesung
	var baum := Engine.get_main_loop() as SceneTree
	if baum:
		Grafik.anwenden(baum, Steuerung.grafik_stufe)


static func setze_bildrate(grenze: int) -> void:
	bildrate = grenze if grenze in GRENZEN else 0
	Engine.max_fps = bildrate


## Alles auf Fenster und Klang übertragen (beim Start). Busse, die erst später entstehen („Raum“), bekommen ihre
## Lautstärke, sobald es sie gibt: Die Steuerung hört dafür auf den AudioServer und ruft busse_anwenden() auf.
## (Nicht von hier aus verbinden: Ein statisches Callable am AudioServer lässt Godot beim Beenden abbrechen.)
static func anwenden() -> void:
	busse_anwenden()
	_fenster_anwenden()
	Engine.max_fps = bildrate


static func busse_anwenden() -> void:
	for bus: String in lautstaerke:
		_bus_anwenden(bus)


static func _bus_anwenden(bus: String) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	var wert := lautstaerke_von(bus)
	AudioServer.set_bus_mute(i, wert <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(wert, 0.001)))


static func _fenster_anwenden() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	if DisplayServer.get_name() == "headless":
		return
	var baum := Engine.get_main_loop() as SceneTree
	if baum == null:
		return
	var w := baum.root
	var soll := Window.MODE_FULLSCREEN if vollbild else Window.MODE_WINDOWED
	if w.mode != soll and not (vollbild and w.mode == Window.MODE_EXCLUSIVE_FULLSCREEN):
		w.mode = soll


static func laden(cfg: ConfigFile) -> void:
	# vor Dezember 2026 gab es nur an und aus („bodycam“)
	var frueher := KAMERA_HELM if bool(cfg.get_value(ABSCHNITT, "bodycam", true)) else KAMERA_AUS
	helmkamera = clampi(int(cfg.get_value(ABSCHNITT, "helmkamera", frueher)), KAMERA_AUS, KAMERA_BODYCAM)
	wischen = bool(cfg.get_value(ABSCHNITT, "wischen", true))
	visier = bool(cfg.get_value(ABSCHNITT, "visier", true))
	setze_sichtfeld(float(cfg.get_value(ABSCHNITT, "sichtfeld", waagerecht(Waffe.FOV_HUEFTE))))
	var gespeichert: Variant = cfg.get_value(ABSCHNITT, "lautstaerke", {})
	lautstaerke = {}
	for bus: String in BUSSE:
		lautstaerke[bus] = 1.0
	if gespeichert is Dictionary:
		for bus: Variant in gespeichert:
			var wert: Variant = gespeichert[bus]
			if bus is String and (wert is float or wert is int):
				lautstaerke[bus] = clampf(float(wert), 0.0, 1.0)
	vollbild = bool(cfg.get_value(ABSCHNITT, "vollbild", true))
	vsync = bool(cfg.get_value(ABSCHNITT, "vsync", false))
	var grenze := int(cfg.get_value(ABSCHNITT, "bildrate", 0))
	bildrate = grenze if grenze in GRENZEN else 0
	var anteil := float(cfg.get_value(ABSCHNITT, "aufloesung", 1.0))
	aufloesung = 1.0
	for a: float in Grafik.AUFLOESUNGEN:
		if is_equal_approx(a, anteil):
			aufloesung = a
	Grafik.aufloesung = aufloesung
	Sprache.setze(str(cfg.get_value(ABSCHNITT, "sprache", Sprache.STANDARD)))


static func speichern(cfg: ConfigFile) -> void:
	cfg.set_value(ABSCHNITT, "bodycam", bodycam)
	cfg.set_value(ABSCHNITT, "helmkamera", helmkamera)
	cfg.set_value(ABSCHNITT, "wischen", wischen)
	cfg.set_value(ABSCHNITT, "visier", visier)
	cfg.set_value(ABSCHNITT, "sichtfeld", sichtfeld)
	cfg.set_value(ABSCHNITT, "lautstaerke", lautstaerke.duplicate())
	cfg.set_value(ABSCHNITT, "vollbild", vollbild)
	cfg.set_value(ABSCHNITT, "vsync", vsync)
	cfg.set_value(ABSCHNITT, "bildrate", bildrate)
	cfg.set_value(ABSCHNITT, "aufloesung", aufloesung)
	cfg.set_value(ABSCHNITT, "sprache", Sprache.aktuell)


## Stand merken und wiederherstellen (Tests sollen Jonis Einstellungen nicht verändern).
static func stand() -> Dictionary:
	var cfg := ConfigFile.new()
	speichern(cfg)
	return {"cfg": cfg}


static func zurueck(s: Dictionary) -> void:
	laden(s.cfg as ConfigFile)
	busse_anwenden()
