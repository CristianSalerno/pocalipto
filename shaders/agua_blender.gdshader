shader_type spatial;
// AGUA NUEVA (interruptor "agua_blender"): mar, río, lagos, piscinas y fuentes.
// Las olas NO se inventan aquí: salen del modificador Ocean de Blender, horneadas en láminas que se
// repiten sin costura (tools/agua/hornear_olas.py -> assets/agua). Encima lleva:
//   - Refracción, y el fondo que se apaga y se tiñe con los metros de agua que cruza la mirada.
//   - Cáusticas horneadas con las MISMAS olas de la superficie (idea de Evan Wallace, MIT).
//   - Luz propia (light): brillo GGX con Fresnel del agua y luz que atraviesa las crestas, para el sol,
//     la luna, las farolas y la linterna (idea de 2Retr0/GodotOceanWaves, MIT). De noche, lo que no
//     tiene luz cerca queda negro de verdad.
//   - Ondas vivas alrededor del jugador (scripts/3d/agua_ondas.gd): chocan, se cruzan y se apagan.
//   - Espuma donde la ola se pliega, en la rompiente y donde el agua toca algo.
// Tiene los mismos parámetros que shaders/agua.gdshader (la de antes): se cambia una por otra.
render_mode blend_mix, depth_draw_always, cull_back, specular_schlick_ggx, diffuse_burley;
#include "reflejo_cielo.gdshaderinc"

uniform sampler2D tex_pantalla : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_profundidad : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D ruido_espuma : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray tex_mar : filter_linear_mipmap, repeat_enable;  // altura, pendientes, espuma
uniform sampler2DArray tex_picada : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray tex_calma : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray tex_mar_altura : filter_linear, repeat_enable;  // la forma gruesa, para la malla
uniform sampler2DArray tex_causticas : filter_linear_mipmap, repeat_enable;
uniform vec4 dat_mar = vec4(80.0, 8.0, 0.45, 0.17);  // metros, segundos, altura y pendiente máximas
uniform vec4 dat_picada = vec4(11.0, 5.0, 0.088, 0.186);
uniform vec4 dat_calma = vec4(6.0, 6.0, 0.035, 0.127);
uniform float alto_mar_altura = 0.45;
uniform float tope_causticas = 4.0;
uniform vec3 dir_sol = vec3(0.3, 0.8, 0.3);  // hacia el sol
uniform float lluvia = 0.0;

// Las ondas vivas: una imagen de 256 × 256 (altura, velocidad) que sigue al jugador
uniform sampler2D ondas_vivas : hint_default_black, filter_linear, repeat_disable;
uniform vec4 zona_ondas = vec4(0.0);  // esquina x, z; metros que mide; 1 = encendidas

uniform float t = 0.0;  // reloj propio (segundos), lo avanza agua.gd
uniform float luz_dia = 1.0;  // 0 noche, 1 día (cáusticas y color del agua)
uniform float luz_ambiente = 1.0;
uniform vec3 color_luz : source_color = vec3(1.0, 0.95, 0.85);
uniform float refraccion = 0.04;
uniform vec4 ondas[16];  // x, z, nacimiento (t), fuerza
uniform vec4 estelas[2];  // x, z, fuerza, radio: lo que se mueve dentro del agua (el jugador)

// Cada trozo de agua puede tener su carácter (la fuente, clara; el lago, turbio)
// Los barcos: dentro del casco no se dibuja el agua (si no, se ve atravesando el piso)
uniform int cuantos_cascos = 0;
uniform vec4 cascos[4];  // x, z, seno y coseno del giro
uniform vec4 cascos_z[4];  // principio y final a lo largo (z del barco)
uniform float mangas[64];  // medio ancho del casco en 16 cortes, un barco detrás de otro

instance uniform vec3 color_claro : source_color = vec3(0.30, 0.52, 0.46);
instance uniform vec3 color_hondo : source_color = vec3(0.025, 0.10, 0.11);
instance uniform float absorcion = 1.1;  // cuánto se apaga el fondo por cada metro de agua
instance uniform float olas = 0.0;  // altura (m) de las olas de verdad (lagos)
instance uniform float espuma = 1.0;
instance uniform float ancho_espuma = 0.22;  // metros de agua en los que hay espuma de orilla

varying vec3 pos_mundo;
varying float v_fuera;  // metros tierra adentro (0..4; solo junto al mar): ahí la lámina se apaga
varying float v_paso;  // cuánta luz atraviesa la cresta de la ola (para light)
varying vec3 v_mar;  // MAR (MS-09; en lagos y fuentes, 0): cuánto es mar, metros a la orilla, cuánto rompe


// LUNA EN EL AGUA (MS-09; 0 si no hay mar): el camino de destellos y un reflejo tenue del cielo
uniform float luna_agua = 0.0;
uniform vec3 dir_luna = vec3(0.0, 0.5, -0.86);

vec3 brillo_luna(vec3 hacia_ojo, vec3 n) {
	vec3 r = reflect(-hacia_ojo, n);
	float d = max(dot(r, dir_luna), 0.0);
	float fres = 0.04 + 0.96 * pow(1.0 - max(dot(hacia_ojo, n), 0.0), 5.0);
	return vec3(0.62, 0.74, 1.0) * (pow(d, 9.0) * 0.045 + pow(d, 70.0) * 0.22 + pow(d, 700.0) * 1.6) * luna_agua
		+ vec3(0.042, 0.066, 0.110) * (0.22 + 1.2 * fres) * luna_agua;
}

const vec3 MAR_CLARO = vec3(0.105, 0.27, 0.27);
const vec3 MAR_HONDO = vec3(0.006, 0.030, 0.045);

vec3 mundo_desde_profundidad(vec2 suv, float d, mat4 inv_proj, mat4 inv_vista) {
	vec4 ndc = vec4(suv * 2.0 - 1.0, d, 1.0);
	vec4 v = inv_proj * ndc;
	v.xyz /= v.w;
	return (inv_vista * vec4(v.xyz, 1.0)).xyz;
}

float prof_vista(vec2 suv, float d, mat4 inv_proj) {
	vec4 v = inv_proj * vec4(suv * 2.0 - 1.0, d, 1.0);
	return v.z / v.w;
}

// Un cuadro de una lámina, fundido con el siguiente. Devuelve altura (m), pendientes y espuma.
vec4 capa(sampler2DArray tex, vec2 p, vec4 dat) {
	float f = fract(t / dat.y) * 64.0;
	float a = floor(f);
	vec2 uv = p / dat.x;
	vec4 c = mix(texture(tex, vec3(uv, a)), texture(tex, vec3(uv, mod(a + 1.0, 64.0))), f - a);
	return vec4((c.r * 2.0 - 1.0) * dat.z, (c.gb * 2.0 - 1.0) * dat.w, c.a);
}

// La altura del mar: LA MISMA cuenta que ola() en scripts/3d/mar/costa.gd (los barcos flotan con ella).
float ola_mar(vec2 p) {
	float f = fract(t / dat_mar.y) * 64.0;
	float a = floor(f);
	vec2 uv = p / dat_mar.x;
	float h = mix(textureLod(tex_mar_altura, vec3(uv, a), 0.0).r, textureLod(tex_mar_altura, vec3(uv, mod(a + 1.0, 64.0)), 0.0).r, f - a);
	return (h * 2.0 - 1.0) * alto_mar_altura;
}

float viva(vec2 uv) {
	return textureLod(ondas_vivas, uv, 0.0).r;
}

// La rompiente: crestas que vienen hacia la orilla (d = metros a la orilla). 0..1
float rompiente(vec2 p, float d) {
	float corre = sin(p.x * 0.045) * 1.3 + sin(p.x * 0.019 + 2.0) * 1.7;  // no llegan todas a la vez
	float s = 0.5 + 0.5 * sin(d * 0.55 + t * 0.8 + corre);
	return pow(s, 5.0) * smoothstep(26.0, 13.0, d) * smoothstep(-1.5, 2.5, d);
}

bool dentro_de_un_casco(vec2 p) {
	for (int i = 0; i < cuantos_cascos; i++) {
		vec2 d = p - cascos[i].xy;
		float s = cascos[i].z;
		float c = cascos[i].w;
		float z = d.x * s + d.y * c;
		float k = (z - cascos_z[i].x) / (cascos_z[i].y - cascos_z[i].x) * 15.0;
		if (k <= 0.0 || k >= 15.0) { continue; }
		int a = int(k);
		float ancho = mix(mangas[i * 16 + a], mangas[i * 16 + a + 1], fract(k));
		if (abs(d.x * c - d.y * s) < ancho) { return true; }
	}
	return false;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_mar = vec3(UV, COLOR.r);
	v_fuera = UV.x > 0.0 ? COLOR.g * 4.0 : 0.0;
	if (UV.x > 0.0) {
		VERTEX.y += ola_mar(w.xz) * smoothstep(2.0, 90.0, UV.y);
		VERTEX.y += rompiente(w.xz, UV.y) * 0.24 * v_mar.z * UV.x;
		VERTEX.y += (0.5 + 0.5 * sin(t * 0.8 + w.x * 0.045)) * 0.09 * UV.x * v_mar.z * smoothstep(16.0, 0.0, UV.y);  // el vaivén en la arena
	}
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// LO QUE HAY EN LA ORILLA, REFLEJADO (interruptor "reflejo_agua"): se sigue el rayo del reflejo por
// la imagen que ya está dibujada (la misma que usa la refracción). No se vuelve a dibujar nada.
// Devuelve el color y, en a, cuánto vale (0 = el rayo no encontró nada: queda el cielo).
vec4 rebote(vec3 desde, vec3 rayo, float dist, float azar, mat4 vista, mat4 proy, mat4 inv_proj) {
	vec3 o = (vista * vec4(desde, 1.0)).xyz;
	vec3 r = mat3(vista) * rayo;
	float paso = max(0.25, dist * 0.03);
	float antes = 0.0;
	float va = paso * (0.4 + 0.6 * azar);
	for (int i = 0; i < 12; i++) {
		vec3 v = o + r * va;
		if (v.z > -0.05) { return vec4(0.0); }
		vec4 cl = proy * vec4(v, 1.0);
		vec2 s = cl.xy / cl.w * 0.5 + 0.5;
		if (s.x < 0.0 || s.x > 1.0 || s.y < 0.0 || s.y > 1.0) { return vec4(0.0); }
		float d = textureLod(tex_profundidad, s, 0.0).r;
		float z = d > 0.0 ? prof_vista(s, d, inv_proj) : -10000.0;
		if (z > v.z && z - v.z < paso * 2.0 + 0.4) {
			for (int k = 0; k < 4; k++) {  // afinar entre el paso anterior y este
				float medio = (antes + va) * 0.5;
				vec3 w = o + r * medio;
				vec4 c2 = proy * vec4(w, 1.0);
				vec2 s2 = c2.xy / c2.w * 0.5 + 0.5;
				float d2 = textureLod(tex_profundidad, s2, 0.0).r;
				if (d2 > 0.0 && prof_vista(s2, d2, inv_proj) > w.z) { va = medio; s = s2; } else { antes = medio; }
			}
			vec2 b = smoothstep(vec2(0.0), vec2(0.12), s) * smoothstep(vec2(0.0), vec2(0.12), 1.0 - s);
			return vec4(textureLod(tex_pantalla, s, 1.0).rgb, b.x * b.y);
		}
		antes = va;
		paso *= 1.35;
		va += paso;
	}
	return vec4(0.0);
}

void fragment() {
	vec3 pos = pos_mundo;
	if (dentro_de_un_casco(pos.xz)) { discard; }
	float dist_camara = length(CAMERA_POSITION_WORLD - pos);

	// --- Las olas de Blender. El viento sopla a rachas: hay manchas lisas y manchas picadas
	float racha = texture(ruido_espuma, pos.xz * 0.0065 + vec2(t * 0.0021, -t * 0.0035)).r;
	racha = smoothstep(0.3, 0.7, racha);
	vec4 calma = capa(tex_calma, pos.xz, dat_calma);
	vec4 picada = vec4(0.0);
	float lago = clamp(olas * 40.0, 0.0, 1.0);  // lago o río (olas > 0); si no, fuente o piscina
	float cuanta_picada = mix(lago * mix(0.45, 1.15, racha), mix(0.7, 1.35, racha), v_mar.x);
	if (cuanta_picada > 0.0) {
		vec2 gira = mat2(vec2(0.921, 0.389), vec2(-0.389, 0.921)) * pos.xz;  // que no se note la rejilla
		picada = capa(tex_picada, gira, dat_picada);
		picada.yz = picada.yz * mat2(vec2(0.921, 0.389), vec2(-0.389, 0.921));
	}
	// Las arrugas más chicas (la misma lámina, tres veces más chica y girada), solo de cerca
	vec2 fina = capa(tex_calma, vec2(pos.z, -pos.x) * 3.1 + 1.7, dat_calma).yz;
	fina = vec2(-fina.y, fina.x) * smoothstep(45.0, 12.0, length(CAMERA_POSITION_WORLD - pos)) * mix(0.35, 0.75, racha);
	vec2 inclinacion = fina + calma.yz * mix(1.5, 1.0, v_mar.x) + picada.yz * cuanta_picada * 1.25;
	float alto_ola = 0.0;

	// --- El mar: olas grandes, y su color
	vec3 claro = mix(color_claro, MAR_CLARO, v_mar.x);
	vec3 oscuro = mix(color_hondo, MAR_HONDO, v_mar.x);
	float absor = mix(absorcion, 0.75, v_mar.x);
	float ancho_esp = mix(ancho_espuma, 0.2, v_mar.x);
	float espuma_mar = 0.0;
	if (v_mar.x > 0.0) {
		float mar_abierto = smoothstep(2.0, 90.0, v_mar.y);
		vec4 om = capa(tex_mar, pos.xz, dat_mar);
		inclinacion += om.yz * 1.35 * mix(0.25, 1.0, mar_abierto) * v_mar.x;
		alto_ola = om.x * mar_abierto;
		float ruido_g = texture(ruido_espuma, pos.xz * vec2(0.05, 0.11) + vec2(t * 0.012, t * 0.02)).r;
		float ruido_f = texture(ruido_espuma, pos.xz * 0.33 + vec2(-t * 0.03, t * 0.05)).r;
		// Borreguitos: espuma donde la ola se pliega sobre sí misma (horneada), deshilachada
		espuma_mar = smoothstep(0.25, 0.75, om.w * 1.25 - (1.0 - ruido_f) * 0.55) * smoothstep(0.3, 0.6, ruido_g) * mar_abierto * mix(0.35, 0.85, racha);
		// Rompiente: cresta blanca, y detrás un encaje que se deshace
		float cresta = rompiente(pos.xz, v_mar.y);
		float detras = rompiente(pos.xz, v_mar.y - 2.2);
		float lamida = smoothstep(7.0, 0.0, v_mar.y) * (0.35 + 0.3 * sin(t * 0.8 + pos.x * 0.045 + 0.6));
		espuma_mar += (smoothstep(0.3, 0.9, cresta) * smoothstep(0.2, 0.55, ruido_f + ruido_g * 0.4)
			+ smoothstep(0.2, 0.8, detras) * smoothstep(0.5, 0.8, ruido_f) * 0.7
			+ lamida * smoothstep(0.42, 0.72, ruido_f)) * v_mar.x * v_mar.z;
	}

	// --- Ondas (anillos que se abren)
	float espuma_ondas = 0.0;
	vec2 uv_v = (pos.xz - zona_ondas.xy) / max(zona_ondas.z, 0.001);
	vec2 al_borde = min(uv_v, 1.0 - uv_v);
	float cerca = zona_ondas.w * smoothstep(0.0, 0.08, min(al_borde.x, al_borde.y));
	if (cerca > 0.0) {
		const float PX = 1.0 / 256.0;
		float metro = 2.0 * zona_ondas.z * PX;
		vec2 g = vec2(viva(uv_v + vec2(PX, 0.0)) - viva(uv_v - vec2(PX, 0.0)), viva(uv_v + vec2(0.0, PX)) - viva(uv_v - vec2(0.0, PX))) / metro;
		g *= min(1.0, 0.8 / (length(g) + 0.0001));
		inclinacion += g * cerca;
		espuma_ondas += smoothstep(0.28, 0.75, length(g)) * 0.6 * cerca;
	}
	for (int i = 0; i < 16 && cerca < 1.0; i++) {
		vec4 o = ondas[i];
		if (o.w <= 0.0) { continue; }
		float edad = t - o.z;
		if (edad < 0.0 || edad > 2.6) { continue; }
		vec2 dv = pos.xz - o.xy;
		float d = length(dv) + 0.0001;
		float radio = 0.15 + edad * 1.15;
		float x = d - radio;
		float sobre = exp(-x * x * 7.0) * (1.0 - edad / 2.6) * o.w / (1.0 + radio * 1.2) * (1.0 - cerca);
		inclinacion += (dv / d) * cos(x * 16.0) * sobre * 0.55;
		espuma_ondas += sobre * smoothstep(0.2, 1.0, sin(x * 16.0)) * 0.7;
	}
	// --- Estela: el agua se remueve alrededor de quien camina dentro
	for (int i = 0; i < 2 && cerca < 1.0; i++) {
		vec4 e = estelas[i];
		if (e.z <= 0.0) { continue; }
		vec2 dv = pos.xz - e.xy;
		float d = length(dv) + 0.0001;
		float anillo = exp(-pow((d - e.w) * 3.0, 2.0)) * e.z * (1.0 - cerca);
		inclinacion += (dv / d) * sin(d * 14.0 - t * 9.0) * anillo * 0.35;
		espuma_ondas += anillo * 0.35 * smoothstep(0.3, 0.9, texture(ruido_espuma, pos.xz * 0.9 + t * 0.4).r);
	}

	vec3 n_mundo = normalize(vec3(-inclinacion.x, 1.0, -inclinacion.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_mundo, 0.0)).xyz);

	// --- Lo que hay detrás (fondo), con la refracción
	float prof = texture(tex_profundidad, SCREEN_UV).r;
	vec3 fondo = mundo_desde_profundidad(SCREEN_UV, prof, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	float grosor_recto = max(pos.y - fondo.y, 0.0);
	vec2 uv_r = SCREEN_UV + inclinacion * refraccion * clamp(grosor_recto * 1.5, 0.0, 1.0) / max(dist_camara * 0.08, 1.0);
	float prof_r = texture(tex_profundidad, uv_r).r;
	vec3 fondo_r = mundo_desde_profundidad(uv_r, prof_r, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	if (fondo_r.y > pos.y + 0.02) {  // lo que asoma por encima del agua no se tuerce
		uv_r = SCREEN_UV;
		fondo_r = fondo;
	}
	float hondo = max(pos.y - fondo_r.y, 0.0);  // metros de agua bajo este punto
	float camino = length(fondo_r - pos);  // metros de agua que atraviesa la mirada
	vec3 visto = textureLod(tex_pantalla, uv_r, 0.0).rgb;

	// --- Cáusticas en el fondo (solo con luz)
	if (luz_dia > 0.03 && hondo > 0.02 && hondo < 6.0) {
		// Se sigue el rayo del sol (doblado al entrar) desde el fondo hasta la superficie
		vec2 pc = fondo_r.xz + dir_sol.xz / max(dir_sol.y, 0.35) * hondo * 0.7;
		float f = fract(t / dat_calma.y) * 64.0;
		float a = floor(f);
		float borroso = abs(hondo - 1.4) * 0.7;  // enfocada a metro y medio; más hondo o más playo, borrosa
		float c = mix(textureLod(tex_causticas, vec3(pc / dat_calma.x, a), borroso).r, textureLod(tex_causticas, vec3(pc / dat_calma.x, mod(a + 1.0, 64.0)), borroso).r, f - a) * tope_causticas - 1.0;
		c *= smoothstep(0.02, 0.35, hondo) * exp(-hondo * 0.35) * smoothstep(0.03, 0.5, luz_dia) * smoothstep(60.0, 25.0, dist_camara);
		visto *= max(1.0 + c * mix(vec3(1.0), color_luz, 0.5) * 0.85, vec3(0.35));
	}

	// --- Color del agua: el fondo se apaga y se tiñe cuanta más agua atraviesa
	vec3 tinte = mix(oscuro, claro, exp(-hondo * mix(0.9, 0.55, v_mar.x)));
	vec3 dispersa = tinte * mix(0.035, 0.62, luz_ambiente);  // (el resto lo ponen las luces: ver light)
	float pasa = exp(-camino * absor);
	vec3 transm = mix(vec3(1.0), mix(claro * 1.8, vec3(0.62, 0.95, 0.92), v_mar.x), clamp(camino * 0.6, 0.0, 1.0));
	vec3 col = mix(dispersa, visto * transm, pasa);

	// --- Espuma: donde el agua toca algo (y en las ondas)
	float ruido = texture(ruido_espuma, pos.xz * 0.55 + vec2(t * 0.03, -t * 0.02)).r;
	float ruido2 = texture(ruido_espuma, pos.xz * 1.7 - vec2(t * 0.05, t * 0.04)).r;
	float borde = 1.0 - smoothstep(0.0, ancho_esp, grosor_recto);
	float esp = smoothstep(0.35, 0.75, borde * (ruido * 0.8 + ruido2 * 0.6)) * espuma;
	// En lagos y río no hay oleaje: la espuma va a trozos y floja, sin un aro blanco alrededor
	float a_trozos = smoothstep(0.42, 0.72, texture(ruido_espuma, pos.xz * 0.06 + 0.31).r) * smoothstep(0.35, 0.8, ruido2);
	esp *= mix(a_trozos * 0.35, 1.0, v_mar.x);
	esp += smoothstep(0.1, 0.6, espuma_ondas * (0.6 + ruido2)) * espuma;
	esp = clamp(esp + espuma_mar, 0.0, 0.92);

	float turbia = (1.0 - pasa) * smoothstep(0.1, 2.5, grosor_recto) * (1.0 - esp);
	ALBEDO = vec3(0.92, 0.95, 0.95) * esp + tinte * turbia * 0.75;
	v_paso = clamp(alto_ola * 2.4 + 0.12, 0.0, 1.0) * v_mar.x * turbia;
	EMISSION = col * (1.0 - esp);
	if (luna_agua > 0.0) {
		vec3 n_luna = normalize(vec3(-inclinacion.x * 0.8, 1.0, -inclinacion.y * 0.8));
		EMISSION += brillo_luna(normalize(CAMERA_POSITION_WORLD - pos), n_luna) * (1.0 - esp) * smoothstep(0.02, 0.5, grosor_recto);
		EMISSION += vec3(0.045, 0.058, 0.085) * esp * luna_agua;
	}
	if (reflejo > 0.0) {
		vec3 ojo = normalize(CAMERA_POSITION_WORLD - pos);
		vec3 n_ref = normalize(vec3(-inclinacion.x * 0.5, 1.0, -inclinacion.y * 0.5));
		float fres = (0.048 + 0.952 * pow(1.0 - clamp(dot(ojo, n_ref), 0.0, 1.0), 5.0)) * 0.9 * (1.0 - esp) * reflejo;
		if (fres > 0.02) {
			vec3 rayo = reflect(-ojo, n_ref);
			rayo.y = max(rayo.y, 0.02);
			rayo = normalize(rayo);
			vec3 liso = cielo_liso(rayo);  // esto ya lo pone el motor
			vec4 nu = nube_en(rayo, 2.0);
			vec3 suma = (nu.rgb - liso) * nu.a;
			float azar = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
			// Mirando el agua desde arriba casi no hay reflejo: no se busca la orilla (ahorra y no mete grano).
			float rasante = smoothstep(0.07, 0.16, fres);
			vec4 orilla = rasante <= 0.0 ? vec4(0.0) : rebote(pos + vec3(0.0, 0.03, 0.0), rayo, dist_camara, azar, VIEW_MATRIX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
			suma = mix(suma, orilla.rgb - liso, orilla.a * rasante);
			EMISSION = max(EMISSION + suma * fres * smoothstep(0.02, 0.3, grosor_recto), vec3(0.0));
		}
	}
	// De lejos las olitas ya no se ven una por una, pero siguen ahí: el brillo se abre
	float lejos = smoothstep(15.0, 160.0, dist_camara);
	ROUGHNESS = mix(mix(0.05, mix(0.14, 0.25, v_mar.x), lejos) + lluvia * 0.12, 0.6, esp);
	SPECULAR = 0.4;
	METALLIC = 0.0;
	// Borde suave donde el agua corta el suelo (sin dientes de sierra)
	ALPHA = smoothstep(0.0, mix(0.09, 0.012, v_mar.x), grosor_recto + (ruido - 0.5) * 0.04 * (1.0 - v_mar.x));
	// En la arena muy llana la ola llegaba al final de la malla y se veían sus casillas: se apaga antes
	ALPHA *= 1.0 - smoothstep(0.7, 1.9, v_fuera + (ruido - 0.5) * 0.8);
}

void light() {
	vec3 h = normalize(VIEW + LIGHT);
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	float nv = max(dot(NORMAL, VIEW), 0.02);
	float nh = max(dot(NORMAL, h), 0.0);
	float a = max(ROUGHNESS * ROUGHNESS, 0.004);
	float a2 = a * a;
	float q = (nh * a2 - nh) * nh + 1.0;
	float d = a2 / (PI * q * q);
	float v = 0.5 / mix(2.0 * nl * nv, nl + nv, a);
	float f = 0.02 + 0.98 * pow(1.0 - max(dot(VIEW, h), 0.0), 5.0);
	SPECULAR_LIGHT += min(d * v * f * nl, 24.0) * LIGHT_COLOR * ATTENUATION * SPECULAR_AMOUNT;
	// El cuerpo del agua: la luz entra, se dispersa y sale (por eso no cae a cero de costado)...
	// (la sombra se marca poco: dentro del agua la luz llega de todos lados)
	float sombra = LIGHT_IS_DIRECTIONAL ? mix(0.6, 1.0, ATTENUATION) : ATTENUATION;
	float cuerpo = clamp(nl * 0.75 + 0.25, 0.0, 1.0) * sombra;
	// ...y a contraluz las crestas se encienden de verde
	float contra = pow(max(dot(LIGHT, -VIEW), 0.0), 3.0);
	vec3 verde = vec3(0.9, 1.15, 0.85) * v_paso * (0.6 + 5.0 * contra);
	DIFFUSE_LIGHT += (vec3(cuerpo) + verde * ATTENUATION) * LIGHT_COLOR / PI;
}
