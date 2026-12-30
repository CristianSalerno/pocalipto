shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/borde.gdshaderinc"
// Pelo, cejas y barba en una sola superficie. UV2.x: 0 pelo, 1 cejas, 2 barba. UV2.y: recorte de puntas de la pieza.
#include "barato_comun.gdshaderinc"
uniform sampler2D mechones_0 : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D mechones_1 : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D mechones_2 : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_0 : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_1 : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_2 : hint_normal, filter_linear_mipmap, repeat_enable;
// el segundo color del pelo (0xRRGGBB): los que lo traen lo marcan en el verde del color de vértice
instance uniform int color2_pelo : instance_index(10) = 3154721;
varying flat vec3 color;
varying flat vec3 color2;

void vertex() {
	color = a_color(UV2.x > 1.5 ? colores_cuerpo.w : colores_cuerpo.z);
	color2 = UV2.x < 0.5 ? a_color(color2_pelo) : color;
	// un poco hacia la cámara: con pocos triángulos la piel asomaría a través del pelo
	vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	p.xyz -= normalize(p.xyz) * 0.006;
	POSITION = PROJECTION_MATRIX * p;
}

void fragment() {
	vec4 m;
	vec3 n;
	if (UV2.x < 0.5) {
		m = texture(mechones_0, UV);
		n = texture(normal_0, UV).rgb;
	} else if (UV2.x < 1.5) {
		m = texture(mechones_1, UV);
		n = texture(normal_1, UV).rgb;
	} else {
		m = texture(mechones_2, UV);
		n = texture(normal_2, UV).rgb;
	}
	if (UV2.y > 0.0 && m.a + COLOR.a * 1.12 < 1.0 + UV2.y) {
		discard;
	}
	// igual que pelo.gdshader
	float luz = m.r * COLOR.r;
	vec3 tinte = mix(color, color2, COLOR.g);
	vec3 claro = mix(tinte, vec3(dot(tinte, vec3(0.3, 0.6, 0.1))), 0.15) + vec3(0.022, 0.017, 0.013);
	vec3 c = mix(tinte, claro * 1.5, smoothstep(0.2, 0.9, luz)) * (0.25 + luz * 1.9);
	ALBEDO = mix(c, BARRO, infeccion.z * 0.35);
	NORMAL_MAP = n;
	ROUGHNESS = 0.6;
	SPECULAR = 0.26 * smoothstep(0.05, 0.6, luz) * (1.0 - 0.75 * smoothstep(0.72, 0.95, UV.y));
	AO = clamp(luz * 1.8, 0.25, 1.0);
	AO_LIGHT_AFFECT = 0.35;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
		ALBEDO *= 0.55;
		SPECULAR = 0.05;
	} else {
		EMISSION += borde_emision(NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, AO * 0.5);
		BACKLIGHT += borde_lampara(NORMAL, VIEW, ALBEDO, AO * 0.5);
	}
}
