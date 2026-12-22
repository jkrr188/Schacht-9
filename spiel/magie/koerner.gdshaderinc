// Staub und Asche als einzelne Körner im Raum: koerner() sagt für einen Ort, ob dort ein Korn schwebt. Die Größe folgt der Entfernung in
// Stufen, damit ferne Körner nicht kleiner als ein Bildpunkt werden und flimmern. Eingebunden von nachbild, asche und klangfigur.

vec3 _wuerfel(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float korngroesse(float gross, float abstand, float projektion, float hoehe) {   // projektion: PROJECTION_MATRIX[1][1]
	float punkt = max(abstand, 0.02) * 2.0 / (abs(projektion) * hoehe);
	return gross * exp2(ceil(max(log2(punkt * 1.5 / gross), 0.0)));
}

// 1, wo ein Korn ist. ort in Metern, dichte 0…1; los: eigener Zufall des Korns
float koerner(vec3 ort, float gross, float dichte, out vec3 los) {
	vec3 p = mat3(vec3(0.80, 0.36, -0.48), vec3(-0.60, 0.48, -0.64), vec3(0.0, 0.80, 0.60)) * ort / gross;   // schräg, sonst sieht man das Raster
	vec3 zelle = floor(p);
	los = _wuerfel(zelle);
	vec3 d = fract(p) - 0.5 - (los - 0.5) * 0.35;
	return step(los.x, dichte) * step(dot(d, d), 0.24);
}
