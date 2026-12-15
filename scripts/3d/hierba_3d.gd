extends MultiMeshInstance3D
## Hierba 3D: miles de matas de briznas que se mueven con el viento.
## Se dibujan todas de golpe (MultiMesh), así que casi no gastan.
## "sitios" = lista de casillas (Vector2i) donde puede crecer hierba.

var matas_por_casilla := 5  # menos con calidad baja
const ALTO_MIN := 0.18
const ALTO_MAX := 0.42

const SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 color_raiz : source_color = vec3(0.13, 0.16, 0.06);
uniform vec3 color_punta : source_color = vec3(0.48, 0.47, 0.24);
uniform float fuerza_viento = 0.09;
void vertex() {
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = UV.y;  // 0 abajo, 1 en la punta
	float viento = sin(TIME * 1.6 + mundo.x * 0.6 + mundo.z * 0.4) * fuerza_viento
		+ sin(TIME * 3.3 + mundo.x * 1.7) * fuerza_viento * 0.35;
	VERTEX.x += viento * h * h;
	VERTEX.z += viento * 0.6 * h * h;
}
void fragment() {
	ALBEDO = mix(color_raiz, color_punta, UV.y) * COLOR.rgb;
	ROUGHNESS = 0.95;
	// La hierba se ilumina como el suelo (mirando hacia arriba)
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	BACKLIGHT = vec3(0.25);
}
"""


## "origen" es el centro del trozo de hierba: cada trozo se dibuja solo si la cámara
## está cerca (visibility_range), así la hierba lejana no gasta.
func configurar(sitios: Array, semilla: int, origen := Vector3.ZERO, distancia_maxima := 0.0) -> void:
	position = origen
	if distancia_maxima > 0.0:
		visibility_range_end = distancia_maxima
		visibility_range_end_margin = 4.0
		visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _mata()
	mm.instance_count = sitios.size() * matas_por_casilla
	var i := 0
	for casilla in sitios:
		for k in matas_por_casilla:
			var pos := Vector3(casilla.x + rnd.randf(), 0, casilla.y + rnd.randf()) - origen
			var alto := rnd.randf_range(ALTO_MIN, ALTO_MAX)
			var base := Basis(Vector3.UP, rnd.randf() * TAU).scaled(Vector3(alto, alto, alto))
			mm.set_instance_transform(i, Transform3D(base, pos))
			var tono := rnd.randf_range(0.75, 1.15)
			mm.set_instance_color(i, Color(tono, tono * rnd.randf_range(0.95, 1.05), tono * 0.9))
			i += 1
	multimesh = mm
	var material := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	material.shader = sh
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Una mata: 6 briznas finas en forma de triángulo, de 1 m de alto (luego se encoge).
func _mata() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 99
	for b in 6:
		var ang := b * TAU / 6.0 + rnd.randf_range(-0.4, 0.4)
		var lado := Vector3(cos(ang), 0, sin(ang)) * 0.035
		var centro := Vector3(cos(ang + 1.3), 0, sin(ang + 1.3)) * rnd.randf_range(0.0, 0.12)
		var inclinacion := Vector3(cos(ang + 1.57), 0, sin(ang + 1.57)) * rnd.randf_range(0.05, 0.3)
		var alto := rnd.randf_range(0.6, 1.0)
		var punta := centro + inclinacion + Vector3(0, alto, 0)
		st.set_uv(Vector2(0, 0))
		st.add_vertex(centro - lado)
		st.set_uv(Vector2(1, 0))
		st.add_vertex(centro + lado)
		st.set_uv(Vector2(0.5, 1))
		st.add_vertex(punta)
	st.generate_normals()
	return st.commit()
