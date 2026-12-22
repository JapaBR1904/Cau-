--!strict
-- Liga o ProfileStore ao ciclo de vida dos jogadores: carregar, salvar periodicamente, sair e desligar.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config)
local MovementService = require(script.Parent.MovementService)
local ProfileStore = require(script.Parent.Parent.Core.ProfileStore)
local SaveData = require(script.Parent.Parent.Core.SaveData)
local SessionService = require(script.Parent.SessionService)

local DataService = {}

local profiles: ProfileStore.ProfileStore? = nil
local pendingReleases = 0
local pendingLoads = 0
local closing = false
local nextAutosave = 0

local function keyFor(player: Player): string
	return `player_{player.UserId}`
end

local function release(player: Player, data: SaveData.SaveData)
	if not profiles then
		return
	end
	pendingReleases += 1
	local status = profiles:save(keyFor(player), player.UserId, data, true)
	pendingReleases -= 1
	if status ~= "ok" then
		warn(`[DataService] saída de {player.UserId} não foi salva: {status}`)
	end
end

local function onPlayerAdded(player: Player)
	player:SetAttribute("DataStatus", "loading")

	local status: ProfileStore.LoadStatus = "error"
	local data: SaveData.SaveData? = nil
	if profiles then
		pendingLoads += 1
		status, data = profiles:load(keyFor(player), player.UserId)
	end

	if closing or player.Parent ~= Players then
		-- Saiu (ou o servidor está fechando) durante o carregamento: devolve a trava sem alterar nada.
		if data then
			release(player, data)
		end
		if profiles then
			pendingLoads -= 1
		end
		return
	end
	if profiles then
		pendingLoads -= 1
	end
	if status == "locked" then
		player:Kick(
			"Seus dados ainda estão sendo salvos em outro servidor. Tente de novo em alguns minutos. / "
				.. "Your data is still being saved on another server. Please try again in a few minutes."
		)
		return
	end

	-- Falha de leitura: a pessoa pode jogar, mas nada é gravado por cima do progresso real.
	local session = SessionService.add(player, data or SaveData.default(), data ~= nil)
	if not data then
		SessionService.feedback(session, "temporary")
	end
	MovementService.attach(session)
end

local function onPlayerRemoving(player: Player)
	local session = SessionService.remove(player)
	if session and session.persistent then
		release(player, session.data)
	end
end

local function autosave(session: SessionService.Session)
	local player = session.player
	if not profiles or not session.persistent or SessionService.get(player) ~= session then
		return
	end
	if profiles:save(keyFor(player), player.UserId, session.data, false) == "lost" then
		-- Outro servidor assumiu os dados; continuar aqui permitiria duplicar progresso.
		session.persistent = false
		player:Kick("Sua sessão foi aberta em outro servidor. / Your session was opened on another server.")
	end
end

function DataService.start()
	local success, result = pcall(function()
		return DataStoreService:GetDataStore(Config.Data.StoreName)
	end)
	if success then
		profiles = ProfileStore.new({
			store = result,
			-- No Studio o JobId é vazio; um valor fixo mantém a trava utilizável entre testes.
			jobId = if game.JobId ~= "" then game.JobId else "studio",
			time = os.time,
			wait = task.wait,
			loadAttempts = if RunService:IsStudio() then 1 else nil,
		})
	else
		warn(`[DataService] DataStore indisponível; progresso não será salvo: {result}`)
	end

	nextAutosave = os.clock() + Config.Data.AutosaveSeconds
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	game:BindToClose(function()
		closing = true
		for player in SessionService.all() do
			task.spawn(onPlayerRemoving, player)
		end
		local deadline = os.clock() + 25 -- o Roblox encerra o servidor após 30 s
		while pendingReleases + pendingLoads > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

function DataService.step(now: number)
	if now < nextAutosave then
		return
	end
	nextAutosave = now + Config.Data.AutosaveSeconds
	for _, session in SessionService.all() do
		task.spawn(autosave, session)
	end
end

return DataService
