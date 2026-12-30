-- The player's saved choices and best times. The keys in Save.data are stored
-- on the device, so renaming one loses what players have saved.
CUSTOM_LEVEL_INDEX = #Levels + 1

local data = playdate.datastore.read() or {}
data.best = data.best or {}
if data.music == nil then data.music = true end
if not Levels[data.level] and data.level ~= CUSTOM_LEVEL_INDEX then data.level = 1 end
data.custom = CustomLevel.clampSettings(data.custom or CustomLevel.defaults)

Save = { data = data }

function Save.write()
    playdate.datastore.write(data)
end

function Save.levelAt(index)
    return Levels[index] or CustomLevel.fromSettings(data.custom)
end

function Save.selectedLevel()
    return Save.levelAt(data.level)
end

local function bestTimeKey(level)
    return level.bestTimeKey or level.name
end

function Save.bestTime(level)
    return data.best[bestTimeKey(level)]
end

-- Returns whether the time is a new best.
function Save.recordTime(level, time)
    local best = Save.bestTime(level)
    if best and time >= best then return false end
    data.best[bestTimeKey(level)] = time
    Save.write()
    return true
end
