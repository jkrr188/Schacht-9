class_name Talente
extends Node
## Die Knoten des Skilltrees, die während der Partie wirken (Kopfgeld, Jagdfieber, Abpraller, Lebensfunke, Adrenalin,
## Dickes Fell, Zweites Herz, Kernmagnet, Bunkerzins, Funkenschlag, Zeitsplitter, Kernbruch). Der Bunker legt einen
## Knoten an (Bunker._ready) und ruft einrichten() auf; Talente hört dann auf die Kills der Regie (Regie.kill), die
## Wellen und die Treffer am Spieler. Was nur einmal zum Start gilt (Leben, Nachladen …), setzt Bunker._skilltree_anwenden.
## Schaden der Talente richtet sich nach dem Leben eines normalen Zombies dieser Welle, damit Bosse nicht umfallen.

const ABPRALLER_META := &"abpraller_tiefe"   ## am Zombie: der wievielte Sprung eines Abprallers ihn trifft
const ABPRALLER_SPRUENGE := 4
const ABPRALLER_WEITE := 12.0
const ABPRALLER_SCHADEN := 1.15              ## mal Leben eines normalen Zombies, als Kopftreffer
const ABPRALLER_TAKT := 0.09                 ## Sekunden zwischen zwei Sprüngen
const FIEBER_KILLS := 5
const FIEBER_FENSTER := 4.0
const FUNKEN_JEDER := 12
const FUNKEN_WEITE := 9.0
const FUNKEN_SCHADEN := 0.75
const KERNBRUCH_KILLS := 30
const KERNBRUCH_WEITE := 10.0
const KERNBRUCH_SCHADEN := 1.6
const HERZ_PAUSE := 90.0                     ## so lange lädt das Zweite Herz nach (oder bis zur nächsten Welle)
const HERZ_WEITE := 7.0
const ADRENALIN_WEITE := 2.6
const ADRENALIN_DAUER := 3.0
const ZINS_DECKEL := 250                     ## höchstens so viele Punkte Zinsen je Stufe Bunkerzins
const MAGNET_NORMALE := 30                   ## Kernmagnet Stufe 2: jeder so-vielte normale Zombie lässt einen Splitter fallen

const FARBE_SCHUETZE := Color(1.0, 0.56, 0.2)
const FARBE_LEBEN := Color(0.3, 0.95, 0.62)
const FARBE_ARKAN := Color(0.72, 0.46, 1.0)

static var immer := false                    ## Tests: Zufallschancen lösen immer aus

var bunker: Bunker
var spieler: Spieler
var w := {}                                  ## Skilltree.wirkung() beim Start der Partie
var kills := 0
var funde := 0                               ## eingesammelte Kernsplitter (schon gutgeschrieben)
var fieber_bis := -1.0
var kern_ladung := 0                         ## Kills bis zum Kernbruch
var funken_ladung := 0
var herz_ab := 0.0                           ## ab dieser Spielzeit ist das Zweite Herz wieder bereit
var adrenalin_bis := -1.0
var _adrenalin_faktor := 1.0
var _serie: Array[float] = []
var _normale := 0
var _spruenge: Array[Dictionary] = []        ## wartende Abpraller {zeit, von, tiefe, quelle}
var _schleier: ColorRect
var _schleier_stoff: ShaderMaterial

const SCHLEIER_SHADER := """
shader_type canvas_item;
uniform vec4 farbe : source_color = vec4(1.0, 0.5, 0.2, 1.0);
uniform float staerke = 0.0;
void fragment() {
	vec2 p = UV - 0.5;
	p.x *= 1.6;
	float rand = smoothstep(0.38, 0.95, length(p));
	COLOR = vec4(farbe.rgb, rand * staerke);
}
"""


func einrichten(b: Bunker) -> void:
	bunker = b
	spieler = b.spieler
	w = Steuerung.skilltree.wirkung()
	if not b.regie.kill.is_connected(_kill):
		b.regie.kill.connect(_kill)
		b.regie.welle_beginnt.connect(_welle_beginnt)
		b.regie.welle_endet.connect(_welle_endet)
		spieler.verletzt.connect(_verletzt)
	if _schleier == null:
		var ebene := CanvasLayer.new()
		ebene.layer = 4
		add_child(ebene)
		_schleier = ColorRect.new()
		_schleier.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_schleier.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_schleier_stoff = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = SCHLEIER_SHADER
		_schleier_stoff.shader = sh
		_schleier.material = _schleier_stoff
		_schleier.visible = false
		ebene.add_child(_schleier)


func stufe(schluessel: String) -> float:
	return float(w.get(schluessel, 0.0))


func uhr() -> float:
	return spieler.tarnung.uhr if is_instance_valid(spieler) else Time.get_ticks_msec() / 1000.0


func fiebert() -> bool:
	return uhr() < fieber_bis


func herz_bereit() -> bool:
	return stufe("zweites_herz") > 0.0 and uhr() >= herz_ab


func _physics_process(_delta: float) -> void:
	if bunker == null or not is_instance_valid(spieler):
		return
	var jetzt := uhr()
	if fiebert():
		_magazin_voll()
	if _adrenalin_faktor != 1.0 and jetzt >= adrenalin_bis:
		spieler.sprint_faktor /= _adrenalin_faktor
		_adrenalin_faktor = 1.0
	while not _spruenge.is_empty() and float(_spruenge[0].zeit) <= jetzt:
		_abprallen(_spruenge.pop_front())
	if _schleier and _schleier.visible and fiebert():
		_schleier_stoff.set_shader_parameter("staerke", 0.32 + 0.1 * sin(jetzt * 9.0))


# --- Kills ------------------------------------------------------------------------------------------------

func _kill(z: Zombie, zone: StringName) -> void:
	if spieler.tot:
		return
	kills += 1
	var kopf := zone == &"kopf"
	var ort := z.global_position
	var tiefe := int(z.get_meta(ABPRALLER_META, 0))
	if kopf:
		if stufe("kopfgeld") > 0.0:
			bunker.konto.gutschrift(int(stufe("kopfgeld")))
		if stufe("nachschub") > 0.0:
			_nachschub(int(stufe("nachschub")))
		if stufe("zeitsplitter") > 0.0 and _glueck(stufe("zeitsplitter")):
			var feld := Resonanz.zeitriss(1)
			Wirkung.zeitriss(bunker, ort + Vector3(0, 1.0, 0), feld, Resonanz.farbe_von("zeitriss"))
		if stufe("abpraller") > 0.0 and tiefe < ABPRALLER_SPRUENGE:
			_spruenge.append({"zeit": uhr() + ABPRALLER_TAKT, "von": _kopf_von(z), "tiefe": tiefe + 1, "quelle": z.get_instance_id()})
	if stufe("lebensfunke") > 0.0:
		spieler.gesundheit.heilen(stufe("lebensfunke"))
	if stufe("jagdfieber") > 0.0:
		_serie_zaehlen()
	_magnet(z)
	if stufe("funkenschlag") > 0.0:
		funken_ladung += 1
		if funken_ladung >= FUNKEN_JEDER:
			funken_ladung = 0
			funkenschlag(ort + Vector3(0, 1.1, 0), 1 + int(stufe("funkenschlag")))
	if stufe("kernbruch") > 0.0:
		kern_ladung += 1
		if kern_ladung >= KERNBRUCH_KILLS:
			kern_ladung = 0
			kernbruch()


func _glueck(chance: float) -> bool:
	return immer or randf() < chance


## Leben eines normalen Zombies in dieser Welle: Maß für den Schaden der Talente.
func _normal_leben() -> float:
	return Wellen.leben(maxi(bunker.regie.welle, 1), bunker.regie.stufe)


static func _kopf_von(z: Zombie) -> Vector3:
	return z.global_position + Vector3(0, 1.62 * z.groesse, 0)


func _lebende(um: Vector3, weite: float, ohne := 0) -> Array:
	var liste: Array = []
	for z in Wirkung.ziele(get_tree()):
		if z is Zombie and z.get_instance_id() != ohne and not z.harmlos:
			var d := (z as Zombie).global_position.distance_to(um)
			if d <= weite:
				liste.append([d, z])
	liste.sort_custom(func(a, b): return a[0] < b[0])
	return liste.map(func(e): return e[1])


func _frei(a: Vector3, b: Vector3) -> bool:
	var raum := bunker.get_world_3d().direct_space_state
	return raum.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()


func _nachschub(menge: int) -> void:
	var waffe := spieler.waffe
	if waffe == null or waffe.magazin == null:
		return
	var m := waffe.magazin
	var n := mini(menge, mini(m.groesse - m.inhalt, m.reserve))
	if n <= 0:
		return
	m.inhalt += n
	m.reserve -= n
	waffe.munition_geaendert.emit(m.inhalt, m.reserve)


# --- Jagdfieber -------------------------------------------------------------------------------------------

func _serie_zaehlen() -> void:
	var jetzt := uhr()
	_serie.append(jetzt)
	while not _serie.is_empty() and jetzt - _serie[0] > FIEBER_FENSTER:
		_serie.pop_front()
	if _serie.size() >= FIEBER_KILLS and not fiebert():
		_serie.clear()
		fieber_bis = jetzt + 3.0 + stufe("jagdfieber")
		Steuerung.melden("Jagdfieber")
		_schleier_zeigen(FARBE_SCHUETZE, 0.4, fieber_bis - jetzt)


func _magazin_voll() -> void:
	var waffe := spieler.waffe
	if waffe == null or waffe.magazin == null or waffe.laedt_nach:
		return
	var m := waffe.magazin
	if m.inhalt < m.groesse:
		m.inhalt = m.groesse
		waffe.munition_geaendert.emit(m.inhalt, m.reserve)


# --- Abpraller --------------------------------------------------------------------------------------------

func _abprallen(sprung: Dictionary) -> void:
	var von: Vector3 = sprung.von
	for z: Zombie in _lebende(von, ABPRALLER_WEITE, int(sprung.quelle)):
		var nach := _kopf_von(z)
		if not _frei(von, nach):
			continue
		Wirkung.blitz(bunker, von, nach, FARBE_SCHUETZE, 0.16)
		Wirkung._funken(bunker, nach, FARBE_SCHUETZE, 6)
		Effekte.klang_bei(bunker, Klang.kopfschuss(), nach, -6.0, 1.0 + 0.08 * int(sprung.tiefe))
		var menge := _normal_leben() * ABPRALLER_SCHADEN
		z.set_meta(ABPRALLER_META, int(sprung.tiefe))
		z.treffer(menge, &"kopf", nach, (nach - von).normalized())
		Effekte.schadenszahl(bunker, nach, menge, true)
		return


# --- Kernmagnet: Kernsplitter zum Einsammeln -----------------------------------------------------------

func _magnet(z: Zombie) -> void:
	var st := int(stufe("kernmagnet"))
	if st <= 0:
		return
	var menge := 0
	if z.spezial != "":
		menge = st
	elif st >= 2:
		_normale += 1
		if _normale % MAGNET_NORMALE == 0:
			menge = 1
	for i in menge:
		var fund := Splitterfund.new()
		fund.talente = self
		bunker.add_child(fund)
		fund.global_position = z.global_position + Vector3(randf_range(-0.4, 0.4), 0.9, randf_range(-0.4, 0.4))


## Ein Splitterfund wurde eingesammelt: gleich gutschreiben und speichern, damit er auch nach F3 bleibt.
func einsammeln(wert: int) -> void:
	funde += wert
	Steuerung.skilltree.fund_gutschreiben(wert)
	Steuerung._speichern()
	Steuerung.melden("+%d Kernsplitter" % wert)
	_schleier_blitz(FARBE_ARKAN, 0.35)


# --- Entladungen --------------------------------------------------------------------------------------------

## Blitzbogen vom Ort eines Kills zu den nächsten Zombies, einer nach dem anderen (Funkenschlag).
func funkenschlag(von: Vector3, ziele: int) -> void:
	var letzter := von
	var anzahl := 0
	for z: Zombie in _lebende(von, FUNKEN_WEITE):
		var nach := z.global_position + Vector3(0, 1.1 * z.groesse, 0)
		if not _frei(letzter, nach):
			continue
		Wirkung.blitz(bunker, letzter, nach, FARBE_ARKAN, 0.24)
		var menge := _normal_leben() * FUNKEN_SCHADEN
		z.treffer(menge, &"koerper", nach, (nach - letzter).normalized())
		Effekte.schadenszahl(bunker, nach, menge, false)
		letzter = nach
		anzahl += 1
		if anzahl >= ziele:
			break
	Wirkung._funken(bunker, von, FARBE_ARKAN, 8)
	Effekte.klang_bei(bunker, Klang.resonanz_klang("blitz"), von, -3.0)


## Der Kern bricht auf: Blitze vom Spieler zu jedem Zombie in Reichweite mit freier Sicht.
func kernbruch() -> void:
	var brust := spieler.global_position + Vector3(0, 1.2, 0)
	for z: Zombie in _lebende(spieler.global_position, KERNBRUCH_WEITE):
		var nach := z.global_position + Vector3(0, 1.1 * z.groesse, 0)
		if not _frei(brust, nach):
			continue
		Wirkung.blitz(bunker, brust, nach, FARBE_ARKAN.lightened(0.3), 0.32)
		var menge := _normal_leben() * KERNBRUCH_SCHADEN
		z.treffer(menge, &"koerper", nach, (nach - brust).normalized())
		Effekte.schadenszahl(bunker, nach, menge, false)
	Wirkung._funken(bunker, brust, FARBE_ARKAN, 24)
	Effekte.klang_bei(bunker, Klang.resonanz_klang("implosion"), brust, 0.0)
	Steuerung.melden("Kernbruch")
	_schleier_blitz(FARBE_ARKAN, 0.7)


# --- Treffer am Spieler -----------------------------------------------------------------------------------

func _verletzt(menge: float, _von: Vector3) -> void:
	var g := spieler.gesundheit
	if g.tot:
		# Zweites Herz: der Notfallinjektor des Spielers fängt den Schlag ab, als wäre einer eingebaut
		if herz_bereit() and not spieler.anzug.injektor_bereit:
			spieler.anzug.injektor_bereit = true
			herz_ab = uhr() + HERZ_PAUSE
			_herz_schlaegt.call_deferred()
		return
	if stufe("dickes_fell") > 0.0:
		g.heilen(menge * stufe("dickes_fell"))
	var st := int(stufe("adrenalin"))
	if st > 0:
		for z: Zombie in _lebende(spieler.global_position, ADRENALIN_WEITE):
			z.festnieten(0.4 + 0.3 * st)
		if _adrenalin_faktor == 1.0:
			_adrenalin_faktor = 1.0 + 0.15 * st
			spieler.sprint_faktor *= _adrenalin_faktor
		adrenalin_bis = uhr() + ADRENALIN_DAUER
		_schleier_blitz(FARBE_LEBEN, 0.25)


func _herz_schlaegt() -> void:
	if not is_instance_valid(spieler) or spieler.tot:
		return
	var brust := spieler.global_position + Vector3(0, 1.0, 0)
	for z: Zombie in _lebende(spieler.global_position, HERZ_WEITE):
		z.festnieten(2.5)
		var nach := z.global_position + Vector3(0, 1.0 * z.groesse, 0)
		Wirkung.blitz(bunker, brust, nach, FARBE_LEBEN, 0.3)
		z.treffer(_normal_leben() * 0.35, &"koerper", nach, (nach - brust).normalized())
	Wirkung._funken(bunker, brust, FARBE_LEBEN, 26)
	Effekte.klang_bei(bunker, Klang.resonanz_klang("seele"), brust, 0.0, 0.7)
	Steuerung.melden("Zweites Herz: du stehst wieder")
	_schleier_blitz(FARBE_LEBEN, 0.8)


# --- Wellen --------------------------------------------------------------------------------------------------

func _welle_beginnt(_n: int) -> void:
	herz_ab = 0.0


func _welle_endet(_n: int) -> void:
	var satz := stufe("bunkerzins")
	if satz <= 0.0 or spieler.tot:
		return
	var deckel := roundi(satz / 0.04) * ZINS_DECKEL
	var zins := mini(int(bunker.konto.stand * satz + 0.001), deckel)
	if zins > 0:
		bunker.konto.gutschrift(zins)
		Steuerung.melden(Sprache.t("Bunkerzins +%d") % zins)


# --- Farbschleier am Bildrand ----------------------------------------------------------------------------

func _schleier_zeigen(farbe: Color, staerke: float, dauer: float) -> void:
	if _schleier == null:
		return
	_schleier.visible = true
	_schleier_stoff.set_shader_parameter("farbe", farbe)
	_schleier_stoff.set_shader_parameter("staerke", staerke)
	var t := _schleier.create_tween()
	t.tween_interval(maxf(dauer - 0.4, 0.0))
	t.tween_method(func(s: float): _schleier_stoff.set_shader_parameter("staerke", s), staerke, 0.0, 0.4)
	t.tween_callback(_schleier.hide)


func _schleier_blitz(farbe: Color, staerke: float) -> void:
	if fiebert():
		return
	_schleier_zeigen(farbe, staerke, 0.45)
