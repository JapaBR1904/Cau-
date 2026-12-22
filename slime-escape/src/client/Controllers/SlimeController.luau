--!strict
-- Slimes seguidores são desenhados localmente em cada cliente: custo zero de rede e de servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config)
local SlimeModel = require(ReplicatedStorage.Shared.SlimeModel)

local SlimeController = {}

local FOLLOW_OFFSET = CFrame.new(3, 0, 4)
local HEAD_OFFSET = CFrame.new(0, 3.6, 0)
local GROUND_OFFSET = -1.8 -- do centro do personagem até o centro do slime no chão

type Follower = { id: string, model: Model }
local followers: { [Player]: Follower } = {}

local function removeFollower(owner: Player)
	local follower = followers[owner]
	if follower then
		follower.model:Destroy()
		followers[owner] = nil
	end
end

local function update(owner: Player, dt: number)
	local carried = owner:GetAttribute("CarriedSlime")
	local id = carried or owner:GetAttribute("Slime")
	local root = owner.Character and owner.Character:FindFirstChild("HumanoidRootPart")
	local definition = if type(id) == "string" then Config.Slimes[id] else nil
	if type(id) ~= "string" or not definition or not root or not root:IsA("BasePart") then
		removeFollower(owner)
		return
	end

	local follower = followers[owner]
	if not follower or follower.id ~= id then
		removeFollower(owner)
		local created: Follower = { id = id, model = SlimeModel.create(`Slime_{owner.UserId}`, definition.Color) }
		created.model:PivotTo(root.CFrame)
		created.model.Parent = workspace
		followers[owner] = created
		follower = created
	end

	local bounce = math.abs(math.sin(os.clock() * 7)) * 0.7
	if carried then
		follower.model:PivotTo(root.CFrame * HEAD_OFFSET * CFrame.new(0, bounce * 0.3, 0))
		return
	end
	local goal = root.CFrame * FOLLOW_OFFSET * CFrame.new(0, GROUND_OFFSET + bounce, 0)
	local current = follower.model:GetPivot()
	if (current.Position - goal.Position).Magnitude > 40 then
		follower.model:PivotTo(goal) -- o dono foi teleportado
	else
		follower.model:PivotTo(current:Lerp(goal, 1 - math.exp(-8 * dt)))
	end
end

function SlimeController.start()
	Players.PlayerRemoving:Connect(removeFollower)
	RunService.RenderStepped:Connect(function(dt)
		for _, owner in Players:GetPlayers() do
			update(owner, dt)
		end
	end)
end

return SlimeController
