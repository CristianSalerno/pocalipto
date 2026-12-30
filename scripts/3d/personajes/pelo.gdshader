shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, alpha_to_coverage;
#include "res://shaders/borde.gdshaderinc"
// Pelo, cejas y barba. La textura es gris (los mechones); el color lo pone la receta.
// Color de vértice: r = tono (raíz oscura, mechón más claro o más oscuro), alfa = cuánto pelo hay:
// en los bordes baja y solo quedan los pelos más "altos" de la textura, así el nacimiento no es una línea.
// verde = cuánto del segundo color lleva (pelos de dos colores); sin "color2_pelo" en la receta no cambia nada.
uniform sampler2D mechones : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_pelo : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.19, 0.137, 0.129);
uniform vec3 color2 : source_color = vec3(0.19, 0.137, 0.129);
uniform float corte = 0.0;   // > 0: la transparencia de la textura recorta las puntas

void fragment() {
	vec4 m = texture(mechones, UV);
	float luz = m.r * COLOR.r;
	vec3 tinte = mix(color, color2, COLOR.g);
	// los pelos de arriba, un poco más claros y menos saturados que el fondo
	vec3 claro = mix(tinte, vec3(dot(tinte, vec3(0.3, 0.6, 0.1))), 0.15) + vec3(0.022, 0.017, 0.013);
	ALBEDO = mix(tinte, claro * 1.5, smoothstep(0.2, 0.9, luz)) * (0.25 + luz * 1.9);
	NORMAL_MAP = texture(normal_pelo, UV).rgb;
	ROUGHNESS = 0.6;
	// las puntas (abajo de todo en la textura) casi no brillan: si no, parecen escamas mojadas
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
	if (corte > 0.0) {
		ALPHA = clamp((m.a + COLOR.a * 1.12 - 1.5) * 3.0 + 0.5, 0.0, 1.0);
		ALPHA_SCISSOR_THRESHOLD = corte;
		ALPHA_ANTIALIASING_EDGE = 0.3;
		ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(mechones, 0));
	}
}
