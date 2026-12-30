local REPEAT_DELAY <const>, REPEAT_INTERVAL <const> = 220, 60 -- ms

Input = { pressed = playdate.buttonJustPressed }

local directions = {
    { button = playdate.kButtonUp, dx = 0, dy = -1 },
    { button = playdate.kButtonDown, dx = 0, dy = 1 },
    { button = playdate.kButtonLeft, dx = -1, dy = 0 },
    { button = playdate.kButtonRight, dx = 1, dy = 0 },
}

-- Calls onStep(dx, dy) for each D-pad press, repeating while held.
function Input.readSteps(onStep)
    for _, direction in ipairs(directions) do
        local wait
        if Input.pressed(direction.button) then
            wait = REPEAT_DELAY
        elseif not playdate.buttonIsPressed(direction.button) then
            direction.repeatAt = nil
        elseif direction.repeatAt and App.now >= direction.repeatAt then
            wait = REPEAT_INTERVAL
        end
        if wait then
            direction.repeatAt = App.now + wait
            onStep(direction.dx, direction.dy)
        end
    end
end
