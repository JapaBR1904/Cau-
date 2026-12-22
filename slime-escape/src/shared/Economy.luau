--!strict
-- Fórmulas puras, usadas pelo servidor (autoridade) e pela HUD (exibição).

local Config = require(script.Parent.Config)

local Economy = {}

function Economy.walkSpeed(level: number): number
	return Config.Movement.BaseWalkSpeed + Config.Movement.SpeedPerLevel * level
end

function Economy.loadFactor(crystals: number): number
	return math.max(0.5, 1 - Config.Movement.LoadPenaltyPerCrystal * crystals)
end

function Economy.effectiveSpeed(level: number, crystals: number, sprinting: boolean): number
	local multiplier = if sprinting then Config.Movement.SprintMultiplier else 1
	return Economy.walkSpeed(level) * Economy.loadFactor(crystals) * multiplier
end

-- Custo para ir de `level` para `level + 1`; nil quando já está no máximo.
function Economy.speedCost(level: number): number?
	if level >= Config.Movement.MaxSpeedLevel then
		return nil
	end
	return math.floor(Config.Upgrade.SpeedBaseCost * Config.Upgrade.SpeedCostGrowth ^ level + 0.5)
end

function Economy.slimeBonus(slimes: { [string]: boolean }): number
	local bonus = 0
	for id, owned in slimes do
		local definition = Config.Slimes[id]
		if owned and definition then
			bonus += definition.CoinBonus
		end
	end
	return bonus
end

-- Bônus são somados (não multiplicados) para a economia continuar previsível.
function Economy.payout(value: number, chased: boolean, slimeBonus: number): number
	local multiplier = 1 + slimeBonus + (if chased then Config.Reward.ChaseBonus else 0)
	return math.floor(value * multiplier + 0.5)
end

return Economy
