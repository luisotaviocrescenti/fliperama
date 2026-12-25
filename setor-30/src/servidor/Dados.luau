-- Salva o progresso de cada jogador (fichas, recados, capítulos, melhor tempo).
-- Só funciona no jogo publicado; no teste do Studio tudo fica só na memória.
local DataStoreService = game:GetService("DataStoreService")

local Dados = {}
local guardados = {}

local function loja()
	return DataStoreService:GetDataStore("Setor30_v1")
end

local function publicar(jogador)
	local d = guardados[jogador]
	local fichas, recados = {}, 0
	for n in d.fichas do
		table.insert(fichas, n)
	end
	for _ in d.recados do
		recados += 1
	end
	table.sort(fichas)
	jogador:SetAttribute("Fichas", table.concat(fichas, ","))
	jogador:SetAttribute("Recados", recados)
	jogador:SetAttribute("Capitulo", d.capitulo)
	jogador:SetAttribute("Recorde", d.melhor or 0)
end

function Dados.carregar(jogador)
	local d = { fichas = {}, recados = {}, capitulo = 1, melhor = nil, confiavel = false, mudou = false }
	guardados[jogador] = d
	publicar(jogador)
	local ok, salvo = pcall(function()
		return loja():GetAsync("j" .. jogador.UserId)
	end)
	if guardados[jogador] ~= d then
		return -- saiu antes de carregar
	end
	d.confiavel = ok -- se a leitura falhou, não gravamos por cima do progresso antigo
	if ok and type(salvo) == "table" then
		for _, n in salvo.fichas or {} do
			d.fichas[n] = true
		end
		for _, n in salvo.recados or {} do
			d.recados[n] = true
		end
		d.capitulo = math.max(d.capitulo, salvo.capitulo or 1)
		if salvo.melhor then
			d.melhor = math.min(d.melhor or math.huge, salvo.melhor)
		end
	end
	publicar(jogador)
end

function Dados.salvar(jogador)
	local d = guardados[jogador]
	if not d or not d.confiavel or not d.mudou then
		return
	end
	d.mudou = false
	local pacote = { fichas = {}, recados = {}, capitulo = d.capitulo, melhor = d.melhor }
	for n in d.fichas do
		table.insert(pacote.fichas, n)
	end
	for n in d.recados do
		table.insert(pacote.recados, n)
	end
	local ok, erro = pcall(function()
		loja():SetAsync("j" .. jogador.UserId, pacote)
	end)
	if not ok then
		d.mudou = true
		warn("Não salvou " .. jogador.Name .. ": " .. tostring(erro))
	end
end

function Dados.sair(jogador)
	Dados.salvar(jogador)
	guardados[jogador] = nil
end

local function mudar(jogador, fazer)
	local d = guardados[jogador]
	if d then
		fazer(d)
		d.mudou = true
		publicar(jogador)
	end
end

function Dados.ficha(jogador, n)
	mudar(jogador, function(d)
		d.fichas[n] = true
	end)
end

function Dados.recado(jogador, n)
	mudar(jogador, function(d)
		d.recados[n] = true
	end)
end

function Dados.terminou(jogador, capitulo, tempo)
	mudar(jogador, function(d)
		d.capitulo = math.max(d.capitulo, capitulo + 1)
		if capitulo == 1 then
			d.melhor = math.min(d.melhor or math.huge, tempo)
		end
	end)
end

return Dados
