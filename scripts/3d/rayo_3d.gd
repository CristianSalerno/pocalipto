extends Node3D
## UN RAYO: de la nube al suelo, un canal quebrado (se parte al medio y se corre de costado, varias veces)
## con ramas que se abren para abajo y se apagan antes. Destella dos o tres veces y se apaga.
## Arriba, la nube se ilumina por dentro (un resplandor redondo que mira a la cámara).
## Si cae cerca, además una luz en el suelo que ilumina todo alrededor un instante.
## Adaptado del rayo de Freedom Fleet (barco/rayo.gd). Lo lanza scripts/3d/tormenta_3d.gd.
## El dibujo no le hace caso a la niebla: así se ve aunque caiga lejos.

const DURA := 0.8  # (s) lo que dura entero

## Brilla sumando luz: el centro blanco y un halo azulado que se apaga hacia los bordes.
const SOMBREADOR := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float brillo = 1.0;
uniform vec3 centro : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 halo : source_color = vec3(0.55, 0.65, 1.0);
uniform bool nube = false;
void fragment() {
	if (nube) {
		float r = length(UV - vec2(0.5)) * 2.0;
		ALBEDO = halo * exp(-r * r * 3.5) * (1.0 - smoothstep(0.55, 1.0, r)) * 0.9 * brillo;
	} else {
		float d = abs(UV.x - 0.5) * 2.0;
		ALBEDO = (centro * exp(-d * d * 14.0) * 4.0 + halo * exp(-d * 2.4) * 1.5) * brillo * COLOR.a;
	}
}
"""
static var _sombreador: Shader

var apagado := false  # (uno invisible al empezar, para que el sombreador ya esté listo con el primero de verdad)
var _mat: ShaderMaterial
var _mat_nube: ShaderMaterial
var _nube: MeshInstance3D
var _luz: OmniLight3D
var _t := 0.0
var _golpes: Array[float] = []  # cuándo vuelve a destellar
var _cerca := 0.0  # 1 = encima tuyo, 0 = en el horizonte


## Un rayo que baja hasta `suelo` desde `alto` metros, de ancho `ancho` (más ancho lejos, para que se vea),
## con la forma que sale de `semilla`. `cerca` (0 a 1) prende la luz que ilumina alrededor.
static func caer(padre: Node, suelo: Vector3, alto: float, ancho: float, semilla: int, cerca: float) -> Node3D:
	var rayo: Node3D = load("res://scripts/3d/rayo_3d.gd").new()
	padre.add_child(rayo)
	rayo.global_position = suelo
	rayo._armar(alto, ancho, semilla, cerca)
	return rayo


func _armar(alto: float, ancho: float, semilla: int, cerca: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	_cerca = cerca
	if _sombreador == null:
		_sombreador = Shader.new()
		_sombreador.code = SOMBREADOR
	# El canal: de arriba (un poco corrido) al suelo, partiéndolo y corriendo los medios de costado.
	var arriba := Vector3(rng.randf_range(-0.25, 0.25) * alto, alto, rng.randf_range(-0.25, 0.25) * alto)
	var canal := _quebrar([arriba, Vector3.ZERO], rng, 0.22, 7)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cinta(st, canal, ancho, 1.0, 1.0)
	# Las ramas: salen de la mitad de arriba, se abren para abajo y para afuera, más finitas.
	for b in rng.randi_range(3, 8):
		var i := rng.randi_range(int(canal.size() * 0.08), int(canal.size() * 0.7))
		var desde: Vector3 = canal[i]
		var afuera := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
		var largo := alto * rng.randf_range(0.12, 0.38)
		var hasta := desde + afuera * largo * rng.randf_range(0.5, 1.0) + Vector3.DOWN * largo
		hasta.y = maxf(hasta.y, alto * 0.06)  # (las ramas no llegan al suelo: solo el canal)
		var rama := _quebrar([desde, hasta], rng, 0.28, 5)
		_cinta(st, rama, ancho * rng.randf_range(0.35, 0.6), rng.randf_range(0.35, 0.7), 0.2)
		if rng.randf() < 0.5:  # (alguna rama con su ramita)
			var j := rng.randi_range(1, rama.size() - 2)
			var punta: Vector3 = rama[j] + Vector3(rng.randf_range(-1, 1), -1.2, rng.randf_range(-1, 1)) * largo * 0.3
			punta.y = maxf(punta.y, alto * 0.06)
			_cinta(st, _quebrar([rama[j], punta], rng, 0.3, 4), ancho * 0.25, 0.3, 0.1)
	_mat = ShaderMaterial.new()
	_mat.shader = _sombreador
	_mat.set_shader_parameter("brillo", 0.0)
	_mat.render_priority = 6  # (después de la niebla y la lluvia, que si no lo tapan)
	var malla := MeshInstance3D.new()
	malla.mesh = st.commit()
	malla.material_override = _mat
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.extra_cull_margin = alto
	malla.layers = 1
	add_child(malla)
	# La nube que se ilumina por dentro, arriba del rayo.
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2.ONE * alto * 1.1
	_mat_nube = _mat.duplicate()
	_mat_nube.set_shader_parameter("nube", true)
	_nube = MeshInstance3D.new()
	_nube.mesh = cuadro
	_nube.material_override = _mat_nube
	_nube.position = arriba + Vector3.UP * ancho * 2.0
	_nube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_nube)
	_mirar_camara()
	# Los destellos: el primero y uno o dos más enseguida (el mismo canal que vuelve a prender).
	_golpes = [0.0]
	for k in rng.randi_range(1, 2):
		_golpes.append(_golpes[-1] + rng.randf_range(0.07, 0.2))
	if cerca > 0.05:
		_luz = OmniLight3D.new()
		_luz.light_color = Color(0.75, 0.82, 1.0)
		_luz.omni_range = lerpf(40.0, 120.0, cerca)
		_luz.omni_attenuation = 0.7
		_luz.shadow_enabled = false
		_luz.light_energy = 0.0
		_luz.position = Vector3(0, 6.0, 0)
		add_child(_luz)


## Parte cada tramo al medio y corre el medio de costado (lo que se corre, según el largo del tramo).
static func _quebrar(puntos: Array, rng: RandomNumberGenerator, aspero: float, veces: int) -> Array:
	var pts := puntos.duplicate()
	for v in veces:
		var salida := [pts[0]]
		for i in range(1, pts.size()):
			var a: Vector3 = pts[i - 1]
			var b: Vector3 = pts[i]
			var lado := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 0.4), rng.randf_range(-1, 1))
			salida.append((a + b) * 0.5 + lado * a.distance_to(b) * aspero)
			salida.append(b)
		pts = salida
	return pts


## La cinta del rayo por los puntos: dos tiras cruzadas (se ve desde cualquier lado), que se afinan hacia la punta.
static func _cinta(st: SurfaceTool, pts: Array, ancho: float, brillo: float, punta: float) -> void:
	for lado: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		for i in range(1, pts.size()):
			var a: Vector3 = pts[i - 1]
			var b: Vector3 = pts[i]
			var ka := float(i - 1) / float(pts.size() - 1)
			var kb := float(i) / float(pts.size() - 1)
			var de_lado := (b - a).normalized().cross(lado).normalized()
			if de_lado.length() < 0.1:
				de_lado = lado
			var wa := ancho * lerpf(1.0, punta, ka) * 0.5
			var wb := ancho * lerpf(1.0, punta, kb) * 0.5
			var ca := Color(1, 1, 1, brillo * lerpf(1.0, 0.7, ka))
			var cb := Color(1, 1, 1, brillo * lerpf(1.0, 0.7, kb))
			for v: Array in [[a - de_lado * wa, 0.0, ca], [a + de_lado * wa, 1.0, ca], [b + de_lado * wb, 1.0, cb],
					[a - de_lado * wa, 0.0, ca], [b + de_lado * wb, 1.0, cb], [b - de_lado * wb, 0.0, cb]]:
				st.set_color(v[2])
				st.set_uv(Vector2(v[1], 0.0))
				st.add_vertex(v[0])


func _process(delta: float) -> void:
	_t += delta
	var g := destello(22.0)
	g = maxf(g, 0.25 * (1.0 - smoothstep(0.0, DURA, _t)))  # (y queda un resplandor que se va)
	if apagado:
		g = 0.0
	_mat.set_shader_parameter("brillo", g)
	_mat_nube.set_shader_parameter("brillo", 0.0 if apagado else maxf(g, 0.35 * (1.0 - smoothstep(0.0, DURA, _t))))
	_mirar_camara()
	if _luz:
		_luz.light_energy = g * 8.0 * _cerca
	if _t > DURA:
		queue_free()


## Cuánto destella ahora (0 a 1): cada golpe prende de golpe y se apaga rápido.
func destello(rapidez := 18.0) -> float:
	var g := 0.0
	for s in _golpes:
		var dt := _t - s
		if dt >= 0.0:
			g = maxf(g, exp(-dt * rapidez))
	return 0.0 if apagado else g


func _mirar_camara() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or _nube == null:
		return
	var hacia := cam.global_position - _nube.global_position
	if hacia.length() > 0.01:
		_nube.look_at(cam.global_position, Vector3.UP if absf(hacia.normalized().y) < 0.98 else Vector3.FORWARD, true)
