# Estado atual e próximo passo

Leia este arquivo primeiro ao começar uma conversa nova.

## Onde estamos
- **Etapa 1 (movimento): concluída.** Ajustes finos podem vir depois.
- **Etapa 4 (combate): primeira versão jogável**, feita antes das etapas 2 e 3. Testada pelo autor, que achou divertido lutar em movimento. Ainda em ajuste.
- **Etapa 2 (sala de teste): parcial.** Há buracos, paredes e respawn; faltam espinhos e checkpoints.
- **Próximo passo: etapa 3 (game feel).**

## Próximo passo: game feel
Direção aprovada: fazer o game feel agora. Os itens abaixo são a **proposta**; confirme os detalhes com o autor antes de programar.

| Item | Proposta |
|---|---|
| Tremor de tela | Leve e ajustável: terceiro golpe, golpe para cima e dano |
| Partículas | Acerto, dash, pouso e morte de inimigo |
| Impacto | Pausa e empurrão com força diferente em cada golpe (hoje há uma pausa única, `hit_pause` no nó `Combat`) |
| Câmera | Olhar um pouco à frente do movimento e da mira |
| Retorno visual | Inimigo se deforma ao apanhar; vida em ícones no lugar do texto |
| Ajuste de números | Conforme os testes |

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
