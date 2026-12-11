class_name Fundstueck
extends Kaufpunkt
## Etwas, das in der Map herumliegt und nichts kostet: ein Aufsatz für die Waffe in der Hand, ein Modul für den
## Schutzanzug oder ein Resonanzkern. Liegt auf einer offenen Feldkiste, dreht sich langsam und leuchtet schwach.
## Jedes gibt es einmal je Partie. Wer es nimmt, bekommt genau das, was auch Werkbank, Anzugstation oder
## Granatkiste verkaufen (dieselben Prüfungen: passt nicht, schon angebaut, Anzug voll).

signal genommen(stueck: Fundstueck)

const ARTEN := ["aufsatz", "modul", "kern"]
const KERN_FARBE := Color(0.7, 0.45, 1.0)

var art := "aufsatz"
var kennung := ""
var _schau: Node3D


## art "aufsatz" (kennung aus Aufsaetze.ALLE), "modul" (aus Anzug.MODULE) oder "kern" (Resonanzkern, ohne kennung).
func fuer(a: String, id: String, ebene: int) -> Fundstueck:
	art = a
	kennung = id
	einrichten(name_von() + " nehmen", 0, null, 2.3)
	pruefung = _pruefen
	benutzt.connect(_genommen)
	_schau = Node3D.new()
	_schau.position = Vector3(0, 0.22, 0)
	add_child(_schau)
	match art:
		"aufsatz":
			var m := Aufsaetze.modell(id, ebene)
			m.scale = Vector3.ONE * 1.5
			m.rotation_degrees = Vector3(0, 0, 14)
			_schau.add_child(m)
			_leuchtring(Aufsaetze.ROT.lerp(Color(1.0, 0.8, 0.4), 0.7), ebene)
		"modul":   # dasselbe Modell wie in der Vitrine der Anzugstation
			var f: Color = Anzug.FARBEN.get(id, Color(0.8, 0.8, 0.8))
			var m := Anzugstation.modell(id)
			m.position.y = 0.05
			_schau.add_child(m)
			for n in m.find_children("*", "GeometryInstance3D", true, false):
				(n as GeometryInstance3D).layers = ebene
				(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_leuchtring(f, ebene)
		_:
			_kasten(_schau, Vector3.ZERO, Vector3(0.12, 0.12, 0.12), Stoffe.leucht(KERN_FARBE, 3.0), ebene).rotation_degrees = Vector3(35, 0, 45)
			_kasten(_schau, Vector3.ZERO, Vector3(0.17, 0.03, 0.17), Stoffe.metall(Color(0.15, 0.15, 0.17), 0.4, 0.9), ebene)
			_leuchtring(KERN_FARBE, ebene)
	return self


## Name ohne „nehmen“ (für die Ansage und das Schild)
func name_von() -> String:
	match art:
		"aufsatz":
			return Aufsaetze.name_von(kennung)
		"modul":
			return Anzug.MODULE[kennung][0]
	return "Resonanzkern"


func vorbereiten(sp: Spieler) -> void:
	if art == "aufsatz" and sp and sp.waffe:
		text = tr("%s nehmen (für %s)") % [tr(name_von()), tr(sp.waffe.daten.name)]
	else:
		text = tr("%s nehmen") % tr(name_von())


func _process(delta: float) -> void:
	if _schau:
		_schau.rotation.y += delta * 0.9


func _pruefen(sp: Spieler) -> String:
	if sp == null:
		return "-"
	match art:
		"aufsatz":
			if sp.waffe == null:
				return "Keine Waffe in der Hand"
			if sp.waffe.hat_aufsatz(kennung):
				return "Schon angebaut"
			return Aufsaetze.passt(kennung, sp.waffe.daten)
		"modul":
			return sp.anzug.hindernis(kennung)
	return "Resonanzkerne sind voll" if sp.granaten.voll("kern") else ""


func _genommen(sp: Spieler) -> void:
	match art:
		"aufsatz":
			sp.waffe.aufsatz_anbringen(kennung)
		"modul":
			sp.modul_einsetzen(kennung)
		_:
			sp.granaten.auffuellen("kern")
	aktiv = false
	set_process(false)
	if _schau:
		_schau.queue_free()
		_schau = null
	if is_inside_tree():
		Effekte.klang_bei(get_parent(), Klang.kaufen(), global_position, -5.0, 1.15)
		Effekte.klang_bei(get_parent(), Klang.schlitten(), global_position, -7.0)
	genommen.emit(self)


## Flache leuchtende Scheibe unter dem Stück: Man sieht schon von Weitem, dass hier etwas liegt.
func _leuchtring(farbe: Color, ebene: int) -> void:
	_kasten(self, Vector3(0, 0.012, 0), Vector3(0.3, 0.008, 0.3), Stoffe.leucht(farbe, 1.6), ebene).rotation_degrees.y = 45.0


static func _kasten(eltern: Node3D, ort: Vector3, masse: Vector3, stoff: Material, ebene: int) -> MeshInstance3D:
	var netz := MeshInstance3D.new()
	var form := BoxMesh.new()
	form.size = masse
	form.material = stoff
	netz.mesh = form
	netz.position = ort
	netz.layers = ebene
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(netz)
	return netz
