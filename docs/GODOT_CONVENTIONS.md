# Convenções do projeto (Godot 4.7)

Contexto para quem edita o projeto (incluindo Ziva AI).

- Projeto na raiz. Linguagem: **GDScript** tipado (`var x: float`).
- Pastas: `scenes/<categoria>/`, `scripts/<categoria>/`, `assets/`, `resources/`.
- Nomes de arquivo em `snake_case`; classes/nós em `PascalCase`.
- Cena e script com o mesmo nome (`player.tscn` + `player.gd`).
- Física em `_physics_process`. Valores de ajuste como `@export` (fácil de balancear no editor).
- Entrada via **InputMap** (ações: `move_left/right/up/down`, `jump`, `dash`, `brake`, `attack`, `throw`, `aim_left/right/up/down`, `special`), nunca teclas fixas no código.
- Comunicação entre sistemas por **sinais**; autoloads só para o essencial (ex.: `GameState`, `Respawn`).
- Resolução base: 320x180 (16:9, em teste), janela 1280x720, filtro de textura Nearest, stretch `canvas_items`. Interpolação de física ligada e `Camera2D` em modo de física (evita tremor).
- Camadas de colisão: 1 mundo, 2 player, 3 inimigos, 4 projéteis do player, 5 projéteis inimigos, 6 buraco/perigo, 7 itens.
- Arte: formas geométricas (`Polygon2D` e `_draw`, ver `character_art.gd`) com filtro de pixel. Não gerar sprites, arte ou áudio sem pedido do autor.
- Nunca commitar `.godot/`.

## Movimento (etapa 1)
- Lógica em `scripts/player/player.gd` (estados `GROUND`, `AIR`, `DASH`, `WALL`, `FALL`); valores ajustáveis no Inspector do nó `Player`.
- `scenes/objects/wall.tscn`, `hole.tscn`, `spikes.tscn` e `checkpoint.tscn` são redimensionáveis pela propriedade `size`.
- Sala de teste: `scenes/levels/test_room.tscn`.

## Fases (etapa 6)
- Fase em `scenes/levels/level_N.tscn`, com nós `Stats` (`LevelStats`), portões (`gate.tscn`), arena (`arena_zone.tscn`), chegada (`goal.tscn`) e o HUD (`scenes/ui/hud.tscn`) por último.

## Bosses (etapa 8)
- Cena em `scenes/bosses/`, script em `scripts/bosses/` herdando de `Boss`. Arena de teste própria em `scenes/levels/boss_<nome>.tscn`.

## Combate (etapa 4)
- Armas em `scripts/player/combat.gd` (nó `Combat` do player), com valores no Inspector.
- Inimigos herdam de `scripts/enemies/enemy.gd` e ficam no grupo `enemies`; projéteis inimigos no grupo `enemy_projectiles`.
- Arena de teste: `scenes/levels/combat_arena.tscn`. `main.tscn` abre o menu principal. A sala de movimento continua em `test_room.tscn`.
- A ação `special` (F / botão Y; toque = fraco, segurar = forte) solta os poderes do Hype; a lógica fica no `Combat` e a barra em `scripts/player/hype.gd`.
