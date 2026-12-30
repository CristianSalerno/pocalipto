// La silueta de un cerro vista de lejos, por encima de la niebla. El campo solo se dibuja hasta donde la
// niebla lo tapa; esto va SIEMPRE detrás de todo lo demás y empieza justo donde el campo de verdad termina.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_back;

uniform vec3 fondo : source_color = vec3(0.6);
uniform float niebla = 0.02;
uniform float noche = 0.0;
uniform float latido = 1.0;
instance uniform vec4 tinte : source_color = vec4(1.0);
varying float lejos;
varying float sombra;

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	lejos = length(v.xyz);
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	sombra = 0.62 + 0.38 * clamp(dot(n, normalize(vec3(0.5, 0.7, 0.35))), 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	// Más allá del fondo de la cámara también se dibuja: la profundidad se aplasta contra el fondo
	float fondo_z = POSITION.w * 1e-5 / max(lejos, 1.0);
	// (letras y balizas van en su sitio, un pelo por delante de las de verdad: así la bruma no las apaga)
	POSITION.z = tinte.a < 0.8 ? max(POSITION.z * 1.005, fondo_z) : fondo_z;
}

void fragment() {
	// Aparece donde la niebla ya se comió el campo de verdad, y se pierde poco a poco a lo lejos
	float queda = exp(-lejos * niebla);
	float k = 0.42 * smoothstep(0.16, 0.02, queda) * smoothstep(1700.0, 500.0, lejos);
	if (tinte.a < 0.5) {
		k = min(1.0, k * 2.2);
	}
	float brilla = tinte.a < 0.8 ? noche * smoothstep(0.75, 0.6, queda) : 0.0;
	if (k < 0.004 && brilla < 0.5) {
		discard;
	}
	ALBEDO = mix(fondo, tinte.rgb * sombra * (dot(fondo, vec3(0.4)) + 0.06), k);
	// Lo que tiene luz propia atraviesa la bruma de noche, aunque el cerro sea una sombra
	if (tinte.a < 0.8) {
		float fuerza = tinte.a < 0.5 ? 1.5 * latido : 0.42;
		ALBEDO = mix(ALBEDO, tinte.rgb * fuerza * exp(-lejos * 0.0016), brilla);
	}
}
