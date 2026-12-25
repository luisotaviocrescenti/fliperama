-- Os 10 mais rápidos de cada capítulo. Menor tempo ganha.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local comp = game:GetService("ReplicatedStorage"):WaitForChild("Compartilhado")
local Config = require(comp.Config)
local Tempo = require(comp.Tempo)

local Placar = {}
local nomes = {}
local daSessao = {} -- tempos feitos neste servidor, para aparecer na hora

local function loja(capitulo)
	return DataStoreService:GetOrderedDataStore(Config.PLACAR .. capitulo)
end

local function nomeDe(id)
	if nomes[id] then
		return nomes[id]
	end
	local ok, nome = pcall(function()
		return Players:GetNameFromUserIdAsync(id)
	end)
	if ok then
		nomes[id] = nome
	end
	return ok and nome or "Jogador " .. id
end

function Placar.lista(capitulo)
	local tempos = {}
	pcall(function()
		for _, x in loja(capitulo):GetSortedAsync(true, 10):GetCurrentPage() do
			tempos[tonumber(x.key)] = x.value
		end
	end)
	for id, t in daSessao[capitulo] or {} do
		tempos[id] = math.min(tempos[id] or math.huge, t)
	end
	local lista = {}
	for id, t in tempos do
		table.insert(lista, { id = id, tempo = t })
	end
	table.sort(lista, function(a, b)
		return a.tempo < b.tempo
	end)
	return lista
end

function Placar.atualizar()
	local tela = workspace.Mapa.Recepcao.Placar.Tela
	local lista = Placar.lista(1)
	for i = 1, 10 do
		local x = lista[i]
		tela["Lugar" .. i].Text = x and string.format("%d.  %s  %s", i, Tempo.texto(x.tempo / 100), nomeDe(x.id)) or i .. ".  ---"
	end
end

-- tempo em segundos
function Placar.registrar(jogador, capitulo, tempo)
	if tempo < Config.TEMPO_MINIMO then
		return
	end
	local id, valor = jogador.UserId, math.floor(tempo * 100)
	nomes[id] = jogador.Name
	daSessao[capitulo] = daSessao[capitulo] or {}
	daSessao[capitulo][id] = math.min(daSessao[capitulo][id] or math.huge, valor)
	task.spawn(function()
		local ok, erro = pcall(function()
			loja(capitulo):UpdateAsync(tostring(id), function(antigo)
				if antigo and antigo <= valor then
					return nil
				end
				return valor
			end)
		end)
		if not ok then
			warn("Placar só na memória (normal no teste do Studio): " .. tostring(erro))
		end
		Placar.atualizar()
	end)
end

return Placar
