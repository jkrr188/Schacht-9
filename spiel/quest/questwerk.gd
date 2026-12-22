class_name Questwerk
extends Node
## Die Geheimquest „Die letzte Schicht“ im Bunker (bunker.quest; Zahlen und Rechenlogik ohne Szene in LetzteSchicht).
## Verbindet die Geräte, die der Questbau in die Stationen gestellt hat (Tonbänder, Stellräder, Klangstäbe, Haspel),
## und führt den Ablauf: zuhören, Schieber stellen, Tonfolge schlagen, Haspel verteidigen, Obersteiger, Mutterader,
## Sieg. Steht außerhalb des Raumschlafs: Der Lauf der Haspel und das Finale dürfen nicht mit einem Bereich einschlafen.
## Für mehrere Spieler gebaut: Wer bei der Haspel steht und wen die Ader angreift, läuft über alle_spieler().
## Im Run gibt es die Quest nicht (der Run hat sein eigenes Ziel), die Geräte bleiben stumm.

signal geaendert

const FARBE := Color(0.55, 0.92, 1.0)
const BRUT_ORTE := [[30.0, 1.0], [64.0, 1.0], [48.0, 0.5], [85.0, 1.2], [15.0, 0.6]]   ## Steg: Winkel, Lage (um die Brücke)
const SIEG_TEXT := "Die Mutterader ist zerschlagen. Schacht 9 hat Ruhe."

var bunker: Bunker
var logik := LetzteSchicht.new()
var aktiv := true
var baender: Array[Tonband] = []
var raeder := {}                       ## Kennung → Stellrad
var staebe: Array[Klangstab] = []
var haspel: Haspel
var ader: Mutterader
var obersteiger: Zombie
var fuehrer_gerufen := false
var untertitel: Tonbandtext
var haspel_stand := 0.0
var brut: Array[Zombie] = []

var _zufall := RandomNumberGenerator.new()
var _pfropfen: Node3D
var _seil: MeshInstance3D
var _seil_oben := Vector3.ZERO         ## Rolle am Ausleger
var _unten := Vector3.ZERO             ## Pfropfen in der Ader
var _oben := Vector3.ZERO              ## Pfropfen unter dem Ausleger
var _bis_brut := 4.0
var _bis_laerm := 0.0
var _warten := -1.0                    ## Sekunden bis zum nächsten Auftritt (Obersteiger, Ader, Sieg)
var _prozent := -1
var _zettel: Schichtzettel


func einrichten(b: Bunker) -> Questwerk:
	bunker = b
	_zufall.randomize()
	logik.wuerfeln(_zufall)
	aktiv = Steuerung.modus != Steuerung.RUN
	var teile: Dictionary = b.anker.get("quest", {})
	for band: Tonband in teile.get("baender", []):
		baender.append(band)
		band.angeworfen.connect(band_anwerfen)
		band.spricht.connect(_band_spricht)
		band.punkt.aktiv = aktiv
	for rad: Stellrad in teile.get("raeder", []):
		raeder[rad.kennung] = rad
		rad.stellen_sofort(int(logik.schieber_ist[rad.kennung]))
		rad.gedreht.connect(rad_drehen)
		rad.punkt.aktiv = aktiv
	for stab: Klangstab in teile.get("staebe", []):
		staebe.append(stab)
		stab.geschlagen.connect(stab_schlagen)
		stab.punkt.aktiv = aktiv
	haspel = teile.get("haspel")
	if haspel != null:
		haspel.angeworfen.connect(haspel_anwerfen)
		haspel.punkt.aktiv = aktiv
	_pfropfen = teile.get("pfropfen")
	_seil = teile.get("seil")
	_seil_oben = teile.get("seil_oben", Vector3.ZERO)
	_unten = teile.get("pfropfen_unten", Vector3.ZERO)
	_oben = teile.get("pfropfen_oben", Vector3.ZERO)
	_pfropfen_stellen(0.0)
	if b.anker.has("mutterader"):
		ader = Mutterader.new().einrichten(b, alle_spieler)
		b.add_child(ader)
		ader.global_position = b.anker.mutterader
		ader.zerschlagen.connect(_ader_zerschlagen)
	if b.hud != null:
		untertitel = Tonbandtext.new()
		b.hud.add_child(untertitel)
		for kind in b.hud.get_children():
			if kind is Schichtzettel:
				_zettel = kind
				geaendert.connect(_zettel.zeigen)
	return self


func _ready() -> void:
	set_process(false)


func alle_spieler() -> Array:
	if bunker.grusel != null:
		return bunker.grusel.alle_spieler()
	return [bunker.spieler] if is_instance_valid(bunker.spieler) else []


func _ansage(text: String, farbe := FARBE) -> void:
	if bunker.hud != null:
		bunker.hud.ansage(text, farbe)


## Zeilen für den Schichtzettel im HUD.
func zettel() -> PackedStringArray:
	var z := logik.zettel(Sprache.t)
	if logik.schritt == LetzteSchicht.Schritt.VERTEIDIGEN and z.size() > 1:
		z[1] = tr("· Bleib bei der Haspel: %d %%") % int(100.0 * haspel_stand / LetzteSchicht.HASPEL_DAUER)
	return z


## Spult die Quest über ihre eigenen Schritte vor, höchstens bis das Seil oben ist (Sichtkontrolle in foto.gd, Tests).
## Danach geht es nur weiter, wenn der Obersteiger fällt.
func vorspulen(bis: int) -> void:
	if not aktiv:
		return
	if bis >= LetzteSchicht.Schritt.SUCHEN and logik.schritt == LetzteSchicht.Schritt.VERBORGEN:
		logik.band_hoeren(0)
	if bis >= LetzteSchicht.Schritt.HASPEL and not logik.haspel_frei():
		for kennung: String in LetzteSchicht.SCHIEBER:
			for i in LetzteSchicht.STUFEN:
				if logik.schieber_fertig or logik.schieber_ist[kennung] == logik.schieber_soll[kennung]:
					break
				rad_drehen(kennung)
		logik.folge_ist.clear()
		for nummer: int in logik.folge_soll.duplicate():
			stab_schlagen(nummer)
	if bis >= LetzteSchicht.Schritt.VERTEIDIGEN and logik.schritt == LetzteSchicht.Schritt.HASPEL:
		haspel_anwerfen()
	if bis >= LetzteSchicht.Schritt.OBERSTEIGER and logik.schritt == LetzteSchicht.Schritt.VERTEIDIGEN:
		seil_oben()
	geaendert.emit()



# --- Tonbänder -------------------------------------------------------------------------------------------------------

## Ein Band läuft an (ein anderes, das gerade läuft, hält an).
func band_anwerfen(nummer: int) -> void:
	if not aktiv or nummer < 0 or nummer >= baender.size():
		return
	for band in baender:
		if band.laeuft:
			band.anhalten()
	baender[nummer].englisch = logik.band_zeilen(nummer, func(s: String) -> String: return Englisch.TEXTE.get(s, ""))
	baender[nummer].abspielen(logik.band_zeilen(nummer, Sprache.t))
	var verborgen := logik.schritt == LetzteSchicht.Schritt.VERBORGEN
	if logik.band_hoeren(nummer):
		bunker.konto.gutschrift(LetzteSchicht.BAND_PUNKTE)
		if verborgen:
			_ansage(tr("Die letzte Schicht"))
		geaendert.emit()


func _band_spricht(nummer: int, text: String, dauer: float) -> void:
	if untertitel != null:
		untertitel.zeigen(tr(String(LetzteSchicht.BAENDER[nummer].titel)), text, dauer)


# --- Schieber und Tonfolge -----------------------------------------------------------------------------------------------

func rad_drehen(kennung: String) -> void:
	if not aktiv or logik.schieber_fertig or not raeder.has(kennung):
		return
	(raeder[kennung] as Stellrad).stellen(logik.rad_drehen(kennung))
	if logik.schieber_fertig:
		for rad: Stellrad in raeder.values():
			rad.einrasten()
			Effekte.klang_bei(bunker, Klang.quest("druck"), rad.global_position + Stellrad.ACHSE, 4.0)
		bunker.konto.gutschrift(LetzteSchicht.SCHRITT_PUNKTE)
		_ansage(tr("Die Schieber stehen. Druck auf der Leitung."))
		_haspel_frei()
	geaendert.emit()


func stab_schlagen(nummer: int) -> void:
	if not aktiv:
		return
	match logik.stab_schlagen(nummer):
		"falsch":
			var ort := staebe[0].global_position if not staebe.is_empty() else Vector3.ZERO
			for stab in staebe:
				stab.verstimmt()
			Effekte.klang_bei(bunker, Klang.quest("misston"), ort + Vector3(0, 1.4, 0), 6.0)
			Tarnung.laerm(get_tree(), ort, LetzteSchicht.MISSTON_LAERM)
			_ansage(tr("Misston. Die Grube hat es gehört."), Color(1.0, 0.45, 0.3))
		"richtig":
			var ort := staebe[0].global_position if not staebe.is_empty() else Vector3.ZERO
			Effekte.klang_bei(bunker, Klang.quest("folge"), ort + Vector3(0, 1.4, 0), 6.0)
			for stab in staebe:
				stab.klingen(-80.0)
				stab.verstummen()
			bunker.konto.gutschrift(LetzteSchicht.SCHRITT_PUNKTE)
			_ansage(tr("Die Ader schweigt."))
			_haspel_frei()
	geaendert.emit()


func _haspel_frei() -> void:
	if logik.haspel_frei():
		_ansage(tr("Die Haspel auf der Förderinsel ist frei."))


# --- Haspel ------------------------------------------------------------------------------------------------------------

func haspel_hindernis() -> String:
	return logik.haspel_hindernis() if aktiv else "-"


func haspel_anwerfen() -> void:
	if not aktiv or not logik.haspel_anwerfen():
		return
	haspel_stand = 0.0
	haspel.punkt.aktiv = false
	haspel.laufen(true)
	_bis_brut = 5.0
	_bis_laerm = 0.0
	_ansage(tr("Die Haspel läuft. Bleib bei ihr."))
	set_process(true)
	geaendert.emit()


func _process(delta: float) -> void:
	if _warten >= 0.0:
		_warten -= delta
		if _warten < 0.0:
			_auftritt()
		return
	match logik.schritt:
		LetzteSchicht.Schritt.VERTEIDIGEN:
			_verteidigen(delta)
		LetzteSchicht.Schritt.SIEG:
			set_process(false)


func _jemand_an_der_haspel() -> bool:
	for sp: Spieler in alle_spieler():
		if is_instance_valid(sp) and not sp.tot and sp.global_position.distance_to(haspel.global_position) < LetzteSchicht.HASPEL_NAH:
			return true
	return false


func _verteidigen(delta: float) -> void:
	var da := _jemand_an_der_haspel()
	haspel_stand = LetzteSchicht.haspel_schritt(haspel_stand, delta, da)
	haspel.laufen(da)
	_pfropfen_stellen(haspel_stand / LetzteSchicht.HASPEL_DAUER)
	var prozent := int(100.0 * haspel_stand / LetzteSchicht.HASPEL_DAUER)
	if prozent != _prozent:
		_prozent = prozent
		geaendert.emit()
	if da:
		_bis_laerm -= delta
		if _bis_laerm <= 0.0:
			_bis_laerm = 3.0
			Tarnung.laerm(get_tree(), haspel.global_position, LetzteSchicht.HASPEL_LAERM)
		_bis_brut -= delta
		if _bis_brut <= 0.0:
			_bis_brut = _zufall.randf_range(LetzteSchicht.BRUT_PAUSE.x, LetzteSchicht.BRUT_PAUSE.y)
			brut_schicken()
		if not fuehrer_gerufen and haspel_stand >= LetzteSchicht.HASPEL_DAUER * LetzteSchicht.FUEHRER_BEI:
			fuehrer_gerufen = true
			var ort := _steg_ort(1)
			if ort != Vector3.INF:
				bunker.regie.boss_rufen("schichtfuehrer", ort)
	if haspel_stand >= LetzteSchicht.HASPEL_DAUER:
		seil_oben()


## Die Grube kommt: Tote stehen auf dem Steg bei der Brücke auf und stürmen zur Insel.
func brut_schicken() -> Zombie:
	brut = brut.filter(func(z): return is_instance_valid(z) and not z.ist_tot())
	if brut.size() >= LetzteSchicht.BRUT_MAX or bunker.grusel == null:
		return null
	var ort := _steg_ort(_zufall.randi_range(0, BRUT_ORTE.size() - 1))
	if ort == Vector3.INF:
		return null
	var hin := haspel.global_position - ort
	var z := bunker.grusel.lauerer_stellen(ort, atan2(hin.x, hin.z), true)
	if z == null:
		return null
	Effekte.splitter(bunker, ort + Vector3(0, 0.1, 0), Vector3.UP, FARBE, 8, 3.0)
	z.aufwachen.call_deferred(true)
	brut.append(z)
	return z


## Begehbarer Punkt auf dem Steg (BRUT_ORTE), INF wenn dort keiner ist.
func _steg_ort(i: int) -> Vector3:
	var p: Array = BRUT_ORTE[i % BRUT_ORTE.size()]
	var soll := BunkerPlan.steg_punkt(float(p[0]), float(p[1]) * 0.5)
	var nah := NavigationServer3D.map_get_closest_point(bunker.get_world_3d().navigation_map, soll)
	return nah if nah.distance_to(soll) < 2.5 else Vector3.INF


## Der Pfropfen hängt am Seil: anteil 0 = steckt in der Ader, 1 = oben unter dem Ausleger.
func _pfropfen_stellen(anteil: float) -> void:
	if _pfropfen == null or not is_instance_valid(_pfropfen):
		return
	var u := smoothstep(0.0, 1.0, anteil)
	var ort := _unten.lerp(_oben, u)
	# pendelt, sobald er frei hängt
	var pendel := sin(Time.get_ticks_msec() / 1000.0 * 1.4) * 0.25 * sin(u * PI)
	_pfropfen.global_position = ort + Vector3(pendel, 0, pendel * 0.6)
	if _seil != null and is_instance_valid(_seil):
		var d := _pfropfen.global_position - _seil_oben
		if d.length() > 0.05:
			var y := d.normalized()
			var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
			_seil.global_transform = Transform3D(Basis(x * 0.025, y * d.length(), x.cross(y) * 0.025), (_seil_oben + _pfropfen.global_position) / 2.0)


## Das Seil ist oben: Die Haspel steht, die Glocke schlägt, und kurz darauf steigt der Obersteiger vom Pfropfen.
func seil_oben() -> void:
	if logik.schritt != LetzteSchicht.Schritt.VERTEIDIGEN:
		return
	logik.haspel_oben()
	haspel_stand = LetzteSchicht.HASPEL_DAUER
	_pfropfen_stellen(1.0)
	haspel.oben()
	bunker.konto.gutschrift(LetzteSchicht.SCHRITT_PUNKTE)
	_ansage(tr("Der Pfropfen ist gezogen. Etwas kommt mit herauf."))
	if ader != null:
		Effekte.lichtblitz(bunker, ader.global_position + Vector3(0, 3.0, 0), FARBE, 8.0, 30.0, 2.0)
	_warten = 3.0
	set_process(true)
	geaendert.emit()


## Was nach der Pause kommt, hängt am Schritt.
func _auftritt() -> void:
	match logik.schritt:
		LetzteSchicht.Schritt.OBERSTEIGER:
			if bunker.chor != null and bunker.chor.obersteiger_besiegt():
				# Vollrath fiel schon im Kapitel „Blackout“ (quest/chorwerk.gd): gleich weiter zur Ader
				logik.obersteiger_gefallen()
				_ansage(tr("Unter dir regt sich die Ader."))
				_warten = 4.0
				geaendert.emit()
			else:
				obersteiger_rufen()
		LetzteSchicht.Schritt.MUTTERADER:
			if ader != null and ader.tot:   # schon im Finale des Chors gefallen
				logik.ader_zerschlagen()
				geaendert.emit()
				return
			ader_wecken()
		LetzteSchicht.Schritt.SIEG:
			if bunker.chor != null and bunker.chor.uebernimmt_sieg():
				return   # im Finale des Chors entscheidet die Wahl an der Haspel über das Ende (quest/chorwerk.gd)
			bunker.regie.sieg(SIEG_TEXT)


# --- Obersteiger und Mutterader ----------------------------------------------------------------------------------------

func obersteiger_rufen() -> bool:
	if is_instance_valid(obersteiger):
		return false
	var ort := haspel.global_position if haspel != null else bunker.spieler.global_position
	# am Rand der Insel unter dem Ausleger, sonst neben der Haspel
	var soll := Vector3(_seil_oben.x, ort.y, _seil_oben.z).move_toward(Vector3(BunkerPlan.krater_mitte().x, ort.y, BunkerPlan.krater_mitte().z), 2.2)
	var nah := NavigationServer3D.map_get_closest_point(bunker.get_world_3d().navigation_map, soll)
	if nah.distance_to(soll) < 3.0:
		ort = nah
	if not bunker.regie.boss_rufen("obersteiger", ort):
		_warten = 1.0
		return false
	obersteiger = bunker.regie.boss
	obersteiger.gestorben.connect(_obersteiger_tot)
	Effekte.klang_bei(bunker, Klang.quest("ruf"), ort + Vector3(0, 2.0, 0), 8.0)
	return true


func _obersteiger_tot(_z: Zombie, _zone: StringName) -> void:
	if logik.schritt != LetzteSchicht.Schritt.OBERSTEIGER:
		return
	logik.obersteiger_gefallen()
	_ansage(tr("Unter dir regt sich die Ader."))
	_warten = 4.0
	set_process(true)
	geaendert.emit()


## Die Mutterader erwacht: Herz, Schale, Knoten; die Wellen ruhen, solange sie kämpft.
func ader_wecken() -> void:
	if ader == null or ader.wach:
		return
	bunker.regie.endkampf = true
	ader.erwachen()
	if bunker.hud != null and bunker.hud.bossbalken != null:
		bunker.hud.bossbalken.zeigen_frei(ader, Mutterader.NAME, Mutterader.TITEL, Mutterader.HINWEIS, Mutterader.FARBEN[0],
			LetzteSchicht.ADER_PHASEN)
	_ansage(tr("Die Mutterader erwacht"))
	geaendert.emit()


func _ader_zerschlagen() -> void:
	logik.ader_zerschlagen()
	bunker.regie.endkampf = false
	if bunker.hud != null and bunker.hud.bossbalken != null:
		bunker.hud.bossbalken.ausblenden()
	# die Kristalle der ganzen Grube verlöschen bis auf ein Glimmen
	for k: Dictionary in bunker.anker.get("kristalle", []):
		var schein: OmniLight3D = k.schein
		if is_instance_valid(schein):
			schein.create_tween().tween_property(schein, "light_energy", float(k.energie) * 0.2, 3.0)
	bunker.konto.gutschrift(LetzteSchicht.SCHRITT_PUNKTE * 2)
	_ansage(tr("Die Grube schweigt"))
	_warten = 4.5
	set_process(true)
	geaendert.emit()
