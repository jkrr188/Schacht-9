class_name Nebenraeume
extends Grubenbau
## Pro Partie. Die Gänge gehören zur jeweiligen Station, damit Licht und Raumschlaf mitziehen.
const KAMMERN := {
	"eis": ["Kühlraum 17", "Kälteschlaf · Heilpause −0,6 s", "SIE ATMEN AUCH BEI −40 °C", Color("70ddff")],
	"kapelle": ["Schwarze Kapelle", "Blutpakt · jeder 9. Kill heilt 20", "WIR HABEN DIE ADER GEWECKT", Color("ee3352")],
	"null": ["Gleis Null", "Läufer · Sprint +8 %", "DER LETZTE ZUG KAM LEER ZURÜCK", Color("ffac38")],
	"echo": ["Abhörzentrale", "Phantom · Sichtbarkeit −15 %", "DIE STIMMEN KOMMEN AUS DEM KRISTALL", Color("4dffab")],
	"exo": ["Exo-Werkstatt", "Titan · +20 Leben", "PROTOTYP 09 · FELDVERSUCH", Color("ff5736")],
	"gold": ["Goldreserve", "Dividende · 150 Punkte pro Welle", "EVAKUIERUNG NUR FÜR DEN VORSTAND", Color("ffcf64")],
}
const TUERKIS := Color("44ebda")
const Reliquien = preload("res://maps/bunker/reliquien.gd")
var reliquien: Reliquien
var ausgang: Kaufpunkt
var bestaetigen_bis := -1.0
var labor: Kaufpunkt
var rang := 0
var hebel := {}
var tueren: Array[Geheimtuer] = []
var offen := {}
var beute := {}
var schluessel := 1
var gekauft := 0
var kills := 0
var restladung := -1
var generator: Kaufpunkt
var echo_zellen: Array[MeshInstance3D] = []
var rueckruf := {}
var startwahl: Array[Kaufpunkt] = []
var automaten: Array[Kaufpunkt] = []
var osttor: Geheimtuer
const Notnetz := preload("res://maps/bunker/markt/notnetz.gd")
var notnetz: Notnetz
var tresen: Kaufpunkt
var casino: Kaufpunkt
var rueckpunkt: Kaufpunkt
var einlass: Kaufpunkt
var korb: Platz
var rolltor: MeshInstance3D
var rueckweg: Vector3
var blenden: Array[MeshInstance3D] = []
# Sicher raus (schleuse/): Kammertüren, Ausgänge des Markts und Stationen des Resonanzsprungs
var kammer_tore := {}                 ## id → [Mitte der Tür, Normale nach draußen]
var kammer_lampen := {}               ## id → Wetterlampe innen neben dem Hebel (zählt draußen)
var ausgangsziele: Array[Vector3] = []
var ausgangslampen: Array[Wetterlampe] = []
var spaeher: Array[Spaehschirm] = []
var sprungziele: Array = []           ## [Ort der Station, Ziel]
var _stoss_ab := {}                   ## Ort (Ziel bzw. Tür) → Spielzeit, ab der der Druckstoß wieder bläst


var dauerschicht := false
var verschluss: Kaufpunkt
var relais: Kaufpunkt
var durchgang := 0
var halt_welle := -1
var halten := 0.0
var echos := 0
var phase := 0  # 0 bereit, 1 halten, 2 Echos sammeln, 3 senden


func _sperren(_sp: Spieler) -> void:
	var r := bunker.regie
	halt_welle = r.welle
	r._bis_naechster = maxf(r._bis_naechster, 9.0)
	Effekte.klang_bei(bunker, Kleinklang.knack(), verschluss.global_position, -6.0)
	if r.ausfahrt and phase == 0:
		verschluss.text = "Stop reinforcements · 9 s" if Sprache.englisch() else "Nachschub sperren · 9 s"
		phase = 1
		halten = minf(30.0, 15.0 + durchgang * 3)
		echos = mini(30, 8 + durchgang * 3)
		Tarnung.laerm(bunker.get_tree(), verschluss.global_position, 40)
	bunker.hud.ansage("Reinforcements blocked · 9 s" if Sprache.englisch() else "Nachschub gestoppt · 9 s", TUERKIS)


func schicht_tick(delta: float) -> void:
	if phase != 1 or not bunker.regie.laeuft:
		return
	var abstand := bunker.spieler.global_position - verschluss.global_position
	if absf(abstand.y) > 3 or abstand.length_squared() > 100:
		return
	halten -= delta
	if halten <= 0:
		phase = 2
		bunker.hud.ansage("Collect echoes anywhere" if Sprache.englisch() else "Sammle Echos auf allen Etagen", TUERKIS)


func _echo(_z: Zombie, _zone: StringName) -> void:
	if phase != 2 or bunker.regie.endkampf:
		return
	echos -= 1
	if echos == 0:
		phase = 3
		relais.aktiv = true
		bunker.hud.ansage("Transmit at communications" if Sprache.englisch() else "Echos in der Fernmeldezentrale senden", TUERKIS)


func _senden(_sp: Spieler) -> void:
	if phase != 3:
		return
	relais.aktiv = false
	phase = 0
	durchgang += 1
	verschluss.text = "Echo contract · Stop reinforcements" if Sprache.englisch() else "Echo-Auftrag · Nachschub sperren"
	var wert := 2500 + mini(10, durchgang) * 500
	var extra := ""
	if durchgang % 3 == 0 and schluessel_noetig():
		schluessel += 1
		_preise()
		extra = " +1 KEY" if Sprache.englisch() else " +1 Schlüssel"
	elif durchgang % 3 == 0:
		wert += 3000
	if bunker.nacht and bunker.nacht.stufe >= 3:
		wert *= 2
	bunker.konto.gutschrift(wert)
	bunker.hud.ansage("ECHO %d   /   +%d%s" % [durchgang, wert, extra], TUERKIS)


func bauen() -> void:
	reliquien = Reliquien.new(bunker)
	for id: String in KAMMERN:
		_kammer(id)
	_in("krater")
	osttor = Geheimtuer.new()
	bunker.add_child(osttor)
	osttor.bauen_wand(bunker, bunker.anker.oststeg, Vector3.RIGHT, 3.0, 3.0, bau.ebene, _stahl, Stoffe.leucht(GLUT, 1.2), 0.18)
	_generatoren()
	_markt()
	reliquien.markt()
	if Steuerung.modus == Steuerung.WELLEN:
		verschluss = _punkt(bunker.anker.verschluss, "Stop reinforcements · 9 s" if Sprache.englisch() else "Nachschub sperren · 9 s")
		verschluss.pruefung = func(_sp: Spieler) -> String:
			var r := bunker.regie
			if r.endkampf or not r.laeuft or halt_welle == r.welle:
				return "Ready next wave" if Sprache.englisch() else "Ab nächster Welle bereit"
			return ""
		verschluss.benutzt.connect(_sperren)
		relais = _punkt(bunker.anker.relais9, "Transmit echoes" if Sprache.englisch() else "Echos übertragen")
		relais.aktiv = false
		relais.benutzt.connect(_senden)
		notnetz = Notnetz.new(bunker)
		notnetz.bauen()
	if Steuerung.modus == Steuerung.WELLEN:
		_in("markt")
		var ort := _wand("o", 4.05) + Vector3.LEFT*0.45
		_leuchtkasten("R&D   /   35 MIN",ort+Vector3.UP*2.35,Vector3.LEFT,2.15,TUERKIS)
		_req("steuerpult",ort,-90,{},false,Vector3.ONE*0.65)
		labor = _punkt(ort + Vector3.UP*1.25 + Vector3.LEFT*0.35,"Impuls · +8 % Grundschaden",6000)
		labor.aktiv = false
		labor.benutzt.connect(_forschen)
	_schleuse()
	# Alte Stationen bekommen nach dem ersten Besuch einen direkten Rückweg.
	_pendel("balkon_ost", "balkon_sued", "Kaue", "Reaktor")
	_pendel("stollen_alt_1", "stollen_krater", "Alter Stollen", "Krater")
	_pendel("gang_lueftung", "gang_funk", "Wetterwarte", "Fernmelde")
	_pendel("gang_wagen", "gang_umlauf", "Lohnhalle", "Hängebank")
	_pendel("galerie", "gang_salon", "Direktion", "Salon")
	_preise()


func _punkt(ort: Vector3, text: String, preis := 0) -> Kaufpunkt:
	var k := Kaufpunkt.new().einrichten(text, preis, bunker.konto)
	k.position = ort
	bunker.add_child(k)
	return k


func _kammer(id: String) -> void:
	var daten: Array = KAMMERN[id]
	var farbe: Color = daten[3]
	_in(id)
	var m := _mitte()
	var gang := BunkerPlan.raum("zugang_" + id)
	var c: Vector2 = gang.rechteck.get_center()
	# Die Mitte der Kühlkammer ist gegenüber ihrem Gang versetzt.
	var richtung := Vector3(c.x, _y, c.y) - m
	var n := Vector3(signf(richtung.x),0,0) if absf(richtung.x) > absf(richtung.z) else Vector3(0,0,signf(richtung.z))
	var basis := Basis(Vector3.UP, atan2(n.x, n.z))
	var tor := Vector3(c.x, _y, c.y) + n * BunkerPlan.SKALA
	var t := Geheimtuer.new()
	t.name = "Siegel_" + id
	t.mit_hebel = true
	bunker.add_child(t)
	t.bauen_wand(bunker, tor, n, 2.84, 2.82, bau.ebene, _stahl, Stoffe.leucht(farbe, 1.2), 0.08, 0.4, 0.5)
	tueren.append(t)
	kammer_tore[id] = [tor, n]
	var h := _punkt(tor + basis * Vector3(1.24,1.3,-1.23), "Schott schließen")
	# Wetterlampe über dem Hebel: zählt, was draußen vor der Tür steht
	var lampe := Wetterlampe.new().bauen(bunker, bau.ebene)
	lampe.name = "Wetterlampe_" + id
	bunker.add_child(lampe)
	lampe.global_transform = Transform3D(Basis(Vector3.UP, atan2(-n.x, -n.z)), h.position + Vector3.UP * 0.45 + n * 0.1)
	lampe.zielen(tor, n)
	kammer_lampen[id] = lampe
	hebel[id] = h
	h.aktiv = false
	h.pruefung = _hebel_frei.bind(t)
	h.benutzt.connect(_schalten.bind(t,h))
	bau.block(h.position,Vector3(0.23,0.42,0.25),_stahl,false)
	bau.block(h.position - basis.x*0.15,Vector3(0.1,0.28,0.1),Stoffe.leucht(farbe,1.5),false)
	_leuchtkasten(Sprache.t(daten[0]).to_upper(), tor + Vector3.UP * 3.04, n, 2.8, farbe, 0.36)
	var k := _punkt(tor + n * 0.34 + Vector3.UP * 1.4, Sprache.t("%s · 1 Universalschlüssel") % Sprache.t(daten[0]))
	k.pruefung = _pruefen.bind(id)
	t.griff = k
	# Separater Kontakt: der Einmal-Kauf bleibt auch beim Wiederöffnen verbraucht.
	var aussen := _punkt(tor + n*0.68 + Vector3.UP*1.4, "Reopen bulkhead" if Sprache.englisch() else "Schott wieder öffnen")
	aussen.reichweite = 1.55
	aussen.aktiv = false
	aussen.pruefung = _aussen_frei.bind(t)
	aussen.benutzt.connect(_schalten.bind(t,h))
	rueckruf[id] = aussen
	t.geoeffnet.connect(func(): aussen.aktiv = false)
	h.benutzt.connect(func(_sp: Spieler): aussen.aktiv = not t.offen)
	if id == "eis":
		var klopfen := _schreck("tuer", tor, -90)
		t.geoeffnet.connect(klopfen.queue_free, CONNECT_ONE_SHOT)
	k.benutzt.connect(_oeffnen.bind(id, t, k))
	for seite: float in [-1, 1]:
		bau.block(tor + basis * Vector3(1.43 * seite, 1.4, 0.07), Vector3(0.09, 2.8, 0.14), Stoffe.leucht(farbe, 0.75), false, rad_to_deg(basis.get_euler().y), false)
	# Schon vor der Entscheidung ist der passive Fund am Türrahmen ablesbar.
	if Steuerung.modus == Steuerung.WELLEN:
		var passiv := Sprache.t(daten[1])
		var schild := _fertig_schild(passiv,tor+n*0.49+Vector3.UP*2.52,n,0.0011,farbe.lightened(0.3))
		schild.shaded = false
		var text := "%s  /  %s" % [Sprache.t(Reliquien.FUNDE[id][0]), Sprache.t(Reliquien.BONUS[id])]
		var vorschau := _fertig_schild(text, tor+n*0.1+Vector3.UP*2.15,n,0.00094,farbe)
		vorschau.shaded = false
		k.benutzt.connect(func(_sp: Spieler): vorschau.queue_free(),CONNECT_ONE_SHOT)
		k.benutzt.connect(func(_sp: Spieler): schild.queue_free(),CONNECT_ONE_SHOT)
	# Die hintere Wand und die Ausstellung zeigen immer zum Eingang.
	var winkel := rad_to_deg(atan2(n.x, n.z))
	_leuchtkasten(daten[2], m - n * 4.18 + Vector3.UP * 3.0, n, 6.3, farbe)
	_schein(m + Vector3.UP * 2.8, farbe, 2.2, 7.5)
	var sockel := m + basis * Vector3(-3.85,1.4,2.97)
	var fund := _kristall("kristall_wand",sockel,winkel+90,0.52,farbe)
	_leuchtkasten("IMPLANTAT",sockel+Vector3.UP*0.96,basis.x,1.94,farbe,0.29)
	var bonus := _punkt(sockel + basis.x*0.48, daten[1])
	bonus.aktiv = false
	beute[id] = bonus
	bonus.benutzt.connect(_nehmen.bind(id, fund))
	bau.kollision(Transform3D(basis,m-n*1.65+Vector3.UP*0.58),Vector3(2.2,1.16,0.9))


func _aussen_frei(sp: Spieler, t: Geheimtuer) -> String:
	if t.offen or t.to_local(sp.global_position).z < 0.1:
		return "-"
	if t.fahrt and t.fahrt.is_running():
		return "Schott fährt"
	return ""


func _hebel_frei(sp: Spieler, t: Geheimtuer) -> String:
	if t.to_local(sp.global_position).z >= -0.8:
		return "-"
	if t.fahrt and t.fahrt.is_running():
		return "Schott fährt"
	if t.offen:
		var team := bunker.grusel.alle_spieler() if bunker.grusel != null else [sp]
		for person: Spieler in team:
			if is_instance_valid(person) and not person.tot:
				var lokal := t.to_local(person.global_position)
				if absf(lokal.x) < t.groesse.x/2 + 0.4 and absf(lokal.z) < 0.85 and absf(lokal.y) < 2.8:
					return "Durchgang belegt"
		for z in bunker.regie.lebend:
			if is_instance_valid(z):
				var p := t.to_local(z.global_position)
				if absf(p.x) < 2.3 and absf(p.z) < 1.3 and absf(p.y) < 3:
					return "Durchgang belegt"
	return ""


func _schalten(sp: Spieler, t: Geheimtuer, h: Kaufpunkt) -> void:
	if t.offen:
		t.schliessen()
	else:
		t.oeffnen()
		# Druckstoß nach draußen, sobald die Platte halb unten ist
		if t.to_local(sp.global_position).z < 0 and _stoss_frei(sp, t.global_position, Schleusen.KAMMER_PAUSE):
			Wetterwache.blasen_spaeter(bunker, Geheimtuer.DAUER * 0.45, t.global_position, t.global_basis.z.normalized(),
					Schleusen.DUESE_WEITE)
	h.text = "Schott schließen" if t.offen else "Schott öffnen"


func _pruefen(_sp: Spieler, id: String) -> String:
	if schluessel == 0:
		return Sprache.t("%s · Schlüssel am Förderkorb kaufen") % Sprache.t(KAMMERN[id][0])
	return ""


func _oeffnen(_sp: Spieler, id: String, tuer: Geheimtuer, k: Kaufpunkt) -> void:
	k.aktiv = false
	schluessel -= 1
	offen[id] = true
	hebel[id].aktiv = true
	beute[id].aktiv = true
	var ab := bunker.get_child_count()
	reliquien.ausstellen(id,tuer.global_basis.z,KAMMERN[id][3])
	var bereich: int = BunkerPlan.raum(id).bereich
	for teil in bunker.get_children().slice(ab):
		if teil is Node3D and not teil is Kaufpunkt:
			teil.reparent(bunker.raumschlaf.halter[bereich])
	tuer.oeffnen()
	if id == "echo" and bunker.grusel and Grubengrusel.an:
		var echo := bunker.create_tween()
		echo.tween_interval(Geheimtuer.DAUER+1.6)
		echo.tween_callback(_fremdstimme.bind(tuer))
	_preise()
	bunker.hud.ansage(Sprache.t("%s · Schlüssel übrig: %d") % [Sprache.t(KAMMERN[id][0]), schluessel], KAMMERN[id][3])


func _fremdstimme(tuer: Geheimtuer) -> void:
	var sp := bunker.spieler
	if not is_instance_valid(sp) or sp.tot or sp.global_position.distance_squared_to(tuer.global_position)>100.0:
		return
	bunker.grusel.schreck("fluestern")
	var zahl := bunker.grusel.alle_spieler().size()
	var zeile := "03:12   /   %d badges. %d voices." if Sprache.englisch() else "03:12   /   %d Ausweise. %d Stimmen."
	bunker.hud.ansage(zeile % [zahl,zahl+1],KAMMERN.echo[3])


func _nehmen(sp: Spieler, id: String, fund: MeshInstance3D) -> void:
	beute[id].aktiv = false
	fund.queue_free()
	match id:
		"eis": sp.gesundheit.verzoegerung = maxf(0.4, sp.gesundheit.verzoegerung - 0.6)
		"kapelle": bunker.regie.kill.connect(_pakt)
		"null": sp.sprint_faktor *= 1.08
		"echo": sp.sicht_faktor *= 0.85
		"exo":
			sp.gesundheit.maximum += 20
			sp.gesundheit.heilen(20)
		"gold": bunker.regie.welle_beginnt.connect(_dividende)
	bunker.hud.ansage(Sprache.t(KAMMERN[id][1]), KAMMERN[id][3])


func _pakt(_z: Zombie, _zone: StringName) -> void:
	kills += 1
	if kills % 9 == 0 and not bunker.spieler.tot:
		bunker.spieler.gesundheit.heilen(20)


func _dividende(_welle: int) -> void:
	bunker.konto.gutschrift(150)


func _schluesselautomat(p: Vector3, n: Vector3) -> void:
	_leuchtkasten("UNIVERSALSCHLÜSSEL", p + Vector3.UP * 2.25, n, 2.5, GLUT, 0.38)
	bau.block(p + Vector3.UP * 1.1, Vector3(0.88, 1.95, 0.36), _stahl)
	bau.block(p + Vector3.UP * 1.4 + n * 0.2, Vector3(0.54, 0.18, 0.04), Stoffe.leucht(GLUT, 1.4), false)
	var k := _punkt(p + Vector3.UP * 1.4 + n * 0.3, "")
	k.benutzt.connect(_kaufen)
	automaten.append(k)


func _kaufen(_sp: Spieler) -> void:
	schluessel += 1
	gekauft += 1
	_preise()
	bunker.hud.ansage(Sprache.t("Universalschlüssel × %d") % schluessel, GLUT)


func schluessel_noetig() -> bool:
	return schluessel + offen.size() < KAMMERN.size()


func _preise() -> void:
	if is_instance_valid(generator):
		generator.text = Sprache.t("Notstrom starten · 6 Kills in der Lohnhalle für 1 Schlüssel") if schluessel_noetig() else ("Backup power · 6 kills here for 1,250 points" if Sprache.englisch() else "Notstrom · 6 Kills hier für 1250 Punkte")
	for k in automaten:
		k.text = Sprache.t("Schlüssel kaufen · Besitz %d") % schluessel
		k.kosten = 1250 + 750 * gekauft
		k.aktiv = schluessel_noetig()


func _schleuse() -> void:
	_in("eingang")
	_schluesselautomat(_wand("s", 10.4) + Vector3.FORWARD * 0.23, Vector3.FORWARD)
	var p := BunkerPlan.START + Vector3.FORWARD * 1.15
	p.y = 0
	for i in 3:
		var podest := p + Vector3(3.9 + 1.35 * i, 0, 0.45)
		var farbe: Color = [TUERKIS, GLUT, Color("f05342")][i]
		bau.block(podest + Vector3.UP * 0.53, Vector3(1.15, 1.06, 0.72), _stahl)
		bau.block(podest + Vector3.UP * 1.07, Vector3(1.16, 0.04, 0.74), Stoffe.leucht(farbe, 1.5), false)
		_req("kiste_stahl", podest + Vector3.UP * 1.1, 0, {}, false, Vector3.ONE * 1.1)
		var titel: String = ["+10 Leben", "+250 Punkte", "+5 % Sprint"][i]
		_leuchtkasten(titel, podest + Vector3(0, 0.79, 0.38), Vector3.BACK, 1.12, farbe, 0.24)
		var k := _punkt(podest + Vector3.UP * 1.36, Sprache.t("Eine Startkiste wählen · %s") % Sprache.t(titel))
		if Steuerung.modus==Steuerung.WELLEN:
			var namen := ["PULSE", "GOLD RUSH", "RIFT"]
			var effekt: String = (["Heal & shield","Bonus points","Freeze enemies"] if Sprache.englisch() else ["Heilung & Schild","Bonuspunkte","Gegner einfrieren"])[i]
			_leuchtkasten(namen[i],podest+Vector3(0,1.98,0.12),Vector3.BACK,1.23,farbe,0.27)
			k.text = "%s · %s · %s" % [namen[i],effekt,Sprache.t(titel)]
		k.benutzt.connect(_auswahl.bind(i))
		startwahl.append(k)
	_leuchtkasten("01   /   WÄHLE EINE KISTE   →", p + Vector3(5.25, 2.45, 0.45), Vector3.BACK, 4.1, GLUT)
	if Steuerung.modus == Steuerung.WELLEN:
		var ort := p + Vector3(-3.9,1.35,0.5)
		bau.block(ort - Vector3.UP*0.36,Vector3(1.25,1.98,0.66),_stahl)
		bau.block(ort + Vector3.BACK*0.35,Vector3(0.91,0.42,0.04),Stoffe.leucht(TUERKIS,1.4),false)
		_leuchtkasten("EXIT   /   35 MIN",ort + Vector3.UP*1.1,Vector3.BACK,2.1,TUERKIS)
		ausgang = _punkt(ort + Vector3.BACK*0.43,"Extraction")
		ausgang.pruefung = _abfahrt_frei
		ausgang.benutzt.connect(_abfahrt)
	var warn := Stoffe.leucht(Color("ff641e"), 1.7)
	for seite: float in [-1, 1]:
		var rand := p + Vector3.RIGHT * seite * 2.45
		bau.block(rand + Vector3.UP * 1.9, Vector3(0.26, 3.8, 0.46), _stahl, false)
		bau.block(rand + Vector3.UP * 2.1 + Vector3.BACK * 0.24, Vector3(0.07, 2.6, 0.04), warn, false)
		var blende := bau.block(p + Vector3(seite * 1.17, 1.8, 0), Vector3(2.34, 3.6, 0.1), Stoffe.wellblech(Color("343b40")), false)
		blenden.append(blende)
		_kristall("kristall_wand", BunkerPlan.SCHACHT + Vector3(seite * 3.3, 3.8, 3.56), 0, 1.45, GLUT)
		for i in 5:
			bau.block(p + Vector3(seite * 1.06, 0.013, -i * 0.66), Vector3(0.085, 0.018, 0.41), warn, false, 0, false)
	_leuchtkasten("09   /   QUARANTÄNE", p + Vector3.UP * 3.83, Vector3.BACK, 5.2, GLUT)
	_leuchtkasten("← BRECHER    /    KAUE →", BunkerPlan.SCHACHT + Vector3(0, 3.18, 3.45), Vector3.BACK, 4.65, TUERKIS)
	_leuchtkasten("KRISTALLGRUBE   ↓   HINTER DIR", BunkerPlan.SCHACHT + Vector3(0, 2.71, 3.45), Vector3.BACK, 4.65, GLUT, 0.34)
	_schein(BunkerPlan.SCHACHT + Vector3(0, 4.6, 4.3), GLUT, 1.7, 7)


func freigeben() -> void:
	if not bunker.regie.kill.is_connected(_echo):
		bunker.regie.kill.connect(_echo)
	verschluss.text = "Echo contract · Stop reinforcements" if Sprache.englisch() else "Echo-Auftrag · Nachschub sperren"
	bunker.hud.ansage(Sprache.t("Extraction · Startschleuse  /  Weiterforschen · Schwarzmarkt"), TUERKIS)
	if labor:
		labor.aktiv = true
	if Tonband.besitzer == 0 or Tonband.besitzer == bunker.get_instance_id():
		Tonband.sprechen(bunker, "Evacuation available at the supply cases. Stay for experimental upgrades in the black market.")


func _abfahrt_frei(sp: Spieler) -> String:
	if not bunker.regie.ausfahrt:
		return "Extraction ab 35 Minuten"
	if bunker.chor and bunker.chor.aktiv and bunker.chor.logik.finale in [Chor.Finale.AUSFAHRT, Chor.Finale.ENDE]:
		return "Finale in progress" if Sprache.englisch() else "Finale läuft"
	if bunker.regie.endkampf or sp.platz != null:
		return "Erst Kampf beenden oder absteigen"
	ausgang.text = "Bestätigen · Runde beenden" if bunker.regie.statistik.zeit < bestaetigen_bis else "Extraction anfordern"
	return ""


func _abfahrt(_sp: Spieler) -> void:
	if bunker.regie.statistik.zeit < bestaetigen_bis:
		bunker.regie.evakuieren()
	else:
		bestaetigen_bis = bunker.regie.statistik.zeit + 6.0
		bunker.hud.ansage(Sprache.t("Noch einmal bestätigen, um die Runde zu beenden"), TUERKIS)


func _forschen(sp: Spieler) -> void:
	rang += 1
	sp.anzug.forschung = mini(3, rang)
	match rang % 3:
		1: sp.schaden_faktor += 0.08
		2:
			sp.gesundheit.maximum += 8
			sp.gesundheit.heilen(8)
		0: sp.gesundheit.rate += 1.5
	bunker.hud.terminal.melden(("R&D  /  %02d" % rang),Sprache.t(labor.text),TUERKIS)
	labor.kosten += 2500
	labor.text = ["Impuls · +8 % Grundschaden","Gewebe · +8 Leben","Serum · +1,5 Heilung/s"][rang % 3]


func _auswahl(sp: Spieler, i: int) -> void:
	for k in startwahl:
		k.aktiv = false
	match i:
		0:
			sp.gesundheit.maximum += 10
			sp.gesundheit.heilen(10)
		1: bunker.konto.gutschrift(250)
		2: sp.sprint_faktor *= 1.05
	if bunker.nacht: bunker.nacht.ausruesten(i)
	if Steuerung.guide and bunker.chor != null and bunker.chor.aktiv and not bunker.chor.logik.gebaut_fertig():
		bunker.hud.ansage(Sprache.t("Hauptschalter · Turbinenhalle"), GLUT)   # Kapitel 1 der Geschichte (quest/chorwerk.gd)
	elif Steuerung.guide and Steuerung.modus == Steuerung.WELLEN and bunker.chor != null and bunker.chor.schlaeft():
		bunker.hud.ansage(Sprache.t("Schichtmarke · Markenbrett"), GLUT)   # freie Schicht: die Geschichte wartet am Grubenfunk
	elif Steuerung.guide and Steuerung.modus == Steuerung.WELLEN and bunker.quest.logik.gehoert.is_empty():
		bunker.hud.ansage(Sprache.t("Band 1 · Einfahrt"), GLUT)
		Tonband.sprechen(bunker, "Gold marks your next objective. Find the recorder here. The crystal remembers voices. The machines run on them.")


func start() -> void:
	bunker.regie.welle_beginnt.connect(reliquien._wechsel)
	if Steuerung.modus == Steuerung.WELLEN:
		bunker.regie.boss_besiegt.connect(reliquien.bosskern)
		bunker.resonanzkammer.etagensiege = reliquien.anzahl_siege
	var animation := bunker.create_tween().set_parallel()
	for i in blenden.size():
		var tor := blenden[i]
		animation.tween_property(tor, "position:x", signf(tor.position.x) * 3.7, 1.15).set_trans(Tween.TRANS_SINE)
		animation.tween_callback(tor.queue_free).set_delay(1.16)
	var torlaut := AudioStreamPlayer.new()
	torlaut.stream = Klang.schott()
	torlaut.volume_db = -12
	torlaut.pitch_scale = 0.65
	bunker.add_child(torlaut)
	torlaut.finished.connect(torlaut.queue_free)
	torlaut.play()
	if bunker.nacht:
		bunker.nacht.einfahrt()
		bunker.hud.ansage("42 went down. 43 signals returned.\nChoose one case on your right →" if Sprache.englisch() else "42 eingefahren. 43 Signale empfangen.\nWähle rechts eine Kiste →",GLUT)
		return
	bunker.hud.ansage(Sprache.t("Schicht 09 · 42 eingefahren. Keiner zurück.\nStartkisten rechts · 1 Schlüssel erhalten"), GLUT)


func _markt() -> void:
	_in("haengebank")
	var wand := _wand("s", 14.0)
	rueckweg = wand + Vector3(0, 0.1, -1.65)
	_leuchtkasten("SCHWARZMARKT  ↑", wand + Vector3.UP * 2.94, Vector3.FORWARD, 3.2, TUERKIS)
	korb = Platz.new()
	korb.titel = Sprache.t("Lastenaufzug")
	bunker.add_child(korb)
	korb.position = wand + Vector3(0,0.12,-1.12)
	var aufbau := Bau.new(korb)
	aufbau.ebene = bau.ebene
	aufbau.block(Vector3(0,-0.09,0),Vector3(1.86,0.16,1.65),_stahl,false)
	for seite in [-1,1]:
		var x: float = seite*0.88
		bau.block(wand+Vector3(x,3.2,-0.23),Vector3(0.13,6.4,0.14),_stahl,false)
		aufbau.block(Vector3(x,0.95,0),Vector3(0.07,0.07,1.64),Stoffe.warnstreifen(),false)
		for z in [-0.73,0.73]:
			aufbau.block(Vector3(x,0.46,z),Vector3(0.07,0.92,0.07),_stahl,false)
	einlass = _punkt(wand + Vector3(0, 1.4, -0.5), "Marktschleuse betreten")
	# Die Händlerloge sitzt oberhalb der geschlossenen Aufzugswand.
	bau.block(_wand("s",14,1.6)+Vector3.BACK*0.18,Vector3(11.2,3.2,0.36),Stoffe.wellblech(Color("263333")))
	for x in [8.5,10.3,17.7,19.5]:
		bau.block(_wand("s",x,3.9),Vector3(0.22,7.8,0.35),_stahl,false)
	_leuchtkasten("KLUB 09    /    FREIHAFEN",_wand("s",14,7.28),Vector3.FORWARD,8,TUERKIS,0.72)
	_in("markt")
	for x in [2.26,8.94]:
		bau.block(_wand("n",x,2),Vector3(4.52,4,0.18),Stoffe.glas(Color(0.08,0.24,0.3,0.48)))
	rolltor = bau.block(_wand("n",5.6,1.32),Vector3(2.16,2.64,0.11),Stoffe.wellblech(Color("354142")),false)
	bau.block(_wand("n",5.6,3.32),Vector3(2.16,1.36,0.18),_stahl)
	# Die Fahrgäste sitzen während der Fahrt fest. Der Spalt bleibt für Fußgänger gesperrt.
	bau.kollision(rolltor.transform,Vector3(2.16,2.64,0.11))
	for x in [0.1, 1.8, 4.4, 6.8, 9.4, 11.1]:
		bau.block(_wand("n", x, 2), Vector3(0.15, 4, 0.25), _stahl, false)
	var m := _mitte()
	einlass.pruefung = _seite.bind(false)
	einlass.benutzt.connect(_aufzug.bind(m + Vector3(0, 0.1, -1.5)))
	_schein(m + Vector3.UP * 2.85, TUERKIS, 2.6, 8)
	_leuchtkasten("NO CREDIT", _wand("s", 5.6, 3), Vector3.FORWARD, 6.7, TUERKIS)
	_schluesselautomat(_wand("s", 2.3) + Vector3.FORWARD * 0.25, Vector3.FORWARD)
	_req("bar_tresen", m + Vector3(0, 0, 2.4), 180)
	_req("fernschreiber", m + Vector3(3.5, 0, 2.5), 180, {}, false)
	_req("flaschenwand", m + Vector3(0, 0, 3.9), 180, {}, false)
	if Steuerung.modus == Steuerung.WELLEN:
		_leuchtkasten("09   /   VIP",m+Vector3(3.5,2.1,2.36),Vector3.FORWARD,1.45,TUERKIS)
		var vip := _punkt(m+Vector3(3.5,1.28,1.95),"09 · VIP / DEFCON")
		vip.pruefung = func(_sp: Spieler) -> String:
			if bunker.klub.ruf >= 4 or bunker.regie.statistik.zeit >= 3600: return ""
			return "4 deals with Bajo" if Sprache.englisch() else "4 Geschäfte mit Bajo"
		vip.benutzt.connect(func(sp: Spieler): bunker.klub.betreten(sp,"null"))
		var bajo := preload("res://assets/bunker/bajo.glb").instantiate() as Node3D
		bunker.add_child(bajo)
		bajo.position = m + Vector3(0,0,3.04)
		bajo.rotation.y = PI
		_leuchtkasten("KLUB 09   /   SAMO ZA ČLANOVE",m+Vector3(0,2.77,2.48),Vector3.FORWARD,4.3,GLUT)
		_leuchtkasten("BAJO   /   09",m+Vector3(0,0.82,1.88),Vector3.FORWARD,1.34,TUERKIS,0.26)
		for teil in bajo.find_children("*","MeshInstance3D",true,false):
			teil.layers = bau.ebene
		tresen = _punkt(m + Vector3(0,1.64,2.52),Sprache.t("Bajo · Handel und Aufträge"))
		tresen.reichweite = 3.45
		tresen.benutzt.connect(func(sp: Spieler): bunker.klub.betreten(sp,"bajo"))
		_spieltisch(m + Vector3(-1.75,0,-0.83))
	_leuchtkasten("MEDIZIN", m + Vector3(1.69, 1.48, 2.3), Vector3.FORWARD, 1.7, GLUT)
	var heilung := _punkt(m + Vector3(1.69, 1.3, 2), "Vollständig heilen", 100)
	heilung.pruefung = func(sp: Spieler): return "Gesund" if sp.gesundheit.anteil() >= 1.0 else ""
	heilung.benutzt.connect(func(sp: Spieler): sp.gesundheit.heilen(sp.gesundheit.maximum))
	bunker.munitionsschrank(_wand("o", 4.2), Vector3.LEFT)
	_ausgang(3.1, "Hängebank", rueckweg, BunkerPlan.HAENGEBANK)
	_ausgang(8.1, "Fernmelde", _ziel("gang_funk"), BunkerPlan.FUNK)


## Mitte des Filzes statt eines schwebenden Punkts am Rand. Von allen Seiten bedienbar.
func _spieltisch(tisch: Vector3) -> void:
	_req("pokertisch",tisch,0,{},false,Vector3(0.65,1,0.65))
	_klotz(tisch,Vector3(1.48,0.86,1.48))
	_schein(tisch+Vector3.UP*2.35,Color("ffb065"),1.65,3.8)
	var schild := tisch+Vector3.UP*2.58
	for x in [-0.62,0.62]:
		bau.block(schild+Vector3(0,1,x),Vector3(0.018,2,0.018),_stahl,false)
	for n in [Vector3.RIGHT,Vector3.LEFT]:
		_leuchtkasten("CASINO   /   21",schild,n,1.74,GLUT,0.32)
	var weiss := Stoffe.farbe(Color("eee4cb"))
	var rot := Stoffe.farbe(Color("8f2823"))
	for j in 3:
		var winkel := TAU*j/3.0
		var basis := Basis(Vector3.UP,winkel)
		for i in 2:
			var karte := tisch+basis*Vector3(0.12*i,0.85,0.57)
			bau.block(karte,Vector3(0.092,0.005,0.15),weiss,false,rad_to_deg(winkel)+i*9,false)
			bau.block(karte+Vector3.UP*0.004,Vector3(0.04,0.005,0.04),rot if i else _dunkel,false,45,false)
		for i in 3:
			bau.block(tisch+basis*Vector3(-0.2+i*0.074,0.87+i*0.012,0.6),Vector3(0.066,0.05+i*0.024,0.066),rot if i else weiss,false)
	casino = _punkt(tisch + Vector3.UP*0.96,Sprache.t("Casino · Karten und Schmuggel"))
	casino.reichweite = 2.85
	casino.benutzt.connect(func(sp: Spieler): bunker.klub.betreten(sp,"casino"))


func _ausgang(x: float, titel: String, ziel: Vector3, gebiet: int) -> void:
	var p := _wand("n", x)
	_leuchtkasten("↑ " + Sprache.t(titel).to_upper(), p + Vector3.UP * 2.6, Vector3.BACK, 3.2, TUERKIS)
	bau.block(p + Vector3.UP * 1.22, Vector3(2.1, 2.44, 0.15), _stahl, false)
	var k := _punkt(p + Vector3(0, 1.4, 0.3), Sprache.t("Zurück · %s") % Sprache.t(titel))
	if gebiet == BunkerPlan.HAENGEBANK:
		rueckpunkt = k
	k.pruefung = _ausgang_frei.bind(gebiet)
	k.benutzt.connect(_fahrt.bind(ziel))
	# Schleuse mit Blick: Lampe über der Tür zählt am Ankunftsort, der Spähschirm daneben zeigt ihn von oben
	ausgangsziele.append(ziel)
	var lampe := Wetterlampe.new().bauen(bunker, bau.ebene, 0.5)
	lampe.name = "Wetterlampe_" + titel
	bunker.add_child(lampe)
	lampe.position = p + Vector3(0, 2.2, 0.12)
	lampe.zielen(ziel, Vector3.ZERO, Schleusen.LAMPE_WEITE)
	ausgangslampen.append(lampe)
	var schirm := Spaehschirm.new().bauen(bunker, ziel, titel, bau.ebene)
	bunker.add_child(schirm)
	schirm.position = p + Vector3(-1.6, 1.55, 0.2)
	spaeher.append(schirm)


func _ziel(raum: String) -> Vector3:
	var r := BunkerPlan.raum(raum)
	var m: Vector2 = r.rechteck.get_center()
	return Vector3(m.x, r.y + 0.1, m.y)


func _pendel(a: String, b: String, links: String, rechts: String) -> void:
	_station(a, b, rechts)
	_station(b, a, links)


func _station(von: String, nach: String, titel: String) -> void:
	_in(von)
	var n := Vector3.RIGHT if _r.size.y > _r.size.x else Vector3.BACK
	if von in ["galerie", "gang_funk", "gang_lueftung", "gang_wagen", "gang_umlauf"]:
		n = Vector3.RIGHT
	var p := _mitte() - n * (_r.size.x if n == Vector3.RIGHT else _r.size.y) * 0.5
	if von == "galerie":
		p.z -= 1.35
	_leuchtkasten("⇄ " + Sprache.t(titel).to_upper(), p + Vector3.UP * 2.1, n, 2.1, TUERKIS, 0.34)
	_req("alarmkasten", p + Vector3.UP * 1.25, 90 if n == Vector3.RIGHT else 0, {}, false)
	var k := _punkt(p + n * 0.3 + Vector3.UP * 1.4, Sprache.t("Resonanzsprung · %s") % Sprache.t(titel))
	k.pruefung = _frei.bind(BunkerPlan.raum(nach).bereich)
	k.benutzt.connect(_fahrt.bind(_ziel(nach)))
	sprungziele.append([p, _ziel(nach)])


func _frei(sp: Spieler, gebiet: int) -> String:
	if sp.platz != null:
		return "Zuerst absteigen"
	return "" if bunker.offen.get(gebiet, false) else "Ziel zuerst freischalten"


func _aufzug(sp: Spieler, ziel: Vector3) -> void:
	if not korb.besetzen(sp):
		return
	einlass.aktiv = false
	var unten := korb.position
	var oben := Vector3(unten.x,ziel.y,unten.z)
	var tor := rolltor.position
	Effekte.klang_bei(bunker,Klang.schott(),unten,-8,0.72)
	var fahrt := korb.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	fahrt.tween_interval(Platz.EINSTIEG)
	fahrt.tween_property(korb,"position",oben,1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fahrt.parallel().tween_property(rolltor,"position",tor+Vector3.UP*2.5,0.85).set_delay(0.95)
	fahrt.tween_property(korb,"position",ziel,0.91).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fahrt.tween_callback(korb.raeumen.bind(ziel))
	fahrt.tween_property(korb,"position",oben,0.8)
	fahrt.tween_property(rolltor,"position",tor,0.65)
	fahrt.parallel().tween_property(korb,"position",unten,1.25)
	fahrt.tween_callback(einlass.set.bind("aktiv",true))


func _fahrt(sp: Spieler, ziel: Vector3) -> void:
	if sp.platz != null or sp.tot:
		return
	sp.velocity = Vector3.ZERO
	sp.global_position = ziel
	sp.reset_physics_interpolation()
	Effekte.klang_bei(bunker, Klang.schott(), ziel, -10, 1.4)
	# Ankunft aus der Schleuse: Druckstoß rundherum (lädt je Ankunftsort nach)
	if _stoss_frei(sp, ziel, Schleusen.ANKUNFT_PAUSE):
		Wetterwache.blasen(bunker, ziel, Vector3.ZERO, Schleusen.ANKUNFT_WEITE)


## Darf der Druckstoß an diesem Ort wieder blasen? Merkt sich dann die Pause (Spielzeit des Spielers).
func _stoss_frei(sp: Spieler, ort: Vector3, pause: float) -> bool:
	var jetzt := sp.tarnung.uhr if sp and sp.tarnung else 0.0
	var schluessel := Vector3i(ort.round())
	if jetzt < float(_stoss_ab.get(schluessel, -1.0)):
		return false
	_stoss_ab[schluessel] = jetzt + pause
	return true


## Faire Regie (Bunker.sperrpunkte): Wo darf gerade kein Zombie einsteigen, weil der Spieler dort gleich hinkommt?
## Im Markt die Ankunftsorte beider Ausgänge, in einer offenen Kammer ihre Tür, an einer Station des Resonanzsprungs
## ihr Ziel.
func sperrpunkte(ort: Vector3) -> Array[Vector3]:
	var punkte: Array[Vector3] = []
	if _im_markt(ort):
		punkte.append_array(ausgangsziele)
	for id: String in kammer_tore:
		var r := BunkerPlan.raum(id)
		var gang := BunkerPlan.raum("zugang_" + id)
		var flach := Vector2(ort.x, ort.z)
		var drin: bool = (r.rechteck as Rect2).grow(0.5).has_point(flach) or (gang.rechteck as Rect2).grow(0.5).has_point(flach)
		if drin and absf(ort.y - r.y) < Schleusen.LAMPE_HOEHE:
			punkte.append(kammer_tore[id][0])
	for paar: Array in sprungziele:
		var p: Vector3 = paar[0]
		if Vector2(ort.x - p.x, ort.z - p.z).length() < Schleusen.SPRUNG_NAH and absf(ort.y - p.y) < Schleusen.LAMPE_HOEHE:
			punkte.append(paar[1])
	return punkte


func _im_markt(ort: Vector3) -> bool:
	return ort.y > BunkerPlan.ETAGE_HOEHE + 2.5 and (BunkerPlan.raum("markt").rechteck as Rect2).has_point(Vector2(ort.x, ort.z))


func _seite(sp: Spieler, innen: bool) -> String:
	if sp.platz != null:
		return "Zuerst absteigen"
	return "" if _im_markt(sp.position) == innen else "-"


func _ausgang_frei(sp: Spieler, gebiet: int) -> String:
	if _seite(sp, true) != "":
		return "-"
	if gebiet == BunkerPlan.HAENGEBANK:
		return ""
	return _frei(sp, gebiet)


## Zwei voneinander versetzte Aggregate teilen die lange Sichtachse der Lohnhalle.
func _generatoren() -> void:
	_in("lohnhalle")
	for i in 2:
		var p := Vector3(1.2 + 7.2*i, _y, -24.0 + 3.2*i)
		_req("turbosatz", p, 0, {}, false, Vector3.ONE * 0.58)
		_klotz(p, Vector3(1.74, 2.03, 6.38))
		for seite: float in [-1, 1]:
			bau.block(p + Vector3(seite * 1.1, 0.015, 0), Vector3(0.1, 0.02, 6.7), Stoffe.warnstreifen(), false)
	var pult := Vector3(1.2, _y, -20.5)
	_leuchtkasten("NE DIRAJ. RADIO JE JUČER.", pult + Vector3(0,0.64,0.67), Vector3.BACK,1.15,GLUT,0.18)
	_req("steuerpult", pult, 0, {}, false, Vector3.ONE * 0.7)
	# Sechs Röhren am Maschinenrahmen zeigen den Fortschritt auch von der Galerie.
	var rahmen := pult + Vector3(0,2.38,-0.39)
	bau.block(rahmen,Vector3(2.62,1.56,0.19),_dunkel,false)
	for seite: float in [-1,1]:
		bau.block(rahmen+Vector3(seite*1.25,-0.76,0),Vector3(0.12,3.2,0.23),_stahl,false)
		bau.block(rahmen+Vector3(0,seite*0.68,0.13),Vector3(2.37,0.09,0.18),Stoffe.warnstreifen(),false)
	for i in 6:
		var ort := rahmen+Vector3((i-2.5)*0.39,0.16,0.18)
		bau.zylinder(ort,0.147,0.82,_stahl,Vector3.UP,false,10)
		echo_zellen.append(bau.zylinder(ort,0.151,0.62,_dunkel,Vector3.UP,false,10))
	_leuchtkasten("AUX   /   6 ECHOS", rahmen+Vector3(0,-0.42,0.15), Vector3.BACK, 2.19, GLUT, 0.28)
	generator = _punkt(pult + Vector3.UP * 1.3, "Notstrom starten · 6 Kills in der Lohnhalle für 1 Schlüssel")
	generator.benutzt.connect(_anlassen)


func _anlassen(_sp: Spieler) -> void:
	generator.aktiv = false
	restladung = 6
	for zelle in echo_zellen:
		zelle.material_override = Stoffe.leucht(GLUT,0.5)
	bunker.regie.kill.connect(_laden)
	Tarnung.laerm(bunker.get_tree(), generator.global_position, 32)
	bunker.hud.ansage(Sprache.t("Die Maschinen laufen mit den Stimmen der Toten. Halte die Lohnhalle!"), GLUT)


func _laden(_z: Zombie, _zone: StringName) -> void:
	var p := bunker.spieler.global_position
	if BunkerPlan.bereich_von(p) != BunkerPlan.LOHNHALLE or not (BunkerPlan.raum("lohnhalle").rechteck as Rect2).has_point(Vector2(p.x, p.z)):
		return
	if restladung <= 0:
		return
	restladung -= 1
	echo_zellen[5-restladung].material_override = Stoffe.leucht(TUERKIS,2.1)
	if restladung > 0:
		bunker.hud.ansage(Sprache.t("Notstrom · %d / 6 Echos") % (6 - restladung), GLUT)
		return
	bunker.regie.kill.disconnect(_laden)
	if schluessel_noetig():
		schluessel += 1
		_preise()
		bunker.hud.ansage(Sprache.t("Notstrom online · +1 Universalschlüssel"), TUERKIS)
	else:
		bunker.konto.gutschrift(1250)
		bunker.hud.ansage(Sprache.t("Notstrom online · +1250 Punkte"), TUERKIS)
