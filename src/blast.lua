-- The ripple that spreads from an exploded mine, uncovering the others.
-- Distances are in cells and times in ms.
local SPEED <const> = 0.015 -- cells per ms
local FLASH_COUNT <const>, FLASH_TIME <const> = 2, 100 -- FLASH_TIME is half a flash
local FLASHING_TIME <const> = FLASH_COUNT * 2 * FLASH_TIME

Blast = {}
Blast.__index = Blast

local function distance(x1, y1, x2, y2)
    return math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2)
end

local function distanceToFarthestCorner(x, y, w, h)
    local cornerX = x * 2 > w and 1 or w
    local cornerY = y * 2 > h and 1 or h
    return distance(x, y, cornerX, cornerY)
end

local function sortedDistancesToOtherMines(board, x, y)
    local distances = {}
    for cell = 1, board.cellCount do
        if board.isMine[cell] and cell ~= board.explodedCell then
            distances[#distances + 1] = distance(x, y, board:position(cell))
        end
    end
    table.sort(distances)
    return distances
end

function Blast.new(board)
    local x, y = board:position(board.explodedCell)
    return setmetatable({
        x = x, y = y,
        age = 0, -- counts only frames in play, so pausing holds the blast
        radius = 0,
        maxRadius = distanceToFarthestCorner(x, y, board.w, board.h) + 1,
        mineDistances = sortedDistancesToOtherMines(board, x, y),
        nextMine = 1,
    }, Blast)
end

function Blast:update()
    self.age = self.age + App.frameTime
    self.radius = self.age * SPEED
    local reachedMine = false
    while self.nextMine <= #self.mineDistances and self.mineDistances[self.nextMine] <= self.radius do
        self.nextMine = self.nextMine + 1
        reachedMine = true
    end
    if reachedMine then Sound.pop() end
end

function Blast:hasReached(x, y)
    return distance(x, y, self.x, self.y) <= self.radius
end

function Blast:isFinished()
    return self.radius > self.maxRadius and self.age > FLASHING_TIME
end

-- The exploded mine flashes by swapping between its dark and light tiles.
function Blast:isFlashLight()
    return self.age < FLASHING_TIME and self.age // FLASH_TIME % 2 == 1
end
