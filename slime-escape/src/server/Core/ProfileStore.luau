--!strict
-- Leitura e escrita com trava de sessão: só um servidor por vez é dono dos dados de um jogador.
-- É isso que impede duplicação ao trocar de servidor. As dependências são injetadas para teste.
--
-- Registro no DataStore: { data = SaveData, lock = { jobId, at }? }

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local SaveData = require(script.Parent.SaveData)

local ProfileStore = {}
ProfileStore.__index = ProfileStore

export type Dependencies = {
	store: any, -- GlobalDataStore (ou um substituto nos testes)
	jobId: string,
	time: () -> number, -- relógio de parede, em segundos
	wait: (number) -> (),
	loadAttempts: number?,
}

export type LoadStatus = "ok" | "locked" | "error" | "future"
export type SaveStatus = "ok" | "lost" | "error"

export type ProfileStore = typeof(setmetatable({} :: { deps: Dependencies, busy: { [string]: boolean } }, ProfileStore))

function ProfileStore.new(deps: Dependencies): ProfileStore
	return setmetatable({ deps = deps, busy = {} }, ProfileStore)
end

-- Uma operação por chave de cada vez neste servidor: quem sai e volta logo em seguida
-- não pode ler os dados antes de o salvamento de saída terminar.
function ProfileStore.acquire(self: ProfileStore, key: string)
	while self.busy[key] do
		self.deps.wait(0.1)
	end
	self.busy[key] = true
end

function ProfileStore.load(self: ProfileStore, key: string, userId: number): (LoadStatus, SaveData.SaveData?)
	self:acquire(key)
	local deps = self.deps
	local errors, locks = 0, 0
	local status: LoadStatus = "error"
	local loaded: SaveData.SaveData? = nil

	while true do
		local success, message = pcall(function()
			deps.store:UpdateAsync(key, function(old: any): (any, any)
				-- O Roblox pode chamar esta função mais de uma vez; nada aqui pode acumular.
				local record = if type(old) == "table" then old else {}
				local lock = record.lock
				if SaveData.isFromFuture(record.data) then
					status = "future"
					return nil, nil
				end
				if
					type(lock) == "table"
					and lock.jobId ~= deps.jobId
					and deps.time() - (tonumber(lock.at) or 0) < Config.Data.LockTtlSeconds
				then
					status = "locked"
					return nil, nil
				end
				status = "ok"
				loaded = SaveData.sanitize(record.data)
				return { data = loaded, lock = { jobId = deps.jobId, at = deps.time() } }, { userId }
			end)
		end)

		if not success then
			status = "error"
			loaded = nil
			errors += 1
			warn(`[ProfileStore] falha ao carregar ({errors}): {message}`)
			if errors >= (deps.loadAttempts or Config.Data.LoadAttempts) then
				break
			end
			deps.wait(2 ^ (errors - 1))
		elseif status == "locked" then
			locks += 1
			if locks >= Config.Data.LockedAttempts then
				break
			end
			deps.wait(Config.Data.LockedRetrySeconds)
		else
			break
		end
	end

	self.busy[key] = nil
	if status ~= "ok" then
		return status, nil
	end
	return status, loaded
end

function ProfileStore.save(
	self: ProfileStore,
	key: string,
	userId: number,
	data: SaveData.SaveData,
	release: boolean
): SaveStatus
	self:acquire(key)
	local deps = self.deps
	local status: SaveStatus = "error"

	for attempt = 1, Config.Data.SaveAttempts do
		local success, message = pcall(function()
			deps.store:UpdateAsync(key, function(old: any): (any, any)
				local lock = if type(old) == "table" then old.lock else nil
				if type(lock) ~= "table" or lock.jobId ~= deps.jobId then
					status = "lost" -- outro servidor assumiu: gravar agora apagaria progresso mais novo
					return nil, nil
				end
				status = "ok"
				return {
					data = data,
					lock = if release then nil else { jobId = deps.jobId, at = deps.time() },
				}, { userId }
			end)
		end)
		if success then
			break
		end
		status = "error"
		warn(`[ProfileStore] falha ao salvar ({attempt}): {message}`)
		if attempt < Config.Data.SaveAttempts then
			deps.wait(2 ^ (attempt - 1))
		end
	end

	self.busy[key] = nil
	return status
end

return ProfileStore
