shader_type spatial;
// EL MAR DE LEJOS: un solo plano opaco que sigue al jugador, para que el agua llegue al horizonte
// más allá de las parcelas dibujadas. Cerca se recorta: ahí está el agua de verdad (agua.gdshader).
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D normal_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float t = 0.0;
uniform float luz_ambiente = 1.0;
uniform vec2 jugador;
uniform float hueco = 232.0;  // metros alrededor del jugador en los que no se dibuja
varying vec3 p;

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
	ROUGHNESS = 0.12;
	SPECULAR = 0.55;
}
