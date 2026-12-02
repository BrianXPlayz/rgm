local module = {}

local gamemodes = {
	Initiation = {
		
	},
	Standard = {
		FullName = "Standard",
		Description = "An evaluation mode. Generate 10 GW, then shut down the reactor.",
		Goal = 10,
		Sections = {
			{
				Goal = 1,
				Cool = 50, -- +1 RP if you get it
				Stale = 100, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.015, -- By default, w/o extra from you
			},
			{
				Goal = 2,
				Cool = 50, -- +1 RP if you get it
				Stale = 90, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.02, -- By default, w/o extra from you
			},
			{
				Goal = 3,
				Cool = 45, -- +1 RP if you get it
				Stale = 85, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.02, -- By default, w/o extra from you
			},
			{
				Goal = 4,
				Cool = 42.5, -- +1 RP if you get it
				Stale = 80, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.025, -- By default, w/o extra from you
			},
			{
				Goal = 5,
				Cool = 42.5, -- +1 RP if you get it
				Stale = 75, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.025, -- By default, w/o extra from you
			},
			-- REAL ####
			{
				Goal = 6,
				Cool = 40, -- +1 RP if you get it
				Stale = 65, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.025, -- By default, w/o extra from you
			},
			{
				Goal = 7,
				Cool = 39, -- +1 RP if you get it
				Stale = 65, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.025, -- By default, w/o extra from you
			},
			{
				Goal = 8,
				Cool = 38, -- +1 RP if you get it
				Stale = 60, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.025, -- By default, w/o extra from you
			},
			{
				Goal = 9,
				Cool = 38, -- +1 RP if you get it
				Stale = 60, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.025, -- By default, w/o extra from you
			},
			{
				Goal = 10,
				Cool = 36.7, -- +1 RP if you get it
				Stale = 55, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.02, -- By default, w/o extra from you
			},
			-- Credits
			{
				Goal = 11,
				Limit = 30, -- Time limit
				SectionType = "Rush",
				Survival = false,
				-- When LIMIT is present, survival = true means limit = time until success
				-- When survival = false, is time limit until failure
				PowerGen = 0, -- By default, w/o extra from you
			},
			{
				Goal = 12.5,
				SectionType = "Rush",
				-- When LIMIT is present, survival = true means limit = time until success
				-- When survival = false, is time limit until failure
				PowerGen = 0.05, -- By default, w/o extra from you
			},
		},
		Torikans = {
			[5] = 420 -- 7 minutes or... let's go faster next time
		},
		-- Ranks = {OVERRIDE}
		IntensityCurve = {
			{
				-- INTENSITY LEVEL
				-- It's up to each mode to determine how intensity is calculated
				Degree = 1, -- Cosmetic

				Min = 0,
				Max = 10,

				Regen = 0.01, -- Integrity % given back per second IF no sources of loss

				-- Genuinely important stuff
				WarnMultiplier = 1,
				GraceMultiplier = 1,
				DecayMultiplier = 1, -- Integrity damage
				DamageMultiplier = 1, -- Player damage
				GroupPercent = 0.3, -- % (0-1) of hazards spawned per group
				-- Global multiplier for EVERYTHING. USE WITH CAUTION
				RPMultiplier = 1,
			},
			{
				-- INTENSITY LEVEL
				-- It's up to each mode to determine how intensity is calculated
				Degree = 2, -- Cosmetic

				Min = 10,
				Regen = 0.01,

				-- Genuinely important stuff
				WarnMultiplier = 0.2,
				GraceMultiplier = 0.5,
				DecayMultiplier = 3, -- Integrity damage
				DamageMultiplier = 3, -- Player damage
				GroupPercent = 1,
			},
			["LimitedRush"] = {
				Degree = "LimitedRush",
				
				Regen = 0,
				
				WarnMultiplier = 0,
				GraceMultiplier = 999,
				DecayMultiplier = 0,
				DamageMultiplier = 2.5,
				GroupPercent = 1
			},
			["PowerlessRush"] = {
				Degree = "PowerlessRush",

				Regen = 0,

				WarnMultiplier = 0,
				GraceMultiplier = 999,
				DecayMultiplier = 0,
				DamageMultiplier = 5,
				GroupPercent = 1
			}
		}
	},
	Crescendo = {

	},
	Deathwish = {

	},
	Marathon = {

	},
	Pacer = {

	},
}

function module:GetMode(name)
	return gamemodes[name]
end

return module