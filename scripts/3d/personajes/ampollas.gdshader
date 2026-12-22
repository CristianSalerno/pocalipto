shader_type spatial;
// Racimos de ampollas de los infectados radiactivos: cada bolita tiene su color y su brillo; el borde es turbio y carnoso.
// COLOR.r = cuánto brilla, COLOR.g = qué tan amarilla, COLOR.b = relleno de carne
varying vec3 lugar;

void vertex() {
	lugar = VERTEX;
}

void fragment() {
	float frente = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float nube = 0.5 + 0.5 * sin(lugar.x * 95.0 + sin(lugar.y * 120.0) * 1.7) * sin(lugar.z * 88.0 + lugar.y * 60.0);
	float pulso = 0.82 + 0.18 * sin(TIME * 2.3 + MODEL_MATRIX[3].x + MODEL_MATRIX[3].z + COLOR.g * 5.0);
	vec3 pus = mix(vec3(0.20, 0.42, 0.06), vec3(0.50, 0.48, 0.12), COLOR.g);
	vec3 luz = mix(vec3(0.20, 0.80, 0.07), vec3(0.55, 0.75, 0.06), COLOR.g);
	vec3 borde = vec3(0.15, 0.09, 0.05);
	ALBEDO = mix(mix(borde, pus, smoothstep(0.1, 0.8, frente)), vec3(0.16, 0.06, 0.04), COLOR.b);
	EMISSION = luz * pow(frente, 2.5) * (0.12 + 1.1 * COLOR.r) * (0.5 + 0.5 * nube) * pulso * (1.0 - COLOR.b);
	ROUGHNESS = 0.2;
	SPECULAR = 0.6;
}
