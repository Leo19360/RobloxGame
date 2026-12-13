--!strict
-- Récompenses quotidiennes : une par jour, la série repart à zéro après 48 h sans connexion.

export type Reward = { day: number, money: number, lucky: number, double: number, text: string }

local Daily = {
	COOLDOWN = 20 * 3600, -- on peut réclamer 20 h après la dernière fois
	STREAK_RESET = 48 * 3600,
	rewards = {
		{ day = 1, money = 300, lucky = 0, double = 0, text = "300 $" },
		{ day = 2, money = 0, lucky = 600, double = 0, text = "Lucky Boost 10 min" },
		{ day = 3, money = 1500, lucky = 0, double = 0, text = "1 500 $" },
		{ day = 4, money = 0, lucky = 0, double = 600, text = "Double Money 10 min" },
		{ day = 5, money = 5000, lucky = 0, double = 0, text = "5 000 $" },
		{ day = 6, money = 0, lucky = 900, double = 900, text = "Les deux boosts 15 min" },
		{ day = 7, money = 20000, lucky = 1200, double = 1200, text = "20 000 $ + boosts 20 min" },
	} :: { Reward },
}

function Daily.nextDay(lastDaily: number, streak: number, now: number): number
	if now - lastDaily > Daily.STREAK_RESET then
		return 1
	end
	return (streak % #Daily.rewards) + 1
end

return Daily
