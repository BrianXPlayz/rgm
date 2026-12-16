local module = {}

local Players = game:GetService("Players")

const enemies = {
	Player = {
		Name = "Player",
		Stats = {},
		Attacks = {
			DashAttack = {
				Name = "Dash Attack",
				Description = "Exactly what it says.",
				Tier = 0,
				Cooldown = 1,

				Stats = {
					Hitstun = {0.5},
					Size = {vector.create(7, 7, 7)},
					Offset = {vector.zero},
					Transparency = {0.5},
					Sound = {"rbxassetid://110024396934410"},
					PitchCorrection = {false},
				},
			},
			Uppercut = {
				
			},
			Stomp = {
				Name = "Stomp Attack",
				Description = "Exactly what it says.",
				Tier = 0,
				Cooldown = 1,

				Stats = {
					Damage = {25},
					Knockback = {50},
					KnockbackAngle = {-20},
					KnockbackDirectionFixed = {false},
					Hitstun = {0.5},
					Size = {vector.create(12, 5, 12)},
					Offset = {vector.zero},
					Transparency = {0.5},
					Sound = {"rbxassetid://114637695466966"},
					PitchCorrection = {false},
				},
			}
		}
	},
	Generic = {
		Name = "BCI Raider",
		Description = "Regular dude. For some reason none of their gear is working, so a few good hits should do it.",
		
		-- stylesheet stuff here once finished
		
		Stats = {
			HomingRange = 100,
			AttackRange = 50,
			Wallhack = false,
			Reach = 5,
			
			ReactionTime = 0.2,
			
			Health = 50,
			MaxHealth = 50,
		},
		Pathfinding = {
			
		},
		Attacks = {
			Basic = {
				Name = "Rushdown",
				Description = "Exactly what it says. Does pitiful damage.",
				Tier = 0,
				Cooldown = 0.5,
				
				Frames = {
					{Startup = 45, Attacking = 10, Recovery = 30}
				},
				Stats = {
					Damage = {12.5},
					Knockback = {40},
					Hitstun = {0}, -- intentional
					MercyTime = {0.2},
				},
				-- Effects = {}
				-- HitObjects = {}
				-- Variants = {}
			}
		}
	},
	Rusher = {
		Name = "Bob",
		Description = "DANGEROUS WITH MULTIPLE BANS ON RECORD. DO NOT- oh, he's actually not that bad. Watch out for repeated attacks.",

		-- stylesheet stuff here once finished

		Stats = {
			HomingRange = 100,
			AttackRange = 75,
			Wallhack = false,
			Reach = 5,

			ReactionTime = 0.1,

			Health = 75,
			MaxHealth = 75,
		},
		Pathfinding = {

		},
		Attacks = {
			Basic = {
				Name = "Rushdown",
				Description = "Exactly what it says. Does pitiful damage.",
				Tier = 0,
				Cooldown = 1,
				Hits = 3,

				Frames = {
					{Startup = 60, Attacking = 10, Recovery = 10},
					{Startup = 20, Attacking = 10, Recovery = 10},
					{Startup = 20, Attacking = 10, Recovery = 30},
				},
				Stats = {
					Damage = {10, 10, 20},
					Knockback = {40, 40, 60},
					Hitstun = {0, 0, 0.5}, -- intentional
					MercyTime = {0.2, 0.1, 0.1},
				},
			}
		}
	},
	Tank = {
		Name = "Steve",
		Description = "Ex-military... and WAY, WAY holding back. He'll retreat after you do a few good hits, since he's just here for fun and to hang out. Don't take him too seriously.",

		-- stylesheet stuff here once finished

		Stats = {
			HomingRange = 150,
			AttackRange = 125,
			Wallhack = false,
			Reach = 5,

			ReactionTime = 0.3,

			Health = 100,
			MaxHealth = 100,
		},
		Pathfinding = {

		},
		Attacks = {
			Basic = {
				Name = "Rushdown",
				Description = "Exactly what it says. Does pitiful damage.",
				Tier = 0,
				Cooldown = 1,

				Frames = {
					{Startup = 45, Attacking = 10, Recovery = 10},
				},
				Stats = {
					Damage = {40},
					Knockback = {60},
					Hitstun = {0.5}, -- intentional
					MercyTime = {0.25},
					Parryable = {false},
					PenalizeParry = {false},
				},
			}
		}
	},
	Sniper = {
		Name = "Pixie",
		Description = "A fan of a certain air combat series, despite being in the Navy where she's from. Just parry her bullets like normal hitboxes",

		-- stylesheet stuff here once finished

		Stats = {
			HomingRange = 200,
			AttackRange = 100,
			Wallhack = false,
			Reach = 5,
			
			Health = 25,
			MaxHealth = 25,
		},
		Pathfinding = {

		},
		Attacks = {
			Basic = {
				Name = "Shot",
				Description = "Exactly what it says. Does pitiful damage.",
				Tier = 0,
				Cooldown = 0.4,
				HitObjects = {"Bullet"},
				Stats = {
					Size = {vector.create(2, 2, 2)},
					Damage = {10},
					Knockback = {30},
					Hitstun = {0},
					Speed = {50},
					MercyTime = {0.25},
				},
			}
		}
	},
	Sapper = {
		Name = "Anonymous Lunatic",
		Description = "REACTIVATES an obstacle- and if there is none, INSTANTLY MAKES ONE WORSE. Then, fights you.",

		-- stylesheet stuff here once finished

		Stats = {
			HomingRange = 150,
			AttackRange = 50,
			Wallhack = false,
			Reach = 5,

			ReactionTime = 0.1,

			Health = 75,
			MaxHealth = 75,
		},
		Pathfinding = {

		},
		Attacks = {
			Basic = {
				Name = "Rushdown",
				Description = "Exactly what it says. Does pitiful damage.",
				Tier = 0,
				Cooldown = 1,

				Frames = {
					{Startup = 60, Attacking = 10, Recovery = 10},
				},
				Stats = {
					Damage = {20},
					Knockback = {30},
					Hitstun = {0.5}, -- intentional
					MercyTime = {0.2},
				},
			}
		}
	}
}

const nameToID = {
	["Headshot Multiplier"] = "HeadshotMulti"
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
		if cutoffs == places then -- add decimal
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

function module:GetEnemyInfo(name)
	return enemies[name] or enemies
end

function module:GetEnemyCooldowns(name)
	if enemies[name] then
		local retTable = {}
		for i, v in pairs(enemies[name].Attacks) do
			retTable[i] = v.Cooldown
		end
		return retTable
	end
	return nil
end

function module:CreateEnemyHitbox(plr, name, attack, weldPart, hitNum, variant)
	if plr == nil then
		return nil -- No player to check for
	end
	if type(hitNum) ~= "number" then
		hitNum = 1 -- Default to 1st hit
	end
	local char = plr
	if plr.Parent == game:GetService("Players") then
		char = plr.Character
	end
	
	local enemy = enemies[name]
	if enemy == nil or enemy["Attacks"][attack] == nil then
		return nil -- Invalid attack
	end
	if enemy.Attacks[attack].Hits then -- Hit validation
		if variant and enemy.Attacks[attack].Hits[variant] then
			if hitNum > enemy.Attacks[attack].Hits[variant] then
				-- Invalid hit number on this variant
				return nil
			end
		elseif hitNum > enemy.Attacks[attack].Hits then
			-- Invalid hit number
			return nil
		end
	end
	
	local statList = table.clone(enemy["Stats"])
	local aStats = enemy["Attacks"][attack]["Stats"]
	if variant then -- Attack variant
		aStats = aStats[variant] or enemy["Attacks"][attack]["Stats"]
	end
	
	-- Get addl. stats from the stat table
	for key, full in pairs(aStats) do
		if full[hitNum] ~= nil then
			-- If a multiplier...
			if type(full[hitNum]) == "string" and type(statList[key]) == "number" and string.sub(full[hitNum], -1) == "x" then
				-- Multiplier of an existing stat
				statList[key] *= tonumber(string.sub(full[hitNum], 1, -2))
			else
				-- If that stat exists for the target hit, add it to the list
				statList[key] = full[hitNum]
			end
		end
	end
	-- Convert stats to attribute names
	for key, value in pairs(statList) do
		if nameToID[key] then
			-- Move the value to the correct key
			statList[nameToID[key]] = value
			statList[key] = nil
		end
	end
	
	-- Make a hitbox
	local hitObject = "Hitbox"
	if enemy["Attacks"][attack].HitObjects then -- The hit object is different
		if variant and enemy["Attacks"][attack].HitObjects[variant] and enemy["Attacks"][attack].HitObjects[variant][hitNum] then
			hitObject = enemy["Attacks"][attack].HitObjects[variant][hitNum]
		elseif enemy["Attacks"][attack].HitObjects[hitNum] then
			hitObject = enemy["Attacks"][attack].HitObjects[hitNum]
		end
	end
	local hitbox = game:GetService("ReplicatedStorage").CombatItems:FindFirstChild(hitObject)
	if hitbox == nil then
		return nil
	end
	hitbox = hitbox:Clone()
	
	-- Set size, pos, etc.
	if typeof(statList["Size"]) ~= "Vector3" then -- Default to normal size
		hitbox.Size = Vector3.new(4, 5, statList["Reach"])
	else
		hitbox.Size = statList["Size"]
	end
	-- Set default position
	local weld = nil
	local offset = nil
	if typeof(weldPart) == "Instance" then
		hitbox.CFrame = weldPart.CFrame
		offset = Vector3.new(0, 0, (hitbox.Size.Z/-2) - 1)
		weld = Instance.new("WeldConstraint") -- Keeps the two connected
		weld.Part0 = hitbox
		weld.Part1 = weldPart
		hitbox.Anchored = false
	elseif typeof(weldPart) == "Vector3" then -- Set to a specific position
		hitbox.Position = weldPart
	elseif typeof(weldPart) == "CFrame" then -- Set to a specific CFrame
		hitbox.CFrame = weldPart
	else-- Default to PrimaryPart but keep the part anchored
		weldPart = char.PrimaryPart
		offset = Vector3.new(0, 0, (hitbox.Size.Z/-2) - 1)
		hitbox.CFrame = weldPart.CFrame
	end
	
	-- Set offset if applicable
	if statList["Offset"] then
		offset = statList["Offset"]
	end
	if offset then
		hitbox.Position = hitbox.CFrame * offset
	end
	
	if weld then -- The weld will only take effect after the offset is adjusted.
		weld.Parent = hitbox
	end
	-- Set stats like damage, etc.
	for key, value in pairs(statList) do
		-- typechecking
		if hitbox:GetAttribute(key) ~= nil then
			hitbox:SetAttribute(key, value)
		end
	end
	-- Set hitsound if applicable
	if type(statList["Sound"]) == "string" then
		hitbox.Script.HitSound.SoundId = statList["Sound"]
	end
	
	-- Final initialization
	hitbox.HitTeam.Value = plr.HitTeam.Value
	hitbox.Parent = char
	hitbox.Owner.Value = plr
	local origin = hitbox.CFrame
	
	if variant and enemy["Attacks"][attack]["Effects"][variant] then
		if enemy["Attacks"][attack]["Effects"][variant] and enemy["Attacks"][attack]["Effects"][variant][hitNum] then -- Set effects
			hitbox.SetEffects:Fire(enemy["Attacks"][attack]["Effects"][variant][hitNum])
		elseif enemy["Attacks"][attack]["Effects"] and enemy["Attacks"][attack]["Effects"][hitNum] then -- Set effects
			hitbox.SetEffects:Fire(enemy["Attacks"][attack]["Effects"][hitNum])
		end
	else
		if enemy["Attacks"][attack]["Effects"] and enemy["Attacks"][attack]["Effects"][hitNum] then -- Set effects
			hitbox.SetEffects:Fire(enemy["Attacks"][attack]["Effects"][hitNum])
		end
	end
	
	if plr ~= char then -- Requester is a player
		hitbox:SetAttribute("Origin", origin)
		hitbox:AddTag("ClientHitbox") -- The owner's client links itself
	end
	return hitbox
end

function module:InitBullet(plr, name, attack, hitbox, hitNum, variant)
	if plr == nil then
		return nil -- No player to check for
	end
	if type(hitNum) ~= "number" then
		hitNum = 1 -- Default to 1st hit
	end
	
	hitbox.Owner.Value = plr

	local enemy = enemies[name]
	if enemy == nil or enemy["Attacks"][attack] == nil then
		return nil -- Invalid attack
	end
	if enemy.Attacks[attack].HitObjects then -- Hit object validation
		if variant and enemy.Attacks[attack].HitObjects[variant] then
			if enemy.Attacks[attack].HitObjects[variant][hitNum] ~= "Bullet" then
				-- Not a bullet
				return nil
			end
		elseif enemy.Attacks[attack].HitObjects[hitNum] ~= "Bullet" then
			-- Not a bullet
			return nil
		end
	end
	if enemy.Attacks[attack].Hits then -- Hit validation
		if variant and enemy.Attacks[attack].Hits[variant] then
			if hitNum > enemy.Attacks[attack].Hits[variant] then
				-- Invalid hit number on this variant
				return nil
			end
		elseif hitNum > enemy.Attacks[attack].Hits then
			-- Invalid hit number
			return nil
		end
	end

	local statList = table.clone(enemy["Stats"])
	local aStats = enemy["Attacks"][attack]["Stats"]
	if variant then -- Attack variant
		aStats = aStats[variant] or enemy["Attacks"][attack]["Stats"]
	end

	-- Get addl. stats from the stat table
	for key, full in pairs(aStats) do
		if full[hitNum] ~= nil then
			-- If a multiplier...
			if type(full[hitNum]) == "string" and type(statList[key]) == "number" and string.sub(full[hitNum], -1) == "x" then
				-- Multiplier of an existing stat
				statList[key] *= tonumber(string.sub(full[hitNum], 1, -2))
			else
				-- If that stat exists for the target hit, add it to the list
				statList[key] = full[hitNum]
			end
		end
	end
	-- Convert stats to attribute names
	for key, value in pairs(statList) do
		if nameToID[key] then
			-- Move the value to the correct key
			statList[nameToID[key]] = value
			statList[key] = nil
		end
	end

	-- Set size
	if typeof(statList["Size"]) == "Vector3" then -- Default to normal size
		hitbox.Size = statList["Size"]
	end
	-- Set stats like damage, etc.
	for key, value in pairs(statList) do
		-- typechecking
		if hitbox:GetAttribute(key) ~= nil then
			hitbox:SetAttribute(key, value)
		end
	end
	-- Set hitsound if applicable
	if type(statList["Sound"]) == "string" then
		hitbox.RocketMovement.HitSound.SoundId = statList["Sound"]
	end

	-- Final initialization
	hitbox.CanQuery = true
	hitbox.CanTouch = true

	if variant and enemy["Attacks"][attack]["Effects"][variant] then
		if enemy["Attacks"][attack]["Effects"][variant] and enemy["Attacks"][attack]["Effects"][variant][hitNum] then -- Set effects
			hitbox.SetEffects:Fire(enemy["Attacks"][attack]["Effects"][variant][hitNum])
		elseif enemy["Attacks"][attack]["Effects"] and enemy["Attacks"][attack]["Effects"][hitNum] then -- Set effects
			hitbox.SetEffects:Fire(enemy["Attacks"][attack]["Effects"][hitNum])
		end
	else
		if enemy["Attacks"][attack]["Effects"] and enemy["Attacks"][attack]["Effects"][hitNum] then -- Set effects
			hitbox.SetEffects:Fire(enemy["Attacks"][attack]["Effects"][hitNum])
		end
	end

	hitbox.Parent = game.Workspace
	local origin = hitbox.CFrame
	if plr.Parent == Players then
		hitbox:SetAttribute("Origin", origin)
		hitbox:AddTag("ClientBullet") -- The owner's client links itself
	end
end

function module:InitHitboxInPlace(plr, hitbox)
	-- Final initialization
	local char = plr
	if plr.Parent == game:GetService("Players") then
		char = plr.Character
	end
	hitbox.HitTeam.Value = plr.HitTeam.Value
	hitbox.Parent = char
	hitbox.Owner.Value = plr
	local origin = hitbox.CFrame

	hitbox.Parent = game.Workspace
	if char ~= plr then
		hitbox:SetAttribute("Origin", origin)
		hitbox:AddTag("ClientHitbox") -- The owner's client links itself
	end
	return hitbox
end
function module:InitBulletInPlace(plr, hitbox)
	-- Final initialization
	local char = plr
	if plr.Parent == game:GetService("Players") then
		char = plr.Character
	end
	hitbox.Owner.Value = plr
	hitbox.CanQuery = true
	hitbox.CanTouch = true
	local origin = hitbox.CFrame
	
	hitbox.Parent = game.Workspace
	if char ~= plr then -- Requester is a player
		hitbox:SetAttribute("Origin", origin)
		hitbox:AddTag("ClientBullet") -- The owner's client links itself
	end
	return hitbox
end

return module