--!strict
-- O ciclo principal: coletar na caverna, depositar na área segura, perder tudo se for pego.
-- Coleta e depósito são detectados pelo servidor por posição; não existe pedido do cliente.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CaveLayout = require(ReplicatedStorage.Shared.CaveLayout)
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local MapBuilder = require(script.Parent.Parent.World.MapBuilder)
local MovementService = require(script.Parent.MovementService)
local SessionService = require(script.Parent.SessionService)

local ExpeditionService = {}

type Node = { info: MapBuilder.CrystalNode, home: Instance, respawnAt: number? }

local nodes: { Node } = {}

local function collect(session: SessionService.Session, node: Node, now: number)
	-- O cristal fica indisponível antes do crédito; sem yield no meio, não há como duplicar.
	node.respawnAt = now + Config.Loot.RespawnSeconds
	node.info.part.Parent = nil

	local run = session.run
	run.crystals += 1
	run.value += Config.Loot.TierValue[node.info.tier]
	if run.crystals >= Config.Loot.Capacity then
		SessionService.feedback(session, "full")
	end
end

local function tryCollect(session: SessionService.Session, position: Vector3, now: number)
	local radius = Config.Loot.CollectRadius
	for _, node in nodes do
		if session.run.crystals >= Config.Loot.Capacity then
			return
		end
		if not node.respawnAt then
			local offset = node.info.position - position
			if
				offset.X * offset.X + offset.Z * offset.Z <= radius * radius
				and math.abs(offset.Y) <= Config.Loot.MaxCollectHeight
			then
				collect(session, node, now)
			end
		end
	end
end

local function bank(session: SessionService.Session)
	local run, data = session.run, session.data
	session.run = SessionService.newRun()

	-- O bônus do slime novo só vale a partir da próxima expedição.
	local coins = Economy.payout(run.value, run.chased, Economy.slimeBonus(data.Slimes))
	if run.crystals > 0 then
		data.Coins = math.min(Config.Data.MaxCoins, data.Coins + coins)
		data.Stats.Escapes += 1
		SessionService.feedback(session, if run.chased then "bankedChased" else "banked", { coins = coins })
	end
	if run.slime then
		data.Slimes[run.slime] = true
		local percent = math.floor(Config.Slimes[run.slime].CoinBonus * 100 + 0.5)
		SessionService.feedback(session, "slimeSaved", { percent = percent })
	end
end

function ExpeditionService.caught(session: SessionService.Session, now: number)
	local lost = session.run.crystals
	session.run = SessionService.newRun()
	session.data.Stats.Caught += 1
	session.protectedUntil = now + Config.Safety.CaughtGraceSeconds
	MovementService.sendToSpawn(session)
	SessionService.feedback(session, if lost > 0 then "caught" else "caughtEmpty", { count = lost })
end

function ExpeditionService.start(world: MapBuilder.World)
	for _, info in world.crystals do
		local node: Node = { info = info, home = world.folder }
		table.insert(nodes, node)
	end

	world.slimePrompt.Triggered:Connect(function(player: Player)
		local session = SessionService.get(player)
		if not session or not SessionService.canUsePrompt(session, world.slimePrompt) then
			return
		end
		local slimeId = world.slimePrompt:GetAttribute("SlimeId") :: string
		if session.data.Slimes[slimeId] then
			SessionService.feedback(session, "slimeOwned")
		elseif not session.run.slime then
			session.run.slime = slimeId
			SessionService.feedback(session, "slimePicked")
		end
	end)
end

function ExpeditionService.step(now: number)
	for _, node in nodes do
		if node.respawnAt and now >= node.respawnAt then
			node.respawnAt = nil
			node.info.part.Parent = node.home
		end
	end

	for _, session in SessionService.all() do
		local position = SessionService.trustedPosition(session)
		if position then
			if CaveLayout.isInSafeZone(position.X, position.Z) then
				local run = session.run
				if run.crystals > 0 or run.slime then
					bank(session)
				end
			elseif CaveLayout.isInCave(position.X, position.Z) then
				tryCollect(session, position, now)
			end
		end
	end
end

return ExpeditionService
