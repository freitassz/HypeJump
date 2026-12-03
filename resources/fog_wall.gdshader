shader_type canvas_item;
// Parede de névoa negra pixelada. Use num ColorRect que cubra a área da parede.
// A borda é gerada por ruído, então qualquer comprimento de parede sai diferente (bom para geração procedural).
// Da borda para dentro: franja translúcida pontilhada -> nuvem escura -> miolo quase preto.

// --- Pixelização ---
group_uniforms pixel;
// Lado de cada bloco, em pixels do jogo (base 320x180).
uniform float pixel_size : hint_range(1.0, 16.0, 1.0) = 2.0;
// Quadros por segundo da animação (0 = contínua).
uniform float anim_fps : hint_range(0.0, 60.0, 1.0) = 10.0;
// Usa a posição no mundo: peças de parede vizinhas ficam emendadas.
uniform bool world_space = true;

// --- Forma da parede ---
group_uniforms forma;
// Tamanho do ColorRect em pixels (precisa ser igual ao size do nó).
uniform vec2 rect_size = vec2(320.0, 180.0);
// Lado do retângulo onde a névoa fica: a borda visível fica no lado oposto.
uniform int fog_side : hint_enum("Direita", "Esquerda", "Baixo", "Cima") = 0;
// Distância, a partir do lado aberto do retângulo, até a borda média da névoa (px).
uniform float edge_offset : hint_range(0.0, 400.0, 1.0) = 20.0;
// Quanto a borda serpenteia (px).
uniform float edge_wobble : hint_range(0.0, 60.0, 0.5) = 10.0;
// Comprimento das ondas da borda (px).
uniform float edge_scale : hint_range(8.0, 300.0, 1.0) = 70.0;
// Línguas de névoa que avançam além da borda (px).
uniform float lobe_amount : hint_range(0.0, 150.0, 1.0) = 45.0;
uniform float lobe_scale : hint_range(20.0, 400.0, 1.0) = 160.0;
// Mude para gerar uma parede diferente.
uniform float seed = 0.0;

// --- Espessura ---
group_uniforms espessura;
// Largura da franja translúcida entre o chão e a névoa densa (px).
uniform float fringe_width : hint_range(1.0, 120.0, 1.0) = 26.0;
// Profundidade até a névoa ficar totalmente escura (px).
uniform float core_depth : hint_range(4.0, 300.0, 1.0) = 70.0;
// Quanto as nuvens deformam a franja (px).
uniform float puff_strength : hint_range(0.0, 80.0, 0.5) = 28.0;

// --- Nuvens e movimento ---
group_uniforms nuvens;
// Tamanho das nuvens (px).
uniform float cloud_scale : hint_range(8.0, 300.0, 1.0) = 56.0;
// Esticamento das nuvens (x maior = faixas horizontais, como na referência).
uniform vec2 cloud_stretch = vec2(1.8, 1.0);
// Quanto o ruído se retorce.
uniform float warp_strength : hint_range(0.0, 3.0, 0.05) = 1.1;
uniform float drift_speed : hint_range(0.0, 3.0, 0.01) = 0.25;
uniform vec2 drift_direction = vec2(-1.0, 0.1);
// Velocidade em que a borda ondula.
uniform float billow_speed : hint_range(0.0, 2.0, 0.01) = 0.3;

// --- Cores (do mais escuro ao mais claro) ---
group_uniforms cores;
uniform vec4 color_core : source_color = vec4(0.02, 0.015, 0.035, 1.0);
uniform vec4 color_dark : source_color = vec4(0.07, 0.055, 0.10, 1.0);
uniform vec4 color_mid : source_color = vec4(0.16, 0.13, 0.21, 1.0);
uniform vec4 color_wisp : source_color = vec4(0.34, 0.30, 0.42, 1.0);
// Quanto as cores claras aparecem (0 = tudo escuro).
uniform float light_amount : hint_range(0.0, 1.5, 0.01) = 0.8;
// Pontilhado entre tons e na transparência.
uniform float dither : hint_range(0.0, 1.0, 0.01) = 0.8;
// Passos de transparência da franja (1 = recorte seco).
uniform int alpha_levels : hint_range(1, 5) = 3;
// Opacidade máxima do miolo (1 = parede sólida).
uniform float core_opacity : hint_range(0.0, 1.0, 0.01) = 1.0;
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
	if (idx <= 0) return color_core.rgb;
	if (idx == 1) return color_dark.rgb;
	if (idx == 2) return color_mid.rgb;
	return color_wisp.rgb;
}

void fragment() {
	float px = max(pixel_size, 1.0);
	vec2 lp = (floor(local_pos / px) + 0.5) * px;
	vec2 cell = floor((world_space ? world_pos : local_pos) / px);
	vec2 wp = (cell + 0.5) * px;
	float t = anim_fps > 0.0 ? floor(TIME * anim_fps) / anim_fps : TIME;

	// Distância a partir do lado aberto (a) e coordenada ao longo da borda (tang).
	float a;
	float tang;
	if (fog_side == 0) {
		a = lp.x;
		tang = wp.y;
	} else if (fog_side == 1) {
		a = rect_size.x - lp.x;
		tang = wp.y;
	} else if (fog_side == 2) {
		a = lp.y;
		tang = wp.x;
	} else {
		a = rect_size.y - lp.y;
		tang = wp.x;
	}

	// Borda: ondas pequenas + línguas grandes que avançam para fora.
	float sd = seed * 13.37;
	float wobble = (fbm(vec2(tang / edge_scale + sd, t * billow_speed)) - 0.5) * 2.0 * edge_wobble;
	float lobe = pow(fbm(vec2(tang / lobe_scale + sd + 31.0, 4.0 + t * billow_speed * 0.15)), 3.0) * lobe_amount * 4.0;
	float edge = edge_offset + wobble - lobe;

	// Nuvens à deriva, esticadas e retorcidas.
	vec2 drift = normalize(drift_direction + vec2(1e-4)) * t * drift_speed;
	vec2 uv = wp / (cloud_scale * cloud_stretch) + sd;
	vec2 q = vec2(
		fbm(uv + vec2(0.0, 1.7) - drift * 0.5),
		fbm(uv + vec2(5.2, 1.3) + drift * 0.3));
	float cn = fbm(uv + warp_strength * q - drift);

	// Profundidade dentro da névoa, deformada pelas nuvens.
	float d = a - edge + (cn - 0.5) * puff_strength;
	if (d < -2.0) {
		discard;
	}

	float bay = mix(0.5, bayer4(cell), dither);

	// Transparência: sobe do chão até a névoa densa, em degraus pontilhados.
	float dens = clamp(d / fringe_width, 0.0, 1.0);
	float levels = float(alpha_levels);
	float aq = dens * levels;
	float alpha = (floor(aq) + (fract(aq) > bay ? 1.0 : 0.0)) / levels;
	if (alpha <= 0.0) {
		discard;
	}

	// Cor: nuvens altas ficam claras perto da borda; quanto mais fundo, mais preto.
	float deep = clamp(d / core_depth, 0.0, 1.0);
	float L = clamp(cn * 1.4 - 0.15, 0.0, 1.0) * (1.0 - deep * 0.95) * light_amount;
	float lq = L * 3.0;
	int idx = int(floor(lq)) + (fract(lq) > bay ? 1 : 0);
	idx = clamp(idx, 0, 3);

	COLOR = vec4(palette(idx), alpha * mix(1.0, core_opacity, deep));
}
