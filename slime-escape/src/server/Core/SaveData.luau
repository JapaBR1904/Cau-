--!strict
-- Formato salvo do jogador. Tudo que vem do DataStore passa por `sanitize`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local SaveData = {}

SaveData.Version = 1

export type SaveData = {
	Version: number,
	Coins: number,
	SpeedLevel: number,
	Slimes: { [string]: boolean },
	Stats: { Escapes: number, Caught: number },
}

local function integer(value: any, maximum: number): number
	if type(value) ~= "number" or value ~= value then
		return 0
	end
	return math.floor(math.clamp(value, 0, maximum))
end

function SaveData.default(): SaveData
	return {
		Version = SaveData.Version,
		Coins = 0,
		SpeedLevel = 0,
		Slimes = {},
		Stats = { Escapes = 0, Caught = 0 },
	}
end

-- Dados gravados por uma versão mais nova do jogo não podem ser reescritos por esta.
function SaveData.isFromFuture(raw: any): boolean
	return type(raw) == "table" and type(raw.Version) == "number" and raw.Version > SaveData.Version
end

function SaveData.sanitize(raw: any): SaveData
	local data = SaveData.default()
	if type(raw) ~= "table" then
		return data
	end
	data.Coins = integer(raw.Coins, Config.Data.MaxCoins)
	data.SpeedLevel = integer(raw.SpeedLevel, Config.Movement.MaxSpeedLevel)
	if type(raw.Slimes) == "table" then
		-- IDs desconhecidos são mantidos: podem ser de um slime desativado temporariamente.
		for id, owned in raw.Slimes do
			if type(id) == "string" and owned == true then
				data.Slimes[id] = true
			end
		end
	end
	if type(raw.Stats) == "table" then
		data.Stats.Escapes = integer(raw.Stats.Escapes, Config.Data.MaxCoins)
		data.Stats.Caught = integer(raw.Stats.Caught, Config.Data.MaxCoins)
	end
	return data
end

return SaveData
