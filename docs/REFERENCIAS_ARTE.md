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

## O que desenhar
Tamanhos sugeridos para a base de 320x180, a partir do tamanho atual no jogo. São sugestões: confirme com um teste antes de desenhar tudo.

| Peça | Quadro | Animações |
|---|---|---|
| Personagem | 24x24 (corpo ~16) | parado, correr, dash, pular/cair, escorregar na parede, golpe 1/2/3, golpe para cima, levar dano, cair no buraco |
| Corredor (javali) | 24x24 | andar, avisar, investir, descansar |
| Atirador (mago) | 24x24 | andar, carregar tiro, saltar |
| Escudo (cavaleiro) | 24x24 | andar, avisar, encontrão, escudo baixo |
| Voador (pássaro) | 32x24 | voar, avisar, mergulhar, pousado |
| Carneiro | 48x48 | andar, avisar, investir, atordoado, pisão, salto, rugido (3 fases de cor) |
| Chão, parede, borda da ilha | 16x16 | blocos que se repetem |
| Espinhos, checkpoint, portão, pilar | 16x16 a 24x24 | estados ligado/desligado ou inteiro/quebrado |
| Projéteis e efeitos | 8x8 a 32x32 | tiro, pedra, kunai, corte, onda |

**Direções:** comece com baixo, cima e lado (o outro lado é espelhado). O golpe pode ser um efeito separado que gira, como hoje.

**Ordem sugerida:** personagem parado e correndo → um teste no jogo → chão e paredes → golpe → corredor → o resto da fase 1 → Carneiro.

## Antes de pôr os sprites no jogo
O tremor do filtro vinha de pixelar formas que se movem entre um pixel e outro. Para a pixel art ficar firme, a [documentação do Godot](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html) recomenda: tamanho base igual ao da arte (320x180 aqui), modo de esticar `viewport` e escala `integer`. Hoje o projeto usa `canvas_items`; a troca será feita e testada quando o primeiro sprite entrar, junto com o ajuste da interface.
