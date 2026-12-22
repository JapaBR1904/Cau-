--!strict
-- Todos os números de balanceamento ficam aqui. Nenhum outro módulo deve ter "número mágico" de gameplay.

local Config = {
	TickRate = 10, -- passos de simulação do servidor por segundo

	Movement = {
		BaseWalkSpeed = 16,
		SpeedPerLevel = 0.5,
		MaxSpeedLevel = 10,
		SprintMultiplier = 1.5,
		LoadPenaltyPerCrystal = 0.02, -- cada cristal carregado deixa o jogador 2% mais lento
	},

	Stamina = {
		Max = 100,
		DrainPerSecond = 22,
		RegenPerSecond = 14,
		RegenDelay = 1,
		MinToStart = 15, -- evita ligar/desligar o sprint a cada instante com a barra vazia
	},

	Loot = {
		Capacity = 10,
		CollectRadius = 6,
		MaxCollectHeight = 12, -- diferença vertical máxima entre jogador e cristal
		RespawnSeconds = 20,
		TierValue = { 1, 3, 8 },
	},

	Reward = {
		ChaseBonus = 0.25, -- escapou depois de ser perseguido
	},

	Upgrade = {
		SpeedBaseCost = 15,
		SpeedCostGrowth = 1.5,
	},

	Monster = {
		PatrolSpeed = 9,
		SearchSpeed = 13,
		ChaseSpeed = 18,
		SightRange = 45,
		HearingRange = 14,
		SprintHearingRange = 24,
		CatchRadius = 5.5,
		AlertSeconds = 0.8, -- aviso antes de correr: a captura precisa parecer justa
		LoseSightSeconds = 3.5,
		SearchSeconds = 4,
		MaxChaseSeconds = 14,
		RestSeconds = 4,
		SwitchTargetRatio = 0.6, -- só troca de alvo se o outro estiver bem mais perto
		StuckSeconds = 3,
	},

	Safety = {
		CaughtGraceSeconds = 3,
		TeleportGraceSeconds = 1,
		SpeedTolerance = 1.25,
		BurstSeconds = 4, -- folga para picos de latência
		SpeedMemorySeconds = 1, -- ao desacelerar, o cliente ainda anda rápido por alguns instantes
		SprintRequestsPerSecond = 8,
		SprintRequestBurst = 12,
		PromptExtraDistance = 5,
	},

	Data = {
		StoreName = "PlayerData_v1",
		AutosaveSeconds = 90,
		LockTtlSeconds = 300,
		LoadAttempts = 4,
		LockedAttempts = 8,
		LockedRetrySeconds = 5,
		SaveAttempts = 4,
		MaxCoins = 1e12,
	},

	Slimes = {
		glub = { CoinBonus = 0.1, Color = Color3.fromRGB(105, 230, 130) },
	} :: { [string]: { CoinBonus: number, Color: Color3 } },
}

return Config
