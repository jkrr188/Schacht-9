class_name Fernmelde
extends Zechenbau
## Die Fernmeldezentrale (Bereich FUNK): Über diese Leitungen hing die Zeche an der Welt und an der dritten Sohle.
## Im Nordwesten die Handvermittlung hinter Glas mit drei Klappenschränken (darüber hat die Direktion ihre Anweisung
## gepinselt), im Norden der Hauptverteiler mit der Sicherung der Hauptverteilung F und die drei Fernschreiber, auf
## denen das letzte Fernschreiben noch im Papier steht. Im Süden die Nachrichtenzentrale des Bunkers: acht Schirme und
## das Regiepult, im Südwesten der Röhrensender. Der Leitungsplan an der Ostwand zeigt, wo gekappt wurde.
## 22,4 × 16,8 m, 4,6 m hoch. Tür: Norden (Gang zur Grubenwarte).

const KALT := Color(0.78, 0.92, 0.95)
const BOX_X := 22.6        ## Ostwand der Glasbox (Vermittlung), Welt x
const BOX_Z := 23.6        ## Südwand der Glasbox, Welt z
const WAND_Z := 30.8       ## Südwand des Raums (Bildschirmwand)


func alles() -> void:
	_in("funkzentrale")
	_vermittlung()
	_verteiler()
	_fernschreiber()
	_nachrichten()
	_sender()
	_leitungsplan()
	_licht()


## Handvermittlung hinter Glas: drei Klappenschränke an der Westwand, Stühle, Kopfhörer, die Anweisung der Direktion.
func _vermittlung() -> void:
	var w := _r.position.x
	var n := _r.position.y
	_glaswand(Vector3(BOX_X, _y, n), Vector3(BOX_X, _y, BOX_Z))
	_glaswand(Vector3(w, _y, BOX_Z), Vector3(BOX_X, _y, BOX_Z), [1])
	var lagen := []
	for i in 3:
		var z := n + 2.4 + i * 1.8
		lagen.append(_lage(Vector3(w + 0.42, _y, z), 90.0))
		var kippt := i == 1
		_req("stuhl", Vector3(w + 1.35 + (0.5 if kippt else 0.0), _y, z + _zufall.randf_range(-0.2, 0.2)), -90.0 + (70.0 if kippt else _zufall.randf_range(-15.0, 15.0)), {}, false)
	_viele_req("klappenschrank", lagen, {}, true)
	_klotz(Vector3(w + 0.42, _y, n + 4.2), Vector3(0.82, 1.95, 5.2))
	_schild("NOTRUFE DER 3. SOHLE NICHT DURCHSTELLEN", _wand("w", 4.2, 2.62) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.0034, ROT, "hand")
	_schild("DIREKTION", _wand("w", 4.2, 2.3) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.0026, ROT, "hand")
	_schild("HANDVERMITTLUNG · AMT SCHACHT 9", Vector3(w + 2.9, _y + 3.3, n + 0.03), Vector3(0, 0, 1), 0.0034, MESSING, "messing")
	# Aktenablage und Dienstbuch an der Glaswand, ein Becher, der Kalender an der Nordwand
	_req("aktenschrank", Vector3(BOX_X - 0.75, _y, n + 0.36), 0.0)
	_tafel("DIENSTPLAN VERMITTLUNG\nFRÜH  HESS / BRANDT\nSPÄT  MAREK\nNACHT  —", Vector3(w + 2.9, _y + 1.7, n), Vector3(0, 0, 1), Vector2(1.5, 0.9), 0.0021, false)
	_ding("glas", w + 0.75, 0.8, n + 3.0)
	_ding("dose", w + 0.78, 0.8, n + 6.4, 3)
	_hallenlampe(Vector3(w + 2.6, _y + 3.3, n + 4.4), true, false, 6.0, 64.0)


## Hauptverteiler an der Nordwand, daneben der Sicherungskasten der Hauptverteilung F (die Sicherung steckt noch).
func _verteiler() -> void:
	var n := _r.position.y
	_req("hauptverteiler", Vector3(32.4, _y, n), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-1.55, 0, 0), Vector3(3.1, 2.8, 0.47)))
	_schild("HAUPTVERTEILER · 1200 DOPPELADERN", Vector3(32.4, _y + 3.05, n + 0.03), Vector3(0, 0, 1), 0.0028, SCHABLONE, "schablone")
	var kasten := Vector3(36.6, _y, n)
	var blech := Stoffe.metall(Color(0.3, 0.33, 0.31), 0.55, 0.6)
	bau.block(kasten + Vector3(0, 1.5, 0.12), Vector3(1.2, 1.4, 0.24), blech, true)
	bau.block(kasten + Vector3(0.75, 1.5, 0.3), Vector3(0.04, 1.3, 0.6), blech, false, 0.0, false)
	bunker.sicherung_auslegen(kasten + Vector3(0, 1.3, 0.3), 180.0)
	_schild("HAUPTVERTEILUNG F", kasten + Vector3(0, 2.4, 0.25), Vector3(0, 0, 1), 0.0045, WARNUNG, "email")
	_kabelbahn(Vector3(30.6, _y + 2.95, n + 0.3), Vector3(30.6, _y + 2.95, n + 0.3) + Vector3(-12.0, 0, 0))


## Drei Fernschreiber in einer Reihe, der mittlere hat das letzte Fernschreiben ausgedruckt (Zettel daneben).
func _fernschreiber() -> void:
	var z := 18.6
	var lagen := []
	for x: float in [30.9, 32.2, 33.5]:
		lagen.append(_lage(Vector3(x, _y, z), 0.0 if x < 31.0 else _zufall.randf_range(-3.0, 3.0)))
	_viele_req("fernschreiber", lagen, {}, true)
	# der linke lebt noch: Die Regie des Verwaltungs-Grusels lässt ihn drucken (grusel/fernschreiber.gd)
	var lebt := Fernschreiber.new().bauen(bunker, bau.ebene)
	bunker.add_child(lebt)
	lebt.global_position = Vector3(30.9, _y, z)
	_klotz(Vector3(32.2, _y, z), Vector3(3.4, 1.15, 0.66))
	_req("stuhl", Vector3(32.4, _y, z + 0.85), 200.0, {}, false)
	var tisch := Vector3(35.6, _y, z)
	_req("schreibtisch", tisch, 0.0)
	_req("stuhl", tisch + Vector3(0.2, 0, 0.75), 170.0, {}, false)
	_notiz("fernschreiben", tisch + Vector3(-0.3, 0.775, 0.0), Vector3.ZERO)
	_req("leselampe", tisch + Vector3(0.55, 0.76, -0.2), 10.0, {}, false)
	_glimmen(tisch + Vector3(0.4, 1.2, 0.1), WARM, 0.9, 4.0)
	# Papierstreifen auf dem Boden vor den Schreibern
	var papier := Stoffe.farbe(Color(0.86, 0.84, 0.76), 0.95)
	for i in 5:
		bau.block(Vector3(30.6 + i * 0.6, _y + 0.004, z + 0.7 + _zufall.randf_range(0.0, 1.2)), Vector3(0.22, 0.004, _zufall.randf_range(0.6, 1.6)), papier, false, _zufall.randf_range(-40.0, 40.0), false)


## Nachrichtenzentrale des Bunkers an der Südwand: acht Schirme in zwei Reihen, davor das Regiepult (schaltet um).
func _nachrichten() -> void:
	var mitte_x := 31.0
	var programme := ["zahlen", "tanz", "wetter", "pong", "kamera", "katze", "laden", "testbild"]
	var schirme := []
	for reihe in 2:
		for i in 4:
			var sch := _schirm(Vector3(mitte_x + (i - 1.5) * 1.5, _y + 1.5 + reihe * 1.08, WAND_Z), Vector3(0, 0, -1), 1.3, programme[reihe * 4 + i])
			sch.versatz = (reihe * 4 + i) * 1.7
			schirme.append(sch)
	_schild("NACHRICHTENZENTRALE", Vector3(mitte_x, _y + 3.6, WAND_Z - 0.03), Vector3(0, 0, -1), 0.007, KALT, "schablone")
	_schild("ALLE KANÄLE · ALLE SOHLEN", Vector3(mitte_x, _y + 3.3, WAND_Z - 0.03), Vector3(0, 0, -1), 0.003, Color(0.8, 0.88, 0.85, 0.6), "schablone")
	var pult := Vector3(mitte_x, _y, WAND_Z - 2.4)
	bau.block(pult + Vector3(0, 0.42, 0), Vector3(2.6, 0.84, 0.7), Stoffe.metall(Color(0.2, 0.24, 0.23), 0.5, 0.6))
	bau.block(pult + Vector3(0, 0.87, 0.03), Vector3(2.7, 0.05, 0.8), Stoffe.metall(Color(0.12, 0.13, 0.13), 0.5, 0.6), false, 0.0, false)
	for i in 8:   # Tastenfeld: acht Leuchttasten
		bau.block(pult + Vector3(-0.9 + i * 0.26, 0.905, -0.1), Vector3(0.12, 0.02, 0.12), Stoffe.leucht([Color(0.9, 0.55, 0.15), Color(0.3, 0.9, 0.5)][i % 2], 1.2), false, 0.0, false)
	_umschalter(pult + Vector3(0, 0.95, -0.1), Vector3(0, 0, -1), schirme, "Sender wechseln", false)
	for x: float in [-0.7, 0.7]:
		_req("stuhl", pult + Vector3(x, 0, -0.9), 0.0 + _zufall.randf_range(-12.0, 12.0), {}, false)
	_ding("dose", pult.x + 1.1, 0.9, pult.z + 0.1, 2)
	_ding("glas", pult.x - 1.15, 0.9, pult.z + 0.12)
	# Akkuregale (Notstrom des Funks) im Südosten, Munitionsschrank an der Ostwand
	for z: float in [24.4, 26.6]:
		_req("akkuregal", Vector3(35.6, _y, z), 0.0, {}, false)
		bau.kollision(Transform3D(Basis.IDENTITY, Vector3(35.6, _y + 0.9, z)), Vector3(3.0, 1.8, 0.7))
	_munitionsschrank(_wand("o", 14.0), Vector3(-1, 0, 0))


## Röhrensender im Südwesten: vier mannshohe Glaskolben glühen, sobald Strom da ist. Darüber „AUF SENDUNG“.
func _sender() -> void:
	var h: float = _raum.hoehe
	var sender := Vector3(19.6, _y, 27.6)
	bunker.anker["relais9"] = sender + Vector3(0,1.25,1.1)
	bau.block(sender + Vector3(0, 0.35, 0), Vector3(3.4, 0.7, 2.0), _dunkel, true)
	bau.block(sender + Vector3(0, 0.72, 0), Vector3(3.5, 0.05, 2.1), Stoffe.warnstreifen(), false, 0.0, false)
	for i in 4:
		var fuss: Vector3 = sender + Vector3(-1.2 + i * 0.8, 0.75, 0)
		_glasroehre(fuss, 0.3, 1.9, false)
		bau.zylinder(fuss + Vector3(0, 0.95, 0), 0.09, 1.5, Stoffe.leucht(Color(1.0, 0.5, 0.15), 2.6))
		bau.zylinder(fuss + Vector3(0, 0.95, 0), 0.18, 1.1, Stoffe.gitter(), Vector3.UP, false, 10)
	bau.kollision(Transform3D(Basis.IDENTITY, sender + Vector3(0, 1.4, 0)), Vector3(3.4, 1.3, 0.8))
	_rohr(sender + Vector3(0, 2.7, 0), sender + Vector3(0, h, 0), 0.22, _dunkel)
	_schild("SENDER 9 · 40 kW", sender + Vector3(0, 0.4, 1.02), Vector3(0, 0, 1), 0.0045, Color(0.95, 0.75, 0.3, 0.9), "email")
	_glimmen(sender + Vector3(0, 1.8, 1.2), Color(1.0, 0.55, 0.2), 3.0, 10.0)
	_glimmen(sender + Vector3(0, 1.8, -1.2), Color(1.0, 0.55, 0.2), 2.2, 9.0)
	_leuchtkasten("AUF SENDUNG", _wand("w", 13.4, 3.6), Vector3(1, 0, 0), 2.4, Color(1.0, 0.2, 0.12), 0.5, 1.4)


## Leitungsplan an der Ostwand: Leuchtfeld mit den Leitungen in die Sohlen, die zur dritten Sohle sind rot und enden
## an einem Strich. Daneben, wer sie gekappt hat.
func _leitungsplan() -> void:
	var o := _r.end.x
	var karte := Vector3(o - 0.06, _y + 2.1, 17.4)
	bau.block(karte, Vector3(0.06, 1.8, 4.2), Stoffe.leucht(Color(0.1, 0.24, 0.22), 0.7), false, 0.0, false)
	var gruen := Stoffe.leucht(Color(0.3, 0.8, 0.7), 1.2)
	var rot := Stoffe.leucht(Color(1.0, 0.22, 0.1), 2.2)
	for i in 5:
		var y := -0.6 + i * 0.3
		var lang := 3.6 if i < 2 else 1.7
		bau.block(karte + Vector3(-0.01, y, -2.0 + lang / 2.0), Vector3(0.02, 0.02, lang), gruen if i < 2 else rot, false, 0.0, false)
		if i >= 2:
			bau.block(karte + Vector3(-0.015, y, -0.25), Vector3(0.025, 0.16, 0.03), rot, false, 0.0, false)
	_schild("LEITUNGEN · ALLE SOHLEN", karte + Vector3(0.03, 1.15, 0), Vector3(-1, 0, 0), 0.004, KALT, "schablone")
	_schild("3. SOHLE GEKAPPT 03:12", karte + Vector3(0.03, -1.15, 0.9), Vector3(-1, 0, 0), 0.0032, ROT, "hand")
	_glimmen(karte + Vector3(-1.0, 0, 0), Color(0.35, 0.85, 0.75), 1.0, 5.0)


func _licht() -> void:
	var h: float = _raum.hoehe
	for p: Vector2 in [Vector2(29.0, 17.0), Vector2(35.0, 21.6), Vector2(27.0, 25.6), Vector2(33.0, 27.0)]:
		licht.neonroehre(Vector3(p.x, _y + h - 0.25, p.y), true, p == Vector2(35.0, 21.6), p == Vector2(27.0, 25.6), true, KALT, 3.0, 12.0)
	_hallenlampe(Vector3(19.6, _y + 3.6, 25.4), false, true, 5.0, 60.0)
	licht.notlampe(_wand("o", 3.0, 2.8) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0), true)
	licht.notlampe(_wand("s", 12.4, 2.8) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	_rohr(_ort(0, h - 0.35, 12.6), _ort(-0.001, h - 0.35, 12.6), 0.1)
	_kanal(_ort(-2.2, h - 0.45, 0), _ort(-2.2, h - 0.45, -0.001), 0.6, 0.4)
