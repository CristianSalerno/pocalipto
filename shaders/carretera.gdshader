shader_type spatial;
// CARRETERA DEL CAMPO: asfalto agrietado con bordes rotos (por ahí asoma la grava del suelo),
// parches más oscuros, tierra que invade por los lados y rayas gastadas.
// UV.x = metros desde el centro (con signo), UV.y = metros a lo largo.

uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float medio = 3.5;  // medio ancho de la carretera

varying vec3 pos_mundo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// De lejos se levanta un pelo, para que no parpadee con el suelo de abajo
	VERTEX.y += distance(pos_mundo, CAMERA_POSITION_WORLD) * 0.0005;
	vec3 t = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	TANGENT = t;
	BINORMAL = cross(NORMAL, t);
}

void fragment() {
	vec2 uv = pos_mundo.xz;
	float lado = abs(UV.x);
	float n_fino = texture(ruido, uv * 0.11).r;
	float n_medio = texture(ruido, uv * 0.023 + vec2(0.2, 0.6)).r;
	float n_grande = texture(ruido, uv * 0.0071 + vec2(0.5, 0.1)).r;
	// Borde roto: en algunos tramos el asfalto se comió más de un metro
	float fin = medio - 0.1 - n_fino * 0.55 - smoothstep(0.52, 0.72, n_medio) * 1.1;
	if (lado > fin) {
		discard;
	}
	vec3 c = texture(color, uv * 0.3).rgb;
	vec3 r = texture(relieve, uv * 0.3).rgb;
	// Parches de arreglo (más oscuros y lisos) y desgaste general
	float parche = smoothstep(0.6, 0.63, texture(ruido, uv * 0.031 + vec2(0.7, 0.3)).r);
	c = mix(c, c * 0.6, parche * 0.85);
	c *= mix(0.82, 1.12, n_grande);
	// Tierra y polvo que entran por los lados
	float sucio = smoothstep(fin - 1.3, fin, lado) * (0.35 + n_fino * 0.65);
	c = mix(c, vec3(0.2, 0.165, 0.12), sucio * 0.75);
	// Pintura: raya del medio a trozos y líneas de los bordes, las dos comidas por el tiempo
	float gasto = smoothstep(0.4, 0.62, texture(ruido, uv * 0.39).r) * (1.0 - parche);
	float raya = step(lado, 0.075) * step(fract(UV.y / 7.0), 3.0 / 7.0);
	float linea = step(abs(lado - (medio - 0.55)), 0.055);
	c = mix(c, vec3(0.62, 0.53, 0.26), raya * gasto * 0.9);
	c = mix(c, vec3(0.6, 0.6, 0.57), linea * gasto * 0.55);
	ALBEDO = c;
	ROUGHNESS = mix(r.b, 0.75, parche * 0.5);
	NORMAL_MAP = vec3(r.rg, 1.0);
	NORMAL_MAP_DEPTH = 1.0 - parche * 0.6;
}
