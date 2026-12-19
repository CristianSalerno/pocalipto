shader_type spatial;
// ROPA MOJADA: capa que se pinta encima del muñeco y oscurece la ropa por debajo de la
// altura a la que llegó el agua (la "línea de mojado"). Se va aclarando al secarse.
// La usa scripts/3d/jugador_agua.gd.
render_mode blend_mul, unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform float pies_y = 0.0;  // altura de los pies en el mundo
uniform float altura = 0.0;  // hasta dónde se mojó (metros desde los pies)
uniform float cuanto = 0.0;  // 0 seco, 1 empapado
uniform float t = 0.0;

varying float y_mundo;
varying vec3 p_mundo;

void vertex() {
	p_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	y_mundo = p_mundo.y;
}

void fragment() {
	float sobre = y_mundo - pies_y;
	// La línea no es recta: el agua sube un poco por la tela
	float linea = altura + sin(p_mundo.x * 23.0 + p_mundo.z * 17.0) * 0.025;
	float m = 1.0 - smoothstep(linea - 0.05, linea + 0.03, sobre);
	ALBEDO = vec3(1.0 - 0.5 * m * cuanto);
}
