class_name Werkstoffe
extends RefCounted
## Gemeinsame Werkstoffe für alles, was man in der Hand sieht: Handschuhe und Ärmel (Haende), die Ausbauteile (Endbild), Aufsätze,
## Granaten und Nahkampftafeln. Gerechnete Oberflächen aus blender/waffenstoffe.py (gebürsteter Stahl, abgeplatzter Einbrennlack,
## Rautengummi, Köpergewebe) und fotografiertes Nussbaumholz, je Art Farbe, Relief und Glanz. Die Bilder sind grau, die Farbe kommt aus dem
## Stoff (albedo_color). Lokal triplanar, damit Kästen ohne UV-Netz sauber gekachelt sind. Je Art, Farbe und Dichte ein geteilter Stoff.

const ORDNER := "res://assets/waffen/stoffe/"
const ARTEN := ["stahl", "gummi", "anzug", "platte", "holz"]
const GLANZ := {"stahl": 0.62, "platte": 0.62, "gummi": 0.82, "anzug": 0.92, "holz": 0.56}   ## mittlere Rauheit der Bilder
const RELIEF := {"stahl": 0.5, "platte": 0.8, "gummi": 1.0, "anzug": 0.9, "holz": 0.7}
const GROB := {"stahl": 0.45, "platte": 0.4, "gummi": 0.6, "anzug": 0.55, "holz": 0.35}     ## Kacheln je bestellter Dichte

static var _stoffe: Dictionary = {}    ## Schlüssel → StandardMaterial3D


static func bild(art: String, was: String) -> Texture2D:
	return load(ORDNER + "%s_%s.webp" % [art, was])


## Stoff einer Art in einer Farbe. dichte = Kacheln je Einheit des Netzes (Hände: Meter vor der Skalierung).
static func stoff(art: String, farbe: Color, dichte: float, rauheit := -1.0, metall := -1.0) -> StandardMaterial3D:
	var schluessel := "%s#%s#%s#%s#%s" % [art, farbe, dichte, rauheit, metall]
	if _stoffe.has(schluessel):
		return _stoffe[schluessel]
	var s := StandardMaterial3D.new()
	s.albedo_texture = bild(art, "farbe")
	s.albedo_color = farbe
	s.normal_enabled = true
	s.normal_texture = bild(art, "normal")
	s.normal_scale = RELIEF[art]
	s.roughness_texture = bild(art, "rau")
	s.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	match art:
		"gummi":
			s.roughness = 0.85
			s.metallic_specular = 0.35
		"anzug":
			s.roughness = 0.95
			s.metallic_specular = 0.2
		"holz":
			s.roughness = 0.6    # geöltes, abgegriffenes Holz
			s.metallic_specular = 0.45
		_:
			s.roughness = 0.5
			s.metallic = 0.6
	if rauheit >= 0.0:
		s.roughness = rauheit
	if metall >= 0.0:
		s.metallic = metall
	s.roughness = minf(s.roughness / float(GLANZ[art]), 1.3)   # die Bilder streuen um ihren Mittelwert
	s.uv1_triplanar = true
	s.uv1_triplanar_sharpness = 6.0
	s.uv1_scale = Vector3.ONE * dichte * float(GROB[art])
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_stoffe[schluessel] = s
	return s
