class_name Zechengrusel
extends Node
## Regie des Verwaltungs-Grusels in der Zeche (mittlere Etage; Zahlen und Texte in Verwaltung, grusel/verwaltung.gd).
## Hängt am Bunker (bunker.verwaltung), außerhalb des Raumschlafs, und kümmert sich um vier Dinge, alle nur auf Etage 1:
##   Telefone       eins in der Nähe klingelt (Telefon). Wer abhebt, hört die Werksleitung, der Reihe nach; wer es
##                  klingeln lässt, lockt die Zombies dorthin
##   Durchsagen     Gong aus den Lautsprechern (bunker.anker.lautsprecher), dann ruft die Zeche ihre Belegschaft
##   Fernschreiber  druckt Befehle von oben, sobald man in der Nähe ist und das letzte gelesen hat (Fernschreiber)
##   Kameras        wer auf einen Kameraschirm sieht, sieht sich selbst – und jemanden, der hinter ihm näher kommt.
##                  Dreht man sich um, ist niemand da (Bildschirm-Programm „wache“)
## Gewürfelt wird nur mit Grubengrusel.an (Tests und Fotos schalten es ab und lösen einzeln aus).

const TELEFON_HOEHE := 1.25         ## Unterkante der Wandtelefone über dem Boden
const TITEL := Color(1.0, 0.78, 0.4)

var bunker: Bunker
var telefone: Array[Telefon] = []
var kameras: Array[Bildschirm] = []
var fernschreiber: Fernschreiber
var gehoert := 0                    ## so viele Anrufe der Geschichte wurden angenommen
var verpasst := 0
var fs_gelesen := 0                 ## so viele Fernschreiben wurden gelesen
var letzte_durchsage := ""
var klingel_in := Verwaltung.KLINGEL_ERSTES
var durchsage_in := Verwaltung.DURCHSAGE_ERSTE
var fernschreiben_in := Verwaltung.FERNSCHREIBEN_ERSTES
var kamera_in := Verwaltung.KAMERA_ERSTE
var spricht := false
var kamera := {}                    ## laufender Spuk am Schirm: schirm, programm, gestalt, ende

var _bereich := {}                  ## Telefon → Bereich
var _fs_bereich := -1
var _zufall := RandomNumberGenerator.new()
var _lauf: Tween


func einrichten(b: Bunker) -> Zechengrusel:
	bunker = b
	_zufall.randomize()
	for t: Node in b.find_children("*", "Telefon", true, false):
		var tel := t as Telefon
		telefone.append(tel)
		_bereich[tel] = int(BunkerPlan.raum(tel.raum).get("bereich", -1))
		tel.abgehoben.connect(_abgehoben)
		tel.verpasst.connect(_verpasst)
	for s: Node in b.find_children("*", "Bildschirm", true, false):
		var schirm := s as Bildschirm
		if schirm.programm == "kamera" and BunkerPlan.etage_von(schirm.global_position.y) == 1:
			kameras.append(schirm)
	var fs := b.find_children("*", "Fernschreiber", true, false)
	if not fs.is_empty():
		fernschreiber = fs[0] as Fernschreiber
		_fs_bereich = BunkerPlan.bereich_nahe(fernschreiber.global_position, 3.0)
		fernschreiber.gelesen_von.connect(func(_n: int) -> void: fs_gelesen += 1)
	b.regie.welle_beginnt.connect(_welle)
	b.regie.boss_erscheint.connect(_boss)
	return self


func _hier(sp: Spieler) -> bool:
	return sp != null and is_instance_valid(sp) and not sp.tot and BunkerPlan.etage_von(sp.global_position.y) == 1


func _physics_process(delta: float) -> void:
	var sp := bunker.spieler
	_telefone_pruefen(sp)
	if not kamera.is_empty():
		_kamera_laeuft(sp, delta)
	if not Grubengrusel.an or bunker.regie == null or bunker.regie.vorbei or not _hier(sp):
		return
	klingel_in -= delta
	if klingel_in <= 0.0:
		klingel_in = _zufall.randf_range(Verwaltung.KLINGEL_PAUSE.x, Verwaltung.KLINGEL_PAUSE.y)
		telefon_klingeln(sp)
	durchsage_in -= delta
	if durchsage_in <= 0.0:
		durchsage_in = _zufall.randf_range(Verwaltung.DURCHSAGE_PAUSE.x, Verwaltung.DURCHSAGE_PAUSE.y)
		durchsage("ruhe")
	if fernschreiber != null and not fernschreiber.ungelesen and not fernschreiber.druckt and _fs_wach(sp):
		fernschreiben_in -= delta
		if fernschreiben_in <= 0.0:
			fernschreiben_in = _zufall.randf_range(Verwaltung.FERNSCHREIBEN_PAUSE.x, Verwaltung.FERNSCHREIBEN_PAUSE.y)
			fernschreiber.drucken(fs_gelesen)
	if kamera.is_empty():
		kamera_in -= delta
		if kamera_in <= 0.0:
			var schirm := schirm_im_blick(sp)
			if schirm != null:
				kamera_in = _zufall.randf_range(Verwaltung.KAMERA_PAUSE.x, Verwaltung.KAMERA_PAUSE.y)
				kamera_starten(schirm)


func _fs_wach(sp: Spieler) -> bool:
	return bunker.raumschlaf.ist_wach(_fs_bereich) and sp.global_position.distance_to(fernschreiber.global_position) < 22.0


# --- Telefone ----------------------------------------------------------------------------------------

## Ein Telefon in der Nähe klingelt (gibt es zurück; null, wenn keins passt oder schon eins klingelt).
func telefon_klingeln(sp: Spieler) -> Telefon:
	if spricht or telefone.any(func(t: Telefon) -> bool: return t.klingelt or t.am_ohr):
		return null
	var orte: Array = []
	var wach: Array = []
	for t in telefone:
		orte.append(t.global_position)
		wach.append(bunker.raumschlaf.ist_wach(int(_bereich[t])))
	var i := Verwaltung.telefon_waehlen(orte, wach, sp.global_position, _zufall.randf())
	if i < 0:
		return null
	telefone[i].klingeln()
	return telefone[i]


## Das Telefon, das am besten zu diesem Ort passt (Betriebsführer: tritt dort aus der Leitung). null: keins.
func telefon_nahe(ort: Vector3, von: float, bis: float) -> Telefon:
	var bester: Telefon = null
	var beste := INF
	for t in telefone:
		var d := Vector2(t.global_position.x - ort.x, t.global_position.z - ort.z).length()
		if absf(t.global_position.y - TELEFON_HOEHE - ort.y) > 2.0 or d < von or d > bis:
			continue
		if not bunker.raumschlaf.ist_wach(int(_bereich[t])):
			continue
		var abweichung := absf(d - (von + bis) * 0.5)
		if abweichung < beste:
			beste = abweichung
			bester = t
	return bester


## Ein klingelndes Telefon, das einschläft (der Spieler ist weg), hört auf.
func _telefone_pruefen(sp: Spieler) -> void:
	for t in telefone:
		if t.klingelt and (not bunker.raumschlaf.ist_wach(int(_bereich[t])) or not _hier(sp)):
			t.aufhoeren(true)


func _verpasst(_t: Telefon) -> void:
	verpasst += 1


func _abgehoben(t: Telefon, _sp: Spieler) -> void:
	var geschichte := Verwaltung.ist_geschichte(gehoert)
	var anruf := Verwaltung.anruf(gehoert, _zufall.randf())
	if geschichte:
		gehoert += 1
	Effekte.klang_bei(bunker, Klang.grusel("rauschen"), t.global_position + Vector3(0, 0.15, 0.1), -10.0, 0.8)
	var zeilen := PackedStringArray()
	for z: String in anruf.zeilen:
		zeilen.append(Sprache.t(z))
	sprechen(Sprache.t("Telefon") + " · " + Sprache.t(String(anruf.wer)), zeilen, _aufgelegt.bind(t, geschichte))


func _aufgelegt(t: Telefon, geschichte: bool) -> void:
	if is_instance_valid(t):
		t.auflegen()
	if geschichte:
		bunker.konto.gutschrift(Verwaltung.ANRUF_PUNKTE)


# --- Untertitel --------------------------------------------------------------------------------------

## Zeigt die Zeilen nacheinander als Untertitel (die Tonbänder der Quest teilen ihn sich). fertig: danach.
func sprechen(titel: String, zeilen: PackedStringArray, fertig := Callable()) -> void:
	if _lauf:
		_lauf.kill()
	spricht = true
	_lauf = create_tween()
	_lauf.tween_interval(0.5)
	for z in zeilen:
		var dauer := LetzteSchicht.zeilen_dauer(z)
		_lauf.tween_callback(_zeile.bind(titel, z, dauer))
		_lauf.tween_interval(dauer)
	_lauf.tween_callback(_gesprochen.bind(fertig))


func _zeile(titel: String, text: String, dauer: float) -> void:
	var u := _untertitel()
	if u != null:
		u.zeigen(titel, text, dauer)


func _gesprochen(fertig: Callable) -> void:
	spricht = false
	if fertig.is_valid():
		fertig.call()


func _untertitel() -> Tonbandtext:
	return bunker.quest.untertitel if bunker.quest != null else null


func untertitel_text() -> String:
	var u := _untertitel()
	return u.text() if u != null else ""


# --- Durchsagen --------------------------------------------------------------------------------------

func _welle(_nummer: int) -> void:
	if Grubengrusel.an and _hier(bunker.spieler):
		durchsage("welle")


func _boss(z: Zombie) -> void:
	if is_instance_valid(z) and z.spezial == "betriebsfuehrer":
		durchsage("boss")


## Gong aus den nächsten Lautsprechern, dann der Text. Gibt den Text zurück.
func durchsage(lage: String) -> String:
	var sp := bunker.spieler
	if not _hier(sp):
		return ""
	var text := Verwaltung.durchsage(lage, letzte_durchsage, _zufall.randf())
	letzte_durchsage = text
	for ort: Vector3 in lautsprecher_bei(sp.global_position):
		Effekte.klang_bei(bunker, Klang.grusel("gong"), ort, 4.0)
	if not spricht:
		sprechen(Sprache.t("Durchsage"), PackedStringArray([Sprache.t(text)]))
	return text


## Die zwei nächsten Lautsprecher (oder, wenn keiner nah ist, ein Punkt über dem Spieler).
func lautsprecher_bei(ort: Vector3) -> Array[Vector3]:
	var nah: Array[Vector3] = []
	for p: Vector3 in bunker.anker.get("lautsprecher", []):
		if absf(p.y - ort.y) < 8.0 and p.distance_to(ort) < Verwaltung.LAUTSPRECHER_WEITE:
			nah.append(p)
	nah.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(ort) < b.distance_to(ort))
	if nah.is_empty():
		nah.append(ort + Vector3(0, 3.0, 0))
	return nah.slice(0, 2)


# --- Kameras -----------------------------------------------------------------------------------------

## Der Kameraschirm, auf den der Spieler gerade sieht (null: keiner).
func schirm_im_blick(sp: Spieler) -> Bildschirm:
	if sp.kamera == null:
		return null
	var auge := sp.kamera.global_position
	var blick := -sp.kamera.global_basis.z
	for s in kameras:
		if not is_instance_valid(s) or s.kaputt or not s.is_visible_in_tree():
			continue
		if Verwaltung.sieht_schirm(auge, blick, _bild(s), s.global_basis.z):
			return s
	return null


func _bild(s: Bildschirm) -> Vector3:
	return s.global_transform * Vector3(0, 0, 0.1)


func kamera_starten(s: Bildschirm) -> void:
	if not kamera.is_empty():
		return
	kamera = {"schirm": s, "programm": s.programm, "gestalt": 0.0, "ende": -1.0}
	s.programm = "wache"
	s.wache_text = "KAM %d · LIVE" % (kameras.find(s) + 3)
	s.wache_gestalt = 0.0
	s.wache_aus = false
	Effekte.klang_bei(bunker, Klang.grusel("rauschen"), _bild(s), -6.0)


func _kamera_laeuft(sp: Spieler, delta: float) -> void:
	var s: Bildschirm = kamera.schirm
	if not is_instance_valid(s):
		kamera = {}
		return
	if float(kamera.ende) >= 0.0:
		kamera.ende = float(kamera.ende) - delta
		if float(kamera.ende) <= 0.0:
			kamera_beenden()
		return
	if s.kaputt or not _hier(sp):
		kamera_beenden()
		return
	var hin := (_bild(s) - sp.kamera.global_position).normalized()
	if (-sp.kamera.global_basis.z).dot(hin) < Verwaltung.KAMERA_WEG:
		# weggesehen: Kein Signal mehr – und hinter einem ist niemand
		s.wache_aus = true
		kamera.ende = 2.0
		Effekte.klang_bei(bunker, Klang.grusel("rauschen"), _bild(s), -4.0, 0.7)
		return
	kamera.gestalt = float(kamera.gestalt) + delta / Verwaltung.KAMERA_NAHT
	s.wache_gestalt = float(kamera.gestalt)
	if float(kamera.gestalt) >= 1.0:
		kamera.ende = 2.6
		if bunker.grusel != null:
			bunker.grusel._atem(sp)   # Atem im Nacken
		sp.erschuettern(0.08)


func kamera_beenden() -> void:
	if kamera.is_empty():
		return
	var s: Bildschirm = kamera.schirm
	if is_instance_valid(s):
		s.programm = String(kamera.programm)
		s.wache_gestalt = -1.0
		s.wache_aus = false
	kamera = {}
