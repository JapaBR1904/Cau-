--!strict
-- Slime feito só com peças básicas (arte original, sem modelos de terceiros).

local SlimeModel = {}

local function part(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Shape = Enum.PartType.Ball
	instance.Size = size
	instance.CFrame = cframe
	instance.Color = color
	instance.Material = Enum.Material.SmoothPlastic
	instance.Anchored = true
	instance.CanCollide = false
	instance.CanQuery = false
	instance.CanTouch = false
	instance.CastShadow = false
	instance.Parent = parent
	return instance
end

-- Origem no centro do corpo; olhos voltados para -Z (frente padrão do Roblox).
function SlimeModel.create(name: string, color: Color3): Model
	local model = Instance.new("Model")
	model.Name = name
	local body = part("Body", Vector3.new(2.4, 2.4, 2.4), CFrame.new(), color, model)
	body.Transparency = 0.25
	part("Core", Vector3.new(1.1, 1.1, 1.1), CFrame.new(0, -0.2, 0.2), color:Lerp(Color3.new(1, 1, 1), 0.5), model)
	for _, side in { -1, 1 } do
		local eye = Color3.fromRGB(25, 25, 35)
		part("Eye", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0.45 * side, 0.25, -1), eye, model)
		part("Shine", Vector3.new(0.18, 0.18, 0.18), CFrame.new(0.38 * side, 0.36, -1.2), Color3.new(1, 1, 1), model)
	end
	model.PrimaryPart = body
	return model
end

return SlimeModel
