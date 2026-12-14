// Água (Rio, Lago Espelhado, Pântano, fonte): a textura em pixel art presa ao mundo, correndo devagar,
// com reflexos que piscam em poucos pixels. Recebe a luz da cena (a Fogueira aparece nela).
shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D textura : source_color, filter_nearest, repeat_enable;
uniform vec4 tom : source_color = vec4(1.0);
uniform float escala = 0.75; // repetições por metro (24 px/m com a textura de 32)
uniform vec2 corrente = vec2(0.06, 0.0);
uniform float brilho = 0.35; // um pouco de luz própria, para a água não sumir à noite

varying vec3 p_mundo;

void vertex() {
	p_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = p_mundo.xz * escala + TIME * corrente;
	uv = floor(uv * 32.0) / 32.0; // a corrente anda de pixel em pixel
	vec3 c = texture(textura, uv).rgb * tom.rgb;
	float pisca = step(0.92, fract(sin(dot(floor(uv * 32.0), vec2(12.99, 78.23)) + floor(TIME * 3.0)) * 43758.5));
	ALBEDO = c + vec3(0.25, 0.35, 0.4) * pisca * 0.6;
	ROUGHNESS = 0.25;
	METALLIC = 0.0;
	EMISSION = c * brilho;
}
