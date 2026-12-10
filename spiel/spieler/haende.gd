class_name Haende
extends Node3D
## Hände in der Ich-Perspektive: Handschuhe und Ärmel des Schutzanzugs aus Kästen (wie die Blockmänner).
## Hängen im Halter der Waffe und machen deren Rückstoß, Schwanken und Ziehen mit. Die rechte Hand hält den Griff,
## die linke stützt (Pistole) oder liegt am Handschutz (lange Waffen). Beim Nachladen führt die linke Hand das Magazin:
## greifen, herausziehen, neues holen, einsetzen, durchladen. Patrone für Patrone holt sie Patronen vom Gürtel.
## Der Ablauf (ablauf, patronentakt) ist reine Rechnung und wird headless getestet.

const ANZUG := Color(0.78, 0.42, 0.1)        ## wie der Schutzanzug an der Anzugstation
const GUMMI := Color(0.035, 0.037, 0.04)
const GREIFEN := 0.13                         ## Anteil des Nachladens, bis die Hand am Magazin ist
const HERAUS := 0.30                          ## … bis das alte Magazin unten aus dem Bild ist
const GROESSE := 0.72                         ## die Waffen sind etwas kleiner als echte, die Hände passen dazu
const FOLGEN := 22.0                          ## wie straff die Hand ihrem Ziel folgt

## Orte im Halter (Meter, Lauf nach -Z, Griff am Ursprung); setzt die Waffe in einrichten().
var griff := Vector3(0.006, -0.058, 0.024)    ## rechte Hand am Griff
var ruhe_links := Vector3(-0.02, -0.07, 0.01)
var magazin_ort := Vector3(0, -0.1, -0.05)
var hebel_ort := Vector3(0, 0.05, 0.0)
var luke_ort := Vector3(0, -0.03, -0.08)

## Ellbogen im Halter: Die Waffe setzt sie jedes Bild aus festen Punkten unter der Kamera, damit die Ärmel immer zum
## unteren Bildrand laufen, auch wenn die Waffe beim Nachladen kippt.
var ellbogen_links := Vector3(-0.2, -0.3, 0.3)
var ellbogen_rechts := Vector3(0.1, -0.25, 0.3)
var weg_ort := Vector3(-0.05, -0.4, 0.08)     ## unter dem Bildrand: dort verschwindet das alte Magazin, dort liegen Patronen

var magazin_versatz := Vector3.ZERO           ## so weit ist das Magazin gerade aus der Waffe (folgt der linken Hand)
var _rechts: Node3D
var _links: Node3D
var _patrone: MeshInstance3D
var _ort_links := Vector3.ZERO
var _lang := false
static var _stoffe: Dictionary = {}


## Wo im Nachladen (0..1) welcher Griff dran ist. rein/hebel: Anteile, an denen das Magazin sitzt bzw. durchgeladen wird.
## Ergebnis: {"von", "nach": Namen der Orte (ruhe, magazin, weg, hebel, zug), "t": 0..1 weich, "haelt": Magazin in der Hand}.
static func ablauf(phase: float, rein: float, hebel: float) -> Dictionary:
	var p := clampf(phase, 0.0, 1.0)
	var warten := maxf(HERAUS, rein - 0.14)
	var marken := [[0.0, "ruhe"], [GREIFEN, "magazin"], [HERAUS, "weg"], [warten, "weg"], [rein, "magazin"],
		[rein + 0.06, "magazin"], [maxf(rein + 0.07, hebel - 0.03), "hebel"], [minf(hebel + 0.06, 0.97), "zug"], [1.0, "ruhe"]]
	var i := 0
	while i < marken.size() - 2 and p >= float(marken[i + 1][0]):
		i += 1
	var a: float = marken[i][0]
	var b: float = marken[i + 1][0]
	return {"von": marken[i][1], "nach": marken[i + 1][1], "t": smoothstep(0.0, 1.0, (p - a) / maxf(b - a, 0.0001)),
		"haelt": p >= GREIFEN and p < rein}


## Patrone für Patrone: Anteil des Wegs vom Gürtel zur Ladeluke (0 = am Gürtel, 1 = Patrone steckt) je Takt (0..1).
static func patronentakt(takt: float) -> float:
	var p := fposmod(takt, 1.0)
	return smoothstep(0.0, 1.0, p / 0.8) if p < 0.8 else 1.0 - smoothstep(0.0, 1.0, (p - 0.8) / 0.2) * 0.35


## mass: {"oben", "unten", "vorn", "muendung_y"} der Waffe in der Hand (Meter); lang = mit Vorderschaft (keine Pistole);
## magazin = Ort des Magazins im Halter (Vector3.INF: keines zum Wechseln).
func einrichten(mass: Dictionary, lang: bool, magazin := Vector3.INF, ebene := 2) -> void:
	_lang = lang
	griff = Vector3(0.006, -0.058, 0.024) if lang else Vector3(0.004, -0.034, 0.02)
	var vorn: float = mass.vorn
	var unten: float = mass.unten
	var oben: float = mass.oben
	if lang:
		ruhe_links = Vector3(-0.006, float(mass.muendung_y) - 0.05, -vorn * 0.5)
		hebel_ort = Vector3(-0.04, oben * 0.6, -vorn * 0.2)
	else:
		ruhe_links = Vector3(-0.03, -0.06, 0.014)
		hebel_ort = ruhe_links + Vector3(0.004, 0.012, 0.0)   # Schlittenfang mit dem Daumen: die Hand verdeckt die Pistole nicht
	magazin_ort = magazin + Vector3(-0.012, -0.03, 0.0) if magazin != Vector3.INF else Vector3(-0.01, unten - 0.02, -vorn * 0.2)
	luke_ort = Vector3(-0.004, unten * 0.4 - 0.035, -vorn * 0.22)
	if _rechts == null:
		_rechts = _hand(ebene, false)
		_links = _hand(ebene, true)
		add_child(_rechts)
		add_child(_links)
		_patrone = MeshInstance3D.new()
		var huelse := BoxMesh.new()
		huelse.size = Vector3(0.016, 0.016, 0.05)
		huelse.material = Stoffe.farbe(Color(0.62, 0.1, 0.08), 0.55)
		_patrone.mesh = huelse
		_patrone.position = Vector3(0.0, 0.03, -0.045)
		_patrone.layers = ebene
		_patrone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_patrone.visible = false
		_links.add_child(_patrone)
	_ort_links = ruhe_links
	_ausrichten(_rechts, griff, ellbogen_rechts, 0.25)
	_ausrichten(_links, _ort_links, ellbogen_links, -0.5)


## Jedes Bild: phase = Fortschritt des Magazinwechsels (0 = keiner), rein/hebel wie in ablauf; takt >= 0 = lädt Patronen
## einzeln; pump = Durchladebewegung der Pumpgun (0..1). Setzt magazin_versatz.
func bewegen(delta: float, phase: float, rein: float, hebel: float, takt: float, pump: float) -> void:
	var ziel := ruhe_links
	var haelt := false
	_patrone.visible = false
	if takt >= 0.0:
		var weg := patronentakt(takt)
		ziel = weg_ort.lerp(luke_ort, weg)
		_patrone.visible = fposmod(takt, 1.0) < 0.8
	elif phase > 0.0:
		var a := ablauf(phase, rein, hebel)
		ziel = _ort(a.von).lerp(_ort(a.nach), float(a.t))
		haelt = a.haelt
	elif _lang:
		ziel.z += 0.06 * sin(pump * PI)
	_ort_links = _ort_links.lerp(ziel, 1.0 - exp(-delta * FOLGEN))
	magazin_versatz = _ort_links - magazin_ort if haelt else Vector3.ZERO
	_ausrichten(_rechts, griff, ellbogen_rechts, 0.25)
	_ausrichten(_links, _ort_links, ellbogen_links, -0.5)


func _ort(name: String) -> Vector3:
	match name:
		"magazin": return magazin_ort
		"weg": return weg_ort
		"hebel": return hebel_ort
		"zug": return hebel_ort + Vector3(0, 0, 0.035)
	return ruhe_links


## Hand an ort, Unterarm zeigt zum Ellbogen, um den Arm gedreht um rollen (Bogenmaß).
func _ausrichten(hand: Node3D, ort: Vector3, ellbogen: Vector3, rollen: float) -> void:
	var z := (ellbogen - ort).normalized()
	var x := Vector3.UP.cross(z).normalized()
	hand.transform = Transform3D((Basis(x, z.cross(x), z) * Basis(Vector3(0, 0, 1), rollen)).scaled_local(Vector3.ONE * GROESSE), ort)


## Eine Hand: Faust mit Fingern und Daumen, Knöchelschutz, Manschette und Ärmel. +Z zeigt zum Ellbogen.
func _hand(ebene: int, links: bool) -> Node3D:
	var hand := Node3D.new()
	var gummi := _stoff(GUMMI, 0.8)
	var stoff := _stoff(ANZUG * 0.8, 0.95)
	var dunkel := _stoff(ANZUG.darkened(0.6), 0.95)
	var platte := _stoff(Color(0.2, 0.21, 0.22), 0.55)
	var seite := -1.0 if links else 1.0
	_kasten(hand, Vector3(0.078, 0.088, 0.07), Vector3(0, 0, 0), gummi, ebene)                     # Faust
	for i in 4:                                                                                   # Finger, leicht gestaffelt
		_kasten(hand, Vector3(0.017, 0.03, 0.062), Vector3(-0.029 + i * 0.0193, -0.05, -0.012 - 0.004 * (i % 2)), gummi, ebene)
	_kasten(hand, Vector3(0.024, 0.026, 0.07), Vector3(seite * -0.048, 0.012, -0.022), gummi, ebene)   # Daumen
	_kasten(hand, Vector3(0.062, 0.012, 0.04), Vector3(0, 0.049, -0.006), platte, ebene)         # Knöchelschutz
	_kasten(hand, Vector3(0.092, 0.098, 0.03), Vector3(0, 0, 0.052), platte, ebene)              # Manschette
	_kasten(hand, Vector3(0.076, 0.082, 0.5), Vector3(0, 0, 0.315), stoff, ebene)                # Ärmel
	_kasten(hand, Vector3(0.078, 0.03, 0.46), Vector3(0, 0.03, 0.33), dunkel, ebene)             # Naht oben
	return hand


## Matter Stoff ohne Glanzlichter (das Fülllicht der Waffe sitzt nah an den Händen); je Farbe einmal.
static func _stoff(f: Color, rauheit: float) -> StandardMaterial3D:
	var name := "%s%s" % [f, rauheit]
	if not _stoffe.has(name):
		var m := StandardMaterial3D.new()
		m.albedo_color = f
		m.roughness = rauheit
		m.metallic_specular = 0.05
		_stoffe[name] = m
	return _stoffe[name]


func _kasten(an: Node3D, groesse: Vector3, ort: Vector3, stoff: Material, ebene: int) -> void:
	var netz := MeshInstance3D.new()
	var form := BoxMesh.new()
	form.size = groesse
	form.material = stoff
	netz.mesh = form
	netz.position = ort
	netz.layers = ebene
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	an.add_child(netz)
