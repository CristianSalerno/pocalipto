shader_type spatial;
render_mode ambient_light_disabled;  // sin el gris del ambiente: el agua de noche es negra como un espejo
// CHARCO DE AGUA que refleja la luna y las farolas (ver scripts/3d/luces_terror.gd).
// - Su forma es irregular: un círculo deformado con ruido (lo de fuera no se dibuja).
// - El agua es oscura y casi lisa: las farolas y lámparas cercanas se reflejan solas (brillo).
// - La luna se "pinta" encima: un halo frío y el disco de la luna donde el reflejo coincide.
// - Con lluvia el agua tiembla (ondas) y el reflejo se rompe.

uniform vec3 dir_luna = vec3(0.0, 0.8, -0.6);  // hacia dónde está la luna (en el mundo)
uniform vec3 color_luna : source_color = vec3(0.62, 0.72, 1.0);
uniform float fuerza_luna = 1.0;  // 0 de día, 1 de noche despejada
uniform float lluvia = 0.0;
uniform float tamano = 1.0;  // 1 entero, 0 seco (desaparece)
uniform vec3 color_cielo : source_color = vec3(0.0);  // de día: el cielo que se refleja en el agua
uniform sampler2D ruido : repeat_enable, filter_linear;

varying vec3 pos_mundo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Forma del charco: distancia al centro + ruido -> borde irregular
	vec2 c = UV * 2.0 - 1.0;
	float borde = length(c) + (texture(ruido, pos_mundo.xz * 0.25).r - 0.5) * 0.6;
	borde /= max(tamano, 0.01);  // al secarse, el charco se encoge hacia el centro
	if (borde > 0.86) {
		discard;
	}
	float hondo = smoothstep(0.86, 0.5, borde);  // 1 en el centro, 0 en la orilla

	// Ondas: el ruido mueve un poco la normal (mucho más si llueve)
	vec2 o = vec2(
		texture(ruido, pos_mundo.xz * 1.7 + vec2(TIME * 0.05, 0.0)).r,
		texture(ruido, pos_mundo.xz * 1.7 + vec2(0.37, TIME * 0.04)).r) - 0.5;
	o *= 0.012 + lluvia * 0.5;  // casi quieta sin lluvia: reflejo nítido
	vec3 n_mundo = normalize(vec3(o.x, 1.0, o.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_mundo, 0.0)).xyz);

	ALBEDO = vec3(0.008, 0.009, 0.012);
	ROUGHNESS = mix(0.4, 0.025, hondo);
	METALLIC = 0.0;
	SPECULAR = 0.95;

	// Reflejo de la luna: hacia dónde rebota la mirada en el agua
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-v, n_mundo);
	float d = max(dot(r, normalize(dir_luna)), 0.0);
	float halo = pow(d, 700.0) * 0.5 + pow(d, 45.0) * 0.16;  // resplandor alrededor de la luna
	float disco = smoothstep(0.9993, 0.99958, d);  // el disco (unos 2 grados)
	// El agua refleja un poco el cielo de noche: así se distingue el charco del asfalto
	float cielo = 0.03 + 0.05 * pow(1.0 - max(dot(v, n_mundo), 0.0), 3.0);
	// De día el agua refleja el cielo (más hacia los lados, como el agua de verdad)
	float fresnel = pow(1.0 - max(dot(v, n_mundo), 0.0), 2.0);
	vec3 cielo_dia = color_cielo * (0.55 + 0.45 * fresnel) * hondo;
	float orilla = smoothstep(0.55, 0.8, borde) * (1.0 - smoothstep(0.8, 0.86, borde));
	EMISSION = color_luna * ((cielo + halo + disco * 2.2) * hondo + orilla * 0.05) * fuerza_luna + cielo_dia;
}
