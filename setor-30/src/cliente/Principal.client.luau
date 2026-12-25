-- Cliente: junta tela, controles e o desenho dos monstros.
local pasta = script.Parent
local Tela = require(pasta.Tela)
local Controles = require(pasta.Controles)
local Visual = require(pasta.Visual)

Tela.iniciar()
Controles.iniciar(Tela)
Visual.iniciar(Tela)
