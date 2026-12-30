-- Text for the How to Play and Credits pages. Each line is { text } or
-- { text, label = "left column" } or { text, tile = "name from Art.tiles" }.
-- *Asterisks* make text bold, but the bold font has no button symbols.
-- A page fits 7 lines; an empty table leaves a gap.

HelpPages = {
    {
        title = "HOW TO PLAY",
        { "Your goal is to dig up every tile that" },
        { "does not contain a mine." },
        {},
        { "Your first dig is always safe. After" },
        { "that, the board is reorganized to" },
        { "ensure you have no blind guesses!" }
    },
    {
        title = "CONTROLS",
        { label = "✛", "Move the cursor." },
        { label = "Ⓐ", "Dig up a tile." },
        { label = "Ⓑ", "Add or remove a flag." },
        {},
        { "Successful digging earns you a ping." },
        { "Turn the crank to reveal nearby mines." },
    },
    {
        title = "AFTER A BLAST",
        { tile = "exploded", "is an exploding mine!" },
        { tile = "mine", "is an unflagged mine." },
        { tile = "foundMine", "is a correctly flagged mine." },
        { tile = "wrongFlag", "is a flag with no mine under it." },
    },
}

CreditPages = {
    {
        title = "CREDITS",
        { "Pingfield by Chris Brightwell" },
        {},
        { "Title font: Nontendo by Shaun Inman," },
        { "Asheville port by Greg Maletic" },
        { "Licensed under CC BY 4.0" },
        { "creativecommons.org/licenses/by/4.0" },
    },
}
