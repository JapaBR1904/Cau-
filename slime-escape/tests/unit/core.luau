local roblox = require("@lune/roblox")
local Engine = require("../lib/engine")
local t = require("../lib/harness")

local Vector3 = roblox.Vector3

return function()
	local engine = Engine.new()
	local core = engine.server.Core
	local Config = engine.require(engine.shared.Config)
	local RateLimiter = engine.require(core.RateLimiter)
	local Stamina = engine.require(core.Stamina)
	local Guard = engine.require(core.MovementGuard)
	local Brain = engine.require(core.MonsterBrain)
	local SaveData = engine.require(core.SaveData)

	t.describe("RateLimiter", function()
		t.it("permite a rajada, bloqueia o excesso e recarrega", function()
			local limiter = RateLimiter.new(2, 3, 0)
			t.equal(RateLimiter.allow(limiter, 0), true)
			t.equal(RateLimiter.allow(limiter, 0), true)
			t.equal(RateLimiter.allow(limiter, 0), true)
			t.equal(RateLimiter.allow(limiter, 0), false)
			t.equal(RateLimiter.allow(limiter, 0.5), true)
			t.equal(RateLimiter.allow(limiter, 0.5), false)
		end)
	end)

	t.describe("Stamina", function()
		t.it("esgota no tempo previsto e só recarrega depois da pausa", function()
			local stamina = Stamina.new()
			local now = 0
			while Stamina.step(stamina, now, 0.1, true, true) and now < 20 do
				now += 0.1
			end
			t.near(now, Config.Stamina.Max / Config.Stamina.DrainPerSecond, 0.3, "duração")
			Stamina.step(stamina, now + 0.1, 0.1, false, true)
			t.equal(stamina.value, 0)
			Stamina.step(stamina, now + 1.5, 0.1, false, true)
			t.truthy(stamina.value > 0)
		end)
		t.it("segurar correr parado não gasta fôlego", function()
			local stamina = Stamina.new()
			Stamina.step(stamina, 0, 1, true, false)
			t.equal(stamina.value, Config.Stamina.Max)
		end)
		t.it("não volta a correr com menos que o mínimo", function()
			local stamina = Stamina.new()
			stamina.value = Config.Stamina.MinToStart - 5
			t.equal(Stamina.step(stamina, 0, 0.01, true, true), false)
		end)
	end)

	t.describe("MovementGuard", function()
		t.it("aceita corrida normal com ticks irregulares", function()
			local guard = Guard.new(Vector3.new(0, 3, 90), 0)
			local now, z = 0, 90
			for index = 1, 30 do
				local dt = if index % 2 == 0 then 0.15 else 0.1
				now += dt
				z -= 24 * dt
				t.equal(Guard.step(guard, now, dt, Vector3.new(0, 3, z), 24), "ok", `passo {index}`)
			end
		end)
		t.it("aceita um pico de latência de 1 segundo", function()
			local guard = Guard.new(Vector3.new(0, 3, 90), 0)
			for index = 1, 10 do
				Guard.step(guard, index * 0.1, 0.1, Vector3.new(0, 3, 90), 24)
			end
			t.equal(Guard.step(guard, 1.1, 0.1, Vector3.new(0, 3, 66), 24), "ok")
		end)
		t.it("recusa teleporte e mantém a última posição válida", function()
			local guard = Guard.new(Vector3.new(0, 3, 90), 0)
			t.equal(Guard.step(guard, 0.1, 0.1, Vector3.new(0, 3, 10), 24), "violation")
			t.equal(guard.position.Z, 90)
		end)
		t.it("recusa velocidade dobrada mantida por alguns segundos", function()
			local guard = Guard.new(Vector3.new(0, 3, 99), 0)
			local violated = false
			for index = 1, 20 do
				local result = Guard.step(guard, index * 0.1, 0.1, Vector3.new(0, 3, 99 - index * 4.8), 24)
				violated = violated or result == "violation"
			end
			t.equal(violated, true)
		end)
		t.it("cobra o caminho andando ao pular uma parede, mas aceita virar a esquina com latência", function()
			local Layout = engine.layout
			local ax, az = Layout.toWorld(3, 5)
			local bx, bz = Layout.toWorld(3, 7) -- do outro lado da parede
			local cx, cz = Layout.toWorld(2, 6) -- dobrando a esquina
			local function hop(x, z, budget)
				local guard = Guard.new(Vector3.new(ax, 3, az), 0)
				guard.budget = budget
				return Guard.step(guard, 1, 0.1, Vector3.new(x, 3, z), 16)
			end
			t.truthy(Layout.walkingDistance(ax, az, bx, bz) > 32)
			t.equal(hop(bx, bz, 30), "violation")
			t.equal(hop(cx, cz, 30), "ok")
			t.equal(Layout.walkingDistance(0, 50, 0, -8), 0)
		end)
		t.it("recusa NaN", function()
			local guard = Guard.new(Vector3.new(0, 3, 90), 0)
			t.equal(Guard.step(guard, 0.1, 0.1, Vector3.new(0 / 0, 3, 90), 24), "violation")
		end)
	end)

	t.describe("MonsterBrain", function()
		local function candidate(id, distance, visible, sprinting)
			return {
				id = id,
				distance = distance,
				visible = visible ~= false,
				sprinting = sprinting == true,
				position = Vector3.new(distance, 0, 0),
			}
		end
		t.it("avisa antes de perseguir", function()
			local brain = Brain.new()
			Brain.step(brain, 0, { candidate(1, 20) })
			t.equal(brain.state, "Alert")
			Brain.step(brain, 0.4, { candidate(1, 20) })
			t.equal(brain.state, "Alert")
			Brain.step(brain, Config.Monster.AlertSeconds, { candidate(1, 20) })
			t.equal(brain.state, "Chase")
		end)
		t.it("não enxerga através da parede, mas ouve quem corre perto", function()
			local brain = Brain.new()
			Brain.step(brain, 0, { candidate(1, 20, false) })
			t.equal(brain.state, "Patrol")
			Brain.step(brain, 0.1, { candidate(1, 20, false, true) })
			t.equal(brain.state, "Alert")
		end)
		t.it("perde o alvo de vista, procura e volta a patrulhar", function()
			local brain = Brain.new()
			Brain.step(brain, 0, { candidate(1, 20) })
			Brain.step(brain, 1, { candidate(1, 20) })
			Brain.step(brain, 1 + Config.Monster.LoseSightSeconds, { candidate(1, 40, false) })
			t.equal(brain.state, "Search")
			Brain.step(brain, 20, {})
			t.equal(brain.state, "Patrol")
		end)
		t.it("descansa quando o alvo sai da caverna ou a perseguição demora", function()
			local brain = Brain.new()
			Brain.step(brain, 0, { candidate(1, 20) })
			Brain.step(brain, 1, { candidate(1, 20) })
			Brain.step(brain, 2, {})
			t.equal(brain.state, "Rest")
			brain = Brain.new()
			Brain.step(brain, 0, { candidate(1, 20) })
			Brain.step(brain, 1, { candidate(1, 20) })
			Brain.step(brain, 1 + Config.Monster.MaxChaseSeconds, { candidate(1, 20) })
			t.equal(brain.state, "Rest")
		end)
		t.it("troca de alvo só quando o outro está bem mais perto", function()
			local brain = Brain.new()
			Brain.step(brain, 0, { candidate(1, 20) })
			Brain.step(brain, 1, { candidate(1, 20) })
			Brain.step(brain, 1.1, { candidate(1, 20), candidate(2, 15) })
			t.equal(brain.targetId, 1)
			Brain.step(brain, 1.2, { candidate(1, 20), candidate(2, 8) })
			t.equal(brain.targetId, 2)
		end)
	end)

	t.describe("SaveData", function()
		t.it("corrige dados corrompidos", function()
			local data = SaveData.sanitize({
				Coins = -50,
				SpeedLevel = 9999,
				Slimes = { glub = true, [3] = true, falso = "sim" },
				Stats = "quebrado",
			})
			t.equal(data.Coins, 0)
			t.equal(data.SpeedLevel, Config.Movement.MaxSpeedLevel)
			t.equal(data.Slimes.glub, true)
			t.equal(data.Slimes[3], nil)
			t.equal(data.Slimes.falso, nil)
			t.equal(data.Stats.Caught, 0)
			t.equal(SaveData.sanitize({ Coins = 0 / 0 }).Coins, 0)
			t.equal(SaveData.sanitize(nil).Coins, 0)
		end)
		t.it("cada jogador recebe uma tabela própria", function()
			t.truthy(SaveData.default().Slimes ~= SaveData.default().Slimes)
		end)
	end)
end
