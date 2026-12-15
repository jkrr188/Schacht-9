class_name Armschau
extends Node3D
## Die Show des Anzuggerüsts in der Ich-Sicht: Wer im Gerüst steht und eine Stufe oder den Prallschild kauft, hebt
## beide Arme ins Bild, zwei Werkzeugköpfe setzen links und rechts am Unterarm an (Lichtbogen, Funken), die neuen
## Teile rasten ein, dann dreht man die Hände einmal und betrachtet sie. Solange ist die Waffe unten
## (Spieler.arme_weg, wie beim Nahkampf). Hängt an der Kamera, eigene Hände wie der Nahkampf; Kind der Anzugtechnik
## ist sie nicht, damit sie mit dem Blick dreht.
##   starten(arbeit)   Arme hoch, arbeit Sekunden Werkzeug (so lange läuft die Show des Gerüsts), dann betrachten
##   betrachten()      nur Hände heben und drehen (neues Modul)

const HEBEN := 0.45                        ## so lange fahren die Arme hoch …
const SENKEN := 0.4                        ## … und wieder aus dem Bild
const BLICK := 1.9                         ## so lange dreht man die Hände danach
const HAND := Vector3(0.13, -0.035, -0.5)   ## rechte Faust im Bild (Maß der Kamera; links gespiegelt)
const ELLBOGEN := Vector3(0.25, -0.43, -0.27)
const UNTEN := Vector3(0.22, -0.62, -0.2)  ## dort warten die Fäuste unter dem Bildrand
const DREHEN := 1.15                       ## so weit drehen die Hände beim Betrachten (Bogenmaß): erst die eine Seite des Ärmels, dann die andere
const WERKZEUGE := ["anzug_werkzeug_schweisser", "anzug_werkzeug_schrauber"]
const SPITZE := 0.25                       ## so weit vor dem Kopf sitzt die Werkzeugspitze (wie im Gerüst)
const KOPF := 0.55                         ## Größe der Köpfe im Bild
const ANFLUG := Vector3(0.26, 0.4, 0.04)   ## von dort kommt der rechte Kopf (zum Unterarm gemessen; links gespiegelt)

var sp: Spieler
var _haende: Haende
var _zeit := -1.0                          ## < 0: keine Show
var _arbeit := 0.0
var _koepfe: Array[Node3D] = []
var _spitze: StandardMaterial3D
var _licht: OmniLight3D
var _funke := 0.0
var _klick := false


func einrichten(spieler: Spieler) -> Armschau:
	sp = spieler
	_haende = Haende.new()
	_haende.anzug = sp.anzug
	add_child(_haende)
	_haende.einrichten({"oben": 0.05, "unten": -0.05, "vorn": 0.1, "muendung_y": 0.0}, false, Vector3.INF, Waffe.EBENE_WAFFE)
	_spitze = Stoffe.leucht(Anzuggeruest.LICHT_ARBEIT, 0.4)
	for i in 2:
		var kopf := Node3D.new()
		var netz := Requisit.teil(String(WERKZEUGE[i]), {"leucht-werkzeug": _spitze}, Waffe.EBENE_WAFFE)
		if netz:
			netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			kopf.add_child(netz)
		add_child(kopf)
		_koepfe.append(kopf)
	_licht = OmniLight3D.new()
	_licht.light_color = Anzuggeruest.LICHT_ARBEIT
	_licht.omni_range = 1.4
	_licht.shadow_enabled = false
	_licht.visible = false
	add_child(_licht)
	visible = false
	return self


func _ready() -> void:
	set_process(_zeit >= 0.0)


func laeuft() -> bool:
	return _zeit >= 0.0


## Ganze Show: arbeit Sekunden Werkzeug an den Armen, danach betrachten. false, solange eine läuft oder der Spieler tot ist.
func starten(arbeit: float) -> bool:
	if laeuft() or sp == null or sp.tot:
		return false
	_arbeit = maxf(arbeit, 0.0)
	_zeit = 0.0
	_funke = 0.0
	_klick = _arbeit <= 0.0
	visible = true
	set_process(true)
	_stellen(0.0)
	return true


## Nur heben, drehen, senken (ein neues Modul sitzt schon).
func betrachten() -> bool:
	return starten(0.0)


func dauer() -> float:
	return maxf(_arbeit, HEBEN) + BLICK + SENKEN


func ablegen() -> void:
	_zeit = -1.0
	visible = false
	_licht.visible = false
	set_process(false)
	if sp:
		sp.arme_weg = 0.0


## Hält die Show an der Stelle zeit an (Sichtkontrolle mit foto.gd).
func vorspulen(zeit: float) -> void:
	_zeit = clampf(zeit, 0.0, dauer() - 0.01)
	_klick = true
	_stellen(0.0)
	set_process(false)


func _process(delta: float) -> void:
	if sp == null or sp.tot:
		ablegen()
		return
	_zeit += delta
	if _zeit >= dauer():
		ablegen()
		return
	_stellen(delta)


## Anteil 0..1, zu dem die Arme oben sind.
func oben(zeit: float) -> float:
	return smoothstep(0.0, HEBEN, zeit) * (1.0 - smoothstep(dauer() - SENKEN, dauer(), zeit))


## Drehung der Hände um den Arm beim Betrachten (0 = Handrücken zum Gesicht): nach außen, etwas nach innen, zurück.
func drehung(zeit: float) -> float:
	var t := clampf((zeit - maxf(_arbeit, HEBEN)) / BLICK, 0.0, 1.0)
	return DREHEN * (smoothstep(0.05, 0.35, t) - 1.45 * smoothstep(0.45, 0.72, t) + 0.45 * smoothstep(0.8, 0.97, t))


func _stellen(delta: float) -> void:
	var h := oben(_zeit)
	sp.arme_weg = maxf(h, 0.02)
	var dreh := drehung(_zeit)
	var arbeitet := _zeit < _arbeit
	# beim Arbeiten halten die Arme still und zucken unter dem Werkzeug, beim Betrachten wiegen sie leicht
	var zittern := Vector3(sin(_zeit * 31.0), cos(_zeit * 27.0), 0.0) * (0.0025 if arbeitet and _bogen() else 0.0)
	var wiegen := Vector3(0.0, 0.012 * sin(_zeit * 2.4), 0.0) * (0.0 if arbeitet else 1.0)
	var rechts := UNTEN.lerp(HAND, h) + zittern + wiegen
	var links := (UNTEN.lerp(HAND, h) + wiegen) * Vector3(-1, 1, 1) - zittern
	var ell_r := ELLBOGEN + Vector3(0.04, 0.0, 0.0) * (dreh / DREHEN)
	var ell_l := ell_r * Vector3(-1, 1, 1)
	_haende.zeigen(delta, links, ell_l, -dreh, rechts, ell_r, dreh)
	# Werkzeugköpfe: fahren von außen oben an die Unterarme, arbeiten, fahren weg
	var an := smoothstep(0.25, 0.7, _zeit) * (1.0 - smoothstep(_arbeit - 0.3, _arbeit + 0.1, _zeit)) if _arbeit > 0.0 else 0.0
	var bogen := arbeitet and an > 0.95 and _bogen()
	for i in _koepfe.size():
		var kopf := _koepfe[i]
		var seite := 1.0 if i == 1 else -1.0
		var hand := rechts if i == 1 else links
		var ell := ell_r if i == 1 else ell_l
		var arm := hand.lerp(ell, 0.42 + 0.1 * sin(_zeit * 2.2 + i * 1.7)) + Vector3(0, 0.03, 0.02)   # wandert am Ärmel entlang
		var fern := arm + ANFLUG * Vector3(seite, 1, 1)
		var richtung := (arm - fern).normalized()
		var spitze := fern.lerp(arm, an)
		kopf.visible = an > 0.01
		kopf.transform = Transform3D(Basis.looking_at(richtung, Vector3.UP, true).scaled(Vector3.ONE * KOPF), spitze - richtung * SPITZE * KOPF)
		if i == 1 and an > 0.9:
			(kopf.get_child(0) as Node3D).rotation.z += delta * 26.0   # der Schrauber dreht
		if i == 0:
			_licht.position = spitze
	_spitze.emission_energy_multiplier = randf_range(4.0, 9.0) if bogen else 0.4
	_licht.visible = bogen
	_licht.light_energy = randf_range(0.6, 1.8) if bogen else 0.0
	if bogen and delta > 0.0 and is_inside_tree():
		_funke -= delta
		if _funke <= 0.0:
			_funke = 0.07
			Effekte.funken(sp.get_parent(), to_global(_licht.position), global_transform.basis * Vector3(0.3, 0.6, 0.5), 4)
	# die Teile rasten ein: Riegel und Servo, dann drehen die Hände
	if not _klick and _zeit >= _arbeit:
		_klick = true
		if is_inside_tree():
			Effekte.klang_bei(sp.get_parent(), Anzugklang.klang("riegel"), sp.kamera.global_position, -6.0)
			Effekte.klang_bei(sp.get_parent(), Anzugklang.klang("servo"), sp.kamera.global_position, -12.0, 1.25)


func _bogen() -> bool:
	for b: Vector2 in Anzuggeruest.BOGEN:
		if _zeit >= b.x and _zeit < b.y:
			return true
	return false
