# HypeJump — Game Design Document (demo)

## Pitch
Top-down 2D onde você corre por áreas em alta velocidade até chegar a uma arena, onde o combate acontece **sem nunca parar de se mover**. Movimento e combate são a mesma coisa.

## Pilares
1. **Fluidez**: nada trava o jogador. Atacar, dar dash e pular acontecem juntos.
2. **Velocidade com leitura clara**: rápido, mas justo; o perigo é sempre visível.
3. **Sem punição severa**: morrer é barato (respawn instantâneo) e o jogo ajuda quem falha muito.
4. **Clima de sonho/céu**: visual claro, suave, pixel art 16x16.

## Referências
Celeste, Mina the Hollower, Moonshire, Sonic Generations, Mega Man X.
Anti-referência: combate pesado/travado estilo Dark Souls.

## Estrutura da demo
- Hub de seleção de fases (estilo Mega Man X).
- **3 fases**, cada uma com: trecho de **corrida** (obstáculos, buracos) -> **arena** (inimigos) -> **boss**.
- Derrotar os 3 bosses conclui a demo.
- Duração: ~10 min para jogador muito bom; varia.
- Pontos ganhos nas fases compram **armas, poderes e itens** (loja/hub).

## Controles (teclado + controle)
| Ação | Teclado | Controle |
|---|---|---|
| Mover | WASD / setas | Analógico esquerdo |
| Pulo | Espaço | A |
| Dash | Shift | B / RB |
| Freio rápido | Ctrl / C | LB / LT |
| Katana | Clique esquerdo | X |
| Kunai | Clique direito | RT |
| Golpe para cima | Pulo + katana juntos | A + X |
| Mirar | Mouse | Analógico direito |
| Poder especial | K | Y |

## Movimento (núcleo)
- Sensação estilo Celeste: resposta rápida, com **momentum**. O embalo ganho no dash ou no wall jump decai devagar.
- **Freio rápido** (botão próprio) zera o embalo.
- **Parede**: é **escorregadia**. Gruda só quem chega **de frente**: o pulo termina de subir e o personagem escorrega devagar para baixo. Na diagonal, paralelo ou pulando já encostado, o pulo é normal, desliza pela parede e desce mais devagar.
- **Wall jump**: grudado, o botão de pulo sai da parede; só escorregando, pular apontando para fora dela. Tocar a parede recarrega dash e pulo extra.
- **Pulo duplo**: um pulo extra no ar, que pode mudar a direção do embalo.
- **Dash no ar**: um por pulo. Pular durante ou logo após um dash aumenta a velocidade.
- **Rastro**: cópias espaçadas do personagem aparecem atrás dele em alta velocidade.
- Dash atravessa buracos. Se terminar sem chão, o movimento continua por um instante, em que dá para pular ou dar o dash aéreo. Depois cai, ainda carregando o embalo até sumir.
- **Dash** curto com cooldown mínimo; pode ser encadeado ao ataque. No ar, mantém a altura e depois a queda recomeça dali.
- **Pulo (botão separado do dash)** — **decidido**: hop com altura falsa e sombra, descida um pouco mais lenta que a subida. Cruza buracos, com coyote time e jump buffer.
- Buracos: cair = respawn imediato no último ponto seguro, sem dano (em teste).
- Momentum: manter velocidade enche o **Hype** (ver abaixo).

## Combate
- **Nunca para o personagem**: ataque é executado em movimento.
- **Mira: direção do mouse**, ataque em qualquer direção (360°). No controle, analógico direito. **Mira assistida: decidida**, entra no combate (etapa 4 do roadmap); intensidade a ajustar em teste.
- **Pulo e ataque**: não se inicia o pulo no meio de um golpe (exceto no golpe para cima), mas existem **ataques aéreos** (atacar já pulando).
- Dash-attack: dar dash atravessando inimigo causa dano.
- **Armas atuais (em teste)**, as duas disponíveis ao mesmo tempo:
  - **Katana**: muito rápida, combo de 3 golpes (o terceiro é mais forte). Destrói projéteis e, ao acertar, recarrega o dash aéreo.
  - **Kunai/shuriken**: projétil de longo alcance.
- **Golpe para cima** (em teste): pulo e katana juntos lançam o inimigo para o alto e para a frente; dá para continuar batendo nele no ar, ou jogá-lo num buraco.
- O golpe não trava o movimento. O pulo espera o golpe acabar; o dash cancela o golpe.
- Dash é invencível; pulo alto passa por cima de investidas e projéteis.
- Player com 3 de vida, 1 s invencível após dano, volta ao início ao zerar.
- Outras armas podem ser desbloqueadas depois.

## Ideias futuras (não implementar ainda)
- **Hookshot**: kunai presa a uma corda. Ao lançar, se acertar algo, o personagem se puxa até a ponta, no estilo da Hornet em Silksong.
- Poderes extras com recarga, ligados ao Hype.
- **Opções de câmera para o jogador**: menu para ajustar zoom (mais perto ou mais longe) e as demais configurações da câmera, como intensidade do tremor e quanto ela olha à frente do movimento e da mira. Os valores já existem como `@export` em `scripts/player/game_camera.gd`; falta expor num menu.

## Hype (recurso)
**Decidido.** Barra que sobe ao se mover rápido, atacar encadeado e desviar. Aumenta velocidade/dano e alimenta poderes. Cai se ficar parado.

## Dificuldade adaptativa (sem punição)
- Respawn instantâneo, checkpoints frequentes.
- Após N mortes na mesma sala: mais checkpoints, inimigos mais lentos/menos vida, buracos menos punitivos, opção de pular a sala. (detalhes a definir)

## Inimigos e obstáculos (a definir)
Obstáculos: buracos, espinhos, plataformas móveis, rajadas de vento.
Inimigos: corredor, atirador, escudo, voador. 1 boss por fase com padrões legíveis.

## Arte e áudio
Placeholders (quadrados coloridos) agora; arte própria 16x16 depois. Paleta clara, céu/sonho. Música depois.

## Fora do escopo da demo
Multiplayer, história longa, múltiplos mundos, localização.
