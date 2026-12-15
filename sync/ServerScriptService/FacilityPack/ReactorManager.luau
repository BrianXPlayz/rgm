local module = {}

-- Services
const sStorage = game:GetService("ServerStorage")
const rStorage = game:GetService("ReplicatedStorage")
const events = rStorage:WaitForChild("Events")
const CollectionService = game:GetService("CollectionService")

-- Logic
local laserStats = {}

-- Main
function toggleLaser(laser, power)
	laser.Beam.Transparency = (100 - power)/100
	laser.Beam.Smoke.Rate = power * 0.4
end
function toggleCore(core, state)
	-- turn on or off
	core.Inner.Transparency = state and 0 or 1
	core.Shield.Transparency = state and 0 or 1
	core.Inner.PointLight.Enabled = state
	
	if state == true then
		core.Inner.CoreHum:Play()
		core.Inner.Ignition:Play()
	else
		core.Inner.CoreHum:Stop()
		for i, v in core:GetDescendants() do
			if v:IsA("ParticleEmitter") then
				v.Enabled = false
			end
			if v:IsA("Sound") then
				v:Stop()
			end
		end
	end
end

-- Functionality
function module.Initiate(facility)
	local retState = {}
	
	local core = facility:WaitForChild("ReactorCore")
	local lasers = facility:WaitForChild("Lasers")
	
	function retState.ToggleCore(state)
		toggleCore(core, state)
		for i, v in ipairs(lasers:GetChildren()) do
			toggleLaser(v, state and 100 or 0)
		end
	end
	function retState.ToggleLaser(laser, value)
		if laser.Parent ~= lasers then
			return
		end
		
		toggleLaser(laser, value or 0)
	end
	function retState.Explode()
		core.Inner.Explosion:Play()
		core.Inner.FinalExplosion:Play()
		core.Inner.Scream:Play()
	end
	
	function retState.Reset()
		toggleCore(core, false)
		for i, v in ipairs(lasers:GetChildren()) do
			toggleLaser(v, 0)
		end
	end
	
	return retState
end

return module