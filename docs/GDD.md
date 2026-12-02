# HypeJump — Game Design Document (demo)

## Pitch
Top-down 2D onde você corre por áreas em alta velocidade até chegar a uma arena, onde o combate acontece **sem nunca parar de se mover**. Movimento e combate são a mesma coisa.

**Tema (desde 01/12/2026):** um bombeiro morre num incêndio e cai no inferno. Ele desce os círculos para derrotar o Satã e viver livre; no fim, vira o rei do inferno. As fases andam **de baixo para cima**. Machado (antes katana), jato d'água (antes kunai), Hyper Jump.

## Pilares
1. **Fluidez**: nada trava o jogador. Atacar, dar dash e pular acontecem juntos.
2. **Velocidade com leitura clara**: rápido, mas justo; o perigo é sempre visível.
3. **Sem punição severa**: morrer é barato (respawn instantâneo) e o jogo ajuda quem falha muito.
4. **Inferno legível**: rocha escura e lava, perigo sempre em amarelo, o bombeiro (vermelho com água azul) sempre destacado. Formas geométricas agora; pixel art desenhada pelo autor depois.

## Referências
Celeste, Mina the Hollower, Moonshire, Sonic Generations, Mega Man X.
Anti-referência: combate pesado/travado estilo Dark Souls.

## Estrutura da demo
- História em sequência: introdução, queda, tutorial e 3 fases, com cutscenes entre elas. O menu também deixa escolher uma fase já alcançada.
- **3 fases**, cada uma com estrutura própria (ver `docs/ESTADO.md`): parkour, salas de inimigos, mini bosses, lava subindo e um chefe no fim (Bode, Minotauro, Satã).
- Derrotar o Satã conclui o jogo.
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
| Pausa | Esc | Start |
| Poder especial | F (toque: fraco; segurar: forte) | Y (igual) |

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
- Player com 3 de vida, 1 s invencível após dano; ao zerar, volta ao último checkpoint (ou ao início).
- **Espinhos** (decidido): pisar tira 1 de vida e deixa o personagem lento enquanto estiver em cima, sem teleportar nem empurrar. Diferente do buraco: dá para atravessar pagando o preço. Pulo e dash passam por cima.
- Outras armas podem ser desbloqueadas depois.

## Ideias futuras (não implementar ainda)
- **Hookshot**: kunai presa a uma corda. Ao lançar, se acertar algo, o personagem se puxa até a ponta, no estilo da Hornet em Silksong.
- Poderes extras com recarga, ligados ao Hype.
- **Poderes para a loja** (ideias aprovadas pelo autor, para comprar no hub; trocam o poder base ou o super):
  - Base (custa 1 nível de Hype):
    - **Leque de kunais**: 5 kunais em leque na direção da mira; bom para limpar grupos à distância.
    - **Dash relâmpago**: dash longo e invencível que corta tudo no caminho.
  - Super (barra cheia):
    - **Modo Hype**: por ~5 s tudo acelera; dash sem recarga, katana com mais alcance e dano.
    - **Corte instantâneo**: o tempo para, todos os inimigos na tela são marcados e cortados de uma vez.
  - Item ou melhoria: **bônus passivo por nível de Hype** (um pouco mais de velocidade e dano a cada nível cheio; usar poder gasta o bônus).
- **Opções de câmera para o jogador**: menu para ajustar zoom (mais perto ou mais longe) e as demais configurações da câmera, como intensidade do tremor e quanto ela olha à frente do movimento e da mira. Os valores já existem como `@export` em `scripts/player/game_camera.gd`; falta expor num menu.

## Hype (recurso)
**Decidido.** Barra que sobe ao se mover rápido, atacar encadeado e desviar, e alimenta os poderes especiais. Cai se ficar parado. **Não dá bônus passivo** de velocidade ou dano: serve só para os poderes.

### Barra
- 0 a 100, dividida em **3 níveis**. Um nível completo fica "travado": ficar parado não o esvazia, só a parte incompleta acima dele cai (sem punição severa).
- **Sobe** (valores iniciais, a ajustar):
  - Velocidade: acima de ~120, ganha de 8/s até 20/s perto de 300 (embalo de dash e wall jump).
  - Katana: +4 por acerto, +8 no terceiro golpe, +6 no golpe para cima. Dash-attack +5. Kunai +2.
  - Matar: +6; matar inimigo no ar: +10 extra.
  - Desvio: dash atravessando projétil ou inimigo, ou pulo alto por cima de uma investida: +8.
- **Cai**: parado ou lento (abaixo de ~40) por mais de 1 s, perde 15/s até o nível travado. Levar dano: −20 (pode destravar um nível).

### Poderes (botão Especial: F / Y)
- **Poder base: Onda de corte** — toque no Especial. Custa **1 nível**. A katana solta uma meia-lua na direção da mira que atravessa inimigos (dano 2) e destrói projéteis, com alcance de ~160 px. Funciona no chão, no ar e em movimento.
- **Super: Hyper Jump** — **segurar o Especial** (~0,35 s). Só com a **barra cheia**; gasta tudo. O personagem salta muito alto e invencível; enquanto está no ar, uma mira no chão segue o mouse ou analógico (raio limitado). Cai sozinho depois de ~0,6 s, ou antes ao apertar Katana, com impacto em área (dano 2, raio ~48 px) que lança todos os inimigos atingidos para o alto, pronto para continuar o combo. O embalo continua depois da queda.

## Pontos
Valores iniciais, a ajustar: abater inimigo (corredor 100, atirador 150), +50 se estiver no ar. No fim da fase, bônus por tempo (10 por segundo abaixo do tempo alvo) e por não morrer (500). Servirão de moeda na loja. Morrer não tira pontos.

## Direção visual (decidida para a Planície)
**Amanhecer**: céu rosado (#f6c9c4), chão creme (#fff4ea), paredes lilás, buracos roxos (o céu lá embaixo), personagem roxo-escuro (#3b2f6b) e turquesa (#1fbfae) para tudo que é do jogador. **Rosa-avermelhado (#e0245e) é só perigo.** Ideia: cada fase num horário do dia (crepúsculo na fase 3).

## Estilo de arte (em teste)
Personagens e cenário feitos com formas geométricas que pareçam o que representam, passados por um filtro de pixel ajustável, no lugar de pixel art desenhada à mão.

## Notas por fase (decidido)
Cada fase termina com uma nota (S, A, B, C) para dar motivo de repetir jogando com estilo. Valem tempo, não morrer, não apanhar, variar golpes, matar no ar e derrotar todos; S exige não morrer (números a ajustar, ver `ESTADO.md`).

## Dificuldade adaptativa (sem punição)
- Respawn instantâneo, checkpoints frequentes.
- Após N mortes na mesma sala: mais checkpoints, inimigos mais lentos/menos vida, buracos menos punitivos, opção de pular a sala. (detalhes a definir)

## Inimigos e obstáculos (a definir)
Obstáculos: buracos, espinhos, plataformas móveis, rajadas de vento.
Inimigos (feitos): corredor, atirador, escudo, voador. 1 boss por fase com padrões legíveis: Carneiro, Gavião e Jardineira (ver `ESTADO.md`).

## Arte e áudio
Placeholders (quadrados coloridos) agora; arte própria 16x16 depois. Paleta clara, céu/sonho. Música depois, **em camadas**: ganha instrumentos conforme a fase avança.

## Fora do escopo da demo
Multiplayer, história longa, múltiplos mundos, localização.
