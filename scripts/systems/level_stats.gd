class_name LevelStats
extends Node
## Pontos, tempo, mortes, golpes e nota de uma fase. Um por fase, no grupo "level_stats".

signal score_changed(score: int)
signal finished(summary: Dictionary)

## Somado ao abater um inimigo que estava no ar.
@export var air_kill_bonus: int = 50

@export_group("Bônus de fim de fase")
## Tempo alvo em segundos; cada segundo abaixo dele vale pontos.
@export var target_time: float = 180.0
@export var points_per_second: int = 10
@export var no_death_bonus: int = 500

@export_group("Nota: pesos (somam 100)")
@export var time_weight: int = 25
@export var death_weight: int = 25
@export var damage_weight: int = 20
@export var style_weight: int = 20
@export var enemy_weight: int = 10

@export_group("Nota: critérios")
## Nota cheia de tempo até esta fração do tempo alvo...
@export var time_full_ratio: float = 0.65
## ...e zero a partir desta.
@export var time_zero_ratio: float = 1.3
## Pontos perdidos por morte e por golpe levado.
@export var death_cost: int = 10
@export var hit_cost: int = 3
## Tipos de golpe diferentes para o estilo cheio (devolver projétil conta como um).
@export var style_moves: int = 5
## Abates no ar para o estilo cheio.
@export var style_air_kills: int = 3
## Parte do estilo que vem da variedade; o resto vem dos abates no ar.
@export_range(0.0, 1.0) var style_variety_share: float = 0.7

@export_group("Nota: mínimo de cada letra")
## S também exige não morrer.
@export var s_minimum: int = 85
@export var a_minimum: int = 70
@export var b_minimum: int = 50

var score: int = 0
var time: float = 0.0
var deaths: int = 0
var kills: int = 0
var total_enemies: int = 0
var hits_taken: int = 0
var air_kills: int = 0
var done: bool = false

## Inimigos que já pontuaram (reiniciar uma arena não dá pontos de novo).
var _counted: Array[Enemy] = []
## Tipos de golpe já usados na fase.
var _moves: Dictionary = {}


func _ready() -> void:
	add_to_group("level_stats")
	# Espera a fase inteira entrar na árvore.
	_connect_level.call_deferred()


func _connect_level() -> void:
	# Procura na árvore, porque inimigos de arena começam fora do grupo "enemies".
	for node in get_parent().find_children("*", "CharacterBody2D", true, false):
		var enemy := node as Enemy
		if enemy:
			total_enemies += 1
			enemy.died.connect(_on_enemy_died.bind(enemy))
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	player.died.connect(func() -> void: deaths += 1)
	player.damaged.connect(func(_health: int) -> void: hits_taken += 1)
	var combat := player.get_node_or_null("Combat") as Combat
	if combat:
		combat.hit_landed.connect(func(_enemy: Enemy, kind: Combat.HitKind) -> void: _moves[kind] = true)
		combat.projectile_deflected.connect(func(_at: Vector2) -> void: _moves["deflect"] = true)


func _physics_process(delta: float) -> void:
	if not done:
		time += delta


func _on_enemy_died(enemy: Enemy) -> void:
	if done or _counted.has(enemy):
		return
	_counted.append(enemy)
	kills += 1
	score += enemy.score_value
	if enemy.died_airborne:
		air_kills += 1
		score += air_kill_bonus
	score_changed.emit(score)


## Fecha a fase, soma os bônus, dá a nota e avisa a tela de resultado.
func finish() -> void:
	if done:
		return
	done = true
	var time_bonus := maxi(floori(target_time - time), 0) * points_per_second
	var death_bonus := no_death_bonus if deaths == 0 else 0
	var base := score
	score += time_bonus + death_bonus
	score_changed.emit(score)
	var parts := grade_parts()
	var points := 0
	for part in parts:
		points += part.got
	var grade := grade_for(points)
	var scene := get_parent().scene_file_path
	var record := GameState.record_score(scene, score)
	var grade_record := GameState.record_grade(scene, grade)
	finished.emit({
		"record": record,
		"grade_record": grade_record,
		"grade": grade,
		"grade_points": points,
		"parts": parts,
		"time": time,
		"kills": kills,
		"total_enemies": total_enemies,
		"deaths": deaths,
		"hits": hits_taken,
		"base": base,
		"time_bonus": time_bonus,
		"death_bonus": death_bonus,
		"score": score,
	})


## Quanto se ganhou em cada critério, com uma dica para melhorar.
func grade_parts() -> Array[Dictionary]:
	var full := target_time * time_full_ratio
	var zero := maxf(target_time * time_zero_ratio, full + 1.0)
	var speed := clampf((zero - time) / (zero - full), 0.0, 1.0)
	var variety := clampf(float(_moves.size()) / maxi(style_moves, 1), 0.0, 1.0)
	var aerial := clampf(float(air_kills) / maxi(style_air_kills, 1), 0.0, 1.0)
	var style := lerpf(aerial, variety, style_variety_share)
	var cleared := float(kills) / total_enemies if total_enemies > 0 else 1.0
	return [
		_part("Tempo", roundi(speed * time_weight), time_weight, "corra mais"),
		_part("Mortes", maxi(death_weight - deaths * death_cost, 0), death_weight, "não morra"),
		_part("Dano", maxi(damage_weight - hits_taken * hit_cost, 0), damage_weight, "apanhe menos"),
		_part("Estilo", roundi(style * style_weight), style_weight, "varie golpes, mate no ar"),
		_part("Abates", roundi(cleared * enemy_weight), enemy_weight, "derrote todos"),
	]


func grade_for(points: int) -> String:
	if points >= s_minimum and deaths == 0:
		return "S"
	if points >= a_minimum:
		return "A"
	if points >= b_minimum:
		return "B"
	return "C"


func _part(title: String, got: int, most: int, tip: String) -> Dictionary:
	return {"title": title, "got": got, "max": most, "tip": tip}
