-- As fichas das criaturas: o que aparece nas plaquinhas ao lado das portas.
local Criaturas = {}

-- Os níveis de perigo. Para mudar os nomes, é só aqui.
Criaturas.NIVEIS = {
	verde = { nome = "DE BOA", explica = "Não ataca.", cor = Color3.fromRGB(70, 200, 100) },
	amarelo = { nome = "NÃO CUTUCA", explica = "Só ataca se for incomodado.", cor = Color3.fromRGB(245, 200, 50) },
	vermelho = { nome = "CORRE", explica = "Agressivo.", cor = Color3.fromRGB(230, 60, 50) },
	preto = { nome = "JÁ ERA", explica = "Não dá para neutralizar. Só fugir.", cor = Color3.fromRGB(150, 90, 210) },
}

-- tipo = monstro pronto para jogar. Sem tipo, a porta aparece trancada.
Criaturas.lista = {
	{
		nome = "O Estátua", nivel = "vermelho", tipo = "estatua",
		faz = "Só anda quando ninguém está olhando.",
		significado = "Era o modelo de um escultor. Cansou de ficar parado.",
		irrita = "Virar as costas para ele.",
		neutralizar = "Olhe para ele sem parar. Encarado demais, ele faz pose.",
		descontrole = "Ande de costas até a saída, sempre olhando.",
	},
	{
		nome = "Dona Silêncio", nivel = "vermelho", tipo = "dona",
		faz = "É cega e caça pelo barulho.",
		significado = "Foi bibliotecária por 100 anos. Ainda pede silêncio.",
		irrita = "Correr e pisar em pato de borracha.",
		neutralizar = "Ande agachado, sem barulho, até ela se acalmar.",
		descontrole = "Jogue um pato longe e vá para o outro lado.",
	},
	{
		nome = "O Imitador", nivel = "amarelo", tipo = "imitador",
		faz = "Copia a aparência das pessoas, mas dança errado.",
		significado = "Ninguém sabe quem ele era. Nem ele.",
		irrita = "Ser confundido: acusar a pessoa errada.",
		neutralizar = "Aponte quem está dançando errado.",
		descontrole = "Corra. Ele cansa em poucos segundos.",
	},
	{
		nome = "Geladeira Faminta", nivel = "amarelo",
		faz = "Come quem passa perto.",
		significado = "Ficou 10 anos sem ninguém guardar comida nela.",
		irrita = "Abrir a porta e não pegar nada.",
		neutralizar = "Dê um sanduíche.",
		descontrole = "Tire da tomada. Se a tomada correr, corra também.",
	},
	{
		nome = "O Estagiário", nivel = "verde",
		faz = "Traz café e aperta botões errados.",
		significado = "Está em treinamento. Há 13 anos.",
		irrita = "Nada. Isso é que preocupa.",
		neutralizar = "Diga que o turno acabou.",
		descontrole = "Só acontece no dia 13. Não esteja aqui no dia 13.",
	},
	{
		nome = "O Botão", nivel = "preto",
		faz = "Ninguém sabe. Quem apertou não voltou para contar.",
		significado = "É um botão.",
		irrita = "Ser apertado. Ou não ser apertado.",
		neutralizar = "Não dá.",
		descontrole = "Fuja.",
	},
}

Criaturas.TOTAL_PORTAS = 30

return Criaturas
