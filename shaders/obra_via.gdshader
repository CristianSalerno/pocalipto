shader_type spatial;
// OBRA DE LOS CAMINOS: hormigón de túneles y portales, quitamiedos, postes, semáforos.
// El color va en cada vértice; COLOR.a = luz propia (tubos y focos: tiemblan). UV.x = 1 a la intemperie. UV.y = 1: ámbar de semáforo, parpadea despacio.

global uniform float noche;
#include "res://shaders/nieve.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float mojado = 0.0;

varying vec3 pos_mundo;
varying vec3 normal_mundo;
varying flat float ritmo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ritmo = fract(sin(dot(floor(pos_mundo.xz * 0.12), vec2(12.99, 78.23))) * 43758.5);
}

void fragment() {
	vec3 n = normalize(normal_mundo);
	float largo = abs(n.x) > abs(n.z) ? pos_mundo.z : pos_mundo.x;
	vec2 uv = abs(n.y) > 0.7 ? pos_mundo.xz : vec2(largo, pos_mundo.y);
	float g = texture(ruido, uv * 0.09).r;
	float f = texture(ruido, uv * 0.9).r;
	// Chorretones de agua sucia, que caen
	float chorro = texture(ruido, vec2(uv.x * 0.4, uv.y * 0.03)).r;
	vec3 c = COLOR.rgb * mix(0.7, 1.25, g) * mix(0.88, 1.1, f);
	c = mix(c, c * vec3(0.5, 0.47, 0.42), smoothstep(0.5, 0.75, chorro) * step(abs(n.y), 0.7) * 0.8);
	float nevado = UV.x > 0.5 ? nieve_tapa(pos_mundo, n, nieve_sitio(pos_mundo)) : 0.0;
	c = mix(c, nieve_color(pos_mundo, noche), nevado);
	ALBEDO = c;
	ROUGHNESS = mix(0.92, 0.45, mojado * UV.x);
	if (COLOR.a > 0.02) {
		float tiembla = ritmo > 0.55 ? 1.0 : step(0.35, fract(sin(floor(TIME * 9.0 + ritmo * 40.0) * 7.13) * 91.7));
		tiembla = UV.y > 0.5 ? step(0.5, fract(TIME * 0.8 + ritmo)) : tiembla;
		EMISSION = COLOR.rgb * COLOR.a * 2.6 * mix(0.25, 1.0, tiembla);
	}
}
