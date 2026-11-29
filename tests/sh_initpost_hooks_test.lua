-- Tests of the InitPostEntity hooks of GryMod, GLuaTest format, runs in the server AND in the client realm. The engine runs InitPostEntity with hook.Call: a hook that RETURNS a value (even false)
-- stops the chain, and every hook registered after it never runs, GryMod's own and those of every other addon. Found by an agent of GrySoldiers: the hooks of ZBase and DrGBase returned false when
-- those bases are not installed, so on a normal game the 35 hooks after them were dead. Each case names the change that makes it fail.

-- the hooks that GryMod registered (their function comes from a file of the addon), name -> function
local function grymodHooks()
	local found = {}

	for name, fn in pairs(hook.GetTable().InitPostEntity or {}) do
		if isfunction(fn) then
			local info = debug.getinfo(fn, "S")
			local source = string.lower(tostring(info and info.short_src or ""))

			if string.find(source, "grymod/", 1, true) or string.find(source, "grymod\\", 1, true) then
				found[#found + 1] = {name = tostring(name), fn = fn}
			end
		end
	end

	table.sort(found, function(a, b) return a.name < b.name end)

	return found
end

return {
	groupName = "GryMod: the InitPostEntity hooks return nothing",
	cases = {
		{
			-- fails when a GryMod hook is registered with a function that returns a value: Z.Install / D.Install (ZBase, DrGBase), GryMod.SendReady (client), H.Install / H.InstallPaint (ARC9 HUD)
			-- given directly to hook.Add (the engine stops at the first hook that returns something)
			name = "no GryMod hook of InitPostEntity returns a value (it would stop the hooks after it)",
			func = function()
				local hooks = grymodHooks()
				expect(#hooks > 0).to.beTrue()

				local offenders = {}

				for _, entry in ipairs(hooks) do
					local ok, a = pcall(entry.fn)

					if not ok then
						offenders[#offenders + 1] = entry.name .. " raised: " .. tostring(a)
					elseif a ~= nil then
						offenders[#offenders + 1] = entry.name .. " returned " .. tostring(a)
					end
				end

				expect(table.concat(offenders, "; ")).to.equal("")
			end
		},
		{
			-- fails when a GryMod hook returns a value: the probe, registered after the others, is then reached or not by the luck of the order of the table. Running the real event, as the engine does.
			name = "a hook added after the GryMod ones is reached when the event runs",
			func = function()
				local probe = "GryModInitPostProbe"
				local reached = 0

				hook.Add("InitPostEntity", probe, function()
					reached = reached + 1
				end)

				-- (the engine visits the table in the order of pairs, not of the registration: this case only fails when a returning hook happens to come before the probe, the first case is the sure one)
				local ok, err = pcall(hook.Run, "InitPostEntity")

				hook.Remove("InitPostEntity", probe)
				expect(ok).to.beTrue(err)
				expect(reached).to.equal(1)
			end
		}
	}
}
