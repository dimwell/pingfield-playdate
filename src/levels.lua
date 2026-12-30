Levels = {
    { name = "Easy",   w = 9,  h = 9,  mines = 10, cellsPerPing = 20 },
    { name = "Medium", w = 18, h = 10, mines = 28, cellsPerPing = 25 },
    { name = "Hard",   w = 24, h = 13, mines = 58, cellsPerPing = 30 },
}

CustomLevel = {
    minW = 7, maxW = SCREEN_WIDTH // TILE_SIZE,
    minH = 7, maxH = BOARD_AREA_HEIGHT // TILE_SIZE,
    minMines = 3,
    defaults = { w = 12, h = 10, mines = 20 },
}

local function clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

-- 30% mines. Denser boards can still be made solvable, but take much longer.
function CustomLevel.maxMines(w, h)
    return w * h * 3 // 10
end

function CustomLevel.clampSettings(settings)
    settings.w = clamp(settings.w, CustomLevel.minW, CustomLevel.maxW)
    settings.h = clamp(settings.h, CustomLevel.minH, CustomLevel.maxH)
    local maxMines = CustomLevel.maxMines(settings.w, settings.h)
    settings.mines = clamp(settings.mines, CustomLevel.minMines, maxMines)
    return settings
end

-- More mines and denser mines both call for more deductions that compare two
-- numbers. These limits give each fixed level its own name.
function CustomLevel.difficulty(settings)
    local density = settings.mines / (settings.w * settings.h)
    local score = settings.mines * density
    if score < 3 then return "Easy" end
    if score < 8 then return "Medium" end
    if score < 15 then return "Hard" end
    return "Very hard"
end

function CustomLevel.fromSettings(settings)
    local w, h, mines = settings.w, settings.h, settings.mines
    local safeCells = w * h - mines
    return {
        name = "Custom", w = w, h = h, mines = mines,
        cellsPerPing = 16 + safeCells * 11 // 200,
        bestTimeKey = w .. "x" .. h .. "x" .. mines,
    }
end
