// A Bruma viva (névoa volumétrica): ruído 3D que se mexe devagar, mais densa embaixo, sumindo nas bordas
// do volume. Vai num FogVolume; a luz da cena (a lua, a Fogueira, os lampiões) atravessa e acende a névoa,
// o que dá os fachos de luz. Só funciona no renderizador Forward+ com a névoa volumétrica ligada.
shader_type fog;

uniform float densidade = 0.6;
uniform vec4 cor : source_color = vec4(0.62, 0.68, 0.74, 1.0);
uniform vec4 brilho : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float escala = 0.12;
uniform vec3 vento = vec3(0.05, 0.004, 0.025);
uniform float queda_altura = 0.35; // quanto mais alto no volume, menos névoa
uniform float borda = 2.5; // metros de borda suave
uniform float corte = 0.42; // ruído abaixo disso é ar limpo (rolos de névoa separados)
uniform sampler3D ruido : repeat_enable, filter_linear;

void fog() {
	vec3 p = WORLD_POSITION * escala + vento * TIME;
	float n = texture(ruido, p).r * 0.68 + texture(ruido, p * 2.7 + vec3(0.0, TIME * 0.015, 0.0)).r * 0.32;
	float rolos = smoothstep(corte, corte + 0.28, n);
	float base_volume = OBJECT_POSITION.y - SIZE.y * 0.5;
	float altura = clamp(exp(-queda_altura * max(WORLD_POSITION.y - base_volume, 0.0)), 0.0, 1.0);
	float dentro = clamp(-SDF / borda, 0.0, 1.0);
	DENSITY = densidade * rolos * altura * dentro;
	ALBEDO = cor.rgb;
	EMISSION = brilho.rgb;
}
