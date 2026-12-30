# Pingfield

![Pingfield](src/images/card.png)

Minesweeper for the [Playdate](https://play.date), without the guessing. Every
board can be solved by logic alone, and your first dig is always safe.

Digging earns pings. Turn the crank to spend one and reveal the mines in the
3x3 area around the cursor.

There are three set levels, plus custom boards from 7x7 to 25x13.

## Controls

| Input | Action |
| --- | --- |
| D-pad | Move the cursor |
| Ⓐ | Dig up a tile |
| Ⓐ on a number with all its flags placed | Dig up the rest of its neighbors |
| Ⓑ | Add or remove a flag |
| Crank, one full turn | Send a ping |

## Building

You need the [Playdate SDK](https://play.date/dev/). The Makefile looks for it
in `~/Developer/PlaydateSDK`, or wherever `PLAYDATE_SDK_PATH` points.

| Command | What it does |
| --- | --- |
| `make build` | Builds `build/Pingfield.pdx` |
| `make run` | Builds, then opens the game in the Playdate Simulator |
| `make device` | Builds, then installs and launches on an unlocked Playdate connected by USB |
| `make package` | Makes a clean build and zips it for release |
| `make test` | Tests the board rules, solver and generator |

`make run` and `make device` are written for macOS. `make test` needs Lua 5.4,
but not the SDK.

## License

The code is under the [MIT License](LICENSE).

The title font in `src/fonts` is not covered by it. That font is Nontendo by
Shaun Inman, in an Asheville port by Greg Maletic, licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
