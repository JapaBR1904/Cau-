--!strict
-- Corpo do monstro: percebe jogadores, consulta o MonsterBrain e anda pela grade da caverna.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CaveLayout = require(ReplicatedStorage.Shared.CaveLayout)
local Config = require(ReplicatedStorage.Shared.Config)
local ExpeditionService = require(script.Parent.ExpeditionService)
local MapBuilder = require(script.Parent.Parent.World.MapBuilder)
local MonsterBrain = require(script.Parent.Parent.Core.MonsterBrain)
local MonsterModel = require(script.Parent.Parent.World.MonsterModel)
local SessionService = require(script.Parent.SessionService)

local MonsterService = {}

local ARRIVE_DISTANCE = 4
local STUCK_DISTANCE = 1

local world: MapBuilder.World
local brain = MonsterBrain.new()
local model: Model
local humanoid: Humanoid
local root: BasePart
local patrolIndex = 1
local lastProgressAt = 0
local lastProgressPosition = Vector3.zero

local function spawnMonster(now: number)
	if model then
		model:Destroy()
	end
	brain = MonsterBrain.new()
	model = MonsterModel.create(world.monsterSpawn)
	humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	root = model.PrimaryPart :: BasePart
	root.CollisionGroup = "Monsters"
	model.Parent = workspace
	-- Sem isto, o cliente mais próximo ganharia controle da física do monstro.
	root:SetNetworkOwner(nil)
	lastProgressAt = now
	lastProgressPosition = root.CFrame.Position
end

local function findCandidates(position: Vector3, now: number): { MonsterBrain.Candidate }
	local candidates: { MonsterBrain.Candidate } = {}
	for player, session in SessionService.all() do
		local target = SessionService.huntablePosition(session)
		if target and now >= session.protectedUntil and CaveLayout.isInCave(target.X, target.Z) then
			local dx, dz = target.X - position.X, target.Z - position.Z
			table.insert(candidates, {
				id = player.UserId,
				position = target,
				distance = math.sqrt(dx * dx + dz * dz),
				visible = CaveLayout.hasLineOfSight(position.X, position.Z, target.X, target.Z),
				sprinting = session.stamina.sprinting,
			})
		end
	end
	return candidates
end

local function chooseDestination(position: Vector3): (Vector3?, number)
	local rules = Config.Monster
	if brain.state == "Chase" then
		return brain.lastKnown, rules.ChaseSpeed
	elseif brain.state == "Search" then
		return brain.lastKnown, rules.SearchSpeed
	elseif brain.state == "Patrol" then
		local point = world.patrol[patrolIndex]
		local dx, dz = point.X - position.X, point.Z - position.Z
		if dx * dx + dz * dz <= ARRIVE_DISTANCE * ARRIVE_DISTANCE then
			-- Sorteia outro ponto que não seja o atual.
			patrolIndex = (patrolIndex + math.random(1, #world.patrol - 1) - 1) % #world.patrol + 1
			point = world.patrol[patrolIndex]
		end
		return point, rules.PatrolSpeed
	end
	return nil, 0 -- Alert e Rest: parado
end

local function move(position: Vector3, now: number)
	local destination, speed = chooseDestination(position)
	if math.abs(humanoid.WalkSpeed - speed) > 0.01 then
		humanoid.WalkSpeed = speed
	end

	local arrived = destination == nil
		or (Vector3.new(destination.X, position.Y, destination.Z) - position).Magnitude < ARRIVE_DISTANCE
	if arrived or (position - lastProgressPosition).Magnitude > STUCK_DISTANCE then
		lastProgressAt = now
		lastProgressPosition = position
	elseif now - lastProgressAt > Config.Monster.StuckSeconds then
		-- Preso em alguma quina: recoloca no centro da célula atual.
		local cell = CaveLayout.toCell(position.X, position.Z)
		local x, z = CaveLayout.toWorld(cell.col, cell.row)
		model:PivotTo(CFrame.new(x, MonsterModel.RootHeight, z))
		lastProgressAt = now
	end

	if not destination then
		humanoid:MoveTo(position)
		return
	end
	local x, z = CaveLayout.nextStep(position.X, position.Z, destination.X, destination.Z)
	if x and z then
		humanoid:MoveTo(Vector3.new(x, position.Y, z))
	end
end

function MonsterService.start(builtWorld: MapBuilder.World)
	world = builtWorld
	for index, point in world.patrol do
		if point == world.monsterSpawn then
			patrolIndex = index
		end
	end
	spawnMonster(os.clock())
end

function MonsterService.step(now: number)
	local position = root.CFrame.Position
	-- Destruído, caído do mapa ou empurrado para fora da caverna: recomeça.
	if
		not root.Parent
		or not CaveLayout.isInCave(position.X, position.Z)
		or math.abs(position.Y) > CaveLayout.WallHeight
	then
		spawnMonster(now)
		position = root.CFrame.Position
	end

	local candidates = findCandidates(position, now)
	MonsterBrain.step(brain, now, candidates)

	for player, session in SessionService.all() do
		session.hunted = player.UserId == brain.targetId and (brain.state == "Alert" or brain.state == "Chase")
		if session.hunted and brain.state == "Chase" then
			session.run.chased = true
		end
	end

	if brain.state == "Chase" then
		for _, candidate in candidates do
			if candidate.visible and candidate.distance <= Config.Monster.CatchRadius then
				for player, session in SessionService.all() do
					if player.UserId == candidate.id then
						session.hunted = false
						ExpeditionService.caught(session, now)
					end
				end
				MonsterBrain.rest(brain, now)
				break
			end
		end
	end

	if model:GetAttribute("State") ~= brain.state then
		model:SetAttribute("State", brain.state)
	end
	move(position, now)
end

return MonsterService
