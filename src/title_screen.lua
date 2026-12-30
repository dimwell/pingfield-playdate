local gfx <const> = playdate.graphics
local pressed <const> = Input.pressed

-- Menu items: the levels, then Custom, then How to Play and Credits, which
-- share the bottom row.
local HOW_TO_PLAY <const> = CUSTOM_LEVEL_INDEX + 1
local CREDITS <const> = CUSTOM_LEVEL_INDEX + 2
local ROW_COUNT <const> = HOW_TO_PLAY

local ROWS_TOP <const>, ROW_HEIGHT <const> = 72, 22

TitleScreen = {}

local selected = Save.data.level

local function selectionAfterDPad()
    local currentRow = math.min(selected, ROW_COUNT)
    if pressed(playdate.kButtonDown) then return currentRow % ROW_COUNT + 1 end
    if pressed(playdate.kButtonUp) then return (currentRow - 2) % ROW_COUNT + 1 end
    if currentRow == ROW_COUNT then
        if pressed(playdate.kButtonRight) then return CREDITS end
        if pressed(playdate.kButtonLeft) then return HOW_TO_PLAY end
    end
    return selected
end

local function toggleMusic()
    Save.data.music = not Save.data.music
    Save.write()
    Sound.flag()
    App.redraw()
end

local function openSelected()
    if selected == HOW_TO_PLAY then
        InfoScreen.open(HelpPages)
    elseif selected == CREDITS then
        InfoScreen.open(CreditPages)
    elseif selected == CUSTOM_LEVEL_INDEX then
        Save.data.level = selected
        App.show(CustomScreen)
    else
        Save.data.level = selected
        Save.write()
        Game.start()
    end
end

function TitleScreen.update()
    local newSelection = selectionAfterDPad()
    if newSelection ~= selected then
        selected = newSelection
        Sound.flag()
        App.redraw()
    end
    if pressed(playdate.kButtonB) then
        toggleMusic()
    elseif pressed(playdate.kButtonA) then
        openSelected()
    end
end

local function drawLogo()
    local title = "PINGFIELD"
    local center = SCREEN_WIDTH // 2
    local halfWidth = UI.headingWidth(title) // 2
    UI.drawHeading(title)
    Art.mineIcon:draw(center - halfWidth - 26, 22)
    Art.mineIcon:draw(center + halfWidth + 10, 22)
end

local function drawLevelRow(index)
    local level = Save.levelAt(index)
    local y = ROWS_TOP + (index - 1) * ROW_HEIGHT
    if index == selected then gfx.drawRoundRect(60, y - 2, 280, 23, 4) end
    gfx.drawText(UI.bold(level.name), 74, y)
    gfx.drawText(level.w .. "x" .. level.h .. ", " .. level.mines .. " mines", 146, y)
    UI.drawRightAligned(UI.formatBestTime(level), 328, y)
end

local function drawBottomRow()
    local y = ROWS_TOP + ROW_COUNT * ROW_HEIGHT -- leaves a gap below the levels
    gfx.drawTextAligned(UI.bold("How to Play"), 129, y, kTextAlignment.center)
    gfx.drawTextAligned(UI.bold("Credits"), 271, y, kTextAlignment.center)
    if selected == HOW_TO_PLAY then gfx.drawRoundRect(60, y - 2, 138, 23, 4) end
    if selected == CREDITS then gfx.drawRoundRect(202, y - 2, 138, 23, 4) end
end

local function drawButtonHints()
    local action = "Start"
    if selected == CUSTOM_LEVEL_INDEX then
        action = "Set up"
    elseif selected > CUSTOM_LEVEL_INDEX then
        action = "Read"
    end
    local music = Save.data.music and "on" or "off"
    UI.drawCentered("Ⓐ " .. action .. "   Ⓑ Music: " .. music, 214)
end

function TitleScreen.draw()
    drawLogo()
    for index = 1, CUSTOM_LEVEL_INDEX do drawLevelRow(index) end
    drawBottomRow()
    drawButtonHints()
end
