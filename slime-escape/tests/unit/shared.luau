local Engine = require("../lib/engine")
local t = require("../lib/harness")

return function()
	local engine = Engine.new()
	local Config = engine.require(engine.shared.Config)
	local Economy = engine.require(engine.shared.Economy)
	local Layout = engine.require(engine.shared.CaveLayout)
	local Strings = engine.require(engine.shared.Strings)

	t.describe("Economy", function()
		t.it("custo sobe a cada nível e termina no máximo", function()
			local previous = 0
			for level = 0, Config.Movement.MaxSpeedLevel - 1 do
				local cost = Economy.speedCost(level)
				t.truthy(cost > previous, `custo do nível {level}`)
				previous = cost
			end
			t.equal(Economy.speedCost(Config.Movement.MaxSpeedLevel), nil)
		end)
		t.it("bônus de fuga e de slime são somados", function()
			t.equal(Economy.payout(100, false, 0), 100)
			t.equal(Economy.payout(100, true, 0), 125)
			t.equal(Economy.payout(100, true, 0.1), 135)
			t.equal(Economy.payout(0, true, 0.1), 0)
		end)
		t.it("slime desconhecido no save não dá bônus nem quebra", function()
			t.near(Economy.slimeBonus({ glub = true, inexistente = true }), 0.1, 1e-9)
		end)
		t.it("monstro é mais rápido que andar e mais lento que correr sem carga, no nível 0", function()
			t.truthy(Economy.effectiveSpeed(0, 0, false) < Config.Monster.ChaseSpeed)
			t.truthy(Economy.effectiveSpeed(0, 0, true) > Config.Monster.ChaseSpeed)
		end)
		t.it("no nível máximo com mochila cheia, andar ainda não basta para fugir", function()
			local speed = Economy.effectiveSpeed(Config.Movement.MaxSpeedLevel, Config.Loot.Capacity, false)
			t.truthy(speed < Config.Monster.ChaseSpeed)
		end)
	end)

	t.describe("CaveLayout", function()
		t.it("linhas têm a mesma largura e a borda é fechada, exceto a entrada", function()
			for row, line in Layout.Rows do
				t.equal(#line, Layout.Width, `linha {row}`)
				t.equal(string.sub(line, 1, 1), "#")
				t.equal(string.sub(line, -1), "#")
			end
			t.equal(string.rep("#", Layout.Width), Layout.Rows[1])
			t.equal(string.gsub(Layout.Rows[Layout.Height], "[#E]", ""), "")
		end)
		t.it("toda célula de chão alcança a entrada", function()
			local exit = Layout.findAll("E")[1]
			local exitCell = Layout.toCell(exit.x, exit.z)
			for row = 1, Layout.Height do
				for col = 1, Layout.Width do
					if Layout.isFloor(col, row) then
						t.truthy(Layout.findPath({ col = col, row = row }, exitCell), `célula {col},{row}`)
					end
				end
			end
		end)
		t.it("não há becos sem saída", function()
			for row = 1, Layout.Height - 1 do
				for col = 1, Layout.Width do
					if Layout.isFloor(col, row) then
						local exits = 0
						for _, offset in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
							if Layout.isFloor(col + offset[1], row + offset[2]) then
								exits += 1
							end
						end
						t.truthy(exits >= 2, `célula {col},{row} com {exits} saída(s)`)
					end
				end
			end
		end)
		t.it("conversão célula <-> mundo é consistente", function()
			for row = 1, Layout.Height do
				for col = 1, Layout.Width do
					local x, z = Layout.toWorld(col, row)
					local cell = Layout.toCell(x + 7.9, z - 7.9)
					t.equal(cell.col, col)
					t.equal(cell.row, row)
				end
			end
		end)
		t.it("há exatamente um monstro e um slime, e cristais de todas as raridades", function()
			t.equal(#Layout.findAll("M"), 1)
			t.equal(#Layout.findAll("S"), 1)
			for _, tier in { "1", "2", "3" } do
				t.truthy(#Layout.findAll(tier) >= 5, `raridade {tier}`)
			end
		end)
		t.it("linha de visão bloqueia em parede e passa em corredor", function()
			local ax, az = Layout.toWorld(2, 5)
			local bx, bz = Layout.toWorld(14, 5)
			t.equal(Layout.hasLineOfSight(ax, az, bx, bz), true)
			local cx, cz = Layout.toWorld(3, 5)
			local dx, dz = Layout.toWorld(3, 7)
			t.equal(Layout.hasLineOfSight(cx, cz, dx, dz), false)
		end)
		t.it("posição fora do mapa, dentro da parede, acima do teto ou NaN é recusada", function()
			local wx, wz = Layout.toWorld(1, 8)
			t.equal(Layout.isPlayable(wx, 3, wz, 2.5), false)
			t.equal(Layout.isPlayable(0, 60, -40, 2.5), false)
			t.equal(Layout.isPlayable(500, 3, 50, 2.5), false)
			t.equal(Layout.isPlayable(0 / 0, 3, 50, 2.5), false)
			t.equal(Layout.isPlayable(0, 3, 50, 2.5), true)
		end)
	end)

	t.describe("Strings", function()
		t.it("inglês e português têm as mesmas chaves e os mesmos parâmetros", function()
			local function params(text)
				local names = {}
				for name in string.gmatch(text, "{(%w+)}") do
					table.insert(names, name)
				end
				table.sort(names)
				return table.concat(names, ",")
			end
			for key, text in Strings.Texts.en do
				t.truthy(Strings.Texts.pt[key], `pt.{key}`)
				t.equal(params(Strings.Texts.pt[key]), params(text), key)
			end
			for key in Strings.Texts.pt do
				t.truthy(Strings.Texts.en[key], `en.{key}`)
			end
		end)
		t.it("escolhe idioma pelo locale e usa inglês como padrão", function()
			t.equal(Strings.languageFor("pt-br"), "pt")
			t.equal(Strings.languageFor("PT_PT"), "pt")
			t.equal(Strings.languageFor("ja-jp"), "en")
			t.equal(Strings.get("pt", "banked", { coins = 7 }), "+7 moedas!")
		end)
	end)
end
