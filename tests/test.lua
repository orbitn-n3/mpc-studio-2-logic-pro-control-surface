-- Runs config.lua against a small stand-in for Logic's script host.
MIDI_LSB, MIDI_MSB, MIDI_Wildcard = 'LSB', 'MSB', 'WILD'
CS_MUTE, CS_SOLO, CS_RECRDY, CS_AUTO, AUVOLUME, AUPAN, AUSEND1 = 1001,1002,1003,1004,7,10,28
kAssignToggle = 'toggle'
local timers = 0
function settriggertimer(ms) assert(ms >= 1 and ms <= 30000); timers = timers + 1 end
dofile(arg[1])

local n = 0
local function eq(got, want, what) n = n + 1
	if got ~= want then error(what..': got '..tostring(got)..', want '..tostring(want), 2) end end
local function send(port, ...) local a = {...}; local r = controller_midi_in({[0]=a[1],[1]=a[2],[2]=a[3]}, port)
	if r == nil then return 'pass' end; return table.concat(r.midi, ' ') end
local function pub(...) return send('MPC Public', ...) end
local function out(...) local a = {...}; local r = controller_midi_out({[0]=a[1],[1]=a[2],[2]=a[3]}, '', '', nil)
	return r.midi and table.concat(r.midi, ' ') or '' end
local lcd = {}                 -- last tile message per position
local function trigger()       -- runs the timer until it is quiet; returns the LED message
	local leds
	for _ = 1, 10 do
		local r = controller_timer_trigger()
		if r == nil then return leds end
		for _, e in ipairs(r) do
			eq(e.outport, 'MPC Public', 'outport')
			if e.midi[1] == 0xF0 and e.midi[5] == 4 then
				eq(e.midi[#e.midi], 0xF7, 'tile end'); for k = 2, #e.midi - 1 do local v = e.midi[k]; assert(v >= 0 and v <= 127 and v % 1 == 0) end
				eq(e.midi[6] * 128 + e.midi[7], #e.midi - 8, 'tile length'); assert(#e.midi < 2400)
				lcd[e.midi[10] * 256 + e.midi[12]] = e.midi
			else leds = e end
		end
	end
	error('timer never settles')
end
local function dump(name)      -- writes the display's six tiles for tools/lcd_view.py
	trigger(); local n = 0; for _ in pairs(lcd) do n = n + 1 end; eq(n, 6, 'tiles')
	if not arg[2] then return end
	local f = assert(io.open(arg[2]..'/'..name..'.syx', 'wb')); for _, m in pairs(lcd) do for i = 1, #m do f:write(string.char(m[i])) end end; f:close()
end
local function led(r, cc) for i = 1, #r.midi do if r.midi[i] == 0xB0 and r.midi[i+1] == cc then return r.midi[i+2] end end end
local function checkStream(r)   -- every byte legal, every message complete
	eq(r.outport, 'MPC Public', 'outport'); local m, i = r.midi, 1
	while i <= #m do
		if m[i] < 0 then i = i + 1
		elseif m[i] == 0xB0 then assert(m[i+1] <= 127 and m[i+2] >= 0 and m[i+2] <= 127 and m[i+2] % 1 == 0); i = i + 3
		elseif m[i] == 0xF0 then assert(m[i+11] == 0xF7); for k = 1, 10 do assert(m[i+k] >= 0 and m[i+k] <= 127 and m[i+k] % 1 == 0) end; i = i + 12
		else error('bad byte '..m[i]) end end end

-- description
local info = controller_info(); local names, msgs = {}, {}
for _, it in ipairs(info.items) do
	assert(not names[it.name], 'duplicate name '..it.name); names[it.name] = it
	local k = it.midi[1]..':'..it.midi[2]; assert(not msgs[k], 'duplicate message '..k); msgs[k] = it
	assert(it.midi[1] >= 0x80 and it.midi[2] < 128)
	assert(it.keyCmd or it.trackParam or ({Play=1,Stop=1,Record=1,Cycle=1,Rewind=1,Forward=1})[it.name], it.name..' has no function')
end
for _, a in ipairs(info.assignments) do assert(names[a.control]) end
eq(#info.items, #info.assignments, 'assignment count')
eq(names['Mute'].trackParam, CS_MUTE, 'mute param')
checkStream(controller_initialize('Logic Pro', false)); checkStream(controller_initialize('Logic Pro', true)); checkStream(controller_finalize())

-- buttons: Shift layer, real 0x80 release, Private duplicate, release after Shift is let go
eq(pub(0x90,82,127), '160 82 1', 'play'); eq(send('MPC Private',0x90,82,127), '', 'private dup'); eq(pub(0x90,82,127), '', 'dup guard')
eq(pub(0x80,82,0), '160 82 0', 'play up'); eq(pub(0x80,82,0), '', 'second release')
pub(0x90,49,127); eq(pub(0x90,67,127), '161 67 1', 'redo'); pub(0x80,49,0); eq(pub(0x80,67,0), '161 67 0', 'redo up'); eq(pub(0x90,67,127), '160 67 1', 'undo'); pub(0x80,67,0)
eq(send('MPC MIDI Port',0x90,82,99), 'pass', 'DIN input')
-- every button gives exactly a message that exists in the item list
for note = 0, 127 do for s = 0, 1 do
	if note ~= 49 and note ~= 78 then
		if s == 1 then pub(0x90,49,127) end
		local r = pub(0x90,note,127); if r ~= '' and not r:match('^153 [0-9] 127') then local a, b = r:match('(%d+) (%d+)'); assert(msgs[a..':'..b], 'no item for '..r) end
		pub(0x80,note,0); if s == 1 then pub(0x80,49,0) end
	end end end
for i = 1, 3 do pub(0x90,0,127); pub(0x80,0,0) end   -- 2 presses above + 2 = back to volume
while pub(0xB0,33,64) ~= '191 20 64' do pub(0x90,0,127) end
pub(0x90,35,127); pub(0x90,40,127)                    -- bank A; the sweep toggled Full Level twice but 16 Level once

-- pads: chromatic, banks, stuck-note protection, levels, aftertouch
local hw = {37,36,42,82,40,38,46,44,48,47,45,43,49,55,51,53}
for i, h in ipairs(hw) do eq(pub(0x99,h,50), '153 '..(35+i)..' 50', 'pad '..i); eq(pub(0x89,h,0), '153 '..(35+i)..' 0', 'pad up') end
eq(pub(0xA9,37,9), '', 'aftertouch without note')
pub(0x99,37,50); eq(pub(0xA9,37,9), '169 36 9', 'aftertouch'); pub(0x90,38,127); eq(pub(0x89,37,0), '153 36 0', 'release after bank change')
eq(pub(0x99,53,50), '153 99 50', 'bank D pad 16'); pub(0x89,53,0); pub(0x90,35,127)
pub(0x90,39,127); eq(pub(0x99,37,5), '153 36 127', 'full level'); pub(0x89,37,0); pub(0x90,39,127)
pub(0x99,40,80); pub(0x89,40,0); pub(0x90,40,127); eq(pub(0x99,37,5), '153 40 7', '16 level low'); pub(0x89,37,0); eq(pub(0x99,53,5), '153 40 127', '16 level high'); pub(0x89,53,0); pub(0x90,40,127)

-- jog and strip
eq(pub(0xB0,100,1), '162 2 1 162 2 0', 'jog cw'); eq(pub(0xB0,100,127), '162 1 1 162 1 0', 'jog ccw')
pub(0x90,66,127); eq(pub(0xB0,100,1), '162 8 1 162 8 0', 'zoom in'); pub(0x80,66,0)
pub(0x90,13,127); eq(pub(0xB0,100,127), '162 5 1 162 5 0', 'previous track'); pub(0x80,13,0)
eq(pub(0xB0,100,1), '162 2 1 162 2 0', 'jog normal again')
eq(pub(0x90,78,127), '162 33 1', 'touch'); pub(0x90,0,127); eq(pub(0x80,78,0), '162 33 0', 'untouch keeps parameter'); eq(pub(0xB0,33,10), '191 21 10', 'pan')

-- OrbitChop: chop mode, record, play, delete, and trimming with Sample Start/End + jog
eq(pub(0x90,42,127), '153 0 127 153 0 0', 'chop mode'); eq(pub(0x80,42,0), '', 'chop up'); eq(pub(0x90,79,127), '153 1 127 153 1 0', 'chop play'); pub(0x80,79,0)
pub(0x90,49,127); eq(pub(0x90,42,127), '153 2 127 153 2 0', 'chop record'); pub(0x80,42,0); eq(pub(0x90,9,127), '153 5 127 153 5 0', 'delete chop'); pub(0x80,9,0); pub(0x80,49,0)
eq(pub(0x90,33,127), '', 'start waits'); eq(pub(0xB0,100,1), '153 3 65 153 3 0', 'trim start later'); eq(pub(0xB0,100,126), '153 3 62 153 3 0', 'trim start earlier'); eq(pub(0x80,33,0), '', 'no locator after trimming')
eq(pub(0x90,14,127), '', 'program select waits'); eq(pub(0xB0,100,1), '153 9 65 153 9 0', 'tune up'); eq(pub(0xB0,100,127), '153 9 63 153 9 0', 'tune down'); eq(pub(0x80,14,0), '', 'no window after tuning')
pub(0x90,14,127); eq(pub(0x80,14,0), '160 14 1 160 14 0', 'plain press opens the instrument')
eq(pub(0x90,11,127), '153 6 127', 'repeat on'); eq(pub(0xB0,33,0), '153 7 8 153 7 0', 'rate 1/4'); eq(pub(0xB0,33,5), '', 'same rate'); eq(pub(0xB0,33,127), '153 7 120 153 7 0', 'rate 1/32T')
do local r = trigger(); eq(led(r, 110), 127, 'rate light'); eq(led(r, 103), 0, 'other rate lights') end
eq(pub(0x80,11,0), '153 6 0', 'repeat off'); eq(led(trigger(), 110), 0, 'rate light off'); assert(pub(0xB0,33,9):match('^191 2%d 9$'), 'strip back to normal')
pub(0x90,49,127); eq(pub(0x90,40,127), '153 8 127 153 8 0', '16 level tune'); eq(pub(0x80,40,0), '', 'up'); eq(pub(0x90,11,127), '161 11 1', "Logic's own note repeat"); pub(0x80,11,0); pub(0x80,49,0)
eq(pub(0x90,34,127), '', 'end waits'); eq(pub(0x80,34,0), '160 34 1 160 34 0', 'plain press sets the locator'); eq(pub(0xB0,100,1), '162 2 1 162 2 0', 'jog free again')

-- LEDs
trigger(); eq(controller_timer_trigger(), nil, 'nothing pending')
eq(out(0xA0,82,1), '176 82 2', 'play lit'); eq(out(0xA0,82,0), '176 82 1', 'play dim')
eq(out(0xA0,4,1), '176 4 3', 'mute lit'); eq(out(0xA1,4,1), '', 'solo hidden until Shift')
pub(0x90,49,127); local r = trigger(); checkStream(r); eq(led(r,4), 3, 'solo lit with Shift'); eq(led(r,49), 3, 'shift lit'); pub(0x80,49,0)
eq(out(0xA0,75,1), '176 75 3', 'auto read'); eq(out(0xA0,75,3), '176 75 4', 'auto latch'); eq(out(0xA0,75,0), '176 75 1', 'auto off')
eq(out(0xA2,1,1), '', 'jog has no LED'); eq(out(0xBF,20,127), '', 'volume hidden while strip shows pan')
r = controller_midi_out({[0]=0xBF,[1]=21,[2]=64}, '', '', nil); checkStream(r); eq(led(r, 61), 127, 'pan centre LED')
-- LCD
while pub(0xB0,33,90) ~= '191 20 90' do pub(0x90,0,127); pub(0x80,0,0) end
controller_midi_out({[0]=0xBF,[1]=20,[2]=90}, 'Strip Volume', '-3.2 dB', nil); dump('1-volume')
pub(0x90,0,127); pub(0x80,0,0); controller_midi_out({[0]=0xBF,[1]=21,[2]=40}, 'Strip Pan', '-24', nil); dump('2-pan')
pub(0x90,80,127); pub(0x80,80,0); out(0xA0,80,1); dump('3-cycle-on')
pub(0x90,49,127); pub(0x90,39,127); pub(0x90,40,127); pub(0x90,37,127); pub(0x90,12,127); pub(0x80,12,0); dump('4-dequantize-shift'); pub(0x80,49,0)
pub(0x90,33,127); pub(0x80,33,0); dump('5-locator'); pub(0x90,83,127); pub(0x80,83,0); dump('6-from-start')
pub(0x90,75,127); pub(0x80,75,0); out(0xA0,75,1); dump('7-automation')
for i = 1, 40 do pub(0xB0,33,i); if i == 20 then local c0 = os.clock(); local r = controller_timer_trigger(); assert(#r >= 1) end end   -- moving the strip must not starve the LCD
local seen = false; for i = 1, 8 do pub(0xB0,33,i + 50); for _, e in ipairs(controller_timer_trigger() or {}) do if e.midi[1] == 0xF0 and e.midi[5] == 4 then seen = true end end end; assert(seen, 'LCD starved')
local c0 = os.clock(); for i = 1, 20 do pub(0xB0,33,i); trigger() end; print(string.format('LCD redraw %.1f ms', (os.clock() - c0) * 50))
assert(timers > 0); print('OK', n..' checks,', #info.items..' controls')
