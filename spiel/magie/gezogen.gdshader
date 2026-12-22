shader_type spatial;
// Ein lebender Zombie im Griff des schwarzen Lochs (magie/sogloch.gd): Was dem Loch nah ist, zieht sich zu ihm lang wie Teig und wickelt
// sich herum, der Rest steht noch. Darüber springt die Haut zu schwarzem Glas (befall.gdshaderinc). Augen leuchten weiter.
#include "befall.gdshaderinc"

uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform sampler2D leucht : source_color, filter_nearest_mipmap, hint_default_black;
uniform vec2 abwicklung = vec2(2.9);
uniform vec3 sog_ort = vec3(0.0);
uniform float zug = 0.0;         // 0 … 1
uniform float drall = 0.35;

varying float nah;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 d = w - sog_ort;
	float l = max(length(d), 0.001);
	float hin = 0.34 * zug / ((l + 0.42) * (l + 0.42));      // Meter zum Loch hin, wächst zur Mitte (Gezeitenkraft)
	float rest = max(l - hin, l * 0.12);
	float a = drall * zug / (l + 0.35);
	d.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d.xz;
	w = sog_ort + d / l * rest;
	nah = zug * smoothstep(1.5, 0.35, l);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV * abwicklung;
	Befall e = befall_flach(uv, vec2(0.0), 0.0);
	float da = smoothstep(e.ordnung - 0.05, e.ordnung + 0.02, nah * 1.15);
	ALBEDO = mix(texture(atlas, UV).rgb * (1.0 - 0.5 * nah), e.stoff, da * e.deckung);
	EMISSION = texture(leucht, UV).rgb * 2.6 + e.licht * da * 0.7;
	ROUGHNESS = mix(0.84, e.rauheit, da);
	SPECULAR = 0.4;
}
