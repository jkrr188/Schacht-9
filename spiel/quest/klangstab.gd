class_name Klangstab
extends Node3D
## Klangstab im Stimmlabor (Geheimquest): ein Stab aus Kristall an einem Messinggalgen, einer von vieren, jeder mit
## eigenem Ton und eigener Farbe. E schlägt ihn an (ein Schuss auch): Er glüht auf und klingt lange nach. In der
## Folge, die der Obersteiger auf Band gesprochen hat, bringen die vier die Ader zum Schweigen.
## Rücken an der Wand, Front nach +z. Modell klangstab aus blender/bunker/quest.py.

signal geschlagen(nummer: int)

const STAB := Vector3(0, 1.35, 0.3)
const RUHE := 1.3                      ## Glühen in Ruhe
const SCHLAG := 6.0                    ## Glühen im Anschlag

var nummer := 1
var farbe := Color.WHITE
var punkt: Kaufpunkt

var _stoff: StandardMaterial3D
var _schein: OmniLight3D
var _lauf: Tween
var _gesperrt_bis := 0.0


func bauen(b: Bunker, ebene: int, stab: int) -> Klangstab:
	nummer = stab
	farbe = LetzteSchicht.STAB_FARBEN[stab - 1]
	_stoff = Stoffe.kristall(farbe, RUHE).duplicate()
	add_child(Requisit.teil("klangstab", {"leucht-ton": _stoff}, ebene))
	var ziffer := Label3D.new()
	ziffer.text = str(nummer)
	ziffer.font_size = 96
	ziffer.pixel_size = 0.001
	ziffer.modulate = farbe.lerp(Color(1.0, 0.95, 0.8), 0.6)   # leuchtet schwach: Im dunklen Labor muss man sie lesen können
	ziffer.outline_size = 10
	ziffer.outline_modulate = Color(0.06, 0.04, 0.02)
	ziffer.shaded = false
	ziffer.double_sided = false
	ziffer.layers = ebene
	ziffer.position = Vector3(0, 0.7, 0.018)
	add_child(ziffer)
	_schein = OmniLight3D.new()
	_schein.position = STAB + Vector3(0, 0, 0.12)
	_schein.light_color = farbe
	_schein.light_energy = 0.25
	_schein.omni_range = 3.2
	_schein.omni_attenuation = 1.5
	_schein.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN
	Bau.ausblenden(_schein, 24.0)
	add_child(_schein)
	punkt = Kaufpunkt.new()
	punkt.einrichten(Sprache.t("Klangstab %d anschlagen") % nummer, 0, b.konto, 2.3)
	punkt.position = STAB + Vector3(0, 0, 0.06)
	punkt.benutzt.connect(func(_sp: Spieler) -> void: anschlagen())
	add_child(punkt)
	# ein Schuss schlägt ihn auch an (Ebene 4: Schiessding.melden)
	var ziel := Area3D.new()
	ziel.collision_layer = Schiessding.EBENE
	ziel.collision_mask = 0
	ziel.monitoring = false
	ziel.set_meta(&"ziel", self)
	var form := CollisionShape3D.new()
	var kasten := BoxShape3D.new()
	kasten.size = Vector3(0.12, 0.95, 0.12)
	form.shape = kasten
	ziel.position = STAB
	ziel.add_child(form)
	add_child(ziel)
	return self


func beschossen(_punkt: Vector3, _richtung: Vector3, _wucht: float) -> void:
	anschlagen()


func anschlagen() -> void:
	var jetzt := float(Engine.get_physics_frames()) / Engine.physics_ticks_per_second   # Spielzeit, nicht die Uhr
	if jetzt < _gesperrt_bis:
		return
	_gesperrt_bis = jetzt + 0.35
	klingen()
	geschlagen.emit(nummer)


## Glüht auf und klingt (ohne die Folge weiterzuzählen: so spielt das Questwerk auch die fertige Folge ab).
func klingen(laut := 0.0) -> void:
	Effekte.klang_bei(get_parent(), Klang.quest("stab"), global_position + STAB, laut, LetzteSchicht.STAB_TOENE[nummer - 1])
	if _lauf:
		_lauf.kill()
	_stoff.emission = farbe   # falls er gerade rot verstimmt war
	_stoff.emission_energy_multiplier = SCHLAG
	_schein.light_energy = 2.4
	_lauf = create_tween().set_parallel()
	_lauf.tween_property(_stoff, "emission_energy_multiplier", RUHE, 2.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_lauf.tween_property(_schein, "light_energy", 0.25, 2.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## Die Folge stimmt nicht: kurz rot, dann wieder die eigene Farbe.
func verstimmt() -> void:
	if _lauf:
		_lauf.kill()
	_stoff.emission = Color(1.0, 0.2, 0.12)
	_stoff.emission_energy_multiplier = 3.0
	_lauf = create_tween()
	_lauf.tween_property(_schein, "light_energy", 0.25, 0.7)
	_lauf.tween_callback(func() -> void:
		_stoff.emission = farbe
		_stoff.emission_energy_multiplier = RUHE)


## Die Folge ist geschlagen: Die Stäbe verlöschen bis auf ein Glimmen und lassen sich nicht mehr anschlagen.
func verstummen() -> void:
	punkt.aktiv = false
	_gesperrt_bis = INF
	if _lauf:
		_lauf.kill()
	_lauf = create_tween().set_parallel()
	_lauf.tween_property(_stoff, "emission_energy_multiplier", 0.35, 3.0)
	_lauf.tween_property(_schein, "light_energy", 0.06, 3.0)
