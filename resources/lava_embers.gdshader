shader_type canvas_item;
render_mode blend_add;
// Brasas subindo da lava, em três camadas com paralaxe (as de trás são menores e mais fracas).
// Soma luz por cima do fundo e por baixo da fase. O LavaBackdrop preenche camera/zoom/view_size.

group_uniforms camera;
uniform vec2 view_size = vec2(320.0, 180.0);
uniform vec2 camera = vec2(0.0);
uniform float zoom = 1.0;

group_uniforms brasas;
uniform float pixel_size : hint_range(1.0, 8.0, 1.0) = 2.0;
uniform float anim_fps : hint_range(0.0, 60.0, 1.0) = 14.0;
uniform float density : hint_range(0.0, 1.0, 0.01) = 0.3;
// Tamanho do miolo (px), da camada mais perto.
uniform float size : hint_range(1.0, 8.0, 0.5) = 3.0;
// Brilho em volta.
uniform float glow : hint_range(0.0, 2.0, 0.05) = 1.0;
// Velocidade com que sobem (px/s).
uniform float rise : hint_range(0.0, 120.0, 1.0) = 22.0;
uniform float flicker : hint_range(0.0, 12.0, 0.1) = 5.0;
uniform vec4 ember_color : source_color = vec4(1.0, 0.42, 0.10, 1.0);
uniform vec4 ember_hot : source_color = vec4(1.0, 0.82, 0.38, 1.0);
group_uniforms;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec3 layer(vec2 sp, float t, float par, float cs, float sz, float strength) {
	float ps = max(pixel_size, 1.0);
	vec2 q = sp + floor(camera * par * zoom / ps) * ps + vec2(0.0, t * rise * par);
	vec2 g = floor(q / cs);
	vec3 acc = vec3(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = g + vec2(float(i), float(j));
			if (hash(id + par * 13.0) > density) {
				continue;
			}
			float r2 = hash(id + vec2(3.1, 7.7));
			float r3 = hash(id + vec2(9.3, 1.9));
			vec2 c = (id + vec2(0.15 + 0.7 * r2, 0.15 + 0.7 * r3)) * cs;
			c.x += sin(t * (0.8 + r2 * 1.6) + r3 * 40.0) * 5.0;
			vec2 dq = abs(q - c);
			float cheb = max(dq.x, dq.y);
			float s = sz * (0.6 + 0.8 * r3);
			float fl = 0.5 + 0.5 * sin(t * flicker * (0.6 + r2) + r3 * 50.0);
			if (cheb <= s * 0.5) {
				acc = max(acc, mix(ember_color.rgb, ember_hot.rgb, fl) * (0.75 + 0.5 * fl) * strength);
			} else if (cheb <= s * 1.5) {
				acc = max(acc, ember_color.rgb * 0.30 * glow * (0.4 + fl) * strength);
			} else if (cheb <= s * 2.6) {
				acc = max(acc, ember_color.rgb * 0.13 * glow * (0.4 + fl) * strength);
			}
		}
	}
	return acc;
}

void fragment() {
	float ps = max(pixel_size, 1.0);
	vec2 cell = floor(UV * view_size / ps);
	vec2 sp = (cell + 0.5) * ps;
	float t = anim_fps > 0.0 ? floor(TIME * anim_fps) / anim_fps : TIME;
	vec3 col = layer(sp + vec2(91.0, 17.0), t, 0.25, 46.0, size * 0.6, 0.45);
	col += layer(sp + vec2(23.0, 61.0), t, 0.5, 38.0, size * 0.8, 0.7);
	col += layer(sp, t, 0.85, 56.0, size, 1.0);
	COLOR = vec4(col, 1.0);
}
