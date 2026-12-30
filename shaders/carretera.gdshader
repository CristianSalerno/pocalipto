shader_type spatial;
render_mode alpha_to_coverage;  // borde suave con el MSAA, sin dejar de ser opaca (el reflejo del mojado lo necesita)
// CARRETERA DEL CAMPO: asfalto agrietado con bordes rotos (por ahí asoma la grava del suelo),
// parches más oscuros, tierra que invade por los lados y rayas gastadas.
// UV.x = metros desde el centro (con signo), UV.y = metros a lo largo.

global uniform float noche;
#include "res://shaders/nieve.gdshaderinc"
#include "res://shaders/lluvia_mundo.gdshaderinc"
uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float mojado = 0.0;  // lluvia (0..1)
uniform float medio = 3.5;  // medio ancho de la carretera
uniform float comido = 1.0;  // cuánto se rompe el borde por tramos (0 = nada)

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
	// Borde roto: en algunos tramos el asfalto se comió más de un metro
	float n_grano = texture(ruido, uv * 2.1).r;
	float fin = medio + 0.15 - n_fino * 0.55 - smoothstep(0.5, 0.7, n_medio) * 1.4 * comido + (n_grano - 0.5) * 0.28;
	fin += smoothstep(7.0, 2.5, UV2.y) * 1.1;              // en los cruces la esquina se abre
	fin = min(fin, (UV2.x - 0.4 - n_fino * 2.6) * 2.2);    // donde se corta, se deshace en punta
	float bache = smoothstep(0.71, 0.74, n_fino * 0.7 + texture(ruido, uv * 0.47 + vec2(0.3, 0.8)).r * 0.3) * smoothstep(1.2, 2.2, lado);
	// Metros que faltan para el borde (negativo = ya es tierra); la GPU lo suaviza con el MSAA
	float queda = min(fin - lado, (0.5 - bache) * 0.4);
	if (queda < -0.3) {
		discard;
	}
	ALPHA = clamp(queda + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.0;
	ALPHA_TEXTURE_COORDINATE = vec2(0.0);
	vec3 c = texture(color, uv * 0.3).rgb;
	vec3 r = texture(relieve, uv * 0.3).rgb;
	// Que no se repita: otra capa girada, y manchas flojas de dos ruidos girados distinto (como en manto.gdshader)
	vec2 g1 = vec2(uv.x * 0.819 - uv.y * 0.574, uv.x * 0.574 + uv.y * 0.819);
	vec2 g2 = vec2(uv.x * 0.454 + uv.y * 0.891, uv.y * 0.454 - uv.x * 0.891);
	float m1 = texture(ruido, g1 * 0.0127 + 0.2).r;
	float m2 = texture(ruido, g2 * 0.0391 + 0.6).r;
	c = mix(c, texture(color, g1 * 0.171 + 0.4).rgb, 0.3 + 0.4 * m2);
	// Parches de arreglo (más oscuros y lisos) y desgaste general
	float parche = smoothstep(0.58, 0.7, m1 * 0.45 + m2 * 0.55 + (n_fino - 0.5) * 0.08);
	c *= mix(0.98, 1.22, m1 * 0.6 + m2 * 0.4) * mix(1.0, 0.86, parche);
	// Tierra y polvo que entran por los lados
	float sucio = smoothstep(fin - 1.3, fin, lado) * (0.35 + n_fino * 0.65);
	c = mix(c, vec3(0.2, 0.165, 0.12), sucio * 0.75);
	// El último palmo va casi del color de la tierra, a manchas: así no se ve un corte seco
	c = mix(c, vec3(0.2, 0.165, 0.12) * (0.8 + n_grano * 0.4), (1.0 - smoothstep(0.0, 0.5, fin - lado + (n_grano - 0.5) * 0.45)) * 0.8);
	// Pintura: raya del medio a trozos y líneas de los bordes, las dos comidas por el tiempo
	float gasto = smoothstep(0.4, 0.62, texture(ruido, uv * 0.39).r) * (1.0 - parche) * smoothstep(3.2, 5.2, UV2.y) * smoothstep(0.5, 4.0, UV2.x);
	float raya = step(lado, 0.075) * step(fract(UV.y / 7.0), 3.0 / 7.0);
	float linea = step(abs(lado - (medio - 0.55)), 0.055) * step(lado, fin - 0.15);
	c = mix(c, vec3(0.62, 0.53, 0.26), raya * gasto * 0.9);
	c = mix(c, vec3(0.6, 0.6, 0.57), linea * gasto * 0.55);
	// Mojado y charcos: en las rodadas hundidas y hacia los bordes (lluvia_mundo)
	c *= 1.0 - 0.3 * mojado;
	float asp = mix(mix(r.b, 0.75, parche * 0.5), 0.16, mojado * 0.9);
	float charco = 0.0;
	if (lluvia_mundo.y > 0.01) {
		float hueco = texture(ruido, uv * 0.05 + vec2(0.9, 0.2)).r * 0.6 + n_medio * 0.25 + n_fino * 0.15;
		hueco += 0.05 * exp(-pow((abs(lado - medio * 0.5) - 0.75) / 0.3, 2.0)) + 0.05 * smoothstep(medio - 1.6, medio - 0.5, lado);
		charco = lluvia_charco(uv, hueco, smoothstep(0.05, 0.015, 1.0 - abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y)), length(VERTEX), c, r.rg, asp);
	}
	// Nieve: en las rodadas queda apretada y con hielo oscuro que brilla
	float cuanta = nieve_sitio(pos_mundo);
	if (cuanta > 0.002) {
		float rodada = exp(-pow((abs(lado - medio * 0.5) - 0.75) / 0.24, 2.0));
		vec3 h = nieve_pisada(uv);
		float k = nieve_tapa(pos_mundo, vec3(0.0, 1.0, 0.0), cuanta) * (1.0 - rodada * mix(0.9, 0.55, cuanta) * (0.6 + n_medio * 0.6));
		float hielo = rodada * cuanta * smoothstep(0.35, 0.6, n_medio);
		c = mix(c, vec3(0.22, 0.25, 0.29) * mix(1.0, 0.5, noche), hielo * 0.6);
		asp = mix(asp, 0.12, hielo);
		c = mix(c, nieve_color(pos_mundo, noche) * mix(1.0, 0.86, n_fino) * (1.0 - h.x * 0.4), k * (1.0 - h.x * 0.35));
		asp = mix(asp, 0.85, k);
		r.rg = mix(r.rg, vec2(0.5), k * 0.8) + h.yz * vec2(0.8, -0.8) * k;
	}
	ALBEDO = c;
	ROUGHNESS = asp;
	NORMAL_MAP = vec3(r.rg, 1.0);
	NORMAL_MAP_DEPTH = mix(1.0 - parche * 0.6, 1.0, charco);
}
