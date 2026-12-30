-- What every screen shares. A screen is a table with update() and draw().
App = {
    screen = nil,
    now = playdate.getCurrentTimeMilliseconds(),
    frameTime = 0,    -- ms since the previous frame
    crankDegrees = 0, -- turned since the previous frame
    needsRedraw = true,
}

function App.show(screen)
    App.screen = screen
    App.needsRedraw = true
end

function App.redraw()
    App.needsRedraw = true
end
