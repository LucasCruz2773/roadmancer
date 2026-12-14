// Folhagem 3D (moitas, hortênsias, copas das árvores, verduras) com vento.
// - Textura de folhas presa ao mundo, nas três direções (como o triplanar do StandardMaterial3D),
//   na mesma escala de pixel do resto do cenário. A textura acompanha o tufo quando ele balança.
// - Vento: o alto de cada tufo anda um pouco e a base fica parada; cada tufo tem a sua fase (pela
//   posição dele no mundo), então a copa "respira" sem andar toda junta. Vale também para MultiMesh
//   (MODEL_MATRIX já inclui a transformação de cada instância).
shader_type spatial;
render_mode world_vertex_coords, specular_disabled;

uniform sampler2D textura : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 tom : source_color = vec4(1.0);
uniform float escala = 0.7; // repetições da textura por metro
uniform float balanco = 0.03; // quanto o alto de cada tufo anda com o vento (metros)
uniform float velocidade = 1.1;
uniform float calombos = 0.22; // quanto a superfície do tufo é irregular (fração do tamanho dele)
uniform float textura_forca = 1.0; // 0 = cor lisa (as copas low poly, a grama), 1 = textura de folhas

varying vec3 p_mundo;
varying vec3 n_mundo;

void vertex() {
	p_mundo = VERTEX; // antes do vento: a textura anda junto com as folhas
	n_mundo = NORMAL;
	vec3 o = MODEL_MATRIX[3].xyz;
	float meia_altura = max(length(MODEL_MATRIX[1].xyz) * 0.5, 0.001);
	// calombos: o contorno do tufo fica irregular, como um maço de folhas (presos ao mundo: não tremem)
	float calombo = sin(VERTEX.x * 5.3 + VERTEX.y * 3.1) * sin(VERTEX.z * 4.7 - VERTEX.y * 2.9);
	VERTEX += NORMAL * calombo * meia_altura * calombos;
	float peso = clamp((VERTEX.y - o.y) / (meia_altura * 2.0) + 0.5, 0.0, 1.0);
	float f = TIME * velocidade + o.x * 0.37 + o.z * 0.29;
	VERTEX += vec3(sin(f), 0.0, sin(f * 0.83 + 1.7) * 0.6) * balanco * peso;
}

void fragment() {
	vec3 w = pow(abs(n_mundo), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 c = texture(textura, p_mundo.zy * escala).rgb * w.x
		+ texture(textura, p_mundo.xz * escala).rgb * w.y
		+ texture(textura, p_mundo.xy * escala).rgb * w.z;
	ALBEDO = mix(vec3(1.0), c, textura_forca) * tom.rgb;
	ROUGHNESS = 1.0;
}
