class_name Montur
extends RefCounted
## Montur (Ausrüstung) der Blockmänner aus Blender (blender/gegner.py → assets/gegner/ausruestung/*.glb): Helme, Werkzeug, Schild,
## Tornister und die Teile der Bosse. Jedes Stück hängt an einem Knochen und läuft mit der Animation mit.
## Plätze (anker): kopf (Mitte des Kopfkastens), ruecken (Mitte der Rückseite der Brust), brust (Mitte der Vorderseite),
## hand_r / hand_l (Faust, +Y zeigt am Unterarm entlang zu den Fingern, +Z nach vorn). Versatz in Modellmetern im Raum
## des Platzes, Drehung in Grad. Ein Stück mit „ziel“ ist eine Schwachstelle: Schüsse darauf treffen das Stück
## (Schwachstelle, gegner/schwachstelle.gd), nicht den Zombie dahinter; „haelt“ nimmt dabei keinen Schaden (Schild).
## Die Netze werden einmal geladen und geteilt: Alles Matte wird zu einem Netz mit einem Material zusammengelegt (die
## Farbe steht in den Eckfarben), Leuchtendes und Glas bleiben eigene Flächen – so kostet ein Stück ein bis zwei Draw Calls.
## Stoffe, deren Name mit „kristall“ beginnt, legt es ebenso zu einer Fläche zusammen, aber mit dem glatten Kristall-Material.

const ORDNER := "res://assets/gegner/ausruestung/"
const MASS := 1.0 / 1.5         ## Modelle sind in Metern für einen Blockmann mit Skala 1,5 gebaut
const KOPF_BEZUG := 0.3         ## Kopfgröße (Skelettmaß), für die die Kopfteile gebaut sind
const LIEGT := 6.0              ## so lange liegt ein abgeworfenes Stück, dann schrumpft es weg

## Je Sorte die Stücke. modell · anker · versatz (Modellmeter) · dreh (Grad) · groesse (Faktor) · ziel (Name der
## Schwachstelle) · haelt (Schwachstelle ohne Schaden) · leben (so viel Schaden hält die Schwachstelle aus)
const SORTEN := {
	"kumpel": [{"modell": "grubenhelm", "anker": "kopf"}],
	"koch": [{"modell": "kochmuetze", "anker": "kopf"}],
	"wuehler": [{"modell": "grubenhelm", "anker": "kopf"},
		{"modell": "spitzhacke", "anker": "hand_r", "dreh": Vector3(90, 0, 0), "versatz": Vector3(0, 0, -0.02)}],
	"glueher": [{"modell": "kuehltank", "anker": "ruecken", "ziel": "tank", "leben": 40.0}],
	"schildtraeger": [{"modell": "schottschild", "anker": "brust", "versatz": Vector3(0, -0.12, 0.2), "dreh": Vector3(-8, 0, 0),
		"ziel": "schild", "haelt": true}],
	"peiler": [{"modell": "funkgeraet", "anker": "ruecken", "ziel": "funk", "leben": 60.0}],
	# Zeche: Griff in der Faust, das Stück hängt den Arm entlang weiter (größer, sonst steckt es im Faustklotz)
	"lohnbuchhalter": [{"modell": "geldkassette", "anker": "hand_l", "dreh": Vector3(180, 0, 0), "groesse": 1.8, "ziel": "kasse", "leben": 45.0},
		{"modell": "aermelschoner", "anker": "hand_r", "versatz": Vector3(0, -0.2, 0), "groesse": 1.25}],
	"angestellter": [{"modell": "aktenordner", "anker": "hand_l", "dreh": Vector3(180, 0, 0), "groesse": 1.6}],
	"betriebsfuehrer": [{"modell": "stempel", "anker": "hand_r", "dreh": Vector3(180, 0, 0), "groesse": 2.0, "ziel": "stempel", "leben": 240.0},
		{"modell": "aktenkoffer", "anker": "hand_l", "dreh": Vector3(180, 0, 0), "groesse": 1.7},
		{"modell": "ehrennadel", "anker": "brust", "versatz": Vector3(-0.12, 0.12, 0.0), "groesse": 1.8}],
	"porzellangast": [{"modell": "porzellanmaske", "anker": "kopf"}],
	"sommelier": [{"modell": "weinflasche", "anker": "hand_r", "dreh": Vector3(90, 0, 0), "versatz": Vector3(0, 0.02, 0)}],
	"grubenvogt": [{"modell": "vogthelm", "anker": "kopf", "ziel": "scheinwerfer", "leben": 260.0},
		{"modell": "presslufthammer", "anker": "hand_r", "dreh": Vector3(180, 0, 0), "versatz": Vector3(0, 0.05, 0)}],
	"schaltwaerter": [{"modell": "trafo", "anker": "ruecken"},
		{"modell": "spule", "anker": "ruecken", "versatz": Vector3(-0.17, 0.36, -0.15), "groesse": 1.6, "ziel": "spule_r", "leben": 220.0},
		{"modell": "spule", "anker": "ruecken", "versatz": Vector3(0.17, 0.36, -0.15), "groesse": 1.6, "ziel": "spule_l", "leben": 220.0}],
	"gastgeber": [{"modell": "porzellanmaske", "anker": "kopf"}, {"modell": "zylinder", "anker": "kopf"},
		{"modell": "gehstock", "anker": "hand_r", "dreh": Vector3(180, 0, 0)}],
	"obersteiger": [{"modell": "obersteigerhelm", "anker": "kopf"},
		{"modell": "schulterkristall", "anker": "ruecken", "versatz": Vector3(0, 0.16, 0), "groesse": 1.25, "ziel": "schulterkristall", "leben": 320.0},
		{"modell": "haeckel", "anker": "hand_r", "dreh": Vector3(180, 0, 0)}],
	"schichtfuehrer": [{"modell": "grubenhelm", "anker": "kopf"},
		{"modell": "schichtlampe", "anker": "hand_l", "dreh": Vector3(180, 0, 0)}],
	# Elite (gegner/elite/): Kristallpanzer vorn, im Rücken die offene Ader (ihr Leben setzt Kristallpanzer)
	"panzerhauer": [{"modell": "kristallhaube", "anker": "kopf"}, {"modell": "kristallbrust", "anker": "brust"},
		{"modell": "kristallschiene", "anker": "hand_r", "versatz": Vector3(0, -0.2, 0)},
		{"modell": "kristallschiene", "anker": "hand_l", "versatz": Vector3(0, -0.2, 0), "dreh": Vector3(0, 180, 0)},
		{"modell": "kristallader", "anker": "ruecken", "ziel": "ader", "leben": 100.0}],
	"splitterlaeufer": [{"modell": "splitterkamm", "anker": "kopf"}, {"modell": "splitterbrust", "anker": "brust"},
		{"modell": "kristallklinge", "anker": "hand_r"}, {"modell": "kristallklinge", "anker": "hand_l"},
		{"modell": "kristallader", "anker": "ruecken", "groesse": 0.9, "ziel": "ader", "leben": 100.0}],
	"drusenkoloss": [{"modell": "drusenhaube", "anker": "kopf"}, {"modell": "drusenpanzer", "anker": "brust"},
		{"modell": "kristallfaust", "anker": "hand_r"},
		{"modell": "kristallschiene", "anker": "hand_l", "versatz": Vector3(0, -0.22, 0), "groesse": 1.5},
		{"modell": "kristallader", "anker": "ruecken", "groesse": 1.3, "ziel": "ader", "leben": 100.0}],
}

static var _netze := {}         ## Modell → Mesh (zusammengelegt, Materialien gesetzt)
static var _matt: StandardMaterial3D
static var _kristall: StandardMaterial3D
static var _leucht := {}        ## Farbe/Energie → Material


## Hängt die Stücke der Sorte an die Figur (aus ZombieKoerper.laden). besitzer: der Zombie (für Schwachstellen).
static func anbauen(figur: Blockfigur, bau: Dictionary) -> void:
	var liste: Array = SORTEN.get(figur.sorte, [])
	if liste.is_empty():
		return
	var halter := {}
	for eintrag: Dictionary in liste:
		var netz := netz_von(eintrag.modell)
		if netz == null:
			continue
		var anker: Dictionary = anker_lage(figur.skelett, bau, eintrag.anker)
		if anker.is_empty():
			continue
		var knochen: String = anker.knochen
		if not halter.has(knochen):
			var h := BoneAttachment3D.new()
			h.name = "Ausruestung_" + knochen
			h.bone_name = knochen
			figur.skelett.add_child(h)
			halter[knochen] = h
		var skala: float = MASS * float(eintrag.get("groesse", 1.0)) * float(anker.skala)
		var dreh: Vector3 = eintrag.get("dreh", Vector3.ZERO)
		var basis := Basis.from_euler(Vector3(deg_to_rad(dreh.x), deg_to_rad(dreh.y), deg_to_rad(dreh.z)))
		var versatz: Vector3 = eintrag.get("versatz", Vector3.ZERO)
		var lage: Transform3D = (anker.lage as Transform3D) * Transform3D(basis.scaled(Vector3.ONE * skala), versatz * MASS)
		var mi := MeshInstance3D.new()
		mi.name = String(eintrag.modell)
		mi.mesh = netz
		mi.transform = lage
		mi.set_meta("anker", eintrag.anker)
		(halter[knochen] as Node).add_child(mi)
		figur.ausruestung.append(mi)
		if eintrag.has("ziel"):
			var stelle := Schwachstelle.neu(mi, String(eintrag.ziel), float(eintrag.get("leben", 0.0)), eintrag.get("haelt", false))
			figur.schwachstellen[String(eintrag.ziel)] = stelle


## Lage eines Platzes im Raum seines Knochens: {knochen, lage, skala}. Leer, wenn der Platz fehlt.
static func anker_lage(skelett: Skeleton3D, bau: Dictionary, anker: String) -> Dictionary:
	var teile: Array[Dictionary] = bau.teile
	match anker:
		"kopf":
			for t in teile:
				if t.art == "kopf":
					return {"knochen": t.knochen, "lage": t.lage, "skala": (t.groesse as Vector3).x / KOPF_BEZUG}
		"ruecken", "brust":
			for t in teile:
				if t.art == "brust":
					var tiefe: float = (t.groesse as Vector3).z
					var vorn := 1.0 if anker == "brust" else -1.0
					return {"knochen": t.knochen, "skala": 1.0,
						"lage": (t.lage as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, vorn * tiefe * 0.5))}
		"hand_r", "hand_l":
			var s := "R" if anker == "hand_r" else "L"
			var unten := skelett.find_bone("LowerArm." + s)
			var hand := skelett.find_bone("Middle1." + s)
			if unten < 0 or hand < 0:
				return {}
			var ruhe_unten := skelett.get_bone_global_rest(unten)
			var ort := skelett.get_bone_global_rest(hand).origin
			var y := (ort - ruhe_unten.origin).normalized()
			var z := (Vector3.BACK - y * Vector3.BACK.dot(y)).normalized()
			var x := y.cross(z)
			return {"knochen": "LowerArm." + s, "skala": 1.0,
				"lage": ruhe_unten.affine_inverse() * Transform3D(Basis(x, y, z), ort)}
	return {}


## Netz eines Modells (einmal geladen, dann geteilt). null, wenn es fehlt.
static func netz_von(name: String) -> Mesh:
	if _netze.has(name):
		return _netze[name]
	var pfad := ORDNER + name + ".glb"
	if not ResourceLoader.exists(pfad):
		push_warning("Ausrüstung fehlt: " + pfad)
		_netze[name] = null
		return null
	var szene: Node = (load(pfad) as PackedScene).instantiate()
	var quelle: MeshInstance3D = szene if szene is MeshInstance3D else szene.find_children("*", "MeshInstance3D", true, false)[0]
	var alt: Mesh = quelle.mesh
	var matt := SurfaceTool.new()
	var hat_matt := false
	var kristall := SurfaceTool.new()
	var hat_kristall := false
	var eigene: Array[Dictionary] = []
	for i in alt.get_surface_count():
		var stoff := alt.surface_get_material(i) as BaseMaterial3D
		var name_stoff := stoff.resource_name if stoff else ""
		if name_stoff.begins_with("leucht") or name_stoff.begins_with("glas"):
			eigene.append({"nummer": i, "stoff": _eigener_stoff(name_stoff, stoff)})
		elif name_stoff.begins_with("kristall"):
			kristall.append_from(alt, i, Transform3D.IDENTITY)
			hat_kristall = true
		else:
			matt.append_from(alt, i, Transform3D.IDENTITY)
			hat_matt = true
	var netz := ArrayMesh.new()
	if hat_matt:
		netz = matt.commit()
		netz.surface_set_material(0, matt_stoff())
	if hat_kristall:
		kristall.commit(netz)
		netz.surface_set_material(netz.get_surface_count() - 1, kristall_stoff())
	for e: Dictionary in eigene:
		var flaeche := SurfaceTool.new()
		flaeche.append_from(alt, e.nummer, Transform3D.IDENTITY)
		flaeche.commit(netz)
		netz.surface_set_material(netz.get_surface_count() - 1, e.stoff)
	szene.free()
	_netze[name] = netz
	return netz


## Gemeinsames Material aller matten Teile: weiß, Farbe und Verdeckung aus den Eckfarben, leicht metallisch.
static func matt_stoff() -> StandardMaterial3D:
	if _matt == null:
		_matt = StandardMaterial3D.new()
		_matt.vertex_color_use_as_albedo = true
		_matt.roughness = 0.62
		_matt.metallic = 0.3
		_matt.metallic_specular = 0.45
	return _matt


## Gemeinsames Material aller Kristallteile (Panzer der Elite): glatt und spiegelnd, Farbe aus den Eckfarben, dazu ein
## schwaches kaltes Leuchten von innen, damit die Facetten auch im Dunkeln lesbar bleiben.
static func kristall_stoff() -> StandardMaterial3D:
	if _kristall == null:
		_kristall = StandardMaterial3D.new()
		_kristall.vertex_color_use_as_albedo = true
		_kristall.roughness = 0.16
		_kristall.metallic = 0.45
		_kristall.metallic_specular = 0.9
		_kristall.emission_enabled = true
		_kristall.emission = Color(0.1, 0.32, 0.42)
		_kristall.emission_energy_multiplier = 1.6
		_kristall.emission_texture = Stoffe.bild("kristall")   # Adern und Bruchflächen wie bei den Kristallen der Grube
		_kristall.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		_kristall.uv1_triplanar = true
		_kristall.uv1_scale = Vector3.ONE * 2.2
		_kristall.rim_enabled = true
		_kristall.rim = 0.6
		_kristall.rim_tint = 0.5
	return _kristall


static func _eigener_stoff(name_stoff: String, alt: BaseMaterial3D) -> Material:
	var farbe := alt.albedo_color if alt else Color.WHITE
	if name_stoff.begins_with("glas"):
		return Stoffe.glas(Color(farbe.r, farbe.g, farbe.b, minf(farbe.a, 0.8)))
	var energie := maxf(alt.emission_energy_multiplier, 0.5) if alt and alt.emission_enabled else 2.0
	var schluessel := "%s|%.2f" % [farbe, energie]
	if not _leucht.has(schluessel):
		_leucht[schluessel] = Stoffe.leucht(Color(farbe.r, farbe.g, farbe.b), energie)
	return _leucht[schluessel]


## Wirft ein Stück ab (Glied ab, Tod, zerbrochene Schwachstelle): Es fällt als loser Klotz mit Physik in „welt“,
## bleibt kurz liegen und schrumpft weg. Gibt den Klotz zurück (null, wenn das Stück schon weg war).
static func abwerfen(stueck: MeshInstance3D, welt: Node, tempo := Vector3.ZERO) -> RigidBody3D:
	if not is_instance_valid(stueck) or not stueck.visible or welt == null or not stueck.is_inside_tree():
		return null
	var lage := stueck.global_transform
	stueck.visible = false
	stueck.set_meta("abgeworfen", true)
	for k in stueck.get_children():
		if k is Area3D:
			(k as Area3D).set_deferred("monitorable", false)
			(k as Area3D).set_deferred("collision_layer", 0)
	var klotz := RigidBody3D.new()
	klotz.name = "Montur"
	klotz.collision_layer = 0
	klotz.collision_mask = 1
	klotz.continuous_cd = true
	var kiste := stueck.mesh.get_aabb()
	var skala := lage.basis.get_scale()
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = (kiste.size * skala).max(Vector3.ONE * 0.05)
	form.shape = box
	form.position = kiste.get_center() * skala
	klotz.add_child(form)
	klotz.mass = clampf(box.size.x * box.size.y * box.size.z * 300.0, 0.3, 8.0)
	var bild := MeshInstance3D.new()
	bild.mesh = stueck.mesh
	bild.scale = skala
	bild.layers = stueck.layers
	bild.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	klotz.add_child(bild)
	welt.add_child(klotz)
	klotz.global_transform = Transform3D(lage.basis.orthonormalized(), lage.origin)
	klotz.reset_physics_interpolation()
	klotz.linear_velocity = tempo + Vector3(randf_range(-0.6, 0.6), randf_range(0.6, 1.6), randf_range(-0.6, 0.6))
	klotz.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-3, 3), randf_range(-4, 4))
	var t := klotz.create_tween()
	t.tween_interval(LIEGT + randf_range(0.0, 1.0))
	t.tween_property(bild, "scale", skala * 0.05, 0.5)
	t.tween_callback(klotz.queue_free)
	return klotz
