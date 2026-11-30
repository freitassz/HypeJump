# Estado atual e próximo passo

Leia este arquivo primeiro ao começar uma conversa nova.

## Onde estamos
- **Etapa 1 (movimento): concluída.** Ajustes finos podem vir depois.
- **Etapa 3 (game feel): concluída**, aprovada pelo autor.
- **Etapa 4 (combate): primeira versão jogável.** Ainda em ajuste.
- **Etapa 5 (Hype + pontos): feita.** Hype aprovado; pontos por fase aguardando teste.
- **Etapa 6 (fase 1): corrida e arena montadas**, aguardando teste. Falta o boss.
- **Etapa 2 (sala de teste): concluída**, espinhos e checkpoint aguardando teste do autor.
- **Menu principal e seleção das 3 fases: feitos**, aguardando teste. Fases 2 e 3 montadas, ainda sem boss.
- **Plano aprovado pelo autor (nesta ordem):** (1) menu e seleção de 3 fases; (2) um boss para cada fase e inimigos com IA mais inteligente e movimentos mais complexos; (3) ligar tudo, cada fase terminando no seu boss de um jeito específico (a definir); (4) visual do jogo e primeiros sprites (só quando chegar a vez e o autor pedir).
- **Etapa 8: inimigos novos feitos**, aguardando teste. Bosses aprovados em linhas gerais, ainda não programados.
- **Carneiro (primeiro boss): feito**, aguardando teste em `scenes/levels/boss_ram.tscn` (F6). Ainda não está ligado à fase 1.
- **Próximo passo:** o autor testa o Carneiro; depois os outros bosses, **um de cada vez**: Carneiro (Planície), Gavião (Abismo), Jardineira (Espinheiro). Falta saber o "jeito específico" de cada fase terminar no boss (etapa 9).

## Inimigos: como estão feitos
- Base (`enemy.gd`): `predict_player`, `has_line_of_sight`, `has_clear_path`, `steer` (contorna parede e buraco insistindo no mesmo lado), `separation`, `is_flying`, `_rest_height`. `take_hit` e `launch` devolvem false quando o golpe não vale; o player só ganha acerto (Hype, pausa, dash aéreo) quando vale.
- **Corredor:** cerca pelos lados (`flank_distance`), antecipa a investida (`charge_lead`), a mira trava no fim do aviso (`aim_lock_time`).
- **Atirador:** rodeia, só carrega com visão, antecipa o tiro (`aim_lead`), leque a cada 3 tiros (pisca laranja), salta para longe quando o player encosta.
- **Escudo** (`shield.tscn`, 3 de vida, 200 pts): defende golpes de frente (katana, kunai, dash, onda); passa pelas costas, golpe para cima, Hyper Jump ou durante o descanso após o encontrão (escudo apagado).
- **Voador** (`flyer.tscn`, 2 de vida, 150 pts): voa sobre buracos, marca o chão e mergulha; pousado, pode ser jogado no buraco.
- Valores em `@export` em cada script. Inimigos continuam sem sofrer com espinhos.

## Bosses: proposta aprovada (ainda não programada)
| Fase | Boss | Como luta | O que testa |
|---|---|---|---|
| Planície | Carneiro | Investe em linha reta; ao bater na parede fica atordoado | Desviar com dash e atacar na hora certa |
| Abismo | Gavião | Voa sobre buracos, dá rasantes, deixa penas no ar | Pulo, golpe para cima e kunai |
| Espinheiro | Jardineira | Quase parada; faz brotar espinhos e atira em padrões | Ler o chão e não parar |

## Bosses: como estão feitos
- `Boss` (`scripts/bosses/boss.gd`, herda de `Enemy`): grupo `bosses`, sem empurrão, lançamento ou queda em buraco; `is_vulnerable()` define a janela de dano; `is_enraged()` abaixo de metade da vida. Barra em `scripts/ui/boss_bar.gd` (no `hud.tscn`). Luta numa `ArenaZone`, que reinicia o boss se o player morrer.
- **Carneiro** (`ram.gd`, `scenes/bosses/ram.tscn`, 30 de vida, 1000 pts): investida com linha de aviso (cheia quando a mira trava), atordoa ao bater de frente na parede ou pilar. **Só leva dano atordoado.** Pisão com anel de 12 tiros a cada 3 investidas ou com o player colado. Em fúria: duas investidas seguidas, mais rápidas, e 8 tiros na batida.

## Menu e fases: como está feito
- `main.tscn` abre `scenes/ui/main_menu.tscn`; a interface é montada em código (`scripts/ui/main_menu.gd`, peças em `menu_widgets.gd`).
- `GameState` (`scripts/systems/game_state.gd`, estático, sem autoload): lista `STAGES`, recordes em `user://save.cfg`, jogar, reiniciar e voltar à seleção. Fase nova entra em `STAGES`. Nomes das fases são provisórios.
- Pausa: Esc ou Start (`scripts/ui/pause_menu.gd`, no `hud.tscn`). A tela de resultado tem "Jogar de novo" e "Seleção de fases".
- Fases: 1 Planície (introdução), 2 Abismo (buracos), 3 Espinheiro (espinhos, 3 ondas na arena).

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
- Trajeto: buraco estreito, slalom de paredes, faixa de espinhos, checkpoint, buraco largo, 2 inimigos, ponte entre buracos, checkpoint, arena com 2 ondas (3 e 5 inimigos), corredor de saída e chegada.
- `LevelStats` (`scripts/systems/level_stats.gd`, nó `Stats`): pontos, tempo, mortes, abates. Corredor 100, atirador 150 (`Enemy.score_value`), +50 se morrer no ar. Cada inimigo pontua uma vez. Bônus no fim: 10 por segundo abaixo de 180 s e 500 sem morrer. Pontos não são salvos entre partidas (loja ainda não existe).
- `ArenaZone` (`scenes/objects/arena_zone.tscn`): filhos diretos são ondas com os inimigos; `entry_gates` e `exit_gates` apontam para `Gate`. Inimigos ficam dormentes (`make_dormant`/`wake`) até a vez deles e não voltam depois de mortos. Morrer na arena a reinicia.
- `Goal` encerra a fase; `scripts/ui/results_screen.gd` pausa o jogo e Pulo ou Katana recarrega a cena.
- `scenes/ui/hud.tscn`: vida, Hype, pontos, resultado e HUD de depuração (começa escondido, F3). Colocar por último na cena da fase. A arena e a sala de teste ainda usam o HUD antigo, sem pontos.
- Novo sinal `Player.died`.

## O que está no jogo
- Fases em `scenes/levels/level_1.tscn` a `level_3.tscn`, abertas pelo menu (ou F6 em cada uma).
- `scenes/levels/combat_arena.tscn`: arena de teste com inimigos que voltam (jogar com F6).
- `scenes/levels/test_room.tscn`: sala de movimento (jogar com F6).
- Movimento: `scripts/player/player.gd`. Combate: `scripts/player/combat.gd` e `kunai.gd`. Inimigos: `scripts/enemies/`.
- HUD: vida e Hype no canto; o texto de depuração (`scripts/ui/debug_hud.gd`) liga e desliga com F3.

## Preferências do autor
- **Não gerar sprites, arte ou áudio sem pedido.** Usar formas geométricas.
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
