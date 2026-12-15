class_name Boersenbau
extends Zechenbau
## Die Tiefe Börse: Bajos Schwarzmarkt im alten Wetterschacht über der Hängebank, eine Halle von 25 × 20 m (Raum
## „markt“, nur mit dem Lastenaufzug erreichbar). Aufgerufen von Nebenraeume._markt; Zahlen und Regeln in Boerse.
##
## Aufteilung (Norden = Tor zur Hängebank):
##   Norden   Rolltor mit Tor-Uhr, links und rechts die beiden Ausgänge, Schlüsselautomat, Pfandhaus, Munition, R&D
##   Mitte    die Grube (Käfig) unter dem Wetterschacht, zwei Tribünen, Wettstand
##   Osten    der Stuhl (Implantate, Medizin), drei Buden aus Grubenwagen: Ware, Bajo (Handel), Aufträge
##   Westen   Tresortür zum Pokerraum, Spieltisch, Platz für die Übertaktung, Kontrabande, Nachtvertrag
##   Süden    Kopfgeld-Tafel, Platz für Wechselstube und Bar
## Die Halle hängt nicht am Netz des Bunkers: Lichterketten, Budenlampen und der Schein aus dem Schacht brennen immer.

const KAEFIG := Vector3(0, 0, 0.8)          ## Mitte der Grube, von der Hallenmitte aus
const KAEFIG_RADIUS := 3.6                  ## wie in blender/bunker/boerse.py
const ANKUNFT := Vector3(0, 0.1, -8.0)      ## hier setzt der Lastenaufzug ab
const BUDEN_X := 10.4
## Kennung der Seite im Klub, z ab Hallenmitte, Schild, Farbe der Markise
const BUDEN := [["waren", -2.6, "WARE", Color(0.5, 0.12, 0.08)], ["bajo", 1.6, "BAJO", Color(0.08, 0.3, 0.27)],
	["jobs", 5.8, "AUFTRÄGE", Color(0.45, 0.32, 0.07)]]
const STUHL := Vector3(10.0, 0, -6.9)
const SPIELTISCH := Vector3(-9.4, 0, -3.4)
const GLUEHEN := Color(1.0, 0.74, 0.42)
const BUNT := [Color(1.0, 0.3, 0.2), Color(0.25, 0.9, 0.8), Color(1.0, 0.82, 0.3)]
const VIOLETT := Color(0.7, 0.45, 1.0)
const KREIDE := Color(0.9, 0.9, 0.84, 0.92)

var nr: Nebenraeume            ## nur während bauen()
var m: Vector3                 ## Hallenmitte am Boden
var uhr: Toruhr
var buden := {}                ## Kennung → Kaufpunkt
var stuhl: Kaufpunkt
var kopfgeld: Kaufpunkt
var heilung: Kaufpunkt
var wetttafel: Label3D
var werk: Boersenwerk          ## Wechselstube, Bar, Presse, Kopfgeld je Welle (nur im Wellenmodus)
var wechsel: Kaufpunkt
var drinks := {}               ## Kennung → Kaufpunkt
var presse: Kaufpunkt
var kurstafel: Label3D
var steckbrief: Label3D
var _stempel: Node3D
var kampf: Grubenkampf         ## die Kämpfe in der Grube (nur im Wellenmodus)
var wetten: Array[Kaufpunkt] = []   ## Rot, Blau
var glocke: Kaufpunkt


func bauen(n: Nebenraeume) -> void:
	nr = n
	_in("markt")
	m = _mitte()
	_schacht()
	_tor()
	_grube()
	_buden()
	_stuhl()
	if Steuerung.modus == Steuerung.WELLEN:
		werk = Boersenwerk.new().einrichten(bunker)
		bunker.add_child(werk)
	_kopfgeld()
	_wechselstube()
	_bar()
	_presse()
	_tresor()
	_ketten()
	nr = null   # nur für den Bau: Nebenraeume hält die Börse, nicht umgekehrt (sonst bleibt beides im Speicher)


func _punkt(ort: Vector3, text: String, preis := 0, weite := 2.4) -> Kaufpunkt:
	var k := nr._punkt(ort, text, preis)
	k.reichweite = weite
	return k


## Hülle des Wetterschachts: Lisenen, Binder, in der Decke über der Grube der alte Schacht mit dem Lüfterrad, durch
## das kaltes Licht fällt (die einzige Schattenlampe der Halle).
func _schacht() -> void:
	var beton := Stoffe.schalbeton(Color(0.25, 0.24, 0.23))
	for s: String in ["w", "o"]:
		_lisenen(s, beton, 4.9, 0.7, 0.22)
	_binder(4.9, 0.9)
	var h: float = _raum.hoehe
	var oben := m + KAEFIG + Vector3(0, h, 0)
	for kragen: Array in [[3.35, 0.25, _dunkel], [3.05, 0.27, Stoffe.leucht(Color(0.62, 0.78, 1.0), 1.5)]]:
		bau.zylinder(oben - Vector3(0, float(kragen[1]), 0), float(kragen[0]), 0.5, kragen[2], Vector3.UP, false, 32).cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rad := _dreher("hauptluefter_rotor", Transform3D(Basis(Vector3.RIGHT, PI / 2.0), oben - Vector3(0, 1.3, 0)), Vector3(0, 0, 1),
			0.5, {}, false)
	rad.scale = Vector3.ONE * 1.2
	_staebe([[oben + Vector3(-3.3, -1.3, 0), oben + Vector3(3.3, -1.3, 0)], [oben + Vector3(0, -1.3, -3.3), oben + Vector3(0, -1.3, 3.3)]],
			0.07, _stahl, 6)
	_strahler(oben - Vector3(0, 1.9, 0), m + KAEFIG, 14.0, 40.0, Color(0.66, 0.8, 1.0), false)
	for x: float in [-6.5, 6.5]:
		for z: float in [-5.0, 5.5]:
			_schein(m + Vector3(x, 4.6, z), GLUEHEN, 3.0, 14.0)
	for p: Vector3 in [Vector3(-3.5, 0, -6.0), Vector3(5.5, 0, 6.5), Vector3(-7.0, 0, 6.0), Vector3(3.0, 0, -7.5)]:
		_fleck(m + p + Vector3(0, 0.012, 0), Vector2(2.4, 1.6), p.x * 31.0)


## Nordwand: das Rolltor, durch das der Lastenaufzug hereinfährt, darüber die Tor-Uhr.
func _tor() -> void:
	var wand := _wand("n", _r.size.x / 2.0)
	nr.rolltor = bau.block(wand + Vector3(0, 1.32, 0), Vector3(2.16, 2.64, 0.11), Stoffe.wellblech(Color("354142")), false)
	bau.kollision(nr.rolltor.transform, Vector3(2.16, 2.64, 0.11))
	bau.block(wand + Vector3(0, 3.0, 0.06), Vector3(2.9, 0.7, 0.3), _stahl, false)
	for s: float in [-1.0, 1.0]:
		bau.block(wand + Vector3(s * 1.28, 1.5, 0.06), Vector3(0.34, 3.0, 0.3), _stahl, false)
		bau.block(wand + Vector3(s * 1.28, 1.2, 0.22), Vector3(0.2, 2.4, 0.02), Stoffe.warnstreifen(), false, 0.0, false)
		for i in 4:
			bau.block(wand + Vector3(s * 1.2, 0.012, 0.5 + i * 0.6), Vector3(0.09, 0.016, 0.4), Stoffe.warnstreifen(), false, 0.0, false)
	# Stollen des Lastenaufzugs: vom Schachttor in der Hängebank unter dem Wetterkanal hindurch bis zum Rolltor
	var lang := wand.z - float(BunkerPlan.raum("haengebank").rechteck.end.y)
	var mitte := wand + Vector3(0, 0, -lang / 2.0)
	var klinker := Stoffe.ziegel(Color(0.16, 0.08, 0.06))
	bau.block(mitte + Vector3(0, -0.07, 0), Vector3(2.6, 0.14, lang), Stoffe.riffelblech(Color(0.15, 0.16, 0.16)), false, 0.0, false)
	bau.block(mitte + Vector3(0, 2.92, 0), Vector3(2.6, 0.14, lang), klinker, false, 0.0, false)
	for s: float in [-1.0, 1.0]:
		bau.block(mitte + Vector3(s * 1.3, 1.42, 0), Vector3(0.14, 2.98, lang), klinker, false, 0.0, false)
		for i in 3:
			bau.block(mitte + Vector3(s * 1.2, 2.3, (i - 1) * lang / 3.0), Vector3(0.05, 0.1, 0.34), Stoffe.leucht(Color(1.0, 0.45, 0.15), 1.6), false, 0.0, false)
	_schein(mitte + Vector3(0, 2.2, 0), Color(1.0, 0.45, 0.15), 1.6, 5.5)
	uhr = Toruhr.new().bauen(bunker, bau.ebene)
	bunker.add_child(uhr)
	uhr.position = wand + Vector3(0, 4.35, 0.02)
	_schild("DAS TOR HÄLT", wand + Vector3(0, 5.72, 0.03), Vector3.BACK, 0.0036, Color(0.9, 0.84, 0.66, 0.9), "schablone")
	_schein(wand + Vector3(0, 3.3, 1.6), Color(1.0, 0.5, 0.22), 2.4, 7.5)


## Die Grube: Käfig unter dem Schacht (rundum fest), zwei Tribünen, der Wettstand mit Quotentafel, zwei Wetten und Glocke
## (Grubenkampf).
func _grube() -> void:
	var c := m + KAEFIG
	_req("boerse_kaefig", c, 0.0, {}, false)
	for i in 16:
		var a := TAU * i / 16.0
		var p := c + Vector3(cos(a), 0, -sin(a)) * KAEFIG_RADIUS
		bau.kollision(Transform3D(Basis(Vector3.UP, a + PI / 2.0), p + Vector3(0, 1.85, 0)), Vector3(1.5, 3.7, 0.34))
	_schein(c + Vector3(0, 3.6, 0), Color(1.0, 0.86, 0.7), 4.0, 8.0)
	for i in 4:
		_schein(c + Basis(Vector3.UP, TAU * i / 4.0) * Vector3(5.3, 3.0, 0), GLUEHEN, 2.6, 7.5)
	for winkel: float in [45.0, 135.0]:
		var ort := c - Basis(Vector3.UP, deg_to_rad(winkel)) * Vector3(0, 0, 6.5)
		_req("boerse_tribuene", ort, winkel)
	var stand := c + Vector3(4.0, 0, -4.0)
	_req("boerse_wettstand", stand, 160.0, {}, true, Vector3.ONE, AABB(Vector3(-0.86, 0, -0.45), Vector3(1.72, 1.1, 0.82)))
	var vorn := Basis(Vector3.UP, deg_to_rad(160.0)) * Vector3.BACK
	wetttafel = _schild("DIE GRUBE\nRUHETAG", _bei(stand, 160.0, Vector3(0, 2.25, -0.335)), vorn, 0.0042, KREIDE, "kreide")
	_schein(_bei(stand, 160.0, Vector3(0, 2.6, 0.9)), GLUEHEN, 2.0, 5.0)
	if Steuerung.modus != Steuerung.WELLEN:
		return
	wetttafel.font_size = 64
	kampf = Grubenkampf.new().einrichten(bunker, wetttafel)
	bunker.add_child(kampf)
	kampf.position = c + Vector3(0, 0.12, 0)
	for i in 2:
		var k := _punkt(_bei(stand, 160.0, Vector3(-0.55 + i * 0.5, 1.2, 0.55)), "", 0, 1.9)
		k.pruefung = func(_sp: Spieler) -> String:
			k.text = Sprache.t("%d Kristalle auf %s setzen · %s ×%s") % [Boerse.GRUBE_SCHRITT, Sprache.t(Grubenkampf.ECKEN[i]), kampf.name_von(i),
					Boerse.quotentext(kampf.chance_von(i))]
			return kampf.wett_hindernis(i)
		k.benutzt.connect(func(_sp: Spieler): kampf.setzen(i))
		wetten.append(k)
	glocke = _punkt(_bei(stand, 160.0, Vector3(0.6, 1.25, 0.55)), Sprache.t("Glocke läuten · der Kampf beginnt"), 0, 1.9)
	glocke.pruefung = func(_sp: Spieler) -> String:
		return "" if kampf.zustand == Grubenkampf.WETTEN else (Sprache.t("Der Kampf läuft") if kampf.zustand == Grubenkampf.KAMPF else Sprache.t("Nächste Welle wieder"))
	glocke.benutzt.connect(func(_sp: Spieler): kampf.laeuten())


## Drei Buden aus aufgeschnittenen Grubenwagen an der Ostwand: Ware, Bajo selbst (Handel, Tausch, Hinterzimmer),
## Aufträge. Jede öffnet ihre Seite im Klub (markt/klub.gd).
func _buden() -> void:
	var handel := Steuerung.modus == Steuerung.WELLEN
	for e: Array in BUDEN:
		var ort := m + Vector3(BUDEN_X, 0, float(e[1]))
		_req("boerse_bude", ort, -90.0, {"stoff-markise": e[3]}, true, Vector3.ONE, AABB(Vector3(-1.5, 0, -0.72), Vector3(3.0, 1.25, 1.44)))
		_schild(str(e[2]), _bei(ort, -90.0, Vector3(0, 3.0, -0.57)), Vector3.LEFT, 0.0036, Color(0.92, 0.8, 0.5, 0.95), "hand")
		_schein(_bei(ort, -90.0, Vector3(0.4, 2.0, 0.6)), GLUEHEN, 2.8, 6.5)
		if not handel:
			continue
		var kennung := str(e[0])
		var titel: String = {"waren": "Bajos Ware", "bajo": "Bajo · Handel und Aufträge", "jobs": "Bajos Aufträge"}[kennung]
		var k := _punkt(_bei(ort, -90.0, Vector3(0, 1.5, 0.35)), Sprache.t(titel), 0, 2.3)
		k.benutzt.connect(func(sp: Spieler): bunker.klub.betreten(sp, kennung))
		buden[kennung] = k
	if not handel:
		return
	var mitte := m + Vector3(BUDEN_X, 0, float(BUDEN[1][1]))
	nr.tresen = buden.bajo
	var bajo := preload("res://assets/bunker/bajo.glb").instantiate() as Node3D
	bunker.add_child(bajo)
	bajo.position = mitte + Vector3(1.15, 0, 0)
	bajo.rotation.y = -PI / 2.0
	for teil in bajo.find_children("*", "MeshInstance3D", true, false):
		teil.layers = bau.ebene
	_radio(_bei(mitte, -90.0, Vector3(-0.35, 1.21, -0.12)), -90.0)
	_schild("KLUB 09 · SAMO ZA ČLANOVE", m + Vector3(12.55, 4.5, float(BUDEN[1][1]) - 0.35), Vector3.LEFT, 0.0042, Color(0.86, 0.8, 0.62, 0.8),
			"schablone")


## Der Stuhl in der Nordostecke hinter einem Paravent: Implantate (Seite „null“ im Klub), an der Pumpe die Medizin.
func _stuhl() -> void:
	var ort := m + STUHL
	var dreh := -125.0
	_req("boerse_stuhl", ort, dreh, {}, true, Vector3.ONE, AABB(Vector3(-0.5, 0, -0.65), Vector3(1.0, 1.3, 1.5)))
	_klotz(_bei(ort, dreh, Vector3(-1.3, 0, -0.3)), Vector3(0.5, 0.95, 0.44), dreh)
	_schein(ort + Vector3(-0.5, 2.3, 0.6), VIOLETT, 4.5, 7.0)
	_schein(_bei(ort, dreh, Vector3(0.45, 1.7, 0.3)), Color(1.0, 0.9, 0.8), 1.6, 3.0)
	# Paravent: drei Tuchfelder im Rahmen zwischen Stuhl und Halle
	var tuch := Stoffe.farbe(Color(0.33, 0.36, 0.33), 0.95)
	var rahmen := []
	for i in 3:
		var a := m + Vector3(7.5 + i * 0.25, 0, -9.3 + i * 1.25)
		var b := a + Vector3(0.25, 0, 1.2)
		bau.block((a + b) / 2.0 + Vector3(0, 1.15, 0), Vector3(0.025, 1.7, a.distance_to(b) - 0.08), tuch, false, rad_to_deg(atan2(b.x - a.x, b.z - a.z)))
		for p: Vector3 in [a, b]:
			rahmen.append([p, p + Vector3(0, 2.1, 0)])
		rahmen.append([a + Vector3(0, 2.05, 0), b + Vector3(0, 2.05, 0)])
		rahmen.append([a + Vector3(0, 0.25, 0), b + Vector3(0, 0.25, 0)])
		bau.kollision(Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z)), (a + b) / 2.0 + Vector3(0, 1.05, 0)), Vector3(0.1, 2.1, 1.25))
	_staebe(rahmen, 0.018, _stahl, 6)
	_schild("DER STUHL", _wand("o", 2.5, 3.3), Vector3.LEFT, 0.0036, Color(0.8, 0.62, 1.0, 0.9), "hand")
	_schild("drei Stück. raus geht keins.", _wand("o", 2.5, 2.85), Vector3.LEFT, 0.0016, KREIDE, "kreide")
	heilung = _punkt(_bei(ort, dreh, Vector3(-1.3, 1.15, 0.05)), "Vollständig heilen", 100, 1.9)
	heilung.pruefung = func(sp: Spieler): return "Gesund" if sp.gesundheit.anteil() >= 1.0 else ""
	heilung.benutzt.connect(func(sp: Spieler): sp.gesundheit.heilen(sp.gesundheit.maximum))
	if Steuerung.modus != Steuerung.WELLEN:
		return
	stuhl = _punkt(_bei(ort, dreh, Vector3(0, 1.25, 0.75)), Sprache.t("Der Stuhl · Implantate"), 0, 2.2)
	stuhl.benutzt.connect(func(sp: Spieler): bunker.klub.betreten(sp, "null"))


## Kopfgeld-Tafel an der Südwand: drei Spezialgegner für Bajo (Langnacht.jagd).
func _kopfgeld() -> void:
	var wand := _wand("s", 5.1)
	_req("boerse_kopfgeld", wand, 180.0, {}, false)
	_schild("KOPFGELD", wand + Vector3(0, 2.14, -0.075), Vector3.FORWARD, 0.0024, Color(0.95, 0.85, 0.6, 0.95), "hand")
	var namen := ["GRUBENVOGT", "LOHNBUCHHALTER", "WÜHLER"]
	for i in 3:
		var x := (1 - i) * 0.78
		var tinte := Color(0.1, 0.08, 0.06, 0.95)
		_schild("GESUCHT", wand + Vector3(x, 1.72, -0.052), Vector3.FORWARD, 0.0009, tinte, "druck")
		_schild(namen[i], wand + Vector3(x, 1.1, -0.052), Vector3.FORWARD, 0.00058, tinte, "druck")
	_schein(wand + Vector3(0, 2.3, -1.1), GLUEHEN, 2.4, 6.0)
	if werk == null:
		return
	steckbrief = _tafeltext("", wand + Vector3(0, 0.84, -0.3), Vector3.FORWARD, 0.0011, Color(0.95, 0.85, 0.6))
	kopfgeld = _punkt(wand + Vector3(0, 1.35, -0.4), Sprache.t("Kopfgeld für die nächste Welle annehmen"), 0, 2.2)
	kopfgeld.pruefung = func(_sp: Spieler) -> String: return werk.kopfgeld_hindernis()
	kopfgeld.benutzt.connect(func(sp: Spieler):
		werk.kopfgeld_annehmen(sp)
		tafeln())


## Eine Zeile Kreide, die sich im Spiel ändert (Kurs, Steckbrief): Label3D in der Schrift der Schilder.
func _tafeltext(text: String, ort: Vector3, normale: Vector3, groesse: float, farbe: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = groesse
	l.layers = bau.ebene
	l.shaded = false
	l.double_sided = false
	Schilder.gestalten(l, "kreide", farbe)
	bunker.add_child(l)
	l.position = ort
	l.rotation.y = atan2(normale.x, normale.z)
	return l


## Wechselstube an der Südwand: Punkte gegen Rohkristalle, der Kurs steigt mit jedem Kristall (Boerse.wechselpreis).
func _wechselstube() -> void:
	var wand := _wand("s", _r.size.x / 2.0 - 1.5)
	_req("boerse_wechselstube", wand, 180.0, {"leucht-kasse": Stoffe.leucht(Color(0.35, 0.8, 0.9), 0.7)}, true, Vector3.ONE, AABB(Vector3(-1.0, 0, 0), Vector3(2.0, 2.7, 1.5)))
	_schild("WECHSELSTUBE", wand + Vector3(0, 3.65, -0.03), Vector3.FORWARD, 0.0021, Color(0.6, 0.95, 1.0, 0.9), "schablone")
	_schein(wand + Vector3(0, 2.2, -2.2), Color(0.6, 0.9, 1.0), 2.2, 5.5)
	if werk == null:
		return
	kurstafel = _tafeltext("", wand + Vector3(0, 2.25, -1.345), Vector3.FORWARD, 0.0015, KREIDE)
	wechsel = _punkt(wand + Vector3(0, 1.3, -1.6), Sprache.t("1 Rohkristall kaufen"), 0, 2.1)
	wechsel.pruefung = func(_sp: Spieler) -> String:
		return "" if bunker.konto.stand >= werk.wechselpreis() else Sprache.t("Zu wenig Punkte · %d") % werk.wechselpreis()
	wechsel.benutzt.connect(func(sp: Spieler):
		werk.wechseln(sp)
		tafeln())
	tafeln()


## Kurstafel der Wechselstube und Steckbrief der Kopfgeld-Tafel neu schreiben.
func tafeln() -> void:
	if werk == null:
		return
	if kurstafel:
		kurstafel.text = Sprache.t("KURS  %d P") % werk.wechselpreis()
		if wechsel:
			wechsel.text = Sprache.t("1 Rohkristall kaufen · %d Punkte") % werk.wechselpreis()
	if steckbrief:
		var s: Dictionary = werk.steckbrief if not werk.steckbrief.is_empty() else werk.aushang()
		steckbrief.text = "%s · %s · +%d" % [Sprache.t(String(s.name)), Sprache.t(String(s.zeile)) % int(s.ziel),
				Boerse.kopfgeld_lohn(werk.steckbrief_welle if not werk.steckbrief.is_empty() else (bunker.regie.welle + 1 if bunker.regie else 1))]


## Bar an der Südwand: vier Drinks, jeder ein Glas auf dem Tresen. Einer wirkt bis zum Ende der nächsten Welle.
func _bar() -> void:
	var wand := _wand("s", _r.size.x / 2.0 + 5.6)
	_req("boerse_bar", wand, 180.0, {"leucht-bar": Stoffe.leucht(Color(1.0, 0.5, 0.15), 0.8)}, true, Vector3.ONE, AABB(Vector3(-2.3, 0, 0), Vector3(4.6, 2.3, 1.6)))   # hoch genug, dass auf dem Tresen kein Navigationsnetz entsteht
	for x: float in [-1.9, 0.0, 1.9]:
		_req("barhocker", wand + Vector3(x, 0, -2.15), x * 40.0)
	_schild("BAR", wand + Vector3(0, 3.5, -0.4), Vector3.FORWARD, 0.0042, Color(1.0, 0.6, 0.25, 0.95), "hand")
	_schild("einer reicht. bis nach der Welle.", wand + Vector3(0, 3.08, -0.4), Vector3.FORWARD, 0.0015, KREIDE, "kreide")
	_schein(wand + Vector3(0, 2.2, -2.3), Color(1.0, 0.6, 0.25), 2.6, 6.5)
	if werk == null:
		return
	var i := 0
	for id: String in Boerse.DRINKS:
		var d: Dictionary = Boerse.DRINKS[id]
		var x := 1.35 - i * 0.9     # das Modell steht um 180° gedreht
		var k := _punkt(wand + Vector3(x, 1.25, -1.7), "%s · %s · %d ◆" % [Sprache.t(String(d.name)), Sprache.t(String(d.zeile)), int(d.kristalle)], 0, 1.7)
		k.pruefung = func(_sp: Spieler) -> String: return werk.durst(id)
		k.benutzt.connect(func(sp: Spieler): werk.trinken(sp, id))
		drinks[id] = k
		i += 1


## Übertaktung an der Westwand: die Kristallpresse treibt eine Waffe über Stufe X (Boerse.UEBERTAKT_*), sie kann platzen.
func _presse() -> void:
	var wand := _wand("w", 9.8)
	var ort := wand + Vector3(1.2, 0, 0)
	_req("boerse_presse", ort, 90.0, {}, true, Vector3.ONE, AABB(Vector3(-1.7, 0, -0.75), Vector3(3.4, 3.3, 1.5)))
	_stempel = Requisit.teil("boerse_presse_stempel", {}, bau.ebene)
	bunker.add_child(_stempel)
	_stempel.position = ort + Vector3(0, 2.1, 0)
	_stempel.rotation.y = PI / 2.0
	_schild("ÜBERTAKTUNG", ort + Vector3(0.52, 2.95, 0), Vector3.RIGHT, 0.0019, Color(1.0, 0.72, 0.3, 0.95), "schablone")
	_schein(ort + Vector3(1.6, 2.4, 0), Color(1.0, 0.5, 0.15), 3.0, 6.5)
	if werk == null:
		return
	presse = _punkt(ort + Vector3(0.9, 1.3, -1.35), Sprache.t("Übertakten"), 0, 2.2)
	presse.pruefung = func(sp: Spieler) -> String:
		var grund := werk.presse_hindernis(sp.waffe)
		if grund == "":
			presse.text = Sprache.t("Übertakten auf %s · %d ◆ · %d %% platzen") % [Boerse.UEBERTAKT_ROEMISCH[sp.waffe.uebertakt + 1],
					Boerse.uebertakt_kristalle(sp.waffe.uebertakt), roundi(Boerse.uebertakt_risiko(sp.waffe.uebertakt) * 100.0)]
		return grund
	presse.benutzt.connect(func(sp: Spieler): werk.uebertakten(sp))
	werk.uebertaktet.connect(_presse_show)


func _presse_show(_w: Waffe, geplatzt: bool) -> void:
	if not is_instance_valid(_stempel):
		return
	var oben := _stempel.position.y
	var t := _stempel.create_tween()
	t.tween_property(_stempel, "position:y", oben - 0.8, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(_stempel, "position:y", oben, 0.9 if not geplatzt else 0.3).set_trans(Tween.TRANS_SINE)
	Effekte.klang_bei(bunker, Kleinklang.blech(), _stempel.global_position, 2.0 if geplatzt else -2.0, 0.6 if geplatzt else 0.8)


## Tresortür zum Pokerraum (kommt mit den Spieltischen) und Bajos Spieltisch davor.
func _tresor() -> void:
	var wand := _wand("w", 3.2)
	_req("boerse_tresortuer", wand, 90.0, {}, false)
	_klotz(wand + Vector3(0.3, 0, 0), Vector3(0.6, 2.8, 2.7))
	_schild("GESCHLOSSENE GESELLSCHAFT", wand + Vector3(0.03, 3.3, 0), Vector3.RIGHT, 0.0021, Color(0.9, 0.84, 0.66, 0.9), "schablone")
	_schein(wand + Vector3(1.6, 2.6, 0), Color(1.0, 0.3, 0.15), 2.0, 6.0)
	if Steuerung.modus == Steuerung.WELLEN:
		nr._in("markt")
		nr._spieltisch(m + SPIELTISCH)


## Lichterketten: vom Käfigdach zu den Wänden und quer durch die Halle. Jede dritte Birne ist bunt.
func _ketten() -> void:
	var nabe := m + KAEFIG + Vector3(0, 4.62, 0)
	var hx := _r.size.x / 2.0 - 0.15
	var hz := _r.size.y / 2.0 - 0.15
	var strecken := []
	for ziel: Vector3 in [Vector3(-hx, 5.8, -hz), Vector3(0, 6.2, -hz), Vector3(hx, 5.8, -hz), Vector3(hx, 5.9, 1.6), Vector3(hx, 5.8, hz),
			Vector3(0, 6.0, hz), Vector3(-hx, 5.8, hz), Vector3(-hx, 5.9, -0.5)]:
		var richtung := Vector3(ziel.x, 0, ziel.z - KAEFIG.z).normalized()
		strecken.append([nabe + richtung * 0.4, m + ziel, 0.7])
	strecken.append([m + Vector3(-hx, 4.6, -6.5), m + Vector3(hx, 4.6, -6.5), 0.9])
	strecken.append([m + Vector3(-hx, 4.4, 7.6), m + Vector3(hx, 4.4, 7.6), 0.9])
	strecken.append([m + Vector3(8.9, 3.7, -hz), m + Vector3(8.9, 3.7, hz), 0.5])
	var kabel := []
	var warm := []
	var bunt := [[], [], []]
	var nummer := 0
	for s: Array in strecken:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var paare := _seil(a, b, float(s[2]), maxi(4, int(a.distance_to(b) / 0.75)))
		kabel.append_array(paare)
		for i in range(1, paare.size()):
			var lage := Transform3D(Basis.IDENTITY, paare[i][0])
			nummer += 1
			if nummer % 3 == 0:
				bunt[(nummer / 3) % 3].append(lage)
			else:
				warm.append(lage)
	_staebe(kabel, 0.011, Stoffe.farbe(Color(0.03, 0.03, 0.03), 0.8), 4)
	_viele_req("boerse_birne", warm, {"leucht-kette": Stoffe.leucht(GLUEHEN, 2.6)})
	for i in 3:
		_viele_req("boerse_birne", bunt[i], {"leucht-kette": Stoffe.leucht(BUNT[i], 2.4)})
