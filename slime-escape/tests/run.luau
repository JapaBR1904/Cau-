-- Uso: lune run tests/run [unit|server|bots]   (sem argumento, roda tudo)
-- Precisa de `rojo build default.project.json -o build/SlimeEscape.rbxl` antes.
local process = require("@lune/process")
local harness = require("./lib/harness")

local suites = {
	unit = function()
		require("./unit/shared")()
		require("./unit/core")()
		require("./unit/profile_store")()
	end,
	server = function()
		require("./integration/server")()
	end,
	bots = function()
		require("./integration/bots")()
	end,
}

local chosen = process.args[1]
if chosen and not suites[chosen] then
	print(`Suíte desconhecida: {chosen}`)
	process.exit(2)
end
for _, name in { "unit", "server", "bots" } do
	if not chosen or chosen == name then
		suites[name]()
	end
end

local results = harness.results()
print(`\n{results.passed} passaram, {results.failed} falharam`)
if results.failed > 0 then
	for _, name in results.failures do
		print(`  - {name}`)
	end
	process.exit(1)
end
