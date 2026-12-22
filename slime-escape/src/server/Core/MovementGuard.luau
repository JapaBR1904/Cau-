--!strict
-- O cliente controla a física do próprio personagem, então o servidor confere o deslocamento.
-- Usa um orçamento de distância: tolera picos de latência, mas limita a velocidade média.
-- Enquanto não confia na posição (`trusted == false`), o jogador não coleta nem deposita.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local CaveLayout = require(ReplicatedStorage.Shared.CaveLayout)

local MovementGuard = {}

local WALL_MARGIN = 2.5
local SHORT_STEP = 4 -- passos menores não atravessam uma parede de 16 studs

export type MovementGuard = {
	position: Vector3, -- última posição aceita
	budget: number,
	graceUntil: number,
	violations: number,
	moved: number, -- distância horizontal do último passo aceito
}

export type Result = "ok" | "grace" | "violation"

function MovementGuard.new(position: Vector3, graceUntil: number): MovementGuard
	return { position = position, budget = 0, graceUntil = graceUntil, violations = 0, moved = 0 }
end

-- O servidor moveu o personagem: a nova posição vira a referência.
function MovementGuard.reset(self: MovementGuard, position: Vector3, graceUntil: number)
	self.position = position
	self.graceUntil = graceUntil
	self.budget = 0
	self.moved = 0
end

function MovementGuard.step(self: MovementGuard, now: number, dt: number, position: Vector3, maxSpeed: number): Result
	local allowed = maxSpeed * Config.Safety.SpeedTolerance
	self.budget = math.min(allowed * Config.Safety.BurstSeconds, self.budget + allowed * dt)
	self.moved = 0
	if now < self.graceUntil then
		return "grace"
	end

	local dx, dz = position.X - self.position.X, position.Z - self.position.Z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance > SHORT_STEP then
		-- Salto grande (latência ou exploit): cobra o caminho andando, não a linha reta pela parede.
		distance =
			math.max(distance, CaveLayout.walkingDistance(self.position.X, self.position.Z, position.X, position.Z))
	end
	-- `not (a <= b)` também reprova NaN.
	if not (distance <= self.budget) or not CaveLayout.isPlayable(position.X, position.Y, position.Z, WALL_MARGIN) then
		self.violations += 1
		return "violation"
	end
	self.budget -= distance
	self.moved = distance
	self.position = position
	return "ok"
end

return MovementGuard
