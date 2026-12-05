local ts = game:GetService("TweenService")

--SERVICES

local bottom_midlights = game.Workspace.MLBottom.Lights.MidLights:GetChildren()
local top_midlights = game.Workspace.MLTop.Lights.MidLights:GetChildren()

local top_toplights = game.Workspace.MLTop.Lights.TopLights:GetChildren()
local bottom_toplights = game.Workspace.MLBottom.Lights.TopLights:GetChildren()

local bottomMLlights = game.Workspace.MLBottom.Lights
local topMLlights = game.Workspace.MLTop.Lights

--MAINLASER STUFF

local structureBigLights = game.Workspace.PowerLaserStructures.BigLights:GetChildren()

--STRUCTURE LIGHT STUFF


function joinLists(listA, listB)
	local result = {}
	for i=1, #listA do
		table.insert(result, listA[i])
	end
	for i=1, #listB do
		table.insert(result, listB[i])
	end
	return result
end


local midlights = joinLists(bottom_midlights,top_midlights)
local toplights = joinLists(bottom_toplights,top_toplights)


function InitialLights()
	--structures light section
	for i=1,#structureBigLights do
		local tween = ts:Create(structureBigLights[i],TweenInfo.new(2), {Color = Color3.new(1,1,1)})
		tween:Play()
	end

	--structures and power lasers section END

	game.Workspace.PowerLaserStructures.StructureSet12.LightsManager.Enabled = true
	game.Workspace.PowerLaserStructures.StructureSet34.LightsManager.Enabled = true
	game.Workspace.PowerLaserStructures.StructureSet56.LightsManager.Enabled = true
	game.Workspace.PowerLaserStructures.StructureSet78.LightsManager.Enabled = true

	-- main laser section start

	task.wait(10)

	local tween = ts:Create(bottomMLlights.BottomRingLight,TweenInfo.new(3), {Color = Color3.new(1,1,1)})
	tween:Play()
	local tween = ts:Create(topMLlights.BottomRingLight,TweenInfo.new(3), {Color = Color3.new(1,1,1)})
	tween:Play()

	task.wait(1)

	for i=1,#midlights do
		local tween = ts:Create(midlights[i],TweenInfo.new(5), {Color = Color3.new(1,1,1)})
		tween:Play()
	end

	task.wait(1)

	local tween = ts:Create(bottomMLlights.UpperRingLight,TweenInfo.new(3), {Color = Color3.new(1,1,1)})
	tween:Play()
	local tween = ts:Create(topMLlights.UpperRingLight,TweenInfo.new(3), {Color = Color3.new(1,1,1)})
	tween:Play()


	for i=1,#toplights do
		local tween = ts:Create(toplights[i],TweenInfo.new(5), {Color = Color3.new(1,1,1)})
		tween:Play()
	end

	--end of main laser section


end -- end of LightsOn function

InitialLights()