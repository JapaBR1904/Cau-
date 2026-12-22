local Engine = require("../lib/engine")
local t = require("../lib/harness")

return function()
	local engine = Engine.new()
	local ProfileStore = engine.require(engine.server.Core.ProfileStore)
	local Config = engine.require(engine.shared.Config)

	local function setup(contents)
		local clock = { now = 1000 }
		local store = Engine.newDataStore(contents)
		local function server(jobId)
			return ProfileStore.new({
				store = store,
				jobId = jobId,
				time = function()
					return clock.now
				end,
				wait = function(seconds)
					clock.now += seconds
				end,
			})
		end
		return store, server, clock
	end

	t.describe("ProfileStore", function()
		t.it("salva, libera e carrega em outro servidor", function()
			local _, server = setup()
			local a, b = server("A"), server("B")
			local status, data = a:load("p", 1)
			t.equal(status, "ok")
			data.Coins = 42
			t.equal(a:save("p", 1, data, true), "ok")
			local status2, data2 = b:load("p", 1)
			t.equal(status2, "ok")
			t.equal(data2.Coins, 42)
		end)
		t.it("segundo servidor não carrega enquanto o primeiro é dono", function()
			local _, server = setup()
			server("A"):load("p", 1)
			local status, data = server("B"):load("p", 1)
			t.equal(status, "locked")
			t.equal(data, nil)
		end)
		t.it("trava abandonada expira, e o dono antigo não consegue mais gravar", function()
			local store, server, clock = setup()
			local a, b = server("A"), server("B")
			local _, old = a:load("p", 1)
			old.Coins = 5
			clock.now += Config.Data.LockTtlSeconds + 1
			local status, fresh = b:load("p", 1)
			t.equal(status, "ok")
			fresh.Coins = 100
			t.equal(b:save("p", 1, fresh, true), "ok")
			t.equal(a:save("p", 1, old, false), "lost")
			t.equal(store.contents.p.data.Coins, 100)
		end)
		t.it("tenta de novo após falhas temporárias", function()
			local store, server = setup()
			store.failures = 2
			local a = server("A")
			local status, data = a:load("p", 1)
			t.equal(status, "ok")
			store.failures = 2
			t.equal(a:save("p", 1, data, true), "ok")
		end)
		t.it("falha permanente devolve erro sem dados e não altera o que está salvo", function()
			local store, server = setup({ p = { data = { Version = 1, Coins = 77 } } })
			store.failures = 100
			local status, data = server("A"):load("p", 1)
			t.equal(status, "error")
			t.equal(data, nil)
			t.equal(store.contents.p.data.Coins, 77)
		end)
		t.it("não sobrescreve dados de uma versão mais nova do jogo", function()
			local store, server = setup({ p = { data = { Version = 99, Coins = 7 } } })
			t.equal((server("A"):load("p", 1)), "future")
			t.equal(store.contents.p.lock, nil)
		end)
		t.it("função de atualização repetida pelo Roblox não duplica nada", function()
			local store, server = setup({ p = { data = { Version = 1, Coins = 10 } } })
			store.repeatTransform = true
			local a = server("A")
			local _, data = a:load("p", 1)
			data.Coins += 1
			t.equal(a:save("p", 1, data, true), "ok")
			t.equal(store.contents.p.data.Coins, 11)
		end)
	end)
end
