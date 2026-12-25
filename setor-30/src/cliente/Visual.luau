-- Desenha e anima os monstros, a lanterna, as luzes piscando e o clima de terror.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local comp = RS:WaitForChild("Compartilhado")
local Bonecos = require(comp.Bonecos)
local Sons = require(comp.Sons)
local Placa = RS:WaitForChild("Situacao")

local Visual = {}
local eu = Players.LocalPlayer
local vistos = {} -- ponto do servidor -> boneco
local lanternas = {}

local function etiqueta(raiz, rig, nome)
	local b = Instance.new("BillboardGui")
	b.Name = "Etiqueta"
	b.Size = UDim2.fromScale(6, 1)
	b.StudsOffsetWorldSpace = Vector3.new(0, 8.4, 0)
	b.MaxDistance = 70
	b.Adornee = raiz
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.4
	t.Text = nome
	t.Parent = b
	b.Parent = rig.modelo
end

local function apareceu(raiz)
	local tipo = raiz:GetAttribute("Tipo")
	if not tipo or vistos[raiz] then
		return
	end
	local rig = Bonecos.criar(tipo, raiz:GetAttribute("Pele"))
	rig.modelo.Parent = workspace.CurrentCamera
	vistos[raiz] = { rig = rig, tipo = tipo, cf = raiz.CFrame, tempo = 0 }
	if raiz:GetAttribute("Nome") then
		etiqueta(raiz, rig, raiz:GetAttribute("Nome"))
	end
	raiz:GetAttributeChangedSignal("Nome"):Connect(function()
		if vistos[raiz] and not rig.modelo:FindFirstChild("Etiqueta") then
			etiqueta(raiz, rig, raiz:GetAttribute("Nome"))
		end
	end)
end

local function sumiu(raiz)
	local v = vistos[raiz]
	if v then
		v.rig.modelo:Destroy()
		vistos[raiz] = nil
	end
end

local function animar(dt)
	local agora = workspace:GetServerTimeNow()
	local cam = workspace.CurrentCamera
	for raiz, v in vistos do
		if not raiz.Parent then
			sumiu(raiz)
			continue
		end
		-- segue o ponto do servidor suavemente; longe demais, vai direto
		local destino = raiz.CFrame
		if (destino.Position - v.cf.Position).Magnitude > 20 then
			v.cf = destino
		else
			v.cf = v.cf:Lerp(destino, 1 - math.exp(-14 * dt))
		end
		if (v.cf.Position - cam.CFrame.Position).Magnitude > 220 then
			continue
		end
		local estado = raiz:GetAttribute("Estado")
		if estado ~= v.estado or raiz:GetAttribute("Pose") ~= v.pose then
			if (raiz:GetAttribute("Pose") or 0) > 0 and raiz:GetAttribute("Pose") ~= v.pose then
				Sons.tocar("pose", raiz)
			end
			v.estado, v.pose = estado, raiz:GetAttribute("Pose")
		end
		Bonecos.posar(v.rig, v.cf, Bonecos.animar(v.tipo, estado, agora % 1000, {
			pose = v.pose,
			errado = raiz:GetAttribute("Errado"),
			rodada = raiz:GetAttribute("Rodada"),
		}))
	end
end

-- Cada um vê a própria lanterna saindo da câmera e a dos amigos saindo da cabeça
local function lanterna(jogador)
	local l = lanternas[jogador]
	local meu = jogador == eu
	local cabeca = jogador.Character and jogador.Character:FindFirstChild("Head")
	if not l or not l.Parent then
		l = Instance.new("SpotLight")
		l.Name = "Lanterna"
		l.Angle = 62
		l.Range = 60
		l.Brightness = 2.2
		l.Color = Color3.fromRGB(255, 244, 220)
		l.Shadows = true
		lanternas[jogador] = l
	end
	if meu then
		if not Visual.suporte or not Visual.suporte.Parent then
			local p = Instance.new("Part")
			p.Name = "SuporteLanterna"
			p.Size = Vector3.new(0.2, 0.2, 0.2)
			p.Transparency = 1
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Parent = workspace.CurrentCamera
			Visual.suporte = p
		end
		l.Parent = Visual.suporte
	elseif cabeca then
		l.Parent = cabeca
	end
	local lugar = jogador:GetAttribute("Local")
	l.Enabled = lugar ~= "recepcao" and jogador:GetAttribute("Vivo") ~= false and not jogador:GetAttribute("LuzApagada")
end

local luzes = {}
local function juntarLuzes()
	for _, x in workspace:WaitForChild("Mapa"):GetDescendants() do
		if x.Name == "Luminaria" then
			table.insert(luzes, { parte = x, luz = x:WaitForChild("Luz"), brilho = x:WaitForChild("Luz").Brightness, cor = x.Color, ruim = #luzes % 3 == 0, fase = #luzes * 1.7, lab = x.Parent.Name == "Laboratorio" })
		end
	end
end

local function piscar(t)
	local apagao = Placa:GetAttribute("Apagao") == true
	for _, l in luzes do
		local x = 1
		if l.lab and apagao then
			-- no apagão só sobra um piscar vermelho aqui e ali
			x = l.ruim and math.sin(t * 2 + l.fase) > 0.75 and 0.5 or 0
		elseif l.ruim then
			x = math.noise(t * 6, l.fase) > 0.28 and 0.15 or 1
		end
		if x ~= l.antes then
			l.antes = x
			l.luz.Brightness = l.brilho * x
			l.luz.Enabled = x > 0
			l.parte.Color = l.cor:Lerp(Color3.new(0.05, 0.05, 0.05), 1 - x)
			l.parte.Material = x > 0 and Enum.Material.Neon or Enum.Material.Metal
		end
	end
end

-- A cafeteria é quentinha; o resto do Setor 30 é frio e escuro
local quente = nil
local function clima()
	local p = workspace.CurrentCamera.CFrame.Position
	local agora = math.abs(p.X) < 40.5 and math.abs(p.Z) < 31
	if agora == quente then
		return
	end
	quente = agora
	local info = TweenInfo.new(1.2)
	TweenService:Create(Lighting, info, { Ambient = agora and Color3.fromRGB(104, 82, 64) or Color3.fromRGB(33, 33, 41) }):Play()
	local nevoa = Lighting:FindFirstChild("Nevoa")
	if nevoa then
		TweenService:Create(nevoa, info, { Density = agora and 0.1 or 0.38 }):Play()
	end
end

-- Quanto mais perto o monstro, mais a tela perde a cor e o coração bate
local batida = 0
local function medo(dt)
	local cam = workspace.CurrentCamera
	local perto = 1000
	for raiz, v in vistos do
		if raiz:GetAttribute("Estado") ~= "danca" and eu:GetAttribute("Vivo") ~= false then
			perto = math.min(perto, (v.cf.Position - cam.CFrame.Position).Magnitude)
		end
	end
	local m = math.clamp(1 - (perto - 8) / 40, 0, 1)
	local cor = Lighting:FindFirstChild("Cor")
	if cor then
		cor.Saturation = -0.15 - m * 0.55
		cor.Contrast = 0.12 + m * 0.2
	end
	batida -= dt
	if m > 0.05 and batida <= 0 then
		batida = 1.1 - m * 0.7
		local s = Sons.tocar("coracao")
		if s then
			s.Volume = 0.3 + m
		end
	end
end

function Visual.iniciar()
	juntarLuzes()
	local pasta = workspace:WaitForChild("Monstros")
	pasta.ChildAdded:Connect(function(x)
		-- os atributos chegam junto com a peça, mas a etiqueta pode vir depois
		apareceu(x)
	end)
	pasta.ChildRemoved:Connect(sumiu)
	for _, x in pasta:GetChildren() do
		apareceu(x)
	end
	Players.PlayerRemoving:Connect(function(j)
		if lanternas[j] then
			lanternas[j]:Destroy()
			lanternas[j] = nil
		end
	end)

	-- o Estagiário atrás do balcão
	local balcao = workspace.Mapa:WaitForChild("Recepcao"):WaitForChild("Estagiario")
	local est = Bonecos.criar("estagiario")
	est.modelo.Parent = workspace

	Sons.tocar("ambiente")
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		animar(dt)
		for _, j in Players:GetPlayers() do
			lanterna(j)
		end
		if Visual.suporte then
			local c = workspace.CurrentCamera.CFrame
			Visual.suporte.CFrame = c * CFrame.new(0.6, -0.5, 0)
		end
		piscar(t)
		medo(dt)
		clima()
		Bonecos.posar(est, balcao.CFrame * CFrame.new(0, -2.5, 0), Bonecos.animar("estagiario", "calmo", t, {}))
	end)
end

return Visual
