extends Label
## Mostra velocidade e estado do player para ajudar a ajustar os números.

@export var player: Player


func _process(_delta: float) -> void:
	if player == null:
		return
	text = "vida %d  vel %d  %s  dash aereo %s  pulo extra %d" % [
		player.health,
		roundi(player.velocity.length()),
		Player.State.keys()[player.state],
		"ok" if player.can_air_dash else "--",
		player.air_jumps_left,
	]
