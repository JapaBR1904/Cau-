--!strict
-- Decisões do monstro, sem tocar em Instances. MonsterService traduz o resultado em movimento.
--
-- Patrol -> Alert (aviso) -> Chase -> Search (perdeu de vista) -> Patrol
--                              '-> Rest (capturou, cansou ou o alvo saiu da caverna) -> Patrol

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local MonsterBrain = {}

export type State = "Patrol" | "Alert" | "Chase" | "Search" | "Rest"

-- Só entram aqui jogadores que podem ser perseguidos (dentro da caverna, vivos, sem proteção).
export type Candidate = { id: number, position: Vector3, distance: number, visible: boolean, sprinting: boolean }

export type Brain = {
	state: State,
	targetId: number?,
	stateUntil: number,
	chaseStarted: number,
	lastSeen: number,
	lastKnown: Vector3?,
}

function MonsterBrain.new(): Brain
	return { state = "Patrol", stateUntil = 0, chaseStarted = 0, lastSeen = 0 }
end

function MonsterBrain.detects(candidate: Candidate): boolean
	local rules = Config.Monster
	local hearing = if candidate.sprinting then rules.SprintHearingRange else rules.HearingRange
	return candidate.distance <= hearing or (candidate.visible and candidate.distance <= rules.SightRange)
end

local function closestDetected(candidates: { Candidate }): Candidate?
	local best: Candidate? = nil
	for _, candidate in candidates do
		if MonsterBrain.detects(candidate) and (best == nil or candidate.distance < best.distance) then
			best = candidate
		end
	end
	return best
end

function MonsterBrain.rest(self: Brain, now: number)
	self.state = "Rest"
	self.targetId = nil
	self.lastKnown = nil
	self.stateUntil = now + Config.Monster.RestSeconds
end

local function startChase(self: Brain, now: number, target: Candidate)
	self.state = "Chase"
	self.targetId = target.id
	self.chaseStarted = now
	self.lastSeen = now
	self.lastKnown = target.position
end

function MonsterBrain.step(self: Brain, now: number, candidates: { Candidate })
	local rules = Config.Monster

	local target: Candidate? = nil
	for _, candidate in candidates do
		if candidate.id == self.targetId then
			target = candidate
		end
	end

	if self.state == "Rest" then
		if now >= self.stateUntil then
			self.state = "Patrol"
		end
		return
	end

	if self.state == "Patrol" then
		local detected = closestDetected(candidates)
		if detected then
			self.state = "Alert"
			self.targetId = detected.id
			self.lastKnown = detected.position
			self.stateUntil = now + rules.AlertSeconds
		end
		return
	end

	if self.state == "Search" then
		local detected = closestDetected(candidates)
		if detected then
			-- Continua a mesma perseguição: o cansaço não zera ao reencontrar alguém.
			local started = self.chaseStarted
			startChase(self, now, detected)
			self.chaseStarted = started
		elseif now >= self.stateUntil then
			self.state = "Patrol"
			self.targetId = nil
			self.lastKnown = nil
		end
		return
	end

	-- Alert e Chase: sem alvo válido (escapou, morreu ou saiu do jogo), desiste.
	if not target then
		MonsterBrain.rest(self, now)
		return
	end

	if self.state == "Alert" then
		if now >= self.stateUntil then
			startChase(self, now, target)
		end
		return
	end

	if now - self.chaseStarted >= rules.MaxChaseSeconds then
		MonsterBrain.rest(self, now)
		return
	end

	local closest = closestDetected(candidates)
	if closest and closest.id ~= target.id and closest.distance < target.distance * rules.SwitchTargetRatio then
		target = closest
		self.targetId = closest.id
	end

	if MonsterBrain.detects(target) then
		self.lastSeen = now
		self.lastKnown = target.position
	elseif now - self.lastSeen >= rules.LoseSightSeconds then
		self.state = "Search"
		self.targetId = nil
		self.stateUntil = now + rules.SearchSeconds
	end
end

return MonsterBrain
