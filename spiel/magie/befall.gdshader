shader_type spatial;
// Überzug des Befalls auf der Waffe (material_overlay, angelegt von magie/befall.gd): Was wächst, steht in befall.gdshaderinc. Er
// breitet sich vom Resonator aus; wuchs sagt, wie weit er ist, an seinem Rand glimmt es. Jedes Netz der Waffe kennt den Ort des
// Resonators und seinen Maßstab im eigenen Raum (instance uniform), darum sitzt das Muster auch auf bewegten Teilen fest.
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;

#include "befall.gdshaderinc"

uniform float wuchs = 0.5;                 // 0 nichts, 1 alles bedeckt
uniform float staerke = 1.0;               // blendet den ganzen Überzug (die Kammer lädt auf)
uniform float weite = 0.5;                 // Meter, die er bei wuchs 1 reicht
uniform float fleck = 0.55;                // Anteil des Musters an der Reihenfolge (0 = glatter Kreis um die Quelle)
uniform float saum = 1.0;                  // Glimmen am Rand
uniform float deckkraft = 1.0;
instance uniform vec3 quelle = vec3(0.0);  // im Raum des Netzes
instance uniform float einheit = 1.0;      // Meter je Einheit des Netzes

varying vec3 ort;
varying vec3 normale;
varying vec3 auge;

void vertex() {
	ort = (VERTEX - quelle) * einheit;
	normale = NORMAL;
	auge = ((inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - quelle) * einheit;
}

void fragment() {
	vec3 n = normalize(normale);
	Befall e = befall(ort, n, normalize(ort - auge));
	float dran = e.ordnung * fleck + clamp(length(ort) / max(weite, 0.001), 0.0, 1.5) * (1.0 - fleck);
	float da = smoothstep(wuchs + 0.012, wuchs - 0.03, dran) * step(0.001, wuchs);
	float rand = smoothstep(wuchs - 0.045, wuchs - 0.005, dran) * da;
	ALBEDO = e.stoff;
	METALLIC = e.metall;
	ROUGHNESS = e.rauheit;
	SPECULAR = 0.6;
	EMISSION = e.licht + pow(farbe, vec3(1.35)) * rand * saum * (0.05 + e.glut) * 0.7 * leuchten;
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * e.normale, 0.0)).xyz);
	ALPHA = clamp(max(e.deckung * da, rand * e.glut * 0.8), 0.0, 1.0) * clamp(staerke, 0.0, 1.0) * deckkraft;
}
