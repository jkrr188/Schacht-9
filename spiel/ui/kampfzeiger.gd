class_name Kampfzeiger
extends Control
## Zwei kleine Zeichen unten in der Mitte, ohne Text (Stil der Zielleiste): links die Serie (Schichtwerk.serie: Kills am
## Stück ohne eigenen Treffer) als Reihe feiner Striche mit Rauten an den Stellen, an denen es Rohkristalle gibt
## (Zweige.SERIE), rechts die Ladung des Ausrasters der Waffe in der Hand (Mutation auf Stufe IX, Waffe.ausraster) als
## Ring um eine Raute in der Farbe ihrer Resonanz. Beides erscheint erst, wenn es etwas zu zeigen gibt, und rechnet
## nichts selbst: Die Zahlen stehen in Zweige und Waffenleiter.

const UNTEN := 176.0                   ## Abstand der Serie vom unteren Rand
const STRICH := 7.0                    ## Abstand der Striche
const GOLD := Color("ffc479")
const HELL := Color("f4efe4")
const DUNKEL := Color("6c7772")
const ROT := Color("ff4d6d")
const RING := 13.0                     ## Radius des Ausraster-Rings
const AB := 2                          ## ab so vielen Kills am Stück zeigt sich die Serie

var b: Bunker
var _serie := 0                        ## gezeigter Stand (für das Aufblitzen bei einer Raute und das Reißen)
var _blitz := 0.0
var _riss := 0.0
var _riss_laenge := 0
var _deckung := 0.0
var _ladung := 0.0                     ## gezeigte Ladung des Ausrasters (läuft der echten nach)
var _zeit := 0.0


func _init(bunker: Bunker) -> void:
	b = bunker
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## Was gerade zu sehen ist (für Tests): Stand im laufenden Durchgang der Serie, erreichte Rauten, Ladung 0..1.
func stand() -> Dictionary:
	var serie := b.schicht.serie if b.schicht != null else 0
	var im_lauf := Kampfzeiger.im_durchgang(serie)
	var rauten := 0
	for s: Array in Zweige.SERIE:
		if im_lauf >= int(s[0]):
			rauten += 1
	return {"serie": im_lauf, "rauten": rauten, "serie_sichtbar": zeigt() and serie >= AB,
		"ausraster": ladung(), "ausraster_sichtbar": zeigt() and hat_ausraster(), "laeuft": _waffe() != null and _waffe().ausraster_laeuft()}


## Stand im laufenden Durchgang: Nach der vollen Serie zählt sie von vorn (wie Schichtwerk._serie_weiter).
static func im_durchgang(serie: int) -> int:
	return 0 if serie <= 0 else (serie - 1) % Zweige.serie_voll() + 1


func _waffe() -> Waffe:
	return b.spieler.waffe if is_instance_valid(b.spieler) else null


## Trägt die Waffe in der Hand einen Ausraster (Mutation auf dem dritten Platz, Stufe erreicht)?
func hat_ausraster() -> bool:
	var w := _waffe()
	return w != null and w.stufe >= int(Waffenleiter.MUTATION_AUF[2]) and String(w.mutationen[2]) != ""


func ladung() -> float:
	var w := _waffe()
	if w == null or not hat_ausraster():
		return 0.0
	return 1.0 if w.ausraster_laeuft() else clampf(float(w.ausraster) / Waffenleiter.AUSRASTER_KILLS, 0.0, 1.0)


func zeigt() -> bool:
	var sp := b.spieler
	return is_instance_valid(sp) and not sp.tot and b.hud != null and not b.hud._ende.visible \
		and not b.hud._fernrohr.visible and not b.hud.ruhig and not (b.klub != null and b.klub.feld.visible)


func _process(delta: float) -> void:
	_zeit += delta
	var serie := b.schicht.serie if b.schicht != null else 0
	if serie != _serie:
		if serie == 0 and _serie >= AB:
			_riss = 1.0
			_riss_laenge = Kampfzeiger.im_durchgang(_serie)
		elif serie > _serie and Zweige.serie_bonus(Kampfzeiger.im_durchgang(serie)) > 0:
			_blitz = 1.0
		_serie = serie
	_blitz = maxf(0.0, _blitz - delta * 1.4)
	_riss = maxf(0.0, _riss - delta * 1.8)
	_deckung = move_toward(_deckung, 1.0 if serie >= AB else 0.0, delta * 3.0)
	_ladung = move_toward(_ladung, ladung(), delta * 1.5)
	queue_redraw()


func _draw() -> void:
	if not zeigt():
		return
	var gross := get_viewport_rect().size
	var mitte := Vector2(gross.x / 2.0, gross.y - UNTEN)
	if _deckung > 0.01 or _riss > 0.01:
		_serie_zeichnen(mitte)
	if hat_ausraster():
		_ring_zeichnen(Vector2(gross.x / 2.0 + 74.0, gross.y - 132.0))


## Reihe der Striche: gefüllt bis zum Stand, Rauten an den Stellen mit Rohkristall.
func _serie_zeichnen(mitte: Vector2) -> void:
	var voll := Zweige.serie_voll()
	var gerissen := _riss > 0.01 and _serie == 0
	var laenge := _riss_laenge if gerissen else Kampfzeiger.im_durchgang(_serie)
	var a := _riss if gerissen else _deckung
	var links := mitte.x - (voll - 1) * STRICH / 2.0
	var grund := Rect2(links - 12.0, mitte.y - 11.0, (voll - 1) * STRICH + 24.0, 22.0)
	draw_rect(grund, Color(0.02, 0.03, 0.035, 0.42 * a))
	for i in voll:
		var n := i + 1
		var x := links + i * STRICH
		var da := n <= laenge
		var farbe := (ROT if gerissen else GOLD) if da else DUNKEL
		if Zweige.serie_bonus(n) > 0:
			var r := 5.0 + (3.0 * _blitz if n == laenge else 0.0)
			_raute(Vector2(x, mitte.y), r, Color(farbe if da else HELL, (1.0 if da else 0.55) * a), da)
		else:
			var h := 5.0 if da else 3.0
			draw_line(Vector2(x, mitte.y - h), Vector2(x, mitte.y + h), Color(farbe, (0.95 if da else 0.6) * a), 2.0)
	if _blitz > 0.0 and not gerissen:
		draw_rect(grund.grow(3.0 * _blitz), Color(GOLD, 0.5 * _blitz * a), false, 1.5)


## Ring des Ausrasters: füllt sich im Uhrzeigersinn, voll geladen bzw. laufend pulst er.
func _ring_zeichnen(ort: Vector2) -> void:
	var w := _waffe()
	var farbe := Resonanz.farbe_von(w.resonanz).lerp(HELL, 0.15)
	var laeuft := w.ausraster_laeuft()
	var puls := 0.5 + 0.5 * sin(_zeit * 9.0)
	draw_circle(ort, RING + 4.0, Color(0.02, 0.03, 0.035, 0.45))
	draw_arc(ort, RING, 0.0, TAU, 40, Color(DUNKEL, 0.7), 2.0, true)
	if _ladung > 0.005:
		var breite := 3.0 + (1.5 * puls if laeuft else 0.0)
		draw_arc(ort, RING, -PI / 2.0, -PI / 2.0 + TAU * _ladung, 40, Color(farbe.lerp(Color.WHITE, 0.4 * puls) if laeuft else farbe, 0.95), breite, true)
	_raute(ort, 5.0 + (2.0 * puls if laeuft else 0.0), Color(farbe, 1.0 if laeuft else 0.35 + 0.5 * _ladung), true)


func _raute(ort: Vector2, r: float, farbe: Color, gefuellt: bool) -> void:
	var ecken := PackedVector2Array([ort + Vector2(0, -r), ort + Vector2(r * 0.72, 0), ort + Vector2(0, r), ort + Vector2(-r * 0.72, 0)])
	if gefuellt:
		draw_colored_polygon(ecken, farbe)
	else:
		ecken.append(ecken[0])
		draw_polyline(ecken, farbe, 1.5, true)
