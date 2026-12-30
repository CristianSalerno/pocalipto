shader_type spatial;
// EL MAR DE LEJOS: un solo plano opaco que sigue al jugador, para que el agua llegue al horizonte
// más allá de las parcelas dibujadas. Cerca se recorta: ahí está el agua de verdad (agua.gdshader).
render_mode cull_back, specular_schlick_ggx;
#include "reflejo_cielo.gdshaderinc"
uniform sampler2D normal_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float t = 0.0;
uniform float luz_ambiente = 1.0;
uniform vec2 jugador;
uniform float hueco = 232.0;  // metros alrededor del jugador en los que no se dibuja
varying vec3 p;

// EL AGUA DE BLENDER: el mismo oleaje horneado y el mismo color que agua_blender.gdshader, para que no se note el cambio
uniform bool de_blender = false;
uniform sampler2DArray tex_mar : filter_linear_mipmap, repeat_enable;
uniform vec4 dat_mar = vec4(80.0, 8.0, 0.45, 0.17);
const vec3 MAR_HONDO = vec3(0.006, 0.030, 0.045);

// LUNA EN EL AGUA (MS-09; 0 si no hay mar): el camino de destellos y un reflejo tenue del cielo
uniform float luna_agua = 0.0;
uniform vec3 dir_luna = vec3(0.0, 0.5, -0.86);

vec3 brillo_luna(vec3 hacia_ojo, vec3 n) {
	vec3 r = reflect(-hacia_ojo, n);
	float d = max(dot(r, dir_luna), 0.0);
	float fres = 0.04 + 0.96 * pow(1.0 - max(dot(hacia_ojo, n), 0.0), 5.0);
	return vec3(0.62, 0.74, 1.0) * (pow(d, 9.0) * 0.045 + pow(d, 70.0) * 0.22 + pow(d, 700.0) * 1.6) * luna_agua
		+ vec3(0.042, 0.066, 0.110) * (0.22 + 1.2 * fres) * luna_agua;
}

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 d = abs(p.xz - jugador);
	if (max(d.x, d.y) < hueco) { discard; }
	vec2 n = texture(normal_a, p.xz * 0.012 + t * 0.004).rg * 2.0 - 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-n.x * 0.16, 1.0, -n.y * 0.16)), 0.0)).xyz);
	ALBEDO = vec3(0.0);
	EMISSION = vec3(0.006, 0.030, 0.045) * mix(0.06, 1.0, luz_ambiente);
	if (de_blender) {
		float f = fract(t / dat_mar.y) * 64.0;
		float a = floor(f);
		vec4 o = mix(texture(tex_mar, vec3(p.xz / dat_mar.x, a)), texture(tex_mar, vec3(p.xz / dat_mar.x, mod(a + 1.0, 64.0))), f - a);
		vec2 pend = (o.gb * 2.0 - 1.0) * dat_mar.w * 1.35;
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-pend.x - n.x * 0.05, 1.0, -pend.y - n.y * 0.05)), 0.0)).xyz);
		n = n * 0.3 + pend;
		ALBEDO = MAR_HONDO * 0.75;
		EMISSION = MAR_HONDO * mix(0.035, 0.62, luz_ambiente);
	}
	EMISSION += brillo_luna(normalize(CAMERA_POSITION_WORLD - p), normalize(vec3(-n.x * 0.2, 1.0, -n.y * 0.2)));
	if (reflejo > 0.0) {
		vec3 ojo = normalize(CAMERA_POSITION_WORLD - p);
		vec3 n_ref = normalize(vec3(-n.x * 0.08, 1.0, -n.y * 0.08));
		float fres = (0.048 + 0.952 * pow(1.0 - clamp(dot(ojo, n_ref), 0.0, 1.0), 5.0)) * 0.9 * reflejo;
		vec3 rayo = reflect(-ojo, n_ref);
		rayo = normalize(vec3(rayo.x, max(rayo.y, 0.02), rayo.z));
		vec4 nu = nube_en(rayo, 2.0);
		EMISSION = max(EMISSION + (nu.rgb - cielo_liso(rayo)) * nu.a * fres, vec3(0.0));
	}
	ROUGHNESS = de_blender ? 0.25 : 0.12;
	SPECULAR = 0.55;
}
