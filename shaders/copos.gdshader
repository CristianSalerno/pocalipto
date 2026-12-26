shader_type particles;
// COPOS DE NIEVE: caen despacio, se mecen y el viento los lleva. Se borran bajo techo y en el suelo.
uniform sampler2D techos : filter_nearest;
uniform vec2 tam_mapa;
uniform sampler2D cobijos : filter_nearest, repeat_enable;  // dónde hay techo y hasta qué altura (scripts/3d/cobijos.gd)
uniform vec3 caja = vec3(16.0, 6.5, 16.0);
uniform vec3 viento = vec3(0.5, 0.0, 0.2);
uniform float piso = 0.0;

float azar(uint n) {
	n = (n << 13u) ^ n;
	n = n * (n * n * 15731u + 789221u) + 1376312589u;
	return float(n & 0x7fffffffu) / float(0x7fffffff);
}

bool bajo_techo(vec3 p) {
	vec2 c = floor(p.xz);
	if (p.y < texture(cobijos, (c + 0.5) / 128.0).r) return true;
	if (c.x < 0.0 || c.y < 0.0 || c.x >= tam_mapa.x || c.y >= tam_mapa.y || p.y > 3.2) return false;
	return texture(techos, (c + 0.5) / tam_mapa).r > 0.5;
}

void start() {
	uint s = INDEX * 7919u + NUMBER * 104729u + RANDOM_SEED;
	vec3 desvio = (vec3(azar(s), azar(s + 1u), azar(s + 2u)) * 2.0 - 1.0) * caja;
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = EMISSION_TRANSFORM[3].xyz + desvio - viento * 1.4;
	CUSTOM = vec4(azar(s + 3u), azar(s + 4u), 0.0, 0.0);  // tamaño y cuándo se mece
	VELOCITY = vec3(viento.x, -1.1 - CUSTOM.x * 1.1, viento.z);
	COLOR = vec4(1.0, 1.0, 1.0, 0.0);
	if (bajo_techo(TRANSFORM[3].xyz) || TRANSFORM[3].y < piso - 2.0) ACTIVE = false;
}

void process() {
	CUSTOM.z += DELTA;
	float t = CUSTOM.z;
	float f = CUSTOM.y * 6.283;
	float r = 0.35 + length(viento) * 0.12;
	VELOCITY = vec3(viento.x + sin(t * 1.9 + f) * r, -1.1 - CUSTOM.x * 1.1, viento.z + cos(t * 1.5 + f * 2.0) * r);
	COLOR.a = smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(LIFETIME - 0.6, LIFETIME, t));
	float tam = 0.45 + CUSTOM.x * CUSTOM.x * 0.9;
	TRANSFORM[0].xyz = vec3(tam, 0.0, 0.0);
	TRANSFORM[1].xyz = vec3(0.0, tam, 0.0);
	TRANSFORM[2].xyz = vec3(0.0, 0.0, tam);
	if (TRANSFORM[3].y < piso - 2.5 || bajo_techo(TRANSFORM[3].xyz)) ACTIVE = false;
}
