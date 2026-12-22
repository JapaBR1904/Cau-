-- Motor simulado. Abre o .rbxl montado pelo Rojo e executa os ModuleScripts/Scripts REAIS dele.
--
-- O que é real: a árvore de instâncias, a validação de nomes/tipos de propriedades (base de
-- reflexão do Roblox embutida no Lune) e todo o código em src/server e src/shared.
-- O que é simulado: tempo, task, sinais, DataStore, movimento de Humanoid (sem física real).
-- Não cobre: renderização, HUD, streaming, replicação de rede, PathfindingService.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Engine = {}

-- Signal --------------------------------------------------------------------------------------
local Signal = {}
Signal.__index = Signal

local function newSignal()
	return setmetatable({ handlers = {} }, Signal)
end

function Signal:Connect(handler)
	table.insert(self.handlers, handler)
	return { Disconnect = function() end }
end

local active -- motor em uso (os métodos do Lune são globais por classe)

function Signal:Fire(...)
	for _, handler in table.clone(self.handlers) do
		active.task.spawn(handler, ...)
	end
end

-- Dados extras por instância. O Lune pode criar referências diferentes para a mesma instância,
-- então a busca usa igualdade em vez de chave de tabela.
local function extras(instance)
	for _, entry in active.extras do
		if entry.instance == instance then
			return entry.values
		end
	end
	local values = {}
	table.insert(active.extras, { instance = instance, values = values })
	return values
end
Engine.extras = extras

local function signalProperty(className, name)
	roblox.implementProperty(className, name, function(self)
		local values = extras(self)
		values[name] = values[name] or newSignal()
		return values[name]
	end, function()
		error(`{name} é somente leitura`)
	end)
end

local function plainProperty(className, name, default)
	roblox.implementProperty(className, name, function(self)
		local value = extras(self)[name]
		return if value == nil then default else value
	end, function(self, value)
		extras(self)[name] = value
	end)
end

signalProperty("RunService", "Heartbeat")
signalProperty("Players", "PlayerAdded")
signalProperty("Players", "PlayerRemoving")
signalProperty("Player", "CharacterAdded")
signalProperty("Instance", "DescendantAdded")
signalProperty("ProximityPrompt", "Triggered")
signalProperty("RemoteEvent", "OnServerEvent")
plainProperty("Player", "Character", nil)
plainProperty("Player", "UserId", 0)
plainProperty("DataModel", "JobId", "")

roblox.implementMethod("Instance", "WaitForChild", function(self, name)
	return self:FindFirstChild(name)
end)
roblox.implementMethod("Players", "GetPlayers", function()
	return table.clone(active.players)
end)
roblox.implementMethod("Player", "Kick", function(self, message)
	extras(self).kicked = message
	active.removePlayer(self)
end)
roblox.implementMethod("RunService", "IsStudio", function()
	return false
end)
roblox.implementMethod("PhysicsService", "RegisterCollisionGroup", function() end)
roblox.implementMethod("PhysicsService", "CollisionGroupSetCollidable", function() end)
roblox.implementMethod("BasePart", "SetNetworkOwner", function() end)
roblox.implementMethod("DataModel", "BindToClose", function(_, callback)
	table.insert(active.closeCallbacks, callback)
end)
roblox.implementMethod("DataStoreService", "GetDataStore", function()
	return active.dataStore
end)
roblox.implementMethod("RemoteEvent", "FireClient", function(_, player, kind, params)
	table.insert(active.feedback, { player = player, kind = kind, params = params })
end)
roblox.implementMethod("Model", "PivotTo", function(self, cframe)
	self.PrimaryPart.CFrame = cframe
end)
roblox.implementMethod("Humanoid", "MoveTo", function(self, position)
	extras(self).moveTarget = position
end)

-- DataStore falso ------------------------------------------------------------------------------
local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in value do
		copy[key] = deepCopy(inner)
	end
	return copy
end

function Engine.newDataStore(contents)
	local store = { contents = contents or {}, failures = 0, writes = 0, repeatTransform = false, latency = 0 }
	function store:UpdateAsync(key, transform)
		if self.latency > 0 then
			active.task.wait(self.latency)
		end
		if self.failures > 0 then
			self.failures -= 1
			error("DataStore fora do ar (simulado)")
		end
		if self.repeatTransform then
			transform(deepCopy(self.contents[key])) -- conflito: o Roblox chama a função de novo
		end
		local result = transform(deepCopy(self.contents[key]))
		if result ~= nil then
			self.contents[key] = deepCopy(result)
			self.writes += 1
		end
		return result
	end
	return store
end

-- Motor ---------------------------------------------------------------------------------------
function Engine.new(options)
	options = options or {}
	local self = {
		now = 1000,
		extras = {},
		players = {},
		feedback = {},
		closeCallbacks = {},
		dataStore = options.dataStore or Engine.newDataStore(),
		warnings = {},
		movers = {},
		modules = {},
	}
	active = self

	-- Agendador com tempo virtual.
	local queue = {}
	local function resume(thread, ...)
		local success, message = coroutine.resume(thread, ...)
		if not success then
			error(`erro em thread do jogo: {message}\n{debug.traceback(thread)}`, 0)
		end
	end
	self.task = {
		spawn = function(callback, ...)
			local thread = if type(callback) == "thread" then callback else coroutine.create(callback)
			resume(thread, ...)
			return thread
		end,
		wait = function(seconds)
			local started = self.now
			table.insert(queue, { at = self.now + (seconds or 0), thread = coroutine.running() })
			coroutine.yield()
			return self.now - started
		end,
		delay = function(seconds, callback, ...)
			local thread = coroutine.create(callback)
			table.insert(queue, { at = self.now + seconds, thread = thread, args = { ... } })
			return thread
		end,
	}

	function self.runQueue()
		local index = 1
		while index <= #queue do
			if queue[index].at <= self.now then
				local item = table.remove(queue, index)
				resume(item.thread, table.unpack(item.args or {}))
				index = 1
			else
				index += 1
			end
		end
	end

	local file = options.place or "build/SlimeEscape.rbxl"
	local game = roblox.deserializePlace(fs.readFile(file))
	self.game = game
	self.workspace = game:GetService("Workspace")
	self.playersService = game:GetService("Players")
	if options.jobId then
		game.JobId = options.jobId
	else
		game.JobId = "servidor-de-teste"
	end

	local environment
	local function run(script)
		local env = table.clone(environment)
		env.script = script
		return luau.load(script.Source, { debugName = script:GetFullName(), environment = env })()
	end
	function self.require(module)
		local name = module:GetFullName()
		if self.modules[name] == nil then
			self.modules[name] = { value = run(module) }
		end
		return self.modules[name].value
	end

	environment = {
		game = game,
		workspace = self.workspace,
		require = self.require,
		task = self.task,
		os = {
			clock = function()
				return self.now
			end,
			time = function()
				return math.floor(self.now)
			end,
		},
		warn = function(...)
			table.insert(self.warnings, table.concat({ ... }, " "))
		end,
		Instance = roblox.Instance,
		Vector3 = roblox.Vector3,
		Vector2 = roblox.Vector2,
		CFrame = roblox.CFrame,
		Color3 = roblox.Color3,
		UDim2 = roblox.UDim2,
		UDim = roblox.UDim,
		Enum = roblox.Enum,
	}

	self.shared = game:GetService("ReplicatedStorage").Shared
	self.server = game:GetService("ServerScriptService").Server
	self.remotes = game:GetService("ReplicatedStorage").Remotes
	self.layout = self.require(self.shared.CaveLayout)

	function self.boot()
		self.task.spawn(function()
			run(self.server.Main)
		end)
	end

	-- Humanoid simplificado: anda em linha reta e desliza na parede. `radius` detecta quinas.
	local function blocked(x, z, radius)
		for _, offset in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
			local px, pz = x + offset[1] * radius, z + offset[2] * radius
			if pz < 0 and not self.layout.isFloorAt(px, pz) then
				return true
			end
		end
		return false
	end

	local function moveHumanoid(humanoid, root, radius, dt)
		local target = extras(humanoid).moveTarget
		if not target or humanoid.Health <= 0 then
			return
		end
		local position = root.CFrame.Position
		local dx, dz = target.X - position.X, target.Z - position.Z
		local distance = math.sqrt(dx * dx + dz * dz)
		local travel = math.min(distance, humanoid.WalkSpeed * dt)
		if distance < 1e-3 or travel <= 0 then
			return
		end
		local x, z = position.X, position.Z
		local nx, nz = x + dx / distance * travel, z + dz / distance * travel
		if not blocked(nx, z, radius) then
			x = nx
		end
		if not blocked(x, nz, radius) then
			z = nz
		end
		root.CFrame = roblox.CFrame.new(x, position.Y, z)
	end

	function self.monster()
		return self.workspace:FindFirstChild("Grumo")
	end

	local FRAME = 1 / 30
	function self.advance(seconds, onFrame)
		local frames = math.ceil(seconds / FRAME)
		for _ = 1, frames do
			self.now += FRAME
			self.runQueue()
			for _, player in self.players do
				local character = player.Character
				if character then
					moveHumanoid(character.Humanoid, character.HumanoidRootPart, 1, FRAME)
				end
			end
			local monster = self.monster()
			if monster then
				moveHumanoid(monster:FindFirstChild("Humanoid"), monster.HumanoidRootPart, 2, FRAME)
			end
			game:GetService("RunService").Heartbeat:Fire(FRAME)
			if onFrame then
				onFrame()
			end
		end
	end

	function self.spawnCharacter(player, position)
		local character = roblox.Instance.new("Model")
		character.Name = player.Name
		local root = roblox.Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.CFrame = roblox.CFrame.new(0, 100, 0)
		root.Parent = character
		character.PrimaryPart = root
		local humanoid = roblox.Instance.new("Humanoid")
		humanoid.Health = 100
		humanoid.WalkSpeed = 16
		humanoid.Parent = character
		-- Mesma ordem do Roblox: o evento dispara antes de o personagem existir no Workspace.
		-- (No Lune, player.Character só resolve instâncias dentro do DataModel; daí o ServerStorage.)
		character.Parent = game:GetService("ServerStorage")
		player.Character = character
		player.CharacterAdded:Fire(character)
		self.task.delay(0.3, function()
			root.CFrame = roblox.CFrame.new(position or roblox.Vector3.new(0, 4, 65))
			character.Parent = self.workspace
		end)
		return character
	end

	function self.addPlayer(userId)
		local player = roblox.Instance.new("Player")
		player.Name = `Jogador{userId}`
		player.UserId = userId
		player.Parent = self.playersService
		table.insert(self.players, player)
		self.playersService.PlayerAdded:Fire(player)
		self.spawnCharacter(player)
		return player
	end

	function self.removePlayer(player)
		for index, other in self.players do
			if other == player then
				table.remove(self.players, index)
				self.playersService.PlayerRemoving:Fire(player)
				if player.Character then
					player.Character:Destroy()
				end
				player.Parent = nil
				return
			end
		end
	end

	function self.position(player)
		return player.Character.HumanoidRootPart.CFrame.Position
	end

	-- Teleporte feito pelo "cliente" (exploit): muda a física sem o servidor saber.
	function self.forcePosition(player, x, y, z)
		player.Character.HumanoidRootPart.CFrame = roblox.CFrame.new(x, y, z)
		extras(player.Character.Humanoid).moveTarget = nil
	end

	function self.stop(player)
		extras(player.Character.Humanoid).moveTarget = nil
	end

	-- Um passo de caminhada legítima, desviando das paredes pela grade.
	function self.steer(player, x, z)
		local position = self.position(player)
		local nx, nz = x, z
		if position.Z < 0 or z < 0 then
			-- A área segura não faz parte da grade: entra e sai pela coluna central.
			if position.Z >= 0 then
				if math.abs(position.X) > 4 or position.Z > 6 then
					nx, nz = 0, 4
				else
					nx, nz = 0, -8
				end
			else
				local gx, gz = x, z
				if z >= 0 then
					gx, gz = 0, -8
				end
				nx, nz = self.layout.nextStep(position.X, position.Z, gx, gz)
				if z >= 0 and math.abs(position.X) < 8 and position.Z > -16 then
					nx, nz = position.X, z
				end
			end
		end
		player.Character.Humanoid:MoveTo(roblox.Vector3.new(nx, position.Y, nz))
	end

	-- Caminha até o ponto; devolve false se não chegar no prazo.
	function self.walk(player, x, z, timeout)
		local deadline = self.now + (timeout or 60)
		while self.now < deadline do
			local position = self.position(player)
			if math.abs(position.X - x) < 1.5 and math.abs(position.Z - z) < 1.5 then
				self.stop(player)
				return true
			end
			self.steer(player, x, z)
			self.advance(1 / 30)
		end
		return false
	end

	function self.count(kind)
		local total = 0
		for _, item in self.feedback do
			if item.kind == kind then
				total += 1
			end
		end
		return total
	end

	function self.shutdown()
		local running = #self.closeCallbacks
		for _, callback in self.closeCallbacks do
			self.task.spawn(function()
				callback()
				running -= 1
			end)
		end
		local deadline = self.now + 30
		while running > 0 and self.now < deadline do
			self.now += 0.1
			self.runQueue()
		end
		return running == 0
	end

	return self
end

return Engine
