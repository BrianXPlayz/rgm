local module = {}

local rStorage = game:GetService("ReplicatedStorage")
local DSHandler = require(rStorage:WaitForChild("DataStoreHandler"))

local dfgValues = {
	Easy = 0,
	Normal = 0,
	Hard = 0,
	Difficult = 0,
	Intense = 0,
	["Soul-Crushing"] = 0,
	Unreal = 0,
}
local gradients = {
	Easy = ColorSequence.new(Color3.new(0.705882, 1, 0.705882), Color3.new(0.901961, 1, 0.901961)),
	Normal = ColorSequence.new(Color3.new(1, 1, 0.607843), Color3.new(0.984314, 1, 0.901961)),
	Hard = ColorSequence.new(Color3.new(1, 0.901961, 0.607843), Color3.new(1, 0.941176, 0.901961)),
	Difficult = ColorSequence.new(Color3.new(1, 0.509804, 0.509804), Color3.new(1, 0.803922, 0.803922)),
	Intense = ColorSequence.new(Color3.new(0.588235, 0.12549, 0.12549), Color3.new(0.392157, 0.160784, 0.160784)),
	["Soul-Crushing"] = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(0.411765, 0.411765, 1)),
		ColorSequenceKeypoint.new(1/3, Color3.new(0.411765, 0.803922, 1)),
		ColorSequenceKeypoint.new(2/3, Color3.new(0.411765, 1, 1)),
		ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1))
	}),
	Unreal = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 0.411765, 0.411765)),
		ColorSequenceKeypoint.new(1/3, Color3.new(0.411765, 1, 0.411765)),
		ColorSequenceKeypoint.new(2/3, Color3.new(0.411765, 0.803922, 1)),
		ColorSequenceKeypoint.new(1, Color3.new(0.705882, 0.411765, 1))
	}),
	-- Unreal = ColorSequence.new(Color3.new(1, 0.215686, 1), Color3.new(0.607843, 0.411765, 1)),
}

local badges = {
	Main = {
		["Run While You Can"] = {
			Difficulty = "Easy",
			Description = "Join the game.",
		},
	},
	Combat = {
		["Carried Away"] = {
			Difficulty = "Difficult",
			Description = "Deal at least 100 damage more than is necessary to empty a Health/Armor/Shield bar.",
		},
		["Tennis!?"] = {
			Difficulty = "Hard",
			Description = "Parry an attack that has already been parried once.",
		},
		["Insult To Injury"] = {
			Difficulty = "Difficult",
			Description = "KO an enemy by parrying their own attack.",
		},
		["Worst Way To Go"] = {
			Difficulty = "Intense",
			Description = "KO an enemy only using their own attacks.",
		},
		["Perfection"] = {
			Difficulty = "Intense",
			Description = "Reach the Perfect style rank and maintain it for at least 3 seconds.",
		},
		["Grandmaster of Style"] = {
			Difficulty = "Soul-Crushing",
			Description = "Land at least 100 hits and deal at least 1,500 damage in a combo while maintaining the Perfect style rank for at least 20 seconds.",
		},
		["Let's Go, Justin!"] = {
			Difficulty = "Intense",
			Description = "Parry 15 attacks without taking any damage, starting at Danger (<20% health).",
		},
	},
	Events = {
		["Ignition!"] = {
			Difficulty = "Normal",
			Description = "",
			LayoutOrder = 1,
		},
		["The Pain Begins"] = {
			Difficulty = "Normal",
			Description = "",
			LayoutOrder = 2,
		},
		["Good DAY, Sir!"] = {
			Difficulty = "Hard",
			Description = "",
			LayoutOrder = 3,
		},
		["Three Feet In Front Of You"] = {
			Difficulty = "Hard",
			Description = "",
			LayoutOrder = 4,
		},
		["Hyperloop Survivor"] = {
			Difficulty = "Hard",
			Description = "",
			LayoutOrder = 5,
		},
		["Bunker Survivor"] = {
			Difficulty = "Hard",
			Description = "",
			LayoutOrder = 6,
		},
		["Surface Survivor"] = {
			Difficulty = "Hard",
			Description = "",
			LayoutOrder = 7,
		},
		["What!? How!?"] = {
			Difficulty = "Difficult",
			Description = "",
			LayoutOrder = 8,
		},
		["Freeloader"] = {
			Difficulty = "Hard",
			Description = "",
			LayoutOrder = 9,
		},
		["Unstable Rewind"] = {
			Difficulty = "Normal",
			Description = "",
			LayoutOrder = 10,
		},
		["Reactor Sniper"] = {
			Difficulty = "Difficult",
			Description = "",
			LayoutOrder = 11,
		},
		["Imagine The Nerves"] = {
			Difficulty = "Intense",
			Description = "",
			LayoutOrder = 12,
		},
		["The Sum Of All Fears"] = {
			Difficulty = "Soul-Crushing",
			Description = "",
			LayoutOrder = 13,
		},
		["S RANK - 1 Perfect Lap!"] = {
			Difficulty = "Difficult",
			Description = "",
			LayoutOrder = 14,
		},
		["S* RANK - S Rank Shutdown!"] = {
			Difficulty = "Intense",
			Description = "",
			LayoutOrder = 15,
		},
		["P RANK - 2 Perfect Laps!"] = {
			Difficulty = "Intense",
			Description = "",
			LayoutOrder = 16,
		},
		["P* RANK - P Rank Shutdown!!"] = {
			Difficulty = "Soul-Crushing",
			Description = "",
			LayoutOrder = 17,
		},
		["X RANK - Full Perfect Run!"] = {
			Difficulty = "Soul-Crushing",
			Description = "",
			LayoutOrder = 18,
		},
		["X* RANK - X Rank Shutdown!!!"] = {
			Difficulty = "Soul-Crushing",
			Description = "",
			LayoutOrder = 19,
		},
		["Legendary"] = {
			Difficulty = "Unreal",
			Description = "",
			LayoutOrder = 20,
		},
	}
}

function module:GetBadgeInfo(item)
	for category, set in pairs(badges) do
		if set[item] then
			return set[item]
		end
	end
	return nil
end

function module:GetDifficultyGradient(diff)
	return gradients[diff]
end

function module:GetValue(object)
	if type(object) == "table" then
		return dfgValues[object["Difficulty"]]
	else
		return dfgValues[object]
	end
end

function module:GetNumOfBadges(category)
	local count = 0
	for cat, set in pairs(badges) do
		if category == cat or category == nil or category == "Total" then
			for i, v in pairs(set) do
				count += 1
			end
		end
	end
	return count
end

function module:GetBadgeDFG(plr, file)
	local sum = 0
	local totalTable = DSHandler:GetValue(plr, "Badges", file)
	for cat, set in pairs(totalTable) do
		if typeof(set) ~= "table" then
			continue
		end
		for badge, confirm in pairs(set) do
			if confirm and dfgValues[badges[cat][badge]["Difficulty"]] then
				sum += dfgValues[badges[cat][badge]["Difficulty"]]
			end
		end
	end
	return sum
end

return module