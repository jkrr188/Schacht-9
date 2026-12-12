class_name Schilder
extends RefCounted
## Beschriftung des Bunkers in echten Schriften statt der Standardschrift (alle SIL OFL, assets/schriften/, Quellen in
## CREDITS.md). Jede Beschriftung hat eine Art, die sagt, wie sie an die Wand gekommen ist:
##   schablone  gesprüht durch eine Schablone, abgenutzt (Bitmap-Schrift aus blender/schriften.py): Raumnamen, Böden
##   druck      gedruckt oder gemalt, DIN-artig: Tafeln, Maschinen, Pulte, Leuchtkästen, Wegweiser
##   email      Emailschild aus Blender (blender/bunker/schilder.py) mit Druckschrift; Farbe nach der Schrift
##   messing    Messingschild mit gravierter Antiqua (Chefetage)
##   edel       Antiqua direkt auf der Wand, wie aufgesetzte Lettern (Chefetage)
##   hand       mit dem Pinsel hingeschmiert (Warnungen der Überlebenden, Blut)
##   ritz       in Fels oder Putz geritzt
##   kreide     Kreide auf einer Tafel
## Die Schrift ist immer 96 px groß (wie bisher), die Größe in der Welt steuert pixel_size.

const ORDNER := "res://assets/schriften/"
const GROESSE := 96
const ARTEN := ["schablone", "druck", "email", "messing", "edel", "hand", "ritz", "kreide"]
## Seitenverhältnisse der Schild-Modelle (Breite : Höhe × 10) und ihre Höhe in Metern
const SEITEN := [10, 15, 20, 30, 40, 55, 75, 100, 140]
const MODELL_HOEHE := 0.3
## Abstand der Schrift vor der Rückseite des Schilds (Platte 5 mm; Bördelrand und Schrauben stehen am Rand etwas vor)
const VOR_PLATTE := 0.0075

static var _schriften := {}


## Schrift einer Art (einmal geladen, dann geteilt).
static func schrift(art: String) -> Font:
	if _schriften.has(art):
		return _schriften[art]
	var f: Font
	match art:
		"schablone":
			f = _laden("schablone_abgenutzt.fnt")
		"messing", "edel":
			var v := FontVariation.new()
			v.base_font = _laden("cinzel.ttf")
			v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 640}
			f = v
		"hand", "kreide":
			f = _laden("caveat_brush.ttf")
		"ritz":
			f = _laden("reenie_beanie.ttf")
		_:
			f = _laden("barlow_semi_condensed_semibold.ttf")
	_schriften[art] = f
	return f


static func _laden(datei: String) -> Font:
	var f := load(ORDNER + datei) as FontFile
	f.generate_mipmaps = true   # aus der Ferne ruhig statt flimmernd
	if ThemeDB.fallback_font and not f.fallbacks.has(ThemeDB.fallback_font):
		f.fallbacks = [ThemeDB.fallback_font]   # Pfeile ←→↑↓, die nicht jede Schrift hat
	return f


## Gibt einem Label3D die Schrift seiner Art. Bei email und messing kommt das Schild dahinter (Kind des Labels, dreht
## also mit); dann wird auch die Schriftfarbe die des Schilds. farbe = Farbe, die der Aufrufer wollte.
static func gestalten(s: Label3D, art: String, farbe: Color) -> void:
	if s.font_size != GROESSE:
		s.pixel_size *= float(s.font_size) / GROESSE
		s.font_size = GROESSE
	s.font = schrift(art)
	s.outline_size = 0
	match art:
		"schablone":
			s.modulate = Color(farbe.r, farbe.g, farbe.b, minf(farbe.a, 0.92))
			s.pixel_size *= 1.12   # die Schablonenschrift ist schmal, etwas größer wirkt sie wie vorher
		"email":
			var paar := email_farben(farbe)
			s.modulate = paar[1]
			_schild_dahinter(s, "emailschild_", {"email": paar[0], "linie": paar[1]})
		"messing":
			s.modulate = Color(0.08, 0.055, 0.03, 1.0)
			s.pixel_size *= 0.75   # die Antiqua läuft breit, kleine Plaketten wirken edler
			_schild_dahinter(s, "messingschild_", {})
		"edel":
			s.modulate = farbe
		"hand", "ritz", "kreide":
			s.modulate = Color(farbe.r, farbe.g, farbe.b, farbe.a * (0.85 if art == "ritz" else 1.0))
			s.pixel_size *= 1.15   # Handschrift ist bei gleicher Größe kleiner
		_:
			s.modulate = farbe


## Farbe des Emailschilds und der Schrift zu der Farbe, die der Aufrufer für die Schrift wollte: dunkle Schrift → weißes
## Schild, Rot → rotes Verbotsschild, Gelb/Orange → gelbes Warnschild, Grün → Rettungsschild, Blau/Türkis → weißes Schild
## mit blauer Schrift, sonst helle Schrift auf blauem Email.
static func email_farben(farbe: Color) -> Array[Color]:
	if farbe.v < 0.3:
		return [Color(0.84, 0.82, 0.76), Color(0.06, 0.06, 0.07)]
	if farbe.s > 0.45:
		if farbe.h < 0.05 or farbe.h > 0.92:
			return [Color(0.58, 0.07, 0.05), Color(0.94, 0.92, 0.86)]
		if farbe.h < 0.17:
			return [Color(0.88, 0.66, 0.1), Color(0.07, 0.06, 0.05)]
		if farbe.h < 0.45:
			return [Color(0.07, 0.36, 0.2), Color(0.93, 0.94, 0.88)]
		return [Color(0.84, 0.86, 0.86), Color(0.06, 0.17, 0.3)]
	return [Color(0.09, 0.15, 0.28), Color(0.93, 0.91, 0.85)]


## Größe der Schrift in Metern (Breite, Höhe), wie das Label sie zeichnet.
static func textmass(s: Label3D) -> Vector2:
	var text := s.text if s.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED else Sprache.t(s.text)
	var f := s.font if s.font else schrift("druck")
	var m := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, s.font_size)
	return m * s.pixel_size


## Das Modell, dessen Seitenverhältnis am nächsten liegt (logarithmisch: 3 : 1 liegt zwischen 2 : 1 und 4 : 1).
static func seiten_fuer(verhaeltnis: float) -> int:
	var beste: int = SEITEN[0]
	for n: int in SEITEN:
		if absf(log(n / 10.0) - log(verhaeltnis)) < absf(log(beste / 10.0) - log(verhaeltnis)):
			beste = n
	return beste


static func _schild_dahinter(s: Label3D, modell: String, farben: Dictionary) -> void:
	var mass := textmass(s)
	var zeile := s.font.get_height(s.font_size) * s.pixel_size
	var hoch := mass.y + zeile * 0.1   # die Zeile hat schon Luft über den Versalien und unter der Grundlinie
	var breit := mass.x + zeile * 0.9
	var seiten := seiten_fuer(breit / hoch)
	var netz := Requisit.teil(modell + str(seiten), farben, s.layers)
	if netz == null:
		return
	var modell_breit := MODELL_HOEHE * seiten / 10.0
	netz.scale = Vector3(breit / modell_breit, hoch / MODELL_HOEHE, 1.0)
	netz.position = Vector3(0, 0, -VOR_PLATTE)
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Das Schild beginnt dort, wo der Aufrufer die Schrift hingesetzt hat (knapp vor Wand, Sockel oder Möbel), die
	# Schrift rückt um die Plattendicke nach vorn. Weiter hinten verschwände das Schild in Sockeln und Verkleidungen.
	s.position += s.basis.z * VOR_PLATTE
	s.add_child(netz)
