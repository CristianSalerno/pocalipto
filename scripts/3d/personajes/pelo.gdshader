shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Pelo, cejas y barba. La textura es gris (los mechones); el color lo pone la receta.
uniform sampler2D mechones : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_pelo : hint_normal, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.19, 0.137, 0.129);
uniform float corte = 0.0;   // > 0: la transparencia de la textura recorta las puntas

void fragment() {
	vec4 m = texture(mechones, UV);
	ALBEDO = color * m.rgb * COLOR.rgb * 1.5;
	NORMAL_MAP = texture(normal_pelo, UV).rgb;
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
	if (corte > 0.0) {
		ALPHA = m.a;
		ALPHA_SCISSOR_THRESHOLD = corte;
	}
}
