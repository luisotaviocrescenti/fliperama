-- Um Roblox de mentira, só o bastante para gerar o mapa e testar o jogo sem o Studio.
-- Confere nomes de classes, propriedades e enums com a base oficial (CLASSES, ENUMS).
local SIM = { agora = 1000, avisos = {}, sons = {} }

-- ---------- matemática ----------
local V3 = {}
local V3m = {}
local function v3(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3m)
end
V3m.__tipo = "Vector3"
V3m.__index = function(a, k)
	if k == "Magnitude" then
		return math.sqrt(a.X * a.X + a.Y * a.Y + a.Z * a.Z)
	elseif k == "Unit" then
		local m = a.Magnitude
		return v3(a.X / m, a.Y / m, a.Z / m)
	end
	return V3[k] or error("Vector3 não tem " .. tostring(k), 2)
end
V3m.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3m.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3m.__unm = function(a) return v3(-a.X, -a.Y, -a.Z) end
V3m.__mul = function(a, b)
	if type(a) == "number" then return v3(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return v3(a.X * b, a.Y * b, a.Z * b) end
	return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3m.__div = function(a, b) return v3(a.X / b, a.Y / b, a.Z / b) end
V3m.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
function V3:Dot(b) return self.X * b.X + self.Y * b.Y + self.Z * b.Z end
function V3:Cross(b) return v3(self.Y * b.Z - self.Z * b.Y, self.Z * b.X - self.X * b.Z, self.X * b.Y - self.Y * b.X) end
function V3:Lerp(b, t) return self + (b - self) * t end
Vector3 = { new = v3, zero = v3(), one = v3(1, 1, 1) }

local function simples(tipo, campos)
	local m = { __tipo = tipo }
	m.__index = function(_, k) error(tipo .. " não tem " .. tostring(k), 2) end
	return function(...)
		local t = {}
		for i, c in campos do t[c] = (select(i, ...)) or 0 end
		return setmetatable(t, m)
	end, m
end
Vector2 = { new = simples("Vector2", { "X", "Y" }) }
UDim = { new = simples("UDim", { "Scale", "Offset" }) }
local ud2 = simples("UDim2", { "X", "Y" })
UDim2 = {
	new = function(a, b, c, d) return ud2(UDim.new(a, b), UDim.new(c, d)) end,
	fromScale = function(a, b) return ud2(UDim.new(a, 0), UDim.new(b, 0)) end,
	fromOffset = function(a, b) return ud2(UDim.new(0, a), UDim.new(0, b)) end,
}
local c3, c3m = simples("Color3", { "R", "G", "B" })
c3m.__index = function(a, k)
	if k == "Lerp" then
		return function(_, b, t) return c3(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t) end
	end
	error("Color3 não tem " .. tostring(k), 2)
end
Color3 = { new = c3, fromRGB = function(r, g, b) return c3(r / 255, g / 255, b / 255) end }
TweenInfo = { new = function(t) return setmetatable({ Time = t or 1 }, { __tipo = "TweenInfo" }) end }

-- CFrame: posição + matriz 3x3 (linhas)
local CF, CFm = {}, { __tipo = "CFrame" }
local function cfr(p, m) return setmetatable({ Position = p, m = m }, CFm) end
local ID = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local function gira(m, v)
	return v3(m[1] * v.X + m[2] * v.Y + m[3] * v.Z, m[4] * v.X + m[5] * v.Y + m[6] * v.Z, m[7] * v.X + m[8] * v.Y + m[9] * v.Z)
end
local function vezes(a, b)
	local r = {}
	for i = 0, 2 do
		for j = 1, 3 do
			r[i * 3 + j] = a[i * 3 + 1] * b[j] + a[i * 3 + 2] * b[3 + j] + a[i * 3 + 3] * b[6 + j]
		end
	end
	return r
end
local function transp(m) return { m[1], m[4], m[7], m[2], m[5], m[8], m[3], m[6], m[9] } end
CFm.__index = function(a, k)
	local m = a.m
	if k == "LookVector" then return v3(-m[3], -m[6], -m[9]) end
	if k == "RightVector" then return v3(m[1], m[4], m[7]) end
	if k == "UpVector" then return v3(m[2], m[5], m[8]) end
	if k == "X" or k == "Y" or k == "Z" then return a.Position[k] end
	return CF[k] or error("CFrame não tem " .. tostring(k), 2)
end
CFm.__mul = function(a, b)
	if typeof(b) == "Vector3" then return a.Position + gira(a.m, b) end
	return cfr(a.Position + gira(a.m, b.Position), vezes(a.m, b.m))
end
CFm.__add = function(a, b) return cfr(a.Position + b, a.m) end
function CF:Inverse() local t = transp(self.m) return cfr(-gira(t, self.Position), t) end
function CF:Lerp(b, t) return cfr(self.Position:Lerp(b.Position, t), t > 0.5 and b.m or self.m) end
CFrame = {
	new = function(x, y, z)
		if type(x) == "table" then assert(y == nil) return cfr(x, ID) end
		return cfr(v3(x, y, z), ID)
	end,
	Angles = function(x, y, z)
		local s, c = math.sin, math.cos
		local X = { 1, 0, 0, 0, c(x), -s(x), 0, s(x), c(x) }
		local Y = { c(y), 0, s(y), 0, 1, 0, -s(y), 0, c(y) }
		local Z = { c(z), -s(z), 0, s(z), c(z), 0, 0, 0, 1 }
		return cfr(v3(), vezes(vezes(X, Y), Z))
	end,
	lookAt = function(p, alvo)
		local f = (alvo - p).Unit
		local r = f:Cross(v3(0, 1, 0)).Unit
		local u = r:Cross(f)
		assert(r.X == r.X, "lookAt reto para cima")
		return cfr(p, { r.X, u.X, -f.X, r.Y, u.Y, -f.Y, r.Z, u.Z, -f.Z })
	end,
}

Random = { new = function(s)
	local semente = (s or SEMENTE or 7) * 7919 % 2147483647
	local r = {}
	function r:NextNumber(a, b)
		semente = semente * 48271 % 2147483647
		local x = semente / 2147483647
		return a and a + (b - a) * x or x
	end
	function r:NextInteger(a, b) return math.min(b, a + math.floor(self:NextNumber() * (b - a + 1))) end
	return r
end }

local typeofReal = typeof
function typeof(x)
	local m = type(x) == "table" and getmetatable(x)
	return m and type(m) == "table" and m.__tipo or typeofReal(x)
end

local enumTipo = { __tipo = "EnumItem" }
Enum = setmetatable({}, { __index = function(_, e)
	local itens = ENUMS[e] or error("Enum não existe: " .. e, 2)
	return setmetatable({}, { __index = function(_, n)
		if itens[n] == nil then error("Enum." .. e .. "." .. n .. " não existe", 2) end
		itens.__cache = itens.__cache or {}
		itens.__cache[n] = itens.__cache[n] or setmetatable({ Name = n, Enum = e }, enumTipo)
		return itens.__cache[n]
	end })
end })

-- ---------- tarefas ----------
local fila = {}
local ordem = 0
local function agendar(t, co, ...)
	ordem += 1
	table.insert(fila, { t = SIM.agora + t, n = ordem, co = co, args = table.pack(...) })
end
local function rodar(co, ...)
	local ok, e = coroutine.resume(co, ...)
	if not ok then
		table.insert(SIM.avisos, "ERRO: " .. tostring(e) .. "\n" .. debug.traceback(co))
	end
end
local function thread(f) return type(f) == "thread" and f or coroutine.create(f) end
task = {
	spawn = function(f, ...) local co = thread(f) rodar(co, ...) return co end,
	defer = function(f, ...) local co = thread(f) agendar(0, co, ...) return co end,
	delay = function(t, f, ...) local co = thread(f) agendar(t, co, ...) return co end,
	wait = function(t)
		t = math.max(t or 0, 1 / 60)
		agendar(t, coroutine.running())
		coroutine.yield()
		return t
	end,
}
os = { clock = function() return SIM.agora end, time = function() return math.floor(SIM.agora) end }
warn = function(...) table.insert(SIM.avisos, table.concat({ ... }, " ")) end

local function sinal()
	local s = { lista = {} }
	function s:Connect(f)
		assert(type(f) == "function", "Connect sem função")
		table.insert(s.lista, f)
		return { Disconnect = function() local i = table.find(s.lista, f) if i then table.remove(s.lista, i) end end }
	end
	function s:Wait()
		local co = coroutine.running()
		local c
		c = s:Connect(function(...) c.Disconnect() rodar(co, ...) end)
		return coroutine.yield()
	end
	function s.disparar(...)
		for _, f in table.clone(s.lista) do task.spawn(f, ...) end
	end
	return s
end

-- ---------- instâncias ----------
local Im = { __tipo = "Instance" }
local M = {} -- métodos
local dados = setmetatable({}, { __mode = "k" })
local PADRAO = {
	BasePart = { Transparency = 0, CanCollide = true, CanQuery = true, Position = v3(), CFrame = CFrame.new(0, 0, 0), Size = v3(4, 1.2, 2), AssemblyLinearVelocity = v3(), Color = c3(0.6, 0.6, 0.6) },
	Humanoid = { Health = 100, WalkSpeed = 16, MoveDirection = v3(), CameraOffset = v3() },
	Camera = { CFrame = CFrame.new(0, 5, 0) },
	ProximityPrompt = { Enabled = true, MaxActivationDistance = 10 },
	Light = { Enabled = true, Brightness = 1 },
	Sound = { Volume = 0.5 },
	GuiObject = { Visible = true },
	Player = { DisplayName = "Ricardo", UserId = 1 },
}
local SINAIS = {}
for s in string.gmatch("Triggered PlayerAdded PlayerRemoving CharacterAdded Died Heartbeat RenderStepped OnServerEvent OnClientEvent Activated ChildAdded ChildRemoved", "%a+") do SINAIS[s] = true end

local function ehUm(classe, alvo)
	while classe do
		if classe == alvo then return true end
		classe = CLASSES[classe] and CLASSES[classe].pai
	end
	return false
end
local function propriedade(classe, nome)
	while classe do
		local p = CLASSES[classe].props[nome]
		if p then return p end
		classe = CLASSES[classe].pai
	end
	return nil
end

local function criar(classe)
	if not CLASSES[classe] then error("Classe não existe: " .. tostring(classe), 3) end
	local self = setmetatable({}, Im)
	dados[self] = { ClassName = classe, Name = classe, filhos = {}, atrib = {}, sinais = {}, sinAtrib = {}, props = {} }
	return self
end
Instance = { new = function(c) return criar(c) end }

local function sinalDe(self, nome)
	local d = dados[self]
	d.sinais[nome] = d.sinais[nome] or sinal()
	return d.sinais[nome]
end

Im.__tostring = function(self) return dados[self].Name end
Im.__index = function(self, k)
	local d = dados[self]
	if M[k] then return M[k] end
	if k == "Parent" then return d.pai end
	if k == "Name" or k == "ClassName" then return d[k] end
	if SINAIS[k] then return sinalDe(self, k) end
	if k == "Position" and ehUm(d.ClassName, "BasePart") then return self.CFrame.Position end
	if d.props[k] ~= nil then return d.props[k] end
	for classe, t in PADRAO do
		if t[k] ~= nil and ehUm(d.ClassName, classe) then return t[k] end
	end
	for _, f in d.filhos do
		if dados[f].Name == k then return f end
	end
	if propriedade(d.ClassName, k) or k == "CurrentCamera" or k == "Character" or k == "LocalPlayer" then return nil end
	error(string.format("%s (%s) não tem '%s'", d.Name, d.ClassName, tostring(k)), 2)
end
local TIPO_LUA = { Float32 = "number", Float64 = "number", Int32 = "number", Int64 = "number", Bool = "boolean", String = "string", ContentId = "string", Content = "string", Vector3 = "Vector3", Vector2 = "Vector2", CFrame = "CFrame", Color3 = "Color3", Color3uint8 = "Color3", UDim = "UDim", UDim2 = "UDim2", Ref = "Instance", BinaryString = "string", OptionalCFrame = "CFrame" }
Im.__newindex = function(self, k, v)
	local d = dados[self]
	if k == "Parent" then
		if d.pai then
			local irmaos = dados[d.pai].filhos
			table.remove(irmaos, table.find(irmaos, self))
			sinalDe(d.pai, "ChildRemoved").disparar(self)
		end
		if d.morto and v then error("Parent travado", 2) end
		d.pai = v
		if v then
			table.insert(dados[v].filhos, self)
			sinalDe(v, "ChildAdded").disparar(self)
		end
		return
	elseif k == "Name" then
		d.Name = v
		return
	end
	local p = propriedade(d.ClassName, k)
	if not p and k ~= "CurrentCamera" and k ~= "Character" and k ~= "LocalPlayer" then
		error(string.format("%s não tem a propriedade '%s'", d.ClassName, tostring(k)), 2)
	end
	if p and v ~= nil then
		local quer = p.enum and "EnumItem" or TIPO_LUA[p.tipo]
		if quer and typeof(v) ~= quer then
			error(string.format("%s.%s quer %s e recebeu %s", d.ClassName, k, quer, typeof(v)), 2)
		end
		if p.enum and v.Enum ~= p.enum then
			error(string.format("%s.%s quer Enum.%s e recebeu Enum.%s", d.ClassName, k, p.enum, v.Enum), 2)
		end
	end
	if k == "Position" and ehUm(d.ClassName, "BasePart") then
		d.props.CFrame = cfr(v, self.CFrame.m)
		return
	end
	d.props[k] = v
end

function M:IsA(c) return ehUm(dados[self].ClassName, c) end
function M:GetChildren() return table.clone(dados[self].filhos) end
function M:GetDescendants()
	local r = {}
	local function anda(x)
		for _, f in dados[x].filhos do table.insert(r, f) anda(f) end
	end
	anda(self)
	return r
end
function M:IsDescendantOf(x)
	local p = self.Parent
	while p and p ~= x do p = p.Parent end
	return p == x
end
function M:BulkMoveTo(pecas, lugares, modo)
	assert(#pecas == #lugares and modo.Enum == "BulkMoveMode")
	for i, p in pecas do p.CFrame = lugares[i] end
end
function M:FindFirstChild(n)
	for _, f in dados[self].filhos do if dados[f].Name == n then return f end end
	return nil
end
function M:FindFirstChildOfClass(n)
	for _, f in dados[self].filhos do if dados[f].ClassName == n then return f end end
	return nil
end
function M:WaitForChild(n) return self:FindFirstChild(n) or error("WaitForChild para sempre: " .. n, 2) end
function M:Destroy()
	for _, f in self:GetChildren() do f:Destroy() end
	self.Parent = nil
	dados[self].morto = true
end
function M:ClearAllChildren() for _, f in self:GetChildren() do f:Destroy() end end
function M:GetAttribute(n) return dados[self].atrib[n] end
function M:SetAttribute(n, v)
	assert(v == nil or table.find({ "string", "number", "boolean", "Color3", "Vector3" }, typeof(v)), "atributo inválido " .. n)
	local d = dados[self]
	if d.atrib[n] ~= v then
		d.atrib[n] = v
		if d.sinAtrib[n] then d.sinAtrib[n].disparar() end
	end
end
function M:GetAttributeChangedSignal(n)
	local d = dados[self]
	d.sinAtrib[n] = d.sinAtrib[n] or sinal()
	return d.sinAtrib[n]
end
function M:PivotTo(c)
	local r = self:FindFirstChild("HumanoidRootPart")
	r.CFrame = c
	r.AssemblyLinearVelocity = v3()
end
function M:Play() if self:IsA("Sound") then SIM.sons[self.Name] = (SIM.sons[self.Name] or 0) + 1 elseif dados[self].tocar then dados[self].tocar() end end
-- remotos: o cliente e o servidor vivem juntos no teste
function M:FireClient(j, ...)
	assert(j and j:IsA("Player"), "FireClient sem jogador")
	if SIM.aoReceber then SIM.aoReceber(j, self.Name, ...) end
	if j == game:GetService("Players").LocalPlayer then self.OnClientEvent.disparar(...) end
end
function M:FireAllClients(...)
	if game:GetService("Players").LocalPlayer then self.OnClientEvent.disparar(...) end
end
function M:FireServer(...) self.OnServerEvent.disparar(game:GetService("Players").LocalPlayer, ...) end

-- serviços
game = criar("DataModel")
local servicos = {}
function M:GetService(n)
	if not servicos[n] then
		servicos[n] = criar(n)
		servicos[n].Parent = game
	end
	return servicos[n]
end
function M:BindToClose() end
workspace = game:GetService("Workspace")
workspace.CurrentCamera = criar("Camera")
workspace.CurrentCamera.Parent = workspace
function M:GetServerTimeNow() return SIM.agora end
function M:GetPlayers()
	local r = {}
	for _, x in self:GetChildren() do if x:IsA("Player") then table.insert(r, x) end end
	return r
end
function M:GetNameFromUserIdAsync(id) return "Jogador" .. id end
function M:LoadCharacterAsync() SIM.nascer(self) end
function M:Create(alvo, info, metas)
	local t = criar("Tween")
	dados[t].tocar = function()
		task.delay(info.Time, function() for k, v in metas do alvo[k] = v end end)
	end
	return t
end
SIM.botoes = {}
function M:BindAction(nome, f, _, ...) SIM.botoes[nome] = f assert(select("#", ...) > 0) end
function M:UnbindAction(nome) SIM.botoes[nome] = nil end
function M:SetTitle() end
function M:SetPosition(_, p) assert(typeof(p) == "UDim2") end

SIM.lojas = {}
local function loja(nome)
	if SIM.semInternet then error("DataStore indisponível") end
	SIM.lojas[nome] = SIM.lojas[nome] or {}
	local t = SIM.lojas[nome]
	return {
		GetAsync = function(_, k) return t[k] end,
		SetAsync = function(_, k, v) t[k] = v end,
		UpdateAsync = function(_, k, f) local v = f(t[k]) if v ~= nil then t[k] = v end end,
		GetSortedAsync = function(_, cresce, n)
			local l = {}
			for k, v in t do table.insert(l, { key = k, value = v }) end
			table.sort(l, function(a, b) if cresce then return a.value < b.value end return a.value > b.value end)
			while #l > n do table.remove(l) end
			return { GetCurrentPage = function() return l end }
		end,
	}
end
function M:GetDataStore(n) return loja(n) end
M.GetOrderedDataStore = M.GetDataStore

-- raios contra caixas (as peças do mapa que barram a visão)
RaycastParams = { new = function() return {} end }
local caixas
function M:Raycast(o, d, params)
	assert(#params.FilterDescendantsInstances == 1)
	if not caixas then
		caixas = {}
		for _, p in params.FilterDescendantsInstances[1]:GetDescendants() do
			if p:IsA("BasePart") and p.CanQuery then
				local t = p.Size
				table.insert(caixas, { p = p, r = t.Magnitude / 2, h = t / 2 })
			end
		end
	end
	local melhor = 1
	local quem
	local meio, alcance = o + d / 2, d.Magnitude / 2
	for _, c in caixas do
		local cf = c.p.CFrame
		if (cf.Position - meio).Magnitude < alcance + c.r then
			local inv = transp(cf.m)
			local a, b = gira(inv, o - cf.Position), gira(inv, d)
			local t0, t1 = 0, melhor
			for _, e in { "X", "Y", "Z" } do
				if math.abs(b[e]) < 1e-9 then
					if math.abs(a[e]) > c.h[e] then t1 = -1 end
				else
					local x, y = (-c.h[e] - a[e]) / b[e], (c.h[e] - a[e]) / b[e]
					if x > y then x, y = y, x end
					t0, t1 = math.max(t0, x), math.min(t1, y)
				end
			end
			if t0 > 0 and t0 <= t1 then melhor, quem = t0, c.p end
		end
	end
	return quem and { Position = o + d * melhor, Instance = quem } or nil
end

-- scripts
script = nil
local prontos = {}
function require(inst)
	if not prontos[inst] then
		local f = MODULOS[dados[inst].arquivo] or error("require de " .. inst.Name)
		prontos[inst] = { f(inst) }
	end
	return prontos[inst][1]
end
function SIM.montar(pasta, pai, nomePasta)
	local f = criar("Folder")
	f.Name = nomePasta
	f.Parent = pai
	for arquivo in MODULOS do
		local p, n = string.match(arquivo, "^(%w+)/(%w+)")
		if p == pasta then
			local s = criar(string.find(arquivo, "%.server") and "Script" or string.find(arquivo, "%.client") and "LocalScript" or "ModuleScript")
			s.Name = n
			dados[s].arquivo = arquivo
			s.Parent = f
		end
	end
	return f
end
function SIM.executar(inst) task.spawn(MODULOS[dados[inst].arquivo], inst) end

function SIM.nascer(j)
	local p = criar("Model")
	p.Name = j.Name
	for _, n in { "HumanoidRootPart", "Head" } do
		local x = criar("Part")
		x.Name = n
		x.Parent = p
	end
	criar("Humanoid").Parent = p
	criar("BodyColors").Parent = p
	criar("Shirt").Parent = p
	p.Parent = workspace
	if j.Character then j.Character:Destroy() end
	j.Character = p
	p.HumanoidRootPart.CFrame = CFrame.new(0, 3, 18)
	j.CharacterAdded.disparar(p)
end
function SIM.entrar(nome, id)
	local j = criar("Player")
	j.Name = nome
	j.DisplayName = nome
	j.UserId = id
	local g = criar("PlayerGui")
	g.Parent = j
	return j
end

local quadro = 0
function SIM.passo(dt)
	quadro += 1
	SIM.agora += dt
	while true do
		local melhor
		for i, x in fila do
			if x.t <= SIM.agora and (not melhor or x.t < fila[melhor].t or (x.t == fila[melhor].t and x.n < fila[melhor].n)) then melhor = i end
		end
		if not melhor then break end
		local x = table.remove(fila, melhor)
		rodar(x.co, table.unpack(x.args, 1, x.args.n))
	end
	game:GetService("RunService").Heartbeat.disparar(dt)
	-- desenhar é a parte cara: um quadro a cada 10 basta para achar erros
	if quadro % 10 == 0 and game:GetService("Players").LocalPlayer then game:GetService("RunService").RenderStepped.disparar(dt * 10) end
end

-- grava uma árvore no formato que o Rojo lê
function SIM.exportar(raiz)
	local function num(x) return string.format("%.4g", math.abs(x) < 1e-6 and 0 or x) end
	local function lista(...)
		local r = {}
		for _, x in { ... } do table.insert(r, string.format("%.5g", math.abs(x) < 1e-6 and 0 or x)) end
		return "[" .. table.concat(r, ",") .. "]"
	end
	local function texto(s) return '"' .. string.gsub(string.gsub(string.gsub(s, "\\", "\\\\"), '"', '\\"'), "\n", "\\n") .. '"' end
	local function valor(v)
		local t = typeof(v)
		if t == "Vector3" then return lista(v.X, v.Y, v.Z)
		elseif t == "Color3" then return lista(v.R, v.G, v.B)
		elseif t == "EnumItem" then return texto(v.Name)
		elseif t == "string" then return texto(v)
		elseif t == "number" then return num(v)
		elseif t == "boolean" then return tostring(v)
		elseif t == "UDim2" then return '{"UDim2":[' .. lista(v.X.Scale, v.X.Offset) .. "," .. lista(v.Y.Scale, v.Y.Offset) .. "]}"
		elseif t == "CFrame" then
			local p, m = v.Position, v.m
return lista(p.X, p.Y, p.Z, table.unpack(m))
		end
		error("não sei gravar " .. t)
	end
	local function no(x)
		local d = dados[x]
		local props, filhos = {}, {}
		for k, v in d.props do table.insert(props, texto(k) .. ":" .. valor(v)) end
		table.sort(props)
		for _, f in d.filhos do table.insert(filhos, no(f)) end
		return '{' .. (x ~= raiz and '"Name":' .. texto(d.Name) .. ',' or "") .. '"ClassName":"' .. d.ClassName .. '"' .. (#props > 0 and ',"Properties":{' .. table.concat(props, ",") .. "}" or "") .. (#filhos > 0 and ',"Children":[\n' .. table.concat(filhos, ",\n") .. "]" or "") .. "}"
	end
	return no(raiz)
end

function SIM.remotos()
	local rs = game:GetService("ReplicatedStorage")
	local r = criar("Folder")
	r.Name = "Remotos"
	r.Parent = rs
	for _, n in { "Olhar", "Acao", "Aviso", "Susto", "Dia", "Fim", "Som" } do
		local x = criar("RemoteEvent")
		x.Name = n
		x.Parent = r
	end
	local s = criar("Configuration")
	s.Name = "Situacao"
	s.Parent = rs
end
