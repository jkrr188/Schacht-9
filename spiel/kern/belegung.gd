class_name Belegung
extends RefCounted
## Frei belegbare Steuerung (Seite „Tastenbelegung“ in den Einstellungen: ui/tastenmenue.gd). Jede Aktion hat zwei
## Plätze für Tastatur und Maus und einen fürs Gamepad. Eine Eingabe steht als kurzer Text, damit sie sich speichern
## lässt: „k87“ Taste nach ihrer Lage (physical_keycode, gilt so auf jedem Tastaturlayout), „m1“ Maustaste, „j0“
## Gamepad-Knopf, „a5+“ Gamepad-Achse in eine Richtung. Gespeichert wird nur, was vom Standard abweicht (Abschnitt
## [tasten] von user://einstellungen.cfg, über Steuerung._speichern). Fest bleiben Pause (Esc, Start), F2, F3, F4, F11
## und +/− (Steuerung.FEST). Steuerung trägt die Belegung beim Start in die InputMap ein (anwenden).

const ABSCHNITT := "tasten"
const PLAETZE := 3              ## 0 und 1: Tastatur und Maus, 2: Gamepad
const PAD := 2
## Aktionen, die sich eine Eingabe teilen dürfen, ohne dass es ein Konflikt ist: Benutzen hat Vorrang, wenn etwas in
## Reichweite ist (Waffe.nachladen fragt Spieler.benutzt_gerade); sonst lädt der Knopf nach (Gamepad: X).
const GETEILT := [["benutzen", "nachladen"]]
## Belegbare Aktionen in der Reihenfolge der Seite, je Gruppe (Titel, Aktionen).
const GRUPPEN := [
	["Bewegung", ["vor", "zurueck", "links", "rechts", "springen", "sprinten", "ducken", "schub", "lehne_l", "lehne_r"]],
	["Kampf", ["schiessen", "zielen", "nachladen", "nahkampf", "granate", "kern", "blocken", "drohne", "kuppel", "ueberladung"]],
	["Waffen", ["inspizieren", "meistermodul", "zaehler", "waffe_weiter", "waffe_zurueck", "waffe_1", "waffe_2", "waffe_3"]],
	["Bunker", ["benutzen", "korb_runter", "lampe", "ziel", "karte", "uebersicht", "sammelpunkt","armterminal","schichtpuls"]],
	["Umsehen", ["blick_hoch", "blick_runter", "blick_links", "blick_rechts"]],
]
const NAMEN := {
	"vor": "Vorwärts", "zurueck": "Rückwärts", "links": "Nach links", "rechts": "Nach rechts", "springen": "Springen",
	"sprinten": "Sprinten", "ducken": "Ducken / Rutschen", "schiessen": "Schießen", "zielen": "Zielen",
	"nachladen": "Nachladen", "nahkampf": "Nahkampf", "granate": "Handgranate", "kern": "Resonanzkern",
	"waffe_weiter": "Nächste Waffe", "waffe_zurueck": "Vorige Waffe", "waffe_1": "Waffe 1", "waffe_2": "Waffe 2",
	"waffe_3": "Waffe 3", "benutzen": "Benutzen · Korb hoch", "korb_runter": "Förderkorb runter",
	"lehne_l": "Zielen · links lehnen", "lehne_r": "Zielen · rechts lehnen",
	"lampe": "Kopflampe (Geisterschicht)",
	"drohne": "Schulterdrohne: Angriffsbefehl (Anzug Mark III)",
	"blocken": "Armschild: halten zum Blocken (Anzug ab Mark II)",
	"kuppel": "Schildkuppel: halten (Anzug Mark IV)",
	"ueberladung": "Überladung zünden (Anzug Mark V)",
	"schub": "Schubdüsen (Anzug Mark II) · auch Doppeltipp auf eine Richtung",
	"armterminal": "Armterminal", "schichtpuls": "Schichtpuls", "sammelpunkt": "Sammelpunkt", "uebersicht": "Etagenkarte", "inspizieren": "Inspizieren", "meistermodul": "Meistermodul", "zaehler": "Killcounter",
	"ziel": "Ziel wechseln (Geschichte · Nebenher · aus)", "karte": "Grubenplan",
	"blick_hoch": "Blick hoch", "blick_runter": "Blick runter", "blick_links": "Blick links", "blick_rechts": "Blick rechts",
}
## Gamepad ab Werk: Knöpfe als JOY_BUTTON_*, Achsen als [Achse, Richtung]. Linker Stick läuft, rechter sieht sich um,
## LT zielt, RT schießt; L3 rastet den Sprint ein (Spieler), R3 schlägt zu. X lädt nach oder benutzt (GETEILT).
const PAD_STANDARD := {
	"vor": [JOY_AXIS_LEFT_Y, -1], "zurueck": [JOY_AXIS_LEFT_Y, 1], "links": [JOY_AXIS_LEFT_X, -1], "rechts": [JOY_AXIS_LEFT_X, 1],
	"blick_hoch": [JOY_AXIS_RIGHT_Y, -1], "blick_runter": [JOY_AXIS_RIGHT_Y, 1],
	"blick_links": [JOY_AXIS_RIGHT_X, -1], "blick_rechts": [JOY_AXIS_RIGHT_X, 1],
	"zielen": [JOY_AXIS_TRIGGER_LEFT, 1], "schiessen": [JOY_AXIS_TRIGGER_RIGHT, 1],
	"springen": JOY_BUTTON_A, "ducken": JOY_BUTTON_B, "nachladen": JOY_BUTTON_X, "benutzen": JOY_BUTTON_X,
	"waffe_weiter": JOY_BUTTON_Y, "sprinten": JOY_BUTTON_LEFT_STICK, "nahkampf": JOY_BUTTON_RIGHT_STICK,
	"granate": JOY_BUTTON_LEFT_SHOULDER, "kern": JOY_BUTTON_RIGHT_SHOULDER,
	"korb_runter": JOY_BUTTON_DPAD_DOWN, "waffe_zurueck": JOY_BUTTON_DPAD_LEFT, "lampe": JOY_BUTTON_DPAD_UP,
	"ziel": JOY_BUTTON_BACK, "karte": JOY_BUTTON_DPAD_RIGHT,
}
## Totzone der Aktionen; Bewegen und Umsehen rechnen mit der kleinen, damit der Stick fein bleibt.
const TOTZONE := 0.3
const TOTZONE_STICK := 0.15
const STICK := ["vor", "zurueck", "links", "rechts", "blick_hoch", "blick_runter", "blick_links", "blick_rechts"]
const LAUFEN := ["vor", "links", "zurueck", "rechts"]
const BLICK := ["blick_hoch", "blick_links", "blick_runter", "blick_rechts"]
## Ab diesem Ausschlag zählt eine Achse beim Belegen (und als Wechsel aufs Gamepad).
const ACHSE_SCHWELLE := 0.6

## Namen der Tasten, die Godot englisch oder gar nicht benennt (Pfeile, Leertaste …); übersetzt über Englisch.TEXTE.
const TASTEN := {
	KEY_SPACE: "Leertaste", KEY_CTRL: "Strg", KEY_SHIFT: "Shift", KEY_ALT: "Alt", KEY_TAB: "Tab", KEY_META: "Super",
	KEY_CAPSLOCK: "Feststelltaste", KEY_ENTER: "Enter", KEY_KP_ENTER: "Enter", KEY_BACKSPACE: "Rücktaste",
	KEY_DELETE: "Entf", KEY_INSERT: "Einfg", KEY_HOME: "Pos1", KEY_END: "Ende", KEY_PAGEUP: "Bild ↑", KEY_PAGEDOWN: "Bild ↓",
	KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→",
}
const MAUSTASTEN := {
	MOUSE_BUTTON_LEFT: "Linksklick", MOUSE_BUTTON_RIGHT: "Rechtsklick", MOUSE_BUTTON_MIDDLE: "Mausrad-Klick",
	MOUSE_BUTTON_WHEEL_UP: "Mausrad hoch", MOUSE_BUTTON_WHEEL_DOWN: "Mausrad runter", MOUSE_BUTTON_WHEEL_LEFT: "Mausrad links",
	MOUSE_BUTTON_WHEEL_RIGHT: "Mausrad rechts", MOUSE_BUTTON_XBUTTON1: "Maustaste 4", MOUSE_BUTTON_XBUTTON2: "Maustaste 5",
}
## Gamepad-Knöpfe in Xbox-Schreibweise und (Sony-Pads) mit den Namen der PlayStation-Knöpfe.
const KNOEPFE := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_GUIDE: "Home", JOY_BUTTON_START: "Start", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_DPAD_UP: "Steuerkreuz ↑",
	JOY_BUTTON_DPAD_DOWN: "Steuerkreuz ↓", JOY_BUTTON_DPAD_LEFT: "Steuerkreuz ←", JOY_BUTTON_DPAD_RIGHT: "Steuerkreuz →",
	JOY_BUTTON_MISC1: "Share", JOY_BUTTON_PADDLE1: "P1", JOY_BUTTON_PADDLE2: "P2", JOY_BUTTON_PADDLE3: "P3",
	JOY_BUTTON_PADDLE4: "P4", JOY_BUTTON_TOUCHPAD: "Touchpad",
}
const KNOEPFE_SONY := {
	JOY_BUTTON_A: "Kreuz", JOY_BUTTON_B: "Kreis", JOY_BUTTON_X: "Quadrat", JOY_BUTTON_Y: "Dreieck", JOY_BUTTON_BACK: "Share",
	JOY_BUTTON_START: "Options", JOY_BUTTON_GUIDE: "PS", JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
}
const ACHSEN := {"0-": "LS ←", "0+": "LS →", "1-": "LS ↑", "1+": "LS ↓", "2-": "RS ←", "2+": "RS →", "3-": "RS ↑",
	"3+": "RS ↓", "4+": "LT", "5+": "RT", "4-": "LT", "5-": "RT"}
const ACHSEN_SONY := {"4+": "L2", "5+": "R2", "4-": "L2", "5-": "R2"}

static var plaetze := {}   ## Aktion → Array mit PLAETZE Texten („“ = frei)
static var sony := false   ## Namen der PlayStation-Knöpfe zeigen (Steuerung merkt sich, welches Pad zuletzt drückte)


## Alle belegbaren Aktionen in der Reihenfolge der Seite.
static func aktionen() -> Array[String]:
	var liste: Array[String] = []
	for gruppe: Array in GRUPPEN:
		for a: String in gruppe[1]:
			liste.append(a)
	return liste


## Belegung ab Werk: Tasten aus Steuerung.BELEGUNG, Maustasten aus Steuerung.MAUS, Gamepad aus PAD_STANDARD.
static func standard() -> Dictionary:
	var s := {}
	for a in aktionen():
		var tasten: Array[String] = []
		for taste: Key in Steuerung.BELEGUNG.get(a, []):
			tasten.append("k%d" % taste)
		if Steuerung.MAUS.has(a):
			tasten.append("m%d" % int(Steuerung.MAUS[a]))
		var reihe := ["", "", ""]
		for i in mini(tasten.size(), PAD):
			reihe[i] = tasten[i]
		var p: Variant = PAD_STANDARD.get(a)
		if p is Array:
			reihe[PAD] = "a%d%s" % [p[0], "+" if p[1] > 0 else "-"]
		elif p != null:
			reihe[PAD] = "j%d" % int(p)
		s[a] = reihe
	return s


static func zuruecksetzen() -> void:
	plaetze = standard()


## Belegt einen Platz („“ leert ihn). Gibt false zurück, wenn die Eingabe dort nicht hingehört oder fest belegt ist.
static func setze(aktion: String, platz: int, code: String) -> bool:
	_sicher()
	if not plaetze.has(aktion) or platz < 0 or platz >= PLAETZE:
		return false
	if code != "" and (not passt(code, platz) or fest(code)):
		return false
	(plaetze[aktion] as Array)[platz] = code
	return true


static func code_bei(aktion: String, platz: int) -> String:
	_sicher()
	var reihe: Array = plaetze.get(aktion, [])
	return String(reihe[platz]) if platz < reihe.size() else ""


## Eingabe als Text („“, wenn sie sich nicht belegen lässt: losgelassene Tasten, kleine Stickbewegungen …).
static func code_von(e: InputEvent) -> String:
	if e is InputEventKey and e.pressed and not e.echo:
		var k := (e as InputEventKey).physical_keycode
		return "k%d" % k if k != KEY_NONE else ""
	if e is InputEventMouseButton and e.pressed:
		return "m%d" % (e as InputEventMouseButton).button_index
	if e is InputEventJoypadButton and e.pressed:
		return "j%d" % (e as InputEventJoypadButton).button_index
	if e is InputEventJoypadMotion and absf(e.axis_value) >= ACHSE_SCHWELLE:
		var m := e as InputEventJoypadMotion
		return "a%d%s" % [m.axis, "+" if m.axis_value > 0.0 else "-"]
	return ""


## Ereignis für die InputMap (für alle Geräte: zweites Gamepad, beide Strg-Tasten …). null bei kaputtem Text.
static func ereignis(code: String) -> InputEvent:
	if code.length() < 2:
		return null
	var art := code[0]
	var rest := code.substr(1)
	if art == "a":
		var richtung := rest.right(1)
		var achse := rest.left(-1)
		if richtung not in ["+", "-"] or not achse.is_valid_int() or int(achse) < 0 or int(achse) >= JOY_AXIS_SDL_MAX:
			return null
		var m := InputEventJoypadMotion.new()
		m.device = -1
		m.axis = int(achse) as JoyAxis
		m.axis_value = 1.0 if richtung == "+" else -1.0
		return m
	if not rest.is_valid_int():
		return null
	var n := int(rest)
	match art:
		"k":
			if n <= 0:
				return null
			var k := InputEventKey.new()
			k.device = -1
			k.physical_keycode = n as Key
			return k
		"m":
			if n <= 0 or n > MOUSE_BUTTON_XBUTTON2:
				return null
			var b := InputEventMouseButton.new()
			b.device = -1
			b.button_index = n as MouseButton
			return b
		"j":
			if n < 0 or n >= JOY_BUTTON_SDL_MAX:
				return null
			var j := InputEventJoypadButton.new()
			j.device = -1
			j.button_index = n as JoyButton
			return j
	return null


## Gehört die Eingabe auf diesen Platz? (Tastatur und Maus auf 0 und 1, Gamepad auf 2.)
static func passt(code: String, platz: int) -> bool:
	if ereignis(code) == null:
		return false
	var vom_pad := code[0] in ["j", "a"]
	return vom_pad == (platz == PAD)


## Fest belegte Eingaben (Pause, F-Tasten) lassen sich nicht vergeben.
static func fest(code: String) -> bool:
	if code == "j%d" % JOY_BUTTON_START:
		return true
	for a: String in Steuerung.FEST:
		for taste: Key in Steuerung.BELEGUNG.get(a, []):
			if code == "k%d" % taste:
				return true
	return false


## Aktionen mit doppelt belegten Eingaben: Aktion → Liste der anderen Aktionen, die sich eine Eingabe mit ihr teilen
## (erlaubte Paare aus GETEILT zählen nicht).
static func konflikte() -> Dictionary:
	_sicher()
	var wer := {}   # Code → Aktionen
	for a: String in plaetze:
		for code: String in plaetze[a]:
			if code == "":
				continue
			if not wer.has(code):
				wer[code] = []
			if a not in wer[code]:
				(wer[code] as Array).append(a)
	var ergebnis := {}
	for code: String in wer:
		var liste: Array = wer[code]
		for a: String in liste:
			for b: String in liste:
				if a != b and not _geteilt(a, b):
					if not ergebnis.has(a):
						ergebnis[a] = []
					if b not in ergebnis[a]:
						(ergebnis[a] as Array).append(b)
	return ergebnis


## Teilt diese Aktion einen Platz mit einer anderen? (Für die Anzeige der Seite: welcher Platz ist doppelt.)
static func doppelt(aktion: String, platz: int) -> Array[String]:
	var code := code_bei(aktion, platz)
	var andere: Array[String] = []
	if code == "":
		return andere
	for a: String in plaetze:
		if a != aktion and code in plaetze[a] and not _geteilt(a, aktion):
			andere.append(a)
	return andere


static func _geteilt(a: String, b: String) -> bool:
	for paar: Array in GETEILT:
		if a in paar and b in paar:
			return true
	return false


## Name einer Eingabe für die Anzeige („“ für einen leeren Platz).
static func text(code: String) -> String:
	var e := ereignis(code)
	if e == null:
		return ""
	if e is InputEventKey:
		var k := (e as InputEventKey).physical_keycode
		if DisplayServer.get_name() != "headless":
			var auf_der_taste := DisplayServer.keyboard_get_label_from_physical(k)   # deutsches Layout: Lage Y zeigt Z
			if auf_der_taste != KEY_NONE:
				k = auf_der_taste
		if TASTEN.has(k):
			return Sprache.t(TASTEN[k])
		return OS.get_keycode_string(k)
	if e is InputEventMouseButton:
		return Sprache.t(MAUSTASTEN.get((e as InputEventMouseButton).button_index, "Maustaste"))
	if e is InputEventJoypadButton:
		var nr := (e as InputEventJoypadButton).button_index
		if sony and KNOEPFE_SONY.has(nr):
			return Sprache.t(KNOEPFE_SONY[nr])
		return Sprache.t(KNOEPFE[nr]) if KNOEPFE.has(nr) else Sprache.t("Knopf %d") % nr
	var achse := code.substr(1)
	if sony and ACHSEN_SONY.has(achse):
		return ACHSEN_SONY[achse]
	return ACHSEN.get(achse, Sprache.t("Achse %s") % achse)


## Name eines Gamepad-Knopfs („A“ oder an Sony-Pads „Kreuz“), für feste Hinweise wie im Pausenmenü.
static func knopf(nr: JoyButton) -> String:
	return text("j%d" % nr)


## Name der Eingabe einer Aktion fürs Gerät, das gerade spielt (erster belegter Platz), „–“ ohne Belegung.
static func text_von(aktion: String, pad: bool) -> String:
	var bereich := [PAD] if pad else [0, 1]
	for platz: int in bereich:
		var t := text(code_bei(aktion, platz))
		if t != "":
			return t
	return "–"


## Die vier Laufrichtungen zusammengefasst: „WASD“, „LS“ oder einzeln „↑ ← ↓ →“.
static func laufen_text(pad: bool) -> String:
	return richtungen_text(LAUFEN, pad)


## Vier Richtungen (hoch, links, runter, rechts) in einem Wort: „WASD“, „RS“ oder die vier Namen.
static func richtungen_text(vier: Array, pad: bool) -> String:
	var teile: Array[String] = []
	for a: String in vier:
		teile.append(text_von(a, pad))
	if teile.all(func(t: String): return t.length() == 1 and t != "–"):
		return "".join(teile)
	var stick := teile[0].get_slice(" ", 0)
	if teile.all(func(t: String): return t.get_slice(" ", 0) == stick and t.contains(" ")):
		return stick
	return " ".join(teile)


## Trägt die Belegung in die InputMap ein (alte Ereignisse der belegbaren Aktionen fliegen raus).
static func anwenden() -> void:
	_sicher()
	for a: String in plaetze:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		InputMap.action_set_deadzone(a, TOTZONE_STICK if a in STICK else TOTZONE)
		InputMap.action_erase_events(a)
		for code: String in plaetze[a]:
			var e := ereignis(code)
			if e:
				InputMap.action_add_event(a, e)


static func laden(cfg: ConfigFile) -> void:
	plaetze = standard()
	if not cfg.has_section(ABSCHNITT):
		return
	for a: String in cfg.get_section_keys(ABSCHNITT):
		var wert: Variant = cfg.get_value(ABSCHNITT, a)
		if not plaetze.has(a) or not (wert is Array or wert is PackedStringArray) or wert.size() != PLAETZE:
			continue
		for platz in PLAETZE:
			var code: Variant = wert[platz]
			var sauber := String(code) if code is String and (code == "" or (passt(code, platz) and not fest(code))) else ""
			(plaetze[a] as Array)[platz] = sauber


## Schreibt nur die Aktionen, die vom Standard abweichen; ohne Abweichung verschwindet der Abschnitt.
static func speichern(cfg: ConfigFile) -> void:
	_sicher()
	if cfg.has_section(ABSCHNITT):
		cfg.erase_section(ABSCHNITT)
	var ab_werk := standard()
	for a: String in plaetze:
		if plaetze[a] != ab_werk[a]:
			var reihe := []
			reihe.append_array(plaetze[a])
			cfg.set_value(ABSCHNITT, a, reihe)


static func _sicher() -> void:
	if plaetze.is_empty():
		plaetze = standard()


## Stand merken und wiederherstellen (Tests sollen Jonis Belegung nicht verändern).
static func stand() -> Dictionary:
	_sicher()
	return plaetze.duplicate(true)


static func zurueck(s: Dictionary) -> void:
	plaetze = s.duplicate(true)
	anwenden()
