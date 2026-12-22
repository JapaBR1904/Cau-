--!strict
-- Traduz textos do mundo no idioma de cada jogador. O servidor só marca a chave ("TextKey").

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Economy = require(ReplicatedStorage.Shared.Economy)
local Strings = require(ReplicatedStorage.Shared.Strings)

local LocalizationController = {}

local player = Players.LocalPlayer
local language = Strings.languageFor(player.LocaleId)

function LocalizationController.text(key: string, params: { [string]: any }?): string
	return Strings.get(language, key, params)
end

local function translateLabel(instance: Instance)
	local key = instance:GetAttribute("TextKey")
	if instance:IsA("TextLabel") and type(key) == "string" then
		instance.Text = LocalizationController.text(key)
	end
end

local function translatePrompt(prompt: ProximityPrompt)
	local key = prompt:GetAttribute("TextKey")
	if type(key) ~= "string" then
		return
	end
	prompt.ActionText = LocalizationController.text(key)
	if key == "promptTrain" then
		local level = player:GetAttribute("SpeedLevel")
		local cost = Economy.speedCost(if type(level) == "number" then level else 0)
		prompt.ObjectText = if cost
			then LocalizationController.text("promptTrainCost", { coins = cost })
			else LocalizationController.text("promptTrainMax")
	else
		prompt.ObjectText = LocalizationController.text("slimeName")
	end
end

function LocalizationController.start()
	for _, instance in CollectionService:GetTagged("Localized") do
		translateLabel(instance)
	end
	CollectionService:GetInstanceAddedSignal("Localized"):Connect(translateLabel)

	local visiblePrompt: ProximityPrompt? = nil
	local function onShown(prompt: ProximityPrompt)
		visiblePrompt = prompt
		translatePrompt(prompt)
	end
	ProximityPromptService.PromptShown:Connect(onShown)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		if visiblePrompt == prompt then
			visiblePrompt = nil
		end
	end)
	-- O preço muda enquanto o jogador ainda está em cima da plataforma.
	player:GetAttributeChangedSignal("SpeedLevel"):Connect(function()
		if visiblePrompt then
			translatePrompt(visiblePrompt :: ProximityPrompt)
		end
	end)
end

return LocalizationController
