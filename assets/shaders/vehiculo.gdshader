shader_type spatial;
render_mode cull_disabled;
// LA PINTURA DE TODOS LOS VEHÍCULOS: una sola para las 32. Cada vértice dice de qué es (goma,
// pintura, cromo, faro…) y de qué color; esto le suma color del auto, óxido, mugre, quemado,
// abolladuras, mojado y las luces. Lo maneja scripts/3d/vehiculos/modelo_vehiculo.gd.
#include "vehiculo_tabla.gdshaderinc"

#include "res://shaders/nieve.gdshaderinc"
uniform float nieve_quieta = 1.0;  // al andar rápido la nieve se vuela (nevada.gd)
global uniform float noche;
uniform sampler2D manchas : filter_linear_mipmap, repeat_enable;
uniform vec3 color_pintura : source_color = vec3(0.5, 0.1, 0.1);
uniform vec3 color_segundo : source_color = vec3(0.8, 0.8, 0.8);
uniform float oxido = 0.3;
uniform float suciedad = 0.4;
uniform float quemado = 0.0;
uniform float mojado = 0.0;
uniform float semilla = 0.0;
uniform float luces = 0.0;     // faros y luces de atrás
uniform float freno = 0.0;
uniform float reversa = 0.0;
uniform float techado = 0.0;   // vas adentro y hay techo: los faroles de la calle no entran
uniform float tablero = 0.0;   // relojes encendidos
uniform float sirena = 0.0;
uniform float dentro = 0.0;    // 1 = la cámara va adentro: una luz tenue en la cabina de noche
uniform vec4 golpes[6];        // abolladuras: punto (en el vehículo) y hondura en metros
uniform vec3 fijas_desde = vec3(0.0);  // caja de los limpiaparabrisas quietos del modelo: se esconden cuando
uniform vec3 fijas_hasta = vec3(0.0);  // están los que barren (scripts/3d/vehiculos/lluvia_vidrio.gd). 0 = se ven
instance uniform vec3 pieza_en = vec3(0.0);  // dónde está la pieza dentro del vehículo
// --- VR-01: ruedas y ópticas con detalle (luces_vehiculo.gd). En cero, todo se ve como antes.
instance uniform vec4 rueda = vec4(0.0);  // radio, medio ancho, cuán borrosa por girar (0..1), 1 calle · 2 tacos
uniform sampler2D letras : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float opticas = 0.0;
uniform float giro_i = 0.0;   // luz de giro izquierda y derecha
uniform float giro_d = 0.0;
uniform vec4 focos[6];        // faros: punto y tamaño
uniform vec4 pilotos[10];     // luces de atrás y de giro: punto y tamaño

varying flat float v_id;
varying vec3 v_color;
varying vec3 v_lugar;
varying vec3 v_normal;
varying float v_golpe;
varying float v_foco;

vec3 hundir(vec3 p, inout float fuerza) {
	vec3 corre = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		float hondo = golpes[i].w;
		if (hondo <= 0.0) { continue; }
		float radio = 0.35 + hondo * 2.6;
		vec3 d = p - golpes[i].xyz;
		d.y *= 0.55;
		float c = 1.0 - smoothstep(0.0, radio, length(d));
		if (c <= 0.0) { continue; }
		vec3 hacia = -normalize(vec3(golpes[i].x, golpes[i].y * 0.25, golpes[i].z) + vec3(0.0001));
		float arruga = 0.86 + 0.14 * sin(p.x * 13.0 + p.y * 21.0 + p.z * 15.0 + float(i) * 2.1);
		corre += hacia * hondo * c * arruga;
		fuerza = max(fuerza, c * min(1.0, hondo * 6.0));
	}
	return corre;
}

void vertex() {
	v_id = floor(UV.x * 64.0);
	v_color = vec3(UV.y, UV2.x, UV2.y);
	v_lugar = VERTEX + pieza_en;
	v_normal = NORMAL;
	v_golpe = 0.0;
	v_foco = 0.0;
	if (opticas > 0.5 && luces > 0.0) {  // el espejo del faro recibe la luz de su bombita
		for (int i = 0; i < 6; i++) {
			if (focos[i].w > 0.0) { v_foco = max(v_foco, 1.0 - smoothstep(focos[i].w, 0.05 + focos[i].w * 4.0, distance(v_lugar, focos[i].xyz))); }
		}
	}
	if (fijas_hasta.y > 0.0 && all(greaterThan(v_lugar, fijas_desde)) && all(lessThan(v_lugar, fijas_hasta))
			&& (distance(v_color, vec3(0.106, 0.106, 0.110)) < 0.004 || distance(v_color, vec3(0.122, 0.129, 0.137)) < 0.004)) {
		VERTEX = vec3(0.0);
	} else if (golpes[0].w > 0.0) {
		vec3 t = normalize(abs(NORMAL.y) < 0.9 ? cross(NORMAL, vec3(0.0, 1.0, 0.0)) : cross(NORMAL, vec3(1.0, 0.0, 0.0)));
		vec3 b = cross(NORMAL, t);
		float nada = 0.0;
		vec3 c0 = hundir(v_lugar, v_golpe);
		if (v_golpe > 0.0) {
			vec3 ct = t * 0.04 + hundir(v_lugar + t * 0.04, nada) - c0;
			vec3 cb = b * 0.04 + hundir(v_lugar + b * 0.04, nada) - c0;
			vec3 n = cross(ct, cb);
			if (dot(n, n) > 1e-12) {
				n = normalize(n);
				NORMAL = dot(n, NORMAL) < 0.0 ? -n : n;
			}
			VERTEX += c0;
		}
	}
}

vec3 a_lineal(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

// Una raya que se repite: 1 en el surco, 0 en el taco. Se borra sola de lejos en vez de titilar.
float surco(float u, float ancho, float fino) {
	float d = abs(fract(u) - 0.5) * 2.0;
	float f = clamp(fino * 2.0, 0.02, 1.0);
	return mix(smoothstep(1.0 - ancho - f, 1.0 - ancho + f, d), ancho, smoothstep(0.35, 0.9, fino));
}

void fragment() {
	vec3 dato = TABLA_VEHICULO[clamp(int(v_id + 0.5), 0, 27)];
	int clase = int(dato.z + 0.5);
	vec3 color = a_lineal(v_color);
	if (clase == 1) { color = color_pintura; }
	else if (clase == 2) { color = color_segundo; }
	float rugoso = dato.x;
	float metal = dato.y;

	// las manchas se pegan al auto por el lado que mira cada cara
	vec3 n = abs(v_normal);
	vec2 uv = n.y > max(n.x, n.z) ? v_lugar.xz : (n.x > n.z ? v_lugar.zy : v_lugar.xy);
	uv += vec2(semilla * 0.37, semilla * 0.71);
	vec3 m1 = texture(manchas, uv * 0.42).rgb;
	float m2 = texture(manchas, uv * 2.3 + 0.31).r;
	float mancha = m1.r * 0.65 + m2 * 0.35;

	// --- ruedas: dibujo, letras, barro y polvo de freno pegados a la rueda, así se ve que gira
	if (rueda.w > 0.5) {
		vec3 p = v_lugar - pieza_en;
		float largo = max(length(p.yz), 0.001);
		float rho = largo / rueda.x;
		vec2 radio = p.yz / largo;
		float ang = atan(p.z, p.y) / TAU;
		float x = p.x / rueda.y;
		float pix = length(fwidth(p));
		float nitido = 1.0 - rueda.z;
		vec3 tangente = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, -radio.y, radio.x, 0.0)).xyz);
		vec3 eje = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(sign(v_normal.x + 0.0001), 0.0, 0.0, 0.0)).xyz);
		bool goma = int(v_id + 0.5) == 6;
		// tierra seca repartida desparejo alrededor de la rueda
		float parche = texture(manchas, vec2(ang * 2.0 + semilla * 0.13, x * 0.18 + 0.3)).r;
		float tierra = smoothstep(0.46, 0.74, parche) * (0.08 + suciedad * 0.55);
		tierra = mix(tierra, (0.08 + suciedad * 0.55) * 0.4, rueda.z);
		vec3 c_tierra = vec3(0.125, 0.095, 0.064);
		if (goma) {
			color = mix(vec3(0.020, 0.020, 0.021), vec3(0.034, 0.033, 0.032), m2);
			rugoso = 0.86;
			float pisa = smoothstep(0.55, 0.8, dot(v_normal.yz, radio));
			// banda que pisa: tacos en V o dibujo de calle, con el surco más oscuro y polvo en el fondo
			bool tacos = rueda.w > 1.5;
			float vueltas = floor(TAU * rueda.x / (tacos ? 0.085 : 0.036) + 0.5);
			float u = ang * vueltas + (tacos ? abs(x) * 1.1 + step(0.0, x) * 0.5 : abs(fract(x * 1.5) - 0.5) * 0.9 + floor(x * 1.5) * 0.37);
			float fino = pix * vueltas / (TAU * rueda.x);
			float corte = surco(u, tacos ? 0.42 : 0.20, fino);
			float largos = tacos ? 0.0 : surco(x * 1.5 + 0.5, 0.13, pix * 1.5 / rueda.y);
			float medio = tacos ? 0.42 : 0.20;
			float hueco = max(mix(medio, corte, nitido), largos);
			vec3 c_banda = mix(vec3(0.045, 0.043, 0.040), vec3(0.008), hueco);
			c_banda = mix(c_banda, c_tierra, tierra * mix(0.45, 0.9, hueco));
			color = mix(color, c_banda, pisa);
			float loma = (fract(u) - 0.5) * nitido * (1.0 - smoothstep(0.2, 0.6, fino));
			NORMAL = normalize(NORMAL + tangente * loma * 0.55 * pisa * (tacos ? 1.5 : 1.0));
			// costado: hombro con costillas, dos aros finos y las letras de la fábrica
			float lado = (1.0 - pisa) * smoothstep(0.60, 0.66, rho);
			float hombro = smoothstep(0.88, 0.91, rho) * (1.0 - smoothstep(0.97, 1.0, rho));
			float costilla = mix(0.4, surco(ang * vueltas * (tacos ? 1.0 : 2.0), 0.4, fino * 2.0), nitido);
			color *= 1.0 - lado * hombro * costilla * 0.65;
			float aro = (1.0 - smoothstep(0.004, 0.010 + pix, abs(rho - 0.865))) + (1.0 - smoothstep(0.004, 0.010 + pix, abs(rho - 0.69)));
			color += lado * aro * 0.035;
			float banda = (rho - 0.71) / 0.135;
			float letra = 0.0;
			if (banda > 0.0 && banda < 1.0) {
				vec2 uvl = vec2(ang * -sign(v_normal.x) , 1.0 - banda);
				float lod = max(log2(max(pix / (TAU * largo) * 2048.0, 0.001)), 0.0);
				letra = textureLod(letras, uvl, max(lod, rueda.z * 9.0)).r * lado;
			}
			color = mix(color, vec3(0.30, 0.285, 0.25), letra * 0.62 * (1.0 - tierra * 0.6));
			color = mix(color, c_tierra, lado * tierra * 0.55);
		} else {
			// llanta: polvo negro de freno al centro, ronia en los huecos y un contrapeso en el borde
			float cerca = smoothstep(0.75, 0.15, rho);
			float ronia = texture(manchas, p.yz * 1.7 + semilla * 0.21).g;
			color = mix(color, vec3(0.045, 0.032, 0.022), clamp(cerca * 0.35 + smoothstep(0.45, 0.75, ronia) * 0.45 * (0.4 + suciedad), 0.0, 0.8) * nitido);
			float pesa = step(abs(fract(ang + 0.27) - 0.5), 0.022) * step(0.50, rho) * step(rho, 0.64);
			color = mix(color, vec3(0.42), pesa * nitido);
			// girando rápido, los rayos se mezclan en un disco parejo
			vec3 disco = mix(vec3(0.030), color, 0.35 + 0.3 * smoothstep(0.35, 0.62, rho)) + 0.03 * smoothstep(0.55, 0.6, rho);
			color = mix(color, disco, rueda.z * 0.85);
			rugoso = mix(rugoso, 0.55, rueda.z * 0.6);
			metal *= 1.0 - rueda.z * 0.4;
			NORMAL = normalize(mix(NORMAL, FRONT_FACING ? eje : -eje, rueda.z * 0.85));
		}
	}

	bool chapa = clase == 1 || clase == 2 || clase == 10;
	float lamparas = float(clase >= 4 && clase <= 9 || clase == 12);
	// --- rozones de los golpes: se ve la chapa
	if (chapa && v_golpe > 0.05) {
		float pelado = smoothstep(0.55, 0.75, v_golpe * 0.55 + m2 * 0.6);
		color = mix(color, vec3(0.16, 0.155, 0.15), pelado * 0.85);
		metal = mix(metal, 0.7, pelado * 0.7);
		rugoso = mix(rugoso, 0.55, pelado);
	}
	// --- óxido: donde junta agua (rojo del vértice), abajo y en manchas
	if (chapa) {
		float abajo = 1.0 - smoothstep(0.25, 0.75, v_lugar.y);
		float gana = oxido * (0.55 + COLOR.r * 0.65 + abajo * 0.35);
		float ox = smoothstep(0.93 - gana * 0.52, 1.03 - gana * 0.50, mancha);
		vec3 herrumbre = mix(vec3(0.05, 0.019, 0.010), vec3(0.20, 0.066, 0.02), smoothstep(0.3, 0.8, m2));
		// antes del óxido la pintura se pone opaca y clara por el sol
		color = mix(color, mix(color, vec3(dot(color, vec3(0.33))) * 1.15 + 0.03, 0.45), oxido * 0.8);
		rugoso = mix(rugoso, max(rugoso, 0.6), oxido * 0.75);
		color = mix(color, herrumbre, ox);
		metal = mix(metal, 0.1, ox);
		rugoso = mix(rugoso, 0.95, ox);
	}
	// --- mugre: polvo arriba y barro abajo
	float barro = (1.0 - smoothstep(0.15, 0.95, v_lugar.y)) * 0.8 + 0.25 + max(v_normal.y, 0.0) * 0.35;
	float mugre = clamp(suciedad * barro * (0.45 + m1.g * 0.9), 0.0, 0.85);
	mugre *= mix(1.0, 0.35, lamparas) * mix(1.0, 0.55, dentro);
	color = mix(color, vec3(0.135, 0.105, 0.07), mugre);
	rugoso = mix(rugoso, 0.95, mugre * 0.9);
	metal *= 1.0 - mugre * 0.7;
	// --- quemado
	if (quemado > 0.0) {
		vec3 ceniza = mix(vec3(0.010), vec3(0.048, 0.045, 0.043), smoothstep(0.35, 0.8, m1.b));
		if (chapa) { ceniza = mix(ceniza, vec3(0.062, 0.027, 0.014), smoothstep(0.5, 0.85, mancha) * 0.85); }
		float q = clamp(quemado * 1.6 - (1.0 - m1.r) * 0.6, 0.0, 1.0);
		color = mix(color, ceniza, q);
		rugoso = mix(rugoso, 0.97, q);
		metal *= 1.0 - q;
	}
	// --- mojado
	float moja = mojado * step(0.0, v_normal.y + 0.4) * (1.0 - dentro);
	color *= 1.0 - moja * 0.28 * float(clase != 4);
	rugoso = mix(rugoso, min(rugoso, 0.14 + m2 * 0.14), moja * 0.85);

	color *= mix(0.45, 1.0, COLOR.g) * (0.94 + 0.12 * COLOR.b);
	if (nieve_quieta > 0.0 && (chapa || techado < 0.5)) {  // (los asientos no: hay techo)
		vec3 pn = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 nn = normalize((INV_VIEW_MATRIX * vec4(FRONT_FACING ? NORMAL : -NORMAL, 0.0)).xyz);
		float kn = nieve_tapa(pn, nn, nieve_sitio(pn) * nieve_quieta) * (1.0 - quemado * 0.5);
		color = mix(color, nieve_color(pn, noche), kn);
		rugoso = mix(rugoso, 0.85, kn);
		metal *= 1.0 - kn;
	}
	ALBEDO = color * (1.0 - 0.8 * techado * noche * (chapa ? 0.0 : 1.0));
	ROUGHNESS = rugoso;
	METALLIC = metal;
	SPECULAR = clase == 3 || clase == 11 ? 0.2 : 0.5;
	AO = COLOR.g;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }

	// --- luces
	vec3 brillo = vec3(0.0);
	float vivo = 1.0 - quemado;
	if (clase == 4) { brillo = vec3(1.0, 0.86, 0.62) * luces * 7.0; }
	else if (clase == 5) { brillo = vec3(1.0, 0.03, 0.015) * (luces * 1.1 + freno * 5.0); }
	else if (clase == 12) { brillo = vec3(1.0, 0.95, 0.85) * reversa * 3.0; }
	else if (clase == 7) { brillo = mix(a_lineal(v_color), vec3(0.75, 0.9, 0.7), 0.3) * tablero * 0.65; }
	else if (clase == 8) { brillo = vec3(1.0, 0.02, 0.02) * sirena * 9.0 * step(0.5, fract(TIME * 2.2)) * step(0.3, fract(TIME * 9.0)); }
	else if (clase == 9) { brillo = vec3(0.03, 0.12, 1.0) * sirena * 9.0 * step(0.5, fract(TIME * 2.2 + 0.5)) * step(0.3, fract(TIME * 9.0)); }
	if (opticas > 0.5) {
		if ((clase >= 4 && clase <= 6) || clase == 12) {
			// plástico con prismas: celdas chicas que quiebran la luz, y un punto fuerte donde está la bombita
			vec2 q = (abs(v_normal.x) > 0.75 ? v_lugar.zy : v_lugar.xy) / 0.011;
			vec2 celda = fract(q) - 0.5;
			float fino = length(fwidth(q));
			float ver = 1.0 - smoothstep(0.35, 0.9, fino);
			float prisma = mix(0.72, 1.15 - dot(celda, celda) * 1.9, ver);
			float cerca = 0.0;
			if (clase != 4) {
				for (int i = 0; i < 10; i++) {
					if (pilotos[i].w > 0.0) {
						vec3 dd = v_lugar - pilotos[i].xyz;
						cerca = max(cerca, exp(-dot(dd, dd) / (pilotos[i].w * pilotos[i].w * 0.35)));
					}
				}
				NORMAL = normalize(NORMAL + vec3(celda, 0.0) * 0.55 * ver);
				ROUGHNESS = min(ROUGHNESS, 0.28);
			}
			float frente = 0.45 + 0.55 * pow(abs(dot(NORMAL, VIEW)), 1.5);
			if (clase == 5) {
				brillo = mix(vec3(1.0, 0.015, 0.008), vec3(1.0, 0.16, 0.05), cerca * freno) * (luces * (0.35 + 1.5 * cerca) + freno * (2.0 + 9.0 * cerca)) * prisma * frente;
			} else if (clase == 12) {
				brillo = vec3(1.0, 0.95, 0.85) * reversa * (1.0 + 6.0 * cerca) * prisma * frente;
			} else if (clase == 6) {
				float g = v_lugar.x < 0.0 ? giro_i : giro_d;
				brillo = mix(vec3(1.0, 0.20, 0.01), vec3(1.0, 0.45, 0.08), cerca) * (g * (2.0 + 8.0 * cerca) + luces * 0.10) * prisma * frente;
			} else {
				brillo = vec3(1.0, 0.86, 0.62) * luces * 16.0;
			}
		} else if (v_foco > 0.0 && metal > 0.3 && !chapa) {
			brillo += vec3(1.0, 0.80, 0.52) * luces * v_foco * v_foco * 3.2;
		}
	}
	brillo *= vivo;
	// de noche, un resto de luz en la cabina para que el volante se lea
	brillo += (color + 0.012) * dentro * noche * (0.05 + 0.42 * tablero) * (chapa ? 0.2 : 1.0) + vec3(0.0010, 0.0012, 0.0016) * dentro * noche * tablero;
	// de día, la claridad que entra por los vidrios (el juego no la calcula sola)
	brillo += (color * 1.25 + vec3(0.030)) * dentro * (1.0 - noche) * mix(0.35, 1.0, COLOR.g) * (chapa ? 0.25 : 1.0);
	EMISSION = brillo;
}
