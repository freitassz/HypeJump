shader_type canvas_item;
// Chão procedural das ilhas da ponte (BridgeSurface). Um ColorRect por ilha; tudo é
// calculado em coordenadas do mundo, então nenhuma ilha repete a outra.
// Camadas, de baixo para cima:
//   manchas grandes de tom -> tijolos onde o reboco gastou -> veias/rachaduras ->
//   granulado -> luz quente em poças -> borda (contorno, beirada acesa, sombra interna).
// O brilho final vira uma rampa de 6 tons com pontilhado (bayer), como pixel art.

// --- Estado (o script preenche) ---
group_uniforms ilha;
// Canto de cima à esquerda da ilha no mundo e o tamanho dela (px).
uniform vec2 rect_origin = vec2(0.0);
uniform vec2 rect_size = vec2(64.0);
uniform float seed = 0.0;

group_uniforms pixel;
// Lado do pixel do chão, em pixels do jogo.
uniform float pixel_size : hint_range(1.0, 4.0, 1.0) = 1.0;
// Pontilhado entre os tons (0 = faixas lisas).
uniform float dither : hint_range(0.0, 1.0, 0.01) = 0.55;

// --- Rampa (do mais escuro ao mais claro) ---
group_uniforms rampa;
uniform vec4 tone_0 : source_color = vec4(0.075, 0.03, 0.04, 1.0);
uniform vec4 tone_1 : source_color = vec4(0.12, 0.05, 0.06, 1.0);
uniform vec4 tone_2 : source_color = vec4(0.16, 0.07, 0.075, 1.0);
uniform vec4 tone_3 : source_color = vec4(0.20, 0.095, 0.09, 1.0);
uniform vec4 tone_4 : source_color = vec4(0.25, 0.13, 0.11, 1.0);
uniform vec4 tone_5 : source_color = vec4(0.32, 0.17, 0.13, 1.0);
// Brilho médio do chão (0 a 1). Mexe em tudo de uma vez.
uniform float brightness : hint_range(0.0, 1.0, 0.01) = 0.46;

// --- Manchas ---
group_uniforms manchas;
// Tamanho das manchas grandes (px).
uniform float stain_scale : hint_range(8.0, 200.0, 1.0) = 46.0;
uniform float stain_strength : hint_range(0.0, 1.0, 0.01) = 0.6;
// Manchas marrons mais quentes (a "terra" da referência).
uniform vec4 earth_color : source_color = vec4(0.30, 0.16, 0.09, 1.0);
uniform float earth_amount : hint_range(0.0, 1.0, 0.01) = 0.8;
uniform float earth_scale : hint_range(8.0, 300.0, 1.0) = 80.0;

// --- Tijolos ---
group_uniforms tijolos;
uniform vec2 brick_size = vec2(10.0, 5.0);
// Quanto do chão mostra tijolo (0 = nada, 1 = tudo).
uniform float brick_amount : hint_range(0.0, 1.0, 0.01) = 0.5;
uniform float brick_patch_scale : hint_range(8.0, 200.0, 1.0) = 34.0;
// Contraste do tijolo contra o reboco.
uniform float brick_contrast : hint_range(0.0, 0.5, 0.01) = 0.26;

// --- Veias e rachaduras ---
group_uniforms rachaduras;
uniform float crack_scale : hint_range(4.0, 100.0, 0.5) = 20.0;
// Espessura (0,02 = fio fino).
uniform float crack_width : hint_range(0.0, 0.2, 0.005) = 0.05;
// Quanto do chão tem rachadura.
uniform float crack_amount : hint_range(0.0, 1.0, 0.01) = 0.42;
// Quanto as veias serpenteiam.
uniform float crack_warp : hint_range(0.0, 2.0, 0.01) = 0.7;

// --- Granulado ---
group_uniforms granulado;
uniform float grain_amount : hint_range(0.0, 0.2, 0.005) = 0.05;
uniform float speck_amount : hint_range(0.0, 0.2, 0.005) = 0.04;

// --- Luz ---
group_uniforms luz;
uniform vec4 warm_light : source_color = vec4(1.0, 0.42, 0.14, 1.0);
// Poças de luz quente espalhadas (como fogo perto).
uniform float pool_amount : hint_range(0.0, 1.0, 0.01) = 0.5;
uniform float pool_scale : hint_range(20.0, 400.0, 1.0) = 120.0;
// Luz da lava subindo pelas beiradas.
uniform float edge_light : hint_range(0.0, 1.0, 0.01) = 0.5;
uniform float edge_light_reach : hint_range(1.0, 40.0, 0.5) = 12.0;
uniform float flicker_speed : hint_range(0.0, 8.0, 0.1) = 2.0;

// --- Borda ---
group_uniforms borda;
uniform vec4 outline_color : source_color = vec4(0.035, 0.012, 0.02, 1.0);
uniform vec4 rim_color : source_color = vec4(0.62, 0.26, 0.14, 1.0);
uniform vec4 rim_hot_color : source_color = vec4(0.92, 0.45, 0.2, 1.0);
uniform float outline_width : hint_range(0.0, 4.0, 1.0) = 1.0;
uniform float rim_width : hint_range(0.0, 6.0, 1.0) = 2.0;
uniform float inner_shadow_width : hint_range(0.0, 8.0, 1.0) = 3.0;
// Raio das quinas arredondadas.
uniform float corner_radius : hint_range(0.0, 12.0, 0.5) = 3.0;
// Lascas na beirada (px).
uniform float edge_chip : hint_range(0.0, 3.0, 0.1) = 1.0;
group_uniforms;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21) + seed * 0.013);
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec2 hash2(vec2 p) {
	return vec2(hash(p), hash(p + 17.17));
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float value = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		value += noise(p) * amp;
		p = p * 2.02 + vec2(11.3, 7.9);
		amp *= 0.5;
	}
	return value / 0.9375;
}

// Distância até a divisa entre duas células (0 em cima da divisa).
float cell_edge(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 r = o + hash2(i + o) * 0.9 - f;
			float d = dot(r, r);
			if (d < d1) { d2 = d1; d1 = d; }
			else if (d < d2) { d2 = d; }
		}
	}
	return sqrt(d2) - sqrt(d1);
}

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	const float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[x + y * 4] + 0.5) / 16.0;
}

vec3 tone(int i) {
	if (i <= 0) return tone_0.rgb;
	if (i == 1) return tone_1.rgb;
	if (i == 2) return tone_2.rgb;
	if (i == 3) return tone_3.rgb;
	if (i == 4) return tone_4.rgb;
	return tone_5.rgb;
}

void fragment() {
	vec2 cell = floor(world / pixel_size);
	vec2 p = cell * pixel_size + pixel_size * 0.5;
	vec2 s = p + seed * 37.0;

	// --- Distância até a borda da ilha (quinas arredondadas e lascadas) ---
	vec2 local = p - rect_origin;
	vec2 dist = min(local, rect_size - local);
	float d;
	if (dist.x < corner_radius && dist.y < corner_radius) {
		d = corner_radius - length(vec2(corner_radius) - dist);
	} else {
		d = min(dist.x, dist.y);
	}
	d -= floor(noise(s / 3.0) * (edge_chip + 0.99));
	if (d < 0.0) {
		discard;
	}

	// --- Brilho do chão ---
	float v = brightness;
	// Manchas grandes.
	v += (fbm(s / stain_scale) - 0.5) * stain_strength;

	// Tijolos onde o reboco gastou.
	float row = floor(s.y / brick_size.y);
	vec2 bp = vec2(s.x + mod(row, 2.0) * brick_size.x * 0.5, s.y);
	vec2 brick_id = floor(bp / brick_size);
	vec2 in_brick = bp - brick_id * brick_size;
	float reveal = smoothstep(1.0 - brick_amount - 0.06, 1.0 - brick_amount + 0.06,
			fbm(s / brick_patch_scale + 19.0));
	// Bordas do remendo de tijolo esfarelam em pontos.
	reveal *= step(0.25, hash(cell + 3.1) + reveal * 0.8);
	if (reveal > 0.0) {
		bool mortar = in_brick.x < 1.0 || in_brick.y < 1.0;
		float brick_tone = (hash(brick_id) - 0.5) * 0.08;
		float brick_v = mortar ? -brick_contrast * 0.6 : brick_contrast * 0.55 + brick_tone;
		// Topo do tijolo pega um pouco de luz.
		if (!mortar && in_brick.y < 2.0) brick_v += 0.04;
		v += brick_v * reveal;
	}

	// Veias orgânicas: células distorcidas, só onde a máscara deixa.
	vec2 warp = (vec2(noise(s / 9.0), noise(s / 9.0 + 5.2)) - 0.5) * crack_warp;
	float edge = cell_edge(s / crack_scale + warp);
	float crack_mask = step(1.0 - crack_amount, fbm(s / 40.0 + 31.0));
	if (edge < crack_width && crack_mask > 0.5) {
		v = min(v, 0.1);
	} else if (edge < crack_width * 2.2 && crack_mask > 0.5) {
		// Lado de cima da rachadura um pouco mais claro: dá relevo.
		v += 0.05;
	}

	// Granulado e pontinhos.
	v += (hash(cell) - 0.5) * grain_amount * 2.0;
	float speck = hash(cell + 9.7);
	if (speck > 1.0 - speck_amount) v += 0.1;
	else if (speck < speck_amount) v -= 0.1;

	// Sombra interna junto da borda (a beirada é mais alta que o chão).
	float rim_start = outline_width + rim_width;
	if (d < rim_start + inner_shadow_width) {
		v -= 0.12 * (1.0 - (d - rim_start) / max(inner_shadow_width, 0.001));
	}

	// --- Vira paleta, com pontilhado ---
	float q = clamp(v, 0.0, 0.999) * 6.0;
	float bay = mix(0.5, bayer4(cell), dither);
	int index = int(floor(q) + (fract(q) > bay ? 1.0 : 0.0));
	vec3 col = tone(min(index, 5));

	// Terra marrom por cima, em degraus.
	float earth = smoothstep(0.42, 0.62, fbm(s / earth_scale + 71.0)) * earth_amount;
	float earth_q = floor(earth * 3.0 + bayer4(cell + 1.0) * dither) / 3.0;
	col = mix(col, col * (earth_color.rgb / max(tone_3.rgb, vec3(0.01))), clamp(earth_q, 0.0, 1.0) * 0.6);

	// --- Luz quente: poças e lava pelas beiradas ---
	float flick = 0.88 + 0.12 * sin(TIME * flicker_speed * 3.0 + p.x * 0.05)
			+ 0.05 * sin(TIME * flicker_speed * 7.1 + p.y * 0.08);
	float pool = smoothstep(0.5, 0.75, fbm(s / pool_scale + 101.0)) * pool_amount;
	float glow = pool + exp(-d / edge_light_reach) * edge_light * flick;
	float glow_q = floor(clamp(glow, 0.0, 1.0) * 4.0 + bayer4(cell + 2.0) * dither) / 4.0;
	col += warm_light.rgb * glow_q * 0.16;

	// --- Borda ---
	if (d < outline_width) {
		col = outline_color.rgb;
	} else if (d < rim_start) {
		// Beirada: mais quente onde a lava ilumina mais (tremendo).
		float hot = step(0.55, noise(s / 6.0 + TIME * 0.4) * flick);
		col = mix(rim_color.rgb, rim_hot_color.rgb, hot * edge_light);
		// Sem pontilhado na beirada; só um risco escuro aqui e ali.
		if (hash(cell + 4.4) < 0.08) col = rim_color.rgb * 0.7;
	}

	COLOR = vec4(col, 1.0);
}
