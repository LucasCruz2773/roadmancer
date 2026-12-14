// A Bruma: mar de névoa azul-violeta embaixo e em volta da ilha. Plano horizontal com ruído que anda
// devagar, cortado em poucos tons (pixel art) e com pontilhado nas bordas (padrão Bayer na grade da tela,
// que no render de 640x360 vira o pontilhado grosso do pixel art). Sem transparência suave.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 cor_funda : source_color = vec4(0.13, 0.09, 0.23, 1.0);
uniform vec4 cor_media : source_color = vec4(0.27, 0.2, 0.42, 1.0);
uniform vec4 cor_clara : source_color = vec4(0.47, 0.39, 0.66, 1.0);
uniform float escala = 0.11; // tamanho dos rolos de névoa
uniform vec2 vento = vec2(0.018, 0.007);
uniform float cobertura = 0.55; // 0 = quase limpo, 1 = coberto
uniform float opacidade = 1.0;
uniform float niveis = 4.0;
uniform float semente = 0.0;
// clareira em volta da ilha (raio, em metros); a onda de luz quando a Bruma recua empurra a borda
uniform float clareira = 0.0;
uniform float borda_clareira = 3.0;
uniform vec2 centro = vec2(0.0);
// luz quente da estrada vazando na névoa (0 a 1)
uniform float calor = 0.0;
uniform vec4 cor_calor : source_color = vec4(0.95, 0.55, 0.25, 1.0);

varying vec3 p_mundo;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * ruido(p);
		p = p * 2.07 + vec2(1.3, 7.1);
		a *= 0.5;
	}
	return v;
}

float bayer4(vec2 frag) {
	ivec2 p = ivec2(mod(frag, 4.0));
	int idx = p.x + p.y * 4;
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[idx] + 0.5) / 16.0;
}

void vertex() {
	p_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = p_mundo.xz * escala + TIME * vento + vec2(semente * 13.7, semente * 5.1);
	float n = fbm(p);
	float d = 1.0 - cobertura;
	float v = smoothstep(d - 0.15, d + 0.35, n);
	if (clareira > 0.0) {
		float r = length(p_mundo.xz - centro);
		v *= smoothstep(clareira, clareira + borda_clareira, r);
	}
	float dither = bayer4(FRAGCOORD.xy);
	float q = floor(v * niveis + dither) / niveis;
	if (q <= 0.0 || q * opacidade < dither * 0.35) {
		discard;
	}
	vec3 c = mix(cor_funda.rgb, cor_media.rgb, smoothstep(0.0, 0.6, q));
	c = mix(c, cor_clara.rgb, smoothstep(0.55, 1.0, q) * 0.85);
	c = mix(c, cor_calor.rgb, calor * q * 0.35);
	ALBEDO = c;
}
