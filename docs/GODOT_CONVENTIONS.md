# Convenções do projeto (Godot 4.7)

Contexto para quem edita o projeto (incluindo Ziva AI).

- Projeto na raiz. Linguagem: **GDScript** tipado (`var x: float`).
- Pastas: `scenes/<categoria>/`, `scripts/<categoria>/`, `assets/`, `resources/`.
- Nomes de arquivo em `snake_case`; classes/nós em `PascalCase`.
- Cena e script com o mesmo nome (`player.tscn` + `player.gd`).
- Física em `_physics_process`. Valores de ajuste como `@export` (fácil de balancear no editor).
- Entrada via **InputMap** (ações: `move_left/right/up/down`, `jump`, `dash`, `attack`, `special`), nunca teclas fixas no código.
- Comunicação entre sistemas por **sinais**; autoloads só para o essencial (ex.: `GameState`, `Respawn`).
- Resolução base: 320x180 (16:9, em teste), janela 1280x720, filtro de textura Nearest, stretch `canvas_items`/`viewport`.
- Camadas de colisão: 1 mundo, 2 player, 3 inimigos, 4 projéteis do player, 5 projéteis inimigos, 6 buraco/perigo, 7 itens.
- Placeholders: use `assets/placeholders/` (quadrados coloridos).
- Nunca commitar `.godot/`.
