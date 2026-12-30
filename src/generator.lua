local MAX_REPAIRS <const> = 80 -- mine moves to try before dealing a fresh layout

local function pickRandom(list)
    return list[math.random(#list)]
end

-- Places the mines at random, keeping them out of the `protected` cells.
function Board:deal(protected)
    local free = {}
    for cell = 1, self.cellCount do
        self:setMine(cell, false)
        if not protected[cell] then free[#free + 1] = cell end
    end
    for k = 1, self.mines do
        local r = math.random(k, #free)
        free[k], free[r] = free[r], free[k]
        self:setMine(free[k], true)
    end
end

function Board:hasNeighborKnownAs(fact, cell, known)
    for _, neighbor in ipairs(self.neighbors[cell]) do
        if known[neighbor] == fact then return true end
    end
    return false
end

-- When the solver gets stuck, moves one mine from the edge of the solved area
-- to somewhere out of the way. Returns false if no mine can be moved.
function Board:repair(known, protected)
    local blockingMines, solvedMines = {}, {}
    local remoteCells, freeCells = {}, {}
    for cell = 1, self.cellCount do
        local isUnknown = known[cell] == Board.UNKNOWN
        local touchesSolved = self:hasNeighborKnownAs(Board.SAFE, cell, known)
        if self.isMine[cell] then
            if isUnknown and touchesSolved then
                blockingMines[#blockingMines + 1] = cell
            elseif not isUnknown and self:hasNeighborKnownAs(Board.UNKNOWN, cell, known) then
                solvedMines[#solvedMines + 1] = cell
            end
        elseif not protected[cell] then
            freeCells[#freeCells + 1] = cell
            if isUnknown and not touchesSolved then
                remoteCells[#remoteCells + 1] = cell
            end
        end
    end
    local from = #blockingMines > 0 and blockingMines or solvedMines
    local to = #remoteCells > 0 and remoteCells or freeCells
    if #from == 0 or #to == 0 then return false end
    self:setMine(pickRandom(from), false)
    self:setMine(pickRandom(to), true)
    return true
end

-- Places mines so the board can be solved from `start` without guessing.
-- Returns the number of layouts it tried.
function Board:generate(start, onStep)
    local protected = { [start] = true }
    for _, neighbor in ipairs(self.neighbors[start]) do protected[neighbor] = true end
    local layoutsTried = 0
    while true do
        self:deal(protected)
        for _ = 0, MAX_REPAIRS do
            layoutsTried = layoutsTried + 1
            local solved, known = self:solve(start, onStep)
            if solved then
                self.generated = true
                return layoutsTried
            end
            if not self:repair(known, protected) then break end
        end
    end
end
