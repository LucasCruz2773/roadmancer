// Chama em pixel art (a Fogueira, as tochas, a Queimada): ruído que sobe, cortado em cinco cores
// (branco-quente, amarelo, laranja, vermelho e brasa) numa grade de "pixels" própria, para ler como
// pixel art em qualquer tamanho. O quadro fica em pé, virado para a câmera (só gira em volta do eixo Y).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float pixels_largura = 18.0; // pixels da chama na largura (a altura segue a proporção do quadro)
uniform float proporcao = 1.6; // altura / largura do quadro
uniform float velocidade = 1.7;
uniform float intensidade = 1.0; // 1 = chama normal; mais = mais alta e mais clara
uniform float semente = 0.0;
uniform vec4 c_miolo : source_color = vec4(1.0, 0.97, 0.8, 1.0);
uniform vec4 c_amarelo : source_color = vec4(1.0, 0.8, 0.26, 1.0);
uniform vec4 c_laranja : source_color = vec4(0.97, 0.49, 0.12, 1.0);
uniform vec4 c_vermelho : source_color = vec4(0.78, 0.2, 0.09, 1.0);
uniform vec4 c_brasa : source_color = vec4(0.42, 0.09, 0.07, 1.0);
uniform float brilho_hdr = 2.2; // quanto a chama passa do branco (para o glow)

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
	return 0.55 * ruido(p) + 0.3 * ruido(p * 2.1 + 3.7) + 0.15 * ruido(p * 4.3 + 9.1);
}

void vertex() {
	// fica de pé, de frente para a câmera (billboard no eixo Y), mantendo a escala do nó
	vec3 frente = INV_VIEW_MATRIX[2].xyz;
	frente.y = 0.0;
	frente = normalize(frente + vec3(0.0001));
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), frente));
	float ex = length(MODEL_MATRIX[0].xyz);
	float ey = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(lado * ex, 0.0), vec4(0.0, ey, 0.0, 0.0), vec4(frente, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 grade = vec2(pixels_largura, floor(pixels_largura * proporcao));
	vec2 uv = (floor(UV * grade) + 0.5) / grade;
	float y = 1.0 - uv.y; // 0 embaixo, 1 em cima
	float x = (uv.x - 0.5) * 2.0;
	float t = TIME * velocidade;
	float n = fbm(vec2(uv.x * 3.2 + semente, uv.y * 2.6 + t));
	float n2 = fbm(vec2(uv.x * 6.0 - semente, uv.y * 5.0 + t * 1.6));
	float largura = (1.0 - pow(y, 0.9)) * (0.55 + 0.45 * n) + 0.04;
	float v = 1.0 - abs(x + (n2 - 0.5) * 0.35 * y) / max(largura, 0.001);
	v += (n - 0.5) * 0.35;
	v *= clamp(1.25 - y * (1.0 / max(intensidade, 0.3)), 0.0, 1.0);
	v *= smoothstep(0.0, 0.08, y + 0.02);
	if (v < 0.12) {
		discard;
	}
	vec3 c = c_brasa.rgb;
	if (v > 0.82) {
		c = c_miolo.rgb * brilho_hdr;
	} else if (v > 0.62) {
		c = c_amarelo.rgb * (1.0 + brilho_hdr * 0.5);
	} else if (v > 0.42) {
		c = c_laranja.rgb * (1.0 + brilho_hdr * 0.25);
	} else if (v > 0.25) {
		c = c_vermelho.rgb;
	}
	ALBEDO = c;
}
