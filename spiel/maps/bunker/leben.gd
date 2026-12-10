class_name Leben
extends Ausbau
## Leben in den beiden unteren Etagen: alles, was man anfassen, anschalten, zerschießen oder finden kann.
## Dosen, Flaschen und Gläser (Schiessding), die Schießbude in der Kantine, Gasflaschen, die Schichtglocke,
## laufende Bildschirme (Bildschirm), Kofferradios, Lichtschalter, Spinde zum Öffnen, die Dampffallen in den Gängen,
## die Zettel der letzten Schicht, Kowalkes Grubenwichtel und ein paar Dinge, die sich von selbst rühren (Schreck).
## Orte in echten Metern (wie im Grundriss gebaut), y über dem Boden der Etage des Raums (_in).

const WICHTEL_LOHN := 1500
const NOTIZEN_LOHN := 1000
const BUDE_LOHN := 300

## Zettel der letzten Schicht: Überschrift und Text (deutsch; Übersetzung in sprache/englisch.gd)
const NOTIZEN := {
	"schichtbuch": ["Schichtbuch, letzter Eintrag",
		"Tor verriegelt auf Befehl der Direktion. Niemand rein, niemand raus. Wer das liest: Unten ist noch Licht, wenn jemand den Generator anwirft. Geh leise. Sie hören besser, als sie sehen."],
	"wichtel": ["Zettel am Schraubstock",
		"Kowalke hat wieder Wichtel geschnitzt, statt die Lager zu fetten. Sechs Stück, sagt er, die passen auf uns auf. Der Chef hat sie verboten, Kowalke hat sie versteckt. Wer alle sechs findet, kriegt von mir ein Bier."],
	"gas": ["Lieferschein",
		"Propan für die Werkstatt, rote Flaschen, mit Vorsicht. Nicht neben den Laufwegen abstellen! (Steht natürlich wieder neben den Laufwegen.) Ein Funke, und wer daneben steht, ist weg."],
	"labor": ["Laborbuch Dr. Brandt",
		"Probe 7 reagiert auf Schall, kaum auf Licht. Im Dunkeln läuft sie an uns vorbei, solange wir still stehen. Das Radio im Nebenraum zieht sie an wie Motten. Der Messtrupp sitzt in Kammer K und zählt. Der Code steht nirgends. Er steht überall."],
	"dampf": ["Wartungsplan Dampfnetz",
		"Ventile in den Gängen zu Labor und Generator monatlich prüfen. Überdruck NICHT ablassen, solange jemand im Gang steht. Der Letzte, der es ausprobiert hat, liegt in der Krankenstation."],
	"sack": ["Krankenblatt Bett 7",
		"Patient reagiert nicht mehr auf Ansprache. Puls: keiner. Bewegt sich trotzdem. Wir haben ihn in den Sack gelegt und zugemacht. Schwester Irma sagt, der Sack hat sich in der Nacht aufgesetzt. Wir fassen ihn nicht mehr an."],
	"brief": ["Brief, nie abgeschickt",
		"Liebe Marta, in zwei Wochen dürfen wir hoch, sagen sie. Das sagen sie seit vierzig Tagen. Oben beim Direktor brennt jede Nacht Licht, und man hört Karten klatschen. Wenn er spielen geht, zieht er am Leuchter. Wir hier unten ziehen an gar nichts."],
	"akte": ["Aktennotiz, vertraulich",
		"Betrifft Einzelstücke: Die Wespe bleibt in der Direktion. Das zweite Stück, Arbeitsname Schlagwetter, geht an den Messtrupp in Kammer K hinter Labor 3. Zugang nur mit Zahlencode. Der Code wird nicht aufgeschrieben. (Daneben mit Bleistift: Dann malt ihn halt an die Wand.)"],
	"glocke": ["Zettel am Lüfter",
		"Wenn die Lüfter stehen, hört man sie in den Schächten kratzen. Wenn sie laufen, hört man gar nichts mehr. Ich weiß nicht, was schlimmer ist. Die Glocke in der Schachthalle läute ich nie wieder. Sie sind alle gekommen."],
}


func alles() -> void:
	_blech = Stoffe.metall(Color(0.34, 0.36, 0.36), 0.5, 0.8)
	_dunkel = Stoffe.metall(Color(0.1, 0.1, 0.1), 0.6, 0.7)
	Kleinklang.vorwaermen()
	var s := Sammlung.new()
	s.bunker = bunker
	bunker.add_child(s)
	bunker.sammlung = s
	s.satz("wichtel", "Grubenwichtel", WICHTEL_LOHN)
	s.satz("notizen", "Notizen", NOTIZEN_LOHN)
	s.satz("bude", "Schießbude", BUDE_LOHN)
	_schachthalle_leben()
	_werkstatt_leben()
	_lager_leben()
	_labor_leben()
	_generator_leben()
	_kantine_leben()
	_krankenstation_leben()
	_pumpwerk_leben()
	_schlafsaal_leben()
	_leitstand_leben()
	_funk_leben()
	_archiv_leben()
	_lueftung_leben()


# --- Schachthalle --------------------------------------------------------------------------------

func _schachthalle_leben() -> void:
	_bereich(BunkerPlan.EINGANG)
	_in("eingang")
	# Schichtglocke an der Nordwand: Wer sie trifft, ruft alles herbei
	bau.block(_p(7.5, 2.96, 0.22), Vector3(0.08, 0.08, 0.44), _dunkel, false, 0.0, false)
	_ding("glocke", 7.5, 2.42, 0.36)
	_schild("SCHICHTGLOCKE", _p(7.5, 3.3, 0.03), Vector3(0, 0, 1), 0.0045, Color(0.85, 0.82, 0.72, 0.8))
	_schild("NICHT LÄUTEN.\nSIE HÖREN ES.", _p(7.5, 1.75, 0.03), Vector3(0, 0, 1), 0.0034, Color(0.8, 0.14, 0.1, 0.9))
	# leere Dosen neben dem Müllsack
	for d: Array in [[-8.1, 15.3], [-7.8, 15.7], [-8.4, 15.8]]:
		_ding("dose", d[0], 0.0, d[1], int(d[0] * 10.0))
	_schild("SIE HÖREN DICH RENNEN", _p(9.77, 1.6, 2.6), Vector3(-1, 0, 0), 0.0046, Color(0.8, 0.14, 0.1, 0.85))
	# erster Wichtel: hoch oben auf dem Rohr an der Westwand
	_wichtel(_p(-9.35, 5.42, 6.2), 90.0)
	_in("schleuse")
	_notiz("schichtbuch", Vector3(_r.position.x, _y + 1.5, _r.position.y + 1.8), Vector3(1, 0, 0))


# --- Werkstatt -----------------------------------------------------------------------------------

func _werkstatt_leben() -> void:
	_bereich(BunkerPlan.WERKSTATT)
	_in("werkstatt")
	_schalter(_p(3.0, 1.35, _r.end.y), Vector3(0, 0, -1), BunkerPlan.WERKSTATT)
	# Feierabendbrett an der Südwand: Dosen, zwei Flaschen, das Radio
	var brett := _p(7.0, 1.25, _r.end.y)
	_wandbrett(brett, Vector3(0, 0, -1), 1.9)
	for i in 5:
		_ding("dose", 7.75 - i * 0.16, 1.25, _r.end.y - 0.14, i)
	_ding("flasche", 6.75, 1.25, _r.end.y - 0.17, 1)
	_ding("flasche", 6.6, 1.25, _r.end.y - 0.12, 0)
	_radio(_p(6.25, 1.25, _r.end.y - 0.16), 180.0)
	_notiz("wichtel", _p(-3.4, 1.5, _r.end.y), Vector3(0, 0, -1))
	# Propan in der Nordostecke
	_gas(14.3, -20.05)
	_gas(13.75, -20.3)
	# zwei Spinde an der Nordwand: Munition und ein Wichtel
	_spind(_p(-13.7, 0, _r.position.y), Vector3(0, 0, 1), "munition")
	_spind(_p(-13.05, 0, _r.position.y), Vector3(0, 0, 1), "wichtel")


# --- Lager ---------------------------------------------------------------------------------------

func _lager_leben() -> void:
	_bereich(BunkerPlan.LAGER)
	_in("lager")
	_schalter(_p(_r.end.x, 1.35, 4.25), Vector3(-1, 0, 0), BunkerPlan.LAGER)
	_schild("LICHT AUS = LEBEN", _p(_r.end.x - 0.03, 1.9, 3.4), Vector3(-1, 0, 0), 0.004, Color(0.8, 0.14, 0.1, 0.85))
	# Propan: zwei Flaschen an der Westwand, eine am Quergang
	_gas(-46.9, 3.0)
	_gas(-46.9, 3.65)
	_gas(-35.7, 1.75)
	_schild("PROPAN · FEUER UND FUNKEN VERBOTEN", _p(_r.position.x + 0.03, 1.9, 3.3), Vector3(1, 0, 0), 0.003, Color(0.95, 0.85, 0.3, 0.85))
	_notiz("gas", _p(-29.5, 1.5, _r.position.y), Vector3(0, 0, 1))
	# Kiste mit Leergut an der Südwand
	var kiste := _p(-32.6, 0, 16.25)
	_holzkiste(kiste, Vector3(1.0, 0.6, 0.6), 4.0)
	for i in 3:
		_ding("flasche", -32.95 + i * 0.2, 0.6, 16.2 + 0.06 * (i % 2), i)
	_ding("dose", -32.3, 0.6, 16.1, 3)
	_ding("dose", -32.2, 0.6, 16.3, 0)
	# die Kiste mit den „lebenden Proben“ rappelt, wenn man vorbeigeht
	_schreck("kiste", _p(-45.6, 0, 13.1), 12.0)
	_schild("LEBENDE PROBEN", _p(-45.6, 0.42, 13.1) + Basis(Vector3.UP, deg_to_rad(12.0)) * Vector3(0, 0, 0.312), Basis(Vector3.UP, deg_to_rad(12.0)) * Vector3(0, 0, 1), 0.0026,
		Color(0.9, 0.85, 0.6, 0.85))
	# Gabelstapler in der Ladezone: Die Hupe geht noch
	var hupe := Kaufpunkt.new()
	hupe.einrichten("Hupen", 0, null, 2.2)
	bunker.add_child(hupe)
	hupe.global_position = _s(Vector3(-15.9, 1.2, 6.6))
	hupe.benutzt.connect(bunker.krach.bind(hupe.global_position, "hupe", 24.0))
	# Wichtel auf dem dicken Rohr unter der Decke
	_wichtel(_p(-29.0, 5.68, _r.position.y + 0.5), 0.0)


# --- Labor und die beiden Gänge mit den Dampfventilen ----------------------------------------------

func _labor_leben() -> void:
	_bereich(BunkerPlan.LABOR)
	_in("labor")
	_schalter(_p(-31.4, 1.35, _r.end.y), Vector3(0, 0, -1), BunkerPlan.LABOR)
	_schirm(_p(-31.5, 1.95, _r.position.y), Vector3(0, 0, 1), 1.2, "laden")
	# Laborglas auf den beiden Tischen (Platte auf 0,91 m)
	for tisch_z in [-25.8, -37.8]:
		var nr := 0
		for x in [-33.65, -32.3, -30.85]:
			_ding("glas" if nr != 1 else "flasche", x, 0.915, tisch_z + 0.36, 2)
			nr += 1
	var blatt := _notiz("labor", _p(-32.0, 0.915, -37.42), Vector3.ZERO)
	blatt.rotation.y = 0.3
	_wichtel(_p(-46.95, 0, -20.35), 135.0)
	# Dampfventil im Gang zum Lager
	_in("gang_labor")
	var z := _r.get_center().y + 1.0
	Dampfventil.new().bauen(bunker, bau.ebene, _p(_r.position.x, 1.3, z - 2.4), Vector3(1, 0, 0), _p(_r.position.x + 0.25, 0, z), _p(_r.end.x - 0.25, 0, z))
	_schild("DAMPF · HANDRAD NUR IM NOTFALL", _p(_r.position.x + 0.03, 1.85, z - 2.4), Vector3(1, 0, 0), 0.0028, Color(0.95, 0.85, 0.3, 0.85))


func _generator_leben() -> void:
	_bereich(BunkerPlan.GENERATOR)
	_in("generator")
	_gas(44.2, -26.5)
	_gas(44.15, -25.85)
	_notiz("dampf", _p(34.6, 1.5, _r.position.y), Vector3(0, 0, 1))
	_in("gang_generator")
	var z := _r.get_center().y + 1.0
	Dampfventil.new().bauen(bunker, bau.ebene, _p(_r.end.x, 1.3, z - 2.4), Vector3(-1, 0, 0), _p(_r.position.x + 0.25, 0, z), _p(_r.end.x - 0.25, 0, z))
	_schild("DAMPF · HANDRAD NUR IM NOTFALL", _p(_r.end.x - 0.03, 1.85, z - 2.4), Vector3(-1, 0, 0), 0.0028, Color(0.95, 0.85, 0.3, 0.85))


# --- Kantine -------------------------------------------------------------------------------------

func _kantine_leben() -> void:
	_bereich(BunkerPlan.KANTINE)
	_in("kantine")
	_schalter(_p(_r.position.x, 1.35, 3.95), Vector3(1, 0, 0), BunkerPlan.KANTINE)
	# Theke der Ausgabe (Platte auf 1,015 m): Flaschen, Gläser, das Radio
	var theke := _s(Vector3(30.3, 0, -4.9))
	for i in 3:
		_ding("flasche", theke.x - 2.2 + i * 0.3, 1.02, theke.z + 0.28 - 0.1 * (i % 2), i)
	for i in 5:
		_ding("glas", theke.x - 0.9 + i * 0.28, 1.02, theke.z + 0.32)
	_radio(Vector3(theke.x + 2.1, _y + 1.02, theke.z + 0.2), 0.0)
	# Fernseher an der Nordwand, darunter der Knopf zum Umschalten
	var tv := _schirm(_p(37.6, 2.25, _r.position.y), Vector3(0, 0, 1), 1.5, "tanz")
	_umschalter(_p(37.6, 1.3, _r.position.y), Vector3(0, 0, 1), [tv])
	# roter Getränkeautomat: wirft noch Dosen aus
	var automat := Dosenautomat.new().bauen(bunker, bau.ebene)
	bunker.add_child(automat)
	automat.global_position = _s(Vector3(19.5, 0, -6)) + Vector3(0, 0.3, 0.84)
	# Schießbude an der Ostwand: zehn Dosen als Pyramide
	var bude := _p(_r.end.x, 1.3, 4.5)
	_wandbrett(bude, Vector3(-1, 0, 0), 1.4)
	var nummer := 0
	for reihe in 4:
		for i in 4 - reihe:
			var d := _ding("buechse", _r.end.x - 0.15, 1.3 + reihe * 0.154, 4.5 + (i - (3 - reihe) / 2.0) * 0.128, nummer)
			nummer += 1
			bunker.sammlung.teil("bude")
			d.getroffen.connect(bunker.sammlung.treffer.bind("bude"))
	_schild("SCHIESSBUDE", _p(_r.end.x - 0.03, 2.55, 4.5), Vector3(-1, 0, 0), 0.007, Color(0.95, 0.75, 0.25, 0.9))
	_schild("ALLE ZEHN TREFFEN", _p(_r.end.x - 0.03, 2.2, 4.5), Vector3(-1, 0, 0), 0.0032, Color(0.9, 0.86, 0.7, 0.8))
	# Geburtstagstisch: Torte, Hütchen, Wimpelkette – die Feier zur 1000. Schicht fand nicht mehr statt
	var tisch := _s(Vector3(24.2, 0, 5.0))
	var creme := Stoffe.farbe(Color(0.9, 0.86, 0.76), 0.6)
	bau.zylinder(tisch + Vector3(0, 0.81, 0), 0.17, 0.1, creme, Vector3.UP, false, 10)
	bau.zylinder(tisch + Vector3(0, 0.895, 0), 0.11, 0.07, Stoffe.farbe(Color(0.82, 0.45, 0.5), 0.6), Vector3.UP, false, 10)
	bau.block(tisch + Vector3(0, 0.96, 0), Vector3(0.012, 0.06, 0.012), Stoffe.farbe(Color(0.9, 0.9, 0.85), 0.5), false, 0.0, false)
	bau.block(tisch + Vector3(0, 1.0, 0), Vector3(0.014, 0.02, 0.014), Stoffe.leucht(Color(1.0, 0.7, 0.25), 2.5), false, 0.0, false)
	var bunt := [Color(0.75, 0.15, 0.12), Color(0.15, 0.4, 0.7), Color(0.85, 0.7, 0.15), Color(0.2, 0.55, 0.25)]
	for i in 3:   # Papphütchen
		var hut := tisch + Vector3(-0.7 + i * 0.6, 0.76, 0.28 - 0.5 * (i % 2))
		for stufe in 3:
			bau.block(hut + Vector3(0, 0.03 + stufe * 0.055, 0), Vector3.ONE * (0.11 - stufe * 0.035), Stoffe.farbe(bunt[i], 0.7), false, 20.0 * i, false)
	_ding("glas", tisch.x + 0.5, 0.95, tisch.z + 0.2, 0, true)
	_ding("glas", tisch.x - 0.45, 0.95, tisch.z - 0.25, 0, true)
	_ding("flasche", tisch.x + 0.75, 0.95, tisch.z - 0.2, 1, true)
	var a := tisch + Vector3(-2.5, 2.95, 0)
	var e := tisch + Vector3(2.5, 2.95, 0)
	_rohr(a, e, 0.006, _dunkel)
	for ende in [a, e]:
		bau.block(ende + Vector3(0, (float(_raum.hoehe) - 2.95) / 2.0, 0), Vector3(0.01, float(_raum.hoehe) - 2.95, 0.01), _dunkel, false, 0.0, false)
	for i in 13:
		bau.block(a.lerp(e, (i + 0.5) / 13.0) + Vector3(0, -0.1, 0), Vector3(0.16, 0.19, 0.008), Stoffe.farbe(bunt[i % 4], 0.8), false, 0.0, false)
	_schild("1000. SCHICHT · ALLES GUTE, KOWALKE", tisch + Vector3(0, 2.55, 0), Vector3(0, 0, -1), 0.0036, Color(0.92, 0.88, 0.75, 0.9))
	# Gläser und Dosen auf den anderen Tischen
	for t: Array in [[18.2, -2.8], [19.4, 0.9], [30.0, 2.4]]:
		var ort := _s(Vector3(t[0], 0, t[1]))
		_ding("dose", ort.x - 0.3, 0.95, ort.z + 0.1, int(t[0]), true)
		_ding("glas", ort.x + 0.35, 0.95, ort.z - 0.12, 0, true)
	# zwei Spinde zwischen den Betten an der Südwand
	_spind(_p(26.4, 0, _r.end.y), Vector3(0, 0, -1), "punkte", 150)
	_spind(_p(32.4, 0, _r.end.y), Vector3(0, 0, -1), "schreck")


# --- Krankenstation und Isolierstation --------------------------------------------------------------

func _krankenstation_leben() -> void:
	_bereich(BunkerPlan.KRANKENSTATION)
	_in("krankenstation")
	_schalter(_p(_r.end.x, 1.35, -4.95), Vector3(-1, 0, 0), BunkerPlan.KRANKENSTATION)
	_schirm(_p(_r.position.x, 1.75, -17.0), Vector3(1, 0, 0), 0.8, "ekg")
	_schreck("sack", _p(-62.0, 0, -16.6), 25.0)
	_notiz("sack", _p(-66.4, 1.5, _r.end.y), Vector3(0, 0, -1))
	# Arzneiflaschen und Gläser auf dem Stationstresen
	for i in 5:
		_ding("flasche" if i % 2 == 0 else "glas", -63.1 + i * 0.6, 1.35, -12.25, 2, true)
	_in("isolierstation")
	# Zelle 4 in der Westwand: Von innen schlägt jemand gegen die Tür
	_schreck("tuer", _p(_r.position.x, 0, -33.0), 90.0)
	_schild("ZELLE 4 · NICHT ÖFFNEN", _p(_r.position.x + 0.03, 2.5, -33.0), Vector3(1, 0, 0), 0.0034, Color(0.95, 0.4, 0.2, 0.85))
	_wichtel(_p(-69.45, 0, -25.8), 60.0)


func _pumpwerk_leben() -> void:
	_bereich(BunkerPlan.PUMPWERK)
	_in("pumpwerk")
	_gas(72.15, -7.5)
	_gas(72.1, -6.85)
	# Pausenbrett an der Südwand
	_wandbrett(_p(60.0, 1.25, _r.end.y), Vector3(0, 0, -1), 1.4)
	for i in 4:
		_ding("dose", 60.5 - i * 0.2, 1.25, _r.end.y - 0.15, i + 2)
	_radio(_p(59.55, 1.25, _r.end.y - 0.16), 180.0)


# --- Unterkünfte ---------------------------------------------------------------------------------

func _schlafsaal_leben() -> void:
	_bereich(BunkerPlan.UNTERKUENFTE)
	_in("schlafsaal_west")
	_schalter(_p(-27.45, 1.35, _r.position.y), Vector3(0, 0, 1), BunkerPlan.UNTERKUENFTE)
	# drei Spinde an der Südwand: Erspartes, nichts, ein Brief
	_spind(_p(-31.2, 0, _r.end.y), Vector3(0, 0, -1), "punkte", 250)
	_spind(_p(-30.55, 0, _r.end.y), Vector3(0, 0, -1), "leer")
	var brief := _spind(_p(-29.9, 0, _r.end.y), Vector3(0, 0, -1), "notiz")
	brief.notiz_einlegen(_notiz_knoten("brief"))
	# Bierflaschen am Tisch
	var tisch := _ort(15.8, 0, 8.6)
	for i in 3:
		_ding("flasche", tisch.x + 0.4 + i * 0.16, 0.95, tisch.z + 0.2 - 0.12 * (i % 2), 1, true)
	_ding("dose", tisch.x - 0.9, 0.95, tisch.z + 0.25, 4, true)


# --- Mittlere Etage ------------------------------------------------------------------------------

func _leitstand_leben() -> void:
	_bereich(BunkerPlan.LEITSTAND)
	_in("leitstand")
	_schalter(_p(-2.85, 1.35, _r.end.y), Vector3(0, 0, -1), BunkerPlan.LEITSTAND)
	# Überwachung an der Südwand: zwei Schirme, einer zeigt noch das Lager
	_schirm(_p(4.2, 1.9, _r.end.y), Vector3(0, 0, -1), 1.3, "kamera")
	_schirm(_p(5.75, 1.9, _r.end.y), Vector3(0, 0, -1), 1.3, "testbild")
	_schild("ÜBERWACHUNG", _p(4.95, 2.65, _r.end.y - 0.03), Vector3(0, 0, -1), 0.0045, Color(0.8, 0.88, 0.85, 0.8))
	# Kofferradio auf dem Pult in der zweiten Reihe
	_radio(_ort(7.0, 0.965, 10.2) + Vector3(-0.8, 0, 0.2), 0.0)
	_ding("glas", _ort(12.2, 0, 4.6).x - 0.9, 0.965, _ort(12.2, 0, 4.6).z + 0.25)
	_ding("dose", _ort(20.0, 0, 4.6).x - 0.95, 0.965, _ort(20.0, 0, 4.6).z + 0.28, 1)


func _funk_leben() -> void:
	_bereich(BunkerPlan.FUNK)
	_in("funkzentrale")
	# Nachrichtenzentrale: Bildschirmwand an der Westwand, zwei Reihen zu vier Schirmen, davor das Regiepult
	var mitte_z := _r.position.y + 21.1
	var programme := ["zahlen", "tanz", "wetter", "pong", "kamera", "katze", "laden", "testbild"]
	var schirme := []
	for reihe in 2:
		for i in 4:
			var sch := _schirm(_p(_r.position.x, 1.5 + reihe * 1.08, mitte_z + (i - 1.5) * 1.5), Vector3(1, 0, 0), 1.3, programme[reihe * 4 + i])
			sch.versatz = (reihe * 4 + i) * 1.7
			schirme.append(sch)
	_schild("NACHRICHTENZENTRALE", _p(_r.position.x + 0.03, 3.5, mitte_z), Vector3(1, 0, 0), 0.007, Color(0.8, 0.88, 0.85, 0.85))
	_schild("ALLE KANÄLE · ALLE SOHLEN", _p(_r.position.x + 0.03, 3.2, mitte_z), Vector3(1, 0, 0), 0.003, Color(0.8, 0.88, 0.85, 0.6))
	var pult := _p(_r.position.x + 2.3, 0, mitte_z)
	bau.block(pult + Vector3(0, 0.42, 0), Vector3(0.7, 0.84, 2.6), Stoffe.metall(Color(0.2, 0.24, 0.23), 0.5, 0.6))
	bau.block(pult + Vector3(-0.03, 0.87, 0), Vector3(0.8, 0.05, 2.7), Stoffe.metall(Color(0.12, 0.13, 0.13), 0.5, 0.6), false, 0.0, false)
	for i in 8:   # Tastenfeld: acht Leuchttasten
		bau.block(pult + Vector3(-0.1, 0.905, -0.9 + i * 0.26), Vector3(0.12, 0.02, 0.12), Stoffe.leucht([Color(0.9, 0.55, 0.15), Color(0.3, 0.9, 0.5)][i % 2], 1.2), false, 0.0, false)
	_umschalter(pult + Vector3(-0.1, 0.95, 0), Vector3(1, 0, 0), schirme, "Sender wechseln", false)
	for z in [-0.7, 0.7]:
		bau.modell(STATION + "chair-cushion.glb", pult + Vector3(0.9, 0, z), 90.0, 1.7, false)
	_ding("dose", pult.x + 0.1, 0.9, pult.z + 1.1, 2)
	_ding("glas", pult.x + 0.12, 0.9, pult.z - 1.15)


func _archiv_leben() -> void:
	_bereich(BunkerPlan.ARCHIV)
	_in("archiv")
	_notiz("akte", _p(_r.end.x, 1.5, 14.5), Vector3(-1, 0, 0))
	_schreck("kiste", _p(-23.5, 0, 17.3), -6.0)
	_wichtel(_p(-35.75, 0, 9.0), 90.0)


func _lueftung_leben() -> void:
	_bereich(BunkerPlan.LUEFTUNG)
	_in("lueftung")
	_gas(-6.45, -44.5)
	_gas(-6.4, -43.85)
	_notiz("glocke", _p(_r.position.x, 1.5, -36.0), Vector3(1, 0, 0))
	# Schnapsversteck in der Südwestecke
	for i in 4:
		_ding("flasche", _r.position.x + 0.5 + 0.2 * (i % 2), 0, _r.end.y - 0.4 - i * 0.16, i)
	_schalter(_p(-27.2, 1.35, _r.end.y), Vector3(0, 0, -1), BunkerPlan.LUEFTUNG)


# --- Bausteine -----------------------------------------------------------------------------------

## Echte Meter, y über dem Boden des Raums.
func _p(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, _y + y, z)


func _gier(normale: Vector3) -> float:
	return atan2(normale.x, normale.z)


func _ding(art: String, x: float, y: float, z: float, nummer := 0, absetzen := false) -> Schiessding:
	return Schiessding.neu(bunker, art, _p(x, y, z), bau.ebene, nummer, absetzen)


func _gas(x: float, z: float) -> Schiessding:
	return _ding("gas", x, 0.0, z)


## Ein Grubenwichtel: zählt für die Sammlung, sobald er getroffen ist.
func _wichtel(ort: Vector3, drehung: float) -> Schiessding:
	var w := Schiessding.neu(bunker, "wichtel", ort, bau.ebene)
	w.rotation.y = deg_to_rad(drehung)
	bunker.sammlung.teil("wichtel")
	w.getroffen.connect(bunker.sammlung.treffer.bind("wichtel"))
	return w


## Brett an der Wand mit zwei Winkeln; mitte = Punkt an der Wand auf Höhe der Oberkante.
func _wandbrett(mitte: Vector3, normale: Vector3, breite: float) -> void:
	var dreh := rad_to_deg(_gier(normale))
	var b := Basis(Vector3.UP, _gier(normale))
	bau.block(mitte + b * Vector3(0, -0.02, 0.15), Vector3(breite, 0.04, 0.3), Stoffe.holz(Color(0.36, 0.26, 0.15), 0.7), true, dreh, false)
	for x in [-breite / 2.0 + 0.15, breite / 2.0 - 0.15]:
		bau.block(mitte + b * Vector3(x, -0.14, 0.1), Vector3(0.03, 0.2, 0.2), _dunkel, false, dreh, false)


func _holzkiste(ort: Vector3, groesse: Vector3, drehung: float) -> void:
	var holz := Stoffe.holz(Color(0.32, 0.23, 0.13), 0.8)
	bau.block(ort + Vector3(0, groesse.y / 2.0, 0), groesse, holz, true, drehung)
	bau.block(ort + Vector3(0, groesse.y * 0.5, 0), Vector3(groesse.x + 0.02, 0.07, groesse.z + 0.02), Stoffe.holz(Color(0.25, 0.18, 0.1), 0.85), false, drehung, false)


func _schalter(wand: Vector3, normale: Vector3, bereich: int) -> Lichtschalter:
	var s := Lichtschalter.new().bauen(bunker, Bunker.ebene_von(bereich), BunkerPlan.etage_von(wand.y), bau.ebene)
	bunker.add_child(s)
	s.global_position = wand
	s.rotation.y = _gier(normale)
	return s


func _schirm(wand: Vector3, normale: Vector3, breite: float, programm: String) -> Bildschirm:
	var s := Bildschirm.new().bauen(bunker, breite, bau.ebene, programm)
	bunker.add_child(s)
	s.global_position = wand
	s.rotation.y = _gier(normale)
	return s


## Knopf, der Bildschirme weiterschaltet. kasten: kleiner Schaltkasten an der Wand (sonst nur der Bedienpunkt).
func _umschalter(ort: Vector3, normale: Vector3, schirme: Array, text := "Umschalten", kasten := true) -> Kaufpunkt:
	var b := Basis(Vector3.UP, _gier(normale))
	if kasten:
		bau.block(ort + b * Vector3(0, 0, 0.025), Vector3(0.14, 0.14, 0.05), Stoffe.metall(Color(0.2, 0.22, 0.22), 0.5, 0.7), false, rad_to_deg(_gier(normale)), false)
		bau.block(ort + b * Vector3(0, 0, 0.055), Vector3(0.06, 0.06, 0.02), Stoffe.leucht(Color(0.9, 0.3, 0.15), 1.2), false, rad_to_deg(_gier(normale)), false)
	var k := Kaufpunkt.new()
	k.einrichten(text, 0, null, 2.4)
	bunker.add_child(k)
	k.global_position = ort + b * Vector3(0, 0, 0.2)
	for s: Bildschirm in schirme:
		k.benutzt.connect(s.umschalten.unbind(1))
	k.benutzt.connect(bunker.krach.bind(k.global_position, "knack", 0.0))
	return k


func _radio(ort: Vector3, drehung: float) -> Radio:
	var r := Radio.new().bauen(bunker, bau.ebene)
	bunker.add_child(r)
	r.global_position = ort
	r.rotation.y = deg_to_rad(drehung)
	return r


func _notiz_knoten(schluessel: String) -> Notiz:
	var eintrag: Array = NOTIZEN[schluessel]
	bunker.sammlung.teil("notizen")
	return Notiz.new().bauen(bunker, bau.ebene, eintrag[0], eintrag[1])


## Zettel in der Map. normale = Wand, an der er hängt; Vector3.ZERO = liegt flach am Ort.
func _notiz(schluessel: String, ort: Vector3, normale: Vector3) -> Notiz:
	var n := _notiz_knoten(schluessel)
	bunker.add_child(n)
	if normale == Vector3.ZERO:
		n.global_position = ort
	else:
		n.global_position = ort + normale * 0.012
		n.rotation = Vector3(PI / 2.0, _gier(normale), 0)
	return n


## Spind mit dem Rücken an der Wand (wand = Punkt am Boden auf der Wandlinie). Zählt im Navigationsnetz als Kasten.
func _spind(wand: Vector3, normale: Vector3, inhalt: String, wert := 0) -> Spind:
	var s := Spind.new().bauen(bunker, bau.ebene, inhalt, wert)
	bunker.add_child(s)
	s.global_position = wand + normale * (Spind.TIEFE / 2.0 + 0.01)
	s.rotation.y = _gier(normale)
	bau.hindernisse.append({"xform": Transform3D(Basis(Vector3.UP, _gier(normale)), s.global_position + Vector3(0, Spind.HOEHE / 2.0, 0)),
		"groesse": Vector3(Spind.BREITE, Spind.HOEHE, Spind.TIEFE)})
	if inhalt == "wichtel":
		bunker.sammlung.teil("wichtel")
		s.wichtel.getroffen.connect(bunker.sammlung.treffer.bind("wichtel"))
	return s


func _schreck(art: String, ort: Vector3, drehung: float) -> Schreck:
	var s := Schreck.new().bauen(bunker, bau.ebene, art)
	bunker.add_child(s)
	s.global_position = ort
	s.rotation.y = deg_to_rad(drehung)
	if art != "tuer":
		var g := Vector3(0.62, 0.3, 1.9) if art == "sack" else Vector3(0.9, 0.6, 0.6)
		bau.kollision(Transform3D(Basis(Vector3.UP, deg_to_rad(drehung)), ort + Vector3(0, g.y / 2.0, 0)), g)
	return s
