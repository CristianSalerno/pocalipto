shader_type spatial;
// Ojo con iris dibujado por fórmula: el color se elige en "Crear personaje".
#include "suciedad.gdshaderinc"
global uniform float noche;
uniform vec3 iris : source_color = vec3(0.30, 0.19, 0.10);
uniform vec3 blanco : source_color = vec3(0.86, 0.82, 0.77);
uniform vec3 venas : source_color = vec3(0.72, 0.30, 0.24);
uniform float cansado : hint_range(0.0, 1.0) = 0.35;
uniform float brillo = 0.0;   // infectados radiactivos
uniform float lechoso : hint_range(0.0, 1.0) = 0.0;   // infectados: catarata
uniform float tipo = 0.0;    // infectados: OJO_* de zombificar.gd
uniform int muerto = 0;      // 1 = el izquierdo, 2 = el derecho
uniform float semilla = 0.0;
varying flat float lado;

void vertex() {
	lado = VERTEX.x > 0.0 ? 2.0 : 1.0;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float fibras = 0.5 + 0.5 * sin(a * 23.0 + sin(a * 7.0) * 3.0) * sin(a * 11.0 + 1.7);
	vec3 i = iris * mix(0.55, 1.35, fibras) * mix(1.25, 0.6, smoothstep(0.2, 0.47, r));
	vec3 b = mix(blanco, venas, cansado * smoothstep(0.45, 0.95, r) * (0.45 + 0.55 * smoothstep(0.55, 1.0, sin(a * 9.0 + r * 14.0) * sin(a * 17.0 - r * 9.0) + 0.6)));
	vec3 c = mix(i, b, smoothstep(0.45, 0.50, r));
	c = mix(vec3(0.012), c, smoothstep(0.17, 0.20, r));
	if (lechoso > 0.0) {
		float nube = 1.0 - smoothstep(0.38, 0.60, r);
		c = mix(c, mix(vec3(0.50, 0.53, 0.47), vec3(0.20, 0.21, 0.17), smoothstep(0.30, 0.46, r) * (1.0 - smoothstep(0.46, 0.56, r))), nube * lechoso * 0.9);
		c = mix(c, c * vec3(0.95, 0.62, 0.50), smoothstep(0.5, 0.9, r) * lechoso);
	}
	EMISSION = iris * brillo * (1.0 - smoothstep(0.45, 0.55, r));
	if (tipo > 0.0) {
		float luz;
		c = ojo_infectado(p, iris, tipo, semilla, muerto == int(lado + 0.5), luz);
		EMISSION = iris * luz * (0.25 + noche * 5.0 + brillo * 2.0) * parpadeo(semilla, TIME);
	}
	ALBEDO = c;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
