extends FogVolume
## BRUMA A PARCHES (solo con "luces nuevas" y calidad alta).
## Una caja de niebla que va con Guido. Dentro, la niebla no es pareja: hay manchas más
## espesas y huecos casi limpios (un ruido calculado con la posición en el mundo, así que
## las manchas se quedan en su sitio y se mueven despacio con el viento, no con Guido).
## Está pegada al suelo y se aclara hacia arriba. Es gris claro: no brilla sola, solo se ve
## donde le da una luz (la linterna, una farola, los faros), y ahí se ven los haces.

const TAMANO := Vector3(90.0, 9.0, 90.0)  # metros que cubre alrededor de Guido

const SHADER := """
shader_type fog;

uniform float densidad = 0.0;  // lo espesa que es en los parches (0 = no hay bruma)
uniform float suelo_y = 0.0;  // altura del suelo donde está Guido
uniform float alto = 4.0;  // metros sobre el suelo en los que se nota
uniform float escala = 0.05;  // tamaño de los parches (más pequeño = parches más grandes)
uniform vec2 viento = vec2(0.35, 0.12);  // metros por segundo
uniform vec3 color : source_color = vec3(0.72, 0.74, 0.78);

float azar(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float ruido(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(azar(i), azar(i + vec3(1, 0, 0)), f.x), mix(azar(i + vec3(0, 1, 0)), azar(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(azar(i + vec3(0, 0, 1)), azar(i + vec3(1, 0, 1)), f.x), mix(azar(i + vec3(0, 1, 1)), azar(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

void fog() {
	vec3 p = WORLD_POSITION;
	vec3 q = vec3(p.x - TIME * viento.x, (p.y - suelo_y) * 0.7 + TIME * 0.05, p.z - TIME * viento.y) * escala;
	float n = ruido(q) * 0.58 + ruido(q * 2.4 + 7.0) * 0.3 + ruido(q * 5.3 + 3.0) * 0.12;
	float parche = smoothstep(0.36, 0.7, n);  // manchas espesas y huecos limpios
	float h = clamp(1.0 - (p.y - suelo_y) / alto, 0.0, 1.0);
	// Bordes de la caja suaves, para que no se note dónde termina
	float borde = smoothstep(0.0, 0.18, UVW.x) * smoothstep(1.0, 0.82, UVW.x)
		* smoothstep(0.0, 0.18, UVW.z) * smoothstep(1.0, 0.82, UVW.z);
	DENSITY = densidad * (0.08 + parche) * h * h * borde;
	ALBEDO = color;
}
"""

var material_bruma: ShaderMaterial


func _ready() -> void:
	shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	size = TAMANO
	var sh := Shader.new()
	sh.code = SHADER
	material_bruma = ShaderMaterial.new()
	material_bruma.shader = sh
	material = material_bruma


## La pone en su sitio (alrededor de Guido) y con la densidad que toca.
func poner(centro: Vector3, densidad: float) -> void:
	visible = densidad > 0.0005
	global_position = Vector3(centro.x, centro.y + TAMANO.y * 0.5 - 1.0, centro.z)
	material_bruma.set_shader_parameter("densidad", densidad)
	material_bruma.set_shader_parameter("suelo_y", centro.y)
