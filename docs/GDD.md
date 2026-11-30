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
| Atacar | Clique esquerdo | X |
| Mirar | Mouse | Analógico direito |
| Poder especial | K | Y |

## Movimento (núcleo)
- Aceleração/desaceleração suaves, velocidade alta.
- **Dash** curto com cooldown mínimo; pode ser encadeado ao ataque.
- **Pulo (botão separado do dash)**: hop com altura falsa e sombra (opção A). Cruza buracos e obstáculos baixos, com coyote time e jump buffer. **Experimental**: se deixar o parkour confuso, removemos e o dash passa a cobrir buracos (opção B).
- Buracos: cair = respawn imediato no último ponto seguro (dano leve ou nenhum).
- Momentum: manter velocidade enche o **Hype** (ver abaixo).

## Combate
- **Nunca para o personagem**: ataque é executado em movimento.
- **Mira: direção do mouse**, ataque em qualquer direção (360°). No controle, analógico direito. Mira assistida: não confirmada, avaliar depois.
- **Pulo e ataque**: não se pode iniciar o pulo durante o ataque, mas existem **ataques aéreos** (atacar já pulando).
- Dash-attack: dar dash atravessando inimigo causa dano.
- Armas desbloqueáveis (ex.: espada curta, rajada, boomerang) trocam o estilo.
- Poderes extras com recarga, ligados ao Hype.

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
