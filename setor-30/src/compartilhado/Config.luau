-- Todos os números do jogo ficam aqui. Mude e aperte Play para testar.
local Config = {}

Config.CHANCES = 3 -- quantas vezes a equipe pode recomeçar um dia
Config.ESPERA_ELEVADOR = 8 -- segundos de contagem para começar
Config.MAX_JOGADORES = 4

-- Cada capítulo tem o seu placar. Troque a versão para começar do zero.
Config.PLACAR = "MaisRapidos_v1_cap"
Config.TEMPO_MINIMO = 45 -- tempo menor que este (em segundos) é trapaça e não entra no placar

Config.VELOCIDADE = { quieto = 7, andar = 14, correr = 22, cafe = 26 }
Config.FOLEGO = 7 -- segundos correndo sem parar

Config.PRECOS = { cafe = 15, pato = 10, colete = 30 }
Config.PREMIO_DIA = 20

Config.MONSTROS = {
	estatua = { velocidade = 23, alcance = 4 },
	dona = { patrulha = 6, caca = 20, alcance = 4.5 },
	imitador = { velocidade = 18.5, alcance = 4, folego = 6, descanso = 3.5, castigo = 9 },
}

-- Ruído de cada coisa, em studs
Config.RUIDO = { correr = 48, andar = 17, pato = 85, fantasma = 65 }

-- pontos: letra do mapa onde aparecem os objetos da missão
local TERRA = {
	{
		titulo = "O Estátua",
		objetivo = "Troque os fusíveis da Ala 1",
		dica = "Ele só anda quando ninguém olha.",
		objeto = "fusivel",
		pontos = { "f" },
		portas = { "a" },
		monstros = { "estatua" },
	},
	{
		titulo = "Dona Silêncio",
		objetivo = "Recolha as amostras da Ala 2",
		dica = "Ela é cega. Ande agachado e não pise nos patos.",
		objeto = "amostra",
		pontos = { "s" },
		portas = { "b" },
		monstros = { "dona" },
	},
	{
		titulo = "O Imitador",
		objetivo = "Descubra quem dança errado na Ala 3",
		dica = "Observe bem antes de acusar.",
		danca = 3,
		portas = { "c" },
		monstros = {},
	},
	{
		titulo = "Apagão",
		objetivo = "Ache os cartões nas Alas 1 e 2",
		dica = "Os dois estão soltos. Boa sorte!",
		objeto = "cartao",
		pontos = { "f", "s" },
		portas = { "a", "b" },
		monstros = { "estatua", "dona" },
		apagao = true,
	},
	{
		titulo = "A Grande Fuga",
		objetivo = "Puxe as alavancas das 3 alas",
		dica = "Depois corra para o elevador ao sul!",
		objeto = "alavanca",
		pontos = { "v" },
		portas = { "a", "b", "c" },
		monstros = { "estatua", "dona", "imitador" },
		apagao = true,
		fuga = true,
	},
}

-- Os 30 dias, de 5 em 5. Capítulo sem "dias" aparece no painel como "em breve".
-- Para abrir um capítulo novo: desenhe o mapa em Mapas.luau e escreva os dias dele.
Config.CAPITULOS = {
	{ nome = "Terra", lugar = "O laboratório", mapa = "laboratorio", dias = TERRA },
	{ nome = "Lua", lugar = "A base sem ar" },
	{ nome = "Marte", lugar = "A mina vermelha" },
	{ nome = "Espaço", lugar = "A nave perdida" },
	{ nome = "Planeta Gosma", lugar = "Tudo gruda" },
	{ nome = "O Fim do Mapa", lugar = "Ninguém voltou" },
}

Config.TOTAL_RECADOS = 5

return Config
