// Valores por personaje del modo barato. Van en la malla (instance uniform), no en el material: así todos los
// que usan las mismas texturas comparten material, y cambiar un color no crea nada nuevo.
// Los índices tienen que ser los mismos en los tres sombreadores. Colores: 0xRRGGBB en un entero.
#include "suciedad.gdshaderinc"
#include "dibujos.gdshaderinc"
instance uniform ivec4 colores_cuerpo : instance_index(0) = ivec4(14393720, 5058586, 3154721, 3154721);   // piel, iris, pelo, barba
instance uniform ivec4 colores_a : instance_index(1) = ivec4(16777215);   // torso 1 2 3, piernas 1
instance uniform ivec4 colores_b : instance_index(2) = ivec4(16777215);   // piernas 2 3, pies 1 2
instance uniform ivec4 colores_c : instance_index(3) = ivec4(16777215);   // pies 3, espalda 1 2 3
instance uniform ivec4 colores_d : instance_index(4) = ivec4(16777215);   // sombrero 1 2 3, lentes 1
instance uniform vec4 infeccion : instance_index(5) = vec4(0.0);          // enfermo, sangre, mugre, semilla
instance uniform vec4 mirada : instance_index(6) = vec4(0.0);             // ojos lechosos, brillo, podrido, tipo de ojos (+ 10 o 20: ojo muerto)
instance uniform vec4 dibujos : instance_index(7) = vec4(0.0);            // dibujo del torso, de las piernas, marca de la cara, semilla de la marca
instance uniform vec4 tatuaje : instance_index(8) = vec4(0.0);            // capa + 1 (negativo: en la cabeza), centro en la UV, tamaño
instance uniform vec4 tatuaje_matriz : instance_index(9) = vec4(0.0);     // metros por UV

vec3 a_color(int n) {
	vec3 c = vec3(float((n >> 16) & 255), float((n >> 8) & 255), float(n & 255)) / 255.0;
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}
