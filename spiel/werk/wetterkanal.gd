class_name Wetterkanal
extends Node
## Der Wetterkanal der Wetterwarte (Werk): ein Blechkanal über den Decken, 1,3 × 1,0 m, durch den man kriecht. In der
## Wetterwarte führt eine Steigleiter zur Mündung hoch in der Ostwand, in der Fernmeldezentrale, der Grubenwarte und im
## Werkschutz je eine Leiter zu einer Luke in der Decke. Im Kanal sehen einen die Zombies nicht (Platz.verbirgt), man
## kriecht mit vor/zurück in Blickrichtung und steigt an einem Gitter über einem anderen Raum wieder hinab.
## Zwischen Raum und Kanal wird es kurz schwarz: Der Kanal liegt nur scheinbar hinter der Luke.
## Der Kanal zeichnet auf der Ebene der Melder (Raumschlaf.EBENE_MELDER): Ihn sieht nur die Kamera, keine Lampe der Räume
## beleuchtet ihn, er hat eigene Birnen, die brennen, solange jemand drin ist. Er schläft mit keinem Bereich (Kind
## dieses Nodes). Leitern, Luken und die Kaufpunkte an den Leitern gehören dem Raum darunter und schlafen mit ihm.
## Koop: ein Platz, also einer zur Zeit (Netz später).

signal eingestiegen(sp: Spieler, ausstieg: int)
signal ausgestiegen(sp: Spieler, ausstieg: int)

const EBENE := Raumschlaf.EBENE_MELDER
const BLENDE := 0.22          ## Sekunden ab- und wieder aufblenden
const VOR_LEITER := 0.45      ## so weit vor der Wand steht, wer auf der Leiter ist
const LAMPE_ALLE := 5         ## jedes fünfte Kanalstück hat eine Birne
const STUECK := 2.0

var bunker: Bunker
var platz: Platz
var s := 0.0                  ## Weg im Kanal
var richtung := 1.0
var wechselt := false         ## Leiter, Blende: Kriechen ruht
var ausstieg_s: Array[float] = []
var einstiege: Array[Kaufpunkt] = []   ## an den Leitern in den Räumen
var luken: Array[Kaufpunkt] = []       ## im Kanal über den Räumen
var _kanal: Node3D
var _lampen: Array[OmniLight3D] = []
var _schwarz: ColorRect
var _weg := 0.0               ## Weg seit dem letzten Kriechgeräusch
var _wippen := 0.0


func aufbauen(b: Bunker) -> Wetterkanal:
	bunker = b
	name = "Wetterkanal"
	b.add_child(self)
	b.anker["wetterkanal"] = self
	platz = Platz.new()
	platz.name = "Kanalplatz"
	platz.titel = "Wetterkanal"
	add_child(platz)
	platz.geraeumt.connect(func(_sp: Spieler) -> void: _leer())
	_kanal = Node3D.new()
	_kanal.name = "Kanal"
	add_child(_kanal)
	for a: Dictionary in Werk.KANAL_AUSSTIEGE:
		ausstieg_s.append(Werk.kanal_s(a.kanal))
	_kanal_bauen()
	for i in Werk.KANAL_AUSSTIEGE.size():
		_ausstieg_bauen(i)
	var ebene := CanvasLayer.new()
	ebene.layer = 40
	add_child(ebene)
	_schwarz = ColorRect.new()
	_schwarz.color = Color(0, 0, 0, 0)
	_schwarz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_schwarz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(_schwarz)
	return self


## Die Kanalstücke als MultiMesh je Modell: gerade Stücke (gestreckt, damit sie genau passen), Ecken an den Knicken,
## Abschlüsse an den Enden, Gitter über den Ausstiegen, Birnen in jedem fünften Stück.
func _kanal_bauen() -> void:
	var lagen := {"wetterkanal": [], "wetterkanal_gitter": [], "wetterkanal_lampe": [], "wetterkanal_ecke": [], "wetterkanal_ende": []}
	var halb := Werk.KANAL_BREITE / 2.0
	var n := Werk.KANAL.size()
	var zaehler := 0
	for i in n - 1:
		var a: Vector2 = Werk.KANAL[i]
		var b: Vector2 = Werk.KANAL[i + 1]
		var d := (b - a).normalized()
		var anfang := halb if i > 0 else 0.0
		var ende := halb if i < n - 2 else 0.0
		var lang := a.distance_to(b) - anfang - ende
		var stuecke := maxi(1, ceili(lang / STUECK - 0.01))
		var l := lang / stuecke
		var dreh := Basis(Vector3.UP, atan2(d.x, d.y))
		for k in stuecke:
			var m := a + d * (anfang + (k + 0.5) * l)
			var ort := Vector3(m.x, Werk.KANAL_Y, m.y)
			var art := "wetterkanal"
			for p: Dictionary in Werk.KANAL_AUSSTIEGE:
				if (p.kanal as Vector2).distance_to(m) < l * 0.5 + 0.01:
					art = "wetterkanal_gitter"
			if art == "wetterkanal":
				zaehler += 1
				if zaehler % LAMPE_ALLE == 2:
					art = "wetterkanal_lampe"
					_lampe(ort + dreh * Vector3(0, 0.88, -0.2))
			lagen[art].append(Transform3D(dreh.scaled_local(Vector3(1, 1, l / STUECK)), ort))
	# Ecken: offen zum ankommenden und zum abgehenden Stück
	for i in range(1, n - 1):
		var rein: Vector2 = ((Werk.KANAL[i] as Vector2) - Werk.KANAL[i - 1]).normalized()
		var raus: Vector2 = ((Werk.KANAL[i + 1] as Vector2) - Werk.KANAL[i]).normalized()
		var p: Vector2 = Werk.KANAL[i]
		lagen["wetterkanal_ecke"].append(Transform3D(Basis(Vector3.UP, ecke_drehung(rein, raus)), Vector3(p.x, Werk.KANAL_Y, p.y)))
	# Abschlüsse: die Seite zum Kanal (+z) zeigt hinein
	var erste: Vector2 = ((Werk.KANAL[1] as Vector2) - Werk.KANAL[0]).normalized()
	var letzte: Vector2 = ((Werk.KANAL[n - 2] as Vector2) - Werk.KANAL[n - 1]).normalized()
	for paar: Array in [[Werk.KANAL[0], erste], [Werk.KANAL[n - 1], letzte]]:
		var p: Vector2 = paar[0]
		var d: Vector2 = paar[1]
		lagen["wetterkanal_ende"].append(Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3(p.x, Werk.KANAL_Y, p.y)))
	for art: String in lagen:
		var netz := Requisit.netz_von(art)
		if netz == null or (lagen[art] as Array).is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = netz
		mm.instance_count = (lagen[art] as Array).size()
		for k in mm.instance_count:
			mm.set_instance_transform(k, lagen[art][k])
		var mi := MultiMeshInstance3D.new()
		mi.name = art
		mi.multimesh = mm
		mi.layers = EBENE
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_kanal.add_child(mi)


## Drehung des Eckstücks (offen nach +z und +x), damit es zum ankommenden (rein) und abgehenden (raus) Stück offen ist.
static func ecke_drehung(rein: Vector2, raus: Vector2) -> float:
	for k in 4:
		var w := k * PI / 2.0
		var b := Basis(Vector3.UP, w)
		var o1 := b * Vector3(0, 0, 1)
		var o2 := b * Vector3(1, 0, 0)
		var a := Vector2(o1.x, o1.z)
		var c := Vector2(o2.x, o2.z)
		if (a.distance_to(-rein) < 0.1 and c.distance_to(raus) < 0.1) or (c.distance_to(-rein) < 0.1 and a.distance_to(raus) < 0.1):
			return w
	return 0.0


func _lampe(ort: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.78, 0.5)
	l.light_energy = 1.1
	l.omni_range = 6.0
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	l.light_cull_mask = EBENE | Waffe.EBENE_WAFFE
	l.visible = false
	_kanal.add_child(l)
	l.global_position = ort
	_lampen.append(l)


## Ein Ausstieg: im Raum die Steigleiter (gestapelt, ab 2,2 m mit Rückenschutz), die Luke in der Decke bzw. die Mündung
## mit Podest, der Kaufpunkt am Fuß der Leiter; im Kanal der Kaufpunkt über dem Gitter.
func _ausstieg_bauen(i: int) -> void:
	var a: Dictionary = Werk.KANAL_AUSSTIEGE[i]
	var ebene := Bunker.ebene_von(int(a.bereich))
	var wand := Vector3(a.wand.x, 0, a.wand.y)
	var fuss := Vector3(a.leiter.x, BunkerPlan.ETAGE_HOEHE, a.leiter.y)
	var dreh := Basis(Vector3.UP, atan2(wand.x, wand.z))
	# Leiter bis an die Decke (bzw. 1 m übers Podest), aus Meterstücken, gleichmäßig gestreckt
	var hoch: float = float(a.hoehe) if float(a.hoehe) > 0.0 else oben_von(i) + 1.0
	var anzahl := maxi(1, roundi(hoch))
	var stueck := hoch / anzahl
	var leiter := []
	var korb := []
	for k in anzahl:
		var t := Transform3D(dreh.scaled_local(Vector3(1, stueck, 1)), fuss + Vector3(0, k * stueck, 0))
		leiter.append(t)
		if k * stueck >= 2.0:
			korb.append(t)
	_vielfach("steigleiter", leiter, ebene)
	_vielfach("steigleiter_korb", korb, ebene)
	if float(a.hoehe) > 0.0:
		var luke := Requisit.teil("wetterluke", {}, ebene)
		if luke:
			bunker.add_child(luke)
			luke.global_transform = Transform3D(dreh, fuss + wand * 0.6 + Vector3(0, float(a.hoehe), 0))
	else:
		# Mündung in der Wand: Leiter kommt rechts davon an (lokal x +0,95)
		var muendung := Requisit.teil("wetterkanal_muendung", {}, ebene)
		if muendung:
			bunker.add_child(muendung)
			muendung.global_transform = Transform3D(dreh, fuss + dreh * Vector3(-0.95, 0, 0) + Vector3(0, Werk.KANAL_Y - BunkerPlan.ETAGE_HOEHE, 0))
	var rein := Kaufpunkt.new()
	rein.einrichten("In den Wetterkanal steigen", 0, bunker.konto, 2.0)
	rein.position = fuss + wand * 0.5 + Vector3(0, 1.2, 0)
	rein.pruefung = func(_sp: Spieler) -> String: return "" if platz.frei() else "Im Wetterkanal ist schon einer"
	rein.benutzt.connect(func(sp: Spieler) -> void: einsteigen(sp, i))
	bunker.add_child(rein)
	einstiege.append(rein)
	var raus := Kaufpunkt.new()
	raus.einrichten(Sprache.t("Aussteigen: %s") % Sprache.t(String(a.name)), 0, bunker.konto, 2.0)
	raus.position = Werk.kanal_punkt(ausstieg_s[i]) + Vector3(0, 0.25, 0)
	raus.pruefung = func(sp: Spieler) -> String: return "" if sp.platz == platz and not wechselt else "-"
	raus.benutzt.connect(func(sp: Spieler) -> void: aussteigen(sp, i))
	_kanal.add_child(raus)
	luken.append(raus)


func _vielfach(art: String, lagen: Array, ebene: int) -> void:
	var netz := Requisit.netz_von(art)
	if netz == null or lagen.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = netz
	mm.instance_count = lagen.size()
	for k in lagen.size():
		mm.set_instance_transform(k, lagen[k])
	var mi := MultiMeshInstance3D.new()
	mi.name = art
	mi.multimesh = mm
	mi.layers = ebene
	bunker.add_child(mi)
	# auf die echte Höhe (geteilte Render-Ebenen ordnet der Raumschlaf nach der Höhe zu)
	var y := (lagen[0] as Transform3D).origin.y
	mi.position.y = y
	for k in lagen.size():
		var t: Transform3D = lagen[k]
		mm.set_instance_transform(k, t.translated(Vector3(0, -y, 0)))


## Wie hoch man auf der Leiter steigt (über dem Boden der Etage): bis knapp unter die Luke bzw. aufs Podest.
static func oben_von(i: int) -> float:
	var a: Dictionary = Werk.KANAL_AUSSTIEGE[i]
	if float(a.hoehe) > 0.0:
		return float(a.hoehe) - 1.75
	return Werk.KANAL_Y - BunkerPlan.ETAGE_HOEHE


## Ort auf der Leiter (Füße) in der Höhe h über dem Boden.
static func leiter_ort(i: int, h: float) -> Vector3:
	var a: Dictionary = Werk.KANAL_AUSSTIEGE[i]
	return Vector3(a.leiter.x + a.wand.x * VOR_LEITER, BunkerPlan.ETAGE_HOEHE + h, a.leiter.y + a.wand.y * VOR_LEITER)


func drin(sp: Spieler) -> bool:
	return sp != null and sp.platz == platz


## Hinauf: an die Leiter, hochsteigen, abblenden, im Kanal über dem Ausstieg weiter.
func einsteigen(sp: Spieler, i: int) -> void:
	if not platz.frei() or wechselt or sp.platz != null:
		return
	wechselt = true
	platz.kopf = -1.0
	platz.verbirgt = false
	platz.global_position = leiter_ort(i, 0.0)
	if not platz.besetzen(sp):
		wechselt = false
		return
	var oben := oben_von(i)
	Effekte.klang_bei(bunker, Klang.maschine("klappe"), leiter_ort(i, oben + 1.6), -6.0, 0.8)
	var t := create_tween()
	t.tween_interval(Platz.EINSTIEG)
	t.tween_property(platz, "global_position", leiter_ort(i, oben), oben / Werk.KANAL_LEITER).set_trans(Tween.TRANS_SINE)
	t.tween_property(_schwarz, "color:a", 1.0, BLENDE)
	t.tween_callback(_im_kanal.bind(i))
	t.tween_property(_schwarz, "color:a", 0.0, BLENDE * 1.4)
	t.tween_callback(func() -> void: wechselt = false)
	eingestiegen.emit(sp, i)


func _im_kanal(i: int) -> void:
	s = ausstieg_s[i]
	platz.global_position = Werk.kanal_punkt(s)
	platz.kopf = Werk.KANAL_KOPF
	platz.verbirgt = true
	richtung = 1.0 if s < 1.0 else -1.0
	for l in _lampen:
		l.visible = true


## Hinab: abblenden, oben an der Leiter des Ausstiegs wieder hell, hinuntersteigen, absteigen.
func aussteigen(sp: Spieler, i: int) -> void:
	if not drin(sp) or wechselt:
		return
	wechselt = true
	var oben := oben_von(i)
	var t := create_tween()
	t.tween_property(_schwarz, "color:a", 1.0, BLENDE)
	t.tween_callback(func() -> void:
		platz.global_position = leiter_ort(i, oben)
		platz.kopf = -1.0
		platz.verbirgt = false)
	t.tween_property(_schwarz, "color:a", 0.0, BLENDE * 1.4)
	t.tween_property(platz, "global_position", leiter_ort(i, 0.0), oben / Werk.KANAL_LEITER).set_trans(Tween.TRANS_SINE)
	t.tween_callback(_absteigen.bind(i))
	ausgestiegen.emit(sp, i)


func _absteigen(i: int) -> void:
	var a: Dictionary = Werk.KANAL_AUSSTIEGE[i]
	var ziel := Vector3(a.leiter.x + a.wand.x * 0.8, BunkerPlan.ETAGE_HOEHE, a.leiter.y + a.wand.y * 0.8)
	platz.raeumen(ziel)
	wechselt = false


## Der Platz ist frei (ausgestiegen, gestorben): Birnen aus, Kopf und Tarnung zurück.
func _leer() -> void:
	platz.kopf = -1.0
	platz.verbirgt = false
	for l in _lampen:
		l.visible = false
	if _schwarz:
		_schwarz.color.a = 0.0


## Sofort an eine Stelle im Kanal setzen (Tests, Fotos).
func hinein(sp: Spieler, weg: float) -> void:
	platz.global_position = Werk.kanal_punkt(weg)
	if sp.platz != platz and not platz.besetzen(sp):
		return
	_im_kanal(0)
	s = weg
	platz.global_position = Werk.kanal_punkt(s)


func _physics_process(delta: float) -> void:
	if platz.frei() or wechselt or not platz.verbirgt:
		return
	var sp := platz.spieler
	var eingabe := Input.get_axis("zurueck", "vor") if Steuerung.ist_gefangen() and not sp.tot else 0.0
	if absf(eingabe) < 0.1:
		return
	var blick := -sp.kamera.global_basis.z
	var neu: Array = Werk.kriechen(s, eingabe, blick, richtung, delta)
	_weg += absf(float(neu[0]) - s)
	s = neu[0]
	richtung = neu[1]
	_wippen += delta * 7.0
	platz.global_position = Werk.kanal_punkt(s) + Vector3(0, absf(sin(_wippen)) * 0.03, 0)
	if _weg > 0.75:
		_weg = 0.0
		Effekte.klang_bei(bunker, Klang.maschine("kriechen"), platz.global_position + Vector3(0, 0.2, 0), -10.0, randf_range(0.9, 1.1))
