-- Modo Arquivo Proibido: cada porta leva à sala de uma criatura.
local RS = game:GetService("ReplicatedStorage")
local comp = RS:WaitForChild("Compartilhado")
local Mapas = require(comp.Mapas)
local Grade = require(comp.Grade)
local Criaturas = require(comp.Criaturas)
local Falas = require(comp.Falas)
local Config = require(comp.Config)
local Remotos = RS:WaitForChild("Remotos")
local Pessoas = require(script.Parent.Pessoas)
local Monstros = require(script.Parent.Monstros)
local Dados = require(script.Parent.Dados)

local Arquivo = {}
local salas = {}

local function portaDe(n)
	return workspace.Mapa.Arquivo["Porta" .. string.format("%03d", n)]
end

local function sair(jogador, n)
	jogador:SetAttribute("Local", "recepcao")
	jogador:SetAttribute("Carregando", nil)
	Pessoas.fantasma(jogador, false)
	local p = portaDe(n)
	local frente = p.Position + p.CFrame.LookVector * 6
	Pessoas.levar(jogador, Vector3.new(frente.X, 0, frente.Z), Vector3.new(p.Position.X, 0, p.Position.Z))
end

local function ganharFicha(jogador, n)
	Dados.ficha(jogador, n)
	Remotos.Som:FireClient(jogador, "vitoria")
	Pessoas.avisar(jogador, "Ficha " .. string.format("%03d", n) .. " conquistada: " .. Criaturas.lista[n].nome .. "!", "bom")
end

local function montar(n)
	local s = salas[n]
	local tipo = Criaturas.lista[n].tipo
	local area = "ala" .. n
	local mundo = {
		lugar = "sala" .. n,
		grade = s.grade,
		aoPegar = function(jogador)
			jogador:SetAttribute("Vivo", false)
			task.delay(2.5, function()
				if jogador.Parent and jogador:GetAttribute("Local") == "sala" .. n then
					sair(jogador, n)
				end
			end)
		end,
	}
	if tipo == "imitador" then
		Monstros.dancar({
			mundo = mundo,
			area = area,
			centro = s.grade:achar("3")[1],
			rodadas = math.huge,
			aoAcertar = function(_, jogador)
				ganharFicha(jogador, n)
			end,
		})
		return
	end
	Monstros.criar(tipo, mundo, area, s.grade:achar(tostring(n))[1], 3)
	if tipo == "dona" then
		Monstros.espalharPatos(mundo, area, 9)
	end
end

local function entrar(jogador, n)
	if jogador:GetAttribute("Local") ~= "recepcao" or not Pessoas.perto(jogador, portaDe(n).Position, 16) then
		return
	end
	local s = salas[n]
	if #Pessoas.em("sala" .. n) == 0 then
		Monstros.limpar("sala" .. n)
		montar(n)
	end
	jogador:SetAttribute("Vivo", true)
	jogador:SetAttribute("Local", "sala" .. n)
	Pessoas.levar(jogador, s.entrada, s.entrada - Vector3.new(0, 0, 10))
	Pessoas.avisar(jogador, n == 3 and "Descubra quem dança errado e acuse!" or "Pegue a ficha no fundo da sala e volte!", "missao")
end

function Arquivo.iniciar()
	for n = 1, 3 do
		local grade = Grade.nova(Mapas["sala" .. n])
		local s = { grade = grade, entrada = grade:achar("O")[1] }
		salas[n] = s
		portaDe(n).Aviso.Triggered:Connect(function(jogador)
			entrar(jogador, n)
		end)
		local t = grade:achar("T")[1]
		if t then
			local ficha = Instance.new("Part")
			ficha.Name = "Ficha" .. n
			ficha.Size = Vector3.new(1.6, 2.2, 0.2)
			ficha.CFrame = CFrame.new(t + Vector3.new(0, 3.5, 0))
			ficha.Anchored = true
			ficha.CanCollide = false
			ficha.Color = Color3.fromRGB(255, 220, 90)
			ficha.Material = Enum.Material.Neon
			ficha.Parent = workspace
			local luz = Instance.new("PointLight")
			luz.Color = ficha.Color
			luz.Range = 14
			luz.Parent = ficha
			local a = Instance.new("ProximityPrompt")
			a.Name = "Aviso"
			a.ActionText = "Pegar ficha"
			a.ObjectText = Criaturas.lista[n].nome
			a.HoldDuration = 1
			a.RequiresLineOfSight = false
			a.Parent = ficha
			a.Triggered:Connect(function(jogador)
				if jogador:GetAttribute("Local") == "sala" .. n and jogador:GetAttribute("Vivo") and Pessoas.perto(jogador, ficha.Position, 16) then
					jogador:SetAttribute("Carregando", true)
					Remotos.Som:FireClient(jogador, "pegar")
					Pessoas.avisar(jogador, "Agora volte para a saída!", "missao")
				end
			end)
		end
		workspace.Mapa["Sala" .. n].Volta.Aviso.Triggered:Connect(function(jogador)
			if jogador:GetAttribute("Local") ~= "sala" .. n or not jogador:GetAttribute("Vivo") then
				return
			end
			if jogador:GetAttribute("Carregando") then
				ganharFicha(jogador, n)
			end
			sair(jogador, n)
		end)
	end

	-- porta 000: abre só para quem achou todos os recados
	local p = workspace.Mapa.Arquivo.Porta000
	p.Aviso.Triggered:Connect(function(jogador)
		if not Pessoas.perto(jogador, p.Position, 16) then
			return
		end
		local tem = jogador:GetAttribute("Recados") or 0
		if tem < Config.TOTAL_RECADOS then
			Pessoas.avisar(jogador, string.format("Só abre com os recados dos prisioneiros antigos: %d de %d.", tem, Config.TOTAL_RECADOS))
			return
		end
		Pessoas.levar(jogador, Vector3.new(p.Position.X + 6, 0, 0), Vector3.new(p.Position.X + 20, 0, 0))
		Pessoas.avisar(jogador, "Você achou o fliperama secreto!", "bom")
	end)
	workspace.Mapa.Arquivo.PatoSupremo.Aviso.Triggered:Connect(function(jogador)
		Remotos.Som:FireAllClients("quac", workspace.Mapa.Arquivo.PatoSupremo)
		Pessoas.avisar(jogador, "O Pato Supremo aprova você.", "piada")
	end)
	local conversa = {}
	workspace.Mapa.Recepcao.Estagiario.Aviso.Triggered:Connect(function(jogador)
		conversa[jogador.UserId] = (conversa[jogador.UserId] or 0) % #Falas.estagiario + 1
		Pessoas.avisar(jogador, "Estagiário: " .. Falas.estagiario[conversa[jogador.UserId]], "piada")
	end)
end

-- Limpa a sala quando o último sai
function Arquivo.passo()
	for n = 1, 3 do
		if #Pessoas.em("sala" .. n) == 0 then
			Monstros.limpar("sala" .. n)
		end
	end
end

function Arquivo.voltar(jogador)
	local n = tonumber(string.match(jogador:GetAttribute("Local") or "", "^sala(%d)$"))
	if n then
		sair(jogador, n)
	end
end

return Arquivo
