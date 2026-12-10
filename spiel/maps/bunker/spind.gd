class_name Spind
extends Node3D
## Ein Spind, den man aufmachen kann (E). Was drin ist, steht beim Bauen fest: Punkte, Munition, nichts, ein Schreck,
## ein Grubenwichtel oder ein Zettel. Geschlossen ist er ein fester Kasten; offen bleibt nur die Rückwand fest, damit
## man hineingreifen (und auf den Wichtel schießen) kann.

const BREITE := 0.6
const HOEHE := 1.9
const TIEFE := 0.5
const LAERM_SCHRECK := 14.0

var inhalt := "leer"
var wert := 0
var offen := false
var bunker: Node3D
var punkt: Kaufpunkt
var notiz: Notiz
var wichtel: Schiessding

var _tuer: Node3D
var _form: CollisionShape3D
var _schaedel: Node3D


## Steht auf y = 0, Rücken bei z = -TIEFE/2, Tür nach +z. inhalt: punkte, munition, leer, schreck, wichtel, notiz.
func bauen(b: Node3D, ebene: int, inhalt_: String, wert_ := 0, farbe := Color(0.3, 0.37, 0.34)) -> Spind:
	bunker = b
	inhalt = inhalt_
	wert = wert_
	var blech := Stoffe.metall(farbe, 0.5, 0.6)
	var innen := Stoffe.metall(farbe.darkened(0.55), 0.7, 0.3)
	var w := 0.02
	Geheimtuer._teil(self, Vector3(0, HOEHE / 2.0, -TIEFE / 2.0 + w / 2.0), Vector3(BREITE, HOEHE, w), innen, ebene)          # Rückwand
	for x in [-1.0, 1.0]:
		Geheimtuer._teil(self, Vector3(x * (BREITE - w) / 2.0, HOEHE / 2.0, 0), Vector3(w, HOEHE, TIEFE), blech, ebene)      # Seiten
	Geheimtuer._teil(self, Vector3(0, HOEHE - w / 2.0, 0), Vector3(BREITE, w, TIEFE), blech, ebene)                           # Deckel
	Geheimtuer._teil(self, Vector3(0, 0.05, 0), Vector3(BREITE - 2 * w, 0.1, TIEFE - w), innen, ebene, false)                 # Sockel
	Geheimtuer._teil(self, Vector3(0, 1.45, -0.02), Vector3(BREITE - 2 * w, w, TIEFE - 0.08), innen, ebene, false)            # Hutablage
	_tuer = Node3D.new()
	_tuer.position = Vector3(-BREITE / 2.0, 0, TIEFE / 2.0)
	add_child(_tuer)
	Geheimtuer._teil(_tuer, Vector3(BREITE / 2.0, HOEHE / 2.0, 0), Vector3(BREITE - 0.01, HOEHE - 0.02, w), blech, ebene)
	for y in [1.62, 1.68, 1.74]:   # Lüftungsschlitze
		Geheimtuer._teil(_tuer, Vector3(BREITE / 2.0, y, 0.011), Vector3(0.3, 0.02, 0.004), Stoffe.dunkel(), ebene, false)
	Geheimtuer._teil(_tuer, Vector3(BREITE - 0.08, 1.0, 0.02), Vector3(0.03, 0.12, 0.03), Stoffe.metall(Color(0.6, 0.6, 0.58), 0.4), ebene, false)   # Griff
	var koerper := StaticBody3D.new()
	koerper.collision_layer = 1
	koerper.collision_mask = 0
	_form = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(BREITE, HOEHE, TIEFE)
	_form.shape = box
	_form.position = Vector3(0, HOEHE / 2.0, 0)
	koerper.add_child(_form)
	add_child(koerper)
	_fuellen(ebene)
	punkt = Kaufpunkt.new()
	punkt.einrichten("Spind öffnen", 0, null, 2.0)
	punkt.position = Vector3(0, 1.1, TIEFE / 2.0 + 0.15)
	punkt.benutzt.connect(oeffnen)
	add_child(punkt)
	return self


func _fuellen(ebene: int) -> void:
	match inhalt:
		"punkte":
			Geheimtuer._teil(self, Vector3(0, 0.17, 0), Vector3(0.3, 0.14, 0.2), Stoffe.metall(Color(0.2, 0.22, 0.3), 0.5, 0.7), ebene, false)   # Geldkassette
			var gold := Stoffe.metall(Color(0.85, 0.65, 0.2), 0.3, 0.9)
			for i in 5:
				Geheimtuer._teil(self, Vector3(-0.1 + i * 0.05, 0.25 + 0.006 * (i % 2), 0.02 * (i % 3)), Vector3(0.04, 0.012, 0.04), gold, ebene, false)
		"munition":
			Geheimtuer._teil(self, Vector3(0, 0.2, 0), Vector3(0.34, 0.2, 0.2), Stoffe.metall(Color(0.22, 0.28, 0.18), 0.6, 0.5), ebene, false)
			Geheimtuer._teil(self, Vector3(0, 0.305, 0), Vector3(0.12, 0.012, 0.03), Stoffe.dunkel(), ebene, false)
		"schreck":
			_schaedel = Node3D.new()
			_schaedel.position = Vector3(0, 1.56, -0.02)
			add_child(_schaedel)
			var knochen := Stoffe.farbe(Color(0.8, 0.76, 0.64), 0.8)
			Geheimtuer._teil(_schaedel, Vector3.ZERO, Vector3(0.17, 0.16, 0.18), knochen, ebene, false)
			Geheimtuer._teil(_schaedel, Vector3(0, -0.11, 0.02), Vector3(0.12, 0.06, 0.12), knochen, ebene, false)
			for x in [-0.04, 0.04]:
				Geheimtuer._teil(_schaedel, Vector3(x, 0.01, 0.091), Vector3(0.045, 0.045, 0.004), Stoffe.dunkel(), ebene, false)
			for i in 4:   # Rippen und Kittel darunter
				Geheimtuer._teil(self, Vector3(0, 1.3 - i * 0.09, -0.1), Vector3(0.3 - i * 0.02, 0.03, 0.16), knochen, ebene, false)
			Geheimtuer._teil(self, Vector3(0, 0.7, -0.12), Vector3(0.34, 0.8, 0.06), Stoffe.farbe(Color(0.5, 0.5, 0.46), 0.95), ebene, false)
		"wichtel":
			wichtel = Schiessding.new()
			wichtel.art = "wichtel"
			wichtel.bunker = bunker
			wichtel._bauen(ebene, 0)
			wichtel.position = Vector3(0, 1.46, -0.04)
			add_child(wichtel)
		"notiz":
			pass   # der Zettel kommt über notiz_einlegen
		_:
			Geheimtuer._teil(self, Vector3(-0.08, 0.16, 0.02), Vector3(0.12, 0.12, 0.26), Stoffe.farbe(Color(0.12, 0.1, 0.08), 0.8), ebene, false)   # ein Stiefel
			Geheimtuer._teil(self, Vector3(-0.08, 0.3, -0.06), Vector3(0.11, 0.2, 0.1), Stoffe.farbe(Color(0.12, 0.1, 0.08), 0.8), ebene, false)
			Geheimtuer._teil(self, Vector3(0, 1.38, -0.05), Vector3(0.4, 0.015, 0.015), Stoffe.metall(Color(0.6, 0.6, 0.6), 0.4), ebene, false)       # Kleiderstange


## Legt einen Zettel auf die Hutablage (lesbar erst, wenn der Spind offen ist).
func notiz_einlegen(n: Notiz) -> void:
	notiz = n
	add_child(n)
	n.position = Vector3(0, 1.462, 0.0)
	n.punkt.aktiv = false


func oeffnen(sp: Spieler = null) -> void:
	if offen:
		return
	offen = true
	punkt.aktiv = false
	var t := create_tween()
	t.tween_property(_tuer, "rotation:y", deg_to_rad(-112.0), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# offen bleibt nur die Rückwand fest
	var box := BoxShape3D.new()
	box.size = Vector3(BREITE, HOEHE, 0.06)
	_form.shape = box
	_form.position = Vector3(0, HOEHE / 2.0, -TIEFE / 2.0 + 0.03)
	var da := is_inside_tree() and is_instance_valid(bunker)
	if da:
		Effekte.klang_bei(bunker, Kleinklang.spind(), global_position + Vector3(0, 1.0, 0), -5.0, randf_range(0.9, 1.1))
	var hud = bunker.get("hud") if is_instance_valid(bunker) else null
	match inhalt:
		"punkte":
			var konto: Konto = bunker.get("konto")
			if konto:
				konto.gutschrift(wert)
			if hud:
				hud.ansage(tr("Im Spind: +%d Punkte") % wert, Color(1.0, 0.85, 0.35))
		"munition":
			if sp and sp.waffe:
				sp.waffe.munition_auffuellen()
			if hud:
				hud.ansage("Im Spind: Munition für die Waffe in der Hand")
		"schreck":
			if da:
				Effekte.klang_bei(bunker, Kleinklang.schreck(), global_position + Vector3(0, 1.5, 0), 0.0)
				Tarnung.laerm(get_tree(), global_position, LAERM_SCHRECK)
			# der Schädel kippt heraus und rollt vor die Füße
			var fall := create_tween()
			fall.tween_interval(0.2)
			fall.tween_property(_schaedel, "position", Vector3(0.05, 0.09, 0.62), 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			fall.parallel().tween_property(_schaedel, "rotation", Vector3(2.4, 0.6, 0.3), 0.45)
		"notiz":
			if notiz:
				notiz.punkt.aktiv = true
		"wichtel":
			pass
		_:
			if hud:
				hud.ansage("Der Spind ist leer")
