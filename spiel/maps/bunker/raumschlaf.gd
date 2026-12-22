class_name Raumschlaf
extends Node
## Legt Bereiche schlafen, die mehr als einen Schritt vom Spieler entfernt sind (zu Fuß durch Schotte und Durchgänge
## oder eine Fahrt mit dem Förderkorb, siehe BunkerPlan.abstand). Wach sind also nur der Bereich des Spielers und seine
## Nachbarn; die übrigen Bereiche und Etagen kosten fast nichts:
## - Ihre Einrichtung wird nicht gezeichnet (fällt aus Sichtprüfung, Schatten und SDFGI heraus).
## - Sie steht still: Bildschirme, Spuk, Fundstücke, Tweens, Animationen, Partikel und Klänge pausieren.
## - Ihre Lampen bleiben aus (Lichtblick), ebenso ihre Spiegelungssonden: Eine Sonde nimmt nur auf, solange ihr Bereich
##   wach ist (sonst fehlte die Einrichtung im Spiegelbild), und behält das Bild über den Schlaf.
## - Zombies laufen weiter und kommen an, sind dort aber unsichtbar und ohne Animation (Zombie.schlafen).
## Die Raumhülle (Wände, Böden, Decken, Träger, Lichtfuge) bleibt immer stehen: Kollision, Verdecker und die
## Lichtrechnung sehen sie, und ein Bereich, der aufwacht, hat nie ein Loch in der Wand. Was man sieht, schläft nicht:
## Ist eine Öffnung von einem wachen Bereich in einen schlafenden im Bild (offene Tür, offenes Schott, der Schacht hinauf,
## BunkerPlan.durchblicke), wacht der dahinter auf. Dafür sitzt in jeder Öffnung ein VisibleOnScreenNotifier3D, den
## Godot gegen Blickfeld und Verdecker prüft; ein kleiner Kasten in der Tür ist dabei viel genauer als einer um den
## ganzen Raum (die Verdeckungsrechnung nimmt für einen großen Kasten jede Lücke irgendwo in seinem Bildausschnitt).
## Die Melder liegen auf einer eigenen Render-Ebene, die nur die Kamera sieht: Nimmt eine Spiegelungssonde auf,
## zählt das sonst auch als „im Bild“, und jeder aufwachende Bereich weckte über seine Sonden den nächsten.
## Beim Start schläft alles außer Startbereich und Nachbarn: Das erste Bild zeichnet nur, was man sehen kann.
##
## Die Einrichtung jedes Bereichs hängt dazu unter einem Halter (Knoten „Bereich_<Name>“), der beim Schlafen unsichtbar
## und angehalten wird. Ihre festen Körper bleiben in der Physik (DISABLE_MODE_KEEP_ACTIVE), Schießdinge ruhen.

## so lange nach dem letzten Blick in einen Bereich bleibt er wach
const NACHLAUF := 1.5
## so lange muss ein Bereich nicht mehr gebraucht werden, bevor er einschläft (kein Hin und Her an der Türschwelle)
const EINSCHLAFEN_NACH := 2.5
## so oft wird geprüft, welche Zombies in schlafenden Bereichen laufen
const ZOMBIE_TAKT := 0.2
## Render-Ebene der Melder in den Öffnungen (Ebene 21, jenseits der 20 im Editor): Die Kamera bekommt sie dazu,
## Spiegelungssonden und alles andere sehen sie nicht.
const EBENE_MELDER := 1 << 20

var halter := {}             ## Bereich → Node3D, unter dem die Einrichtung des Bereichs hängt
var wach := {}               ## Bereich → bool
var hier := -1               ## Bereich des Spielers (zuletzt bekannter)
var aus := false             ## abgeschaltet: alles bleibt wach (Vergleichsmessung, messen.gd raumschlaf=aus)

var _spieler: Node3D
var _sonden := {}            ## Bereich → Array[ReflectionProbe]
var _durchblicke: Array[Dictionary] = []   ## {melder: VisibleOnScreenNotifier3D, a, b (Bereiche), schott (oder null)}
var _gesehen := {}           ## Bereich → Zeitpunkt, an dem man zuletzt durch eine Öffnung in ihn hineinsah
var _gebraucht := {}         ## Bereich → Zeitpunkt, an dem er zuletzt gebraucht wurde
var _zeit := 0.0
var _zombie_zeit := 0.0


## Hängt die Einrichtung der Map (Kinder von bunker, die keine Raumhülle und keine Spiellogik sind) unter die Halter
## der Bereiche und legt alles schlafen, was vom Start aus mehr als einen Schritt entfernt ist.
## einrichtung: die Knoten, die dafür in Frage kommen; sonden: Spiegelungssonden (wachen mit ihrem Bereich auf);
## schotte: ein geschlossenes Schott versperrt auch den Blick.
func einrichten(bunker: Node3D, spieler: Node3D, einrichtung: Array[Node], sonden: Array[ReflectionProbe],
		schotte: Array[Schott] = []) -> void:
	_spieler = spieler
	process_priority = -10   # vor dem Lichtblick: der fragt, welche Bereiche wach sind
	for b in BunkerPlan.NAMEN.size():
		var h := Node3D.new()
		h.name = "Bereich_%s" % BunkerPlan.NAMEN[b]
		bunker.add_child(h)
		halter[b] = h
		wach[b] = true
		_gebraucht[b] = 0.0
		_gesehen[b] = -INF
		_sonden[b] = []
	for k in einrichtung:
		if not is_instance_valid(k) or k.get_parent() != bunker or not _schlaeft_mit(k):
			continue
		var b := bereich_des_knotens(k as Node3D)
		if b < 0:
			continue
		k.reparent(halter[b], true)
		var koerper := k.find_children("*", "CollisionObject3D", true, false)
		if k is CollisionObject3D:
			koerper.append(k)
		for c in koerper:
			if not (c is RigidBody3D):
				(c as CollisionObject3D).disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	for s in sonden:
		var b := BunkerPlan.bereich_nahe(s.global_position)
		if b >= 0:
			s.reparent(halter[b], true)
			(_sonden[b] as Array).append(s)
	for d in BunkerPlan.durchblicke():
		var m := VisibleOnScreenNotifier3D.new()
		m.aabb = d.kasten
		m.layers = EBENE_MELDER
		add_child(m)   # unter einem Node (nicht Node3D): Weltkoordinaten
		var zu: Schott = null
		for s in schotte:
			if (d.kasten as AABB).grow(0.5).has_point(s.global_position):
				zu = s
		_durchblicke.append({"melder": m, "a": d.a, "b": d.b, "schott": zu})
	hier = BunkerPlan.bereich_nahe(spieler.global_position)
	for b: int in halter:
		_setzen(b, aus or hier < 0 or BunkerPlan.abstand(hier, b) <= 1)


## Kommt der Knoten unter einen Halter? Nur sichtbare Einrichtung; Logik, die mehrere Bereiche betrifft, bleibt, wo sie ist.
static func _schlaeft_mit(k: Node) -> bool:
	if not (k is Node3D) or k is Light3D or k is OccluderInstance3D or k is VisibleOnScreenNotifier3D:
		return false
	if k is Foerderkorb or k is Rohrpost or k is Schott or k is Sammlung or k is WorldEnvironment or k is NavigationRegion3D:
		return false
	if k is Raumtuer or k is Traumloch or k.has_meta(&"huelle"):   # Türen und Raumhüllen der Bauplätze (kolonie/umbau.gd)
		return false
	# reine Kollision (Bau.kollision): kostet nichts, und Zombies laufen auch in schlafenden Bereichen
	if k.get_class() == "StaticBody3D" and k.get_script() == null:
		return false
	return true


## Bereich eines Knotens der Einrichtung: nach der Render-Ebene seiner Modelle (jeder Bereich baut auf seiner eigenen,
## Bunker.ebene_von), bei geteilten Ebenen nach der Höhe; ohne eindeutige Ebene nach dem Ort.
static func bereich_des_knotens(k: Node3D) -> int:
	if k.has_meta(&"bereich"):   # ein ganzer Raum an einem Halter sagt es selbst (kolonie/raumsatz.gd)
		return int(k.get_meta(&"bereich"))
	var sichtbar: VisualInstance3D = k as VisualInstance3D
	if sichtbar == null:
		for v in k.find_children("*", "VisualInstance3D", true, false):
			if not (v is Light3D):
				sichtbar = v
				break
	if sichtbar:
		var b := Bunker.bereich_der_ebene(sichtbar.layers, sichtbar.global_position.y)
		if b >= 0:
			return b
	return BunkerPlan.bereich_nahe(k.global_position)


## Bereich wach halten (sichtbar, läuft) oder schlafen legen.
func _setzen(b: int, an: bool) -> void:
	wach[b] = an
	var h: Node3D = halter[b]
	h.visible = an
	h.process_mode = Node.PROCESS_MODE_INHERIT if an else Node.PROCESS_MODE_DISABLED


## Ist der Bereich wach? (Unbekannte Bereiche, etwa -1 außerhalb aller Räume, gelten als wach.)
func ist_wach(b: int) -> bool:
	return wach.get(b, true)


## Alle Bereiche wecken und wach lassen (an = true) bzw. wieder schlafen lassen, was nicht gebraucht wird.
func abschalten(an: bool) -> void:
	aus = an
	if aus:
		for b: int in halter:
			if not wach[b]:
				_setzen(b, true)


func _process(delta: float) -> void:
	_zeit += delta
	if is_instance_valid(_spieler):
		var b := BunkerPlan.bereich_von(_spieler.global_position)
		if b >= 0:
			hier = b
	var kamera := get_viewport().get_camera_3d()
	if kamera and kamera.cull_mask & EBENE_MELDER == 0:
		kamera.cull_mask |= EBENE_MELDER
	var nah := {}
	for b: int in halter:
		if hier < 0 or BunkerPlan.abstand(hier, b) <= 1:
			nah[b] = true
	_hineinsehen(nah)
	var schlafen := -1   # höchstens einen Bereich je Bild schlafen legen (Aufwachen geht sofort)
	for b: int in halter:
		var gebraucht: bool = aus or nah.has(b) or _zeit - float(_gesehen[b]) <= NACHLAUF
		if gebraucht:
			_gebraucht[b] = _zeit
			if not wach[b]:
				_setzen(b, true)
		elif wach[b] and schlafen < 0 and _zeit - float(_gebraucht[b]) >= EINSCHLAFEN_NACH:
			schlafen = b
	if schlafen >= 0:
		_setzen(schlafen, false)
	_zombie_zeit -= delta
	if _zombie_zeit <= 0.0:
		_zombie_zeit = ZOMBIE_TAKT
		_zombies_pruefen()


## Sieht man von einem nahen Bereich aus durch eine Öffnung in einen anderen (Öffnung im Bild, Schott offen), gehört der
## dazu, und von ihm aus weiter (Blick durch zwei Türen hintereinander). Merkt sich, wann man zuletzt hineinsah.
func _hineinsehen(nah: Dictionary) -> void:
	var weiter := true
	while weiter:
		weiter = false
		for d in _durchblicke:
			if nah.has(d.a) == nah.has(d.b) or (d.schott != null and not (d.schott as Schott).offen):
				continue
			if not (d.melder as VisibleOnScreenNotifier3D).is_on_screen():
				continue
			var b: int = d.b if nah.has(d.a) else d.a
			nah[b] = true
			_gesehen[b] = _zeit
			weiter = true


## Zombies in schlafenden Bereichen schlafen (unsichtbar, ohne Animation, laufen aber weiter), alle anderen sind ganz da.
func _zombies_pruefen() -> void:
	for z in get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		if z is Zombie and not (z as Zombie).ist_tot():
			var b := BunkerPlan.bereich_von((z as Zombie).global_position)
			(z as Zombie).schlafen(b >= 0 and not ist_wach(b))
