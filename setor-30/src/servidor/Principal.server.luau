-- Liga tudo: jogadores entrando e saindo, monstros, partida, arquivo e placar.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Remotos = RS:WaitForChild("Remotos")
local comp = RS:WaitForChild("Compartilhado")
local Mapas = require(comp.Mapas)
local Grade = require(comp.Grade)
local Config = require(comp.Config)

local pasta = script.Parent
local Pessoas = require(pasta.Pessoas)
local Monstros = require(pasta.Monstros)
local Partida = require(pasta.Partida)
local Arquivo = require(pasta.Arquivo)
local Placar = require(pasta.Placar)
local Dados = require(pasta.Dados)

Arquivo.iniciar()
Partida.iniciar()

local function nasceu(jogador, personagem)
	local h = personagem:WaitForChild("Humanoid")
	h.Died:Connect(function()
		Partida.cair(jogador)
		Arquivo.voltar(jogador)
	end)
	-- quem renasce no meio da partida volta como fantasma, no dormitório
	if jogador:GetAttribute("Local") == "partida" then
		task.wait(0.2)
		local o = Grade.nova(Mapas.laboratorio):achar("O")[1]
		Pessoas.levar(jogador, o)
		Pessoas.uniforme(jogador)
		if not jogador:GetAttribute("Vivo") then
			Pessoas.fantasma(jogador, true)
		end
	end
end

local function chegou(jogador)
	Pessoas.preparar(jogador)
	jogador.CharacterAdded:Connect(function(p)
		nasceu(jogador, p)
	end)
	if jogador.Character then
		task.spawn(nasceu, jogador, jogador.Character)
	end
	Dados.carregar(jogador)
end

Players.PlayerAdded:Connect(chegou)
for _, j in Players:GetPlayers() do
	task.spawn(chegou, j)
end
Players.PlayerRemoving:Connect(function(jogador)
	Pessoas.esquecer(jogador)
	Dados.sair(jogador)
end)
game:BindToClose(function()
	for _, j in Players:GetPlayers() do
		task.spawn(Dados.salvar, j)
	end
	task.wait(2)
end)

Remotos.Olhar.OnServerEvent:Connect(Pessoas.guardarOlhar)

Remotos.Acao.OnServerEvent:Connect(function(jogador, acao)
	local lugar = jogador:GetAttribute("Local")
	if acao == "buu" and lugar == "partida" and not jogador:GetAttribute("Vivo") then
		local r = Pessoas.raiz(jogador)
		if r and Pessoas.podeBuu(jogador) then
			Remotos.Som:FireAllClients("buu", r)
			Monstros.barulho(lugar, r.Position, Config.RUIDO.fantasma)
		end
	elseif acao == "pato" and jogador:GetAttribute("Vivo") and (jogador:GetAttribute("Patos") or 0) > 0 and lugar == "partida" then
		if Monstros.jogarPato(jogador, lugar) then
			jogador:SetAttribute("Patos", jogador:GetAttribute("Patos") - 1)
		end
	elseif acao == "sair" then
		Partida.sair(jogador)
		Arquivo.voltar(jogador)
	end
end)

-- monstros pensam 20 vezes por segundo
local sobra = 0
RunService.Heartbeat:Connect(function(dt)
	sobra += dt
	if sobra >= 0.05 then
		local passo = math.min(sobra, 0.2)
		sobra = 0
		Monstros.passo(passo)
	end
end)

task.spawn(function()
	while true do
		Arquivo.passo()
		task.wait(1)
	end
end)

task.spawn(function()
	while true do
		Placar.atualizar()
		for _, j in Players:GetPlayers() do
			Dados.salvar(j)
		end
		task.wait(60)
	end
end)
