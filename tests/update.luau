-- The test runner wraps update.luau in updater(tern) to isolate its effects.
local source = "github.com/cmd8/tern-tab-design"
local files = {[".tern-origin.json"] = tern.json.encode({url = "https://" .. source})}
local kv, timers, messages = {}, {}, {}
local fetches, runs = 0, 0
local command, reply, complete
local cx = {toast = function(_, _, title) table.insert(messages, title) end}
local api = {
	runtime = {os = "macos"}, plugin = {data = "/data"}, json = tern.json,
	getenv = function() return nil end,
	fs = {
		exists = function(path) return files[path] ~= nil end,
		read = function(path) return assert(files[path]) end,
	},
	kv = {get = function(key) return kv[key] end, set = function(key, value) kv[key] = value end},
	timer = function(ms, fn) timers[ms] = fn end,
	command = function(spec) assert(spec.title == "Tab Design: update plugin"); command = spec.run end,
	fetch = function(_, _, done) fetches += 1; reply = done end,
	process = {run = function(argv, _, done)
		assert(table.concat(argv, " ") == "tern plugin install " .. source .. " --force")
		runs += 1
		complete = done
	end},
}
local function loadCopy(v)
	timers, messages = {}, {}
	files["plugin.toml"] = 'version = "' .. v .. '"'
	updater(api)()
	if timers[0] then timers[0](cx) end
end
local function offer(v)
	reply({status = 200, body = 'version = "' .. v .. '"'}, cx)
end

files[".git"] = "gitdir: submodule"
loadCopy("2.1.9")
command(cx)
assert(not next(timers) and fetches == 0 and runs == 0)
files[".git"] = nil
local origin = files[".tern-origin.json"]
files[".tern-origin.json"] = '{"url":"https://github.com/example/fork"}'
loadCopy("2.1.9")
command(cx)
assert(not next(timers) and fetches == 0 and runs == 0)
files[".tern-origin.json"] = origin

loadCopy("2.1.9")
timers[15000](cx)
offer("2.1.10")
assert(messages[1] == "Tab Design 2.1.10 is available" and runs == 0)
loadCopy("2.1.9")
timers[15000](cx)
assert(fetches == 1)
kv["update/checked"] = nil
loadCopy("2.1.9")
timers[15000](cx)
offer("2.1.10")
assert(#messages == 0 and runs == 0)

command(cx)
reply({status = 503}, cx)
assert(messages[#messages] == "Couldn’t check for Tab Design updates")
for _, v in ipairs({"2.1.9", "2.0.90"}) do
	command(cx)
	offer(v)
	assert(messages[#messages] == "Tab Design 2.1.9 is up to date" and runs == 0)
end
command(cx)
command(cx)
offer("2.1.10")
command(cx)
assert(runs == 1 and messages[#messages] == "Tab Design is already updating")
complete({status = 1, stderr = "offline"}, cx)
assert(messages[#messages] == "Couldn’t update Tab Design")
command(cx)
offer("2.1.10")
assert(runs == 2)
loadCopy("2.1.10")
assert(messages[1] == "Tab Design updated to 2.1.10")
loadCopy("2.1.10")
assert(#messages == 0)

-- The scenario runs this command only if all module assertions passed.
tern.command({id = "passed", title = "Updater tests passed", run = function() end})
