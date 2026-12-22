class_name Lichtregie
extends Node
## Licht, das mitspielt (Zahlen und Regeln in Lichtstimmung):
## Schatten – von Hunderten Lampen werfen nur die paar nächsten am Spieler Schatten, je Grafikstufe verschieden viele
## (SCHATTEN_PLAETZE); sie blenden weich ein und aus. So stehen Pfeiler, Regale und Zombies wirklich im Licht, ohne dass
## jede Lampe der Map rechnet. Lampen, die der Raum selbst mit Schatten gebaut hat, zählen nicht dazu.
## Unruhe – um einen Boss und dicht um Elite-Zombies zucken die Lampen; erscheint ein Boss, bricht das Netz kurz ein.
## Störung – nah am Boss und beim Einstecken reißt das Bild der Helmkamera (Linse.stoeren).
## Hängt an der Map und schläft nicht. Merkt sich Lampen nur über ihre Instanz-Id: Räume dürfen mitten im Spiel umgebaut
## werden. Tests und Fotos schalten das Flackern mit unruhe_an = false ab (es würfelt).

const TAKT := 0.2
const SUCHWEITE := 32.0            ## so weit um den Spieler zählen Lampen überhaupt

static var unruhe_an := true
static var schatten_an := true     ## zum Messen abschaltbar (messen.py kosten=1)

var licht: Beleuchtung
var spieler: Spieler
var regie: Regie                   ## liefert Boss und Elite, null = keine Unruhe
var linse: Linse                   ## Bild der Helmkamera, null = keine Störung
var _werfer := {}                  ## Instanz-Id der Lampe -> Deckung ihres Schattens 0 … 1
var _gewaehlt := []                ## Instanz-Ids, die gerade werfen sollen
var _unruhig := {}                 ## Instanz-Id der Lampe -> ihr Eintrag in der Beleuchtung: zuckt gerade
var _rest := 0.0
var _zuck := 0.0
var _riss := 0.0
var _einbruch := 0.0               ## Sekunden, die das Licht rings um den Spieler noch einbricht
var _zufall := RandomNumberGenerator.new()


func einrichten(beleuchtung: Beleuchtung, sp: Spieler) -> Lichtregie:
	licht = beleuchtung
	spieler = sp
	return self


func verbinden(r: Regie, l: Linse) -> void:
	regie = r
	linse = l
	r.boss_erscheint.connect(_boss_da)
	spieler.verletzt.connect(_eingesteckt)


func _process(delta: float) -> void:
	if not is_instance_valid(spieler) or not is_instance_valid(licht):
		return
	_rest -= delta
	if _rest <= 0.0:
		_rest = TAKT
		var lampen := licht.leuchtende(spieler.global_position, SUCHWEITE)
		_schatten_waehlen(lampen)
		_unruhe_suchen(lampen)
	_blenden(delta)
	_zucken(delta)


# --- Schatten --------------------------------------------------------------------------------------------------------

func _schatten_waehlen(lampen: Array[Dictionary]) -> void:
	var plaetze: int = Lichtstimmung.SCHATTEN_PLAETZE[Steuerung.grafik_stufe] if schatten_an else 0
	var abstaende := {}
	if plaetze > 0 and spieler.kamera != null and spieler.kamera.is_inside_tree():
		var mitte := spieler.kamera.global_position - spieler.kamera.global_basis.z * Lichtstimmung.SCHATTEN_VORAUS
		for e in lampen:
			var l: Light3D = e.licht
			if l.is_in_group(Grafik.GRUPPE_SCHATTEN):
				continue   # wirft ohnehin
			var reichweite: float = (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
			var weit := Lichtstimmung.schatten_abstand(l.global_position.distance_to(mitte), e.energie, reichweite)
			if weit < INF:
				abstaende[l.get_instance_id()] = weit
	_gewaehlt = Lichtstimmung.schattenwahl(abstaende, _gewaehlt, plaetze)
	for id: int in _gewaehlt:
		if not _werfer.has(id):
			_werfer[id] = 0.0
			var l := instance_from_id(id) as Light3D
			l.shadow_bias = 0.04
			l.shadow_normal_bias = 1.2
			l.shadow_caster_mask = 0xFFFFF & ~(1 | 2)   # Hände, Waffe und Effekte werfen keinen Schatten ohne Körper
			l.shadow_opacity = 0.0
			l.shadow_enabled = true


func _blenden(delta: float) -> void:
	for id: int in _werfer.keys():
		var l := instance_from_id(id) as Light3D if is_instance_id_valid(id) else null
		if l == null:
			_werfer.erase(id)
			continue
		var soll := 1.0 if id in _gewaehlt else 0.0
		var wert: float = _werfer[id]
		if wert == soll:
			if soll == 0.0:
				l.shadow_enabled = false
				l.shadow_opacity = 1.0
				_werfer.erase(id)
			continue
		wert = move_toward(wert, soll, delta / Lichtstimmung.SCHATTEN_BLENDE)
		_werfer[id] = wert
		l.shadow_opacity = wert


## So viele Lampen werfen gerade zusätzlich Schatten (Tests, Messwerte).
func schatten() -> int:
	return _gewaehlt.size()


# --- Unruhe ----------------------------------------------------------------------------------------------------------

func _unruhe_suchen(lampen: Array[Dictionary]) -> void:
	var unruhige: Array[Vector4] = []   # Ort und Umkreis
	if _einbruch > 0.0:
		unruhige.append(Vector4(spieler.global_position.x, spieler.global_position.y, spieler.global_position.z, SUCHWEITE + 1.0))
	elif unruhe_an and regie != null and is_instance_valid(regie) and licht.strom:
		for z: Variant in regie.lebend:
			var zombie: Zombie = z if is_instance_valid(z) else null
			if zombie != null and not zombie.ist_tot() and (zombie.boss or zombie.panzer != null):
				var o := zombie.global_position
				unruhige.append(Vector4(o.x, o.y, o.z, Lichtstimmung.UNRUHE_BOSS if zombie.boss else Lichtstimmung.UNRUHE_ELITE))
	var neu := {}
	for u in unruhige:
		for e in lampen:
			if (e.ort as Vector3).distance_squared_to(Vector3(u.x, u.y, u.z)) < u.w * u.w:
				neu[(e.licht as Light3D).get_instance_id()] = e
	for id: int in _unruhig:
		if not neu.has(id) and is_instance_id_valid(id):
			licht.zucken(_unruhig[id], 1.0)
	_unruhig = neu


func _zucken(delta: float) -> void:
	_einbruch = maxf(_einbruch - delta, 0.0)
	_zuck -= delta
	if _zuck <= 0.0:
		_zuck = _zufall.randf_range(0.03, 0.11)
		for id: int in _unruhig:
			if not is_instance_id_valid(id):
				continue
			var anteil := 1.0 if _zufall.randf() < 0.55 else _zufall.randf_range(0.12, 0.7)
			licht.zucken(_unruhig[id], Lichtstimmung.EINBRUCH * _zufall.randf_range(0.2, 1.6) if _einbruch > 0.0 else anteil)
	# das Bild der Helmkamera reißt in kurzen Schüben, je näher der Boss, desto öfter und stärker
	_riss -= delta
	if _riss > 0.0 or linse == null or not is_instance_valid(linse) or not unruhe_an:
		return
	_riss = _zufall.randf_range(0.5, 1.6)
	var boss := regie.boss if regie != null and is_instance_valid(regie) and is_instance_valid(regie.boss) else null
	if boss == null or boss.ist_tot() or not boss.is_inside_tree():
		return
	var stark := Lichtstimmung.stoerung_fuer(boss.global_position.distance_to(spieler.global_position))
	if stark > 0.02:
		linse.stoeren(stark, _zufall.randf_range(0.12, 0.35))


## Ein Boss kommt: Ringsum bricht das Licht ein und zieht stotternd wieder an, die Kamera reißt kurz.
func _boss_da(_boss: Zombie) -> void:
	if not unruhe_an:
		return
	if linse != null and is_instance_valid(linse):
		linse.stoeren(0.55, 0.5)
	_einbruch = Lichtstimmung.EINBRUCH_DAUER
	_rest = 0.0


func _eingesteckt(menge: float, _von: Vector3) -> void:
	if linse != null and is_instance_valid(linse) and menge > 0.0:
		linse.stoeren(clampf(menge / 90.0, 0.15, 0.6), 0.16)
