shader_type canvas_item;
// Pixela o que já foi desenhado na tela: cada bloco usa a cor do próprio centro.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
// Lado do bloco em pixels do jogo (base 320x180).
uniform float block_size = 1.0;
// Tamanho da área visível em pixels do jogo.
uniform vec2 view_size = vec2(320.0, 180.0);
// Posição da câmera: prende a grade ao mundo, para os blocos não "fervilharem".
uniform vec2 anchor = vec2(0.0);

void fragment() {
	vec2 point = UV * view_size + anchor;
	vec2 center = (floor(point / block_size) + 0.5) * block_size - anchor;
	vec2 offset = center / view_size - UV;
	// A textura da tela pode ter o eixo Y invertido em relação ao retângulo.
	float flip = sign(dFdy(SCREEN_UV.y) * dFdy(UV.y));
	COLOR = vec4(textureLod(screen_texture, SCREEN_UV + offset * vec2(1.0, flip), 0.0).rgb, 1.0);
}
