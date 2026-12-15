// Sprite de pixel art (personagem ou monstro) dentro do mundo 3D. O mesmo jeito do Hotel da Última Noite
// (shaders/sprite_personagem.gdshader de lá), adaptado para a câmera que gira:
// - recorta um quadro da folha (quadros de tamanho fixo, todos numa fila);
// - "plano em pé": o quadro fica virado para a câmera, mas cada pixel recebe a profundidade que teria com
//   o corpo em pé sobre os pés (a peça atrás nunca corta a cabeça; o que está na frente dos pés cobre);
// - a luz e a sombra da cena (lua, Fogueira, lanternas) caem no ponto onde o pixel estaria em pé, com a
//   normal de um corpo virado para a câmera, puxada para cima (ombros e cabeça pegam a luz do alto);
// - luz mínima, para não sumir no escuro; clarão (aparo, dor) e tom (monstros da Bruma);
// - o que acende no escuro (a lanterna, a viseira, os olhos dos monstros, o fogo) vem na folha com alfa 250
//   (tools/pixel/base.lua, ALFA_BRILHO) e brilha com luz própria.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D folha : source_color, filter_nearest;
uniform vec2 tamanho_quadro = vec2(48.0, 48.0);
uniform vec2 tamanho_folha = vec2(480.0, 48.0);
uniform float quadro = 0.0;
uniform bool espelhar = false;
uniform bool profundidade_em_pe = true;
uniform float margem = 0.12;
uniform float luz_minima = 0.16;
uniform float normal_para_cima = 0.7;
uniform float corte_alpha = 0.5;
uniform vec3 tom = vec3(1.0);
uniform vec4 clarao = vec4(1.0, 0.9, 0.7, 0.0); // cor e força do clarão (a = 0: nada)

varying vec3 luz_pos;
varying vec3 luz_normal;

void vertex() {
	vec2 uv = UV;
	if (espelhar) {
		uv.x = 1.0 - uv.x;
	}
	UV = (vec2(quadro * tamanho_quadro.x, 0.0) + uv * tamanho_quadro) / tamanho_folha;
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip = PROJECTION_MATRIX * view;
	luz_pos = view.xyz;
	luz_normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (profundidade_em_pe) {
		vec4 pes = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
		vec3 cima = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		float tg = cima.z / max(cima.y, 0.15);
		vec4 em_pe = view;
		em_pe.z = pes.z + max(view.y - pes.y, 0.0) * tg + margem;
		vec4 clip_em_pe = PROJECTION_MATRIX * em_pe;
		clip.z = (clip_em_pe.z / clip_em_pe.w) * clip.w;
		vec3 pes_mundo = MODEL_MATRIX[3].xyz;
		vec3 lado_mundo = MODEL_MATRIX[0].xyz;
		float escala_y = length(MODEL_MATRIX[1].xyz);
		vec3 p_mundo = pes_mundo + lado_mundo * VERTEX.x + vec3(0.0, escala_y * max(VERTEX.y, 0.0), 0.0);
		luz_pos = (VIEW_MATRIX * vec4(p_mundo, 1.0)).xyz;
		vec3 para_camera = INV_VIEW_MATRIX[3].xyz - pes_mundo;
		para_camera.y = 0.0;
		vec3 n_mundo = normalize(normalize(para_camera) + vec3(0.0, normal_para_cima, 0.0));
		luz_normal = normalize((VIEW_MATRIX * vec4(n_mundo, 0.0)).xyz);
	}
	POSITION = clip;
}

void fragment() {
	vec4 cor = texture(folha, UV);
	if (cor.a < corte_alpha) {
		discard;
	}
	vec3 c = cor.rgb * tom;
	float acesa = 1.0 - step(0.99, cor.a); // alfa 250: brilha sozinho
	ALBEDO = mix(c, clarao.rgb, clarao.a);
	EMISSION = cor.rgb * mix(luz_minima, 1.35, acesa) * mix(tom, vec3(1.0), acesa) + clarao.rgb * clarao.a * 1.4;
	LIGHT_VERTEX = luz_pos;
	NORMAL = luz_normal;
}
