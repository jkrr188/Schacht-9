class_name Bildschirm
extends Node3D
## Laufender Bildschirm: ein kleines Pixelbild (B × H), das ein paar Mal je Sekunde neu gemalt wird. Jedes Programm
## ist selbst gezeichnet (kein fremdes Material): Testbild, tanzende Blockmänner, Wetter von oben, Pong gegen sich
## selbst, der Zahlensender, ein Update, das nie fertig wird, die Kamera im Lager, die Katze und ein EKG.
## Gemalt wird nur, solange der Schirm im Bild ist. Ein Treffer zerschlägt ihn (beschossen).

const B := 64
const H := 48
const TAKT := 0.125          ## Sekunden zwischen zwei Bildern
const PROGRAMME := ["testbild", "tanz", "wetter", "pong", "zahlen", "laden", "kamera", "katze"]
const SCHWARZ := Color(0.02, 0.02, 0.03)
const WEISS := Color(0.92, 0.92, 0.88)
const GRUEN := Color(0.3, 1.0, 0.45)
const ROT := Color(0.95, 0.2, 0.15)
const BERNSTEIN := Color(1.0, 0.7, 0.25)

## 3 × 5 Punkte je Zeichen, zeilenweise
const ZEICHEN := {
	"0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001111001111", "4": "101101111001001",
	"5": "111100111001111", "6": "111100111101111", "7": "111001010010010", "8": "111101111101111", "9": "111101111001111",
	"A": "010101111101101", "B": "110101110101110", "C": "011100100100011", "D": "110101101101110", "E": "111100110100111",
	"F": "111100110100100", "G": "011100101101011", "H": "101101111101101", "I": "111010010010111", "J": "001001001101010",
	"K": "101101110101101", "L": "100100100100111", "M": "101111111101101", "N": "110101101101101", "O": "010101101101010",
	"P": "110101110100100", "Q": "010101101111011", "R": "110101110101101", "S": "011100010001110", "T": "111010010010010",
	"U": "101101101101111", "V": "101101101101010", "W": "101101111111101", "X": "101101010101101", "Y": "101101010010010",
	"Z": "111001010100111", ".": "000000000000010", ":": "000010000010000", "%": "101001010100101", "-": "000000111000000",
	"!": "010010010000010", "/": "001001010100100", "·": "000000010000000", "?": "111001010000010", "+": "000010111010000",
}

var programm := "testbild"
var kaputt := false
var bunker: Node3D
## eigener Zeitversatz, damit zwei Schirme mit demselben Programm nicht im Gleichschritt laufen
var versatz := 0.0
## Programm „wache“ (Verwaltungs-Grusel der Zeche, grusel/zechengrusel.gd): die Kamera zeigt den Raum, in dem man
## steht, mit einem selbst darin – und eine Gestalt, die von hinten näher kommt (0 weit hinten, 1 direkt dahinter;
## unter 0 keine). Über 1 nur noch „HINTER DIR“, wache_aus zeigt „KEIN SIGNAL“.
var wache_text := ""
var wache_gestalt := -1.0
var wache_aus := false

var _bild: Image
var _textur: ImageTexture
var _zeit := 0.0
var _seit := TAKT
var _melder: VisibleOnScreenNotifier3D
var _pong := {"x": 32.0, "y": 24.0, "vx": 21.0, "vy": 13.0, "links": 20.0, "rechts": 20.0, "pl": 0, "pr": 0}
var _zufall := RandomNumberGenerator.new()


## Baut Gehäuse, Bildfläche und Trefferfläche. Der Schirm hängt mit dem Rücken an z = 0 und zeigt nach +z;
## breite in Metern, das Bild ist 4 : 3.
func bauen(b: Node3D, breite: float, ebene: int, start := "testbild") -> Bildschirm:
	bunker = b
	programm = start
	_zufall.seed = hash(start) + int(breite * 100.0)
	var hoehe := breite * 0.75
	_bild = Image.create(B, H, false, Image.FORMAT_RGB8)
	_bild.fill(SCHWARZ)
	_textur = ImageTexture.create_from_image(_bild)
	var rahmen := MeshInstance3D.new()
	var kasten := BoxMesh.new()
	kasten.size = Vector3(breite + 0.08, hoehe + 0.08, 0.1)
	kasten.material = Stoffe.metall(Color(0.07, 0.075, 0.08), 0.6, 0.5)
	rahmen.mesh = kasten
	rahmen.position = Vector3(0, 0, 0.05)
	rahmen.layers = ebene
	add_child(rahmen)
	var flaeche := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(breite, hoehe)
	var stoff := StandardMaterial3D.new()
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.albedo_texture = _textur
	stoff.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	quad.material = stoff
	flaeche.mesh = quad
	flaeche.position = Vector3(0, 0, 0.102)
	flaeche.layers = ebene
	flaeche.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flaeche)
	var koerper := StaticBody3D.new()
	koerper.collision_layer = 1
	koerper.collision_mask = 0
	koerper.set_meta("ziel", self)
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = kasten.size
	form.shape = box
	koerper.add_child(form)
	koerper.position = rahmen.position
	add_child(koerper)
	_melder = VisibleOnScreenNotifier3D.new()
	_melder.aabb = AABB(Vector3(-breite / 2.0, -hoehe / 2.0, 0), Vector3(breite, hoehe, 0.2))
	add_child(_melder)
	return self


## Nächstes Programm (Kanal wechseln).
func umschalten() -> void:
	if kaputt:
		return
	programm = PROGRAMME[(PROGRAMME.find(programm) + 1) % PROGRAMME.size()]
	_seit = TAKT


## Ein Schuss zerschlägt den Schirm: Funken, Klirren, danach nur noch ein Sprung im dunklen Glas.
func beschossen(punkt: Vector3, richtung: Vector3, _wucht: float) -> void:
	if kaputt:
		return
	kaputt = true
	_seit = TAKT
	if is_inside_tree() and is_instance_valid(bunker):
		Effekte.funken(bunker, punkt, -richtung, 14)
		Effekte.klang_bei(bunker, Kleinklang.glas(), punkt, -6.0, randf_range(0.8, 0.95))


func _process(delta: float) -> void:
	_zeit += delta
	_seit += delta
	if _seit < TAKT or not _melder.is_on_screen():
		return
	malen(_zeit + versatz, _seit)
	_seit = 0.0


## Ein Bild des laufenden Programms malen (t = Zeit des Programms, dt = seit dem letzten Bild).
func malen(t: float, dt := TAKT) -> void:
	if kaputt:
		_kaputt(t)
	else:
		match programm:
			"tanz":
				_tanz(t)
			"wetter":
				_wetter(t)
			"pong":
				_pong_spiel(t, dt)
			"zahlen":
				_zahlen(t)
			"laden":
				_laden(t)
			"kamera":
				_kamera(t)
			"katze":
				_katze(t)
			"ekg":
				_ekg(t)
			"wache":
				_wache(t)
			_:
				_testbild(t)
	_textur.update(_bild)


# --- Malwerkzeug ----------------------------------------------------------------------------------

func _feld(x: int, y: int, b: int, h: int, farbe: Color) -> void:
	var r := Rect2i(x, y, b, h).intersection(Rect2i(0, 0, B, H))
	if r.size.x > 0 and r.size.y > 0:
		_bild.fill_rect(r, farbe)


func _punkt(x: int, y: int, farbe: Color) -> void:
	if x >= 0 and y >= 0 and x < B and y < H:
		_bild.set_pixel(x, y, farbe)


## Text in der Punktschrift; gibt die Breite in Punkten zurück. Unbekannte Zeichen bleiben leer.
func _text(x: int, y: int, text: String, farbe: Color, gross := 1) -> int:
	var cx := x
	for z in text.to_upper():
		var muster: String = ZEICHEN.get(z, "")
		if muster != "" and cx > -4 * gross and cx < B:
			for i in 15:
				if muster[i] == "1":
					_feld(cx + (i % 3) * gross, y + int(i / 3.0) * gross, gross, gross, farbe)
		cx += 4 * gross
	return cx - x


func _mittig(y: int, text: String, farbe: Color, gross := 1) -> void:
	_text(int((B - (text.length() * 4 - 1) * gross) / 2.0), y, text, farbe, gross)


## Übersetzt und ohne Umlaute (die Punktschrift kennt keine).
static func _t(text: String) -> String:
	return Sprache.t(text).replace("Ä", "AE").replace("Ö", "OE").replace("Ü", "UE").replace("ß", "SS")


# --- Programme ------------------------------------------------------------------------------------

func _testbild(t: float) -> void:
	var balken := [Color(0.8, 0.8, 0.8), Color(0.8, 0.8, 0.1), Color(0.1, 0.8, 0.8), Color(0.1, 0.8, 0.1), Color(0.8, 0.1, 0.8), Color(0.8, 0.1, 0.1),
		Color(0.1, 0.1, 0.8), Color(0.1, 0.1, 0.1)]
	for i in 8:
		_feld(i * 8, 0, 8, 30, balken[i])
	for i in 16:
		_feld(i * 4, 30, 4, 6, Color(i / 15.0, i / 15.0, i / 15.0))
	_feld(0, 36, B, 12, SCHWARZ)
	_feld(8, 11, 48, 9, SCHWARZ)
	_mittig(13, _t("SENDEPAUSE"), WEISS)
	_text(4, 40, "03" + (":" if fmod(t, 1.0) < 0.5 else " ") + "17", BERNSTEIN)
	_text(36, 40, "KANAL 9", Color(0.6, 0.6, 0.6))


## Die Schicht tanzt: drei Blockmänner auf einer blinkenden Tanzfläche.
func _tanz(t: float) -> void:
	var takt := int(t * 4.0)
	_feld(0, 0, B, H, Color(0.08, 0.03, 0.12))
	var lichter := [Color(1.0, 0.2, 0.6), Color(0.2, 0.8, 1.0), Color(1.0, 0.85, 0.2), Color(0.4, 1.0, 0.4)]
	for i in 8:
		_feld(i * 8, 40, 8, 8, (lichter[(i + takt) % 4] as Color).darkened(0.35 if (i + takt) % 2 == 0 else 0.7))
	for i in 5:   # Lichtkegel von der Decke
		var x := 6 + i * 13
		var f: Color = lichter[(i + int(takt / 2.0)) % 4]
		for y in 9:
			_feld(x - int(y / 2.0), 9 + y, 1 + y, 1, Color(f, 1.0).darkened(0.72))
	_mittig(2, _t("TANZPAUSE"), lichter[takt % 4])
	_blockmann(32, 38, takt, Color(0.42, 0.62, 0.36), Color(0.5, 0.2, 0.18), 2)
	_blockmann(13, 39, takt + 1, Color(0.5, 0.56, 0.4), Color(0.2, 0.3, 0.45), 1)
	_blockmann(51, 39, takt + 3, Color(0.36, 0.55, 0.42), Color(0.45, 0.4, 0.15), 1)


## Blockmann mit den Füßen bei (x, y), Tanzschritt nach takt, gross = Punktgröße.
func _blockmann(x: int, y: int, takt: int, haut: Color, hemd: Color, gross: int) -> void:
	var g := gross
	var hoch := -g if takt % 2 == 0 else 0
	var schritt := takt % 4
	# Beine wechseln
	_feld(x - 3 * g, y - 4 * g, 2 * g, 4 * g - (g if schritt % 2 == 0 else 0), Color(0.15, 0.17, 0.25))
	_feld(x + g, y - 4 * g, 2 * g, 4 * g - (g if schritt % 2 == 1 else 0), Color(0.15, 0.17, 0.25))
	# Rumpf und Kopf wippen
	_feld(x - 3 * g, y - 10 * g + hoch, 6 * g, 6 * g, hemd)
	_feld(x - 2 * g, y - 15 * g + hoch, 4 * g, 4 * g, haut)
	_feld(x - g, y - 14 * g + hoch, g, g, SCHWARZ)
	_feld(x + g, y - 14 * g + hoch, g, g, SCHWARZ)
	_feld(x - g, y - 12 * g + hoch, 2 * g, g, Color(0.3, 0.05, 0.05))
	# Arme: links hoch, beide seitlich, rechts hoch, beide hoch
	var links_hoch := schritt == 0 or schritt == 3
	var rechts_hoch := schritt == 2 or schritt == 3
	if links_hoch:
		_feld(x - 5 * g, y - 15 * g + hoch, 2 * g, 6 * g, haut)
	else:
		_feld(x - 7 * g, y - 10 * g + hoch, 4 * g, 2 * g, haut)
	if rechts_hoch:
		_feld(x + 3 * g, y - 15 * g + hoch, 2 * g, 6 * g, haut)
	else:
		_feld(x + 3 * g, y - 10 * g + hoch, 4 * g, 2 * g, haut)


## Wetter an der Oberfläche: Es regnet Asche, heute, morgen und übermorgen.
func _wetter(t: float) -> void:
	_feld(0, 0, B, H, Color(0.08, 0.1, 0.16))
	_feld(0, 0, B, 8, Color(0.14, 0.2, 0.34))
	_mittig(1, _t("WETTER OBEN"), WEISS)
	# Wolke
	var grau := Color(0.45, 0.45, 0.47)
	_feld(6, 16, 20, 7, grau)
	_feld(9, 12, 9, 5, grau)
	_feld(16, 14, 8, 4, grau.lightened(0.15))
	for i in 9:   # Asche fällt
		var x := 7 + (i * 7) % 19
		var y := 24 + int(fmod(t * 7.0 + i * 3.7, 12.0))
		_punkt(x, y, Color(0.7, 0.7, 0.7))
	_text(32, 12, _t("ASCHE"), WEISS)
	_text(32, 19, "100%", BERNSTEIN)
	_text(32, 26, "-41 C", Color(0.5, 0.8, 1.0))
	# Laufband unten
	_feld(0, 38, B, 10, Color(0.5, 0.08, 0.06))
	var band := _t("MORGEN: ASCHE  ·  UEBERMORGEN: ASCHE  ·  SONNTAG: ASCHE  ·  ")
	var breite := band.length() * 4
	var ab := -int(fmod(t * 12.0, float(breite)))
	_text(ab, 41, band, WEISS)
	_text(ab + breite, 41, band, WEISS)


## Pong gegen sich selbst: Beide Schläger folgen dem Ball, einer patzt ab und zu.
func _pong_spiel(_t_: float, dt: float) -> void:
	var p := _pong
	dt = minf(dt, 0.3)
	p.x += p.vx * dt
	p.y += p.vy * dt
	if p.y < 9.0 or p.y > H - 3.0:
		p.vy = -p.vy
		p.y = clampf(p.y, 9.0, H - 3.0)
	var folgen := 24.0 * dt
	p.links = move_toward(p.links, p.y - 3.0, folgen)
	p.rechts = move_toward(p.rechts, p.y - 3.0, folgen * 0.8)
	if p.x < 5.0 and p.vx < 0.0:
		if absf(p.y - (p.links + 3.0)) < 5.0:
			p.vx = -p.vx
		elif p.x < 0.0:
			p.pr = (p.pr + 1) % 10
			p.x = 32.0
	if p.x > B - 6.0 and p.vx > 0.0:
		if absf(p.y - (p.rechts + 3.0)) < 5.0:
			p.vx = -p.vx
		elif p.x > B:
			p.pl = (p.pl + 1) % 10
			p.x = 32.0
	_feld(0, 0, B, H, SCHWARZ)
	for y in range(8, H, 4):
		_feld(31, y, 1, 2, Color(0.4, 0.4, 0.4))
	_feld(0, 7, B, 1, Color(0.4, 0.4, 0.4))
	_text(22, 1, str(p.pl), WEISS)
	_text(39, 1, str(p.pr), WEISS)
	_feld(2, int(p.links), 2, 7, GRUEN)
	_feld(B - 4, int(p.rechts), 2, 7, GRUEN)
	_feld(int(p.x), int(p.y), 2, 2, WEISS)


## Zahlensender der Kammer K: sagt die drei Ziffern des Codes durch, ein Punkt je Stelle.
func _zahlen(t: float) -> void:
	_feld(0, 0, B, H, Color(0.01, 0.07, 0.04))
	_text(2, 2, _t("ZAHLENSENDER K"), GRUEN.darkened(0.3))
	var code := Geheimkammer.CODE
	var schritt := int(fmod(t / 1.6, float(code.length() + 2)))
	if schritt < code.length():
		_mittig(11, "·".repeat(schritt + 1), GRUEN)
		_mittig(18, code[schritt], GRUEN, 4)
	else:
		_mittig(24, "- - -", GRUEN.darkened(0.4))
	for i in 16:   # Pegel
		var h := 1 + int(absf(sin(t * 6.0 + i * 1.3)) * (5.0 if schritt < code.length() else 1.0))
		_feld(i * 4, H - 1 - h, 3, h, GRUEN.darkened(0.5))


## Das Update wird nie fertig.
func _laden(t: float) -> void:
	_feld(0, 0, B, H, Color(0.03, 0.05, 0.12))
	_mittig(4, _t("UPDATE LAEUFT"), WEISS)
	_feld(6, 16, 52, 8, Color(0.2, 0.2, 0.25))
	_feld(7, 17, 49, 6, GRUEN.darkened(0.2))
	if fmod(t, 1.0) < 0.5:
		_feld(55, 17, 1, 6, GRUEN)
	_mittig(27, "99%", GRUEN)
	_mittig(35, _t("NOCH 41 TAGE"), BERNSTEIN)
	var dreh := int(t * 6.0) % 4
	_text(30, 42, ["-", "/", "!", "/"][dreh], Color(0.6, 0.6, 0.7))


## Kamera 3 im Lager: ein leerer Gang. Meistens.
func _kamera(t: float) -> void:
	var grau := Color(0.16, 0.19, 0.17)
	_feld(0, 0, B, H, grau)
	# Gang in die Tiefe: Boden, Decke, Rückwand
	_feld(0, 34, B, 14, grau.darkened(0.35))
	_feld(0, 0, B, 9, grau.darkened(0.5))
	_feld(24, 9, 16, 25, grau.darkened(0.6))
	for i in 5:
		_punkt(23 - i * 5, 34 + i * 3, grau.lightened(0.2))
		_punkt(40 + i * 5, 34 + i * 3, grau.lightened(0.2))
	_feld(30, 10, 4, 1, WEISS.darkened(0.3))   # Lampe hinten
	# alle paar Sekunden geht jemand durchs Bild
	var lauf := fmod(t, 14.0)
	if lauf > 9.0 and lauf < 12.0:
		var x := int(lerpf(-6.0, 68.0, (lauf - 9.0) / 3.0))
		var wank := int(sin(lauf * 9.0) * 1.5)
		_feld(x, 18 + wank, 5, 6, Color(0.03, 0.04, 0.03))
		_feld(x + 1, 13 + wank, 3, 5, Color(0.03, 0.04, 0.03))
		_feld(x + 5, 19 + wank, 4, 2, Color(0.03, 0.04, 0.03))
		_feld(x, 24 + wank, 2, 10, Color(0.03, 0.04, 0.03))
		_feld(x + 3, 24 + wank, 2, 9, Color(0.03, 0.04, 0.03))
	for i in 26:   # Bildrauschen
		_punkt(_zufall.randi_range(0, B - 1), _zufall.randi_range(0, H - 1), Color(0.5, 0.55, 0.5))
	_text(2, 2, _t("KAM 3 LAGER"), WEISS)
	if fmod(t, 1.0) < 0.6:
		_feld(56, 2, 4, 4, ROT)
	if lauf > 12.0 and lauf < 12.5:
		_feld(0, 16, B, 14, SCHWARZ)
		_mittig(21, _t("KEIN SIGNAL"), WEISS)


## Die Kamera sieht den Raum von oben aus der Ecke: den Spieler mit seiner Lampe – und die Gestalt hinter ihm.
func _wache(t: float) -> void:
	var grau := Color(0.15, 0.18, 0.16)
	_feld(0, 0, B, H, grau.darkened(0.45))
	# Boden als Trapez von oben, Fliesenfugen
	for y in range(14, H):
		var halb := int(lerpf(18.0, 34.0, float(y - 14) / (H - 14)))
		_feld(32 - halb, y, halb * 2, 1, grau if y % 6 != 0 else grau.darkened(0.25))
	for i in 7:   # Fugen laufen nach hinten zusammen
		for y in range(14, H, 2):
			var u := float(y - 14) / (H - 14)
			_punkt(int(lerpf(14.0 + i * 6.0, -2.0 + i * 11.0, u)), y, grau.darkened(0.3))
	_feld(0, 8, B, 6, grau.darkened(0.6))   # Rückwand
	if wache_aus:
		_feld(0, 16, B, 14, SCHWARZ)
		_mittig(21, _t("KEIN SIGNAL"), WEISS)
		_rauschen(60)
		return
	if wache_gestalt >= 1.0:
		_feld(0, 0, B, H, SCHWARZ)
		if fmod(t, 0.5) < 0.35:
			_mittig(20, _t("HINTER DIR"), ROT)
		_rauschen(30)
		return
	# man selbst: hell, mit dem Lichtfleck der Lampe vor sich
	var sx := 32
	var sy := 36
	_feld(sx - 4, sy + 2, 9, 3, Color(0.4, 0.4, 0.32))
	_feld(sx - 2, sy - 9, 5, 7, Color(0.72, 0.74, 0.7))
	_feld(sx - 1, sy - 13, 3, 4, Color(0.8, 0.8, 0.76))
	_feld(sx - 2, sy - 2, 2, 5, Color(0.6, 0.62, 0.58))
	_feld(sx + 1, sy - 2, 2, 5, Color(0.6, 0.62, 0.58))
	if wache_gestalt >= 0.0:
		# die Gestalt: schwarz, kommt aus dem Hintergrund schräg hinter einen
		var k := clampf(wache_gestalt, 0.0, 1.0)
		var gx := int(lerpf(46.0, sx + 5.0, k))
		var gy := int(lerpf(20.0, sy + 1.0, k))
		var g := int(lerpf(1.0, 2.0, k))
		var schwarz := Color(0.01, 0.012, 0.01)
		var wank := int(sin(t * 7.0) * k)
		_feld(gx - 2 * g, gy - 9 * g + wank, 5 * g, 7 * g, schwarz)
		_feld(gx - g, gy - 13 * g + wank, 3 * g, 4 * g, schwarz)
		_feld(gx - 2 * g, gy - 2 * g, 2 * g, 5 * g - 1, schwarz)
		_feld(gx + g, gy - 2 * g, 2 * g, 5 * g - 1, schwarz)
		_feld(gx - 4 * g, gy - 8 * g + wank, 2 * g, 5 * g, schwarz)   # Arm nach einem ausgestreckt
		if k > 0.5:
			_punkt(gx, gy - 11 * g + wank, ROT)
		_rauschen(18 + int(k * 60.0))
	else:
		_rauschen(18)
	_text(2, 2, wache_text, WEISS)
	if fmod(t, 1.0) < 0.6:
		_feld(56, 2, 4, 4, ROT)


func _rauschen(menge: int) -> void:
	for i in menge:
		_punkt(_zufall.randi_range(0, B - 1), _zufall.randi_range(0, H - 1), Color(0.5, 0.55, 0.5))


## Interne Schulung: Ruhe bewahren. Mit Katze.
func _katze(t: float) -> void:
	_feld(0, 0, B, H, Color(0.2, 0.26, 0.36))
	_feld(0, 38, B, 10, Color(0.34, 0.26, 0.2))
	var fell := Color(0.9, 0.55, 0.2)
	var dunkel := fell.darkened(0.3)
	# Schwanz wedelt
	var schwanz := int(sin(t * 3.0) * 3.0)
	_feld(40, 30, 8, 3, fell)
	_feld(46 + schwanz, 24, 3, 7, fell)
	# Körper, Kopf, Ohren
	_feld(22, 24, 20, 14, fell)
	_feld(24, 12, 16, 13, fell)
	_feld(24, 8, 4, 5, fell)
	_feld(36, 8, 4, 5, fell)
	_feld(25, 10, 2, 2, Color(0.95, 0.7, 0.7))
	_feld(37, 10, 2, 2, Color(0.95, 0.7, 0.7))
	for i in 3:   # Streifen
		_feld(26 + i * 5, 26, 2, 5, dunkel)
	# Augen blinzeln, Nase, Schnurrhaare
	var zu := fmod(t, 3.2) > 3.0
	for x in [27, 34]:
		if zu:
			_feld(x, 18, 3, 1, SCHWARZ)
		else:
			_feld(x, 16, 3, 4, Color(0.3, 0.9, 0.4))
			_feld(x + 1, 16, 1, 4, SCHWARZ)
	_feld(31, 20, 2, 1, Color(0.95, 0.5, 0.55))
	for y in [20, 22]:
		_feld(19, y, 5, 1, WEISS)
		_feld(40, y, 5, 1, WEISS)
	_feld(24, 38, 5, 2, WEISS)
	_feld(34, 38, 5, 2, WEISS)
	_mittig(1, _t("RUHE BEWAHREN"), WEISS)
	if fmod(t, 2.0) < 1.0:   # Herzchen
		_feld(52, 12, 2, 2, ROT)
		_feld(55, 12, 2, 2, ROT)
		_feld(52, 14, 5, 2, ROT)
		_feld(53, 16, 3, 1, ROT)
		_punkt(54, 17, ROT)
	_mittig(42, _t("SCHULUNG 7/9"), Color(1, 1, 1, 1).darkened(0.25))


## EKG der Krankenstation: Patient 7 hat keinen Puls. Fast keinen.
func _ekg(t: float) -> void:
	_feld(0, 0, B, H, Color(0.0, 0.03, 0.02))
	for x in range(0, B, 8):
		_feld(x, 8, 1, 32, Color(0.0, 0.12, 0.08))
	for y in range(8, 40, 8):
		_feld(0, y, B, 1, Color(0.0, 0.12, 0.08))
	var schlag := fmod(t, 9.0) > 7.6   # selten ein einzelner Schlag
	var kopf := int(fmod(t * 20.0, float(B)))
	var vorher := 26
	for x in B:
		var y := 26
		var d := (kopf - x + B) % B   # Abstand hinter dem Schreibkopf
		if schlag and d >= 4 and d < 10:
			y = [26, 22, 12, 34, 28, 26][d - 4]
		if d < B - 6:
			_feld(x, mini(y, vorher), 1, absi(y - vorher) + 1, GRUEN.darkened(clampf(d / 80.0, 0.0, 0.7)))
		vorher = y
	_text(2, 1, _t("PATIENT 7"), GRUEN.darkened(0.2))
	_text(2, 42, _t("PULS"), GRUEN.darkened(0.2))
	_text(22, 42, "1" if schlag else "0", ROT if not schlag else GRUEN)
	if not schlag and fmod(t, 1.0) < 0.5:
		_feld(58, 42, 4, 4, ROT)


func _kaputt(t: float) -> void:
	_feld(0, 0, B, H, Color(0.01, 0.01, 0.015))
	var glas := Color(0.35, 0.4, 0.42)
	for i in 14:   # Sprung von der Mitte nach außen
		_punkt(30 + i, 22 - int(i * 0.9), glas)
		_punkt(30 - i, 22 + int(i * 0.5), glas)
		_punkt(30 + int(i * 0.4), 22 + i, glas)
		_punkt(30 - int(i * 0.7), 22 - i, glas)
	if fmod(t, 5.0) < 0.15:   # letztes Zucken
		_feld(0, _zufall.randi_range(4, H - 6), B, 2, Color(0.5, 0.55, 0.6))
