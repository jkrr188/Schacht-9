class_name Waffe
extends Node3D
## Die Waffe in der Hand: Schießen (Hitscan, bei Schrotflinten mehrere Kugeln), Zielen, Nachladen (Magazin oder
## Patrone für Patrone), Durchladen, Ziehen, Rückstoß, Schwanken und Effekte. Hängt über das Arsenal an der Kamera.
## Hüft- und Visierhaltung, Mündung und Auswurf werden aus dem Modell vermessen, damit jede Waffe richtig sitzt.

signal munition_geaendert(inhalt: int, reserve: int)
signal getroffen(art: int)  ## 0 = Treffer, 1 = Kopfschuss, 2 = Kill
signal geschossen

const TREFFER := 0
const KOPF := 1
const KILL := 2

const MASKE_SCHUSS := 1 | 4      ## Welt (1) und Trefferzonen (4)
const POS_HUEFTE := Vector3(0.12, -0.112, -0.34)
const POS_VISIER := Vector3(0.0, -0.081, -0.24)
const POS_SPRINT := Vector3(0.12, -0.2, -0.3)
const ROT_SPRINT := Vector3(-0.35, 0.9, 0.25)
const FOV_HUEFTE := 62.0          ## vertikal, entspricht etwa 95° horizontal in 16:9
const FOV_VISIER := 46.0
const EBENE_WAFFE := 2           ## Render-Ebene der Waffe (für ihr eigenes Fülllicht)
const ZIEH_DAUER := 0.35         ## so lange dauert das Ziehen nach einem Wechsel
const ELLBOGEN_LINKS := Vector3(-0.1, -0.6, -0.42)    ## im Raum der Kamera: die Ärmel kommen von unten ins Bild
const ELLBOGEN_RECHTS := Vector3(0.3, -0.5, -0.02)
const HAND_WEG := Vector3(-0.06, -0.46, -0.3)          ## unter dem Bildrand (altes Magazin ablegen, Patronen holen)
const HAND_HELM := Vector3(-0.15, 0.1, -0.23)        ## links am Helm: dort schaltet die linke Hand die Kopflampe …
const ELLBOGEN_HELM := Vector3(-0.42, -0.12, 0.02)    ## … mit dem Ellbogen seitlich unten, außerhalb des Bilds
const MAX_EINSCHLAEGE := 4       ## Einschlagspuren pro Schrotschuss (spart Partikel)

var daten: WaffenDaten           ## die Waffe selbst (Kennung, Name, Modell)
var werte: WaffenDaten           ## Werte mit Aufsätzen (Kopie der Daten)
var aufsaetze: Array[String] = []   ## Aufsätze von der Werkbank, höchstens einer pro Platz
const Reliquiar := preload("res://waffen/reliquiar.gd")
# Klanghöhe, Bewegung der Hand und Seitenschwung der Spielkamera.
const CHARAKTER := {
	"Vesper IX": Vector3(0.79,1.12,0.68), "Null Kelvin": Vector3(0.91,1.21,0.85),
	"Entgleisung": Vector3(0.71,1.32,0.55), "Sender 03:12": Vector3(1.14,0.76,0.72),
	"Titanenherz": Vector3(0.82,1.18,0.83), "Erbsünde": Vector3(1.06,0.87,0.59)
}
const SIEGEL := {
	"Vesper IX": "Totengeld", "Null Kelvin": "Stillstand",
	"Entgleisung": "Geisterzug", "Sender 03:12": "Rücklauf",
	"Titanenherz": "Notstrom", "Erbsünde": "Vergoldung",
}
const Glanz = preload("res://magie/siegelglanz.gd")
var _impulse := 0
var haertung := 0
var fehler := false
var stimmung := -1
var klubteile: Array[int] = []
var relikt := ""  ## Individueller Name der geborgenen Variante für diese Partie.
var resonanz := ""               ## Resonanz aus der Resonanzkammer (magie/resonanz.gd), "" = keine
var resonanz_stufe := 0           ## Form der Resonanz: 1 gestimmt, 2 entfesselt (folgt aus stufe, Waffenleiter.effekt)
var stufe := 0                    ## Waffenstufe 0 bis X (magie/waffenleiter.gd); Relikte: ihre Stufe I oder II
var mutationen: Array[String] = ["", "", ""]   ## gewählte Mutation je Platz (Stufe III, VI, IX)
var uebertakt := 0                ## Stufen über X aus der Presse der Tiefen Börse (0 bis 3, Zahlen in Boerse)
var rausch := 0                   ## Mutation Rausch: Stapel aus Kills
var ausraster := 0                ## Mutation auf Platz 2: Kills seit dem letzten Ausraster
var _rausch_bis := 0              ## Physikbild, an dem der Rausch verfliegt
var _ausraster_bis := 0           ## Physikbild, bis zu dem Zwilling bzw. Kernschmelze laufen
var in_kammer := false           ## liegt gerade in der Resonanzkammer: nicht in der Hand, schießt nicht
var ruht := false                ## die Hände sind woanders (Bordgeschütz der Grubenbahn): nicht im Bild, schießt nicht
var magazin: Magazin
var rueckstoss := Rueckstoss.new()
var spieler: Spieler
var kamera: Camera3D

var zielen := 0.0                ## 0 = Hüfte, 1 = Visier
var laedt_nach := false
var _abklingen := 0.0
var salve_rest := 0          ## Salvenabzug: so viele Schuss der laufenden Salve kommen noch
var _doppel_flink := false   ## Doppelmagazin: beim nächsten Nachladen ist das zweite Magazin dran (schnell)
var _modell: Node3D
var inspektion := 0.0
var serie := ""
var zaehler: MeshInstance3D
var ziffern: Label3D
var _halter: Node3D              ## nimmt Rückstoß, Schwanken und Nachladebewegung auf
var _muendung: Node3D
var _auswurf: Node3D
var _blitz: OmniLight3D
var _blitz_netz: MeshInstance3D
var _blitz_zeit := 0.0
var _lack_id := ""
var _lack_puls: Tween
var _federweg := 0.0
var _tritt := 0.0                ## Geschwindigkeit der visuellen Rückstoßfeder
var _nachlade_dreh := 0.0
var _audio: AudioStreamPlayer          ## nur Schüsse: Stream bleibt gesetzt, damit sich Ausklänge überlagern
var _audio_klein: AudioStreamPlayer
var _lade_tween: Tween
var _zieh := 0.0                       ## 1 = gerade gezogen (unten), 0 = bereit
var _pump := 0.0                       ## Durchladebewegung (0..1)
var _pos_huefte := POS_HUEFTE
var _pos_visier := POS_VISIER
var _pos_sprint := POS_SPRINT
var _blitz_quad: QuadMesh
# Maße des Modells in der Hand (Meter, Griff am Ursprung, Lauf nach -Z) für die Aufsätze
var _oben := 0.08
var _unten := -0.08
var _vorn := 0.16
var _muendung_y := 0.06
var _visier_ohne := POS_VISIER
var _anbau: Node3D                     ## sichtbare Aufsätze
var _netz: MeshInstance3D              ## das Netz des Modells (Aufsätze können Teile davon ersetzen)
var _netz_ganz: Mesh                   ## das Netz mit allen Teilen
var _laserpunkt: MeshInstance3D
var _resonanzbahn: Node3D
var _optik: ResonanzOptik            ## Bauteil, Schussspur und Klang der Resonanz (magie/resonanzoptik.gd)
var _endbild: Endbild                ## eigene Ausbauteile der Waffe ab Stufe IV, VII, X (waffen/endbild.gd)
var takt := 0                        ## Endbild: Register der Schrotorgel, Trefferserie der Stempeluhr, Schüsse im Dauerfeuer
var sonder_geladen := false          ## Endbild: der Sonderschuss wartet (Schichtende: Bohrschuss)
var _letzter_schuss := -1000         ## Physikbild des letzten Schusses (Dauerfeuer der Hornisse)
var _traf := -1                      ## bester Treffer des letzten Schusses (-1 = daneben)
var _einschlag := Vector3.ZERO       ## wo die Mitte des letzten Schusses einschlug (Leuchtspur des Endbilds)
var _aufstieg_offen := false         ## Endbild: ein neuer Ausbau wartet auf seine Show in der Hand
var _laser_takt := 0.0
var _laser_treffer: Dictionary = {}
static var _modellmasse: Dictionary = {}
static var schiesst: Waffe = null       ## die Waffe, deren Treffer gerade verteilt werden (wer schießt: schiesst.spieler)
var _laserstrahl: MeshInstance3D
var _laser_quelle := Vector3.ZERO       ## Austritt des Laserstrahls (im Halter)
var _haende: Haende                    ## Hände des Spielers (spieler/haende.gd); im Waffeneditor keine
var _magazin_halter: Node3D            ## trägt das Magazin (Teil des Modells oder Aufsatz): folgt beim Wechsel der Hand
var _magazin_block: MeshInstance3D     ## Pistolen: das Magazin aus dem Griff, nur sichtbar, solange es draußen ist
var _lade_phase := 0.0                 ## Fortschritt des Magazinwechsels (0 = keiner)
var _lade_dauer := 1.0
var _lade_rein := 0.5                  ## Anteil, an dem das neue Magazin sitzt
var _lade_hebel := 0.75                ## Anteil, an dem durchgeladen wird
var _lade_takt := -1.0                 ## Patrone für Patrone: Takte seit Beginn (-1 = lädt nicht)
var _lade_warten := 0.0
var _lade_anzahl := 0
var _lichter: Array[OmniLight3D] = []  ## Füll- und Kantenlicht (aus, solange die Waffe für den Nahkampf unten ist)


func einrichten(waffen_daten: WaffenDaten, besitzer: Spieler, cam: Camera3D) -> void:
	daten = waffen_daten
	werte = Aufsaetze.werte(daten, aufsaetze)
	spieler = besitzer
	kamera = cam
	magazin = Magazin.new(werte)
	_halter = Node3D.new()
	add_child(_halter)
	_baue_modell()
	serie = Arsenal.kennung(daten) if relikt.is_empty() else "relikt/"+relikt
	_meisterwerte()
	if spieler != null and not serie.is_empty():
		_zaehler_bauen()
	_anbau_zeigen()
	_audio = AudioStreamPlayer.new()
	_audio.max_polyphony = 6
	_audio.stream = Klang.schuss(daten.klang)
	_audio.volume_db = -3.0
	add_child(_audio)
	_audio_klein = AudioStreamPlayer.new()
	_audio_klein.max_polyphony = 4
	add_child(_audio_klein)
	position = POS_HUEFTE
	munition_geaendert.emit.call_deferred(magazin.inhalt, magazin.reserve)


func _zaehler_bauen() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.012,0.024,0.066)
	box.material = Stoffe.metall(Color("161c1f"),0.38,0.72, false)
	zaehler = MeshInstance3D.new()
	zaehler.mesh = box
	zaehler.layers = EBENE_WAFFE
	zaehler.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mass: AABB = _modellmasse[Arsenal.kennung(daten) if relikt.is_empty() else relikt].box
	var links := clampf(-mass.position.z*daten.skala,0.015,0.052)
	zaehler.position = Vector3(-links-0.003,_muendung_y-0.012,-minf(0.065,_vorn*0.36))
	_halter.add_child(zaehler)
	ziffern = Label3D.new()
	ziffern.position.x = -0.0065
	ziffern.rotation.y = -PI/2
	ziffern.font_size = 56
	ziffern.outline_size = 0
	ziffern.pixel_size = 0.000205
	ziffern.layers = EBENE_WAFFE
	ziffern.shaded = false
	ziffern.double_sided = false
	zaehler.add_child(ziffern)
	_zaehler_neu()

func _zaehler_neu() -> void:
	if not is_instance_valid(zaehler):
		return
	var h := Steuerung.herausforderungen
	zaehler.visible = not h.ohne_zaehler.has(serie)
	ziffern.text = "%06d" % int(h.abschuesse.get(serie,0))
	ziffern.modulate = Color(Herausforderungen.METALL[h.rang(serie)])
	var n := int(h.abschuesse.get(serie,0))
	var marke := zaehler.get_node_or_null("Siegel") as Label3D
	if n >= 50:
		if not marke:
			marke = ziffern.duplicate() as Label3D
			marke.name = "Siegel"
			marke.position.y -= 0.008
			marke.pixel_size *= 0.52
			zaehler.add_child(marke)
		marke.text = "SCHACHT IX  /  X" if n>=10000 else ("REVISOR" if h.pruefung(serie) else "IX   /   P%d" % h.rang(serie))
		marke.modulate = Color("dda570") if n < 750 else Color("58f3cf")
		marke.visible = true
	elif marke:
		marke.hide()

func zaehler_wechseln() -> void:
	var h := Steuerung.herausforderungen
	if not h.ohne_zaehler.erase(serie):
		h.ohne_zaehler[serie] = true
	_zaehler_neu()
	Steuerung._bestwerte_offen = true

func _meisterwerte() -> void:
	var h := Steuerung.herausforderungen
	var faktor := 1.0-float(h.staerke(serie))/100.0
	match h.modul(serie):
		1: werte.nachladezeit *= faktor
		2: werte.streuung_visier *= faktor
		3: werte.rueckstoss_seite *= faktor


func meisterwechsel() -> void:
	var h := Steuerung.herausforderungen
	var b := get_tree().current_scene as Bunker
	if int(h.abschuesse.get(serie,0)) < 10:
		if b: b.hud.ansage("10 KILLS   /   "+h.fortschritt(serie))
		return
	h.wechseln(serie)
	Steuerung._bestwerte_offen = true
	_werte_neu()
	if b: b.hud.ansage(h.modultext(serie))


func abschuss(kopf := false) -> void:
	var b := get_tree().current_scene as Bunker
	if not b or b.spieler != spieler or serie.is_empty() or Steuerung.frei:
		return
	var h := Steuerung.herausforderungen
	if kopf:
		h.kopfserie[serie] = int(h.kopfserie.get(serie,0))+1
	var neu := h.verbuchen(serie)
	var n := int(h.abschuesse[serie])
	if neu or n == 10:
		_werte_neu()
	if n in [10,25,50] and b.hud:
		var j := Herausforderungen.FREIGABEN.find(n)
		var titel: String = (Herausforderungen.NAMES_MODULE if Sprache.englisch() else Herausforderungen.NAMEN_MODUL)[j]
		b.hud.ansage("%s  ·  %s   [%s → %s]" % [anzeige_name(),titel,Steuerung.taste("inspizieren"),Steuerung.taste("meistermodul")])
	if n%25 == 0:
		b.konto.gutschrift(250)
		if not neu and n>25:
			b.hud.ansage("%s   ·   %d KILLS   +250" % [anzeige_name(),n])
	Steuerung._bestwerte_offen = true
	_zaehler_neu()
	munition_geaendert.emit(magazin.inhalt, magazin.reserve)
	if n in [150,350,750,1500,3000,5000,10000] and b.hud:
		var preis := {150:"FOUNDRY",350:"INSPECT II",750:"SIGIL",1500:"BLACK SITE",3000:"TRIAL · 300 HS",5000:"EVENT HORIZON",10000:"MASTER X"}
		b.hud.ansage("%s  /  %s  /  %d" % [anzeige_name(),preis[n],n],ziffern.modulate)
	elif neu and b.hud and n != 50:
		b.hud.ansage("%s   /   PRESTIGE %d" % [anzeige_name(),h.rang(serie)],ziffern.modulate)
		Effekte.klang_bei(b,Klang.kaufen(),spieler.global_position,-6.0)

## Aufstiegs-Moment: Die neuen Teile setzen sich in der Hand zusammen, danach dreht man die Waffe einmal zum Ansehen;
## auf Stufe X steht ihr Name groß im Bild.
func _aufstieg_zeigen() -> void:
	_aufstieg_offen = false
	_endbild.aufbauen()
	inspektion = 2.8
	if Endbilder.name_von(Arsenal.kennung(daten), stufe) != "":
		var b := get_tree().current_scene as Bunker
		if b and b.hud:
			b.hud.ansage(anzeige_name(), Resonanz.farbe_von(resonanz))


func pruefschau() -> void:
	if not kann_schiessen() or zielen > 0.1:
		return
	inspektion = 2.8
	var h := Steuerung.herausforderungen
	var rang := h.rang(serie)
	var b := get_tree().current_scene as Bunker
	if b and b.hud:
		b.hud.ansage("%s   [%s] %s   [%s] Counter" % [h.fortschritt(serie),Steuerung.taste("meistermodul"),h.modultext(serie),Steuerung.taste("zaehler")],Color(Herausforderungen.METALL[rang]))


func _baue_modell() -> void:
	_modell = modell_bauen(daten,relikt)
	_lack_id = Waffenoptik.lackierung(Arsenal.kennung(daten)) if relikt.is_empty() else ""
	var s := daten.skala
	_modell.scale = Vector3.ONE * s
	_modell.rotation_degrees = Vector3(0, 90, 0)   # Lauf zeigt nach -Z
	_halter.add_child(_modell)
	# Haltung aus dem Modell: Griff am Ursprung, Lauf entlang +X; Visier auf Höhe der Oberkante
	var kennung := Arsenal.kennung(daten) if relikt.is_empty() else relikt
	var mass: Dictionary = _modellmasse.get(kennung, {})
	if mass.is_empty():
		mass = vermessen(_modell)
		if kennung != "":
			_modellmasse[kennung] = mass
	var box: AABB = mass.box
	var oben := box.end.y if box.size != Vector3.ZERO else 0.72
	var vorn := box.end.x if box.size != Vector3.ZERO else 1.45
	_pos_huefte = POS_HUEFTE + daten.halten
	_pos_visier = Vector3(0.0, -oben * s - 0.003, -daten.visier_abstand)
	_pos_sprint = POS_SPRINT + daten.halten
	_visier_ohne = _pos_visier
	_oben = oben * s
	_vorn = vorn * s
	_unten = box.position.y * s if box.size != Vector3.ZERO else -0.08
	_muendung_y = float(mass.muendung_y) * s
	for netz in _modell.find_children("*", "MeshInstance3D", true, false):
		(netz as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(netz as MeshInstance3D).layers = EBENE_WAFFE
		if _netz == null:
			_netz = netz
			_netz_ganz = _netz.mesh
	# Fülllicht nur für die Waffe (wirkt nicht auf die Welt), damit sie auch im Dunkeln gut lesbar ist
	var fuell := OmniLight3D.new()
	fuell.light_cull_mask = EBENE_WAFFE
	fuell.light_color = Color(0.85, 0.9, 1.0)
	fuell.light_energy = 0.75
	fuell.light_specular = 0.35
	fuell.omni_range = 1.5
	fuell.position = Vector3(-0.25, 0.25, 0.1)
	fuell.shadow_enabled = false
	add_child(fuell)
	_lichter.append(fuell)
	# Kantenlicht von vorn oben rechts: warme Glanzkante auf Lauf und Gehäuse, die beim Schwingen der Waffe wandert
	var kante := OmniLight3D.new()
	kante.light_cull_mask = EBENE_WAFFE
	kante.light_color = Color(1.0, 0.86, 0.7)
	kante.light_energy = 0.42
	kante.light_specular = 0.9
	kante.omni_range = 1.6
	kante.position = Vector3(0.3, 0.28, -0.75)
	kante.shadow_enabled = false
	add_child(kante)
	_lichter.append(kante)
	_muendung = Node3D.new()
	_muendung.position = Vector3(0, float(mass.muendung_y) * s, -(vorn + 0.08) * s)
	_halter.add_child(_muendung)
	_auswurf = Node3D.new()
	_auswurf.position = Vector3(0.01, oben * 0.85 * s, -vorn * 0.35 * s)
	_halter.add_child(_auswurf)
	_blitz = OmniLight3D.new()
	_blitz.light_color = Color(1.0, 0.72, 0.4)
	_blitz.omni_range = 7.0
	_blitz.light_energy = 0.0
	_blitz.shadow_enabled = false
	_muendung.add_child(_blitz)
	_blitz_netz = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.13, 0.13) * (1.6 if daten.ist_schrot() else 1.0)
	_blitz_quad = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = _blitz_textur()
	mat.albedo_color = Color(1.0, 0.8, 0.5)
	quad.material = mat
	_blitz_netz.mesh = quad
	_blitz_netz.visible = false
	_muendung.add_child(_blitz_netz)
	_anbau = Node3D.new()
	_halter.add_child(_anbau)
	_magazin_halter = Node3D.new()
	_halter.add_child(_magazin_halter)
	if spieler:
		_haende = Haende.new()
		_haende.anzug = spieler.anzug   # eingebaute Module sieht man an Händen und Ärmeln
		_halter.add_child(_haende)


static func modell_bauen(d: WaffenDaten, titel := "", stufe := 1) -> Node3D:
	if SIEGEL.has(titel):
		return Reliquiar.modell(titel,stufe)
	var id := Arsenal.kennung(d)
	if id in Arsenal.SONDER:
		return Sondermodell.bauen(id)
	if d.modell != "" and ResourceLoader.exists(d.modell):
		var m := (load(d.modell) as PackedScene).instantiate() as Node3D
		Waffenoptik.veredeln(m, id)
		return m
	return Node3D.new()


## Umriss des Modells (eigene Einheiten, ohne Skalierung der Wurzel) und die Höhe der Laufmitte vorn an der Mündung.
static func vermessen(m: Node3D) -> Dictionary:
	var box := Bau.umriss(m)
	var vorn := box.end.x - box.size.x * 0.04
	var unten := INF
	var oben := -INF
	for netz in m.find_children("*", "MeshInstance3D", true, false):
		var mi := netz as MeshInstance3D
		var t := Transform3D.IDENTITY
		var k: Node = mi
		while k != m and k is Node3D:
			t = (k as Node3D).transform * t
			k = k.get_parent()
		for i in mi.mesh.get_surface_count():
			var punkte: PackedVector3Array = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for p in punkte:
				var q := t * p
				if q.x >= vorn:
					unten = minf(unten, q.y)
					oben = maxf(oben, q.y)
	var mitte := (unten + oben) / 2.0 if oben > unten else box.end.y * 0.7
	return {"box": box, "muendung_y": mitte}


func _process(delta: float) -> void:
	if daten == null:
		return
	_abklingen = maxf(_abklingen - delta, -delta)   # der Rest unter null zählt für den nächsten Schuss, sonst hängt die Feuerrate an der Bildrate
	_zieh = move_toward(_zieh, 0.0, delta / ZIEH_DAUER)
	_pump = move_toward(_pump, 0.0, delta * 3.2)
	var unten := nahkampf_weg()
	var will_zielen := Input.is_action_pressed("zielen") and not spieler.sprintet() and Steuerung.ist_gefangen() and unten <= 0.0
	zielen = move_toward(zielen, 1.0 if will_zielen and not laedt_nach and _zieh < 0.5 else 0.0, delta * 6.5)
	if Steuerung.darf_schiessen() and not spieler.tot:
		# Patrone für Patrone: Schießen bricht das Nachladen ab, sobald etwas im Magazin ist
		if laedt_nach and werte.einzeln_laden and magazin.inhalt > 0 and Input.is_action_just_pressed("schiessen"):
			nachladen_abbrechen()
		var drueckt := Input.is_action_just_pressed("schiessen") if werte.halbautomatisch else Input.is_action_pressed("schiessen")
		if werte.salve > 1:
			if drueckt and salve_rest <= 0:
				salve_rest = werte.salve
			salve_weiter()
		elif drueckt:
			schiessen()
		if Input.is_action_just_pressed("nachladen") and nahkampf_weg() <= 0.0 and not spieler.benutzt_gerade():
			nachladen()
	if _aufstieg_offen and is_instance_valid(_endbild) and _halter.visible and kann_schiessen():
		_aufstieg_zeigen()
	inspektion = maxf(0,inspektion-delta)
	if will_zielen or not kann_schiessen() or Input.is_action_pressed("schiessen"):
		inspektion = 0.0
	elif Steuerung.ist_gefangen():
		if Input.is_action_just_pressed("inspizieren"):
			pruefschau()
		if inspektion > 0 and Input.is_action_just_pressed("meistermodul"):
			meisterwechsel()
		if inspektion > 0 and Input.is_action_just_pressed("zaehler"):
			zaehler_wechseln()
	_bewegung(delta)
	_haende_bewegen(delta)
	_blitz_zeit -= delta
	_blitz.light_energy = (1.2 if gedaempft() else 6.0) if _blitz_zeit > 0.0 else 0.0
	_blitz_netz.visible = _blitz_zeit > 0.0
	_halter.visible = not durchs_zielfernrohr() and not in_kammer and not ruht and unten < 0.98
	for l in _lichter:
		l.visible = unten < 0.5
	_laser_aktualisieren(delta)
	var ziel_fov := lerpf(FOV_HUEFTE, werte.fov_visier, ease(zielen, -2.0))
	# Optik.eng/weit: Die Linse der Helmkamera vergrößert die Mitte, die Kamera schaut darum entsprechend weiter
	kamera.fov = Optik.weit(lerpf(Optik.eng(kamera.fov), ziel_fov + spieler.fov_zusatz(), 1.0 - exp(-delta * 18.0)))


## Salvenabzug: feuert den nächsten Schuss der Salve, sobald die Waffe wieder kann; nach dem letzten kurz Pause.
## Leeres Magazin oder Nachladen beendet die Salve.
func salve_weiter() -> void:
	if salve_rest <= 0:
		return
	if laedt_nach or magazin.inhalt <= 0:
		salve_rest = 0
		if magazin.inhalt <= 0:
			schiessen()   # Klicken und Nachladen wie sonst
		return
	if not kann_schiessen():
		if _zieh > 0.0 or nahkampf_weg() > 0.0 or ruht or in_kammer or spieler.sprintet():
			salve_rest = 0   # unterbrochen: Der Rest der Salve geht nicht Sekunden später von allein los
		return
	if not schiessen():
		salve_rest = 0
		return
	salve_rest -= 1
	if salve_rest <= 0:
		_abklingen += Aufsaetze.SALVE_PAUSE


func kann_schiessen() -> bool:
	return not spieler.tot and not in_kammer and not ruht and not laedt_nach and _abklingen <= 0.0 and not spieler.sprintet() and _zieh <= 0.0 \
		and nahkampf_weg() <= 0.0


## So weit ist die Waffe für den Nahkampf aus dem Bild (0 = in der Hand bereit, 1 = ganz unten).
func nahkampf_weg() -> float:
	if spieler == null:
		return 0.0
	return maxf(spieler.nahkampf.weg() if is_instance_valid(spieler.nahkampf) else 0.0, spieler.arme_weg)


## Nach einem Wechsel: Waffe kommt von unten ins Bild und schießt erst, wenn sie oben ist.
func ziehen() -> void:
	inspektion = 0.0
	salve_rest = 0
	_zieh = 1.0
	zielen = 0.0
	_bewegung(0.0)
	munition_geaendert.emit(magazin.inhalt, magazin.reserve)


func ist_bereit() -> bool:
	return _zieh <= 0.0


func schiessen() -> bool:
	if not kann_schiessen():
		return false
	if not magazin.schiessen():
		_spiele_klein(Klang.klick(), 1.0)
		_abklingen = 0.25
		if magazin.kann_nachladen():
			nachladen()
		return false
	_abklingen = minf(_abklingen, 0.0) + 1.0 / (werte.feuerrate * rausch_faktor() * Sonderschuss.feuerrate(self))
	var charakter: Vector3 = CHARAKTER.get(relikt,Vector3.ONE)
	_audio.pitch_scale = randf_range(0.95, 1.05) * charakter.x * Sonderschuss.tonhoehe(self)
	_audio.play()
	if is_instance_valid(_endbild):
		_endbild.schuss()
	_blitz_zeit = 0.045
	if _lack_id == "glut":
		_lack_aufleuchten(Color(1.7, 1.24, 1.0), 0.22)
	_blitz_netz.rotation.z = randf() * TAU
	_tritt = 65.0 * charakter.y
	var gestuetzt := Aufsaetze.rueckstoss_faktor(aufsaetze, spieler.tarnung != null and spieler.tarnung.duckt)
	spieler.rueckstoss_geben(rueckstoss.schuss(werte) * lerpf(1.0, 0.55, zielen) * gestuetzt)
	_schuss_strahlen()
	if is_instance_valid(_endbild):
		_endbild.schuss_bild(_muendung.global_position, _einschlag, -kamera.global_basis.z)
	if werte.repetieren:
		# Pumpgun: kurz nach dem Knall durchladen, dabei fliegt die Hülse
		get_tree().create_timer(0.24, false).timeout.connect(_durchladen)
	elif not werte.ist_schrot() and daten.art != "sonder":
		Effekte.huelse(get_tree().current_scene, _auswurf.global_transform, kamera.global_basis.x)
	munition_geaendert.emit(magazin.inhalt, magazin.reserve)
	geschossen.emit()
	Tarnung.laerm(get_tree(), spieler.global_position, Aufsaetze.hoerweite(aufsaetze))
	return true


func _durchladen() -> void:
	if not is_inside_tree() or not visible:
		return
	_pump = 1.0
	_spiele_klein(Klang.pumpe(), randf_range(0.96, 1.04))
	Sonderschuss.durchgeladen(self)
	Effekte.huelse(get_tree().current_scene, _auswurf.global_transform, kamera.global_basis.x)


func streuung_grad() -> float:
	var basis := lerpf(werte.streuung_huefte, werte.streuung_visier, zielen)
	var bewegung := clampf(spieler.horizontal_tempo() / 7.0, 0.0, 1.0) * lerpf(2.0, 0.6, zielen)
	var luft := 0.0 if spieler.am_boden() else 2.5
	return (basis + bewegung + luft) * spieler.streu_faktor * spieler.block_streu


## Wie weit das Fadenkreuz aufgeht: Streuung plus der Kegel der Schrotkugeln.
func kreuz_grad() -> float:
	return streuung_grad() + werte.schrot_streuung


## Zufällige Richtung in einem Kegel um achse (Öffnungswinkel in Grad), gleichmäßig über die Fläche verteilt.
static func streuen(achse: Vector3, grad: float, quer: Vector3, hoch: Vector3) -> Vector3:
	var winkel := randf() * TAU
	var radius := sqrt(randf()) * tan(deg_to_rad(grad))
	return (achse + quer * cos(winkel) * radius + hoch * sin(winkel) * radius).normalized()


## Ein Schuss: eine Kugel oder eine Ladung Schrot. Treffer derselben Ladung auf denselben Gegner werden
## zusammengezählt, damit er einen Treffer mit dem ganzen Schaden bekommt (eine Zahl, ein Blutspritzer, Punkte einmal).
func _schuss_strahlen() -> void:
	# Endbild auf Stufe X: Der Sonderschuss stellt die Werte für genau diesen Schuss (Register, Bohrschuss)
	var sonst := werte
	var fuer := Sonderschuss.werte_fuer(self)
	werte = fuer
	_traf = -1
	var mitte := _strahlen()
	if werte == fuer:   # stieg die Waffe durch diesen Schuss auf, gelten schon die neuen Werte
		werte = sonst
	Sonderschuss.nach(self, _traf >= 0, kamera.global_position, mitte)


## Verteilt die Treffer eines Schusses und gibt seine Richtung zurück.
func _strahlen() -> Vector3:
	var raum := get_world_3d().direct_space_state
	var start := kamera.global_position
	var b := kamera.global_basis
	var mitte := Sonderschuss.richtung(self, start, streuen(-b.z, streuung_grad(), b.x, b.y))
	var welt := get_tree().current_scene
	var sonder := Arsenal.kennung(daten) if daten.art == "sonder" else ""
	if sonder == "bohrkopf":
		var bohrer := Bohrgeschoss.new()
		welt.add_child(bohrer)
		bohrer.starten(self, start, mitte)
		return mitte
	var getroffene := {}   ## Kennung des Gegners → {gegner, menge, zone, punkt, richtung}
	var einschlaege := 0
	var bohrt := hat_mutation("bohrer") or sonder_geladen   ## Mutation bzw. Bohrschuss: volle Wucht hinter jedem Zombie
	var spur_ende := start + mitte * 60.0   ## Resonanz: Ende der Schussspur (Treffpunkt der Mitte)
	for i in maxi(werte.schrot, 1):
		var richtung := mitte if werte.schrot <= 1 else streuen(mitte, werte.schrot_streuung, b.x, b.y)
		# Die Kugel fliegt weiter, solange sie durchschlagen darf: durch den getroffenen Zombie hindurch zum nächsten
		# dahinter (mit weniger Wucht), bis zur Wand. Schon durchschlagene Trefferzonen werden übersprungen.
		var ausnahmen: Array[RID] = [spieler.get_rid()]
		var durch := {}          ## Kennungen der Gegner, die diese Kugel schon getroffen hat
		var von := start
		for schritt in 24:
			var abfrage := PhysicsRayQueryParameters3D.create(von, start + richtung * 200.0, MASKE_SCHUSS, ausnahmen)
			abfrage.collide_with_areas = true
			var ergebnis := raum.intersect_ray(abfrage)
			if ergebnis.is_empty():
				break
			var ziel: Object = ergebnis.collider
			var punkt: Vector3 = ergebnis.position
			if i == 0 and durch.is_empty():
				spur_ende = punkt
			if not (ziel is Area3D and ziel.has_meta("zone")):
				# Kleinkram und Geräte der Map (Dosen, Flaschen, Bildschirme, Radio) antworten selbst auf den Treffer;
				# durch Kleinkram fliegt die Kugel weiter
				var antwort := Schiessding.melden(ziel, punkt, richtung, werte.schaden * maxi(werte.schrot, 1))
				if antwort == 2:
					ausnahmen.append(ergebnis.rid)
					von = punkt
					continue
				if antwort == 0 and einschlaege < MAX_EINSCHLAEGE:
					einschlaege += 1
					Effekte.einschlag(welt, punkt, ergebnis.normal, start)
					if einschlaege == 1 and relikt == "Null Kelvin" and getroffene.is_empty():
						Glanz.zeigen(welt,relikt,punkt,Color("43eaff"),0.35,0.53,richtung)
				break
			ausnahmen.append(ergebnis.rid)
			von = punkt
			var zone: StringName = ziel.get_meta("zone")
			var gegner = ziel.get_meta("besitzer")
			var kennung: int = gegner.get_instance_id()
			if durch.has(kennung):
				continue   # weitere Zone desselben Zombies: zählt nicht noch einmal
			var menge := Schaden.berechne(werte, zone, start.distance_to(punkt))
			if not bohrt:
				menge = Schaden.nach_durchschlag(menge, durch.size())
			durch[kennung] = true
			if not getroffene.has(kennung):
				getroffene[kennung] = {"gegner": gegner, "menge": 0.0, "zone": zone, "punkt": punkt, "richtung": richtung}
			var e: Dictionary = getroffene[kennung]
			if zone == &"kopf" and spieler:
				menge *= spieler.kopfschuss_faktor   # Skilltree: Ruhige Hand
			if spieler:
				menge *= spieler.schaden_faktor   # Skilltree: Glaskanone
			e.menge += menge
			if zone == &"kopf":
				e.zone = zone
				e.punkt = punkt
			if durch.size() > werte.durchschlag + (spieler.durchschlag_bonus if spieler else 0):
				break
	_einschlag = spur_ende
	if is_instance_valid(_optik):
		_optik.schuss(spur_ende)
	var beste := -1
	schiesst = self
	for e: Dictionary in getroffene.values():
		var gegner = e.gegner
		if not is_instance_valid(gegner) or gegner.ist_tot():
			continue
		var kopf: bool = e.zone == &"kopf"
		e.menge = Sonderschuss.vor_treffer(self, gegner, e.menge)   # Endbild auf X: Nachtwächter trifft Geblendete doppelt
		var tot: bool = gegner.treffer(e.menge, e.zone, e.punkt, e.richtung)
		if tot and gegner is Zombie:
			abschuss(kopf)
		if resonanz != "":
			Wirkung.ausloesen(self, gegner, e.menge, e.zone, e.punkt, e.richtung, tot)
			if stufe >= Waffenleiter.MUTATION_AUF[0] and relikt == "":
				Mutation.treffer(self, gegner, e.menge, e.zone, e.punkt, e.richtung, tot)
		Sonderschuss.treffer(self, gegner, e, tot)   # Endbild auf X: blenden, annähen
		if relikt != "" and gegner is Zombie and welt is Bunker:
			_siegel_treffer(welt, gegner, e, tot)
		if tot and (_lack_id in ["kern", "reaktor", "stoersignal","meister3"] or int(Steuerung.herausforderungen.abschuesse.get(serie,0))>=10000):
			_lack_aufleuchten(Color(1.0, 1.7, 1.9) if _lack_id == "reaktor" else Color(1.85, 1.24, 1.0), 0.55)
		if sonder == "zerleger" and tot:
			Wirkung.zerlegen(welt, gegner, e.punkt, e.menge)
		elif sonder == "nietkanone" and not tot and gegner is Zombie:
			var wand := PhysicsRayQueryParameters3D.create(e.punkt, e.punkt + e.richtung * 1.75, 1)
			var aufprall := raum.intersect_ray(wand)
			if not aufprall.is_empty():
				gegner.festnieten(1.8)
				Wirkung.niete(welt, e.punkt, aufprall.position)
		Effekte.blut(welt, e.punkt, e.richtung, kopf)
		Effekte.schadenszahl(welt, e.punkt, e.menge, kopf)
		beste = maxi(beste, KILL if tot else (KOPF if kopf else TREFFER))
	schiesst = null
	_traf = beste
	if beste < 0:
		return mitte
	getroffen.emit(beste)
	match beste:
		KILL:
			_spiele_klein(Klang.kill(), 1.0)
		KOPF:
			_spiele_klein(Klang.kopfschuss(), randf_range(0.97, 1.05))
		_:
			_spiele_klein(Klang.treffer(), randf_range(0.95, 1.1))
	return mitte


func nachladen() -> void:
	if laedt_nach or not magazin.kann_nachladen() or _zieh > 0.0:
		return
	laedt_nach = true
	if is_instance_valid(_endbild) and _endbild.schau:
		_endbild.schau.dampfstoss(0.5)   # Endbild: Die Ventile blasen beim Nachladen ab
	if werte.einzeln_laden:
		_einzeln_laden()
		return
	_spiele_klein(Klang.magazin_raus(), 1.0)
	# Doppelmagazin: abwechselnd nur umdrehen (schnell) und ganz wechseln
	var zeit := werte.nachladezeit
	if aufsaetze.has("doppelmagazin"):
		_doppel_flink = not _doppel_flink
		if _doppel_flink:
			zeit *= Aufsaetze.DOPPEL_FLINK
	# Zeitpunkte für die Hände: dieselben wie die Klänge unten (Magazin sitzt, durchladen)
	var gesamt := 0.25 + zeit * 0.6 + maxf(0.04, zeit * 0.4 - 0.25)
	_lade_dauer = gesamt * (spieler.nachlade_faktor if spieler else 1.0)
	_lade_rein = (0.25 + zeit * 0.35) / gesamt
	_lade_hebel = _lade_rein + zeit * 0.25 / gesamt
	_lade_phase = 0.0001
	var t := create_tween()
	t.set_speed_scale(1.0 / spieler.nachlade_faktor if spieler else 1.0)
	_lade_tween = t
	t.tween_property(self, "_nachlade_dreh", 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_interval(zeit * 0.35)
	t.tween_callback(func(): _spiele_klein(Klang.magazin_rein(), 1.0))
	t.tween_interval(zeit * 0.25)
	t.tween_callback(func(): _spiele_klein(Klang.schlitten(), 1.0))
	t.tween_property(self, "_nachlade_dreh", 0.0, maxf(0.04, zeit * 0.4 - 0.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(_nachladen_fertig)


## Patrone für Patrone: anheben, je Patrone einen Takt, am Ende durchladen.
func _einzeln_laden() -> void:
	var noetig := mini(magazin.groesse - magazin.inhalt, magazin.reserve)
	_lade_takt = 0.0
	_lade_anzahl = noetig
	_lade_warten = 0.22 * (spieler.nachlade_faktor if spieler else 1.0)
	var t := create_tween()
	t.set_speed_scale(1.0 / spieler.nachlade_faktor if spieler else 1.0)
	_lade_tween = t
	t.tween_property(self, "_nachlade_dreh", 0.55, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in noetig:
		t.tween_interval(werte.nachladezeit)
		t.tween_callback(_patrone_rein)
	t.tween_callback(_durchladen)
	t.tween_property(self, "_nachlade_dreh", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(_nachladen_fertig)


func _patrone_rein() -> void:
	if magazin.nachladen_eine():
		_spiele_klein(Klang.patrone(), randf_range(0.95, 1.08))
		_tritt = 16.0
		munition_geaendert.emit(magazin.inhalt, magazin.reserve)


## Bricht das Nachladen ab (Schießen mit der Pumpgun, Waffenwechsel). Schon geladene Patronen bleiben drin.
func nachladen_abbrechen() -> void:
	if _lade_tween:
		_lade_tween.kill()
		_lade_tween = null
	if not laedt_nach:
		return
	laedt_nach = false
	_lade_phase = 0.0
	_lade_takt = -1.0
	if is_inside_tree():
		_lade_tween = create_tween()
		_lade_tween.tween_property(self, "_nachlade_dreh", 0.0, 0.12)
	else:
		_nachlade_dreh = 0.0
	munition_geaendert.emit(magazin.inhalt, magazin.reserve)


## Reserve und Magazin sind voll (Munitionsschrank bietet dann nichts an).
func munition_voll() -> bool:
	return magazin.inhalt + magazin.reserve >= werte.magazin + werte.reserve


## Füllt auf den Startbestand auf (volles Magazin plus volle Reserve); die Lücke im Magazin wandert in die Reserve.
func munition_auffuellen() -> void:
	magazin.reserve = werte.reserve + (magazin.groesse - magazin.inhalt)
	munition_geaendert.emit(magazin.inhalt, magazin.reserve)


func _nachladen_fertig() -> void:
	if not werte.einzeln_laden:
		magazin.nachladen()
	laedt_nach = false
	_lade_phase = 0.0
	_lade_takt = -1.0
	_lade_tween = null
	munition_geaendert.emit(magazin.inhalt, magazin.reserve)


# --- Aufsätze (Werkbank) -------------------------------------------------------------------------

func hat_aufsatz(id: String) -> bool:
	return aufsaetze.has(id)


func gedaempft() -> bool:
	return aufsaetze.has("schalldaempfer")


## Beim Zielen mit Zielfernrohr sieht man durch das Glas: Die Waffe verschwindet, das HUD zeigt das Fadenkreuz.
func durchs_zielfernrohr() -> bool:
	return aufsaetze.has("zielfernrohr") and zielen > 0.85


## Baut einen Aufsatz an (ersetzt den im selben Platz). Werte, Magazin, Klang und Aussehen passen sich an.
func aufsatz_anbringen(id: String) -> void:
	aufsaetze = Aufsaetze.einsetzen(aufsaetze, id)
	_werte_neu()


## Alle Aufsätze auf einmal setzen (Waffeneditor im Hauptmenü, Spawn im freien Modus).
func aufsaetze_setzen(liste: Array) -> void:
	var neu: Array[String] = []
	for id: String in liste:
		if Aufsaetze.passt(id, daten) == "":
			neu = Aufsaetze.einsetzen(neu, id)
	if aufsaetze == neu:
		return
	aufsaetze = neu
	_werte_neu()


## Name mit Resonanz, z. B. „Sturmgewehr · Singularität II“ (HUD).
func anzeige_name() -> String:
	if SIEGEL.has(relikt):
		return "%s · %s %s" % [Sprache.t(relikt), Sprache.t(SIEGEL[relikt]), Resonanz.ROEMISCH[resonanz_stufe]]
	return Endbilder.anzeige(Arsenal.kennung(daten), daten.name, resonanz, stufe, takt)


## Lädt die Waffe mit einer Resonanz in ihrer Form I oder II auf (Waffeneditor, Karten, Belohnungen, Relikte).
## Auf der Leiter heißt das Stufe I bzw. mindestens Stufe V (Waffenleiter.aus_effekt). Füllt die Munition auf.
func resonanz_setzen(art: String, form: int) -> void:
	if SIEGEL.has(relikt):
		_stufe_anwenden(art, Resonanz.stufe_begrenzen(form))
	else:
		_stufe_anwenden(art, Waffenleiter.aus_effekt(Resonanz.stufe_begrenzen(form), stufe if art == resonanz else 0))


## Grad der Resonanz-Effekte (1 bis 10, 0 = keine): die Stufe der Leiter, bei Relikten ihre Form (Resonanz.RELIKT).
func resonanz_grad() -> int:
	if resonanz == "" or resonanz_stufe <= 0:
		return 0
	if SIEGEL.has(relikt):
		return int(Resonanz.RELIKT[clampi(resonanz_stufe, 1, Resonanz.STUFEN)])
	return clampi(stufe, 1, Resonanz.GRADE)


## Setzt die Waffe auf eine Stufe der Leiter (I bis X) mit dieser Resonanz; mutation = was auf dieser Stufe gewählt
## wurde (nur III, VI, IX). Mutationen über der neuen Stufe fallen weg. Füllt die Munition auf.
func stufe_setzen(art: String, neu: int, mutation := "") -> void:
	if SIEGEL.has(relikt):
		_stufe_anwenden(art, Resonanz.stufe_begrenzen(neu))
		return
	neu = Waffenleiter.begrenzen(neu)
	var platz := Waffenleiter.platz_auf(neu)
	var liste: Array = mutationen.duplicate()
	if platz >= 0 and mutation != "":
		liste[platz] = mutation
	mutationen = Waffenleiter.mutationen_bereinigen(liste, neu if Resonanz.ARTEN.has(art) else 0)
	_stufe_anwenden(art, neu)


## Übertaktung aus der Presse der Tiefen Börse: nur auf Stufe X, der Schaden steigt nach Boerse.UEBERTAKT_SCHADEN.
func uebertakt_setzen(neu: int) -> void:
	uebertakt = clampi(neu, 0, Boerse.uebertakt_max()) if stufe >= Waffenleiter.STUFEN and not SIEGEL.has(relikt) else 0
	_werte_neu()


## Trägt die Waffe diese Mutation (gewählt und Stufe erreicht)?
func hat_mutation(id: String) -> bool:
	return stufe >= Waffenleiter.MUTATION_AUF[0] and id in mutationen


## Mutation Rausch: ein Kill mehr im Stapel, die Uhr beginnt neu.
func rausch_melden() -> void:
	rausch = mini(rausch + 1, Waffenleiter.RAUSCH_STAPEL)
	_rausch_bis = Engine.get_physics_frames() + int(Waffenleiter.RAUSCH_DAUER * Engine.physics_ticks_per_second)


## Feuerrate im Rausch (1.0 ohne).
func rausch_faktor() -> float:
	if rausch <= 0:
		return 1.0
	if Engine.get_physics_frames() > _rausch_bis:
		rausch = 0
		return 1.0
	return Waffenleiter.rausch_faktor(rausch)


## Zählt einen Kill für den Ausraster; true, wenn er jetzt losgeht (Zwilling und Kernschmelze laufen dann eine Weile).
func ausraster_kill() -> bool:
	var r := Waffenleiter.ausraster_laden(ausraster)
	ausraster = r[0]
	if not r[1]:
		return false
	var dauer: float = {"zwilling": Waffenleiter.ZWILLING_DAUER, "kernschmelze": Waffenleiter.KERNSCHMELZE_DAUER}.get(mutationen[2], 0.0)
	_ausraster_bis = Engine.get_physics_frames() + int(dauer * Engine.physics_ticks_per_second)
	return true


func ausraster_laeuft() -> bool:
	return Engine.get_physics_frames() < _ausraster_bis


func _stufe_anwenden(art: String, neu: int) -> void:
	var vorher := stufe
	nachladen_abbrechen()
	if has_meta(Wirkung.PAUSE_META):
		remove_meta(Wirkung.PAUSE_META)
	resonanz = art if Resonanz.ARTEN.has(art) and neu > 0 else ""
	stufe = neu if resonanz != "" else 0
	resonanz_stufe = stufe if SIEGEL.has(relikt) else Waffenleiter.effekt(stufe)
	if stufe <= 0:
		mutationen = ["", "", ""]
	if stufe < Waffenleiter.STUFEN:
		uebertakt = 0
	rausch = 0
	ausraster = 0
	_ausraster_bis = 0
	takt = 0
	sonder_geladen = false
	if SIEGEL.has(relikt):
		_netz_ganz = Reliquiar.netz(relikt,maxi(1,resonanz_stufe))
	_werte_neu()
	# Ein neuer Ausbau (IV, VII, X) an einer Waffe, die schon eine Stufe hatte: Show in der Hand, sobald man sie sieht
	# (nicht beim Zurückgeben einer gemerkten Waffe, die neu gebaut wird)
	_aufstieg_offen = vorher > 0 and Endbilder.ausbau(stufe) > Endbilder.ausbau(vorher) and is_instance_valid(_endbild)
	magazin.inhalt = magazin.groesse
	munition_auffuellen()
	_resonanz_zeigen()
	if _optik and stufe > vorher and (vorher > 0 or in_kammer) and relikt.is_empty():
		_optik.wachsen(vorher)
	munition_geaendert.emit(magazin.inhalt, magazin.reserve)


## Werte aus Daten, Aufsätzen und Resonanz neu rechnen; Magazin, Klang und Aussehen passen sich an.
func _werte_neu() -> void:
	werte = Aufsaetze.werte(daten, aufsaetze)
	if SIEGEL.has(relikt):
		Resonanz.verstaerken(werte, resonanz, resonanz_stufe)
	else:
		Waffenleiter.verstaerken(werte, resonanz, stufe)
		if hat_mutation("bohrer"):
			werte.durchschlag += Waffenleiter.BOHRER_DURCHSCHLAG
		werte.klang = Endbilder.klang(Arsenal.kennung(daten), stufe, werte.klang)   # ab Stufe V der eigene Klang der Waffe
	_meisterwerte()
	werte.schaden *= (1.0+0.05*haertung)*(0.91 if fehler else 1.0)
	werte.schaden *= Boerse.uebertakt_schaden(uebertakt)
	if resonanz != "":
		match stimmung:
			0: werte.schaden *= 1.12
			1: werte.feuerrate *= 1.12
			2: werte.kopf_faktor *= 1.2
	if 0 in klubteile:
		werte.schaden *= 1.15
		werte.nachladezeit *= 1.18
	if 1 in klubteile:
		werte.streuung_visier *= 0.6
		werte.feuerrate *= 0.92
	if SIEGEL.has(relikt):
		werte.schaden *= 1.12 if resonanz_stufe == 1 else 1.26
		werte.nachladezeit *= 1.22
		werte.rueckstoss_seite *= CHARAKTER[relikt].z
		if relikt == "Entgleisung":
			werte.durchschlag += 2 * resonanz_stufe
	var alt := magazin.groesse
	magazin.groesse = werte.magazin
	if magazin.inhalt > magazin.groesse:
		magazin.reserve += magazin.inhalt - magazin.groesse
		magazin.inhalt = magazin.groesse
	elif magazin.groesse > alt:
		magazin.reserve = maxi(magazin.reserve, werte.reserve - (magazin.groesse - magazin.inhalt))   # die Reserve wächst mit
	_audio.stream = Klang.schuss(werte.klang)
	_audio.volume_db = -9.0 if gedaempft() else -3.0
	_anbau_zeigen()
	munition_geaendert.emit(magazin.inhalt, magazin.reserve)


## Schmale Leiterbahnen auf beiden Seiten lassen Metall, Holz und Aufsätze sichtbar; dazu Bauteil und Glut im Metall
## (ResonanzOptik).
func _resonanz_zeigen() -> void:
	if _resonanzbahn:
		_halter.remove_child(_resonanzbahn)
		_resonanzbahn.queue_free()
		_resonanzbahn = null
	ResonanzOptik.glut_entfernen(_modell)
	var farbe := Color(Reliquiar.PALETTEN[relikt][1]) if SIEGEL.has(relikt) else Resonanz.farbe_von(resonanz)
	var blitz_stoff := _blitz_quad.material as StandardMaterial3D
	blitz_stoff.albedo_color = Color(1.0, 0.8, 0.5) if resonanz == "" else farbe.lightened(0.27)
	_blitz.light_color = Color(1.0, 0.72, 0.4) if resonanz == "" else farbe.lerp(Color.WHITE, 0.2)
	_optik = null
	if resonanz == "":
		return
	var stoff := ShaderMaterial.new()
	stoff.shader = preload("res://magie/resonanzbahn.gdshader")
	stoff.set_shader_parameter("farbe", farbe)
	stoff.set_shader_parameter("stufe", 1.0 + Resonanz.pracht(resonanz_grad()))   # Bahnen hell wie früher II bzw. III, bis X heller
	_resonanzbahn = Node3D.new()
	_halter.add_child(_resonanzbahn)
	var metallbox := Bau.umriss(_modell)
	var quer := maxf(absf(metallbox.position.z), absf(metallbox.end.z)) * daten.skala
	var streifen := BoxMesh.new()
	streifen.size = Vector3(0.005, 0.009, clampf(_vorn * 0.48, 0.04, 0.17))
	streifen.material = stoff
	# Leiterbahnen nur, solange die Waffe noch keine eigenen Ausbauteile trägt (Endbild)
	for seite in ([-1, 1] if relikt.is_empty() and not is_instance_valid(_endbild) else []):
		var netz := MeshInstance3D.new()
		netz.mesh = streifen
		netz.layers = EBENE_WAFFE
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		netz.position = Vector3(seite * (quer + 0.001), _oben - 0.018, -_vorn * 0.46)
		_resonanzbahn.add_child(netz)
	_optik = ResonanzOptik.new()
	_optik.einrichten(self, quer)
	_resonanzbahn.add_child(_optik)
	_optik.glut_an(_modell, daten.skala)
	# Der Resonator bleibt auch neben dem Endbild (ab IV) sichtbar: ohne ihn sah Stufe IV schwächer aus als I.


## Setzt die Modelle der Aufsätze an die Waffe und verschiebt Mündung und Visierlinie.
## Mit Eintrag in Halterungen sitzt jeder Aufsatz an seinem Punkt am Modell, ersetzte Teile (Magazin, Schaft, Abzug)
## verschwinden aus dem Modell. Ohne Eintrag (Sonderwaffen haben keine Aufsätze) gilt eine grobe Schätzung aus dem Umriss.
func _anbau_zeigen() -> void:
	for k in _anbau.get_children():
		_anbau.remove_child(k)
		k.queue_free()
	var muendung_z := -_vorn
	_pos_visier = _visier_ohne
	var pistole := daten.art == "pistole"
	var kennung := Arsenal.kennung(daten)
	var halterung := Halterungen.hat(kennung)
	var s := daten.skala
	var am_modell := _modell_netz_transform()
	for k in _magazin_halter.get_children():
		_magazin_halter.remove_child(k)
		k.queue_free()
	_magazin_block = null
	# Das Magazin hängt für sich im Magazinhalter, damit die Hand es beim Nachladen herausziehen kann
	var verdeckt := Halterungen.verdeckt(kennung, aufsaetze)
	var ausbau := Endbilder.ausbau(stufe) if relikt.is_empty() and Endbild.gibt_es(kennung, Endbilder.ausbau(stufe)) else 0
	verdeckt.append_array(Endbild.verdeckt(kennung, ausbau))
	var magazin_form: Dictionary = (Halterungen.WAFFEN[kennung] as Dictionary).get("magazin", {}) if halterung else {}
	var magazin_art: String = magazin_form.get("art", "")
	var magazin_punkt := Vector3.INF
	if magazin_art in ["kasten", "griff"]:
		magazin_punkt = am_modell * Halterungen.platz_ort(kennung, "magazin")
	if magazin_art == "kasten" and magazin_form.has("teil") and _netz_ganz and not verdeckt.has(magazin_form.teil):
		var eigen := MeshInstance3D.new()
		eigen.mesh = Halterungen.nur_teile(_netz_ganz, [magazin_form.teil] as Array[Rect2])
		eigen.transform = am_modell
		eigen.layers = EBENE_WAFFE
		eigen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_magazin_halter.add_child(eigen)
		verdeckt.append(magazin_form.teil)
	elif magazin_art == "griff":
		_magazin_block = MeshInstance3D.new()
		var block := BoxMesh.new()
		block.size = Vector3(float(magazin_form.dicke) * s * 0.7, 0.1, float(magazin_form.tiefe) * s * 0.8)
		block.material = Stoffe.metall(Color(0.12, 0.125, 0.13), 0.45, 0.8, false)
		_magazin_block.mesh = block
		_magazin_block.position = magazin_punkt + Vector3(0, 0.05, 0)
		_magazin_block.layers = EBENE_WAFFE
		_magazin_block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_magazin_block.visible = false
		_magazin_halter.add_child(_magazin_block)
	if _netz and _netz_ganz:
		_netz.mesh = Halterungen.ohne_teile(_netz_ganz, verdeckt)
	if _haende:
		_haende.einrichten({"oben": _oben, "unten": _unten, "vorn": _vorn, "muendung_y": _muendung_y},
			not pistole, magazin_punkt, EBENE_WAFFE)
	for id in aufsaetze:
		var platz := Aufsaetze.platz_von(id)
		if not Endbild.zeigt_aufsatz(kennung, ausbau, platz):
			continue   # dort sitzt das Endbild der Waffe: Der Aufsatz wirkt weiter, man sieht ihn nicht mehr
		var orte: Array[Vector3] = Halterungen.orte(kennung, id) if halterung else []
		if orte.is_empty():
			orte = [Vector3.INF]
		for ort in orte:
			var form := Halterungen.form(kennung, id, s)
			form["skala"] = s
			var m := Aufsaetze.modell(id, EBENE_WAFFE, form)
			for netz in m.find_children("*", "MeshInstance3D", true, false):
				(netz as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var hier := am_modell * ort if ort != Vector3.INF else Vector3.INF
			match platz:
				"optik":
					m.position = hier if hier != Vector3.INF else Vector3(0, _oben - 0.002, -_vorn * (0.3 if pistole else 0.42))
					var mitte := 0.258 if id == "zielfernrohr" else 0.239
					_pos_visier.y = -m.position.y - mitte * s
				"lauf":
					m.position = hier + Vector3(0, 0, 0.004) if hier != Vector3.INF else Vector3(0, _muendung_y, -_vorn + 0.004)
					muendung_z = minf(muendung_z, m.position.z + Bau.umriss(m).position.z)
				"unterlauf":
					var unter := _muendung_y - (0.03 if pistole else 0.035)
					m.position = hier if hier != Vector3.INF else Vector3(0, unter, -_vorn * (0.8 if pistole else 0.68))
					if id == "laser":
						_laser_quelle = m.position + Vector3(0, -0.01, -0.025)
				"magazin":
					m.position = hier if hier != Vector3.INF else Vector3(0, _unten + 0.03, -_vorn * (0.05 if pistole else 0.3))
				"schaft":
					m.position = hier if hier != Vector3.INF else Vector3(0, _oben * 0.35, 0.0)
				"abzug":
					m.position = hier if hier != Vector3.INF else Vector3(0, _unten * 0.35, -_vorn * 0.12)
			if platz == "magazin" and Halterungen.magazin_art(kennung, id) in ["kasten", "griff"]:
				_magazin_halter.add_child(m)   # wandert beim Nachladen mit der Hand
			else:
				_anbau.add_child(m)
	var neue_muendung := Endbild.muendung(kennung, ausbau)
	if neue_muendung != Vector2.INF:
		var vorn := am_modell * Vector3(neue_muendung.x, neue_muendung.y, 0.0)
		muendung_z = minf(muendung_z, vorn.z)
		_muendung.position.y = vorn.y
	else:
		_muendung.position.y = _muendung_y
	_muendung.position.z = muendung_z - 0.08 * daten.skala
	_endbild_zeigen(ausbau)
	_blitz_quad.size = Vector2(0.13, 0.13) * (1.6 if daten.ist_schrot() else 1.0) * (0.35 if gedaempft() else 1.0)
	if aufsaetze.has("laser") and _laserpunkt == null:
		_laserpunkt = MeshInstance3D.new()
		var kugel := SphereMesh.new()
		kugel.radius = 0.012
		kugel.height = 0.024
		var stoff := StandardMaterial3D.new()
		stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		stoff.albedo_color = Aufsaetze.ROT * 2.5
		kugel.material = stoff
		_laserpunkt.mesh = kugel
		_laserpunkt.top_level = true
		_laserpunkt.visible = false
		_laserpunkt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_laserpunkt)
		# Strahl: dünner, leicht leuchtender Faden von der Waffe zum Punkt
		_laserstrahl = MeshInstance3D.new()
		var faden := CylinderMesh.new()
		faden.top_radius = 0.0016
		faden.bottom_radius = 0.0016
		faden.height = 1.0
		faden.radial_segments = 4
		faden.rings = 1
		var glimm := StandardMaterial3D.new()
		glimm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glimm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glimm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		glimm.albedo_color = Color(1.0, 0.1, 0.06, 0.35)
		faden.material = glimm
		_laserstrahl.mesh = faden
		_laserstrahl.top_level = true
		_laserstrahl.visible = false
		_laserstrahl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_laserstrahl)
	elif not aufsaetze.has("laser") and _laserpunkt:
		_laserpunkt.queue_free()
		_laserpunkt = null
		_laserstrahl.queue_free()
		_laserstrahl = null


## Hängt die Ausbauteile des Endbilds an die Waffe (Endbild), wenn sich der Ausbau geändert hat; die Farbe der Kristalle
## folgt der Resonanz. Ab dem ersten Ausbau trägt die Waffe ihre eigenen Teile statt des Resonators aller Waffen.
func _endbild_zeigen(ausbau: int) -> void:
	var farbe := Resonanz.farbe_von(resonanz) if resonanz != "" else Color(1.0, 0.75, 0.4)
	if is_instance_valid(_endbild) and _endbild.ausbau == ausbau and _endbild.farbe == farbe:
		return
	if is_instance_valid(_endbild):
		_halter.remove_child(_endbild)
		_endbild.queue_free()
	_endbild = null
	if ausbau <= 0:
		return
	_endbild = Endbild.new()
	_endbild.transform = _modell.transform
	_halter.add_child(_endbild)
	_endbild.einrichten(self, Arsenal.kennung(daten), ausbau, farbe)
	_endbild.takt_setzen(takt)


## Punkt am Modell (Modelleinheiten wie in Halterungen) in Weltkoordinaten (Marken im Waffeneditor).
func ort_am_modell(p: Vector3) -> Vector3:
	return _halter.global_transform * (_modell_netz_transform() * p)


## Von Modelleinheiten (Netz des Modells, siehe Halterungen) in den Halter umrechnen.
func _modell_netz_transform() -> Transform3D:
	var t := Transform3D.IDENTITY
	var k: Node = _netz if _netz else _modell
	while k != null and k != _halter:
		if k is Node3D:
			t = (k as Node3D).transform * t
		k = k.get_parent()
	return t


## Roter Punkt dort, wohin die Waffe aus der Hüfte zeigt (nur mit Laser, nicht beim Zielen).
func _laser_aktualisieren(delta: float) -> void:
	if _laserpunkt == null:
		return
	_laserpunkt.visible = false
	_laserstrahl.visible = false
	if not visible or in_kammer or ruht or zielen > 0.6 or _zieh > 0.3 or not is_inside_tree():
		_laser_takt = 0.0
		_laser_treffer.clear()
		return
	var start := kamera.global_position
	_laser_takt -= delta
	if _laser_takt <= 0.0:
		_laser_takt = 1.0 / 30.0
		var abfrage := PhysicsRayQueryParameters3D.create(start, start - kamera.global_basis.z * 60.0, MASKE_SCHUSS, [spieler.get_rid()])
		abfrage.collide_with_areas = true
		_laser_treffer = get_world_3d().direct_space_state.intersect_ray(abfrage)
	var treffer := _laser_treffer
	if treffer.is_empty():
		return
	var punkt: Vector3 = treffer.position
	_laserpunkt.global_position = punkt + (treffer.normal as Vector3) * 0.01
	# Punkt wächst mit dem Abstand, damit er auch weit weg ein paar Pixel groß bleibt
	_laserpunkt.scale = Vector3.ONE * clampf(start.distance_to(punkt) * 0.08, 0.6, 4.0)
	_laserpunkt.visible = true
	var quelle := _halter.global_transform * _laser_quelle
	var weg := punkt - quelle
	if weg.length() > 0.05:
		var y := weg.normalized()
		var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
		_laserstrahl.global_transform = Transform3D(Basis(x, y * weg.length(), y.cross(x)), quelle + weg / 2.0)
		_laserstrahl.visible = true


func position_visier() -> Vector3:
	return _pos_visier


## Position zwischen Hüfte, Visier und Sprint; Rückstoß und Nachladekippen. Schwanken, Wippen, Lehnen, Atmen
## und Landen kommen aus der Haltung des Spielers (spieler/haltung.gd).
func _bewegung(delta: float) -> void:
	var sprint := 1.0 if spieler.sprintet() else 0.0
	var ziel_pos := _pos_huefte.lerp(_pos_visier, ease(zielen, -2.0)).lerp(_pos_sprint, sprint)
	var ziel_rot := Vector3(0, deg_to_rad(3.5) * (1.0 - zielen), 0).lerp(ROT_SPRINT, sprint)
	if inspektion > 0:
		var t := 2.8-inspektion
		var rekord := int(Steuerung.herausforderungen.abschuesse.get(serie,0))
		var schau := smoothstep(0.0,0.42,t)*smoothstep(0.0,0.48,inspektion)
		ziel_pos = ziel_pos.lerp(Vector3(0.065,-0.063,-0.31),schau)
		ziel_rot = ziel_rot.lerp(Vector3(0.13,0.95+sin(t*2.7)*0.18,-0.19+sin(t*3.5)*0.13),schau)
		if rekord >= 350:
			ziel_rot.z += schau*sin(t*3.1)*0.34
			ziel_pos.z += schau*0.042
		if rekord >= 750 and zaehler:
			var marke := zaehler.get_node_or_null("Siegel") as Label3D
			if marke: marke.modulate = Color("53afac").lerp(Color("f2dfb6"),0.5+0.5*sin(t*5))
	position = position.lerp(ziel_pos, 1.0 - exp(-delta * 14.0))
	rotation = rotation.lerp(ziel_rot, 1.0 - exp(-delta * 10.0))
	var haltung := spieler.haltung
	# Rückstoß der Waffe: nach hinten und nach oben kippen, dann zurückfedern
	# Gedämpfte Feder analytisch fortschreiben, auch bei langen Frames stabil.
	var phase := 36.0 * delta
	var daempfung := exp(-18.0 * delta)
	var quer := (_tritt + 18.0 * _federweg) / 36.0
	var weg := daempfung * (_federweg * cos(phase) + quer * sin(phase))
	_tritt = daempfung * (_tritt * cos(phase) - (36.0 * _federweg + 18.0 * quer) * sin(phase))
	_federweg = weg
	var kick := _federweg
	var schwer := clampf(0.65 + 0.18 * werte.rueckstoss_hoch, 0.75, 1.65)
	var pump := sin(_pump * PI)
	var zieh := maxf(ease(_zieh, 1.8), ease(nahkampf_weg(), 1.4))
	_halter.position = haltung.position + Vector3(0, 0.004, 0.045 * schwer * lerpf(1.0, 0.6, zielen)) * kick
	_halter.rotation = haltung.drehung + Vector3(
		deg_to_rad(9.0 * schwer * lerpf(1.0, 0.45, zielen)) * kick + deg_to_rad(11.0) * _nachlade_dreh
			- deg_to_rad(45.0) * zieh + deg_to_rad(5.0) * pump,
		0.0,
		-deg_to_rad(24.0) * _nachlade_dreh - deg_to_rad(10.0) * zieh)   # Nachladen: Mündung hoch, Unterseite zur linken Hand
	_halter.position.y -= 0.012 * _nachlade_dreh + 0.24 * zieh
	_halter.position.z += 0.035 * pump


## Hände und Magazin: Fortschritt des Nachladens weiterzählen, die linke Hand führt das Magazin oder die Patronen.
func _haende_bewegen(delta: float) -> void:
	if laedt_nach and not werte.einzeln_laden and _lade_phase > 0.0:
		_lade_phase = minf(_lade_phase + delta / _lade_dauer, 1.0)
	var takt := -1.0
	if laedt_nach and werte.einzeln_laden and _lade_takt >= 0.0:
		_lade_warten -= delta
		if _lade_warten <= 0.0:
			_lade_takt += delta / (werte.nachladezeit * (spieler.nachlade_faktor if spieler else 1.0))
		if _lade_takt < _lade_anzahl:
			takt = _lade_takt
	if _haende == null:
		return
	# Ellbogen sitzen fest unter der Kamera (links unten, rechts unten), umgerechnet in den Halter
	var zum_halter := _halter.global_transform.affine_inverse() * get_parent_node_3d().global_transform
	_haende.ellbogen_links = zum_halter * ELLBOGEN_LINKS
	_haende.ellbogen_rechts = zum_halter * ELLBOGEN_RECHTS
	_haende.weg_ort = zum_halter * HAND_WEG
	_haende.helm_ort = zum_halter * HAND_HELM
	_haende.helm_ellbogen = zum_halter * ELLBOGEN_HELM
	_haende.zur_kamera = zum_halter
	_haende.mit_kamera = true
	_haende.bewegen(delta, _lade_phase if laedt_nach else 0.0, _lade_rein, _lade_hebel, takt, _pump)
	_magazin_halter.position = _haende.magazin_versatz
	if _magazin_block:
		_magazin_block.visible = _haende.magazin_versatz.y < -0.04


func _spiele_klein(strom: AudioStream, tonhoehe: float) -> void:
	_audio_klein.stream = strom
	_audio_klein.pitch_scale = tonhoehe
	_audio_klein.volume_db = -6.0
	_audio_klein.play()


func _blitz_textur() -> Texture2D:
	var bild := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var v := Vector2(x - 31.5, y - 31.5) / 32.0
			var d := v.length()
			var stern := pow(maxf(absf(cos(atan2(v.y, v.x) * 2.5)), 0.0), 6.0)
			var a := clampf((1.0 - d) * (0.35 + stern * 0.9) + (1.0 - smoothstep(0.0, 0.3, d)), 0.0, 1.0)
			bild.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(bild)

## Kurzer Farbpuls auf der eigenen Materialinstanz. Keine zusätzlichen Lichter oder Zeichenaufrufe.
func _lack_aufleuchten(farbe: Color, dauer: float) -> void:
	if Steuerung.grafik_stufe != Grafik.ULTRA or not _netz or not is_inside_tree():
		return
	var eigen := _netz.get_surface_override_material(0) as ShaderMaterial
	if not eigen:
		eigen = _netz.mesh.surface_get_material(0).duplicate() as ShaderMaterial
		if eigen == null:
			return
		_netz.set_surface_override_material(0, eigen)
	if _lack_puls and _lack_puls.is_valid():
		_lack_puls.kill()
	_lack_puls = create_tween()
	_lack_puls.tween_property(eigen, "shader_parameter/puls", Vector3.ONE, dauer).from(Vector3(farbe.r, farbe.g, farbe.b)).set_trans(Tween.TRANS_SINE)


# Exklusiver zweiter Effekt über der Basisresonanz. Nur direkte Treffer zählen.
func _siegel_treffer(b: Bunker, z: Zombie, e: Dictionary, tot: bool) -> void:
	var st := resonanz_stufe
	_impulse += 1
	var ton := Color(Reliquiar.PALETTEN[relikt][1])
	var ort: Vector3 = e.punkt - e.richtung * 0.12
	Glanz.zeigen(b,relikt,ort,ton,0.38,1.18 if st == 2 else 0.87,e.richtung)
	match relikt:
		"Vesper IX":
			if tot and not spieler.tot:
				spieler.gesundheit.heilen(2.5 * st)
				Wirkung.blitz(b,ort,_muendung.global_position,ton,0.24)
		"Null Kelvin":
			if not tot and not z.boss:
				var dauer := 0.8 if st == 1 else 1.3
				z.festnieten(dauer)
				Glanz.zeigen(b,"Eispanzer",z.global_position,ton,dauer,1.0,e.richtung)
			else:
				Wirkung._funken(b,ort,ton,10)
		"Entgleisung":
			if tot and e.zone == &"kopf":
				Wirkung.blitz(b,ort,_muendung.global_position,ton,0.15)
				magazin.inhalt = mini(magazin.groesse, magazin.inhalt + st)
		"Sender 03:12":
			if (_impulse - 1) % (5 - st) == 0:
				Bossverhalten.ring(b,ort,ton,1.1,0.38)
			if not tot and (_impulse - 1) % (5 - st) == 0:
				Wirkung.echo(b, self, z, e.menge * st, e.zone, e.richtung, 0.65, Color("4dffab"))
		"Titanenherz":
			if (_impulse - 1) % (7 - st) == 0:
				Bossverhalten.ring(b,spieler.global_position+Vector3.UP*0.25,ton,4.0,0.36)
				b.schicht.klangstoss()
		"Erbsünde":
			if tot:
				Wirkung._funken(b,ort,ton,9)
				b.konto.gutschrift((18 if e.zone == &"kopf" else 9) * st)
