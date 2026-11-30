# Estado atual e próximo passo

Leia este arquivo primeiro ao começar uma conversa nova.

## Onde estamos
- **Etapa 1 (movimento): concluída.** Ajustes finos podem vir depois.
- **Etapa 4 (combate): primeira versão jogável**, feita antes das etapas 2 e 3. Testada pelo autor, que achou divertido lutar em movimento. Ainda em ajuste.
- **Etapa 2 (sala de teste): parcial.** Há buracos, paredes e respawn; faltam espinhos e checkpoints.
- **Etapa 3 (game feel): em andamento**, passos 1 a 4 de 5 feitos; falta o ajuste de números depois de jogar.

## Próximo passo: game feel (em andamento)
Plano aprovado em 5 passos, cada um testável sozinho. Valores como `@export`.

| Passo | Conteúdo | Situação |
|---|---|---|
| 1. Câmera | Tremor e olhar à frente (movimento + mira) | Feito |
| 2. Impacto | Pausa por tipo de golpe (combo 0,03 s, terceiro 0,07, para cima 0,06, dash 0,04, kunai 0, matar +0,03, levar dano 0,08); pausas não somam, vale a maior; empurrão próprio do dash-attack e da kunai; jogador sem recuo | Feito |
| 3. Partículas | `CPUParticles2D` sem textura: acerto, dash, pouso (só após pulo), morte de inimigo, projétil destruído | Feito |
| 4. Retorno visual | Inimigo deforma ao apanhar; jogador deforma leve no pulo/pouso/dash (desligável); vida em ícones; HUD de depuração liga/desliga com F3 | **Feito, aguardando teste do autor** |
| 5. Ajuste de números | Conforme a lista do autor | Próximo |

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

## O que está no jogo
- `main.tscn` abre `scenes/levels/combat_arena.tscn`: 2 corredores, 1 atirador, 1 buraco, 1 pilar.
- `scenes/levels/test_room.tscn`: sala de movimento (jogar com F6).
- Movimento: `scripts/player/player.gd`. Combate: `scripts/player/combat.gd` e `kunai.gd`. Inimigos: `scripts/enemies/`.
- O texto no topo da tela é um HUD de depuração (`scripts/ui/debug_hud.gd`).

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
- A ação `special` e o poder especial ainda não existem.
- A pasta antiga `Documentação` ficou obsoleta; a documentação válida é a deste projeto.
