shader_type canvas_item;
// DIBUJO DEL MAPA DE PAPEL (lo usan scripts/hud/mapa_papel.gd y scripts/hud/minimapa_papel.gd).
// Pinta, en cada punto de la pantalla, el papel viejo y encima "tinta" según lo que hay en el
// mundo: arbolitos en el bosque, rayitas en los campos, olas en los lagos, casas rayadas en el
// barrio... Lo que no has descubierto queda negro, con un borde irregular (como si el dibujo se
// acabara ahí). Las carreteras, lugares, notas y tu flecha se dibujan aparte, encima (con código).

uniform sampler2D mascara : filter_linear, repeat_disable;  // lo descubierto (0 a 1)
uniform sampler2D biomas : filter_nearest, repeat_disable;  // tipo de terreno de cada celda
uniform vec2 tex_origen = vec2(0.0);  // esquina de esas dos texturas en el mundo (x, z)
uniform float tex_metros = 10000.0;  // metros que cubren de lado
uniform sampler2D barrio : filter_nearest, repeat_disable;  // el barrio casilla a casilla
uniform vec2 barrio_tam = vec2(1.0);  // metros (= casillas) del barrio
uniform vec2 vista_origen = vec2(0.0);  // punto del mundo en la esquina de arriba a la izquierda
uniform vec2 vista_metros = vec2(100.0);  // metros que se ven de lado a lado (x, z)
uniform float px_por_metro = 1.0;
uniform vec2 tam_px = vec2(100.0);  // tamaño en pantalla
uniform bool redondo = false;  // minimapa: círculo
uniform float opacidad = 1.0;

const vec3 PAPEL = vec3(0.87, 0.8, 0.65);
const vec3 PAPEL_SOMBRA = vec3(0.74, 0.66, 0.5);
const vec3 TINTA = vec3(0.17, 0.12, 0.08);
const vec3 AZUL = vec3(0.16, 0.32, 0.5);
const vec3 NEGRO = vec3(0.02, 0.02, 0.02);

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 azar2(vec2 p) {
	return vec2(azar(p), azar(p + 19.19));
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

float manchas(vec2 p) {
	return ruido(p) * 0.5 + ruido(p * 2.03 + 7.1) * 0.3 + ruido(p * 4.1 + 3.3) * 0.2;
}

int terreno(vec2 w) {
	vec2 uv = (w - tex_origen) / tex_metros;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return 7;
	return int(texture(biomas, uv).r * 255.0 + 0.5);
}

// Rayita: 1 cerca de la línea (distancia "d" en píxeles), 0 lejos.
float linea(float d, float grosor) {
	return 1.0 - smoothstep(grosor * 0.5, grosor * 0.5 + 0.8, abs(d));
}

void fragment() {
	vec2 w = vista_origen + UV * vista_metros;  // punto del mundo (x, z) en metros
	vec2 q = w * px_por_metro;  // el mismo punto en "píxeles del mapa" (los dibujos van pegados al mundo)
	vec2 sp = UV * tam_px;  // píxeles de la pantalla (el papel no se mueve)
	if (redondo && length(UV - 0.5) > 0.5) discard;

	// --- el papel: crema con manchas suaves y grano
	float mancha = manchas(sp * 0.008);
	vec3 col = mix(PAPEL, PAPEL_SOMBRA, smoothstep(0.5, 0.85, mancha) * 0.55);
	col *= 0.97 + azar(floor(sp)) * 0.05;

	// el borde de lo descubierto tiembla un poco (temblor en metros, pegado al mundo)
	vec2 tiembla = (vec2(ruido(w * 0.04), ruido(w * 0.04 + 17.3)) - 0.5) * 9.0;
	int t = terreno(w + tiembla * 0.5);
	float tinta = 0.0;  // cuánta tinta marrón hay en este punto
	float azul = 0.0;  // cuánta tinta azul

	bool en_barrio = w.x >= 0.0 && w.y >= 0.0 && w.x < barrio_tam.x && w.y < barrio_tam.y;
	if (en_barrio) {
		int b = int(texture(barrio, w / barrio_tam).r * 255.0 + 0.5);
		if (b == 1) {
			tinta = 0.92;  // pared
		} else if (b == 2) {  // dentro de una casa: rayado
			col = mix(col, PAPEL_SOMBRA, 0.25);
			tinta = linea(fract((q.x - q.y) / 5.0) * 5.0 - 2.5, 0.9) * 0.4;
		} else if (b == 3) {  // carretera
			col = mix(col, vec3(0.62, 0.58, 0.5), 0.35);
		} else if (b == 4) {  // acera o camino
			col = mix(col, vec3(0.93, 0.88, 0.75), 0.4);
		} else if (b == 5) {  // agua de la fuente
			col = mix(col, vec3(0.55, 0.68, 0.75), 0.5);
			azul = linea(fract((q.y + sin(q.x * 0.5)) / 5.0) * 5.0 - 2.5, 0.9) * 0.6;
		}
	} else if (t == 2) {  // BOSQUE: arbolitos (un círculo con tronco), uno por celda de 14 px
		col = mix(col, vec3(0.6, 0.66, 0.45), 0.28);
		vec2 vecinas[5] = {vec2(0.0), vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0)};
		for (int k = 0; k < 5; k++) {  // mira la celda y sus vecinas (los árboles se pisan un poco)
			vec2 celda = floor(q / 14.0) + vecinas[k];
			vec2 h = azar2(celda);
			if (h.x > 0.85) continue;
			vec2 c = (celda + 0.2 + h * 0.6) * 14.0;
			if (terreno(c / px_por_metro + tiembla * 0.5) != 2) continue;
			vec2 d = q - c;
			float r = 3.0 + h.y * 1.6;
			float copa = linea(length(d + vec2(0.0, r * 0.5)) - r, 1.1);
			float tronco = (abs(d.x) < 0.6 && d.y > 0.2 && d.y < 3.5) ? 1.0 : 0.0;
			tinta = max(tinta, max(copa, tronco) * 0.8);
		}
	} else if (t == 3) {  // CAMPO: parcelas rayadas, cada una en una dirección
		col = mix(col, vec3(0.92, 0.82, 0.55), 0.3);
		vec2 parcela = floor(q / 46.0);
		float h = azar(parcela);
		vec2 dir = h < 0.33 ? vec2(1.0, 0.0) : (h < 0.66 ? vec2(0.7, 0.7) : vec2(0.0, 1.0));
		float s = dot(q, dir);
		tinta = linea(fract(s / 6.0) * 6.0 - 3.0, 0.8) * 0.33;
		vec2 f = fract(q / 46.0) * 46.0;  // linde entre parcelas
		tinta = max(tinta, linea(min(f.x, f.y), 0.8) * 0.3);
	} else if (t == 4) {  // SECARRAL: puntitos
		col = mix(col, vec3(0.82, 0.7, 0.52), 0.25);
		vec2 celda = floor(q / 6.0);
		vec2 h = azar2(celda);
		if (h.x < 0.45) {
			float d = length(q - (celda + 0.2 + h * 0.6) * 6.0);
			tinta = (1.0 - smoothstep(0.5, 1.2, d)) * 0.55;
		}
	} else if (t == 5) {  // LAGO: agua azul con olas
		col = mix(col, vec3(0.6, 0.72, 0.78), 0.55);
		float fila = floor((q.y + sin(q.x * 0.3) * 1.3) / 9.0);
		float y = fract((q.y + sin(q.x * 0.3) * 1.3) / 9.0) * 9.0 - 4.5;
		float trozo = step(0.5, fract(q.x / 28.0 + azar(vec2(fila, 3.0))));
		azul = linea(y, 0.9) * trozo * 0.7;
		// orilla: si al lado ya no es lago, una línea azul
		float paso = 1.6 / px_por_metro;
		if (terreno(w + tiembla * 0.5 + vec2(paso, 0.0)) != 5 || terreno(w + tiembla * 0.5 - vec2(paso, 0.0)) != 5
				|| terreno(w + tiembla * 0.5 + vec2(0.0, paso)) != 5 || terreno(w + tiembla * 0.5 - vec2(0.0, paso)) != 5)
			azul = 0.9;
	} else if (t == 6) {  // terreno pelado (la fábrica): gris punteado
		col = mix(col, vec3(0.7, 0.66, 0.6), 0.35);
		vec2 celda = floor(q / 4.0);
		if (azar(celda) < 0.3) tinta = 0.25;
	} else {  // PRADERA: alguna matita suelta
		vec2 celda = floor(q / 17.0);
		vec2 h = azar2(celda);
		if (h.x < 0.22) {
			vec2 d = q - (celda + 0.25 + h * 0.5) * 17.0;
			float v = linea(abs(d.x) * 0.8 + d.y * 0.6, 0.8) * step(abs(d.x), 2.0) * step(-1.0, d.y);
			tinta = v * 0.45;
		}
	}
	col = mix(col, TINTA, clamp(tinta, 0.0, 1.0));
	col = mix(col, AZUL, clamp(azul, 0.0, 1.0));

	// --- lo no descubierto: negro, con un borde irregular entintado
	vec2 uv_m = (w + tiembla - tex_origen) / tex_metros;
	float m = (uv_m.x < 0.0 || uv_m.y < 0.0 || uv_m.x > 1.0 || uv_m.y > 1.0) ? 0.0 : texture(mascara, uv_m).r;
	m += (ruido(w * 0.11) - 0.5) * 0.35;
	float visto = smoothstep(0.42, 0.56, m);
	float borde = smoothstep(0.3, 0.46, m) * (1.0 - smoothstep(0.5, 0.62, m));
	col = mix(col, TINTA, borde * 0.75);
	vec3 negro = NEGRO + vec3(0.03, 0.025, 0.02) * manchas(sp * 0.02);
	col = mix(negro, col, visto);

	float alfa = opacidad;
	if (redondo) {
		float r = length(UV - 0.5);
		col *= 1.0 - smoothstep(0.36, 0.5, r) * 0.25;
		alfa *= 1.0 - smoothstep(0.485, 0.5, r);
	} else {
		// bordes del papel gastados: más oscuros, con alguna quemadura
		vec2 e = min(UV, 1.0 - UV) * tam_px;
		float lejos_borde = min(e.x, e.y) + (ruido(sp * 0.05) - 0.5) * 18.0;
		col *= mix(0.55, 1.0, smoothstep(0.0, 60.0, lejos_borde));
	}
	COLOR = vec4(col, alfa);
}
