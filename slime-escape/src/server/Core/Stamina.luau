--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Stamina = {}

export type Stamina = { value: number, sprinting: boolean, regenAt: number }

function Stamina.new(): Stamina
	return { value = Config.Stamina.Max, sprinting = false, regenAt = 0 }
end

-- Avança o tempo e devolve se o jogador está correndo neste passo.
function Stamina.step(self: Stamina, now: number, dt: number, wantsSprint: boolean, moving: boolean): boolean
	local rules = Config.Stamina
	if not wantsSprint or self.value <= 0 then
		self.sprinting = false
	elseif not self.sprinting and self.value >= rules.MinToStart then
		self.sprinting = true
	end

	if self.sprinting and moving then
		self.value = math.max(0, self.value - rules.DrainPerSecond * dt)
		self.regenAt = now + rules.RegenDelay
	elseif now >= self.regenAt then
		self.value = math.min(rules.Max, self.value + rules.RegenPerSecond * dt)
	end
	return self.sprinting
end

return Stamina
