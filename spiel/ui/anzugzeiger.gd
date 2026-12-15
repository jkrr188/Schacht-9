class_name Anzugzeiger
extends Control
## Zeichen der Anzugstufe im HUD, unten links über den Modulen: eine Raute mit der Mark-Ziffer, daneben je Technik
## ihr Zeichen ohne Text. Mark II: ein schräger Balken je Schub-Ladung (voll = Düsenblau, lädt = füllt sich von unten),
## der beim Zünden aufblitzt. Beim Schub ziehen kurz Fahrtstriche vom Bildrand zur Mitte. Rechnet nichts selbst:
## Die Zahlen stehen in Marks und im Anzug. Erscheint erst ab Mark II (Anzugtechnik hängt es an).

const LINKS := 44.0
const UNTEN := 372.0                   ## Oberkante über dem unteren Rand (über der Modulleiste)
const RAUTE := 17.0
const BALKEN := Vector2(11.0, 26.0)
const DUNKEL := Color(0.08, 0.1, 0.12, 0.72)
const RAND := Color(0.93, 0.91, 0.86, 0.55)
const STRICHE := 22

var sp: Spieler
var _stampf := 0.0
var _zeit := 0.0                       ## echte Zeit (läuft in der Zeitlupe normal weiter)
var _winkel := PackedFloat32Array()
var _schrift: Font


func einrichten(spieler: Spieler) -> Anzugzeiger:
	sp = spieler
	sp.anzug.geschoben.connect(_geschoben)
	_geschoben(false)
	sp.anzug.gestampft.connect(func(_wucht: float): _stampf = 1.0)
	return self


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_schrift = Schilder.schrift("druck")


func _geschoben(_luft: bool) -> void:
	_winkel.resize(STRICHE)
	for i in STRICHE:
		_winkel[i] = TAU * (i + randf()) / STRICHE


## Was gerade zu sehen ist (für Tests): Stufe, volle Ladungen, Platz für Ladungen.
func stand() -> Dictionary:
	var a := sp.anzug
	return {"mark": a.mark, "voll": int(floor(a.schub + 0.001)), "plaetze": a.schub_ladungen, "sichtbar": visible and a.mark >= 2,
		"ueber": a.mark >= 5, "ueber_voll": a.ueber_ladung >= 1.0, "ueber_laeuft": a.ueber_rest > 0.0, "kuppel": a.mark >= 4, "kuppel_bereit": a.kuppel_bereit >= 1.0, "drohne": a.mark >= 3, "drohne_bereit": a.drohne_bereit >= 1.0,
		"schild": a.mark >= Marks.SCHILD_AB, "schild_energie": a.block_energie, "schild_offen": a.block > 0.5, "schild_gesperrt": a.block_gesperrt > 0.0}


func _process(delta: float) -> void:
	visible = is_instance_valid(sp) and not sp.tot
	_stampf = maxf(_stampf - delta * 2.5, 0.0)
	_zeit += delta / maxf(Engine.time_scale, 0.05)
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(sp):
		return
	var a := sp.anzug
	var mitte := Vector2(LINKS + RAUTE, size.y - UNTEN)
	var _fahrt := a.schub_feuer
	var farbe := Marks.FARBE.lerp(Color.WHITE, _fahrt * 0.7)
	# Raute mit der Stufe
	var raute := PackedVector2Array([mitte + Vector2(0, -RAUTE), mitte + Vector2(RAUTE, 0), mitte + Vector2(0, RAUTE), mitte + Vector2(-RAUTE, 0)])
	draw_colored_polygon(raute, DUNKEL)
	raute.append(raute[0])
	draw_polyline(raute, farbe, 2.0, true)
	var ziffer: String = Marks.ZIFFERN[clampi(a.mark, 1, Marks.MAX)]
	var breite := _schrift.get_string_size(ziffer, HORIZONTAL_ALIGNMENT_CENTER, -1, 15).x
	draw_string(_schrift, mitte + Vector2(-breite / 2.0, 5.5), ziffer, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.95, 0.94, 0.9))
	# Schub-Ladungen: schräge Balken, die sich von unten füllen
	for i in a.schub_ladungen:
		var fuell := clampf(a.schub - i, 0.0, 1.0)
		var o := mitte + Vector2(RAUTE + 12.0 + i * (BALKEN.x + 6.0), -BALKEN.y / 2.0)
		draw_colored_polygon(_balken(o, 1.0), DUNKEL)
		if fuell > 0.0:
			var f := farbe if fuell >= 1.0 else Color(Marks.FARBE, 0.45)
			draw_colored_polygon(_balken(o, fuell), f)
		var rand := _balken(o, 1.0)
		rand.append(rand[0])
		draw_polyline(rand, RAND if fuell < 1.0 else farbe, 1.2, true)
	# Schulterdrohne (Mark III): ein Auge zwischen zwei Rotoren, darum ein Ring, der sich mit dem Befehl füllt
	if a.mark >= 3:
		var d := mitte + Vector2(RAUTE + 12.0 + a.schub_ladungen * (BALKEN.x + 6.0) + 20.0, 0)
		var df := Color(1.0, 0.45, 0.15) if a.drohne_sturm else Marks.FARBE
		draw_circle(d, 15.0, DUNKEL)
		draw_arc(d, 15.0, 0, TAU, 40, RAND if a.drohne_bereit < 1.0 else df, 1.2, true)
		if a.drohne_bereit < 1.0 and not a.drohne_sturm:
			draw_arc(d, 15.0, -PI / 2.0, -PI / 2.0 + TAU * a.drohne_bereit, 40, Color(df, 0.8), 2.4, true)
		draw_rect(Rect2(d + Vector2(-4.0, -3.0), Vector2(8.0, 6.0)), df if a.drohne_bereit >= 1.0 or a.drohne_sturm else Color(df, 0.4))
		for s in [-1.0, 1.0]:
			draw_line(d + Vector2(s * 4.0, 0), d + Vector2(s * 10.0, 0), RAND, 1.5, true)
			draw_line(d + Vector2(s * 10.0 - 3.5, -3.5), d + Vector2(s * 10.0 + 3.5, -3.5), df, 1.5, true)
	# Schildkuppel (Mark IV): ein Bogen über einer Linie; füllt sich beim Laden, beim Halten und läuft ab, solange sie steht
	if a.mark >= 4:
		var k := mitte + Vector2(RAUTE + 12.0 + a.schub_ladungen * (BALKEN.x + 6.0) + 60.0, 4.0)
		var kf := Marks.FARBE
		draw_circle(k + Vector2(0, -4.0), 15.0, DUNKEL)
		var anteil := a.kuppel_bereit
		if a.kuppel_rest > 0.0:
			anteil = a.kuppel_rest / Marks.KUPPEL_DAUER
			kf = Color(0.6, 1.0, 1.0)
		var voll := a.kuppel_bereit >= 1.0 or a.kuppel_rest > 0.0
		draw_arc(k, 10.0, PI, TAU, 24, RAND, 1.2, true)
		draw_arc(k, 10.0, PI, PI + PI * anteil, 24, kf if voll else Color(kf, 0.5), 2.6, true)
		draw_line(k + Vector2(-11.0, 1.0), k + Vector2(11.0, 1.0), kf if voll else RAND, 1.5, true)
		if a.kuppel_halten > 0.0:
			draw_arc(k + Vector2(0, -4.0), 15.0, -PI / 2.0, -PI / 2.0 + TAU * a.kuppel_halten, 40, Color.WHITE, 2.4, true)
	# Überladung (Mark V): Ring um die Raute füllt sich mit Kills, pulst voll geladen; läuft sie, zählt er herunter
	# und am Bildrand züngeln blaue Flammen
	if a.mark >= 5:
		var uf := Marks.UEBER_FARBE.lerp(Color.WHITE, 0.3)
		if a.ueber_rest > 0.0:
			draw_arc(mitte, RAUTE + 6.0, -PI / 2.0, -PI / 2.0 + TAU * a.ueber_rest / Marks.UEBER_DAUER, 48, Color.WHITE, 3.0, true)
			_flammen(a.ueber_rest)
		elif a.ueber_ladung >= 1.0:
			draw_arc(mitte, RAUTE + 6.0 + 2.0 * sin(_zeit * 6.0), 0, TAU, 48, uf.lerp(Color.WHITE, 0.5 + 0.5 * sin(_zeit * 6.0)), 3.0, true)
		elif a.ueber_ladung > 0.0:
			draw_arc(mitte, RAUTE + 6.0, -PI / 2.0, -PI / 2.0 + TAU * a.ueber_ladung, 48, Color(uf, 0.85), 2.2, true)
	# Armschild (ab Mark II): Energieleiste unter der Reihe, davor ein kleiner Fächer; offen heller, leer rot blinkend
	if a.mark >= Marks.SCHILD_AB:
		var o := mitte + Vector2(RAUTE + 30.0, RAUTE + 6.0)
		var lang := 96.0
		var gesperrt := a.block_gesperrt > 0.0
		var sf := Marks.SCHILD_FARBE if not gesperrt else Color(1.0, 0.3, 0.15, 0.5 + 0.5 * signf(sin(_zeit * 14.0)))
		var nabe := o + Vector2(-12.0, 5.0)
		for i in 5:
			var w := PI + PI * (i + 0.5) / 5.0
			var weit := 9.0 * (0.45 + 0.55 * a.block)
			draw_line(nabe, nabe + Vector2(cos(w), sin(w)) * weit, sf if a.block > 0.1 or gesperrt else RAND, 2.0, true)
		draw_rect(Rect2(o, Vector2(lang, 6.0)), DUNKEL)
		var anteil := a.block_energie / Marks.SCHILD_ENERGIE
		if gesperrt:
			anteil = 1.0 - a.block_gesperrt / Marks.SCHILD_LEER
		draw_rect(Rect2(o, Vector2(lang * anteil, 6.0)), Color(sf, 0.95 if a.block > 0.1 else 0.6) if not gesperrt else Color(1.0, 0.3, 0.15, 0.7))
		draw_rect(Rect2(o, Vector2(lang, 6.0)), sf if a.block > 0.1 else RAND, false, 1.0)
	# Fahrtstriche vom Rand zur Mitte, Stoßring beim Stampfer
	if _fahrt > 0.0 and _winkel.size() == STRICHE:
		var m := size / 2.0
		var weit := size.length() / 2.0
		for w in _winkel:
			var r := Vector2(cos(w), sin(w))
			var aussen := weit * (1.0 - 0.12 * (1.0 - _fahrt))
			var innen := aussen * (0.52 + 0.14 * sin(w * 7.0))
			var hell := Marks.FARBE.lerp(Color.WHITE, 0.6)
			draw_polygon(PackedVector2Array([m + r * aussen + r.orthogonal() * 5.0, m + r * aussen - r.orthogonal() * 5.0, m + r * innen]),
				PackedColorArray([Color(hell, 0.75 * _fahrt), Color(hell, 0.75 * _fahrt), Color(hell, 0.0)]))
	if _stampf > 0.0:
		draw_arc(size / 2.0, size.y * (0.75 - 0.3 * _stampf), 0, TAU, 96, Color(Marks.FARBE, 0.22 * _stampf), 6.0 * _stampf + 1.0, true)


## Blaue Flammen am unteren und seitlichen Bildrand, solange die Überladung läuft (in der letzten Sekunde blasser).
func _flammen(rest: float) -> void:
	var stark := clampf(rest, 0.0, 1.0)
	var blau := Marks.UEBER_FARBE
	var n := 26
	for i in n:
		var x := size.x * (i + 0.5) / n
		var hoch := size.y * (0.1 + 0.07 * sin(_zeit * 5.0 + i * 1.7) + 0.05 * sin(_zeit * 8.3 + i * 0.6)) * (1.4 - absf(i - n / 2.0) / n)
		var halb := size.x / n * 0.8
		draw_polygon(PackedVector2Array([Vector2(x - halb, size.y), Vector2(x + halb, size.y), Vector2(x + sin(_zeit * 4.0 + i) * 12.0, size.y - hoch)]),
			PackedColorArray([Color(blau, 0.42 * stark), Color(blau, 0.42 * stark), Color(blau.lerp(Color.WHITE, 0.6), 0.0)]))
	for s in [0.0, 1.0]:
		var x0: float = size.x * s
		var innen: float = size.x * (0.07 if s == 0.0 else 0.93)
		draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x0, size.y), Vector2(innen, size.y), Vector2(innen, 0)]),
			PackedColorArray([Color(blau, 0.3 * stark), Color(blau, 0.3 * stark), Color(blau, 0.0), Color(blau, 0.0)]))


func _balken(o: Vector2, fuell: float) -> PackedVector2Array:
	var schraeg := 5.0
	var oben := BALKEN.y * (1.0 - fuell)
	var s := schraeg * (1.0 - fuell)
	return PackedVector2Array([o + Vector2(schraeg - s, oben), o + Vector2(schraeg - s + BALKEN.x, oben),
		o + Vector2(BALKEN.x, BALKEN.y), o + Vector2(0, BALKEN.y)])
