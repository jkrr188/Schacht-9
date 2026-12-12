class_name Grubenwehr
extends Zechenbau
## Die Grubenwehr: Wache der Retter, weiß gekachelt mit rotem Sockel, kaltes Neon. An der Nordwand die Geräteregale mit
## den Kreislaufgeräten, in der Mitte die Prüfstände, an der Westwand die Einsatztafel: Drei Trupps sind hinunter und
## nicht zurückgekommen, der vierte steht noch aus. Daneben hängt, was die Werksleitung dem vierten Trupp wirklich
## aufgetragen hat. In der Südostecke das Glasbüro des Wehrführers.
## 16,8 × 19,6 m, 5 m hoch. Türen: Westen (Wagenhalle), Süden (Lohnhalle).

const WEISS := Color(0.86, 0.95, 0.96)


func alles() -> void:
	_in("grubenwehr")
	_geraete()
	_einsatztafel()
	_wehrfuehrer()
	_licht_und_schrift()


## Geräteregale an der Nordwand (am Rohr bleibt Platz), Prüfstände in der Mitte, Sauerstoff-Flaschen.
func _geraete() -> void:
	for x: float in [0.0, 2.7, 9.3, 12.0]:
		_req("geraeteregal", Vector3(x, _y, _r.position.y), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-1.3, 0, 0), Vector3(2.6, 2.4, 0.46)))
	for x: float in [3.0, 9.6]:
		_req("pruefstand", Vector3(x, _y, -52.0), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-0.92, 0, -0.42), Vector3(1.84, 1.2, 0.84)))
	_ding("dose", 3.6, 0.93, -51.75, 3)
	for i in 6:
		var p := Vector3(_r.end.x - 0.32, _y, _r.position.y + 1.0 + i * 0.34)
		bau.zylinder(p + Vector3(0, 0.75, 0), 0.11, 1.5, Stoffe.metall(Color(0.2, 0.32, 0.6), 0.45, 0.4), Vector3.UP, false, 12)
		bau.zylinder(p + Vector3(0, 1.56, 0), 0.04, 0.12, _stahl, Vector3.UP, false, 8)
	bau.block(Vector3(_r.end.x - 0.32, _y + 1.1, _r.position.y + 1.85), Vector3(0.3, 0.05, 2.2), _stahl, false, 0.0, false)
	_klotz(Vector3(_r.end.x - 0.32, _y, _r.position.y + 1.85), Vector3(0.36, 1.62, 2.2))
	_schild("SAUERSTOFF · RAUCHEN VERBOTEN", _wand("o", 1.85, 2.0) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0022, WARNUNG, "email")


## Einsatztafel der Grubenwehr an der Westwand, daneben der versiegelte Einsatzbefehl (Notiz).
func _einsatztafel() -> void:
	var wand := _wand("w", 13.6)
	_req("einsatztafel", wand, 90.0, {}, false)
	var trupps := [["TRUPP 1\nKRATER", "VERMISST"], ["TRUPP 2\nREAKTOR", "VERMISST"], ["TRUPP 3\nALTER STOLLEN", "VERMISST"], ["TRUPP 4\nABRUF", "BEREIT"]]
	for i in 4:
		var c := -0.9 + i * 0.6
		var p := wand + Vector3(0.07, 0, -c)
		_schild(trupps[i][0], p + Vector3(0, 2.05, 0), Vector3(1, 0, 0), 0.0012, Color(0.92, 0.92, 0.88, 0.85), "kreide")
		_schild(trupps[i][1], p + Vector3(0, 1.45, 0), Vector3(1, 0, 0), 0.0014, ROT if i < 3 else Color(0.5, 0.9, 0.5, 0.9), "kreide")
	_schild("GRUBENWEHR · EINSATZTAFEL", wand + Vector3(0.05, 2.62, 0), Vector3(1, 0, 0), 0.0022, Color(0.92, 0.9, 0.85, 0.9), "email")
	_notiz("einsatz", _wand("w", 16.4, 1.5), Vector3(1, 0, 0))
	licht.rundumlicht(wand + Vector3(0.3, 3.3, 0), 6.0)


## Büro des Wehrführers in der Südostecke: Glas über der Brüstung, Schreibtisch mit Funklicht, Sanitätsschrank.
func _wehrfuehrer() -> void:
	var x0 := 10.6
	var z0 := -47.6
	_glaswand(Vector3(x0, _y, _r.end.y), Vector3(x0, _y, z0))
	_glaswand(Vector3(x0, _y, z0), Vector3(_r.end.x, _y, z0), [1])
	var tisch := Vector3(_r.end.x - 0.5, _y, -44.6)
	_req("schreibtisch", tisch, -90.0)
	_req("stuhl", tisch + Vector3(-0.95, 0, 0.1), 90.0, {}, false)
	_req("leselampe", tisch + Vector3(0.05, 0.76, -0.5), -90.0, {}, false)
	_dingo("dose", tisch + Vector3(0.0, 0.76, 0.4), 2)
	_glimmen(tisch + Vector3(-0.3, 1.1, -0.5), Color(0.4, 1.0, 0.55), 1.0, 4.0)
	_req("sanitaetsschrank", _wand("s", 14.0), 180.0, {}, false)
	_schild("WEHRFÜHRER", Vector3(x0 - 0.07, _y + 2.62, -45.2), Vector3(-1, 0, 0), 0.0032, MESSING, "messing")
	_tafel("BEFEHL DER WERKSLEITUNG:\nTRUPP 4 MELDET SICH\nBEI DER DIREKTION.\nNICHT BEIM WERKSCHUTZ.", _wand("o", 17.0, 1.75), Vector3(-1, 0, 0), Vector2(1.5, 0.9), 0.0021, false)


func _licht_und_schrift() -> void:
	var h: float = _raum.hoehe
	for p: Vector2 in [Vector2(3.0, -57.0), Vector2(10.0, -57.0), Vector2(3.0, -48.5), Vector2(8.0, -45.0)]:
		licht.neonroehre(Vector3(p.x, _y + h - 0.3, p.y), true, p.x == 3.0 and p.y < -50.0, p.y > -46.0, true, WEISS, 2.6, 11.0)
	licht.neonroehre(Vector3(13.0, _y + h - 0.3, -44.8), false, false, false, true, Color(1.0, 0.9, 0.75), 1.6, 7.0)
	licht.notlampe(_wand("s", 3.0, 2.8) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	licht.notlampe(_wand("o", 6.0, 2.8) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0), true)
	_schild("GRUBENWEHR", _wand("n", 8.4, 3.55) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0075, ROT, "schablone")
	_schild("WER RETTET, DARF NICHT ZÖGERN", _wand("n", 8.4, 2.95) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0026, Color(0.2, 0.2, 0.2, 0.9), "email")
	_schild("GERÄTE NUR GEPRÜFT AUSGEBEN", _wand("s", 3.0, 2.2) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0024, Color(0.2, 0.2, 0.2, 0.9), "email")
	_rohr(_ort(0, h - 0.4, 0.4), _ort(-0.001, h - 0.4, 0.4), 0.08)
	_kabelbahn(_ort(0.5, h - 0.35, 0), _ort(0.5, h - 0.35, -0.001))
