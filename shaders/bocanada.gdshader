shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, specular_disabled, shadows_disabled, diffuse_lambert_wrap;
// Una bocanada de humo, polvo o fuego: bola de ruido que se deshace. "calor" = cuánto arde al nacer.
// La partícula manda: COLOR = tinte y opacidad; INSTANCE_CUSTOM.x = giro, .y = edad (0..1), .z = cuál.

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D profundidad : hint_depth_texture, filter_nearest;
uniform float calor = 0.0;
uniform float dura_fuego = 0.45;  // parte de la vida en la que todavía arde
uniform float suave = 0.7;  // metros en los que se funde con lo que toca
uniform float deshace = 0.75;
uniform float brillo = 5.0;

varying float edad;
varying flat float cual;
varying flat float giro;

void vertex() {
	edad = INSTANCE_CUSTOM.y;
	giro = INSTANCE_CUSTOM.x;
	cual = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	mat4 mv = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float t = length(MODEL_MATRIX[0].xyz);
	mv = mv * mat4(vec4(t, 0, 0, 0), vec4(0, t, 0, 0), vec4(0, 0, t, 0), vec4(0, 0, 0, 1));
	MODELVIEW_MATRIX = mv;
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}

vec3 brasa(float x) {  // de rojo oscuro a blanco amarillento
	return vec3(smoothstep(0.0, 0.45, x), smoothstep(0.18, 0.85, x) * 0.78, smoothstep(0.6, 1.25, x) * 0.55);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float c = cos(giro);
	float s = sin(giro);
	vec2 g = mat2(vec2(c, s), vec2(-s, c)) * q;
	float r2 = dot(q, q);
	vec2 base = g * 0.21 + vec2(cual * 7.3, cual * 3.1);
	float a = texture(ruido, base + vec2(0.0, edad * 0.09)).r;
	float b = texture(ruido, base * 2.3 - vec2(edad * 0.14, 0.0)).r;
	float n = a * 0.65 + b * 0.35;
	float bola = 1.0 - sqrt(r2);
	float d = bola * 1.7 + (n - 0.5) * 1.35 - edad * deshace;
	float denso = smoothstep(0.0, 0.95, d);
	if (denso * COLOR.a < 0.004) {
		discard;
	}
	// bulto: la normal de una esfera arrugada con el ruido
	float ax = texture(ruido, base + vec2(0.012, 0.0)).r - texture(ruido, base - vec2(0.012, 0.0)).r;
	float ay = texture(ruido, base + vec2(0.0, 0.012)).r - texture(ruido, base - vec2(0.0, 0.012)).r;
	vec2 arruga = vec2(ax * c + ay * s, -ax * s + ay * c) * 5.0;
	NORMAL = normalize(vec3(q.x - arruga.x, -(q.y - arruga.y), sqrt(max(0.05, 1.0 - r2)) + 0.25));
	// (la luz se reparte dentro del humo: a contraluz no queda negro)
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz * 0.8);
	float z = texture(profundidad, SCREEN_UV).r;
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float toca = clamp((VERTEX.z - p.z / p.w) / suave, 0.0, 1.0);
	float cerca = smoothstep(0.35, 1.6, -VERTEX.z);
	float alfa = denso * COLOR.a * toca * cerca;
	float fuego = calor * smoothstep(dura_fuego, 0.0, edad + (0.5 - n) * 0.35) * clamp(d * 1.4, 0.0, 1.0);
	ALBEDO = COLOR.rgb * mix(0.72, 1.06, n) * (1.0 - fuego * 0.8);
	EMISSION = brasa(fuego * 1.25) * fuego * brillo;
	ROUGHNESS = 1.0;
	ALPHA = alfa * (1.0 - fuego * 0.6);  // (el fuego suma luz; el humo tapa)
	PREMUL_ALPHA_FACTOR = alfa;
}

// El polvo es gris: del color del sol toma solo una parte (si no, al atardecer parece humo de colores).
void light() {
	vec3 l = mix(vec3(dot(LIGHT_COLOR, vec3(0.3, 0.59, 0.11))), LIGHT_COLOR, 0.4);
	DIFFUSE_LIGHT += max(0.0, dot(NORMAL, LIGHT) + 1.0) * 0.25 * ATTENUATION * l / PI;
}
