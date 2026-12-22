shader_type spatial;
// Nachbild des Echos: Staub und Asche halten die Form eines Körpers (oder der Waffe) noch einen Moment in der Luft, dann weht der Schall
// sie weg. Feiner Dunst mit einzelnen Körnern darin, von den Lampen beleuchtet, am Umriss dichter: wie eine lange belichtete Aufnahme, nicht
// wie ein Hologramm.
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled, specular_disabled;

#include "koerner.gdshaderinc"

uniform vec3 farbe : source_color = vec3(0.66, 0.65, 0.64);
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float gross = 0.009;     // Korn in Metern
uniform float dichte = 0.5;
uniform float leben = 1.0;       // 1 steht, 0 verweht
uniform vec3 wind = vec3(0.0);   // Meter, die es am Ende verweht (Welt)
uniform float einheit = 1.0;     // Meter je Einheit des Netzes (Körner wandern mit der Waffe); 0: Körner stehen in der Welt
uniform float zittern = 0.0;     // 1: flirrt (Schuss)

varying vec3 ort;
varying vec3 stelle;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ort = einheit > 0.0 ? VERTEX * einheit : w;
	stelle = w;
	float fort = (1.0 - leben) * (1.0 - leben);
	if (fort > 0.0) {
		vec3 r = textureLod(rauschen, w.xz * 0.35 + w.y * 0.21, 0.0).rgb - 0.45;
		w += wind * fort * (0.5 + 0.9 * clamp(r.x + 0.5, 0.0, 1.0)) + r * fort * 0.5 * length(wind);
	}
	w += sin(TIME * vec3(71.0, 83.0, 67.0) + w * 40.0) * 0.004 * zittern;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	float g = korngroesse(gross, -VERTEX.z, PROJECTION_MATRIX[1][1], VIEWPORT_SIZE.y);
	float rand = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 zug = vec3(ort.x + ort.z * 0.7, ort.y, ort.z - ort.x * 0.4) / max(gross, 0.0001) * 0.009;   // Schwaden wachsen mit dem Korn
	float wolke = texture(rauschen, zug.xy * vec2(0.75, 0.42) + (1.0 - leben) * vec2(0.10, -0.06)).r;
	float faser = texture(rauschen, zug.zy * vec2(2.6, 0.7) + 0.4).g;
	float da = smoothstep(0.0, 0.5, leben - (1.0 - leben) * wolke * 1.1);
	float huelle = 0.22 + 1.0 * rand * rand;
	vec3 los;
	float korn = koerner(ort, g, dichte * (0.10 + 0.55 * wolke * wolke) * huelle * da, los);
	float dunst = dichte * huelle * da * smoothstep(0.22, 0.95, wolke * 0.65 + faser * 0.55) * 1.7;
	ALPHA = clamp(max(korn * (0.5 + 0.5 * los.z), dunst), 0.0, 1.0) * smoothstep(0.05, 0.3, -VERTEX.z);
	ALBEDO = farbe * mix(0.62, 0.45 + 0.75 * los.y, korn);
	NORMAL = normalize(NORMAL + (los - 0.5) * 1.2 * korn);
	ROUGHNESS = 1.0;
	BACKLIGHT = vec3(0.35);      // Staub im Gegenlicht glänzt auf
}
