-- Run in an empty temporary home. The worker spawn is an inert fixture.
local root = assert(arg[2])
assert(os.getenv("HOME") == root)
assert(os.getenv("HOLLOWBRIDGE_STEAM_ROOT") == root)
assert(os.getenv("HOLLOWBRIDGE_STATE_DIR") == root .. "/state")

local function write(path, contents)
    local file = assert(io.open(path, "wb"))
    assert(file:write(contents))
    assert(file:close())
end

local vdf = root .. "/steamapps/libraryfolders.vdf"
write(vdf, '"libraryfolders" { "0" { "path" "' .. root .. '" } }')
for appId = 1, 20 do
    write(root .. "/steamapps/appmanifest_" .. appId .. ".acf",
        '"AppState" { "appid" "' .. appId .. '" "StateFlags" "4" "SizeOnDisk" "100" }')
end

HOLLOWBRIDGE_TEST_MODE = true
HOLLOWBRIDGE_TEST_USER = {loggedOn = true}
HOLLOWBRIDGE_TEST_SPAWN = function() return true end
dofile(assert(arg[1]))
local api = HollowBridge.test
HollowBridge.seededManifests = true
local rows = {}
for appId = 1, 20 do
    rows[appId] = {present = 1, recovered = 0, state = "baseline"}
end
HollowBridge.apps.fixture = rows

local open = io.open
local directoryReads, manifestReads = 0, 0
io.open = function(path, ...)
    if path == vdf then directoryReads = directoryReads + 1 end
    if path:match("appmanifest_%d+%.acf$") then manifestReads = manifestReads + 1 end
    return open(path, ...)
end
api.step(true)
assert(directoryReads == 1 and manifestReads == 20)
assert(api.inspectAppManifest(1) == "installed_with_content")
assert(api.inspectAppManifest(21) == "absent")
print("20 manifest reads and 1 libraryfolders.vdf read in one step")

local path = root .. "/state/worker.log"
local limit = 512 * 1024
write(path, string.rep("a", limit))
api.rotateWorkerLog(path)
assert(not open(path .. ".1", "rb"))
local contents = string.rep("b", limit + 1)
write(path, contents)
write(path .. ".1", "previous log")
api.rotateWorkerLog(path)
assert(not open(path, "rb"))
local rotated = assert(open(path .. ".1", "rb"))
assert(rotated:read("*a") == contents)
assert(rotated:close())
print("worker log rotation passed at and above the threshold")
