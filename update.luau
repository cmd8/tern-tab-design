--!strict
local SOURCE = "github.com/cmd8/tern-tab-design"
local MANIFEST = "https://raw.githubusercontent.com/cmd8/tern-tab-design/main/plugin.toml"
local DAY = 86400
local TIMEOUT = 120

-- Only copies installed from this repository may replace themselves.
-- A linked checkout can also be a submodule, where .git is a file.
local function managedCopy(): boolean
	if tern.fs.exists(".git") or not tern.fs.exists(".tern-origin.json") then return false end
	local origin = tern.json.decode(tern.fs.read(".tern-origin.json", 16384))
	if type(origin) ~= "table" or type(origin.url) ~= "string" or origin.path then return false end
	local url = origin.url:lower():gsub("/$", ""):gsub("%.git$", "")
	return url == "https://" .. SOURCE or url == "git@github.com:cmd8/tern-tab-design"
		or url == "ssh://git@" .. SOURCE
end

local function version(text: string): string?
	return ("\n" .. text):match('\n%s*version%s*=%s*"(%d+%.%d+%.%d+)"')
end

local function newer(latest: string, current: string): boolean
	local have = current:gmatch("%d+")
	for part in latest:gmatch("%d+") do
		local a, b = tonumber(part), tonumber(have())
		if a ~= b then return assert(a) > assert(b) end
	end
	return false
end

local function executable(): string
	local exe = tern.getenv("TERN_EXE")
	if exe and exe ~= "" then return exe end
	if tern.runtime.os == "macos" then
		local app = "/Applications/Tern.app/Contents/MacOS/tern"
		if tern.fs.exists(app) then return app end
	end
	return "tern"
end

-- Reload can retire this VM before the installer returns. Confirm success
-- from the loaded manifest, and share the in-flight marker across windows.
local function installing(cx: WindowCx, current: string): boolean
	local job = tern.kv.get("update/job")
	if not job then return false end
	if newer(current, job.from) then
		tern.kv.set("update/job", nil)
		cx:toast("success", "Tab Design updated to " .. current)
	elseif os.time() - job.at < TIMEOUT then
		return true
	else
		tern.kv.set("update/job", nil)
	end
	return false
end

local function install(cx: WindowCx, current: string, latest: string)
	if installing(cx, current) then
		cx:toast("info", "Tab Design is already updating")
		return
	end
	tern.kv.set("update/job", {from = current, at = os.time()})
	cx:toast("info", "Updating Tab Design to " .. latest .. "…")
	local ok, err = pcall(function()
		tern.process.run({executable(), "plugin", "install", SOURCE, "--force"},
			{timeout_ms = TIMEOUT * 1000, cwd = tern.plugin.data}, function(result, window)
				if not window then return end
				if result.status ~= 0 then
					tern.kv.set("update/job", nil)
					local reason = if result.timed_out then "The installer timed out." else result.stderr:sub(1, 220)
					window:toast("error", "Couldn’t update Tab Design", reason)
				end
			end)
	end)
	if not ok then
		tern.kv.set("update/job", nil)
		cx:toast("error", "Couldn’t start the Tab Design update", tostring(err))
	end
end

local function register()
	local ok, managed = pcall(managedCopy)
	local enabled = ok and managed and tern.runtime.os ~= "ios"
	local current = version(tern.fs.read("plugin.toml"))
	local checking, requested = false, false

	local function check(cx: WindowCx, manual: boolean)
		if not current then
			if manual then cx:toast("error", "Couldn’t read the Tab Design version") end
			return
		end
		if installing(cx, current) then
			if manual then cx:toast("info", "Tab Design is already updating") end
			return
		end
		if manual then
			requested = true
			cx:toast("info", "Checking for Tab Design updates…")
		end
		if checking then return end
		checking = true
		tern.kv.set("update/checked", os.time())
		local function finish(window: WindowCx?, latest: string?)
			local apply = requested
			checking, requested = false, false
			if not window then return end
			if not latest then
				if apply then window:toast("error", "Couldn’t check for Tab Design updates", "Try again later.") end
			elseif not newer(latest, current) then
				if apply then window:toast("success", "Tab Design " .. current .. " is up to date") end
			elseif apply then
				install(window, current, latest)
			elseif tern.kv.get("update/notified") ~= latest then
				tern.kv.set("update/notified", latest)
				window:toast("info", "Tab Design " .. latest .. " is available", "Run “Tab Design: update plugin” in the command palette.")
			end
		end
		local started = pcall(function()
			tern.fetch(MANIFEST, {timeout_ms = 15000}, function(result, window)
				finish(window, if result.status == 200 then version(result.body) else nil)
			end)
		end)
		if not started then finish(cx, nil) end
	end

	tern.command({
		id = "update",
		title = "Tab Design: update plugin",
		description = "Check for a newer version of Tab Design and install it",
		run = function(cx)
			if enabled then
				check(cx, true)
			elseif tern.fs.exists(".git") then
				cx:toast("info", "Tab Design is linked", "Update the checkout with Git.")
			else
				cx:toast("info", "Update Tab Design manually", "Only desktop copies installed from " .. SOURCE .. " can update here.")
			end
		end,
	})

	if not enabled or not current then return end
	local function daily(cx: WindowCx?)
		if not cx then return end
		local remaining = (tern.kv.get("update/checked") or 0) + DAY - os.time()
		if remaining <= 0 or remaining > DAY then
			check(cx, false)
			remaining = DAY
		end
		tern.timer(remaining * 1000, daily)
	end
	tern.timer(0, function(cx)
		if cx then installing(cx, current) end
		tern.timer(15000, daily)
	end)
end

return register
