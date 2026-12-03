shader_type canvas_item;
// Lago de lava visto de cima, lá embaixo: placas de crosta escura flutuando em lava
// incandescente, com rachaduras brilhantes. Pixelado, com ar quente ondulando.
// Fica num CanvasLayer atrás da fase; o LavaBackdrop preenche camera/zoom/view_size.

group_uniforms camera;
uniform vec2 view_size = vec2(320.0, 180.0);
// Centro da câmera em coordenadas do mundo.
uniform vec2 camera = vec2(0.0);
uniform float zoom = 1.0;
// Quanto da câmera a lava acompanha: menor = mais fundo (mais longe da plataforma).
uniform float parallax : hint_range(0.0, 1.0, 0.01) = 0.15;

group_uniforms pixel;
uniform float pixel_size : hint_range(1.0, 8.0, 1.0) = 2.0;
uniform float anim_fps : hint_range(0.0, 60.0, 1.0) = 12.0;
uniform float dither : hint_range(0.0, 1.0, 0.01) = 0.3;

group_uniforms cores;
uniform vec4 color_crust : source_color = vec4(0.06, 0.012, 0.02, 1.0);
uniform vec4 color_dark : source_color = vec4(0.28, 0.04, 0.03, 1.0);
uniform vec4 color_mid : source_color = vec4(0.72, 0.19, 0.04, 1.0);
uniform vec4 color_bright : source_color = vec4(1.0, 0.48, 0.08, 1.0);
uniform vec4 color_hot : source_color = vec4(1.0, 0.82, 0.32, 1.0);

group_uniforms forma;
// Tamanho das placas de crosta (px).
uniform float plate_scale : hint_range(10.0, 400.0, 1.0) = 110.0;
// Quanto da superfície é crosta (o resto é lava aberta).
uniform float crust_cover : hint_range(0.0, 1.0, 0.01) = 0.6;
// Largura do brilho nas rachaduras entre placas.
uniform float crack_width : hint_range(0.02, 0.5, 0.01) = 0.14;
// Velocidade das placas à deriva.
uniform float plate_drift : hint_range(0.0, 2.0, 0.01) = 0.25;
uniform float flow_speed : hint_range(0.0, 2.0, 0.01) = 0.2;
// Quanto o líquido se retorce.
uniform float warp_strength : hint_range(0.0, 3.0, 0.05) = 0.9;

group_uniforms calor;
// Ondulação do ar quente (px).
uniform float shimmer : hint_range(0.0, 6.0, 0.1) = 1.5;
uniform float shimmer_speed : hint_range(0.0, 6.0, 0.1) = 1.5;
uniform float pulse_amount : hint_range(0.0, 0.5, 0.01) = 0.08;
// Escurece a lava por estar longe (0 = brilho total).
uniform float distance_dim : hint_range(0.0, 0.8, 0.01) = 0.5;
// Mistura com a névoa quente do ar (suaviza o contraste).
uniform float haze : hint_range(0.0, 0.8, 0.01) = 0.3;
group_uniforms;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec2 hash2(vec2 p) {
	return vec2(hash(p), hash(p + vec2(41.7, 17.3)));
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
	float ps = max(pixel_size, 1.0);
	vec2 cell = floor(UV * view_size / ps);
	vec2 sp = (cell + 0.5) * ps;
	float t = anim_fps > 0.0 ? floor(TIME * anim_fps) / anim_fps : TIME;

	// A lava anda mais devagar que a câmera: é o que dá a sensação de estar longe.
	vec2 off = floor(camera * parallax * zoom / ps) * ps;
	float wob = sin(sp.y * 0.07 + t * shimmer_speed) * shimmer + sin(sp.y * 0.19 - t * shimmer_speed * 1.3) * shimmer * 0.5;
	vec2 p = (sp + vec2(wob, 0.0) + off) / plate_scale;

	// Líquido retorcido.
	vec2 q = p + warp_strength * 0.35 * vec2(
		fbm(p * 0.8 + vec2(0.0, t * flow_speed)) - 0.5,
		fbm(p * 0.8 + vec2(7.0, -t * flow_speed)) - 0.5);

	// Placas (Voronoi): F1 = ponto mais próximo, F2 = segundo; a diferença é a borda.
	vec2 g = floor(q);
	vec2 f = fract(q);
	float f1 = 8.0;
	float f2 = 8.0;
	vec2 nearest = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = g + vec2(float(i), float(j));
			vec2 h = hash2(id);
			vec2 pt = vec2(float(i), float(j)) + 0.5 + 0.4 * sin(t * plate_drift + 6.2831 * h);
			float d = length(pt - f);
			if (d < f1) {
				f2 = f1;
				f1 = d;
				nearest = id;
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	float edge = f2 - f1;
	float crack = 1.0 - smoothstep(0.0, crack_width, edge);
	float rim = 1.0 - smoothstep(0.0, crack_width * 2.8, edge);
	bool molten = hash(nearest + 3.3) > crust_cover;
	float n = fbm(q * 3.0 - vec2(0.0, t * flow_speed));

	float temp;
	if (molten) {
		temp = 0.50 + 0.38 * n + rim * 0.12;
	} else {
		temp = 0.06 + 0.2 * n + rim * 0.22;
	}
	temp += crack * (0.50 + 0.2 * sin(t * 2.6 + hash(nearest) * 30.0));
	temp *= (1.0 - distance_dim) * (1.0 + pulse_amount * sin(t * 1.3 + n * 4.0));

	float v = clamp(temp, 0.0, 1.0) * 4.0;
	float bay = mix(0.5, bayer4(cell), dither);
	int idx = clamp(int(floor(v)) + (fract(v) > bay ? 1 : 0), 0, 4);
	vec3 col = palette(idx);
	col = mix(col, color_dark.rgb * 0.6, haze);
	COLOR = vec4(col, 1.0);
}
