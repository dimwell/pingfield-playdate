-- Shows How to Play or Credits, then returns to the screen it was opened from.
local gfx <const> = playdate.graphics
local pressed <const> = Input.pressed

local LEFT <const>, INDENTED_LEFT <const> = 60, 100
local LINES_TOP <const>, LINE_HEIGHT <const> = 56, 22

InfoScreen = {}

local pages, pageNumber
local screenBehind

function InfoScreen.open(newPages)
    if App.screen ~= InfoScreen then screenBehind = App.screen end
    pages, pageNumber = newPages, 1
    App.show(InfoScreen)
end

-- The screen in use, ignoring any info pages on top of it.
function InfoScreen.underlyingScreen()
    return App.screen == InfoScreen and screenBehind or App.screen
end

local function turnPage(step)
    if not pages[pageNumber + step] then return end
    pageNumber = pageNumber + step
    Sound.flag()
    App.redraw()
end

function InfoScreen.update()
    if pressed(playdate.kButtonB) then
        App.show(screenBehind)
    elseif pressed(playdate.kButtonRight) or pressed(playdate.kButtonA) then
        turnPage(1)
    elseif pressed(playdate.kButtonLeft) then
        turnPage(-1)
    end
end

local function drawLine(line, y)
    if line.tile then Art.tiles[line.tile]:draw(LEFT, y + 1) end
    if line.label then gfx.drawText(line.label, LEFT, y) end
    local text = line[1]
    if text then
        local isIndented = line.tile or line.label
        gfx.drawText(text, isIndented and INDENTED_LEFT or LEFT, y)
    end
end

function InfoScreen.draw()
    local page = pages[pageNumber]
    UI.drawHeading(page.title)
    for i, line in ipairs(page) do
        drawLine(line, LINES_TOP + (i - 1) * LINE_HEIGHT)
    end
    local footer = "Ⓑ Back"
    if #pages > 1 then
        footer = footer .. "   ✛ Page " .. pageNumber .. " of " .. #pages
    end
    UI.drawCentered(footer, 214)
end
