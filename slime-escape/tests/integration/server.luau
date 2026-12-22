-- Roda o servidor inteiro (Main.server.luau) no motor simulado, com jogadores andando pelo mapa.
local roblox = require("@lune/roblox")
local Engine = require("../lib/engine")
local t = require("../lib/harness")

return function()
	math.randomseed(12345)

	local function start(options)
		local engine = Engine.new(options)
		engine.boot()
		return engine
	end

	local function join(engine, userId)
		local player = engine.addPlayer(userId)
		engine.advance(1.5)
		return player
	end

	local function session(engine, player)
		return engine.require(engine.server.Services.SessionService).get(player)
	end

	-- Congela o monstro longe, para testar uma mecânica por vez.
	local function disableMonster(engine)
		local Config = engine.require(engine.shared.Config)
		Config.Monster.SightRange = 0
		Config.Monster.HearingRange = 0
		Config.Monster.SprintHearingRange = 0
	end

	local function crystalSpot(engine, tier)
		return engine.layout.findAll(tier)[#engine.layout.findAll(tier)]
	end

	t.describe("Servidor: inicialização", function()
		t.it("monta mapa e monstro, e o jogador recebe seus dados", function()
			local engine = start()
			local map = engine.workspace:FindFirstChild("Map")
			t.truthy(map:FindFirstChild("Spawn"))
			t.truthy(engine.monster())
			local player = join(engine, 1)
			t.equal(player:GetAttribute("DataStatus"), "ready")
			t.equal(player:GetAttribute("Coins"), 0)
			t.equal(player.leaderstats.Coins.Value, 0)
			t.equal(#engine.warnings, 0, "avisos")
		end)
		t.it("mapa fica dentro do orçamento de peças para celular", function()
			local engine = start()
			local parts, lights = 0, 0
			for _, item in engine.workspace.Map:GetDescendants() do
				parts += if item:IsA("BasePart") then 1 else 0
				lights += if item:IsA("Light") then 1 else 0
			end
			print(`         peças: {parts}, luzes: {lights}`)
			t.truthy(parts < 400)
			t.truthy(lights < 40)
		end)
	end)

	t.describe("Servidor: ciclo principal", function()
		t.it("coletar e voltar à área segura paga exatamente o valor carregado", function()
			local engine = start()
			disableMonster(engine)
			local player = join(engine, 1)
			local spot = crystalSpot(engine, "1")
			t.truthy(engine.walk(player, spot.x, spot.z), "chegou ao cristal")
			engine.advance(0.3)
			local carried = player:GetAttribute("CarryValue")
			t.truthy(player:GetAttribute("Crystals") >= 1, "coletou")
			t.equal(player:GetAttribute("Coins"), 0, "nada pago dentro da caverna")
			t.truthy(engine.walk(player, 0, 30), "voltou")
			engine.advance(0.3)
			t.equal(player:GetAttribute("Coins"), carried)
			t.equal(player:GetAttribute("Crystals"), 0)
			t.equal(player.leaderstats.Coins.Value, carried)
			t.equal(engine.count("banked"), 1)
		end)
		t.it("cristal some ao ser coletado e volta depois do tempo", function()
			local engine = start()
			disableMonster(engine)
			local function visible()
				local total = 0
				for _, item in engine.workspace.Map:GetChildren() do
					total += if item.Name == "Crystal" then 1 else 0
				end
				return total
			end
			local all = visible()
			local player = join(engine, 1)
			local spot = crystalSpot(engine, "1")
			engine.walk(player, spot.x, spot.z)
			engine.advance(0.3)
			t.truthy(visible() < all)
			engine.walk(player, 0, 30)
			engine.advance(25)
			t.equal(visible(), all)
		end)
		t.it("carga reduz a velocidade e a mochila tem limite", function()
			local engine = start()
			disableMonster(engine)
			local Config = engine.require(engine.shared.Config)
			local player = join(engine, 1)
			t.near(player.Character.Humanoid.WalkSpeed, 16, 0.01)
			for _, tier in { "1", "2" } do
				for _, spot in engine.layout.findAll(tier) do
					engine.walk(player, spot.x, spot.z)
				end
			end
			engine.advance(0.3)
			t.equal(player:GetAttribute("Crystals"), Config.Loot.Capacity)
			t.near(player.Character.Humanoid.WalkSpeed, 16 * 0.8, 0.01)
			t.equal(engine.count("full"), 1)
		end)
		t.it("monstro avisa, persegue, captura e o jogador perde a carga", function()
			local engine = start()
			local player = join(engine, 1)
			local spot = crystalSpot(engine, "1")
			local sawAlert, carried = false, 0
			local function watch()
				sawAlert = sawAlert or engine.monster():GetAttribute("State") == "Alert"
				carried = math.max(carried, player:GetAttribute("Crystals"))
			end
			engine.walk(player, spot.x, spot.z)
			watch()
			-- Vai atrás do monstro até ser pego.
			local deadline = engine.now + 120
			while engine.count("caught") == 0 and engine.now < deadline do
				local target = engine.monster().HumanoidRootPart.CFrame.Position
				engine.steer(player, target.X, target.Z)
				engine.advance(1 / 30, watch)
			end
			t.equal(engine.count("caught"), 1, "capturas")
			t.truthy(sawAlert, "aviso antes da perseguição")
			t.truthy(carried > 0, "estava carregando")
			engine.stop(player)
			engine.advance(0.3)
			t.equal(player:GetAttribute("Crystals"), 0)
			t.equal(player:GetAttribute("Coins"), 0)
			local position = engine.position(player)
			t.truthy(engine.layout.isInSafeZone(position.X, position.Z), "voltou para a área segura")
		end)
		t.it("monstro nunca sai da caverna perseguindo alguém", function()
			local engine = start()
			local player = join(engine, 1)
			local exits = 0
			for _ = 1, 6 do
				local target = engine.monster().HumanoidRootPart.CFrame.Position
				local deadline = engine.now + 25
				while player:GetAttribute("Hunted") ~= true and engine.now < deadline do
					target = engine.monster().HumanoidRootPart.CFrame.Position
					engine.steer(player, target.X, target.Z)
					engine.advance(1 / 30)
				end
				engine.walk(player, 0, 30, 30)
				engine.advance(3, function()
					local position = engine.monster().HumanoidRootPart.CFrame.Position
					if not engine.layout.isInCave(position.X, position.Z) then
						exits += 1
					end
				end)
			end
			t.equal(exits, 0)
		end)
		t.it("morrer ou resetar perde a carga", function()
			local engine = start()
			disableMonster(engine)
			local player = join(engine, 1)
			local spot = crystalSpot(engine, "1")
			engine.walk(player, spot.x, spot.z)
			engine.advance(0.3)
			t.truthy(player:GetAttribute("Crystals") > 0)
			player.Character:Destroy()
			engine.spawnCharacter(player)
			engine.advance(2)
			t.equal(player:GetAttribute("Crystals"), 0)
			t.equal(player:GetAttribute("Coins"), 0)
		end)
	end)

	t.describe("Servidor: slime e treino", function()
		t.it("slime só é seu depois de chegar à área segura, e dá bônus depois disso", function()
			local engine = start()
			disableMonster(engine)
			local player = join(engine, 1)
			local spot = engine.layout.findAll("S")[1]
			local prompt = engine.workspace.Map.SlimePedestal.SlimePrompt
			t.truthy(engine.walk(player, spot.x, spot.z + 5), "chegou ao slime")
			engine.advance(0.3)
			prompt.Triggered:Fire(player)
			prompt.Triggered:Fire(player)
			engine.advance(0.3)
			t.equal(engine.count("slimePicked"), 1)
			t.equal(player:GetAttribute("CarriedSlime"), "glub")
			t.equal(player:GetAttribute("Slime"), nil)
			engine.walk(player, 0, 30)
			engine.advance(0.3)
			t.equal(player:GetAttribute("Slime"), "glub")
			t.equal(player:GetAttribute("CarriedSlime"), nil)
			t.equal(engine.count("slimeSaved"), 1)
		end)
		t.it("compra desconta o preço certo e recusa sem saldo", function()
			local engine = start()
			local player = join(engine, 1)
			local prompt = engine.workspace.Map.TrainingPad.UpgradePrompt
			engine.walk(player, 32, 40)
			engine.advance(0.3)
			prompt.Triggered:Fire(player)
			t.equal(session(engine, player).data.SpeedLevel, 0)
			t.equal(engine.count("notEnough"), 1)
			session(engine, player).data.Coins = 20
			prompt.Triggered:Fire(player)
			prompt.Triggered:Fire(player)
			engine.advance(0.3)
			t.equal(player:GetAttribute("SpeedLevel"), 1)
			t.equal(player:GetAttribute("Coins"), 5)
			t.near(player.Character.Humanoid.WalkSpeed, 16.5, 0.01)
		end)
	end)

	t.describe("Servidor: segurança", function()
		t.it("teleporte até um cristal é desfeito e não coleta nada", function()
			local engine = start()
			disableMonster(engine)
			local player = join(engine, 1)
			local spot = crystalSpot(engine, "3")
			for _ = 1, 20 do
				engine.forcePosition(player, spot.x, 3, spot.z)
				engine.advance(0.2)
			end
			t.equal(player:GetAttribute("Crystals"), 0)
			engine.advance(0.5)
			local position = engine.position(player)
			t.truthy(engine.layout.isInSafeZone(position.X, position.Z), "devolvido")
		end)
		t.it("teleporte de volta com a carga não deposita", function()
			local engine = start()
			disableMonster(engine)
			local player = join(engine, 1)
			local spot = crystalSpot(engine, "2")
			engine.walk(player, spot.x, spot.z)
			engine.advance(0.5)
			t.truthy(player:GetAttribute("Crystals") > 0)
			for _ = 1, 20 do
				engine.forcePosition(player, 0, 3, 50)
				engine.advance(0.1)
			end
			t.equal(player:GetAttribute("Coins"), 0)
		end)
		t.it("provocar o anti-exploit não faz o monstro desistir", function()
			local engine = start()
			local player = join(engine, 1)
			local deadline = engine.now + 60
			while player:GetAttribute("Hunted") ~= true and engine.now < deadline do
				local target = engine.monster().HumanoidRootPart.CFrame.Position
				engine.steer(player, target.X, target.Z)
				engine.advance(1 / 30)
			end
			t.equal(player:GetAttribute("Hunted"), true)
			local function catches()
				return engine.count("caught") + engine.count("caughtEmpty")
			end
			while catches() == 0 and engine.now < deadline do
				engine.forcePosition(player, 0, 500, -40)
				engine.advance(0.1)
			end
			t.equal(catches(), 1)
		end)
		t.it("prompts acionados de longe são ignorados", function()
			local engine = start()
			local player = join(engine, 1)
			session(engine, player).data.Coins = 1000
			engine.walk(player, 0, 90)
			engine.workspace.Map.SlimePedestal.SlimePrompt.Triggered:Fire(player)
			engine.workspace.Map.TrainingPad.UpgradePrompt.Triggered:Fire(player)
			engine.advance(0.3)
			t.equal(player:GetAttribute("CarriedSlime"), nil)
			t.equal(player:GetAttribute("SpeedLevel"), 0)
		end)
		t.it("remote de corrida aguenta lixo e spam", function()
			local engine = start()
			local player = join(engine, 1)
			local remote = engine.remotes.SprintRequest.OnServerEvent
			for _, junk in { "x", 1, {}, 0 / 0, roblox.Vector3.new(1, 1, 1) } do
				remote:Fire(player, junk)
				t.equal(session(engine, player).wantsSprint, false)
			end
			remote:Fire(player)
			for _ = 1, 500 do
				remote:Fire(player, true)
			end
			t.equal(session(engine, player).wantsSprint, true)
			remote:Fire(player, false)
			t.equal(session(engine, player).wantsSprint, true, "pedido acima do limite foi descartado")
		end)
		t.it("remote e prompts antes dos dados carregarem não causam erro", function()
			local store = Engine.newDataStore()
			store.latency = 5
			local engine = start({ dataStore = store })
			local player = engine.addPlayer(1)
			engine.remotes.SprintRequest.OnServerEvent:Fire(player, true)
			engine.workspace.Map.TrainingPad.UpgradePrompt.Triggered:Fire(player)
			engine.advance(2)
			t.equal(player:GetAttribute("DataStatus"), "loading")
			engine.advance(5)
			t.equal(player:GetAttribute("DataStatus"), "ready")
		end)
	end)

	t.describe("Servidor: dados", function()
		t.it("sair e voltar mantém o progresso", function()
			local store = Engine.newDataStore()
			local engine = start({ dataStore = store })
			local player = join(engine, 7)
			session(engine, player).data.Coins = 123
			engine.removePlayer(player)
			engine.advance(1)
			t.equal(store.contents.player_7.data.Coins, 123)
			t.equal(store.contents.player_7.lock, nil)
			t.equal(join(engine, 7):GetAttribute("Coins"), 123)
		end)
		t.it("voltar ao mesmo servidor com salvamento lento não perde progresso", function()
			local store = Engine.newDataStore()
			local engine = start({ dataStore = store })
			local player = join(engine, 7)
			session(engine, player).data.Coins = 50
			store.latency = 2
			engine.removePlayer(player)
			local again = engine.addPlayer(7)
			engine.advance(8)
			t.equal(again:GetAttribute("Coins"), 50)
		end)
		t.it("falha ao carregar: joga, é avisado e nada é sobrescrito", function()
			local store = Engine.newDataStore({ player_7 = { data = { Version = 1, Coins = 999 } } })
			store.failures = 4
			local engine = start({ dataStore = store })
			local player = engine.addPlayer(7)
			engine.advance(20)
			t.equal(player:GetAttribute("DataStatus"), "temporary")
			t.equal(engine.count("temporary"), 1)
			engine.removePlayer(player)
			engine.advance(1)
			t.equal(store.contents.player_7.data.Coins, 999)
		end)
		t.it("dados presos em outro servidor: jogador é avisado e sai", function()
			local store = Engine.newDataStore({
				player_7 = { data = { Version = 1, Coins = 9 }, lock = { jobId = "outro", at = 1000 } },
			})
			local engine = start({ dataStore = store })
			local player = engine.addPlayer(7)
			engine.advance(60)
			t.truthy(Engine.extras(player).kicked)
			t.equal(store.contents.player_7.lock.jobId, "outro")
		end)
		t.it("desligar durante o carregamento não deixa trava presa", function()
			local store = Engine.newDataStore()
			store.latency = 3
			local engine = start({ dataStore = store })
			engine.addPlayer(7)
			engine.advance(1)
			t.truthy(engine.shutdown(), "encerrou no prazo")
			t.truthy(store.contents.player_7, "o carregamento terminou")
			t.equal(store.contents.player_7.lock, nil)
		end)
		t.it("salvamento automático e desligamento gravam todos", function()
			local store = Engine.newDataStore()
			local engine = start({ dataStore = store })
			local a, b = join(engine, 1), join(engine, 2)
			session(engine, a).data.Coins = 11
			session(engine, b).data.Coins = 22
			engine.advance(91)
			t.equal(store.contents.player_1.data.Coins, 11, "automático")
			session(engine, a).data.Coins = 33
			store.latency = 1
			t.truthy(engine.shutdown(), "encerrou no prazo")
			t.equal(store.contents.player_1.data.Coins, 33)
			t.equal(store.contents.player_2.data.Coins, 22)
			t.equal(store.contents.player_1.lock, nil)
		end)
	end)

	t.describe("Servidor: multiplayer", function()
		t.it("dois jogadores no mesmo cristal: só um recebe", function()
			local engine = start()
			disableMonster(engine)
			local a, b = join(engine, 1), join(engine, 2)
			local spot = engine.layout.findAll("1")[#engine.layout.findAll("1")]
			local function step()
				engine.steer(a, spot.x, spot.z)
				engine.steer(b, spot.x, spot.z)
			end
			step()
			engine.advance(20, step)
			t.equal(a:GetAttribute("Crystals") + b:GetAttribute("Crystals"), 1)
		end)
	end)
end
