--!strict
-- Correr: segurar Shift (teclado) ou L2 (controle); no toque, o botão liga e desliga.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local LocalizationController = require(script.Parent.LocalizationController)

local SprintController = {}

local SprintRequest = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SprintRequest") :: RemoteEvent
local SPRINT_KEYS = {
	[Enum.KeyCode.LeftShift] = true,
	[Enum.KeyCode.RightShift] = true,
	[Enum.KeyCode.ButtonL2] = true,
}
local IDLE_COLOR = Color3.fromRGB(40, 36, 60)
local ACTIVE_COLOR = Color3.fromRGB(255, 160, 50)

local wants = false
local touchButton: TextButton? = nil

local function setSprint(value: boolean)
	if wants == value then
		return
	end
	wants = value
	SprintRequest:FireServer(value)
	if touchButton then
		touchButton.BackgroundColor3 = if value then ACTIVE_COLOR else IDLE_COLOR
	end
end

local function createTouchButton()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "SprintGui"
	gui.ResetOnSpawn = false

	local button = Instance.new("TextButton")
	button.Name = "Sprint"
	button.AnchorPoint = Vector2.new(1, 1)
	button.BackgroundColor3 = IDLE_COLOR
	button.BackgroundTransparency = 0.25
	button.Font = Enum.Font.FredokaOne
	button.Text = LocalizationController.text("sprint")
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextScaled = true
	button.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = button
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.12, 0)
	padding.PaddingRight = UDim.new(0.12, 0)
	padding.PaddingTop = UDim.new(0.3, 0)
	padding.PaddingBottom = UDim.new(0.3, 0)
	padding.Parent = button

	-- Fica à esquerda do botão de pulo padrão, que tem 70 px em telas pequenas e 120 px nas grandes.
	local function layout()
		local small = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) <= 500
		button.Size = if small then UDim2.fromOffset(74, 74) else UDim2.fromOffset(110, 110)
		button.Position = if small then UDim2.new(1, -108, 1, -18) else UDim2.new(1, -190, 1, -90)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()

	button.Activated:Connect(function()
		setSprint(not wants)
	end)
	touchButton = button
	gui.Parent = playerGui
end

function SprintController.start()
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and SPRINT_KEYS[input.KeyCode] then
			setSprint(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if SPRINT_KEYS[input.KeyCode] then
			setSprint(false)
		end
	end)
	-- Ao trocar de janela o InputEnded pode não chegar.
	UserInputService.WindowFocusReleased:Connect(function()
		setSprint(false)
	end)
	-- Pedidos feitos antes de os dados carregarem são ignorados pelo servidor: reenvia.
	Players.LocalPlayer:GetAttributeChangedSignal("DataStatus"):Connect(function()
		if wants then
			SprintRequest:FireServer(true)
		end
	end)
	if UserInputService.TouchEnabled then
		createTouchButton()
	end
end

return SprintController
