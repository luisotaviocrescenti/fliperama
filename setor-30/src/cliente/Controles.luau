-- Correr, agachar, lanterna, pato e BUU. No celular aparecem botões na tela.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CAS = game:GetService("ContextActionService")
local comp = RS:WaitForChild("Compartilhado")
local Config = require(comp.Config)
local Remotos = RS:WaitForChild("Remotos")

local Controles = {}
local eu = Players.LocalPlayer
local correndo, quieto = false, false
local folego = Config.FOLEGO
local cansado = false

local function jogando()
	return eu:GetAttribute("Local") ~= "recepcao" and eu:GetAttribute("Local") ~= nil
end

local function ligar()
	local function botao(nome, titulo, pos, fazer, ...)
		CAS:BindAction(nome, fazer, true, ...)
		CAS:SetTitle(nome, titulo)
		CAS:SetPosition(nome, pos)
	end
	botao("Correr", "Correr", UDim2.new(1, -170, 1, -70), function(_, estado)
		correndo = estado == Enum.UserInputState.Begin
	end, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL2)
	-- um toque agacha, outro levanta
	botao("Quieto", "Agachar", UDim2.new(1, -170, 1, -130), function(_, estado)
		if estado == Enum.UserInputState.Begin then
			quieto = not quieto
			CAS:SetTitle("Quieto", quieto and "Levantar" or "Agachar")
		end
	end, Enum.KeyCode.C, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB)
	botao("Lanterna", "Luz", UDim2.new(1, -110, 1, -150), function(_, estado)
		if estado == Enum.UserInputState.Begin then
			eu:SetAttribute("LuzApagada", not eu:GetAttribute("LuzApagada"))
		end
	end, Enum.KeyCode.F, Enum.KeyCode.ButtonY)
	botao("Especial", "Pato", UDim2.new(1, -50, 1, -150), function(_, estado)
		if estado == Enum.UserInputState.Begin then
			Remotos.Acao:FireServer(eu:GetAttribute("Vivo") and "pato" or "buu")
		end
	end, Enum.KeyCode.G, Enum.KeyCode.ButtonR1)
end

local function desligar()
	for _, nome in { "Correr", "Quieto", "Lanterna", "Especial" } do
		CAS:UnbindAction(nome)
	end
	correndo, quieto = false, false
end

function Controles.iniciar(Tela)
	local ligado = false
	local function mudou()
		local j = jogando()
		eu.CameraMode = j and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
		if j and not ligado then
			ligado = true
			folego, cansado = Config.FOLEGO, false
			ligar()
			Tela.avisar("Shift corre, C agacha, F lanterna, G joga pato", "info")
		elseif not j and ligado then
			ligado = false
			desligar()
		end
	end
	eu:GetAttributeChangedSignal("Local"):Connect(mudou)
	mudou()
	eu:GetAttributeChangedSignal("Vivo"):Connect(function()
		if ligado then
			CAS:SetTitle("Especial", eu:GetAttribute("Vivo") and "Pato" or "BUU")
			if not eu:GetAttribute("Vivo") then
				Tela.avisar("Aperte G para fazer BUU", "piada")
			end
		end
	end)

	RunService.Heartbeat:Connect(function(dt)
		local p = eu.Character
		local h = p and p:FindFirstChildOfClass("Humanoid")
		if not h then
			return
		end
		local v = Config.VELOCIDADE
		local rapido = false
		if not ligado then
			h.WalkSpeed = 16
			h.CameraOffset = Vector3.new()
			return
		end
		if correndo and not cansado and h.MoveDirection.Magnitude > 0.1 then
			rapido = true
			folego -= dt
			if folego <= 0 then
				cansado = true
			end
		else
			folego = math.min(Config.FOLEGO, folego + dt * 1.1)
			if folego > Config.FOLEGO * 0.35 then
				cansado = false
			end
		end
		h.WalkSpeed = rapido and (eu:GetAttribute("Cafe") and v.cafe or v.correr) or quieto and v.quieto or v.andar
		h.CameraOffset = h.CameraOffset:Lerp(Vector3.new(0, quieto and not rapido and -1.6 or 0, 0), math.min(1, dt * 10))
		Tela.folego(folego / Config.FOLEGO)
	end)

	-- conta ao servidor para onde estamos olhando (o Estátua depende disso)
	task.spawn(function()
		while true do
			if ligado and workspace.CurrentCamera then
				Remotos.Olhar:FireServer(workspace.CurrentCamera.CFrame.LookVector)
			end
			task.wait(0.08)
		end
	end)
end

return Controles
