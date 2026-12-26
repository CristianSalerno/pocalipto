extends RefCounted
## OCULTAR CON ESTILO lo que tapa al jugador desde la cámara de arriba (fase 2 de la cámara).
##
##   1. Círculo transparente: los árboles, arbustos y rocas que quedan entre la cámara y
##      el jugador se "deshacen" en puntitos (tramado) en un círculo alrededor de él,
##      como en Diablo o Divinity. Lo de fuera del círculo se sigue viendo entero.
##   2. Fundido: los tejados ya no desaparecen de golpe; se vuelven transparentes en
##      un cuarto de segundo (y aparecen igual).
##   3. Silueta: si algo tapa a Guido, se ve su silueta de color a través.
##   4. Fantasma (20/12/2026): lo que se oculta no desaparece del todo, queda un 10% (casi
##      invisible) para que se entienda que ahí había algo: un árbol, un tejado...
##      Interruptor "camara_fantasma" en el menú F9.
##
## Los interruptores están en camara_3d.gd (con_corte, con_fundido, con_silueta) y en el menú F2.

const SombraJunta := preload("res://scripts/3d/sombra_junta.gd")

## Radio del círculo a la altura del jugador (metros).
const RADIO_CORTE := 2.6
## Suavidad del borde del círculo (0 = borde duro, 1 = todo degradado).
const BORDE_CORTE := 0.45
## Lo que tarda un tejado en desvanecerse o aparecer (segundos).
const TIEMPO_FUNDIDO := 0.25
## Cuánto se sigue viendo lo que se oculta (0.1 = 90% invisible).
const FANTASMA := 0.1
## Color de la silueta de Guido a través de lo que lo tapa: un gris azulado apagado y
## casi transparente, solo en el borde (antes era dorado y brillaba como rayos X).
const COLOR_SILUETA := Color(0.62, 0.7, 0.8, 0.3)

## Material de árboles y piedras (vértices con color) con el círculo transparente.
## Sustituye al StandardMaterial3D de antes: mismo color y rugosidad.
const CODIGO_ARBOL := """
shader_type spatial;
render_mode cull_back;
global uniform float noche;
#include "res://shaders/nieve.gdshaderinc"

uniform float rugosidad = 0.9;
// Círculo transparente: dónde está la cámara y dónde el jugador (los pone el mundo cada fotograma)
uniform vec3 pos_camara;
uniform vec3 pos_jugador;
uniform float radio = 0.0;  // 0 = apagado
uniform float borde = 0.45;
// Lo de antes: lo que está muy cerca de la cámara se desvanece (copas altas)
uniform bool desvanecer_cerca = false;
// Lo que queda a la vista de lo que se oculta (0.1 = se ve un 10%, como un fantasma)
uniform float fantasma = 0.1;

varying vec3 pos_mundo;

// Umbral de tramado (ruido entrelazado, más fino que la cuadrícula 4x4 de antes): cada píxel se borra a partir de un valor distinto,
// así lo "medio transparente" son puntitos y no hace falta dibujar con transparencia.
float umbral(vec2 p) {
	return fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715))));
}

void vertex() {
	// Los colores están escritos en sRGB (a ojo): se pasan a lineal como hacía el material de antes
	COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92), lessThan(COLOR.rgb, vec3(0.04045)));
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = rugosidad;
	float kn = nieve_tapa(pos_mundo, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), nieve_sitio(pos_mundo));
	ALBEDO = mix(ALBEDO, nieve_color(pos_mundo, noche), kn);
	float u = umbral(FRAGCOORD.xy);
	if (desvanecer_cerca) {
		float lejos = smoothstep(7.6, 9.6, distance(pos_mundo, pos_camara));
		if ((1.0 - lejos) * (1.0 - fantasma) > u) discard;
	}
	if (radio > 0.0) {
		// Recta de la cámara al pecho del jugador: ¿está este píxel cerca de ella y por delante?
		vec3 objetivo = pos_jugador + vec3(0.0, 0.9, 0.0);
		vec3 d = objetivo - pos_camara;
		float t = dot(pos_mundo - pos_camara, d) / dot(d, d);  // 0 = cámara, 1 = jugador
		if (t > 0.0 && t < 0.97) {
			float dist = length(pos_mundo - (pos_camara + d * t));
			float r = radio * t;  // el círculo se ve igual de grande en pantalla
			float dentro = 1.0 - smoothstep(r * (1.0 - borde * 0.65), r, dist);
			dentro = smoothstep(0.15, 0.85, dentro) * smoothstep(0.97, 0.85, t);  // pegado al jugador no se corta
			if (dentro * (1.0 - fantasma) > u) discard;
		}
	}
}
"""

## Silueta: se dibuja encima de Guido solo donde algo lo tapa (compara con la profundidad).
const CODIGO_SILUETA := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_back, blend_mix, shadows_disabled;

uniform sampler2D profundidad : hint_depth_texture, filter_nearest;
uniform vec4 color : source_color = vec4(0.62, 0.7, 0.8, 0.3);
uniform float activa = 1.0;
// Dónde está Guido y lo ancho que es (más si va en bici): lo que tape desde DENTRO de
// ese cilindro es él mismo (su cabeza, sus brazos, la bici) y no cuenta como obstáculo.
uniform vec3 pos_jugador;
uniform float radio_propio = 0.95;

void fragment() {
	float d = texture(profundidad, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	vec3 vista = v.xyz / v.w;
	float escena = -vista.z;  // distancia de lo que se ve en ese píxel
	float yo = -VERTEX.z;  // distancia de este trozo de Guido
	// Si lo que se ve está a menos de medio metro, es el propio Guido (o casi): no se dibuja
	if (activa < 0.5 || escena > yo - 0.6) discard;
	// ¿Lo que tapa está dentro del cilindro de Guido? Entonces se tapa a sí mismo: no se dibuja
	vec3 tapa = (INV_VIEW_MATRIX * vec4(vista, 1.0)).xyz;
	vec3 rel = tapa - pos_jugador;
	if (length(rel.xz) < radio_propio && rel.y > -0.5 && rel.y < 2.6) discard;
	// Solo el contorno: el centro casi no se ve, así no parece que Guido brille
	float borde = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = color.rgb;
	ALPHA = color.a * smoothstep(0.35, 0.95, borde);
}
"""

static var _shader_arbol: Shader
static var _shader_silueta: Shader


static func material_arbol(rugosidad: float) -> ShaderMaterial:
	if _shader_arbol == null:
		_shader_arbol = Shader.new()
		_shader_arbol.code = CODIGO_ARBOL
	var m := ShaderMaterial.new()
	m.shader = _shader_arbol
	m.set_shader_parameter("rugosidad", rugosidad)
	m.set_shader_parameter("borde", BORDE_CORTE)
	m.set_shader_parameter("fantasma", cuanto_fantasma())
	return m


static func material_silueta() -> ShaderMaterial:
	if _shader_silueta == null:
		_shader_silueta = Shader.new()
		_shader_silueta.code = CODIGO_SILUETA
	var m := ShaderMaterial.new()
	m.shader = _shader_silueta
	m.set_shader_parameter("color", COLOR_SILUETA)
	m.render_priority = 10
	return m


## Pone la silueta a todas las piezas del modelo (se dibuja por encima, solo si algo lo tapa).
static func poner_silueta(modelo: Node, mat: ShaderMaterial) -> void:
	for mi in modelo.find_children("*", "GeometryInstance3D", true, false):
		var g: GeometryInstance3D = mi
		if g.material_overlay == null:
			g.material_overlay = mat


## Lo que queda visible de lo oculto (0 si el interruptor "camara_fantasma" está apagado).
static func cuanto_fantasma() -> float:
	return FANTASMA if Fisica.on("camara_fantasma") else 0.0


## Lo que se desvanece suelta la nieve: la capa de nieve (shaders/nieve_encima.gdshader) no sabe volverse
## transparente y quedaba flotando como placas blancas. Mientras tanto usa una copia pelada del material
## (una sola por material, guardada en él mismo).
static func sin_nieve(g: GeometryInstance3D, si: bool) -> void:
	if si == g.has_meta("de_nieve"):
		return
	if si:
		var antes := []
		if g.material_override:
			antes.append(g.material_override)
			g.material_override = _pelado(g.material_override)
		elif g is MeshInstance3D and g.mesh:
			for i in g.mesh.get_surface_count():
				antes.append(g.get_surface_override_material(i))
				g.set_surface_override_material(i, _pelado(g.get_active_material(i)))
		g.set_meta("de_nieve", antes)
		return
	var antes: Array = g.get_meta("de_nieve")
	g.remove_meta("de_nieve")
	if g.material_override:
		if not antes.is_empty():
			g.material_override = antes[0]
	elif g is MeshInstance3D and g.mesh:
		for i in mini(antes.size(), g.mesh.get_surface_count()):
			g.set_surface_override_material(i, antes[i])


static func _pelado(m: Material) -> Material:
	if not (m is StandardMaterial3D) or m.has_meta("es_pelado") or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return m
	if m.next_pass != null and not (m.next_pass is ShaderMaterial and m.next_pass.shader == load("res://shaders/nieve_encima.gdshader")):
		return m
	if not m.has_meta("pelado"):
		var copia: StandardMaterial3D = m.duplicate()
		copia.next_pass = null
		copia.set_meta("es_pelado", true)
		m.set_meta("pelado", copia)
	return m.get_meta("pelado")


## Desvanece (o hace aparecer) un nodo y todo lo que lleva dentro, en vez de
## esconderlo de golpe. Llamar cada fotograma con lo que se quiere.
## `suave` = false lo hace de golpe (como antes).
static func fundir(nodo: Node3D, querer_visible: bool, delta: float, suave := true) -> void:
	var actual: float = nodo.get_meta("fundido", 0.0)  # 0 = se ve, 1 = escondido
	var objetivo := 0.0 if querer_visible else 1.0
	if not suave:
		actual = objetivo
	else:
		actual = move_toward(actual, objetivo, delta / TIEMPO_FUNDIDO)
	var fantasma := cuanto_fantasma()
	if is_equal_approx(actual, nodo.get_meta("fundido", -1.0)) and is_equal_approx(fantasma, nodo.get_meta("fantasma", -1.0)):
		return
	nodo.set_meta("fundido", actual)
	nodo.set_meta("fantasma", fantasma)
	nodo.visible = actual < 1.0 or fantasma > 0.0
	# Suave al principio y al final; escondido del todo queda el fantasma
	var t := actual * actual * (3.0 - 2.0 * actual) * (1.0 - fantasma)
	var piezas := nodo.find_children("*", "GeometryInstance3D", true, false)
	if nodo is GeometryInstance3D:
		piezas.append(nodo)
	for g in piezas:
		g.transparency = t
		sin_nieve(g, t > 0.0)
		# El fantasma no hace sombra: con el tejado oculto, el sol entra como antes
		apagar_sombra(g, actual >= 1.0)


## Quita (o devuelve) la sombra de una pieza. Las que son "solo sombra" (ver edificio.gd, _dibujo) se
## esconden: si se les quitara la sombra pasarían a dibujarse.
static func apagar_sombra(g: GeometryInstance3D, si: bool) -> void:
	if not g.has_meta("sombra_original"):
		g.set_meta("sombra_original", g.cast_shadow)
	var original: int = g.get_meta("sombra_original")
	if original == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		g.visible = not si
	else:
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if si else original
		SombraJunta.revisar(g)  # (si su sombra iba con las del barrio)
