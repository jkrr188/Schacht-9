class_name Aufsaetze
extends RefCounted
## Aufsätze von der Werkbank: welche es gibt, an welche Waffe sie passen und wie sie die Werte ändern.
## Standardwaffen haben sechs Plätze mit höchstens einem Aufsatz je Platz.
## Die Werte einer Waffe mit Aufsätzen sind eine Kopie ihrer WaffenDaten (werte()); die Daten selbst bleiben unverändert.
## modell() lädt die Bunkerstahl-Modelle und skaliert sie passend zum Trägermodell.

const PLAETZE := ["optik", "lauf", "unterlauf", "magazin", "schaft", "abzug"]
const PLATZ_NAMEN := {"optik": "Optik", "lauf": "Lauf", "unterlauf": "Unterlauf", "magazin": "Magazin", "schaft": "Schaft",
	"abzug": "Abzug"}

## Reihenfolge = Reihenfolge an der Werkbank und im Waffeneditor (nach Plätzen geordnet).
## Mit Läufen, Magazinen, Schäften und Abzügen lässt sich eine Waffe umbauen: die Maschinenpistole mit schwerem Lauf,
## Präzisionsschaft und Feinabzug zum Gewehr, das Sturmgewehr mit Kurzlauf, Klappschaft und Schnellabzug fast zur MP.
const ALLE := {
	"rotpunkt": {"name": "Rotpunktvisier", "platz": "optik", "preis": 500, "info": "ruhiger zielen"},
	"holo": {"name": "Holovisier", "platz": "optik", "preis": 750, "info": "genauer zielen, auch aus der Hüfte"},
	"zielfernrohr": {"name": "Zielfernrohr", "platz": "optik", "preis": 1000, "info": "vergrößert stark, weit tödlich"},
	"prisma": {"name": "Prismenvisier", "platz": "optik", "preis": 1250, "info": "dreifach vergrößert, grünes Absehen"},
	"schalldaempfer": {"name": "Schalldämpfer", "platz": "lauf", "preis": 750, "info": "Zombies hören Schüsse kaum"},
	"langer_lauf": {"name": "Langer Lauf", "platz": "lauf", "preis": 750, "info": "mehr Schaden und Reichweite"},
	"kurzlauf": {"name": "Kurzlauf", "platz": "lauf", "preis": 500, "info": "handlich aus der Hüfte, kürzere Reichweite"},
	"praezisionslauf": {"name": "Präzisionslauf", "platz": "lauf", "preis": 1000, "info": "trifft genau, auch auf Distanz"},
	"schwerer_lauf": {"name": "Schwerer Lauf", "platz": "lauf", "preis": 1250, "info": "viel mehr Schaden, durchschlägt einen Zombie, langsamer"},
	"muendungsbremse": {"name": "Mündungsbremse", "platz": "lauf", "preis": 750, "info": "kaum Rückstoß, aber laut"},
	"griff": {"name": "Griff", "platz": "unterlauf", "preis": 500, "info": "weniger Rückstoß"},
	"laser": {"name": "Laser", "platz": "unterlauf", "preis": 750, "info": "trifft aus der Hüfte"},
	"zweibein": {"name": "Zweibein", "platz": "unterlauf", "preis": 750, "info": "ruhig im Visier, geduckt fast ohne Rückstoß"},
	"magazin_gross": {"name": "Großes Magazin", "platz": "magazin", "preis": 1000, "info": "anderthalbmal so viel Schuss"},
	"trommel": {"name": "Trommelmagazin", "platz": "magazin", "preis": 1500, "info": "75 Schuss, lädt langsam"},
	"schnellwechsel": {"name": "Schnellwechsel", "platz": "magazin", "preis": 750, "info": "lädt viel schneller nach"},
	"gurt": {"name": "Munitionsgurt", "platz": "magazin", "preis": 2000, "info": "100 Schuss Dauerfeuer"},
	"doppelmagazin": {"name": "Doppelmagazin", "platz": "magazin", "preis": 1250, "info": "jedes zweite Nachladen geht blitzschnell"},
	"klappschaft": {"name": "Klappschaft", "platz": "schaft", "preis": 500, "info": "wendig, schneller im Ziel"},
	"praezisionsschaft": {"name": "Präzisionsschaft", "platz": "schaft", "preis": 750, "info": "ruhig, kaum Rückstoß"},
	"patronenschaft": {"name": "Patronenschaft", "platz": "schaft", "preis": 750, "info": "trägt doppelt so viel Reserve"},
	"schnellabzug": {"name": "Schnellabzug", "platz": "abzug", "preis": 1000, "info": "schießt deutlich schneller"},
	"feinabzug": {"name": "Feinabzug", "platz": "abzug", "preis": 1000, "info": "Einzelfeuer, viel mehr Schaden"},
	"salvenabzug": {"name": "Salvenabzug", "platz": "abzug", "preis": 1250, "info": "Dreierstoß: drei schnelle Schuss je Druck"},
}

const FOV_ZIELFERNROHR := 15.0
const FOV_ROTPUNKT := 42.0
const FOV_PRISMA := 30.0
const LAERM_BREMSE := 1.4        ## so viel weiter hört man Schüsse mit Mündungsbremse
const ZWEIBEIN_GEDUCKT := 0.3    ## Rückstoß geduckt mit Zweibein
const DOPPEL_FLINK := 0.35       ## Nachladezeit, wenn das zweite Magazin des Doppelmagazins dran ist
const SALVE := 3                 ## Schuss je Druck mit Salvenabzug
const SALVE_TAKT := 13.0         ## Schuss pro Sekunde innerhalb einer Salve (mindestens)
const SALVE_PAUSE := 0.22        ## Pause nach einer Salve (Sekunden)
const PATRONEN_RESERVE := 2.0
const SCHUSSKLANG_GEDAEMPFT := "gedaempft"
const ROT := Color(1.0, 0.12, 0.08)
const GRUEN := Color(0.25, 1.0, 0.35)


static func name_von(id: String) -> String:
	return Sprache.t(ALLE[id].name) if ALLE.has(id) else id


static func platz_von(id: String) -> String:
	return ALLE[id].platz if ALLE.has(id) else ""


static func preis_von(id: String) -> int:
	return ALLE[id].preis if ALLE.has(id) else 0


## Passt der Aufsatz an diese Waffe? Grund als Text ("" = passt). Was wohin passt, steht in Halterungen.WAFFEN.
static func passt(id: String, d: WaffenDaten) -> String:
	if d == null or not ALLE.has(id):
		return Sprache.t("Keine Waffe")
	var kennung := Arsenal.kennung(d)
	if kennung in Arsenal.SONDER:
		return Sprache.t("Eigenes Rohrpost-System")
	if Halterungen.passt_an(kennung, id):
		return ""
	var namen: Array[String] = []
	for k in Halterungen.waffen_fuer(id):
		namen.append(Sprache.t(Arsenal.daten(k).name))
	if namen.size() <= 2 and not namen.is_empty():
		return Sprache.t("Nur für %s") % Sprache.t(" und ").join(namen)
	return Sprache.t("Passt nicht an %s") % Sprache.t(d.name)


## Setzt einen Aufsatz in seinen Platz; ein Aufsatz, der dort schon saß, fliegt raus.
static func einsetzen(liste: Array, id: String) -> Array[String]:
	var neu: Array[String] = []
	var platz := platz_von(id)
	for a: String in liste:
		if platz_von(a) != platz:
			neu.append(a)
	neu.append(id)
	return neu


## Größeres Magazin: anderthalbmal so viel, mindestens zwei Schuss mehr.
static func grosses_magazin(n: int) -> int:
	return maxi(ceili(n * 1.5), n + 2)


## Die Werte einer Waffe mit diesen Aufsätzen (Kopie; ohne Aufsätze gleich den Daten).
static func werte(d: WaffenDaten, liste: Array) -> WaffenDaten:
	var w := d.duplicate() as WaffenDaten
	for id: String in liste:
		match id:
			"rotpunkt":
				w.streuung_visier *= 0.65
				w.rueckstoss_hoch *= 0.9
				w.fov_visier = FOV_ROTPUNKT
			"holo":
				w.streuung_visier *= 0.5
				w.streuung_huefte *= 0.85
				w.fov_visier = FOV_ROTPUNKT
			"zielfernrohr":
				w.streuung_visier *= 0.15
				w.reichweite_voll *= 2.0
				w.reichweite_null *= 1.6
				w.fov_visier = FOV_ZIELFERNROHR
			"schalldaempfer":
				w.schaden *= 0.9
				w.klang = SCHUSSKLANG_GEDAEMPFT
			"langer_lauf":
				w.schaden *= 1.15
				w.reichweite_voll *= 1.4
				w.reichweite_null *= 1.3
				w.schrot_streuung *= 0.75
			"griff":
				w.rueckstoss_hoch *= 0.6
				w.rueckstoss_seite *= 0.5
			"laser":
				w.streuung_huefte *= 0.5
			"magazin_gross":
				_magazin(w, d, grosses_magazin(d.magazin), 1.0 if d.einzeln_laden else 1.12)
			"trommel":
				_magazin(w, d, maxi(roundi(d.magazin * 2.5), d.magazin + 6), 1.0 if d.einzeln_laden else 1.6)
			"gurt":
				_magazin(w, d, maxi(100, d.magazin * 3), 2.2)
				w.feuerrate *= 1.1
				w.halbautomatisch = false
			"schnellwechsel":
				w.nachladezeit *= 0.6
			"kurzlauf":
				w.streuung_huefte *= 0.75
				w.schaden *= 0.9
				w.reichweite_voll *= 0.7
				w.reichweite_null *= 0.75
				w.feuerrate *= 1.08
			"praezisionslauf":
				w.streuung_visier *= 0.55
				w.streuung_huefte *= 0.9
				w.reichweite_voll *= 1.5
				w.reichweite_null *= 1.3
				w.schrot_streuung *= 0.6
			"schwerer_lauf":
				w.schaden *= 1.35
				w.feuerrate *= 0.8
				w.reichweite_voll *= 1.4
				w.reichweite_null *= 1.4
				w.rueckstoss_hoch *= 1.2
				w.durchschlag += 1
			"klappschaft":
				w.streuung_huefte *= 0.75
				w.rueckstoss_hoch *= 1.15
				w.rueckstoss_seite *= 1.15
			"praezisionsschaft":
				w.rueckstoss_hoch *= 0.6
				w.rueckstoss_seite *= 0.6
				w.streuung_visier *= 0.75
			"schnellabzug":
				w.feuerrate *= 1.35
				w.rueckstoss_seite *= 1.15
			"feinabzug":
				w.halbautomatisch = true
				w.schaden *= 1.3
				w.kopf_faktor *= 1.2
				w.streuung_visier *= 0.7
			"prisma":
				w.streuung_visier *= 0.4
				w.reichweite_voll *= 1.4
				w.reichweite_null *= 1.25
				w.fov_visier = FOV_PRISMA
			"muendungsbremse":
				w.rueckstoss_hoch *= 0.5
				w.rueckstoss_seite *= 0.55
				w.streuung_huefte *= 0.9
			"zweibein":
				w.rueckstoss_hoch *= 0.75
				w.streuung_visier *= 0.6
				w.streuung_huefte *= 1.15
			"salvenabzug":
				w.halbautomatisch = true
				w.salve = SALVE
				w.feuerrate = maxf(w.feuerrate * 1.6, SALVE_TAKT)
				w.rueckstoss_hoch *= 0.85
	# Reserve zuletzt, damit die Magazin-Aufsätze sie nicht überschreiben (Reihenfolge der Liste egal)
	if liste.has("patronenschaft"):
		w.reserve = roundi(w.reserve * PATRONEN_RESERVE)
	return w


## Rückstoß-Faktor im Moment des Schusses: Mit Zweibein stützt man sich geduckt ab.
static func rueckstoss_faktor(liste: Array, duckt: bool) -> float:
	return ZWEIBEIN_GEDUCKT if duckt and liste.has("zweibein") else 1.0


static func _magazin(w: WaffenDaten, d: WaffenDaten, groesse: int, nachladen: float) -> void:
	w.magazin = groesse
	w.reserve = d.reserve + (groesse - d.magazin) * 3
	w.nachladezeit *= nachladen


## Wie weit Zombies einen Schuss hören.
static func hoerweite(liste: Array) -> float:
	if liste.has("schalldaempfer"):
		return Tarnung.LAERM_GEDAEMPFT
	return Tarnung.LAERM_SCHUSS * (LAERM_BREMSE if liste.has("muendungsbremse") else 1.0)


# --- Aussehen ------------------------------------------------------------------------------------

## Modell eines Aufsatzes in Metern, Ursprung am Befestigungspunkt, Lauf nach -Z.
## Optiken sitzen mit der Unterkante auf y = 0, Lauf-Aufsätze beginnen bei z = 0 und reichen nach vorn,
## Unterlauf und Magazin hängen nach unten. ebene = Render-Ebene der Netze.
## Die Werkbank zeigt die allgemeine Form, die Handansicht berücksichtigt die Modellskala und Magazinart.
static func modell(id: String, ebene := 1, form := {}) -> Node3D:
	var n := Node3D.new()
	n.name = id
	if not ALLE.has(id):
		return n
	# Seitliche Halter und Röhren haben eine eigene Silhouette am Modell.
	if form.get("art", "") in ["halter", "rohr"]:
		_magazin_an_waffe(n, id, form, ebene)
		return n
	var szene := load(Waffenoptik.BUNKERSTAHL + id + ".glb") as PackedScene
	var teil := szene.instantiate() as Node3D
	Waffenoptik.farben(teil)
	for netz: MeshInstance3D in teil.find_children("*", "MeshInstance3D", true, false):
		netz.set_surface_override_material(0, Waffenoptik.teilstoff())
	var skala := float(form.get("skala", 0.112))
	teil.rotation.y = PI / 2
	teil.scale = Vector3.ONE * skala
	if form.get("art", "") == "griff":
		teil.scale *= Vector3(0.63, 0.34, 0.72)
	if id == "gurt":
		teil.position.y = -0.40 * skala
	for netz: MeshInstance3D in teil.find_children("*", "MeshInstance3D", true, false):
		netz.layers = ebene
	n.add_child(teil)
	if id in ["rotpunkt", "holo", "prisma"]:
		var punkt := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * (0.0016 if id == "rotpunkt" else 0.006 if id == "holo" else 0.0045)
		var leucht := StandardMaterial3D.new()
		leucht.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		leucht.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		leucht.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		leucht.albedo_color = GRUEN if id == "prisma" else ROT
		leucht.albedo_texture = _punkt_textur() if id == "rotpunkt" else _kreuz_textur() if id == "prisma" else _ring_textur()
		leucht.no_depth_test = true
		leucht.render_priority = 2
		quad.material = leucht
		punkt.mesh = quad
		punkt.position = Vector3(0, 0.239 * skala, -0.002)
		punkt.layers = ebene
		punkt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		punkt.name = "Punkt"
		n.add_child(punkt)
	return n


static func _magazin_an_waffe(n: Node3D, id: String, form: Dictionary, ebene: int) -> void:
	var schwarz := _stoff(Color(0.06, 0.06, 0.065), 0.55, 0.5)
	var stahl := _stoff(Color(0.2, 0.21, 0.22), 0.4, 0.85)
	var messing := _stoff(Color(0.75, 0.55, 0.2), 0.3, 0.9)
	match String(form.art):
		"rohr":
			var r: float = form.radius
			match id:
				"magazin_gross":
					# Röhrenverlängerung bis zur Mündung, vorn mit Schelle am Lauf
					var lang := r * 3.4
					_rohr(n, r * 0.98, lang, Vector3(0, 0, -lang / 2.0), stahl, ebene)
					_rohr(n, r * 1.08, r * 0.6, Vector3(0, 0, -lang), schwarz, ebene)
					var hoch: float = form.bis_lauf
					_kasten(n, Vector3(r * 1.6, hoch, r * 0.9), Vector3(0, hoch / 2.0, -lang * 0.82), schwarz, ebene)
		"halter":
			# Patronenhalter an der linken Seite (Schrotpatronen) oder Streifen mit Revolverpatronen
			if form.get("schrot", true):
				_kasten(n, Vector3(0.004, 0.03, 0.062), Vector3(-0.002, 0, 0), schwarz, ebene)
				for i in 4:
					var z := (i - 1.5) * 0.0145
					_rohr(n, 0.0055, 0.026, Vector3(-0.007, 0.002, z), _stoff(Color(0.55, 0.08, 0.05), 0.5, 0.1), ebene, Vector3.UP)
					_rohr(n, 0.0058, 0.007, Vector3(-0.007, -0.013, z), messing, ebene, Vector3.UP)
			else:
				_kasten(n, Vector3(0.003, 0.009, 0.05), Vector3(-0.0015, 0, 0), schwarz, ebene)
				for i in 6:
					_rohr(n, 0.0028, 0.008, Vector3(-0.005, 0.0, (i - 2.5) * 0.008), messing, ebene, Vector3.UP)


## Stoff der Aufsätze: dieselbe Pixel-Kachel wie die Waffen und Hände (Werkstoffe), nur Glas bleibt glatt.
static func _stoff(farbe: Color, rauh: float, metall: float) -> StandardMaterial3D:
	if rauh < 0.2:
		var s := StandardMaterial3D.new()
		s.albedo_color = farbe
		s.roughness = rauh
		s.metallic = metall
		s.rim_enabled = true
		s.rim = 0.15
		return s
	return Werkstoffe.stoff("stahl", farbe, 9.0, rauh, metall)


static func _kasten(n: Node3D, groesse: Vector3, ort: Vector3, stoff: Material, ebene: int, schatten := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = groesse
	b.material = stoff
	m.mesh = b
	m.position = ort
	m.layers = ebene
	if not schatten:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)
	return m


## Zylinder entlang Z (Lauf), X (achse RIGHT) oder Y (achse UP).
static func _rohr(n: Node3D, radius: float, laenge: float, ort: Vector3, stoff: Material, ebene: int, achse := Vector3.FORWARD) -> void:
	var m := MeshInstance3D.new()
	var z := CylinderMesh.new()
	z.top_radius = radius
	z.bottom_radius = radius
	z.height = laenge
	z.radial_segments = 12
	z.rings = 1
	z.material = stoff
	m.mesh = z
	m.position = ort
	if achse == Vector3.RIGHT:
		m.rotation.z = PI / 2.0
	elif achse != Vector3.UP:
		m.rotation.x = PI / 2.0
	m.layers = ebene
	n.add_child(m)


static func _punkt_textur() -> Texture2D:
	return _textur(func(d: float) -> float: return 1.0 - smoothstep(0.35, 1.0, d))


## Absehen des Prismenvisiers: Punkt mit Winkel darunter (Chevron) und zwei Strichen zur Seite.
static func _kreuz_textur() -> Texture2D:
	return _textur_xy(func(p: Vector2) -> float:
		var punkt := 1.0 - smoothstep(0.05, 0.11, p.length())
		var winkel := 1.0 - smoothstep(0.03, 0.07, absf(p.y - 0.2 - absf(p.x) * 0.9)) if p.y > 0.12 and absf(p.x) < 0.3 else 0.0
		var striche := 1.0 - smoothstep(0.02, 0.05, absf(p.y)) if absf(p.x) > 0.5 and absf(p.x) < 0.95 else 0.0
		return maxf(punkt, maxf(winkel, striche)))


static func _ring_textur() -> Texture2D:
	return _textur(func(d: float) -> float:
		return maxf(1.0 - smoothstep(0.03, 0.09, absf(d - 0.85)), 1.0 - smoothstep(0.04, 0.1, d)))


## Wie _textur, nur mit dem Ort im Bild (-1 … 1, y nach unten) statt des Abstands zur Mitte.
static func _textur_xy(form: Callable) -> Texture2D:
	var bild := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var p := Vector2(x - 31.5, y - 31.5) / 32.0
			bild.set_pixel(x, y, Color(1, 1, 1, clampf(form.call(p), 0.0, 1.0)))
	return ImageTexture.create_from_image(bild)


static func _textur(form: Callable) -> Texture2D:
	var bild := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
			bild.set_pixel(x, y, Color(1, 1, 1, clampf(form.call(d), 0.0, 1.0)))
	return ImageTexture.create_from_image(bild)
