extends RefCounted
## Die sechs Schacht-Artefakte. Ein gemeinsames Material, ein indiziertes Netz je Variante.
const STOFF := preload("res://waffen/reliquiar.gdshader")
const EISEN := Color("414a52")
const SCHWARZ := Color("181c23")
const SILBER := Color("9ba9ac")
const GOLD := Color("ce9852")
const LEDER := Color("542e26")
const PALETTEN := {
	"Vesper IX": ["752035","ff263f"],
	"Null Kelvin": ["a6bfc7","43eaff"],
	"Entgleisung": ["be6426","ff9c26"],
	"Sender 03:12": ["536755","68ffc3"],
	"Titanenherz": ["902f1d","ff5925"],
	"Erbsünde": ["c88c3e","ffe184"]
}
static var speicher := {}
var flaeche := SurfaceTool.new()
var lack: Color
var licht: Color
var zwei: bool


static func netz(titel: String, stufe: int) -> ArrayMesh:
	var key := titel + str(stufe)
	if not speicher.has(key):
		var bau := new()
		speicher[key] = bau._formen(titel,stufe)
	return speicher[key]


static func modell(titel: String, stufe: int) -> Node3D:
	var root := Node3D.new()
	root.name = titel.replace(":", "_")
	var teil := MeshInstance3D.new()
	teil.mesh = netz(titel,stufe)
	root.add_child(teil)
	return root


func _formen(titel: String, stufe: int) -> ArrayMesh:
	lack = Color(PALETTEN[titel][0])
	licht = Color(PALETTEN[titel][1])
	zwei = stufe >= 2
	flaeche.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := ShaderMaterial.new()
	material.shader = STOFF
	flaeche.set_material(material)
	match titel:
		"Vesper IX": _vesper()
		"Null Kelvin": _frost()
		"Entgleisung": _zug()
		"Sender 03:12": _funk()
		"Titanenherz": _titan()
		"Erbsünde": _sunde()
	flaeche.index()
	var mesh := flaeche.commit()
	mesh.resource_name = titel + (" II" if zwei else " I")
	return mesh


func _dreieck(a: Vector3,b: Vector3,c: Vector3,farbe: Color) -> void:
	flaeche.set_normal((b-a).cross(c-a).normalized())
	flaeche.set_color(farbe.srgb_to_linear())
	flaeche.set_uv(Vector2(0.18 if farbe == LEDER or farbe == SCHWARZ else 0.76, (2.6 if zwei else 1.65) if farbe == licht else 0.0))
	flaeche.add_vertex(a)
	flaeche.add_vertex(c)
	flaeche.add_vertex(b)


# Querschnitte mit angeschrägten Kanten, alternativ gedrehte runde oder facettierte Körper.
func _form(a: Vector3,b: Vector3,h: float,w: float,farbe: Color,n := 0,ende := 1.0) -> void:
	var achse := (b-a).normalized()
	var quer := Vector3.BACK if absf(achse.z)<0.95 else Vector3.RIGHT
	var oben := quer.cross(achse).normalized()
	quer = achse.cross(oben)
	var ecken := [Vector2(1,0.72),Vector2(0.72,1),Vector2(-0.72,1),Vector2(-1,0.72),
		Vector2(-1,-0.72),Vector2(-0.72,-1),Vector2(0.72,-1),Vector2(1,-0.72)]
	var anzahl := 8 if n == 0 else n
	var ring := PackedVector3Array()
	for i in anzahl:
		var v: Vector2 = ecken[i] if n == 0 else Vector2.from_angle(i*TAU/n)
		ring.append(oben*v.x*h + quer*v.y*w)
	for i in anzahl:
		var u := ring[i]
		var v := ring[(i+1)%anzahl]
		var f := farbe.lightened(0.12) if n==0 and i%2==0 and farbe!=licht else farbe
		_dreieck(a,a+v,a+u,farbe)
		_dreieck(b,b+u*ende,b+v*ende,farbe)
		_dreieck(a+u,a+v,b+v*ende,f)
		_dreieck(a+u,b+v*ende,b+u*ende,f)


func _block(x: float,y: float,l: float,h: float,w: float,f: Color,z := 0.0) -> void:
	_form(Vector3(x-l/2,y,z),Vector3(x+l/2,y,z),h/2,w/2,f)


func _ring(x: float,y: float,l: float,r: float,f: Color,z := 0.0) -> void:
	_form(Vector3(x-l/2,y,z),Vector3(x+l/2,y,z),r,r,f,16)


func _medaillon(x: float,y: float,z: float,r: float,f: Color) -> void:
	for s: float in [-1,1]:
		var p := Vector3(x,y,z*s)
		for i in 5:
			var farbe: Color = [SCHWARZ,f,licht,SCHWARZ,f][i]
			var radius: float = r*[1.0,0.88,0.73,0.61,0.24][i]
			_form(p,p+Vector3.BACK*s*0.016,radius,radius,farbe,16)
			p.z += s*0.015
		for i in (12 if zwei else 6):
			var t := i*TAU/(12 if zwei else 6)
			_block(x+r*0.47*cos(t),y+r*0.47*sin(t),0.018,0.018,0.015,licht,p.z-0.012*s)


func _bogen(x: float,y: float,z: float,r: float,f: Color) -> void:
	for i in 14:
		var a := Vector2.from_angle(i*TAU/14)*r
		var b := Vector2.from_angle((i+1)*TAU/14)*r
		_form(Vector3(x+a.x,y+a.y,z),Vector3(x+b.x,y+b.y,z),0.016,0.016,f,6)


func _basis(lang: float,versatz: float,f: Color) -> void:
	var a := Vector3(0,0.03,0)
	var b := Vector3(versatz,-lang,0)
	_form(a,b,0.177,0.135,SCHWARZ)
	for i in 9:
		var p := a.lerp(b,0.22+0.08*i)
		_form(p,p+(b-a)*0.064,0.186,0.142,f)
	_form(b,b+(b-a)*0.075,0.201,0.15,EISEN)
	_form(Vector3(0,-0.36,0),Vector3(0.41,-0.29,0),0.026,0.055,EISEN)
	_form(Vector3(0.41,-0.29,0),Vector3(0.51,0,0),0.027,0.055,EISEN)


# Eine eingelassene Plakette mit dem jeweiligen Kammerzeichen, aus der Ich-Perspektive sichtbar.
func _plakette(x: float, y: float, r: float, nr: int) -> void:
	_ring(x,y,0.06,r,EISEN)
	_ring(x-0.032,y,0.014,r*0.86,GOLD)
	_ring(x-0.041,y,0.009,r*0.73,SCHWARZ)
	for i in nr:
		var winkel := TAU*i/nr
		var vec := Vector3(0,cos(winkel),sin(winkel))
		var p := Vector3(x-0.05,y,0)
		_form(p+vec*0.021,p+vec*r*0.64,0.008,0.009,licht,5)
	if zwei:
		_ring(x-0.053,y,0.01,0.019,licht)


func _draht(x1: float,x2: float,y: float,z: float,tiefe: float,f: Color) -> void:
	for s: float in [-1,1]:
		var p := Vector3(x1,y,z*s)
		for i in range(1,11):
			var t := i*0.1
			var q := Vector3(lerpf(x1,x2,t),y-tiefe*sin(PI*t),(z+0.052*sin(PI*t))*s)
			_form(p,q,0.014,0.014,f,6)
			p = q


func _marken(x: float,y: float,vorn: float) -> void:
	for s: float in [-1,1]:
		_block(x,y-0.06,0.138,0.12,0.048,SCHWARZ,0.086*s)
		_block(x-0.07,y-0.029,0.012,0.025,0.025,licht,0.086*s)
	_block(vorn,y-0.076,0.055,0.12,0.035,EISEN)
	_block(vorn,y-0.014,0.046,0.028,0.027,licht)


func _vesper() -> void:
	_basis(0.96,-0.29,LEDER)
	_block(0.38,0.123,1.58,0.431,0.325,SCHWARZ)
	_ring(1.19,0.221,0.343,0.132,GOLD)
	_block(0.34,0.339,1.55,0.062,0.335,GOLD)
	for s: float in [-1,1]:
		_block(0.39,0.146,1.56,0.27,0.042,lack,0.159*s)
		for i in 6:
			var x := 0.32+i*0.128
			var p := Vector3(x,0.04,0.187*s)
			_form(p,p+Vector3(0.09,0.2,0),0.022,0.014,GOLD)
			_form(p,p+Vector3(-0.052,0.118,0),0.012,0.012,licht)
		_bogen(-0.16,0.11,0.196*s,0.212,GOLD)
		if zwei:
			_bogen(-0.16,0.11,0.206*s,0.246,licht)
			for i in 5:
				_form(Vector3(0.47+i*0.127,0,0.14*s),Vector3(0.62+i*0.127,-0.18,0.13*s),0.049,0.04,GOLD,5,0.08)
	_medaillon(-0.16,0.11,0.167,0.173,GOLD)
	_plakette(-0.401,0.15,0.134,4)
	_draht(-0.33,0.38,0.008,0.155,0.161,GOLD)
	_marken(-0.29,0.475,1.06)


func _frost() -> void:
	_basis(0.82,-0.15,SCHWARZ)
	_form(Vector3(-1.51,-0.12,0),Vector3(-0.19,0.15,0),0.31,0.17,lack,0,0.61)
	_block(-1.5,-0.12,0.14,0.7,0.36,SCHWARZ)
	_block(0.36,0.106,1.35,0.47,0.4,EISEN)
	_ring(1.96,0.214,2.21,0.124,SILBER)
	_ring(1.8,-0.065,1.84,0.098,licht)
	_block(1.46,-0.071,0.94,0.27,0.416,SCHWARZ)
	for i in 9:
		_block(1.08+i*0.092,-0.064,0.05,0.29,0.433,lack)
	for s: float in [-1,1]:
		_block(0.42,0.104,1.09,0.395,0.045,lack,0.196*s)
		_block(0.4,0.122,0.86,0.141,0.03,SCHWARZ,0.221*s)
		for i in 9:
			_block(0.07+0.084*i,0.12,0.051,0.088,0.025,licht,0.239*s)
		for i in 7:
			var p := Vector3(1.93+i*0.137,0.131,0.11*s)
			_form(p,p+Vector3(0.16,-0.21,0.102*s),0.081,0.046,lack)
			if zwei:
				_form(p,p+Vector3(0.23,-0.38,0.148*s),0.083,0.068,licht,5,0.06)
	for x in [1.01,1.88,2.77,2.96]:
		_ring(x,0.214,0.073,0.158,SCHWARZ)
	_plakette(-0.299,0.194,0.13,6)
	for i in 6:
		_block(-0.65-i*0.133,0.043-i*0.026,0.05,0.33,0.369,EISEN)
	_draht(0.11,0.944,0.035,0.205,0.132,EISEN)
	_marken(-0.21,0.524,2.91)


func _zug() -> void:
	_basis(0.75,-0.16,LEDER)
	_block(0.25,0.146,1.45,0.58,0.51,EISEN)
	_ring(1.52,0.14,1.35,0.138,licht)
	for s: float in [-1,1]:
		for y in [-0.124,0.406]:
			_form(Vector3(0.57,y,0.19*s),Vector3(2.12,y,0.15*s),0.071,0.07,lack)
		for i in 7:
			var p := Vector3(0.73+i*0.181,-0.122,0.21*s)
			_form(p,p+Vector3(0.157,0.524,0),0.047,0.044,SCHWARZ)
			if zwei:
				_form(p,p+Vector3(-0.144,0.524,0),0.023,0.028,licht)
		_block(-0.13,0.461,0.72,0.136,0.114,lack,s*0.223)
	_medaillon(0.112,0.087,0.246,0.329,lack)
	for i in 4:
		_ring(1.03+i*0.288,0.14,0.054,0.218,SILBER)
	_block(-0.17,0.531,0.21,0.197,0.258,EISEN)
	_block(1.91,0.518,0.09,0.264,0.12,EISEN)
	_plakette(-0.47,0.156,0.201,3)
	_draht(-0.27,0.802,0.015,0.25,0.31,LEDER)
	_draht(-0.27,0.802,0.015,0.258,0.35,GOLD)
	_marken(-0.17,0.736,1.91)


func _funk() -> void:
	_basis(0.89,-0.162,SCHWARZ)
	for y in [-0.16,0.23]:
		_form(Vector3(-1.48,y-0.119,0),Vector3(0,y,0),0.06,0.074,lack)
	_block(-1.472,-0.099,0.12,0.638,0.27,LEDER)
	_block(0.492,0.14,1.79,0.44,0.372,lack)
	_block(0.66,-0.62,0.28,1.065,0.235,EISEN)
	for i in 4:
		_block(0.66,-0.62-0.139*i,0.302,0.045,0.258,SCHWARZ)
	_ring(1.777,0.177,0.896,0.146,EISEN)
	for i in 8:
		_ring(1.4+0.09*i,0.177,0.042,0.166,SCHWARZ if i%3 else licht)
	for s: float in [-1,1]:
		_block(0.49,0.14,1.46,0.277,0.04,SCHWARZ,s*0.19)
		for i in 19:
			_block(0.291+i*0.052,0.14,0.023,0.041+0.18*absf(sin(i*0.66)*cos(i*0.28)),0.019,licht,s*0.213)
		if zwei:
			for i in 5:
				var p := Vector3(0.81+i*0.11,0.05,0.225*s)
				_form(p,p+Vector3(0.046,0.259,0),0.045,0.045,GOLD,10)
	_medaillon(-0.072,0.15,0.191,0.179,SILBER)
	_plakette(-0.389,0.125,0.16,8)
	_draht(-1.398,-0.36,0.12,0.064,0.244,SCHWARZ)
	_draht(-1.398,-0.36,0.12,0.058,0.19,GOLD)
	_marken(-0.28,0.502,1.93)


func _titan() -> void:
	_basis(0.753,-0.176,SCHWARZ)
	_block(0.327,0.11,1.49,0.566,0.509,SCHWARZ)
	_ring(1.61,0.14,1.61,0.187,EISEN)
	for i in 8:
		_ring(0.959+i*0.17,0.14,0.129,0.269,GOLD if i%2 else lack)
		_ring(1.03+i*0.17,0.14,0.026,0.244,licht)
	for s: float in [-1,1]:
		_block(0.248,0.119,1.17,0.542,0.074,lack,s*0.254)
		for y in [-0.134,0.425]:
			_form(Vector3(0.33,y,0.306*s),Vector3(2.19,y,0.19*s),0.053,0.051,EISEN,8)
		if zwei:
			for i in 4:
				var p := Vector3(1.16+i*0.265,-0.229,0.238*s)
				_form(p,p+Vector3(0.12,0.66,0),0.051,0.044,lack)
				_form(p,p+Vector3(0.113,0.58,0.04*s),0.018,0.019,licht)
	_medaillon(0.236,0.103,0.283,0.336,GOLD)
	_block(-0.17,0.434,0.292,0.18,0.252,lack)
	_block(2.12,0.446,0.09,0.152,0.087,EISEN)
	_plakette(-0.406,0.108,0.22,5)
	_draht(-0.29,1.14,0.15,0.275,0.38,SCHWARZ)
	_draht(-0.29,1.14,0.15,0.293,0.417,GOLD)
	_marken(-0.168,0.628,2.12)


func _sunde() -> void:
	_basis(0.903,-0.267,LEDER)
	_block(0.204,0.039,1.253,0.449,0.321,SCHWARZ)
	_ring(1.114,-0.064,1.451,0.096,licht)
	for s: float in [-1,1]:
		for i in 8:
			var p := Vector3(0.12+i*0.178,0.174-0.017*i,0.16*s)
			_form(p,p+Vector3(0.225,-0.384+0.022*i,0.044*s),0.11,0.044,lack if i%2 else GOLD,5,0.25)
			_form(p,p+Vector3(0.34,0.093-0.01*i,0.04*s),0.067,0.055,SILBER if zwei else GOLD,5,0.04)
			if zwei:
				_form(p,p+Vector3(0.254,-0.485,0.062*s),0.045,0.038,licht,5,0.01)
		_bogen(-0.112,0.031,0.19*s,0.271,GOLD)
	_medaillon(-0.112,0.031,0.164,0.232,GOLD)
	_block(-0.198,0.278,0.21,0.102,0.21,GOLD)
	_block(1.426,0.166,0.071,0.29,0.071,GOLD)
	_plakette(-0.414,0.042,0.151,9)
	_draht(-0.27,0.8,0.084,0.181,0.317,GOLD)
	_marken(-0.2,0.44,1.426)
