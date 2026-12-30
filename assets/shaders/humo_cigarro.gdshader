shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Humo echado al fumar (scripts/3d/vicios/humo_cigarro.gd): jirones que miran a la cámara y se deshilachan
// con la edad (INSTANCE_CUSTOM.y), en vez de solo apagarse.
uniform sampler2D jiron : filter_linear_mipmap, repeat_disable;
uniform sampler2D profundidad : hint_depth_texture, filter_nearest;
varying float edad;

void vertex() {
	float g = INSTANCE_CUSTOM.x;
	edad = INSTANCE_CUSTOM.y;
	float e = length(MODEL_MATRIX[0].xyz);
	vec2 q = vec2(VERTEX.x * cos(g) - VERTEX.y * sin(g), VERTEX.x * sin(g) + VERTEX.y * cos(g)) * e;
	vec3 centro = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
	VERTEX = centro + vec3(q, 0.0);
}

void fragment() {
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(profundidad, SCREEN_UV).r, 1.0);
	float fondo = p.z / p.w;
	float m = texture(jiron, UV).a;
	float roto = edad * 0.42;
	ALBEDO = clamp(COLOR.rgb, 0.0, 1.0);
	ALPHA = clamp(smoothstep(roto, roto + 0.55, m) * COLOR.a, 0.0, 1.0)
		* smoothstep(0.0, 0.1, VERTEX.z - fondo) * smoothstep(0.08, 0.4, -VERTEX.z);
}
