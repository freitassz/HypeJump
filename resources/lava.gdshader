shader_type canvas_item;
// Lava pixelada animada. Use num ColorRect (ou Sprite2D/Polygon2D) com um ShaderMaterial.
// O tamanho do "pixel" é em pixels do jogo (base 320x180), então combina com o resto da arte.

// --- Pixelização ---
group_uniforms pixel;
// Lado de cada bloco da lava, em pixels do jogo.
uniform float pixel_size : hint_range(1.0, 16.0, 1.0) = 2.0;
// Quadros por segundo da animação (0 = contínua). Valores baixos dão cara de sprite animado.
uniform float anim_fps : hint_range(0.0, 60.0, 1.0) = 12.0;
// Usa a posição no mundo em vez da local: várias peças de lava lado a lado ficam emendadas.
uniform bool world_space = true;

// --- Cores (do mais frio ao mais quente) ---
group_uniforms cores;
uniform vec4 color_crust : source_color = vec4(0.18, 0.03, 0.05, 1.0);
uniform vec4 color_dark : source_color = vec4(0.55, 0.07, 0.04, 1.0);
uniform vec4 color_mid : source_color = vec4(0.93, 0.33, 0.06, 1.0);
uniform vec4 color_bright : source_color = vec4(1.0, 0.72, 0.15, 1.0);
uniform vec4 color_hot : source_color = vec4(1.0, 0.97, 0.7, 1.0);
// Quantos tons da paleta aparecem (2 a 5).
uniform int color_steps : hint_range(2, 5) = 5;
// Desloca a paleta toda para o lado quente (+) ou frio (-).
uniform float heat : hint_range(-0.5, 0.5, 0.01) = 0.0;
// Pontilhado entre tons (estilo retrô). 0 = faixas lisas.
uniform float dither : hint_range(0.0, 1.0, 0.01) = 0.35;
// Multiplica o brilho (acima de 1 funciona bem com glow do WorldEnvironment).
uniform float emission : hint_range(0.0, 4.0, 0.05) = 1.0;

// --- Movimento do líquido ---
group_uniforms fluxo;
// Tamanho das manchas, em pixels do jogo.
uniform float noise_scale : hint_range(4.0, 200.0, 1.0) = 48.0;
uniform float flow_speed : hint_range(0.0, 3.0, 0.01) = 0.35;
// Direção em que a lava escorre.
uniform vec2 flow_direction = vec2(1.0, 0.15);
// Quanto o líquido se retorce (domain warp).
uniform float warp_strength : hint_range(0.0, 4.0, 0.05) = 1.6;
// Velocidade do "borbulhar" interno.
uniform float churn_speed : hint_range(0.0, 3.0, 0.01) = 0.6;

// --- Rachaduras / veios brilhantes ---
group_uniforms veios;
uniform float crack_amount : hint_range(0.0, 1.0, 0.01) = 0.55;
uniform float crack_width : hint_range(0.0, 0.2, 0.005) = 0.05;
uniform float crack_scale : hint_range(4.0, 200.0, 1.0) = 28.0;

// --- Superfície (borda de cima ondulando) ---
group_uniforms superficie;
uniform bool use_surface = true;
// Distância da borda de cima do retângulo até a superfície, em pixels do jogo.
uniform float surface_offset : hint_range(0.0, 64.0, 1.0) = 4.0;
uniform float wave_height : hint_range(0.0, 16.0, 0.5) = 2.0;
uniform float wave_length : hint_range(4.0, 200.0, 1.0) = 40.0;
uniform float wave_speed : hint_range(0.0, 5.0, 0.05) = 1.2;
// Faixa clara logo abaixo da superfície, em pixels.
uniform float surface_glow : hint_range(0.0, 24.0, 1.0) = 5.0;

// --- Bolhas que sobem e estouram na superfície ---
group_uniforms bolhas;
uniform float bubble_density : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float bubble_size : hint_range(1.0, 8.0, 0.5) = 2.5;
uniform float bubble_speed : hint_range(0.0, 3.0, 0.05) = 0.6;
// Até quantos pixels abaixo da superfície as bolhas aparecem.
uniform float bubble_depth : hint_range(4.0, 120.0, 1.0) = 30.0;
group_uniforms;

varying vec2 local_pos;
varying vec2 world_pos;

void vertex() {
	local_pos = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.1, 9.7);
		a *= 0.5;
	}
	return v;
}

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	const float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

vec3 palette(int idx) {
	if (idx <= 0) return color_crust.rgb;
	if (idx == 1) return color_dark.rgb;
	if (idx == 2) return color_mid.rgb;
	if (idx == 3) return color_bright.rgb;
	return color_hot.rgb;
}

void fragment() {
	float px = max(pixel_size, 1.0);
	vec2 base = world_space ? world_pos : local_pos;
	vec2 cell = floor(base / px);
	vec2 p = (cell + 0.5) * px;
	// A superfície sempre usa a posição local, para ficar presa ao topo do retângulo.
	vec2 lp = (floor(local_pos / px) + 0.5) * px;

	float t = anim_fps > 0.0 ? floor(TIME * anim_fps) / anim_fps : TIME;

	// Corpo do líquido: ruído retorcido escorrendo.
	vec2 uv = p / noise_scale;
	vec2 flow = normalize(flow_direction + vec2(1e-4)) * t * flow_speed;
	vec2 q = vec2(
		fbm(uv + vec2(0.0, t * churn_speed * 0.3)),
		fbm(uv + vec2(5.2, 1.3) - vec2(t * churn_speed * 0.2)));
	float n = fbm(uv + warp_strength * q - flow);

	// Veios: linhas finas onde um segundo ruído cruza o meio-tom.
	vec2 cuv = p / crack_scale + q * 0.8 - flow * 0.6;
	float ridge = abs(fbm(cuv) - 0.5);
	float crack = 1.0 - smoothstep(0.0, max(crack_width, 1e-4), ridge);
	n = mix(n, 1.0, crack * crack_amount);

	// Superfície ondulada.
	float depth = 1e6;
	if (use_surface) {
		float wx = lp.x * 6.2831 / wave_length;
		float wave = sin(wx + t * wave_speed) * 0.6 + sin(wx * 2.3 - t * wave_speed * 1.7) * 0.4;
		float surface_y = surface_offset + wave * wave_height;
		depth = lp.y - surface_y;
		if (depth < 0.0) {
			discard;
		}
		if (surface_glow > 0.0) {
			n += (1.0 - clamp(depth / surface_glow, 0.0, 1.0)) * 0.35;
		}
	}

	// Bolhas: uma coluna por faixa, cada uma com fase própria; sobem e estouram no topo.
	if (bubble_density > 0.0) {
		float col_w = bubble_size * 4.0;
		float col = floor(lp.x / col_w);
		float r = hash(vec2(col, 7.0));
		if (r < bubble_density) {
			float life = fract(t * bubble_speed * (0.6 + r) + hash(vec2(col, 3.0)));
			float by = surface_offset + bubble_depth * (1.0 - life);
			float bx = (col + 0.3 + 0.4 * hash(vec2(col, 11.0))) * col_w;
			float rad = bubble_size * (0.5 + 0.5 * life);
			float d = length(lp - vec2(bx, by));
			if (d < rad) {
				// Borda clara, miolo mais escuro: parece casca de bolha.
				n = d > rad - px ? max(n, 0.95) : min(n, 0.45);
			}
		}
	}

	// Quantiza em tons da paleta, com pontilhado opcional entre eles.
	float steps = float(clamp(color_steps, 2, 5));
	float v = clamp(n + heat, 0.0, 1.0) * (steps - 0.001);
	float threshold = mix(0.5, bayer4(cell), dither);
	int idx = int(floor(v)) + (fract(v) >= threshold ? 1 : 0);
	idx = clamp(idx, 0, int(steps) - 1);
	// Espalha os índices pelos 5 tons disponíveis.
	int pal = int(floor(float(idx) * 4.0 / (steps - 1.0) + 0.5));

	vec3 col = palette(pal) * emission;
	COLOR = vec4(col, COLOR.a);
}
