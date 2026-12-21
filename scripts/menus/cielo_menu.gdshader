shader_type sky;
// CIELO DEL MENÚ PRINCIPAL (escenas/fondo_menu_3d.tscn): noche con un resplandor rojizo en el
// horizonte (la ciudad que arde a lo lejos), estrellas fijas y una luna grande con sus manchas.
// Sin TIME: así el cielo se calcula una vez y no cuesta nada cada fotograma.

uniform vec3 dir_luna = vec3(0.45, 0.5, -0.75);  // hacia dónde está la luna (la pone fondo_menu_3d.gd)
uniform float radio_luna = 0.05;  // tamaño de la luna (en la pantalla, a 1 m delante de la cámara)
// Hacia dónde mira la cámara (quieta) y sus ejes: la luna se dibuja redonda en la pantalla
// (calculada en el plano de la imagen; si no, en un lado de la pantalla saldría ovalada)
uniform vec3 cam_delante = vec3(0.0, 0.0, -1.0);
uniform vec3 cam_derecha = vec3(1.0, 0.0, 0.0);
uniform vec3 cam_arriba = vec3(0.0, 1.0, 0.0);
uniform vec3 color_arriba : source_color = vec3(0.02, 0.028, 0.06);
uniform vec3 color_medio : source_color = vec3(0.07, 0.065, 0.13);
uniform vec3 color_horizonte : source_color = vec3(0.55, 0.2, 0.1);
uniform vec3 color_suelo : source_color = vec3(0.03, 0.022, 0.025);

float azar(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

// Mancha redonda de la luna (1 dentro, 0 fuera, con el borde suave)
float mancha(vec2 p, vec2 centro, float r) {
	return 1.0 - smoothstep(r * 0.7, r, length(p - centro));
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;

	// Degradado: rojo apagado en el horizonte, morado oscuro en medio y casi negro arriba
	vec3 c = mix(color_horizonte, color_medio, smoothstep(0.0, 0.2, h));
	c = mix(c, color_arriba, smoothstep(0.18, 0.75, h));
	// Debajo del horizonte (no se ve casi nunca: lo tapan el suelo y las casas)
	c = mix(c, color_suelo, smoothstep(0.0, -0.08, h));

	vec3 l = normalize(dir_luna);
	float hacia_luna = dot(d, l);

	// Estrellas (solo en la imagen, no en el reflejo del cielo)
	if (!AT_CUBEMAP_PASS) {
		vec3 q = d * 220.0;
		vec3 id = floor(q);
		float a = azar(id);
		if (a > 0.988) {
			float punto = 1.0 - smoothstep(0.05, 0.32, length(fract(q) - 0.5));
			float brillo = 0.35 + 0.65 * azar(id + 7.0);
			c += vec3(0.85, 0.88, 1.0) * punto * brillo * smoothstep(0.06, 0.35, h) * smoothstep(0.985, 0.97, hacia_luna);
		}
	}

	// Luna: disco con manchas y un halo azulado alrededor
	vec3 q = d / max(dot(d, cam_delante), 0.001) - l / dot(l, cam_delante);
	vec2 p = vec2(dot(q, cam_derecha), dot(q, cam_arriba)) / radio_luna;
	float r = length(p);
	float delante = step(0.0, hacia_luna) * step(0.0, dot(d, cam_delante));
	float fuera = max(r - 1.0, 0.0);
	c += delante * vec3(0.45, 0.52, 0.8) * (0.35 * exp(-fuera * 2.6) + 0.1 * exp(-fuera * 0.5));
	float disco = (1.0 - smoothstep(0.96, 1.0, r)) * delante;
	float manchas = mancha(p, vec2(-0.3, 0.17), 0.22) + mancha(p, vec2(0.26, -0.3), 0.15)
		+ mancha(p, vec2(0.4, 0.35), 0.1) + 0.6 * mancha(p, vec2(0.1, 0.05), 0.42) + mancha(p, vec2(-0.45, -0.35), 0.12);
	vec3 luna = vec3(1.0, 0.98, 0.9) * (1.0 - 0.3 * clamp(manchas, 0.0, 1.5)) * (1.0 - 0.25 * r * r);
	c = mix(c, luna * 0.8, disco);

	COLOR = c;
}
