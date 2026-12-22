--!strict
-- Só aparência: balanço do corpo, cor dos olhos por estado e tremor de câmera quando ele chega perto.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MonsterController = {}

local player = Players.LocalPlayer
local EYE_COLORS: { [string]: Color3 } = {
	Patrol = Color3.fromRGB(255, 190, 60),
	Alert = Color3.fromRGB(255, 255, 255),
	Chase = Color3.fromRGB(255, 40, 50),
	Search = Color3.fromRGB(255, 120, 40),
	Rest = Color3.fromRGB(90, 120, 200),
}
local BOUNCE_SPEED: { [string]: number } = { Patrol = 5, Alert = 24, Chase = 13, Search = 8, Rest = 2 }
local SHAKE_RANGE = 40

local restOffsets: { [Weld]: CFrame } = {}
local phases: { [Model]: number } = {}

local function animate(monster: Model, dt: number)
	local state = monster:GetAttribute("State")
	if type(state) ~= "string" then
		return
	end
	local root = monster:FindFirstChild("HumanoidRootPart")
	local joint = root and root:FindFirstChild("BodyWeld")
	if not joint or not joint:IsA("Weld") then
		return -- o modelo ainda está replicando
	end
	if not restOffsets[joint] then
		restOffsets[joint] = joint.C0
		joint.Destroying:Connect(function()
			restOffsets[joint] = nil
			phases[monster] = nil
		end)
	end

	local phase = (phases[monster] or 0) + dt * (BOUNCE_SPEED[state] or 5)
	phases[monster] = phase
	joint.C0 = restOffsets[joint]
		* CFrame.new(0, math.abs(math.sin(phase)) * 0.8, 0)
		* CFrame.Angles(0, 0, math.sin(phase) * 0.08)

	for _, child in monster:GetChildren() do
		if child.Name == "Eye" and child:IsA("BasePart") then
			child.Color = EYE_COLORS[state] or EYE_COLORS.Patrol
		end
	end
end

local function shakeCamera()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid then
		return
	end
	local intensity = 0
	if player:GetAttribute("Hunted") == true then
		for _, monster in CollectionService:GetTagged("Monster") do
			if monster:IsA("Model") then
				local distance = (monster:GetPivot().Position - character:GetPivot().Position).Magnitude
				intensity = math.max(intensity, 1 - distance / SHAKE_RANGE)
			end
		end
	end
	local time = os.clock()
	humanoid.CameraOffset = if intensity > 0
		then Vector3.new(math.noise(time * 9, 0), math.noise(0, time * 9), 0) * intensity * 0.7
		else Vector3.zero
end

function MonsterController.start()
	RunService.RenderStepped:Connect(function(dt)
		for _, monster in CollectionService:GetTagged("Monster") do
			if monster:IsA("Model") then
				animate(monster, dt)
			end
		end
		shakeCamera()
	end)
end

return MonsterController
