shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled, specular_schlick_ggx;
// Vidrio de los lentes: de frente casi no se ve (los ojos se leen); el reflejo aparece en el canto.
uniform vec3 tinte : source_color = vec3(0.80, 0.88, 0.92);
uniform float de_frente = 0.05;
uniform float de_canto = 0.42;

void fragment() {
	float canto = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 3.5);
	ALBEDO = tinte * mix(0.12, 0.8, canto);   // de frente oscuro: con sol, un tinte claro taparía la pupila de gris
	ALPHA = mix(de_frente, de_canto, canto);
	ROUGHNESS = 0.08;
	SPECULAR = 0.5;
}
