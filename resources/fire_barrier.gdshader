shader_type canvas_item;
render_mode blend_mix, unshaded;
// Cortina de fogo pixelada de uma borda da barreira (FireBarrier). O script cria um ColorRect
// por lado e preenche os parâmetros de "estado"; ajuste aparência nas outras seções.
// Tudo é calculado em coordenadas do mundo, então os 4 lados se emendam.
// As chamas são opacas (paleta em degraus, como pixel art); o brilho em volta é translúcido.

// --- Estado (o script atualiza a cada quadro) ---
group_uniforms estado;
// 0 = borda horizontal (cima/baixo), 1 = borda vertical (esquerda/direita).
uniform int side_mode = 0;
// Linha da borda no mundo: y da borda horizontal ou x da borda vertical.
uniform float base_line = 0.0;
// Começo e fim da borda no mundo (x da horizontal, y da vertical).
uniform vec2 span = vec2(0.0, 100.0);
// 0 = apagada, 1 = acesa (anima ao ligar e desligar).
uniform float power : hint_range(0.0, 2.0) = 1.0;
// Ponto da borda mais perto do player (mesma coordenada de `span`).
uniform float focus = 50.0;
// Quanto o player está perto desta borda (0 = longe, 1 = encostado).
uniform float proximity : hint_range(0.0, 1.0) = 0.0;

// --- Forma das chamas ---
group_uniforms forma;
// Altura das chamas com o player longe (px).
uniform float idle_height : hint_range(0.0, 40.0, 0.5) = 7.0;
// Altura extra que as chamas ganham perto do player (px).
uniform float rise_height : hint_range(0.0, 120.0, 0.5) = 46.0;
// Largura do trecho que se levanta perto do player (px).
uniform float rise_spread : hint_range(4.0, 200.0, 1.0) = 46.0;
// Largura das bordas verticais em relação à altura (0,35 = coluna fina).
uniform float column_ratio : hint_range(0.1, 1.0, 0.01) = 0.2;
// Brilho no chão em volta da base (px).
uniform float glow_length : hint_range(0.0, 40.0, 0.5) = 14.0;
uniform float glow_strength : hint_range(0.0, 2.0, 0.01) = 0.45;

// --- Movimento ---
group_uniforms movimento;
uniform float pixel_size : hint_range(1.0, 8.0, 1.0) = 2.0;
uniform float anim_fps : hint_range(0.0, 60.0, 1.0) = 14.0;
// Velocidade em que o fogo sobe (px/s).
uniform float rise_speed : hint_range(0.0, 200.0, 1.0) = 70.0;
// Tamanho dos rolos de fogo (px).
uniform float noise_scale : hint_range(2.0, 60.0, 0.5) = 11.0;
// Quanto o ruído recorta as línguas.
uniform float flicker : hint_range(0.0, 1.5, 0.01) = 0.75;

// --- Cores (da brasa à chama branca) ---
group_uniforms cores;
uniform vec4 color_ember : source_color = vec4(0.55, 0.06, 0.03, 1.0);
uniform vec4 color_flame : source_color = vec4(1.0, 0.32, 0.05, 1.0);
uniform vec4 color_bright : source_color = vec4(1.0, 0.68, 0.16, 1.0);
uniform vec4 color_core : source_color = vec4(1.0, 0.95, 0.72, 1.0);
// Multiplica o brilho final.
uniform float emission : hint_range(0.0, 4.0, 0.05) = 1.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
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
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float value = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 3; i++) {
		value += noise(p) * amp;
		p = p * 2.03 + vec2(17.1, 3.7);
		amp *= 0.5;
	}
	return value;
}

void fragment() {
	vec2 pos = floor(world / pixel_size) * pixel_size + pixel_size * 0.5;
	float t = anim_fps > 0.0 ? floor(TIME * anim_fps) / anim_fps : TIME;

	// Coordenada ao longo da borda e distância "acima" da base.
	float along;
	float h;
	float lateral;
	if (side_mode == 0) {
		along = pos.x;
		h = base_line - pos.y;
		lateral = 0.0;
	} else {
		along = clamp(pos.y, span.x, span.y);
		lateral = abs(pos.x - base_line);
		// Beiradas irregulares que sobem com o fogo (senão a coluna fica uma faixa reta).
		float ragged = noise(vec2(pos.x / 5.0, (pos.y + t * rise_speed) / 7.0)) - 0.5;
		lateral = max(lateral + ragged * 6.0, 0.0);
		// Acima do topo da coluna, as chamas do canto continuam subindo.
		h = max(span.x - pos.y, 0.0) + lateral / column_ratio;
	}
	// Fora das pontas da borda horizontal, nada (a borda vertical cobre o canto).
	float inside = side_mode == 0 ? step(span.x, along) * step(along, span.y) : 1.0;

	// Altura das chamas aqui: baixa sempre, alta perto do player, com línguas irregulares.
	float near = exp(-pow((along - focus) / rise_spread, 2.0)) * proximity;
	float tongue = 0.7 + 0.6 * noise(vec2(along / 9.0, t * 1.7));
	float height = (idle_height + rise_height * near) * tongue * power;

	// Ruído subindo: o fogo "corre" para cima no mundo.
	vec2 flow = vec2(pos.x, pos.y + t * rise_speed) / noise_scale;
	float n = fbm(flow + vec2(0.0, t * 0.4));

	float fire = 0.0;
	if (h >= 0.0 && height > 0.5) {
		float shape = 1.0 - h / height;
		fire = shape * 1.25 - (1.0 - n) * flicker * (0.35 + 0.65 * (h / height));
	}
	fire = clamp(fire, 0.0, 1.0) * inside;

	// Luz no chão em volta da base (abaixo dela na horizontal, dos lados na vertical).
	float below = side_mode == 0 ? max(-h, 0.0) : 0.0;
	float glow = 0.0;
	if (glow_length > 0.0 && (h < 0.0 || side_mode == 1)) {
		float d = side_mode == 0 ? below : max(lateral - 1.0, 0.0);
		glow = exp(-d / glow_length) * glow_strength * clamp(power, 0.0, 1.0) * (0.6 + near * 0.9);
		glow *= 0.85 + 0.3 * n;
		glow *= inside;
		// Em degraus, como o resto da arte.
		glow = floor(glow * 5.0) / 5.0;
	}

	vec3 color = vec3(0.0);
	if (fire > 0.0) {
		if (fire < 0.2) color = color_ember.rgb;
		else if (fire < 0.45) color = color_flame.rgb;
		else if (fire < 0.72) color = color_bright.rgb;
		else color = color_core.rgb;
	}
	if (fire > 0.0) {
		COLOR = vec4(color * emission, 1.0);
	} else {
		// Fora da chama: luz laranja translúcida sobre o chão e a lava.
		COLOR = vec4(color_bright.rgb * emission, clamp(glow, 0.0, 0.8));
	}
}
