class_name Schichtstand
extends Node3D
## Was der Schichtwechsel in Bajos Börse zeigt (aufgestellt von Schichtbau, bunker.anker.schichtstand): Titel und drei
## Umbaukarten auf der Schichttafel, die Glocke, die Umschmelze mit drei Waffen am Gestell. Außerhalb des Schichtwechsels
## ist alles dunkel und die Kaufpunkte schlafen.

const KOPF_GROESSE := 0.0011

var ebene := 1
var titel: Label3D
var koepfe: Array[Label3D] = []        ## Name der Karte oben im Fach
var karten: Array[Label3D] = []        ## Segen und Fluch darunter
var kartenpunkte: Array[Kaufpunkt] = []
var kartenlicht: StandardMaterial3D
var glocke: Kaufpunkt
var glockenort := Vector3.ZERO
var glut: StandardMaterial3D
var glutlicht: OmniLight3D
var gestelllicht: OmniLight3D
var haken: Array[Node3D] = []           ## je Sprosse ein Halter für die Waffe zur Wahl
var schmelzpunkte: Array[Kaufpunkt] = []


## Tafel und Schmelze nach dem Stand des Schichtwechsels (w) neu beschriften.
func zeigen(w: Schichtwechsel) -> void:
	var offen := w.phase != Schichtwechsel.Phase.AKT
	titel.text = "%s %s · %s" % [Sprache.t("SCHICHT"), Akte.roemisch(w.akt + (1 if offen else 0)),
		Sprache.t(Akte.name_von(w.akt + (1 if offen else 0))).to_upper()]
	kartenlicht.emission_energy_multiplier = 1.6 if offen else 0.2
	glut.emission_energy_multiplier = 2.6 if offen else 0.5
	if glutlicht:
		w.bunker.licht.umstellen(glutlicht, 1.4 if offen else 0.4, glutlicht.light_color)   # übers Netz, sonst holt ein Zucken die alte Helligkeit zurück
	if gestelllicht:
		w.bunker.licht.umstellen(gestelllicht, 1.2 if offen else 0.0, gestelllicht.light_color)
	for i in karten.size():
		var id: String = w.angebot[i] if offen and i < w.angebot.size() else ""
		var k: Dictionary = Akte.KARTEN.get(id, {})
		var gewaehlt := offen and i == w.wahl
		var kartenname := "" if k.is_empty() else Sprache.t(k.titel).to_upper()
		koepfe[i].text = kartenname
		# lange Namen schrumpfen, damit sie ins Fach passen (Druckschrift ≈ 0,58 em je Zeichen)
		koepfe[i].pixel_size = minf(KOPF_GROESSE, 0.46 / maxf(1.0, kartenname.length() * 0.58 * koepfe[i].font_size))
		koepfe[i].modulate = Color(0.55, 0.08, 0.04) if gewaehlt else Color(0.12, 0.08, 0.05)
		karten[i].text = "" if k.is_empty() else "+ %s\n\n− %s%s" % [_fest(Sprache.t(k.segen)), _fest(Sprache.t(k.fluch)),
			"\n\n" + Sprache.t("GEWÄHLT") if gewaehlt else ""]
		kartenpunkte[i].aktiv = offen and id != ""
		kartenpunkte[i].text = Sprache.t("Umbaukarte wählen · %s") % Sprache.t(k.get("titel", ""))
	glocke.aktiv = w.phase == Schichtwechsel.Phase.DICHT
	_waffen_zeigen(w, offen)


## Zahlen nicht vom Zeichen trennen („20 %“, „× 1,5“): geschützte Leerzeichen.
static func _fest(t: String) -> String:
	return t.replace(" × ", "\u00a0×\u00a0").replace(" %", "\u00a0%")


func _waffen_zeigen(w: Schichtwechsel, offen: bool) -> void:
	for h in haken:
		for kind in h.get_children():
			kind.queue_free()
	for i in schmelzpunkte.size():
		var id: String = w.schmelz_angebot[i] if offen and i < w.schmelz_angebot.size() else ""
		schmelzpunkte[i].aktiv = offen and id != "" and not w.geschmolzen
		if id == "":
			continue
		schmelzpunkte[i].text = Sprache.t("Umschmelzen zu %s") % Sprache.t(Arsenal.daten(id).name)
		var d := Arsenal.daten(id)
		var modell := _waffenmodell(d)
		if modell == null:
			continue
		haken[i].add_child(modell)
		var box := Bau.umriss(modell)
		var s := 0.8 / maxf(maxf(box.size.x, box.size.z), 0.05)
		modell.scale = Vector3.ONE * s
		if box.size.z > box.size.x:
			modell.rotation_degrees.y = 90.0   # Lauf längs der Sprosse
		modell.position = -(modell.basis * box.get_center()) + Vector3(0, 0.12, 0)
		for netz in modell.find_children("*", "VisualInstance3D", true, false):
			(netz as VisualInstance3D).layers = ebene
		var schild := Label3D.new()
		schild.font = Schilder.schrift("druck")
		schild.font_size = 64
		schild.pixel_size = 0.0012
		schild.outline_size = 0
		schild.modulate = Color(1.0, 0.7, 0.36)
		schild.text = Sprache.t(d.name).to_upper()
		schild.position = Vector3(0, -0.12, 0.12)
		schild.layers = ebene
		haken[i].add_child(schild)


## Schaumodell einer Waffe wie an der Wand (Sondermodelle aus Kästen, sonst das glb der Daten).
static func _waffenmodell(d: WaffenDaten) -> Node3D:
	if d == null:
		return null
	if Sondermodell.FARBEN.has(Arsenal.kennung(d)):
		return Waffe.modell_bauen(d)
	if d.modell == "" or not ResourceLoader.exists(d.modell):
		return null
	return (load(d.modell) as PackedScene).instantiate() as Node3D
