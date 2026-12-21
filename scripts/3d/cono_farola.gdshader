shader_type spatial;
// CONO DE LUZ de las farolas de la calle: se ve el rayo bajando en forma de cono, con el borde
// marcado (no una bola de resplandor). Más fuerte arriba y se va apagando hacia el suelo.
// Un solo material para todas: cada farola cambia su "fuerza" (encendida, parpadeo) sin crear materiales.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.62, 0.3);
uniform float intensidad = 0.09;
instance uniform float fuerza = 0.0;

void fragment() {
	// De frente se ve todo el grosor del cono; en el borde, casi nada. smoothstep corto = borde duro.
	float borde = smoothstep(0.08, 0.3, abs(dot(NORMAL, VIEW)));
	float bajada = mix(1.0, 0.25, UV.y);  // arriba (bombilla) fuerte, abajo (suelo) más flojo
	ALBEDO = color * intensidad * fuerza * borde * bajada;
}
