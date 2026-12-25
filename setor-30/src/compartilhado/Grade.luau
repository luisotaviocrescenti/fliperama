-- Transforma um mapa de letras em posições do mundo e acha caminhos nele.
local Mapas = require(script.Parent.Mapas)

local Grade = {}
Grade.__index = Grade

local T = Mapas.TAMANHO

function Grade.nova(mapa)
	local self = setmetatable({}, Grade)
	self.mapa = mapa
	self.linhas = mapa.linhas
	self.colunas = #mapa.linhas[1]
	self.altura = #mapa.linhas
	self.origem = mapa.origem
	return self
end

function Grade:letra(c, l)
	if l < 1 or l > self.altura or c < 1 or c > self.colunas then
		return "#"
	end
	return string.sub(self.linhas[l], c, c)
end

function Grade:livre(c, l)
	return self:letra(c, l) ~= "#"
end

function Grade:centro(c, l)
	return self.origem + Vector3.new((c - 0.5 - self.colunas / 2) * T, 0, (l - 0.5 - self.altura / 2) * T)
end

function Grade:celula(pos)
	local d = pos - self.origem
	return math.floor(d.X / T + self.colunas / 2) + 1, math.floor(d.Z / T + self.altura / 2) + 1
end

function Grade:achar(letra)
	local lista = {}
	for l = 1, self.altura do
		for c = 1, self.colunas do
			if self:letra(c, l) == letra then
				table.insert(lista, self:centro(c, l))
			end
		end
	end
	return lista
end

function Grade:naArea(nome, c, l)
	local a = self.mapa.areas[nome]
	return a ~= nil and c >= a[1] and l >= a[2] and c <= a[3] and l <= a[4]
end

function Grade:areaDe(c, l)
	for nome in self.mapa.areas do
		if self:naArea(nome, c, l) then
			return nome
		end
	end
	return nil
end

local LADOS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

-- Próximo ponto para ir de "de" até "ate" (ou nil se não houver caminho).
-- A busca começa no destino, então o vizinho certo é o que nos alcança primeiro.
function Grade:proximo(de, ate, permitido)
	local c0, l0 = self:celula(de)
	local c1, l1 = self:celula(ate)
	if c0 == c1 and l0 == l1 then
		return Vector3.new(ate.X, self.origem.Y, ate.Z), 0
	end
	if not permitido(c1, l1) then
		return nil
	end
	local W = self.colunas
	local dist = { [l1 * W + c1] = 0 }
	local fila = { { c1, l1 } }
	local i = 1
	while fila[i] do
		local c, l = fila[i][1], fila[i][2]
		local d = dist[l * W + c]
		i += 1
		for _, lado in LADOS do
			local nc, nl = c + lado[1], l + lado[2]
			if nc == c0 and nl == l0 then
				return self:centro(c, l), d + 1
			end
			local chave = nl * W + nc
			if dist[chave] == nil and permitido(nc, nl) then
				dist[chave] = d + 1
				table.insert(fila, { nc, nl })
			end
		end
	end
	return nil
end

return Grade
