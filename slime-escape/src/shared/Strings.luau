--!strict
-- Textos do jogo. Toda chave precisa existir nos dois idiomas (verificado por teste).

local Strings = {}

local TEXTS: { [string]: { [string]: string } } = {
	en = {
		coins = "Coins",
		speedLevel = "Speed Lv. {level}",
		sprint = "RUN",
		carrying = "Crystals {count}/{max}  •  worth {value}",
		loading = "Loading your progress...",
		hintStart = "Enter the cave and grab crystals!",
		hintCarry = "Get back to the safe zone to earn coins!",
		hintSlime = "Take the slime to the safe zone!",
		hintChased = "RUN! Break its line of sight!",
		hintUpgrade = "You can afford more speed at the training pad!",
		banked = "+{coins} coins!",
		bankedChased = "Close call! +{coins} coins (escape bonus)",
		caught = "Grumo got you! You dropped {count} crystals.",
		caughtEmpty = "Grumo got you!",
		full = "Backpack full! Head back!",
		slimePicked = "Glub is on your head. Don't get caught!",
		slimeSaved = "Glub rescued! +{percent}% coins forever.",
		slimeOwned = "Glub is already your friend.",
		upgraded = "Speed level {level}!",
		notEnough = "You need {coins} more coins.",
		maxLevel = "Speed is already at max level!",
		temporary = "Couldn't load your save. Progress in this session won't be saved.",
		signSafe = "SAFE ZONE",
		signCave = "GRUMO'S CAVE",
		signUpgrade = "SPEED TRAINING",
		promptTrain = "Train",
		promptTrainCost = "Next level: {coins} coins",
		promptTrainMax = "Max level",
		promptRescue = "Rescue",
		slimeName = "Glub",
	},
	pt = {
		coins = "Moedas",
		speedLevel = "Velocidade Nv. {level}",
		sprint = "CORRER",
		carrying = "Cristais {count}/{max}  •  valem {value}",
		loading = "Carregando seu progresso...",
		hintStart = "Entre na caverna e pegue cristais!",
		hintCarry = "Volte à área segura para ganhar moedas!",
		hintSlime = "Leve o slime até a área segura!",
		hintChased = "CORRA! Saia da visão dele!",
		hintUpgrade = "Você já pode treinar velocidade na plataforma!",
		banked = "+{coins} moedas!",
		bankedChased = "Foi por pouco! +{coins} moedas (bônus de fuga)",
		caught = "O Grumo pegou você! {count} cristais perdidos.",
		caughtEmpty = "O Grumo pegou você!",
		full = "Mochila cheia! Hora de voltar!",
		slimePicked = "Glub está na sua cabeça. Não seja pego!",
		slimeSaved = "Glub resgatado! +{percent}% de moedas para sempre.",
		slimeOwned = "Glub já é seu amigo.",
		upgraded = "Velocidade nível {level}!",
		notEnough = "Faltam {coins} moedas.",
		maxLevel = "A velocidade já está no nível máximo!",
		temporary = "Não foi possível carregar seu progresso. Esta sessão não será salva.",
		signSafe = "ÁREA SEGURA",
		signCave = "CAVERNA DO GRUMO",
		signUpgrade = "TREINO DE VELOCIDADE",
		promptTrain = "Treinar",
		promptTrainCost = "Próximo nível: {coins} moedas",
		promptTrainMax = "Nível máximo",
		promptRescue = "Resgatar",
		slimeName = "Glub",
	},
}

Strings.Texts = TEXTS

function Strings.languageFor(localeId: string): string
	return if string.sub(string.lower(localeId), 1, 2) == "pt" then "pt" else "en"
end

function Strings.get(language: string, key: string, params: { [string]: any }?): string
	local texts = TEXTS[language] or TEXTS.en
	local text = texts[key] or TEXTS.en[key] or key
	return (
		string.gsub(text, "{(%w+)}", function(name: string): string
			local value = if params then params[name] else nil
			return if value == nil then "{" .. name .. "}" else tostring(value)
		end)
	)
end

return Strings
