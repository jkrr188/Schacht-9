class_name Haende
extends Node3D
## Hände in der Ich-Perspektive: Handschuhe und Ärmel des Schutzanzugs aus Kästen (wie die Blockmänner).
## Stoffe aus Werkstoffe (Gummi mit Riffelung, Anzugstoff, Stahlplatten) wie die Waffen in der Hand.
## Hängen im Halter der Waffe und machen deren Rückstoß, Schwanken und Ziehen mit. Die rechte Hand hält den Griff,
## die linke stützt (Pistole) oder liegt am Handschutz (lange Waffen). Beim Nachladen führt die linke Hand das Magazin:
## greifen, herausziehen, neues holen, einsetzen, durchladen. Patrone für Patrone holt sie Patronen vom Gürtel.
## Der Ablauf (ablauf, patronentakt) ist reine Rechnung und wird headless getestet.
## Im Nahkampf (waffen/nahkampf.gd) greifen die Fäuste einen Stiel (stiel): der Stiel läuft quer durch die Faust,
## der Daumen zeigt zum Kopf der Waffe; ohne zweiten Griff bleibt die linke Faust in Deckung.
## Eingebaute Anzugmodule (anzug, setzt die Waffe) sitzen sichtbar an Händen und Ärmeln (_module_anbauen): Panzerschienen
## auf beiden Unterarmen, Ladeclips und Leuchtstreifen am linken Handschuh (glüht beim Nachladen), Dämpfpolster an den
## Fingern, Injektor-Kartusche auf dem linken Unterarm (leert sich, wenn er spritzt), Halfterriemen am rechten Ärmel und
## ein Armbandrechner mit je einem Leuchtpunkt pro Modul. Mit der Kopflampe greift die linke Hand beim Schalten kurz an
## den Helm (helmgriff). Ein geladener Prallschild sitzt als Schildgeber auf dem linken Handrücken: eine Zelle je Ladung,
## die erlischt, wenn der Schild einen Schlag abfängt; zerbricht er, sprühen am Geber Funken.

const ANZUG := Color(0.78, 0.42, 0.1)        ## wie der Schutzanzug an der Anzugstation (in der Hand verschmutzt)
const GUMMI := Color(0.11, 0.115, 0.12)
const DICHTE := 9.0                           ## Kacheln je Meter: Pixel so groß wie auf den Waffen
const GREIFEN := 0.13                         ## Anteil des Nachladens, bis die Hand am Magazin ist
const HERAUS := 0.30                          ## … bis das alte Magazin unten aus dem Bild ist
const GROESSE := 0.72                         ## die Waffen sind etwas kleiner als echte, die Hände passen dazu
const FOLGEN := 22.0                          ## wie straff die Hand ihrem Ziel folgt
const STIEL := Vector3(0.0, -0.03, -0.012)    ## dort läuft ein Stiel durch die Faust (Maß der Hand vor GROESSE)
const HAND_BLOCK := Vector3(0.07, -0.18, -0.43)       ## Armschild offen: linke Faust vor der Brust (Maß der Kamera) …
const ELLBOGEN_BLOCK := Vector3(-0.4, -0.3, -0.25)  ## … der Unterarm liegt quer, die Außenseite nach vorn
const SCHILD_NABE := Vector3(-0.038, 0.0, 0.3)        ## Nabe des Armschilds außen am linken Ärmel (Maß der Hand)
const SCHILD_PLATTEN := 7
const SCHILD_BOGEN := 210.0                           ## so weit fächern die Platten auf (Grad), Mitte nach oben
const SCHILD_FELD := 0.33                             ## Radius des Kristallfelds (Maß der Hand)
const SPRITZE_VORN := 0.246                           ## Spritze des Injektors: vorderes Ende der Füllung (Maß der Hand) …
const SPRITZE_HUB := 0.104                            ## … und ihr voller Hub
const HELMGRIFF := 0.55                       ## so lange dauert der Griff an den Helm (hin, tippen, zurück)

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
var helm_ort := Vector3(-0.15, 0.12, 0.25)    ## links am Helm (Kopflampe); setzt die Waffe aus Punkten an der Kamera …
var helm_ellbogen := Vector3(-0.4, -0.1, 0.4) ## … und dort ist der Ellbogen, wenn die Hand oben ist

var magazin_versatz := Vector3.ZERO           ## so weit ist das Magazin gerade aus der Waffe (folgt der linken Hand)
var _rechts: Node3D
var _links: Node3D
var _patrone: MeshInstance3D
var _ort_links := Vector3.ZERO
var _lang := false
var anzug: Anzug                              ## Module des Spielers (ohne: nackte Handschuhe, z. B. im Waffeneditor)
var _uhr: Label3D
var _module_stand := -1
var _module_l: Node3D                         ## Anbauten je Hand (werden bei jedem neuen Modul neu gebaut)
var _module_r: Node3D
var _ebene := 2
var _glut_handschuh: StandardMaterial3D       ## Leuchtstreifen des Schnelllade-Handschuhs
var _kuppel_glut: StandardMaterial3D           ## Kuppelgeber (Mark IV) auf dem rechten Unterarm
var _duesen_glut: StandardMaterial3D           ## Schubdüsen (Mark II): Brennkammer-Fenster an beiden Ärmeln
var _duesen_flammen: Array[MeshInstance3D] = []
var _duesen_feuer := 0.0
var _platten: Array[StandardMaterial3D] = []  ## Panzerschienen (blitzen auf, wenn sie einen Schlag abfangen)
var _fuellung: MeshInstance3D                 ## Injektor-Kartusche
var _fuellstand := 1.0
var _kolben: MeshInstance3D                   ## … ihr Kolben (steht am Füllstand)
var _pumpen := 0.0                            ## 1 direkt nach dem Stich: der Kolben federt nach
var _dorne: Array[StandardMaterial3D] = []    ## Kristalldorne des Kristallpanzers (leuchten immer, blitzen mit)
var _ader_stoff: StandardMaterial3D           ## Kristalladern (Mark V) an beiden Armen
var _laedt := false
var _blitz := 0.0
var _griff := -1.0                            ## Zeit seit dem Griff an den Helm (< 0: keiner)
var zur_kamera := Transform3D()                ## Kamera → Halter der Waffe (setzt die Waffe jedes Bild) …
var mit_kamera := false                        ## … erst dann gibt es die Block-Haltung
var _faecher: Node3D                           ## Armschild: Drehpunkt der Platten an der Nabe
var _schildplatten: Array[Node3D] = []
var _schildadern: Array[StandardMaterial3D] = []
var _feld: MeshInstance3D
var _feldstoff: ShaderMaterial
var _linse: StandardMaterial3D
var _block_treffer := 0.0
var _block_perfekt := 0.0
var _block_funken := 0.0
var _zellen: Array[StandardMaterial3D] = []   ## Ladezellen des Schildgebers
var _geber_glut: StandardMaterial3D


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


## Griff an den Helm: Anteil des Wegs von der Ruhe zum Helm über den Ablauf t (0..1): schnell hin, kurz tippen, zurück.
static func helmgriff_anteil(t: float) -> float:
	if t <= 0.0 or t >= 1.0:
		return 0.0
	if t < 0.35:
		return smoothstep(0.0, 1.0, t / 0.35)
	if t < 0.55:
		return 1.0 - 0.08 * sin((t - 0.35) / 0.2 * PI)
	return 1.0 - smoothstep(0.0, 1.0, (t - 0.55) / 0.45)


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
		_ebene = ebene
		_rechts = _hand(ebene, false)
		_links = _hand(ebene, true)
		add_child(_rechts)
		add_child(_links)
		_module_r = Node3D.new()
		_rechts.add_child(_module_r)
		_module_l = Node3D.new()
		_links.add_child(_module_l)
		if anzug:
			anzug.platte_faengt.connect(_platte_blitzt)
			anzug.injiziert.connect(_spritzt)
			anzug.helmgriff.connect(_zum_helm)
			anzug.schild_zerbrochen.connect(_geber_bricht)
			anzug.geblockt.connect(_geblockt)
		_module_stand = -1
		_module_pruefen(0.0)
		_patrone = MeshInstance3D.new()
		var huelse := BoxMesh.new()
		huelse.size = Vector3(0.016, 0.016, 0.05)
		huelse.material = Stoffe.farbe(Color(0.62, 0.1, 0.08), 0.55, false)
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
	_laedt = takt >= 0.0 or phase > 0.0
	_module_pruefen(delta)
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
	# Kopflampe schalten: die linke Hand fährt an den Helm, tippt und kehrt zurück (nicht mitten im Nachladen)
	if _griff >= 0.0:
		_griff += delta
		if _griff >= HELMGRIFF or haelt or takt >= 0.0:
			_griff = -1.0
		else:
			ziel = ziel.lerp(helm_ort, helmgriff_anteil(_griff / HELMGRIFF))
	var oben := helmgriff_anteil(_griff / HELMGRIFF) if _griff >= 0.0 else 0.0
	# Armschild: die linke Hand lässt die Waffe los, der Unterarm liegt quer vor der Brust (nicht mitten im Nachladen)
	var block := smoothstep(0.0, 1.0, anzug.block) if anzug and mit_kamera and not haelt and takt < 0.0 and oben <= 0.0 else 0.0
	if block > 0.0:
		ziel = ziel.lerp(zur_kamera * HAND_BLOCK, block)
	_ort_links = _ort_links.lerp(ziel, 1.0 - exp(-delta * FOLGEN))
	magazin_versatz = _ort_links - magazin_ort if haelt else Vector3.ZERO
	_ausrichten(_rechts, griff, ellbogen_rechts, 0.25)
	var ellbogen := ellbogen_links.lerp(helm_ellbogen, oben)
	if block > 0.0:
		ellbogen = ellbogen.lerp(zur_kamera * ELLBOGEN_BLOCK, block)
	_ausrichten(_links, _ort_links, ellbogen, lerpf(lerpf(-0.5, -1.4, oben), 0.0, block))


## Nahkampf: rechte Faust am Stiel bei rechts (achse = Stiel zum Kopf der Waffe), linke ebenso oder ohne achse
## (Vector3.ZERO) als Faust in Deckung bei links. Ellbogen wie beim Schießen über ellbogen_links/ellbogen_rechts.
func stiel(delta: float, rechts: Vector3, achse_r: Vector3, links: Vector3, achse_l: Vector3) -> void:
	_patrone.visible = false
	_laedt = false
	_module_pruefen(delta)
	_greifen(_rechts, rechts, achse_r, ellbogen_rechts, false)
	if achse_l == Vector3.ZERO:
		_ort_links = _ort_links.lerp(links, 1.0 - exp(-delta * FOLGEN))
		_ausrichten(_links, _ort_links, ellbogen_links, -0.5)
	else:
		_ort_links = links
		_greifen(_links, links, achse_l, ellbogen_links, true)


## Beide Hände frei im Raum (Armschau im Anzuggerüst): Faust, Ellbogen und Drehung um den Arm je Hand.
func zeigen(delta: float, links: Vector3, ellbogen_l: Vector3, rollen_l: float, rechts: Vector3, ellbogen_r: Vector3, rollen_r: float) -> void:
	_patrone.visible = false
	_laedt = false
	_module_pruefen(delta)
	_ort_links = links
	_ausrichten(_links, links, ellbogen_l, rollen_l)
	_ausrichten(_rechts, rechts, ellbogen_r, rollen_r)


## Faust um einen Stiel: Unterarm zeigt zum Ellbogen, der Stiel läuft quer durch die Faust, der Daumen zum Kopf.
func _greifen(hand: Node3D, ort: Vector3, achse: Vector3, ellbogen: Vector3, links: bool) -> void:
	var z := (ellbogen - ort).normalized()
	var x := achse - z * achse.dot(z)
	if x.length() < 0.01:
		x = Vector3.UP.cross(z)
	x = x.normalized() * (1.0 if links else -1.0)   # Daumen: rechte Hand bei -x, linke bei +x
	var b := Basis(x, z.cross(x), z)
	hand.transform = Transform3D(b.scaled_local(Vector3.ONE * GROESSE), ort - b * STIEL * GROESSE)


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
static var _handschuhe := {}

func _hand(ebene: int, links: bool) -> Node3D:
	var hand := Node3D.new()
	if _handschuhe.has(links):
		_handnetz(hand,ebene,_handschuhe[links])
		return hand
	var gummi := Werkstoffe.stoff("gummi", GUMMI, DICHTE)
	var stoff := Werkstoffe.stoff("anzug", ANZUG * Color(0.9, 0.85, 0.8), DICHTE)
	var dunkel := Werkstoffe.stoff("anzug", ANZUG.darkened(0.6), DICHTE)
	var platte := Werkstoffe.stoff("platte", Color(0.26, 0.27, 0.28), DICHTE, 0.7, 0.3)
	var seite := -1.0 if links else 1.0
	_kasten(hand, Vector3(0.078, 0.088, 0.07), Vector3(0, 0, 0), gummi, ebene)                     # Faust
	for i in 4:                                                                                   # Finger, leicht gestaffelt
		_kasten(hand, Vector3(0.017, 0.03, 0.062), Vector3(-0.029 + i * 0.0193, -0.05, -0.012 - 0.004 * (i % 2)), gummi, ebene)
	_kasten(hand, Vector3(0.024, 0.026, 0.07), Vector3(seite * -0.048, 0.012, -0.022), gummi, ebene)   # Daumen
	# Geteilte Knöchelschalen, Falten und ein vernähter Riemen auf der Manschette.
	for i in 4:
		var x := (i-1.5)*0.018
		var schale := _kasten(hand, Vector3(0.016,0.012,0.037),Vector3(x,0.047,-0.009+absf(x)*0.24),platte,ebene)
		schale.rotation.z = -x*5.2
		_kasten(hand,Vector3(0.013,0.004,0.019),Vector3(x,0.053,-0.004),gummi,ebene)
	for i in 3:
		_kasten(hand,Vector3(0.08,0.007,0.004),Vector3(0,0.044,0.077+i*0.008),gummi,ebene)
	_kasten(hand,Vector3(0.073,0.009,0.023),Vector3(0,0.051,0.052),dunkel,ebene)
	for i in 8:
		_kasten(hand,Vector3(0.005,0.002,0.002),Vector3((i-3.5)*0.008,0.056,0.058),stoff,ebene)
	_kasten(hand, Vector3(0.092, 0.098, 0.03), Vector3(0, 0, 0.052), platte, ebene)              # Manschette
	_kasten(hand, Vector3(0.076, 0.082, 0.5), Vector3(0, 0, 0.315), stoff, ebene)                # Ärmel
	_kasten(hand, Vector3(0.078, 0.03, 0.46), Vector3(0, 0.03, 0.33), dunkel, ebene)             # Naht oben
	# Die Finger bewegen sich gemeinsam. Nur vier Materialflächen pro Hand,
	# die wechselbaren Anzugmodule bleiben eigenständig.
	var teile := {}
	for k: MeshInstance3D in hand.get_children():
		var mat := k.mesh.surface_get_material(0)
		if not teile.has(mat):
			teile[mat] = SurfaceTool.new()
		(teile[mat] as SurfaceTool).append_from(k.mesh,0,k.transform)
		k.free()
	var mesh := ArrayMesh.new()
	for mat: Material in teile:
		var bau: SurfaceTool = teile[mat]
		bau.set_material(mat)
		bau.commit(mesh)
	_handschuhe[links] = mesh
	_handnetz(hand,ebene,mesh)
	return hand


func _handnetz(hand: Node3D, ebene: int, mesh: ArrayMesh) -> void:
	var netz := MeshInstance3D.new()
	netz.mesh = mesh
	netz.layers = ebene
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hand.add_child(netz)


func _kasten(an: Node3D, groesse: Vector3, ort: Vector3, stoff: Material, ebene: int) -> MeshInstance3D:
	var netz := MeshInstance3D.new()
	var form := BoxMesh.new()
	form.size = groesse
	form.material = stoff
	netz.mesh = form
	netz.position = ort
	netz.layers = ebene
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	an.add_child(netz)
	return netz


# --- Anzugmodule am Körper ----------------------------------------------------------------------------------

## Baut die Anbauten neu, wenn sich die Module geändert haben, und lässt Leuchtteile leben.
func _module_pruefen(delta: float) -> void:
	if anzug == null or _module_l == null:
		return
	# Prüfsumme statt Text: läuft in jedem Bild, geändert wird nur beim Kauf oder wenn der Schild trifft
	var stand := hash([anzug.belegt, anzug.schild, anzug.zeichen, anzug.forschung, anzug.implantate, anzug.pulsfarbe, anzug.uhr != "",
		anzug.puls_voll, anzug.mark, anzug.stufen])
	if stand != _module_stand:
		_module_stand = stand
		_module_anbauen()
	_armschild_bewegen(delta)
	if is_instance_valid(_uhr) and _uhr.text!=anzug.uhr:
		_uhr.text = anzug.uhr
	# Spritze: voll, solange der Injektor bereit ist; ab Stufe 2 füllt sie sich mit den Kills wieder
	var ziel := 1.0 if anzug.injektor_bereit else 0.0
	var noetig: int = Anzug.SERUM_KILLS[clampi(anzug.stufe("injektor"), 0, Anzug.AUSBAU_MAX)]
	if not anzug.injektor_bereit and noetig > 0:
		ziel = 0.9 * anzug.injektor_kills / float(noetig)
	_fuellstand = move_toward(_fuellstand, ziel, delta * (2.2 if ziel < _fuellstand else 0.5))
	_pumpen = maxf(_pumpen - delta * 1.6, 0.0)
	if _fuellung:
		var stand_jetzt := clampf(_fuellstand + 0.06 * sin(_pumpen * TAU * 3.0) * _pumpen, 0.02, 1.0)   # nach dem Stich federt der Kolben nach
		_fuellung.scale = Vector3(1, 1, stand_jetzt)
		_fuellung.position.z = SPRITZE_VORN + SPRITZE_HUB * stand_jetzt / 2.0   # leert sich zur Hand hin
		if _kolben and is_instance_valid(_kolben):
			_kolben.position.z = SPRITZE_VORN + SPRITZE_HUB * stand_jetzt
	if _ader_stoff:
		# Kristalladern (Mark V): glimmen schwach, werden mit der Ladung heller, pulsen voll geladen, gleißen in der Überladung
		var ladung := anzug.ueber_ladung
		var puls := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		var hell := 0.35 + 2.2 * ladung + (1.6 * puls if ladung >= 1.0 else 0.0)
		if anzug.ueber_rest > 0.0:
			hell = 5.0 + 2.0 * puls
		_ader_stoff.emission_energy_multiplier = hell
		_ader_stoff.emission = Marks.UEBER_FARBE.lerp(Color.WHITE, 0.5 if anzug.ueber_rest > 0.0 else 0.15 * ladung)
	if _glut_handschuh:
		var ziel_glut := 6.0 if _laedt else 1.2
		_glut_handschuh.emission_energy_multiplier = lerpf(_glut_handschuh.emission_energy_multiplier, ziel_glut, 1.0 - exp(-delta * 10.0))
	if _geber_glut:
		_geber_glut.emission_energy_multiplier = 1.2 + 0.8 * sin(Time.get_ticks_msec() * 0.004)
	if _kuppel_glut:
		# Kuppelgeber: glimmt nach Ladung, strahlt, solange die Kuppel steht oder die Taste gehalten wird
		_kuppel_glut.emission_energy_multiplier = 0.3 + 1.8 * anzug.kuppel_bereit + 6.0 * anzug.kuppel_halten + (5.0 if anzug.kuppel_rest > 0.0 else 0.0)
	if _duesen_glut:
		# Düsen an den Ärmeln: glimmen nach Ladung, flammen beim Schub auf
		_duesen_feuer = maxf(anzug.schub_feuer, 0.45 if anzug.ueber_rest > 0.0 else 0.0)   # Überladung: die Düsen brennen mit
		var ladung := clampf(anzug.schub / maxf(float(anzug.schub_ladungen), 1.0), 0.0, 1.0)
		_duesen_glut.emission_energy_multiplier = 0.5 + 1.6 * ladung + 9.0 * _duesen_feuer
		for f in _duesen_flammen:
			f.visible = _duesen_feuer > 0.05
			f.scale = Vector3(1, 1, _duesen_feuer * randf_range(0.8, 1.2))
	if _blitz > 0.0:
		_blitz = maxf(_blitz - delta * 2.5, 0.0)
		for m in _platten:
			m.emission_energy_multiplier = 3.0 * _blitz + (1.8 if m in _dorne else 0.0)


## Module, die gerade eingebaut sind (zum Prüfen): Namen der Anbauten je Hand.
func anbauten() -> Array[String]:
	var namen: Array[String] = []
	for halter: Node3D in [_module_l, _module_r]:
		if halter:
			for teil in halter.get_children():
				if not namen.has(String(teil.name)):
					namen.append(String(teil.name))
	return namen


func _module_anbauen() -> void:
	for halter: Node3D in [_module_l, _module_r]:
		for teil in halter.get_children():
			halter.remove_child(teil)   # gleich weg: die neuen Teile tragen dieselben Namen
			teil.queue_free()
	_glut_handschuh = null
	_platten.clear()
	_dorne.clear()
	_ader_stoff = null
	_kolben = null
	_fuellung = null
	_zellen.clear()
	_geber_glut = null
	_faecher = null
	_feld = null
	_schildplatten.clear()
	_schildadern.clear()
	_duesen_glut = null
	_duesen_flammen.clear()
	_kuppel_glut = null
	if anzug == null:
		return
	if anzug.schild > 0:
		_schildgeber()
	if anzug.mark >= Marks.SCHILD_AB:
		_armschild()
	if anzug.mark >= 2:
		_schubduesen()
	if anzug.mark >= 4:
		_kuppelgeber()
	if anzug.mark >= 5:
		_kristalladern()
	if anzug.forschung > 0:
		var sockel := _teil(_module_r, "versuchsreihe")
		_kasten(sockel, Vector3(0.104,0.11,0.088),Vector3(0,0,0.12),Stoffe.dunkel(),_ebene)
		for i in anzug.forschung:
			var farbe: Color = [Color("5af2e6"),Color("ff993c"),Color("e7faff")][i]
			_kasten(sockel,Vector3(0.072,0.012,0.009),Vector3(0,0.061,0.096+i*0.024),Stoffe.leucht(farbe,1.7),_ebene)
	if not anzug.zeichen.is_empty():
		_meisterzeichen()
	if anzug.uhr!="":
		_armuhr()
	if anzug.belegt.is_empty():
		return
	var stahl := Werkstoffe.stoff("platte", Color(0.2, 0.21, 0.22), DICHTE, 0.6, 0.6)
	var dunkel := Werkstoffe.stoff("gummi", Color(0.06, 0.065, 0.07), DICHTE)
	for id: String in anzug.belegt:
		var farbe: Color = Anzug.FARBEN.get(id, Color.WHITE)
		match id:
			"panzerplatte":   # Schienen auf beiden Unterarmen, Warnstreifen und Nieten
				for halter: Node3D in [_module_l, _module_r]:
					var teil := _teil(halter, id)
					var platte := Werkstoffe.stoff("platte", Color(0.3, 0.31, 0.32), DICHTE, 0.7, 0.4).duplicate() as StandardMaterial3D
					platte.emission_enabled = true
					platte.emission = farbe
					platte.emission_energy_multiplier = 0.0
					_platten.append(platte)
					_kasten(teil, Vector3(0.094, 0.02, 0.22), Vector3(0, 0.05, 0.21), platte, _ebene)
					_kasten(teil, Vector3(0.096, 0.022, 0.016), Vector3(0, 0.052, 0.105), Stoffe.farbe(Color(0.85, 0.62, 0.1), 0.6, false), _ebene)
					_kasten(teil, Vector3(0.096, 0.022, 0.016), Vector3(0, 0.052, 0.315), Stoffe.farbe(Color(0.85, 0.62, 0.1), 0.6, false), _ebene)
					for x in [-0.036, 0.036]:
						for z in [0.14, 0.28]:
							_kasten(teil, Vector3(0.01, 0.008, 0.01), Vector3(x, 0.062, z), stahl, _ebene)
					# auf dem Handrücken: je Stufe mehr (Platte, Fingerschalen und Schuppe, Kristalldorne)
					var panzer := anzug.stufe(id)
					var links := halter == _module_l
					_modell(teil, "arm_handplatte", {}, links)
					if panzer >= 2:
						_modell(teil, "arm_handplatte2", {}, links)
						_kasten(teil, Vector3(0.012, 0.006, 0.17), Vector3(0, 0.063, 0.21), Stoffe.leucht(Anzug.AUSBAU_FARBE, 1.4), _ebene)
					if panzer >= 3:
						var dorn := Stoffe.leucht(Anzug.AUSBAU_FARBE, 1.8)
						_platten.append(dorn)
						_dorne.append(dorn)
						_modell(teil, "arm_handplatte3", {"leucht-ader": dorn}, links)
			"handschuh":   # Ladeclips am linken Unterarm, Leuchtstreifen über den Knöcheln
				var teil := _teil(_module_l, id)
				_glut_handschuh = Stoffe.leucht(farbe, 1.2)
				_kasten(teil, Vector3(0.05, 0.008, 0.012), Vector3(0, 0.058, -0.004), _glut_handschuh, _ebene)
				_kasten(teil, Vector3(0.088, 0.094, 0.016), Vector3(0, 0, 0.185), dunkel, _ebene)
				for z in [0.165, 0.205]:
					_kasten(teil, Vector3(0.022, 0.05, 0.03), Vector3(0.05, -0.005, z), stahl, _ebene)
					_kasten(teil, Vector3(0.024, 0.006, 0.032), Vector3(0.05, 0.022, z), Stoffe.farbe(Color(0.6, 0.1, 0.06), 0.6, false), _ebene)
			"leisesohlen":   # Dämpfpolster an den Fingern
				for halter: Node3D in [_module_l, _module_r]:
					var teil := _teil(halter, id)
					_kasten(teil, Vector3(0.074, 0.012, 0.03), Vector3(0, -0.07, -0.03), Stoffe.farbe(Color(0.3, 0.36, 0.42), 0.95, false), _ebene)
					_kasten(teil, Vector3(0.03, 0.006, 0.006), Vector3(0, -0.077, -0.03), Stoffe.leucht(farbe, 0.8), _ebene)
			"injektor":   # Spritze auf dem linken Unterarm: Füllung leuchtet, der Kolben steht am Füllstand und pumpt beim Stich
				var teil := _teil(_module_l, id)
				var serum := anzug.stufe(id)
				if serum >= 3:
					farbe = Anzug.SERUM_FARBE
				_modell(teil, "arm_spritze")
				_fuellung = _kasten(teil, Vector3(0.024, 0.024, SPRITZE_HUB), Vector3(0, 0.066, SPRITZE_VORN + SPRITZE_HUB / 2.0), Stoffe.leucht(farbe, 2.5), _ebene)
				_kolben = _modell(teil, "arm_spritze_kolben")
				if _kolben:
					_kolben.position = Vector3(0, 0.066, SPRITZE_VORN + SPRITZE_HUB)
				if serum >= 2:   # Doppelinjektor: Vorratsampulle daneben; Kampfserum: violett mit Druckring
					_kasten(teil, Vector3(0.016, 0.016, 0.09), Vector3(0.03, 0.056, 0.3), Stoffe.leucht(farbe, 1.6), _ebene)
					_kasten(teil, Vector3(0.02, 0.02, 0.01), Vector3(0.03, 0.056, 0.25), stahl, _ebene)
					_kasten(teil, Vector3(0.02, 0.02, 0.01), Vector3(0.03, 0.056, 0.35), stahl, _ebene)
					if serum >= 3:
						_kasten(teil, Vector3(0.044, 0.044, 0.006), Vector3(0, 0.066, 0.3), Stoffe.leucht(farbe, 2.2), _ebene)
				_fuellstand = 1.0 if anzug.injektor_bereit else 0.0
			"rueckenhalfter":   # Riemen des Halfters über dem rechten Ärmel
				var teil := _teil(_module_r, id)
				_kasten(teil, Vector3(0.086, 0.092, 0.034), Vector3(0, 0, 0.47), Stoffe.farbe(Color(0.3, 0.17, 0.08), 0.7, false), _ebene)
				_kasten(teil, Vector3(0.032, 0.01, 0.026), Vector3(0, 0.05, 0.47), stahl, _ebene)
	# Armbandrechner am linken Handgelenk: ein Leuchtpunkt je Modul in seiner Farbe
	var rechner := _teil(_module_l, "rechner")
	_kasten(rechner, Vector3(0.012, 0.05, 0.05), Vector3(-0.046, 0.0, 0.11), dunkel, _ebene)
	for i in anzug.belegt.size():
		var f: Color = Anzug.FARBEN.get(anzug.belegt[i], Color.WHITE)
		var punkt := _kasten(rechner, Vector3(0.004, 0.009, 0.009), Vector3(-0.059, 0.016 - (i % 3) * 0.015, 0.098 + (i / 3) * 0.022),
			Stoffe.leucht(f, 2.5), _ebene)
		punkt.name = "punkt_%s" % anzug.belegt[i]
		# Ausbau am Rechner: je Stufe über 1 ein Kristallpunkt daneben
		for n in anzug.stufe(anzug.belegt[i]) - 1:
			_kasten(rechner, Vector3(0.004, 0.005, 0.004), punkt.position + Vector3(0, 0, -0.008 - n * 0.006), Stoffe.leucht(Anzug.AUSBAU_FARBE, 3.0), _ebene)


## Armschild (ab Mark II): Nabe außen am linken Ärmel, daran ein Fächer aus Platten (Blender: arm_schildnabe,
## arm_schildplatte), dazwischen das Kristallfeld. Zu liegen die Platten gestapelt längs am Ärmel.
func _armschild() -> void:
	var teil := _teil(_module_l, "armschild")
	_faecher = Node3D.new()
	_faecher.position = SCHILD_NABE
	_faecher.rotation.z = PI / 2.0   # Achse der Nabe nach außen (−x der linken Hand)
	teil.add_child(_faecher)
	_linse = Stoffe.leucht(Marks.SCHILD_FARBE, 1.2)
	var leiter := Stoffe.leucht(Marks.SCHILD_FARBE, 0.8)
	var nabe := Requisit.teil("arm_schildnabe", {"leucht-linse": _linse, "leucht-feld": leiter}, _ebene)
	if nabe:
		nabe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_faecher.add_child(nabe)
	for i in SCHILD_PLATTEN:
		var ader := Stoffe.leucht(Marks.SCHILD_FARBE, 0.0)
		_schildadern.append(ader)
		var platte := Requisit.teil("arm_schildplatte", {"leucht-feld": ader}, _ebene)
		if platte == null:
			continue
		platte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		platte.position.y = 0.034 + i * 0.0035
		_faecher.add_child(platte)
		_schildplatten.append(platte)
	# Kristallfeld: ein Fächer aus Dreiecken über den Platten (UV: Winkel, Abstand)
	var bau := SurfaceTool.new()
	bau.begin(Mesh.PRIMITIVE_TRIANGLES)
	var schritte := 28
	var von := deg_to_rad(90.0 - SCHILD_BOGEN / 2.0 - 12.0)
	var bis := deg_to_rad(90.0 + SCHILD_BOGEN / 2.0 + 12.0)
	for s in schritte:
		var a := float(s) / schritte
		var b := float(s + 1) / schritte
		var wa := lerpf(von, bis, a)
		var wb := lerpf(von, bis, b)
		# Winkel wie bei den Platten: von +z (Ellbogen) über die Mitte zur Faust
		bau.set_uv(Vector2((a + b) / 2.0, 0.0))
		bau.add_vertex(Vector3.ZERO)
		bau.set_uv(Vector2(a, 1.0))
		bau.add_vertex(Vector3(sin(wa), 0, cos(wa)) * SCHILD_FELD)
		bau.set_uv(Vector2(b, 1.0))
		bau.add_vertex(Vector3(sin(wb), 0, cos(wb)) * SCHILD_FELD)
	_feldstoff = ShaderMaterial.new()
	_feldstoff.shader = preload("res://spieler/armfeld.gdshader")
	_feldstoff.set_shader_parameter("farbe", Vector3(Marks.SCHILD_FARBE.r, Marks.SCHILD_FARBE.g, Marks.SCHILD_FARBE.b))
	_feldstoff.set_shader_parameter("platten", float(SCHILD_PLATTEN))
	_feldstoff.render_priority = 2
	_feld = MeshInstance3D.new()
	_feld.mesh = bau.commit()
	_feld.material_override = _feldstoff
	_feld.position.y = 0.062
	_feld.layers = _ebene
	_feld.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_feld.visible = false
	_faecher.add_child(_feld)


## Jedes Bild: Platten fächern nacheinander auf (Anzug.block), das Feld baut sich von der Nabe her auf, Adern und
## Linse glühen mit der Energie; Platten mit einer Ladung des Prallschilds leuchten hell.
func _armschild_bewegen(delta: float) -> void:
	if _faecher == null or not is_instance_valid(_faecher) or anzug == null:
		return
	_block_treffer = maxf(_block_treffer - delta * 4.0, 0.0)
	_block_perfekt = maxf(_block_perfekt - delta * 2.5, 0.0)
	var auf := anzug.block
	var energie := anzug.block_energie / Marks.SCHILD_ENERGIE
	var n := _schildplatten.size()
	for i in n:
		# die mittlere Platte zuerst, die äußeren zuletzt; jede schnappt mit leichtem Überschwingen ein
		var rang := absf(i - (n - 1) / 2.0) / maxf((n - 1) / 2.0, 1.0)
		var t := clampf((auf - rang * 0.35) / 0.65, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - t, 3.0) + sin(t * PI) * 0.06
		var winkel := deg_to_rad(90.0 - SCHILD_BOGEN / 2.0 + SCHILD_BOGEN * i / maxf(n - 1, 1))
		_schildplatten[i].rotation.y = winkel * e
		var ladung := anzug.schild > 0 and absi(i - (n - 1) / 2) <= (anzug.schild - 1)
		var glut := (0.25 + 0.9 * energie) * auf + (1.3 if ladung else 0.0) * (0.35 + 0.65 * auf) + _block_treffer * 2.0 + _block_perfekt * 4.0
		var ader := _schildadern[i]
		ader.emission_energy_multiplier = glut
		ader.albedo_color = Anzug.SCHILD_FARBE if ladung else Marks.SCHILD_FARBE
		ader.emission = ader.albedo_color
	if _linse:
		var gesperrt := anzug.block_gesperrt > 0.0
		var farbe := Color(1.0, 0.3, 0.15) if gesperrt else Marks.SCHILD_FARBE
		_linse.albedo_color = farbe
		_linse.emission = farbe
		_linse.emission_energy_multiplier = (1.5 + 1.5 * signf(sin(Time.get_ticks_msec() * 0.03))) if gesperrt else 0.6 + 2.4 * energie
	if _feld:
		_feld.visible = auf > 0.05
		_feldstoff.set_shader_parameter("auf", smoothstep(0.35, 1.0, auf))
		_feldstoff.set_shader_parameter("energie", energie)
		_feldstoff.set_shader_parameter("treffer", _block_treffer)
		_feldstoff.set_shader_parameter("perfekt", _block_perfekt)
	# leer: Funken an der Nabe, solange er gesperrt ist
	if anzug.block_gesperrt > 0.0 and is_inside_tree():
		_block_funken -= delta
		if _block_funken <= 0.0:
			_block_funken = randf_range(0.12, 0.4)
			var funke := _kasten(_faecher, Vector3(0.006, 0.006, 0.03), Vector3(randf_range(-0.03, 0.03), 0.06, randf_range(-0.03, 0.03)),
				Stoffe.leucht(Color(1.0, 0.75, 0.3), 5.0), _ebene)
			funke.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
			var flug := funke.create_tween().set_parallel()
			flug.tween_property(funke, "position", funke.position + Vector3(randf_range(-0.12, 0.12), randf_range(0.05, 0.16), randf_range(-0.12, 0.12)), 0.25)
			flug.tween_property(funke, "scale", Vector3.ONE * 0.1, 0.25)
			flug.chain().tween_callback(funke.queue_free)


func _geblockt(perfekt: bool, _von: Vector3) -> void:
	if perfekt:
		_block_perfekt = 1.0
	else:
		_block_treffer = 1.0


## Kristalladern (Mark V): aus beiden Handrücken wächst eine Ader den Ärmel hinauf (Blender: arm_kristallader).
func _kristalladern() -> void:
	_ader_stoff = Stoffe.leucht(Marks.UEBER_FARBE, 0.4)
	for halter: Node3D in [_module_l, _module_r]:
		_modell(_teil(halter, "kristallader"), "arm_kristallader", {"leucht-ader": _ader_stoff}, halter == _module_l)


## Kuppelgeber (Mark IV): auf dem rechten Handrücken ein flacher Sockel mit Feldlinse und drei Abstrahlrippen.
func _kuppelgeber() -> void:
	var teil := _teil(_module_r, "kuppelgeber")
	var gehaeuse := Werkstoffe.stoff("platte", Color(0.16, 0.18, 0.2), DICHTE, 0.6, 0.5)
	var kupfer := Stoffe.metall(Color(0.6, 0.36, 0.2), 0.4, 0.9, false)
	_kuppel_glut = Stoffe.leucht(Schildkuppel.FARBE, 1.5)
	_kasten(teil, Vector3(0.06, 0.016, 0.07), Vector3(-0.004, 0.058, 0.07), gehaeuse, _ebene)
	_kasten(teil, Vector3(0.034, 0.012, 0.034), Vector3(-0.004, 0.07, 0.07), kupfer, _ebene)
	_kasten(teil, Vector3(0.022, 0.006, 0.022), Vector3(-0.004, 0.078, 0.07), _kuppel_glut, _ebene)
	for z in [0.045, 0.07, 0.095]:
		_kasten(teil, Vector3(0.004, 0.012, 0.012), Vector3(-0.038, 0.062, z), _kuppel_glut, _ebene)


## Schubdüsen (Mark II): an der Außenseite beider Unterarme eine Düsengondel mit Kühlrippen, Brennkammer-Fenster und
## einer Düse, die nach hinten zeigt. Das Fenster glimmt nach Ladung; beim Schub schlägt eine blaue Flamme heraus.
func _schubduesen() -> void:
	var stahl := Werkstoffe.stoff("platte", Color(0.17, 0.18, 0.2), DICHTE, 0.75, 0.38)
	var dunkel := Werkstoffe.stoff("gummi", Color(0.05, 0.055, 0.06), DICHTE)
	var kupfer := Stoffe.metall(Color(0.6, 0.36, 0.2), 0.4, 0.9, false)
	_duesen_glut = Stoffe.leucht(Marks.FARBE, 1.5)
	var flamme := StandardMaterial3D.new()
	flamme.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flamme.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flamme.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flamme.albedo_color = Color(Marks.FARBE.lerp(Color(0.2, 0.5, 1.0), 0.4), 0.7)
	for halter: Node3D in [_module_l, _module_r]:
		var s := -1.0 if halter == _module_l else 1.0
		var teil := _teil(halter, "schubduese")
		# oben auf der Außenkante des Unterarms: so sieht man sie über Kimme und Korn hinweg (Blender: arm_duese)
		var x := s * 0.058
		var y := 0.034
		_modell(teil, "arm_duese", {"leucht-glut": _duesen_glut}, s < 0.0)
		var f := _kasten(teil, Vector3(0.024, 0.032, 0.26), Vector3(x, y, 0.325), flamme, _ebene)
		f.visible = false
		_duesen_flammen.append(f)


## Schildgeber auf dem linken Handrücken: flaches Gehäuse über Manschette und Unterarm, vorn eine Feldlinse, oben eine
## Zelle je Ladung (leuchten, solange sie voll sind), seitlich ein Leuchtband, das im Takt des Schirms atmet.
func _schildgeber() -> void:
	var teil := _teil(_module_l, "schild")
	var gehaeuse := Werkstoffe.stoff("platte", Color(0.16, 0.18, 0.2), DICHTE, 0.6, 0.5)
	var dunkel := Werkstoffe.stoff("gummi", Color(0.05, 0.055, 0.06), DICHTE)
	_geber_glut = Stoffe.leucht(Anzug.SCHILD_FARBE, 1.6)
	_kasten(teil, Vector3(0.07, 0.022, 0.13), Vector3(0, 0.058, 0.12), gehaeuse, _ebene)
	_kasten(teil, Vector3(0.06, 0.01, 0.11), Vector3(0, 0.072, 0.12), dunkel, _ebene)
	_kasten(teil, Vector3(0.044, 0.016, 0.02), Vector3(0, 0.06, 0.045), gehaeuse, _ebene)
	_kasten(teil, Vector3(0.032, 0.008, 0.006), Vector3(0, 0.062, 0.034), _geber_glut, _ebene)
	for s in [-1.0, 1.0]:
		_kasten(teil, Vector3(0.004, 0.008, 0.1), Vector3(s * 0.037, 0.058, 0.12), _geber_glut, _ebene)
	for i in Anzug.SCHILD_LADUNGEN:
		var voll := i < anzug.schild
		var m := Stoffe.leucht(Anzug.SCHILD_FARBE if voll else Color(0.05, 0.08, 0.1), 2.6 if voll else 0.0)
		_zellen.append(m)
		_kasten(teil, Vector3(0.036, 0.008, 0.022), Vector3(0, 0.079, 0.08 + i * 0.03), m, _ebene)


## Meisterstücke der Schicht: eine Ledermanschette um den linken Ärmel (hinter den Modulen, zum Ellbogen hin), darauf je Stück ein Kristall in Messing
## gefasst, der in der Farbe seines Zweigs glüht (zwei Reihen zu sechs).
func _meisterzeichen() -> void:
	var teil := _teil(_module_l, "meister")
	var leder := Stoffe.farbe(Color(0.16, 0.09, 0.05), 0.7, false)
	var messing := Stoffe.farbe(Color(0.72, 0.54, 0.24), 0.45, false)
	_kasten(teil, Vector3(0.096, 0.1, 0.1), Vector3(0, 0, 0.19), leder, _ebene)
	for z in [0.138, 0.242]:
		_kasten(teil, Vector3(0.1, 0.104, 0.008), Vector3(0, 0, z), messing, _ebene)
	# oben auf der Manschette: vier Reihen zu drei; liegen dort schon Module, sitzen sie auf einer Messingplatte darüber
	var oben := 0.051
	for id in ["panzerplatte", "injektor"]:
		if anzug.belegt.has(id):
			oben = 0.074
	if anzug.schild > 0:
		oben = maxf(oben, 0.08)
	if oben > 0.06:
		_kasten(teil, Vector3(0.09, 0.006, 0.1), Vector3(0, oben, 0.19), messing, _ebene)
	for i in mini(anzug.zeichen.size(), 12):
		var x := -0.028 + (i % 3) * 0.028
		var z := 0.156 + int(i / 3.0) * 0.023
		_kasten(teil, Vector3(0.02, 0.006, 0.018), Vector3(x, oben + 0.004, z), messing, _ebene)
		_kasten(teil, Vector3(0.011, 0.01, 0.011), Vector3(x, oben + 0.009, z), Stoffe.leucht(anzug.zeichen[i], 2.4), _ebene)


## Hängt ein Blender-Teil (blender/bunker/anzugarm.py, gebaut für die rechte Hand) an: links gespiegelt.
func _modell(an: Node3D, name: String, farben := {}, spiegeln := false) -> MeshInstance3D:
	var netz := Requisit.teil(name, farben, _ebene)
	if netz == null:
		return null
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if spiegeln:
		netz.scale.x = -1.0
	an.add_child(netz)
	return netz


func _teil(halter: Node3D, id: String) -> Node3D:
	var teil := Node3D.new()
	teil.name = id
	halter.add_child(teil)
	return teil


## Die Panzerplatte hat einen Schlag abgefangen: die Schienen glühen kurz auf.
func _platte_blitzt() -> void:
	_blitz = 1.0


## Kopflampe geschaltet: die linke Hand greift an den Helm.
func _zum_helm() -> void:
	_griff = 0.0


## Der Prallschild ist zerbrochen: am Schildgeber (der gleich verschwindet) sprühen Funken.
func _geber_bricht(_von: Vector3) -> void:
	if _links and _links.is_inside_tree():
		Effekte.funken(_links, _links.global_transform * Vector3(0, 0.07, 0.1), _links.global_basis.y)


## Der Injektor hat gespritzt: die Kartusche leert sich sichtbar (Füllung folgt anzug.injektor_bereit).
func _spritzt() -> void:
	_blitz = maxf(_blitz, 0.5)
	_pumpen = 1.0


func _armuhr() -> void:
	var basis := _teil(_module_l,"chronometer")
	var stahl := Stoffe.metall(Color("40484a"),0.48,0.68, false)
	_kasten(basis,Vector3(0.108,0.108,0.071),Vector3(0,0,0.183),stahl,_ebene)
	_kasten(basis,Vector3(0.077,0.012,0.055),Vector3(0,0.058,0.183),Stoffe.dunkel(),_ebene)
	_uhr = Label3D.new()
	_uhr.layers = _ebene
	_uhr.position = Vector3(0,0.065,0.181)
	_uhr.rotation.x = -PI/2
	_uhr.font_size = 40
	_uhr.pixel_size = 0.00047
	_uhr.outline_size = 0
	_uhr.modulate = anzug.pulsfarbe.lightened(0.35)
	_uhr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	basis.add_child(_uhr)
	_kasten(basis,Vector3(0.066,0.003,0.004),Vector3(0,0.065,0.206),Stoffe.leucht(anzug.pulsfarbe,2.4 if anzug.puls_voll else 0.55),_ebene)
	for i in anzug.implantate.size():
		var f := anzug.implantate[i]
		_kasten(basis,Vector3(0.014,0.005,0.005),Vector3((i-1)*0.02,0.065,0.161),Stoffe.leucht(f,1.8),_ebene)
