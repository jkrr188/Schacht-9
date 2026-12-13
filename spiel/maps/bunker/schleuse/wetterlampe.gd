class_name Wetterlampe
extends Node3D
## Kleiner Lampenkasten mit Ziffer: zählt die Zombies in einem Bereich (hinter einer Tür, an einem Ankunftsort) und
## leuchtet grün, gelb oder rot (Schleusen.farbe). Die Ziffer zeigt, wie viele es sind. Lokal +Z zeigt zum Betrachter.
## Zählt nur, solange ein Spieler in der Nähe ist; im Raumschlaf steht sie still wie alles andere im Bereich.

var bunker: Node3D
var mitte := Vector3.ZERO          ## wo gezählt wird (Welt)
var normale := Vector3.ZERO        ## nur auf dieser Seite der Türebene (Welt); ZERO = rundherum
var weite := Schleusen.LAMPE_WEITE
var anzahl := 0
var aktiv := true                  ## aus: dunkel, zählt nicht (z. B. Schott noch zu)

var _glas: StandardMaterial3D
var _ziffer: Label3D
var _takt := 0.0


func bauen(b: Node3D, ebene: int, breite := 0.42) -> Wetterlampe:
	bunker = b
	var gehaeuse := Stoffe.metall(Color(0.12, 0.13, 0.13), 0.55, 0.8)
	Geheimtuer._teil(self, Vector3(0, 0, -0.04), Vector3(breite, 0.26, 0.08), gehaeuse, ebene, false)
	_glas = Stoffe.leucht(Schleusen.FARBEN[0], 2.2)
	Geheimtuer._teil(self, Vector3(-breite * 0.22, 0, 0.005), Vector3(breite * 0.42, 0.18, 0.02), _glas, ebene, false)
	_ziffer = Label3D.new()
	_ziffer.text = "0"
	_ziffer.font_size = 64
	_ziffer.pixel_size = 0.0032
	_ziffer.position = Vector3(breite * 0.24, 0, 0.012)
	_ziffer.layers = ebene
	Schilder.gestalten(_ziffer, "druck", Color(0.95, 0.92, 0.82))
	add_child(_ziffer)
	return self


## Zählt dort, wo es gerade zu zählen gibt (Welt). normale: nur auf dieser Seite einer Türebene.
func zielen(ort: Vector3, seite := Vector3.ZERO, umkreis := Schleusen.LAMPE_WEITE) -> Wetterlampe:
	mitte = ort
	normale = seite
	weite = umkreis
	return self


func _process(delta: float) -> void:
	_takt -= delta
	if _takt > 0.0:
		return
	_takt = Schleusen.LAMPE_TAKT
	if not aktiv:
		_zeigen(-1)
		return
	var nah := false
	for sp in spieler_von(bunker):
		if sp.global_position.distance_to(global_position) < Schleusen.LAMPE_WACH:
			nah = true
			break
	if nah:
		neu_zaehlen()


func neu_zaehlen() -> void:
	var orte: Array = []
	var regie: Node = bunker.get("regie") if is_instance_valid(bunker) else null
	if regie:
		for z: Zombie in regie.lebend:
			if is_instance_valid(z) and not z.ist_tot():
				orte.append(z.global_position)
	_zeigen(Schleusen.zaehlen(orte, mitte, weite, normale))


func _zeigen(n: int) -> void:
	if n < 0:
		_glas.emission_energy_multiplier = 0.15
		_ziffer.text = "–"
		return
	anzahl = n
	var f := Schleusen.farbe(n)
	_glas.albedo_color = f
	_glas.emission = f
	_glas.emission_energy_multiplier = 1.0 if n == 0 else 1.3
	_ziffer.text = str(mini(n, 9)) if n < 10 else "9+"


## Alle Spieler der Map (Koop: Gruppe Zielwahl.GRUPPE, sonst der eine).
static func spieler_von(b: Node) -> Array[Spieler]:
	var liste: Array[Spieler] = []
	if not is_instance_valid(b):
		return liste
	for sp in b.get_tree().get_nodes_in_group(Zielwahl.GRUPPE):
		if sp is Spieler and not sp.tot:
			liste.append(sp)
	var eigener: Spieler = b.get("spieler")
	if is_instance_valid(eigener) and not eigener.tot and not liste.has(eigener):
		liste.append(eigener)
	return liste
