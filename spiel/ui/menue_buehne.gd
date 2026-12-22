class_name MenueBuehne
extends Node3D
## 3D-Bühne hinter dem Hauptmenü: ein Stück Bunkergang mit nassem Boden, Schalbeton über genieteten Stahlpaneelen,
## Deckenträgern, Rohren, einer Lichtfuge unter der Decke, einer Leitlinie am Boden und einem Schott am Ende. Ein Blockmann steht unter einer Hängelampe, Nebel macht die Lichtkegel sichtbar. Beim Öffnen springt
## der Strom an (Lampen nacheinander, wie im Bunker), danach flackert die Lampe ab und zu.
## Gebaut mit Bau, Stoffe und Beleuchtung aus maps/baukasten, aber ohne Kollision und Navigationsnetz.
## Läuft nur im Menü (eigene Welt im SubViewport); im Spiel kostet sie nichts.

const LAENGE := 30.0                       ## Gang von z = 8 bis z = -22
const LINKS := -5.0
const RECHTS := 3.2
const HOEHE := 4.0
const KAMERA_ORT := Vector3(-0.85, 1.55, 6.0)
const KAMERA_ZIEL := Vector3(-1.75, 1.35, -1.0)
const FUGE := Color(1.0, 0.6, 0.26)         ## Lichtfuge unter der Decke
const LINIE := Color(0.95, 0.72, 0.18)      ## Leitlinie am Boden, wie im Bunker
const FUGE_Y := 2.55                        ## Höhe der Lichtfuge (unter Rohren und Kabelpritsche)

var bau: Bau
var licht: Beleuchtung
var kamera: Camera3D
var kegel: SpotLight3D                     ## Hängelampe über dem Blockmann (flackert im Menü)
const KEGEL_KRAFT := 9.0
var figur: Blockfigur
var sorte := ""


func _init(zufall: RandomNumberGenerator) -> void:
	bau = Bau.new(self)
	licht = Beleuchtung.new(bau)
	licht.generator = KAMERA_ORT
	add_child(licht)
	_umgebung()
	_gang()
	_lampen()
	_fuge_und_linie()
	_einrichtung()
	kamera = Camera3D.new()
	kamera.fov = 38.0
	kamera.position = KAMERA_ORT
	add_child(kamera)
	sorte = ZombieKoerper.zufall(zufall)
	figur = ZombieKoerper.laden(self, sorte)
	figur.rotation.y = 0.15


func _ready() -> void:
	kamera.look_at(KAMERA_ZIEL)


## Strom an: Lampen springen nacheinander von vorn nach hinten an (Beleuchtung.strom_an).
func strom_an() -> void:
	licht.strom_an()


func _umgebung() -> void:
	var u := Environment.new()
	u.background_mode = Environment.BG_COLOR
	u.background_color = Color(0.004, 0.005, 0.006)
	u.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	u.ambient_light_color = Color(0.3, 0.36, 0.45)
	u.ambient_light_energy = 0.12
	u.tonemap_mode = Environment.TONE_MAPPER_AGX
	u.tonemap_exposure = 1.05
	u.ssr_enabled = true
	u.ssr_max_steps = 64
	u.ssr_fade_in = 0.1
	u.ssr_fade_out = 2.5
	u.ssr_depth_tolerance = 0.3
	u.ssao_enabled = true
	u.glow_enabled = true
	u.glow_intensity = 0.7
	u.glow_bloom = 0.06
	u.glow_hdr_threshold = 1.1
	u.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	Grafik.farbstimmung(u)
	u.volumetric_fog_enabled = true
	u.volumetric_fog_density = 0.035
	u.volumetric_fog_albedo = Color(0.75, 0.8, 0.85)
	u.volumetric_fog_anisotropy = 0.45
	u.volumetric_fog_length = 32.0
	u.volumetric_fog_ambient_inject = 0.1
	# Tiefennebel: hinten verschwindet der Gang im Dunkeln (auch im Kompatibilitäts-Renderer)
	u.fog_enabled = true
	u.fog_light_color = Color(0.02, 0.022, 0.026)
	u.fog_density = 0.02
	u.fog_sky_affect = 0.0
	var welt := WorldEnvironment.new()
	welt.environment = u
	add_child(welt)


func _gang() -> void:
	var mitte_z := 8.0 - LAENGE * 0.5
	var breite := RECHTS - LINKS
	var mitte_x := (LINKS + RECHTS) * 0.5
	var wand := Stoffe.schalbeton(Color(0.34, 0.34, 0.32))
	bau.block(Vector3(mitte_x, -0.1, mitte_z), Vector3(breite, 0.2, LAENGE), Stoffe.nasser_boden(), false)
	bau.block(Vector3(mitte_x, HOEHE + 0.1, mitte_z), Vector3(breite, 0.2, LAENGE), Stoffe.beton(Color(0.2, 0.2, 0.2)), false)
	for x in [LINKS - 0.1, RECHTS + 0.1]:
		bau.block(Vector3(x, HOEHE * 0.5, mitte_z), Vector3(0.2, HOEHE, LAENGE), wand, false)
		# Sockel aus genieteten Stahlpaneelen und eine dünne Kante darüber
		var innen: float = signf(mitte_x - x) * 0.02
		bau.block(Vector3(x + innen, 0.6, mitte_z), Vector3(0.22, 1.2, LAENGE), Stoffe.paneel(Color(0.17, 0.2, 0.18), 1.2), false, 0.0, false)
		bau.block(Vector3(x + innen * 2.0, 1.22, mitte_z), Vector3(0.22, 0.04, LAENGE), Stoffe.metall(Color(0.3, 0.3, 0.3), 0.5), false, 0.0, false)
	bau.block(Vector3(mitte_x, HOEHE * 0.5, 8.1), Vector3(breite, HOEHE, 0.2), wand, false)
	# Rückwand mit Schott
	var ende := 8.0 - LAENGE
	bau.block(Vector3(mitte_x, HOEHE * 0.5, ende - 0.1), Vector3(breite, HOEHE, 0.2), wand, false)
	var tuer_x := -1.2
	bau.block(Vector3(tuer_x, 1.35, ende + 0.06), Vector3(2.4, 2.7, 0.12), Stoffe.metall(Color(0.22, 0.23, 0.22), 0.5), false)
	for seite in [-1.0, 1.0]:
		bau.block(Vector3(tuer_x + seite * 1.35, 1.45, ende + 0.12), Vector3(0.3, 2.9, 0.2), Stoffe.warnstreifen(), false)
	bau.block(Vector3(tuer_x, 2.95, ende + 0.12), Vector3(3.0, 0.3, 0.2), Stoffe.warnstreifen(), false)
	bau.zylinder(Vector3(tuer_x + 0.7, 1.35, ende + 0.2), 0.28, 0.08, Stoffe.metall(Color(0.35, 0.33, 0.3), 0.4), Vector3.BACK)
	# Deckenträger alle drei Meter
	var z := 6.0
	while z > ende + 1.0:
		bau.block(Vector3(mitte_x, HOEHE - 0.18, z), Vector3(breite, 0.36, 0.3), Stoffe.metall(Color(0.16, 0.16, 0.16), 0.55), false)
		for x in [LINKS + 0.15, RECHTS - 0.15]:
			bau.block(Vector3(x, HOEHE * 0.5, z), Vector3(0.3, HOEHE, 0.3), Stoffe.metall(Color(0.16, 0.16, 0.16), 0.55), false)
		z -= 3.0
	# Rohre an der rechten Wand, Kabelpritsche links
	for r in [[3.45, 0.13], [3.15, 0.09], [2.85, 0.06]]:
		bau.zylinder(Vector3(RECHTS - 0.45, r[0], mitte_z), r[1], LAENGE, Stoffe.metall(Color(0.28, 0.26, 0.22), 0.5, 0.8), Vector3.BACK, false, 14)
	bau.block(Vector3(LINKS + 0.5, 3.35, mitte_z), Vector3(0.5, 0.05, LAENGE), Stoffe.gitter(), false, 0.0, false)
	bau.zylinder(Vector3(LINKS + 0.4, 3.42, mitte_z), 0.03, LAENGE, Stoffe.dunkel(), Vector3.BACK, false, 6)
	bau.zylinder(Vector3(LINKS + 0.55, 3.41, mitte_z), 0.025, LAENGE, Stoffe.farbe(Color(0.5, 0.12, 0.08)), Vector3.BACK, false, 6)


## Lichtfuge an beiden Wänden (wie in den Hallen des Bunkers, am Netz: geht mit dem Strom an) und eine
## nachleuchtende Leitlinie am Boden zum Schott.
func _fuge_und_linie() -> void:
	var mitte_z := 8.0 - LAENGE * 0.5
	var leuchte := Stoffe.leucht(FUGE, 2.0)
	var fassung := Stoffe.dunkel()
	for x in [LINKS + 0.04, RECHTS - 0.04]:
		var innen: float = signf(x - (LINKS + RECHTS) * 0.5) * 0.02
		bau.block(Vector3(x, FUGE_Y, mitte_z), Vector3(0.06, 0.07, LAENGE), leuchte, false, 0.0, false)
		bau.block(Vector3(x + innen, FUGE_Y + 0.075, mitte_z), Vector3(0.12, 0.08, LAENGE), fassung, false, 0.0, false)
	var linie := Stoffe.leucht(LINIE, 0.7)
	bau.block(Vector3(1.7, 0.006, mitte_z - 1.0), Vector3(0.1, 0.012, LAENGE - 2.0), linie, false, 0.0, false)
	var fuell := OmniLight3D.new()
	fuell.light_color = FUGE
	fuell.light_energy = 0.5
	fuell.omni_range = 12.0
	fuell.omni_attenuation = 0.8
	fuell.light_specular = 0.2
	fuell.light_volumetric_fog_energy = 0.0
	fuell.position = Vector3(-1.0, 2.6, -4.0)
	add_child(fuell)
	licht.am_netz(fuell, leuchte)


func _lampen() -> void:
	kegel = licht.haengelampe(Vector3(0.1, 3.7, 1.0), true, false, KEGEL_KRAFT, 44.0)
	licht.neonroehre(Vector3(-1.0, HOEHE - 0.4, -6.0), false, false, false, true, Beleuchtung.WEISS, 1.6, 9.0)
	licht.neonroehre(Vector3(-1.0, HOEHE - 0.4, -13.0), false, false, true, true, Beleuchtung.WEISS, 1.4, 9.0)
	licht.notlampe(Vector3(-1.2, 3.35, 8.0 - LAENGE + 0.1), Vector3.BACK, true, 4.0)
	licht.notlampe(Vector3(LINKS + 0.05, 2.3, -4.0), Vector3.RIGHT, false, 1.2)
	# kaltes Kantenlicht von hinten oben, damit sich der Blockmann vom Grund löst
	var kante := OmniLight3D.new()
	kante.light_color = Color(0.55, 0.7, 1.0)
	kante.light_energy = 1.4
	kante.omni_range = 4.0
	kante.light_volumetric_fog_energy = 0.0
	kante.position = Vector3(1.2, 2.5, -1.8)
	add_child(kante)
	# schwaches warmes Fülllicht von vorn, damit das Gesicht nicht im Schatten der Lampe absäuft
	var fuell := OmniLight3D.new()
	fuell.light_color = Beleuchtung.WARM
	fuell.light_energy = 0.7
	fuell.omni_range = 5.0
	fuell.light_volumetric_fog_energy = 0.0
	fuell.position = Vector3(-0.6, 1.7, 2.6)
	add_child(fuell)


func _einrichtung() -> void:
	var fabrik := "res://assets/fabrik/"
	# aufgeräumt wie der Bunker: statt loser Kisten ein Spind an der Wand
	var spind := Stoffe.paneel(Color(0.22, 0.25, 0.24), 0.9)
	bau.block(Vector3(RECHTS - 0.32, 0.95, -2.2), Vector3(0.6, 1.9, 0.9), spind, false)
	bau.block(Vector3(RECHTS - 0.62, 1.4, -2.2), Vector3(0.02, 0.5, 0.06), Stoffe.metall(Color(0.5, 0.48, 0.42), 0.4), false, 0.0, false)
	bau.modell(fabrik + "machine.glb", Vector3(-4.0, 0, -9.0), 90.0, 1.2, false)
	bau.modell(fabrik + "structure-tall.glb", Vector3(2.4, 0, -11.0), 0.0, 1.0, false)
	bau.modell(fabrik + "warning-orange.glb", Vector3(-0.2, 0, -16.0), 0.0, 1.0, false)
