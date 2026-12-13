extends SceneTree
## godot --headless --script res://tests/test_nebenraeume.gd
var fehler := 0


func _init() -> void:
	_test.call_deferred()


func check(ok: bool, was: String) -> void:
	if not ok:
		fehler += 1
		printerr("FEHLER: ", was)


func _test() -> void:
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await scene_changed
	var b := current_scene as Bunker
	b.regie.set_physics_process(false)
	var n := b.nebenraeume
	var sp := b.spieler
	var ende := Time.get_ticks_msec() + 90000
	while (b._backt or not b.navigation_bereit()) and Time.get_ticks_msec() < ende:
		await physics_frame
	await physics_frame
	await physics_frame
	check(not b._backt, "Erstes Netz fertig")
	var karte := b.get_world_3d().navigation_map
	while NavigationServer3D.map_get_closest_point_owner(karte,BunkerPlan.START) == RID() and Time.get_ticks_msec() < ende:
		await physics_frame
	for ort in [Vector3(-11,0,-3),Vector3(-10,-2.6,-10),Vector3(0,-5.3,-10.8)]:
		var ziel: Vector3 = BunkerPlan.krater_mitte() + ort
		var pfad := NavigationServer3D.map_get_path(karte,BunkerPlan.steg_punkt(4),ziel,true)
		check(not pfad.is_empty() and pfad[-1].distance_to(ziel)<1, "Terrasse erreichbar")
	var stegweg := NavigationServer3D.map_get_path(karte,Vector3(4.8,12,-34),b.anker.maschinensteg,true)
	check(not stegweg.is_empty() and stegweg[-1].distance_to(b.anker.maschinensteg)<1, "Maschinensteg erreichbar")
	var autom := n.automaten[0]
	check(n.tueren.size() == 6 and n.schluessel == 1, "Start")
	b.konto.gutschrift(50000)
	check(n.startwahl[0].benutzen(sp) and not n.startwahl[1].benutzen(sp), "Genau eine Startkiste")
	check(n.generator.benutzen(sp), "Notstrom starten")
	n._laden(null, &"")
	check(n.restladung == 6, "Nur in der Lohnhalle")
	sp.global_position = n._ziel("lohnhalle")
	for i in 6:
		n._laden(null, &"")
	check(n.schluessel == 2, "Zusatzschlüssel")
	for t in n.tueren:
		var id := String(t.name).trim_prefix("Siegel_")
		var ziel := n._ziel(id)
		var a := t.global_position + t.global_basis.z * 1.6
		var weg := NavigationServer3D.map_get_path(karte, a, ziel, true)
		check(weg.is_empty() or weg[-1].distance_to(ziel) > 1, id + " verschlossen")
		if n.schluessel == 0:
			check(not t.griff.benutzen(sp), "Kein Schlüssel")
			var stand := b.konto.stand
			var preis := autom.kosten
			check(autom.benutzen(sp) and b.konto.stand == stand - preis, "Kauf")
		check(t.griff.benutzen(sp) and not t.griff.benutzen(sp), id + " einmal öffnen")
		var angebot: Kaufpunkt = n.reliquien.angebote[id]
		check(angebot.benutzen(sp) and not angebot.benutzen(sp), id + " einmal bergen")
		check(sp.waffe.relikt == n.reliquien.FUNDE[id][0] and sp.waffe.resonanz_stufe == 1, id + " Relikt aktiv")
		check(n.beute[id].benutzen(sp) and not n.beute[id].benutzen(sp), id + " einmal looten")
	check(not autom.aktiv and not n.automaten[1].aktiv, "Ausverkauft")
	n.osttor.oeffnen()
	while (b._backt or not b.navigation_bereit()) and Time.get_ticks_msec() < ende:
		await physics_frame
	await physics_frame
	await physics_frame
	# Der Server übernimmt das neue Netz erst nach dem Backen.
	var insel := BunkerPlan.krater_mitte() + Vector3(3.2, BunkerPlan.INSEL_Y, 0)
	var ost: Vector3 = b.anker.oststeg + Vector3.RIGHT
	var zielweg := NavigationServer3D.map_get_path(karte, insel, ost, true)
	while (zielweg.is_empty() or zielweg[-1].distance_to(ost) > 1) and Time.get_ticks_msec() < ende:
		await physics_frame
		zielweg = NavigationServer3D.map_get_path(karte, insel, ost, true)
	check(not zielweg.is_empty() and zielweg[-1].distance_to(ost) < 1, "Oststeg passierbar " + str(zielweg))
	check(not b._backt, "Netz fertig")
	for t in n.tueren:
		var id := String(t.name).trim_prefix("Siegel_")
		var ziel := n._ziel(id) + t.global_basis.z * 1.1
		var a := t.global_position + t.global_basis.z * 2.2
		var weg := NavigationServer3D.map_get_path(karte, a, ziel, true)
		check(weg.size() > 1 and weg[-1].distance_to(ziel) < 1 and weg[0].distance_to(a) < 1, id + " passierbar " + str(weg))
	var markt := n._ziel("markt")
	var weg := NavigationServer3D.map_get_path(karte, n.rueckweg, markt, true)
	check(weg.is_empty() or weg[-1].distance_to(markt) > 1, "Markt isoliert")
	sp.global_position = n.rueckweg
	check(n.einlass.benutzen(sp) and sp.position.distance_to(markt) < 2, "Marktschleuse")
	var laden := n.reliquien
	var alt := laden.zuletzt
	laden._wechsel()
	check(laden.zuletzt != alt, "Sortiment wechselt")
	if sp.arsenal.hat(Arsenal.daten(laden.zuletzt)):
		laden._wechsel()
	var vorher := b.konto.stand
	check(laden.handel.benutzen(sp) and not laden.handel.benutzen(sp), "Eine Lieferung")
	check(b.konto.stand == vorher - laden.handel.kosten and sp.arsenal.hat(Arsenal.daten(laden.zuletzt)), "Kauf und Preis")
	b.queue_free()
	await process_frame
	await process_frame
	print("Nebenräume: ", fehler, " Fehler")
	quit(1 if fehler else 0)
