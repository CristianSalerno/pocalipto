shader_type spatial;
// MANTO: los suelos puestos por la gente (asfalto, baldosa, tierra pisada, hormigón) fundidos con el campo.
// No dibuja rectángulos: lee una textura con la DISTANCIA al borde de cada material (la hace
// scripts/3d/suelos/manto.gd) y decide en cada punto qué asoma, con bordes comidos, piedritas,
// baldosas que faltan y pasto que se mete. Todo va en una sola capa: nada parpadea entre sí.
render_mode blend_mix, depth_draw_never, cull_back;

global uniform float noche;
#include "res://shaders/nieve.gdshaderinc"
#include "res://shaders/lluvia_mundo.gdshaderinc"
uniform sampler2D distancia : filter_linear, repeat_disable;  // R asfalto, G baldosa, B tierra, A hormigón
uniform vec2 origen;
uniform vec2 tamano;
uniform float alcance = 4.0;  // metros que caben a cada lado del borde
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray capas_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray capas_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asfalto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asfalto_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D baldosa : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D baldosa_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hormigon : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hormigon_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tinte_tierra = vec3(1.0);
uniform vec3 tinte_hormigon = vec3(0.8);
uniform float rodada = 0.0;     // a cuántos metros del borde de la tierra van las rodadas (0 = sin rodadas)
uniform float mojado = 0.0;     // lluvia (0..1)
uniform float comido = 0.0;     // cuántas losas de hormigón faltan en medio (0..1)
uniform float quemado = 0.0;    // 1 = tierra negra de la zona radiactiva

varying vec3 pos_mundo;

float azar(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += distance(pos_mundo, CAMERA_POSITION_WORLD) * 0.0006;
	vec3 t = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	TANGENT = t;
	BINORMAL = cross(NORMAL, t);
}

// Pone una capa encima de lo que ya hay (color, relieve+aspereza y opacidad)
void encima(inout vec3 c, inout vec3 r, inout float a, vec3 c2, vec3 r2, float a2) {
	float total = a2 + a * (1.0 - a2);
	if (total > 0.001) {
		float k = a2 / total;
		c = mix(c, c2, k);
		r = mix(r, r2, k);
	}
	a = total;
}

void fragment() {
	vec2 p = pos_mundo.xz;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	vec4 d = (texture(distancia, (p - origen) / tamano) * 2.0 - 1.0) * alcance;
	float n0 = texture(ruido, p * 0.0071 + vec2(0.5, 0.1)).r;
	float n1 = texture(ruido, p * 0.023 + vec2(0.2, 0.6)).r;
	float n2 = texture(ruido, p * 0.11).r;
	float n3 = texture(ruido, p * 0.47 + vec2(0.3, 0.8)).r;
	float gr = texture(ruido, p * 2.1).r;
	float duro = max(d.r, d.a);          // lo que se rompe en pedazos
	float firme = max(duro, d.g);        // todo lo construido
	// Donde se tocan calle y vereda hay cordón: ahí el borde se mueve poco
	float junta = smoothstep(-1.0, 0.0, min(duro, d.g));
	float mueve = ((n1 - 0.5) * 2.2 + (n2 - 0.5) * 1.8 + (n3 - 0.5) * 0.7) * (1.0 - junta * 0.85);
	if (max(firme + 2.4, d.b + 1.6) + mueve < 0.0) discard;
	float pasto = smoothstep(0.42, 0.62, texture(ruido, p * 0.19 + vec2(0.6, 0.4)).r);

	vec3 c = vec3(0.3, 0.25, 0.18);
	vec3 r = vec3(0.5, 0.5, 0.95);
	float a = 0.0;

	// --- tierra pisada, y la banquina de piedritas alrededor de lo construido
	float td = d.b + mueve * 0.9;
	float tierra = smoothstep(-0.9, 0.8, td + (gr - 0.5) * 1.6);
	tierra *= 1.0 - pasto * smoothstep(1.9, 0.2, td) * 0.75;   // matas que se meten
	float fd = firme + mueve * 1.1;
	float falda = smoothstep(-1.9, -0.1, fd + (gr - 0.5) * 1.5);
	falda *= 1.0 - pasto * smoothstep(0.1, -1.0, fd) * 0.8;
	float suelto = max(tierra, falda);
	if (suelto > 0.004) {
		vec3 ct = textureGrad(capas_color, vec3(p * 0.4, 2.0), dx * 0.4, dy * 0.4).rgb;
		vec3 rt = textureGrad(capas_relieve, vec3(p * 0.4, 2.0), dx * 0.4, dy * 0.4).rgb;
		ct = mix(ct, textureGrad(capas_color, vec3(p.yx * 0.17, 2.0), dx.yx * 0.17, dy.yx * 0.17).rgb, 0.4) * tinte_tierra;
		vec3 cg = textureGrad(capas_color, vec3(p * 0.36, 6.0), dx * 0.36, dy * 0.36).rgb;
		vec3 rg = textureGrad(capas_relieve, vec3(p * 0.36, 6.0), dx * 0.36, dy * 0.36).rgb;
		float piedra = clamp(falda * 1.2 - tierra * 0.3, 0.0, 1.0) * smoothstep(0.3, 0.55, n2 * 0.6 + gr * 0.4);
		piedra = max(piedra, smoothstep(0.62, 0.75, n1 * 0.5 + n3 * 0.5) * 0.7);
		c = mix(ct, cg, piedra);
		r = mix(rt, rg, piedra);
		c *= mix(0.72, 1.2, n0) * mix(0.86, 1.1, n2);
		// Rodadas: dos surcos a la misma distancia de cada orilla, que se pierden a ratos
		if (rodada > 0.0) {
			float s = exp(-pow((d.b - rodada + (n1 - 0.5) * 0.9) / 0.26, 2.0)) * smoothstep(0.3, 0.5, n1);
			c *= 1.0 - s * 0.32;
			r.b = mix(r.b, 0.7, s * 0.6);
			float lomo = smoothstep(rodada + 0.6, rodada + 1.3, d.b) * pasto * step(n0, 0.62);
			suelto *= 1.0 - lomo * 0.55;
		}
		// Charcos secos: más oscuros y lisos, con el borde claro
		float ch = texture(ruido, p * 0.05 + vec2(0.9, 0.2)).r;
		float charco = smoothstep(0.64, 0.7, ch);
		c *= 1.0 - charco * 0.28;
		c *= 1.0 + smoothstep(0.6, 0.64, ch) * (1.0 - charco) * 0.12;
		r.rg = mix(r.rg, vec2(0.5), charco * 0.6);
		c = mix(c, c * vec3(0.3, 0.32, 0.26), quemado * smoothstep(-1.0, 2.0, td));
		a = suelto;
	}

	// --- hormigón: losas de 4 m con las juntas comidas
	if (d.a > -1.2) {
		vec2 torcido = p + vec2(n2 - 0.5, n3 - 0.5) * 0.12;
		vec2 id = floor(torcido / 4.0);
		vec2 en = abs(fract(torcido / 4.0) - 0.5) * 4.0;      // 2 = en la junta
		float junta_h = 2.0 - max(en.x, en.y);
		float suerte = azar(id);
		float hd = d.a + mueve * 0.7 - suerte * smoothstep(2.4, 0.0, d.a) * 1.4 + (gr - 0.5) * 0.4;
		hd -= comido * 7.0 * smoothstep(0.5, 0.68, textureLod(ruido, id * 0.093 + 0.37, 0.0).r + (suerte - 0.5) * 0.12 + (n3 - 0.5) * 0.1);
		float hay = smoothstep(-0.07, 0.07, hd) * smoothstep(0.0, 0.05, junta_h - 0.02 - smoothstep(1.6, 0.0, hd) * 0.12 * n3);
		if (hay > 0.003) {
			vec3 ch = textureGrad(hormigon, p * 0.25, dx * 0.25, dy * 0.25).rgb;
			ch = mix(ch, textureGrad(hormigon, p.yx * 0.087 + 0.3, dx.yx * 0.087, dy.yx * 0.087).rgb, 0.5) * tinte_hormigon;
			vec3 rh = textureGrad(hormigon_r, p * 0.25, dx * 0.25, dy * 0.25).rgb;
			ch *= mix(0.86, 1.1, suerte) * mix(0.75, 1.15, n0);
			ch *= 1.0 - 0.3 * smoothstep(0.35, 0.05, junta_h) * n3 - 0.35 * smoothstep(1.2, 0.0, hd) * n2;
			encima(c, r, a, ch, vec3(rh.rg, 0.9), hay);
		}
	}

	// --- asfalto
	if (d.r > -1.6) {
		float ad = d.r + mueve * 0.75 - smoothstep(0.55, 0.72, n1) * 0.9 * (1.0 - junta) + (gr - 0.5) * 0.4;
		vec2 g1 = vec2(p.x * 0.819 - p.y * 0.574, p.x * 0.574 + p.y * 0.819);
		vec2 g2 = vec2(p.x * 0.454 + p.y * 0.891, p.y * 0.454 - p.x * 0.891);
		float bache = smoothstep(0.68, 0.72, texture(ruido, g2 * 0.083 + 0.3).r * 0.6 + n1 * 0.15 + n3 * 0.25) * smoothstep(3.2, 0.6, d.r);
		float grieta = (1.0 - smoothstep(0.004, 0.014, abs(texture(ruido, p * 0.057 + vec2(0.1, 0.7)).r - 0.5))) * smoothstep(0.5, 0.62, n1 * 0.5 + n3 * 0.5);
		float hay = smoothstep(-0.06, 0.06, ad) * (1.0 - bache);
		if (hay > 0.003) {
			// Dos capas giradas y manchas de dos ruidos girados distinto: así no se ve repetir nada
			vec2 gx = vec2(dx.x * 0.819 - dx.y * 0.574, dx.x * 0.574 + dx.y * 0.819);
			vec2 gy = vec2(dy.x * 0.819 - dy.y * 0.574, dy.x * 0.574 + dy.y * 0.819);
			float m1 = texture(ruido, g1 * 0.0127 + 0.2).r;
			float m2 = texture(ruido, g2 * 0.0391 + 0.6).r;
			vec3 ca = textureGrad(asfalto, p * 0.25, dx * 0.25, dy * 0.25).rgb;
			ca = mix(ca, textureGrad(asfalto, g1 * 0.171 + 0.4, gx * 0.171, gy * 0.171).rgb, 0.3 + 0.4 * m2);
			vec3 ra = textureGrad(asfalto_r, p * 0.25, dx * 0.25, dy * 0.25).rgb;
			float parche = smoothstep(0.58, 0.7, m1 * 0.45 + m2 * 0.55 + (n3 - 0.5) * 0.08);
			ca *= mix(0.98, 1.22, m1 * 0.6 + m2 * 0.4) * mix(1.0, 0.86, parche);
			ca = mix(ca, vec3(0.16, 0.15, 0.13), 0.28 * smoothstep(0.4, 0.75, n2 * 0.6 + n3 * 0.4));   // polvo
			float sucio = smoothstep(1.7, 0.0, ad) * (0.3 + n3 * 0.7) * (1.0 - junta * 0.6);
			ca = mix(ca, vec3(0.2, 0.165, 0.12), sucio * 0.75);
			ca = mix(ca, mix(vec3(0.05, 0.045, 0.04), vec3(0.09, 0.13, 0.045), pasto), grieta * 0.85);
			encima(c, r, a, ca, vec3(ra.rg, 0.88), hay);
		}
	}

	// --- baldosas de medio metro: cerca del borde faltan enteras, y de las que quedan se rompe la punta
	if (d.g > -0.9) {
		vec2 id = floor(p * 2.0);
		vec2 centro = (id + 0.5) * 0.5;
		float dt = (texture(distancia, (centro - origen) / tamano).g * 2.0 - 1.0) * alcance;
		float nt = textureLod(ruido, centro * 0.11, 0.0).r;
		float suerte = azar(id);
		float libre = 1.0 - junta;
		float queda = dt + (nt - 0.5) * 2.4 * libre - suerte * suerte * mix(0.25, 1.3, libre) + 0.05;
		float falta = step(0.965, azar(id + 71.0)) * step(0.45, nt);
		vec2 en = abs(fract(p * 2.0) - 0.5);
		float rota = max(en.x + en.y - 0.62, 0.0) * step(0.55, azar(id + 13.0)) + (gr - 0.5) * 0.25;
		float hay = step(0.0, queda) * (1.0 - falta) * smoothstep(0.02, -0.02, rota - 0.16 - queda * 0.25);
		float borde = smoothstep(0.42, 0.485, max(en.x, en.y));
		float yuyo = borde * smoothstep(0.35, 0.65, pasto * 0.5 + n3 * 0.5) * mix(0.35, 1.0, smoothstep(2.0, 0.0, d.g));
		if (hay > 0.003) {
			vec3 cb = textureGrad(baldosa, p * 0.5, dx * 0.5, dy * 0.5).rgb;
			vec3 rb = textureGrad(baldosa_r, p * 0.5, dx * 0.5, dy * 0.5).rgb;
			cb *= mix(0.8, 1.08, suerte) * mix(0.72, 1.1, n0) * mix(0.85, 1.08, n2);
			cb = mix(cb, vec3(0.2, 0.17, 0.12), 0.5 * smoothstep(1.3, 0.0, d.g) * n3 * libre);
			cb = mix(cb, vec3(0.1, 0.14, 0.05), yuyo * 0.8);
			encima(c, r, a, cb, vec3(rb.rg, 0.88), hay);
		}
	}

	float agua = mojado * mix(0.75, 1.0, smoothstep(0.4, 0.6, n2));
	c *= 1.0 - 0.3 * agua;
	r.b = mix(r.b, 0.16, agua * (0.55 + 0.45 * smoothstep(-0.5, 0.5, firme)));
	if (lluvia_mundo.y > 0.01) {  // charcos (lluvia_mundo)
		float hueco = texture(ruido, p * 0.05 + vec2(0.9, 0.2)).r * 0.7 + n2 * 0.3;
		lluvia_charco(p, hueco, 1.0, length(VERTEX), c, r.rg, r.b);
	}
	float cuanta = nieve_sitio(pos_mundo);
	if (cuanta > 0.002) {
		vec3 h = nieve_pisada(p);
		float k = nieve_tapa(pos_mundo, vec3(0.0, 1.0, 0.0), cuanta);
		c = mix(c, nieve_color(pos_mundo, noche) * (1.0 - h.x * 0.4), k * (1.0 - h.x * 0.35));
		r.b = mix(r.b, 0.85, k);
		r.rg = mix(r.rg, vec2(0.5), k * 0.8) + h.yz * vec2(0.8, -0.8) * k;
	}
	ALBEDO = c;
	ALPHA = a;
	ROUGHNESS = r.b;
	NORMAL_MAP = vec3(r.rg, 1.0);
}
