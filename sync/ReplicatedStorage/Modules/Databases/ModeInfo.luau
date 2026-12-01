local module = {}

local gamemodes = {
	Test = {
		FullName = "Test",
		Description = "dev test",
		Goal = 5,
		Sections = {
			{
				Goal = 1,
				Regen = 100, -- literally cannot die
				Cool = 67, -- +1 RP if you get it
				Stale = 100, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance
				
				PowerGen = 0.015, -- By default, w/o extra from you
			},
			{
				Goal = 5,
				Cool = 67,
				Stale = 100,
				-- When LIMIT is present, survival = true means time until success
				-- When survival = false, is time limit until failure
				PowerGen = 0.025, -- By default, w/o extra from you
			},
			{
				Limit = 60, -- Time limit
				Survival = true,
				-- When LIMIT is present, survival = true means limit = time until success
				-- When survival = false, is time limit until failure
				PowerGen = 0.025, -- By default, w/o extra from you
			}
		},
		Ranks = {
			{
				Value = "SUPER FIRED",
				Threshold = 0,
			},
			{
				Value = "GRAND DAD",
				Threshold = 1,
			},
		},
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
		}
	},
	Initiation = {
		
	},
	Standard = {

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