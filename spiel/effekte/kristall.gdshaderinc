// Das Material Kristall, gemeinsam für Spitzen, Drusen, Scherben und Statuen (kristall.gdshader, kristallwuchs.gdshader,
// kristallbruch.gdshader): dunkles, tiefes Glas. Der Blick wird an jeder Fläche gebrochen; je nach Winkel trifft er hinten auf eine
// Facette, die das Licht zurückwirft (helles Feuer), oder ins Dunkle. Sprünge und Einschlüsse liegen in zwei Tiefen und wandern
// gegeneinander, vom Fuß her steigt Glut auf.

uniform vec3 farbe : source_color = vec3(0.3, 1.0, 0.45);
uniform sampler2D risse : filter_linear_mipmap, repeat_enable;
uniform float glut = 1.0;        // Licht aus dem Inneren
uniform float dunkel = 0.03;     // Grundton des Glases (Anteil der Farbe); heller wirkt es unter der Kopflampe wie Plastik
uniform float dichte = 2.2;      // Wiederholungen der Sprünge je Meter
uniform float puls = 0.0;        // 0…1: Licht steigt in Wellen auf
uniform float stoss = 0.0;       // kurzes Aufblitzen
uniform float leben = 1.0;       // Scherben verglühen
uniform float truebe = 0.0;      // 0…1: wird milchig, die Glut erlischt

struct Kristall {
	vec3 stoff;
	vec3 licht;
	float rauheit;
	float sprung;      // Muster der Sprünge, zum Zerbrechen
};

float _kristall_spruenge(vec3 p, vec3 n) {
	vec3 a = abs(n);
	vec2 uv = a.y > a.x && a.y > a.z ? p.xz : (a.x > a.z ? p.zy : p.xy);
	return texture(risse, uv).r;
}

// ort: Meter im Kristall, n: Fläche, blick: vom Auge zur Fläche (beide im Raum des Kristalls), hoehe 0 Fuß … 1 Spitze, zufall je Teil
Kristall kristall(vec3 ort, vec3 n, vec3 blick, float hoehe, float zufall) {
	Kristall k;
	float c = clamp(-dot(n, blick), 0.0, 1.0);
	float fern = pow(1.0 - c, 3.0);
	vec3 r = refract(blick, n, 0.65);
	float r1 = _kristall_spruenge((ort + r * 0.03) * dichte + zufall * 3.1, n);
	float r2 = _kristall_spruenge((ort + r * 0.11) * dichte * 0.55 + zufall * 7.7, n);
	// was der gebrochene Blick hinten trifft: wenige Winkel blitzen, die meisten bleiben dunkel
	vec3 flaeche = floor(n * 3.0 + 0.5);
	float eigen = fract(sin(dot(flaeche, vec3(12.99, 78.23, 37.72)) + zufall * 91.7) * 43758.5453);
	float feuer = pow(abs(sin(dot(r, vec3(3.1, 4.7, 3.9)) * 1.7 + eigen * TAU)), 5.0);
	float feuer2 = pow(abs(sin(dot(r, vec3(-5.3, 3.3, 4.1)) * 1.9 + eigen * 17.0)), 14.0);
	float welle = mix(1.0, 0.35 + 1.5 * pow(0.5 + 0.5 * sin((hoehe * 1.2 - TIME * 0.8 + zufall) * TAU), 3.0), puls);
	float innen = (0.06 + 0.94 * pow(1.0 - hoehe, 2.4)) * welle;
	vec3 satt = pow(farbe, vec3(1.45)) * min(1.0, 0.55 / dot(farbe, vec3(0.3, 0.59, 0.11)));
	vec3 hell = mix(farbe, vec3(1.0), 0.55);
	k.sprung = r1;
	k.stoff = farbe * dunkel * (0.25 + 0.6 * zufall) + vec3(0.006);
	k.rauheit = 0.055 + 0.05 * r2;   // glatt: Lampen spiegeln sich als scharfer Glanz, nicht als grauer Schleier
	// satt und dunkel halten: Helles Grün bleicht der Tonwert-Abgleich zu Mint aus. Weiß wird nur, was scharf aufblitzt
	vec3 licht = satt * (innen * (0.16 + 0.42 * r2) + feuer * (0.04 + 0.26 * innen) + r1 * (0.05 + 0.50 * innen) + fern * 0.13)
		+ hell * (feuer2 * (0.05 + 0.30 * innen) + r1 * r1 * innen * 0.16 + fern * fern * 0.10);
	k.licht = licht * glut * leben * (1.0 - truebe * 0.92) + (satt * (0.25 + feuer * 0.6) + hell * r1 * 1.1) * stoss;
	// trüb: verwittert zu milchigem, rissigem Gips
	k.stoff = mix(k.stoff, mix(vec3(0.30, 0.34, 0.31), vec3(0.05, 0.07, 0.06), smoothstep(0.25, 0.8, max(r1, r2))), truebe * 0.85);
	k.rauheit = mix(k.rauheit, 0.75, truebe);
	return k;
}
