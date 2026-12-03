# Estado atual e próximo passo

Leia este arquivo primeiro ao começar uma conversa nova.

## Foco atual: virada para "bombeiro no inferno" (fechar o jogo em poucos passos)
Decidido pelo autor em 01/12/2026: o tema mudou. Um bombeiro morre num incêndio, cai no inferno e desce os círculos para derrotar o Satã e viver livre (no fim, vira o rei do inferno). **As fases andam de baixo para cima.** Visual com **formas geométricas** por enquanto; o autor vai desenhar a pixel art depois.

Estrutura (do quadro do autor), **feita, aguardando teste**:
1. Menu: Continuar história, Novo jogo, Escolher fase (só as já alcançadas), Sair.
2. Introdução (diálogo) e cutscene da queda (`StoryScene`, id "intro").
3. Tutorial com diálogos do Brasa (`tutorial.tscn`), termina no Portão.
4. Fase 1 Vestíbulo: parkour fácil, sala de inimigos, parkour com inimigos, chefe **Bode**, buraco.
5. Fase 2 Fornalha: cai numa sala de inimigos, parkour longo, sala com 2 mini bosses, parkour longo, chefe **Minotauro**, buraco.
6. Fase 3 Lago de Magma: lava subindo (corrida), sala de plataformas no magma, lava de novo, chefe **Satã**, trono.
7. Final (diálogo "final") e volta ao menu.

Decisões:
- Chefes **provisórios**: Bode, Minotauro e Satã usam o Carneiro (`ram.tscn`) com nome, vida, velocidade e tamanho diferentes. Mini bosses são um Escudo e um Corredor de elite (mais vida, `visual_scale` 1,5). Refazer cada chefe depois, **um por vez**.
- Bombeiro **só renomeia e redesenha**: katana = machado, kunai = jato d'água (gota azul), lenço = mangueira. Mecânicas iguais.
- Textos são **rascunho** do Claude, todos em `scripts/story/story_text.gd`.

Próximos passos possíveis: o autor joga a história inteira e manda a lista de ajustes; chefes de verdade (um por vez); sprites (só quando o autor pedir); música (só quando pedir).

## Inimigos: como estão feitos
- Base (`enemy.gd`): `predict_player`, `has_line_of_sight`, `has_clear_path`, `steer` (contorna parede e buraco insistindo no mesmo lado), `separation`, `is_flying`, `_rest_height`. `take_hit` e `launch` devolvem false quando o golpe não vale; o player só ganha acerto (Hype, pausa, dash aéreo) quando vale. Novos para o sprite: `pose()`, `visual_height()`, `is_stunned()` e `feedback_color` (cor de piscar/aviso; alpha 0 = nenhuma).
- **Bison** (`runner.gd`, `runner.tscn`, 3 de vida, 100 pts; era o Corredor): cerca pelos lados (`flank_distance`), antecipa a investida (`charge_lead`), a mira trava no fim do aviso (`aim_lock_time`). Aviso = pose `pre_dash`; a investida é ele **correndo** (a animação de andar acelera com a velocidade).
- **Mago** (`shooter.gd`, `shooter.tscn`, 2 de vida, 150 pts; era o Atirador): rodeia, só carrega com visão, antecipa o tiro (`aim_lead`), leque a cada 3 tiros (pisca laranja), salta para longe quando o player encosta (animações pulo e queda no salto). Atira `EnemyShot` com o sprite da bola de fogo.
- **Golem** (`shield_bearer.gd`, `shield.tscn`, 3 de vida, 200 pts; era o Escudo): persegue e dá encontrão (aviso piscando, direção travada no começo do aviso). **A cada `defend_interval` (2 s) fica parado e invulnerável por `defend_time` (1,5 s)**, na pose de defesa; o relógio corre sempre e a defesa começa entre um golpe e outro. Todo golpe é bloqueado na defesa (faíscas), fora dela vale normal. Não há mais escudo direcional.
- **Voador** (`flyer.tscn`, 2 de vida, 150 pts): agora é o **olho voador** (`fly_eye.png`, um quadro só, `eye_sprite.gd`). A animação é feita no código: levita (sobe e desce), inclina com o movimento, olha para o player e deixa rastro laranja enquanto voa (`trail_*` no `EyeSprite`). Voa sobre buracos, marca o chão e mergulha; pousado, não levita e pode ser jogado no buraco.
- Valores em `@export` em cada script. Inimigos continuam sem sofrer com espinhos.

## Sprites dos inimigos: como está feito
- Arquivos do Aseprite do autor em `Documents/Aseprite/Drawings`. `python tools/export_sprites.py` lê os `.aseprite` (sem precisar do programa) e escreve `assets/sprites/enemies/` : `bison.png`, `shooter.png`, `golem.png` (células 16x16, **uma linha por animação, uma coluna por quadro**), `fireball.png` (6x6), `wand.png` (3x8) e `fly_eye.png` (16x16). Cada animação é uma camada do Aseprite; **a ordem das linhas é a de `SHEETS` no script e a de `ROWS` em `enemy_sprite.gd`** (idem para mudar nomes de camadas).
  - Bison: idle (2), walk (4), pre_dash (1). Mago: idle (2), walk (3), jump (1), fall (1). Golem: idle (2), walk (2), defend (1).
- `EnemySprite` (`scripts/enemies/enemy_sprite.gd`, filho de `Visual/Body`): mesmo sistema do player. Parado = idle; andando, os quadros trocam mais rápido quanto mais rápido o inimigo vai (`ref_speed` e `walk_fps_at_ref` por inimigo, entre `walk_fps_min` e `walk_fps_max`). Vira para onde anda, ou para o player quando parado. Pose fixa vem de `Enemy.pose()`; pulo/queda vem da altura (salto do mago).
- Rastro do player (`Player._spawn_ghost`): cópias do **quadro atual do sprite** pintadas na cor do rastro (`trail_tint`), que encolhem (`trail_shrink`) e somem.
- `tilt_degrees`: inclinação alternada a cada quadro de andar, em volta dos pés (golem usa 8°). Se ficar bom, é só pôr o número nos outros inimigos.
- `overlay`: desenho separado que acompanha o corpo (varinha do mago); acompanha o balanço de cada quadro e vira junto com o sprite.
- Piscar ao apanhar e aviso do ataque usam `resources/sprite_flash.gdshader` (pinta o sprite de uma cor; branco no golpe, cor de perigo no aviso). O polígono `Body` fica invisível mas continua mandando na deformação e na morte.

## Bosses: como estão feitos
- `Boss` (`scripts/bosses/boss.gd`, herda de `Enemy`): grupo `bosses`, sem empurrão, lançamento ou queda em buraco; `is_vulnerable()` define a janela de dano; `is_enraged()` abaixo de metade da vida. Barra em `scripts/ui/boss_bar.gd` (no `hud.tscn`). Luta numa `ArenaZone`, que reinicia o boss se o player morrer.
- **Carneiro** (`ram.gd`, `scenes/bosses/ram.tscn`, 36 de vida, 1000 pts), três fases a cada terço da vida (marcas na barra):
  - Dano só atordoado, por **pedra devolvida** com a katana (2, a qualquer momento) ou **pilar** derrubado (3, e atordoamento 1,1 s maior).
  - Fase 1: investida (linha laranja), pisão com anel de tiros, salto esmagador (alvo segue e depois trava; onda no chão, pule ou passe de dash). Toda batida solta 3 pedras.
  - Fase 2: investida em curva (linha roxa) e debandada (fileiras de carneirinhos com brecha, todas do mesmo lado); espinhos em dois cantos.
  - Fase 3: investidas duplas, mais rápido; espinhos nos outros cantos e os pilares voltam.
  - Troca de fase: rugido sem levar dano, com marca onde os espinhos vão nascer.
  - Ataques sorteados pela distância, sem repetir o anterior; no máximo 2 seguidos sem investida.
- Peças: `break_pillar.gd`/`.tscn`, `boss_rock.gd` (projétil com `deflect()`; katana, onda e Hyper Jump devolvem em vez de destruir; `Combat.projectile_deflected`, +8 de Hype), `shockwave.gd`, `stampede_lamb.gd`. O que o boss cria fica no grupo `boss_hazards` e some ao reiniciar. `Ram.arena_rect` precisa bater com a arena.
- Volta rápida: `ArenaZone.instant_retry` + `retry_offset`; morrer reaparece dentro da arena e a luta recomeça.

## História, diálogos e fases verticais: como está feito
- `GameState.STORY`: lista de passos (cutscene por id ou fase). `in_story` diz se o fim de fase segue a história (`GameState.advance`) ou volta ao menu. Progresso salvo em `user://save.cfg` (`story/step` para continuar, `story/best` para liberar fases; "Novo jogo" não bloqueia o que já foi liberado).
- `DialogueBox.play(nó, id)` (`scripts/story/dialogue_box.gd`): caixa embaixo, pausa o jogo, pulo/ataque/Enter avança, Esc pula. `await caixa.finished` para esperar.
- `DialogueTrigger` (`dialogue_trigger.gd`): retângulo que mostra um diálogo uma vez; `story_only` só na história (falas antes dos chefes).
- `StoryScene` (`scenes/story/story_scene.tscn`): cutscenes "intro", "descida_N" e "final", montadas em código com shaders e o sprite do bombeiro. Abrir com F6 usa `preview_id`.
- `ExitHole` (`scripts/systems/exit_hole.gd`): fim de fase com aparência de buraco, portão ou trono; puxa o player e fecha a fase (com `Stats`, mostra o resultado; sem, segue a história).
- `DropIn` (`drop_in.gd`): player cai do alto no começo da fase, com diálogo opcional.
- `RisingLava` (`rising_lava.gd`): sobe de `begin_y` quando o player passa de `start_y`, para em `stop_y`; encostar mata (`Player.kill()`); ao reaparecer, recua para `reset_gap` abaixo do player. `hidden_until_start` para a segunda lava.
- `Player.freeze()` / `unfreeze()` param o player nas entradas e saídas.
- `Enemy.visual_scale` aumenta o desenho (mini bosses, Satã) sem mudar a colisão.
- As fases foram **geradas por script** (salas empilhadas com 16 px de parede entre elas) e agora são cenas normais: editar à vontade no Godot.

## Visual: como está feito
- **Guia de arte atualizado em `REFERENCIAS_ARTE.md`** (02/12/2026): paleta, shaders, introdução, fundo de lava da fase 1 (`LavaBackdrop`) e névoa negra (`FogWall`, `FogShape`).
- `LevelTheme` (`scripts/systems/level_theme.gd`): nó `Theme`, **primeiro filho** da fase. Pinta cenário, personagem, inimigos, efeitos, HUD e o que nasce durante o jogo (`node_added`). Cores em `@export`; os padrões são a paleta **Inferno** (rocha escura, lava laranja, perigo amarelo, jogador vermelho com água azul). A fase 3 troca as cores do chefe.
- Ao criar algo novo com cor própria, expor a cor e tratá-la no tema.
- `SkyScenery` (`sky_scenery.gd`), criado pelo tema em três camadas: fundo (fumaça subindo, brasas e laterais das plataformas), rachaduras no chão e profundezas (lava dentro dos buracos). Lê os filhos diretos da fase: nós `Floor*`, `wall.gd` e `hole.gd`.

## Pixel e personagens: como estão feitos
- `PixelFilter` (**desligado por padrão** a pedido do autor; `pixel_filter.gd`, filho do player; shader `resources/pixelate.gdshader`): pixela o mundo, não a interface (HUD na camada 5). F1/F2 ou botão na pausa; salvo em `user://save.cfg`. Valor = lado do bloco em pixels do jogo: 0 desliga (padrão), 1 equivale a 320x180.
- `CharacterArt` (`character_art.gd`, nó `Art` filho de `Visual/Body`): ainda desenha o morcego (voador) e o Carneiro/chefes em `_draw`; o player e os 3 inimigos principais já usam sprites. O polígono `Body` é a silhueta e continua mandando na cor (estado, piscar, tema). Pés, asas e lenço ficam atrás.

## Sprite do player: como está feito
- Folha do autor em `assets/sprites/player.png`, células de 12x12: linha 0 queda, linha 1 pulo, linha 2 dash, linha 3 andar (5 quadros), linha 4 parado (2 quadros). O desenho olha para a direita e é espelhado para a esquerda.
- `PlayerSprite` (`scripts/player/player_sprite.gd`, filho de `Visual/Body`): escolhe o quadro pelo estado do `Player`. **Dash só aparece no ar**; no chão o dash usa a animação de andar. Andar acelera com a velocidade (`walk_fps_at_max` = 11 quadros/s na corrida máxima, entre 4 e 24). Pulo = subindo, queda = descendo ou sem chão.
- O polígono `Body` ficou invisível (`self_modulate` transparente) mas continua mandando na silhueta do rastro e na deformação; o antigo `CharacterArt` do herói não é mais usado pelo player.
- Tons: agarrado na parede amarelado, sem dash aéreo azulado (`wall_tint`, `spent_tint`).
- Desaceleração pós-dash: `momentum_decay` 60 -> 380 e `dash_exit_speed` 240 -> 200. Antes levava ~1,7 s para voltar de 240 a 140 px/s segurando a direção; agora ~0,15 s no chão (no ar vale `air_drag` disso). Ajustar nesses dois números.

## Notas: como estão feitas
- `LevelStats` soma 100 pontos: Tempo 25 (cheio até 65% do tempo alvo, zero em 130%), Mortes 25 (−10 cada), Dano 20 (−3 por golpe), Estilo 20 (70% por 5 tipos de golpe diferentes, devolver projétil conta; 30% por 3 abates no ar), Abates 10. S ≥ 85 e sem morrer; A ≥ 70; B ≥ 50; senão C. Tudo em `@export` no nó `Stats` de cada fase.
- A tela de resultado mostra a letra, a divisão e uma dica do critério com mais a ganhar. A melhor nota é salva e aparece no cartão da fase.
- As 3 fases têm notas; só a fase 1 teve o tempo alvo ajustado (240 s).

## Menu e fases: como está feito
- `main.tscn` abre `scenes/ui/main_menu.tscn`; a interface é montada em código (`scripts/ui/main_menu.gd`, peças em `menu_widgets.gd`).
- `GameState` (`scripts/systems/game_state.gd`, estático, sem autoload): `STAGES`, `STORY`, recordes e progresso em `user://save.cfg`.
- Pausa: Esc ou Start. Na história, a pausa mostra "Menu principal" e o resultado mostra "Continuar".
- Fases: tutorial, 1 Vestíbulo, 2 Fornalha, 3 Lago de Magma.

## Game feel: como está feito
Concluído em 5 passos. Valores como `@export`.

| Passo | Conteúdo | Situação |
|---|---|---|
| 1. Câmera | Tremor e olhar à frente (movimento + mira) | Feito |
| 2. Impacto | Pausa por tipo de golpe (combo 0,03 s, terceiro 0,07, para cima 0,06, dash 0,04, kunai 0, matar +0,03, levar dano 0,08); pausas não somam, vale a maior; empurrão próprio do dash-attack e da kunai; jogador sem recuo | Feito |
| 3. Partículas | `CPUParticles2D` sem textura: acerto, dash, pouso (só após pulo), morte de inimigo, projétil destruído | Feito |
| 4. Retorno visual | Inimigo deforma ao apanhar; jogador deforma leve no pulo/pouso/dash (desligável); vida em ícones; HUD de depuração liga/desliga com F3 | Feito |
| 5. Ajuste de números | Conforme a lista do autor | Aprovado pelo autor |

Decisões tomadas:
- A pausa no acerto congela o jogo todo (`Engine.time_scale`), como já era.
- A câmera puxa para o movimento e para a mira (mira mais fraca). No controle, só o analógico direito puxa.
- Tremor só no terceiro golpe, golpe para cima, ao matar inimigo (fraco) e ao levar dano (o mais forte). Sem tremor no dash-attack.

Como está feito:
- **Zoom da câmera** (`view_zoom`, padrão **1,5**; 1 = tela cheia de 320x180, 2 = 160x90 do mundo): sprites pequenos demais foram resolvidos dando zoom no mundo inteiro, não escalando sprites (pixels consistentes, hitboxes e distâncias intactas). A interface fica no tamanho de antes. Se quiser mais perto, subir o número no nó `Camera2D` do player; fases verticais mostram menos mapa à frente quanto maior o zoom.
- `scripts/player/game_camera.gd` (`GameCamera`, no `Camera2D` do player) mexe só no `offset`; a posição segue suavizada e em modo de física. `shake_intensity` = 0 desliga o tremor.
- `Combat.hit_landed(enemy, kind)` informa o tipo de acerto (`Combat.HitKind`: `COMBO`, `FINISHER`, `LAUNCH`, `DASH`, `KUNAI`). A kunai avisa pelo sinal `Kunai.hit_enemy`.
- Pausa no acerto: grupo "Pausa no acerto" do nó `Combat`. `Combat.hit_pause(segundos)` congela em tempo real e só estende a pausa atual (não soma). Ela também dispara quando o player leva dano (sinal `damaged`). Substitui o antigo `hit_pause` único.
- Empurrões no `Combat`: `knockback`, `finisher_knockback`, `launch_push`, `dash_knockback` (novo, 140) e `kunai_knockback` (novo, 80; antes fixo na kunai).
- Partículas: `Effects.burst(...)` em `scripts/systems/effects.gd` cria uma rajada no mundo que se apaga sozinha. O nó `Effects` do player (`scripts/player/player_effects.gd`) escuta `Player.dash_started`, `Player.landed` (novo: só após pulo de verdade), `Combat.hit_landed` e `Combat.projectile_destroyed` (novo). A morte de inimigo fica em `Enemy._die` (grupo "Partículas da morte"); cair em buraco não explode.
- Deformação: `Effects.squash(nó, direção, quanto, duração)` mexe só no `transform` do `Body`. Inimigo: grupo "Deformação ao apanhar" (`hit_stretch`). Player: grupo "Deformação do player" no nó `Effects` (`squash_enabled` desliga), usando os sinais `Player.jumped` (novo), `landed` e `dash_started`.
- Vida em ícones: `scripts/ui/health_bar.gd` (nó `HUD/HealthBar` na arena e na sala de teste), losangos desenhados com `_draw`; o ícone perdido pula e pisca em tempo real.
- HUD de depuração: F3 liga e desliga (`start_visible` no Inspector); desceu para baixo dos ícones.
- Testes headless: não chamar `quit()` com uma pausa de acerto ativa (`Engine.time_scale` < 1), o processo trava. Esperar a pausa acabar antes.
- A mira do mouse para a câmera usa a posição na tela, não no mundo, para não realimentar o deslocamento.

Cuidado: a tela já tremeu por descompasso entre física e quadros. Foi resolvido com interpolação de física e câmera em modo de física; não desfazer.

## Hype: como está feito
- `scripts/player/hype.gd` (`Hype`, nó `Hype` do player): valor 0 a 100, níveis, ganho, perda e desvios; todos os números no Inspector. `spend()`, `is_full()`, `full_levels()`, sinal `changed`.
- Desvio: estar em dash ou no alto do pulo (sem poder levar dano) a até `dodge_radius` de um projétil inimigo ou de um inimigo com `is_dangerous()` (corredor investindo). Cada ameaça conta uma vez até pisar no chão.
- `Enemy.died_airborne` marca morte no ar (Hype extra).
- Ação `special` no InputMap: F e botão Y (3). Toque = onda; segurar `special_hold_time` (0,35 s) com a barra cheia = Hyper Jump. Sem a barra cheia, a onda sai no aperto.
- Onda de corte: `scripts/player/slash_wave.gd` (`SlashWave`), disparada pelo `Combat` (grupo "Onda de corte"). Com a barra cheia, a onda sai ao soltar o botão.
- Hyper Jump: estado `SUPER` em `player.gd` (grupo "Hyper Jump": altura, tempos, perspectiva), invencível; o `Combat` move o alvo (`super_target`) pela mira, desenha a mira no chão e aplica o impacto no sinal `Player.super_landed`. Dano 2 (não 3, para o inimigo comum sobreviver lançado e o combo continuar).
- Novos `Combat.HitKind`: `WAVE` e `SUPER`. Os poderes não enchem a barra.
- HUD: `scripts/ui/hype_bar.gd` (nó `HUD/HypeBar`), 3 segmentos; cheia, pisca. O HUD de depuração mostra o valor do Hype no lugar da vida.

## Espinhos e checkpoint: como está feito
- `scenes/objects/spikes.tscn` (`Spikes`, redimensionável por `size`): pisar tira `damage` de vida sem empurrão, dá a invencibilidade normal e limita a velocidade no chão a `speed_factor` (0,45) da máxima. Continuar em cima fere de novo quando a invencibilidade acaba. Pulo e dash passam por cima. Não usam a camada 6 (senão contariam como buraco); o player consulta o grupo `spikes`. O último chão seguro nunca é salvo sobre eles. Inimigos não são afetados.
- `scenes/objects/checkpoint.tscn` (`Checkpoint`): passar por ele o acende (só um por vez) e chama `Player.set_checkpoint`; ao zerar a vida, o player volta para ele. Cair em buraco continua voltando ao último chão seguro. Inimigos não são reiniciados.
- Estão na arena e na sala de teste.

## Fase 1 e pontos: como está feito
- Trajeto (vertical): zigue-zague de paredes, buraco curto, espinhos, checkpoint, arena com 2 ondas, ponte entre buracos com inimigos, checkpoint, arena do Bode (nó `BossArena`, volta rápida), buraco de saída. Tempos alvo 200 s, 260 s e 280 s, ainda não ajustados.
- `LevelStats` (`scripts/systems/level_stats.gd`, nó `Stats`): pontos, tempo, mortes, abates. Corredor 100, atirador 150 (`Enemy.score_value`), +50 se morrer no ar. Cada inimigo pontua uma vez. Bônus no fim: 10 por segundo abaixo de 180 s e 500 sem morrer. Pontos não são salvos entre partidas (loja ainda não existe).
- `ArenaZone` (`scenes/objects/arena_zone.tscn`): filhos diretos são ondas com os inimigos; `entry_gates` e `exit_gates` apontam para `Gate`. Inimigos ficam dormentes (`make_dormant`/`wake`) até a vez deles e não voltam depois de mortos. Morrer na arena a reinicia.
- `Goal` encerra a fase; `scripts/ui/results_screen.gd` pausa o jogo e Pulo ou Katana recarrega a cena.
- `scenes/ui/hud.tscn`: vida, Hype, pontos, resultado e HUD de depuração (começa escondido, F3). Colocar por último na cena da fase. A arena e a sala de teste ainda usam o HUD antigo, sem pontos.
- Novo sinal `Player.died`.

## O que está no jogo
- Tutorial e fases em `scenes/levels/tutorial.tscn` e `level_1.tscn` a `level_3.tscn` (F6 em cada uma). `boss_ram.tscn` continua para testar o chefe sozinho.
- `scenes/levels/combat_arena.tscn`: arena de teste com inimigos que voltam (jogar com F6).
- `scenes/levels/test_room.tscn`: sala de movimento (jogar com F6).
- Movimento: `scripts/player/player.gd`. Combate: `scripts/player/combat.gd` e `kunai.gd`. Inimigos: `scripts/enemies/`.
- HUD: vida e Hype no canto; o texto de depuração (`scripts/ui/debug_hud.gd`) liga e desliga com F3.

## Preferências do autor
- **Não gerar sprites, arte ou áudio sem pedido.** Cenário procedural em shader quando ele pedir.
- Ajustes costumam vir em lista, depois de jogar. Mudar o que foi pedido e deixar valores como `@export`.
- Hookshot é só ideia (ver GDD); não programar.

## Como testar
- O projeto precisa estar aberto no Godot para o MCP do Ziva responder.
- Se o autor estiver com o jogo rodando, a execução pela ferramenta é recusada; pedir para parar (F8).
- Cenários foram verificados com scripts temporários em modo headless; não há suíte de testes no repositório.
- Os testes automáticos de movimento não foram repetidos depois de o combate ser ligado ao pulo.

## Pontos a observar
- Um dash sobre o buraco estreito já alcança o outro lado sem pulo (`dash_end_grace`).
- A pasta antiga `Documentação` ficou obsoleta; a documentação válida é a deste projeto.
