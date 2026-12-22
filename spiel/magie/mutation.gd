class_name Mutation
extends RefCounted
## Was die Mutationen der Waffenleiter (Waffenleiter.MUTATIONEN) im Spiel tun. Waffe._schuss_strahlen ruft treffer()
## für jeden direkt getroffenen Gegner auf; Folgeschaden (Überschlag, Splitter, Schrei) löst keine Mutation mehr aus.
## Die Bilder dazu stehen in Mutationsbild. Zeit läuft in Physikbildern (Spielzeit).

const WEISS := Color(0.95, 0.95, 1.0)


static func treffer(waffe: Waffe, ziel: Node3D, menge: float, zone: StringName, punkt: Vector3, richtung: Vector3, tot: bool) -> void:
	if not waffe.is_inside_tree() or not is_instance_valid(ziel):
		return
	var welt := waffe.get_tree().current_scene as Node3D
	if welt == null:
		return
	var farbe := Resonanz.farbe_von(waffe.resonanz).lerp(WEISS, 0.3)
	var basis := waffe.werte.schaden
	var kopf := zone == &"kopf"
	var sp := waffe.spieler
	# Stufe III: Wie sie trifft
	if waffe.hat_mutation("ueberschlag"):
		var neu := Wirkung._naechstes(welt, ziel.global_position + Vector3(0, 1.0, 0), Waffenleiter.UEBERSCHLAG_WEITE, ziel)
		if neu:
			var dort := neu.global_position + Vector3(0, 1.1, 0)
			Wirkung.blitz(welt, punkt, dort, farbe, 0.12)
			Mutationsbild.ueberschlag(welt, dort, farbe)
			Wirkung._schaden(neu, menge * Waffenleiter.UEBERSCHLAG_ANTEIL, dort, (dort - punkt).normalized(), welt, farbe)
	if tot and kopf and waffe.hat_mutation("splitterkopf"):
		Mutationsbild.splitterkopf(welt, punkt, farbe, Waffenleiter.SPLITTER_RADIUS)
		_umkreis(welt, punkt, Waffenleiter.SPLITTER_RADIUS, basis * Waffenleiter.SPLITTER_SCHADEN, farbe, ziel)
	# Stufe VI: Wie sie sich füttert
	if tot:
		if waffe.hat_mutation("blutzoll") and is_instance_valid(sp) and not sp.tot:
			sp.gesundheit.heilen(Waffenleiter.BLUTZOLL * (2.0 if kopf else 1.0))
			Mutationsbild.blutzoll(welt, punkt, sp)
		if waffe.hat_mutation("kristallernte") and welt is Bunker and (welt as Bunker).schicht:
			if Wirkung._glueck(Waffenleiter.ERNTE_CHANCE * (2.0 if kopf else 1.0)):
				(welt as Bunker).schicht.kristall_fallen(ziel.global_position + Vector3(0, 0.8, 0), 1)
				Mutationsbild.ernte(welt, ziel.global_position + Vector3(0, 1.0, 0))
		if waffe.hat_mutation("rausch"):
			waffe.rausch_melden()
			Mutationsbild.rausch(welt, waffe._muendung.global_position)
	# Stufe IX: Ihr Ausraster
	var art := waffe.mutationen[2]
	if art == "":
		return
	if waffe.ausraster_laeuft():
		match art:
			"zwilling":
				Mutationsbild.zwilling(welt, waffe._muendung.global_position, punkt, farbe)
				Wirkung.echo(welt, waffe, ziel, menge * Waffenleiter.ZWILLING_ANTEIL, zone, richtung, 0.12, farbe)
			"kernschmelze":
				Mutationsbild.schmelze(welt, punkt, farbe)
				_umkreis(welt, punkt, Waffenleiter.KERNSCHMELZE_RADIUS, basis * Waffenleiter.KERNSCHMELZE_SCHADEN, farbe, ziel)
	elif tot and waffe.ausraster_kill():
		_ausraster(welt, waffe, art, farbe, basis)


## Der Ausraster geht los: Chorschrei wirkt sofort, Zwilling und Kernschmelze laufen an der Waffe (Waffe.ausraster_laeuft).
static func _ausraster(welt: Node3D, waffe: Waffe, art: String, farbe: Color, basis: float) -> void:
	var sp := waffe.spieler
	var ort := sp.global_position if is_instance_valid(sp) else waffe.global_position
	Mutationsbild.ausraster(welt, ort, farbe)
	Effekte.klang_bei(welt, Klang.resonanz_klang("blitz"), ort + Vector3(0, 1.4, 0), 2.0, 0.7)
	if art != "chorschrei":
		return
	Tarnung.laerm(welt.get_tree(), ort, 30.0)
	var getroffene := PackedVector3Array()
	for z in Wirkung.ziele(welt.get_tree()):
		var n := z as Node3D
		if n.global_position.distance_to(ort) > Waffenleiter.CHORSCHREI_RADIUS:
			continue
		var dort := n.global_position + Vector3(0, 1.0, 0)
		getroffene.append(dort - ort)
		if not Wirkung._schaden(n, basis * Waffenleiter.CHORSCHREI_SCHADEN, dort, (dort - ort).normalized(), welt, farbe):
			Wirkung._laehmen(n, Waffenleiter.CHORSCHREI_LAEHMUNG, farbe)
	Mutationsbild.chorschrei(welt, ort, farbe, Waffenleiter.CHORSCHREI_RADIUS, getroffene)


## Schaden an allen lebenden Zielen im Umkreis (ohne ausser).
static func _umkreis(welt: Node3D, ort: Vector3, radius: float, menge: float, farbe: Color, ausser: Node) -> void:
	for z in Wirkung.ziele(welt.get_tree()):
		var n := z as Node3D
		if n == ausser or n.global_position.distance_to(ort) > radius + 0.9:
			continue
		var dort := n.global_position + Vector3(0, 1.0, 0)
		Wirkung._schaden(n, menge, dort, (dort - ort).normalized(), welt, farbe)
