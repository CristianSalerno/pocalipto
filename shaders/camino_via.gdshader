shader_type spatial;
render_mode alpha_to_coverage;
// CAMINO DE TIERRA: dos rodadas hundidas, una franja de pasto en el medio (ahí se ve el suelo de
// abajo) y bordes comidos. UV.x = metros desde el centro, UV.y = metros a lo largo.

global uniform float noche;
#include "res://shaders/nieve.gdshaderinc"
uniform sampler2DArray capas_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray capas_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float mojado = 0.0;
uniform float medio = 2.0;

varying vec3 pos_mundo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += distance(pos_mundo, CAMERA_POSITION_WORLD) * 0.0005;
	vec3 t = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	TANGENT = t;
	BINORMAL = cross(NORMAL, t);
}

void fragment() {
	vec2 uv = pos_mundo.xz;
	float n_fino = texture(ruido, uv * 0.11).r;
	float n_medio = texture(ruido, uv * 0.023 + vec2(0.2, 0.6)).r;
	float n_grano = texture(ruido, uv * 1.7).r;
	float lado = abs(UV.x + (n_medio - 0.5) * 0.9);
	float fin = medio + 0.35 - n_fino * 0.9 + (n_grano - 0.5) * 0.5;
	fin = min(fin, (UV2.x - n_fino * 3.0) * 1.2);
	// La franja de pasto del medio, a ratos
	float franja = 0.42 * smoothstep(0.35, 0.6, n_medio) + (n_grano - 0.5) * 0.45 + (n_fino - 0.5) * 0.3;
	float queda = min(fin - lado, lado - franja + 0.12);
	if (queda < -0.3) {
		discard;
	}
	ALPHA = clamp(queda + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.0;
	ALPHA_TEXTURE_COORDINATE = vec2(0.0);
	float rodada = exp(-pow((lado - 0.88) / 0.34, 2.0));
	vec3 c = texture(capas_color, vec3(uv * 0.4, 2.0)).rgb;
	vec3 r = texture(capas_relieve, vec3(uv * 0.4, 2.0)).rgb;
	c = mix(c, texture(capas_color, vec3(uv * 0.33 + 0.3, 6.0)).rgb, smoothstep(0.45, 0.7, n_grano * 0.5 + n_medio * 0.5) * 0.45);
	c *= mix(1.12, 0.74, rodada) * mix(0.9, 1.1, n_fino);
	// Charcos en las rodadas cuando llueve
	float charco = rodada * smoothstep(0.45, 0.62, n_fino) * mojado;
	c *= 1.0 - 0.45 * max(mojado * 0.7, charco);
	float asp = mix(r.b, 0.08, charco);
	r.rg = mix(r.rg, vec2(0.5), charco);
	float cuanta = nieve_sitio(pos_mundo);
	if (cuanta > 0.002) {
		vec3 h = nieve_pisada(uv);
		float k = nieve_tapa(pos_mundo, vec3(0.0, 1.0, 0.0), cuanta) * (1.0 - rodada * 0.45);
		c = mix(c, nieve_color(pos_mundo, noche) * (1.0 - h.x * 0.4), k * (1.0 - h.x * 0.35));
		asp = mix(asp, 0.85, k);
		r.rg = mix(r.rg, vec2(0.5), k * 0.8) + h.yz * vec2(0.8, -0.8) * k;
	}
	ALBEDO = c;
	ROUGHNESS = asp;
	NORMAL_MAP = vec3(r.rg, 1.0);
	NORMAL_MAP_DEPTH = 1.2;
}
