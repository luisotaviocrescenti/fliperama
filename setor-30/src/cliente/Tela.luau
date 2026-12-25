-- Tudo o que aparece por cima do jogo: objetivo, moedas, avisos, sustos e fim.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local comp = RS:WaitForChild("Compartilhado")
local Bonecos = require(comp.Bonecos)
local Sons = require(comp.Sons)
local Tempo = require(comp.Tempo)
local Criaturas = require(comp.Criaturas)
local Config = require(comp.Config)
local Remotos = RS:WaitForChild("Remotos")
local Placa = RS:WaitForChild("Situacao")

local Tela = {}
local eu = Players.LocalPlayer
local C = Color3.fromRGB
local gui
local ui = {}

local CORES = {
	info = C(235, 235, 225),
	bom = C(110, 240, 150),
	perigo = C(255, 90, 70),
	piada = C(255, 210, 110),
	missao = C(255, 160, 70),
	recado = C(240, 226, 180),
}

local function novo(classe, pai, dados)
	local x = Instance.new(classe)
	for k, v in dados do
		x[k] = v
	end
	x.Parent = pai
	return x
end

local function texto(pai, nome, pos, tam, dados)
	local t = novo("TextLabel", pai, {
		Name = nome,
		Position = pos,
		Size = tam,
		BackgroundTransparency = 1,
		TextColor3 = CORES.info,
		TextStrokeTransparency = 0.5,
		TextScaled = true,
		TextWrapped = true,
		Font = Enum.Font.GothamBold,
		Text = "",
	})
	for k, v in dados or {} do
		t[k] = v
	end
	return t
end

local function arredondar(x, r)
	novo("UICorner", x, { CornerRadius = UDim.new(0, r or 8) })
end

local function montar()
	gui = novo("ScreenGui", eu:WaitForChild("PlayerGui"), { Name = "Setor30", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5 })

	-- painel do objetivo, no alto e no meio
	ui.missao = novo("Frame", gui, {
		Name = "Missao",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 50),
		Size = UDim2.new(0.42, 0, 0, 58),
		BackgroundColor3 = C(14, 14, 16),
		BackgroundTransparency = 0.35,
		Visible = false,
	})
	novo("UISizeConstraint", ui.missao, { MaxSize = Vector2.new(520, 58), MinSize = Vector2.new(250, 58) })
	arredondar(ui.missao)
	ui.objetivo = texto(ui.missao, "Objetivo", UDim2.fromScale(0.04, 0.08), UDim2.fromScale(0.92, 0.46))
	ui.detalhe = texto(ui.missao, "Detalhe", UDim2.fromScale(0.04, 0.56), UDim2.fromScale(0.92, 0.34), { TextColor3 = CORES.missao, Font = Enum.Font.Gotham })

	ui.itens = texto(gui, "Itens", UDim2.new(0, 16, 1, -52), UDim2.new(0, 330, 0, 24), { TextXAlignment = Enum.TextXAlignment.Left, Visible = false })
	ui.folego = novo("Frame", gui, { Name = "Folego", Position = UDim2.new(0, 16, 1, -22), Size = UDim2.new(0, 200, 0, 8), BackgroundColor3 = C(40, 40, 44), BorderSizePixel = 0, Visible = false })
	ui.barra = novo("Frame", ui.folego, { Name = "Barra", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(110, 220, 255), BorderSizePixel = 0 })

	ui.aviso = texto(gui, "Aviso", UDim2.new(0.5, 0, 0.7, 0), UDim2.new(0.7, 0, 0, 46), { AnchorPoint = Vector2.new(0.5, 0.5), Font = Enum.Font.SpecialElite, TextTransparency = 1, TextStrokeTransparency = 1 })
	novo("UISizeConstraint", ui.aviso, { MaxSize = Vector2.new(760, 46) })

	-- mira pequena
	ui.mira = novo("Frame", gui, { Name = "Mira", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 0.4, BorderSizePixel = 0, Visible = false })
	arredondar(ui.mira, 2)

	-- cartaz do começo do dia
	ui.dia = novo("Frame", gui, { Name = "Dia", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 5 })
	ui.diaNumero = texto(ui.dia, "Numero", UDim2.fromScale(0.1, 0.32), UDim2.fromScale(0.8, 0.16), { Font = Enum.Font.SpecialElite, TextColor3 = C(255, 120, 40), ZIndex = 6 })
	ui.diaTitulo = texto(ui.dia, "Titulo", UDim2.fromScale(0.1, 0.49), UDim2.fromScale(0.8, 0.08), { Font = Enum.Font.SpecialElite, ZIndex = 6 })
	ui.diaDica = texto(ui.dia, "Dica", UDim2.fromScale(0.1, 0.6), UDim2.fromScale(0.8, 0.05), { Font = Enum.Font.Gotham, ZIndex = 6 })

	-- susto: a cara do monstro na tela inteira
	ui.susto = novo("Frame", gui, { Name = "Susto", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(0, 0, 0), Visible = false, ZIndex = 20 })
	ui.sustoVista = novo("ViewportFrame", ui.susto, { Name = "Vista", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.1, 1.1), BackgroundTransparency = 1, Ambient = C(90, 60, 60), LightColor = C(255, 230, 210), LightDirection = Vector3.new(0.3, -0.4, 1), ZIndex = 21 })
	ui.sustoFrase = texto(ui.susto, "Frase", UDim2.fromScale(0.1, 0.82), UDim2.fromScale(0.8, 0.09), { Font = Enum.Font.SpecialElite, ZIndex = 22 })

	-- resultado
	ui.fim = novo("Frame", gui, { Name = "Fim", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.6, 0.42), BackgroundColor3 = C(14, 14, 16), BackgroundTransparency = 0.1, Visible = false, ZIndex = 10 })
	novo("UISizeConstraint", ui.fim, { MaxSize = Vector2.new(560, 300) })
	arredondar(ui.fim, 14)
	ui.fimTitulo = texto(ui.fim, "Titulo", UDim2.fromScale(0.05, 0.08), UDim2.fromScale(0.9, 0.3), { Font = Enum.Font.SpecialElite, ZIndex = 11 })
	ui.fimTexto = texto(ui.fim, "Texto", UDim2.fromScale(0.08, 0.42), UDim2.fromScale(0.84, 0.26), { Font = Enum.Font.Gotham, ZIndex = 11 })
	ui.fimBotao = novo("TextButton", ui.fim, { Name = "Fechar", Position = UDim2.fromScale(0.3, 0.75), Size = UDim2.fromScale(0.4, 0.17), BackgroundColor3 = C(226, 104, 28), Text = "Continuar", TextColor3 = C(255, 255, 255), TextScaled = true, Font = Enum.Font.GothamBold, ZIndex = 11 })
	arredondar(ui.fimBotao)
	ui.fimBotao.Activated:Connect(function()
		ui.fim.Visible = false
	end)

	-- coleção de fichas, na recepção
	ui.colecao = texto(gui, "Colecao", UDim2.new(0, 16, 1, -40), UDim2.new(0, 420, 0, 22), { TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham })
	ui.sair = novo("TextButton", gui, { Name = "Sair", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 60), Size = UDim2.fromOffset(110, 30), BackgroundColor3 = C(60, 30, 30), BackgroundTransparency = 0.3, Text = "Desistir", TextColor3 = CORES.info, TextSize = 16, Font = Enum.Font.GothamBold, Visible = false, Modal = false })
	arredondar(ui.sair)
	local certeza = 0
	ui.sair.Activated:Connect(function()
		if os.clock() - certeza < 3 then
			ui.sair.Text = "Desistir"
			Remotos.Acao:FireServer("sair")
		else
			certeza = os.clock()
			ui.sair.Text = "Tem certeza?"
			task.delay(3, function()
				ui.sair.Text = "Desistir"
			end)
		end
	end)
end

local vezAviso = 0
function Tela.avisar(frase, tipo)
	vezAviso += 1
	local minha = vezAviso
	ui.aviso.Text = frase
	ui.aviso.TextColor3 = CORES[tipo] or CORES.info
	ui.aviso.TextTransparency = 0
	ui.aviso.TextStrokeTransparency = 0.4
	task.delay(math.max(3, #frase * 0.075), function()
		if minha == vezAviso then
			TweenService:Create(ui.aviso, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

function Tela.dia(n, titulo, dica)
	ui.diaNumero.Text = "DIA " .. n
	ui.diaTitulo.Text = titulo
	ui.diaDica.Text = dica
	ui.dia.Visible = true
	ui.dia.BackgroundTransparency = 0
	for _, t in { ui.diaNumero, ui.diaTitulo, ui.diaDica } do
		t.TextTransparency = 0
	end
	Sons.tocar("coracao")
	task.delay(2.6, function()
		local info = TweenInfo.new(0.8)
		TweenService:Create(ui.dia, info, { BackgroundTransparency = 1 }):Play()
		for _, t in { ui.diaNumero, ui.diaTitulo, ui.diaDica } do
			TweenService:Create(t, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
		task.wait(0.9)
		ui.dia.Visible = false
	end)
end

function Tela.susto(tipo, frase, salvo)
	local rig = Bonecos.criar(tipo)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 50
	cam.Parent = ui.sustoVista
	ui.sustoVista.CurrentCamera = cam
	rig.modelo.Parent = ui.sustoVista
	ui.sustoFrase.Text = frase
	ui.sustoFrase.TextColor3 = salvo and CORES.bom or CORES.perigo
	ui.susto.Visible = true
	Sons.tocar("susto")
	local t0 = os.clock()
	local altura = tipo == "dona" and 8 or 6.3
	while os.clock() - t0 < 1.7 do
		local t = os.clock() - t0
		Bonecos.posar(rig, CFrame.new(), Bonecos.animar(tipo, "caca", t * 1.5, {}))
		-- a câmera chega perto do rosto tremendo
		local d = 7 - math.min(1, t * 5) * 4.2
		local s = 0.12 * math.max(0, 1 - t / 1.7)
		cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(t * 70) * s, altura + math.cos(t * 83) * s, -d), Vector3.new(0, altura, 0))
		RunService.RenderStepped:Wait()
	end
	ui.susto.Visible = false
	rig.modelo:Destroy()
	cam:Destroy()
end

function Tela.fim(venceu, detalhe, noPlacar)
	ui.fimTitulo.Text = venceu and "VOCÊ ESCAPOU!" or "FIM DO CONTRATO"
	ui.fimTitulo.TextColor3 = venceu and CORES.bom or CORES.perigo
	if venceu then
		ui.fimTexto.Text = "Seu tempo: " .. detalhe .. (noPlacar and "\nVeja o placar na recepção!" or "\nEntre desde o dia 1 para valer no placar.")
	else
		ui.fimTexto.Text = "O Setor 30 venceu no " .. detalhe .. ".\nO Estagiário já arrumou sua cama de novo."
	end
	ui.fim.Visible = true
	Sons.tocar(venceu and "vitoria" or "susto")
end

function Tela.folego(x)
	ui.barra.Size = UDim2.fromScale(math.clamp(x, 0, 1), 1)
	ui.barra.BackgroundColor3 = x < 0.25 and CORES.perigo or C(110, 220, 255)
end

local function atualizar()
	local lugar = eu:GetAttribute("Local")
	local partida = lugar == "partida"
	local vivo = eu:GetAttribute("Vivo") ~= false
	ui.missao.Visible = partida
	ui.itens.Visible = partida
	ui.folego.Visible = partida or lugar ~= "recepcao"
	ui.mira.Visible = lugar ~= "recepcao"
	ui.sair.Visible = lugar ~= "recepcao"
	ui.colecao.Visible = lugar == "recepcao"
	if partida then
		local total = Placa:GetAttribute("Total") or 0
		ui.objetivo.Text = vivo and (Placa:GetAttribute("Objetivo") or "") or "Você é um fantasma! Assuste para ajudar."
		local conta = Placa:GetAttribute("Fase") == "missao" and total > 0 and string.format("%d/%d   ", Placa:GetAttribute("Feito") or 0, total) or ""
		local t = math.max(0, workspace:GetServerTimeNow() - (Placa:GetAttribute("Inicio") or 0))
		ui.detalhe.Text = string.format("%sDia %d   Tempo %s   Chances %d", conta, Placa:GetAttribute("Dia") or 0, string.sub(Tempo.texto(t), 1, 5), Placa:GetAttribute("Chances") or 0)
		ui.itens.Text = string.format("Moedas %d   Patos %d%s%s", eu:GetAttribute("Moedas") or 0, eu:GetAttribute("Patos") or 0, eu:GetAttribute("Colete") and "   Colete" or "", eu:GetAttribute("Cafe") and "   Café" or "")
	else
		local fichas = eu:GetAttribute("Fichas") or ""
		local n = fichas == "" and 0 or #string.split(fichas, ",")
		local prontas = 0
		for _, f in Criaturas.lista do
			if f.tipo then
				prontas += 1
			end
		end
		local melhor = eu:GetAttribute("Recorde") or 0
		ui.colecao.Text = string.format("Fichas %d/%d   Recados %d/%d%s", n, prontas, eu:GetAttribute("Recados") or 0, Config.TOTAL_RECADOS, melhor > 0 and "   Recorde " .. Tempo.texto(melhor) or "")
	end
end

function Tela.iniciar()
	montar()
	Remotos.Aviso.OnClientEvent:Connect(Tela.avisar)
	Remotos.Dia.OnClientEvent:Connect(Tela.dia)
	Remotos.Susto.OnClientEvent:Connect(Tela.susto)
	Remotos.Fim.OnClientEvent:Connect(Tela.fim)
	Remotos.Som.OnClientEvent:Connect(function(nome, lugar)
		Sons.tocar(nome, lugar)
	end)
	task.spawn(function()
		while true do
			atualizar()
			task.wait(0.2)
		end
	end)
end

return Tela
