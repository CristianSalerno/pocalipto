shader_type spatial;
// PASTO 3D (lote 2 de MUNDO_VIVO.md). Cada instancia es una mata de briznas. Las matas forman una
// rejilla fija alrededor de la cámara (scripts/3d/pasto_vivo.gd mueve la rejilla a saltos de una casilla),
// y cada mata decide AQUÍ, según su sitio en el mundo, si existe, cuánto mide y hacia dónde mira.
// Así sale siempre igual en el mismo sitio y la CPU casi no trabaja.
// - datos: textura de 2 m por píxel alrededor del jugador (rojo altura, verde cuánto pasto,
//   azul seco, alfa alto). La arma pasto_vivo.gd con lo que calculó relieve.gd.
// - barrio: máscara de 1 m por píxel (1 = hierba) para el barrio, que no tiene relieve.
// - viento: variables globales de MundoVivo (dirección, fuerza y tiempo del viento).
// - pisadas: hasta 8 cosas (jugador, vehículos, infectados) que aplastan el pasto al pasar.
render_mode cull_disabled, specular_schlick_ggx;
#include "res://shaders/borde.gdshaderinc"

global uniform float noche;
#include "res://shaders/nieve.gdshaderinc"
#include "res://shaders/lluvia_mundo.gdshaderinc"
global uniform vec2 viento_direccion;
global uniform float viento_fuerza;
global uniform float viento_tiempo;

uniform sampler2D datos : filter_linear, repeat_disable;
uniform vec2 datos_origen;  // esquina del mundo (x, z) del píxel 0
uniform float datos_tam = 96.0;  // píxeles por lado
uniform float datos_paso = 2.0;  // metros por píxel
uniform sampler2D barrio : filter_linear, repeat_disable;
uniform vec2 barrio_tam = vec2(1.0);  // metros (el barrio empieza en 0, 0)
uniform bool con_barrio = false;

uniform float paso_rejilla = 0.3;  // metros entre matas
uniform float radio_dentro = 0.0;  // las matas más cerca que esto no se dibujan (las pone el anillo de dentro)
uniform float radio_fuera = 14.0;
// SIN CÍRCULO (26/12/2026): cada mata entra y sale a su propia distancia, dentro de una franja ancha
// que comparten los dos anillos vecinos. Así no se ve ninguna línea que te siga.
uniform float dentro_fin = 0.0;  // hasta aquí van apareciendo las matas de este anillo
uniform float fuera_ini = 5.0;  // desde aquí van desapareciendo
uniform float ancho_borde = 2.0;  // metros que tarda cada mata en crecer o encogerse
uniform float tam_mata = 1.0;  // las matas lejanas son más grandes (hay menos)
uniform vec3 camara;
uniform vec4 pisadas[8];  // xyz = dónde, w = radio (0 = nada)
uniform bool con_pisadas = true;
uniform bool tupido = false;  // pasto tupido: matas de pasto alto y espeso, y claros, por manchas

uniform vec3 color_raiz : source_color = vec3(0.13, 0.16, 0.05);
uniform vec3 color_verde : source_color = vec3(0.37, 0.46, 0.15);
uniform vec3 color_tierno : source_color = vec3(0.45, 0.52, 0.17);  // manchas de pasto nuevo, más claro
uniform vec3 color_seco : source_color = vec3(0.6, 0.53, 0.3);
uniform vec3 color_trigo : source_color = vec3(0.72, 0.58, 0.28);

varying float v_alto;
varying vec3 v_color;
varying float v_brillo;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec4 leer_datos(vec2 xz) {
	vec2 uv = (xz - datos_origen) / datos_paso + 0.5;
	return texture(datos, uv / datos_tam);
}

void vertex() {
	vec3 raiz = MODEL_MATRIX[3].xyz;  // sitio de la mata en la rejilla (ya en el mundo)
	vec2 celda = floor(raiz.xz / paso_rejilla + 0.5);
	float a1 = azar(celda);
	float a2 = azar(celda + 17.3);
	float a3 = azar(celda + 41.9);
	vec2 sitio = (celda + vec2(a1, a2) - 0.5) * paso_rejilla;  // un poco movida, para que no se vea la rejilla

	vec4 d = leer_datos(sitio);
	float alto_suelo = d.r;
	float cuanto = d.g;
	float seco = d.b;
	float alto = d.a;
	if (con_barrio && sitio.x > 0.0 && sitio.y > 0.0 && sitio.x < barrio_tam.x && sitio.y < barrio_tam.y) {
		cuanto = texture(barrio, sitio / barrio_tam).r;
		alto_suelo = -0.01;
		seco = 0.25;
		alto = 0.3;
	} else if (con_barrio) {
		// Alrededor del barrio el pasto sigue de largo y se va perdiendo a manchas: no se corta en el límite del mapa
		vec2 lejania = max(max(-sitio, sitio - barrio_tam), vec2(0.0));
		float sigue = step(length(lejania), 11.0 * azar(celda + 5.7) * (0.5 + 0.5 * sin(sitio.x * 0.7 + 1.3) * sin(sitio.y * 0.6)) + 1.5);  // cada mata, su propio límite
		if (sigue > 0.0) {
			float del_barrio = texture(barrio, clamp(sitio, vec2(0.5), barrio_tam - 0.5) / barrio_tam).r * sigue;
			alto = max(alto, 0.3 * step(0.01, del_barrio));
			cuanto = max(cuanto, del_barrio);
		}
	}
	float matorral = 0.0;  // 0..1: cuánto de "pasto alto y espeso" hay aquí (solo con tupido)
	float ancho_tipo = 1.0;  // tipos de pasto: cuánto más anchas son las briznas
	float alto_tipo = 1.0;
	vec3 tinte = vec3(1.0);
	if (tupido && cuanto > 0.05) {
		// TIPOS DE PASTO por manchas de unos 5 m que se mezclan en el borde (cada mata elige con un poco de azar):
		//   0 fino y mediano · 1 ancho y bajo (casi alfombra) · 2 espigas altas y finas · 3 mata ancha y alta
		vec2 qt = sitio / 5.3 + vec2(13.0, 7.0);
		vec2 ft = smoothstep(0.0, 1.0, fract(qt));
		float nt = mix(mix(azar(floor(qt)), azar(floor(qt) + vec2(1, 0)), ft.x),
			mix(azar(floor(qt) + vec2(0, 1)), azar(floor(qt) + vec2(1, 1)), ft.x), ft.y);
		float tipo = floor(clamp(nt + (a2 - 0.5) * 0.3, 0.0, 0.999) * 4.0);  // el azar de cada mata mezcla los bordes
		if (tipo < 0.5) { ancho_tipo = 1.0; alto_tipo = 1.0; tinte = vec3(1.0); }
		else if (tipo < 1.5) { ancho_tipo = 1.9; alto_tipo = 0.6; tinte = vec3(0.9, 1.05, 0.85); }
		else if (tipo < 2.5) { ancho_tipo = 0.65; alto_tipo = 1.7; tinte = vec3(1.12, 1.05, 0.8); }
		else { ancho_tipo = 1.5; alto_tipo = 1.35; tinte = vec3(0.85, 0.95, 0.8); }
		// Casi nunca se ve el suelo: donde hay pasto, hay mucho
		cuanto = mix(cuanto, 1.0, 0.6);
		// Junto a casas, calles y veredas (en el barrio), cortito: se mira si a 1,5 m deja de haber pasto
		if (con_barrio && sitio.x > 0.0 && sitio.y > 0.0 && sitio.x < barrio_tam.x && sitio.y < barrio_tam.y) {
			float m1 = min(texture(barrio, (sitio + vec2(1.5, 0.0)) / barrio_tam).r, texture(barrio, (sitio - vec2(1.5, 0.0)) / barrio_tam).r);
			float m2 = min(texture(barrio, (sitio + vec2(0.0, 1.5)) / barrio_tam).r, texture(barrio, (sitio - vec2(0.0, 1.5)) / barrio_tam).r);
			float junto = 1.0 - min(m1, m2);
			alto_tipo *= mix(1.0, 0.35, junto);
			ancho_tipo *= mix(1.0, 0.8, junto);
		}
		// Lejos del barrio, en el campo, cada vez más alto (hasta casi el doble a 80 m)
		if (con_barrio) {
			vec2 fuera = max(max(-sitio, sitio - barrio_tam), vec2(0.0));
			alto_tipo *= mix(1.0, 1.8, smoothstep(8.0, 80.0, length(fuera)));
		}
		// Manchas suaves de unos 7 m: unas son matorral espeso y alto, otras pasto bajo y algún claro
		vec2 q = sitio / 7.0;
		vec2 f = smoothstep(0.0, 1.0, fract(q));
		float n = mix(mix(azar(floor(q)), azar(floor(q) + vec2(1, 0)), f.x),
			mix(azar(floor(q) + vec2(0, 1)), azar(floor(q) + vec2(1, 1)), f.x), f.y);
		matorral = smoothstep(0.45, 0.8, n);
		cuanto = clamp(cuanto * mix(0.55, 1.6, n), 0.0, 1.0);
		cuanto = mix(cuanto, 1.0, matorral);  // en el matorral no hay huecos
		alto = alto * mix(0.9, 2.0, matorral) * alto_tipo;
	}
	// Campo de cultivo (alto > 1,5): trigo abandonado en hileras, alto y dorado
	float trigo = step(1.5, alto);
	if (trigo > 0.5) {
		float fila = abs(fract(sitio.x / 1.15) - 0.5);  // 0,5 = en la hilera
		cuanto *= step(0.36, fila);
		alto = 2.1 + (alto - 2.0);
	}
	// Más lejos, menos matas (pero más grandes), y en el borde se encogen hasta desaparecer
	float lejos = length(sitio - camara.xz);
	vec2 qb = sitio / 3.7;
	vec2 fb = smoothstep(0.0, 1.0, fract(qb));
	float nb = mix(mix(azar(floor(qb)), azar(floor(qb) + vec2(1, 0)), fb.x),
		mix(azar(floor(qb) + vec2(0, 1)), azar(floor(qb) + vec2(1, 1)), fb.x), fb.y);
	float suerte = clamp(azar(celda + 77.0) * 0.65 + nb * 0.35, 0.0, 1.0);
	float salida = mix(fuera_ini + ancho_borde, radio_fuera, suerte);
	float borde = 1.0 - smoothstep(salida - ancho_borde, salida, lejos);
	float entrada = mix(radio_dentro, dentro_fin, suerte);
	float dentro = smoothstep(entrada, entrada + ancho_borde, lejos);
	if (radio_dentro <= 0.0) dentro = 1.0;
	// Mancha: zonas con más y con menos pasto aunque los datos digan lo mismo
	float mancha = tupido ? 1.0 : azar(floor(sitio / 3.1)) * 0.35 + 0.65;
	bool existe = a3 < cuanto * mancha && borde > 0.02 && dentro > 0.02;
	// ALTURA MÁXIMA (22/12/2026): hasta la rodilla crece libre; de ahí para arriba se va frenando. Tope de unos
	// 0,6 m en el barrio y 0,85 m en el campo; solo algún manchón raro (1 de cada 60) llega a 1,2 m.
	// (Antes se multiplicaba todo con todo y salían matas más altas que una persona.)
	float libre = (0.2 + alto * 0.48) * (0.75 + a1 * 0.5);
	float tope = 0.6;
	if (con_barrio) {
		vec2 afuera = max(max(-sitio, sitio - barrio_tam), vec2(0.0));
		tope = mix(0.6, 0.85, smoothstep(8.0, 80.0, length(afuera)));
	}
	if (trigo > 0.5) tope = 1.0;
	else if (azar(floor(sitio / 2.6) + vec2(31.0, 7.0)) > 0.984) tope += 0.35;
	float metros = libre <= 0.4 ? libre : 0.4 + (tope - 0.4) * (1.0 - exp(-(libre - 0.4) / 0.6));
	// Nieve: tapa el pasto bajo; el alto asoma, con la punta blanca
	float nevado = nieve_sitio(vec3(sitio.x, alto_suelo, sitio.y));
	if (nevado > 0.0) {
		float hondo = nevado * mix(0.2, 0.42, azar(celda + 63.1));
		metros = max(metros - hondo, 0.0);
		if (metros < 0.05 || azar(celda + 9.7) < nevado * 0.6) existe = false;
	}
	// La altura crece poquito a poco con la distancia, igual en todos los anillos (antes daba un salto en cada uno)
	float tam_alto = mix(1.0, 1.25, smoothstep(5.0, 32.0, lejos));
	float escala = existe ? metros * tam_alto * min(borde, dentro) : 0.0;
	// RENDIMIENTO (21/12/2026): si la mata no existe, se aplasta a un punto YA (el mismo punto en que
	// terminaba antes) sin calcular viento, pisadas ni color: no se ve nada y la tarjeta se ahorra
	// la mayor parte del trabajo en las calles, las casas y los claros.
	if (escala <= 0.0) {
		VERTEX = vec3(sitio.x - raiz.x, alto_suelo - 0.03 - raiz.y, sitio.y - raiz.z);
		v_color = vec3(0.0);
		v_alto = 0.0;
		v_brillo = 0.0;
	} else {
		// Girar la mata (en el sitio) y escalarla
		float giro = a2 * 6.2832;
		mat2 r = mat2(vec2(cos(giro), sin(giro)), vec2(-sin(giro), cos(giro)));
		vec3 v = VERTEX;
		v.xz = r * v.xz;
		float ancho = mix(0.8, libre * tam_mata * min(borde, dentro), 0.5) * step(0.001, escala) * (1.0 + matorral * 1.3) * ancho_tipo;  // matorral y tipos anchos: tapan el suelo  // escala 0 = la mata no existe (se aplasta a un punto)
		v *= vec3(ancho, escala, ancho);
		float h = UV.y;  // 0 en la base de la brizna, 1 en la punta

		// Viento: olas que recorren el campo en la dirección del viento, más un temblor fino
		vec2 dir = normalize(viento_direccion + vec2(0.0001));
		float ola = sin(dot(sitio, dir) * 0.32 - viento_tiempo * 2.2) * 0.5 + 0.5;
		float ola2 = sin(dot(sitio, dir.yx) * 0.9 + viento_tiempo * 4.7 + a1 * 6.0);
		float empuje = (0.12 + viento_fuerza * (0.35 + ola * 0.85)) * h * h;
		vec2 doblar = dir * empuje + vec2(ola2, -ola2) * 0.03 * h;
		doblar *= mix(1.0, 0.35, smoothstep(12.0, 40.0, lejos));  // a lo lejos se mueve menos, sin corte
		// Pisadas: el pasto se aparta y se acuesta alrededor de lo que pasa por encima
		float aplastado = 0.0;
		for (int i = 0; i < 8; i++) {
			if (!con_pisadas || pisadas[i].w <= 0.0) continue;
			vec2 hacia = sitio - pisadas[i].xz;
			float dist = length(hacia);
			float k = 1.0 - smoothstep(pisadas[i].w * 0.4, pisadas[i].w, dist);
			k *= step(abs(pisadas[i].y - alto_suelo), 1.5);
			if (k > 0.0) {
				doblar += normalize(hacia + vec2(0.001)) * k * 0.6 * h;
				aplastado = max(aplastado, k);
			}
		}
		v.xz += doblar * escala;
		v.y *= 1.0 - aplastado * 0.65;
		v.y -= length(doblar) * h * 0.35 * escala;  // al doblarse, la punta baja

		VERTEX = v + vec3(sitio.x - raiz.x, alto_suelo - 0.03 - raiz.y, sitio.y - raiz.z);
		// Luz como el suelo (casi hacia arriba): así el pasto no se ve rayado
		vec2 n_xz = r * NORMAL.xz;
		NORMAL = normalize(mix(vec3(n_xz.x, NORMAL.y, n_xz.y), vec3(0.0, 1.0, 0.0), 0.75));

		float tono = a1 * 0.25 - 0.1;
		// Manchas grandes de tono (unas más tiernas, otras más secas), para que no sea una alfombra pareja
		vec2 m = sitio / 9.0;
		float mancha_tono = mix(mix(azar(floor(m)), azar(floor(m) + vec2(1, 0)), smoothstep(0.0, 1.0, fract(m.x))),
			mix(azar(floor(m) + vec2(0, 1)), azar(floor(m) + vec2(1, 1)), smoothstep(0.0, 1.0, fract(m.x))), smoothstep(0.0, 1.0, fract(m.y)));
		vec3 verde = mix(color_verde, color_tierno, mancha_tono);
		vec3 punta = mix(verde, color_seco, clamp(seco + (a3 - 0.5) * 0.35 + (mancha_tono - 0.5) * 0.25, 0.0, 1.0)) * (1.0 + tono);
		punta = mix(punta, color_trigo * (1.0 + tono), trigo);
		punta *= tinte;  // cada tipo de pasto tiene su tono
		v_color = mix(punta, vec3(0.70, 0.74, 0.80) * mix(1.0, 0.42, noche), nevado * 0.75);
		v_alto = h;
		v_brillo = ola * viento_fuerza * 0.35;  // las olas de viento brillan un poco (se ve el revés de las hojas)
	}
}

void fragment() {
	vec3 c = mix(color_raiz, v_color, smoothstep(0.0, 0.85, v_alto));
	ALBEDO = c * (1.0 + v_brillo);
	ROUGHNESS = mix(0.85, 0.38, lluvia_mundo.x * v_alto);  // mojado (lluvia_mundo): puntas con brillo
	SPECULAR = mix(0.25, 0.5, lluvia_mundo.x * v_alto);
	ALBEDO *= 1.0 - 0.22 * lluvia_mundo.x;
	BACKLIGHT = c * 0.6 * mas_contraluz(VIEW, INV_VIEW_MATRIX);  // la luz atraviesa las briznas a contraluz
	AO = mix(0.45, 1.0, v_alto);
	AO_LIGHT_AFFECT = 0.4;
}
