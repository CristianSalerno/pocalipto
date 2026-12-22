shader_type spatial;
// Ampollas de los infectados radiactivos: finas y brillantes en el centro, turbias en el borde.
varying vec3 lugar;

void vertex() {
	lugar = VERTEX;
}

void fragment() {
	float frente = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float nube = 0.5 + 0.5 * sin(lugar.x * 95.0 + sin(lugar.y * 120.0) * 1.7) * sin(lugar.z * 88.0 + lugar.y * 60.0);
	float pulso = 0.82 + 0.18 * sin(TIME * 2.3 + MODEL_MATRIX[3].x + MODEL_MATRIX[3].z);
	ALBEDO = mix(vec3(0.13, 0.17, 0.05), vec3(0.30, 0.50, 0.08), frente);
	EMISSION = vec3(0.30, 0.85, 0.08) * pow(frente, 3.0) * (0.25 + 0.75 * nube) * 0.8 * pulso;
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
}
