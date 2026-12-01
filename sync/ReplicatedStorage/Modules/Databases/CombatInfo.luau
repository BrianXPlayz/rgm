local module = {}

local Players = game:GetService("Players")

local gearClasses = {
	"Melee", "Ranged", "Special", "Kicks", "Sugarcoater"
}
local weaponClasses = {
	"Melee", "Ranged", "Special"
}

local gearTypes = {
	"Rushdown", "Zoner", "Charge", "All-Rounder", "Footsies", "Puppet", -- Weapons
	"Deflect", "Absorb", "Block", -- Sugarcoaters
	"Momentum", "Burst", "Coast" -- Kicks
}

local typeBlurbs = {
	Rushdown = "Swarms opponents with pressure... if they can get in range.",
	Zoner = "Excellent at creating range. Not so much at damage.",
	Charge = "Excessively high damage on That One Hit™... if it lands.",
	["All-Rounder"] = "Exactly what it sounds like. Start with these to get a feel for the game.",
	Footsies = "Excels in neutral, making it easier to land the first hit with movement options.",
	Puppet = "Can place secondary objects that automatically attack. Good for trapping!",
	["Harada Victim"] = "55 STANCES 55 HIGHS 55 PLUS ON BLOCK 55 WAYS TO NOT DIE 55 50/50S 100 DAMAGE COMBOS 100 FRAMES OF LENIENCY ON JUST FRAMES 100 PERCENT TRACKING MOVES 100 PERCENT TRACKING ACCURACY 55 LAUNCHERS 55 STACKS OF ARMOR AND <i><b>155 MOVES</b></i>",
	
	Momentum = "Builds up speed over time. Requires skill!",
	Burst = "Creates a huge burst of speed when used, but has a cooldown.",
	Coast = "Provides a consistent but minor boost to base speed when used.",
	
	Deflect = "Uses a short burst of energy that can deflect projectiles. High skill required!",
	Absorb = "Stops attacks in their place, absorbing their energy for buffs.",
	Block = "Stops attacks in their place, sacrificing peak energy for more duration."
}

local styleSheet = {
	-- CSS-like stylesheet
	Heading2 = {
		TextSize = 70,
		Bold = true,
	},
	Heading = {
		TextSize = 85,
		Bold = true,
	},
}

local classColors = {
	Melee = Color3.new(1, 0, 0),
	Ranged = Color3.new(0, 0, 1),
	Special = Color3.new(1, 1, 0),
	Kicks = Color3.new(0, 0, 0.498039),
	Sugarcoater = Color3.new(0, 1, 0),
}

local typeColors = {
	Rushdown = Color3.new(1, 0.333333, 0),
	["All-Rounder"] = Color3.new(0, 1, 0),
	Zoner = Color3.new(0, 0.666667, 1),
	Charge = Color3.new(1, 1, 0),
	Puppet = Color3.new(0.666667, 0, 1),
	Footsies = Color3.new(0, 1, 0.66667),
	
	Deflect = Color3.new(0, 1, 0),
	Absorb = Color3.new(1, 0.5, 0),
	Block = Color3.new(0.4, 0.4, 0.4),
	
	Momentum = Color3.new(0, 0.666667, 1),
	Burst = Color3.new(0, 1, 1),
	Coast = Color3.new(0, 0.333333, 1),
}
local kwColors = {
	BURST = Color3.new(0, 0, 0.498039), -- Gets you in range
	POKE = Color3.new(0.392157, 0.262745, 0), -- Fast or long hitbox
	ARMOR = Color3.new(0.3, 0.3, 0.3), -- Ignores hits on start
	STARTER = Color3.new(0, 0.392157, 0), -- Combo starter
	FRAMETRAP = Color3.new(0.392157, 0, 0), -- Good for punishing incorrect defenses
	FINISHER = Color3.new(0, 0.392157, 0), -- High damage, but hard to land
	CH = Color3.new(0.5, 0, 0), -- Properties on Counter Hit
	PC = Color3.new(0.4, 0.3, 0), -- Properties on Punish Counter
	RISKY = Color3.new(1, 0, 0), -- Can easily be punished
	RESET = Color3.new(0.3, 0, 0.5), -- Resets situation to neutral
	JF = Color3.new(0, 0.3, 0.5), -- Just frame variant
	SWEETSPOT = Color3.new(0, 0.3, 0.5), -- Sweetspot
}
local states = {
	["Startup"] = {
		Color = Color3.new(1, 0, 0),
		LayoutOrder = 0,
	},
	["Attacking"] = {
		Color = Color3.new(0, 1, 0),
		LayoutOrder = 1,
	},
	["Active"] = {
		Color = Color3.new(0, 1, 1),
		LayoutOrder = 1,
	},
	["Recovery"] = {
		Color = Color3.new(1, 1, 0),
		LayoutOrder = 2,
	},
}

local statImages = {
	Damage = "rbxassetid://10734975486",
	Health = "rbxassetid://10723406885",
	Dodge = "rbxassetid://10734951847",
	Energy = "rbxassetid://126484304211833",
	["Energy Regeneration"] = "rbxassetid://74961570570935",
	Magazine = "rbxassetid://118680663260886",
	["Fire Rate"] = "rbxassetid://128021980128133",
	Cooldown = "rbxassetid://93955945617239",
	["Reload Time"] = "rbxassetid://119676704617125",
	Range = "rbxassetid://124562082596042",
	Reach = "rbxassetid://124562082596042",
	Duration = "rbxassetid://93955945617239",
	Knockback = "rbxassetid://10747382750",
	KnockbackAngle = "rbxassetid://105547932401493",
	Speed = "rbxassetid://126800983464603",
	Pierce = "rbxassetid://111921891901018",
	Antigrav = "rbxassetid://75639951739133",
	Uses = "rbxassetid://16898672954",
	Looping = "rbxassetid://126800983464603",
	Window = "rbxassetid://102540069857078",
	Hitstun = "rbxassetid://17748513321",
	["Debounce"] = "rbxassetid://74534132105388",
	["Cooldown Skip Condition"] = "rbxassetid://130877122468254",
	["Radius [Perfect]"] = "rbxassetid://97298023327914",
	["Radius [Good]"] = "rbxassetid://95292182150099",
}
local statColors = {
	Damage = Color3.new(1, 0, 0),
	Health = Color3.new(0, 1, 0),
	Dodge = Color3.new(0.529412, 1, 1),
	Energy = Color3.new(0, 0.666667, 1),
	["Energy Regeneration"] = Color3.new(0, 1, 1),
	Magazine = Color3.new(0.392157, 0.392157, 0.392157),
	["Fire Rate"] = Color3.new(0.8, 0.8, 0.8),
	Cooldown = Color3.new(0.8, 0.8, 0.8),
	["Reload Time"] = Color3.new(0.6, 0.6, 0.6),
	Range = Color3.new(1, 1, 0),
	Reach = Color3.new(1, 1, 0.529412),
	Duration = Color3.new(0.607843, 0.607843, 1),
	Knockback = Color3.new(0.666667, 0.333333, 1),
	KnockbackAngle = Color3.new(0.666667, 0.333333, 1),
	Pierce = Color3.new(1, 0.666667, 0),
	Antigrav = Color3.new(0.666667, 1, 1),
	Speed = Color3.new(0, 0.8, 1),
	Uses = Color3.new(0, 0.7, 0),
	Looping = Color3.new(1, 1, 1),
	Window = Color3.new(0.5, 1, 0.7),
	Hitstun = Color3.new(1, 1, 0),
	["Debounce"] = Color3.new(1, 0.5, 0.5),
	["Cooldown Skip Condition"] = Color3.new(0, 0.5, 0),
	["Radius [Perfect]"] = Color3.new(0, 1, 0),
	["Radius [Good]"] = Color3.new(0.843137, 1, 0.843137),
}
local statFormats = { -- %* is the stat name. This returns a string format thing
	-- RoundPlaces is decimal places lol
	-- If you don't always want to round to a certain # of places use "Automatic"
	Damage = {Format = "%*", RoundPlaces = "Automatic"},
	Health = {Format = "%*", RoundPlaces = "Automatic"},
	Dodge = {Format = "%*", RoundPlaces = "Automatic"},
	Energy = {Format = "%*", RoundPlaces = "Automatic"},
	["Energy Regeneration"] = {Format = "%*/s", RoundPlaces = 2},
	Magazine = {Format = "%*", RoundPlaces = "Automatic"},
	["Fire Rate"] = {Format = "%*s/attack", RoundPlaces = 2},
	Cooldown = {Format = "%*s", RoundPlaces = 2},
	["Reload Time"] = {Format = "%*s", RoundPlaces = 2},
	Range = {Format = "%* studs", RoundPlaces = "Automatic"},
	Reach = {Format = "%* studs", RoundPlaces = "Automatic"},
	Duration = {Format = "%*s", RoundPlaces = 2},
	Knockback = {Format = "%*sps", RoundPlaces = "Automatic"},
	KnockbackAngle = {Format = "%*°", RoundPlaces = "Automatic"},
	Speed = {Format = "%*sps", RoundPlaces = "Automatic"},
	Uses = {Format = "%*", RoundPlaces = 1},
	Looping = {Format = "%*"},
	Window = {Format = "%*s", RoundPlaces = 2},
	Hitstun = {Format = "%*s", RoundPlaces = 2},
	["Debounce"] = {Format = "%*s", RoundPlaces = 2},
	["Cooldown Skip Condition"] = {Format = "%*"},
	["Radius [Perfect]"] = {Format = "%* studs", RoundPlaces = 2},
	["Radius [Good]"] = {Format = "%* studs", RoundPlaces = 2},
}

local effectInfo = {
	-- Color is the icon's background color, ImageColor tints the icon image itself
	Burn = {Color = Color3.new(1, 0.333333, 0), ImageColor = Color3.new(1, 1, 1), Image = "rbxassetid://9820721206"},
	Doom = {Color = Color3.new(0, 0, 0), ImageColor = Color3.new(1, 1, 1), Image = "rbxassetid://379919096"},
	Freeze = {Color = Color3.new(0, 0.666667, 1), ImageColor = Color3.new(1, 1, 1), Image = "rbxassetid://7032601067"},
	Stun = {Color = Color3.new(0.278431, 0.278431, 0.278431), ImageColor = Color3.new(1, 1, 1), Image = "rbxassetid://17888339335"},
	["Guard Break"] = {Color = Color3.new(1, 0.933333, 0), ImageColor = Color3.new(1, 1, 1), Image = "rbxassetid://9820721206"},
	Dodge = {Color = Color3.new(1, 1, 1), ImageColor = Color3.new(1, 1, 1), Image = "rbxassetid://14436167187"},
	Parry = {Color = Color3.new(0, 1, 0), ImageColor = Color3.new(0.411765, 1, 0.411765), Image = "rbxassetid://11322093465"},
	["Multiplier Guard"] = {Color = Color3.new(0.470588, 0.470588, 0.470588), ImageColor = Color3.new(1, 1, 1), Image = "rbxassetid://18849039540"},
	Poison = {Color = Color3.new(0, 0.666667, 0), ImageColor = Color3.new(1, 1, 1), Image = "rbxassetid://14257440056"},
	FatalBurn = {Color = Color3.new(1, 0, 0), ImageColor = Color3.new(1, 0.333333, 0), Image = "rbxassetid://9820721206"},
	FatalPoison = {Color = Color3.new(0.333333, 0, 0.498039), ImageColor = Color3.new(1, 1, 1), Image = "rbxassetid://14864667388"},
	["Margin Time"] = {Color = Color3.new(1, 0, 0), ImageColor = Color3.new(1, 1, 1), Image = "rbxassetid://379919096"},
	Rolling = {Color = Color3.new(0, 1, 1), ImageColor = Color3.new(1, 1, 1), Image = "rbxassetid://164409863"},
	Float = {Color = Color3.new(0.611765, 0.611765, 0.611765), ImageColor = Color3.new(0, 0, 0), Image = "rbxassetid://16898618763"},
	Slowness = {Color = Color3.new(1, 0.607843, 0.607843), ImageColor = Color3.new(1, 1, 1), Image = "rbxassetid://16898613869"},
	Shield = {Color = Color3.new(0.356863, 0.588235, 0.588235), ImageColor = Color3.new(0, 1, 1), Image = "rbxassetid://7948615765"},
	Flashbang = {Color = Color3.new(1, 1, 1), ImageColor = Color3.new(1, 1, 1), Image = "rbxassetid://14945762481"},
}

local nameToID = {
	-- Conversion chat from stat names to actual Attribute names on hitboxes
	["Headshot Multiplier"] = "HeadshotMulti",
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

local items = {
	["Eikito"] = {
		Class = "Melee",
		Price = 0,
		Requirements = {},
		Type = "All-Rounder",
		ItemImage = "",
		Description = "This sword can't cut paper, but it can cut the distance. With high mobility attacks and fast combos, you can make any outfighter cry... in exchange for significantly weak attacks.",
		Authors = {"Brian"},
		["Stats"] = {
			Damage = 25,
			["Debounce"] = 100,
			Reach = 5,
			Knockback = 22,
			KnockbackAngle = 20,
		},
		Attacks = {
			["Attack"] = {
				Frames = {{Startup = 12, Attacking = 4, Recovery = 10}}, -- one table per hit
				Name = "Basic Attack",
				Description = "Self-explanatory. Dash forward at <b>32sps</b> for <b>0.1 seconds</b> during the attack. (Dash speed capped at 80sps or current walkspeed, whichever is faster)",
				Cooldown = 14/60,
				Hits = {
					Grounded = 1,
					Aerial = 1
				},
				["Stats"] = {
					Grounded = {},
					Aerial = {
						KnockbackAngle = {"-2x"},
					},
				},
				Image = "",
				Tier = -1,
				Effects = {},
				Keywords = {"POKE"},
				Variants = {"Grounded", "Aerial"},
			},
			["ChainAttack"] = {
				Frames = {{Startup = 6, Attacking = 4, Recovery = 10}}, -- one table per hit
				Name = "Chained Attack",
				Description = "Chained M1s have less startup, but are otherwise identical.",
				Cooldown = 14/60,
				Hits = {
					Grounded = 1,
					Aerial = 1
				},
				["Stats"] = {
					Grounded = {},
					Aerial = {
						KnockbackAngle = {"-2x"},
					},
				},
				Image = "",
				Tier = 0,
				Effects = {},
				Variants = {"Grounded", "Aerial"},
			},
			["UpAttack"] = {
				Frames = {
					Grounded = {{Startup = 6, Attacking = 4, Recovery = 15}},
					Aerial = {{Startup = 6, Attacking = 9, Recovery = 17}}
				}, -- one table per hit
				Name = "Launcher Attack",
				Description = "When moving backwards, this is used instead of a normal M1.",
				HitGroups = { -- Hits 1 and 2 are actually part of the same group, and mutually exclusive
					Grounded = {{1, 2}}
				},
				Hits = {
					Grounded = 2,
					Aerial = 1
				},
				Cooldown = 14/60,
				["Stats"] = { -- Hit 2 is the tipper
					Grounded = {
						Size = {
							Vector3.new(4, 3, 5),
							Vector3.new(4, 2, 5),
						},
						Offset = {
							Vector3.new(0, -1, -3.5),
							Vector3.new(0, 1.5, -3.5),
						},
						Damage = {"1x", "2x"},
						Knockback = {"1.5x", "1.2x"},
						KnockbackAngle = {65, 60},
						Hitstun = {-1, 1},
						Priority = {2, 1},
						Sound = {[2] = "rbxassetid://130720126351490"},
						PitchCorrection = {[2] = false},	
					},
					Aerial = {
						Damage = {"1x"},
						Knockback = {"2.5x"},
						KnockbackAngle = {0},
					}
				},
				Image = "",
				Tier = 0,
				Effects = {},
				Keywords = {"RESET", "FINISHER", "SWEETSPOT"},
				Variants = {"Grounded", "Aerial"},
			},
			["PowerAttack"] = {
				Frames = {{Startup = 6, Attacking = 4, Recovery = 15}}, -- one table per hit
				Name = "Power Attack",
				Description = "When moving forwards in the air, this is used instead of a normal M1.",
				HitGroups = { -- Hits 1 and 2 are actually part of the same group, and mutually exclusive
					Grounded = {{1, 2}}
				},
				Hits = {
					Grounded = 1,
					Aerial = 2
				},
				Cooldown = 14/60,
				["Stats"] = { -- Hit 2 is the tipper
					Grounded = {
						Damage = {"1.2x"},
						Knockback = {"1.25x"},
					},
					Aerial = {
						Size = {
							Vector3.new(4, 5, 5),
							Vector3.new(4, 2, 5),
						},
						Offset = {
							Vector3.new(0, 0, -3.5),
							Vector3.new(0, -3.5, -3.5),
						},
						Damage = {"1.2x", "3x"},
						Knockback = {"1.25x", "1.875x"},
						Priority = {2, 1},
						Sound = {[2] = "rbxassetid://130720126351490"},
						KnockbackAngle = {"-42.5", "-37.5"},
						PitchCorrection = {[2] = false},
					},
				},
				Image = "",
				Tier = 0,
				Effects = {},
				Keywords = {"FINISHER", "RISKY", "BURST", "SWEETSPOT"},
				Variants = {"Grounded", "Aerial"},
			},
			["Ability1"] = {
				Frames = {{Startup = 6, Attacking = 18, Recovery = 20}}, -- one table per hit
				Name = "Lunge",
				Description = "Lunge forward at <b>120sps</b> for <b>0.1 seconds</b> while swinging to deal <b>1.5x damage</b>.",
				Cooldown = 3,
				Hits = 1,
				["Stats"] = {
					Damage = {"1.5x"},
					Knockback = {"3x"},
					["Hitstun"] = {0.6},
					Size = {Vector3.new(4, 5, 6)},
					Parryable = {false},
				},
				Image = "",
				Tier = 1,
				Keywords = {"BURST", "RESET", "POKE", "FRAMETRAP"},
				Effects = {},
			},
			["Ability2"] = {
				Frames = {{Startup = 6, Attacking = 6, Recovery = 25}, {Attacking = 6, Recovery = 25}, {Attacking = 6, Recovery = 15}, {Attacking = 12, Recovery = 25}}, -- one table per hit
				Name = "Decisive Slice",
				Description = "A powered-up Lunge! Lunge forward at <b>82.5sps</b> for <b>0.1 seconds</b>, dealing up to 2 hits of damage. When the sword flashes YELLOW, retrigger Decisive Slice to increase damage; this can chain 2 additional times, the 3rd hit halving the debounce time!",
				Cooldown = 5,
				Hits = 4,
				["Stats"] = {
					Damage = {"0.8x", "0.9x", "1.0x", 35},
					Knockback = {"1.5x", "2x", "2.5x", "2.5x"},
					["Debounce"] = {0.05, 0.05, 1/30},
					["Hitstun"] = {0.45, 0.45, 0.45},
					["NoHitstunScaling"] = {true, true, true},
					["KnockbackAngle"] = {20, 15, 15, 0},
					Size = {Vector3.new(4, 5, 6), Vector3.new(4, 5, 6), Vector3.new(4, 5, 6),
						Vector3.new(4, 2, 4)
					},
					Offset = {
						nil, nil, nil, Vector3.new(0, 3.5, 0)
					},
					Parryable = {false, false, false, false},
				},
				Image = "",
				Keywords = {"STARTER", "JF", "FRAMETRAP", "RISKY"},
				Tier = 2,
				Effects = {},
			},
			["Ultimate"] = {
				Frames = {{Startup = 27, Attacking = 15, Recovery = 60},
					{Startup = 3, Attacking = 6, Recovery = 6}, {Startup = 3, Attacking = 6, Recovery = 6}, {Startup = 3, Attacking = 6, Recovery = 6}, {Startup = 3, Attacking = 6, Recovery = 6}, {Startup = 3, Attacking = 6, Recovery = 6}, {Startup = 3, Attacking = 6, Recovery = 6},
					{Startup = 3, Attacking = 6, Recovery = 30}, {Startup = 3, Attacking = 6, Recovery = 30}, {Startup = 3, Attacking = 6, Recovery = 30}
				}, -- one table per hit
				Name = "「Grandmaster’s Perfected Flurry Of Blades」",
				Cooldown = 100,
				Description = "Swings wide with <b>0.45s startup</b>. Anyone hit will enter a cutscene with the player, who delivers <b>6 hits</b> that are each <b>0.25s</b> apart. Hits 1-6 are all parryable. After a brief delay, the player follows up with <b>3 hits</b> that are each <b>0.65s</b> apart, dealing <b>2x damage</b> with the first 2 and inflicting <b>Doom 90</b> on the last, with an additional <b>3x damage</b> on the last hit. All hits are dodgable.",
				Hits = 10,
				["Stats"] = {
					Damage = {"1.5x",
						"1.0x", "1.0x", "1.0x", "1.0x", "1.0x", "1.0x",
						"2.0x", "2.0x", "3.0x"
					},
					Knockback = {0, 0, 0, 0, 0, 0, 0, 0, 0, 100},
					["Hitstun"] = {2, 3, 3, 3, 3, 3, 3, 5, 5, 2},
					["NoHitstunScaling"] = {true, true, true, true, true, true, true, true, true, true},
					Parryable = {false, true, true, true, true, true, true, false, false, false},
				},
				Image = "",
				Keywords = {"BURST", "RISKY", "FINISHER"},
				Tier = 3,
				Effects = {[10] = {{"Doom", 90, 20}}},
			}
		},
		WikiEntry = {
			{
				Type = "TextLabel",
				Properties = {
					Text = "According to Youmu, who knows infinitely more about swordplay than I will ever know, this is a katana made with what can “barely be called steel,” no lamination, and a complete lack of polish, following none of the proper methods. Immediately after inspecting the sword, she said something along the lines of “Foolishness, just pure foolishness. I’d rather have to fight with a tree branch than this.” One could say the things this sword can cut are next to none!",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "We keep our prices low at a cost. That cost is making these out of leftover scraps. However, we have much better swords available. This is just the alternate choice for employees’ starting loadouts; don’t expect much. And yes, I can count the number of things Eikito can cut on my fingers. Paper, cardboard on a good day, leaves, and the air… yeah, that’s it. -B",
					TextColor3 = Color3.new(0, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Name = "Heading2",
					Text = "Additional Comments",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Sumireko, I know exactly what you’re trying to do. Don’t you dare say it. Don’t you dare- -B",
					TextColor3 = Color3.new(0, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "I AM THE STORM THAT IS APPROOOOOAAAAACHING- -S",
					TextColor3 = Color3.new(0.333333, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "NO! -B",
					TextColor3 = Color3.new(0, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "-PROVOOOOOKING BLACK CLOUDS IN- -S",
					TextColor3 = Color3.new(0.333333, 0, 1),
					Bold = true,
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "NOOOOOOOOOOOOO! -B",
					TextColor3 = Color3.new(0, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Heh, even the devil may cry… -S",
					TextColor3 = Color3.new(0, 0.666667, 0),
					Italic = true,
				},
			},
		},
	},
	["Faker's Gohei"] = {
		Class = "Melee",
		Price = 0,
		Requirements = {},
		Type = "Zoner",
		ItemImage = "",
		Description = "Don't let looks deceive you. It's just a stick with a few papers at the end, but the Faker's Gohei can be an exceptional zoning tool. With low debounce, a spin move, and high knockback, no one can even get into an infight with you.",
		Authors = {"Brian"},
		["Stats"] = {
			Damage = 10,
			["Debounce"] = 0.01,
			Reach = 4,
			Knockback = 40,
			KnockbackAngle = 20,
		},
		Attacks = {
			["Attack"] = {
				Frames = {{Startup = 10, Attacking = 4, Recovery = 12}}, -- one table per hit
				Name = "Basic Attack",
				Description = "Self-explanatory. Dash forward at <b>32sps</b> for <b>0.1 seconds</b> during the attack. (Dash speed capped at 80sps or current walkspeed, whichever is faster)",
				Cooldown = 0.25,
				Hits = {
					Grounded = 1,
					Aerial = 1
				},
				["Stats"] = {
					Grounded = {
						NoHitstunScaling = {true},
					},
					Aerial = {
						KnockbackAngle = {"-2x"},	
					},
				},
				Image = "",
				Tier = -1,
				Keywords = {"POKE"},
				Effects = {},
				Variants = {"Grounded", "Aerial"},
			},
			["ChainAttack"] = {
				Frames = {{Startup = 5, Attacking = 4, Recovery = 12}}, -- one table per hit
				Name = "Chained Attack",
				Cooldown = 0.25,
				Description = "Chained M1s have less startup, but are otherwise identical.",
				Hits = {
					Grounded = 1,
					Aerial = 1
				},
				["Stats"] = {
					Grounded = {
						NoHitstunScaling = {true},
					},
					Aerial = {
						KnockbackAngle = {"-2x"},	
					},
				},
				Image = "",
				Tier = 0,
				Effects = {},
				Variants = {"Grounded", "Aerial"},
			},
			["UpAttack"] = {
				Frames = {
					Grounded = {{Startup = 5, Attacking = 4, Recovery = 20}},
					Aerial = {{Startup = 5, Attacking = 9, Recovery = 20}}
				}, -- one table per hit
				Name = "Launcher Attack",
				Description = "When moving backwards, this is used instead of a normal M1.",
				HitGroups = { -- Hits 1 and 2 are actually part of the same group, and mutually exclusive
					Grounded = {{1, 2}}
				},
				Hits = {
					Grounded = 2,
					Aerial = 1
				},
				Cooldown = 0.25,
				["Stats"] = { -- Hit 2 is the tipper
					Grounded = {
						Size = {
							Vector3.new(4, 3, 5),
							Vector3.new(4, 2, 5),
						},
						Offset = {
							Vector3.new(0, -1, -3.5),
							Vector3.new(0, 1.5, -3.5),
						},
						Damage = {"1x", 40},
						["Debounce"] = {[2] = 10},
						Knockback = {"1x", "0.75x"},
						KnockbackAngle = {65, 60},
						Hitstun = {-1, 1},
						Priority = {2, 1},
						Sound = {[2] = "rbxassetid://130720126351490"},
						PitchCorrection = {[2] = false},	
					},
					Aerial = {
						Damage = {"1x"},
						["Debounce"] = {10},
						Knockback = {"1.5x"},
						KnockbackAngle = {0},
					}
				},
				Image = "",
				Tier = 0,
				Keywords = {"RESET", "FINISHER", "SWEETSPOT"},
				Effects = {},
				Variants = {"Grounded", "Aerial"},
			},
			["PowerAttack"] = {
				Frames = {{Startup = 5, Attacking = 4, Recovery = 20}}, -- one table per hit
				Name = "Power Attack",
				Description = "When moving forwards in the air, this is used instead of a normal M1.",
				HitGroups = { -- Hits 1 and 2 are actually part of the same group, and mutually exclusive
					Grounded = {{1, 2}}
				},
				Hits = {
					Grounded = 1,
					Aerial = 2
				},
				Cooldown = 0.25,
				["Stats"] = { -- Hit 2 is the tipper
					Grounded = {
						Damage = {"1.2x"},
						Knockback = {"1.25x"},
						NoHitstunScaling = {true},
					},
					Aerial = {
						Size = {
							Vector3.new(4, 5, 5),
							Vector3.new(4, 2, 5),
						},
						Offset = {
							Vector3.new(0, 0, -3.5),
							Vector3.new(0, -3.5, -3.5),
						},
						Damage = {"1.2x", 65},
						["Debounce"] = {[2] = 10},
						Knockback = {"1.25x", "1.875x"},
						Priority = {2, 1},
						Sound = {[2] = "rbxassetid://130720126351490"},
						KnockbackAngle = {"-42.5", "-37.5"},
						PitchCorrection = {[2] = false},
					},
				},
				Image = "",
				Tier = 0,
				Keywords = {"FINISHER", "RISKY", "BURST", "SWEETSPOT"},
				Effects = {},
				Variants = {"Grounded", "Aerial"},
			},
			["Ability1"] = {
				Name = "Category F1 Tornado",
				Frames = {{Startup = 12, Attacking = 120, Recovery = 30}}, -- one table per hit
				Description = "Hold to rapidly spin for up to <b>2.00 seconds</b>, dealing <b>0.8x damage</b> on hit. Cancel at any time by releasing. Applies <b>Float IX</b> for the duration of usage.",
				Cooldown = 7.5,
				["Stats"] = {
					Size = {
						Vector3.new(7, 7, 7),
					},
					Offset = {Vector3.zero},
					Damage = {"1.5x"},
					KnockbackDirectionFixed = {false},
					Knockback = {"2x"},
					KnockbackAngle = {30},
					Debounce = {0.1},
					Parryable = {false},
					NoHitstunScaling = {true},
				},
				Image = "",
				Keywords = {"RESET"},
				Tier = 1,
				Effects = {},
			},
			["Ability2"] = {
				Name = "Ascension Kick Combo",
				Frames = {{Startup = 8, Attacking = 6, Recovery = 19}, {Attacking = 12, Recovery = 8}}, -- one table per hit
				Description = "Jump up with a backflip kick and simultaneous gohei swing, dealing <b>2.5x damage</b>- then, do another overhead swing, dealing <b>5x damage</b> and <b>3x knockback!</b>",
				Cooldown = 12,
				HitGroups = {{1}, {2, 3}},
				["Stats"] = {
					Size = {
						Vector3.new(4, 7, 6),
						Vector3.new(8, 8, 8),
						Vector3.new(3, 8, 3),
					},
					Offset = {[2] = Vector3.zero},
					Damage = {"2.5x", "2.5x", "5x"},
					Knockback = {20, 30, 80},
					["KnockbackAngle"] = {90, 0, 0},
					Parryable = {true, false, false},
					Debounce = {999, 999, 999},
					KnockbackDirectionFixed = {true, false, false},
					NoHitstunScaling = {true},
					Priority = {nil, 1, 2}
				},
				Image = "",
				Keywords = {"RISKY", "RESET", "FRAMETRAP"},
				Tier = 2,
				Effects = {},
			},
			["Ultimate"] = {
				Name = "Divine Sign 「Highly Responsive Slash」",
				Frames = {{Startup = 27, Attacking = 0, Recovery = 45}, {Startup = 0, Attacking = 2, Recovery = 0}}, -- one table per hit
				Description = "After <b>0.45s startup</b>, fires out a Yin-Yang orb that travels at <b>300sps</b>. If this hits, it deals <b>20 damage</b> and a cutscene starts. The Yin-Yang orb bounces back from the enemy, and the player has to perform a QTE: on success, the player deals <b>70 damage</b> to the enemy; otherwise, they receive <b>40 damage</b>. Whoever is hit also gains <b>Guard Break IV</b> for <b>5 seconds</b>.",
				Cooldown = 60,
				["Stats"] = {
					Damage = {20, 10},
					Knockback = {0, 80},
					KnockbackAngle = {0, 40},
					Speed = {300},
					MaxTime = {0.5},
					Parryable = {false, false},
					Debounce = {100, 100},
					HeadshotMulti = {1},
					Antigrav = {1},
					Hitstun = {2},
					NoHitstunScaling = {true},
					Size = {Vector3.new(4, 4, 4), Vector3.new(5, 5, 5)},
					Offset = {[2] = Vector3.zero},
				},
				HitObjects = {
					"Bullet"
				},
				Image = "",
				Keywords = {"RISKY"},
				Tier = 3,
				Effects = {[2] = {{"Guard Break", 4, 5}}},
			},
		},
		WikiEntry = {
			{
				Type = "TextLabel",
				Properties = {
					Text = "A stick with a few pieces of paper attached at one end to increase damage. However, this weapon is reliable, reaches far, is reinforced with steel, and specializes in knockback! Employees at BCEGC usually pick this as a starter weapon, if not Eikito.",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Name = "Heading2",
					Text = "Additional Comments",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "bro thinks they’re her 💀 my man is NOT cooking🔥🔥🔥🔥🔥-B",
					TextColor3 = Color3.new(0, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "What has slang turned into? -S",
					TextColor3 = Color3.new(0, 0.752941, 0),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Madness. That’s what it turned into. Just wait until you hear about Gen Alpha. -S",
					TextColor3 = Color3.new(0.333333, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "And I thought I was insane. -S",
					TextColor3 = Color3.new(0, 0.752941, 0),
					Bold = true,
					Italic = true,
				},
			},
		},
	},
	["Valve's Worst Nightmare"] = {
		Class = "Melee",
		Price = 0,
		Requirements = {},
		Type = "Charge",
		ItemImage = "",
		Description = "Do you have dreams of greatness? Then this may be for you- every third attack is electrified for a <b>shocking</b> turnaround! With good DPS, this is better suited for combat- this weapon offers fewer movement options than most.",
		Authors = {"Brian"},
		["Stats"] = {
			Damage = 30,
			["Debounce"] = 100,
			Reach = 4,
			Knockback = 20,
			KnockbackAngle = 20,
		},
		Attacks = {
			["Attack"] = {
				Frames = {{Startup = 18, Attacking = 4, Recovery = 10}}, -- one table per hit
				Name = "Basic Attack",
				Description = "Self-explanatory. Dash forward at <b>32sps</b> for <b>0.1 seconds</b> during the attack. (Dash speed capped at 80sps or current walkspeed, whichever is faster)",
				Cooldown = 0.3,
				Hits = {
					Grounded = 1,
					Aerial = 1
				},
				["Stats"] = {
					Grounded = {
						Sound = {"rbxassetid://110514910720239"},
					},
					Aerial = {
						Sound = {"rbxassetid://110514910720239"},
						KnockbackAngle = {"-2x"},
					},
				},
				Image = "",
				Tier = -1,
				Keywords = {"POKE"},
				Effects = {},
				Variants = {"Grounded", "Aerial"},
			},
			["ChainAttack"] = {
				Frames = {{Startup = 9, Attacking = 4, Recovery = 10}}, -- one table per hit
				Name = "Chained Attack",
				Cooldown = 0.3,
				Description = "Chained M1s have less startup, but are otherwise identical.",
				Hits = {
					Grounded = 1,
					Aerial = 1
				},
				["Stats"] = {
					Grounded = {
						Sound = {"rbxassetid://110514910720239"},
					},
					Aerial = {
						Sound = {"rbxassetid://110514910720239"},
						KnockbackAngle = {"-2x"},	
					},
				},
				Image = "",
				Tier = 0,
				Effects = {},
				Variants = {"Grounded", "Aerial"},
			},
			["UpAttack"] = {
				Frames = {
					Grounded = {{Startup = 9, Attacking = 4, Recovery = 18}},
					Aerial = {{Startup = 9, Attacking = 9, Recovery = 18}}
				}, -- one table per hit
				Name = "Launcher Attack",
				Description = "When moving backwards, this is used instead of a normal M1.",
				HitGroups = { -- Hits 1 and 2 are actually part of the same group, and mutually exclusive
					Grounded = {{1, 2}}
				},
				Hits = {
					Grounded = 2,
					Aerial = 1
				},
				Cooldown = 0.3,
				["Stats"] = { -- Hit 2 is the tipper
					Grounded = {
						Size = {
							Vector3.new(4, 5, 4),
							Vector3.new(4, 5, 2),
						},
						Offset = {
							nil,
							Vector3.new(0, 0, -6),
						},
						Damage = {"1x", 35},
						["Debounce"] = {[2] = 10},
						Knockback = {"1.25x", "1.25x"},
						KnockbackAngle = {65, 60},
						Hitstun = {-1, 1},
						Priority = {2, 1},
						Sound = {"rbxassetid://110514910720239", "rbxassetid://130720126351490"},
						PitchCorrection = {[2] = false},	
					},
					Aerial = {
						Damage = {"1x"},
						["Debounce"] = {10},
						Knockback = {"2.5x"},
						KnockbackAngle = {0},
						Sound = {"rbxassetid://110514910720239"},
					}
				},
				Image = "",
				Tier = 0,
				Keywords = {"RESET", "FINISHER", "SWEETSPOT"},
				Effects = {},
				Variants = {"Grounded", "Aerial"},
			},
			["PowerAttack"] = {
				Frames = {{Startup = 5, Attacking = 4, Recovery = 18}}, -- one table per hit
				Name = "Power Attack",
				Description = "When moving forwards in the air, this is used instead of a normal M1.",
				HitGroups = { -- Hits 1 and 2 are actually part of the same group, and mutually exclusive
					Grounded = {{1, 2}}
				},
				Hits = {
					Grounded = 1,
					Aerial = 2
				},
				Cooldown = 0.3,
				["Stats"] = { -- Hit 2 is the tipper
					Grounded = {
						Damage = {"1.2x"},
						Knockback = {"1.5x"},
						Sound = {"rbxassetid://110514910720239"},
					},
					Aerial = {
						Size = {
							Vector3.new(4, 5, 5),
							Vector3.new(4, 2, 5),
						},
						Offset = {
							Vector3.new(0, 0, -3.5),
							Vector3.new(0, -3.5, -3.5),
						},
						Damage = {"1.2x", 50},
						["Debounce"] = {[2] = 10},
						Knockback = {"1.25x", "1.875x"},
						Priority = {2, 1},
						Sound = {"rbxassetid://110514910720239", "rbxassetid://130720126351490"},
						KnockbackAngle = {"-42.5", "-37.5"},
						PitchCorrection = {[2] = false},
					},
				},
				Image = "",
				Tier = 0,
				Keywords = {"POKE", "FINISHER", "RISKY", "BURST", "SWEETSPOT"},
				Effects = {},
				Variants = {"Grounded", "Aerial"},
			},
			["Ability1"] = {
				Name = "One-Two Slash",
				Frames = {{Startup = 15, Attacking = 6, Recovery = 0}, {Startup = 0, Attacking = 6, Recovery = 20}}, -- one table per hit
				Description = "Lunge forward at <b>3x walkspeed</b> to deal <b>0.7x damage</b> for <b>2 hits</b> that are <b>0.10 seconds</b> apart. There’s a recovery period of <b>0.35 seconds.</b>",
				Cooldown = 7.5,
				["Stats"] = {
					Damage = {"0.7x", "0.7x"},
					Knockback = {"2x", "2x"},
					["Hitstun"] = {0.6, 0.6},
					Sound = {"rbxassetid://110514910720239", "rbxassetid://110514910720239"}
				},
				Image = "",
				Keywords = {"RISKY"},
				Tier = 1,
				Effects = {},
			},
			["Ability2"] = {
				Name = "Essence Of The Forgotten",
				Frames = {{Startup = 9, Attacking = 8, Recovery = 24}}, -- one table per hit
				Description = "Lunge forward at <b>5x walkspeed</b> for <b>0.10 seconds</b> while swinging to deal <b>1.3x damage.</b> There’s a recovery period of <b>0.40 seconds.</b>",
				Cooldown = 6,
				HitGroups = {{1, 2}},
				["Stats"] = {
					Damage = {"1.3x", 60},
					Knockback = {"1.5x", "2.5x"},
					KnockbackAngle = {30, 30},
					Parryable = {false, false},
					Size = {
						Vector3.new(4, 5, 4),
						Vector3.new(4, 5, 2),
					},
					Offset = {
						nil,
						Vector3.new(0, 0, -6),
					},
					Sound = {"rbxassetid://110514910720239", "rbxassetid://130720126351490"},
					Priority = {2, 1},
					PitchCorrection = {[2] = false},
				},
				Image = "",
				Keywords = {"BURST", "RESET", "POKE", "FRAMETRAP", "SWEETSPOT"},
				Tier = 2,
				Effects = {},
			},
		},
		WikiEntry = {
			{
				Type = "TextLabel",
				Properties = {
					Text = "At first glance, this just looks like a crowbar. If a victim doesn’t notice the catch after the first two hits, they’ll be in for a shock on the third!",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "We capture the kinetic energy from the first two hits to electrify the weapon on the third. -B",
					TextColor3 = Color3.new(0, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Name = "Heading2",
					Text = "Additional Comments",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Search your feelings, Sumireko. Half-Life 3 is years away. -B",
					TextColor3 = Color3.new(0, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "No… that’s not true! That’s IMPOSSIBLE! -S",
					TextColor3 = Color3.new(0.333333, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Wait, Half-Life still doesn’t have a third entry? The last one was in 2007! -S",
					TextColor3 = Color3.new(0, 0.666667, 0),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Unless Alyx counts, no. And it’ll be like that for at least 2 more years. The same goes… for Portal. -B",
					TextColor3 = Color3.new(0, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "NOOOOOOO! NOOOOOOOOOOOOOO!!!1!111!! -S",
					TextColor3 = Color3.new(0.333333, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Don’t worry. I count it as the 3rd installment. The scariest thing though is when those buggers latch onto your face. Because to you, it looked like they’re directly in your face since it’s a VR game. -M",
					TextColor3 = Color3.new(0.7, 0.6, 0),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Tough luck… about whatever you’re talking about.",
					Italic = true,
				},
			},
		},
	},
	["9mm \"Requiem\""] = {
		Class = "Ranged",
		Price = 0,
		Requirements = {},
		Type = "Zoner",
		ItemImage = "",
		Description = "Is your opponent spamming mobility options? Are none of your shots landing? Then just use this! With extremely fast bullets, high fire rate, and a fast reload, this is a good bet for outfighting. With your Power Purge, you can even oneshot certain players... but the cost of failure is high.",
		Authors = {"Brian"},
		["Stats"] = {
			Damage = 15,
			["Debounce"] = 100,
			Magazine = 16,
			Speed = 400,
			["Reload Time"] = 1.25,
			["Fire Rate"] = 0.1,
			["Headshot Multiplier"] = 2,
			Antigrav = 0.95,
		},
		Attacks = {
			["Attack"] = {
				Name = "Fire",
				Frames = {{Startup = 0, Attacking = 1, Recovery = 0}}, -- one table per hit
				Description = "Self-explanatory. Fire a bullet from the magazine.",
				Cooldown = 0.1,
				["Stats"] = {
					
				},
				Image = "",
				Tier = 0,
				HitObjects = {
					"Bullet"
				},
				Effects = {},
			},
			["Ability1"] = {
				--[[
				there HAS to be a better way of expressing this than
				Variants = {
					1, 2, 3, 4, 5, 6, 7, 8, 9...
				}
				so for now the per bullet stuff is handled on the actual gun script
				if you find a better way to express that this attack
				has a bonus PER BULLET without writing it as 16 variants,
				you get 50 robux
				]]
				Name = "Power Purge 「NOW!」",
				Frames = {{Startup = 3, Attacking = 1, Recovery = 0}}, -- one table per hit
				Description = "Sacrifices the rest of the magazine to boost the current bullet, then shoots it. Each bullet sacrificed adds <b>5 damage</b>, <b>20sps speed</b>, and <b>0.25 pierce</b>. However, this move has <b>0.05s startup</b> for each bullet sacrificed.",
				Cooldown = 12,
				["Stats"] = {
					Speed = {400},
				},
				Image = "",
				Tier = 1,
				Keywords = {"RISKY"},
				Effects = {},
				HitObjects = {
					"Bullet"
				},
			},
		},
		WikiEntry = {
			{
				Type = "TextLabel",
				Properties = {
					Text = "What… I’m leaving this to you guys.",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Alright, this weapon is just a basic 9mm pistol, like the ones Reisen probably told you about. It’s clear-cut, simple, and has negligible recoil, perfect for a marksman with somewhat decent aim. -B",
					TextColor3 = Color3.new(0, 0, 1),
					Italic = true,
				},
			},
		},
	},
	["Gun"] = {
		Class = "Ranged",
		Price = 0,
		Requirements = {},
		Type = "Rushdown",
		ItemImage = "",
		Description = "It's just an AR, but it's pretty versatile. Even with a slower speed, you can stop infighters with an overwhelming barrage, and you can provide enough of a threat at range. However, with a higher reload time and less accuracy, you're not always safe.",
		Authors = {"Brian"},
		["Stats"] = {
			Damage = 10,
			["Debounce"] = 100,
			Magazine = 30,
			Speed = 300,
			["Reload Time"] = 1.5,
			["Fire Rate"] = 0.15,
			Antigrav = 0.9,
		},
		Attacks = {
			["Attack"] = {
				Name = "Fire",
				Frames = {{Startup = 0, Attacking = 1, Recovery = 0}}, -- one table per hit
				Description = "Self-explanatory. Fire a bullet from the magazine.",
				Cooldown = 0.15,
				["Stats"] = {
					
				},
				Image = "",
				Tier = 0,
				Effects = {},
				HitObjects = {
					"Bullet"
				},
			},
		},
		WikiEntry = {
			{
				Type = "TextLabel",
				Properties = {
					Text = "Okay, finally something I recognize. One time, I was doing an article on Reisen (not Reisen Udongein Inaba, the other Reisen) and I saw her using one of these. Unfortunately, this version can’t shoot multiple bullets at a time, so it’s more built for efficiency than actual beauty.",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Name = "Heading2",
					Text = "Additional Comments",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Here’s a tip: DON’T over-rely on this one. Those aren’t armor-piercing rounds, those are custom AIRSOFT bullets. A skilled opponent can just dodge them all, and something like a giant robot won’t even take damage. Not like you’ll have to fight one, but still. -S",
					TextColor3 = Color3.new(0, 0.752941, 0),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "what if i made the first one -S",
					TextColor3 = Color3.new(0.333333, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "no -S",
					TextColor3 = Color3.new(0, 0.752941, 0),
					Italic = true,
				},
			},
		},
	},
	['9mm "Demonic"'] = {
		Class = "Ranged",
		Price = 0,
		Requirements = {},
		Type = "Rushdown",
		ItemImage = "",
		Description = "Modified pistol that sprays without delays (except for its insanely long reload time)",
		Authors = {"Brian"},
		["Stats"] = {
			Damage = 6,
			["Debounce"] = 50,
			Magazine = 60,
			Speed = 300,
			["Reload Time"] = 4,
			["Fire Rate"] = 0.05,
			Antigrav = 0.9,
		},
		Attacks = {
			["Attack"] = {
				Name = "Fire",
				Frames = {{Startup = 0, Attacking = 1, Recovery = 0}}, -- one table per hit
				Description = "Self-explanatory. Fire a bullet from the magazine.",
				Cooldown = 0.05,
				["Stats"] = {

				},
				Image = "",
				Tier = 0,
				Effects = {},
				HitObjects = {
					"Bullet"
				},
			},
		},
		WikiEntry = {
			{
				Type = "TextLabel",
				Properties = {
					Text = "It's a pistol, but basically an SMG -Demon",
				},
			},
		},
	},
	["Classic"] = {
		Class = "Sugarcoater",
		Price = 0,
		Requirements = {},
		Type = "Deflect",
		ItemImage = "",
		Description = "I'm not gonna sugarcoat it: you will likely be maining this for the first 2 chapters. And then you'll probably switch to Royal, because it's way more worth it.",
		Authors = {"Brian"},
		["Stats"] = {
			Reach = 4,
			["Radius [Perfect]"] = 2,
			["Radius [Good]"] = 2,
			Cooldown = 1,
			Window = 0.2,
			["Cooldown Skip Condition"] = "1 Parry"
		},
		Attacks = {
			["Parry"] = {
				Name = "Parry",
				Frames = {{Startup = 0, Attacking = 12, Recovery = 0}}, -- one table per hit
				Description = "Self-explanatory. Effects differ based on timing for hitboxes, distance for projectiles.",
				["Stats"] = {
					Cooldown = {1},
				},
				Image = "",
				Tier = 0,
				Effects = {},
			},
		},
		WikiEntry = {
			{
				Type = "TextLabel",
				Properties = {
					Text = "Balanced, reliable, and forgiving. Great for anything!",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Name = "Heading2",
					Text = "PERFECT Parry Effects",
					TextColor3 = Color3.new(0, 0.588235, 0),
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Reflects projectiles with 2x speed and stuns enemies attempting physical attacks.",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Name = "Heading2",
					Text = "GOOD Parry Effects",
					TextColor3 = Color3.new(0, 0.2, 0),
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Stops the attack in its place, and does nothing else.",
				},
			},
		},
	},
	["Bounce Boots"] = {
		Class = "Kicks",
		Price = 0,
		Requirements = {},
		Type = "Momentum",
		ItemImage = "",
		Description = "Slow to start, but extremely fast once you get the ball rolling. The Bounce Boots will never fail you... unless you fail them.",
		Authors = {"Brian"},
		["Stats"] = {
			Cooldown = 0.1,
			Window = 0.5,
		},
		Attacks = {
			["Landing Bounce"] = {
				Name = "Landing Bounce",
				Frames = {{Active = 6}}, -- one table per hit
				Description = "Press the MOMENT you hit the ground to transfer all speed to one direction. Hold directional keys and SPACE to change the target direction; the default is forward. Up to <b>140%</b> of speed can be transferred.",
				["Stats"] = {
					Cooldown = {0.1},
				},
				Image = "",
				Tier = 0,
				Effects = {},
			},
		},
		WikiEntry = {
			{
				Type = "TextLabel",
				Properties = {
					Text = "Okay, I’m not even going to question BCI at this rate. From what I’ve been told, these things make it possible for someone to jump from an entire story high without breaking their legs. They act as a trampoline to propel the user in any direction of their choice after falling! (Whatever that means.)",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Hey, Brian here. Basically, you attach the top panel to your shoe. Four springs connect the top panel to the bottom structure. The bottom structure has two panels connected by four extendable poles connected to servos, one per corner. This allows the bottom panel of the bottom structure to align itself with the ground, so when you land, it’s like landing on an angled trampoline. -B",
					TextColor3 = Color3.new(0, 0, 1),
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Name = "Heading2",
					Text = "Timing Windows",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Power linearly decreases for non-perfect judgments. For example, a +87.5ms input will have power halfway between 125% and 87.5% because it is halfway between the two windows.",
					Italic = true
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "<b>Perfect (100% Power)</b>: ±50ms",
					TextColor3 = Color3.new(0, 1, 0),
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "<b>Great (70% - 100% Power)</b>: ±125ms",
					TextColor3 = Color3.new(0, 0.5, 0),
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "<b>Okay (40% - 70% Power)</b>: ±250ms",
					TextColor3 = Color3.new(0.65, 0.5, 0),
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "<b>Miss (No Effect)</b>: More than 250ms early or late",
					TextColor3 = Color3.new(1, 0, 0),
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Name = "Heading2",
					Text = "Additional Comments",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "This is the type of stuff that Nitori would probably make at exactly 2:39 AM after drinking an abhorrent amount of sake.",
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Isn’t this… just slam storage, but worse? -S",
					TextColor3 = Color3.new(0, 0.752941, 0),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Requests made before landing will be processed on landing, not any time before. -B",
					TextColor3 = Color3.new(0, 0, 1),
					Italic = true,
				},
			},
		},
	},
	["Trick"] = {
		Class = "Kicks",
		Price = 0,
		Requirements = {},
		Type = "Burst",
		ItemImage = "",
		Description = "It's like Sonic Racing Crossworlds, but worse! Each trick provides a small boost, and landing after a full chain provides a bigger boost. However, you'll still pay a price if you fail.",
		Authors = {"Brian"},
		["Stats"] = {
			Cooldown = 3,
		},
		Attacks = {
			["Trick"] = {
				Name = "Trick",
				Frames = {{Active = 6, Recovery = 12}}, -- one table per hit
				Description = "In midair, press to do a trick that nudges you at <b>1.5x speed</b> in the target direction. Each trick stores <b>4sps</b> of <b>BOOST</b>. Hold SPACE to get a small vertical boost as well; otherwise, you'll do a FINISHER (<b>1.5x speed & BOOST</b>). Tap within ±50ms of the cooldown ending to get a PERFECT trick (<b>1.5x speed & BOOST</b>) that can stack with the Finisher bonus. If a Finisher is performed, no more tricks can be done until landing and you'll cash in your <b>BOOST</b> as an instant speed boost!",
				["Stats"] = {
					Cooldown = {0.45},
					Speed = {"1.5x"},
				},
				Image = "",
				Tier = 0,
				Effects = {},
			},
		},
		WikiEntry = {
			{
				Type = "TextLabel",
				Properties = {
					Text = "Are those… how… why…",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Yep. ROCKET ENGINES ON SHOES, BABY!!!!!! MURICA!!!!!!!!!!! GUNS!!!!!!!!!!!!!!!!! BURGERS!!!!!!!!! INEXPLICABLE PRICES FOR SAID BURGERS!!!!! -B",
					TextColor3 = Color3.new(0, 0, 1),
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "And those are carbon copies of my shoes. How does this even make running faster?",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Rocket. Engines. Basically, these shoot fuel out at an extremely high speed, and thanks to Newton’s Third Law, you get propelled at extremely high speeds in return. -B",
					TextColor3 = Color3.new(0, 0, 1),
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Ayaya, my head hurts… this doesn’t seem like a good idea at all.",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Also: <b>the COOLDOWN stat only applies after you perform a CHAIN OF TRICKS, successful or not, and land on the ground. You'll need to wait before starting another chain.</b> -B",
					TextColor3 = Color3.new(0, 0, 1),
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Name = "Heading2",
					Text = "Additional Comments",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "I would like to just ask one question. Do you have good lawyers? -S",
					TextColor3 = Color3.new(0.333333, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Bold of you to assume we have lawyers. -B",
					TextColor3 = Color3.new(0, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "You’re gonna need them once all of Gensokyo sues you for copyright infringement… -S",
					TextColor3 = Color3.new(0.333333, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "And also for the sources of all 8 tricks, of which you can find with different combinations of directions and finish/non-finish variations. -B",
					TextColor3 = Color3.new(0, 0, 1),
					Italic = true,
				},
			},
		},
	},
	["FireSevens"] = {
		Class = "Kicks",
		Price = 0,
		Requirements = {},
		Type = "Burst",
		ItemImage = "",
		Description = "So you don't want to have a working keyboard anymore. So be it. This has THEORETICALLY the highest speed of all Kicks... but at a price.",
		Authors = {"Brian"},
		["Stats"] = {
			Cooldown = 0.00,
		},
		Attacks = {
			["Crouch"] = {
				Frames = {{Active = 0}}, -- one table per hit
				Description = "Crouching adds a flat <b>+5 speed</b> per keypress and only works in midair. It also gives <b>Dodge I</b> for <b>0.1 seconds</b> on the first keypress in a chain. Chain resets at <b>500ms after the last input</b>.",
				["Stats"] = {
					Cooldown = {0.00},
					Speed = {5},
				},
				Image = "",
				Tier = 0,
				Effects = {},
			},
		},
		WikiEntry = {
			{
				Type = "TextLabel",
				Properties = {
					Text = "Okay… I’m reading this description… as the fastest tengu in Gensokyo, I should be qualified on these matters, and I can’t see how this would help at all.",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Which is why this is a game-exclusive tech. -B",
					TextColor3 = Color3.new(0, 0, 1),
					Bold = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Ah, makes sense… wait, how is it even possible to simulate an entire world and bend it to one’s will? What have we missed out on from isolation!? The only person I know who can even match this power is that sage, Yukari Yakumo… Now that I think about it… …yeah, I see what Hecatia meant.",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Name = "Heading2",
					Text = "Additional Comments",
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Let me guess. CrossFire? -S",
					TextColor3 = Color3.new(0.333333, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Exactly. -B",
					TextColor3 = Color3.new(0, 0, 1),
					Italic = true,
				},
			},
			{
				Type = "TextLabel",
				Properties = {
					Text = "Welp. Looks like Golden Freddy and NASA have taken interest in your game… -S",
					TextColor3 = Color3.new(0.333333, 0, 1),
					Italic = true,
				},
			},
		},
	},
	["Rollerblades"] = {
		Class = "Kicks",
		Price = 0,
		Requirements = {},
		Type = "Burst",
		ItemImage = "",
		Description = "WIP.",
		Authors = {"Brian"},
		["Stats"] = {
			Cooldown = 0.00,
		},
		Attacks = {
			["Equip"] = {
				Frames = {{Active = 0}}, -- one table per hit
				Description = "",
				["Stats"] = {
					Cooldown = {0.00},
					Speed = {5},
				},
				Image = "",
				Tier = 0,
				Effects = {},
			},
		},
		WikiEntry = {
			
		},
	},
	["Slide Soles"] = {
		Class = "Kicks",
		Price = 0,
		Requirements = {},
		Type = "Burst",
		ItemImage = "",
		Description = "Activate when grounded to SLIDE. Jump when sliding to BOUND. Sliding can be buffered.",
		Authors = {"Brian"},
		["Stats"] = {
			Cooldown = 0.00,
		},
		Attacks = {
			["Slide"] = {
				Frames = {{Active = 0}}, -- one table per hit
				Description = "Start sliding, retaining speed longer and boosting up to <b>30sps</b> if not already going that fast. A slide timed exactly when you land (+-100ms) is a <b>Perfect Slide</b>, gaining 1.5x speed and <b>0.1s Dodge</b>!",
				["Stats"] = {
					Cooldown = {0.00},
				},
				Image = "",
				Tier = 0,
				Effects = {},
			},
			["Bound"] = {
				Frames = {{Active = 0}}, -- one table per hit
				Description = "Jumping when sliding cancels the slide, sending you flying upwards for <b>0.3 seconds</b> or until you release JUMP. Do it right after you release Slide (<100ms) for a <b>Perfect Bound</b>, launching at 1.3x speed and <b>0.1s Dodge</b>!",
				["Stats"] = {
					Cooldown = {0.00},
				},
				Image = "",
				Tier = 1,
				Effects = {},
			},
		},
		WikiEntry = {

		},
	},
}
local presetLoadouts = {
	-- TODO: make the weapon variety existent
	["All-Rounder"] = {
		Melee = "Eikito",
		Ranged1 = "Gun",
		Ranged2 = "9mm \"Requiem\"",
		Kicks = "Slide Soles",
		Sugarcoater = "Classic",
	},
	["Rushdown"] = {
		Melee = "Eikito",
		Ranged1 = "Gun",
		Ranged2 = "9mm \"Requiem\"",
		Kicks = "Slide Soles",
		Sugarcoater = "Classic",
	},
	["Zoner"] = {
		Melee = "Faker's Gohei",
		Ranged1 = "Gun",
		Ranged2 = "9mm \"Requiem\"",
		Kicks = "Slide Soles",
		Sugarcoater = "Classic",
	},
	["Charge"] = {
		Melee = "Valve's Worst Nightmare",
		Ranged1 = "Gun",
		Ranged2 = "9mm \"Requiem\"",
		Kicks = "Slide Soles",
		Sugarcoater = "Classic",
	},
}

function module:GetGearTypeText(wType)
	return typeBlurbs[wType]
end

function module:GetStatImage(stat)
	if statImages[stat] then
		return statImages[stat]
	else
		return "rbxassetid://18805546262"
	end
end
function module:GetStatColor(stat)
	if statColors[stat] then
		return statColors[stat]
	else
		return Color3.new(1, 1, 1)
	end
end
function module:GetStatFormat(stat, value)
	if value then
		if statFormats[stat] then
			local temp = value
			if type(value) == "number" and statFormats[stat]["RoundPlaces"] then -- number formatting
				temp = format_int(temp, statFormats[stat]["RoundPlaces"])
			end
			
			temp = tostring(temp)
			local toNumber = tonumber(string.sub(temp, 1, -2))
			
			if toNumber and string.lower(string.sub(temp, -1)) == "x" and statFormats[stat]["RoundPlaces"] then
				return temp
				
				--[[
				That was a bit complicated, so I'll explain here:
				This checks to see if the value is a MULTIPLIER
				such as 1.0x, 2.0x, etc. This checks for the "x" at the
				end, using string.lower() to make sure that "X" is also
				accounted for.
				It then ensures the stuff before that is a valid
				number, if both are true and the stat default type
				is a number (RoundPlaces exists) it just returns temp
				]]--
			else
				return string.format(statFormats[stat]["Format"], temp)
			end
		else
			return tostring(value)
		end
	else
		if statFormats[stat] then
			return statFormats[stat]
		else
			return "%*"
		end
	end
end

function module:GetEffectInfo(effect)
	return effectInfo[effect]
end

function module:GetTypeColor(wType)
	return typeColors[wType]
end

function module:GetClassColor(wType)
	return classColors[wType]
end
function module:GetStyleSheet()
	return styleSheet
end

function module:GetItem(item)
	return items[item]
end
function module:GetAllItems()
	return items
end
function module:GetCooldowns(item)
	local list = {}
	for key, value in pairs(items[item]["Attacks"]) do
		list[key] = 0 -- Assume no cooldown if value doesn't exist
		if value and value["Cooldown"] then
			list[key] = value["Cooldown"]
		end
	end
	return list
end
function module:KeywordText(item, attack)
	local placeholder = "NO KEYWORDS"
	if items[item] == nil or items[item]["Attacks"][attack] == nil or items[item]["Attacks"][attack]["Keywords"] == nil then
		return placeholder
	end
	
	placeholder = ""
	for i, text in ipairs(items[item]["Attacks"][attack]["Keywords"]) do
		local color = "000000"
		if kwColors[string.upper(text)] then
			color = kwColors[string.upper(text)]:ToHex()
		end
		placeholder = placeholder.."<font color='#"..color.."'>"..string.upper(text)
		if i == #items[item]["Attacks"][attack]["Keywords"] then
			placeholder = placeholder.."</font>"
		else
			placeholder = placeholder.." / </font>"
		end
	end
	return placeholder
end
function module:StateInfo(state)
	return states[state]
end
function module:PresetLoadout(typeSDesuWa)
	return presetLoadouts[typeSDesuWa] or presetLoadouts["All-Rounder"]
end

function module:VerifyItem(plr, item, wType)
	
end

function module:CreateHitbox(plr, tool, attack, weldPart, hitNum, variant)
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
	
	local item = items[tool]
	if item == nil or item["Attacks"][attack] == nil then
		return nil -- Invalid attack
	end
	if item.Attacks[attack].Hits then -- Hit validation
		if variant and item.Attacks[attack].Hits[variant] then
			if hitNum > item.Attacks[attack].Hits[variant] then
				-- Invalid hit number on this variant
				return nil
			end
		elseif hitNum > item.Attacks[attack].Hits then
			-- Invalid hit number
			return nil
		end
	end
	
	local statList = table.clone(item["Stats"])
	local aStats = item["Attacks"][attack]["Stats"]
	if variant then -- Attack variant
		aStats = aStats[variant] or item["Attacks"][attack]["Stats"]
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
	if item["Attacks"][attack].HitObjects then -- The hit object is different
		if variant and item["Attacks"][attack].HitObjects[variant] and item["Attacks"][attack].HitObjects[variant][hitNum] then
			hitObject = item["Attacks"][attack].HitObjects[variant][hitNum]
		elseif item["Attacks"][attack].HitObjects[hitNum] then
			hitObject = item["Attacks"][attack].HitObjects[hitNum]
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
	
	if variant and item["Attacks"][attack]["Effects"][variant] then
		if item["Attacks"][attack]["Effects"][variant] and item["Attacks"][attack]["Effects"][variant][hitNum] then -- Set effects
			hitbox.SetEffects:Fire(item["Attacks"][attack]["Effects"][variant][hitNum])
		elseif item["Attacks"][attack]["Effects"] and item["Attacks"][attack]["Effects"][hitNum] then -- Set effects
			hitbox.SetEffects:Fire(item["Attacks"][attack]["Effects"][hitNum])
		end
	else
		if item["Attacks"][attack]["Effects"] and item["Attacks"][attack]["Effects"][hitNum] then -- Set effects
			hitbox.SetEffects:Fire(item["Attacks"][attack]["Effects"][hitNum])
		end
	end
	
	if plr ~= char then -- Requester is a player
		hitbox:SetAttribute("Origin", origin)
		hitbox:AddTag("ClientHitbox") -- The owner's client links itself
	end
	return hitbox
end

function module:InitBullet(plr, tool, attack, hitbox, hitNum, variant)
	if plr == nil then
		return nil -- No player to check for
	end
	if type(hitNum) ~= "number" then
		hitNum = 1 -- Default to 1st hit
	end
	
	hitbox.Owner.Value = plr

	local item = items[tool]
	if item == nil or item["Attacks"][attack] == nil then
		return nil -- Invalid attack
	end
	if item.Attacks[attack].HitObjects then -- Hit object validation
		if variant and item.Attacks[attack].HitObjects[variant] then
			if item.Attacks[attack].HitObjects[variant][hitNum] ~= "Bullet" then
				-- Not a bullet
				return nil
			end
		elseif item.Attacks[attack].HitObjects[hitNum] ~= "Bullet" then
			-- Not a bullet
			return nil
		end
	end
	if item.Attacks[attack].Hits then -- Hit validation
		if variant and item.Attacks[attack].Hits[variant] then
			if hitNum > item.Attacks[attack].Hits[variant] then
				-- Invalid hit number on this variant
				return nil
			end
		elseif hitNum > item.Attacks[attack].Hits then
			-- Invalid hit number
			return nil
		end
	end

	local statList = table.clone(item["Stats"])
	local aStats = item["Attacks"][attack]["Stats"]
	if variant then -- Attack variant
		aStats = aStats[variant] or item["Attacks"][attack]["Stats"]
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

	if variant and item["Attacks"][attack]["Effects"][variant] then
		if item["Attacks"][attack]["Effects"][variant] and item["Attacks"][attack]["Effects"][variant][hitNum] then -- Set effects
			hitbox.SetEffects:Fire(item["Attacks"][attack]["Effects"][variant][hitNum])
		elseif item["Attacks"][attack]["Effects"] and item["Attacks"][attack]["Effects"][hitNum] then -- Set effects
			hitbox.SetEffects:Fire(item["Attacks"][attack]["Effects"][hitNum])
		end
	else
		if item["Attacks"][attack]["Effects"] and item["Attacks"][attack]["Effects"][hitNum] then -- Set effects
			hitbox.SetEffects:Fire(item["Attacks"][attack]["Effects"][hitNum])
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