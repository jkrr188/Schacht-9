class_name Granate
extends RigidBody3D
## Eine geworfene Granate (Vorrat und Zahlen: Granaten).
## Handgranate (G): kantiger Stahlkörper, prallt von Wänden und Zombies ab und zündet nach ZUENDER Sekunden.
## Druckwelle mit Feuerball aus glühenden Würfeln; nah reißt sie Glieder ab und zerlegt Tote.
## Resonanzkern (Q): leuchtender Würfel in der Farbe der Resonanz, zündet beim ersten Aufprall die Resonanz der
## Waffe in der Hand. Fliegt nur durch Wände und Zombies (Ebenen 1 und 8), nie gegen den Werfer.

const ZUENDER := 2.0          ## Sekunden bis zur Explosion der Handgranate
const KERN_SPAETESTENS := 3.0 ## Resonanzkern zündet spätestens dann, auch ohne Aufprall
const WURF := 13.0            ## m/s nach vorn
const HOCH := 3.0             ## m/s nach oben dazu
const PAUSE := 0.7            ## Sekunden zwischen zwei Würfen
const SCHOCK_FARBE := Color(0.85, 0.8, 1.0)
const GRUPPE := &"granaten"

## Während der Druckwelle: tödliche Treffer zerreißen den Zombie und Glieder halten weniger aus (Zombie.schrot_nah).
static var zerreisst := false

var art := "hand"             ## "hand" oder "kern"
var resonanz := ""            ## Kern: Resonanz der Waffe beim Wurf ("" = Schockkern)
var stufe := 1
var grundschaden := 60.0       ## Kern: Waffenschaden, an dem die Resonanz-Effekte hängen
var werfer: WeakRef
var _uhr := 0.0
var _gezuendet := false
var _prall := 0.0             ## Sperre für den Aufprall-Klang


## Wirft eine Granate aus der Hand des Spielers (vom Gürtel muss sie schon genommen sein).
static func werfen(sp: Spieler, art_: String) -> Granate:
	var g := Granate.new()
	g.art = art_
	g.werfer = weakref(sp)
	if art_ == "kern" and sp.waffe:
		g.resonanz = sp.waffe.resonanz if sp.waffe.resonanz_stufe > 0 else ""
		g.stufe = maxi(sp.waffe.resonanz_grad(), 1)   # Grad 1 bis 10: der Kern wächst mit der Waffenstufe
		g.grundschaden = maxf(sp.waffe.werte.schaden, 60.0)
	var welt := sp.get_parent()
	welt.add_child(g)
	var blick := -sp.kamera.global_basis.z
	var auge := sp.kamera.global_position
	var start := auge + blick * 0.55 + sp.kamera.global_basis.x * 0.18 - Vector3(0, 0.12, 0)
	# nicht in einer Wand starten, wenn man direkt davor steht
	var frei := sp.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(auge, start, 1))
	if not frei.is_empty():
		start = frei.position - blick * 0.15
	g.global_position = start
	g.linear_velocity = blick * WURF + Vector3.UP * HOCH + sp.velocity * 0.5
	g.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-4, 4), randf_range(-9, 9))
	Effekte.klang_bei(welt, Klang.resonanz_klang("echo") if art_ == "kern" else Klang.klick(), start, -10.0, 0.7)
	return g


func _ready() -> void:
	add_to_group(GRUPPE)
	collision_layer = 0
	collision_mask = 1 | 8
	mass = 0.45
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	var stoff := PhysicsMaterial.new()
	stoff.bounce = 0.32 if art == "hand" else 0.1
	stoff.friction = 0.9
	physics_material_override = stoff
	angular_damp = 1.5
	var form := CollisionShape3D.new()
	var kasten := BoxShape3D.new()
	kasten.size = Vector3(0.09, 0.12, 0.09) if art == "hand" else Vector3(0.11, 0.11, 0.11)
	form.shape = kasten
	add_child(form)
	add_child(_handgranate() if art == "hand" else _kern())
	body_entered.connect(_aufprall)


## Kantige Handgranate: brünierter Körper mit Rillen, Zünderkopf, Bügel und Ring.
func _handgranate() -> Node3D:
	var wurzel := Node3D.new()
	var koerper := Werkstoffe.stoff("stahl", Color(0.2, 0.22, 0.18), 24.0)
	var dunkel := Werkstoffe.stoff("stahl", Color(0.08, 0.08, 0.08), 24.0)
	var messing := Werkstoffe.stoff("stahl", Color(0.55, 0.45, 0.25), 24.0, 0.4, 0.8)
	_kasten(wurzel, Vector3(0, -0.01, 0), Vector3(0.075, 0.085, 0.075), koerper)
	for y in [-0.035, -0.012, 0.011]:
		_kasten(wurzel, Vector3(0, y, 0), Vector3(0.079, 0.006, 0.079), dunkel)
	_kasten(wurzel, Vector3(0, 0.044, 0), Vector3(0.03, 0.026, 0.03), dunkel)
	_kasten(wurzel, Vector3(0.025, 0.02, 0), Vector3(0.008, 0.05, 0.016), dunkel)   # Bügel
	_kasten(wurzel, Vector3(-0.022, 0.05, 0), Vector3(0.018, 0.018, 0.004), messing)  # Ring
	return wurzel


## Resonanzkern: glühender Kristall im Käfig (Blender-Modell resonanzkern), mit kleinem Licht ohne Schatten.
func _kern() -> Node3D:
	var wurzel := Node3D.new()
	var farbe := Resonanz.farbe_von(resonanz) if resonanz != "" else SCHOCK_FARBE
	var netz := Requisit.teil("resonanzkern", {"leucht-kern": Wirkung._leucht(farbe, 0.95)})
	if netz:
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wurzel.add_child(netz)
	else:
		_kasten(wurzel, Vector3.ZERO, Vector3(0.07, 0.07, 0.07), Wirkung._leucht(farbe, 0.95))
	var licht := OmniLight3D.new()
	licht.light_color = farbe
	licht.light_energy = 0.8
	licht.omni_range = 2.2
	licht.shadow_enabled = false
	wurzel.add_child(licht)
	return wurzel


func _kasten(wurzel: Node3D, ort: Vector3, groesse: Vector3, stoff: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = groesse
	b.material = stoff
	m.mesh = b
	m.position = ort
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wurzel.add_child(m)


func _physics_process(delta: float) -> void:
	_uhr += delta
	_prall -= delta
	if art == "hand" and _uhr >= ZUENDER:
		zuenden()
	elif art == "kern" and _uhr >= KERN_SPAETESTENS:
		zuenden()
	elif global_position.y < -60.0:
		queue_free()


func _aufprall(_koerper: Node) -> void:
	if art == "kern" and _uhr > 0.05:
		zuenden.call_deferred()
		return
	if _prall <= 0.0 and linear_velocity.length() > 1.5:
		_prall = 0.15
		Effekte.klang_bei(self, Klang.klick(), global_position, -6.0, randf_range(0.55, 0.75))


func zuenden() -> void:
	if _gezuendet or not is_inside_tree():
		return
	_gezuendet = true
	var welt := get_parent()
	var sp := werfer.get_ref() as Spieler if werfer else null
	if art == "hand":
		druckwelle(welt, global_position, sp)
	else:
		kern_zuenden(welt, global_position, resonanz, stufe, grundschaden, sp)
	queue_free()


# --- Handgranate ------------------------------------------------------------------------------------------

## Explosion der Handgranate bei ort: Schaden nach Abstand (nur wer frei zu sehen ist), Stoß, Glieder ab, der Werfer
## bekommt nah etwas ab und alle Zombies im weiten Umkreis hören es.
static func druckwelle(welt: Node, ort: Vector3, sp: Spieler) -> void:
	var mitte := ort + Vector3(0, 0.25, 0)
	Effekte.explosion(welt, mitte)
	Tarnung.laerm(welt.get_tree(), ort, 45.0)
	# Stellschrauben am Gürtel des Werfers (Schicht: Brisanz, Sichere Hand)
	var guertel: Granaten = sp.granaten if is_instance_valid(sp) else null
	var weit := guertel.radius_faktor if guertel else 1.0
	var hart := guertel.schaden_faktor if guertel else 1.0
	Schiessding.druck(welt.get_tree(), mitte, Granaten.RADIUS * weit)   # Dosen fliegen, Flaschen zerspringen, Gasflaschen gehen mit hoch
	Scheibe.druck(welt.get_tree(), mitte, Granaten.RADIUS * weit)   # Fensterscheiben zerspringen
	Grubenereignis.funke(mitte, Granaten.RADIUS * weit * 0.5)   # Grubengas in der Nähe verpufft (grusel/)
	Mutterader.druck(mitte, Granaten.RADIUS * weit, func(abstand: float) -> float:   # Knoten und Herz der Mutterader (quest/)
		return roundf(Granaten.schaden(abstand / weit) * hart))
	for ziel in Wirkung.ziele(welt.get_tree()):
		var z := ziel as Node3D
		var brust := z.global_position + Vector3(0, 1.0, 0)
		var abstand := brust.distance_to(mitte)
		var menge := roundf(Granaten.schaden(abstand / weit) * hart)
		if menge <= 0.0 or not _frei(welt, mitte, brust):
			continue
		var richtung := (brust - mitte).normalized()
		var nah := abstand < Granaten.ZERREISSEN
		# nah: Treffer an den Beinen, damit sie abfliegen und Überlebende kriechen
		var punkt := z.global_position + Vector3(0, 0.45, 0) + Vector3(richtung.x, 0, richtung.z) * -0.15 if nah else brust
		zerreisst = nah
		var tot: bool = ziel.treffer(menge, &"glied" if nah else &"koerper", punkt, richtung)
		zerreisst = false
		Effekte.schadenszahl(welt, brust, menge, false)
		if nah:
			Effekte.pixelblut(welt, punkt, richtung, 10 if not tot else 18, 4.0)
	if is_instance_valid(sp) and not sp.tot:
		var abstand := (sp.global_position + Vector3(0, 0.9, 0)).distance_to(mitte)
		sp.erschuettern(clampf(1.0 - abstand / 16.0, 0.0, 0.9))
		var eigen := Granaten.selbst_schaden(abstand) if guertel == null or guertel.selbst else 0.0
		if eigen > 0.0 and _frei(welt, mitte, sp.global_position + Vector3(0, 0.9, 0)):
			sp.schaden_nehmen(eigen, ort)


## Freie Sicht durch Wände (Ebene 1) von a nach b.
static func _frei(welt: Node, a: Vector3, b: Vector3) -> bool:
	if not (welt is Node3D):
		return true
	return (welt as Node3D).get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()


# --- Resonanzkern -----------------------------------------------------------------------------------------

## Resonanzkern zündet bei ort: Grundschlag im Umkreis (Waffenschaden × Granaten.KERN_SCHADEN), dann die Resonanz
## im Großen. art "" = Schockkern: lähmt alle Getroffenen.
## stufe_ = Grad der Resonanz (1 bis 10, Resonanz.werte).
static func kern_zuenden(welt: Node, ort: Vector3, art_: String, stufe_: int, basis_: float, sp: Spieler) -> void:
	var farbe := Resonanz.farbe_von(art_) if art_ != "" else SCHOCK_FARBE
	var mitte := ort + Vector3(0, 0.3, 0)
	Effekte.lichtblitz(welt, mitte, farbe, 7.0, 8.0)
	Wirkung._funken(welt, mitte, farbe, 26)
	var umkreis := Granaten.KERN_RADIUS * (sp.granaten.kern_faktor if is_instance_valid(sp) else 1.0)   # Schicht: Obertöne
	Schussspur.ring(welt, ort + Vector3(0, 0.1, 0), Vector3.UP, 0.6, farbe, 0.3, umkreis / 0.6, 0.35)
	Effekte.klang_bei(welt, Klang.resonanz_klang("implosion"), mitte, 2.0)
	Tarnung.laerm(welt.get_tree(), ort, 30.0)
	var getroffene: Array[Node3D] = []
	for ziel in Wirkung.ziele(welt.get_tree()):
		var z := ziel as Node3D
		var brust := z.global_position + Vector3(0, 1.0, 0)
		if brust.distance_to(mitte) > umkreis or not _frei(welt, mitte, brust):
			continue
		if not Wirkung._schaden(z, basis_ * Granaten.KERN_SCHADEN, brust, (brust - mitte).normalized(), welt, farbe,
				art_, stufe_):
			getroffene.append(z)
	match art_:
		"":
			for z in getroffene:
				if z is Zombie and (z as Zombie).groesse < Wirkung.SCHWER:
					(z as Zombie).festnieten(Granaten.SCHOCK_LAEHMUNG)
					Resonanztreffer.aufleuchten(z, farbe, 1.4, 0.5, true)
		"singularitaet":
			var w := Resonanz.werte("singularitaet", stufe_)
			w.radius = float(w.radius) * 1.3
			Wirkung.singularitaet(welt, ort, w, basis_, farbe)
		"ueberspannung":
			var w := Resonanz.werte("ueberspannung", stufe_)
			w.ziele = int(w.ziele) * 2
			w.laehmung = float(w.laehmung) * 2.0
			if not getroffene.is_empty():
				Wirkung.ueberspannung(welt, getroffene[0], w, basis_, farbe)
		"echo":
			# der Schlag hallt noch zweimal nach, jedes Mal schwächer
			var w := Resonanz.werte("echo", stufe_)
			var halter := Node3D.new()
			welt.add_child(halter)
			halter.global_position = mitte
			var t := halter.create_tween()
			for i in 2:
				t.tween_interval(0.4)
				t.tween_callback(Granate._echo_puls.bind(halter, basis_ * Granaten.KERN_SCHADEN * float(w.anteil) * pow(0.7, i), farbe, stufe_))
			t.tween_callback(halter.queue_free)
		"kristallsaat":
			var w := Resonanz.werte("kristallsaat", stufe_)
			for z in getroffene:
				Wirkung.kristall(welt, z, z.global_position + Vector3(0, 1.0, 0), w, basis_, farbe)
		"seelenfaden":
			var w := Resonanz.werte("seelenfaden", stufe_)
			if is_instance_valid(sp):
				Wirkung.seelenfaden(welt, mitte, sp, float(w.heilung) * 2.0, farbe)
				for i in int(w.lichter):
					Seelenlicht.rufen(welt, mitte, sp, w, basis_, farbe)
		"zeitriss":
			var w := Resonanz.werte("zeitriss", stufe_)
			w.radius = float(w.radius) * 1.3
			w.dauer = float(w.dauer) * 1.3
			Wirkung.zeitriss(welt, mitte, w, farbe)


## Ein Nachhall des Echo-Kerns: trifft alle im Umkreis noch einmal.
static func _echo_puls(halter: Node3D, menge: float, farbe: Color, stufe_: int) -> void:
	if not is_instance_valid(halter) or not halter.is_inside_tree():
		return
	var welt := halter.get_parent()
	var mitte := halter.global_position
	Schussspur.ring(welt, mitte - Vector3(0, 0.2, 0), Vector3.UP, 0.6, farbe, 0.5, Granaten.KERN_RADIUS / 0.6, 0.3)
	Effekte.klang_bei(welt, Klang.resonanz_klang("echo"), mitte, -2.0, randf_range(0.8, 0.9))
	for ziel in Wirkung.ziele(halter.get_tree()):
		var brust := (ziel as Node3D).global_position + Vector3(0, 1.0, 0)
		if brust.distance_to(mitte) <= Granaten.KERN_RADIUS and _frei(welt, mitte, brust):
			Wirkung._schaden(ziel, menge, brust, (brust - mitte).normalized(), welt, farbe, "echo", stufe_)
