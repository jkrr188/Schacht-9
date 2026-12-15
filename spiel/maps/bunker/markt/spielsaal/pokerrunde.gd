class_name Pokerrunde
extends RefCounted
## Ablauf am Pokertisch ohne Szene: Plätze, Blinds, Geben, Setzrunden (No Limit), Tausch beim Grubenpoker, Seitentöpfe,
## Rake und Auszahlung. Was passiert, landet als Ereignis in ereignisse ([art, …]); der Pokertisch (pokertisch.gd)
## holt sie ab und zeigt sie (Karten fliegen, Chips rutschen). Zahlen in Poker. Tests: test_logik.gd, teste_poker.
##
## Ereignisse: ["hand", knopf] · ["blind", sitz, chips] · ["geben", sitz, karte] · ["tisch", karte] ·
## ["zug", sitz, art, chips] · ["tausch", sitz, [index…]] · ["einsammeln"] · ["zeigen", sitz] · ["gewinn", sitz, chips, wert] ·
## ["rake", chips] · ["ende"]

enum Phase {AUS, SETZEN, TAUSCH, ENDE}

var variante := "holdem"
var klein := 1
var gross := 2
var sitze: Array[Dictionary] = []   ## je Platz: name, chips, karten, einsatz, gesamt, raus, allin, mensch, dabei
var tisch: Array = []               ## offene Karten (Hold'em)
var stapel: Array = []
var stapel_fest: Array = []         ## Tests: so wird gegeben (erste Karte zuerst), danach zufällig
var knopf := -1
var am_zug := -1
var strasse := 0                    ## Hold'em 0 vor dem Flop … 3 River; Grubenpoker 0 vor, 1 nach dem Tausch
var phase := Phase.AUS
var hoechst := 0                    ## höchster Einsatz dieser Setzrunde
var min_plus := 0                   ## kleinste Erhöhung
var offen: Array[int] = []          ## wer in dieser Setzrunde noch handeln muss
var getauscht: Array[int] = []
var letzter_rake := 0
var ergebnis: Array = []            ## [{sitz, gewinn, wert}]
var ereignisse: Array = []
var hand_nr := 0
var los := RandomNumberGenerator.new()


func _init(plaetze := Poker.SITZE) -> void:
	los.randomize()
	for i in plaetze:
		sitze.append(_leer())


func _leer() -> Dictionary:
	return {"name": "", "chips": 0, "karten": [], "einsatz": 0, "gesamt": 0, "raus": true, "allin": false, "mensch": false,
		"dabei": false, "zeigt": false}


func holdem() -> bool:
	return variante == "holdem"


## Jemand setzt sich mit chips an Platz i.
func setzen(i: int, name: String, chips: int, mensch: bool) -> void:
	sitze[i] = _leer()
	sitze[i].name = name
	sitze[i].chips = chips
	sitze[i].mensch = mensch
	sitze[i].dabei = true


## Platz i wird frei; läuft eine Hand, passt er vorher. Gibt die Chips zurück, die er mitnimmt.
func aufstehen(i: int) -> int:
	var mitten: bool = laeuft() and not sitze[i].raus
	if mitten and phase == Phase.SETZEN and i == am_zug:
		handeln(i, "passen")
	elif mitten:
		_passen(i)
		if am_zug == i:
			am_zug = _naechster(i, func(j: int) -> bool: return not sitze[j].raus and j not in getauscht)
	var chips: int = sitze[i].chips
	var gesetzt: int = sitze[i].gesamt
	sitze[i] = _leer()
	sitze[i].gesamt = gesetzt   # was schon im Topf liegt, bleibt dort
	_weiter()
	if phase == Phase.TAUSCH and am_zug < 0:
		_neue_strasse()
	return chips


func spielbereit() -> Array[int]:
	var liste: Array[int] = []
	for i in sitze.size():
		if sitze[i].dabei and int(sitze[i].chips) > 0:
			liste.append(i)
	return liste


func kann_starten() -> bool:
	return phase in [Phase.AUS, Phase.ENDE] and spielbereit().size() >= 2


func laeuft() -> bool:
	return phase == Phase.SETZEN or phase == Phase.TAUSCH


## Neue Hand: Knopf weiter, Blinds, Karten geben, der Erste ist am Zug.
func starten() -> bool:
	if not kann_starten():
		return false
	hand_nr += 1
	ereignisse.clear()
	tisch.clear()
	ergebnis.clear()
	getauscht.clear()
	letzter_rake = 0
	_mischen()
	for s in sitze:
		s.karten = []
		s.einsatz = 0
		s.gesamt = 0
		s.allin = false
		s.zeigt = false
		s.raus = not (s.dabei and int(s.chips) > 0)
	knopf = _naechster(knopf, func(i: int) -> bool: return not sitze[i].raus)
	ereignisse.append(["hand", knopf])
	var im_spiel := _drin().size()
	var sb := knopf if im_spiel == 2 else _naechster(knopf, _setzt)
	var bb := _naechster(sb, _setzt)
	_blind(sb, klein)
	_blind(bb, gross)
	hoechst = gross
	min_plus = gross
	var je := 2 if holdem() else 5
	for _r in je:
		var i := knopf
		for _n in sitze.size():
			i = (i + 1) % sitze.size()
			if not sitze[i].raus:
				var k := _ziehen()
				(sitze[i].karten as Array).append(k)
				ereignisse.append(["geben", i, k])
	strasse = 0
	phase = Phase.SETZEN
	_runde_oeffnen(bb)
	return true


func _blind(i: int, betrag: int) -> void:
	var b := mini(betrag, int(sitze[i].chips))
	_legen(i, b)
	ereignisse.append(["blind", i, b])


func _legen(i: int, chips: int) -> void:
	var s := sitze[i]
	s.chips -= chips
	s.einsatz += chips
	s.gesamt += chips
	if int(s.chips) <= 0:
		s.allin = true


func _mischen() -> void:
	stapel.clear()
	for k in 52:
		stapel.append(k)
	for i in range(51, 0, -1):
		var j := los.randi_range(0, i)
		var t: int = stapel[i]
		stapel[i] = stapel[j]
		stapel[j] = t
	# feste Karten zuerst (von hinten gezogen)
	for k: int in stapel_fest:
		stapel.erase(k)
	var fest := stapel_fest.duplicate()
	fest.reverse()
	stapel.append_array(fest)


func _ziehen() -> int:
	return stapel.pop_back()


func _drin() -> Array[int]:
	var l: Array[int] = []
	for i in sitze.size():
		if not sitze[i].raus:
			l.append(i)
	return l


func _setzt(i: int) -> bool:
	return not sitze[i].raus and not sitze[i].allin


func _naechster(von: int, passt: Callable) -> int:
	var i := von
	for _n in sitze.size():
		i = posmod(i + 1, sitze.size())
		if passt.call(i):
			return i
	return -1


## Setzrunde beginnt: alle, die noch setzen können, müssen handeln; der Erste sitzt links von nach.
func _runde_oeffnen(nach: int) -> void:
	offen.clear()
	for i in sitze.size():
		if _setzt(i):
			offen.append(i)
	am_zug = _naechster(nach, func(i: int) -> bool: return i in offen)
	if offen.size() <= 1 and _hoechster_gegner_ok():
		offen.clear()
		am_zug = -1
		_weiter()


## Niemand muss mehr zahlen (nur einer kann noch setzen und hat schon genug drin).
func _hoechster_gegner_ok() -> bool:
	for i: int in offen:
		if int(sitze[i].einsatz) < hoechst:
			return false
	return true


## Was Platz i jetzt tun kann. zu_zahlen = bis zum Mitgehen; min_ziel/max = Einsatz nach einer Erhöhung.
func moeglich(i: int) -> Dictionary:
	var s := sitze[i]
	var zu := maxi(0, hoechst - int(s.einsatz))
	var mx := int(s.chips) + int(s.einsatz)
	return {"zu_zahlen": mini(zu, int(s.chips)), "hoechst": hoechst, "min_plus": min_plus,
		"min_ziel": mini(hoechst + min_plus, mx), "max": mx, "kann_erhoehen": mx > hoechst}


func topf() -> int:
	var t := 0
	for s in sitze:
		t += int(s.gesamt)
	return t


## Ein Zug: art passen | schieben | mitgehen | erhoehen (ziel = eigener Einsatz danach) | alles. false = nicht erlaubt.
func handeln(i: int, art: String, ziel := 0) -> bool:
	if phase != Phase.SETZEN or i != am_zug:
		return false
	var s := sitze[i]
	var zu := maxi(0, hoechst - int(s.einsatz))
	match art:
		"passen":
			_passen(i)
		"schieben":
			if zu > 0:
				return false
			ereignisse.append(["zug", i, "schieben", 0])
		"mitgehen":
			var b := mini(zu, int(s.chips))
			_legen(i, b)
			ereignisse.append(["zug", i, "mitgehen" if b > 0 else "schieben", b])
		"erhoehen", "alles":
			var mx := int(s.chips) + int(s.einsatz)
			if art == "alles":
				ziel = mx
			ziel = mini(ziel, mx)
			if ziel <= hoechst:
				return handeln(i, "mitgehen")
			if ziel < hoechst + min_plus and ziel < mx:
				ziel = mini(hoechst + min_plus, mx)
			var plus := ziel - hoechst
			if plus >= min_plus:
				min_plus = plus
			hoechst = ziel
			var b := ziel - int(s.einsatz)
			_legen(i, b)
			ereignisse.append(["zug", i, "alles" if int(s.chips) <= 0 else "erhoehen", b])
			offen.clear()
			for j in sitze.size():
				if j != i and _setzt(j):
					offen.append(j)
		_:
			return false
	offen.erase(i)
	_nach_zug(i)
	return true


func _passen(i: int) -> void:
	sitze[i].raus = true
	offen.erase(i)
	ereignisse.append(["zug", i, "passen", 0])


func _nach_zug(i: int) -> void:
	if _drin().size() <= 1 or offen.is_empty():
		am_zug = -1
		_weiter()
		return
	am_zug = _naechster(i, func(j: int) -> bool: return j in offen)


## Grubenpoker: Platz i tauscht die Karten an diesen Stellen (höchstens Poker.TAUSCH_MAX).
func tauschen(i: int, stellen: Array) -> bool:
	if phase != Phase.TAUSCH or i != am_zug:
		return false
	var karten: Array = sitze[i].karten
	var weg := stellen.slice(0, Poker.TAUSCH_MAX)
	for s: int in weg:
		if s >= 0 and s < karten.size():
			karten[s] = _ziehen()
	ereignisse.append(["tausch", i, weg])
	for s: int in weg:
		if s >= 0 and s < karten.size():
			ereignisse.append(["geben", i, karten[s]])
	getauscht.append(i)
	am_zug = _naechster(i, func(j: int) -> bool: return not sitze[j].raus and j not in getauscht)
	if am_zug < 0:
		_neue_strasse()
	return true


## Nach jedem Zug: Hand vorbei, nächste Straße oder weiter setzen.
func _weiter() -> void:
	if not laeuft():
		return
	if _drin().size() <= 1:
		_auszahlen(false)
		return
	if phase == Phase.SETZEN and offen.is_empty():
		_neue_strasse()


func _neue_strasse() -> void:
	for s in sitze:
		s.einsatz = 0
	hoechst = 0
	min_plus = gross
	ereignisse.append(["einsammeln"])
	var setzen_noch := 0
	for i in sitze.size():
		if _setzt(i):
			setzen_noch += 1
	if holdem():
		if strasse >= 3:
			_auszahlen(true)
			return
		strasse += 1
		for _k in (3 if strasse == 1 else 1):
			var k := _ziehen()
			tisch.append(k)
			ereignisse.append(["tisch", k])
		if setzen_noch <= 1:   # alle (bis auf einen) alles drin: Brett zu Ende legen
			_neue_strasse()
			return
		phase = Phase.SETZEN
		_runde_oeffnen(knopf)
		return
	# Grubenpoker
	if strasse == 0 and phase == Phase.SETZEN:
		strasse = 1
		phase = Phase.TAUSCH
		getauscht.clear()
		am_zug = _naechster(knopf, func(j: int) -> bool: return not sitze[j].raus)   # auch wer alles drin hat, tauscht
		return
	if phase == Phase.TAUSCH and setzen_noch >= 2:
		phase = Phase.SETZEN
		_runde_oeffnen(knopf)
		return
	_auszahlen(true)


## Hand zu Ende: Seitentöpfe, Rake, Gewinner. zeigen = bis zum Ende gespielt (sonst haben alle anderen gepasst).
func _auszahlen(zeigen: bool) -> void:
	phase = Phase.ENDE
	am_zug = -1
	offen.clear()
	var drin := _drin()
	var gesehen := strasse >= 1   # Hold'em: Flop gesehen, Grubenpoker: getauscht
	var gesamt := topf()
	letzter_rake = Poker.rake(gesamt, gesehen)
	if letzter_rake > 0:
		ereignisse.append(["rake", letzter_rake])
	var werte := {}
	for i: int in drin:
		werte[i] = Poker.wert(sitze[i].karten + tisch) if zeigen else 0
		if zeigen:
			sitze[i].zeigt = true
			ereignisse.append(["zeigen", i])
	# Töpfe nach Höhe der Einsätze
	var stufen: Array = []
	for s in sitze:
		if int(s.gesamt) > 0 and int(s.gesamt) not in stufen:
			stufen.append(int(s.gesamt))
	stufen.sort()
	var unten := 0
	var rake_rest := letzter_rake
	var gewinne := {}
	for st: int in stufen:
		var t := 0
		var anspruch: Array[int] = []
		for i in sitze.size():
			t += clampi(int(sitze[i].gesamt) - unten, 0, st - unten)
			if i in drin and int(sitze[i].gesamt) >= st:
				anspruch.append(i)
		unten = st
		var weg := mini(rake_rest, t)
		t -= weg
		rake_rest -= weg
		if t <= 0:
			continue
		if anspruch.is_empty():   # nur gepasste Chips über allen Einsätzen: zurück an den, der sie gesetzt hat
			for i in sitze.size():
				if int(sitze[i].gesamt) >= st:
					anspruch.append(i)
		var beste := -1
		var sieger: Array[int] = []
		for i: int in anspruch:
			var w: int = werte.get(i, -1)
			if w > beste:
				beste = w
				sieger = [i]
			elif w == beste:
				sieger.append(i)
		var teil := t / sieger.size()
		var rest := t - teil * sieger.size()
		for n in sieger.size():
			var i: int = sieger[n]
			gewinne[i] = int(gewinne.get(i, 0)) + teil + (1 if n < rest else 0)
	for i: int in gewinne:
		sitze[i].chips += int(gewinne[i])
		ergebnis.append({"sitz": i, "gewinn": int(gewinne[i]), "wert": int(werte.get(i, 0))})
		ereignisse.append(["gewinn", i, int(gewinne[i]), int(werte.get(i, 0))])
	ereignisse.append(["ende"])


## Ereignisse abholen (und leeren).
func abholen() -> Array:
	var e := ereignisse.duplicate()
	ereignisse.clear()
	return e


## Gegner, die in dieser Hand noch drin sind (ohne Platz i).
func gegner_von(i: int) -> int:
	return maxi(0, _drin().size() - 1) if not sitze[i].raus else _drin().size()


## Zug eines Stammgasts an Platz i (Hold'em oder Grubenpoker).
func ki_handeln(i: int, geschick: float) -> void:
	if phase == Phase.TAUSCH:
		tauschen(i, Poker.ki_tausch(sitze[i].karten))
		return
	var m := moeglich(i)
	var g := Poker.staerke(sitze[i].karten, tisch, gegner_von(i), holdem(), los, 50)
	var zug := Poker.ki_zug(g, gegner_von(i), int(m.zu_zahlen), topf(), m, geschick, los)
	if not handeln(i, String(zug[0]), int(zug[1])):
		if not handeln(i, "mitgehen"):
			handeln(i, "passen")
