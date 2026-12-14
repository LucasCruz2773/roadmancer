// Sprite 2D em pixel art dentro do diorama 3D (caravana, escolta, monstros). Adaptado do
// sprite_personagem.gdshader do Last Night Hotel para a câmera isométrica que gira:
// - Recorta um quadro da sprite sheet (quadros de tamanho fixo) e fica sempre de frente para a câmera
//   (cada pixel do quadro cai num pixel da tela: a malha tem 1 pixel = 1/24 m, a escala da câmera).
// - Profundidade de "plano em pé": o quadro é desenhado de frente para a câmera, mas cada pixel recebe a
//   profundidade que teria se a figura estivesse em pé, num plano vertical sobre os pés. Assim a casa
//   atrás não corta a cabeça e o que está na frente dos pés cobre o corpo.
// - Luz e sombra no ponto "em pé" (LIGHT_VERTEX), com a normal de um corpo virado para a câmera.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D folha : source_color, filter_nearest;
uniform vec2 tamanho_quadro = vec2(32.0, 32.0);
uniform vec2 tamanho_folha = vec2(256.0, 256.0);
uniform vec2 quadro = vec2(0.0, 0.0); // coluna, linha
uniform bool espelhar = false;
uniform float margem = 0.08; // metros em direção à câmera, para não brigar com o chão
uniform float luz_minima = 0.12; // a figura não some no escuro
uniform float normal_para_cima = 0.6;
uniform float corte_alpha = 0.5;
uniform vec3 tom = vec3(1.0);
uniform float clarao = 0.0; // 0 a 1: pisca branco (aparo perfeito, golpe)
uniform float opacidade = 1.0; // some em pontinhos (1 = inteiro)

varying vec3 luz_pos;
varying vec3 luz_normal;

void vertex() {
	vec2 uv = UV;
	if (espelhar) {
		uv.x = 1.0 - uv.x;
	}
	UV = (quadro * tamanho_quadro + uv * tamanho_quadro) / tamanho_folha;

	vec3 pes_mundo = MODEL_MATRIX[3].xyz;
	float escala = length(MODEL_MATRIX[0].xyz);
	vec3 direita = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 acima = normalize(INV_VIEW_MATRIX[1].xyz);
	vec3 p = pes_mundo + (direita * VERTEX.x + acima * VERTEX.y) * escala;
	vec4 view = VIEW_MATRIX * vec4(p, 1.0);
	vec4 pes = VIEW_MATRIX * vec4(pes_mundo, 1.0);
	vec3 cima = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; // "para cima" do mundo, visto da câmera
	float tg = cima.z / max(cima.y, 0.15);
	vec4 em_pe = view;
	em_pe.z = pes.z + max(view.y - pes.y, 0.0) * tg + margem;
	vec4 clip = PROJECTION_MATRIX * view;
	vec4 clip_em_pe = PROJECTION_MATRIX * em_pe;
	clip.z = (clip_em_pe.z / clip_em_pe.w) * clip.w;
	POSITION = clip;

	float altura = max(view.y - pes.y, 0.0) / max(cima.y, 0.15);
	vec3 p_em_pe = pes_mundo + direita * (view.x - pes.x) + vec3(0.0, altura, 0.0);
	luz_pos = (VIEW_MATRIX * vec4(p_em_pe, 1.0)).xyz;
	vec3 para_camera = INV_VIEW_MATRIX[2].xyz;
	para_camera.y = 0.0;
	vec3 n_mundo = normalize(normalize(para_camera + vec3(0.0001)) + vec3(0.0, normal_para_cima, 0.0));
	luz_normal = normalize((VIEW_MATRIX * vec4(n_mundo, 0.0)).xyz);
}

void fragment() {
	vec4 cor = texture(folha, UV);
	if (cor.a < corte_alpha) {
		discard;
	}
	if (opacidade < 1.0) {
		vec2 px = floor(UV * tamanho_folha);
		float vez = fract(sin(dot(px, vec2(12.9898, 78.233))) * 43758.5453);
		if (vez > opacidade) {
			discard;
		}
	}
	vec3 c = mix(cor.rgb * tom, vec3(1.0), clarao);
	ALBEDO = c;
	EMISSION = c * luz_minima + vec3(1.0) * clarao * 1.5;
	LIGHT_VERTEX = luz_pos;
	NORMAL = luz_normal;
}
