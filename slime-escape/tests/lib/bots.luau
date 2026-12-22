-- Robôs simples que jogam o ciclo principal. Servem para estabilidade e para uma primeira noção
-- de balanceamento; não substituem jogadores reais (não erram, não se assustam, não exploram).
local Engine = require("./engine")

local Bots = {}

local DANGER_RADIUS = 22

-- Fuga razoável: caminho mais curto até a saída que não passe perto do monstro;
-- se não houver, a célula vizinha mais distante dele.
local function fleeStep(engine, player, monster)
	local layout = engine.layout
	local position = engine.position(player)
	if position.Z >= -8 then
		engine.steer(player, 0, 20)
		return
	end
	local function danger(col, row)
		local x, z = layout.toWorld(col, row)
		return math.sqrt((x - monster.X) ^ 2 + (z - monster.Z) ^ 2)
	end
	local start = layout.toCell(position.X, position.Z)
	local offsets = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
	local seen = { [start.row * 100 + start.col] = true }
	local queue = { { col = start.col, row = start.row } }
	local head, goal = 1, nil
	while head <= #queue and not goal do
		local cell = queue[head]
		head += 1
		if cell.row == layout.Height then
			goal = cell
		end
		for _, offset in offsets do
			local col, row = cell.col + offset[1], cell.row + offset[2]
			local key = row * 100 + col
			if layout.isFloor(col, row) and not seen[key] and danger(col, row) > DANGER_RADIUS then
				seen[key] = true
				table.insert(queue, { col = col, row = row, previous = cell })
			end
		end
	end
	local step = goal
	while step and step.previous and step.previous.previous do
		step = step.previous
	end
	if step and not step.previous then
		engine.steer(player, 0, 20) -- já está na célula de saída
		return
	end
	if not step then
		local best = -1
		for _, offset in offsets do
			local col, row = start.col + offset[1], start.row + offset[2]
			if layout.isFloor(col, row) and danger(col, row) > best then
				best = danger(col, row)
				step = { col = col, row = row }
			end
		end
	end
	local x, z = layout.toWorld(step.col, step.row)
	engine.steer(player, x, z)
end

-- options: players, seconds, seed, goal (cristais antes de voltar), tiers, level
function Bots.simulate(options)
	math.randomseed(options.seed or 1)
	local engine = Engine.new()
	engine.boot()
	local Sessions = engine.require(engine.server.Services.SessionService)
	local Config = engine.require(engine.shared.Config)

	local spots = engine.layout.findAll(options.tiers or "123")
	local bots = {}
	for index = 1, options.players do
		local player = engine.addPlayer(index)
		table.insert(bots, { player = player, goal = options.goal or math.random(3, 10), sprint = false, startAt = 0 })
	end
	engine.advance(1.5)
	for _, bot in bots do
		Sessions.get(bot.player).data.SpeedLevel = options.level or 0
	end

	local invalid = 0
	local remote = engine.remotes.SprintRequest.OnServerEvent
	engine.advance(options.seconds, function()
		local monster = engine.monster().HumanoidRootPart.CFrame.Position
		if not engine.layout.isInCave(monster.X, monster.Z) then
			invalid += 1
		end
		for _, bot in bots do
			local player = bot.player
			local position = engine.position(player)
			local hunted = player:GetAttribute("Hunted") == true
			if hunted ~= bot.sprint then
				bot.sprint = hunted
				remote:Fire(player, hunted)
			end
			local crystals = player:GetAttribute("Crystals")
			if hunted then
				bot.returning = true
			elseif crystals >= math.min(bot.goal, Config.Loot.Capacity) then
				bot.returning = true
			elseif bot.returning and position.Z > 10 then
				bot.returning = false
				bot.spot = nil
			end
			if hunted then
				fleeStep(engine, player, monster)
			elseif bot.returning then
				engine.steer(player, 0, 20)
			else
				local spot = bot.spot
				if not spot or (math.abs(position.X - spot.x) < 2 and math.abs(position.Z - spot.z) < 2) then
					bot.spot = spots[math.random(#spots)]
					spot = bot.spot
				end
				engine.steer(player, spot.x, spot.z)
			end
		end
	end)

	local coins, paid, escapes, caught, violations = 0, 0, 0, 0, 0
	for _, session in Sessions.all() do
		coins += session.data.Coins
		escapes += session.data.Stats.Escapes
		caught += session.data.Stats.Caught
		violations += session.guard.violations
	end
	for _, item in engine.feedback do
		if item.kind == "banked" or item.kind == "bankedChased" then
			paid += item.params.coins
		end
	end
	local minutes = options.players * options.seconds / 60
	return {
		coins = coins,
		paid = paid,
		escapes = escapes,
		caught = caught,
		invalidPositions = invalid,
		falsePositives = violations,
		warnings = #engine.warnings,
		coinsPerMinute = coins / minutes,
		survival = escapes / math.max(1, escapes + caught),
		summary = string.format(
			"%d expedições pagas, %d capturas, %.1f moedas/min por robô",
			escapes,
			caught,
			coins / minutes
		),
	}
end

return Bots
