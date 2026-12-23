shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// El haz del faro en el aire: fuerte junto a la linterna, se borra lejos y en los bordes del cono.
uniform float fuerza = 1.0;
varying float a_lo_largo;
void vertex() { a_lo_largo = UV.y * 2.0; }
void fragment() {
	float canto = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float lejos = pow(clamp(1.0 - a_lo_largo, 0.0, 1.0), 1.7);
	ALBEDO = vec3(1.0, 0.88, 0.62);
	ALPHA = fuerza * lejos * smoothstep(0.0, 0.9, canto) * 0.16;
}
