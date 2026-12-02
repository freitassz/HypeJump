class_name GameState
extends RefCounted
## Dados que atravessam as cenas: fases, história, progresso e recordes (salvos em disco).
## Tudo estático; não precisa de autoload.

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const STORY_SCENE := "res://scenes/story/story_scene.tscn"
const TUTORIAL_SCENE := "res://scenes/levels/tutorial.tscn"
const SAVE_PATH := "user://save.cfg"
const BACKGROUND := Color("140709")

const STAGES: Array[Dictionary] = [
	{
		"name": "Vestíbulo",
		"scene": "res://scenes/levels/level_1.tscn",
		"description": "Chefe: Bode",
		"color": Color("8a3a2a"),
	},
	{
		"name": "Fornalha",
		"scene": "res://scenes/levels/level_2.tscn",
		"description": "Chefe: Minotauro",
		"color": Color("b0521f"),
	},
	{
		"name": "Lago de Magma",
		"scene": "res://scenes/levels/level_3.tscn",
		"description": "Chefe: Satã",
		"color": Color("d83a1a"),
	},
]

## A história em ordem. "scene" são cutscenes (`StoryScene`, pelo id), "level" são fases.
const STORY: Array[Dictionary] = [
	{"kind": "scene", "id": "intro"},
	{"kind": "level", "scene": TUTORIAL_SCENE},
	{"kind": "level", "stage": 0},
	{"kind": "scene", "id": "descida_1"},
	{"kind": "level", "stage": 1},
	{"kind": "scene", "id": "descida_2"},
	{"kind": "level", "stage": 2},
	{"kind": "scene", "id": "final"},
]

## Jogando a história (fim de fase segue para o próximo passo) ou uma fase avulsa.
static var in_story: bool = false
## Passo atual da história nesta partida.
static var story_step: int = 0

## O menu abre direto na seleção de fases (voltando de uma fase).
static var open_stage_select: bool = false
## Letras da pior para a melhor.
const GRADES: Array[String] = ["C", "B", "A", "S"]

## Última fase escolhida, para o foco voltar nela.
static var last_stage: int = 0


## Melhor pontuação da fase; -1 se nunca foi concluída.
static func best_score(scene_path: String) -> int:
	return _load().get_value("best", scene_path, -1)


## Guarda o resultado; devolve true se for recorde.
static func record_score(scene_path: String, score: int) -> bool:
	if scene_path.is_empty() or score <= best_score(scene_path):
		return false
	var file := _load()
	file.set_value("best", scene_path, score)
	var error := file.save(SAVE_PATH)
	if error != OK:
		push_warning("Não foi possível salvar o recorde (erro %d)." % error)
	return true


## Melhor nota da fase; vazio se nunca foi concluída.
static func best_grade(scene_path: String) -> String:
	return _load().get_value("grade", scene_path, "")


## Guarda a nota; devolve true se for a melhor até agora.
static func record_grade(scene_path: String, grade: String) -> bool:
	# `find` dá -1 para vazio, então qualquer nota supera "nunca concluída".
	if scene_path.is_empty() or GRADES.find(grade) <= GRADES.find(best_grade(scene_path)):
		return false
	var file := _load()
	file.set_value("grade", scene_path, grade)
	var error := file.save(SAVE_PATH)
	if error != OK:
		push_warning("Não foi possível salvar a nota (erro %d)." % error)
	return true


## Opção do jogador salva em disco.
static func get_setting(key: String, fallback: Variant) -> Variant:
	return _load().get_value("settings", key, fallback)


static func set_setting(key: String, value: Variant) -> void:
	var file := _load()
	file.set_value("settings", key, value)
	var error := file.save(SAVE_PATH)
	if error != OK:
		push_warning("Não foi possível salvar a opção (erro %d)." % error)


static func play_stage(tree: SceneTree, index: int) -> void:
	in_story = false
	last_stage = index
	_change(tree, STAGES[index].scene)


static func restart(tree: SceneTree) -> void:
	_reset_time(tree)
	tree.reload_current_scene()


static func back_to_stage_select(tree: SceneTree) -> void:
	open_stage_select = not in_story
	in_story = false
	_change(tree, MENU_SCENE)


# --- História ---

## Passo salvo em disco: 0 = nunca jogou; STORY.size() = zerou.
static func saved_step() -> int:
	return _load().get_value("story", "step", 0)


static func can_continue() -> bool:
	var step := saved_step()
	return step > 0 and step < STORY.size()


static func new_game(tree: SceneTree) -> void:
	_save_step(0)
	_go_to_step(tree, 0)


static func continue_story(tree: SceneTree) -> void:
	_go_to_step(tree, clampi(saved_step(), 0, STORY.size() - 1))


## Fim de uma fase ou cutscene: na história, segue; fora dela, volta ao menu.
static func advance(tree: SceneTree) -> void:
	if not in_story:
		back_to_stage_select(tree)
		return
	var next := story_step + 1
	_save_step(next)
	if next >= STORY.size():
		in_story = false
		_change(tree, MENU_SCENE)
		return
	_go_to_step(tree, next)


## A fase 1 abre quando o tutorial é concluído, e assim por diante.
static func is_stage_unlocked(index: int) -> bool:
	var step: int = _load().get_value("story", "best", 0)
	for i in STORY.size():
		if STORY[i].get("stage", -1) == index:
			return step >= i
	return false


static func current_story_id() -> String:
	if story_step < 0 or story_step >= STORY.size():
		return ""
	return STORY[story_step].get("id", "")


static func _go_to_step(tree: SceneTree, step: int) -> void:
	in_story = true
	story_step = step
	var entry: Dictionary = STORY[step]
	if entry.kind == "scene":
		_change(tree, STORY_SCENE)
	elif entry.has("stage"):
		last_stage = entry.stage
		_change(tree, STAGES[entry.stage].scene)
	else:
		_change(tree, entry.scene)


static func _save_step(step: int) -> void:
	var file := _load()
	file.set_value("story", "step", step)
	# O mais longe que já chegou: libera fases e não volta com "Novo jogo".
	file.set_value("story", "best", maxi(step, file.get_value("story", "best", 0)))
	var error := file.save(SAVE_PATH)
	if error != OK:
		push_warning("Não foi possível salvar o progresso (erro %d)." % error)


static func _change(tree: SceneTree, scene_path: String) -> void:
	_reset_time(tree)
	tree.change_scene_to_file(scene_path)


static func _reset_time(tree: SceneTree) -> void:
	tree.paused = false
	Engine.time_scale = 1.0


static func _load() -> ConfigFile:
	var file := ConfigFile.new()
	# Sem arquivo ainda: fica vazio.
	file.load(SAVE_PATH)
	return file
