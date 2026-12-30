import "CoreLibs/graphics"
import "layout"
import "levels"
import "board"
import "solver"
import "generator"
import "app"
import "save"
import "input"
import "art"
import "sound"
import "music"
import "ui"
import "pages"
import "info_screen"
import "title_screen"
import "custom_screen"
import "ping"
import "blast"
import "game_view"
import "game"

local gfx <const> = playdate.graphics

local function readFrameInputs()
    local now = playdate.getCurrentTimeMilliseconds()
    App.frameTime = now - App.now
    App.now = now
    -- Read on every screen, so that turns made elsewhere don't pile up.
    App.crankDegrees = playdate.getCrankChange()
end

local function updateMusic()
    local isInGame = InfoScreen.underlyingScreen() == Game
    local isPinging = App.screen == Game and Game.phase == "pinging"
    Music.update({
        isPlaying = Save.data.music and not (isInGame and Game.isDecided()),
        isMuted = isPinging, -- so that the echoes stand out
        isLow = isInGame,
    })
end

local function drawIfNeeded()
    if not App.needsRedraw then return end
    App.needsRedraw = false
    gfx.clear(gfx.kColorWhite)
    gfx.setColor(gfx.kColorBlack)
    App.screen.draw()
end

function playdate.update()
    readFrameInputs()
    App.screen.update()
    updateMusic()
    drawIfNeeded()
end

-- Time spent in the system menu or with the screen locked doesn't count.
local function skipElapsedTime()
    App.now = playdate.getCurrentTimeMilliseconds()
end
playdate.gameWillResume = skipElapsedTime
playdate.deviceDidUnlock = skipElapsedTime

local function restart()
    local screen = InfoScreen.underlyingScreen()
    if screen == Game then Game.start() else App.show(screen) end
end

local menu = playdate.getSystemMenu()
menu:addMenuItem("restart", restart)
menu:addMenuItem("change level", function() App.show(TitleScreen) end)
menu:addMenuItem("how to play", function() InfoScreen.open(HelpPages) end)

playdate.display.setRefreshRate(30)
math.randomseed(playdate.getSecondsSinceEpoch())
App.show(TitleScreen)
