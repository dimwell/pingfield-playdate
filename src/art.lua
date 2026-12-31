-- Tiles and icons, drawn from small bitmaps.
local gfx <const> = playdate.graphics

local THREE_QUARTER_GRAY <const> = { 0x88, 0x22, 0x88, 0x22, 0x88, 0x22, 0x88, 0x22 }

local digits = {
    {
        "..##..",
        ".###..",
        "####..",
        "..##..",
        "..##..",
        "..##..",
        "..##..",
        "..##..",
        "..##..",
        "######"
    },
    {
        ".####.",
        "##..##",
        "....##",
        "....##",
        "...##.",
        "..##..",
        ".##...",
        "##....",
        "##....",
        "######"
    },
    {
        ".####.",
        "##..##",
        "....##",
        "....##",
        "..###.",
        "....##",
        "....##",
        "....##",
        "##..##",
        ".####."
    },
    {
        "...##.",
        "..###.",
        ".####.",
        "##.##.",
        "##.##.",
        "##.##.",
        "######",
        "...##.",
        "...##.",
        "...##."
    },
    {
        "######",
        "##....",
        "##....",
        "#####.",
        "....##",
        "....##",
        "....##",
        "....##",
        "##..##",
        ".####."
    },
    {
        ".####.",
        "##..##",
        "##....",
        "##....",
        "#####.",
        "##..##",
        "##..##",
        "##..##",
        "##..##",
        ".####."
    },
    {
        "######",
        "....##",
        "....##",
        "...##.",
        "...##.",
        "..##..",
        "..##..",
        "..##..",
        "..##..",
        "..##.."
    },
    {
        ".####.",
        "##..##",
        "##..##",
        "##..##",
        ".####.",
        "##..##",
        "##..##",
        "##..##",
        "##..##",
        ".####."
    },
}

local flag = {
    "..##....",
    "..####..",
    "..######",
    "..######",
    "..####..",
    "..##....",
    "..##....",
    "..##....",
    ".####...",
    "######.."
}

local mine = {
    "....##....",
    ".#.####.#.",
    "..######..",
    ".##..####.",
    "###..#####",
    "##########",
    ".########.",
    "..######..",
    ".#.####.#.",
    "....##...."
}

local skull = {
    "..######..",
    ".########.",
    "##########",
    "##..##..##",
    "##..##..##",
    "##########",
    ".###..###.",
    "..######..",
    "..#.##.#..",
    "..#.##.#.."
}

local emptyMark = {
    "##",
    "##"
}

local cross = {
    "##..##",
    ".####.",
    "..##..",
    ".####.",
    "##..##"
}

local function stampAt(rows, left, top)
    for y, row in ipairs(rows) do
        for x = 1, #row do
            if row:sub(x, x) == "#" then gfx.fillRect(left + x - 1, top + y - 1, 1, 1) end
        end
    end
end

local function stampCentered(rows, size)
    stampAt(rows, (size - #rows[1]) // 2, (size - #rows) // 2)
end

-- Makes a white square image, with drawContents() drawing on it in black.
local function newImage(size, drawContents)
    local image = gfx.image.new(size, size, gfx.kColorWhite)
    gfx.pushContext(image)
    gfx.setColor(gfx.kColorBlack)
    drawContents()
    gfx.popContext()
    return image
end

local function openTile(picture)
    return newImage(TILE_SIZE, function()
        -- A dot on each grid corner is enough to count open cells by.
        gfx.fillRect(0, 0, 1, 1)
        if picture then stampCentered(picture, TILE_SIZE) end
    end)
end

local function fillCovered()
    gfx.fillRoundRect(1, 1, TILE_SIZE - 1, TILE_SIZE - 1, 2)
    gfx.setColor(gfx.kColorWhite)
end

local function coveredTile(picture)
    return newImage(TILE_SIZE, function()
        fillCovered()
        if picture then stampCentered(picture, TILE_SIZE) end
    end)
end

local function ditheredTile(pattern)
    return newImage(TILE_SIZE, function()
        gfx.setPattern(pattern)
        gfx.fillRoundRect(1, 1, TILE_SIZE - 1, TILE_SIZE - 1, 2)
    end)
end

-- An X over the whole picture would hide it at this size, so it gets a corner.
local function crossedOutTile(picture)
    return newImage(TILE_SIZE, function()
        fillCovered()
        stampAt(picture, 2, 1)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(TILE_SIZE - 8, TILE_SIZE - 7, 7, 6)
        gfx.setColor(gfx.kColorWhite)
        stampAt(cross, TILE_SIZE - 7, TILE_SIZE - 6)
    end)
end

Art = {}

Art.tiles = {
    hidden = coveredTile(),
    gray = ditheredTile(THREE_QUARTER_GRAY),
    flag = coveredTile(flag),
    foundMine = crossedOutTile(mine),
    wrongFlag = crossedOutTile(flag),
    mine = openTile(mine),
    pingedMine = coveredTile(mine),
    exploded = coveredTile(skull),
    explodedLight = openTile(skull),
    [0] = openTile(emptyMark),
}
for number, picture in ipairs(digits) do
    Art.tiles[number] = openTile(picture)
end

Art.mineIcon = newImage(16, function() stampCentered(mine, 16) end)

Art.pingIcon = newImage(16, function()
    gfx.fillCircleAtPoint(8, 8, 2)
    gfx.drawCircleAtPoint(8, 8, 6)
end)
