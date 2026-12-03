# Guia de arte do HypeJump

## Como está a arte hoje (02/12/2026)
Tema **bombeiro no inferno**. A estética é **pixel art sobre uma base de 320x180**, misturando sprites desenhados pelo autor com **cenário procedural em shader**. Muita coisa do jogo deve continuar sendo gerada por código.

### Regras do visual
- **Calor no cenário, frio no jogador:** rocha escura e lava laranja; o que é do jogador (água, cortes) é azul.
- **Perigo é amarelo** e só aparece no que machuca ou avisa.
- **Pixel em tudo:** shaders desenham em blocos (`pixel_size`), com paletas curtas e pontilhado (Bayer 4x4) no lugar de degradê liso. Brilho é em degraus.
- **Fundo não disputa com o jogo:** a lava do fundo é escurecida; a plataforma é o foco.
- **Luz de lava vem de baixo**, sutil e tremendo de leve.
- Não usar branco em grandes áreas (nem na névoa).
- Tudo que se ajusta fica em `@export` ou em parâmetro de shader.

### Paleta Inferno (padrão do `LevelTheme`)
| Uso | Cor |
|---|---|
| Fundo liso (sem lava) | `#140709` |
| Chão | `#4a2a2a` |
| Parede e face | `#2a1418`, `#1e0c0f` |
| Lateral e baixo da plataforma | `#3a1c1e`, `#2a1214` |
| Brasas | `#ff8a3a` |
| Mato (base e pontas) | `#4a6a3a`, `#7a9a4a` |
| **Perigo (só perigo)** | `#ffe14a` |
| Do jogador (água, cortes) | `#4fd6ff` |
| Recompensa | `#9cff6a` |
| Contorno | `#0c0506` |

### Sprites do autor
- Bombeiro: `assets/sprites/player.png`, células de 12x12 (queda, pulo, dash, andar, parado). Também é o bombeiro da introdução.
- Inimigos em `assets/sprites/enemies/`: Bison, Mago e Golem (16x16), bola de fogo, varinha e olho voador (um quadro, animado por código). Detalhes em `ESTADO.md`.
- Mato, caixote, pedra e crânio: desenhados por código (`plant.gd`, `prop.gd`), espalhados por `plant_scatter.gd`.
- Chefes ainda usam formas desenhadas em código.

### Shaders (`resources/`)
| Arquivo | O que faz | Onde é usado | Ajustes principais |
|---|---|---|---|
| `inferno_bg.gdshader` | Ar escaldante que ondula e pulsa, chamas, luz de lava de baixo, brasas com brilho | Introdução e cutscenes (`StoryScene`) | `heat_level`, `shimmer`, `pulse_amount`, `lava_glow`, `ember_*` |
| `rock_pixel.gdshader` | Pixeliza pedras redondas em vetor (SubViewport), com paleta, contorno e luz de baixo | Introdução e cutscenes | cores da paleta, `lava_light`, `lava_reach` |
| `lava_floor.gdshader` | Lago de lava visto de cima: placas de crosta e rachaduras brilhantes | Fundo da fase 1 | `plate_scale`, `crust_cover`, `crack_width`, `distance_dim`, `haze` |
| `lava_embers.gdshader` | Brasas subindo em três camadas com paralaxe | Fundo da fase 1 | `density`, `rise`, `size`, `glow` |
| `lava.gdshader` | Lava vista de lado, com superfície ondulando e bolhas | Pronto, ainda fora das fases (`scenes/test/lava_test.tscn`) | cores, `noise_scale`, `wave_*`, `bubble_*` |
| `fog_wall.gdshader` | Parede de névoa negra reta: borda ondulada, franja pontilhada e miolo escuro | Cena `fog_wall.tscn`, ainda fora das fases | `edge_offset`, `lobe_amount`, `fringe_width`, `core_depth` |
| `fog_shape.gdshader` | A mesma névoa em qualquer formato, a partir de uma curva | Cena `fog_shape.tscn`, ainda fora das fases | `fringe_width`, `core_depth`, `puff_strength` |
| `sprite_flash.gdshader` | Pinta o sprite de uma cor (golpe e aviso) | Inimigos | |
| `pixelate.gdshader` | Filtro de pixel sobre o mundo (desligado por padrão, F1/F2) | `PixelFilter` | |

### Introdução e cutscenes
`scripts/story/story_scene.gd`: fundo flamejante, duas camadas de pedras redondas (a de trás menor, mais escura e lenta) e o sprite do bombeiro caindo. `hero_scale` e `pixel_size` ficam no Inspector. Só o trecho da queda da introdução foi conferido em tela; descidas e final usam o mesmo código e ainda precisam ser vistos.

### Fase 1: plataforma bem acima da lava
- Nó `LavaBackdrop` (`scripts/systems/lava_backdrop.gd`): cria a lava e as brasas atrás da fase. `parallax` (0.15) dá a distância: menor parece mais fundo. A fase usa `pixel_size` 1.
- No nó `Theme`: `cliff_rim` acende a parte de baixo das plataformas; fumaça translúcida; buracos transparentes, mostrando a lava lá embaixo.
- Como a fase é um corredor estreito, a lava aparece nas bordas da tela, nos buracos e nas pontas da fase.
- Tutorial e fases 2 e 3 ainda usam o fundo antigo (`SkyScenery`).

### Névoa negra: como usar
- **Reta:** arraste `scenes/objects/fog_wall.tscn`, ajuste `size`, `side` e `edge_offset` (a partir de 60). Já tem colisão.
- **Formato livre:** arraste `scenes/objects/fog_shape.tscn`, edite o `Path2D` "Shape" (o contorno é a área jogável) e clique em **Atualizar névoa**. No teste ela saiu mais macia e escura que a referência: ajustar o material quando entrar numa fase.

## Referências para a pixel art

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
- A paleta atual do jogo é a **Inferno** (tabela no começo deste guia).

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
| ~~Voador (olho voador)~~ **feito** | 16x16 | um quadro; levitar e rastro por código |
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
| ~~Lava (fundo e buracos, fase 1)~~ **feito em shader** | | falta nas outras fases |
| Lava subindo (fase 3) | 16x16 | topo ondulando, bolhas |
| Espinhos | 16x16 | espinhos de osso ou ferro |
| Checkpoint | 24x24 | apagado e aceso (uma chama azul?) |
| Portão da arena | 16x16 | fechado e aberto |
| Pilar quebrável | 24x24 | inteiro, rachado, quebrado |
| Buraco de saída | 48x48 | 4 quadros girando |
| Portão do inferno (tutorial) | 72x44 | com brilho |
| Trono do Satã | 44x40 | vazio |
| Fumaça e brasas do fundo | 16x16 | brasas já em shader na introdução e na fase 1 |

### Personagem e interface
| Peça | Quadro | Animações |
|---|---|---|
| ~~Bombeiro (movimento)~~ **feito** | 12x12 | faltam golpes, levar dano, parede e cair no buraco |
| Mangueira | segmentos 4x4 | hoje é um rastro desenhado em código; fica com 1 segmento que se repete |
| Retratos de diálogo | 32x32 | Bombeiro, Brasa e Satã (opcional, 2 a 3 expressões cada) |
| Brasa (faísca que fala) | 16x16 | flutuando; aparece no tutorial e nas falas |
| Ícones de vida e Hype | 8x8 | opcionais: hoje são desenhados em código |
| ~~Cutscene da queda~~ **feita** | tela cheia | shaders + sprite do bombeiro |

**Ordem sugerida:** golpe e jato d'água → chão e parede → Bode → Minotauro e Satã → retratos e interface.

## Antes de pôr os sprites no jogo
O tremor do filtro vinha de pixelar formas que se movem entre um pixel e outro. Para a pixel art ficar firme, a [documentação do Godot](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html) recomenda: tamanho base igual ao da arte (320x180 aqui), modo de esticar `viewport` e escala `integer`. Hoje o projeto continua em `canvas_items`, mesmo com os sprites no jogo; a troca ainda não foi testada.
