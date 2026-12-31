-- Minesweeper rules. Board, solver and generator make no Playdate calls, so
-- tests/ can run them on a computer. Cells are numbered from 1, row by row.

Board = {}
Board.__index = Board

Board.HIDDEN, Board.OPEN, Board.FLAG = 0, 1, 2

local function cellsWithin(radius, x, y, w, h)
    local cells = {}
    for nearY = math.max(1, y - radius), math.min(h, y + radius) do
        for nearX = math.max(1, x - radius), math.min(w, x + radius) do
            if nearX ~= x or nearY ~= y then
                cells[#cells + 1] = (nearY - 1) * w + nearX
            end
        end
    end
    return cells
end

function Board.new(w, h, mines)
    local board = setmetatable({
        w = w, h = h, cellCount = w * h, mines = mines,
        isMine = {}, adjacentMines = {}, state = {},
        neighbors = {}, withinTwo = {}, -- lists of cells near each cell
        generated = false,
        result = nil,       -- "won" or "lost" once the game ends
        explodedCell = nil,
        openedCount = 0, flagCount = 0, pingsUsed = 0,
    }, Board)
    for y = 1, h do
        for x = 1, w do
            local cell = board:index(x, y)
            board.isMine[cell] = false
            board.adjacentMines[cell] = 0
            board.state[cell] = Board.HIDDEN
            board.neighbors[cell] = cellsWithin(1, x, y, w, h)
            board.withinTwo[cell] = cellsWithin(2, x, y, w, h)
        end
    end
    return board
end

function Board:index(x, y)
    return (y - 1) * self.w + x
end

function Board:position(cell)
    return (cell - 1) % self.w + 1, (cell - 1) // self.w + 1
end

function Board:setMine(cell, isMine)
    if self.isMine[cell] == isMine then return end
    self.isMine[cell] = isMine
    local change = isMine and 1 or -1
    for _, neighbor in ipairs(self.neighbors[cell]) do
        self.adjacentMines[neighbor] = self.adjacentMines[neighbor] + change
    end
end

-- The moves below return whether they did anything.

function Board:toggleFlag(cell)
    if self.result or self.state[cell] == Board.OPEN then return false end
    if self.state[cell] == Board.FLAG then
        self.state[cell] = Board.HIDDEN
        self.flagCount = self.flagCount - 1
    else
        self.state[cell] = Board.FLAG
        self.flagCount = self.flagCount + 1
    end
    return true
end

function Board:reveal(cell)
    if self.result or self.state[cell] ~= Board.HIDDEN then return false end
    if self.isMine[cell] then
        self.result, self.explodedCell = "lost", cell
        return true
    end
    self:openArea(cell)
    if self.openedCount == self.cellCount - self.mines then
        self.result = "won"
        self:flagEveryMine()
    end
    return true
end

-- Opens a cell and, wherever there are no mines nearby, keeps spreading.
function Board:openArea(firstCell)
    local toVisit = { firstCell }
    self.state[firstCell] = Board.OPEN
    while #toVisit > 0 do
        local cell = table.remove(toVisit)
        self.openedCount = self.openedCount + 1
        if self.adjacentMines[cell] == 0 then
            for _, neighbor in ipairs(self.neighbors[cell]) do
                if self.state[neighbor] == Board.HIDDEN then
                    self.state[neighbor] = Board.OPEN
                    toVisit[#toVisit + 1] = neighbor
                end
            end
        end
    end
end

function Board:flagEveryMine()
    for cell = 1, self.cellCount do
        if self.isMine[cell] then self.state[cell] = Board.FLAG end
    end
    self.flagCount = self.mines
end

-- "Chording": digging an open number that has all its flags opens the rest of
-- its neighbors.
function Board:chord(cell)
    local number = self.adjacentMines[cell]
    if self.result or self.state[cell] ~= Board.OPEN or number == 0 then return false end
    if self:countAdjacentFlags(cell) ~= number then return false end
    local openedAny = false
    for _, neighbor in ipairs(self.neighbors[cell]) do
        if self:reveal(neighbor) then openedAny = true end
    end
    return openedAny
end

function Board:countAdjacentFlags(cell)
    local flags = 0
    for _, neighbor in ipairs(self.neighbors[cell]) do
        if self.state[neighbor] == Board.FLAG then flags = flags + 1 end
    end
    return flags
end

-- The neighbors that are neither open nor flagged.
function Board:hiddenNeighbors(cell)
    local cells = {}
    for _, neighbor in ipairs(self.neighbors[cell]) do
        if self.state[neighbor] == Board.HIDDEN then cells[#cells + 1] = neighbor end
    end
    return cells
end

function Board:pingsLeft(cellsPerPing)
    return self.openedCount // cellsPerPing - self.pingsUsed
end

-- Spends a ping and returns the cells that hold mines in the 3x3 area around
-- `center`, flagged or not.
function Board:ping(center)
    self.pingsUsed = self.pingsUsed + 1
    local mineCells = {}
    if self.isMine[center] then mineCells[1] = center end
    for _, neighbor in ipairs(self.neighbors[center]) do
        if self.isMine[neighbor] then mineCells[#mineCells + 1] = neighbor end
    end
    return mineCells
end
