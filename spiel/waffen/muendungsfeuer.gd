class_name Muendungsfeuer
extends Node3D
## Feuer und Pulverrauch an der Mündung einer Waffe. Hängt am Knoten der Mündung (Lauf nach -Z, Maße in Metern) und bleibt dort:
## Alle Flammen stecken in einem Netz (effekte/muendung.gdshader würfelt je Schuss Form, Länge und Drehung), Rauch und glühende
## Pulverkörner kommen aus einem kleinen Vorrat an Quellen. Ein Schuss baut darum keinen Knoten und setzt nur Zahlen.
## Die Stile: je Waffenart ein Grundfeuer (GRUND), ab Ausbau 2 (Stufe VII) eines der dreizehn Mündungsbilder aus Endbildschau.STIL.
## Sichtkontrolle: tests/foto_effekte.gd (was=schuss|dauer).

const SHADER := preload("res://effekte/muendung.gdshader")
const DAUER := 0.062                 ## so lange brennt es (Sekunden, bei 60 Bildern je Sekunde vier Bilder)
const RAUCH_VORRAT := 4
const KORN_VORRAT := 2
const RAUCH_PAUSE := 0.11            ## frühestens so oft ein neuer Stoß Rauch (Dauerfeuer)
const FEUERLICHT := Color(1.0, 0.60, 0.28)
const SPALT := 0.125                 ## Meter von der Mündung zurück bis zum Spalt der Trommel

## Grundfeuer je Waffe, die nicht wie ihre Art brennt; sonst gilt die Art (WaffenDaten.art).
const GRUND := {"revolver": "revolver", "wespe": "mp", "schlagwetter": "wetter", "bohrkopf": "treibsatz", "nietkanone": "presse", "zerleger": "treibsatz",
	"doppelflinte": "zwilling"}

var licht := OmniLight3D.new()       ## ein Bild lang Farbe an den Wänden
var hitze := 0.0                     ## 0..1 aus dem Dauerfeuer: Der Lauf raucht nach
var _netz := MeshInstance3D.new()
var _stoff: ShaderMaterial
var _alter := 1.0
var _frisch := false                 ## das erste Bild zeigt immer den Zündblitz, egal wie lang es ist
var _stil: Dictionary = {}
var _kraft := 1.0
var _leise := false
var _schuesse := 0
var _rauch: Array[CPUParticles3D] = []
var _korn: Array[CPUParticles3D] = []
var _faden: CPUParticles3D           ## dünner Rauchfaden aus dem heißen Lauf
var _rauch_warten := 0.0
var _rauch_nr := 0
var _kennung := ""

static var _netze := {}              ## Stil → Netz mit allen Flammen
static var _farben: GradientTexture1D


func _init() -> void:
	_stoff = Effektwerk.eigener_stoff(SHADER, {"atlas": Effektwerk.bild("muendung"), "rauschen": Effektwerk.bild("rauschen"),
		"hitze_farben": _verlauf(), "alter": 1.0, "saat": 0.0, "takt": 0.0, "groesse": 1.0, "kraft": 1.0})
	_netz.material_override = _stoff
	_netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_netz.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_netz)
	licht.omni_range = 7.0
	licht.light_energy = 0.0
	licht.shadow_enabled = false
	add_child(licht)


## Name des Stils: ab Ausbau 2 das Mündungsbild des Endbilds, sonst das Grundfeuer der Waffe oder ihrer Art.
static func stil_fuer(kennung: String, art: String, ausbau: int) -> String:
	if ausbau >= 2 and Endbildschau.STIL.has(kennung):
		return Endbildschau.STIL[kennung].blitz
	return GRUND.get(kennung, art)


## Stellt das Feuer auf eine Waffe ein. stil: Name aus stil_von · farbe: Resonanz (Alpha 0 = keine) · ausbau: 0 Grundwaffe, sonst 2 oder 3
## · leise: mit Schalldämpfer (kaum Feuer) · skala: Meter je Einheit des Waffenmodells.
func einstellen(stil: String, farbe: Color, ausbau: int, leise: bool, skala: float) -> void:
	var k := "%s|%s|%d|%s|%.2f" % [stil, farbe.to_html(), ausbau, leise, skala]
	if k == _kennung:
		return
	_kennung = k
	_stil = stil_von(stil, ausbau)
	_leise = leise
	var bunt := farbe.a > 0.0
	var form := "%s|%d|%s" % [stil, ausbau, bunt]
	if not _netze.has(form):
		_netze[form] = _bauen(_stil.flammen, 1.0 if bunt else 0.0)
	_netz.mesh = _netze[form]
	_stoff.set_shader_parameter("farbe", _stil.get("farbe", farbe) if bunt else FEUERLICHT)
	_stoff.set_shader_parameter("groesse", float(_stil.groesse) * (0.34 if leise else 1.0) * pow(skala / 0.115, 0.7))   # große Waffen verdecken sonst ihr Feuer
	licht.light_color = (_stil.lichtfarbe as Color).lerp(farbe, 0.36 if bunt else 0.0)
	for p in _rauch + _korn:
		p.queue_free()
	if _faden:
		_faden.queue_free()
	_rauch.clear()
	_korn.clear()
	var r: Dictionary = _stil.rauch
	for i in RAUCH_VORRAT:
		_rauch.append(_quelle(Effektwerk.dunstwerte({"menge": int(r.menge), "dauer": float(r.dauer), "tempo": r.tempo, "richtung": Vector3(0, 0.12, -1),
			"streu": float(r.streu), "schwer": -0.55, "bremse": 2.6, "gross": Vector2(0.75, 1.25) * float(r.gross), "farbe": r.farbe, "deckung": float(r.deckung),
			"weich": 0.15, "nah": Vector2(0.3, 0.9), "radius": 0.012,
			"groesse": Effektwerk.kurve([Vector2(0, 0.16), Vector2(0.12, 0.42), Vector2(1, 1.0)])})))
	var g: Dictionary = _stil.korn
	if int(g.menge) > 0:
		for i in KORN_VORRAT:
			var w := {"menge": int(g.menge), "dauer": float(g.get("dauer", 0.24)), "tempo": g.tempo, "richtung": Vector3(0, 0.05, -1), "streu": float(g.streu),
				"schwer": 6.0, "bremse": 5.0, "laenge": float(g.get("laenge", 0.05)) * 1.7, "dicke": 0.008, "radius": 0.006}
			if g.has("farbe"):
				w["farbe"] = g.farbe
			_korn.append(_quelle(Effektwerk.funkenwerte(w)))
	_faden = _quelle(Effektwerk.dunstwerte({"menge": 9, "dauer": 1.5, "fort": 1.0, "richtung": Vector3.UP, "streu": 7.0, "tempo": Vector2(0.10, 0.20),
		"schwer": -0.12, "bremse": 0.1, "gross": Vector2(0.05, 0.09), "farbe": Color(0.42, 0.42, 0.43), "deckung": 0.3, "weich": 0.05,
		"nah": Vector2(0.2, 0.5), "groesse": Effektwerk.kurve([Vector2(0, 0.12), Vector2(0.3, 0.35), Vector2(1, 1.0)])}))


## Farben brennender Pulvergase: lange rot und orange, nur der innerste Kern fast weiß (Effektwerk.glutverlauf überstrahlte zu Creme).
static func _verlauf() -> GradientTexture1D:
	if _farben == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.14, 0.34, 0.56, 0.78, 1.0])
		g.colors = PackedColorArray([Color(0, 0, 0), Color(0.05, 0.004, 0.0), Color(0.28, 0.035, 0.002), Color(0.85, 0.19, 0.010), Color(1.9, 0.68, 0.07), Color(4.6, 2.7, 0.85)])
		_farben = GradientTexture1D.new()
		_farben.use_hdr = true
		_farben.width = 128
		_farben.gradient = g
	return _farben


func _quelle(w: Dictionary) -> CPUParticles3D:
	var p := Effektwerk.quelle(w.netz, w)
	add_child(p)
	return p


## Ein Schuss.
func zuenden() -> void:
	_alter = 0.0
	_frisch = true
	_schuesse += 1
	_kraft = randf_range(0.8, 1.15)
	hitze = minf(hitze + float(_stil.hitze), 1.0)
	_stoff.set_shader_parameter("saat", randf() * 97.0)
	_stoff.set_shader_parameter("takt", float(_schuesse % 2))
	_stoff.set_shader_parameter("kraft", _kraft * float(_stil.kraft) * (0.7 if _leise else 1.0))
	if _rauch_warten <= 0.0:
		_rauch_warten = maxf(RAUCH_PAUSE, float((_stil.rauch as Dictionary).dauer) / RAUCH_VORRAT)
		_rauch[_rauch_nr % _rauch.size()].restart()
		_rauch_nr += 1
	if not _korn.is_empty() and not _leise:
		_korn[_schuesse % _korn.size()].restart()


func _process(delta: float) -> void:
	_rauch_warten -= delta
	hitze = maxf(hitze - delta * 0.28, 0.0)
	if _faden:
		_faden.emitting = hitze > 0.22 and _alter >= 1.0
	if _frisch:
		_frisch = false
	elif _alter < 1.0:
		_alter = minf(_alter + delta / DAUER, 1.0)
	_netz.visible = _alter < 1.0
	licht.visible = _alter < 1.0
	if _alter >= 1.0:
		return
	_stoff.set_shader_parameter("alter", _alter)
	licht.light_energy = float(_stil.licht) * _kraft * pow(1.0 - _alter, 1.6) * (0.2 if _leise else 1.0)


# --- Stile ---------------------------------------------------------------------------------------------------------

## Eine Flammenzunge ab ort (Meter, Lauf nach -Z). ton: wie viel Resonanz sie trägt · verzug: Lebensphase, in der sie zündet · streu: Zufall
## der Richtung · wechsel: 0/1 nur jeder zweite Schuss · dreht: alle solchen Zungen würfeln gemeinsam einen Winkel um den Lauf.
static func _zunge(ort: Vector3, richtung: Vector3, laenge: float, breite := 1.0, ton := 0.3, verzug := 0.0, streu := 0.1, wechsel := -1.0, dreht := false,
		heiss := 1.0) -> Dictionary:
	return {"ort": ort, "richtung": richtung, "laenge": laenge, "breite": breite, "art": 0.0, "ton": ton, "verzug": verzug, "streu": streu, "wechsel": wechsel,
		"dreht": 1.0 if dreht else 0.0, "heiss": heiss}


## Ein Stern quer zum Betrachter (weite = Durchmesser): der Gasball, wie ihn der Schütze von hinten sieht.
static func _stern(ort: Vector3, weite: float, ton := 0.3, verzug := 0.0, heiss := 1.0, wechsel := -1.0) -> Dictionary:
	return {"ort": ort, "richtung": Vector3(0, 0, -1), "laenge": weite, "breite": 1.0, "art": 1.0, "ton": ton, "verzug": verzug, "streu": 0.0, "wechsel": wechsel,
		"dreht": 0.0, "heiss": heiss}


## Alles, was ein Mündungsbild ausmacht: Flammen, Licht (Energie, lichtfarbe), Rauch, Pulverkörner, Hitze je Schuss. ausbau 0: Grundwaffe,
## 2: Stufe VII, 3: Stufe X (größer, dazu die Flammen, die erst das Endbild zeigt).
static func stil_von(name: String, ausbau: int) -> Dictionary:
	var vorn := Vector3(0, 0, -1)
	var x := Vector3(1, 0, 0)
	var y := Vector3(0, 1, 0)
	var f: Array[Dictionary] = []
	var gross := ausbau >= 3
	var aus := {"licht": 6.0, "lichtfarbe": FEUERLICHT, "hitze": 0.07, "groesse": 1.4 if gross else 1.18 if ausbau == 2 else 1.0}
	var rauch := {"menge": 3, "dauer": 0.9, "tempo": Vector2(0.5, 1.9), "streu": 16.0, "gross": 0.12, "deckung": 0.32, "farbe": Color(0.40, 0.39, 0.38)}
	var korn := {"menge": 6, "tempo": Vector2(3.0, 9.0), "streu": 14.0}
	match name:
		# --- Grundwaffen
		"pistole":   # kurzer Lauf: kleiner Ball, viel unverbranntes Pulver
			f = [_stern(Vector3.ZERO, 0.22), _zunge(Vector3.ZERO, vorn, 0.20, 1.0), _stern(Vector3(0, 0, -0.09), 0.12, 0.4, 0.15, 0.7)]
			aus.licht = 4.5
			rauch.gross = 0.08
			korn.menge = 8
		"revolver":   # schwere Ladung: großer Ball, und der Spalt der Trommel spuckt nach beiden Seiten
			f = [_stern(Vector3.ZERO, 0.36), _zunge(Vector3.ZERO, vorn, 0.38, 1.1), _stern(Vector3(0, 0, -0.16), 0.20, 0.4, 0.2, 0.7),
				_zunge(Vector3(0.012, 0.01, SPALT), x + y * 0.2, 0.13, 0.7, 0.3, 0.0, 0.2, -1.0, false, 0.8),
				_zunge(Vector3(-0.012, 0.01, SPALT), -x + y * 0.2, 0.13, 0.7, 0.3, 0.0, 0.2, -1.0, false, 0.8)]
			aus.licht = 7.5
			aus.hitze = 0.14
			rauch.merge({"menge": 4, "gross": 0.13, "dauer": 1.1}, true)
			korn.menge = 9
		"schrot":   # glatter Lauf: breiter, rollender Ball mit Ruß und einem Schwarm glühender Körner
			f = [_stern(Vector3.ZERO, 0.42), _zunge(Vector3.ZERO, vorn, 0.46, 1.25, 0.3, 0.0, 0.12), _stern(Vector3(0, 0, -0.14), 0.34, 0.3, 0.12, 0.85),
				_stern(Vector3(0, 0, -0.27), 0.22, 0.4, 0.28, 0.65)]
			aus.licht = 8.5
			aus.hitze = 0.24
			rauch.merge({"menge": 5, "gross": 0.17, "dauer": 1.3, "streu": 22.0, "deckung": 0.42}, true)
			korn = {"menge": 16, "tempo": Vector2(4.0, 13.0), "streu": 20.0, "dauer": 0.32, "laenge": 0.07}
		"zwilling":   # zwei Läufe nebeneinander
			f = []
			for s: float in [-1.0, 1.0]:
				f.append(_stern(Vector3(0.018 * s, 0, 0), 0.34, 0.3, 0.0 if s < 0.0 else 0.08))
				f.append(_zunge(Vector3(0.018 * s, 0, 0), vorn + x * s * 0.14, 0.42, 1.1, 0.3, 0.0, 0.08))
			f.append(_stern(Vector3(0, 0, -0.18), 0.26, 0.4, 0.2, 0.7))
			aus.licht = 9.0
			aus.hitze = 0.3
			rauch.merge({"menge": 5, "gross": 0.18, "dauer": 1.4, "streu": 24.0, "deckung": 0.42}, true)
			korn = {"menge": 18, "tempo": Vector2(4.0, 13.0), "streu": 22.0, "dauer": 0.32, "laenge": 0.07}
		"mp":   # kurz und zappelig, jeder Schuss anders
			f = [_stern(Vector3.ZERO, 0.21), _zunge(Vector3.ZERO, vorn, 0.22, 0.9, 0.3, 0.0, 0.12), _zunge(Vector3.ZERO, x + vorn * 0.8, 0.13, 0.7, 0.3, 0.0, 0.3, 0.0, true, 0.8),
				_zunge(Vector3.ZERO, y + vorn * 0.9, 0.12, 0.7, 0.3, 0.0, 0.3, 1.0, true, 0.8)]
			aus.licht = 4.5
			rauch.gross = 0.08
			rauch.menge = 2
			korn.menge = 4
		"gewehr":   # Feuerdämpfer mit Schlitzen: drei Lanzen im Kreis, davor der Ball
			f = [_stern(Vector3.ZERO, 0.24), _zunge(Vector3.ZERO, vorn, 0.36, 0.95), _stern(Vector3(0, 0, -0.15), 0.18, 0.4, 0.15, 0.75)]
			for k in 3:
				f.append(_zunge(Vector3(0, 0, 0.012), x.rotated(vorn, TAU * k / 3.0) + vorn * 0.75, 0.2, 0.6, 0.3, 0.0, 0.14, -1.0, true, 0.85))
		"wetter":   # Schlagwetter: Grubengas, lang und wogend, an der Wurzel blau
			f = [_stern(Vector3.ZERO, 0.24, 0.3, 0.0, 0.8), _zunge(Vector3.ZERO, vorn, 0.6, 1.2, 0.3, 0.0, 0.1), _zunge(Vector3(0, 0, -0.1), vorn + y * 0.2, 0.5, 1.4, 0.3, 0.12, 0.2),
				_stern(Vector3(0, 0, -0.25), 0.4, 0.3, 0.2, 0.8)]
			aus.licht = 8.0
			aus.hitze = 0.12
			rauch.merge({"menge": 4, "gross": 0.16, "farbe": Color(0.2, 0.19, 0.18), "deckung": 0.5}, true)
			korn.menge = 5
		"treibsatz":   # Bohrkopf, Zerleger: Feststoffladung, enger heißer Strahl mit vielen Funken
			f = [_stern(Vector3.ZERO, 0.38), _zunge(Vector3.ZERO, vorn, 0.42, 0.7, 0.3, 0.0, 0.04), _stern(Vector3(0, 0, -0.18), 0.16, 0.4, 0.15, 0.7)]
			aus.hitze = 0.16
			korn = {"menge": 18, "tempo": Vector2(3.0, 10.0), "streu": 12.0, "dauer": 0.4, "laenge": 0.07}
		"presse":   # Nietkanone: Pressluft mit etwas Glut, die Bolzen sind heiß
			f = [_stern(Vector3.ZERO, 0.42, 0.3, 0.0, 0.75), _zunge(Vector3.ZERO, vorn, 0.24, 0.9, 0.3, 0.0, 0.1, -1.0, false, 0.8)]
			aus.licht = 3.5
			rauch.merge({"menge": 5, "gross": 0.13, "farbe": Color(0.5, 0.5, 0.5), "tempo": Vector2(1.0, 3.0)}, true)
			korn = {"menge": 14, "tempo": Vector2(2.0, 7.0), "streu": 26.0, "dauer": 0.4, "laenge": 0.05}

		# --- Mündungsbilder der Ausbauten (Endbildschau.STIL)
		"orgel":   # drei Pfeifen: Die Töne zünden nacheinander, von innen nach außen
			f = [_stern(Vector3.ZERO, 0.32), _zunge(Vector3.ZERO, vorn, 0.5, 1.1, 0.25)]
			for i in 3:
				var seit: Vector3 = x * (i - 1) * 0.055 + y * (0.03 if i == 1 else 0.0)
				f.append(_stern(seit + vorn * (0.06 + 0.10 * i), 0.24 + 0.05 * i, 0.6, 0.10 + 0.16 * i, 0.9))
				f.append(_zunge(seit, vorn + seit * 7.0, 0.42, 0.7, 0.7, 0.10 + 0.16 * i, 0.05))
			aus.licht = 9.0
			aus.hitze = 0.24
			rauch.merge({"menge": 6, "gross": 0.19, "dauer": 1.5, "streu": 24.0, "deckung": 0.42}, true)
			korn = {"menge": 20, "tempo": Vector2(4.0, 13.0), "streu": 22.0, "dauer": 0.36, "laenge": 0.08}
		"stern":   # Hornisse: vier schmale Zacken aus dem Laufbündel, jedes Mal anders gedreht
			f = [_stern(Vector3.ZERO, 0.17, 0.2), _zunge(Vector3.ZERO, vorn, 0.26, 0.7, 0.3)]
			for k in 4:
				f.append(_zunge(Vector3.ZERO, x.rotated(vorn, TAU * k / 4.0) + vorn * 0.35, 0.27 if k % 2 == 0 else 0.17, 0.42, 0.5, 0.0, 0.04, -1.0, true))
			aus.licht = 5.5
			aus.lichtfarbe = Color(1.0, 0.70, 0.30)
			rauch.merge({"menge": 2, "gross": 0.09}, true)
			korn.menge = 5
		"bremse":   # Schichtende: Die Mündungsbremse bläst aus zwei Schlitzpaaren quer zum Lauf
			f = [_stern(Vector3(0, 0, -0.02), 0.2, 0.3), _zunge(Vector3.ZERO, vorn, 0.34, 0.8, 0.35), _stern(Vector3(0, 0, -0.16), 0.15, 0.6, 0.18, 0.7)]
			for s: float in [-1.0, 1.0]:
				f.append(_zunge(Vector3(0.012 * s, 0, 0.028), x * s + vorn * -0.12 + y * 0.10, 0.27, 0.95, 0.55, 0.0, 0.09))
				f.append(_zunge(Vector3(0.012 * s, 0, 0.052), x * s + vorn * -0.38 - y * 0.05, 0.18, 0.85, 0.7, 0.08, 0.12, -1.0, false, 0.85))
			aus.licht = 7.0
			rauch.merge({"tempo": Vector2(0.4, 1.4), "streu": 60.0, "menge": 4}, true)
		"kompensator":   # Letzte Instanz: Schlitze auf der Oberseite, eine Reihe steiler Flammen wie ein Kamm
			f = [_stern(Vector3.ZERO, 0.19, 0.3), _zunge(Vector3.ZERO, vorn, 0.28, 0.75, 0.35)]
			for i in 3:
				f.append(_zunge(Vector3(0, 0.008, 0.012 + 0.018 * i), y + vorn * (0.45 - 0.22 * i), 0.25 - 0.045 * i, 0.55, 0.55, 0.05 * i, 0.07))
			aus.licht = 5.5
			rauch.merge({"gross": 0.09, "tempo": Vector2(0.3, 1.2), "streu": 40.0}, true)
			korn.menge = 7
		"laterne":   # Nachtwächter: Eine Laterne reißt auf, runder Kranz aus ölig brennendem Licht
			f = [_stern(Vector3.ZERO, 0.18, 0.1, 0.0, 0.85), _stern(Vector3(0, 0, -0.10), 0.30, 0.6, 0.10, 0.5)]
			for k in 7:
				f.append(_zunge(vorn * 0.02, x.rotated(vorn, TAU * k / 7.0) + vorn * 1.1, 0.28, 0.95, 0.55, 0.04 * (k % 3), 0.12, -1.0, true, 0.66))
			aus.licht = 8.0
			aus.lichtfarbe = Color(1.0, 0.66, 0.26)
			rauch.merge({"menge": 4, "farbe": Color(0.24, 0.2, 0.16), "gross": 0.12}, true)
			korn = {"menge": 14, "tempo": Vector2(0.8, 3.5), "streu": 55.0, "dauer": 0.7, "laenge": 0.03}
		"naht":   # Näherin: abwechselnd aus zwei Läufen ein langer dünner Stich, quer dazu kurze rote Fäden
			var weit := 0.016 if gross else 0.0
			for s: float in [0.0, 1.0]:
				var o := x * weit * (s * 2.0 - 1.0)
				f.append(_zunge(o, vorn, 0.55, 0.26, 0.35, 0.0, 0.03, s))
				f.append(_stern(o, 0.2, 0.4, 0.0, 1.0, s))
				f.append(_zunge(o + vorn * 0.03, (x if s > 0.0 else -x) + y * 0.8 + vorn * 0.3, 0.25, 0.3, 1.0, 0.0, 0.3, s, false, 0.9))
				f.append(_zunge(o + vorn * 0.03, (-x if s > 0.0 else x) - y * 0.7 + vorn * 0.3, 0.17, 0.3, 1.0, 0.05, 0.3, s, false, 0.9))
			aus.licht = 4.5
			rauch.merge({"menge": 2, "gross": 0.07}, true)
			korn = {"menge": 4, "tempo": Vector2(4.0, 10.0), "streu": 9.0}
		"richter":   # Richter: das Urteil fällt zweimal, dazu speit der Spalt der Trommel breit zur Seite
			f = [_stern(Vector3.ZERO, 0.36, 0.25), _zunge(Vector3.ZERO, vorn, 0.55, 1.2, 0.3), _stern(Vector3(0, 0, -0.2), 0.34, 0.6, 0.24, 0.85),
				_zunge(Vector3(0, 0, -0.02), y + vorn * 0.2, 0.32, 0.5, 0.5, 0.0, 0.03), _zunge(Vector3(0, 0, -0.02), -y + vorn * 0.2, 0.22, 0.5, 0.5, 0.0, 0.03)]
			for s: float in [-1.0, 1.0]:
				f.append(_zunge(Vector3(0.012 * s, 0.01, SPALT), x * s + y * 0.25, 0.18, 0.8, 0.6, 0.0, 0.12))
				f.append(_zunge(Vector3(0, 0, -0.02), x * s + vorn * 0.2, 0.26, 0.5, 0.5, 0.0, 0.03))
			aus.licht = 9.0
			aus.hitze = 0.14
			rauch.merge({"menge": 5, "gross": 0.16, "dauer": 1.3}, true)
			korn = {"menge": 14, "tempo": Vector2(4.0, 12.0), "streu": 16.0, "dauer": 0.34, "laenge": 0.08}
		"schlund":   # Zwillingsschlund: zwei Kehlen speien auseinander, dazwischen saugt es das Feuer zusammen
			for s: float in [-1.0, 1.0]:
				f.append(_stern(Vector3(0.05 * s, 0, 0), 0.36, 0.3, 0.0))
				f.append(_zunge(Vector3(0.02 * s, 0, 0), vorn + x * s * 0.42, 0.56, 1.15, 0.35, 0.0, 0.07))
				f.append(_stern(Vector3(0.13 * s, 0, -0.2), 0.3, 0.6, 0.2, 0.8))
			f.append(_zunge(Vector3(0, 0, -0.05), vorn, 0.4, 0.6, 1.0, 0.25, 0.05, -1.0, false, 0.8))
			aus.licht = 10.0
			aus.hitze = 0.3
			rauch.merge({"menge": 6, "gross": 0.2, "dauer": 1.5, "streu": 28.0, "deckung": 0.42}, true)
			korn = {"menge": 22, "tempo": Vector2(4.0, 13.0), "streu": 26.0, "dauer": 0.36, "laenge": 0.08}
		"lot":   # Markscheider: vermessen, vier genaue Lanzen im Kreuz, der Rest bleibt fast dunkel
			f = [_stern(Vector3.ZERO, 0.12, 0.3), _zunge(Vector3.ZERO, vorn, 0.6, 0.22, 0.6, 0.0, 0.0)]
			for k in 4:
				f.append(_zunge(Vector3.ZERO, x.rotated(vorn, TAU * k / 4.0) + vorn * 0.05, 0.3 if k % 2 == 0 else 0.22, 0.2, 0.9, 0.0, 0.0))
			aus.licht = 6.0
			aus.hitze = 0.14
			aus.lichtfarbe = Sonderschuss.MESSLICHT.lerp(FEUERLICHT, 0.35)
			aus["farbe"] = Sonderschuss.MESSLICHT
			rauch.merge({"menge": 2, "gross": 0.09, "streu": 8.0}, true)
			korn.menge = 5
		"niet":   # Vernieter: Schlag auf den Amboss, kaum Flamme, aber eine Garbe schwerer Funken und Dampf nach beiden Seiten
			f = [_stern(Vector3.ZERO, 0.32, 0.15), _zunge(Vector3.ZERO, vorn, 0.25, 1.3, 0.2, 0.0, 0.1)]
			for s: float in [-1.0, 1.0]:
				f.append(_zunge(Vector3(0.02 * s, 0, 0.02), x * s + y * 0.9, 0.26, 0.8, 0.5, 0.1, 0.2, -1.0, false, 0.8))
			aus.licht = 6.0
			aus.hitze = 0.12
			aus.lichtfarbe = Color(1.0, 0.45, 0.16)
			rauch.merge({"menge": 5, "gross": 0.15, "farbe": Color(0.52, 0.52, 0.52), "streu": 70.0, "tempo": Vector2(0.8, 2.4), "deckung": 0.36}, true)
			korn = {"menge": 34 if gross else 22, "tempo": Vector2(1.5, 7.5), "streu": 62.0, "dauer": 0.55, "laenge": 0.07}
		"wabe":   # Schwarm: sechs kurze Stacheln, die von Schuss zu Schuss in die Lücken springen
			f = [_stern(Vector3.ZERO, 0.19, 0.2)]
			for k in 6:
				f.append(_zunge(Vector3.ZERO, x.rotated(vorn, TAU * k / 6.0) + vorn * 0.5, 0.18, 0.4, 0.5, 0.0, 0.02, 0.0))
				f.append(_zunge(Vector3.ZERO, x.rotated(vorn, TAU * (k + 0.5) / 6.0) + vorn * 0.5, 0.18, 0.4, 0.5, 0.0, 0.02, 1.0))
			aus.licht = 5.0
			aus.hitze = 0.04
			aus.lichtfarbe = Color(1.0, 0.70, 0.28)
			rauch.merge({"menge": 2, "gross": 0.07}, true)
			korn.menge = 4
		"brand":   # Grubenbrand: Das Gas brennt sich als Walze nach vorn, an der Düse steht die blaue Zündflamme
			f = [_stern(Vector3.ZERO, 0.24, 0.0, 0.0, 0.8), _zunge(Vector3.ZERO, vorn, 0.7, 1.3, 0.1, 0.0, 0.08), _stern(Vector3(0, 0.02, -0.25), 0.5, 0.2, 0.12, 0.85),
				_zunge(Vector3(0, 0, -0.12), vorn + y * 0.3, 0.6, 1.5, 0.2, 0.14, 0.2), _zunge(Vector3(0, 0, -0.12), vorn + x * 0.35, 0.5, 1.5, 0.3, 0.22, 0.3),
				_zunge(Vector3(0, 0, -0.12), vorn - x * 0.35, 0.5, 1.5, 0.3, 0.18, 0.3)]
			aus.licht = 9.0
			aus.hitze = 0.12
			rauch.merge({"menge": 5, "gross": 0.2, "farbe": Color(0.13, 0.125, 0.12), "deckung": 0.6, "dauer": 1.2, "tempo": Vector2(1.0, 3.0)}, true)
			korn.menge = 8
		"krone":   # Die Teufe: Die Bohrkronen reißen das Feuer mit, ein Rad aus tangentialen Flammen
			f = [_stern(Vector3.ZERO, 0.26, 0.3), _zunge(Vector3.ZERO, vorn, 0.45, 0.8, 0.35, 0.0, 0.04)]
			for k in 9:
				var r := x.rotated(vorn, TAU * k / 9.0)
				f.append(_zunge(r * 0.045, r * 0.55 + r.cross(vorn) + vorn * 0.25, 0.25 if k % 3 == 0 else 0.18, 0.55, 0.6, 0.05 * (k % 3), 0.06, -1.0, true))
			aus.licht = 8.0
			aus.hitze = 0.16
			rauch.merge({"menge": 5, "gross": 0.16, "streu": 40.0}, true)
			korn = {"menge": 26, "tempo": Vector2(3.0, 9.0), "streu": 42.0, "dauer": 0.45, "laenge": 0.08}
	aus["flammen"] = f
	var zugleich := f.filter(func(e: Dictionary) -> bool: return float(e.wechsel) != 1.0).size()
	aus["kraft"] = clampf(5.0 / zugleich, 0.55, 1.0)   # viele Flammen übereinander: Jede einzelne brennt schwächer
	aus["rauch"] = rauch
	aus["korn"] = korn
	return aus


## Alle Flammen eines Stils als ein Netz (je Flamme ein Viereck; Bedeutung der Felder: muendung.gdshader).
static func _bauen(flammen: Array, bunt: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var ix := PackedInt32Array()
	for i in flammen.size():
		var e: Dictionary = flammen[i]
		var ab := v.size()
		for ecke: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(e.ort)
			n.append((e.richtung as Vector3).normalized())
			uv.append(ecke)
			uv2.append(Vector2(e.laenge, e.breite))
			c0.append_array([float(i), e.art, float(e.ton) * bunt, e.verzug])
			c1.append_array([e.streu, e.wechsel, e.dreht, e.heiss])
		ix.append_array([ab, ab + 1, ab + 2, ab, ab + 2, ab + 3])
	var daten := []
	daten.resize(Mesh.ARRAY_MAX)
	daten[Mesh.ARRAY_VERTEX] = v
	daten[Mesh.ARRAY_NORMAL] = n
	daten[Mesh.ARRAY_TEX_UV] = uv
	daten[Mesh.ARRAY_TEX_UV2] = uv2
	daten[Mesh.ARRAY_CUSTOM0] = c0
	daten[Mesh.ARRAY_CUSTOM1] = c1
	daten[Mesh.ARRAY_INDEX] = ix
	var netz := ArrayMesh.new()
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, daten, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	netz.custom_aabb = AABB(Vector3.ONE * -0.8, Vector3.ONE * 1.6)
	return netz
