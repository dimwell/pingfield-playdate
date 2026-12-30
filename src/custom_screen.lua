local gfx <const> = playdate.graphics
local pressed <const> = Input.pressed

local ROWS_TOP <const>, ROW_HEIGHT <const> = 68, 32

local rows = {
    { setting = "w", label = "Width" },
    { setting = "h", label = "Height" },
    { setting = "mines", label = "Mines" },
}
local selectedRow = 1

CustomScreen = {}

local function selectRow(step)
    selectedRow = (selectedRow - 1 + step) % #rows + 1
    Sound.flag()
end

local function changeSetting(step)
    local settings, setting = Save.data.custom, rows[selectedRow].setting
    local before = settings[setting]
    settings[setting] = before + step
    CustomLevel.clampSettings(settings)
    if settings[setting] == before then Sound.deny() else Sound.dig() end
end

local function onStep(dx, dy)
    if dy ~= 0 then selectRow(dy) else changeSetting(dx) end
    App.redraw()
end

function CustomScreen.update()
    Input.readSteps(onStep)
    if pressed(playdate.kButtonA) then
        Save.write()
        Game.start()
    elseif pressed(playdate.kButtonB) then
        Save.write()
        App.show(TitleScreen)
    end
end

local function settingRange(setting)
    if setting == "w" then return CustomLevel.minW, CustomLevel.maxW end
    if setting == "h" then return CustomLevel.minH, CustomLevel.maxH end
    local settings = Save.data.custom
    return CustomLevel.minMines, CustomLevel.maxMines(settings.w, settings.h)
end

local function drawSelection(y, canDecrease, canIncrease)
    gfx.drawRoundRect(60, y - 5, 280, 28, 4)
    if canDecrease then gfx.fillTriangle(168, y + 9, 175, y + 3, 175, y + 15) end
    if canIncrease then gfx.fillTriangle(232, y + 9, 225, y + 3, 225, y + 15) end
end

local function drawRow(index)
    local row = rows[index]
    local y = ROWS_TOP + (index - 1) * ROW_HEIGHT
    local value = Save.data.custom[row.setting]
    local low, high = settingRange(row.setting)
    gfx.drawText(UI.bold(row.label), 74, y)
    UI.drawCentered(UI.bold(value), y)
    UI.drawRightAligned(low .. " to " .. high, 328, y)
    if index == selectedRow then drawSelection(y, value > low, value < high) end
end

function CustomScreen.draw()
    UI.drawHeading("CUSTOM BOARD")
    for index = 1, #rows do drawRow(index) end
    local level = CustomLevel.fromSettings(Save.data.custom)
    UI.drawCentered("Difficulty: " .. UI.bold(CustomLevel.difficulty(level)), 164)
    UI.drawCentered("Best time: " .. UI.formatBestTime(level), 184)
    UI.drawCentered("Ⓐ Start   Ⓑ Back", 210)
end
