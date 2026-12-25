-- O que o servidor sabe de cada jogador: onde está, se está vivo e para onde olha.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local comp = RS:WaitForChild("Compartilhado")
local Config = require(comp.Config)
local Remotos = RS:WaitForChild("Remotos")

local Pessoas = {}
local olhares = {}
local ultimoBuu = {}

-- Local: "recepcao", "partida" ou "sala1", "sala2", "sala3"
function Pessoas.preparar(jogador)
	jogador:SetAttribute("Local", "recepcao")
	jogador:SetAttribute("Vivo", true)
	Pessoas.zerar(jogador)
end

function Pessoas.zerar(jogador)
	jogador:SetAttribute("Moedas", 0)
	jogador:SetAttribute("Patos", 0)
	jogador:SetAttribute("Colete", false)
	jogador:SetAttribute("Cafe", false)
	jogador:SetAttribute("Dormindo", false)
end

function Pessoas.raiz(jogador)
	local p = jogador.Character
	local h = p and p:FindFirstChildOfClass("Humanoid")
	if h and h.Health > 0 then
		return p:FindFirstChild("HumanoidRootPart")
	end
	return nil
end

function Pessoas.em(lugar, soVivos)
	local lista = {}
	for _, j in Players:GetPlayers() do
		if j:GetAttribute("Local") == lugar and (not soVivos or j:GetAttribute("Vivo")) then
			table.insert(lista, j)
		end
	end
	return lista
end

-- Quem um monstro pode perseguir
function Pessoas.alvos(lugar)
	local lista = {}
	for _, j in Pessoas.em(lugar, true) do
		local r = Pessoas.raiz(j)
		if r and not j:GetAttribute("Dormindo") then
			table.insert(lista, { jogador = j, raiz = r, pos = r.Position, olho = r.Position + Vector3.new(0, 1.5, 0), olhar = olhares[j] or r.CFrame.LookVector })
		end
	end
	return lista
end

function Pessoas.guardarOlhar(jogador, v)
	if typeof(v) == "Vector3" and v.Magnitude > 0.5 and v.Magnitude < 2 then
		olhares[jogador] = v.Unit
	end
end

function Pessoas.olhar(jogador)
	return olhares[jogador]
end

function Pessoas.podeBuu(jogador)
	local agora = os.clock()
	if agora - (ultimoBuu[jogador] or -99) < 8 then
		return false
	end
	ultimoBuu[jogador] = agora
	return true
end

function Pessoas.esquecer(jogador)
	olhares[jogador] = nil
	ultimoBuu[jogador] = nil
end

function Pessoas.levar(jogador, onde, olharPara)
	local p = jogador.Character
	if p then
		p:PivotTo(CFrame.lookAt(onde + Vector3.new(0, 3.2, 0), (olharPara or onde + Vector3.new(0, 0, 1)) + Vector3.new(0, 3.2, 0)))
	end
end

function Pessoas.perto(jogador, lugar, distancia)
	local r = Pessoas.raiz(jogador)
	return r ~= nil and (r.Position - lugar).Magnitude <= distancia
end

-- Uniforme laranja de prisioneiro, para todos ficarem parecidos com o Imitador
function Pessoas.uniforme(jogador)
	local p = jogador.Character
	if not p then
		return
	end
	for _, x in p:GetChildren() do
		if x:IsA("Shirt") or x:IsA("Pants") or x:IsA("ShirtGraphic") then
			x:Destroy()
		end
	end
	local cores = p:FindFirstChildOfClass("BodyColors")
	if cores then
		local laranja = Color3.fromRGB(226, 104, 28)
		cores.TorsoColor3 = laranja
		cores.LeftLegColor3 = laranja
		cores.RightLegColor3 = laranja
	end
end

function Pessoas.corDaPele(jogador)
	local p = jogador.Character
	local cabeca = p and p:FindFirstChild("Head")
	return cabeca and cabeca.Color or Color3.fromRGB(214, 168, 128)
end

function Pessoas.fantasma(jogador, sim)
	jogador:SetAttribute("Vivo", not sim)
	local p = jogador.Character
	if not p then
		return
	end
	for _, x in p:GetDescendants() do
		if (x:IsA("BasePart") or x:IsA("Decal")) and x.Name ~= "HumanoidRootPart" then
			if sim then
				if x:GetAttribute("Antes") == nil then
					x:SetAttribute("Antes", x.Transparency)
				end
				x.Transparency = math.max(x.Transparency, 0.75)
			elseif x:GetAttribute("Antes") ~= nil then
				x.Transparency = x:GetAttribute("Antes")
				x:SetAttribute("Antes", nil)
			end
		end
	end
end

function Pessoas.avisar(jogador, texto, tipo)
	Remotos.Aviso:FireClient(jogador, texto, tipo or "info")
end

function Pessoas.avisarTodos(lugar, texto, tipo)
	for _, j in Pessoas.em(lugar) do
		Pessoas.avisar(j, texto, tipo)
	end
end

function Pessoas.ganhar(jogador, quanto)
	jogador:SetAttribute("Moedas", (jogador:GetAttribute("Moedas") or 0) + quanto)
end

-- Compra nas máquinas do dormitório
function Pessoas.comprar(jogador, item)
	local preco = Config.PRECOS[item]
	local tem = jogador:GetAttribute("Moedas") or 0
	if not preco or not jogador:GetAttribute("Vivo") or jogador:GetAttribute("Local") ~= "partida" then
		return false
	end
	if (item == "colete" and jogador:GetAttribute("Colete")) or (item == "cafe" and jogador:GetAttribute("Cafe")) then
		Pessoas.avisar(jogador, "Você já tem um.")
		return false
	end
	if tem < preco then
		Pessoas.avisar(jogador, "Faltam " .. (preco - tem) .. " moedas.")
		return false
	end
	jogador:SetAttribute("Moedas", tem - preco)
	if item == "pato" then
		jogador:SetAttribute("Patos", (jogador:GetAttribute("Patos") or 0) + 1)
	elseif item == "colete" then
		jogador:SetAttribute("Colete", true)
	else
		jogador:SetAttribute("Cafe", true)
	end
	Remotos.Som:FireClient(jogador, "pegar")
	return true
end

return Pessoas
