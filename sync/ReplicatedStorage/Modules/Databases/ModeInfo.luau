local module = {}

local gamemodes = {
	Tutorial = {
		FullName = "Tutorial",
		Shortened = "???",
		Order = 0,
		Description = "You shouldn't be seeing this.",
		License = 0, -- 0 impact on License
		
		Unlisted = true, -- Don't show in the UI
		CustomTransition = true,

		Goal = 999,

		Sections = {
			{
				Goal = 999,
				LevelStop = true, -- Must gain power thru action to advance
				PowerGen = 0,
			}
		},
		IntensityCurve = {
			{
				Degree = 1, -- Cosmetic
				Min = 0, -- minimum intensity
				Max = 1, -- maximum intensity

				Regen = 10, -- Integrity % given back per second IF no sources of loss

				-- Genuinely important stuff
				WarnMultiplier = 2,
				GraceMultiplier = 2,
				DecayMultiplier = 0.01, -- Integrity damage
				GroupPercent = 1, -- % (0-1) of hazards spawned per group
				Stress = function()
					return 50
				end,
			},
		}
	},
	Initiation = {
		FullName = "Initiation",
		Shortened = "INIT",
		Order = 0,
		Description = "Start here. Generate 5 GW, then shut down the reactor.",
		License = 0.5, -- 0.5x impact on License
		
		Colors = {
			Gradient = ColorSequence.new(Color3.new(0.333333, 0.890196, 1), Color3.new(0.607843, 1, 1)),
			Heading = Color3.fromRGB(205, 255, 255)
		},

		Goal = 5,
		RankCap = 16,
		PowerlessThreshold = 9,
		
		Sections = {
			{
				Goal = 1,
				Cool = 100, -- +1 RP if you get it
				Stale = 150, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.015, -- By default, w/o extra from you
			},
			{
				Goal = 2,
				Cool = 80, -- +1 RP if you get it
				Stale = 120, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
			},
			{
				Goal = 3,
				Cool = 60, -- +1 RP if you get it
				Stale = 110, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
			},
			{
				Goal = 4,
				Cool = 50, -- +1 RP if you get it
				Stale = 100, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.015, -- By default, w/o extra from you
			},
			{
				Goal = 5,
				Cool = 45, -- +1 RP if you get it
				Stale = 90, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.015, -- By default, w/o extra from you
				RPMultiplier = 1.25,
			},
			-- Credits
			{
				Goal = 6,
				Limit = 60, -- Time limit
				SectionType = "Rush",
				Survival = true,
				-- When LIMIT is present, survival = true means limit = time until success
				-- When survival = false, is time limit until failure
				PowerGen = 1/60, -- By default, w/o extra from you
				Bonus = 1,
				RPMultiplier = 1.5,
			},
		},
		IntensityCurve = {
			{
				Degree = 1, -- Cosmetic
				Min = 0, -- minimum intensity
				Max = 1, -- maximum intensity

				Regen = 5, -- Integrity % given back per second IF no sources of loss

				-- Genuinely important stuff
				WarnMultiplier = 1,
				GraceMultiplier = 1.5,
				DecayMultiplier = 0.5, -- Integrity damage
				GroupPercent = 0.2, -- % (0-1) of hazards spawned per group
			},
			{
				Degree = 1, -- Cosmetic
				Min = 1, -- minimum intensity
				Max = 2, -- maximum intensity
				Stress = function(original)
					return (original - 1) * 20 -- 0 to 0.2
				end,
				Regen = 5, -- Integrity % given back per second IF no sources of loss
				WarnMultiplier = 0.75,
				GraceMultiplier = 1.4,
				DecayMultiplier = 0.5,
				GroupPercent = 0.3,
			},
			{
				Degree = 1, -- Cosmetic
				Min = 2, -- minimum intensity
				Max = 4, -- maximum intensity
				Stress = function(original)
					return (original - 2) * 20 + 20 -- 0.2 to 0.6
				end,
				Regen = 3.5, -- Integrity % given back per second IF no sources of loss
				WarnMultiplier = 0.55,
				GraceMultiplier = 1.3,
				DecayMultiplier = 0.6,
				GroupPercent = 0.4,
			},
			{
				Degree = 1, -- Cosmetic
				Min = 4, -- minimum intensity
				Max = 5, -- maximum intensity
				Stress = function(original)
					return (original - 4) * 20 + 60 -- 0.6 to 0.8
				end,
				Regen = 3, -- Integrity % given back per second IF no sources of loss
				WarnMultiplier = 0.4,
				GraceMultiplier = 1.15,
				DecayMultiplier = 0.7,
				GroupPercent = 0.45,
			},
			{
				Degree = 2, -- Cosmetic

				Min = 5,
				Max = 7,
				Stress = function(original)
					return (original - 5) * 10 + 80 -- 0.8 to 1
				end,
				Regen = 2,

				WarnMultiplier = 0.25,
				GraceMultiplier = 1,
				DecayMultiplier = 0.8, -- Integrity damage
				GroupPercent = 0.5,
			},
			{
				Degree = 3, -- Cosmetic

				Min = 7,
				Max = 8,
				Regen = 1.5,
				Stress = function(original)
					return (original - 7) * 25 + 100 -- 1 to 1.25
				end,

				WarnMultiplier = 0,
				GraceMultiplier = 1,
				DecayMultiplier = 0.9, -- Integrity damage
				GroupPercent = 0.6,
			},
			{
				Degree = 3, -- Cosmetic

				Min = 8,
				Max = 10,
				Regen = 1,
				Stress = function(original)
					return (original - 8) * 15 + 125 -- 1.25 to 1.55
				end,

				WarnMultiplier = 0,
				GraceMultiplier = 0.8,
				DecayMultiplier = 1, -- Integrity damage
				GroupPercent = 0.7,
			},
			["LimitedRush"] = {
				Degree = "LimitedRush",

				Regen = 0,
				Stress = 0,

				WarnMultiplier = 1,
				GraceMultiplier = 999,
				DecayMultiplier = 0,
				GroupPercent = 0.5
			},
			["PowerlessRush"] = {
				Degree = "PowerlessRush",

				Regen = 0,
				Stress = 0,

				WarnMultiplier = 0,
				GraceMultiplier = 999,
				DecayMultiplier = 0,
				GroupPercent = 0.75
			}
		}
	},
	Standard = {
		FullName = "Standard",
		Shortened = "STDARD",
		Order = 1,
		Description = "An evaluation mode. Generate 10 GW, then shut down the reactor.",
		License = 1, -- 1x weight on Licensed Rank
		
		Colors = {
			Gradient = ColorSequence.new(Color3.new(0.333333, 1, 0.490196), Color3.new(0.607843, 1, 0.796078)),
			Heading = Color3.fromRGB(205, 255, 205)
		},
		
		Goal = 10,
		PowerlessThreshold = 26,
		Sections = {
			{
				Goal = 1,
				Cool = 60, -- +1 RP if you get it
				Stale = 90, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
			},
			{
				Goal = 2,
				Cool = 50, -- +1 RP if you get it
				Stale = 80, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
			},
			{
				Goal = 3,
				Cool = 45, -- +1 RP if you get it
				Stale = 70, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
			},
			{
				Goal = 4,
				Cool = 40, -- +1 RP if you get it
				Stale = 65, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
			},
			{
				Goal = 5,
				Cool = 37.5, -- +1 RP if you get it
				Stale = 62.5, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
			},
			-- REAL ####
			{
				Goal = 6,
				Cool = 35, -- +1 RP if you get it
				Stale = 50, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
				RPMultiplier = 1.1,
			},
			{
				Goal = 7,
				Cool = 34, -- +1 RP if you get it
				Stale = 49, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
				RPMultiplier = 1.1,
			},
			{
				Goal = 8,
				Cool = 33, -- +1 RP if you get it
				Stale = 48, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
				RPMultiplier = 1.2,
			},
			{
				Goal = 9,
				Cool = 32, -- +1 RP if you get it
				Stale = 47, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
				RPMultiplier = 1.2,
			},
			{
				Goal = 10,
				Cool = 30, -- +1 RP if you get it
				Stale = 45, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
				RPMultiplier = 1.2,
			},
			-- Credits
			{
				Goal = 11,
				Limit = 40, -- Time limit
				SectionType = "Rush",
				Survival = false,
				-- When LIMIT is present, survival = true means limit = time until success
				-- When survival = false, is time limit until failure
				PowerGen = 0, -- By default, w/o extra from you
				
				Bonus = 1,
			},
			{
				Goal = 12.5,
				SectionType = "Rush",
				PowerGen = 0.025, -- By default, w/o extra from you
				LevelStop = false,
				
				Bonus = 0.8,
				RPMultiplier = 1.5,
			},
		},
		Torikans = {
			[5] = 300 -- 5 minutes or... let's go faster next time
		},
		-- Ranks = {OVERRIDE}
		IntensityCurve = {
			{
				Degree = 1, -- Cosmetic
				Min = 0, -- minimum intensity
				Max = 1, -- maximum intensity

				Regen = 5, -- Integrity % given back per second IF no sources of loss

				-- Genuinely important stuff
				WarnMultiplier = 1,
				GraceMultiplier = 1,
				DecayMultiplier = 1, -- Integrity damage
				GroupPercent = 0.3, -- % (0-1) of hazards spawned per group
			},
			{
				Degree = 1, -- Cosmetic
				Min = 1, -- minimum intensity
				Max = 2, -- maximum intensity
				Stress = function(original)
					return (original - 1) * 25 -- 0 to 0.25
				end,
				Regen = 5, -- Integrity % given back per second IF no sources of loss
				WarnMultiplier = 0.75,
				GroupPercent = 0.35,
			},
			{
				Degree = 1, -- Cosmetic
				Min = 2, -- minimum intensity
				Max = 4, -- maximum intensity
				Stress = function(original)
					return (original - 2) * 25 + 25 -- 0.25 to 0.75
				end,
				Regen = 3.5, -- Integrity % given back per second IF no sources of loss
				WarnMultiplier = 0.5,
				GroupPercent = 0.4,
			},
			{
				Degree = 1, -- Cosmetic
				Min = 4, -- minimum intensity
				Max = 5, -- maximum intensity
				Stress = function(original)
					return (original - 4) * 25 + 75 -- 0.75 to 1
				end,
				Regen = 3, -- Integrity % given back per second IF no sources of loss
				WarnMultiplier = 0.2,
				GroupPercent = 0.45,
			},
			{
				Degree = 2, -- Cosmetic

				Min = 5,
				Max = 7,
				Stress = function(original)
					return (original - 5) * 12.5 + 100 -- 1 to 1.25
				end,
				Regen = 2,
				
				WarnMultiplier = 0,
				GraceMultiplier = 0.9,
				DecayMultiplier = 1.1, -- Integrity damage
				GroupPercent = 0.6,
			},
			{
				Degree = 3, -- Cosmetic

				Min = 7,
				Max = 8,
				Regen = 1.5,
				Stress = function(original)
					return (original - 7) * 25 + 125 -- 1.25 to 1.5
				end,

				WarnMultiplier = 0,
				GraceMultiplier = 0.8,
				DecayMultiplier = 1.1, -- Integrity damage
				GroupPercent = 0.8,
			},
			{
				Degree = 3, -- Cosmetic

				Min = 8,
				Max = 10,
				Regen = 1,
				Stress = function(original)
					return (original - 8) * 15 + 150 -- 1.5 to 1.8
				end,

				WarnMultiplier = 0,
				GraceMultiplier = 0.75,
				DecayMultiplier = 1.25, -- Integrity damage
				GroupPercent = 1,
			},
			{
				Degree = 3, -- Cosmetic

				Min = 10,
				Max = 12,
				Regen = 1,
				Stress = function(original)
					return (original - 10) * 10 + 180 -- 1.8 to 2
				end,

				WarnMultiplier = 0,
				GraceMultiplier = 0.7,
				DecayMultiplier = 1.35, -- Integrity damage
				GroupPercent = 1,
			},
			{
				Degree = 4, -- Cosmetic

				Min = 12,
				Regen = 1,
				Stress = function(original)
					return (original - 10) * 5 + 200 -- 2 + 0.05 per intensity
				end,

				WarnMultiplier = 0,
				GraceMultiplier = 0.55,
				DecayMultiplier = 1.5, -- Integrity damage
				GroupPercent = 1,
			},
			["LimitedRush"] = {
				Degree = "LimitedRush",
				
				Regen = 0,
				Stress = 0,
				
				WarnMultiplier = 0,
				GraceMultiplier = 999,
				DecayMultiplier = 0,
				GroupPercent = 1,
				
				RPMultiplier = 0.65,
				PowerMultiplier = 2,
			},
			["PowerlessRush"] = {
				Degree = "PowerlessRush",

				Regen = 0,
				Stress = 0,

				WarnMultiplier = 0,
				GraceMultiplier = 999,
				DecayMultiplier = 0,
				GroupPercent = 1,
				
				RPMultiplier = 1,
			}
		}
	},
	Advance = {
		FullName = "Advance",
		Shortened = "ADVANCE",
		Order = 1,
		Description = "Standard mode too easy? Still want to be tested? Play this.",
		License = 0, -- 1x weight on Licensed Rank

		Colors = {
			Gradient = ColorSequence.new(Color3.new(1, 0.890196, 0.333333), Color3.new(1, 0.737255, 0.607843)),
			Heading = Color3.fromRGB(255, 238, 205)
		},

		Goal = 10,
		PowerlessThreshold = 26,
		Sections = {
			{
				Goal = 1,
				Cool = 45, -- +1 RP if you get it
				Stale = 60, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
				RPMultiplier = 0.7,
			},
			{
				Goal = 2,
				Cool = 42.5, -- +1 RP if you get it
				Stale = 55, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
				RPMultiplier = 0.8,
			},
			{
				Goal = 3,
				Cool = 37.5, -- +1 RP if you get it
				Stale = 50, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
				RPMultiplier = 0.875,
			},
			{
				Goal = 4,
				Cool = 35, -- +1 RP if you get it
				Stale = 49, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
				RPMultiplier = 0.95,
			},
			{
				Goal = 5,
				Cool = 34, -- +1 RP if you get it
				Stale = 48, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
			},
			-- REAL ####
			{
				Goal = 6,
				Cool = 33, -- +1 RP if you get it
				Stale = 47, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
				RPMultiplier = 1.1,
			},
			{
				Goal = 7,
				Cool = 32, -- +1 RP if you get it
				Stale = 45, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
				RPMultiplier = 1.2,
			},
			{
				Goal = 8,
				Cool = 32, -- +1 RP if you get it
				Stale = 43, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
				RPMultiplier = 1.2,
			},
			{
				Goal = 9,
				Cool = 31, -- +1 RP if you get it
				Stale = 41, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
				RPMultiplier = 1.3,
			},
			{
				Goal = 10,
				Cool = 30, -- +1 RP if you get it
				Stale = 40, -- -1 RP if you get it
				LevelStop = true, -- Must gain power thru action to advance

				PowerGen = 0.01, -- By default, w/o extra from you
				RPMultiplier = 1.3,
			},
			-- Credits
			{
				Goal = 11,
				Limit = 35, -- Time limit
				SectionType = "Rush",
				Survival = false,
				-- When LIMIT is present, survival = true means limit = time until success
				-- When survival = false, is time limit until failure
				PowerGen = 0, -- By default, w/o extra from you

				Bonus = 1,
			},
			{
				Goal = 12.5,
				SectionType = "Rush",
				PowerGen = 0.025, -- By default, w/o extra from you
				LevelStop = false,

				Bonus = 0.8,
				RPMultiplier = 1.5,
			},
		},
		Torikans = {
			[5] = 240 -- 4 minutes or... let's go faster next time
		},
		-- Ranks = {OVERRIDE}
		IntensityCurve = {
			{
				Degree = 2, -- Cosmetic

				Min = 0,
				Max = 2,
				Stress = function(original)
					return original * 25 + 100 -- 1 to 1.5
				end,
				Regen = 2,

				WarnMultiplier = 0.5,
				GraceMultiplier = 0.9,
				DecayMultiplier = 1.1, -- Integrity damage
				GroupPercent = 0.6,
			},
			{
				Degree = 2, -- Cosmetic
				Min = 2, -- minimum intensity
				Max = 4, -- maximum intensity
				Stress = function(original)
					return (original - 2) * 25 + 150 -- 1.5 to 2
				end,
				Regen = 1.75,
				WarnMultiplier = 0,
				GraceMultiplier = 0.85,
				DecayMultiplier = 1.15, -- Integrity damage
				GroupPercent = 0.8,
			},
			{
				Degree = 2, -- Cosmetic
				Min = 4, -- minimum intensity
				Max = 6, -- maximum intensity
				Stress = function(original)
					return (original - 4) * 12.5 + 200 -- 2 to 2.25
				end,
				Regen = 1.5, -- Integrity % given back per second IF no sources of loss
				WarnMultiplier = 0,
				GraceMultiplier = 0.8,
				DecayMultiplier = 1.2, -- Integrity damage
				GroupPercent = 0.8,
			},
			{
				Degree = 3, -- Cosmetic
				Min = 6, -- minimum intensity
				Max = 7, -- maximum intensity
				Stress = function(original)
					return (original - 6) * 12.5 + 225 -- 2.25 to 2.375
				end,
				Regen = 1,
				WarnMultiplier = 0,
				GraceMultiplier = 0.75,
				DecayMultiplier = 1.2, -- Integrity damage
				GroupPercent = 0.8,
			},
			{
				Degree = 3, -- Cosmetic

				Min = 7,
				Max = 8,
				Stress = function(original)
					return (original - 7) * 12.5 + 237.5 -- 2.375 to 2.5
				end,
				Regen = 1,

				WarnMultiplier = 0,
				GraceMultiplier = 0.7,
				DecayMultiplier = 1.1, -- Integrity damage
				GroupPercent = 0.8,
			},
			{
				Degree = 3, -- Cosmetic

				Min = 8,
				Max = 10,
				Regen = 1,
				Stress = function(original)
					return (original - 8) * 10 + 250 -- 2.5 to 2.7
				end,

				WarnMultiplier = 0,
				GraceMultiplier = 0.65,
				DecayMultiplier = 1.2, -- Integrity damage
				GroupPercent = 0.8,
			},
			{
				Degree = 4, -- Cosmetic

				Min = 10,
				Max = 12,
				Regen = 0.75,
				Stress = function(original)
					return (original - 10) * 5 + 270 -- 2.7 to 2.8
				end,

				WarnMultiplier = 0,
				GraceMultiplier = 0.6,
				DecayMultiplier = 1.35, -- Integrity damage
				GroupPercent = 1,
			},
			{
				Degree = 4, -- Cosmetic

				Min = 12,
				Max = 14,
				Regen = 0.75,
				Stress = function(original)
					return (original - 12) * 5 + 280 -- 2.8 + 0.05 per intensity
				end,

				WarnMultiplier = 0,
				GraceMultiplier = 0.55,
				DecayMultiplier = 1.5, -- Integrity damage
				GroupPercent = 1,
			},
			{
				Degree = 4, -- Cosmetic

				Min = 14,
				Regen = 0.75,
				Stress = function(original)
					return (original - 14) * 5 + 290 -- 2.8 + 0.05 per intensity
				end,

				WarnMultiplier = 0,
				GraceMultiplier = 0.5,
				DecayMultiplier = 1.25, -- Integrity damage
				GroupPercent = 1,
			},
			["LimitedRush"] = {
				Degree = "LimitedRush",

				Regen = 0,
				Stress = 0,

				WarnMultiplier = 0,
				GraceMultiplier = 0.6,
				DecayMultiplier = 1,
				GroupPercent = 1,

				RPMultiplier = 0.65,
				PowerMultiplier = 1.5,
			},
			["PowerlessRush"] = {
				Degree = "PowerlessRush",

				Regen = 0,
				Stress = 0,

				WarnMultiplier = 0,
				GraceMultiplier = 0.6,
				DecayMultiplier = 1,
				GroupPercent = 1,

				RPMultiplier = 1,
				PowerMultiplier = 1.1,
			}
		}
	},
	--[[
	Crescendo = {
		License = 1,
	},
	Deathwish = {
		License = 2,
	},
	Marathon = {
		License = 0,
	},
	Pacer = {
		License = 0,
	},
	Quattuorial = {
		FullName = "QUATTUORIAL",
		Shortened = "QTRL",
		Order = 1,
		Description = "What... the... Good luck. Power generation is off.",
		License = 0, -- Won't contribute to your License
		
		Colors = {
			Gradient = ColorSequence.new(Color3.new(0.443137, 0.333333, 1), Color3.new(1, 0.737255, 0.607843)),
			Heading = Color3.fromRGB(255, 0, 0)
		},

		Goal = 10,
		Sections = {
			{
				Goal = 1,
				Survival = true,
				Limit = 30,
				
				PowerGen = 0, -- By default, w/o extra from you
			},
			{
				Goal = 2,
				Survival = true,
				Limit = 18,

				PowerGen = 0, -- By default, w/o extra from you
			},
			{
				Goal = 3,
				Survival = true,
				Limit = 28,

				PowerGen = 0, -- By default, w/o extra from you
			},
			{
				Goal = 4,
				Survival = true,
				Limit = 22,

				PowerGen = 0, -- By default, w/o extra from you
			},
			-- ONE MORE SET
			{
				Goal = 12.5,
				SectionType = "Rush",
				Survival = true,
				Limit = 11,
				PowerGen = 0, -- By default, w/o extra from you
			},
		},
		-- Ranks = {OVERRIDE}
		IntensityCurve = {
			{
				Degree = 6, -- Cosmetic
				Min = 0, -- minimum intensity
				Max = 1, -- maximum intensity

				Regen = 0.05, -- Integrity % given back per second IF no sources of loss

				-- Genuinely important stuff
				WarnMultiplier = 1,
				GraceMultiplier = 1,
				DecayMultiplier = 1, -- Integrity damage
				GroupPercent = 1, -- % (0-1) of hazards spawned per group
			},
		}
	},
	]]
}

-- Automations
for name, val in pairs(gamemodes) do
	if val.Sections then
		if #val.Sections > 1 then
			for i, v in ipairs(val.Sections) do
				if v.SectionType == "Rush" and val.Sections[i - 1].SectionType ~= "Rush" then
					for section = i - 1, 1, -1 do
						if val.Sections[section].SectionType ~= "Rush" and val.Sections[section].Goal then
							val.RushGoal = val.Sections[section].Goal
							break
						end
					end
					break
				end
			end
		end
		val.TrueGoal = val.Sections[#val.Sections].Goal or val.Goal
	end
end

-- Functions
function module:GetMode(name)
	return gamemodes[name]
end

function module:GetModes()
	return gamemodes
end

return module