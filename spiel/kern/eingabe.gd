class_name Steuerung
extends Node
## Autoload „Eingabe“: Tastenbelegung, Mausfang, Pause, Vollbild, Mausempfindlichkeit, Grafikstufe, Schwierigkeit und Startwaffe.
## Die belegbaren Aktionen (frei belegbar für Tastatur, Maus und Gamepad) verwaltet kern/belegung.gd; hier stehen ihre
## Tasten ab Werk (BELEGUNG, MAUS) und die festen (FEST). Gamepad: Start hält an, A/B bestätigen und schließen in
## Menüs; welches Gerät zuletzt gespielt hat (pad_aktiv), bestimmt die Tastennamen im HUD (taste).
## Esc hält das Spiel an; das Pausenmenü dazu (Weiter, Einstellungen, Hauptmenü) hängt am HUD (ui/pausenmenue.gd).
## Im Hauptmenü (Gruppe „menue“) bleibt die Maus frei und es gibt keine Pause; F3 führt aus jeder Map dorthin zurück.
## Einstellungen werden in user://einstellungen.cfg gespeichert (~/.local/share/schacht-9/).

const BELEGUNG := {
	"vor": [KEY_W], "zurueck": [KEY_S], "links": [KEY_A], "rechts": [KEY_D],
	"lehne_l": [KEY_Y], "lehne_r": [KEY_X],
	"springen": [KEY_SPACE], "sprinten": [KEY_SHIFT], "ducken": [KEY_CTRL, KEY_C],
	"nachladen": [KEY_R], "benutzen": [KEY_E], "vollbild": [KEY_F11], "pause": [KEY_ESCAPE], "grafik": [KEY_F2],
	"szene": [KEY_F3], "messwerte": [KEY_F4], "waffe_1": [KEY_1], "waffe_2": [KEY_2], "waffe_3": [KEY_3],
	"granate": [KEY_G], "kern": [KEY_Q], "korb_runter": [KEY_F], "nahkampf": [KEY_V], "lampe": [KEY_T],
	"schub": [KEY_ALT], "drohne": [KEY_Z], "kuppel": [KEY_N], "armterminal": [KEY_U], "schichtpuls": [KEY_H], "ziel": [KEY_B], "uebersicht": [KEY_TAB], "inspizieren": [KEY_I], "meistermodul": [KEY_J], "zaehler": [KEY_K], "sammelpunkt": [KEY_P], "karte": [KEY_M],
}
## Diese Tasten zählen nach dem aufgedruckten Zeichen (deutsches Layout: + neben Ü, - neben .)
const ZEICHEN := {"maus_schneller": [KEY_PLUS, KEY_KP_ADD], "maus_langsamer": [KEY_MINUS, KEY_KP_SUBTRACT]}
const MAUS := {"blocken": MOUSE_BUTTON_XBUTTON1, "ueberladung": MOUSE_BUTTON_MIDDLE, "schiessen": MOUSE_BUTTON_LEFT, "zielen": MOUSE_BUTTON_RIGHT,
	"waffe_weiter": MOUSE_BUTTON_WHEEL_DOWN, "waffe_zurueck": MOUSE_BUTTON_WHEEL_UP}
## Nicht belegbar: Diese Tasten (und Start am Gamepad) gelten immer.
const FEST := ["vollbild", "pause", "grafik", "szene", "messwerte"]
const PAD_STUFE_MIN := 0.3
const PAD_STUFE_MAX := 3.0
const DATEI := "user://einstellungen.cfg"
const MENUE := "res://ui/menue.tscn"
const GRUPPE_MENUE := &"menue"
const BUNKER := "res://maps/bunker/bunker.tscn"
const KOLONIE := "res://maps/bunker/kolonie/kolonie.tscn"   ## Zechenkolonie unter Tage (eine Etage, Räume wandeln sich)
const GRUBE := "res://maps/grube/grube.tscn"
const SCHIESSSTAND := "res://maps/schiessstand/schiessstand.tscn"
const WELLEN := "wellen"                ## Modi im Bunker: Wellen (modi/wellen/), Run (modi/runs/) oder Geisterschicht
const RUN := "run"
const GEISTER := "geister"              ## Gruselmodus: Wellen im dunklen Bunker mit Kopflampe (modi/geisterschicht/)
const GRUND_EMPFINDLICHKEIT := 0.0012   ## Bogenmaß pro Mauspunkt bei Stufe 1.0
const SPERRE_NACH_FANG_MS := 200        ## so lange zählt ein Klick nach dem Zurückholen nicht als Schuss

static var maus_stufe := 1.0
static var empfindlichkeit := GRUND_EMPFINDLICHKEIT
static var empfindlichkeit_visier := GRUND_EMPFINDLICHKEIT * 0.7
static var visier_faktor := 0.7                   ## Maus beim Zielen im Verhältnis zur Hüfte
static var grafik_stufe := Grafik.HOCH
static var schwierigkeit := Wellen.Stufe.NORMAL   ## gilt ab der nächsten Partie bzw. Welle
static var guide := true
static var ausfahrten := 0
static var modus := WELLEN                        ## Modus im Bunker, wählt das Hauptmenü (nicht gespeichert)
static var startwaffe := Arsenal.START            ## Kennung der Waffe, mit der man in jede Map startet
static var nahkampf := Nahkampf.START             ## Nahkampfwaffe (V), mit der man in jede Map startet
static var frei := true                           ## freier Modus: Startwaffe mit Aufsätzen und Resonanz aus dem Editor
static var skilltree := Skilltree.new()
static var herausforderungen := Herausforderungen.new()   ## Bestwerte, Herausforderungen und Lackierungen
static var ausruestung := {}                      ## Kennung → Eintrag aus dem Waffeneditor (siehe Ausruestung)
static var messwerte := false                     ## F4: Messwerte (Grafikkarte, Prozessor, Draw Calls) neben der Bildrate
static var meldung := ""
static var meldung_bis := 0
static var _gefangen_seit := 0
static var pad_aktiv := false                     ## zuletzt mit dem Gamepad gespielt (sonst Tastatur und Maus)
static var tasten_stand := 0                      ## zählt hoch, wenn Gerät oder Belegung wechseln (HUD schreibt dann neu)
static var pad_stufe := 1.0                       ## Tempo des Umsehens mit dem rechten Stick
static var blick_umkehren := false                ## hoch und runter vertauscht (Maus und Gamepad)
static var zielhilfe := true                      ## Gamepad: Blick über Gegnern etwas langsamer (kern/gamepad.gd)
static var _bestwerte_offen := false              ## Bestwerte der Grube sind noch nicht gespeichert


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for aktion: String in FEST:
		_aktion(aktion)
		for taste in BELEGUNG[aktion]:
			var e := InputEventKey.new()
			e.physical_keycode = taste
			InputMap.action_add_event(aktion, e)
	for aktion in ZEICHEN:
		_aktion(aktion)
		for taste in ZEICHEN[aktion]:
			var e := InputEventKey.new()
			e.keycode = taste
			InputMap.action_add_event(aktion, e)
	# Gamepad: Start hält an, in Menüs bestätigt A und B geht zurück (das Steuerkreuz und der linke Stick wandern schon)
	for paar: Array in [["pause", JOY_BUTTON_START], ["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var knopf := InputEventJoypadButton.new()
		knopf.device = -1
		knopf.button_index = paar[1]
		InputMap.action_add_event(paar[0], knopf)
	Belegung.zuruecksetzen()
	Belegung.anwenden()
	# neue Busse („Raum“ entsteht erst in einer Map) bekommen ihre Lautstärke aus den Einstellungen
	AudioServer.bus_layout_changed.connect(_busse_neu, CONNECT_DEFERRED)
	AudioServer.bus_renamed.connect(_bus_umbenannt, CONNECT_DEFERRED)
	Sprache.setze(Sprache.STANDARD)   # Deutsch, auch auf einem englischen System; die gespeicherte Wahl lädt _laden
	_laden()


func _busse_neu() -> void:
	Einstellungen.busse_anwenden()


func _bus_umbenannt(_nummer: int, _alt: StringName, _neu: StringName) -> void:
	Einstellungen.busse_anwenden()


func _aktion(name: String) -> void:
	if not InputMap.has_action(name):
		InputMap.add_action(name)


## Merkt sich, ob zuletzt Gamepad oder Tastatur/Maus gespielt hat (für die Tastennamen), und gibt einem Menü, das
## gerade keinen Fokus hat, einen, sobald das Gamepad drückt.
func _input(event: InputEvent) -> void:
	var vom_pad := event is InputEventJoypadButton or (event is InputEventJoypadMotion
		and absf((event as InputEventJoypadMotion).axis_value) >= Belegung.ACHSE_SCHWELLE)
	var von_tasten := event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion
		and (event as InputEventMouseMotion).relative.length() > 6.0)
	if vom_pad:
		var sony := _sony(event.device)
		if not pad_aktiv or sony != Belegung.sony:
			pad_aktiv = true
			Belegung.sony = sony
			tasten_stand += 1
		if not ist_gefangen() and _fokus_sichern():
			get_viewport().set_input_as_handled()   # der erste Druck weckt das Menü nur, er wählt noch nichts
	elif von_tasten and pad_aktiv:
		pad_aktiv = false
		tasten_stand += 1


## Pads von Sony heißen „PS4 Controller“, „DualSense Wireless Controller“ …
static func _sony(geraet: int) -> bool:
	var name := Input.get_joy_name(geraet).to_lower()
	for wort: String in ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense", "sony"]:
		if name.contains(wort):
			return true
	return false


## Ohne Fokus kann das Gamepad in einem Menü nichts wählen: das oberste sichtbare Bedienelement bekommt ihn.
## Gibt true zurück, wenn es dafür einen Fokus setzen musste.
func _fokus_sichern() -> bool:
	var ansicht := get_viewport()
	if ansicht.gui_get_focus_owner() != null:
		return false
	var oben: Control = null
	for n in get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		if c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree() and not (c is BaseButton and (c as BaseButton).disabled):
			oben = c   # was später im Baum steht, liegt obenauf
	if oben:
		oben.grab_focus()
	return oben != null


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("vollbild"):
		Einstellungen.setze_vollbild(get_window().mode == Window.MODE_WINDOWED)
		_speichern()
	elif event.is_action_pressed("grafik"):
		setze_grafik((grafik_stufe + 1) % Grafik.NAMEN.size())
		melden(tr("Grafik: %s") % tr(Grafik.NAMEN[grafik_stufe]))
	elif event.is_action_pressed("messwerte"):
		setze_messwerte(not messwerte)
	elif im_menue():
		return
	elif event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().paused = true
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		weiter()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("szene"):
		zum_menue()
	elif event.is_action_pressed("maus_schneller", true) or event.is_action_pressed("maus_langsamer", true):
		var faktor := 1.1 if event.is_action("maus_schneller") else 1.0 / 1.1
		setze_maus_stufe(maus_stufe * faktor)
		melden(tr("Mausempfindlichkeit: %.2f") % maus_stufe)
		_speichern()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _bestwerte_offen:
		_speichern()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree() and not im_menue():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().paused = true


## Maus fangen (beim Start einer Map und nach einem Klick ins Fenster). Ohne Bildschirm nichts tun.
static func fangen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_gefangen_seit = Time.get_ticks_msec()


## Läuft gerade das Hauptmenü?
static func im_menue() -> bool:
	var baum := Engine.get_main_loop() as SceneTree
	return baum != null and baum.current_scene != null and baum.current_scene.is_in_group(GRUPPE_MENUE)


## Map starten (aus dem Menü) bzw. zurück ins Hauptmenü (F3).
static func wechseln(pfad: String) -> void:
	var baum := Engine.get_main_loop() as SceneTree
	if _bestwerte_offen:
		_speichern()   # Bestwerte aus der Zombie-Grube
	baum.paused = false
	baum.change_scene_to_file(pfad)


static func zum_menue() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	wechseln(MENUE)


## Pause beenden: Maus fangen und weiterspielen (Klick ins Fenster oder „Weiter“ im Pausenmenü).
static func weiter() -> void:
	fangen()
	(Engine.get_main_loop() as SceneTree).paused = false


static func setze_maus_stufe(wert: float) -> void:
	maus_stufe = clampf(wert, 0.2, 5.0)
	empfindlichkeit = GRUND_EMPFINDLICHKEIT * maus_stufe
	empfindlichkeit_visier = empfindlichkeit * visier_faktor


## Maus beim Zielen im Verhältnis zur Hüfte (0,7 = etwas ruhiger).
static func setze_visier_faktor(wert: float) -> void:
	visier_faktor = clampf(wert, 0.3, 1.5)
	empfindlichkeit_visier = empfindlichkeit * visier_faktor


## Grafikstufe wählen (F2 oder Einstellungsmenü), sofort anwenden und speichern.
## Tempo des Umsehens mit dem rechten Stick (Gamepad).
static func setze_pad_stufe(wert: float) -> void:
	pad_stufe = clampf(wert, PAD_STUFE_MIN, PAD_STUFE_MAX)


## Name der Taste (oder des Gamepad-Knopfs, wenn zuletzt das Gamepad gespielt hat), die eine Aktion auslöst: „E“, „X“, „–“.
static func taste(aktion: String) -> String:
	return Belegung.text_von(aktion, pad_aktiv)


## Setzt die Tasten der Belegung in einen Text ein: „{korb_runter} nach unten“ wird „F nach unten“ (am Gamepad
## „Steuerkreuz ↓ nach unten“). So schreiben Maps Hinweise, ohne eine Taste fest zu nennen.
static func tasten_einsetzen(text: String) -> String:
	if not text.contains("{"):
		return text
	for aktion in Belegung.aktionen():
		text = text.replace("{%s}" % aktion, taste(aktion))
	return text


## Belegung geändert (Seite Tastenbelegung): in die InputMap und das HUD schreibt seine Hinweise neu.
static func belegung_anwenden() -> void:
	Belegung.anwenden()
	tasten_stand += 1


static func setze_grafik(stufe: int) -> void:
	grafik_stufe = clampi(stufe, 0, Grafik.NAMEN.size() - 1)
	Grafik.anwenden(Engine.get_main_loop() as SceneTree, grafik_stufe)
	_speichern()


## Messwerte neben der Bildrate (F4 oder Einstellungsmenü); wird nicht gespeichert.
static func setze_messwerte(an: bool) -> void:
	messwerte = an
	var baum := Engine.get_main_loop() as SceneTree
	RenderingServer.viewport_set_measure_render_time(baum.root.get_viewport_rid(), an)


static func ist_gefangen() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


## Steuerung aktiv und nicht gerade erst per Klick zurückgeholt (der Klick soll keinen Schuss auslösen).
static func darf_schiessen() -> bool:
	return ist_gefangen() and Time.get_ticks_msec() - _gefangen_seit > SPERRE_NACH_FANG_MS


static func setze_schwierigkeit(stufe: int) -> void:
	schwierigkeit = clampi(stufe, 0, Wellen.STUFEN_NAMEN.size() - 1)
	_speichern()


static func setze_startwaffe(name: String) -> void:
	startwaffe = name if name in Arsenal.startwahl(frei) else Arsenal.START
	_speichern()


static func setze_frei(an: bool) -> void:
	frei = an
	if startwaffe not in Arsenal.startwahl(frei):
		startwaffe = Arsenal.START
	_speichern()


static func setze_nahkampf(id: String) -> void:
	nahkampf = id if id in Nahkampf.startwahl(frei) else Nahkampf.START
	_speichern()


## Nahkampfwaffe zum Start (Sonderstücke nur im freien Modus).
static func nahkampf_start() -> String:
	return nahkampf if nahkampf in Nahkampf.startwahl(frei) else Nahkampf.START


## Ende einer Partie im Bunker: Bestwerte nachführen und Herausforderungen belohnen. Gibt die Zeilen fürs Endbild
## zurück (neue Bestwerte, geschaffte Herausforderungen). Speichern macht der Aufrufer.
static func partie_melden(statistik: Dictionary) -> PackedStringArray:
	var zeilen := herausforderungen.partie_melden(statistik, schwierigkeit)
	for id in herausforderungen.abholen(skilltree):
		zeilen.append(Herausforderungen.zeile(id))
	return zeilen


## Zechenkolonie: ein Ergebnis mitten in der Schicht melden. Gibt die Zeilen der dabei geschafften Herausforderungen
## zurück; was sie freischalten, ist sofort im Topf.
static func kolonie_melden(schluessel: String, zahl := 1.0) -> PackedStringArray:
	herausforderungen.eintragen(schluessel, zahl)
	_bestwerte_offen = true
	var zeilen := PackedStringArray()
	for id in herausforderungen.abholen(skilltree):
		zeilen.append(Herausforderungen.zeile(id))
	if not zeilen.is_empty():
		_speichern()
	return zeilen


## Zechenkolonie: Der Spieler ist zum ersten Mal in diesem falschen Raum (Raumbuch im Menü).
static func raum_gesehen(raum: String) -> void:
	if raum not in herausforderungen.gesehen:
		herausforderungen.gesehen.append(raum)
		_bestwerte_offen = true


## Zombie-Grube: Punkte und Serie laufend melden. Gibt die Zeilen der dabei geschafften Herausforderungen zurück
## (dann wird gleich gespeichert, sonst erst beim Verlassen der Map).
static func grube_melden(punkte: int, beste_serie: int) -> PackedStringArray:
	herausforderungen.grube_melden(punkte, beste_serie)
	_bestwerte_offen = true
	var zeilen := PackedStringArray()
	for id in herausforderungen.abholen(skilltree):
		zeilen.append(Herausforderungen.zeile(id))
	if not zeilen.is_empty():
		_speichern()
	return zeilen


## Ausrüstung einer Waffe aus dem Editor (bereinigt; leer, wenn nichts gewählt).
static func ausruestung_von(kennung: String) -> Dictionary:
	return Ausruestung.bereinigen(kennung, ausruestung.get(kennung, {}))


static func setze_ausruestung(kennung: String, eintrag: Dictionary) -> void:
	var e := Ausruestung.bereinigen(kennung, eintrag)
	if e.aufsaetze.is_empty() and e.resonanz == "":
		ausruestung.erase(kennung)
	else:
		ausruestung[kennung] = e
	_speichern()


## Beim Spawn: im freien Modus bekommt die Startwaffe ihre Ausrüstung aus dem Editor, im normalen bleibt sie nackt.
static func ausruesten(w: Waffe) -> void:
	if w and frei:
		Ausruestung.anwenden(w, ausruestung_von(Arsenal.kennung(w.daten)))


## Daten der gewählten Startwaffe (für Bunker, Grube und Schießstand).
static func startwaffe_daten() -> WaffenDaten:
	return Arsenal.daten(startwaffe if startwaffe in Arsenal.startwahl(frei) else Arsenal.START)


static func melden(text: String) -> void:
	meldung = text
	meldung_bis = Time.get_ticks_msec() + 1800


func _laden() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(DATEI) != OK:
		Einstellungen.anwenden()
		return
	guide = bool(cfg.get_value("schacht", "guide", true))
	ausfahrten = maxi(0, int(cfg.get_value("schacht", "ausfahrten", 0)))
	Belegung.laden(cfg)
	Belegung.anwenden()
	setze_pad_stufe(float(cfg.get_value("pad", "stufe", 1.0)))
	zielhilfe = bool(cfg.get_value("pad", "zielhilfe", true))
	blick_umkehren = bool(cfg.get_value("maus", "umkehren", false))
	skilltree.laden(cfg)
	herausforderungen.laden(cfg)
	herausforderungen.eintragen("wellen_welle", skilltree.beste_welle)   # Bestwert aus der Zeit vor den Herausforderungen
	Einstellungen.laden(cfg)
	Einstellungen.anwenden()
	visier_faktor = clampf(float(cfg.get_value("maus", "visier", 0.7)), 0.3, 1.5)
	setze_maus_stufe(float(cfg.get_value("maus", "stufe", 1.0)))
	grafik_stufe = clampi(int(cfg.get_value("grafik", "stufe", Grafik.HOCH)), 0, Grafik.NAMEN.size() - 1)
	schwierigkeit = clampi(int(cfg.get_value("partie", "schwierigkeit", Wellen.Stufe.NORMAL)), 0, Wellen.STUFEN_NAMEN.size() - 1)
	var waffe := str(cfg.get_value("partie", "startwaffe", Arsenal.START))
	frei = bool(cfg.get_value("editor", "frei", true))
	startwaffe = waffe if waffe in Arsenal.startwahl(frei) else Arsenal.START
	var hieb := str(cfg.get_value("partie", "nahkampf", Nahkampf.START))
	nahkampf = hieb if hieb in Nahkampf.ALLE else Nahkampf.START
	var gespeichert: Variant = cfg.get_value("editor", "ausruestung", {})
	ausruestung = {}
	if gespeichert is Dictionary:
		for kennung: Variant in gespeichert:
			if kennung is String and kennung in Arsenal.startwahl(true):
				ausruestung[kennung] = Ausruestung.bereinigen(kennung, gespeichert[kennung])


## Speichert alles in user://einstellungen.cfg. Die Datei wird vorher gelesen: Was dort sonst noch steht, bleibt stehen.
static func _speichern() -> void:
	var cfg := ConfigFile.new()
	cfg.load(DATEI)
	_eintragen(cfg)
	_bestwerte_offen = false
	cfg.save(DATEI)


static func _eintragen(cfg: ConfigFile) -> void:
	cfg.set_value("schacht","guide",guide)
	cfg.set_value("schacht","ausfahrten",ausfahrten)
	cfg.set_value("maus", "stufe", maus_stufe)
	cfg.set_value("maus", "visier", visier_faktor)
	cfg.set_value("maus", "umkehren", blick_umkehren)
	cfg.set_value("pad", "stufe", pad_stufe)
	cfg.set_value("pad", "zielhilfe", zielhilfe)
	Belegung.speichern(cfg)
	cfg.set_value("grafik", "stufe", grafik_stufe)
	cfg.set_value("partie", "schwierigkeit", schwierigkeit)
	cfg.set_value("partie", "startwaffe", startwaffe)
	cfg.set_value("partie", "nahkampf", nahkampf)
	cfg.set_value("editor", "frei", frei)
	cfg.set_value("editor", "ausruestung", ausruestung)
	skilltree.speichern(cfg)
	herausforderungen.speichern(cfg)
	Einstellungen.speichern(cfg)
