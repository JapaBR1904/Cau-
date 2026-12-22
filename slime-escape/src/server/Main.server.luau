--!strict
-- Ponto de entrada do servidor: monta o mapa, inicia os serviços e roda um único laço de simulação.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config)

local Server = script.Parent
local DataService = require(Server.Services.DataService)
local ExpeditionService = require(Server.Services.ExpeditionService)
local MapBuilder = require(Server.World.MapBuilder)
local MonsterService = require(Server.Services.MonsterService)
local MovementService = require(Server.Services.MovementService)
local SessionService = require(Server.Services.SessionService)
local UpgradeService = require(Server.Services.UpgradeService)

local world = MapBuilder.build()
MovementService.start(world)
ExpeditionService.start(world)
UpgradeService.start(world)
MonsterService.start(world)
DataService.start() -- por último: só aceita jogadores com tudo pronto

local interval = 1 / Config.TickRate
local accumulated = 0

RunService.Heartbeat:Connect(function(delta: number)
	accumulated += delta
	if accumulated < interval then
		return
	end
	local dt = accumulated
	accumulated = 0
	local now = os.clock()

	-- A ordem importa: primeiro validar posições, depois usá-las.
	MovementService.step(now, dt)
	MonsterService.step(now)
	ExpeditionService.step(now)
	for _, session in SessionService.all() do
		SessionService.sync(session)
	end
	DataService.step(now)
end)
