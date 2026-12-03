shader_type canvas_item;
// Fundo do poço do inferno: ar escaldante que ondula, chamas lentas subindo, luz de lava
// vinda de baixo e brasas brilhantes. Tudo pixelado. Use num ColorRect de tela cheia.

group_uniforms geral;
// Lado do bloco, em pixels do jogo (base 320x180).
uniform float pixel_size : hint_range(1.0, 8.0, 1.0) = 2.0;
uniform vec2 view_size = vec2(320.0, 180.0);
// 0 = escuro total, 1 = tudo visível (a cutscene anima isso).
uniform float light : hint_range(0.0, 1.0) = 1.0;
// Quanto o jogador já caiu, em pixels: faz o fundo e as brasas passarem para cima.
uniform float scroll = 0.0;
uniform float anim_fps : hint_range(0.0, 60.0, 1.0) = 14.0;

group_uniforms cores;
uniform vec4 c0 : source_color = vec4(0.015, 0.005, 0.012, 1.0);
uniform vec4 c1 : source_color = vec4(0.13, 0.02, 0.035, 1.0);
uniform vec4 c2 : source_color = vec4(0.40, 0.06, 0.03, 1.0);
uniform vec4 c3 : source_color = vec4(0.80, 0.24, 0.05, 1.0);
uniform vec4 c4 : source_color = vec4(1.0, 0.60, 0.14, 1.0);

group_uniforms calor;
// Calor base do ambiente inteiro.
uniform float heat_level : hint_range(0.0, 1.0, 0.01) = 0.30;
// Força das línguas de fogo no fundo.
uniform float flame_strength : hint_range(0.0, 1.5, 0.01) = 0.55;
uniform float flame_speed : hint_range(0.0, 3.0, 0.01) = 0.45;
uniform float flame_scale : hint_range(10.0, 200.0, 1.0) = 55.0;
// Ondulação do ar quente (px) e sua velocidade.
uniform float shimmer : hint_range(0.0, 8.0, 0.1) = 2.5;
uniform float shimmer_speed : hint_range(0.0, 8.0, 0.1) = 2.0;
// Pulsar do calor, como se o ar respirasse.
uniform float pulse_amount : hint_range(0.0, 0.5, 0.01) = 0.12;
uniform float pulse_speed : hint_range(0.0, 6.0, 0.05) = 1.6;
uniform float dither : hint_range(0.0, 1.0, 0.01) = 0.6;
// Escurece as laterais.
uniform float vignette : hint_range(0.0, 1.0, 0.01) = 0.35;

group_uniforms lava;
// Força da luz de lava vinda de baixo (sutil por padrão).
uniform float lava_glow : hint_range(0.0, 1.5, 0.01) = 0.55;
// Até que altura da tela a luz chega (0 a 1).
uniform float lava_reach : hint_range(0.1, 1.0, 0.01) = 0.45;
// Tremida da luz.
uniform float lava_flicker : hint_range(0.0, 0.5, 0.01) = 0.12;

group_uniforms brasas;
uniform float ember_density : hint_range(0.0, 1.0, 0.01) = 0.35;
// Tamanho do miolo em pixels.
uniform float ember_size : hint_range(1.0, 8.0, 0.5) = 3.0;
// Intensidade do brilho em volta.
uniform float ember_glow : hint_range(0.0, 2.0, 0.05) = 1.0;
// Velocidade com que sobem (px/s).
uniform float ember_rise : hint_range(0.0, 120.0, 1.0) = 26.0;
uniform float ember_flicker : hint_range(0.0, 12.0, 0.1) = 5.0;
uniform vec4 ember_color : source_color = vec4(1.0, 0.45, 0.10, 1.0);
uniform vec4 ember_hot : source_color = vec4(1.0, 0.85, 0.40, 1.0);
group_uniforms;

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
	if (idx <= 0) return c0.rgb;
	if (idx == 1) return c1.rgb;
	if (idx == 2) return c2.rgb;
	if (idx == 3) return c3.rgb;
	return c4.rgb;
}

// Brasas: uma por célula da grade, sobem balançando e piscam. Miolo quadrado + brilho em degraus.
vec3 embers(vec2 p, float t, float par, float cs, float sz, float fade) {
	vec2 q = p + vec2(0.0, (t * ember_rise + scroll) * par);
	vec2 g = floor(q / cs);
	vec3 acc = vec3(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = g + vec2(float(i), float(j));
			if (hash(id) > ember_density) {
				continue;
			}
			float r2 = hash(id + vec2(3.1, 7.7));
			float r3 = hash(id + vec2(9.3, 1.9));
			vec2 c = (id + vec2(0.15 + 0.7 * r2, 0.15 + 0.7 * r3)) * cs;
			c.x += sin(t * (0.8 + r2 * 1.6) + r3 * 40.0) * 5.0;
			vec2 dq = abs(q - c);
			float cheb = max(dq.x, dq.y);
			float s = sz * (0.6 + 0.8 * r3);
			float fl = 0.5 + 0.5 * sin(t * ember_flicker * (0.6 + r2) + r3 * 50.0);
			if (cheb <= s * 0.5) {
				acc = max(acc, mix(ember_color.rgb, ember_hot.rgb, fl) * (0.75 + 0.5 * fl) * fade);
			} else if (cheb <= s * 1.5) {
				acc = max(acc, ember_color.rgb * 0.30 * ember_glow * (0.4 + fl) * fade);
			} else if (cheb <= s * 2.6) {
				acc = max(acc, ember_color.rgb * 0.13 * ember_glow * (0.4 + fl) * fade);
			}
		}
	}
	return acc;
}

void fragment() {
	float ps = max(pixel_size, 1.0);
	vec2 cell = floor(UV * view_size / ps);
	vec2 p = (cell + 0.5) * ps;
	float t = anim_fps > 0.0 ? floor(TIME * anim_fps) / anim_fps : TIME;
	float height = 1.0 - p.y / view_size.y;

	// Ar quente: o desenho todo ondula de lado.
	float wob = sin(p.y * 0.09 + t * shimmer_speed) * shimmer + sin(p.y * 0.23 - t * shimmer_speed * 1.4) * shimmer * 0.5;
	vec2 q = vec2(p.x + wob, p.y);

	// Chamas lentas subindo.
	float n = fbm(vec2(q.x / flame_scale, (q.y + scroll * 0.3) / (flame_scale * 1.4) + t * flame_speed));

	// Luz de lava de baixo: forte no pé da tela e some com a altura.
	float grad = 1.0 - smoothstep(0.0, lava_reach, height);
	float temp = heat_level * (0.55 + 0.9 * n);
	temp += grad * lava_glow * (0.75 + 0.5 * n);
	temp += (n - 0.5) * flame_strength * (0.25 + grad);
	temp += grad * lava_flicker * sin(t * 4.7 + p.x * 0.07 + n * 6.0);
	temp *= 1.0 + pulse_amount * sin(t * pulse_speed + n * 3.0);

	float v = clamp(temp, 0.0, 1.0) * 4.0;
	float bay = mix(0.5, bayer4(cell), dither);
	int idx = clamp(int(floor(v)) + (fract(v) > bay ? 1 : 0), 0, 4);
	vec3 col = palette(idx);

	// Brasas em duas camadas (a de trás é menor e mais lenta).
	float fade = 1.0 - smoothstep(0.7, 1.0, height);
	col += embers(p, t, 0.55, 34.0, ember_size * 0.7, fade * 0.7);
	col += embers(p + vec2(57.0, 31.0), t, 1.0, 28.0, ember_size, fade);

	float edge = abs(UV.x - 0.5) * 2.0;
	col *= 1.0 - vignette * edge * edge;
	COLOR = vec4(col * light, 1.0);
}
