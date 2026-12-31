local gfx <const> = playdate.graphics

local QUARTER_GRAY <const> = { 0x77, 0xDD, 0x77, 0xDD, 0x77, 0xDD, 0x77, 0xDD }
local RIPPLE_PIXEL_SIZE <const> = 4

GameView = {}

local boardLeft, boardTop

function GameView.centerBoard()
    local level = Game.level
    boardLeft = (SCREEN_WIDTH - level.w * TILE_SIZE) // 2
    boardTop = HEADER_HEIGHT + (BOARD_AREA_HEIGHT - level.h * TILE_SIZE) // 2
end

local function cellTopLeft(x, y)
    return boardLeft + (x - 1) * TILE_SIZE, boardTop + (y - 1) * TILE_SIZE
end

-- Header --------------------------------------------------------------------

local function headerText()
    if Game.phase == "generating" then return "Initializing ..." end
    if Game.phase == "exploding" then return "*Boom!*" end
    if Game.phase == "over" then
        local outcome = "*Boom!*"
        if Game.board.result == "won" then
            outcome = Game.isNewBest and "*New best!*" or "*Cleared!*"
        end
        return outcome .. "  Ⓐ Again  Ⓑ Menu"
    end
    return Game.message or Game.level.name
end

local function drawHeader()
    local board = Game.board
    Art.mineIcon:draw(6, 4)
    gfx.drawText(tostring(board.mines - board.flagCount), 26, 3)
    if not board.result then
        Art.pingIcon:draw(54, 4)
        gfx.drawText(tostring(Game.pingsLeft()), 74, 3)
    end
    UI.drawCentered(headerText(), 3)
    UI.drawRightAligned(UI.formatTime(Game.elapsed), 394, 3)
end

-- Tiles ---------------------------------------------------------------------

local function tileInPlay(cell)
    local board, tiles = Game.board, Art.tiles
    local state = board.state[cell]
    if Game.ping and Game.ping.isMineShown[cell] then return tiles.pingedMine end
    if state == Board.FLAG then return tiles.flag end
    if state == Board.HIDDEN then
        local isGray = Game.isBeingTested[cell] or Game.isHighlighted[cell]
        return isGray and tiles.gray or tiles.hidden
    end
    return tiles[board.adjacentMines[cell]]
end

local function tileAfterLoss(cell)
    local board, tiles = Game.board, Art.tiles
    local state, isMine = board.state[cell], board.isMine[cell]
    if cell == board.explodedCell then
        local isLight = Game.blast and Game.blast:isFlashLight()
        return isLight and tiles.explodedLight or tiles.exploded
    end
    if state == Board.FLAG then return isMine and tiles.foundMine or tiles.wrongFlag end
    if isMine then return tiles.mine end
    return tileInPlay(cell)
end

local function drawTiles()
    local board, blast = Game.board, Game.blast
    local isLost = board.result == "lost"
    for y = 1, board.h do
        for x = 1, board.w do
            local cell = board:index(x, y)
            local isUncovered = isLost and (not blast or blast:hasReached(x, y))
            local tile = isUncovered and tileAfterLoss(cell) or tileInPlay(cell)
            tile:draw(cellTopLeft(x, y))
        end
    end
end

-- Outlines and effects ------------------------------------------------------

-- Black, white, black rings stay visible on both dark and light cells.
local function drawOutline(x, y, w, h)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(x - 2, y - 2, w + 5, h + 5)
    gfx.setColor(gfx.kColorWhite)
    gfx.drawRect(x - 1, y - 1, w + 3, h + 3)
    gfx.drawRect(x, y, w + 1, h + 1)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(x + 1, y + 1, w - 1, h - 1)
end

local function drawCellOutline(cellX, cellY)
    local x, y = cellTopLeft(cellX, cellY)
    drawOutline(x, y, TILE_SIZE, TILE_SIZE)
end

local function cellsToPixels(cells)
    return math.floor(cells * TILE_SIZE + 0.5)
end

-- The pixel rectangle within `radius` cells of the cursor, trimmed to the
-- board. A fractional radius lets the outline grow as the crank turns.
local function areaAroundCursor(radius)
    local left = math.max(1, Game.cursorX - radius)
    local top = math.max(1, Game.cursorY - radius)
    local right = math.min(Game.level.w, Game.cursorX + radius)
    local bottom = math.min(Game.level.h, Game.cursorY + radius)
    return boardLeft + cellsToPixels(left - 1), boardTop + cellsToPixels(top - 1),
        cellsToPixels(right - left + 1), cellsToPixels(bottom - top + 1)
end

local function drawPingWave()
    local cursorLeft, cursorTop = cellTopLeft(Game.cursorX, Game.cursorY)
    local centerX, centerY = cursorLeft + TILE_SIZE // 2, cursorTop + TILE_SIZE // 2
    local maxRadius = (Ping.RADIUS + 0.5) * TILE_SIZE * 1.45 -- just past the area's corners
    local progress = Game.ping:waveProgress() * 1.5 -- lets the trailing circles finish too

    gfx.setColor(gfx.kColorXOR)
    gfx.setLineWidth(3)
    for circle = 0, 2 do
        local radius = (progress - circle * 0.16) * maxRadius
        if radius > 1 and radius < maxRadius then
            gfx.drawCircleAtPoint(centerX, centerY, radius)
        end
    end
    gfx.setLineWidth(1)
end

local function drawPing()
    local x, y, w, h = areaAroundCursor(Ping.RADIUS)
    gfx.setClipRect(x, y, w, h)
    drawPingWave()
    gfx.clearClipRect()
    drawOutline(x, y, w, h)
end

-- A circle of chunky pixels. It calculates an eighth of the circle, then
-- rotates and mirrors it. XOR would erase a pixel drawn twice, so the mirrored
-- copies skip the pixels where the eighths meet.
local function drawChunkyCircle(left, top, radius)
    local size = RIPPLE_PIXEL_SIZE
    local function drawPixel(x, y)
        gfx.fillRect(left + x * size, top + y * size, size, size)
    end
    local function drawRotated(x, y)
        drawPixel(x, y)
        drawPixel(-y, x)
        drawPixel(-x, -y)
        drawPixel(y, -x)
    end

    local x, y = 0, radius
    while x <= y do
        drawRotated(x, y)
        if x > 0 and x < y then drawRotated(-x, y) end
        x = x + 1
        y = math.floor(math.sqrt(radius * radius - x * x) + 0.5)
    end
end

local function drawRipple()
    local blast = Game.blast
    local radius = blast.radius * TILE_SIZE // RIPPLE_PIXEL_SIZE
    if radius < 1 then return end
    local left, top = cellTopLeft(blast.x, blast.y)
    local inset = (TILE_SIZE - RIPPLE_PIXEL_SIZE) // 2
    gfx.setClipRect(0, HEADER_HEIGHT, SCREEN_WIDTH, BOARD_AREA_HEIGHT)
    gfx.setColor(gfx.kColorXOR)
    drawChunkyCircle(left + inset, top + inset, radius)
    gfx.clearClipRect()
end

-- Whole screen --------------------------------------------------------------

local function drawBackground()
    local margin = 2
    local boardWidth, boardHeight = Game.level.w * TILE_SIZE, Game.level.h * TILE_SIZE
    gfx.setPattern(QUARTER_GRAY)
    gfx.fillRect(0, HEADER_HEIGHT, SCREEN_WIDTH, BOARD_AREA_HEIGHT)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(boardLeft - margin, boardTop - margin, boardWidth + margin * 2, boardHeight + margin * 2)
end

local function drawCursor()
    drawCellOutline(Game.cursorX, Game.cursorY)
    if Game.ping then
        drawPing()
    elseif Game.crankTurns > 0 and Game.pingsLeft() > 0 then
        drawOutline(areaAroundCursor(Game.crankTurns * Ping.RADIUS))
    end
end

function GameView.draw()
    local board = Game.board
    drawHeader()
    drawBackground()
    drawTiles()
    if board.result == "lost" then
        drawCellOutline(board:position(board.explodedCell))
        if Game.blast then drawRipple() end
    elseif not board.result then
        drawCursor()
    end
end
