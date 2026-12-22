class_name Grubenkampf
extends Node3D
## Die Grube der Tiefen Börse (Zahlen in Boerse): Je Welle stehen zwei Zombies im Käfig, Rot im Westen, Blau im Osten.
## Am Wettstand setzt man Rohkristalle auf eine Ecke und läutet die Glocke; dann schlagen sie sich GRUBE_DAUER lang,
## der Verlierer wird zerlegt, die Tafel nennt den Sieger. Die Kämpfer sind Figuren ohne Verstand (ZombieKoerper.laden),
## keine Zombies der Regie: Sie zählen nicht zur Welle und greifen niemanden an. Der Knoten steht in der Käfigmitte.

signal entschieden(sieger: int, auszahlung: int)

enum {WETTEN, KAMPF, AUS}
const ECKEN := ["ROT", "BLAU"]
const FARBEN := [Color(1.0, 0.35, 0.25), Color(0.4, 0.65, 1.0)]
const NAMEN := {"werkschuetzer": "Werkschützer", "tuersteher": "Türsteher"}
const START := 2.3          ## Abstand der Ecken von der Mitte
const NAH := 0.62           ## so nah stehen sie beim Schlagen

var bunker: Bunker
var tafel: Label3D
var los := RandomNumberGenerator.new()
var wurf_fest := -1.0       ## ≥ 0: Tests und Fotos würfeln nicht
var zustand := AUS
var namen: Array[String] = ["", ""]
var chance := 0.5           ## dass Rot gewinnt
var einsatz := 0
var ecke := -1              ## worauf gesetzt ist (0 Rot, 1 Blau)
var sieger := -1
var zeit := 0.0
var _figuren: Array[Blockfigur] = []
var _hiebe := 0
var _saat := 0


func einrichten(b: Bunker, t: Label3D) -> Grubenkampf:
	bunker = b
	tafel = t
	name = "Grubenkampf"
	los.randomize()
	_saat = los.randi()
	return self


var _nachholen := -1   ## Welle, die während eines Kampfs begonnen hat


func _ready() -> void:
	set_physics_process(false)


## Die Regie gibt es erst nach dem Bau der Map (Nebenraeume.start).
func starten() -> void:
	bunker.regie.welle_beginnt.connect(aufstellen)
	aufstellen(bunker.regie.welle)


## Neue Paarung für diese Welle: Die alten Kämpfer räumt Bajo weg, offene Einsätze gibt er zurück.
func aufstellen(welle: int) -> void:
	if zustand == KAMPF:
		_nachholen = welle   # die Welle begann mitten im Kampf: danach neue Paarung
		return
	if einsatz > 0 and zustand == WETTEN:
		bunker.schicht.kristall_nehmen(einsatz)
	_raeumen()
	var paar := Boerse.paarung(welle, _saat)
	namen = [paar[0], paar[1]]
	chance = Boerse.grube_chance(namen[0], namen[1])
	einsatz = 0
	ecke = -1
	sieger = -1
	zustand = WETTEN
	for i in 2:
		var f := ZombieKoerper.laden(self, namen[i])
		f.position = Vector3(-START if i == 0 else START, 0, 0)
		f.rotation.y = PI / 2.0 if i == 0 else -PI / 2.0
		for v in f.find_children("*", "VisualInstance3D", true, false):
			(v as VisualInstance3D).layers = Zombie.EBENE_ZOMBIE
		if f.anim:
			f.anim.play("Idle")
		_figuren.append(f)
	_schreiben()


func _raeumen() -> void:
	for f in _figuren:
		if is_instance_valid(f):
			f.queue_free()
	_figuren.clear()


func name_von(i: int) -> String:
	return Sprache.t(String(NAMEN.get(namen[i], namen[i].capitalize()))) if namen[i] != "" else ""


func chance_von(i: int) -> float:
	return chance if i == 0 else 1.0 - chance


func _schreiben() -> void:
	if tafel == null:
		return
	match zustand:
		WETTEN, KAMPF:
			tafel.text = "%s  %s  ×%s\n%s  %s  ×%s" % [Sprache.t("ROT"), name_von(0).to_upper(), Boerse.quotentext(chance_von(0)),
					Sprache.t("BLAU"), name_von(1).to_upper(), Boerse.quotentext(chance_von(1))]
		AUS:
			tafel.text = Sprache.t("%s SIEGT\nnächste Welle wieder") % Sprache.t(ECKEN[sieger]) if sieger >= 0 else Sprache.t("DIE GRUBE\nRUHETAG")


## Warum man auf diese Ecke gerade nicht setzen kann ("" = geht).
func wett_hindernis(i: int) -> String:
	if zustand == KAMPF:
		return Sprache.t("Der Kampf läuft")
	if zustand != WETTEN:
		return Sprache.t("Nächste Welle wieder")
	if ecke >= 0 and ecke != i:
		return Sprache.t("Du hast auf %s gesetzt") % Sprache.t(ECKEN[ecke])
	if einsatz >= Boerse.GRUBE_MAX:
		return Sprache.t("Mehr nimmt Bajo nicht")
	if bunker.schicht == null or int(bunker.schicht.kristalle) < Boerse.GRUBE_SCHRITT:
		return Sprache.t("Zu wenig Rohkristalle")
	return ""


## Einen Schritt mehr auf diese Ecke setzen.
func setzen(i: int) -> bool:
	if wett_hindernis(i) != "" or not bunker.schicht.kristall_ausgeben(Boerse.GRUBE_SCHRITT):
		return false
	ecke = i
	einsatz += Boerse.GRUBE_SCHRITT
	bunker.hud.ansage(Sprache.t("%d Kristalle auf %s · gewinnt %d") % [einsatz, Sprache.t(ECKEN[i]), Boerse.gewinn(einsatz, chance_von(i))], FARBEN[i])
	return true


## Die Glocke: Der Kampf beginnt (auch ohne Einsatz, zum Zusehen).
func laeuten() -> bool:
	if zustand != WETTEN:
		return false
	sieger = 0 if (wurf_fest if wurf_fest >= 0.0 else los.randf()) < chance else 1
	zustand = KAMPF
	zeit = 0.0
	_hiebe = 0
	for f in _figuren:
		if f.anim:
			f.anim.play("Walk")
	Effekte.klang_bei(bunker, Kleinklang.blech(), global_position + Vector3(0, 2, 0), 0.0, 1.9)
	set_physics_process(true)
	return true


func _physics_process(delta: float) -> void:
	if zustand != KAMPF:
		set_physics_process(false)
		return
	zeit += delta
	var ran := clampf(zeit / 1.2, 0.0, 1.0)
	for i in _figuren.size():
		var f := _figuren[i]
		if is_instance_valid(f):
			f.position.x = lerpf(START, NAH, ran) * (-1.0 if i == 0 else 1.0)
	# Schläge im Wechsel; je näher das Ende, desto öfter trifft der Sieger
	var takt := (Boerse.GRUBE_DAUER - 1.4) / Boerse.GRUBE_HIEBE
	var faellig := int((zeit - 1.2) / takt) + 1 if zeit >= 1.2 else 0
	while _hiebe < mini(faellig, Boerse.GRUBE_HIEBE):
		_hiebe += 1
		var wer := sieger if _hiebe == Boerse.GRUBE_HIEBE or _hiebe % 3 != 0 else 1 - sieger
		_hieb(wer)
	if zeit >= Boerse.GRUBE_DAUER:
		_ende()


func _hieb(wer: int) -> void:
	var f := _figuren[wer] if wer < _figuren.size() else null
	if not is_instance_valid(f):
		return
	if f.anim:
		f.anim.play("Punch", 0.05, 1.3)
		f.anim.queue("Idle_Attack")
	var opfer := _figuren[1 - wer]
	if is_instance_valid(opfer) and opfer.anim and opfer.anim.has_animation("HitReact"):
		opfer.anim.play("HitReact", 0.05, 1.4)
		opfer.anim.queue("Idle_Attack")
	Effekte.klang_bei(bunker, Kleinklang.blech(), global_position + Vector3(0, 1.2, 0), -9.0, 0.45 + 0.1 * (wer as float))


func _ende() -> void:
	zustand = AUS
	set_physics_process(false)
	var verlierer := _figuren[1 - sieger] if _figuren.size() == 2 else null
	if is_instance_valid(verlierer):
		var weg := Vector3(1.0 if sieger == 0 else -1.0, 0.4, 0.0)
		verlierer.kopf_ab(bunker, weg, 1.2)
		verlierer.zerlegen(bunker, weg, 0.8)
		verlierer.queue_free()
	if is_instance_valid(_figuren[sieger]) and _figuren[sieger].anim:
		_figuren[sieger].anim.play("Idle")
	var raus := Boerse.gewinn(einsatz, chance_von(ecke)) if ecke == sieger else 0
	if raus > 0:
		bunker.schicht.kristall_nehmen(raus)
		bunker.hud.ansage(Sprache.t("%s siegt · +%d Kristalle") % [Sprache.t(ECKEN[sieger]), raus], FARBEN[sieger])
	elif einsatz > 0:
		bunker.hud.ansage(Sprache.t("%s siegt · Einsatz verloren") % Sprache.t(ECKEN[sieger]), Color(0.8, 0.5, 0.4))
	einsatz = 0
	ecke = -1
	Effekte.klang_bei(bunker, Kleinklang.blech(), global_position + Vector3(0, 2, 0), 0.0, 1.9)
	_schreiben()
	entschieden.emit(sieger, raus)
	if _nachholen >= 0:
		var t := create_tween()
		t.tween_interval(4.0)   # erst das Ergebnis stehen lassen
		t.tween_callback(aufstellen.bind(_nachholen))
		_nachholen = -1
