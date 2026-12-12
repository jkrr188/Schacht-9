class_name Fuhrpark
extends RefCounted
## Stellt die Fahrzeuge der Kristallgrube auf: die Grubenbahn auf dem Gleisring (Start am Bahnsteig der Schachthalle)
## und die Gondel der Kraterseilbahn. Läuft nach den Schotten (die Bahn merkt sich, welche ihr Gleis queren) und
## außerhalb der Einrichtung: Fahrzeuge wechseln den Bereich und schlafen deshalb nicht mit einem Raum ein
## (sie blenden sich selbst aus, wenn ihr Bereich schläft). Die Orte kommen aus den Ankern der Stationen.


static func aufstellen(bunker: Bunker) -> void:
	var netz: Bahnnetz = bunker.anker.get("bahnnetz")
	if netz != null and bunker.anker.has("draisine"):
		var bahn := Grubenbahn.new()
		bunker.add_child(bahn)
		bahn.einrichten(bunker, netz, bunker.anker.draisine)
		bunker.bahn = bahn
		var werkstatt: Lokwerkstatt = bunker.anker.get("lokwerkstatt")
		if werkstatt != null:
			bahn.ausgebaut.connect(werkstatt.teil_weg)
	# Die Signale der Zahnradrampe zeigen, ob das Schott oben in der Wagenhalle offen ist
	var rampe: Rampe = bunker.anker.get("rampe")
	if rampe != null:
		for s in bunker.schotte:
			if s.von == BunkerPlan.BRECHER and s.nach == BunkerPlan.WAGENHALLE:
				rampe.schott_verbinden(s)
	if bunker.anker.has("seilbahn_nord") and bunker.anker.has("seilbahn_pulte"):
		var seilbahn := Seilbahn.new()
		bunker.add_child(seilbahn)
		seilbahn.einrichten(bunker, bunker.anker.seilbahn_nord, bunker.anker.seilbahn_insel, bunker.anker.seilbahn_sued,
			bunker.anker.seilbahn_pulte)
		bunker.seilbahn = seilbahn
