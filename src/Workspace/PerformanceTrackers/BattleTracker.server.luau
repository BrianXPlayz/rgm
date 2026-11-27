--[[
*THE BATTLE TRACKER*

This is a CORE SCRIPT, and if you mess this up, I'll be very mad...

A battle starts when…
- A CreditDamage event with the target having a HitTeam value is fired, or…
- A parry on another person’s hitbox connects.
A battle ends when…
- Any one of the combatants is reduced to 0 health and
  subsequently exhausts all KO prevention options.

We also have to keep in mind who gets the credit for a KO, that being...
- When a player or NPC is Knocked Out by another player, a list will be
  generated of all players and NPCs who dealt damage to the character.
- If a player landed the last hit, they’ll receive credit for a KO.
- Anyone who dealt at least 50% as much damage as said player will
  receive Assist credit.
- Additionally, the player who dealt the most damage will receive KO credit.
  If there is a tie, all players within said tie will receive KO credit.
Bonuses are in the Grimoire of Shameimaru, listed under "Bonus Chapter:
Combat Info" -> "Compensation".
]]

--[[
*METATABLES GUIDE*
or, in other words, OBJECT ORIENTED PROGRAMMING 🦅🦅🦅🦅🦅🦅

As you can see, Battle has... methods? How? Simple, metatables.
Metatables essentially function as classes, you define them as normal
tables. By setting the index to itself you can create objects.

Metamethods/Metafunctions follow the format of:
	function Class.Name(params) -- Static, callable on class only
		-- add stuff here
	end
	
Or:
	function Class:Name(params) -- Nonstatic, callable on objects only
		-- add stuff here
	end

If you have basic experience with OOP, this is all you really have to
know. If not, here's a basic summary:
- CLASSES are TYPES of objects like Vector3, Vector2, UDim2, etc.
- OBJECTS are instances of a certain CLASS. (for example, Vector3 is a
  class, game.Workspace.Part.Position is an object of Vector3 type/class)
- "." functions are ONLY usable on the CLASS (for example, Vector3.new()
  works, game.Workspace.Part.Position.new() doesn't)
- ":" functions are ONLY usable on OBJECTS of a class (for example,
  game.Workspace.Part.Position:Floor() works, Vector3:Floor() doesn't)
- "." calls without a "()" are accessing VARIABLES within the objects
  or children (for example, game.Workspace.Part.Position.Magnitude works,
  game.Workspace.Part.Position.Magnitude() doesn't)
- Whether a function has a "." or ":" does not affect whether it can return
  a value.
]]

-- Variables
local cService = game:GetService("CollectionService")
local sStorage = game:GetService("ServerStorage")
local rStorage = game:GetService("ReplicatedStorage")
local players = game:GetService("Players")
local DSHandler = require(rStorage.DataStoreHandler)

local bonuses = {
	NoDamage = 2,
	NoParry = 1.5,
	Knockout = 1,
	Assist = 0.5,
	Danger = 0.5,
	Juggle = 1,
	Falcon = 1.5,
	Marksman = 0.2,
	Sniper = 0.3,
	Reisen = 0.5,
	Chain = 0.2,
	SectionUC = 0.1,
	SectionPUC = 0.1,
	UnbrokenChain = 0.2,
	PerfectChain = 0.2,
}
local bonusLayout = {
	NoDamage = {
		LayoutOrder = 3,
		Name = "Untouchable"
	},
	NoParry = {
		LayoutOrder = 5,
		Name = "Unsugarcoated"
	},
	Knockout = {
		LayoutOrder = 0,
		Name = "Enemy Knockout"
	},
	Assist = {
		LayoutOrder = 1,
		Name = "Knockout Assist"
	},
	Danger = {
		LayoutOrder = 4,
		Name = "Close One"
	},
	Juggle = {
		LayoutOrder = 6,
		Name = "Juggled"
	},
	Falcon = {
		LayoutOrder = 7,
		Name = "Falcon"
	},
	Marksman = {
		LayoutOrder = 8,
		Name = "Marksman"
	},
	Sniper = {
		LayoutOrder = 9,
		Name = "Sniper"
	},
	Reisen = {
		LayoutOrder = 10,
		Name = "Reisen"
	},
	SectionUC = {
		LayoutOrder = 11,
		Name = "Section UC"
	},
	SectionPUC = {
		LayoutOrder = 12,
		Name = "Section PUC"
	},
	UnbrokenChain = {
		LayoutOrder = 13,
		Name = "Unbroken Chain"
	},
	PerfectChain = {
		LayoutOrder = 14,
		Name = "Perfect UC"
	},
	Chain = {
		LayoutOrder = 2,
		Name = "Above All Odds"
	},
}
local killCredits = {} -- Lists of kill credits.

-- OOP Handling
local battles = {} -- List of all ongoing battles
local Battle = {} -- Discount classes, function exactly the same
Battle.__index = Battle -- Ensures this is a metatable

function Battle.new(plr1, plr2) -- Makes a new BATTLE between 2 players.
	local self = setmetatable({}, Battle)
	
	self.Players = {plr1, plr2}
	self.Damage = {[plr1.Name] = 0, [plr2.Name] = 0}
	self.Bonuses = {
		[plr1.Name] = {
			NoDamage = true,
			NoParry = true,
			Knockout = false,
			Assist = false,
			Danger = false,
			Juggle = false,
			Falcon = false,
			Marksman = false,
			Sniper = false,
			Reisen = false,
			Chain = 0,
			-- more stuff later
		},
		[plr2.Name] = {
			NoDamage = true,
			NoParry = true,
			Knockout = false,
			Assist = false,
			Danger = false,
			Juggle = false,
			Falcon = false,
			Marksman = false,
			Sniper = false,
			Reisen = false,
			Chain = 0,
			-- more stuff later
		}
	}
	self.Connections = {}
	self.Winner = nil
	
	task.spawn(function() -- So the thread doesn't yield.
		self:Init()
	end)
	
	return self
end

function Battle:Init() -- Starts tracking.
	local function onDamage(owner, damage, target, lethal) -- Yes, repetitive.
		-- This isn't used to track the no-hit bonus. Only for the damage dealt to EACH OTHER.
		if table.find(self.Players, owner) and table.find(self.Players, target) then -- This is localized to the battle.
			self:AddDamage(owner.Name, damage)
			-- Well, actually...
			if self.Bonuses[target.Name]["NoDamage"] and damage > 0 then
				self:ToggleBonus(target.Name, "NoDamage", false)
			end
			
			if lethal then -- End la battla
				self.Winner = owner
				self:End()
			end
		end
	end
	
	local function onHitted(owner, damage, target, effects, position, state, ignoreEff)
		-- This is only used for the No-Hit bonus and ending battles early.
		if owner.CharacterHandler.StateManager.ActionStates.CanDamage.Value == true then
			if typeof(damage) == "Instance" then
				damage = damage:GetAttribute("Damage")
			end
			local rd = damage
			if ignoreEff == false then
				rd = owner.CharacterHandler.EffectsManager.CalculateDamage:Invoke(damage)
			end
			if damage > 0 and self.Bonuses[owner.Name]["NoDamage"] then
				self:ToggleBonus(owner.Name, "NoDamage", false)
			end
		end
	end
	
	-- As you can see, we suck at this. Connects everything to onDamage lol
	for i, plr in ipairs(self.Players) do
		local credit = nil
		local hitted = nil
		local death = nil
		local emergency = nil
		local parry = nil
		if plr.Parent == players then
			credit = plr.Character.CharacterHandler.DamageManager.HitEventExternal.Event:Connect(function(obj)
				-- HitEventExternal fires on the VICTIM's own DamageManager, so
				-- plr.Character is the target here and obj.Owner is the attacker.
				onDamage(obj.Owner, obj.Damage, plr.Character, obj.Lethal)
			end)
			hitted = plr.Character.CharacterHandler.DamageManager.TakeDamage.Event:Connect(function(d, t, e, p, s, i)
				onHitted(plr.Character, d, t, e, p, s, i)
			end)
			death = plr.Character.Humanoid.StateChanged:Connect(function(old, new) -- Instantly ends the battle
				if new == Enum.HumanoidStateType.Dead then
					self.Winner = self.Players[math.fmod(i, 2) + 1]
					-- Basically, i modulo 2 + 1. So 1 becomes 2, vice versa
					self:End()
				end
			end)
			emergency = plr.Destroying:Connect(function()
				self.Winner = self.Players[math.fmod(i, 2) + 1]
				-- Basically, i modulo 2 + 1. So 1 becomes 2, vice versa
				self:End()
			end)
			parry = plr.Character.CharacterState.Changed:Connect(function()
				if plr.Character.CharacterState.Value == "Parry" then
					self:ToggleBonus(plr.Name, "NoParry", false)
				end
			end)
		else
			credit = plr.CharacterHandler.DamageManager.HitEventExternal.Event:Connect(function(obj)
				onDamage(obj.Owner, obj.Damage, plr, obj.Lethal)
			end)
			hitted = plr.CharacterHandler.DamageManager.TakeDamage.Event:Connect(function(d, t, e, p, s, i)
				onHitted(plr, d, t, e, p, s, i)
			end)
			if plr:FindFirstChild("Humanoid") ~= nil then
				death = plr.Humanoid.StateChanged:Connect(function(old, new) -- Instantly ends the battle
					if new == Enum.HumanoidStateType.Dead then
						self.Winner = self.Players[math.fmod(i, 2) + 1]
						-- Basically, i modulo 2 + 1. So 1 becomes 2, vice versa
						self:End()
					end
				end)
			else
				death = plr:WaitForChild("CharacterHandler"):WaitForChild("DeathManager").Died.Event:Connect(function() -- Instantly ends the battle
					self.Winner = self.Players[math.fmod(i, 2) + 1]
					-- Basically, i modulo 2 + 1. So 1 becomes 2, vice versa
					self:End()
				end)
			end
			emergency = plr.Destroying:Connect(function()
				self.Winner = self.Players[math.fmod(i, 2) + 1]
				-- Basically, i modulo 2 + 1. So 1 becomes 2, vice versa
				self:End()
			end)
			parry = plr.CharacterState.Changed:Connect(function()
				if plr.CharacterState.Value == "Parry" then
					self:ToggleBonus(plr.Name, "NoParry", false)
				end
			end)
		end
		
		table.insert(self.Connections, credit) -- The lengths we go to for memory lol
		table.insert(self.Connections, hitted)
		table.insert(self.Connections, death)
		table.insert(self.Connections, emergency)
		table.insert(self.Connections, parry)
	end
end

function Battle:End() -- Summarizes results and rewards players (if appl.)
	for i, v in ipairs(self.Connections) do -- Clean up connections
		v:Disconnect()
	end
	
	local char = self.Winner
	local target = table.clone(self.Players)
	table.remove(target, table.find(target, self.Winner))
	target = target[1]
	
	-- Obtain KO credit
	local credit = getKillCredit(target, char)
	if credit then
		self:ToggleBonus(char.Name, credit, true)
	end
	
	-- Apply extra bonuses
	if self.Winner.Parent == players then
		char = char.Character
	end
	if target.Parent == players then
		target = target.Character
	end
	
	if self.Bonuses[char.Name]["Knockout"] == true then -- KO-dependent bonuses
		local dist = 0 -- Distance-based bonuses
		if char and target and char.PrimaryPart and target.PrimaryPart then -- Distance-based bonuses
			dist = (char.PrimaryPart.Position - target.PrimaryPart.Position)
			if dist.Magnitude >= 50 then -- Marksman
				self:ToggleBonus(char.Name, "Marksman", true)
			end
			if dist.Magnitude >= 100 then -- Sniper
				self:ToggleBonus(char.Name, "Sniper", true)
			end
			if dist.Magnitude >= 150 then -- Reisen
				self:ToggleBonus(char.Name, "Reisen", true)
			end
		end
		-- Midair-based bonuses
		if char:FindFirstChild("Airborne") and char.Airborne.Value == true then -- Midair KO!
			self:ToggleBonus(char.Name, "Falcon", true)
		end
		if target:FindFirstChild("Airborne") and target.Airborne.Value == true then -- Enemy was midair!
			self:ToggleBonus(char.Name, "Juggle", true)
		end
	end
	if credit then -- Universal credit bonuses
		if self.Winner.Parent == players then -- Streak based bonus
			self:ToggleBonus(char.Name, "Chain", self.Winner.Streak.Value - 1)
		end
	end
	
	-- Apply a total reward based on bonuses, only if credit was given
	local total = 0
	for name, value in pairs(self.Bonuses[char.Name]) do
		if value == true then
			total += bonuses[name]
		elseif type(value) == "number" then
			total += (bonuses[name] * math.max(value, 0))
		end
	end
	if self.Winner.Parent == players then -- Award money and stuff
		-- Award money for a win
		local money = DSHandler:GetValue(self.Winner, "Money")
		DSHandler.SetValue(self.Winner, "Money", money + total)
		
		-- Trigger the GUI for winning a battle
		rStorage.Events.BattleResult:FireClient(self.Winner, self.Bonuses[self.Winner.Name], bonusLayout, bonuses)
	else
		-- i swear im adding a purpose for this later
	end
	
	-- Cleanup and remove
	table.remove(battles, table.find(battles, self))
	self = nil
end

function Battle:ToggleBonus(owner, typeo, val)
	self.Bonuses[owner][typeo] = val
end

function Battle:AddDamage(index, val) -- Used for applying initial bonuses
	if type(index) == "string" and type(val) == "number" then
		self.Damage[index] += val
	end
end

function getKillCredit(target, owner)
	if killCredits[target.Name] == nil then -- Create the list!
		killCredits[target.Name] = {} -- Placeholder

		local char = target -- To get the last hit
		if target.Parent == players then
			char = target.Character
		end
		if char:FindFirstChild("DamageManager", true) == nil then -- Errorproof
			killCredits[target.Name] = nil
			return nil
		end
		
		local temp = {}
		local relevants = {}
		
		local lastHit = char.CharacterHandler.DamageManager.GetLastHit:Invoke()
		if lastHit and lastHit["owner"] then
			temp[lastHit["owner"].Name] = "Knockout" -- Last person to damage gets full credit!
		end
		--[[
		Iterate through all battles, check if they involved the target,
		make a list of all that did, tagged by the OTHER person's name,
		and check if they fit ASSIST or KNOCKOUT requirements.
		The person who dealt the MOST damage receives Knockout credit.
		Anyone who does at least 50% of what the last-hit person did
		gets Assist credit.
		]]
		
		local targetDmg = math.huge
		local max = {
			Value = 0,
			Player = {}
		}
		
		for i = 1, #battles do -- The full iteration
			if table.find(battles[i].Players, target) then
				if table.find(battles[i].Players, lastHit["owner"]) then
					targetDmg = battles[i].Damage[lastHit["owner"].Name]
				else
					table.insert(relevants, battles[i])
				end
				--[[
				This clever technique reduces search time by
				excluding an already-credited player's battle from the
				search list.
				]]
			end
		end
		
		local anotherPlr = nil -- The other player aside from the deceased
		for i, item in ipairs(relevants) do -- The relevants-only iteration
			anotherPlr = table.clone(item.Players)
			table.remove(anotherPlr, table.find(anotherPlr, target))
			anotherPlr = anotherPlr[1]
			if item.Damage[anotherPlr.Name] >= targetDmg * 0.5 then -- The Assist credit
				if temp[anotherPlr.Name] == nil then
					temp[anotherPlr.Name] = "Assist"
				end
			end
			if item.Damage[anotherPlr.Name] > max["Value"] then -- New maximum! Replace
				max["Value"] = item.Damage[anotherPlr.Name]
				max["Player"] = {anotherPlr.Name}
			elseif item.Damage[anotherPlr.Name] == max["Value"] then -- Tie, add to list
				table.insert(max["Player"], anotherPlr.Name)
			end
		end
		
		for i = 1, #max["Player"] do -- Give Knockout credit to all players w/ max damage
			temp[max["Player"][i]] = "Knockout"
		end
		
		-- Finally, apply all changes.
		killCredits[target.Name] = temp
		
		task.spawn(function() -- Cleanup
			task.wait(3)
			killCredits[target.Name] = nil
		end)
	end
	repeat
		task.wait()
	until killCredits[target.Name] == nil or killCredits[target.Name][owner.Name] ~= nil -- There's a tiny wait period.
	return killCredits[target.Name][owner.Name]
end

function getBattle(plr1, plr2)
	local list = nil
	for i = 1, #battles do -- Iterate through all battles
		list = battles[i].Players
		if table.find(list, plr1) and table.find(list, plr2) then
			return battles[i]
			-- A battle between these two players already exists
		end
	end
	return nil
end

function check(target)
	-- If the target is a valid character, the check passes.
	if cService:HasTag(target, "Character") or target.Parent == players then
		return true
	else
		return false
	end
end

function onChar(char)
	local plr = char
	if players:GetPlayerFromCharacter(char) then
		plr = players:GetPlayerFromCharacter(char)
	end
	
	-- Whenever the player does a hit, if a valid entity, start a battle
	local hitConnect = char:WaitForChild("CharacterHandler"):WaitForChild("DamageManager"):WaitForChild("CreditDamage").Event:Connect(function(damage, target, lethal)
		if pcall(function() check(target) end) and getBattle(plr, target) == nil then -- Make a new battle!
			local skibidi = Battle.new(plr, target)
			table.insert(battles, skibidi)

			skibidi:AddDamage(plr.Name, damage) -- Initial hit
			skibidi:ToggleBonus(target.Name, "NoDamage", false)
			if lethal then -- Accounts for oneshots.
				skibidi.Winner = plr
				skibidi:End()
			end
			skibidi = nil -- Cleanup
		end
	end)
	
	char.Destroying:Connect(function()
		hitConnect:Disconnect()
	end)
end

cService:GetInstanceAddedSignal("Character"):Connect(onChar)

local starting = cService:GetTagged("Character") -- Initiate everything
for i = 1, #starting do
	onChar(starting[i])
end