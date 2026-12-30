-- A ping sends one wave over the 3x3 cells around the cursor. The mines there
-- show up one at a time, each with an echo, until the ping ends.
local DURATION <const> = 2000 -- times are in ms
local WAVE_TIME <const> = 1000
local FIRST_ECHO_DELAY <const> = 150
local ECHO_WINDOW <const> = 500 -- all the echoes fit in this time
local MAX_ECHO_GAP <const> = 250

Ping = { RADIUS = 1 }
Ping.__index = Ping

-- `mineCells` is the list that Board:ping returns.
function Ping.new(mineCells)
    return setmetatable({
        age = 0, -- counts only frames in play, so pausing holds the ping
        mineCells = mineCells,
        echoGap = math.min(MAX_ECHO_GAP, ECHO_WINDOW / math.max(1, #mineCells)),
        minesFound = 0,
        isMineShown = {}, -- by cell
    }, Ping)
end

function Ping:isFinished()
    return self.age >= DURATION
end

-- From 0 to 1 while the wave spreads, then higher until the ping ends.
function Ping:waveProgress()
    return self.age / WAVE_TIME
end

function Ping:isNextEchoDue()
    return self.minesFound < #self.mineCells
        and self.age >= FIRST_ECHO_DELAY + self.minesFound * self.echoGap
end

function Ping:update()
    self.age = self.age + App.frameTime
    while self:isNextEchoDue() do
        self.minesFound = self.minesFound + 1
        self.isMineShown[self.mineCells[self.minesFound]] = true
        Sound.sonar()
    end
end
