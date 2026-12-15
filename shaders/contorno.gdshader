// Pós-processo do "3D com cara de pixel art": num render pequeno (640x360), contorna as silhuetas com
// uma linha escura de 1 pixel (onde a profundidade salta) e acende as quinas viradas para a luz (onde a
// normal muda), como o traço de um sprite. Fica num quadro preso na câmera, desenhado por cima do mundo
// opaco. A névoa e os objetos transparentes (números, partículas) vêm depois e não ganham contorno.
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D tela : hint_screen_texture, filter_nearest;
uniform sampler2D profundidade : hint_depth_texture, filter_nearest;
uniform sampler2D normais : hint_normal_roughness_texture, filter_nearest;
uniform vec4 cor_contorno : source_color = vec4(0.035, 0.04, 0.055, 1.0);
uniform float forca_contorno = 0.78;
uniform float forca_quina = 0.22;
uniform float salto_profundidade = 0.06; // fração da distância: o quanto a profundidade tem que saltar
uniform float some_longe = 60.0; // metros: o contorno some aos poucos na distância (a Bruma engole)

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float distancia(vec2 uv, mat4 inv_proj) {
	float d = texture(profundidade, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec3 cor = texture(tela, SCREEN_UV).rgb;
	float d0 = distancia(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 n0 = texture(normais, SCREEN_UV).xyz * 2.0 - 1.0;
	float borda = 0.0;
	float quina = 0.0;
	vec2 viz[4] = vec2[4](vec2(px.x, 0.0), vec2(-px.x, 0.0), vec2(0.0, px.y), vec2(0.0, -px.y));
	for (int k = 0; k < 4; k++) {
		vec2 uv = SCREEN_UV + viz[k];
		float d = distancia(uv, INV_PROJECTION_MATRIX);
		// silhueta: o vizinho está bem mais longe (este pixel é a beira do que está na frente)
		if (d - d0 > salto_profundidade * d0) {
			borda = 1.0;
		}
		vec3 n = texture(normais, uv).xyz * 2.0 - 1.0;
		if (abs(d - d0) < salto_profundidade * d0 && dot(n0, n) < 0.72) {
			// quina: só no lado de cima/esquerda, para a luz parecer vir de cima
			quina = max(quina, (k == 1 || k == 3) ? 1.0 : 0.0);
		}
	}
	float perto = 1.0 - smoothstep(some_longe * 0.6, some_longe, d0);
	vec3 c = cor;
	c = mix(c, c * (1.0 + forca_quina), quina * (1.0 - borda) * perto);
	c = mix(c, cor_contorno.rgb, borda * forca_contorno * perto);
	ALBEDO = c;
}
