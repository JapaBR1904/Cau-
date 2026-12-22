-- Estima o balanceamento com um robô solo. Uso: lune run tools/balance <cristais> <raridades> <nível>
-- Ex.: lune run tools/balance 10 123 0   (precisa do build em build/SlimeEscape.rbxl)
local process = require("@lune/process")
local Bots = require("../tests/lib/bots")

local goal = tonumber(process.args[1]) or 5
local tiers = process.args[2] or "123"
local level = tonumber(process.args[3]) or 0

local coins, survival, runs = 0, 0, 5
for seed = 1, runs do
	local report = Bots.simulate({ players = 1, seconds = 600, seed = seed, goal = goal, tiers = tiers, level = level })
	coins += report.coinsPerMinute
	survival += report.survival
end
print(
	string.format(
		"meta %2d | raridades %-3s | nível %2d | %5.1f moedas/min | %3d%% de expedições sem captura",
		goal,
		tiers,
		level,
		coins / runs,
		survival / runs * 100 + 0.5
	)
)
