--!strict
-- Constrói o mapa inicial a partir de CaveLayout, só com peças básicas.
-- Não faz yield: o SpawnLocation existe antes de o primeiro personagem nascer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CaveLayout = require(ReplicatedStorage.Shared.CaveLayout)
local Config = require(ReplicatedStorage.Shared.Config)
local SlimeModel = require(ReplicatedStorage.Shared.SlimeModel)

local MapBuilder = {}

export type CrystalNode = { part: BasePart, position: Vector3, tier: number }
export type World = {
	folder: Folder,
	spawnPosition: Vector3,
	monsterSpawn: Vector3,
	patrol: { Vector3 },
	crystals: { CrystalNode },
	upgradePrompt: ProximityPrompt,
	slimePrompt: ProximityPrompt,
}

local HUB = CaveLayout.Hub
local CELL = CaveLayout.CellSize
local WALL_HEIGHT = CaveLayout.WallHeight
local CAVE_WIDTH = CaveLayout.Width * CELL
local CAVE_DEPTH = CaveLayout.Height * CELL

local TIER_STYLE = {
	{ color = Color3.fromRGB(90, 200, 255), size = Vector3.new(1.4, 2.6, 1.4) },
	{ color = Color3.fromRGB(190, 110, 255), size = Vector3.new(1.7, 3.4, 1.7) },
	{ color = Color3.fromRGB(255, 200, 70), size = Vector3.new(2, 4.2, 2) },
}

type BlockOptions = { material: Enum.Material?, collide: boolean?, transparency: number?, shape: Enum.PartType? }

local function block(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	parent: Instance,
	options: BlockOptions?
): Part
	local settings: BlockOptions = options or {}
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Shape = settings.shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = settings.material or Enum.Material.SmoothPlastic
	part.Transparency = settings.transparency or 0
	part.CanCollide = settings.collide ~= false
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Texto traduzido no cliente (LocalizationController procura a tag "Localized").
local function sign(key: string, position: Vector3, color: Color3, parent: Instance)
	local anchor = block("Sign_" .. key, Vector3.new(1, 1, 1), CFrame.new(position), color, parent, {
		collide = false,
		transparency = 1,
	})
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(26, 5)
	gui.MaxDistance = 220
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.2
	label.Text = ""
	label:SetAttribute("TextKey", key)
	label:AddTag("Localized")
	label.Parent = gui
	gui.Parent = anchor
end

local function prompt(name: string, holdSeconds: number, parent: Instance): ProximityPrompt
	local instance = Instance.new("ProximityPrompt")
	instance.Name = name
	instance.HoldDuration = holdSeconds
	instance.MaxActivationDistance = 10
	instance.RequiresLineOfSight = false
	instance.KeyboardKeyCode = Enum.KeyCode.E
	instance.GamepadKeyCode = Enum.KeyCode.ButtonX
	instance.Parent = parent
	return instance
end

local function buildHub(parent: Instance): ProximityPrompt
	local centerZ = (HUB.MinZ + HUB.MaxZ) / 2
	local depth = HUB.MaxZ - HUB.MinZ
	local width = HUB.HalfWidth * 2

	block(
		"Ground",
		Vector3.new(width, 4, depth),
		CFrame.new(0, -2, centerZ),
		Color3.fromRGB(105, 190, 95),
		parent,
		{ material = Enum.Material.Grass }
	)
	block(
		"Path",
		Vector3.new(20, 0.2, depth - 20),
		CFrame.new(0, 0.05, centerZ - 10),
		Color3.fromRGB(205, 175, 125),
		parent,
		{ material = Enum.Material.Sand, collide = false }
	)
	block(
		"SafeLine",
		Vector3.new(width, 0.3, 2),
		CFrame.new(0, 0.1, HUB.SafeMinZ),
		Color3.fromRGB(90, 255, 150),
		parent,
		{ material = Enum.Material.Neon, collide = false }
	)

	-- Cerca visível e parede invisível alta, para ninguém cair do mapa.
	local wood = Color3.fromRGB(135, 95, 60)
	local edges = {
		{ size = Vector3.new(width, 1, 2), position = Vector3.new(0, 0, HUB.MaxZ + 1) },
		{ size = Vector3.new(2, 1, depth), position = Vector3.new(HUB.HalfWidth + 1, 0, centerZ) },
		{ size = Vector3.new(2, 1, depth), position = Vector3.new(-HUB.HalfWidth - 1, 0, centerZ) },
	}
	for _, edge in edges do
		local fence = Vector3.new(edge.size.X, 4, edge.size.Z)
		block("Fence", fence, CFrame.new(edge.position + Vector3.new(0, 2, 0)), wood, parent, {
			material = Enum.Material.WoodPlanks,
		})
		local barrier = Vector3.new(edge.size.X, 60, edge.size.Z)
		block("Barrier", barrier, CFrame.new(edge.position + Vector3.new(0, 30, 0)), wood, parent, {
			transparency = 1,
		})
	end

	for _, spot in { { -48, 20 }, { -50, 55 }, { -40, 88 }, { 48, 18 }, { 50, 70 }, { 38, 90 } } do
		local x, z = spot[1], spot[2]
		block("Trunk", Vector3.new(3, 12, 3), CFrame.new(x, 6, z), wood, parent, { material = Enum.Material.Wood })
		block("Leaves", Vector3.new(14, 14, 14), CFrame.new(x, 16, z), Color3.fromRGB(80, 200, 130), parent, {
			shape = Enum.PartType.Ball,
			collide = false,
		})
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(16, 1, 16)
	spawn.CFrame = CFrame.new(0, 0.5, 65)
	spawn.Color = Color3.fromRGB(245, 245, 255)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Parent = parent

	local pad = block(
		"TrainingPad",
		Vector3.new(12, 1, 12),
		CFrame.new(32, 0.5, 40),
		Color3.fromRGB(255, 170, 60),
		parent,
		{ material = Enum.Material.Neon }
	)
	sign("signSafe", Vector3.new(0, 16, 50), Color3.fromRGB(120, 255, 170), parent)
	sign("signUpgrade", Vector3.new(32, 11, 40), Color3.fromRGB(255, 200, 110), parent)
	sign("signCave", Vector3.new(0, 30, 2), Color3.fromRGB(255, 110, 130), parent)

	local upgradePrompt = prompt("UpgradePrompt", 0.3, pad)
	upgradePrompt:SetAttribute("TextKey", "promptTrain")
	return upgradePrompt
end

local function buildCave(parent: Instance)
	local rock = Color3.fromRGB(88, 76, 112)
	local center = CFrame.new(0, 0, -CAVE_DEPTH / 2)
	block(
		"CaveFloor",
		Vector3.new(CAVE_WIDTH, 4, CAVE_DEPTH),
		center * CFrame.new(0, -2, 0),
		Color3.fromRGB(70, 62, 92),
		parent,
		{ material = Enum.Material.Slate }
	)
	block(
		"CaveRoof",
		Vector3.new(CAVE_WIDTH, 4, CAVE_DEPTH),
		center * CFrame.new(0, WALL_HEIGHT + 2, 0),
		Color3.fromRGB(60, 52, 80),
		parent,
		{ material = Enum.Material.Slate }
	)

	-- Paredes vizinhas na mesma linha viram uma peça só (menos peças = melhor no celular).
	for row = 1, CaveLayout.Height do
		local col = 1
		while col <= CaveLayout.Width do
			if CaveLayout.isFloor(col, row) then
				col += 1
				continue
			end
			local first = col
			while col <= CaveLayout.Width and not CaveLayout.isFloor(col, row) do
				col += 1
			end
			local length = col - first
			local x, z = CaveLayout.toWorld(first, row)
			local shade = ((first * 7 + row * 13) % 5) / 40
			block(
				"Wall",
				Vector3.new(length * CELL, WALL_HEIGHT, CELL),
				CFrame.new(x + (length - 1) * CELL / 2, WALL_HEIGHT / 2, z),
				rock:Lerp(Color3.new(0, 0, 0), shade),
				parent,
				{ material = Enum.Material.Slate }
			)
		end
	end

	-- Cogumelos luminosos: iluminam e servem de referência para o jogador se orientar.
	for row = 1, CaveLayout.Height do
		for col = 1, CaveLayout.Width do
			if CaveLayout.isFloor(col, row) and (col * 3 + row * 5) % 7 == 0 then
				local x, z = CaveLayout.toWorld(col, row)
				local glow = Color3.fromHSV(0.45 + 0.35 * (1 - row / CaveLayout.Height), 0.6, 1)
				local base = CFrame.new(x + 6.3, 0, z + 6.3)
				block("Stem", Vector3.new(0.6, 2.4, 0.6), base * CFrame.new(0, 1.2, 0), rock, parent, {
					collide = false,
				})
				local cap = block("Cap", Vector3.new(2.6, 2.6, 2.6), base * CFrame.new(0, 2.6, 0), glow, parent, {
					shape = Enum.PartType.Ball,
					material = Enum.Material.Neon,
					collide = false,
				})
				local light = Instance.new("PointLight")
				light.Color = glow
				light.Range = 26
				light.Brightness = 1.4
				light.Shadows = false
				light.Parent = cap
			end
		end
	end
end

local function buildCrystals(parent: Instance): { CrystalNode }
	local nodes: { CrystalNode } = {}
	for _, spot in CaveLayout.findAll("123") do
		local tier = tonumber(spot.symbol) :: number
		local style = TIER_STYLE[tier]
		local position = Vector3.new(spot.x, 2.4, spot.z)
		local part = block(
			"Crystal",
			style.size,
			CFrame.new(position) * CFrame.Angles(math.rad(12), math.rad(45), math.rad(10)),
			style.color,
			parent,
			{ material = Enum.Material.Neon, collide = false }
		)
		local node: CrystalNode = { part = part, position = position, tier = tier }
		table.insert(nodes, node)
	end
	return nodes
end

local function buildSlimeSpot(parent: Instance): ProximityPrompt
	local spot = CaveLayout.findAll("S")[1]
	local pedestal = block(
		"SlimePedestal",
		Vector3.new(5, 0.4, 5), -- baixo o bastante para o monstro passar por cima
		CFrame.new(spot.x, 0.2, spot.z),
		Color3.fromRGB(120, 105, 150),
		parent,
		{ material = Enum.Material.Marble }
	)
	local model = SlimeModel.create("WildSlime", Config.Slimes.glub.Color)
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			-- Gira meia volta: o slime olha para quem chega pela entrada.
			child.CFrame = CFrame.new(spot.x, 1.6, spot.z) * CFrame.Angles(0, math.pi, 0) * child.CFrame
		end
	end
	model.Parent = parent
	sign("slimeName", Vector3.new(spot.x, 6, spot.z), Config.Slimes.glub.Color, parent)

	local rescue = prompt("SlimePrompt", 0.8, pedestal)
	rescue:SetAttribute("TextKey", "promptRescue")
	rescue:SetAttribute("SlimeId", "glub")
	return rescue
end

function MapBuilder.build(): World
	local folder = Instance.new("Folder")
	folder.Name = "Map"

	local upgradePrompt = buildHub(folder)
	buildCave(folder)
	local crystals = buildCrystals(folder)
	local slimePrompt = buildSlimeSpot(folder)

	local patrol = {}
	for _, spot in CaveLayout.findAll("PM") do
		table.insert(patrol, Vector3.new(spot.x, 0, spot.z))
	end
	local monster = CaveLayout.findAll("M")[1]

	folder.Parent = workspace
	return {
		folder = folder,
		spawnPosition = Vector3.new(0, 4, 65),
		monsterSpawn = Vector3.new(monster.x, 0, monster.z),
		patrol = patrol,
		crystals = crystals,
		upgradePrompt = upgradePrompt,
		slimePrompt = slimePrompt,
	}
end

return MapBuilder
