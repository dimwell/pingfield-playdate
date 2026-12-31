-- Run from the project root: make test
for _, name in ipairs({ "layout", "levels", "board", "solver", "generator" }) do
    dofile("src/" .. name .. ".lua")
end

local seed = tonumber(arg and arg[1]) or os.time()
local perLevel = tonumber(arg and arg[2]) or 200
math.randomseed(seed)
print("seed " .. seed)

local function checkNumbers(b)
    local mines = 0
    for i = 1, b.cellCount do
        if b.isMine[i] then mines = mines + 1 end
        local c = 0
        for _, j in ipairs(b.neighbors[i]) do if b.isMine[j] then c = c + 1 end end
        assert(c == b.adjacentMines[i], "wrong number")
    end
    assert(mines == b.mines, "wrong mine count")
end

local function checkSound(b, known)
    for i = 1, b.cellCount do
        if known[i] == Board.SAFE then assert(not b.isMine[i], "solver opened a mine") end
        if known[i] == Board.MINE then assert(b.isMine[i], "solver marked a safe cell") end
    end
end

-- "make test" also covers the smallest, largest, narrowest and densest boards.
local cases = {}
for _, L in ipairs(Levels) do cases[#cases + 1] = L end
for _, s in ipairs({ { 7, 7 }, { 25, 7 }, { 7, 13 }, { 25, 13 } }) do
    for _, m in ipairs({ CustomLevel.minMines, CustomLevel.maxMines(s[1], s[2]) }) do
        local L = CustomLevel.fromSettings({ w = s[1], h = s[2], mines = m })
        L.name = L.bestTimeKey
        cases[#cases + 1] = L
    end
end

for _, L in ipairs(cases) do
    local tries, worst, ticks, worstTicks, t0 = 0, 0, 0, 0, os.clock()
    for _ = 1, perLevel do
        local b = Board.new(L.w, L.h, L.mines)
        local start = math.random(b.cellCount)
        local k = 0
        local t = b:generate(start, function() k = k + 1 end)
        tries, worst = tries + t, math.max(worst, t)
        ticks, worstTicks = ticks + k, math.max(worstTicks, k)
        checkNumbers(b)
        assert(b.adjacentMines[start] == 0 and not b.isMine[start], "first dig must open an area")
        local solved, known = b:solve(start)
        assert(solved)
        checkSound(b, known)
        -- Open what the solver proved safe, through the real game rules.
        b:reveal(start)
        for i = 1, b.cellCount do if known[i] == Board.SAFE then b:reveal(i) end end
        assert(b.result == "won")
    end
    print(string.format("%-8s ok  layouts avg %.1f max %d  steps avg %.0f max %d  %.1f ms/board",
        L.name, tries / perLevel, worst, ticks / perLevel, worstTicks,
        (os.clock() - t0) * 1000 / perLevel))
end

-- The solver must also be right on random boards it cannot finish.
for _ = 1, 500 do
    local b = Board.new(12, 10, 24)
    local start = math.random(b.cellCount)
    b:deal({ [start] = true })
    local _, known = b:solve(start)
    checkNumbers(b)
    checkSound(b, known)
end

-- Flags, chords and losing.
local b = Board.new(3, 3, 1)
b:setMine(1, true)
assert(b:reveal(5) and b.openedCount == 1)
assert(not b:chord(5), "chord needs a matching flag")
assert(#b:hiddenNeighbors(5) == 8)
assert(b:toggleFlag(1) and not b:reveal(1), "a flag blocks digging")
assert(#b:hiddenNeighbors(5) == 7, "a flagged cell is not hidden")
assert(b:chord(5) and b.result == "won")
b = Board.new(3, 3, 1)
b:setMine(1, true)
b:reveal(5); b:toggleFlag(2); b:chord(5)
assert(b.result == "lost" and b.explodedCell == 1, "a wrong flag makes chording lose")

-- Pings.
b = Board.new(9, 9, 4)
for _, c in ipairs({ { 5, 5 }, { 4, 4 }, { 5, 6 }, { 7, 5 } }) do b:setMine(b:index(c[1], c[2]), true) end
b.openedCount = 65
assert(b:pingsLeft(20) == 3)
local isFound = {}
local found = b:ping(b:index(5, 5))
for _, cell in ipairs(found) do isFound[cell] = true end
assert(#found == 3, "a ping covers 3x3 cells and no more")
assert(isFound[b:index(5, 5)] and isFound[b:index(4, 4)] and isFound[b:index(5, 6)])
assert(b:pingsLeft(20) == 2, "a ping costs one")
assert(#b:ping(b:index(1, 9)) == 0, "areas stop at the board edge")

-- The custom difficulty scale agrees with the fixed levels.
for _, level in ipairs(Levels) do
    assert(CustomLevel.difficulty(level) == level.name)
end
assert(CustomLevel.difficulty({ w = 25, h = 13, mines = 97 }) == "Very hard")

-- Custom settings are forced into range, including mines after shrinking.
local c = CustomLevel.clampSettings({ w = 99, h = 99, mines = 999 })
assert(c.w == 25 and c.h == 13 and c.mines == 97)
c.w, c.h = 1, 1
CustomLevel.clampSettings(c)
assert(c.w == 7 and c.h == 7 and c.mines == 14)
c.mines = 0
assert(CustomLevel.clampSettings(c).mines == 3)
-- A 3-mine board can be won by the first dig; every size must generate.
for w = CustomLevel.minW, CustomLevel.maxW do
    for h = CustomLevel.minH, CustomLevel.maxH do
        for _, m in ipairs({ CustomLevel.minMines, CustomLevel.maxMines(w, h) }) do
            local board = Board.new(w, h, m)
            board:generate(math.random(board.cellCount))
            checkNumbers(board)
        end
    end
end
print("all passed")
