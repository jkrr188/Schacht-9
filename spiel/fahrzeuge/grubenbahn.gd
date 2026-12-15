class_name Grubenbahn
extends Node3D
## Die Grubenbahn zum Selberfahren: fährt auf dem Gleisnetz der Kristallgrube (Bahnnetz) durch alle Stationen.
## Zwei Plätze: Der Fahrer hinten stellt den Fahrhebel (vor/zurück, vier Fahrstufen je Richtung, bleibt stehen), der
## Schütze vorn hat freies Schussfeld und nach dem Ausbau das Bordgeschütz; ist der Fahrerplatz leer, stellt er die
## Fahrstufe selbst (Fernhebel). Auf der Zahnradrampe hinauf zur Zeche greift ein Zahnrad (langsamer, rollt nie zurück). Beide können dabei schießen, werfen und nachladen.
## Sie beginnt als Handdraisine: laut, etwa Gehtempo, fährt nur, solange jemand am Fahrerplatz pumpt. Am Kran im
## Lokschuppen (Lokwerkstatt) wird sie ausgebaut: Akkuantrieb, Schienenräumer, Scheinwerfer, Bordgeschütz.
## Geschlossene Schotte und der Prellbock halten sie auf. Zombies auf dem Gleis werden gerammt (Bahnwerte.rammen):
## ohne Räumer kostet jeder Treffer die halbe Fahrt, Bosse halten sie immer an. Das Fahrgeräusch lockt Zombies an.
## Koop: Die Plätze führen ihre Spieler selbst (Platz), wer frei auf dem Deck steht, wird mitgenommen.
## Zahlen in Bahnwerte, Modelle aus blender/bunker/bahn.py.

signal ausgebaut(kennung: String)
signal angeschlagen(wucht: float)
signal gerammt(gegner: Node3D, toedlich: bool)

const ACHSE := 1.05            ## Abstand der Achsen von der Mitte
const HALB := 1.86             ## Mitte bis Pufferteller
const HALB_PFLUG := 2.5        ## Mitte bis Spitze des Schienenräumers
const SCHIENE := 0.12          ## Schienenoberkante über dem Boden
const DECK := 0.46             ## Deck über der Schienenoberkante
const RAD := 0.2
const ZAHNRAD := 0.14          ## Teilkreis des Treibzahnrads (dreht schneller als die Räder)
const BREIT := 0.95            ## halbe Breite der Zone, in der die Bahn rammt
const TAKT := 0.25             ## s zwischen zwei Prüfungen von Bereich, Licht und Raumschlaf
const ABSTIEG := 1.3           ## so weit neben der Gleismitte steigt man ab
const RANGIER_TEMPO := 1.4     ## m/s, so zieht die Werkstatt die Bahn zurecht
const WARM := Color(1.0, 0.82, 0.55)
const HELL := Color(1.0, 0.94, 0.8)

var bunker: Bunker
var netz: Bahnnetz
var gleis := Bahnnetz.RING
var s := 0.0
var tempo := 0.0                ## m/s, + = vor (Umlaufsinn des Rings, der Schützenplatz voraus)
var hebel := 0                  ## Raste des Fahrhebels, −RASTEN … +RASTEN
var gesperrt := false           ## die Werkstatt arbeitet an ihr: steht fest, niemand stellt den Hebel
var ausbau := {}                ## Kennung (Bahnwerte.AUSBAU) → true
var fahrer: Platz
var schuetze: Platz
var plaetze: Array[Platz] = []
var einstieg: Kaufpunkt
var geschuetz: Bordgeschuetz
var anzeige: Fahranzeige
var sperren: Array[Dictionary] = []   ## {gleis, s, schott}: Schotte quer über dem Gleis (Ring oder Abzweig)
var gefahren := 0.0             ## Meter insgesamt
var rammstoesse := 0
var tempo_faktor := 1.0         ## Stellschrauben der Schicht (Umformer: Schnellgang, Rammsporn)
var ramm_faktor := 1.0
var halt_grund := ""          ## warum sie trotz Fahrhebel steht (für die Fahranzeige), sonst leer

var _wagen: Node3D
var _koerper: AnimatableBody3D
var _raeder: Array[Node3D] = []
var _zahnrad: Node3D
var _wippe: Node3D
var _hebel: Node3D
var _teile := {}                ## Kennung → Array[Node3D] (Anbauteile dieses Ausbaus)
var _lampe: OmniLight3D
var _strahler: Array[SpotLight3D] = []   ## [vorn, hinten]
var _linsen: Array[StandardMaterial3D] = []
var _rollen: AudioStreamPlayer3D
var _antrieb: AudioStreamPlayer3D
var _uhr := 0.0
var _ramm_zeit := {}            ## Kennung des Gegners/Spielers → Zeitpunkt des letzten Stoßes
var _laerm := 0.0
var _takt := 0.0
var _phase := 0.0
var _richtung := 1.0            ## letzte Fahrtrichtung (Scheinwerfer)
var _stand := 10.0              ## so lange steht sie schon
var _sichtbar := true
var _rangier_eile := 1.0
var _rangier := -1.0            ## Ort auf dem eigenen Gleis, an den die Werkstatt die Bahn gerade zieht (−1: keiner)
var _zahn := false              ## steht gerade auf der Zahnstange der Rampe
var _zahn_weg := 0.0


## Stellt die Bahn bei start aufs Gleis (nächster Punkt des Rings) und sammelt die Schotte ein, die das Gleis queren.
func einrichten(b: Bunker, n: Bahnnetz, start: Vector3) -> void:
	bunker = b
	netz = n
	gleis = Bahnnetz.RING
	s = n.ring_naechster(start).s
	for schott in b.schotte:
		var ort := schott.global_position
		var nah := n.ring_naechster(ort)
		if float(nah.abstand) < 1.6 and absf(ort.y) < 2.0:
			sperren.append({"gleis": Bahnnetz.RING, "s": nah.s, "schott": schott})
			continue
		for i in n.abzweige.size():
			var k: Curve3D = n.abzweige[i].kurve
			var u := k.get_closest_offset(ort)
			if k.sample_baked(u).distance_to(ort) < 1.6:
				sperren.append({"gleis": i + 1, "s": u, "schott": schott})
				break
	_bauen()
	_stellen()
	reset_physics_interpolation()


func hat(kennung: String) -> bool:
	return ausbau.get(kennung, false)


## Mitte bis zum vordersten Teil in Fahrtrichtung.
func halb() -> float:
	return HALB_PFLUG if hat("pflug") else HALB


## Treibt gerade etwas die Bahn an? Der Akku immer, die Wippe nur mit jemandem am Fahrerplatz.
func angetrieben() -> bool:
	return not gesperrt and (hat("akku") or not fahrer.frei())


## Fernhebel: Ist der Fahrerplatz leer, stellt der Schütze die Fahrstufe über das Gestänge zum Fahrhebel (so fährt
## man allein und bedient dabei das Bordgeschütz). Ohne Akku pumpt niemand: die Draisine rollt dann nur aus.
func fernhebel() -> bool:
	return fahrer.frei()


## Sitzt gerade jemand auf der Bahn?
func besetzt() -> bool:
	for p in plaetze:
		if not p.frei():
			return true
	return false


func steht() -> bool:
	return absf(tempo) < 0.02


## Die Werkstatt hält die Bahn fest (an) oder gibt sie wieder frei. Der Fahrhebel springt dabei auf Halt.
func festhalten(an: bool) -> void:
	gesperrt = an
	_rangier = -1.0
	if an:
		hebel = 0
		tempo = 0.0
		if _hebel:
			_hebel.rotation.x = 0.0
	if einstieg:
		_einstieg_schalten()


## Zieht die festgehaltene Bahn langsam an den Ort ziel auf ihrem Gleis (mit allen, die auf ihr stehen).
func rangieren(ziel: float, eile := 1.0) -> void:
	if gesperrt:
		_rangier = ziel
		_rangier_eile = eile


func _rangierschritt(delta: float) -> float:
	var rest := _rangier - s
	var sinn := 1.0
	if gleis == Bahnnetz.RING:
		rest = wrapf(rest, -netz.laenge / 2.0, netz.laenge / 2.0)
	else:
		sinn = float(netz.abzweige[gleis - 1].sinn)
	if absf(rest) < 0.004:
		_rangier = -1.0
		return 0.0
	var weit := RANGIER_TEMPO * _rangier_eile * delta
	return clampf(rest, -weit, weit) * sinn


## Fahrhebel um eine Raste vor (+1) oder zurück (−1).
func hebel_stellen(schritt: int) -> void:
	if gesperrt:
		return
	var neu := clampi(hebel + signi(schritt), -Bahnwerte.RASTEN, Bahnwerte.RASTEN)
	if neu == hebel:
		return
	hebel = neu
	_klang("hebel", -6.0, 1.0 + 0.05 * hebel)
	if neu == 0 and absf(tempo) > 3.0 and angetrieben():
		_klang("bremse", -10.0, randf_range(0.95, 1.05))
	if _hebel:
		var t := _hebel.create_tween()
		t.tween_property(_hebel, "rotation:x", deg_to_rad(hebel * 7.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Baut einen Ausbau an (Bahnwerte.AUSBAU). false, wenn es ihn nicht gibt oder er schon dran ist.
func ausbauen(kennung: String) -> bool:
	if not Bahnwerte.AUSBAU.has(kennung) or hat(kennung):
		return false
	ausbau[kennung] = true
	_anbauen(kennung)
	ausgebaut.emit(kennung)
	return true


# --- Plätze --------------------------------------------------------------------------------------------------------

## Der Spieler steigt auf: erst der Fahrerplatz, sonst der Schützenplatz.
func aufsteigen(sp: Spieler) -> bool:
	for p in plaetze:
		if p.frei() and p.besetzen(sp):
			return true
	return false


func platz_von(sp: Spieler) -> Platz:
	for p in plaetze:
		if p.spieler == sp:
			return p
	return null


## Auf den anderen Platz wechseln (nur wenn er frei ist).
func platz_wechseln(sp: Spieler) -> bool:
	var von := platz_von(sp)
	if von == null:
		return false
	var nach := schuetze if von == fahrer else fahrer
	if not nach.uebernehmen(von):
		return false
	_klang("hebel", -12.0, 0.7)
	return true


## Absteigen: neben das Gleis auf die Seite, auf die man schaut (wenn dort Platz ist), sonst die andere, sonst hinter
## oder vor die Bahn. false, wenn rundum alles verstellt ist. Den Schwung der Fahrt nimmt man mit.
func absteigen(sp: Spieler) -> bool:
	var p := platz_von(sp)
	if p == null:
		return false
	var links := global_basis.x
	var blick := -sp.kamera.global_basis.z if sp.kamera else links
	var zuerst := 1.0 if blick.dot(links) >= 0.0 else -1.0
	var fuss := p.global_position
	var kandidaten: Array[Vector3] = [fuss + links * zuerst * ABSTIEG, fuss - links * zuerst * ABSTIEG,
		global_position - global_basis.z * (halb() + 0.9), global_position + global_basis.z * (halb() + 0.9)]
	for k in kandidaten:
		var boden: Variant = _abstieg_frei(fuss, k)
		if boden != null:
			p.raeumen(boden, global_basis.z * tempo * 0.8)
			return true
	return false


## Kann man von fuss nach ziel absteigen? Gibt den Punkt auf dem Boden zurück oder null.
func _abstieg_frei(fuss: Vector3, ziel: Vector3) -> Variant:
	var raum := get_world_3d().direct_space_state
	var aus: Array[RID] = [_koerper.get_rid()]
	var quer := PhysicsRayQueryParameters3D.create(fuss + Vector3(0, 1.0, 0), ziel + Vector3(0, 1.0, 0), 1 | Spieler.EBENE_SPERRE, aus)
	if not raum.intersect_ray(quer).is_empty():
		return null
	var runter := PhysicsRayQueryParameters3D.create(ziel + Vector3(0, 1.0, 0), ziel + Vector3(0, -1.6, 0), 1, aus)
	var treffer := raum.intersect_ray(runter)
	if treffer.is_empty():
		return null
	return treffer.position + Vector3(0, 0.03, 0)


## Der Hinweis zum Aufsteigen steht nur da, solange es geht: nicht in der Werkstatt, nicht für den, der schon mitfährt.
func _einstieg_schalten() -> void:
	var voll := true
	for p in plaetze:
		voll = voll and not p.frei()
	var selbst := bunker != null and bunker.spieler != null and is_instance_valid(bunker.spieler) and platz_von(bunker.spieler) != null
	einstieg.aktiv = not gesperrt and not voll and not selbst


func _einstieg_pruefen(sp: Spieler) -> String:
	if sp.platz != null:
		return "Du fährst schon mit"
	for p in plaetze:
		if p.frei():
			return ""
	return "Kein Platz frei"


# --- Fahren --------------------------------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if not Steuerung.ist_gefangen():
		return
	for p in plaetze:
		if p.frei() or p.spieler.tot:
			continue
		var sp := p.spieler
		if p == fahrer or (p == schuetze and fernhebel()):
			if Input.is_action_just_pressed("vor"):
				hebel_stellen(1)
			elif Input.is_action_just_pressed("zurueck"):
				hebel_stellen(-1)
		if Input.is_action_just_pressed("links") or Input.is_action_just_pressed("rechts"):
			platz_wechseln(sp)
		elif Input.is_action_just_pressed("springen"):
			if not absteigen(sp):
				Effekte.klang_bei(bunker, Klang.absage(), sp.global_position + Vector3(0, 1.5, 0), -8.0)


func _physics_process(delta: float) -> void:
	_uhr += delta
	for p in plaetze:
		if not p.frei() and p.spieler.tot:
			p.freigeben()
	var zahn := netz.zahnstange(gleis, s)
	if zahn != _zahn:
		_zahn = zahn
		if absf(tempo) > 0.3:
			_klang("anschlag", -16.0, 1.4)   # das Zahnrad greift in die Zahnstange (oder lässt sie los)
	tempo = Bahnwerte.tempo_neu(tempo, 0 if gesperrt else hebel, hat("akku"), angetrieben(), delta, tempo_faktor, zahn)
	if steht():
		if _stand < 0.0:
			_stand = 0.0
		_stand += delta
	elif _stand > 1.5 and hat("akku") and absf(tempo) > 0.3:
		_stand = -1.0
		_klang("glocke", -7.0)
		Tarnung.locken(get_tree(), global_position, 14.0)
	elif _stand > 0.0 and absf(tempo) > 0.3:
		_stand = -1.0
	var d := tempo * delta
	if gesperrt:
		d = _rangierschritt(delta) if _rangier >= 0.0 else 0.0
	elif d != 0.0:
		var frei := d
		d = _hindernisse(d)
		if absf(d) >= absf(frei) * 0.5:
			halt_grund = ""
	if hebel == 0:
		halt_grund = ""
	if d != 0.0:
		_rollen_um(d)
		if _zahn:
			_zahn_weg += absf(d)
			if _zahn_weg > 0.5:   # das Zahnrad klackt über die Zähne
				_zahn_weg = 0.0
				_klang("hebel", -15.0, randf_range(0.55, 0.65))
	_bewegtes(delta, d)
	_klaenge(delta)
	_takt -= delta
	if _takt <= 0.0:
		_takt = TAKT
		_bereich_pruefen()


## Prüft den Weg d (Meter, mit Vorzeichen): Schotte und Prellbock halten auf, Zombies und Spieler im Weg werden gerammt
## oder halten die Bahn an. Gibt den Weg zurück, den sie wirklich rollt.
func _hindernisse(d: float) -> float:
	var sinn := signf(d)
	var spitze := netz.weiter(gleis, s, sinn * halb())
	# Schotte quer über dem Gleis
	for sp: Dictionary in sperren:
		var schott: Schott = sp.schott
		if int(sp.gleis) != int(spitze.gleis) or not is_instance_valid(schott) or schott.durchfahrt_frei():
			continue
		var bis := 0.0
		if int(sp.gleis) == Bahnnetz.RING:
			bis = netz.ringweg(spitze.s, sp.s, sinn) - 0.3
		else:   # auf einem Abzweig zählt s ab der Weichenspitze, „vor“ läuft in Richtung seines sinn
			bis = (float(sp.s) - float(spitze.s)) * sinn * float(netz.abzweige[int(sp.gleis) - 1].sinn) - 0.3
		if bis < -1.0 or bis > absf(d) + 0.01:
			continue   # weit weg (oder schon dahinter: bis läuft dann einmal um den Ring)
		halt_grund = "Schott geschlossen"
		return _anschlagen(sinn * maxf(bis, 0.0))
	# Prellbock am Ende eines Abzweigs
	if int(spitze.gleis) != Bahnnetz.RING:
		var a: Dictionary = netz.abzweige[int(spitze.gleis) - 1]
		var rest := float(a.laenge) - 0.45 - float(spitze.s)
		if d * int(a.sinn) > 0.0 and rest < absf(d):
			halt_grund = "Gleisende"
			return _anschlagen(sinn * maxf(rest, 0.0))
	# Gegner und Spieler vor der Bahn
	return _rammen(d)


func _anschlagen(d: float) -> float:
	if absf(tempo) > 0.6:
		var wucht := clampf(absf(tempo) / Bahnwerte.TEMPO_AKKU, 0.0, 1.0)
		_klang("anschlag", lerpf(-14.0, -2.0, wucht), lerpf(1.1, 0.9, wucht))
		Tarnung.locken(get_tree(), global_position, lerpf(8.0, 24.0, wucht))
		for p in plaetze:
			if not p.frei():
				p.spieler.erschuettern(0.15 + 0.45 * wucht)
		angeschlagen.emit(wucht)
	tempo = 0.0
	return d


func _rammen(d: float) -> float:
	var sinn := signf(d)
	var vor := global_basis.z * sinn
	var links := global_basis.x
	var spitze := global_position + vor * halb()
	var weit := 0.55 + absf(d)
	var pflug := hat("pflug")
	var baum := get_tree()
	for k in baum.get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		var z := k as Zombie
		if z == null or z.ist_tot() or z.zustand == Zombie.Zustand.AUFTAUCHEN:
			continue
		var rel := z.global_position - spitze
		var voraus := rel.dot(vor)
		var seite := rel.dot(links)
		if absf(rel.y) > 1.6 or absf(seite) > BREIT + 0.2 * z.groesse or voraus < -0.5 or voraus > weit:
			continue
		var id := z.get_instance_id()
		var schwer := z.boss or z.groesse >= 1.5
		var r := Bahnwerte.rammen(tempo, pflug, schwer)
		r.schaden = float(r.schaden) * ramm_faktor
		var zur_seite := (links * (signf(seite) if absf(seite) > 0.05 else (1.0 if randf() < 0.5 else -1.0)) + vor * 0.5).normalized()
		if float(r.schaden) <= 0.0:
			if r.halt:
				halt_grund = "Etwas Großes steht im Gleis"
				tempo = 0.0
				return 0.0
			z.stossen(zur_seite, 1.0)   # Schrittfahrt mit Räumer: beiseite schieben
			continue
		if _uhr - float(_ramm_zeit.get(id, -10.0)) < Bahnwerte.RAMM_PAUSE:
			if r.halt:   # der Brocken steht noch im Weg
				halt_grund = "Etwas Großes steht im Gleis"
				tempo = 0.0
				return 0.0
			continue
		_ramm_zeit[id] = _uhr
		rammstoesse += 1
		var punkt := z.global_position + Vector3(0, 0.9, 0)
		var richtung := (vor + zur_seite * 0.7 + Vector3(0, 0.25, 0)).normalized()
		Elite.stufe_quelle = Elite.BAHN   # die Bahn bricht Kristallpanzer (gegner/elite/)
		var tot := z.treffer(r.schaden, &"koerper", punkt, richtung)
		Elite.stufe_quelle = -1
		if not tot and is_instance_valid(z):
			z.stossen(richtung, 2.2)
		Effekte.pixelblut(bunker, punkt, richtung, 22 if tot else 12, 4.5)
		Effekte.schadenszahl(bunker, punkt, r.schaden, false)
		var wucht := clampf(absf(tempo) / Bahnwerte.TEMPO_AKKU, 0.2, 1.0)
		_klang("ramm", lerpf(-10.0, -2.0, wucht), randf_range(0.9, 1.1))
		for p in plaetze:
			if not p.frei():
				p.spieler.erschuettern(0.1 + 0.25 * wucht)
		gerammt.emit(z, tot)
		tempo *= float(r.faktor)
		if r.halt:
			halt_grund = "Etwas Großes steht im Gleis"
			tempo = 0.0
			return 0.0
		d *= float(r.faktor)
	# Spieler, die nicht mitfahren und auf dem Gleis stehen
	for k in _alle_spieler():
		var sp := k as Spieler
		if sp == null or sp.tot or sp.platz != null:
			continue
		var rel := sp.global_position - spitze
		var voraus := rel.dot(vor)
		var seite := rel.dot(links)
		if rel.y > DECK - 0.2 or rel.y < -1.0 or absf(seite) > BREIT - 0.15 or voraus < -0.3 or voraus > weit:
			continue
		var schaden := Bahnwerte.spieler_schaden(tempo)
		if schaden <= 0.0:
			tempo = 0.0
			return 0.0
		var id := sp.get_instance_id()
		if _uhr - float(_ramm_zeit.get(id, -10.0)) < 1.0:
			continue
		_ramm_zeit[id] = _uhr
		var weg := links * (signf(seite) if absf(seite) > 0.05 else 1.0)
		sp.velocity = weg * 5.0 + vor * absf(tempo) * 0.6 + Vector3(0, 2.6, 0)
		sp.schaden_nehmen(schaden, spitze)
		_klang("ramm", -6.0, 1.15)
	return d


## Rollt d Meter weiter. Wer frei auf dem Deck steht, fährt mit: Das Deck ist ein bewegter Körper, die Physik trägt ihn.
func _rollen_um(d: float) -> void:
	var w := netz.weiter(gleis, s, d)
	gleis = w.gleis
	s = w.s
	gefahren += absf(d)
	_richtung = signf(d)
	_stellen()
	for rad in _raeder:
		rad.rotate_x(d / RAD)
	_zahnrad.rotate_x(d / ZAHNRAD)


## Alle Spieler der Partie (Koop: die Gruppe der Zombie-Ziele, sonst der eine Spieler des Bunkers).
func _alle_spieler() -> Array:
	var liste := get_tree().get_nodes_in_group(Zielwahl.GRUPPE)
	if bunker.spieler != null and is_instance_valid(bunker.spieler) and not liste.has(bunker.spieler):
		liste.append(bunker.spieler)
	return liste


func _stellen() -> void:
	var lage := netz.lage(gleis, s, ACHSE)
	global_transform = lage


## Stellt die Bahn an einen Ort im Netz (Tests, Fotos, Neustart). Sie steht danach.
func versetzen(auf_gleis: int, bei: float) -> void:
	gleis = auf_gleis
	s = bei
	tempo = 0.0
	hebel = 0
	if _hebel:
		_hebel.rotation.x = 0.0
	_stellen()
	reset_physics_interpolation()


## Was sich an der Bahn bewegt: Wippe, Licht in Fahrtrichtung.
func _bewegtes(delta: float, d: float) -> void:
	if _wippe and _wippe.visible:
		if d != 0.0 and angetrieben():
			_phase += absf(d) * 2.4
		_wippe.rotation.x = lerp_angle(_wippe.rotation.x, sin(_phase) * deg_to_rad(11.0), 1.0 - exp(-delta * 14.0))
	if hat("licht") and _strahler.size() == 2:
		var vorn := (_richtung if not steht() else (signf(hebel) if hebel != 0 else _richtung)) >= 0.0
		for i in 2:
			var an := vorn == (i == 0)
			_strahler[i].light_energy = move_toward(_strahler[i].light_energy, 7.0 if an else 0.0, delta * 30.0)
			_linsen[i].emission_energy_multiplier = move_toward(_linsen[i].emission_energy_multiplier, 4.0 if an else 0.25, delta * 16.0)


func _klaenge(delta: float) -> void:
	var betrag := absf(tempo)
	var akku := hat("akku")
	var anteil := clampf(betrag / Bahnwerte.TEMPO_AKKU, 0.0, 1.0)
	_schleife(_rollen, betrag > 0.15, lerpf(-22.0, -7.0, sqrt(anteil)), lerpf(0.55, 1.35, anteil), delta)
	var treibt := betrag > 0.15 and angetrieben() and hebel != 0
	if akku:
		if _antrieb.stream != Klang.bahn("motor"):
			_antrieb.stream = Klang.bahn("motor")
		_schleife(_antrieb, betrag > 0.1 or (hebel != 0 and angetrieben()), lerpf(-20.0, -10.0, anteil), lerpf(0.7, 1.6, anteil), delta)
	else:
		_schleife(_antrieb, treibt, lerpf(-16.0, -6.0, clampf(betrag / Bahnwerte.TEMPO_HAND, 0.0, 1.0)),
			lerpf(0.55, 1.15, clampf(betrag / Bahnwerte.TEMPO_HAND, 0.0, 1.0)), delta)
	# Lärm: Wer mitfährt, verrät sich; eine leere Bahn lockt nur
	_laerm -= delta
	if _laerm <= 0.0:
		_laerm = Bahnwerte.LAERM_TAKT
		var weite := Bahnwerte.laerm(tempo, akku)
		if weite > 0.0:
			var besetzt := false
			for p in plaetze:
				besetzt = besetzt or not p.frei()
			if besetzt:
				Tarnung.laerm(get_tree(), global_position, weite)
			else:
				Tarnung.locken(get_tree(), global_position, weite)


func _schleife(spieler: AudioStreamPlayer3D, an: bool, laut: float, hoehe: float, delta: float) -> void:
	if an:
		if not spieler.playing:
			spieler.volume_db = -40.0
			spieler.play()
		spieler.volume_db = lerpf(spieler.volume_db, laut, 1.0 - exp(-delta * 8.0))
		spieler.pitch_scale = lerpf(spieler.pitch_scale, hoehe, 1.0 - exp(-delta * 6.0))
	elif spieler.playing:
		spieler.volume_db = move_toward(spieler.volume_db, -45.0, delta * 80.0)
		if spieler.volume_db <= -44.0:
			spieler.stop()


func _klang(art: String, laut := 0.0, hoehe := 1.0) -> void:
	if is_inside_tree():
		Effekte.klang_bei(bunker, Klang.bahn(art), global_position + Vector3(0, 0.8, 0), laut, hoehe)


## Lampen leuchten nur den Bereich aus, in dem die Bahn gerade steht; in einem schlafenden Bereich sieht sie niemand.
func _bereich_pruefen() -> void:
	var b := BunkerPlan.bereich_nahe(global_position + Vector3(0, 0.5, 0))
	var wach := bunker.raumschlaf == null or bunker.raumschlaf.ist_wach(b)
	if wach != _sichtbar:
		_sichtbar = wach
		_wagen.visible = wach
	var maske := (Geisterschicht.lampen_ebenen(b) if b >= 0 else 0xFFFFF) | Beleuchtung.ALLGEMEIN
	_lampe.light_cull_mask = maske
	for l in _strahler:
		l.light_cull_mask = maske
	if _ramm_zeit.size() > 40:
		_ramm_zeit.clear()


# --- Bau -----------------------------------------------------------------------------------------------------------

func _bauen() -> void:
	_wagen = Node3D.new()
	_wagen.position.y = SCHIENE
	add_child(_wagen)
	_teil("bahn_fahrwerk")
	_teil("bahn_hebelbock")
	for z: float in [ACHSE, -ACHSE]:
		var achse := Node3D.new()
		achse.position = Vector3(0, RAD, z)
		_wagen.add_child(achse)
		achse.add_child(Requisit.teil("bahn_radsatz", {}, Zombie.EBENE_ZOMBIE))
		_raeder.append(achse)
	# Treibzahnrad unter der Mitte: greift auf der Zahnradrampe in die Zahnstange
	_zahnrad = Node3D.new()
	_zahnrad.position = Vector3(0, RAD, 0)
	_wagen.add_child(_zahnrad)
	_zahnrad.add_child(Requisit.teil("bahn_zahnrad", {}, Zombie.EBENE_ZOMBIE))
	# Handdraisine: Bock und Wippe (verschwinden mit dem Akkuantrieb)
	var bock := _teil("bahn_wippe_bock")
	_wippe = Node3D.new()
	_wippe.position = Vector3(0, DECK + 0.84, 0)
	_wagen.add_child(_wippe)
	_wippe.add_child(Requisit.teil("bahn_wippe", {}, Zombie.EBENE_ZOMBIE))
	_teile["hand"] = [bock, _wippe]
	_hebel = Node3D.new()
	_hebel.position = Vector3(0.38, DECK + 0.3, -0.62)
	_wagen.add_child(_hebel)
	_hebel.add_child(Requisit.teil("bahn_fahrhebel", {}, Zombie.EBENE_ZOMBIE))
	# Körper: Deck und Fahrwerk als ein Kasten (Welt-Ebene: hält Schüsse, Spieler und Zombies auf)
	_koerper = AnimatableBody3D.new()
	_koerper.sync_to_physics = false
	_koerper.collision_layer = 1
	_koerper.collision_mask = 0
	var form := CollisionShape3D.new()
	var kasten := BoxShape3D.new()
	kasten.size = Vector3(1.3, DECK + 0.02, 3.3)
	form.shape = kasten
	form.position = Vector3(0, SCHIENE + (DECK + 0.02) / 2.0, 0)
	_koerper.add_child(form)
	add_child(_koerper)
	# Plätze: Fahrer hinten am Hebel, Schütze vorn
	fahrer = _platz("Fahrerplatz", Vector3(0, SCHIENE + DECK, -1.0))
	schuetze = _platz("Schützenplatz", Vector3(0, SCHIENE + DECK, 1.0))
	einstieg = Kaufpunkt.new()
	einstieg.einrichten("Grubenbahn: aufsteigen", 0, null, 2.7)
	einstieg.position = Vector3(0, SCHIENE + DECK + 0.75, 0)
	einstieg.pruefung = _einstieg_pruefen
	add_child(einstieg)
	einstieg.benutzt.connect(aufsteigen)
	for p in plaetze:
		p.besetzt.connect(func(_sp: Spieler) -> void: _einstieg_schalten())
		p.geraeumt.connect(func(_sp: Spieler) -> void: _einstieg_schalten())
	# Grubenlampe am Handlauf (brennt immer, hat ihren eigenen Akku)
	_lampe = OmniLight3D.new()
	_lampe.position = Vector3(0.5, SCHIENE + DECK + 1.25, -1.42)
	_lampe.light_color = WARM
	_lampe.light_energy = 0.9
	_lampe.omni_range = 4.5
	_lampe.omni_attenuation = 1.5
	_lampe.shadow_enabled = false
	_wagen.add_child(_lampe)
	_rollen = _schleifenspieler("rollen")
	_antrieb = _schleifenspieler("wippe")
	anzeige = Fahranzeige.new()
	add_child(anzeige)
	anzeige.verbinden_bahn(self)


func _teil(name: String, farben := {}) -> MeshInstance3D:
	var mi := Requisit.teil(name, farben, Zombie.EBENE_ZOMBIE)
	if mi:
		_wagen.add_child(mi)
	return mi


func _platz(titel: String, ort: Vector3) -> Platz:
	var p := Platz.new()
	p.titel = titel
	p.position = ort
	add_child(p)
	plaetze.append(p)
	return p


func _schleifenspieler(art: String) -> AudioStreamPlayer3D:
	var sp := AudioStreamPlayer3D.new()
	sp.stream = Klang.bahn(art)
	sp.volume_db = -40.0
	sp.max_distance = 45.0
	sp.unit_size = 6.0
	sp.position = Vector3(0, 0.5, 0)
	if AudioServer.get_bus_index(&"Raum") >= 0:
		sp.bus = &"Raum"
	add_child(sp)
	return sp


func _anbauen(kennung: String) -> void:
	match kennung:
		"akku":
			for t: Node3D in _teile.get("hand", []):
				t.visible = false
			_teile["akku"] = [_teil("bahn_akkutrog")]
			var form := CollisionShape3D.new()
			var kasten := BoxShape3D.new()
			kasten.size = Vector3(1.1, 0.66, 1.0)
			form.shape = kasten
			form.position = Vector3(0, SCHIENE + DECK + 0.33, 0.08)
			_koerper.add_child(form)
			_antrieb.stop()
		"pflug":
			var vorn := _teil("bahn_pflug")
			var hinten := _teil("bahn_pflug")
			hinten.rotation.y = PI
			_teile["pflug"] = [vorn, hinten]
		"licht":
			for i in 2:
				var m := Stoffe.leucht(HELL, 0.25)
				_linsen.append(m)
			_teile["licht"] = [_teil("bahn_scheinwerfer", {"leucht-vorn": _linsen[0], "leucht-hinten": _linsen[1]})]
			for i in 2:
				var l := SpotLight3D.new()
				l.light_color = HELL
				l.light_energy = 0.0
				l.spot_range = 26.0
				l.spot_angle = 30.0
				l.spot_angle_attenuation = 0.7
				l.spot_attenuation = 0.8
				l.light_specular = 0.5
				l.light_volumetric_fog_energy = 2.2
				l.shadow_bias = 0.05
				l.shadow_normal_bias = 1.2
				l.shadow_enabled = Steuerung.grafik_stufe <= Grafik.MITTEL
				l.add_to_group(Grafik.GRUPPE_SCHATTEN)
				l.position = Vector3(-0.58, DECK + (1.62 if i == 0 else 0.95), 0.6 if i == 0 else -0.44)
				l.rotation = Vector3(deg_to_rad(-7.0), PI if i == 0 else 0.0, 0)   # SpotLight leuchtet nach −z
				_wagen.add_child(l)
				_strahler.append(l)
			_takt = 0.0
		"geschuetz":
			var kranz := _teil("bahn_drehkranz")
			geschuetz = Bordgeschuetz.new()
			geschuetz.position = Vector3(0, DECK + 1.02, 1.0)
			_wagen.add_child(geschuetz)
			geschuetz.einrichten(self, schuetze)
			_teile["geschuetz"] = [kranz, geschuetz]
