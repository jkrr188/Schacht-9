shader_type spatial;
// Schussspur des Zeitrisses: ein dünner Goldfaden, der seiner Kugel in Zeitsprüngen nachkommt. Der Faden (Netz aus Effektwerk.band) ist in
// Stücke geteilt, jedes steht einen Augenblick zu lange in der Luft, versetzt sich ruckweise und verlischt dann.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 farbe : source_color = vec3(1.0, 0.78, 0.25);
uniform float breite = 0.02;     // halbe Breite mit Hof, Meter
uniform float kraft = 4.0;
uniform float leben = 1.0;
uniform float stueck = 0.55;     // Meter je Stück
uniform float versatz = 0.02;    // Meter, die ein Stück beim Nachziehen springt
uniform float zufall = 0.0;

varying float duenn;

float wurf(float x) {
	return fract(sin(x * 91.17 + zufall * 47.3) * 43758.5453);
}

void vertex() {
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 t = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 q = cross(t, normalize(-p));
	float l = length(q);
	q = l > 0.001 ? q / l : vec3(1.0, 0.0, 0.0);
	// ganze Zeitsprünge: Der Faden steht, ruckt, steht
	float sprung = floor((1.0 - leben) * 5.0);
	vec3 weg = vec3(wurf(sprung + 0.3) - 0.5, wurf(sprung + 0.7) - 0.5, 0.0) * versatz * min(sprung, 1.0) * smoothstep(0.0, 0.15, UV2.x);
	float punkt = max(-p.z, 0.02) * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	duenn = clamp(breite / (punkt * 1.8), 0.0, 1.0);
	p += q * (UV.y * 2.0 - 1.0) * max(breite, punkt * 1.8) + weg;
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
	VERTEX = p;
}

void fragment() {
	float d = abs(UV.y * 2.0 - 1.0);
	float nr = floor(UV.x / stueck);
	float ort = fract(UV.x / stueck);
	float ende = 0.25 + 0.75 * wurf(nr);                              // wann dieses Stück aufholt
	float alt = 1.0 - leben;
	float an = 1.0 - smoothstep(ende - 0.03, ende, alt);
	float frisch = exp(-alt * 14.0);
	float lauf = exp(-pow((fract(alt * 2.0 + wurf(nr + 3.0)) - ort) * 5.0, 2.0));   // ein Funke läuft durch jedes Stück
	float luecke = mix(1.0, smoothstep(0.0, 0.06, ort) * smoothstep(1.0, 0.94, ort), smoothstep(0.05, 0.3, alt));
	float k = exp(-pow(d / 0.16, 2.0));
	float h = pow(1.0 - d, 3.0);
	ALBEDO = (mix(farbe, vec3(1.0), 0.45) * k * (0.35 + 1.1 * frisch + lauf * 0.9) + farbe * h * 0.14) * kraft * an * luecke * duenn;
}
