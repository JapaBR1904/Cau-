-- Partida cheia com robôs: estabilidade, economia e falsos positivos do anti-exploit.
local Bots = require("../lib/bots")
local t = require("../lib/harness")

return function()
	t.describe("Servidor: partida cheia", function()
		t.it("12 robôs por 5 minutos simulados: sem erros e sem moedas criadas do nada", function()
			local report = Bots.simulate({ players = 12, seconds = 300, seed = 7 })
			print(`         {report.summary}`)
			t.truthy(report.escapes > 0 and report.caught > 0, "há fugas e capturas")
			t.equal(report.invalidPositions, 0, "monstro fora da caverna")
			t.equal(report.falsePositives, 0, "correções em jogadores honestos")
			t.equal(report.coins, report.paid, "moedas nas contas x pagamentos anunciados")
			t.equal(report.warnings, 0, "avisos")
		end)
	end)
end
