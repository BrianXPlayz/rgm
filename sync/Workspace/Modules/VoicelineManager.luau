local module = {}

local Voicelines = {
	-- Startup Group
	Startup = {
		-- Step 1 --
		PreStartupWrongScript = {0, 10}, -- "attention, the startup has been engaged, please evacuate from- oh wait, wrong script..."
		StabLasersPriming = {11, 14}, -- "stabilisation lasers are priming... stand by"
		Step1Complete = {15, 19.25}, -- "stabilization lasers are primed, check the startup panel for 3 new tasks!"
		Step2Skipped = {20, 26.5}, -- "stabilization lasers are pr- okay, seems like you’re already done!"
		
		-- Step 2
		AllTasksCompleted = {27, 30}, -- "that's all of them..." (pre-start)
		
		-- Step 3
		StartupWarning = {31, 37}, -- "attention, we're starting the PBR soon"
		ShieldBeingFormed = {38, 47}, -- "attention the core shield is being formed... "
		FormingShieldNow = {48, 51}, -- "alright is everyone out?..."
		LowShieldReserves = {52, 61}, -- "unfortunately SOMEbody forgot to fill the shield reserves.. or someone drained them..."
		ShieldFormed = {62.5, 65.5}, -- "shield formation is done..."
		
		-- Startup itself
		StartupEngaged = {66.5, 72.5}, -- "...the Plasma Ball Reactor startup sequence has been engaged..."
		ReactorOnline = {145.5, 146.5}, -- "...reactor online!"
		
		-- Fail chances
		MinimalFailureChance = {73.5, 77}, -- "the failure chance is 5% - the lowest possible, we should be fine"
		PossibleFailureChance = {77.5, 80.5}, -- "we're looking at a 1/4 gamble or  worse, time to pray"
		HighFailureChance = {81.5, 88}, -- "this sequence is a coin flip..."
		ExtremeFailureChance = {88.5, 94.5}, -- "WHO LET THE REACTOR OPERATORS COOK???!!! we're looking at a 1/4 chance of success..."
		GuaranteedFailureChance = {95.5, 105.5}, -- "oo-kay. we're screwed. the startup has a 100% chance of overloading..."
		
		
		-- Failure conditions
		PLLimitsDisabled = {106.5, 109.5}, -- "the power laser limits were disabled! who did that?"
		AndShieldNotFormedCorrectly = {110.5, 112.75}, -- "and the shield wasn't formed correctly"
			ShieldNotFormedCorrectly = {110.7, 112.75}, -- "the shield wasn't formed correctly"
		AndStabLasersSabotaged = {113.5, 116}, -- "aaand the stabilzation lasers were sabotaged..."
			StabLasersSabotaged = {114, 116}, -- "the stabilzation lasers were sabotaged..."
		AndUsedEnrichedFuelCells = {117.5, 120.25}, -- "aand somebody used enriched fuel cells. GREAT."
			UsedEnrichedFuelCells = {117.6, 120.25}, -- "somebody used enriched fuel cells. GREAT."
		AndKyuudCoreShield = {120.5, 131.5}, -- "and.. a.. vampire..? with crystal wings just... how do i pronounce this...?"
			KyuudCoreShield = {121.15, 131.5}, -- "a.. vampire..? with crystal wings just... how do i pronounce this...?"
		AndEclipseCannon = {133, 138}, -- "and the eclipse cannon from space..."
			EclipseCannon = {133.45, 138}, -- "the eclipse cannon from space..."
		
		-- Startup failure
		ResolvingIssues = {139, 141.5}, -- "we're trying to resolve the issues rn, please wait"
		FailureAverted = {143, 146.5}, -- "...that actually worked? reactor online!"
		FailedMinimalChance = {148, 154.5}, -- "reactor operators, the core didn't start up correctly" (5% failchance)
		FailedLowChance = {156, 161}, -- "we were unable to resolve any of the issues..." (5-50% fail chance)
		FailedHighChance = {163, 169}, -- "ok you shot yourelf in the foot with this one..." (50-99% fail chance)
		FailedGuaranteedChance = {171, 176.5}, -- "what did you expect...?" (100% fail chance)
		
		OnlyNeed4Panels = {180, 183}, -- "you'll only need 4 panels, shutdown will automatically engage" (10 seconds before panels)
		CountdownStart = {184, 190}, -- "good luck you can activate shutdown up until..."
		OneMinuteLeft = {191, 193.5}, -- "50 seconds to shut down the core, good luck" (50 seconds left)
		ShutdownExpired = {195, 198},  -- "10 seconds. well you guys are probably screwed"
		
		-- Unused, startup failure panel reminders?
		OneDown3ToGo = {199, 201}, -- "that's one down, three to go"
		HalfPanelsLeft = {202, 204}, -- "that's 2 down, half way there."
		Only1Left = {204.5, 206.5}, -- "that's 3 down, only 1 left"
	},
	--add more groups here
	Disasters = {
		
	}
}

function module.GetVoiceline(group, name)
	local voicelineGroup = game.Workspace.Audio.LoudspeakerRoot:FindFirstChild(group,true)
	if voicelineGroup then
		if Voicelines[group] then -- Make sure the group is valid
			if Voicelines[group][name] then -- Make sure the voiceline is valid
				local startTime = Voicelines[group][name][1]
				local endTime = Voicelines[group][name][2]
				return {voicelineGroup.SoundId, NumberRange.new(startTime, endTime)}
			end
		end
	end
end

function module.GetGroupLength(group)
	if Voicelines[group] ~= nil then
		return #Voicelines[group]
	else
		return nil
	end
end

function module.GetVoicelineLength(group, name)
	if Voicelines[group] then
		if Voicelines[group][name] then
			return Voicelines[group][name][2] - Voicelines[group][name][1]
		else
			return nil
		end
	else
		return nil
	end
end

return module