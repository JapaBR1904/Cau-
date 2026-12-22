--!strict
-- Estado de cada jogador conectado. Um jogador só tem sessão depois que os dados carregam;
-- sem sessão, nenhum outro serviço o enxerga.
--
-- O cliente recebe tudo por atributos do Player (somente leitura: mudanças locais não replicam).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local MovementGuard = require(script.Parent.Parent.Core.MovementGuard)
local RateLimiter = require(script.Parent.Parent.Core.RateLimiter)
local SaveData = require(script.Parent.Parent.Core.SaveData)
local Stamina = require(script.Parent.Parent.Core.Stamina)

local Feedback = ReplicatedStorage.Remotes.Feedback

local SessionService = {}

-- O que o jogador carrega na expedição atual. Nada disso é salvo até chegar à área segura.
export type Run = { crystals: number, value: number, slime: string?, chased: boolean }

export type Session = {
	player: Player,
	data: SaveData.SaveData,
	persistent: boolean, -- false = os dados não carregaram e esta sessão nunca é gravada
	run: Run,
	stamina: Stamina.Stamina,
	limiter: RateLimiter.RateLimiter,
	wantsSprint: boolean,
	hunted: boolean, -- é o alvo do monstro neste momento
	protectedUntil: number,
	character: Model?,
	humanoid: Humanoid?,
	root: BasePart?,
	guard: MovementGuard.MovementGuard?,
	trusted: boolean,
	allowedSpeed: number, -- maior velocidade concedida há pouco; referência do anti-exploit
	allowedUntil: number,
}

local sessions: { [Player]: Session } = {}

function SessionService.newRun(): Run
	return { crystals = 0, value = 0, slime = nil, chased = false }
end

function SessionService.get(player: Player): Session?
	return sessions[player]
end

function SessionService.all(): { [Player]: Session }
	return sessions
end

local function setAttribute(player: Player, name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

function SessionService.sync(session: Session)
	local player, data, run = session.player, session.data, session.run
	setAttribute(player, "Coins", data.Coins)
	setAttribute(player, "SpeedLevel", data.SpeedLevel)
	setAttribute(player, "Slime", if data.Slimes.glub then "glub" else nil)
	setAttribute(player, "Crystals", run.crystals)
	setAttribute(player, "CarryValue", run.value)
	setAttribute(player, "CarriedSlime", run.slime)
	setAttribute(player, "Hunted", session.hunted)
	setAttribute(player, "Stamina", math.floor(session.stamina.value + 0.5))

	local leaderstats = player:FindFirstChild("leaderstats")
	local coins = leaderstats and leaderstats:FindFirstChild("Coins")
	if coins and coins:IsA("IntValue") and coins.Value ~= data.Coins then
		coins.Value = data.Coins
	end
end

function SessionService.feedback(session: Session, kind: string, params: { [string]: any }?)
	Feedback:FireClient(session.player, kind, params)
end

function SessionService.add(player: Player, data: SaveData.SaveData, persistent: boolean): Session
	local now = os.clock()
	local session: Session = {
		player = player,
		data = data,
		persistent = persistent,
		run = SessionService.newRun(),
		stamina = Stamina.new(),
		limiter = RateLimiter.new(Config.Safety.SprintRequestsPerSecond, Config.Safety.SprintRequestBurst, now),
		wantsSprint = false,
		hunted = false,
		protectedUntil = 0,
		trusted = false,
		allowedSpeed = 0,
		allowedUntil = 0,
	}
	sessions[player] = session

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Parent = leaderstats
	leaderstats.Parent = player

	SessionService.sync(session)
	player:SetAttribute("DataStatus", if persistent then "ready" else "temporary")
	return session
end

function SessionService.remove(player: Player): Session?
	local session = sessions[player]
	sessions[player] = nil
	return session
end

-- Um personagem novo sempre começa sem nada nas mãos: morrer ou resetar perde a carga.
function SessionService.setCharacter(session: Session, character: Model, humanoid: Humanoid, root: BasePart)
	session.character = character
	session.humanoid = humanoid
	session.root = root
	session.guard = nil
	session.trusted = false
	session.run = SessionService.newRun()
	session.stamina = Stamina.new()
	session.protectedUntil = os.clock() + Config.Safety.CaughtGraceSeconds
end

function SessionService.teleport(session: Session, position: Vector3)
	local character = session.character
	if not character then
		return
	end
	character:PivotTo(CFrame.new(position))
	session.trusted = false
	local graceUntil = os.clock() + Config.Safety.TeleportGraceSeconds
	if session.guard then
		MovementGuard.reset(session.guard, position, graceUntil)
	else
		session.guard = MovementGuard.new(position, graceUntil)
	end
end

-- Posição em que o servidor confia, ou nil se o jogador não pode interagir agora.
function SessionService.trustedPosition(session: Session): Vector3?
	local humanoid, guard = session.humanoid, session.guard
	if not session.trusted or not guard or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return guard.position
end

-- Posição para o monstro: vale mesmo sob correção do anti-exploit. Se dependesse de `trusted`,
-- bastaria provocar uma correção para sumir da perseguição.
function SessionService.huntablePosition(session: Session): Vector3?
	local humanoid, guard = session.humanoid, session.guard
	if not guard or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return guard.position
end

-- ProximityPrompt dispara no servidor, mas exploits conseguem acioná-lo de longe.
function SessionService.canUsePrompt(session: Session, prompt: ProximityPrompt): boolean
	local position = SessionService.trustedPosition(session)
	local part = prompt.Parent
	if not position or not part or not part:IsA("BasePart") then
		return false
	end
	local limit = prompt.MaxActivationDistance + Config.Safety.PromptExtraDistance
	return (part.CFrame.Position - position).Magnitude <= limit
end

return SessionService
