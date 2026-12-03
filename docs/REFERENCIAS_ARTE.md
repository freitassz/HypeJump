# Referências para a pixel art

Links conferidos em 30/11/2026. São para **estudar**: o visual do HypeJump deve ser próprio (não copiar personagens, cenários ou animações de outros jogos).

## Jogos para olhar
| Jogo | O que observar | Link |
|---|---|---|
| Celeste | Personagem minúsculo que se lê muito bem; poeira, rastro e deformação dando velocidade | [Steam](https://store.steampowered.com/app/504230/Celeste/) |
| Hyper Light Drifter | Ação rápida vista de cima; paleta suave com cores fortes só no que importa; cortes e dash | [Steam](https://store.steampowered.com/app/257850/Hyper_Light_Drifter/) |
| Mina the Hollower | Vista de cima com sprites pequenos; silhuetas de inimigos e chefes | [Steam](https://store.steampowered.com/app/1875580/Mina_the_Hollower/) |

Como estudar: assista aos vídeos da loja quadro a quadro e anote o tamanho do personagem na tela, quantos quadros tem o golpe e o que acontece no primeiro minuto.

## Tutoriais
- [Saint11: tutoriais em uma imagem](https://saint11.art/blog/pixel-art-tutorials/): procure por *run cycle*, *motion blur / slash*, *impact*, *hazards*, *clouds*, *parallax*.
- [Saint11: série para iniciantes](https://saint11.art/pixel_articles)
- SLYNYRD, na ordem útil para este jogo:
  - [Pixelblog 55: personagem visto de cima](https://www.slynyrd.com/blog/2025/3/24/pixelblog-55-top-down-character-animation)
  - [Pixelblog 56: animação de ataque](https://www.slynyrd.com/blog/2025/5/23/pixelblog-56-top-down-character-attack-animation)
  - [Pixelblog 58: corrida e ataque](https://www.slynyrd.com/blog/2025/10/2/pixelblog-58-top-down-character-animation-part-3)
  - [Pixelblog 43: blocos de chão](https://www.slynyrd.com/blog/2023/3/26/pixelblog-43-top-down-tiles-part-2)
  - [Catálogo completo](https://www.slynyrd.com/pixelblog-catalogue)
- [Lospec: busca de tutoriais](https://lospec.com/pixel-art-tutorials)

## Paletas
- [Lospec: lista de paletas](https://lospec.com/palette-list): filtre por *pastel* ou *dream*.
- Ponto de partida, a paleta Amanhecer já no jogo:

| Uso | Cor |
|---|---|
| Céu | `#f6c9c4` |
| Chão | `#fff4ea` |
| Parede | `#b58fb6` |
| Abismo | `#75558f` |
| Contorno | `#2a2048` |
| Personagem | `#3b2f6b` |
| Do jogador (lenço, cortes) | `#1fbfae` |
| Recompensa | `#f2a02b` |
| **Perigo (só perigo)** | `#e0245e` |

## Pacotes prontos para estudar
- [Ninja Adventure](https://pixel-boy.itch.io/ninja-adventure-asset-pack): vista de cima, tema ninja, personagens, chefes e efeitos animados, com projeto Godot 4. A página informa licença **CC0** (uso livre, inclusive comercial).
- [Sprout Lands](https://cupnooble.itch.io/sprout-lands-asset-pack): referência de paleta pastel. As licenças diferem entre a versão grátis e a paga; leia antes de usar.

## Ferramentas
- [Pixelorama](https://pixelorama.org/): gratuito e de código aberto, com animação por quadros e exportação em folha de sprites.
- [Aseprite](https://www.aseprite.org/): pago (tem versão de teste); o mais usado para pixel art animada.

## O que desenhar (tema inferno, atualizado em 01/12/2026)
Tamanhos sugeridos para a base de 320x180, a partir do tamanho atual no jogo. São sugestões: confirme com um teste antes de desenhar tudo.
**Direções:** baixo, cima e lado (o outro lado é espelhado). "Piscar ao levar dano" e "morrer" são feitos pelo código, não precisam de quadros.

### Inimigos
| Peça | Quadro | Animações |
|---|---|---|
| ~~Demon Bison (corredor)~~ **feito** | 16x16 | idle, walk, pre_dash (a investida é o walk rápido) |
| ~~Demon Shotter (mago)~~ **feito** | 16x16 | idle, walk, jump, fall + varinha separada |
| ~~Fire Golem (defesa)~~ **feito** | 16x16 | idle, walk, defend |
| Morcego (voador) | 32x24 | voar, avisar (marca no chão), mergulhar, pousado |
| Corredor e Escudo de elite (mini bosses) | os mesmos, maiores (36x36) | podem ser os mesmos sprites com outra paleta e detalhe (cicatriz, armadura) |
| Bode (chefe 1) | 48x48 | andar, avisar, investir, atordoado, pisão, salto, rugido, 3 fases de cor |
| Minotauro (chefe 2) | 48x48 | a definir quando os ataques dele existirem |
| Satã (chefe 3) | 64x64 | a definir quando os ataques dele existirem |

### Efeitos e projéteis
| Peça | Quadro | Observação |
|---|---|---|
| Corte do machado (3 golpes + para cima) | 32x32 | meia-lua que gira; um efeito separado, 3 a 4 quadros |
| Jato d'água (projétil) | 8x8 | gota ou esguicho, 2 quadros |
| Onda de corte (Hype) | 32x16 | cresce e some |
| Mira e impacto do Hyper Jump | 32x32 | anel no chão e explosão |
| Rastro do dash | 24x24 | silhueta que esmaece; pode ser o próprio sprite com transparência |
| ~~Tiro do mago~~ **feito** | 6x6 | bola de fogo (Fire Ball) |
| Pedra do chefe (e devolvida) | 12x12 | duas versões: perigosa e devolvida (azul) |
| Onda de choque do chefe | 48x48 | anel que se expande, 3 a 4 quadros |
| Carneirinhos da debandada | 16x16 | trocar por bodinhos ou diabinhos que correm |
| Estrelinhas de atordoado | 8x8 | giram sobre a cabeça do chefe |
| Faíscas de acerto, poeira de pouso, explosão de morte | 4x4 a 8x8 | partículas: 2 a 3 pontinhos de cor bastam |
| Faíscas de bloqueio do escudo | 8x8 | clarão curto |
| Aparição do inimigo na arena | 24x24 | clarão ou fumaça de 3 quadros |

### Cenário e objetos
| Peça | Quadro | Observação |
|---|---|---|
| Chão de rocha | 16x16 | 3 variações + rachaduras |
| Parede (topo e face) | 16x16 | blocos que se repetem; cantos |
| Borda da plataforma | 16x16 | lateral e parte de baixo |
| Lava (buraco) | 16x16 | 4 quadros animados + borda do abismo |
| Lava subindo (fase 3) | 16x16 | topo ondulando, bolhas |
| Espinhos | 16x16 | espinhos de osso ou ferro |
| Checkpoint | 24x24 | apagado e aceso (uma chama azul?) |
| Portão da arena | 16x16 | fechado e aberto |
| Pilar quebrável | 24x24 | inteiro, rachado, quebrado |
| Buraco de saída | 48x48 | 4 quadros girando |
| Portão do inferno (tutorial) | 72x44 | com brilho |
| Trono do Satã | 44x40 | vazio |
| Fumaça e brasas do fundo | 16x16 | 2 a 3 formas |

### Personagem e interface
| Peça | Quadro | Animações |
|---|---|---|
| Bombeiro | 24x24 (corpo ~16) | parado, correr, dash, pular/cair, escorregar na parede, golpe 1/2/3, golpe para cima, levar dano, cair no buraco |
| Mangueira | segmentos 4x4 | hoje é um rastro desenhado em código; fica com 1 segmento que se repete |
| Retratos de diálogo | 32x32 | Bombeiro, Brasa e Satã (opcional, 2 a 3 expressões cada) |
| Brasa (faísca que fala) | 16x16 | flutuando; aparece no tutorial e nas falas |
| Ícones de vida e Hype | 8x8 | opcionais: hoje são desenhados em código |
| Cutscene da queda | tela cheia | opcional: hoje é feita com formas |

**Ordem sugerida:** bombeiro parado e correndo → um teste no jogo → chão, parede e lava → golpe e jato d'água → cão do inferno → o resto do tutorial e da fase 1 → Bode → capetinha, carcereiro, morcego → o resto dos efeitos → Minotauro e Satã.

## Antes de pôr os sprites no jogo
O tremor do filtro vinha de pixelar formas que se movem entre um pixel e outro. Para a pixel art ficar firme, a [documentação do Godot](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html) recomenda: tamanho base igual ao da arte (320x180 aqui), modo de esticar `viewport` e escala `integer`. Hoje o projeto usa `canvas_items`; a troca será feita e testada quando o primeiro sprite entrar, junto com o ajuste da interface.
