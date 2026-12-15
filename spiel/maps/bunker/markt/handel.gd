extends RefCounted

static func wert(karten: Array) -> int:
	var summe := 0
	var asse := 0
	for k: int in karten:
		summe += mini(k,10)
		if k == 1:
			asse += 1
	return summe + 10 if asse > 0 and summe <= 11 else summe


static func auszahlung(hand: Array, bank: Array, einsatz: int) -> int:
	var a := wert(hand)
	var b := wert(bank)
	if a > 21:
		return 0
	if a == b:
		return einsatz
	return 2 * einsatz if b > 21 or a > b else 0


static func ruf(handel: int) -> int:
	return mini(5, floori(handel / 2.0))


static func druck(t: float, tempo: float) -> int:
	return floori(100.0 * pow(clampf(t / tempo,0,1),1.26))


static func faelschung(stufe: int, wurf: float) -> bool:
	return wurf < maxf(0.0,0.12-0.025*stufe)


static func kiste(wurf: int) -> int:
	return 1 if wurf<=60 else (2 if wurf<=92 else 5)


static func angebot(stufe: int, versuch: int) -> int:
	return 450 + 13*stufe + 125*versuch   # Ruf: höchstens +15 %
