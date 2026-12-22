class_name Modulausbau
extends Node
## Was die Module des Anzugs auf Stufe 2 und 3 am Spieler tun (Zahlen in Anzug, gekauft für Rohkristalle am Modulkauf):
## Kristallpanzer wirft abgefangene Schläge als Splitter auf alle ringsum, Fernlicht und Brennstrahl machen die
## Kopflampe stärker (der Brennstrahl verbrennt Zombies im Kegel, solange die Lampe brennt), das Kampfserum meldet,
## wenn es sich mit Kills wieder geladen hat. Hängt unter der Anzugtechnik am Spieler.

var sp: Spieler
var gesplittert := 0     ## so viele Zombies haben die Splitter schon getroffen (Tests)
var gebrannt := 0        ## … und so viele Takte hat der Brennstrahl einen verbrannt
var strahl: MeshInstance3D
var _bis_brand := 0.0
var _lampe_id := 0


func einrichten(spieler: Spieler) -> Modulausbau:
	sp = spieler
	return self


func _ready() -> void:
	var a := sp.anzug
	a.splittert.connect(_splittern)
	a.aufgewertet.connect(_aufgewertet)
	a.injektor_geladen.connect(_geladen)


func _aufgewertet(id: String, _stufe: int) -> void:
	if id == "kopflampe":
		_lampe_id = 0   # Lampe neu einstellen


func _geladen() -> void:
	Steuerung.melden(tr("%s wieder geladen") % tr(sp.anzug.ausbau_name("injektor")))
	if sp.is_inside_tree():
		Effekte.klang_bei(sp.get_parent(), Klang.kaufen(), sp.global_position, -10.0, 1.5)


## Kristallpanzer: Der abgefangene Schlag springt als Splitter auf alle im Umkreis, sie taumeln zurück.
func _splittern(_von: Vector3) -> void:
	if not sp.is_inside_tree():
		return
	var welt := sp.get_parent()
	var mitte := sp.global_position
	Effekte.splitter(welt, mitte + Vector3(0, 1.1, 0), Vector3.UP, Anzug.AUSBAU_FARBE, 26, 6.0)
	Effekte.lichtblitz(welt, mitte + Vector3(0, 1.2, 0), Anzug.AUSBAU_FARBE, 2.2, Anzug.SPLITTER_RADIUS * 2.0, 0.3)
	for ziel in Wirkung.ziele(sp.get_tree()):
		var z := ziel as Node3D
		if z == null:
			continue
		var weg := z.global_position - mitte
		if Vector2(weg.x, weg.z).length() > Anzug.SPLITTER_RADIUS or absf(weg.y) > 2.5:
			continue
		var brust := z.global_position + Vector3(0, 1.0, 0)
		var richtung := Vector3(weg.x, 0, weg.z).normalized()
		ziel.treffer(Anzug.SPLITTER_SCHADEN, &"koerper", brust, richtung)
		if is_instance_valid(ziel) and ziel.has_method("stossen") and not ziel.ist_tot():
			ziel.stossen(richtung, Anzug.SCHILD_STOSS)
		Effekte.splitter(welt, brust, -richtung, Anzug.AUSBAU_FARBE, 8, 3.0)
		Effekte.schadenszahl(welt, brust, Anzug.SPLITTER_SCHADEN, false)
		gesplittert += 1


func _physics_process(delta: float) -> void:
	var lampe := sp.kopflampe
	if lampe == null or not is_instance_valid(lampe) or lampe.licht == null:
		return
	var stufe := sp.anzug.stufe("kopflampe")
	if lampe.get_instance_id() != _lampe_id:
		_lampe_id = lampe.get_instance_id()
		_lampe_einstellen(lampe, stufe)
	var brennt := stufe >= Anzug.AUSBAU_MAX and lampe.licht.visible and not sp.tot
	if strahl:
		strahl.visible = brennt
	if not brennt:
		return
	_bis_brand -= delta
	if _bis_brand <= 0.0:
		_bis_brand = Anzug.BRENN_TAKT
		_brennen(lampe)


## Fernlicht und Brennstrahl: heller und weiter, der Brennstrahl dazu heiß gefärbt mit sichtbarem Kegel.
func _lampe_einstellen(lampe: Kopflampe, stufe: int) -> void:
	if stufe < 2:
		return
	var mal: Array = Anzug.FERNLICHT[clampi(stufe, 0, Anzug.AUSBAU_MAX)]
	lampe.aufruesten()   # zurück auf die Grundwerte des Moduls, dann der Ausbau darauf
	lampe.energie *= float(mal[0])
	lampe.licht.spot_range *= float(mal[1])
	if stufe < Anzug.AUSBAU_MAX:
		return
	lampe.licht.light_color = Kopflampe.FARBE.lerp(Anzug.BRENN_FARBE, 0.45)
	if strahl == null or not is_instance_valid(strahl):
		strahl = MeshInstance3D.new()
		var kegel := CylinderMesh.new()
		kegel.height = Anzug.BRENN_WEITE
		kegel.bottom_radius = 0.03
		kegel.top_radius = tan(deg_to_rad(Anzug.BRENN_WINKEL)) * Anzug.BRENN_WEITE * 0.55
		kegel.radial_segments = 12
		kegel.rings = 1
		kegel.cap_top = false
		kegel.cap_bottom = false
		strahl.mesh = kegel
		var stoff := StandardMaterial3D.new()
		stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		stoff.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		stoff.cull_mode = BaseMaterial3D.CULL_DISABLED
		stoff.albedo_color = Color(Anzug.BRENN_FARBE, 0.05)
		strahl.material_override = stoff
		strahl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strahl.layers = Zombie.EBENE_ZOMBIE
		strahl.rotation.x = -PI / 2.0   # Spitze an der Lampe, Öffnung nach vorn
		strahl.position = Vector3(0, -0.05, -Anzug.BRENN_WEITE / 2.0 - 0.25)
		lampe.licht.add_child(strahl)


## Ein Takt Brennstrahl: Wer im Kegel vor der Lampe steht, nimmt Schaden und glimmt.
func _brennen(lampe: Kopflampe) -> void:
	var welt := sp.get_parent()
	var auge := lampe.licht.global_position
	var vorn := -lampe.licht.global_transform.basis.z
	var grenze := cos(deg_to_rad(Anzug.BRENN_WINKEL))
	for ziel in Wirkung.ziele(sp.get_tree()):
		var z := ziel as Node3D
		if z == null:
			continue
		# Brust oder Kopf im Kegel: Wer geradeaus schaut, trifft auch den, der dicht vor ihm steht
		var brust := z.global_position + Vector3(0, 1.0, 0)
		var weg := brust - auge
		var weit := weg.length()
		var kopf := weg + Vector3(0, 0.6, 0)
		if weit > Anzug.BRENN_WEITE or weit < 0.05 or maxf(weg.dot(vorn) / weit, kopf.normalized().dot(vorn)) < grenze:
			continue
		var sicht := PhysicsRayQueryParameters3D.create(auge, brust, 1, [sp.get_rid()])
		if not sp.get_world_3d().direct_space_state.intersect_ray(sicht).is_empty():
			continue   # Wand oder geschlossene Tür dazwischen: Licht geht nicht hindurch
		ziel.treffer(Anzug.BRENN_SCHADEN, &"koerper", brust, weg / weit)
		gebrannt += 1
		if welt:
			Effekte.splitter(welt, brust, Vector3.UP, Anzug.BRENN_FARBE, 4, 1.8)
