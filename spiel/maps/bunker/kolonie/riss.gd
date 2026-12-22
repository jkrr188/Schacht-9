class_name Riss
extends CanvasLayer
## Die Wirklichkeit reißt: Bildeffekt über dem 3D-Bild und unter dem HUD, wenn in der Kolonie ein Raum gegen seinen
## Albtraum tauscht (und zurück). Drei Dinge, alle in Spielzeit:
##   kippen(im_dunkeln)  das Bild fällt verdreht in seine Mitte, wird DUNKEL Sekunden ganz schwarz (dann läuft
##                       im_dunkeln, genau einmal) und geht auf wie ein Auge. Mit der üblichen Dauer sitzt das Schwarz auf
##                       dem Schlag von Klang.kolonie("kippen") und der Glocke von „aufwachen“ (Kolonieklang.SCHLAG).
##   traum(an)           solange man im falschen Raum steht: Der Rand schwimmt und ist fahl, die Mitte bleibt ruhig.
##   zucken(staerke)     kurzer Ruck als Vorwarnung oder beim Betreten.
## Läuft nichts, ist die Ebene unsichtbar und kostet nichts (sonst kopiert Godot je Bild einmal den Bildschirm).
## im_dunkeln am besten als Methode der Map übergeben (oder mit bind), nicht als Lambda: Ist ihr Objekt weg, wird sie
## übersprungen. Verschwindet der Riss selbst, läuft nichts mehr.

const DAUER := 1.2             ## übliche Länge von kippen
const DUNKEL := 0.16           ## so lange ist das Bild ganz schwarz
const ANTEIL_ZU := Kolonieklang.SCHLAG / DAUER   ## Anteil der Dauer, bis es schwarz ist
const TRAUM_BLENDE := 1.5      ## Sekunden, die der Traum weich ein- und ausblendet
const RUCK_DAUER := 0.35
## Längster Schritt je Bild: Der Raumtausch im Dunkeln darf ruckeln, danach geht das Auge trotzdem ganz auf.
const SCHRITT_MAX := 0.05

enum { RUHE, ZU, SCHWARZ, AUF }

var laeuft := false            ## kippen läuft (vom Ruf bis das Bild wieder ganz offen ist)
var _phase := RUHE
var _zeit := 0.0               ## Sekunden in der Phase
var _dauer := DAUER
var _rufe: Array[Callable] = []        ## laufen im nächsten Schwarz
var _warten: Array[Array] = []         ## [im_dunkeln, dauer], kommen dran, wenn das Auge wieder offen ist
var _traum := 0.0
var _traum_an := false
var _ruck := 0.0               ## Rest des Rucks in Sekunden
var _ruck_staerke := 0.0
var _uhr := 0.0
var _flaeche: ColorRect
var _stoff: ShaderMaterial


func _init() -> void:
	layer = 0
	visible = false


func _ready() -> void:
	_stoff = ShaderMaterial.new()
	_stoff.shader = preload("res://maps/bunker/kolonie/riss.gdshader")
	_flaeche = ColorRect.new()
	_flaeche.material = _stoff
	_flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flaeche.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_flaeche)
	_wecken()


## Ohne Bewegung im Bild (nur abdunkeln und Farbe): Es gibt keinen eigenen Schalter für reduzierte Bewegung, darum zählt
## die Helmkamera. Wer sie abschaltet, will ein ruhiges Bild. Kommt ein eigener Schalter, gehört er nur hierher.
static func ruhig() -> bool:
	return not Einstellungen.bodycam


## Das Bild kippt weg und geht wieder auf; im_dunkeln läuft einmal, solange alles schwarz ist. Läuft schon ein Kippen,
## das noch zugeht, kommt der Ruf dort mit dazu; geht das Auge gerade auf, folgt danach ein zweites Kippen.
func kippen(im_dunkeln: Callable, dauer := DAUER) -> void:
	if _phase == AUF:
		_warten.append([im_dunkeln, dauer])
		return
	_rufe.append(im_dunkeln)
	if _phase != RUHE:
		return
	_dauer = maxf(dauer, DUNKEL * 3.0)
	_phase = ZU
	_zeit = 0.0
	laeuft = true
	_wecken()


## Im falschen Raum (an) oder wieder im echten: blendet weich über.
func traum(an: bool) -> void:
	_traum_an = an
	_wecken()


## Kurzer Ruck; staerke 1 = deutlich, 0.4 = kaum merklich.
func zucken(staerke := 1.0) -> void:
	_ruck = RUCK_DAUER
	_ruck_staerke = clampf(staerke, 0.0, 2.0)
	_wecken()


func _wecken() -> void:
	var an := laeuft or _traum_an or _traum > 0.0 or _ruck > 0.0
	visible = an
	set_process(an)
	if an and _stoff:
		_zeigen()


func _process(delta: float) -> void:
	delta = minf(delta, SCHRITT_MAX)
	_uhr = fposmod(_uhr + delta, 100.0 * TAU)
	_traum = move_toward(_traum, 1.0 if _traum_an else 0.0, delta / TRAUM_BLENDE)
	_ruck = maxf(_ruck - delta, 0.0)
	_zeit += delta
	match _phase:
		ZU:
			if _zeit >= _dauer * ANTEIL_ZU:
				_phase = SCHWARZ
				_zeit = 0.0
		SCHWARZ:
			# ein Bild ist jetzt schon schwarz: Ruckelt der Tausch, steht nur Schwarz still
			if not _rufe.is_empty():
				var rufe := _rufe
				_rufe = []
				for ruf in rufe:
					if ruf.is_valid():
						ruf.call()
			if _zeit >= DUNKEL:
				_phase = AUF
				_zeit = 0.0
		AUF:
			if _zeit >= _dauer * (1.0 - ANTEIL_ZU) - DUNKEL:
				_phase = RUHE
				laeuft = false
				if not _warten.is_empty():
					var naechstes: Array = _warten.pop_front()
					kippen(naechstes[0], naechstes[1])
	_wecken()


## Regler des Shaders aus dem Stand setzen.
func _zeigen() -> void:
	var sog := 0.0
	var lid := 1.0
	var dunkel := 0.0
	match _phase:
		ZU:
			var u := clampf(_zeit / (_dauer * ANTEIL_ZU), 0.0, 1.0)
			sog = u * u * (0.35 + 0.65 * u)
			dunkel = smoothstep(0.0, 1.0, u) if ruhig() else smoothstep(0.86, 1.0, u)
		SCHWARZ:
			dunkel = 1.0
		AUF:
			var u := clampf(_zeit / maxf(_dauer * (1.0 - ANTEIL_ZU) - DUNKEL, 0.01), 0.0, 1.0)
			lid = 1.0 - pow(1.0 - u, 1.5)
			if ruhig():
				dunkel = 1.0 - smoothstep(0.0, 1.0, u)
	var rest := _ruck / RUCK_DAUER
	var stoss := sin((1.0 - rest) * TAU * 1.6) * rest * rest * _ruck_staerke
	if ruhig():
		dunkel = maxf(dunkel, 0.18 * _ruck_staerke * sin(rest * PI))
	_stoff.set_shader_parameter("sog", sog)
	_stoff.set_shader_parameter("lid", lid)
	_stoff.set_shader_parameter("dunkel", dunkel)
	_stoff.set_shader_parameter("traum", smoothstep(0.0, 1.0, _traum))
	_stoff.set_shader_parameter("ruck", stoss)
	_stoff.set_shader_parameter("ruhig", 1.0 if ruhig() else 0.0)
	_stoff.set_shader_parameter("takt", _uhr)
	var groesse := _flaeche.get_viewport_rect().size
	_stoff.set_shader_parameter("seiten", groesse.x / maxf(groesse.y, 1.0))
