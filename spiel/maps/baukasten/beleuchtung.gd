class_name Beleuchtung
extends Node
## Lampen des Bunkers. Neonröhren und Hängelampen hängen am Stromnetz und bleiben dunkel, bis im
## Generatorraum der Strom eingeschaltet wird. Rotes Notlicht und Akku-Scheinwerfer brennen immer.
## Hier laufen auch das Flackern, die Rundumleuchten und die Einschalt-Folge.
## Die Spannung im Netz (netz_faktor) lässt sich dimmen und abschalten, Lampe für Lampe vom Ort weg oder auf ihn zu
## (spannung, für die Stromausfälle der Geisterschicht); Notlicht und Akku-Lampen lassen sich herunterregeln.

signal strom_ist_an
signal strom_kommt                 ## der Hauptschalter liegt um, die Lampen springen gleich nacheinander an

const WEISS := Color(0.85, 0.92, 1.0)
const WARM := Color(1.0, 0.86, 0.66)
const NOTROT := Color(1.0, 0.16, 0.06)
## Ebenen, die jede Lampe zusätzlich beleuchtet: 1 = Effekte, 2 = Waffe, 10 = Zombies
const ALLGEMEIN := 1 | 2 | 512

var bau: Bau
var strom := false
var generator := Vector3.ZERO   ## von hier breitet sich der Strom beim Einschalten aus
var netz_faktor := 1.0          ## Spannung im Netz: 1 = voll, 0 = Ausfall (Geisterschicht)
## Lichtinseln statt Flutlicht (Lichtstimmung): Lampen am Netz schwächer und kürzer, manche tot, matt oder flackernd,
## das Fülllicht der Raumhülle nur ein Hauch. Setzt der Bunker vor dem Bau; andere Maps bleiben, wie sie sind.
var stimmung := false
## Stellschraube fürs Einschalten: Callable(ort: Vector3) -> float, Sekunden bis die Lampe dort anspringt (-1 = wie
## sonst nach dem Abstand vom Generator). Die Kristallgrube schaltet so Station für Station (grusel/grubengrusel.gd).
var verzug_fuer := Callable()

var _netz: Array[Dictionary] = []        ## {licht, stoff, energie, stoff_energie, ort, rest}
var _notlicht: Array[Dictionary] = []    ## {licht, stoff, energie, ort}
var _flackern: Array[Dictionary] = []    ## {licht, stoff, energie, stoff_energie, zeit}
var _drehen: Array[Node3D] = []
var _akku: Array[Dictionary] = []        ## Akku-Lampen: {licht, energie, art} (art: scheinwerfer, schacht)
var _zufall := RandomNumberGenerator.new()


func _init(baukasten: Bau) -> void:
	bau = baukasten
	_zufall.seed = 1234


## Neonröhre unter der Decke. am_netz: erst mit Strom an. quer: Röhre entlang x statt z.
func neonroehre(ort: Vector3, quer := false, schatten := false, flackert := false, am_netz := true,
		farbe := WEISS, energie := 2.6, reichweite := 11.0) -> OmniLight3D:
	var stoff := Stoffe.leucht(farbe, 5.0)
	_leuchte("neonleuchte", ort, 90.0 if quer else 0.0, {"leucht-roehre": stoff})
	var licht := OmniLight3D.new()
	licht.position = ort + Vector3(0, -0.15, 0)
	licht.light_color = farbe
	licht.light_energy = energie
	licht.omni_range = reichweite
	licht.omni_attenuation = 1.2
	licht.light_size = 0.4
	licht.light_volumetric_fog_energy = 1.2
	_schatten(licht, schatten)
	Bau.ausblenden(licht)
	licht.light_cull_mask = bau.ebene | ALLGEMEIN
	bau.wurzel.add_child(licht)
	_anmelden(licht, stoff, am_netz, flackert, ort)
	return licht


## Industrielle Hängelampe mit Schirm, strahlt nach unten (am Netz).
func haengelampe(ort: Vector3, schatten := false, flackert := false, energie := 7.0, winkel := 55.0) -> SpotLight3D:
	var stoff := Stoffe.leucht(WARM, 6.0)
	_leuchte("haengelampe", ort, fposmod(ort.x * 37.0 + ort.z * 11.0, 90.0), {"leucht-birne": stoff})
	var licht := SpotLight3D.new()
	licht.position = ort + Vector3(0, -0.15, 0)
	licht.rotation_degrees = Vector3(-90, 0, 0)
	licht.light_color = WARM
	licht.light_energy = energie
	licht.spot_range = 14.0
	licht.spot_angle = winkel
	licht.spot_attenuation = 1.1
	licht.light_size = 0.15
	licht.light_volumetric_fog_energy = 2.0
	_schatten(licht, schatten)
	Bau.ausblenden(licht)
	licht.light_cull_mask = bau.ebene | ALLGEMEIN
	bau.wurzel.add_child(licht)
	# etwas Streulicht nach oben, damit die Decke nicht schwarz ist
	var streu := OmniLight3D.new()
	streu.position = ort + Vector3(0, -0.4, 0)
	streu.light_color = WARM
	streu.light_energy = energie * 0.08
	streu.omni_range = 7.0
	streu.light_volumetric_fog_energy = 0.0
	Bau.ausblenden(streu)
	streu.light_cull_mask = bau.ebene | ALLGEMEIN
	bau.wurzel.add_child(streu)
	_anmelden(licht, stoff, true, flackert, ort)
	_anmelden(streu, null, true, false, ort)
	return licht


## Rote Notlampe an der Wand (immer an, mit Strom gedimmt). normale zeigt in den Raum.
func notlampe(ort: Vector3, normale: Vector3, flackert := false, energie := 1.6) -> OmniLight3D:
	var stoff := Stoffe.leucht(NOTROT, 4.0)
	_leuchte("notlampe", ort, rad_to_deg(atan2(normale.x, normale.z)), {"leucht-not": stoff})
	var licht := OmniLight3D.new()
	licht.position = ort + normale * 0.35
	licht.light_color = NOTROT
	licht.light_energy = energie
	licht.omni_range = 7.0
	licht.omni_attenuation = 1.4
	licht.light_volumetric_fog_energy = 2.2
	Bau.ausblenden(licht)
	licht.light_cull_mask = bau.ebene | ALLGEMEIN
	bau.wurzel.add_child(licht)
	_notlicht.append({"licht": licht, "stoff": stoff, "energie": energie, "ort": ort})
	if flackert:
		_flackern.append({"licht": licht, "stoff": stoff, "energie": energie, "stoff_energie": 4.0, "zeit": 0.3, "immer": true})
	return licht


## Akku-Scheinwerfer auf Stativ (immer an): gibt dem Anfang Licht, bevor der Strom läuft.
func scheinwerfer(fuss: Vector3, ziel: Vector3, energie := 9.0, schatten := true) -> SpotLight3D:
	var gier := rad_to_deg(atan2(ziel.x - fuss.x, ziel.z - fuss.z))
	var stativ := Requisit.stellen(bau, "stativ", fuss, gier + 180.0, {}, false)
	var kopf := Node3D.new()
	kopf.position = fuss + Vector3(0, 1.8, 0)
	bau.wurzel.add_child(kopf)
	kopf.look_at_from_position(kopf.position, ziel, Vector3.UP)
	var gehaeuse := Requisit.stellen(bau, "scheinwerfer_kopf", Vector3.ZERO, 0.0, {}, false)
	if gehaeuse:
		gehaeuse.reparent(kopf, false)
		gehaeuse.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if stativ:
		stativ.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var licht := SpotLight3D.new()
	licht.position = Vector3(0, 0, -0.12)
	licht.light_color = WARM
	licht.light_energy = energie
	licht.spot_range = 18.0
	licht.spot_angle = 38.0
	licht.spot_attenuation = 0.9
	licht.light_size = 0.2
	licht.light_volumetric_fog_energy = 2.5
	_schatten(licht, schatten)
	Bau.ausblenden(licht, 30.0)
	licht.light_cull_mask = bau.ebene | ALLGEMEIN
	kopf.add_child(licht)
	bau.kollision(Transform3D(Basis.IDENTITY, fuss + Vector3(0, 0.9, 0)), Vector3(0.5, 1.8, 0.5))
	_akku.append({"licht": licht, "energie": energie, "art": "scheinwerfer"})
	return licht


## Glühbirne im Drahtkorb (z. B. im Förderkorb). Ohne am_netz hängt sie am Akku und brennt immer.
func kaefiglampe(ort: Vector3, energie := 1.4, reichweite := 5.0, flackert := false, am_netz := false, farbe := WARM) -> OmniLight3D:
	var stoff := Stoffe.leucht(farbe, 6.0)
	_leuchte("kaefiglampe", ort, 0.0, {"leucht-birne": stoff})
	var licht := OmniLight3D.new()
	licht.position = ort + Vector3(0, -0.1, 0)
	licht.light_color = farbe
	licht.light_energy = energie
	licht.omni_range = reichweite
	licht.omni_attenuation = 1.3
	licht.light_size = 0.05
	licht.light_volumetric_fog_energy = 1.5
	Bau.ausblenden(licht)
	licht.light_cull_mask = bau.ebene | ALLGEMEIN
	bau.wurzel.add_child(licht)
	if am_netz:
		_anmelden(licht, stoff, true, flackert, ort)
	elif flackert:
		_flackern.append({"licht": licht, "stoff": stoff, "energie": energie, "stoff_energie": 6.0, "zeit": 0.4, "immer": true})
	return licht


## Arbeitslicht hoch oben in einem Schacht, strahlt senkrecht nach unten (Akku, immer an).
## Im Volumen-Nebel steht darunter eine Lichtsäule; mit Schatten zeichnen Gitter und Streben ihr Muster auf den Boden.
func schachtlicht(ort: Vector3, energie := 16.0, winkel := 17.0, reichweite := 24.0, farbe := Color(0.78, 0.88, 1.0)) -> SpotLight3D:
	bau.block(ort + Vector3(0, 0.18, 0), Vector3(0.7, 0.3, 0.7), Stoffe.metall(Color(0.16, 0.16, 0.16), 0.5), false, 0.0, false)
	var scheibe := bau.block(ort, Vector3(0.6, 0.04, 0.6), Stoffe.leucht(farbe, 9.0), false, 0.0, false)
	scheibe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var licht := SpotLight3D.new()
	licht.position = ort + Vector3(0, -0.1, 0)
	licht.rotation_degrees = Vector3(-90, 0, 0)
	licht.light_color = farbe
	licht.light_energy = energie
	licht.spot_range = reichweite
	licht.spot_angle = winkel
	licht.spot_attenuation = 0.7
	licht.light_size = 0.25
	licht.light_volumetric_fog_energy = 3.5
	_schatten(licht, true)
	Bau.ausblenden(licht, 44.0)
	licht.light_cull_mask = bau.ebene | ALLGEMEIN
	bau.wurzel.add_child(licht)
	_akku.append({"licht": licht, "energie": energie, "art": "schacht", "stoff": (scheibe.mesh as BoxMesh).material})
	return licht


## Rotierende Warnleuchte (immer an).
func rundumlicht(ort: Vector3, energie := 10.0) -> void:
	var dreh := Node3D.new()
	dreh.position = ort
	bau.wurzel.add_child(dreh)
	var strahl := SpotLight3D.new()
	strahl.light_color = NOTROT
	strahl.light_energy = energie
	strahl.spot_range = 22.0
	strahl.spot_angle = 22.0
	strahl.light_volumetric_fog_energy = 3.0
	strahl.rotation_degrees = Vector3(-18, 0, 0)
	Bau.ausblenden(strahl)
	strahl.light_cull_mask = bau.ebene | ALLGEMEIN
	dreh.add_child(strahl)
	var gegen := strahl.duplicate() as SpotLight3D
	gegen.rotation_degrees = Vector3(-18, 180, 0)
	dreh.add_child(gegen)
	_drehen.append(dreh)
	var kuppel := MeshInstance3D.new()
	var kugel := SphereMesh.new()
	kugel.radius = 0.15
	kugel.height = 0.22
	kugel.material = Stoffe.leucht(NOTROT, 6.0)
	kuppel.mesh = kugel
	kuppel.position = ort
	bau.wurzel.add_child(kuppel)
	bau.block(ort + Vector3(0, -0.12, 0), Vector3(0.3, 0.06, 0.3), Stoffe.metall(Color(0.12, 0.12, 0.12), 0.5), false)


## Beliebige Lichtquelle ans Netz hängen (z. B. Tanks, Bildschirme, Reaktorkern).
func am_netz(licht: Light3D, stoff: StandardMaterial3D = null, rest := 0.0) -> void:
	if stimmung and licht.has_meta("fuell") and licht is OmniLight3D:
		licht.light_energy *= Lichtstimmung.FUELL
		(licht as OmniLight3D).omni_range *= Lichtstimmung.FUELL_REICHWEITE
		licht.light_volumetric_fog_energy = 0.0   # kein grauer Dunst im ganzen Raum: Staub leuchtet nur unter Lampen
	_netz.append({"licht": licht, "stoff": stoff, "energie": licht.light_energy,
		"stoff_energie": stoff.emission_energy_multiplier if stoff else 0.0, "ort": licht.global_position if licht.is_inside_tree() else licht.position, "rest": rest})
	_setze(_netz[-1], rest)


func _anmelden(licht: Light3D, stoff: StandardMaterial3D, netz: bool, flackert: bool, ort := Vector3.INF) -> void:
	if netz:
		var los := _stimmen(licht, stoff, ort)
		_netz.append({"licht": licht, "stoff": stoff, "energie": licht.light_energy,
			"stoff_energie": stoff.emission_energy_multiplier if stoff else 0.0, "ort": licht.position, "rest": 0.0,
			"flackert": flackert or los == "zuckt", "tot": los == "tot"})
		_setze(_netz[-1], 0.0)
	elif flackert:
		_flackern.append({"licht": licht, "stoff": stoff, "energie": licht.light_energy,
			"stoff_energie": stoff.emission_energy_multiplier if stoff else 0.0, "zeit": 0.5, "immer": true})


## Lampe am Netz nach der Lichtstimmung herrichten (nur mit stimmung): schwächer, kürzer, steiler zum Rand; das Los
## nach dem Ort der Leuchte macht sie matt und gelb, flackernd oder tot (Lichtstimmung.los). Gibt das Los zurück.
func _stimmen(licht: Light3D, stoff: StandardMaterial3D, ort: Vector3) -> String:
	if not stimmung:
		return ""
	var los := Lichtstimmung.los(ort) if ort != Vector3.INF else ""
	licht.light_energy *= Lichtstimmung.HELL
	licht.light_color = licht.light_color * Lichtstimmung.ton(ort)
	if licht is OmniLight3D:
		var o := licht as OmniLight3D
		o.omni_range *= Lichtstimmung.REICHWEITE
		o.omni_attenuation = maxf(o.omni_attenuation, Lichtstimmung.ABFALL)
	elif licht is SpotLight3D:
		var s := licht as SpotLight3D
		s.spot_range *= Lichtstimmung.REICHWEITE
		s.spot_attenuation = maxf(s.spot_attenuation, Lichtstimmung.ABFALL)
	if stoff:
		stoff.emission = stoff.emission * Lichtstimmung.ton(ort)
	if los == "matt":
		licht.light_energy *= Lichtstimmung.MATT_HELL
		licht.light_color = licht.light_color * Lichtstimmung.MATT_FARBE
		if stoff:
			stoff.emission = stoff.emission * Lichtstimmung.MATT_FARBE
			stoff.emission_energy_multiplier *= Lichtstimmung.MATT_HELL
	return los


func _schatten(licht: Light3D, an: bool) -> void:
	licht.shadow_enabled = an
	if an:
		licht.add_to_group(Grafik.GRUPPE_SCHATTEN)
		licht.shadow_bias = 0.04
		licht.shadow_normal_bias = 1.2


## Nächste leuchtende Lampe am Stromnetz auf derselben Etage, waagrecht höchstens weite entfernt (für den
## Lampenschläger), sonst null.
func lampe_bei(ort: Vector3, weite: float) -> Light3D:
	var beste: Light3D = null
	var naechst := weite
	for e in _netz:
		var l: Light3D = e.licht
		if not is_instance_valid(l) or not l.visible or e.get("kaputt", false) or l.has_meta("fuell") or l.has_meta("weg"):
			continue   # das Fülllicht der Raumhülle ist keine Lampe, die man zerschlagen kann
		var p := l.global_position
		if absf(p.y - ort.y) > 11.0:
			continue   # andere Etage
		var d := Vector2(p.x - ort.x, p.z - ort.z).length()
		if d < naechst:
			naechst = d
			beste = l
	return beste


## Lampen (Netz und Notlicht) im Umkreis, die gerade wirklich leuchten: ihre Einträge {licht, ort, …}, ohne Fülllicht und
## ohne schlafende oder ausgeblendete Bereiche. Für die Lichtregie (Schatten, Flackern bei Bossen).
func leuchtende(ort: Vector3, weite: float) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	var quadrat := weite * weite
	for lampen: Array[Dictionary] in [_netz, _notlicht]:
		for e in lampen:
			if (e.ort as Vector3).distance_squared_to(ort) > quadrat or not is_instance_valid(e.licht):
				continue
			var l: Light3D = e.licht
			if l.is_visible_in_tree() and not l.has_meta("fuell"):
				liste.append(e)
	return liste


## Eine Lampe am Netz zucken lassen (anteil ihrer Helligkeit, 1 = wieder normal). Aus und kaputt bleibt aus.
func zucken(e: Dictionary, anteil: float) -> void:
	if e.has("rest") and strom and not e.get("kaputt", false) and not e.get("aus", false):
		_setze(e, anteil)


## Schlägt eine Lampe kaputt: aus, bleibt aus (auch beim Einschalten des Stroms), flackert nicht mehr.
func zerschlagen(licht: Light3D) -> void:
	for e in _netz:
		if e.licht == licht:
			e["kaputt"] = true
			_setze(e, 0.0)
			e.energie = 0.0
			e.stoff_energie = 0.0
	for i in range(_flackern.size() - 1, -1, -1):
		if _flackern[i].licht == licht:
			_flackern.remove_at(i)
	licht.visible = false


## Lichtschalter: schaltet die Netzlampen eines Bereichs aus oder wieder an. ebene = Render-Ebene des Bereichs,
## von/bis = Höhenbereich seiner Etage (geteilte Ebenen liegen auf verschiedenen Etagen). Gibt die Zahl der Lampen zurück.
## Ausgeschaltete Lampen bleiben auch dunkel, wenn der Strom erst später kommt; kaputte bleiben kaputt.
func schalten(ebene: int, von: float, bis: float, an: bool) -> int:
	var menge := 0
	for e in _netz:
		var l: Light3D = e.licht
		if not is_instance_valid(l) or e.get("kaputt", false) or (l.light_cull_mask & ebene & ~ALLGEMEIN) == 0:
			continue
		var y := l.global_position.y if l.is_inside_tree() else l.position.y
		if y < von or y >= bis:
			continue
		e["aus"] = not an
		menge += 1
		if strom:
			_setze(e, 1.0 if an else 0.0)
	return menge


## Brennt im Bereich noch wenigstens eine Lampe (nicht zerschlagen, nicht abgeschaltet)?
func ist_an(ebene: int, von: float, bis: float) -> bool:
	for e in _netz:
		var l: Light3D = e.licht
		if not is_instance_valid(l) or e.get("kaputt", false) or e.get("aus", false) or (l.light_cull_mask & ebene & ~ALLGEMEIN) == 0:
			continue
		var y := l.global_position.y if l.is_inside_tree() else l.position.y
		if y >= von and y < bis:
			return true
	return false


## Gehäuse einer Lampe als Requisit (assets/bunker/), ohne Schatten; farben gibt der Lampe ihr eigenes Leuchtmaterial.
func _leuchte(name: String, ort: Vector3, drehung: float, farben: Dictionary) -> void:
	var m := Requisit.stellen(bau, name, ort, drehung, farben, false)
	if m:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Lampe am Netz auf eine neue Grundhelligkeit und Farbe stellen (Wandel der Kolonie, kolonie/wandel.gd): Das Netz merkt
## sich die neue Energie, sonst stellte die nächste Spannungsänderung die alte wieder her.
func umstellen(l: Light3D, energie: float, farbe: Color) -> void:
	l.light_color = farbe
	for e in _netz:
		if e.licht == l:
			e.energie = energie
			_setze(e, 1.0 if strom else float(e.get("rest", 0.0)))
			return
	l.light_energy = energie
	l.visible = energie > 0.01


## Grundhelligkeit einer Lampe, wie das Netz sie sich merkt (nach der Lichtstimmung); sonst ihre jetzige Energie.
func energie_von(l: Light3D) -> float:
	for e in _netz:
		if e.licht == l:
			return float(e.energie)
	return l.light_energy


## Anteil 0 = aus, 1 = volle Helligkeit (mal der Spannung im Netz). Unsichtbare Lichter kosten nichts.
func _setze(e: Dictionary, anteil: float) -> void:
	_setze_roh(e, anteil * netz_faktor)


func _setze_roh(e: Dictionary, anteil: float) -> void:
	var l: Light3D = e.licht
	if not is_instance_valid(l):
		return
	l.light_energy = e.energie * anteil
	l.visible = anteil > 0.01
	if e.stoff:
		(e.stoff as StandardMaterial3D).emission_energy_multiplier = maxf(e.stoff_energie * anteil, 0.05)


## Spannung im ganzen Netz ändern: faktor 0 = Ausfall, 1 = voll (auch darüber: kurzes Aufblitzen). Ohne ort sofort;
## mit ort schaltet eine Lampe nach der anderen um, mit kurzem Zucken, nach Abstand zum Ort: vom Ort weg, oder mit
## nach_innen von den fernsten her, sodass die Dunkelheit auf den Ort zukommt. Am Lichtschalter ausgeschaltete und
## kaputte Lampen bleiben dunkel. Gibt zurück, nach wie vielen Sekunden die letzte Lampe umschaltet.
func spannung(faktor: float, ort := Vector3.INF, nach_innen := false) -> float:
	var alt := netz_faktor
	netz_faktor = maxf(faktor, 0.0)
	var weiteste := 0.0
	if ort != Vector3.INF:
		for e in _netz:
			weiteste = maxf(weiteste, ort.distance_to(e.ort))
	var dauer := 0.0
	for e in _netz:
		if e.get("kaputt", false) or e.get("aus", false):
			continue
		var ziel: float = 1.0 if strom else float(e.get("rest", 0.0))
		if ort == Vector3.INF:
			_setze(e, ziel)
			continue
		var d: float = ort.distance_to(e.ort)
		var verzug := (weiteste - d if nach_innen else d) * 0.035 + _zufall.randf_range(0.0, 0.25)
		dauer = maxf(dauer, verzug)
		var t := create_tween()
		t.tween_interval(verzug)
		for schritt in [alt * 0.3, alt, alt * 0.1, netz_faktor * 0.6, alt * 0.2]:
			t.tween_callback(_setze_roh.bind(e, ziel * schritt))
			t.tween_interval(_zufall.randf_range(0.03, 0.09))
		t.tween_callback(_setze.bind(e, ziel))
	return dauer + 0.5


## Akku-Lampen (Scheinwerfer auf Stativ, Arbeitslicht im Schacht; art leer = alle) auf einen Anteil ihrer Helligkeit
## setzen; flackernd: ab jetzt mit Aussetzern.
func akku_setzen(anteil: float, art := "", flackernd := false) -> int:
	var menge := 0
	for a in _akku:
		var l: Light3D = a.licht
		if not is_instance_valid(l) or (art != "" and a.art != art):
			continue
		menge += 1
		a.energie = float(a.energie) * anteil
		l.light_energy = a.energie
		l.visible = a.energie > 0.01
		if a.get("stoff") is StandardMaterial3D:
			(a.stoff as StandardMaterial3D).emission_energy_multiplier *= maxf(anteil, 0.05)
		if flackernd and l.visible:
			_flackern.append({"licht": l, "stoff": a.get("stoff"), "energie": a.energie,
				"stoff_energie": (a.stoff as StandardMaterial3D).emission_energy_multiplier if a.get("stoff") is StandardMaterial3D else 0.0,
				"zeit": 0.5, "immer": true})
	return menge


## Notlicht herunterregeln (anteil der Helligkeit); jede jede-te Lampe flackert danach (0: keine).
func notlicht_setzen(anteil: float, jede := 0) -> void:
	for i in _notlicht.size():
		var n: Dictionary = _notlicht[i]
		var l: Light3D = n.licht
		n.energie = float(n.energie) * anteil
		l.light_energy = n.energie * (_not_mit_strom() if strom else 1.0)
		for f in _flackern:
			if f.licht == l:
				f.energie = n.energie
		if jede > 0 and i % jede == 0 and not _flackern.any(func(f: Dictionary) -> bool: return f.licht == l):
			_flackern.append({"licht": l, "stoff": n.stoff, "energie": n.energie, "stoff_energie": 4.0 * anteil, "zeit": 0.5, "immer": true})


## Strom an: Die Lampen springen nacheinander an, vom Generator aus nach außen, mit kurzem Flackern.
func strom_an() -> void:
	if strom:
		return
	strom = true
	strom_kommt.emit()
	var maximal := 0.0
	for e in _netz:
		if e.get("aus", false):
			continue   # am Lichtschalter ausgeschaltet
		var verzug: float = generator.distance_to(e.ort) * 0.035 + _zufall.randf_range(0.0, 0.35)
		if verzug_fuer.is_valid():
			var eigen: float = verzug_fuer.call(e.ort)
			if eigen >= 0.0:
				verzug = eigen + _zufall.randf_range(0.0, 0.3)
		maximal = maxf(maximal, verzug)
		_einschalten(e, verzug)
	for n in _notlicht:
		var nl: Light3D = n.licht
		create_tween().tween_property(nl, "light_energy", n.energie * _not_mit_strom(), 2.0).set_delay(1.0)
	# Tween am eigenen Node statt Timer: endet mit der Map, ruft danach nicht ins Leere
	create_tween().tween_callback(strom_ist_an.emit).set_delay(maximal + 0.8)


## So hell brennt das Notlicht, solange der Strom läuft (Anteil).
func _not_mit_strom() -> float:
	return Lichtstimmung.NOTLICHT if stimmung else 0.35


func _einschalten(e: Dictionary, verzug: float) -> void:
	var t := create_tween()
	t.tween_interval(verzug)
	if e.get("tot", false):
		# alte Röhre: zuckt ein paar Mal und bleibt dunkel (wie kaputt, auch nach einem Stromausfall)
		for schritt in Lichtstimmung.TOT_ZUCKEN:
			t.tween_callback(_setze.bind(e, schritt))
			t.tween_interval(_zufall.randf_range(0.05, 0.16))
		t.tween_callback(_toete.bind(e))
		return
	for schritt in [0.7, 0.0, 0.4, 0.0, 1.0]:
		t.tween_callback(_setze.bind(e, schritt))
		t.tween_interval(_zufall.randf_range(0.04, 0.12))
	if e.get("flackert", false):
		t.tween_callback(func(): _flackern.append({"licht": e.licht, "stoff": e.stoff, "energie": e.energie,
			"stoff_energie": e.stoff_energie, "zeit": 1.0}))


func _toete(e: Dictionary) -> void:
	e["kaputt"] = true
	_setze(e, 0.0)


func _process(delta: float) -> void:
	for f in _flackern:
		f.zeit -= delta
		if f.zeit > 0.0:
			continue
		var an := _zufall.randf() > 0.35
		f.zeit = _zufall.randf_range(0.03, 0.18) if _zufall.randf() < 0.7 else _zufall.randf_range(0.8, 3.0)
		var l: Light3D = f.licht
		if not l.visible:
			continue   # am Lichtschalter aus
		var anteil := 1.0 if an else 0.06
		l.light_energy = f.energie * anteil * (1.0 if f.get("immer", false) else (netz_faktor if strom else 0.0))
		if f.stoff:
			(f.stoff as StandardMaterial3D).emission_energy_multiplier = f.stoff_energie * anteil
	for d in _drehen:
		d.rotate_y(delta * 3.2)
