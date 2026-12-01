--[[
NFAQ:
Q: Why?
A: Because less code running, technically, 1 script instead of 7
Q: Why no ChildAdded connect?
A: The server already sees all modules inside because replication is a thing only for the client
(and because this script only compiles and runs after it has been parented to the character already)
]]

const runModules = {} do
	for _, module: ModuleScript? in script:GetChildren() do
		if module:IsA('ModuleScript') then
			table.insert(runModules, require(module))
		end
	end
end

for _, moduleEnv in runModules do
	if type(moduleEnv) == 'function' then
		task.defer(moduleEnv)
	end
end