class_name StoryText
extends RefCounted
## Todos os textos da história (RASCUNHO: troque à vontade).
## Cada diálogo é uma lista de falas [quem fala, texto]. Quem fala vazio = narração.
## O id é usado pelas cutscenes (`StoryScene`) e pelos `DialogueTrigger` das fases.

## Cor do nome de quem fala; quem não estiver aqui usa branco.
const SPEAKER_COLORS := {
	"Bombeiro": Color("ffd23a"),
	"Brasa": Color("ff8a3a"),
	"Satã": Color("ff3a3a"),
}

const LINES := {
	# --- Introdução e queda (antes do tutorial) ---
	"intro": [
		["", "Último chamado da noite. Um prédio inteiro em chamas."],
		["", "Ele tirou todo mundo de lá. Todo mundo, menos ele."],
		["Bombeiro", "...Que calor é esse? Isso não é fumaça."],
	],
	"queda": [
		["", "O chão abriu. E ele caiu. E continuou caindo."],
		["Bombeiro", "Ah, não. Não, não, não. Eu sei onde isso vai dar."],
	],

	# --- Tutorial ---
	"tut_mover": [
		["Brasa", "Ei! Você aí, de capacete! Caiu de cara, hein?"],
		["Brasa", "Sou o Brasa. Era alma, virei faísca. Longa história."],
		["Brasa", "Quer sair daqui? Só tem um jeito: descer até o Satã e derrubar ele."],
		["Brasa", "Anda com WASD ou o analógico. Vem comigo, sempre pra cima até o portão."],
	],
	"tut_pulo": [
		["Brasa", "Buraco! Lá embaixo é só lava. Pula com ESPAÇO (ou A)."],
		["Brasa", "No ar ainda dá um segundo pulo."],
	],
	"tut_dash": [
		["Brasa", "Esse é largo demais. Dá um dash com SHIFT (ou B) e pula no meio."],
		["Brasa", "Durante o dash nada te acerta. Usa isso."],
	],
	"tut_espinhos": [
		["Brasa", "Espinhos furam até bota de bombeiro. Passa por cima: pulo ou dash."],
	],
	"tut_ataque": [
		["Brasa", "Capetinhas! Machado no clique esquerdo (ou X)."],
		["Brasa", "Clique direito (ou RT) solta o jato d'água. Apaga eles de longe."],
		["Brasa", "Bater e desviar enche a barra de Hype. F (ou Y) solta uma onda."],
		["Brasa", "Com a barra cheia, segura F: Hyper Jump. Cai em cima deles com tudo."],
	],
	"tut_portao": [
		["Brasa", "Esse é o Portão. Do outro lado começam os círculos do inferno."],
		["Bombeiro", "E lá no fundo tá o Satã."],
		["Brasa", "Isso. Bora apagar esse lugar."],
	],

	# --- Fases ---
	"fase1_boss": [
		["Brasa", "Cuidado, esse é o Bode, guardião do primeiro círculo!"],
		["Brasa", "Faz ele bater nas pilastras. Tonto, ele apanha."],
	],
	"fase2_inicio": [
		["Bombeiro", "Isso aqui é uma fornalha de verdade..."],
		["Brasa", "E a fornalha tem dono. Prepara o machado."],
	],
	"fase2_miniboss": [
		["Brasa", "Dois carcereiros! Separa eles e derruba um de cada vez."],
	],
	"fase2_boss": [
		["Brasa", "O Minotauro! Ele investe que nem trem. Desvia e bate quando ele ficar tonto."],
	],
	"fase3_inicio": [
		["Brasa", "A lava tá subindo! CORRE!"],
	],
	"fase3_boss": [
		["Satã", "Um bombeiro. No MEU inferno."],
		["Bombeiro", "Vim fazer o rescaldo."],
	],

	# --- Entre fases e final ---
	"descida_1": [
		["", "Segundo círculo: a Fornalha."],
	],
	"descida_2": [
		["", "Último círculo: o Lago de Magma."],
	],
	"final": [
		["", "Satã caiu. O fogo do inferno, pela primeira vez, baixou."],
		["Brasa", "E agora? O trono tá vazio..."],
		["Bombeiro", "Alguém precisa cuidar pra esse lugar não pegar fogo."],
		["", "E foi assim que um bombeiro virou o rei do inferno."],
	],
}


static func get_lines(id: String) -> Array:
	if not LINES.has(id):
		push_warning("Diálogo não encontrado: %s" % id)
		return []
	return LINES[id]
