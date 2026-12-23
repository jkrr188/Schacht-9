class_name Halterungen
extends RefCounted
## Wo an jeder Waffe welcher Aufsatz sitzt und welche Aufsätze überhaupt passen.
## Gilt überall gleich: Werkbank im Bunker, Waffeneditor im Hauptmenü und Karten im Run-Modus (über Aufsaetze.passt).
##
## Alle Orte stehen in den Einheiten des Waffenmodells (assets/waffen/*.glb): x zeigt den Lauf entlang nach vorn,
## y nach oben, z zur Seite (negativ = linke Seite, die man in der Hand und im Editor sieht).
## Ein Teil des Modells (Magazin, Schaft, Abzug) verschwindet, wenn ein Aufsatz es ersetzt: „teil“ ist ein Rechteck
## in der Seitenansicht (x, y), und jedes Einzelteil des Modells, dessen Mitte darin liegt, wird ausgeblendet.
## Optiken sitzen so weit vorn, dass sie beim Zielen nicht das halbe Bild füllen (Abstand zum Auge: visier_abstand).
## Neue Waffe: Einzelteile des Modells mit tests/teile.gd ausgeben und hier eintragen – ohne Eintrag passt kein Aufsatz.

const ALLE_AUFSAETZE := ["rotpunkt", "holo", "zielfernrohr", "schalldaempfer", "langer_lauf", "kurzlauf", "praezisionslauf",
	"schwerer_lauf", "griff", "laser", "magazin_gross", "trommel", "schnellwechsel", "gurt", "klappschaft", "praezisionsschaft",
	"schnellabzug", "feinabzug", "prisma", "muendungsbremse", "zweibein", "doppelmagazin", "patronenschaft", "salvenabzug"]

## Magazin-Arten: kasten = Stangenmagazin unter der Waffe (wird ersetzt), griff = steckt im Pistolengriff (Verlängerung unten),
## rohr = Röhrenmagazin unter dem Lauf (Verlängerung vorn). Patronenhalter („seite“) für Waffen ohne Wechselmagazin.
const WAFFEN := {
	"dienstpistole": {
		"passt": ["rotpunkt", "schalldaempfer", "langer_lauf", "praezisionslauf", "laser", "magazin_gross", "schnellwechsel",
			"schnellabzug", "feinabzug", "muendungsbremse", "salvenabzug"],
		"optik": Vector2(0.412, 0.355),
		"lauf": Vector2(1.089, 0.231), "lauf_dicke": 1.1,
		"unterlauf": Vector2(0.69, -0.005),
		"magazin": {"art": "griff", "ort": Vector2(-0.206, -0.843), "winkel": -6.0, "tiefe": 0.4, "dicke": 0.22},
		"abzug": {"ort": Vector2(0.218, -0.079), "hoehe": 0.21, "teil": Rect2(0.169, -0.29, 0.1, 0.18)},
	},
	"wachpistole": {
		"passt": ["rotpunkt", "schalldaempfer", "langer_lauf", "praezisionslauf", "laser", "magazin_gross", "schnellwechsel",
			"schnellabzug", "feinabzug", "muendungsbremse", "salvenabzug"],
		"optik": Vector2(0.412, 0.368),
		"lauf": Vector2(1.362, 0.221), "lauf_dicke": 1.1,
		"unterlauf": Vector2(0.72, -0.005),
		"magazin": {"art": "griff", "ort": Vector2(-0.206, -0.843), "winkel": -4.0, "tiefe": 0.4, "dicke": 0.2},
		"abzug": {"ort": Vector2(0.218, -0.079), "hoehe": 0.21, "teil": Rect2(0.169, -0.29, 0.1, 0.18)},
	},
	"schnellfeuerpistole": {
		"passt": ["rotpunkt", "holo", "schalldaempfer", "langer_lauf", "praezisionslauf", "griff", "laser", "magazin_gross",
			"schnellwechsel", "klappschaft", "schnellabzug", "feinabzug", "prisma", "muendungsbremse", "patronenschaft", "salvenabzug"],
		"optik": Vector2(0.65, 0.386),
		"lauf": Vector2(1.565, 0.222), "lauf_dicke": 1.1,
		"unterlauf": Vector2(1.11, -0.06),
		"magazin": {"art": "griff", "ort": Vector2(-0.206, -0.843), "winkel": -8.0, "tiefe": 0.4, "dicke": 0.2},
		"schaft": {"ort": Vector2(-0.26, 0.127), "laenge": 1.34},
		"abzug": {"ort": Vector2(0.218, -0.079), "hoehe": 0.21, "teil": Rect2(0.169, -0.29, 0.1, 0.18)},
	},
	"revolver": {
		"passt": ["rotpunkt", "zielfernrohr", "langer_lauf", "praezisionslauf", "schwerer_lauf", "laser", "schnellwechsel",
			"feinabzug", "prisma", "muendungsbremse"],
		"optik": Vector2(0.91, 0.411),
		"lauf": Vector2(1.715, 0.236), "lauf_dicke": 1.0,
		"unterlauf": Vector2(1.16, 0.015),
		"seite": Vector3(1.1, 0.25, -0.138), "seite_art": "streifen",
		"abzug": {"ort": Vector2(0.218, -0.079), "hoehe": 0.21, "teil": Rect2(0.169, -0.29, 0.1, 0.18)},
	},
	"pumpgun": {
		"passt": ["rotpunkt", "holo", "kurzlauf", "langer_lauf", "praezisionslauf", "laser", "magazin_gross", "schnellwechsel",
			"klappschaft", "praezisionsschaft", "schnellabzug", "feinabzug", "prisma", "muendungsbremse", "zweibein", "patronenschaft"],
		"optik": Vector2(0.722, 0.338),
		"lauf": Vector2(3.065, 0.214), "lauf_dicke": 1.4,
		"unterlauf": Vector2(1.55, -0.125),
		"magazin": {"art": "rohr", "ort": Vector2(2.84, 0.0), "radius": 0.08, "bis_lauf": 0.22},
		"seite": Vector3(0.6, 0.1, -0.212), "seite_art": "schrot",
		"schaft": {"ort": Vector2(-0.26, 0.127), "laenge": 1.34, "teil": Rect2(-1.75, -0.42, 1.36, 0.89)},
		"abzug": {"ort": Vector2(0.218, -0.079), "hoehe": 0.21, "teil": Rect2(0.169, -0.29, 0.1, 0.18)},
	},
	"doppelflinte": {
		"passt": ["langer_lauf", "praezisionslauf", "laser", "schnellwechsel"],
		"lauf": Vector2(2.535, 0.19), "laeufe": [-0.133, 0.133], "lauf_dicke": 1.7,
		"unterlauf": Vector2(1.32, -0.082),
		"seite": Vector3(1.3, 0.19, -0.261), "seite_art": "schrot",
	},
	"maschinenpistole": {
		"passt": ["rotpunkt", "holo", "schalldaempfer", "langer_lauf", "kurzlauf", "praezisionslauf", "schwerer_lauf", "griff",
			"laser", "magazin_gross", "trommel", "schnellwechsel", "klappschaft", "praezisionsschaft", "schnellabzug", "feinabzug", "prisma", "muendungsbremse", "zweibein", "doppelmagazin", "patronenschaft", "salvenabzug"],
		"optik": Vector2(0.794, 0.377),
		"lauf": Vector2(2.225, 0.177), "lauf_dicke": 1.0,
		"unterlauf": Vector2(1.43, -0.042),
		"magazin": {"art": "kasten", "ort": Vector2(0.661, -0.099), "winkel": 0.0, "kruemmung": 0.0, "laenge": 0.98,
			"tiefe": 0.3, "dicke": 0.231, "teil": Rect2(0.495, -1.23, 0.65, 1.035)},
		"schaft": {"ort": Vector2(-0.26, 0.127), "laenge": 1.34, "teil": Rect2(-1.75, -0.42, 1.36, 0.89)},
		"abzug": {"ort": Vector2(0.218, -0.079), "hoehe": 0.21, "teil": Rect2(0.169, -0.29, 0.1, 0.18)},
	},
	"sturmgewehr": {
		"passt": ALLE_AUFSAETZE,
		"optik": Vector2(0.911, 0.408),
		"lauf": Vector2(2.945, 0.158), "lauf_dicke": 1.0,
		"unterlauf": Vector2(1.52, -0.035),
		"magazin": {"art": "kasten", "ort": Vector2(0.661, -0.099), "winkel": 8.0, "kruemmung": 32.0, "laenge": 1.05,
			"tiefe": 0.3, "dicke": 0.231, "teil": Rect2(0.495, -1.23, 0.65, 1.035)},
		"schaft": {"ort": Vector2(-0.26, 0.127), "laenge": 1.34, "teil": Rect2(-1.75, -0.42, 1.36, 0.89)},
		"abzug": {"ort": Vector2(0.218, -0.079), "hoehe": 0.21, "teil": Rect2(0.169, -0.29, 0.1, 0.18)},
	},
}

static var _ohne_cache := {}           ## Schlüssel → ArrayMesh ohne die ersetzten Teile


static func hat(kennung: String) -> bool:
	return WAFFEN.has(kennung)


## Passt der Aufsatz an diese Waffe?
static func passt_an(kennung: String, id: String) -> bool:
	return WAFFEN.has(kennung) and (WAFFEN[kennung].passt as Array).has(id)


## Kennungen aller Waffen, an die der Aufsatz passt (Reihenfolge wie im Arsenal).
static func waffen_fuer(id: String) -> Array[String]:
	var aus: Array[String] = []
	for kennung: String in Arsenal.ALLE:
		if passt_an(kennung, id):
			aus.append(kennung)
	return aus


## Befestigungspunkt eines Aufsatzes (Modelleinheiten, z = Seite). Für Läufe ein Punkt je Lauf.
static func orte(kennung: String, id: String) -> Array[Vector3]:
	var aus: Array[Vector3] = []
	if not WAFFEN.has(kennung):
		return aus
	var h: Dictionary = WAFFEN[kennung]
	var platz := Aufsaetze.platz_von(id)
	match platz:
		"optik", "unterlauf":
			var p: Vector2 = h.get(platz, Vector2.ZERO)
			aus.append(Vector3(p.x, p.y, 0.0))
		"lauf":
			var p: Vector2 = h.lauf
			for z: float in h.get("laeufe", [0.0]):
				aus.append(Vector3(p.x, p.y, z))
		"magazin":
			var art := magazin_art(kennung, id)
			if art == "halter":
				aus.append(h.seite)
			elif h.has("magazin"):
				var p: Vector2 = h.magazin.ort
				aus.append(Vector3(p.x, p.y, 0.0))
		"schaft", "abzug":
			if h.has(platz):
				var p: Vector2 = h[platz].ort
				aus.append(Vector3(p.x, p.y, 0.0))
	return aus


## Wie ein Magazin-Aufsatz an dieser Waffe aussieht: kasten, griff, rohr oder halter (Patronenhalter an der Seite).
static func magazin_art(kennung: String, id: String) -> String:
	if not WAFFEN.has(kennung):
		return ""
	var h: Dictionary = WAFFEN[kennung]
	if id == "schnellwechsel" and (not h.has("magazin") or h.magazin.art == "rohr"):
		return "halter"
	return h.magazin.art if h.has("magazin") else ""


## Form des Aufsatzes an dieser Waffe in Metern (für Aufsaetze.modell); s = Skala des Modells in der Hand.
static func form(kennung: String, id: String, s: float) -> Dictionary:
	if not WAFFEN.has(kennung):
		return {}
	var h: Dictionary = WAFFEN[kennung]
	match Aufsaetze.platz_von(id):
		"lauf":
			return {"dicke": float(h.get("lauf_dicke", 1.0))}
		"magazin":
			var art := magazin_art(kennung, id)
			if art == "halter":
				return {"art": "halter", "schrot": h.get("seite_art", "schrot") == "schrot"}
			var m: Dictionary = h.magazin
			match art:
				"kasten":
					return {"art": "kasten", "laenge": float(m.laenge) * s, "tiefe": float(m.tiefe) * s, "dicke": float(m.dicke) * s,
						"winkel": float(m.winkel), "kruemmung": float(m.kruemmung)}
				"griff":
					return {"art": "griff", "tiefe": float(m.tiefe) * s, "dicke": float(m.dicke) * s, "winkel": float(m.winkel)}
				"rohr":
					return {"art": "rohr", "radius": float(m.radius) * s, "bis_lauf": float(m.bis_lauf) * s}
		"schaft":
			if h.has("schaft"):
				return {"laenge": float(h.schaft.laenge) * s, "griff": bool(h.schaft.get("griff", false))}
		"abzug":
			if h.has("abzug"):
				return {"groesse": float(h.abzug.hoehe) * s / 0.022}
	return {}


## Teile des Modells, die die Aufsätze ersetzen (Rechtecke der Seitenansicht).
static func verdeckt(kennung: String, liste: Array) -> Array[Rect2]:
	var aus: Array[Rect2] = []
	if not WAFFEN.has(kennung):
		return aus
	var h: Dictionary = WAFFEN[kennung]
	for id: String in liste:
		var platz := Aufsaetze.platz_von(id)
		if platz == "magazin" and magazin_art(kennung, id) == "kasten" and h.magazin.has("teil"):
			aus.append(h.magazin.teil)
		elif platz in ["schaft", "abzug"] and h.has(platz) and h[platz].has("teil"):
			aus.append(h[platz].teil)
	return aus


## Das Netz ohne die Einzelteile, deren Mitte in einem der Rechtecke liegt (Ergebnis wird gemerkt).
## Einzelteile = zusammenhängende Dreiecke; Ecken an derselben Stelle gelten als verbunden (Nähte der Textur).
static func ohne_teile(netz: Mesh, rechtecke: Array[Rect2]) -> Mesh:
	if rechtecke.is_empty() or netz == null:
		return netz
	return _teile_waehlen(netz, rechtecke, false)


## Nur die Einzelteile, deren Mitte in einem der Rechtecke liegt (z. B. das Magazin allein, zum Herausziehen).
static func nur_teile(netz: Mesh, rechtecke: Array[Rect2]) -> Mesh:
	return _teile_waehlen(netz, rechtecke, true)


static func _teile_waehlen(netz: Mesh, rechtecke: Array[Rect2], nur: bool) -> Mesh:
	var schluessel := "%d|%s|%s" % [netz.get_instance_id(), str(rechtecke), nur]
	if _ohne_cache.has(schluessel):
		return _ohne_cache[schluessel]
	var neu := ArrayMesh.new()
	for f in netz.get_surface_count():
		var arrays := netz.surface_get_arrays(f)
		var punkte: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index := PackedInt32Array(range(punkte.size())) if arrays[Mesh.ARRAY_INDEX] == null else arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
		var zerlegt := _einzelteile(punkte, index)
		var wurzeln: PackedInt32Array = zerlegt.wurzeln
		var weg := {}
		for wurzel: int in zerlegt.teile:
			var mitte := (zerlegt.teile[wurzel] as AABB).get_center()
			for r in rechtecke:
				if r.has_point(Vector2(mitte.x, mitte.y)):
					weg[wurzel] = true
		var bleibt := PackedInt32Array()
		for i in range(0, index.size(), 3):
			if weg.has(wurzeln[index[i]]) == nur:
				bleibt.append_array([index[i], index[i + 1], index[i + 2]])
		arrays[Mesh.ARRAY_INDEX] = bleibt
		# Abstände zu den Kanten (Waffenoptik.kanten) mitnehmen
		neu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Waffenoptik.EIGENE if arrays[Mesh.ARRAY_CUSTOM0] != null else 0)
		neu.surface_set_material(f, netz.surface_get_material(f))
	# Viele Lackwechsel im Editor dürfen nicht unbegrenzt Teilnetze festhalten.
	if _ohne_cache.size() >= 48:
		_ohne_cache.erase(_ohne_cache.keys()[0])
	_ohne_cache[schluessel] = neu
	return neu


## Zusammenhängende Teile: {"wurzeln": Wurzel je Ecke, "teile": Wurzel → Umriss}.
static func _einzelteile(punkte: PackedVector3Array, index: PackedInt32Array) -> Dictionary:
	var ort := {}
	var eltern := PackedInt32Array()
	eltern.resize(punkte.size())
	for i in punkte.size():
		var k := punkte[i].snapped(Vector3.ONE * 0.0001)
		if ort.has(k):
			eltern[i] = ort[k]
		else:
			ort[k] = i
			eltern[i] = i
	for i in range(0, index.size(), 3):
		for j in [1, 2]:
			var a := _wurzel(eltern, index[i])
			var b := _wurzel(eltern, index[i + j])
			if a != b:
				eltern[b] = a
	var wurzeln := PackedInt32Array()
	wurzeln.resize(punkte.size())
	for i in punkte.size():
		wurzeln[i] = _wurzel(eltern, i)
	var teile := {}
	for i in index.size():
		var w := wurzeln[index[i]]
		var p := punkte[index[i]]
		teile[w] = AABB(p, Vector3.ZERO) if not teile.has(w) else (teile[w] as AABB).expand(p)
	return {"wurzeln": wurzeln, "teile": teile}


static func _wurzel(eltern: PackedInt32Array, i: int) -> int:
	while eltern[i] != i:
		eltern[i] = eltern[eltern[i]]
		i = eltern[i]
	return i


## Ort eines Platzes am Modell (Modelleinheiten), z. B. für die Marken im Waffeneditor. Vector3.INF = kein Platz.
static func platz_ort(kennung: String, platz: String) -> Vector3:
	if not WAFFEN.has(kennung):
		return Vector3.INF
	var h: Dictionary = WAFFEN[kennung]
	match platz:
		"optik", "lauf", "unterlauf":
			if h.has(platz):
				var p: Vector2 = h[platz]
				return Vector3(p.x, p.y, 0.0)
		"magazin":
			if h.has("magazin"):
				var m: Dictionary = h.magazin
				var p: Vector2 = m.ort
				# Mitte des Magazins statt Schacht oben (Pistolen: Griffboden)
				var tief := float(m.get("laenge", 0.0)) * 0.45
				return Vector3(p.x + sin(deg_to_rad(float(m.get("winkel", 0.0)))) * tief, p.y - tief, 0.0)
			if h.has("seite"):
				return h.seite
		"schaft", "abzug":
			if h.has(platz):
				var p: Vector2 = h[platz].ort
				return Vector3(p.x - (0.6 if platz == "schaft" else 0.0), p.y - (0.1 if platz == "abzug" else 0.0), 0.0)
	return Vector3.INF
