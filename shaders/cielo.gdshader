shader_type sky;
// CIELO (lote 7, interruptor "cielo"): degradé de horizonte a cénit, el sol con su halo,
// nubes que pasan con el viento y estrellas de noche. Los colores los pone scripts/3d/aire.gd
// según la hora y el clima. Las nubes no entran en el reflejo (AT_CUBEMAP_PASS): así el cielo
// del reflejo no se recalcula cada fotograma.

uniform vec3 cenit : source_color = vec3(0.36, 0.47, 0.6);
uniform vec3 horizonte : source_color = vec3(0.72, 0.72, 0.7);
uniform vec3 color_nubes : source_color = vec3(0.85, 0.84, 0.82);
uniform float nubes : hint_range(0.0, 1.0) = 0.45;  // cuánto cielo tapan
uniform float noche : hint_range(0.0, 1.0) = 0.0;
uniform float fuerza_sol = 1.0;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;

global uniform vec2 viento_direccion;
global uniform float viento_tiempo;

void sky() {
	vec3 d = EYEDIR;
	float alto = d.y;
	vec3 col = mix(horizonte, cenit, smoothstep(-0.02, 0.5, alto));
	// Por debajo del horizonte (casi nunca se ve: lo tapa el suelo) un poco más oscuro
	col = mix(col, horizonte * 0.75, smoothstep(0.0, -0.2, alto));
	if (LIGHT0_ENABLED && fuerza_sol > 0.0) {
		float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
		float halo = pow(s, 40.0) * 0.45 + pow(s, 6.0) * 0.12;
		float disco = smoothstep(0.99955, 0.9998, s);
		col += LIGHT0_COLOR * fuerza_sol * (halo + disco * 4.0);
	}
	if (!AT_CUBEMAP_PASS && alto > 0.0) {
		// Las nubes son un plano alto visto en perspectiva: más chicas y juntas hacia el horizonte
		vec2 p = d.xz / (alto + 0.12) * 0.18;
		vec2 corre = viento_direccion * viento_tiempo * 0.0016 + vec2(TIME * 0.0012, 0.0);
		float n = texture(ruido, p + corre).r * 0.65 + texture(ruido, p * 2.6 - corre * 1.7 + 0.37).r * 0.35;
		float tapa = smoothstep(1.0 - nubes * 0.8 - 0.1, 1.0 - nubes * 0.8 + 0.22, n);
		tapa *= smoothstep(0.0, 0.1, alto);
		// Abajo de la nube más oscura, arriba más clara: da volumen
		float borde = smoothstep(0.0, 0.35, tapa);
		vec3 nube = mix(color_nubes * 0.72, color_nubes, borde);
		col = mix(col, nube, tapa * 0.9);
		// Estrellas de noche, solo donde no hay nubes
		if (noche > 0.01) {
			vec2 celda = floor(d.xz / (alto + 0.6) * 260.0);
			float h = fract(sin(dot(celda, vec2(12.9898, 78.233))) * 43758.5453);
			float estrella = step(0.9965, h) * smoothstep(0.08, 0.35, alto) * (1.0 - tapa);
			col += vec3(0.75, 0.8, 1.0) * estrella * noche * (0.4 + fract(h * 91.0) * 0.8);
		}
	}
	COLOR = col;
}
