shader_type spatial;
// SUELO DEL CAMPO: mezcla ocho texturas (pasto, pasto seco, tierra, suelo de bosque, arena,
// secarral, grava y roca) según lo que diga cada vértice (scripts/3d/relieve.gd).
// - Los bordes entre capas se rompen con ruido, para que no se vean líneas rectas.
// - La roca aparece sola donde el suelo es empinado.
// - Solo se leen las texturas de las capas que hay en ese punto (normalmente dos o tres).
// En las texturas de relieve, rojo y verde son el mapa de normales y azul es la aspereza.

uniform sampler2DArray capas_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray capas_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float escalas[8];
uniform float fuerza_relieve = 1.1;

varying vec3 pos_mundo;
varying vec3 normal_mundo;
varying vec4 mezcla_a;  // pasto seco, tierra, bosque, arena
varying vec4 mezcla_b;  // secarral, grava, humedad

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = NORMAL;
	mezcla_a = COLOR;
	mezcla_b = CUSTOM0;
	// Las texturas van "pegadas al mundo" (mirando desde arriba): la tangente es el eje X
	vec3 t = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	TANGENT = t;
	BINORMAL = cross(NORMAL, t);
}

void capa(int i, float peso, vec2 uv, vec2 dx, vec2 dy, inout vec3 color, inout vec3 relieve) {
	if (peso < 0.004) {
		return;
	}
	float e = escalas[i];
	vec3 donde = vec3(uv * e, float(i));
	vec3 c = textureGrad(capas_color, donde, dx * e, dy * e).rgb;
	vec3 r = textureGrad(capas_relieve, donde, dx * e, dy * e).rgb;
	color = mix(color, c, peso);
	relieve = mix(relieve, r, peso);
}

float borde(float peso, float n) {
	return smoothstep(0.3, 0.7, peso + n);
}

void fragment() {
	vec2 uv = pos_mundo.xz;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float n_fino = texture(ruido, uv * 0.047).r;
	float n_grande = texture(ruido, uv * 0.0063 + vec2(0.37, 0.11)).r;
	float n = (n_fino - 0.5) * 0.75;

	float e0 = escalas[0];
	vec3 color = textureGrad(capas_color, vec3(uv * e0, 0.0), dx * e0, dy * e0).rgb;
	vec3 relieve = textureGrad(capas_relieve, vec3(uv * e0, 0.0), dx * e0, dy * e0).rgb;
	capa(1, borde(mezcla_a.r, n), uv, dx, dy, color, relieve);
	capa(3, borde(mezcla_a.b, n), uv, dx, dy, color, relieve);
	capa(5, borde(mezcla_b.r, n), uv, dx, dy, color, relieve);
	capa(4, borde(mezcla_a.a, n), uv, dx, dy, color, relieve);
	capa(2, borde(mezcla_a.g, n), uv, dx, dy, color, relieve);
	capa(6, borde(mezcla_b.g, n * 0.6), uv, dx, dy, color, relieve);
	float pendiente = 1.0 - normalize(normal_mundo).y;
	capa(7, smoothstep(0.07, 0.15, pendiente + (n_fino - 0.5) * 0.05), uv, dx, dy, color, relieve);

	// Manchas grandes (zonas más claras y más oscuras) y tinte según la humedad: seco = amarillento
	color *= mix(0.88, 1.1, n_grande);
	color *= mix(vec3(1.06, 1.0, 0.86), vec3(0.88, 1.02, 0.86), mezcla_b.b);
	ALBEDO = color;
	ROUGHNESS = relieve.b;
	NORMAL_MAP = vec3(relieve.rg, 1.0);
	NORMAL_MAP_DEPTH = fuerza_relieve;
}
