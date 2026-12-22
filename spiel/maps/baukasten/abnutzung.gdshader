shader_type spatial;
// Gebrauchsspuren für alles, dessen Farbe der Code oder das Modell vorgibt (Stoffe.metall, Stoffe.farbe, Requisiten aus
// Blender): Rost frisst sich durch Lack und Stahl, Kratzer und Dellen, Staub auf allem, was nach oben schaut, Dreck unten.
// Requisiten rechnen in Modellmetern (welt = false), damit die Spuren mitfahren; Blöcke in Weltmetern.

uniform vec3 grund : source_color = vec3(0.5);
uniform sampler2D normal_bild : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;     // feines Relief der Art
uniform sampler2D arh_bild : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D farbe_bild : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rost_bild : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D schmutz_bild : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 mittel = vec3(0.2);           // mittlere Farbe von farbe_bild (linear)
uniform float muster = 0.5;                // wie stark farbe_bild die Farbe zeichnet
uniform float kachel = 0.8;
uniform float relief = 0.6;
uniform float rauheit = 0.6;
uniform float metall = 0.0;
uniform float glanz = 0.5;
uniform float rost = 0.0;                  // Anteil Rost und blanker Stahl
uniform float kratzer = 0.4;
uniform float staub = 0.35;
uniform float schmutz = 0.4;
uniform bool welt = false;

varying vec3 ort;
varying vec3 flaeche;
varying vec3 flaeche_welt;
varying mat3 drehung;                      // Modell → Welt (im fragment kennt MODEL_MATRIX die Drehung im MultiMesh nicht)

void vertex() {
	vec3 masz = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	ort = welt ? (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz : VERTEX * masz;
	flaeche_welt = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	flaeche = welt ? flaeche_welt : NORMAL;
	drehung = mat3(MODEL_MATRIX[0].xyz / masz.x, MODEL_MATRIX[1].xyz / masz.y, MODEL_MATRIX[2].xyz / masz.z);
}

void fragment() {
	vec3 n = normalize(flaeche);
	vec3 a = abs(n);
	vec3 px = dFdx(ort);
	vec3 py = dFdy(ort);
	bool liegt = a.y > max(a.x, a.z);
	bool quer = a.x > a.z;
	vec3 t = liegt ? vec3(1.0, 0.0, 0.0) : (quer ? vec3(0.0, 0.0, -sign(n.x)) : vec3(sign(n.z), 0.0, 0.0));
	vec3 b = liegt ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	vec2 uv0 = vec2(dot(ort, t), -dot(ort, b));
	vec2 dx = vec2(dot(px, t), -dot(px, b));
	vec2 dy = vec2(dot(py, t), -dot(py, b));
	vec2 uv = uv0 * kachel;

	// Flecken mit fertiger Mip-Stufe lesen (billiger als mit Ableitungen, dasselbe Bild)
	float stufe = 0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 1e-12)) + log2(float(textureSize(schmutz_bild, 0).x));
	vec4 fleck = textureLod(schmutz_bild, uv0 * 0.37 + 0.21, stufe - 1.434);
	vec4 fein = textureLod(schmutz_bild, uv0 * 1.3, stufe + 0.379);
	vec3 arh = textureGrad(arh_bild, uv, dx * kachel, dy * kachel).rgb;
	vec3 nk = textureGrad(normal_bild, uv, dx * kachel, dy * kachel).rgb;
	vec3 bild = textureGrad(farbe_bild, uv, dx * kachel, dy * kachel).rgb;

	vec3 basis = grund * COLOR.rgb;
	vec3 farbe = basis * mix(vec3(1.0), clamp(bild / mittel, 0.0, 2.6), muster);
	farbe *= 0.86 + fleck.r * 0.28;
	float rau = clamp(rauheit * mix(1.0, arh.g / 0.6, 0.45) + (fleck.r - 0.5) * 0.18, 0.05, 1.0);
	float metallisch = metall;

	// Kratzer legen den hellen Grund frei
	float ritz = fein.b * smoothstep(0.35, 0.7, fleck.a) * kratzer;
	farbe = mix(farbe, basis * 1.35 + 0.012, ritz * 0.7);
	rau = mix(rau, rau * 0.75, ritz);

	// Rost: große Blüten aus den Flecken, am Fuß und unter Laufspuren mehr; der Rand der Blüte ist dunkel
	float kante = 0.0;
	if (rost > 0.0) {
		float r = fleck.r * 0.6 + fein.r * 0.4 + fein.g * 0.07 + (arh.g - 0.6) * 0.08;
		float grenze = 0.86 - rost * 0.42;
		float blase = smoothstep(grenze, grenze + 0.07, r);
		kante = smoothstep(grenze - 0.05, grenze, r) * (1.0 - blase);
		farbe *= 1.0 - kante * 0.45;
		if (blase > 0.0) {
			vec3 rostfarbe = textureGrad(rost_bild, uv0 * 0.9, dx * 0.9, dy * 0.9).rgb * vec3(1.25, 0.95, 0.8);
			farbe = mix(farbe, rostfarbe * (0.35 + 0.65 * dot(COLOR.rgb, vec3(0.333))), blase);
		}
		rau = mix(rau, 0.9, blase);
		metallisch *= 1.0 - blase * 0.85;
	}

	// Staub oben, Dreck in den verdeckten Ecken (die Eckfarben tragen die Verdeckung) und als Fahnen
	float oben = smoothstep(0.55, 0.95, normalize(flaeche_welt).y);
	float st = oben * staub * (0.45 + 0.75 * fleck.r);
	farbe = mix(farbe, vec3(0.17, 0.155, 0.13) * dot(COLOR.rgb, vec3(0.333)) + farbe * 0.25, st * 0.6);
	rau = mix(rau, 0.95, st * 0.8);
	float dreck = clamp(fein.g * 0.7 * (1.0 - oben) + smoothstep(0.5, 0.85, fleck.a) * 0.6, 0.0, 1.0) * schmutz;
	farbe *= mix(vec3(1.0), vec3(0.42, 0.37, 0.31), dreck);
	rau = mix(rau, 0.92, dreck * 0.5);
	metallisch *= 1.0 - max(dreck, st) * 0.6;

	vec3 nt = nk * 2.0 - 1.0;
	nt.xy = nt.xy * relief + vec2(kante, -kante) * 0.22;
	nt.z = sqrt(max(1.0 - dot(nt.xy, nt.xy), 0.05));
	vec3 nn = t * nt.x + b * nt.y;
	// Relief quer zur Fläche ziehen (gewölbte Teile) und auf die geglättete Normale setzen
	nn = nn - n * dot(nn, n) + n * nt.z;
	NORMAL = normalize((VIEW_MATRIX * vec4(welt ? nn : drehung * nn, 0.0)).xyz);
	// Kein Umdrehen nach FRONT_FACING: Gespiegelte Teile (linker Arm) und Spiegelungssonden melden dort „hinten“,
	// die Drehung trägt die Spiegelung schon.
	ALBEDO = clamp(farbe, 0.0, 1.0);
	ROUGHNESS = rau;
	METALLIC = metallisch;
	SPECULAR = glanz;
	AO = mix(1.0, arh.r, 0.6);
	AO_LIGHT_AFFECT = 0.2;
}
