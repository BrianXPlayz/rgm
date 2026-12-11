local module = {}
-- Used for storing SP thresholds, etc.

local sStorage = game:GetService("ServerStorage")
local data = {
	-- Movement Section
	SpeedCap = 150,
	-- Friction Reducer
	FDeadzone = 12,
	FForce = 100000,
	FFrictionReduce = 0.975,
	FAirMultiplier = 0.925/0.975,
	FNormalMultiplier = 0.9/0.975,
	-- Hi-Speed Assist
	LerpFactor = 1,
	LerpForce = 10000,
	-- Momentum Controller
	MDeadzone = 5,
	MDecayFactor = 0.95,
	MStandstillMultiplier = 5,
	
	-- Combat Section
	BreakTimePerDamage = 0.1,
	HitstunCompoundFactor = 0,
	HitstunScaling = 0.9,
	HitstunThreshold = 0,
	MaxStun = 2,
	MinStun = 0.2,
	SanityForgiveness = 3, -- In studs
	StunTimeMultiplier = 1 / 60, -- 1 frame per unit of knockback
	TumbleThreshold = 60,
	
	MinHitstop = 0.05,
	MaxHitstop = 0.25,
	HitstopMultiplier = 1 / 4, -- 1 frame of hitstop per 5 frames of hitstun
	
	HealthTypes = {
		"Health", "Block", "Stamina"
	},
	HealthInfos = {
		Health = {
			Abbreviation = "HP",
			Color = Color3.new(1, 0, 0)
		},
		Block = {
			Abbreviation = "BL",
			Color = Color3.new(0.75, 0.75, 0.75)
		},
		Stamina = {
			Abbreviation = "ST",
			Color = Color3.new(0, 1, 1)
		}
	},
	SurgeCap = 400,
}

function module:GetValue(key)
	if key == nil then
		return data
	end
	return data[key]
end

return module