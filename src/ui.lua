-- Text helpers shared by the screens.
local gfx <const> = playdate.graphics
local CENTER_X <const> = SCREEN_WIDTH // 2

local headingFont = gfx.font.new("fonts/Nontendo-Bold-2x")

UI = {}

function UI.drawHeading(text)
    headingFont:drawTextAligned(text, CENTER_X, 18, kTextAlignment.center)
end

function UI.headingWidth(text)
    return headingFont:getTextWidth(text)
end

function UI.drawCentered(text, y)
    gfx.drawTextAligned(text, CENTER_X, y, kTextAlignment.center)
end

function UI.drawRightAligned(text, right, y)
    gfx.drawTextAligned(text, right, y, kTextAlignment.right)
end

function UI.bold(text)
    return "*" .. text .. "*"
end

function UI.formatTime(ms)
    local seconds = ms // 1000
    return string.format("%d:%02d", seconds // 60, seconds % 60)
end

function UI.formatBestTime(level)
    local best = Save.bestTime(level)
    return best and UI.formatTime(best) or "--"
end
