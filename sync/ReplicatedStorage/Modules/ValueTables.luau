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
	LerpForce = 5000,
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
	StunTimeMultiplier = 1 / 60, -- 1 frame per unit
	TumbleThreshold = 60,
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
	
	-- Disaster Section
	PanelDamageThreshold = 100,
	PanelPlayerReq = 0.5,
	ShockwaveDamage = 30,
	ShockwaveDecay = 0.5,
	InstantDisasterInfo = {
		VoteDuration = 60,
	},
	
	-- Mission Section
	StartSpeedBoosts = {
		Perfect = 1,
		Good = 0.6,
		Okay = 0
	},
	StartSPBoosts = {
		Perfect = 500,
		Good = 250,
		Okay = 100
	},
	
	-- UI Section
	GearColors = {
		Melee = Color3.fromRGB(255, 84, 84),
		Ranged = Color3.fromRGB(163, 174, 255),
		Special = Color3.fromRGB(255, 201, 107),
		Kicks = Color3.fromRGB(194, 163, 255),
		Sugarcoater = Color3.fromRGB(85, 255, 127),
	},
	
	-- DFG Section
	TimeUncapStart = 0.85,
	TUFactor = 0.04,
}

function module:GetValue(key)
	if key == nil then
		return data
	end
	return data[key]
end

return module