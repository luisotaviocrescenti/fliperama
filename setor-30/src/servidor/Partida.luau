-- Modo Sobreviver: elevador, dias, missões, noite e a grande fuga.
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local comp = RS:WaitForChild("Compartilhado")
local Config = require(comp.Config)
local Mapas = require(comp.Mapas)
local Grade = require(comp.Grade)
local Falas = require(comp.Falas)
local Tempo = require(comp.Tempo)
local Remotos = RS:WaitForChild("Remotos")
local Placa = RS:WaitForChild("Situacao") -- atributos que a tela dos jogadores lê
local Pessoas = require(script.Parent.Pessoas)
local Monstros = require(script.Parent.Monstros)
local Dados = require(script.Parent.Dados)
local Placar = require(script.Parent.Placar)

local Partida = {}

local capitulo = 1
local cap = Config.CAPITULOS[capitulo]
local grade = Grade.nova(Mapas[cap.mapa])
local objetos
local inicio = 0
local desdeOInicio = {} -- só quem jogou desde o dia 1 entra no placar
local feito, total = 0, 0
local missaoPronta = false

local AREA_DA_LETRA = { a = "ala1", b = "ala2", c = "ala3", x = "fuga" }
local AREA_DO_MONSTRO = { estatua = "ala1", dona = "ala2", imitador = "ala3" }
local MARCA = { estatua = "1", dona = "2", imitador = "3" }

local function mapa()
	return workspace.Mapa.Laboratorio
end

local mundo = {
	lugar = "partida",
	grade = grade,
	aoPegar = function(jogador)
		Partida.cair(jogador)
	end,
}

function Partida.cair(jogador)
	if jogador:GetAttribute("Local") ~= "partida" or not jogador:GetAttribute("Vivo") then
		return
	end
	Pessoas.fantasma(jogador, true)
	Pessoas.avisarTodos("partida", jogador.DisplayName .. " virou fantasma!", "perigo")
end

local fechadas = {}
local function mexerPorta(letra, abrir)
	local p = mapa()["Porta_" .. letra]
	fechadas[p] = fechadas[p] or p.CFrame
	local destino = abrir and fechadas[p] * CFrame.new(0, Mapas.ALTURA - 0.4, 0) or fechadas[p]
	p.CanCollide = not abrir
	TweenService:Create(p, TweenInfo.new(abrir and 1.2 or 0.2), { CFrame = destino }):Play()
	if abrir then
		Remotos.Som:FireAllClients("porta", p)
	end
end

local function camas(ligar)
	for i = 1, 4 do
		mapa()["Cama" .. i].Aviso.Enabled = ligar
	end
end

local CORES = {
	fusivel = { Color3.fromRGB(255, 150, 40), "Trocar fusível" },
	amostra = { Color3.fromRGB(90, 255, 160), "Pegar amostra" },
	cartao = { Color3.fromRGB(90, 170, 255), "Pegar cartão" },
	alavanca = { Color3.fromRGB(255, 70, 60), "Puxar alavanca" },
	recado = { Color3.fromRGB(240, 230, 190), "Ler recado" },
}

local function criarObjeto(tipo, pos, segurar, aoUsar)
	local info = CORES[tipo]
	local p = Instance.new("Part")
	p.Name = tipo
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Material = Enum.Material.Neon
	p.Color = info[1]
	p.Size = tipo == "recado" and Vector3.new(1.2, 0.1, 1.6) or tipo == "cartao" and Vector3.new(1.6, 1, 0.15) or Vector3.new(0.8, 1.8, 0.8)
	p.CFrame = CFrame.new(pos + Vector3.new(0, tipo == "recado" and 0.15 or 3.2, 0))
	p.Parent = objetos
	if tipo ~= "recado" then
		local base = Instance.new("Part")
		base.Name = "Base"
		base.Anchored = true
		base.CanCollide = false
		base.CanQuery = false
		base.Material = Enum.Material.Metal
		base.Color = Color3.fromRGB(54, 56, 62)
		base.Size = Vector3.new(1.8, 2.2, 1.8)
		base.CFrame = CFrame.new(pos + Vector3.new(0, 1.1, 0))
		base.Parent = objetos
	end
	local luz = Instance.new("PointLight")
	luz.Color = info[1]
	luz.Range = tipo == "recado" and 5 or 13
	luz.Brightness = 1.2
	luz.Parent = p
	local a = Instance.new("ProximityPrompt")
	a.Name = "Aviso"
	a.ActionText = info[2]
	a.HoldDuration = segurar
	a.MaxActivationDistance = 8
	a.RequiresLineOfSight = false
	a.Parent = p
	a.Triggered:Connect(function(jogador)
		if jogador:GetAttribute("Local") == "partida" and jogador:GetAttribute("Vivo") and Pessoas.perto(jogador, pos, 15) then
			aoUsar(jogador, p, a)
		end
	end)
	return p
end

local function situacao(fase, objetivo)
	Placa:SetAttribute("Fase", fase)
	Placa:SetAttribute("Objetivo", objetivo)
	Placa:SetAttribute("Feito", feito)
	Placa:SetAttribute("Total", total)
end

local function terminarMissao(dia)
	missaoPronta = true
	Remotos.Som:FireAllClients("vitoria")
	if dia.fuga then
		mexerPorta("x", true)
		situacao("fuga", "CORRA para o elevador ao sul!")
		Pessoas.avisarTodos("partida", "O portão abriu! CORRA!", "perigo")
		return
	end
	camas(true)
	situacao("voltar", "Volte ao dormitório e durma")
	Pessoas.avisarTodos("partida", Falas.missaoFeita[math.random(#Falas.missaoFeita)], "bom")
end

local function progresso(dia, jogador)
	feito += 1
	Pessoas.ganhar(jogador, 5)
	Remotos.Som:FireAllClients("pegar")
	situacao("missao", dia.objetivo)
	if feito >= total and not missaoPronta then
		terminarMissao(dia)
	end
end

local function limparDia()
	Monstros.limpar("partida")
	objetos:ClearAllChildren()
	camas(false)
	for letra in AREA_DA_LETRA do
		mexerPorta(letra, false)
	end
end

local function montarDia(n, dia)
	limparDia()
	feito, total, missaoPronta = 0, 0, false
	Placa:SetAttribute("Dia", (capitulo - 1) * 5 + n)
	Placa:SetAttribute("Apagao", dia.apagao == true)

	if dia.danca then
		total = dia.danca
		Monstros.dancar({
			mundo = mundo,
			area = "ala3",
			centro = grade:achar("3")[1],
			rodadas = dia.danca,
			aoAcertar = function(_, jogador)
				progresso(dia, jogador)
			end,
		})
	else
		for _, letra in dia.pontos do
			for _, pos in grade:achar(letra) do
				total += 1
				criarObjeto(dia.objeto, pos, 1, function(jogador, p, a)
					if not a.Enabled then
						return
					end
					a.Enabled = false
					p.Color = Color3.fromRGB(60, 60, 60)
					p.Material = Enum.Material.Metal
					p.PointLight.Enabled = false
					progresso(dia, jogador)
				end)
			end
		end
	end
	for i, pos in grade:achar("n") do
		criarObjeto("recado", pos, 0, function(jogador)
			Dados.recado(jogador, i)
			Remotos.Som:FireClient(jogador, "aviso")
			Pessoas.avisar(jogador, Falas.recados[i], "recado")
		end)
	end
	for _, tipo in dia.monstros do
		Monstros.criar(tipo, mundo, AREA_DO_MONSTRO[tipo], grade:achar(MARCA[tipo])[1], 5)
		if tipo == "dona" then
			Monstros.espalharPatos(mundo, "ala2", 16)
		end
	end

	-- todos acordam vivos no dormitório
	local chegada = grade:achar("O")[1]
	for i, j in Pessoas.em("partida") do
		Pessoas.fantasma(j, false)
		j:SetAttribute("Dormindo", false)
		Pessoas.uniforme(j)
		Pessoas.levar(j, chegada + Vector3.new((i - 2.5) * 4, 0, 0), chegada - Vector3.new(0, 0, 40))
		Remotos.Dia:FireClient(j, (capitulo - 1) * 5 + n, dia.titulo, dia.dica)
	end
	situacao("missao", dia.objetivo)
	task.wait(3)
	Pessoas.avisarTodos("partida", "Estagiário: " .. (Falas.manha[n] or Falas.manha[1]), "piada")
	for _, letra in dia.portas do
		mexerPorta(letra, true)
	end
end

local function tirar(jogador)
	desdeOInicio[jogador] = nil
	jogador:SetAttribute("Local", "recepcao")
	jogador:SetAttribute("Vivo", true)
	Pessoas.zerar(jogador)
	task.spawn(function()
		-- volta com a roupa normal, no ponto de chegada
		pcall(function()
			jogador:LoadCharacterAsync()
		end)
	end)
end

function Partida.sair(jogador)
	if jogador:GetAttribute("Local") == "partida" then
		tirar(jogador)
	end
end

function Partida.dormir(jogador, cama)
	if missaoPronta and jogador:GetAttribute("Local") == "partida" and jogador:GetAttribute("Vivo") and Pessoas.perto(jogador, cama.Position, 16) then
		jogador:SetAttribute("Dormindo", true)
		Pessoas.avisar(jogador, "Zzz... esperando os outros dormirem.")
	end
end

local function escapou(jogador, tempo)
	if desdeOInicio[jogador] then
		Dados.terminou(jogador, capitulo, tempo)
		Placar.registrar(jogador, capitulo, tempo)
	end
	Remotos.Fim:FireClient(jogador, true, Tempo.texto(tempo), desdeOInicio[jogador] == true)
	Pessoas.avisarTodos("partida", jogador.DisplayName .. " escapou em " .. Tempo.texto(tempo) .. "!", "bom")
	tirar(jogador)
end

local function pertoDeCama(jogador)
	for i = 1, 4 do
		if Pessoas.perto(jogador, mapa()["Cama" .. i].Position, 16) then
			return true
		end
	end
	return false
end

-- Devolve "ok", "derrota" ou "vazio"
local function jogarDia(n, dia)
	montarDia(n, dia)
	local saida = grade:achar("E")[1]
	local alguemEscapou = false
	local perseguidor = false
	while true do
		task.wait(0.1)
		if #Pessoas.em("partida") == 0 then
			return alguemEscapou and "ok" or "vazio"
		end
		local vivos = Pessoas.em("partida", true)
		if #vivos == 0 then
			if alguemEscapou then
				return "ok"
			end
			task.wait(3)
			return "derrota"
		end
		if missaoPronta and dia.fuga then
			for _, j in vivos do
				local r = Pessoas.raiz(j)
				-- quem entra no corredor da fuga descobre que não está sozinho
				local portao = grade:achar("x")[1]
				if r and not perseguidor and r.Position.Z > portao.Z + 15 then
					perseguidor = true
					Monstros.criar("imitador", mundo, "fuga", portao + Vector3.new(0, 0, 10), 1)
					Pessoas.avisarTodos("partida", "Ele está atrás de você!", "perigo")
				end
				if r and math.abs(r.Position.X - saida.X) < 5 and math.abs(r.Position.Z - saida.Z) < 5 then
					alguemEscapou = true
					escapou(j, workspace:GetServerTimeNow() - inicio)
				end
			end
		elseif missaoPronta then
			local todos = true
			for _, j in vivos do
				-- levantou da cama: acordou
				if j:GetAttribute("Dormindo") and not pertoDeCama(j) then
					j:SetAttribute("Dormindo", false)
				end
				todos = todos and j:GetAttribute("Dormindo") == true
			end
			if todos then
				for _, j in Pessoas.em("partida") do
					Pessoas.ganhar(j, Config.PREMIO_DIA)
					j:SetAttribute("Cafe", false)
				end
				Pessoas.avisarTodos("partida", "Dia vencido! +" .. Config.PREMIO_DIA .. " moedas", "bom")
				return "ok"
			end
		end
	end
end

local function noElevador()
	local lista = {}
	local e = workspace.Mapa.Recepcao.Elevador
	for _, j in Pessoas.em("recepcao") do
		local r = Pessoas.raiz(j)
		if r and #lista < Config.MAX_JOGADORES then
			local d = r.Position - e.Position
			if math.abs(d.X) < e.Size.X / 2 and math.abs(d.Z) < e.Size.Z / 2 then
				table.insert(lista, j)
			end
		end
	end
	return lista
end

local function embarcar(lista, comecando)
	for _, j in lista do
		if #Pessoas.em("partida") < Config.MAX_JOGADORES then
			Pessoas.zerar(j)
			j:SetAttribute("Local", "partida")
			j:SetAttribute("Vivo", true)
			if comecando then
				desdeOInicio[j] = true
			end
		end
	end
end

local function letreiro(texto)
	workspace.Mapa.Recepcao.TituloElevador.Tela.Situacao.Text = texto
end

local function partidaInteira()
	desdeOInicio = {}
	embarcar(noElevador(), true)
	if #Pessoas.em("partida") == 0 then
		return
	end
	inicio = workspace:GetServerTimeNow()
	local chances = Config.CHANCES
	Placa:SetAttribute("Inicio", inicio)
	Placa:SetAttribute("Chances", chances)
	local n = 1
	while n <= #cap.dias do
		letreiro("Partida no dia " .. n .. ". Espere aqui para entrar no próximo!")
		local r = jogarDia(n, cap.dias[n])
		if r == "vazio" then
			break
		elseif r == "derrota" then
			chances -= 1
			Placa:SetAttribute("Chances", math.max(chances, 0))
			if chances <= 0 then
				for _, j in Pessoas.em("partida") do
					Remotos.Fim:FireClient(j, false, "dia " .. n, false)
				end
				break
			end
			Pessoas.avisarTodos("partida", "Todos caíram! O dia recomeça.", "perigo")
			task.wait(2)
		else
			n += 1
			if n <= #cap.dias then
				embarcar(noElevador(), false)
				task.wait(2)
			end
		end
	end
	limparDia()
	for _, j in Pessoas.em("partida") do
		tirar(j)
	end
	Placa:SetAttribute("Apagao", false)
	situacao("espera", "")
end

function Partida.iniciar()
	objetos = Instance.new("Folder")
	objetos.Name = "Objetos"
	objetos.Parent = workspace
	Placa:SetAttribute("Dia", 0)
	Placa:SetAttribute("Apagao", false)
	Placa:SetAttribute("Inicio", 0)
	Placa:SetAttribute("Chances", Config.CHANCES)
	situacao("espera", "")
	for i = 1, 4 do
		local cama = mapa()["Cama" .. i]
		cama.Aviso.Triggered:Connect(function(jogador)
			Partida.dormir(jogador, cama)
		end)
	end
	for item in Config.PRECOS do
		local m = mapa()["Maquina_" .. item]
		m.Aviso.Triggered:Connect(function(jogador)
			if Pessoas.perto(jogador, m.Position, 16) then
				Pessoas.comprar(jogador, item)
			end
		end)
	end
	task.spawn(function()
		while true do
			letreiro("Suba no elevador para começar")
			local falta = Config.ESPERA_ELEVADOR
			while falta > 0 do
				task.wait(1)
				local n = #noElevador()
				if n == 0 then
					falta = Config.ESPERA_ELEVADOR
					letreiro("Suba no elevador para começar")
				else
					falta -= 1
					letreiro(string.format("%d de %d. Descendo em %d...", n, Config.MAX_JOGADORES, falta))
				end
			end
			local ok, erro = xpcall(partidaInteira, debug.traceback)
			if not ok then
				warn(erro)
				for _, j in Pessoas.em("partida") do
					tirar(j)
				end
				pcall(limparDia)
			end
		end
	end)
end

return Partida
