shader_type spatial;
// SUELO DEL CAMPO: mezcla ocho texturas (pasto, pasto seco, tierra, suelo de bosque, arena,
// secarral, grava y roca) según lo que diga cada vértice (scripts/3d/relieve.gd).
// - Los bordes entre capas se rompen con ruido, para que no se vean líneas rectas.
// - La roca aparece sola donde el suelo es empinado.
// - Solo se leen las texturas de las capas que hay en ese punto (normalmente dos o tres).
// En las texturas de relieve, rojo y verde son el mapa de normales y azul es la aspereza.

global uniform float noche;
#include "res://shaders/nieve.gdshaderinc"
#include "res://shaders/lluvia_mundo.gdshaderinc"
uniform sampler2DArray capas_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray capas_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float escalas[8];
uniform float fuerza_relieve = 1.1;
uniform float mojado = 0.0;  // lluvia (0..1)
uniform float sendas = 0.0;  // 1 con la red de caminos nueva: lo pisado tapa también la roca de las laderas
uniform vec4 excavar = vec4(0.0);  // el jugador, si va por un túnel (w = 1): ver vertex()

varying vec3 pos_mundo;
varying vec3 normal_mundo;
varying vec4 mezcla_a;  // pasto seco, tierra, bosque, arena
varying vec4 mezcla_b;  // secarral, grava, humedad, mojado

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Dentro de un túnel la cámara mira desde arriba y desde el sur (+Z): el terreno que queda en medio
	// se baja por debajo de su línea de visión (que sube 1,24 m por metro), solo alrededor del jugador.
	if (excavar.w > 0.5) {
		vec2 d = pos_mundo.xz - excavar.xz;
		float tope = excavar.y + 0.3 + max(d.y, 0.0) * 0.7 + max(abs(d.x) - 14.0, 0.0) * 2.0;
		if (d.y > -1.0) {
			VERTEX.y -= max(pos_mundo.y - tope, 0.0);
			pos_mundo.y = min(pos_mundo.y, tope);
		}
	}
	normal_mundo = NORMAL;
	mezcla_a = COLOR;
	mezcla_b = CUSTOM0;
	// Las texturas van "pegadas al mundo" (mirando desde arriba): la tangente es el eje X
	vec3 t = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	TANGENT = t;
	BINORMAL = cross(NORMAL, t);
}

// Suma una capa por encima de lo que ya hay. "queda" es cuánto se ve todavía de lo de debajo:
// se recorren las capas de ARRIBA hacia abajo y en cuanto lo de encima tapa todo, no se leen más
// texturas (así en cada punto se leen solo las 2 o 3 capas que se ven).
void capa(int i, float peso, vec2 uv, vec2 dx, vec2 dy, inout vec3 color, inout vec3 relieve, inout float queda) {
	float w = peso * queda;
	if (w < 0.004) {
		return;
	}
	float e = escalas[i];
	// (la textura va un poco estirada y corrida según el sitio: de lejos no se le ve la cuadrícula)
	uv += 1.5 * sin(uv.yx * vec2(0.19, 0.23) + sin(uv * 0.11 + 1.3) * 2.0);
	vec3 donde = vec3(uv * e, float(i));
	color += textureGrad(capas_color, donde, dx * e, dy * e).rgb * w;
	relieve += textureGrad(capas_relieve, donde, dx * e, dy * e).rgb * w;
	queda *= 1.0 - peso;
}

float borde(float peso, float n) {
	return smoothstep(0.3, 0.7, peso + n);
}

void fragment() {
	vec2 uv = pos_mundo.xz;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float n_fino = texture(ruido, uv * 0.047).r;
	float n_grande = texture(ruido, uv * 0.0063 + vec2(0.37, 0.11)).r;
	float n = (n_fino - 0.5) * 0.75;

	vec3 color = vec3(0.0);
	vec3 relieve = vec3(0.0);
	float queda = 1.0;
	float pendiente = 1.0 - normalize(normal_mundo).y;
	// De arriba (roca, grava...) hacia abajo (pasto): el mismo orden de antes, al revés
	float roca = smoothstep(0.07, 0.15, pendiente + (n_fino - 0.5) * 0.05);
	roca *= 1.0 - 0.85 * sendas * smoothstep(0.35, 0.8, mezcla_a.g + n * 0.5);
	capa(7, roca, uv, dx, dy, color, relieve, queda);
	capa(6, borde(mezcla_b.g, n * 0.6), uv, dx, dy, color, relieve, queda);
	capa(2, borde(mezcla_a.g, n), uv, dx, dy, color, relieve, queda);
	capa(4, borde(mezcla_a.a, n), uv, dx, dy, color, relieve, queda);
	capa(5, borde(mezcla_b.r, n), uv, dx, dy, color, relieve, queda);
	capa(3, borde(mezcla_a.b, n), uv, dx, dy, color, relieve, queda);
	capa(1, borde(mezcla_a.r, n), uv, dx, dy, color, relieve, queda);
	capa(0, 1.0, uv, dx, dy, color, relieve, queda);

	// Manchas grandes (zonas más claras y más oscuras) y tinte según la humedad: seco = amarillento
	color *= mix(0.88, 1.1, n_grande);
	color *= mix(vec3(1.03, 1.0, 0.88), vec3(0.9, 1.03, 0.88), mezcla_b.b);
	// Tierra mojada junto al agua (lote 5): más oscura y brillante
	float barro = max(mezcla_b.a, mojado * 0.5);
	color = mix(color, color * vec3(0.45, 0.4, 0.36), barro);
	// Charcos en los huecos llanos (lluvia_mundo)
	float hueco = lluvia_mundo.y > 0.01 ? texture(ruido, uv * 0.05 + vec2(0.9, 0.2)).r * 0.75 + n_fino * 0.25 - (dot(color, vec3(0.33)) - 0.12) * 0.16 : 0.0;  // (las matas claras asoman)
	float asp = mix(relieve.b, 0.3, barro);
	float charco = lluvia_charco(uv, hueco, smoothstep(0.05, 0.012, pendiente) * mix(0.8, 1.0, max(mezcla_a.g, mezcla_a.b)), length(VERTEX), color, relieve.rg, asp);
	// Nieve: tapa el suelo; las pisadas la aprietan y dejan ver algo de tierra
	float nevado = nieve_tapa(pos_mundo, normalize(normal_mundo), nieve_sitio(pos_mundo)) * (1.0 - barro * 0.8);
	float fuerza = mix(fuerza_relieve, 1.0, charco);
	if (nevado > 0.0) {
		vec3 h = nieve_pisada(uv);
		color = mix(color, nieve_color(pos_mundo, noche) * (1.0 - h.x * 0.42), nevado * (1.0 - h.x * 0.3));
		relieve = mix(relieve, vec3(0.5 + (n_fino - 0.5) * 0.35, 0.5, 0.85), nevado * 0.85);
		relieve.rg += h.yz * vec2(0.8, -0.8) * nevado;
		fuerza = mix(fuerza, 1.0, nevado);
	}
	ALBEDO = color;
	ROUGHNESS = mix(asp, relieve.b, nevado);
	NORMAL_MAP = vec3(relieve.rg, 1.0);
	NORMAL_MAP_DEPTH = fuerza;
}
