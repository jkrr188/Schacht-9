class_name Kopfstand
extends Koloniebau
## Falscher Raum (Raumvorrat.TRAEUME): der Raum, den man kennt, auf dem Kopf. Gebaut wird der echte Raum, der Umbau dreht
## ihn um die Längsachse (lage): Sessel und Schalter hängen an der Decke, der Kronleuchter wächst aus dem Boden, im Kino
## läuft man über den Sternenhimmel und der Film steht kopf.

## Boden des echten Raums, der jetzt oben ist
static func _decke_von(name_raum: String) -> Material:
	if name_raum == "lichtspiele":
		return Stoffe.farbe(Color(0.3, 0.05, 0.06), 1.0)
	return Stoffe.terrazzo(Color(0.6, 0.56, 0.48))


## Hülle: Boden und Decke des echten Raums tauschen den Platz (grund = sein Stil).
static func stil(grund: Dictionary, name_raum: String) -> Dictionary:
	# im Kino ist der schwarze Himmel blank wie ein See: Man läuft über die Sterne und sieht sich die Sessel spiegeln
	var unten: Material = Stoffe.farbe(Color(0.012, 0.012, 0.018), 0.08) if name_raum == "lichtspiele" else grund.decke
	return {"wand": grund.wand, "sockel": null, "hoehe": 0.0, "streifen": false, "decke": _decke_von(name_raum), "boden": unten}


## So liegt der Raum: um 180 Grad um die Ost-West-Achse durch seine Mitte gedreht.
static func lage(raum: Dictionary) -> Transform3D:
	var c: Vector2 = raum.rechteck.get_center()
	var mitte := Vector3(c.x, float(raum.y) + float(raum.hoehe) / 2.0, c.y)
	return Transform3D(Basis(Vector3.RIGHT, PI), mitte) * Transform3D(Basis.IDENTITY, -mitte)


func alles(platz: String) -> void:
	if platz == "lichtspiele":
		Lichtspiele.new(bunker).alles()
		# Schein aus der Tiefe des Sternensees: hebt die hängenden Sessel aus dem Dunkel (gebaut wird oben, gedreht liegt er unten)
		_in(platz)
		var oben: float = float(_raum.hoehe) - 0.7
		for o: Vector2 in [Vector2(5.5, 9.0), Vector2(16.9, 15.5), Vector2(11.2, 20.5)]:
			_schein(_ort(o.x, oben, o.y), Color(0.7, 0.78, 1.0), 7.0, 13.0).light_specular = 0.0
		var tief := []   # noch mehr Sterne, kleiner und kälter: Der See hat Tiefe
		for i in 320:
			tief.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * _zufall.randf_range(0.14, 0.34)),
				_ort(_zufall.randf_range(0.3, _r.size.x - 0.3), float(_raum.hoehe) - 0.03, _zufall.randf_range(0.3, _r.size.y - 0.3))))
		_viele_req("boerse_birne", tief, {"leucht-kette": leucht("sterntief", Color(0.6, 0.76, 1.0), 2.6)})
	else:
		Barbarastrasse.new(bunker).lohnbuero()
		_in(platz)
		_klotz(_mitte(float(_raum.hoehe) - 2.0), Vector3(1.2, 2.0, 1.2))   # der Kronleuchter wächst aus dem Boden
	# Täfelung und Leiste, die sonst unten stehen
	_in(platz)
	var sockel := Stoffe.taefelung(Color(0.2, 0.11, 0.06)) if platz == "lichtspiele" else Stoffe.fliesen(Color(0.2, 0.42, 0.35), 0.3)
	for s: String in ["n", "s", "w", "o"]:
		var lang := _r.size.x if s in ["n", "s"] else _r.size.y
		var n := _normale(s)
		bau.block(_wand(s, lang / 2.0, 0.6) + n * 0.02, Vector3(lang, 1.2, 0.04) if s in ["n", "s"] else Vector3(0.04, 1.2, lang), sockel, false, 0.0, false)
