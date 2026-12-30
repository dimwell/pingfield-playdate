-- Background music: one looping bass line.
--
-- Each row is a bar of eight steps. A number is a MIDI note (45 is A2, and each
-- 1 is a semitone); 0 is a rest. Keep a note on the very last step, since the
-- loop restarts when the last note ends.
local snd <const> = playdate.sound

local BASS <const> = {
    45,  0, 45, 48,  0, 50,  0, 48,
    45,  0, 45, 52,  0, 50, 48,  0,
    45,  0, 45, 48,  0, 50,  0, 51,
    52,  0, 50, 48,  0, 43,  0, 43,
}
local TEMPO <const> = 4 -- steps per second
local VOLUME <const> = 0.1

-- A square wave has the overtones that low notes need on the small speaker.
local synth = snd.synth.new(snd.kWaveSquare)
synth:setADSR(0.005, 0.12, 0.25, 0.04)
local bass = snd.instrument.new(synth)
local channel = snd.channel.new()
channel:addSource(bass)
channel:setVolume(VOLUME)

local track = snd.track.new()
track:setInstrument(bass)
for step, note in ipairs(BASS) do
    if note > 0 then track:addNote(step, note, 1) end
end
local sequence = snd.sequence.new()
sequence:addTrack(track)
sequence:setTempo(TEMPO)
sequence:setLoops(0)

Music = {}

local isPlaying, isMuted, isLow = false, false, false

local function setPlaying(shouldPlay)
    isPlaying = shouldPlay
    if shouldPlay then
        sequence:goToStep(1)
        sequence:play()
    else
        sequence:stop()
        bass:allNotesOff()
    end
end

-- Call every frame. Muting keeps the music's place, while stopping makes it
-- start again from the top. `isLow` drops it an octave.
function Music.update(wanted)
    if wanted.isLow ~= isLow then
        isLow = wanted.isLow
        bass:setTranspose(isLow and -12 or 0)
    end
    if wanted.isPlaying ~= isPlaying then setPlaying(wanted.isPlaying) end
    if wanted.isMuted ~= isMuted then
        isMuted = wanted.isMuted
        channel:setVolume(isMuted and 0 or VOLUME)
    end
end
