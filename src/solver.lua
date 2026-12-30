Board.UNKNOWN, Board.SAFE, Board.MINE = 0, 1, 2

local UNKNOWN <const>, SAFE <const>, MINE <const> = Board.UNKNOWN, Board.SAFE, Board.MINE

-- A stack that ignores cells it already holds.
local function newWorklist()
    local cells, isQueued = {}, {}
    local worklist = {}

    function worklist.add(cell)
        if isQueued[cell] then return end
        isQueued[cell] = true
        cells[#cells + 1] = cell
    end

    function worklist.take()
        local cell = table.remove(cells)
        if cell then isQueued[cell] = false end
        return cell
    end

    return worklist
end

-- Plays from `start` like a careful person: it sees only opened numbers and the
-- total mine count, and never guesses. Returns whether it solved the board, and
-- what it worked out about each cell (UNKNOWN, SAFE or MINE).
-- `onStep` is called often, so the caller can spread the work across frames. It
-- gets the cell about to be tested, or nil if none are left to test.
function Board:solve(start, onStep)
    local neighbors, withinTwo, adjacentMines = self.neighbors, self.withinTwo, self.adjacentMines
    -- For each cell: what is known of it, how many of its neighbors are unknown,
    -- and how many mines are hidden among those.
    local known, unknownCount, hiddenMines = {}, {}, {}
    for cell = 1, self.cellCount do
        known[cell] = UNKNOWN
        unknownCount[cell] = #neighbors[cell]
        hiddenMines[cell] = adjacentMines[cell]
    end
    local safeLeft, minesLeft = self.cellCount - self.mines, self.mines
    local checkAlone, checkInPairs = newWorklist(), newWorklist()

    local function recheck(cell)
        if unknownCount[cell] == 0 then return end
        checkAlone.add(cell)
        checkInPairs.add(cell)
    end

    local function learn(cell, fact)
        if known[cell] ~= UNKNOWN then return end
        known[cell] = fact
        local foundMines = 0
        if fact == SAFE then
            safeLeft = safeLeft - 1
            recheck(cell)
        else
            minesLeft = minesLeft - 1
            foundMines = 1
        end
        for _, neighbor in ipairs(neighbors[cell]) do
            unknownCount[neighbor] = unknownCount[neighbor] - 1
            hiddenMines[neighbor] = hiddenMines[neighbor] - foundMines
            if known[neighbor] == SAFE then recheck(neighbor) end
        end
    end

    local function learnNeighbors(cell, fact)
        for _, neighbor in ipairs(neighbors[cell]) do learn(neighbor, fact) end
    end

    local function solveAlone(cell)
        if hiddenMines[cell] == 0 then
            learnNeighbors(cell, SAFE)
        elseif hiddenMines[cell] == unknownCount[cell] then
            learnNeighbors(cell, MINE)
        end
    end

    -- group[cell] == groupId means the cell is in the current group. Taking a
    -- new id empties the group without clearing the table.
    local group, groupId = {}, 0

    local function groupUnknownNeighbors(cell)
        groupId = groupId + 1
        for _, neighbor in ipairs(neighbors[cell]) do
            if known[neighbor] == UNKNOWN then group[neighbor] = groupId end
        end
    end

    local function countNeighborsInGroup(cell)
        local count = 0
        for _, neighbor in ipairs(neighbors[cell]) do
            if group[neighbor] == groupId then count = count + 1 end
        end
        return count
    end

    -- How many unknown cells two numbers must share for the pair to prove anything:
    -- all the extra mines that one needs must fill the cells only it touches. If
    -- neither needs extra, one number's cells must all be among the other's.
    local function sharedCountNeeded(cellA, cellB)
        local countA, countB = unknownCount[cellA], unknownCount[cellB]
        local extraMinesInA = hiddenMines[cellA] - hiddenMines[cellB]
        if extraMinesInA > 0 then return countA - extraMinesInA end
        if extraMinesInA < 0 then return countB + extraMinesInA end
        return countA ~= countB and math.min(countA, countB) or 0
    end

    -- The current group must be A's unknown neighbors.
    local function isProvable(cellA, cellB)
        local needed = sharedCountNeeded(cellA, cellB)
        return needed > 0 and needed <= unknownCount[cellB] and countNeighborsInGroup(cellB) == needed
    end

    -- The cells only one number touches are all mines if it needs more mines than
    -- the other, and all safe if not. Nothing is learned about shared cells.
    local function learnFromPair(cellA, cellB)
        local extraMinesInA = hiddenMines[cellA] - hiddenMines[cellB]
        local factA = extraMinesInA > 0 and MINE or SAFE
        local factB = extraMinesInA < 0 and MINE or SAFE
        for _, neighbor in ipairs(neighbors[cellB]) do
            if group[neighbor] == groupId then
                group[neighbor] = nil -- shared
            else
                learn(neighbor, factB)
            end
        end
        for _, neighbor in ipairs(neighbors[cellA]) do
            if group[neighbor] == groupId then learn(neighbor, factA) end
        end
    end

    -- Returns whether it learned anything.
    local function solveInPairs(cellA)
        if unknownCount[cellA] == 0 then return false end
        groupUnknownNeighbors(cellA)
        for _, cellB in ipairs(withinTwo[cellA]) do
            if known[cellB] == SAFE and unknownCount[cellB] > 0 and isProvable(cellA, cellB) then
                learnFromPair(cellA, cellB)
                return true
            end
        end
        return false
    end

    local function learnRestAreSafe()
        for cell = 1, self.cellCount do learn(cell, SAFE) end
    end

    learn(start, SAFE)
    while safeLeft > 0 do
        local aloneCell = checkAlone.take()
        local pairCell = not aloneCell and checkInPairs.take()
        if onStep then onStep(aloneCell or pairCell) end
        if aloneCell then
            solveAlone(aloneCell)
        elseif pairCell then
            if solveInPairs(pairCell) then recheck(pairCell) end
        elseif minesLeft == 0 then
            learnRestAreSafe()
        else
            return false, known
        end
    end
    return true, known
end
