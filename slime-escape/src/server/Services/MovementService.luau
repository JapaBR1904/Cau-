--!strict
-- Velocidade, fôlego e verificação de movimento. O único pedido aceito do cliente é "quero correr".

local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CaveLayout = require(ReplicatedStorage.Shared.CaveLayout)
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local MapBuilder = require(script.Parent.Parent.World.MapBuilder)
local MovementGuard = require(script.Parent.Parent.Core.MovementGuard)
local RateLimiter = require(script.Parent.Parent.Core.RateLimiter)
local SessionService = require(script.Parent.SessionService)
local Stamina = require(script.Parent.Parent.Core.Stamina)

local MovementService = {}

local MOVING_THRESHOLD = 0.3 -- studs por passo
local world: MapBuilder.World

-- Espalha quem chega, para não nascerem empilhados.
function MovementService.sendToSpawn(session: SessionService.Session)
	local offset = Vector3.new(math.random(-6, 6), 0, math.random(-6, 6))
	SessionService.teleport(session, world.spawnPosition + offset)
end

local function setCollisionGroup(instance: Instance)
	if instance:IsA("BasePart") then
		instance.CollisionGroup = "Players"
	end
end

local function onCharacter(player: Player, character: Model)
	-- Jogadores não colidem entre si: ninguém pode bloquear um corredor de propósito.
	for _, descendant in character:GetDescendants() do
		setCollisionGroup(descendant)
	end
	character.DescendantAdded:Connect(setCollisionGroup)

	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local session = SessionService.get(player)
	if
		session
		and player.Character == character
		and humanoid
		and humanoid:IsA("Humanoid")
		and root
		and root:IsA("BasePart")
	then
		SessionService.setCharacter(session, character, humanoid, root)
	end
end

function MovementService.attach(session: SessionService.Session)
	local player = session.player
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end

function MovementService.start(builtWorld: MapBuilder.World)
	world = builtWorld
	PhysicsService:RegisterCollisionGroup("Players")
	PhysicsService:RegisterCollisionGroup("Monsters")
	PhysicsService:CollisionGroupSetCollidable("Players", "Players", false)
	PhysicsService:CollisionGroupSetCollidable("Players", "Monsters", false)

	ReplicatedStorage.Remotes.SprintRequest.OnServerEvent:Connect(function(player: Player, wants: unknown)
		local session = SessionService.get(player)
		if session and RateLimiter.allow(session.limiter, os.clock()) then
			session.wantsSprint = wants == true
		end
	end)
end

local function stepSession(session: SessionService.Session, now: number, dt: number)
	local humanoid, root = session.humanoid, session.root
	-- CharacterAdded dispara antes de o personagem entrar no Workspace e ir para o SpawnLocation.
	if not humanoid or not root or not root:IsDescendantOf(workspace) or humanoid.Health <= 0 then
		session.trusted = false
		return
	end

	local position = root.CFrame.Position
	if not session.guard then
		-- Primeiro passo de um personagem novo: só confia se ele nasceu na área segura.
		if not CaveLayout.isInSafeZone(position.X, position.Z) then
			MovementService.sendToSpawn(session)
			return
		end
		session.guard = MovementGuard.new(position, now + Config.Safety.TeleportGraceSeconds)
	end
	local guard = session.guard :: MovementGuard.MovementGuard

	local result = MovementGuard.step(guard, now, dt, position, session.allowedSpeed)
	if result == "violation" then
		SessionService.teleport(session, guard.position)
	end
	session.trusted = result == "ok"

	local moving = guard.moved > MOVING_THRESHOLD
	local sprinting = Stamina.step(session.stamina, now, dt, session.wantsSprint, moving)
	local speed = Economy.effectiveSpeed(session.data.SpeedLevel, session.run.crystals, sprinting)
	if math.abs(humanoid.WalkSpeed - speed) > 0.01 then
		humanoid.WalkSpeed = speed
	end
	if speed >= session.allowedSpeed or now >= session.allowedUntil then
		session.allowedSpeed = speed
		session.allowedUntil = now + Config.Safety.SpeedMemorySeconds
	end
end

function MovementService.step(now: number, dt: number)
	for _, session in SessionService.all() do
		stepSession(session, now, dt)
	end
end

return MovementService
