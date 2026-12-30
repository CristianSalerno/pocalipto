shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// EL HALO DE UNA LÁMPARA ENCENDIDA (VR-01): un cartelito que mira siempre a la cámara. Se ve de frente
// a la lámpara y se apaga de costado. Un solo material para todos los vehículos.
instance uniform vec4 tono : source_color = vec4(1.0, 0.8, 0.5, 1.0);
instance uniform vec4 mira = vec4(0.0, 0.0, 1.0, 0.0);  // hacia dónde alumbra (en el vehículo), y fuerza
varying float v_fuerza;

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec3 al_ojo = INV_VIEW_MATRIX[3].xyz - centro;
	float lejos = length(al_ojo);
	vec3 dir = normalize(mat3(MODEL_MATRIX) * mira.xyz);
	float frente = max(dot(dir, al_ojo / max(lejos, 0.001)), 0.0);
	v_fuerza = mira.w * smoothstep(0.05, 0.95, frente) * (1.0 - smoothstep(90.0, 150.0, lejos));
	float talla = length(MODEL_MATRIX[0].xyz) * (1.0 + lejos * 0.018);
	vec3 v = (VIEW_MATRIX * vec4(centro + dir * 0.05, 1.0)).xyz;
	// un poco hacia la cámara, por la misma línea de la vista, para no cortarse con la chapa
	float acerca = 1.0 - min(0.55, lejos * 0.3) / max(lejos, 0.001);
	v *= acerca;
	v.xy += VERTEX.xy * talla * acerca * step(0.001, v_fuerza);
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float borde = max(1.0 - r, 0.0);
	float suave = exp(-r * r * 9.0) * borde * 0.8 + exp(-r * r * 60.0) * 0.5;
	float raya = exp(-abs(p.y) * 26.0) * pow(max(1.0 - abs(p.x), 0.0), 3.0);
	ALBEDO = tono.rgb * (suave * 0.75 + raya * 0.22) * v_fuerza;
}
