shader_type canvas_item;
// Pixeliza as pedras desenhadas em vetor: vira pixel art com paleta fixa, contorno escuro
// e a luz da lava tingindo de laranja quem está mais perto do fundo da tela.
// A textura é o SubViewport das pedras (vetor em alta resolução).

group_uniforms pixel;
// Lado do bloco, em pixels do jogo.
uniform float pixel_size : hint_range(1.0, 8.0, 0.5) = 2.0;
uniform vec2 view_size = vec2(320.0, 180.0);
// 0 = escuro, 1 = visível (a cutscene anima).
uniform float light : hint_range(0.0, 1.0) = 1.0;
uniform float dither : hint_range(0.0, 1.0, 0.01) = 0.6;

group_uniforms paleta;
uniform vec4 outline_color : source_color = vec4(0.03, 0.01, 0.02, 1.0);
uniform vec4 crack_color : source_color = vec4(0.04, 0.015, 0.02, 1.0);
uniform vec4 rock_dark : source_color = vec4(0.12, 0.05, 0.06, 1.0);
uniform vec4 rock_mid : source_color = vec4(0.25, 0.10, 0.10, 1.0);
uniform vec4 rock_rim : source_color = vec4(0.50, 0.22, 0.14, 1.0);

group_uniforms lava;
uniform vec4 lava_tint : source_color = vec4(1.0, 0.40, 0.10, 1.0);
// Força da luz de lava nas pedras.
uniform float lava_light : hint_range(0.0, 1.5, 0.01) = 0.8;
// Até que altura da tela a luz chega (0 a 1).
uniform float lava_reach : hint_range(0.1, 1.0, 0.01) = 0.6;
uniform float flicker_speed : hint_range(0.0, 8.0, 0.1) = 2.0;
group_uniforms;

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	const float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

void fragment() {
	vec2 blocks = view_size / max(pixel_size, 0.5);
	vec2 cell = floor(UV * blocks);
	vec2 uv = (cell + 0.5) / blocks;
	vec2 step_uv = 1.0 / blocks;

	vec4 s = textureLod(TEXTURE, uv, 0.0);
	if (s.a < 0.5) {
		// Contorno: bloco vazio colado numa pedra.
		float near = 0.0;
		near = max(near, textureLod(TEXTURE, uv + vec2(step_uv.x, 0.0), 0.0).a);
		near = max(near, textureLod(TEXTURE, uv - vec2(step_uv.x, 0.0), 0.0).a);
		near = max(near, textureLod(TEXTURE, uv + vec2(0.0, step_uv.y), 0.0).a);
		near = max(near, textureLod(TEXTURE, uv - vec2(0.0, step_uv.y), 0.0).a);
		if (near < 0.5) {
			discard;
		}
		COLOR = vec4(outline_color.rgb * light, 1.0);
	} else {
		// O vetor só guarda o brilho; aqui ele vira a paleta.
		float lum = dot(s.rgb / max(s.a, 0.001), vec3(0.333));
		vec3 col = crack_color.rgb;
		if (lum >= 0.62) {
			col = rock_rim.rgb;
		} else if (lum >= 0.32) {
			col = rock_mid.rgb;
		} else if (lum >= 0.12) {
			col = rock_dark.rgb;
		}
		// Luz de lava de baixo, em degraus pontilhados e com tremida.
		float g = smoothstep(1.0 - lava_reach, 1.0, uv.y);
		float flick = 0.88 + 0.12 * sin(TIME * flicker_speed * 3.0 + cell.y * 0.4) + 0.06 * sin(TIME * flicker_speed * 7.3);
		float amount = g * lava_light * flick;
		float q = clamp(amount, 0.0, 1.0) * 3.0;
		float bay = mix(0.5, bayer4(cell), dither);
		float tint = (floor(q) + (fract(q) > bay ? 1.0 : 0.0)) / 3.0;
		float rim_boost = lum >= 0.62 ? 1.6 : 1.0;
		col = mix(col, lava_tint.rgb, clamp(tint * 0.45 * rim_boost, 0.0, 1.0));
		col += lava_tint.rgb * tint * 0.12 * rim_boost;
		COLOR = vec4(col * light, 1.0);
	}
}
