-- The screen where a board is played. game_view.lua draws it.
local pressed <const> = Input.pressed

local MESSAGE_TIME <const> = 2500       -- times are in ms
local GAME_OVER_PAUSE <const> = 600     -- before a finished game accepts buttons
local CRANK_REST_TIME <const> = 400     -- without cranking, counts as letting go
-- Long frames while generating, since every frame also spends time drawing. Only
-- the last tests of each frame are shown, or most of the board would turn gray.
local GENERATION_TIME_PER_FRAME <const> = 60
local SHOWN_GENERATION_TIME <const> = 20
local TURNS_TO_PING <const> = 1
local TURNS_TO_REFUSE <const> = 0.25    -- cranked this far with no pings to spend

Game = {
    phase = nil, -- "playing", "generating", "pinging", "exploding" or "over"
    level = nil,
    board = nil,
    cursorX = nil, cursorY = nil,
    elapsed = 0,
    isNewBest = false,
    message = nil,
    crankTurns = 0,
    isBeingTested = {}, -- by cell, only while generating
    isHighlighted = {}, -- by cell, while A is held on a number that lacks flags
    ping = nil,  -- only while pinging
    blast = nil, -- only while exploding
}

local messageEndsAt, gameOverAt
local generation -- coroutine that places the mines
local generationResumedAt
local lastCrankedAt, isCrankReady = 0, true

function Game.start()
    local level = Save.selectedLevel()
    Game.level = level
    Game.board = Board.new(level.w, level.h, level.mines)
    Game.cursorX, Game.cursorY = (level.w + 1) // 2, (level.h + 1) // 2
    Game.elapsed, Game.isNewBest = 0, false
    Game.message, Game.crankTurns = nil, 0
    Game.ping, Game.blast = nil, nil
    Game.isBeingTested, Game.isHighlighted = {}, {}
    Game.phase = "playing"
    GameView.centerBoard()
    App.show(Game)
end

function Game.pingsLeft()
    return Game.board:pingsLeft(Game.level.cellsPerPing)
end

function Game.isDecided()
    return Game.phase == "exploding" or Game.phase == "over"
end

local function cursorCell()
    return Game.board:index(Game.cursorX, Game.cursorY)
end

local function showMessage(text)
    Game.message, messageEndsAt = text, App.now + MESSAGE_TIME
    App.redraw()
end

local function expireMessage()
    if Game.message and App.now >= messageEndsAt then
        Game.message = nil
        App.redraw()
    end
end

local function clearHighlight()
    if not next(Game.isHighlighted) then return end
    Game.isHighlighted = {}
    App.redraw()
end

local function advanceClock()
    if not Game.board.generated then return end
    local secondsBefore = Game.elapsed // 1000
    Game.elapsed = Game.elapsed + App.frameTime
    if Game.elapsed // 1000 ~= secondsBefore then App.redraw() end
end

-- Digging -------------------------------------------------------------------

local function endGame()
    Game.phase, gameOverAt = "over", App.now
end

local function win()
    Sound.win()
    Game.isNewBest = Save.recordTime(Game.level, Game.elapsed)
    endGame()
end

local function explode()
    Sound.explode()
    Game.blast = Blast.new(Game.board)
    Game.phase = "exploding"
end

local function announceEarnedPings(count)
    if count < 1 then return end
    Sound.earn()
    showMessage("+" .. count .. (count == 1 and " ping" or " pings"))
end

local function finishDig(pingsBefore)
    App.redraw()
    if Game.board.result == "won" then
        win()
    elseif Game.board.result == "lost" then
        explode()
    else
        Sound.dig()
        announceEarnedPings(Game.pingsLeft() - pingsBefore)
    end
end

-- The solver only tests cells that it knows are safe. Showing the area around
-- each one, rather than the cell itself, avoids giving the mines away.
local function showBeingTested(cell)
    Game.isBeingTested[cell] = true
    for _, neighbor in ipairs(Game.board.neighbors[cell]) do
        Game.isBeingTested[neighbor] = true
    end
end

local function onGenerationStep(testedCell)
    local timeSpent = playdate.getCurrentTimeMilliseconds() - generationResumedAt
    if testedCell and timeSpent >= GENERATION_TIME_PER_FRAME - SHOWN_GENERATION_TIME then
        showBeingTested(testedCell)
    end
    if timeSpent >= GENERATION_TIME_PER_FRAME then coroutine.yield() end
end

-- Mines are placed only now, so that the first dig is always safe.
local function firstDig(cell)
    local board = Game.board
    if board.state[cell] == Board.FLAG then
        Sound.deny()
        return
    end
    generation = coroutine.create(function()
        board:generate(cell, onGenerationStep)
        board:reveal(cell)
    end)
    Game.phase = "generating"
    App.redraw()
end

-- Shows which tiles an open number still covers. Returns false if there are none.
local function highlightHiddenNeighbors(cell)
    local board = Game.board
    if board.state[cell] ~= Board.OPEN then return false end
    local hiddenCells = board:hiddenNeighbors(cell)
    if #hiddenCells == 0 then return false end
    for _, hiddenCell in ipairs(hiddenCells) do Game.isHighlighted[hiddenCell] = true end
    App.redraw()
    return true
end

local function dig()
    local board, cell = Game.board, cursorCell()
    if not board.generated then
        firstDig(cell)
        return
    end
    local pingsBefore = Game.pingsLeft()
    if board:reveal(cell) or board:chord(cell) then
        finishDig(pingsBefore)
    elseif not highlightHiddenNeighbors(cell) then
        Sound.deny()
    end
end

local function toggleFlag()
    if Game.board:toggleFlag(cursorCell()) then
        Sound.flag()
        App.redraw()
    else
        Sound.deny()
    end
end

-- Pinging -------------------------------------------------------------------

-- Until the crank rests, leftover spin must not count toward another ping.
local function resetCrank()
    Game.crankTurns, isCrankReady = 0, false
end

local function startPing()
    Game.ping = Ping.new(Game.board:ping(cursorCell()))
    Game.phase = "pinging"
    Game.message = nil
    clearHighlight()
    Sound.sweep()
    resetCrank()
end

local function refusePing()
    local board, cellsPerPing = Game.board, Game.level.cellsPerPing
    local cellsNeeded = cellsPerPing - board.openedCount % cellsPerPing
    local safeCellsLeft = board.cellCount - board.mines - board.openedCount
    Sound.deny()
    -- Opening the last safe cell wins, so a ping earned then can't be used.
    showMessage(cellsNeeded < safeCellsLeft and "Next ping in " .. cellsNeeded or "No more pings")
    resetCrank()
end

-- A full turn fires a ping. Cranking back or stopping early cancels it.
local function updateCrank()
    if math.abs(App.crankDegrees) >= 2 then lastCrankedAt = App.now end
    local isResting = App.now - lastCrankedAt >= CRANK_REST_TIME
    if not isCrankReady then
        isCrankReady = isResting
        return
    end

    local turnsBefore = Game.crankTurns
    Game.crankTurns = math.max(0, turnsBefore + App.crankDegrees / 360)
    local hasPing = Game.pingsLeft() > 0
    if hasPing and Game.crankTurns >= TURNS_TO_PING then
        startPing()
    elseif not hasPing and Game.crankTurns > TURNS_TO_REFUSE then
        refusePing()
    elseif isResting then
        Game.crankTurns = 0
    end
    if Game.crankTurns ~= turnsBefore then App.redraw() end
end

local function cancelCrank()
    Game.crankTurns = 0
    App.redraw()
end

-- Phases --------------------------------------------------------------------

local function moveCursor(dx, dy)
    Game.cursorX = math.max(1, math.min(Game.level.w, Game.cursorX + dx))
    Game.cursorY = math.max(1, math.min(Game.level.h, Game.cursorY + dy))
    clearHighlight()
    cancelCrank()
end

local function updatePlaying()
    advanceClock()
    expireMessage()
    if not playdate.buttonIsPressed(playdate.kButtonA) then clearHighlight() end
    updateCrank()
    if Game.phase ~= "playing" then return end
    Input.readSteps(moveCursor)
    if pressed(playdate.kButtonA) then
        cancelCrank()
        dig()
    elseif pressed(playdate.kButtonB) then
        cancelCrank()
        toggleFlag()
    end
end

local function updateGenerating()
    App.redraw()
    Game.isBeingTested = {}
    generationResumedAt = playdate.getCurrentTimeMilliseconds()
    local ok, err = coroutine.resume(generation)
    if not ok then error(err) end
    if coroutine.status(generation) == "dead" then
        Game.isBeingTested = {}
        Game.phase = "playing"
        finishDig(0)
    end
end

local function updatePinging()
    advanceClock()
    App.redraw()
    Game.ping:update()
    if Game.ping:isFinished() then
        Game.ping = nil
        Game.phase = "playing"
    end
end

local function updateExploding()
    App.redraw()
    Game.blast:update()
    if Game.blast:isFinished() then
        Game.blast = nil
        Sound.lose()
        endGame()
    end
end

local function updateOver()
    if App.now - gameOverAt < GAME_OVER_PAUSE then return end
    if pressed(playdate.kButtonA) then
        Game.start()
    elseif pressed(playdate.kButtonB) then
        App.show(TitleScreen)
    end
end

local updatePhase = {
    playing = updatePlaying,
    generating = updateGenerating,
    pinging = updatePinging,
    exploding = updateExploding,
    over = updateOver,
}

function Game.update()
    updatePhase[Game.phase]()
end

function Game.draw()
    GameView.draw()
end
