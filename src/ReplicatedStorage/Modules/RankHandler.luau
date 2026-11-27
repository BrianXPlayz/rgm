local module = {}

local rankColors = {
	M = {Image = "rbxassetid://131136573451508", Color = Color3.new(1, 1, 1)},
	P = {Image = "rbxassetid://99016115273333", Color = Color3.new(0, 1, 1)},
	["S+"] = {Image = "rbxassetid://85399626242015", Color = Color3.new(1, 0, 1)},
	S = {Image = "rbxassetid://70631278793630", Color = Color3.new(1, 0.835294, 0)},
	["A+"] = {MainText = "A", TopText = "+", Color = Color3.fromRGB(155, 255, 155)},
	["A"] = {MainText = "A", Color = Color3.fromRGB(0, 255, 0)},
	["B+"] = {MainText = "B", TopText = "+", Color = Color3.fromRGB(155, 222, 255)},
	["B"] = {MainText = "B", Color = Color3.fromRGB(0, 170, 255)},
	["C+"] = {MainText = "C", TopText = "+", Color = Color3.fromRGB(172, 155, 255)},
	["C"] = {MainText = "C", Color = Color3.fromRGB(43, 0, 255)},
	["D"] = {MainText = "D", Color = Color3.fromRGB(222, 155, 255)},
	["D-"] = {MainText = "D", TopText = "-", Color = Color3.fromRGB(170, 0, 255)},
	["F"] = {MainText = "F", Color = Color3.fromRGB(120, 120, 120)},
	["SUPER F"] = {MainText = "F", TopText = "SUPER", Color = Color3.fromRGB(70, 70, 70)},
}
local lamps = {
	Disaster = {
		[0] = {
			Color = Color3.new(0.392157, 0.392157, 0.392157),
			Text = "-"
		},
		[1] = {
			Color = Color3.new(0.392157, 0, 0),
			Text = "F"
		},
		[2] = {
			Color = Color3.new(0, 1, 0),
			Text = "C"
		},
		[3] = {
			Color = Color3.new(0.333333, 0, 1),
			Text = "NR"
		},
		[4] = {
			Color = Color3.new(1, 0, 1),
			Text = "ND"
		},
		[5] = {
			Color = Color3.new(0, 1, 1),
			Text = "X"
		},
		[6] = {
			Color = Color3.new(1, 1, 1),
			Rainbow = true,
			Text = "M"
		},
	},
	Story = {
		[0] = {
			Color = Color3.new(0.392157, 0.392157, 0.392157),
			Text = "-"
		},
		[1] = {
			Color = Color3.new(0.392157, 0, 0),
			Text = "F"
		},
		[2] = {
			Color = Color3.new(0, 1, 0),
			Text = "C"
		},
		[3] = {
			Color = Color3.new(0.333333, 0, 1),
			Text = "NR"
		},
		[4] = {
			Color = Color3.new(1, 0, 1),
			Text = "ND"
		},
		[5] = {
			Color = Color3.new(1, 1, 1),
			Rainbow = true,
			Text = "M"
		},
	}
}

function format_int(number, places) -- credit to Bart Kiers
	if type(places) == "number" then
		number = math.floor(number * 10^places)/10^places
		local cutoffs = places
		for i = 0, places do
			if number == math.floor(number * 10^i)/10^i then -- round check
				cutoffs = places - i
				break
			end
		end

		number = tostring(number)
		if cutoffs == places and places > 0 then -- add decimal
			number = number.."."
		end

		-- Now add zeroes
		for i = 1, cutoffs do
			number = number.."0"
		end
	end

	local i, j, minus, int, fraction = tostring(number):find('([-]?)(%d+)([.]?%d*)')
	-- reverse the int-string and append a comma to all blocks of 3 digits
	int = int:reverse():gsub("(%d%d%d)", "%1,")
	-- reverse the int-string back remove an optional comma and put the 
	-- optional minus and fractional part back
	return minus .. int:reverse():gsub("^,", "") .. fraction
end
function formatTime(val)
	local mins = math.floor(val/60)
	local secs = math.fmod(math.floor(val), 60)
	local msec = math.fmod(math.floor(val * 1000), 1000)
	local mString = tostring(msec)

	if secs < 10 then
		secs = "0"..tostring(secs)
	end
	for i = 1, 2 do
		if msec < 10^i then
			mString = "0"..mString
		end
	end
	return tostring(mins)..":"..tostring(secs).."."..mString
end

function module:GetRankColors()
	return rankColors
end

function module:GenerateRankContainer(title, subscript, star, pos, aPoint)
	if string.find(title, "*") then
		title = string.sub(title, 1, -2) -- Strip away the *
	end
	if rankColors[title] == nil then
		return nil
	end
	
	local clone = script.RankContainer:Clone()
	if typeof(pos) == "UDim2" then
		clone.Position = pos
	end
	if typeof(aPoint) == "Vector2" then
		clone.AnchorPoint = aPoint
	end
	if star then -- Add a star
		clone.Star.Visible = true
	end
	if title ~= "M" and tostring(subscript) and subscript ~= nil then -- Add a subscript
		if typeof(subscript) == "number" and subscript < 2 then
			clone.Subscript.Visible = false
		else
			clone.Subscript.Visible = true
			clone.Subscript.Text = subscript
		end
	end
	if rankColors[title]["Image"] then -- Image rank
		clone.RegularRank.Visible = false
		clone.Perfect.Image = rankColors[title]["Image"]
	else -- Normal rank
		clone.Perfect.Visible = false
		clone.RegularRank.RealRank.Text = rankColors[title]["MainText"]
		clone.RegularRank.RealRank.TextColor3 = rankColors[title]["Color"]
		local h, s, v = rankColors[title]["Color"]:ToHSV()
		clone.RegularRank.BackgroundColor3 = Color3.fromHSV(h, s * 50/255, v)
		clone.RegularRank.UIStroke.Color = Color3.fromHSV(h, s, v * 75/255)
	end
	if rankColors[title]["TopText"] then
		clone.TopText.Text = rankColors[title]["TopText"]
		clone.TopText.TextColor3 = rankColors[title]["Color"]
	end
	
	return clone
end

function module:GenerateRecord(obj, hierarchyNotUser)
	if obj["Rank"] == "X" then
		obj["Rank"] = "P"
	end
	if obj["Rank"] == "P+" then
		obj["Rank"] = "S+"
	end
	
	local rClone = script.RecordTemplate:Clone()
	
	if hierarchyNotUser then
		if obj.Mission then
			if obj["Chapter"] == nil or obj["Chapter"] == "" then
				rClone.Heading.User.Text = string.format("%s / All / %s", obj["Campaign"], obj["Mission"])
			else
				rClone.Heading.User.Text = string.format("%s / %s / %s", obj["Campaign"], obj["Chapter"], obj["Mission"])
			end
		else
			rClone.Heading.User.Text = obj.Disaster
		end
	end
	-- Change rank display
	local rankSus = nil
	if obj.Mission then
		rankSus = module:GenerateRankContainer(
			obj.Rank
		)
	else
		rankSus = module:GenerateRankContainer(
			obj.Rank,
			obj.Section,
			obj.Shutdown
		)
	end
	if rankSus then
		for i, child in ipairs(rankSus:GetChildren()) do
			-- Replace everything in current RankContainer w/ the RankSus counterparts
			if rClone:WaitForChild("RankContainer"):FindFirstChild(child.Name) then
				rClone.RankContainer[child.Name]:Destroy()
			end
			child.Parent = rClone.RankContainer
		end
	end
	
	-- Rank colors
	local rStats = rankColors[obj["Rank"]]
	local h, s, v = rStats["Color"]:ToHSV()
	-- Invert text sometimes
	if v <= 0.5 then
		for i, ch in ipairs(rClone.Stats:GetChildren()) do
			if ch.ClassName == "TextLabel" then
				ch.TextColor3 = Color3.new(1, 1, 1)
				ch.TextStrokeTransparency = 0
			end
		end
		for i, ch in ipairs(rClone.Heading:GetChildren()) do
			if ch.ClassName == "TextLabel" then
				ch.TextColor3 = Color3.new(1, 1, 1)
				ch.TextStrokeTransparency = 0
			end
		end
	end
	-- Set other texts
	rClone.DFG.Value.Text = format_int(obj["DFG"], 2)
	rClone.ClickDetect.UIGradient.Color = ColorSequence.new(rStats.Color, Color3.new(1, 1, 1))
	rClone.Stats.Score.Text = format_int(obj["Score"], 0)
	rClone.Stats.Accuracy.Text = format_int(obj["Accuracy"] * 100, 2).."%"
	if obj.Category == "Reactor" then
		rClone.Stats.LapCount.Text = tostring(obj["Section"]).." Lap"
		if obj["Section"] > 1 then
			rClone.Stats.LapCount.Text = rClone.Stats.LapCount.Text.."s"
		end
	end
	if obj["Alive"] == true then
		if obj["TotalTime"] then
			rClone.Stats.Time.Text = formatTime(obj["TotalTime"])
		else
			rClone.Stats.Time.Text = ""
		end
	else
		rClone.Stats.Time.Text = "Incomplete"
	end
	if rStats["Color"] == Color3.new(1, 1, 1) then
		rClone.ClickDetect.UIGradient:Destroy()
		local superItems = {
			rClone.ClickDetect,
		}
		for i = 1, #superItems do
			local gr = script.Rainbow:Clone()
			gr.Parent = superItems[i]
		end
	end
	
	return rClone
end

function module:GetLamp(list, num, laps)
	if lamps[list] == nil or lamps[list][num] == nil then
		return {
			Color = Color3.new(1, 0, 0),
			Text = "ERR"
		}
	end
	
	local lamp = lamps[list][num]
	if laps then
		lamp["TopText"] = tostring(laps)
	end
	return lamp
end

return module