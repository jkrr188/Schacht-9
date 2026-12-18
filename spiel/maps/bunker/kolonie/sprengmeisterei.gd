class_name Sprengmeisterei
extends Koloniebau
## Sprengmeisterei (Raumvorrat, Bauplatz des Lohnbüros an der Barbarastraße): Pulverkammer der Zeche aus Bunkerbeton.
## Mitten im Raum klettern Zombies aus dem Bodengitter, daneben steht das Sprenglager (Sprenglager: Kisten, die in Kette
## hochgehen, Zündmaschine an der Tür, Nachschub jede Welle). Pulverschränke, Regale mit Zündschnur, Warnanstrich am Boden,
## Zündkabel von der Maschine zum Lager. Am Regal hängt der Sprenggürtel (zwei Handgranaten mehr, einmal je Partie).
## Wandel: Akt II Rundumleuchte über dem Lager, Akt III bricht Kristall durch den Beton.

const SPRENGROT := Color(1.0, 0.32, 0.12)

## Kisten des Lagers (x, z ab Westwand/Nordwand, Drehung), alle auf den Paletten westlich des Gitters
## (unten vier auf zwei Paletten, oben drei; y = Höhe des Bodens der Kiste)
const KISTEN := [[3.0, 0.12, 5.75, 90.0], [3.0, 0.12, 6.85, 90.0], [4.0, 0.12, 5.75, 86.0], [4.0, 0.12, 6.85, 94.0],
	[3.0, 0.54, 6.3, 90.0], [4.0, 0.54, 6.3, 88.0], [3.5, 0.96, 6.3, 92.0]]
const ZUENDER := Vector2(-2.0, 10.2)     ## Bock der Zündmaschine (von der Ostwand, von der Nordwand), südlich der Tür


func alles() -> void:
	_in("lohnbuero")
	var r := _r
	# Paletten und Warnanstrich um das Lager
	var palette := Stoffe.holz(Color(0.42, 0.3, 0.17), 0.85)
	for z: float in [5.75, 6.85]:
		bau.block(_ort(3.5, 0.06, z), Vector3(2.4, 0.12, 1.05), palette, false, 0.0, false)
	var warn := Stoffe.warnstreifen()
	var lager := _ort(3.5, 0, 6.3)
	for s: float in [-1.0, 1.0]:
		bau.block(lager + Vector3(s * 1.75, 0.008, 0), Vector3(0.16, 0.016, 4.0), warn, false, 0.0, false)
		bau.block(lager + Vector3(0, 0.008, s * 2.0), Vector3(3.66, 0.016, 0.16), warn, false, 0.0, false)
	var orte: Array[Transform3D] = []
	for k: Array in KISTEN:
		orte.append(Transform3D(Basis(Vector3.UP, deg_to_rad(k[3])), _ort(k[0], k[1], k[2])))
	# Zündmaschine an der Tür, Kabel am Boden bis zum Lager
	var bock := Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), _ort(ZUENDER.x, 0, ZUENDER.y))
	var lampe := leucht("zuend", SPRENGROT, 2.2)
	_req("zuendmaschine", bock.origin, 90.0, {"leucht-zuend": lampe}, true, Vector3.ONE, AABB(Vector3(-0.35, 0, -0.3), Vector3(1.15, 1.2, 0.6)))
	var schnur := Stoffe.farbe(Color(0.62, 0.12, 0.06), 0.8)
	var kabel := [bock.origin + Vector3(0.6, 0.02, 0.8), _ort(-2.6, 0.02, 9.4), _ort(9.6, 0.02, 9.4), _ort(5.6, 0.02, 7.6), lager + Vector3(0.6, 0.02, 1.2)]
	for i in kabel.size() - 1:
		_rohr(kabel[i], kabel[i + 1], 0.012, schnur)
	var sl := Sprenglager.new().aufbauen(bunker, orte, bau.ebene, bock, lampe)
	bau.wurzel.add_child(sl)
	bunker.anker["sprenglager"] = sl
	_glimmen(bock.origin + Vector3(0, 1.5, 0), SPRENGROT, 0.5, 3.0)
	# Pulverschränke an der Nordwand, Regale an der Südwand
	for t: float in [1.6, 3.4, 5.2]:
		_req("pulverschrank", _wand("n", t), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-0.7, 0, 0), Vector3(1.4, 2.3, 0.72)))
		_glimmen(_wand("n", t, 2.3) + Vector3(0, 0, 0.35), SPRENGROT, 0.35, 2.2)
	for t: float in [2.2, 4.6, 11.4]:
		_req("sprengregal", _wand("s", t), 180.0, {}, true, Vector3.ONE, AABB(Vector3(-1.0, 0, 0), Vector3(2.0, 2.0, 0.5)))
	_sprenggurt(_wand("s", 7.4))
	# Lore mit Kabeltrommeln in der Nordostecke, Käfiglampen an den Wänden
	_req("lore", _ort(-3.0, 0, 1.5), 90.0, {}, true)
	for dx: float in [-0.5, 0.5]:
		_req("kabeltrommel", _ort(-3.0 + dx, 0.95, 1.5), 0.0, {}, false, Vector3.ONE * 0.7)
	# Schrift: Schablone an der Westwand über dem Lager, Regeln an der Tür, Zündfolge auf der Tafel
	_schild("SPRENGLAGER 09", _wand("w", 6.3, 3.1) + Vector3(0.02, 0, 0), Vector3.RIGHT, 0.0095, Color(0.95, 0.72, 0.12, 0.9), "schablone")
	_neonschrift("NICHT SCHIESSEN", _wand("w", 6.3, 2.35) + Vector3(0.02, 0, 0), Vector3.RIGHT, 0.0045, SPRENGROT)
	_schild("SPRENGMEISTEREI", _wand("o", 2.2, 3.4), Vector3.LEFT, 0.006, DUNKEL, "schablone")
	_schild("RAUCHEN UND OFFENES\nLICHT VERBOTEN", _wand("o", 10.6, 2.4), Vector3.LEFT, 0.0036, Color(0.9, 0.16, 0.1), "email")
	_tafel("ZÜNDFOLGE\n1  RÄUMEN\n2  WARNEN\n3  ZÜNDEN", _wand("n", 9.6, 1.9), Vector3.BACK, Vector2(1.4, 1.1), 0.0032, true)
	# Licht: zwei Hallenlampen, rote Schutzleuchten an den Wänden
	_hallenlampe(_ort(-4.0, 3.6, 6.3), true, false, 7.0, 64.0)
	_hallenlampe(_ort(8.4, 3.6, 3.0), false, true, 5.0, 60.0)
	_strahler(_ort(6.4, 4.4, 6.3), lager, 14.0, 46.0, Color(1.0, 0.76, 0.46), true, false)
	_glimmen(lager + Vector3(1.2, 1.6, 0), Color(1.0, 0.55, 0.25), 1.4, 5.0)
	for p: Vector3 in [_wand("w", 2.0, 2.6), _wand("w", 10.6, 2.6)]:
		_lampe(p + Vector3(0.25, 0, 0), 0.9, 6.0, false, false, SPRENGROT, leucht("schutz", SPRENGROT, 2.0))
	_wandel_spreng(lager)


## Der Sprenggürtel hängt neben dem Regal: Taschen mit Granaten an einem Ledergurt, Kaufpunkt davor.
func _sprenggurt(wand: Vector3) -> void:
	var leder := Stoffe.farbe(Color(0.24, 0.13, 0.07), 0.6)
	var oliv := Stoffe.metall(Color(0.2, 0.22, 0.17), 0.6, 0.6)
	bau.block(wand + Vector3(0, 1.7, -0.06), Vector3(0.08, 0.08, 0.1), Stoffe.metall(Color(0.5, 0.5, 0.48), 0.4, 0.6), false, 0.0, false)
	bau.block(wand + Vector3(0, 1.32, -0.05), Vector3(1.0, 0.07, 0.03), leder, false, 0.0, false)
	for i in 6:
		bau.block(wand + Vector3(-0.4 + i * 0.16, 1.22, -0.08), Vector3(0.12, 0.16, 0.07), oliv if i % 2 else leder, false, 0.0, false)
	_schild("SPRENGGÜRTEL", wand + Vector3(0, 1.95, -0.04), Vector3.FORWARD, 0.0032, Color(0.95, 0.85, 0.6, 0.9), "druck")
	var kauf := Kaufpunkt.new()
	kauf.einrichten("Sprenggürtel umschnallen: zwei Handgranaten mehr", Raumvorrat.SPRENG_GUERTEL, bunker.konto, 2.4)
	kauf.position = wand + Vector3(0, 1.2, -0.7)
	kauf.pruefung = func(sp: Spieler) -> String:
		return "Schon umgeschnallt" if sp == null or sp.has_meta(&"sprenggurt") else ""
	kauf.benutzt.connect(func(sp: Spieler) -> void:
		sp.set_meta(&"sprenggurt", true)
		sp.granaten.hand_max += Raumvorrat.SPRENG_GUERTEL_PLUS
		sp.granaten.hand = sp.granaten.hand_max
		Effekte.klang_bei(sp, Klang.kaufen(), sp.global_position, -4.0))
	bau.wurzel.add_child(kauf)


## Wandel: Akt II dreht sich über dem Lager eine Rundumleuchte, in Akt III bricht Kristall durch den Beton.
func _wandel_spreng(lager: Vector3) -> void:
	_rotlicht(_wand("w", 6.3, 3.9) + Vector3(0.35, 0, 0), 2, 2, 6.0)
	_kristallbruch(_ort(1.2, 0, 1.4), 0.9)
	_kristallbruch(_ort(-1.4, 0, -1.6), 1.1)
	_kristallbruch(_wand("n", 7.4) + Vector3(0, 0, 0.3), 0.8, 3, 0.0, true)
	_kristallbruch(lager + Vector3(-1.0, 0, -2.6), 0.5, 2)
