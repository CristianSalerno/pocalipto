shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Humo de boca y vaho (scripts/3d/invierno/vaho.gd): manchas blandas que miran a la cámara.
// El color y la opacidad llegan por partícula; se deshace al rozar la cámara o una pared.
uniform sampler2D mancha : filter_linear_mipmap, repeat_disable;
uniform sampler2D profundidad : hint_depth_texture, filter_nearest;

void vertex() {
	mat4 mira = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	float g = INSTANCE_CUSTOM.x;
	mira = mira * mat4(vec4(cos(g), -sin(g), 0.0, 0.0), vec4(sin(g), cos(g), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	float escala = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mira * mat4(vec4(escala, 0.0, 0.0, 0.0), vec4(0.0, escala, 0.0, 0.0), vec4(0.0, 0.0, escala, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(profundidad, SCREEN_UV).r, 1.0);
	float fondo = p.z / p.w;
	ALBEDO = clamp(COLOR.rgb, 0.0, 1.0);
	ALPHA = clamp(texture(mancha, UV).a * COLOR.a, 0.0, 1.0)
		* smoothstep(0.0, 0.12, VERTEX.z - fondo) * smoothstep(0.03, 0.3, -VERTEX.z);
}
