--!strict
-- Compra de velocidade na plataforma de treino. O cliente não informa preço nem nível.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Economy = require(ReplicatedStorage.Shared.Economy)
local MapBuilder = require(script.Parent.Parent.World.MapBuilder)
local SessionService = require(script.Parent.SessionService)

local UpgradeService = {}

function UpgradeService.buySpeed(session: SessionService.Session)
	local data = session.data
	local cost = Economy.speedCost(data.SpeedLevel)
	if not cost then
		SessionService.feedback(session, "maxLevel")
	elseif data.Coins < cost then
		SessionService.feedback(session, "notEnough", { coins = cost - data.Coins })
	else
		data.Coins -= cost
		data.SpeedLevel += 1
		SessionService.feedback(session, "upgraded", { level = data.SpeedLevel })
	end
end

function UpgradeService.start(world: MapBuilder.World)
	world.upgradePrompt.Triggered:Connect(function(player: Player)
		local session = SessionService.get(player)
		if session and SessionService.canUsePrompt(session, world.upgradePrompt) then
			UpgradeService.buySpeed(session)
		end
	end)
end

return UpgradeService
