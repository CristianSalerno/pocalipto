shader_type spatial;
// La tierra pisada alrededor de una pileta: la misma del campo, y se deshace en el pasto sin
// dejar un borde. La forma es un rectángulo redondeado (medio, esquina) en metros locales.
render_mode blend_mix, depth_draw_opaque, cull_back;

global uniform float noche;
#include "res://shaders/nieve.gdshaderinc"
uniform vec2 medio = vec2(4.2, 3.2);
uniform float esquina = 1.2;
uniform float ancho = 1.5;   // metros que tarda en deshacerse
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray capas_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray capas_relieve : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 pos_mundo;
varying vec2 aqui;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	aqui = VERTEX.xz;
	VERTEX.y += distance(pos_mundo, CAMERA_POSITION_WORLD) * 0.0008;
	TANGENT = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	BINORMAL = cross(NORMAL, TANGENT);
}

void fragment() {
	vec2 p = pos_mundo.xz;
	vec2 q = abs(aqui) - medio + esquina;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - esquina;
	float n0 = texture(ruido, p * 0.0071 + vec2(0.5, 0.1)).r;
	float n1 = texture(ruido, p * 0.023 + vec2(0.2, 0.6)).r;
	float n2 = texture(ruido, p * 0.11).r;
	float n3 = texture(ruido, p * 0.47 + vec2(0.3, 0.8)).r;
	float gr = texture(ruido, p * 2.1).r;
	float k = d / ancho + (n2 - 0.5) * 0.7 + (n3 - 0.5) * 0.8 + (gr - 0.5) * 0.6;
	// (en la malla de adentro no hay transparencia; en la orla se deshace y al final no queda nada)
	float a = d <= 0.0 ? 1.0 : 1.0 - smoothstep(0.1, 0.75, k + 0.1) * smoothstep(0.0, 0.25, d);
	a *= 1.0 - smoothstep(0.75, 1.0, d / ancho);
	vec3 c = mix(texture(capas_color, vec3(p * 0.4, 2.0)).rgb, texture(capas_color, vec3(p.yx * 0.17, 2.0)).rgb, 0.4);
	vec3 r = texture(capas_relieve, vec3(p * 0.4, 2.0)).rgb;
	float piedra = smoothstep(0.55, 0.7, n1 * 0.4 + n3 * 0.6) * 0.7;
	c = mix(c, texture(capas_color, vec3(p * 0.36, 6.0)).rgb, piedra);
	r = mix(r, texture(capas_relieve, vec3(p * 0.36, 6.0)).rgb, piedra);
	c *= mix(0.72, 1.2, n0) * mix(0.86, 1.1, n2);
	c *= mix(0.78, 1.0, smoothstep(-1.2, 0.6, d + (n3 - 0.5)));  // húmeda cerca del agua
	float cuanta = nieve_sitio(pos_mundo);
	if (cuanta > 0.002) {
		float t = nieve_tapa(pos_mundo, vec3(0.0, 1.0, 0.0), cuanta);
		c = mix(c, nieve_color(pos_mundo, noche), t);
		r = mix(r, vec3(0.5, 0.5, 0.85), t * 0.8);
	}
	ALBEDO = c;
	ALPHA = a;
	ROUGHNESS = r.b;
	NORMAL_MAP = vec3(r.rg, 1.0);
}
