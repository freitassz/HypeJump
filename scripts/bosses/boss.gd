class_name Boss
extends Enemy
## Base dos bosses: não é empurrado, lançado nem cai em buraco; pode ter janelas de defesa.
## Fica no grupo "bosses", que a barra de vida consulta.

@export var boss_name: String = "Boss"
## Marcas na barra de vida (frações), onde o boss muda de fase.
@export var phase_marks: Array[float] = []
@export var guard_color: Color = Color(0.85, 0.95, 1.0)


func _ready() -> void:
	super()
	add_to_group("bosses")


## Se está em jogo (acordado e vivo).
func is_active() -> bool:
	return is_alive() and visible


## Se um golpe agora tira vida.
func is_vulnerable() -> bool:
	return true


## Abaixo de metade da vida os bosses apertam o ritmo.
func is_enraged() -> bool:
	return health * 2 <= max_health


func is_flying() -> bool:
	return true


func take_hit(damage: int, push: Vector2) -> bool:
	if not is_alive():
		return false
	if not is_vulnerable():
		var side := -push.normalized() if push != Vector2.ZERO else Vector2.UP
		Effects.burst(get_parent(), global_position + side * radius, guard_color,
				5, 70.0, side, 50.0, 0.18)
		return false
	_apply_damage(damage, push)
	return true


## Dano que ignora a defesa (ataques do próprio boss devolvidos).
func damage_direct(amount: int, push: Vector2) -> void:
	if is_alive():
		_apply_damage(amount, push)


func _apply_damage(damage: int, push: Vector2) -> void:
	health = maxi(health - damage, 0)
	_flash_left = 0.1
	Effects.squash(_body, push, hit_stretch * 0.4, hit_stretch_time)
	if health <= 0:
		_die()


## O golpe para cima acerta, mas não levanta.
func launch(damage: int, push: Vector2) -> bool:
	return take_hit(damage, push)
