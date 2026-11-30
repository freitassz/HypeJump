class_name LevelStats
extends Node
## Pontos, tempo, mortes e abates de uma fase. Um por fase, no grupo "level_stats".

signal score_changed(score: int)
signal finished(summary: Dictionary)

## Somado ao abater um inimigo que estava no ar.
@export var air_kill_bonus: int = 50

@export_group("Bônus de fim de fase")
## Tempo alvo em segundos; cada segundo abaixo dele vale pontos.
@export var target_time: float = 180.0
@export var points_per_second: int = 10
@export var no_death_bonus: int = 500

var score: int = 0
var time: float = 0.0
var deaths: int = 0
var kills: int = 0
var total_enemies: int = 0
var done: bool = false

## Inimigos que já pontuaram (reiniciar uma arena não dá pontos de novo).
var _counted: Array[Enemy] = []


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
	if player:
		player.died.connect(func() -> void: deaths += 1)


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
		score += air_kill_bonus
	score_changed.emit(score)


## Fecha a fase, soma os bônus e avisa a tela de resultado.
func finish() -> void:
	if done:
		return
	done = true
	var time_bonus := maxi(floori(target_time - time), 0) * points_per_second
	var death_bonus := no_death_bonus if deaths == 0 else 0
	var base := score
	score += time_bonus + death_bonus
	score_changed.emit(score)
	var record := GameState.record_score(get_parent().scene_file_path, score)
	finished.emit({
		"record": record,
		"time": time,
		"kills": kills,
		"total_enemies": total_enemies,
		"deaths": deaths,
		"base": base,
		"time_bonus": time_bonus,
		"death_bonus": death_bonus,
		"score": score,
	})
