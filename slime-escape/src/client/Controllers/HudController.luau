--!strict
-- HUD: moedas, velocidade, carga, fôlego, dica contextual, avisos e borda de perigo.
-- Só lê atributos que o servidor escreve no Player.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local LocalizationController = require(script.Parent.LocalizationController)

local HudController = {}

local player = Players.LocalPlayer
local text = LocalizationController.text
local Feedback = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Feedback") :: RemoteEvent

local PANEL = Color3.fromRGB(32, 28, 50)
local WHITE = Color3.new(1, 1, 1)
local GOOD = Color3.fromRGB(110, 255, 150)
local BAD = Color3.fromRGB(255, 95, 105)
local INFO = Color3.fromRGB(255, 220, 110)
local TOAST_COLORS: { [string]: Color3 } = {
	banked = GOOD,
	bankedChased = GOOD,
	slimeSaved = GOOD,
	upgraded = GOOD,
	caught = BAD,
	caughtEmpty = BAD,
	notEnough = BAD,
	temporary = BAD,
}
local MAX_TOASTS = 3

local function number(name: string): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function panel(name: string, size: UDim2, position: UDim2, anchor: Vector2, parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.Position = position
	frame.AnchorPoint = anchor
	frame.BackgroundColor3 = PANEL
	frame.BackgroundTransparency = 0.25
	frame.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = frame
	frame.Parent = parent
	return frame
end

local function label(name: string, textSize: number, color: Color3, parent: Instance): TextLabel
	local instance = Instance.new("TextLabel")
	instance.Name = name
	instance.Size = UDim2.new(1, -20, 1, 0)
	instance.Position = UDim2.fromOffset(10, 0)
	instance.BackgroundTransparency = 1
	instance.Font = Enum.Font.FredokaOne
	instance.TextSize = textSize
	instance.TextColor3 = color
	instance.TextStrokeTransparency = 0.6
	instance.Text = ""
	-- Encolhe em vez de cortar quando a tradução é mais longa.
	instance.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = textSize
	limit.MinTextSize = 10
	limit.Parent = instance
	instance.Parent = parent
	return instance
end

local function createVignette(parent: Instance): { Frame }
	local edges = {}
	for _, edge in
		{
			{ size = UDim2.fromScale(1, 0.18), position = UDim2.fromScale(0, 0), rotation = 90 },
			{ size = UDim2.fromScale(1, 0.18), position = UDim2.fromScale(0, 0.82), rotation = -90 },
			{ size = UDim2.fromScale(0.12, 1), position = UDim2.fromScale(0, 0), rotation = 0 },
			{ size = UDim2.fromScale(0.12, 1), position = UDim2.fromScale(0.88, 0), rotation = 180 },
		}
	do
		local frame = Instance.new("Frame")
		frame.Name = "Danger"
		frame.Size = edge.size
		frame.Position = edge.position
		frame.BorderSizePixel = 0
		frame.BackgroundColor3 = Color3.fromRGB(255, 30, 50)
		frame.BackgroundTransparency = 1
		frame.ZIndex = 0
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = edge.rotation
		gradient.Transparency = NumberSequence.new(0.2, 1)
		gradient.Parent = frame
		frame.Parent = parent
		table.insert(edges, frame)
	end
	return edges
end

function HudController.start()
	local playerGui = player:WaitForChild("PlayerGui")

	local overlay = Instance.new("ScreenGui")
	overlay.Name = "DangerGui"
	overlay.ResetOnSpawn = false
	overlay.IgnoreGuiInset = true
	overlay.DisplayOrder = -1
	local danger = createVignette(overlay)
	overlay.Parent = playerGui

	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false

	-- Um único fator de escala mantém a HUD proporcional do celular ao monitor grande.
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = root
	local statsColumn = Instance.new("Frame")
	statsColumn.Name = "Stats"
	statsColumn.BackgroundTransparency = 1
	statsColumn.Size = UDim2.fromOffset(230, 94)
	statsColumn.Parent = root
	local function resize()
		local size = gui.AbsoluteSize
		scale.Scale = math.clamp(math.min(size.X / 1100, size.Y / 700), 0.75, 1.3)
		-- Compensa a escala para que o Root continue cobrindo a tela inteira.
		root.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
		-- No celular fica acima do direcional; no computador, abaixo da janela de chat.
		statsColumn.Position = UDim2.new(0, 14, if size.Y <= 500 then 0.12 else 0.45, 0)
	end

	local coinsPanel = panel("Coins", UDim2.fromOffset(230, 46), UDim2.fromOffset(0, 0), Vector2.zero, statsColumn)
	local coinsLabel = label("Value", 26, Color3.fromRGB(255, 215, 80), coinsPanel)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Left
	local coinsScale = Instance.new("UIScale")
	coinsScale.Parent = coinsPanel
	local speedPanel = panel("Speed", UDim2.fromOffset(230, 40), UDim2.fromOffset(0, 54), Vector2.zero, statsColumn)
	local speedLabel = label("Value", 20, Color3.fromRGB(120, 215, 255), speedPanel)
	speedLabel.TextXAlignment = Enum.TextXAlignment.Left

	local hintPanel = panel("Hint", UDim2.fromOffset(470, 40), UDim2.new(0.5, 0, 0, 10), Vector2.new(0.5, 0), root)
	local hintLabel = label("Value", 21, WHITE, hintPanel)
	local carryPanel = panel("Carry", UDim2.fromOffset(330, 36), UDim2.new(0.5, 0, 0, 56), Vector2.new(0.5, 0), root)
	local carryLabel = label("Value", 19, Color3.fromRGB(215, 170, 255), carryPanel)

	local staminaPanel =
		panel("Stamina", UDim2.fromOffset(300, 18), UDim2.new(0.5, 0, 1, -24), Vector2.new(0.5, 1), root)
	local staminaFill = panel("Fill", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), Vector2.zero, staminaPanel)
	staminaFill.BackgroundTransparency = 0

	local toasts = Instance.new("Frame")
	toasts.Name = "Toasts"
	toasts.BackgroundTransparency = 1
	toasts.AnchorPoint = Vector2.new(0.5, 0)
	toasts.Position = UDim2.new(0.5, 0, 0, 104)
	toasts.Size = UDim2.fromOffset(620, 150)
	toasts.Parent = root
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 4)
	list.Parent = toasts

	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	gui.Parent = playerGui

	local shownCoins = number("Coins")

	local function hintKey(): (string, Color3)
		if player:GetAttribute("DataStatus") == "loading" or player:GetAttribute("DataStatus") == nil then
			return "loading", WHITE
		elseif player:GetAttribute("Hunted") == true then
			return "hintChased", BAD
		elseif player:GetAttribute("CarriedSlime") ~= nil then
			return "hintSlime", GOOD
		elseif number("Crystals") > 0 then
			return "hintCarry", INFO
		end
		local cost = Economy.speedCost(number("SpeedLevel"))
		if cost and number("Coins") >= cost then
			return "hintUpgrade", INFO
		end
		return "hintStart", WHITE
	end

	local function refresh()
		local coins, level = number("Coins"), number("SpeedLevel")
		coinsLabel.Text = `{text("coins")}: {coins}`
		speedLabel.Text = `{text("speedLevel", { level = level })}  ({Economy.walkSpeed(level)})`
		if coins > shownCoins then
			coinsScale.Scale = 1.25
			TweenService:Create(coinsScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		shownCoins = coins

		local crystals = number("Crystals")
		carryPanel.Visible = crystals > 0
		carryLabel.Text =
			text("carrying", { count = crystals, max = Config.Loot.Capacity, value = number("CarryValue") })

		local key, color = hintKey()
		hintLabel.Text = text(key)
		hintLabel.TextColor3 = color

		local ratio = if player:GetAttribute("Stamina") == nil then 1 else number("Stamina") / Config.Stamina.Max
		staminaFill.Size = UDim2.fromScale(ratio, 1)
		staminaFill.BackgroundColor3 = BAD:Lerp(Color3.fromRGB(90, 220, 255), ratio)
	end

	local wasHunted = false
	local function refreshDanger()
		local hunted = player:GetAttribute("Hunted") == true
		if hunted == wasHunted then
			return
		end
		wasHunted = hunted
		for _, frame in danger do
			TweenService:Create(frame, TweenInfo.new(0.3), { BackgroundTransparency = if hunted then 0.35 else 1 })
				:Play()
		end
	end

	player.AttributeChanged:Connect(function()
		refresh()
		refreshDanger()
	end)
	refresh()

	local order = 0
	Feedback.OnClientEvent:Connect(function(kind: string, params: { [string]: any }?)
		order += 1
		local current = {}
		for _, child in toasts:GetChildren() do
			if child:IsA("TextLabel") then
				table.insert(current, child)
			end
		end
		table.sort(current, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		for index = 1, #current - MAX_TOASTS + 1 do
			current[index]:Destroy()
		end

		local toast = label("Toast", 27, TOAST_COLORS[kind] or INFO, toasts)
		toast.LayoutOrder = order
		toast.Size = UDim2.new(1, 0, 0, 34)
		toast.Text = text(kind, params)
		task.delay(if kind == "temporary" then 10 else 3, function()
			toast:Destroy()
		end)
	end)
end

return HudController
