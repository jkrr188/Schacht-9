class_name Anzugstation
extends Node3D
## Anzugstation: In der Mitte hängt ein Schutzanzug, links und rechts stehen die sechs Module in Vitrinen.
## Man schaut auf eine Vitrine und drückt E (Modulkauf), das Modul steckt danach im Anzug des Spielers
## (Spieler.modul_einsetzen).
## Ein Lämpchen an jeder Vitrine zeigt grün, was schon eingebaut ist. Lokales +Z zeigt in den Raum.
## Was im Anzug des Spielers steckt, sitzt auch sichtbar am Anzug der Station (Anbauten), die Vitrine ist dann leer.
## Beim Kauf öffnet sich die Vitrine, ein Greifer an einer Laufschiene trägt das Modul zum Anzug und setzt es an.
## Ein Leuchtband am Sockel zeigt die belegten Plätze. Alles ohne zusätzliche Lampen und ohne Schatten der
## bewegten Teile, damit keine Schattenkarte neu gezeichnet wird.
## Den Prallschild lädt man am Anzug selbst (schauen, E): Zwei Feldspulen links und rechts glühen auf und um den Anzug
## steht eine Blase aus Waben, solange der Schild des Spielers hält; sie zuckt, wenn er einen Schlag abfängt.
## Die Kopflampe sitzt am Helm und wirft einen Lichtkegel (nur gezeichnet, keine Lampe).
## Das Gehäuse kommt aus Blender (anzug_schrank in blender/bunker/anzugraum.py; fehlt es, aus Kästen).
## Vor der Station steht im Anzugraum das Anzuggerüst (geruest_bauen): Dort lädt man den Prallschild, die Werkzeugarme
## arbeiten dabei am eigenen Anzug. Haken für die Stufen Mark II bis V: mark, mark_setzen(stufe) (Mark-Leiter am
## Gerüst und die Röhren an der Wand, angemeldet über roehre_anmelden), geruest.aufruesten und geruest.markkauf.

const BREITE := 3.0
const HOEHE := 2.5
const TIEFE := 0.46
const VITRINE := Vector3(0.62, 0.38, 0.26)
const SPALTE := 1.0                        ## Abstand der Vitrinen-Spalten zur Mitte
const REIHEN := [2.0, 1.45, 0.9]           ## Höhe der Vitrinen-Mitten
const ANZUG_FARBE := Color(0.78, 0.42, 0.1)
const PUPPE := Vector3(0, 0, 0.2)          ## Ort des Anzugs in der Station
const GREIFER_Z := 0.44                    ## Ebene, in der der Greifer vor den Vitrinen fährt
const SCHIENE_Y := 2.42
const OBEN := 2.27                         ## Höhe des Greiferkopfs beim Verfahren
const GREIF_ABSTAND := 0.1                 ## Modul hängt so weit unter dem Greiferkopf
const RUHE := Vector2(0.0, OBEN)
## Wo am Anzug das Modul ansetzt (Puppe lokal); dorthin trägt der Greifer
const ANKER := {
	"panzerplatte": Vector3(0, 1.6, 0.17),
	"handschuh": Vector3(0.34, 1.2, 0.09),
	"leisesohlen": Vector3(0.11, 0.42, 0.2),
	"kopflampe": Vector3(0.12, 2.17, 0.17),
	"injektor": Vector3(-0.2, 1.27, 0.19),
	"rueckenhalfter": Vector3(0.16, 1.9, 0.1),
}
const BAND := 5                            ## Segmente im Leuchtband (vier Plätze, einer aus dem Skilltree)
const SPULE_X := 0.56                      ## Feldspulen des Prallschilds links und rechts vom Anzug
const BLASE := Vector3(0.5, 1.12, 0.3)     ## Halbachsen der Blase um den Anzug …
const BLASE_MITTE := Vector3(0, 1.34, 0.03)   ## … und ihre Mitte (Puppe lokal)

const ROEHRE_GESPERRT := Color(1.0, 0.2, 0.1)
const ROEHRE_FREI := Color(0.35, 0.95, 0.85)

var kaeufe: Array[Modulkauf] = []
var geruest: Anzuggeruest                  ## steht vor der Station (nur im Anzugraum), sonst null
var mark := 1                              ## Stufe des Anzugs, die Station und Gerüst zeigen (Mark I bis V)
var schubstand: Schubstand                 ## zündet mit Mark II einen Probelauf (technik_anschliessen)
var _mark_kunde: Spieler                   ## an wessen Anzug das Gerüst gerade eine Stufe baut
var _mark_ziel := 2
var _roehren := {}                         ## Stufe → {glas, ring, glut}: Stoffe der Röhre an der Wand
var _maske := 0xFFFFF
var _mit_schrank := false
var schildkauf: Kaufpunkt                  ## Prallschild laden (am Anzug selbst)
var _ebene := 1
var _lampen := {}                          ## Modul → Material des Lämpchens
var _anzug: Anzug
var _modelle := {}                         ## Modul → Modell in der Vitrine
var _modell_ort := {}
var _anbauten := {}                        ## Modul → Anbau am Anzug (sichtbar, wenn eingebaut)
var _tueren := {}                          ## Modul → [Scharnier, Öffnungswinkel]
var _schilder := {}                        ## Modul → Beschriftung unter der Vitrine
var _band: Array[StandardMaterial3D] = []
var _injektor_stoff: StandardMaterial3D
var _injektor_an := true
var _puppe_knoten: Node3D
var _greifer := RUHE
var _katze: Node3D
var _seil: Node3D
var _kopf: Node3D
var _backen: Array[Node3D] = []
var _haelt: Node3D
var _schlange: Array[String] = []
var _im_flug := {}
var _laeuft := false
var _blase: MeshInstance3D
var _blase_stoff: ShaderMaterial
var _spulen_glut: StandardMaterial3D
var _blase_treffer := 9.0
var _blase_aufbau := 1.0
var _schild_schrift: Label3D


## Stellt die Station auf. wand = Punkt auf der Wandlinie in Bodenhöhe, normale zeigt in den Raum.
## ebene = Render-Ebene des Bereichs, maske = welche Ebenen die Lampe über der Station beleuchtet.
func aufstellen(bau: Bau, wand: Vector3, normale: Vector3, konto: Konto, ebene := 1, maske := 0xFFFFF) -> void:
	_ebene = ebene
	_maske = maske
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	position = wand
	rotation.y = deg_to_rad(dreh)
	var stahl := Stoffe.metall(Color(0.2, 0.24, 0.27), 0.5, 0.7)
	var rahmen := Stoffe.metall(Color(0.12, 0.13, 0.14), 0.45, 0.8)
	var schrank := Requisit.teil("anzug_schrank", {}, ebene)
	_mit_schrank = schrank != null
	if schrank:
		# Gehäuse aus Blender: Pilaster, Krone, Bucht und Vitrinenrahmen; ein Block für Kollision und Navigation
		add_child(schrank)
		bau.kollision(Transform3D(b, wand + b * Vector3(0, 1.38, TIEFE / 2.0)), Vector3(3.4, 2.76, TIEFE))
		_schrift("ANZUGSTATION", Vector3(0, 2.63, 0.553), 64, 0.0023, Color(0.95, 0.75, 0.3))
	else:
		# Rückwand, Sockel mit Warnstreifen, Dach mit Schild
		bau.block(wand + b * Vector3(0, HOEHE / 2.0, 0.03), Vector3(BREITE, HOEHE, 0.06), stahl, false, dreh)
		bau.block(wand + b * Vector3(0, 0.08, TIEFE / 2.0), Vector3(BREITE, 0.16, TIEFE), Stoffe.warnstreifen(), false, dreh)
		bau.block(wand + b * Vector3(0, HOEHE + 0.06, TIEFE / 2.0), Vector3(BREITE + 0.1, 0.12, TIEFE + 0.04), rahmen, false, dreh)
		for x in [-1.0, 1.0]:
			bau.block(wand + b * Vector3(x * (BREITE / 2.0 - 0.03), HOEHE / 2.0, TIEFE / 2.0), Vector3(0.06, HOEHE, TIEFE), rahmen, false, dreh)
		bau.kollision(Transform3D(b, wand + b * Vector3(0, HOEHE / 2.0, TIEFE / 2.0)), Vector3(BREITE, HOEHE, TIEFE))
		_schrift("ANZUGSTATION", Vector3(0, HOEHE + 0.06, TIEFE + 0.025), 64, 0.0016, Color(0.95, 0.75, 0.3))
	_puppe()
	var ids := Anzug.MODULE.keys()
	for i in ids.size():
		var id: String = ids[i]
		var ort := Vector3((-SPALTE if i < 3 else SPALTE), REIHEN[i % 3], 0.0)
		_vitrine(id, ort, rahmen)
		var daten: Array = Anzug.MODULE[id]
		_schilder[id] = _schrift("%s\n%s" % [tr(daten[0]), str(daten[1]) if konto else tr("frei")],
			ort + Vector3(0, -VITRINE.y / 2.0 - (0.08 if _mit_schrank else 0.07), VITRINE.z + (0.082 if _mit_schrank else 0.07)), 40, 0.0009,
			Color(0.9, 0.88, 0.8, 0.95))
		var k := Modulkauf.new().fuer_modul(id, konto, self)
		k.position = ort + Vector3(0, 0, VITRINE.z)
		add_child(k)
		kaeufe.append(k)
	_nische()
	_greifer_bauen()
	_leuchtband()
	_schildplatz(konto)
	_ebene_setzen(self)
	anzeigen()
	var l := OmniLight3D.new()
	l.position = Vector3(0, HOEHE - 0.1, 0.9)
	l.light_color = Color(0.85, 0.92, 1.0)
	l.light_energy = 1.6
	l.omni_range = 3.4
	l.light_cull_mask = maske
	l.shadow_enabled = false
	Bau.ausblenden(l, 18.0)
	add_child(l)


## Lämpchen an den Vitrinen zeigen, was im Anzug des Spielers steckt (nach jedem Kauf neu).
## Auch Module, die nicht hier gekauft wurden (Karte im Run), erscheinen sofort am Anzug.
func verbinden(anzug: Anzug) -> void:
	if _anzug == anzug:
		anzeigen()
		return
	if _anzug and _anzug.eingesetzt.is_connected(_eingesetzt):
		_anzug.eingesetzt.disconnect(_eingesetzt)
		_anzug.schild_geladen.disconnect(_schild_geladen)
		_anzug.schild_getroffen.disconnect(_schild_getroffen)
		_anzug.schild_zerbrochen.disconnect(_schild_zerbrochen)
	_anzug = anzug
	if _anzug:
		mark_setzen(maxi(mark, _anzug.mark))
		_anzug.eingesetzt.connect(_eingesetzt)
		_anzug.schild_geladen.connect(_schild_geladen)
		_anzug.schild_getroffen.connect(_schild_getroffen)
		_anzug.schild_zerbrochen.connect(_schild_zerbrochen)
	anzeigen()


func _eingesetzt(_id: String) -> void:
	anzeigen()


## Ein Modul wurde an der Vitrine aufgewertet: Lichtblitz und Kristallfunken an der Vitrine.
func aufgewertet(id: String) -> void:
	if not is_inside_tree() or not _schilder.has(id):
		return
	var ort := (_schilder[id] as Label3D).global_position
	Effekte.splitter(get_parent(), ort, global_transform.basis.z, Anzug.AUSBAU_FARBE, 18, 2.4)
	Effekte.lichtblitz(get_parent(), ort, Anzug.AUSBAU_FARBE, 1.6, 4.0, 0.5)


## Stellt das Anzuggerüst abstand Meter vor die Station (Mitte der Plattform). Der Prallschild wird ab jetzt dort
## geladen: Der Kaufpunkt hängt in der Mitte des Gerüsts, der Ring im Boden glüht mit den Feldspulen.
func geruest_bauen(bau: Bau, abstand: float) -> Anzuggeruest:
	geruest = Anzuggeruest.new()
	geruest.position = Vector3(0, 0, abstand)
	add_child(geruest)
	geruest.bauen(bau, get_parent(), _ebene, _maske, _spulen_glut)
	geruest.mark_setzen(mark)
	schildkauf.position = geruest.position + Vector3(0, 1.3, 0)
	schildkauf.reichweite = 1.8
	geruest.markkauf.konto = schildkauf.konto
	geruest.markkauf.aktiv = true
	geruest.markkauf.benutzt.connect(_mark_gekauft)
	geruest.show_fertig.connect(_mark_fertig)
	return geruest


## Schubstand und Prüfstrecke des Anzugraums anschließen (Mark II): Mit dem Ausbausatz zündet der Stand einen
## Probelauf, und wer die Strecke mit Schubdüsen unter Marks.PRUEF_ZEIT schafft, bekommt den Nachbrenner.
func technik_anschliessen(stand: Schubstand, strecke: Pruefstrecke) -> void:
	schubstand = stand
	if strecke:
		strecke.gemessen.connect(_strecke_gemessen)


## Die nächste Stufe ist bezahlt: Die Werkzeugarme bauen den Ausbausatz an, die Stufe sitzt erst nach der Show.
func _mark_gekauft(sp: Spieler) -> void:
	_mark_kunde = sp
	_mark_ziel = sp.anzug.mark + 1
	if geruest.aufruesten(sp, "mark") and sp.technik:
		sp.technik.schau_starten(Anzuggeruest.DAUER)   # in der Ich-Sicht: Werkzeug an den eigenen Armen, dann betrachten
	if is_inside_tree():
		Effekte.klang_bei(get_parent(), Klang.kaufen(), geruest.markkauf.global_position, -4.0)


func _mark_fertig(art: String) -> void:
	if art != "mark" or not is_instance_valid(_mark_kunde):
		return
	var sp := _mark_kunde
	_mark_kunde = null
	if _mark_ziel == 3:
		# die Drohne startet aus dem Dock und fliegt zur Schulter
		var b := get_tree().current_scene as Bunker
		var dock: Drohnendock = b.anker.get("drohnendock") if b else null
		if dock:
			sp.technik.drohne_start = dock.drohne.global_position
			dock.abgeben()
	if not sp.anzug.mark_setzen(_mark_ziel):
		return
	mark_setzen(sp.anzug.mark)
	match sp.anzug.mark:
		2:
			if schubstand:
				schubstand.zuenden()
			Steuerung.melden(Steuerung.tasten_einsetzen(tr("Mark II · Schubdüsen: Richtung doppelt tippen oder {schub}, in der Luft ducken = Sturzflug")))
		5:
			Steuerung.melden(Steuerung.tasten_einsetzen(tr("Mark V · Überladung: Kills laden sie, {ueberladung} zündet zehn Sekunden Zeitlupe, blaues Feuer und Munition ohne Ende")))
		4:
			Steuerung.melden(Steuerung.tasten_einsetzen(tr("Mark IV · Schildkuppel: {kuppel} halten, fünf Sekunden trifft drinnen kein Schlag")))
		3:
			Steuerung.melden(Steuerung.tasten_einsetzen(tr("Mark III · Schulterdrohne: markiert und schießt von selbst, {drohne} schickt sie zum Angriff")))


## Die Prüfstrecke hat eine Zeit gestoppt: mit Schubdüsen schnell genug = Nachbrenner (eine Ladung mehr), einmal.
func _strecke_gemessen(zeit: float) -> void:
	var b := get_tree().current_scene as Bunker if is_inside_tree() else null
	var sp: Spieler = b.spieler if b else null
	if not is_instance_valid(sp) or sp.anzug.mark < 2 or sp.anzug.schub_ladungen >= Marks.NACHBRENNER:
		return
	if zeit <= Marks.PRUEF_ZEIT:
		sp.anzug.schub_ladungen = Marks.NACHBRENNER
		sp.anzug.schub = float(Marks.NACHBRENNER)
		if schubstand:
			schubstand.zuenden()
		Steuerung.melden(tr("Prüfstrecke bestanden · Nachbrenner eingebaut: drei Schübe"))
	else:
		Steuerung.melden(tr("Prüfstrecke: %s · Nachbrenner ab %s") % [Pruefstrecke.zeit_text(zeit), Pruefstrecke.zeit_text(Marks.PRUEF_ZEIT)])


## Eine Röhre an der Wand zeigt den Anzug einer Stufe (Mark II bis V): Milchglas und rotes Licht, bis die Stufe
## erreicht ist. glas, ring und glut sind ihre eigenen Stoffe (Glaszylinder, Leuchtringe, Glut des Ausbausatzes).
func roehre_anmelden(stufe: int, glas: StandardMaterial3D, ring: StandardMaterial3D, glut: StandardMaterial3D) -> void:
	_roehren[stufe] = {"glas": glas, "ring": ring, "glut": glut}
	_roehre_zeigen(stufe)


## Stufe des Anzugs zeigen: Mark-Leiter am Gerüst, Röhren bis zu dieser Stufe werden klar.
func mark_setzen(stufe: int) -> void:
	mark = clampi(stufe, 1, Anzuggeruest.MARK_MAX)
	if geruest:
		geruest.mark_setzen(mark)
	for s: int in _roehren:
		_roehre_zeigen(s)


## Ist die Röhre dieser Stufe schon klar (Stufe erreicht)?
func roehre_frei(stufe: int) -> bool:
	return stufe <= mark


func _roehre_zeigen(stufe: int) -> void:
	var r: Dictionary = _roehren[stufe]
	var frei := roehre_frei(stufe)
	var glas: StandardMaterial3D = r.glas
	glas.albedo_color = Color(0.7, 0.88, 0.9, 0.12) if frei else Color(0.62, 0.7, 0.72, 0.58)
	glas.roughness = 0.05 if frei else 0.55
	var ring: StandardMaterial3D = r.ring
	var f := ROEHRE_FREI if frei else ROEHRE_GESPERRT
	ring.albedo_color = f
	ring.emission = f
	ring.emission_energy_multiplier = 1.6 if frei else 1.1
	var glut: StandardMaterial3D = r.glut
	glut.emission_energy_multiplier = 2.2 if frei else 0.5


## Gekauft an der Vitrine: der Greifer trägt das Modul zum Anzug (vor Spieler.modul_einsetzen aufrufen).
func einbauen(id: String) -> void:
	if not _modelle.has(id) or _im_flug.has(id):
		return
	_im_flug[id] = true
	_schlange.append(id)
	if not _laeuft:
		_naechster()


## Steckt das Modul (schon) sichtbar am Anzug? Für Tests und den Greifer.
func am_anzug(id: String) -> bool:
	return _anbauten.has(id) and (_anbauten[id] as Node3D).visible


func anzeigen() -> void:
	for id: String in _lampen:
		var m: StandardMaterial3D = _lampen[id]
		var an := _anzug != null and _anzug.hat(id)
		var f := Color(0.3, 1.0, 0.4) if an else Color(1.0, 0.55, 0.15)
		m.albedo_color = f
		m.emission = f
		m.emission_energy_multiplier = 3.0 if an else 1.2
		var fliegt := _im_flug.has(id)
		if _modelle.has(id):
			(_modelle[id] as Node3D).visible = not an or fliegt
		if _anbauten.has(id):
			(_anbauten[id] as Node3D).visible = an and not fliegt
		if _schilder.has(id):
			var daten: Array = Anzug.MODULE[id]
			var s: Label3D = _schilder[id]
			var stufe := _anzug.stufe(id) if an else 0
			var zeile := tr("eingebaut")
			if an and Anzug.AUSBAU.has(id):
				zeile = tr("Stufe %d von %d") % [stufe, Anzug.AUSBAU_MAX]
			s.text = "%s\n%s" % [tr(_anzug.ausbau_name(id)) if an else tr(daten[0]), zeile if an else (str(daten[1]) if _mit_preis() else tr("frei"))]
			s.modulate = Anzug.AUSBAU_FARBE if stufe >= 2 else Color(0.9, 0.88, 0.8, 0.95)
	var belegt := _anzug.belegt.size() if _anzug else 0
	var plaetze := _anzug.plaetze if _anzug else Anzug.PLAETZE
	for i in _band.size():
		var m := _band[i]
		var f := Color(0.3, 1.0, 0.4) if i < belegt else (Color(1.0, 0.55, 0.15) if i < plaetze else Color(0.06, 0.06, 0.06))
		m.albedo_color = f
		m.emission = f
		m.emission_energy_multiplier = 2.6 if i < belegt else (0.5 if i < plaetze else 0.0)
	_injektor_zeigen()
	_schild_zeigen()


func _mit_preis() -> bool:
	return not kaeufe.is_empty() and kaeufe[0].preis > 0


## Der Injektor am Gürtel leuchtet rot, solange er bereit ist, und wird nach Gebrauch dunkel. Die Blase des
## Prallschilds schimmert, zuckt bei Treffern und baut sich nach dem Laden auf.
func _process(delta: float) -> void:
	if _anzug and _anzug.hat("injektor") and _anzug.injektor_bereit != _injektor_an:
		_injektor_zeigen()
	if _blase and _blase.visible:
		_blase_treffer += delta
		_blase_aufbau = minf(_blase_aufbau + delta / Prallschild.AUFBAU, 1.0)
		_blase_stoff.set_shader_parameter("treffer_alter", _blase_treffer)
		_blase_stoff.set_shader_parameter("aufbau", _blase_aufbau)
		_spulen_glut.emission_energy_multiplier = 2.2 + 0.9 * sin(Time.get_ticks_msec() * 0.006) + maxf(1.0 - _blase_treffer * 2.0, 0.0) * 4.0


func _injektor_zeigen() -> void:
	if _injektor_stoff == null:
		return
	_injektor_an = _anzug == null or _anzug.injektor_bereit or not _anzug.hat("injektor")
	_injektor_stoff.emission_energy_multiplier = 2.4 if _injektor_an else 0.08
	_injektor_stoff.albedo_color = Color(1.0, 0.15, 0.1, 0.6) if _injektor_an else Color(0.25, 0.22, 0.22, 0.5)


func _vitrine(id: String, ort: Vector3, rahmen: Material) -> void:
	var v := VITRINE
	var innen := Stoffe.leucht(Color(0.16, 0.22, 0.26), 0.35)
	_teil(self, Vector3(v.x, v.y, 0.02), ort + Vector3(0, 0, 0.07), innen)
	if not _mit_schrank:   # sonst sind die Rahmen Teil des Gehäuses
		for y in [-1.0, 1.0]:
			_teil(self, Vector3(v.x + 0.04, 0.03, v.z), ort + Vector3(0, y * v.y / 2.0, v.z / 2.0 + 0.06), rahmen)
		for x in [-1.0, 1.0]:
			_teil(self, Vector3(0.03, v.y, v.z), ort + Vector3(x * v.x / 2.0, 0, v.z / 2.0 + 0.06), rahmen)
	# Glastür mit Scharnier an der Außenkante, öffnet zum Raum hin
	var seite := signf(ort.x)
	var scharnier := Node3D.new()
	scharnier.position = ort + Vector3(seite * v.x / 2.0, 0, v.z + 0.05)
	add_child(scharnier)
	_teil(scharnier, Vector3(v.x, v.y, 0.01), Vector3(-seite * v.x / 2.0, 0, 0), Stoffe.glas())
	_teil(scharnier, Vector3(0.02, 0.1, 0.03), Vector3(-seite * (v.x - 0.05), 0, 0.02), rahmen)
	_tueren[id] = [scharnier, seite * 1.75]
	var lampe := Stoffe.leucht(Color(1.0, 0.55, 0.15), 1.2)
	_teil(self, Vector3(0.05, 0.05, 0.03), ort + Vector3(v.x / 2.0 - 0.06, v.y / 2.0 - 0.05, 0.1), lampe)
	_lampen[id] = lampe
	var m := modell(id)
	m.position = ort + Vector3(0, 0, 0.18)
	m.rotation.y = 0.35
	m.scale = Vector3.ONE * 1.2
	add_child(m)
	_ohne_schatten(m)
	_modelle[id] = m
	_modell_ort[id] = m.position


## Der Schutzanzug in der Mitte (Blender: anzug_puppe; fehlt das Modell, aus Kästen gebaut).
func _puppe() -> void:
	var p := Node3D.new()
	p.position = PUPPE
	add_child(p)
	_puppe_knoten = p
	var netz := Requisit.netz_von("anzug_puppe")
	if netz:
		var mi := MeshInstance3D.new()
		mi.name = "anzug"
		mi.mesh = netz
		p.add_child(mi)
	else:
		_puppe_kaesten(p)
	for id: String in ANKER:
		var a := Node3D.new()
		a.visible = false
		p.add_child(a)
		_anbau(a, id)
		_ohne_schatten(a)
		_anbauten[id] = a


func _puppe_kaesten(p: Node3D) -> void:
	var anzug := Stoffe.farbe(ANZUG_FARBE, 0.8)
	var gummi := Stoffe.farbe(Color(0.1, 0.1, 0.1), 0.9)
	var stahl := Stoffe.metall(Color(0.5, 0.52, 0.5), 0.4, 0.8)
	_teil(p, Vector3(0.5, 0.04, 0.04), Vector3(0, 2.36, -0.1), stahl)
	_teil(p, Vector3(0.04, 0.12, 0.04), Vector3(0, 2.28, -0.06), stahl)
	_teil(p, Vector3(0.28, 0.3, 0.28), Vector3(0, 2.06, 0), anzug)
	_teil(p, Vector3(0.22, 0.13, 0.02), Vector3(0, 2.08, 0.145), Stoffe.leucht(Color(0.3, 0.75, 0.7), 0.7))
	_teil(p, Vector3(0.32, 0.06, 0.28), Vector3(0, 1.88, 0), gummi)
	_teil(p, Vector3(0.46, 0.58, 0.26), Vector3(0, 1.56, 0), anzug)
	_teil(p, Vector3(0.28, 0.2, 0.03), Vector3(0, 1.64, 0.14), stahl)
	_teil(p, Vector3(0.48, 0.07, 0.28), Vector3(0, 1.26, 0), gummi)
	for s in [-1.0, 1.0]:
		_teil(p, Vector3(0.13, 0.56, 0.15), Vector3(s * 0.31, 1.54, 0), anzug, Vector3(0, 0, s * 0.08))
		_teil(p, Vector3(0.12, 0.13, 0.13), Vector3(s * 0.34, 1.2, 0), gummi)
		_teil(p, Vector3(0.17, 0.72, 0.2), Vector3(s * 0.11, 0.86, 0), anzug)
		_teil(p, Vector3(0.18, 0.14, 0.28), Vector3(s * 0.11, 0.44, 0.03), gummi)


## Was ein eingebautes Modul am Anzug zeigt (Koordinaten der Puppe, Front zeigt nach +Z).
func _anbau(a: Node3D, id: String) -> void:
	var stahl := Stoffe.metall(Color(0.3, 0.32, 0.33), 0.38, 0.85)
	var dunkel := Stoffe.farbe(Color(0.09, 0.09, 0.1), 0.85)
	match id:
		"panzerplatte":
			# Brustplatte (das Modell aus der Vitrine, größer), dazu Schulterstücke
			var platte := modell(id)
			platte.scale = Vector3.ONE * 1.4
			platte.position = Vector3(0, 1.6, 0.15)
			a.add_child(platte)
			for s in [-1.0, 1.0]:
				_teil(a, Vector3(0.19, 0.06, 0.24), Vector3(s * 0.29, 1.86, 0), Stoffe.metall(Color(0.16, 0.17, 0.18), 0.5, 0.8),
					Vector3(0, 0, s * -0.25))
		"handschuh":
			# Technik-Handschuhe über beiden Händen (das Modell aus der Vitrine, Finger nach unten)
			for s in [-1.0, 1.0]:
				var hand := modell(id)
				hand.scale = Vector3.ONE * 1.25
				hand.rotation = Vector3(0, 0, PI)
				hand.position = Vector3(s * 0.34, 1.2, 0.0)
				a.add_child(hand)
		"leisesohlen":
			# dicke, dunkle Sohlen unter den Stiefeln mit schmalem Leuchtrand
			for s in [-1.0, 1.0]:
				_teil(a, Vector3(0.2, 0.05, 0.32), Vector3(s * 0.11, 0.35, 0.03), Stoffe.farbe(Color(0.12, 0.13, 0.15), 0.95))
				_teil(a, Vector3(0.205, 0.012, 0.25), Vector3(s * 0.11, 0.36, 0.05), Stoffe.leucht(Color(0.3, 0.9, 0.85), 1.0))
		"kopflampe":
			# Kopfband, links vorn am Helm das Lampengehäuse mit Linse, davor der Lichtkegel
			var ort: Vector3 = ANKER["kopflampe"]
			_teil(a, Vector3(0.3, 0.035, 0.3), Vector3(0, 2.15, 0), dunkel)
			var lampe := _lampenkopf()
			lampe.position = ort + Vector3(0, 0, -0.03)
			a.add_child(lampe)
			a.add_child(_lichtkegel(ort + Vector3(0, 0, 0.03), Vector3(0, -0.28, 1.0).normalized(), 1.1, 0.32))
		"injektor":
			# Halter am Gürtel mit leuchtender Ampulle (dunkel, sobald verbraucht)
			_teil(a, Vector3(0.07, 0.13, 0.05), Vector3(-0.2, 1.25, 0.16), dunkel)
			_injektor_stoff = Stoffe.fluessigkeit(Color(1.0, 0.15, 0.1), 2.4)
			var ampulle := _rohr(0.022, 0.15, _injektor_stoff)
			ampulle.position = Vector3(-0.2, 1.29, 0.19)
			a.add_child(ampulle)
			_teil(a, Vector3(0.05, 0.03, 0.05), Vector3(-0.2, 1.38, 0.19), stahl)
		"rueckenhalfter":
			# Gurt quer über die Brust, auf dem Rücken eine Waffe, deren Kolben über die Schulter ragt
			var leder := Stoffe.farbe(Color(0.36, 0.2, 0.09), 0.75)
			_teil(a, Vector3(0.06, 0.78, 0.02), Vector3(0, 1.55, 0.18), leder, Vector3(0, 0, 0.55))
			_teil(a, Vector3(0.07, 0.07, 0.025), Vector3(0.08, 1.67, 0.19), Stoffe.metall(Color(0.75, 0.6, 0.3), 0.35, 0.9))
			# Rückwand der Station ist direkt hinter dem Anzug: nur was über die Schulter ragt, ist zu sehen
			_teil(a, Vector3(0.06, 0.62, 0.05), Vector3(-0.02, 1.68, -0.1), Stoffe.metall(Color(0.12, 0.12, 0.13), 0.5, 0.7), Vector3(0, 0, -0.5))
			_teil(a, Vector3(0.08, 0.17, 0.06), Vector3(0.15, 2.0, -0.1), Stoffe.farbe(Color(0.3, 0.18, 0.09), 0.7), Vector3(0, 0, -0.5))


## Nische um den Anzug: Leuchtleisten an der Rückwand und zwei Schläuche, die in den Rücken des Anzugs führen.
func _nische() -> void:
	var leiste := Stoffe.leucht(Color(0.55, 0.75, 1.0), 1.3)
	for x in [-0.52, 0.52]:
		_teil(self, Vector3(0.035, 1.9, 0.02), Vector3(x, 1.3, 0.07), leiste)
	_teil(self, Vector3(1.0, 0.03, 0.02), Vector3(0, 2.3, 0.07), leiste)
	var gummi := Stoffe.farbe(Color(0.08, 0.08, 0.09), 0.9)
	for s in [-1.0, 1.0]:
		var a := Vector3(s * 0.4, 2.25, 0.08)
		var b := PUPPE + Vector3(s * 0.2, 1.84, -0.08)
		var schlauch := _rohr(0.022, a.distance_to(b), gummi)
		schlauch.position = (a + b) / 2.0
		schlauch.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
		add_child(schlauch)


## Laufschiene unter dem Dach mit Laufkatze, Seil und Greifer (zwei Backen).
func _greifer_bauen() -> void:
	var stahl := Stoffe.metall(Color(0.35, 0.36, 0.36), 0.4, 0.85)
	var gelb := Stoffe.metall(Color(0.85, 0.62, 0.12), 0.5, 0.6)
	_teil(self, Vector3(BREITE - 0.2, 0.04, 0.05), Vector3(0, SCHIENE_Y, GREIFER_Z), stahl)
	_katze = Node3D.new()
	add_child(_katze)
	_teil(_katze, Vector3(0.14, 0.07, 0.09), Vector3(0, -0.05, 0), gelb)
	_seil = Node3D.new()
	add_child(_seil)
	_teil(_seil, Vector3(0.01, 1.0, 0.01), Vector3(0, -0.5, 0), Stoffe.farbe(Color(0.15, 0.15, 0.15), 0.6))
	_kopf = Node3D.new()
	add_child(_kopf)
	_teil(_kopf, Vector3(0.12, 0.04, 0.07), Vector3.ZERO, gelb)
	for s in [-1.0, 1.0]:
		var backe := Node3D.new()
		backe.position = Vector3(s * 0.055, 0, 0)
		_kopf.add_child(backe)
		_teil(backe, Vector3(0.018, 0.1, 0.05), Vector3(0, -0.06, 0), stahl)
		_backen.append(backe)
	for n: Node3D in [_katze, _seil, _kopf]:
		_ohne_schatten(n)
	_greifer_setzen(RUHE)


## Leuchtband am Sockel: grün = belegt, gelb = frei, dunkel = Platz fehlt noch (Skilltree).
func _leuchtband() -> void:
	_teil(self, Vector3(0.2 * BAND + 0.06, 0.1, 0.012), Vector3(0, 0.08, TIEFE + 0.006), Stoffe.farbe(Color(0.06, 0.06, 0.06), 0.8))
	for i in BAND:
		var m := Stoffe.leucht(Color(1.0, 0.55, 0.15), 0.5)
		_teil(self, Vector3(0.16, 0.05, 0.01), Vector3((i - (BAND - 1) / 2.0) * 0.2, 0.08, TIEFE + 0.014), m)
		_band.append(m)


## Prallschild: Kaufpunkt am Anzug, zwei Feldspulen neben ihm, eine Blase aus Waben um ihn (zeigt den Schild des
## Spielers) und ein Schild am Sockel.
func _schildplatz(konto: Konto) -> void:
	var spule := Requisit.netz_von("anzug_feldspule")
	_spulen_glut = Requisit.leuchtstoff("anzug_feldspule", "leucht-spule") if spule else null
	if _spulen_glut == null:
		_spulen_glut = Stoffe.leucht(Anzug.SCHILD_FARBE, 0.0)
	var dunkel := Stoffe.metall(Color(0.1, 0.11, 0.12), 0.5, 0.7)
	var kupfer := Stoffe.metall(Color(0.62, 0.36, 0.2), 0.35, 0.9)
	for sx in [-1.0, 1.0]:
		var x: float = sx * SPULE_X
		if spule:
			var mi := MeshInstance3D.new()
			mi.mesh = spule
			mi.position = Vector3(x, 0.16, 0.16)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			continue
		var stab := _rohr(0.018, 1.9, dunkel)
		stab.position = Vector3(x, 1.25, 0.16)
		add_child(stab)
		for k in 2:
			_teil(self, Vector3(0.12, 0.05, 0.12), Vector3(x, 0.3 + k * 1.9, 0.16), dunkel)
		for i in 9:
			var y := 0.55 + i * 0.18
			var wicklung := _rohr(0.05, 0.1, kupfer)
			wicklung.position = Vector3(x, y, 0.16)
			add_child(wicklung)
			var ring := _rohr(0.056, 0.018, _spulen_glut)
			ring.position = Vector3(x, y + 0.064, 0.16)
			add_child(ring)
	_blase = MeshInstance3D.new()
	var kugel := SphereMesh.new()
	kugel.radius = 1.0
	kugel.height = 2.0
	kugel.radial_segments = 32
	kugel.rings = 16
	_blase.mesh = kugel
	_blase.scale = BLASE
	_blase.position = PUPPE + BLASE_MITTE
	_blase_stoff = Prallschild.stoff_neu(false)
	_blase.material_override = _blase_stoff
	_blase.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blase.visible = false
	add_child(_blase)
	_schild_schrift = _schrift("", Vector3(0, 0.28, TIEFE + 0.02), 40, 0.0011, Color(0.55, 0.9, 1.0, 0.95))
	schildkauf = Kaufpunkt.new().einrichten("Prallschild laden", Anzug.SCHILD_PREIS if konto else 0, konto, 2.2)
	schildkauf.position = PUPPE + Vector3(0, 1.45, 0.3)
	schildkauf.pruefung = func(sp: Spieler) -> String: return sp.anzug.schild_hindernis() if sp else "-"
	schildkauf.text = tr("Prallschild laden (fängt %d Schläge ab und stößt Zombies zurück)") % Anzug.SCHILD_LADUNGEN
	schildkauf.benutzt.connect(_schild_gekauft)
	add_child(schildkauf)


func _schild_gekauft(sp: Spieler) -> void:
	sp.anzug.schild_laden()
	verbinden(sp.anzug)
	if geruest:
		if geruest.aufruesten(sp, "schild") and geruest.im_geruest(sp) and sp.technik:   # die Arme setzen den Schildgeber an
			sp.technik.schau_starten(Anzuggeruest.DAUER)
	if is_inside_tree():
		Effekte.klang_bei(get_parent(), Klang.kaufen(), schildkauf.global_position, -4.0)
		Effekte.klang_bei(get_parent(), Klang.datei("forceField_000.ogg"), schildkauf.global_position, -6.0)


func _schild_geladen() -> void:
	_blase_aufbau = 0.0
	_blase_treffer = 9.0
	anzeigen()


func _schild_getroffen(_rest: int, _von: Vector3) -> void:
	_blase_treffer = 0.0
	_blase_stoff.set_shader_parameter("treffer_richtung", Vector3(randf_range(-0.6, 0.6), randf_range(-0.2, 0.5), 1.0).normalized())
	anzeigen()


func _schild_zerbrochen(_von: Vector3) -> void:
	anzeigen()
	if is_inside_tree() and _blase:
		Effekte.funken(get_parent(), _blase.global_position, global_basis.z, 10)


## Blase, Spulen und Schild am Sockel nach dem Schild des Spielers.
func _schild_zeigen() -> void:
	if _blase == null:
		return
	var ladungen := _anzug.schild if _anzug else 0
	_blase.visible = ladungen > 0
	_blase_stoff.set_shader_parameter("risse", 1.0 - float(ladungen) / Anzug.SCHILD_LADUNGEN)
	_blase_stoff.set_shader_parameter("staerke", 2.6)   # vor der hell erleuchteten Rückwand kräftiger
	_spulen_glut.emission_energy_multiplier = 2.2 if ladungen > 0 else 0.0
	_spulen_glut.albedo_color = Anzug.SCHILD_FARBE if ladungen > 0 else Color(0.08, 0.12, 0.14)
	var preis := str(Anzug.SCHILD_PREIS) if _mit_preis() or (schildkauf and schildkauf.kosten > 0) else tr("frei")
	_schild_schrift.text = "%s · %s" % [tr("Prallschild"), (tr("%d/%d Ladungen") % [ladungen, Anzug.SCHILD_LADUNGEN]) if ladungen > 0 else preis]


## g = (x, Höhe) des Greiferkopfs; die Laufkatze fährt mit, das Seil reicht bis zum Kopf.
func _greifer_setzen(g: Vector2) -> void:
	_greifer = g
	_katze.position = Vector3(g.x, SCHIENE_Y, GREIFER_Z)
	_kopf.position = Vector3(g.x, g.y, GREIFER_Z)
	var laenge := maxf(SCHIENE_Y - 0.08 - g.y, 0.01)
	_seil.position = Vector3(g.x, SCHIENE_Y - 0.08, GREIFER_Z)
	_seil.scale = Vector3(1, laenge, 1)
	if _haelt:
		_haelt.position = Vector3(g.x, g.y - GREIF_ABSTAND, GREIFER_Z)


func _backen_setzen(zu: bool) -> void:
	for i in _backen.size():
		var s := -1.0 if i == 0 else 1.0
		create_tween().tween_property(_backen[i], "position:x", s * (0.035 if zu else 0.055), 0.12)


func _naechster() -> void:
	if _schlange.is_empty() or not is_inside_tree():
		_laeuft = false
		return
	_laeuft = true
	var id: String = _schlange.pop_front()
	var m: Node3D = _modelle[id]
	var start: Vector3 = _modell_ort[id]
	var ziel: Vector3 = PUPPE + ANKER[id]
	var tuer: Node3D = _tueren[id][0]
	var hoch := Vector2(start.x, OBEN)
	var greifen := Vector2(start.x, start.y + GREIF_ABSTAND)
	var ueber_ziel := Vector2(ziel.x, OBEN)
	var ansetzen := Vector2(ziel.x, ziel.y + GREIF_ABSTAND)
	var tw := create_tween()
	tw.tween_property(tuer, "rotation:y", float(_tueren[id][1]), 0.3)
	tw.parallel().tween_method(_greifer_setzen, _greifer, hoch, 0.4)
	tw.tween_method(_greifer_setzen, hoch, greifen, 0.3)
	tw.tween_property(m, "position", Vector3(start.x, start.y, GREIFER_Z), 0.2)
	tw.parallel().tween_property(m, "rotation:y", 0.0, 0.2)
	tw.tween_callback(func():
		_haelt = m
		_backen_setzen(true)
		Effekte.klang_bei(get_parent(), Klang.schlitten(), global_position, -10.0, 0.7))
	tw.tween_method(_greifer_setzen, greifen, hoch, 0.3)
	tw.tween_method(_greifer_setzen, hoch, ueber_ziel, 0.45)
	tw.parallel().tween_property(tuer, "rotation:y", 0.0, 0.35)
	tw.tween_method(_greifer_setzen, ueber_ziel, ansetzen, 0.35)
	tw.tween_callback(func():
		_haelt = null
		_backen_setzen(false))
	tw.tween_property(m, "position", ziel, 0.15)
	tw.parallel().tween_property(m, "scale", Vector3.ONE * 0.7, 0.15)
	tw.tween_callback(_angesetzt.bind(id))
	tw.tween_method(_greifer_setzen, ansetzen, RUHE, 0.4)
	tw.tween_callback(_naechster)


## Das Modul sitzt: Funken, Zischen, das Modell geht in die leere Vitrine zurück, der Anbau erscheint.
func _angesetzt(id: String) -> void:
	var m: Node3D = _modelle[id]
	m.position = _modell_ort[id]
	m.rotation = Vector3(0, 0.35, 0)
	m.scale = Vector3.ONE * 1.2
	_im_flug.erase(id)
	anzeigen()
	var ort := to_global(PUPPE + ANKER[id])
	Effekte.funken(get_parent(), ort, global_basis.z)
	Effekte.klang_bei(get_parent(), Klang.datei("impactMetal_000.ogg"), ort, -6.0, 1.2)
	Effekte.klang_bei(get_parent(), Klang.datei("woosh2.ogg"), ort, -8.0, 0.8)
	var a: Node3D = _anbauten[id]
	a.scale = Vector3.ONE * 0.9
	create_tween().tween_property(a, "scale", Vector3.ONE, 0.15)


static func _ohne_schatten(wurzel: Node) -> void:
	for n in wurzel.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if wurzel is GeometryInstance3D:
		(wurzel as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Kleines Modell eines Moduls (etwa 0,3 m): aus Blender (modul_<id>), sonst aus Kästen und Zylindern.
static func modell(id: String) -> Node3D:
	var m := Node3D.new()
	var stahl := Stoffe.metall(Color(0.35, 0.37, 0.38), 0.4, 0.85)
	var dunkel := Stoffe.farbe(Color(0.1, 0.1, 0.1), 0.85)
	var aus_blender := Requisit.netz_von("modul_" + id) if ResourceLoader.exists(Requisit.ORDNER + "modul_" + id + ".glb") else null
	if aus_blender:
		var mi := MeshInstance3D.new()
		mi.mesh = aus_blender
		m.add_child(mi)
		return m
	match id:
		"panzerplatte":
			_teil(m, Vector3(0.24, 0.28, 0.03), Vector3.ZERO, stahl)
			_teil(m, Vector3(0.2, 0.06, 0.035), Vector3(0, 0.07, 0.002), Stoffe.metall(Color(0.22, 0.23, 0.24), 0.5, 0.8))
			for x in [-0.14, 0.14]:
				_teil(m, Vector3(0.03, 0.3, 0.02), Vector3(x, 0, -0.01), dunkel)
		"handschuh":
			var leder := Stoffe.farbe(Color(0.2, 0.2, 0.19), 0.8)
			_teil(m, Vector3(0.11, 0.12, 0.05), Vector3(0, 0, 0), leder)
			for i in 4:
				_teil(m, Vector3(0.022, 0.08, 0.03), Vector3(-0.04 + i * 0.027, 0.1, 0), leder)
			_teil(m, Vector3(0.025, 0.06, 0.03), Vector3(0.07, 0.02, 0.0), leder, Vector3(0, 0, -0.6))
			_teil(m, Vector3(0.12, 0.05, 0.06), Vector3(0, -0.08, 0), Stoffe.farbe(ANZUG_FARBE, 0.8))
			_teil(m, Vector3(0.09, 0.015, 0.01), Vector3(0, 0.0, 0.03), Stoffe.leucht(Color(0.3, 0.7, 1.0), 2.0))
		"leisesohlen":
			var sohle := Stoffe.farbe(Color(0.14, 0.15, 0.17), 0.95)
			for x in [-0.055, 0.055]:
				_teil(m, Vector3(0.085, 0.26, 0.03), Vector3(x, 0, 0), sohle)
				for y in [-0.08, 0.0, 0.08]:
					_teil(m, Vector3(0.07, 0.02, 0.01), Vector3(x, y, 0.017), Stoffe.farbe(Color(0.35, 0.36, 0.38), 0.9))
		"kopflampe":
			# Lampe mit Kopfband (das Band liegt flach dahinter)
			var lampe := _lampenkopf()
			lampe.scale = Vector3.ONE * 1.6
			lampe.position = Vector3(0, -0.02, 0.03)
			m.add_child(lampe)
			var band := TorusMesh.new()
			band.inner_radius = 0.1
			band.outer_radius = 0.118
			band.rings = 24
			band.ring_segments = 6
			var b := MeshInstance3D.new()
			b.mesh = band
			b.material_override = dunkel
			b.scale = Vector3(1.0, 1.0, 0.75)
			b.position = Vector3(0, -0.02, -0.06)
			b.rotation.x = 0.35
			m.add_child(b)
		"injektor":
			var koerper := _rohr(0.025, 0.18, Stoffe.fluessigkeit(Color(1.0, 0.15, 0.1), 2.0))
			koerper.rotation.z = PI / 2.0
			m.add_child(koerper)
			var nadel := _rohr(0.004, 0.08, stahl)
			nadel.rotation.z = PI / 2.0
			nadel.position = Vector3(0.13, 0, 0)
			m.add_child(nadel)
			_teil(m, Vector3(0.03, 0.07, 0.07), Vector3(-0.1, 0, 0), dunkel)
			_teil(m, Vector3(0.02, 0.05, 0.05), Vector3(0.095, 0, 0), stahl)
		"rueckenhalfter":
			var leder := Stoffe.farbe(Color(0.36, 0.2, 0.09), 0.75)
			_teil(m, Vector3(0.05, 0.3, 0.015), Vector3.ZERO, leder, Vector3(0, 0, 0.6))
			_teil(m, Vector3(0.05, 0.3, 0.015), Vector3(0, 0, 0.002), leder, Vector3(0, 0, -0.6))
			_teil(m, Vector3(0.06, 0.06, 0.02), Vector3(0, 0, 0.01), Stoffe.metall(Color(0.75, 0.6, 0.3), 0.35, 0.9))
			_teil(m, Vector3(0.09, 0.14, 0.04), Vector3(0.07, -0.08, 0.02), leder)
	return m


## Lampengehäuse der Kopflampe (Blender-Modell, etwa 9 cm, Linse nach +Z).
static func _lampenkopf() -> Node3D:
	var netz := Requisit.netz_von("anzug_kopflampe")
	if netz:
		var mi := MeshInstance3D.new()
		mi.mesh = netz
		return mi
	var m := Node3D.new()
	_teil(m, Vector3(0.08, 0.065, 0.07), Vector3.ZERO, Stoffe.metall(Color(0.35, 0.37, 0.38), 0.4, 0.85))
	var linse := _rohr(0.026, 0.02, Stoffe.leucht(Kopflampe.FARBE, 3.0))
	linse.position = Vector3(0, 0, 0.04)
	linse.rotation.x = PI / 2.0
	m.add_child(linse)
	return m


## Gezeichneter Lichtkegel (keine Lampe): Spitze bei ort, zeigt nach richtung, wird zum Ende hin schwächer.
static func _lichtkegel(ort: Vector3, richtung: Vector3, laenge: float, weite: float) -> MeshInstance3D:
	var kegel := CylinderMesh.new()
	kegel.top_radius = 0.02
	kegel.bottom_radius = weite
	kegel.height = laenge
	kegel.radial_segments = 16
	kegel.rings = 1
	kegel.cap_top = false
	kegel.cap_bottom = false
	var netz := MeshInstance3D.new()
	netz.mesh = kegel
	if _kegel_shader == null:
		_kegel_shader = Shader.new()
		_kegel_shader.code = KEGEL
	var stoff := ShaderMaterial.new()
	stoff.shader = _kegel_shader
	stoff.set_shader_parameter("farbe", Kopflampe.FARBE * 0.55)
	stoff.set_shader_parameter("laenge", laenge)
	netz.material_override = stoff
	netz.basis = Basis(Quaternion(Vector3.UP, -richtung))
	netz.position = ort + richtung * laenge / 2.0
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return netz


static var _kegel_shader: Shader
const KEGEL := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 farbe : source_color = vec3(0.5, 0.45, 0.4);
uniform float laenge = 1.0;
varying float weg;
void vertex() {
	weg = clamp(0.5 - VERTEX.y / laenge, 0.0, 1.0);
}
void fragment() {
	float rand = pow(abs(dot(NORMAL, VIEW)), 1.5);
	ALBEDO = farbe * pow(1.0 - weg, 1.6) * rand * 0.6;
}
"""


static func _teil(eltern: Node3D, groesse: Vector3, ort: Vector3, stoff: Material, drehung := Vector3.ZERO) -> MeshInstance3D:
	var netz := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = groesse
	netz.mesh = box
	netz.material_override = stoff
	netz.position = ort
	netz.rotation = drehung
	eltern.add_child(netz)
	return netz


static func _rohr(r: float, laenge: float, stoff: Material) -> MeshInstance3D:
	var netz := MeshInstance3D.new()
	var z := CylinderMesh.new()
	z.top_radius = r
	z.bottom_radius = r
	z.height = laenge
	z.radial_segments = 12
	z.rings = 1
	netz.mesh = z
	netz.material_override = stoff
	return netz


func _ebene_setzen(wurzel: Node) -> void:
	for n in wurzel.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).layers = _ebene


func _schrift(text: String, ort: Vector3, groesse: int, pixel: float, farbe: Color) -> Label3D:
	var s := Label3D.new()
	s.font = Schilder.schrift("druck")
	s.text = text
	s.font_size = groesse
	s.pixel_size = pixel
	s.modulate = farbe
	s.outline_size = 0
	s.position = ort
	s.layers = _ebene
	s.shaded = true
	s.double_sided = false
	add_child(s)
	return s
