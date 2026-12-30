-- Every note, here and in the music, is from the A minor blues scale:
-- A C D Eb E G.
local snd <const> = playdate.sound

local POP_NOTES <const> = { "D3", "E3", "G3", "A3" }
local WIN_NOTES <const> = { "C5", "E5", "G5", "C6" }
local LOSS_NOTES <const> = { "E4", "Eb4", "D4", "A3" }

local blip = snd.synth.new(snd.kWaveTriangle)
local noise = snd.synth.new(snd.kWaveNoise)
local sweep = snd.synth.new(snd.kWaveSine)
local sonar = snd.synth.new(snd.kWaveSine)
local echo = snd.synth.new(snd.kWaveSine)
sweep:setADSR(0.15, 0.4, 0, 0.1)
sonar:setADSR(0.005, 0.7, 0, 0.2)
echo:setADSR(0.01, 0.5, 0, 0.2)
blip:setADSR(0, 0.05, 0, 0.02)
noise:setADSR(0, 0.5, 0, 0.1)

local function newChime()
    local synth = snd.synth.new(snd.kWaveSquare)
    synth:setADSR(0, 0.1, 0.2, 0.1)
    return synth
end
local chime = newChime()

-- A synth can only hold one waiting note, so each note of a jingle has its own.
local jingleSynths = {}
for i = 1, math.max(#WIN_NOTES, #LOSS_NOTES) do
    jingleSynths[i] = newChime()
end

local function playJingle(notes, secondsPerNote)
    local startsAt = snd.getCurrentTime()
    for i, note in ipairs(notes) do
        jingleSynths[i]:playNote(note, 0.2, secondsPerNote * 0.8, startsAt + (i - 1) * secondsPerNote)
    end
end

Sound = {}
function Sound.dig() blip:playNote("E4", 0.4, 0.05) end
function Sound.flag() blip:playNote("E5", 0.4, 0.05) end
function Sound.deny() blip:playNote("C3", 0.4, 0.05) end
function Sound.explode() noise:playNote("A2", 0.5, 0.4) end
function Sound.earn() chime:playNote("C6", 0.15, 0.08) end
-- A low tone sends the ping out; each mine answers with a high one.
function Sound.sweep() sweep:playNote("E4", 0.4, 0.5) end
function Sound.sonar()
    sonar:playNote("D6", 0.6, 0.35)
    echo:playNote("D6", 0.15, 0.3, snd.getCurrentTime() + 0.16)
end
function Sound.pop() blip:playNote(POP_NOTES[math.random(#POP_NOTES)], 0.35, 0.05) end
function Sound.win() playJingle(WIN_NOTES, 0.11) end
function Sound.lose() playJingle(LOSS_NOTES, 0.16) end
