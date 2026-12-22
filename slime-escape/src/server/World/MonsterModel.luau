--!strict
-- Grumo: massa de rocha viva que mora na caverna (criação original, só peças básicas).
-- A raiz colide e anda; o corpo é visual e balança no cliente pela solda "BodyWeld".

local MonsterModel = {}

local ROOT_SIZE = 4
local HIP_HEIGHT = 1

MonsterModel.RootHeight = HIP_HEIGHT + ROOT_SIZE / 2 -- altura do centro da raiz acima do chão

local function visual(name: string, size: Vector3, color: Color3, material: Enum.Material, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.Parent = parent
	return part
end

local function weld(name: string, part0: BasePart, part1: BasePart, offset: CFrame)
	part1.CFrame = part0.CFrame * offset
	local joint = Instance.new("Weld")
	joint.Name = name
	joint.Part0 = part0
	joint.Part1 = part1
	joint.C0 = offset
	joint.Parent = part0
end

function MonsterModel.create(position: Vector3): Model
	local model = Instance.new("Model")
	model.Name = "Grumo"

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(ROOT_SIZE, ROOT_SIZE, ROOT_SIZE)
	root.CFrame = CFrame.new(position.X, MonsterModel.RootHeight, position.Z)
	root.Transparency = 1
	root.CanTouch = false
	root.Parent = model

	local skin = Color3.fromRGB(74, 44, 96)
	local body = visual("Body", Vector3.new(8, 8, 8), skin, Enum.Material.Slate, model)
	body.Shape = Enum.PartType.Ball
	weld("BodyWeld", root, body, CFrame.new(0, 1.6, 0))

	local mouth =
		visual("Mouth", Vector3.new(4.6, 2.2, 1), Color3.fromRGB(25, 8, 20), Enum.Material.SmoothPlastic, model)
	weld("MouthWeld", body, mouth, CFrame.new(0, -1, -3.5))
	for index = -2, 2 do
		local tooth =
			visual("Tooth", Vector3.new(0.6, 1, 0.5), Color3.fromRGB(240, 235, 210), Enum.Material.SmoothPlastic, model)
		weld("ToothWeld", body, tooth, CFrame.new(index * 0.9, -0.3, -4))
	end
	for _, side in { -1, 1 } do
		local eye = visual("Eye", Vector3.new(1.5, 1.5, 1.5), Color3.fromRGB(255, 190, 60), Enum.Material.Neon, model)
		eye.Shape = Enum.PartType.Ball
		weld("EyeWeld", body, eye, CFrame.new(side * 1.6, 1.4, -3.3))

		local horn = visual("Horn", Vector3.new(1, 3.4, 1), Color3.fromRGB(150, 130, 160), Enum.Material.Slate, model)
		weld("HornWeld", body, horn, CFrame.new(side * 2.4, 4, 0) * CFrame.Angles(0, 0, math.rad(-25 * side)))

		local foot = visual("Foot", Vector3.new(2.6, 1.6, 3.2), skin, Enum.Material.Slate, model)
		weld("FootWeld", root, foot, CFrame.new(side * 1.9, -2.2, -0.3))
	end

	local light = Instance.new("PointLight")
	light.Name = "Glow"
	light.Color = Color3.fromRGB(255, 120, 60)
	light.Range = 18
	light.Brightness = 1.5
	light.Shadows = false
	light.Parent = body

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.HipHeight = HIP_HEIGHT
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.MaxHealth = math.huge
	humanoid.Health = math.huge
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.Parent = model

	model.PrimaryPart = root
	model:SetAttribute("State", "Patrol")
	model:AddTag("Monster")
	return model
end

return MonsterModel
