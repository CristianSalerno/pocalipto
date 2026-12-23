shader_type spatial;
// AGUA (lagos y fuentes). Lo que hace, de abajo arriba:
//   - Refracción: el fondo se ve torcido por las olas (lee la imagen de detrás del agua).
//   - Color según lo honda que es: clara en la orilla, oscura en lo hondo (absorción).
//   - Cáusticas: las manchas de luz que bailan en el fondo con el sol.
//   - Espuma donde el agua toca algo (orilla, piernas, paredes) y en las ondas.
//   - Ondas: anillos que salen al pisar, salpicar o donde cae el agua de la fuente.
//   - Reflejos del cielo y brillos del sol (los pone el motor con poca rugosidad).
// Lo maneja scripts/3d/agua.gd: un solo material para toda el agua.
render_mode blend_mix, depth_draw_always, cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D tex_pantalla : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_profundidad : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D normal_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido_espuma : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D causticas : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform float t = 0.0;  // reloj propio (segundos), lo avanza agua.gd
uniform float luz_dia = 1.0;  // 0 noche, 1 día (cáusticas y color del agua)
uniform float luz_ambiente = 1.0;
uniform vec3 color_luz : source_color = vec3(1.0, 0.95, 0.85);
uniform float refraccion = 0.04;
uniform float escala_olas = 0.16;
uniform vec2 viento = vec2(0.035, 0.022);
uniform float fuerza_olas = 0.55;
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

vec3 mundo_desde_profundidad(vec2 suv, float d, mat4 inv_proj, mat4 inv_vista) {
	vec4 ndc = vec4(suv * 2.0 - 1.0, d, 1.0);
	vec4 v = inv_proj * ndc;
	v.xyz /= v.w;
	return (inv_vista * vec4(v.xyz, 1.0)).xyz;
}

float altura_olas(vec2 p) {
	return sin(p.x * 0.55 + t * 1.25) * 0.5
		+ sin(p.y * 0.8 - t * 1.05) * 0.35
		+ sin((p.x + p.y) * 1.6 + t * 2.0) * 0.15;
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
	if (olas > 0.0) {
		VERTEX.y += altura_olas(w.xz) * olas;
	}
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 pos = pos_mundo;
	if (dentro_de_un_casco(pos.xz)) { discard; }
	float dist_camara = length(CAMERA_POSITION_WORLD - pos);

	// --- Normal: dos capas de olitas que se mueven con el viento
	vec2 uv = pos.xz * escala_olas;
	vec3 na = texture(normal_a, uv + viento * t).rgb * 2.0 - 1.0;
	vec3 nb = texture(normal_b, uv * 2.3 - viento.yx * t * 1.6).rgb * 2.0 - 1.0;
	vec2 inclinacion = (na.xy + nb.xy * 0.6) * fuerza_olas;
	inclinacion *= mix(1.0, 0.35, smoothstep(10.0, 60.0, dist_camara));  // de lejos, más lisa

	// --- Ondas (anillos que se abren)
	float espuma_ondas = 0.0;
	for (int i = 0; i < 16; i++) {
		vec4 o = ondas[i];
		if (o.w <= 0.0) { continue; }
		float edad = t - o.z;
		if (edad < 0.0 || edad > 2.6) { continue; }
		vec2 dv = pos.xz - o.xy;
		float d = length(dv) + 0.0001;
		float radio = 0.15 + edad * 1.15;
		float x = d - radio;
		float sobre = exp(-x * x * 7.0) * (1.0 - edad / 2.6) * o.w / (1.0 + radio * 1.2);
		inclinacion += (dv / d) * cos(x * 16.0) * sobre * 0.55;
		espuma_ondas += sobre * smoothstep(0.2, 1.0, sin(x * 16.0)) * 0.7;
	}
	// --- Estela: el agua se remueve alrededor de quien camina dentro
	for (int i = 0; i < 2; i++) {
		vec4 e = estelas[i];
		if (e.z <= 0.0) { continue; }
		vec2 dv = pos.xz - e.xy;
		float d = length(dv) + 0.0001;
		float anillo = exp(-pow((d - e.w) * 3.0, 2.0)) * e.z;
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
	vec2 pc = fondo_r.xz * 0.42;
	float c1 = texture(causticas, pc + vec2(t * 0.035, t * 0.021)).r;
	float c2 = texture(causticas, pc * 1.31 - vec2(t * 0.027, -t * 0.031)).r;
	float caus = pow(min(c1, c2), 2.2) * 2.6;
	caus *= smoothstep(0.03, 0.25, hondo) * exp(-hondo * 0.55) * luz_dia;
	visto += visto * caus * color_luz * 1.6 + caus * 0.05 * color_luz;

	// --- Color del agua: el fondo se apaga y se tiñe cuanta más agua atraviesa
	vec3 tinte = mix(color_hondo, color_claro, exp(-hondo * 0.9));
	vec3 dispersa = tinte * mix(0.06, 1.0, luz_ambiente);
	float pasa = exp(-camino * absorcion);
	vec3 transm = mix(vec3(1.0), color_claro * 1.8, clamp(camino * 0.6, 0.0, 1.0));
	vec3 col = mix(dispersa, visto * transm, pasa);

	// --- Espuma: donde el agua toca algo (y en las ondas)
	float ruido = texture(ruido_espuma, pos.xz * 0.55 + vec2(t * 0.03, -t * 0.02)).r;
	float ruido2 = texture(ruido_espuma, pos.xz * 1.7 - vec2(t * 0.05, t * 0.04)).r;
	float borde = 1.0 - smoothstep(0.0, ancho_espuma, grosor_recto);
	float esp = smoothstep(0.35, 0.75, borde * (ruido * 0.8 + ruido2 * 0.6)) * espuma;
	esp += smoothstep(0.1, 0.6, espuma_ondas * (0.6 + ruido2)) * espuma;
	esp = clamp(esp, 0.0, 0.9);

	ALBEDO = vec3(0.92, 0.95, 0.95) * esp;
	EMISSION = col * (1.0 - esp);
	ROUGHNESS = mix(0.03, 0.55, esp);
	SPECULAR = 0.55;
	METALLIC = 0.0;
	// Borde suave donde el agua corta el suelo (sin dientes de sierra)
	ALPHA = smoothstep(0.0, 0.012, grosor_recto);
}
