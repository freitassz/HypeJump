shader_type canvas_item;
// Pinta o sprite de uma cor só (piscar ao apanhar, aviso antes do ataque), sem mexer na transparência.

uniform vec4 flash_color : source_color = vec4(1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, amount);
}
