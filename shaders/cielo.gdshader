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
// CIELO DE NOCHE DE FREEDOM FLEET (interruptor "cielo_noche_ff", lo pone aire.gd). Con ff = 0 queda
// exactamente como antes. La luna grande (un disco con manchas y su halo), las estrellas de
// Freedom Fleet (una textura hecha por código) y las nubes iluminadas por la luna: oscuras abajo,
// encendidas en el borde y más claras cuanto más cerca de la luna.
uniform float ff : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dir_luna = vec3(0.0, 0.5, 0.85);  // hacia donde está la luna (normalizado)
uniform vec3 color_luna : source_color = vec3(0.9, 0.93, 1.0);
uniform float luna : hint_range(0.0, 1.0) = 0.0;  // cuánto se ve la luna (0 de día o muy nublado)
uniform float estrellas : hint_range(0.0, 1.0) = 0.0;  // cuántas estrellas de Freedom Fleet
uniform sampler2D mapa_estrellas : filter_linear, repeat_enable, hint_default_black;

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
	// La luna de Freedom Fleet: un disco grande (unos 7,4° de ancho, el de verdad mide 0,5°) con
	// manchas grises y un halo ancho que se suma. Detrás de las nubes (se dibuja antes que ellas).
	// No entra en el reflejo (AT_CUBEMAP_PASS): así no cambia la luz del suelo.
	float hacia_luna = max(dot(d, dir_luna), 0.0);
	if (!AT_CUBEMAP_PASS && ff * luna > 0.001 && hacia_luna > 0.9) {
		float angulo = acos(min(hacia_luna, 1.0));
		float halo_luna = pow(clamp(1.0 - angulo / 0.2767, 0.0, 1.0), 2.2);
		col += color_luna * halo_luna * 0.35 * luna * ff;
		vec3 t1 = normalize(cross(vec3(0.0, 1.0, 0.0), dir_luna));
		vec3 t2 = cross(dir_luna, t1);
		vec2 q = vec2(dot(d, t1), dot(d, t2)) / 0.0645;  // de -1 a 1 sobre el disco
		float tapa_disco = clamp((1.0 - length(q)) * 16.0, 0.0, 1.0);
		float manchas = smoothstep(0.56, 0.6, texture(ruido, q * 0.16 + vec2(0.31, 0.17)).r);
		manchas = max(manchas, smoothstep(0.62, 0.66, texture(ruido, q * 0.33 + vec2(0.71, 0.43)).r));
		vec3 disco_luna = color_luna * (1.0 - 0.2 * manchas) * 1.15;
		col = mix(col, disco_luna, tapa_disco * luna * ff);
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
		if (ff > 0.0) {
			// Nubes de noche como en Freedom Fleet: con luna, la parte de arriba toma su color,
			// la base gris azulada; cerca de la luna se encienden, y a contraluz brilla el borde.
			vec3 lit = color_luna * mix(0.05, 0.24, luna);
			vec3 oscuro = lit * vec3(0.5, 0.54, 0.63) + horizonte * 0.1;
			vec3 nn = mix(oscuro, lit, borde);
			nn += color_luna * luna * 0.45 * pow(hacia_luna, 5.0) * (1.0 - tapa * 0.55);
			float filo = (1.0 - tapa) * smoothstep(0.02, 0.25, tapa);
			nn += color_luna * luna * filo * (0.12 + 2.2 * pow(hacia_luna, 40.0));
			nube = mix(nube, nn, ff * smoothstep(0.3, 0.8, noche));
		}
		col = mix(col, nube, tapa * 0.9);
		// Estrellas de noche, solo donde no hay nubes
		if (ff > 0.0) {
			// Las estrellas de Freedom Fleet: muchos puntitos, algunos con cruz, más juntos arriba
			col += texture(mapa_estrellas, SKY_COORDS).rgb * estrellas * (1.0 - tapa);
		} else if (noche > 0.01) {
			vec2 celda = floor(d.xz / (alto + 0.6) * 260.0);
			float h = fract(sin(dot(celda, vec2(12.9898, 78.233))) * 43758.5453);
			float estrella = step(0.9965, h) * smoothstep(0.08, 0.35, alto) * (1.0 - tapa);
			col += vec3(0.75, 0.8, 1.0) * estrella * noche * (0.4 + fract(h * 91.0) * 0.8);
		}
	}
	COLOR = col;
}
