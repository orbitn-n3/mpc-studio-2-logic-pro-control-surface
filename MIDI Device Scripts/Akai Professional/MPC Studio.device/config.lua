-- MPC Studio 2 Control Surface for Logic Pro: MIDI Device Script for the Akai MPC Studio mk2
-- Version 0.9.3
-- github.com/orbitn-n3/mpc-studio-2-logic-pro-control-surface
--
-- The MPC is a "dumb" device: every button only sends a note and every LED has to be
-- lit by the host. This script therefore
--   1. turns button presses into private control messages (status 0xA0-0xA2, press=1,
--      release=0) that never reach an instrument track; Shift selects a second set,
--   2. turns the pads into chromatic drum notes (C1 = 36 = pad 1) with four banks,
--   3. drives the button, pad and touch strip LEDs itself.
--
-- Copyright (C) 2026 orbitn.n3. Licensed under the GNU AGPL v3 (see LICENSE).
-- The display font below is made from D2Coding, (c) NHN Corporation, SIL Open Font License 1.1.
--
-- Hardware note/CC/SysEx numbers: github.com/bcrowe306/MPC-Studio-Mk2-Midi-Sysex-Charts
-- To change a button, edit the MAP table below (keyCmd = Logic key command ID), or use
-- Logic Pro > Control Surfaces > Controller Assignments. Restart Logic after editing.

VERSION = 1

local PORT = 'MPC Public'

-- Display language: 'ko', 'en', or 'auto' (the language OrbitChop uses, otherwise the next line, set by the installer)
local LANGUAGE = 'auto'
local MAC_LANGUAGE = 'en'

------------------------------------------------------------------ button map
-- [hardware note] = { led type, normal function, Shift function }
-- led: 'one' = single colour, 'two' = red/white, 'auto' = green/red
-- state=true: LED follows the state reported by Logic
-- note=n: command for the OrbitChop instrument on the selected track, sent as MIDI note 0-9;
-- hold=true: lasts as long as the button is held
local MAP = {
	-- transport
	[82]  = {'one',  {name='Play', state=true},                              nil},
	[83]  = {'one',  {name='Play from Beginning', keyCmd=14},                {name='Play from Left Locator', keyCmd=472}},
	[81]  = {'one',  {name='Stop', state=true},                              {name='Go to Beginning', keyCmd=1222}},
	[73]  = {'one',  {name='Record', state=true},                            {name='Flashback Capture', keyCmd=542}},
	[80]  = {'one',  {name='Cycle', state=true},                             {name='Autopunch', keyCmd=16, state=true}},
	[71]  = {'one',  {name='Rewind'},                                        {name='Previous Marker', keyCmd=1330}},
	[72]  = {'one',  {name='Forward'},                                       {name='Next Marker', keyCmd=1329}},
	[68]  = {'one',  {name='Rewind by Division', keyCmd=691},                {name='Nudge Left', keyCmd=333}},
	[69]  = {'one',  {name='Forward by Division', keyCmd=692},               {name='Nudge Right', keyCmd=332}},
	[70]  = {'one',  {name='Create Marker', keyCmd=513},                     {name='Cycle Selection', keyCmd=100}},
	[15]  = {'one',  {name='Metronome', keyCmd=474, state=true},             {name='Count-in', keyCmd=1291, state=true}},
	[53]  = {'two',  {name='Tap Tempo', keyCmd=532},                         {name='Low Latency Mode', keyCmd=1209, state=true}},
	-- editing
	[67]  = {'two',  {name='Undo', keyCmd=761},                              {name='Redo', keyCmd=796}},
	[122] = {'two',  {name='Repeat Regions', keyCmd=2276},                   {name='Copy', keyCmd=763}},
	[9]   = {'two',  {name='Delete', keyCmd=765},                            {name='OrbitChop Delete Chop', note=5}},
	[12]  = {'two',  {name='Quantize', keyCmd=110},                          {name='Dequantize', keyCmd=381}},
	[11]  = {'two',  {name='OrbitChop Note Repeat', note=6, hold=true},        {name='Note Repeat', keyCmd=1318}},
	[33]  = {'two',  {name='Set Left Locator', keyCmd=503},                  {name='Set Punch In', keyCmd=505}},
	[34]  = {'two',  {name='Set Right Locator', keyCmd=504},                 {name='Set Punch Out', keyCmd=506}},
	-- selected track
	[4]   = {'two',  {name='Mute', CSTrack=0, trackParam='CS_MUTE', state=true}, {name='Solo', CSTrack=0, trackParam='CS_SOLO', state=true}},
	[13]  = {'two',  nil,                                                    {name='Record Enable', CSTrack=0, trackParam='CS_RECRDY', state=true}},
	[75]  = {'auto', {name='Automation Read', CSTrack=0, trackParam='CS_AUTO', multiply=1, state=true},
	                 {name='Automation Touch', CSTrack=0, trackParam='CS_AUTO', multiply=2, state=true}},
	[54]  = {'one',  {name='Next Track', keyCmd=1273},                       {name='Next Patch', keyCmd=1212}},
	[55]  = {'one',  {name='Previous Track', keyCmd=1272},                   {name='Previous Patch', keyCmd=1213}},
	[14]  = {'two',  {name='Instrument Window', keyCmd=2397},                {name='All Plug-in Windows', keyCmd=1255}},
	-- windows
	[52]  = {'two',  {name='Mixer', keyCmd=735},                             {name='Smart Controls', keyCmd=1296}},
	[50]  = {'two',  {name='Browser', keyCmd=749},                           {name='Inspector', keyCmd=45}},
	[114] = {'one',  {name='Piano Roll', keyCmd=739},                        {name='Step Sequencer', keyCmd=2894}},
	-- OrbitChop (hold Sample Start/End or Program Select and turn the jog wheel to trim or tune the chop
	-- played last; hold Note Repeat and slide the touch strip to choose the rate; Shift + 16 Level = 16 level tune)
	[42]  = {'two',  {name='OrbitChop Chop Mode', note=0},                     {name='OrbitChop Record', note=2}},
	[79]  = {'two',  {name='OrbitChop Play', note=1},                          {name='Audio Track Editor', keyCmd=1309}},
	-- jog wheel push (no LED)
	[111] = {'none', {name='Zoom to Fit', keyCmd=2225},                      {name='Play or Stop', keyCmd=535}},
}

-- jog wheel: { counter-clockwise, clockwise } per held button
local JOG = {
	{ {name='Jog Rewind', keyCmd=10},              {name='Jog Forward', keyCmd=11} },
	{ {name='Jog Rewind Division', keyCmd=691},    {name='Jog Forward Division', keyCmd=692} },  -- Shift
	{ {name='Jog Previous Track', keyCmd=1272},    {name='Jog Next Track', keyCmd=1273} },       -- Track Select
	{ {name='Jog Zoom Out', keyCmd=41},            {name='Jog Zoom In', keyCmd=42} },            -- Zoom
	{ {name='Jog Zoom Vertical Out', keyCmd=43},   {name='Jog Zoom Vertical In', keyCmd=44} },   -- Shift + Zoom
}

-- touch strip parameters (selected track), cycled with the Touch Strip button
local STRIP = {
	{name='Strip Volume', objectType='VFader', trackParam='AUVOLUME'},
	{name='Strip Pan',    objectType='Knob',   trackParam='AUPAN', centre=true},
	{name='Strip Send 1', objectType='Knob',   trackParam='AUSEND1'},
	{name='Strip Send 2', objectType='Knob',   trackParam='AUSEND1', paramOffset=1},
}

------------------------------------------------------------------ hardware
local PAD = { [37]=0, [36]=1, [42]=2, [82]=3, [40]=4, [38]=5, [46]=6, [44]=7,
              [48]=8, [47]=9, [45]=10, [43]=11, [49]=12, [55]=13, [51]=14, [53]=15 }
local BANK_BUTTON = { [35]=0, [36]=1, [37]=2, [38]=3 }
local BANK_COLOUR = { [0]={127,0,0}, [1]={127,70,0}, [2]={0,127,20}, [3]={0,40,127} }
local TRIM = { [33]=3, [34]=4, [14]=9 }   -- hold + jog: OrbitChop start, end, tune
local TRIM_NAME = { [3]='OrbitChop Chop Start', [4]='OrbitChop Chop End', [9]='OrbitChop Pad Pitch' }
local REPEAT, REPEAT_LED = 11, 103        -- eight lights beside the strip: 1/4 .. 1/32T
local SHIFT, ZOOM, TRACK_SELECT, FULL_LEVEL, LEVEL_16, STRIP_BUTTON, STRIP_TOUCH = 49, 66, 13, 39, 40, 0, 78
local STRIP_CC, JOG_CC, STRIP_LED, STRIP_LEDS = 33, 100, 57, 9
local JOG_STATUS, TOUCH_BASE = 0xA2, 32     -- 0xA2: jog 1..10, touch 33..36
local STRIP_STATUS, STRIP_BASE = 0xBF, 19   -- strip parameters are CC 20..23 on channel 16

------------------------------------------------------------------ state
local held = {}            -- [hardware note] = control message sent on press
local feedback = { [0xA0]={}, [0xA1]={} }
local shift, zoom, trackSelect = false, false, false
local trimHeld, trimUsed = nil, false
local repeatRate = 4
local bank, fullLevel, level16, lastNote = 0, false, false, 36
local padNote = {}         -- [pad] = note currently sounding
local stripMode, stripValue, stripTouched = 1, {0, 64, 0, 0}, nil
local dirtyButton, dirtyPad, dirtyStrip = {}, {}, false

local function append(t, ...)
	for i = 1, select('#', ...) do t[#t+1] = (select(i, ...)) end
end

------------------------------------------------------------------ LEDs
local function functionFor(note)
	local m = MAP[note]
	if not m then return nil end
	if shift then return m[3], 0xA1 end
	return m[2], 0xA0
end

local function ledValue(note)
	if note == SHIFT        then return shift and 3 or 2 end
	if note == ZOOM         then return zoom and 3 or 2 end
	if note == FULL_LEVEL   then return fullLevel and 3 or 2 end
	if note == LEVEL_16     then return level16 and 3 or 2 end
	if note == STRIP_BUTTON then return stripMode == 1 and 2 or 3 end
	if BANK_BUTTON[note]    then return BANK_BUTTON[note] == bank and 3 or 2 end
	if note == TRACK_SELECT and not shift then return trackSelect and 3 or 2 end

	local f, layer = functionFor(note)
	if not f then return 0 end
	local kind, value = MAP[note][1], feedback[layer][note] or 0
	if kind == 'auto' then          -- value is the automation mode: 0 off, 1 read, 2+ writing
		if value >= 2 then return 4 elseif value == 1 then return 3 else return 1 end
	end
	local on = held[note] ~= nil or trimHeld == note
	if f.state and value > 0 then on = true end
	if kind == 'one' then return on and 2 or 1 end
	return on and 3 or 2
end

local function padColour(pad)
	local c = BANK_COLOUR[bank]
	if padNote[pad] then return 127, 127, 127 end
	if level16 then
		local k = (pad + 1) / 16
		return math.floor(c[1]*k), math.floor(c[2]*k), math.floor(c[3]*k)
	end
	return math.floor(c[1]/6), math.floor(c[2]/6), math.floor(c[3]/6)
end

local function appendButton(t, note)
	append(t, 0xB0, note, ledValue(note))
end

local function appendPad(t, pad)
	local r, g, b = padColour(pad)
	append(t, 0xF0, 0x47, 0x47, 0x4A, 0x65, 0x00, 0x04, pad, r, g, b, 0xF7)
end

local function appendStrip(t)
	for i = 0, 7 do append(t, 0xB0, REPEAT_LED + i, held[REPEAT] == 0xA0 and i == repeatRate and 127 or 0) end
	local value, centre = stripValue[stripMode], STRIP[stripMode].centre
	for i = 0, STRIP_LEDS - 1 do
		local level
		if centre then              -- light from the middle LED towards the value
			local at = value / 127 * (STRIP_LEDS - 1)
			local mid = (STRIP_LEDS - 1) / 2
			local lit = (i >= mid and i <= at + 0.5) or (i <= mid and i >= at - 0.5)
			level = lit and 127 or 0
		else
			level = math.floor((value / 127 * STRIP_LEDS - i) * 127)
			if level < 0 then level = 0 elseif level > 127 then level = 127 end
		end
		append(t, 0xB0, STRIP_LED + i, level)
	end
end

local LED_NOTES = { SHIFT, ZOOM, FULL_LEVEL, LEVEL_16, STRIP_BUTTON, 35, 36, 37, 38 }
for note, m in pairs(MAP) do
	if m[1] ~= 'none' then LED_NOTES[#LED_NOTES+1] = note end
end
table.sort(LED_NOTES)

local function touch()             -- LEDs are sent from the timer callback
	settriggertimer(1)
end
local function markButton(note)
	if not (MAP[note] and MAP[note][1] == 'none') then dirtyButton[note] = true end
	touch()
end
local function markAllButtons()
	for _, note in ipairs(LED_NOTES) do dirtyButton[note] = true end
	touch()
end
local function markAllPads()
	for pad = 0, 15 do dirtyPad[pad] = true end
	touch()
end

------------------------------------------------------------------ LCD (160 x 80)
-- The display takes PNG tiles wrapped in SysEx. Tiles are written uncompressed with 16
-- colours. The upper 60 rows show the current function, the lower 20 rows the status.
-- OrbitChop draws its waveform into the upper part while it is being used.
local LABEL = {
	['Play']='재생', ['Play from Beginning']='처음부터 재생', ['Play from Left Locator']='왼쪽 로케이터 재생',
	['Stop']='정지', ['Go to Beginning']='처음으로', ['Record']='녹음', ['Flashback Capture']='방금 연주 살리기',
	['Cycle']='사이클', ['Autopunch']='오토펀치', ['Rewind']='되감기', ['Forward']='앞으로',
	['Previous Marker']='이전 마커', ['Next Marker']='다음 마커', ['Rewind by Division']='조금 뒤로', ['Forward by Division']='조금 앞으로',
	['Nudge Left']='왼쪽 넛지', ['Nudge Right']='오른쪽 넛지', ['Create Marker']='마커 생성', ['Cycle Selection']='선택 영역 사이클',
	['Metronome']='메트로놈', ['Count-in']='카운트인', ['Tap Tempo']='탭 템포', ['Low Latency Mode']='저지연 모드',
	['Undo']='실행 취소', ['Redo']='다시 실행', ['Repeat Regions']='리전 반복', ['Copy']='복사', ['Delete']='삭제',
	['Quantize']='퀀타이즈', ['Dequantize']='퀀타이즈 해제', ['Note Repeat']='노트 리피트',
	['Set Left Locator']='왼쪽 로케이터', ['Set Right Locator']='오른쪽 로케이터', ['Set Punch In']='펀치 인', ['Set Punch Out']='펀치 아웃',
	['Mute']='뮤트', ['Solo']='솔로', ['Record Enable']='녹음 활성화', ['Automation Read']='오토메이션', ['Automation Touch']='오토메이션',
	['Next Track']='다음 트랙', ['Previous Track']='이전 트랙', ['Next Patch']='다음 패치', ['Previous Patch']='이전 패치',
	['Instrument Window']='악기 창', ['All Plug-in Windows']='플러그인 창', ['Mixer']='믹서', ['Smart Controls']='Smart Controls',
	['Browser']='브라우저', ['Inspector']='인스펙터', ['Piano Roll']='피아노 롤', ['Step Sequencer']='스텝 시퀀서',
	['Audio Track Editor']='오디오 편집기', ['Zoom to Fit']='화면 맞춤', ['Play or Stop']='재생/정지',
	['OrbitChop Chop Mode']='차핑 모드', ['OrbitChop Record']='차핑 녹음', ['OrbitChop Play']='차핑 재생', ['OrbitChop Delete Chop']='조각 삭제',
	['OrbitChop Note Repeat']='노트 리피트', ['OrbitChop 16 Level Tune']='16레벨 튠',
	['OrbitChop Chop Start']='조각 시작점', ['OrbitChop Chop End']='조각 끝점', ['OrbitChop Pad Pitch']='패드 음정',
	['Jog Rewind']='되감기', ['Jog Forward']='앞으로', ['Jog Rewind Division']='조금 뒤로', ['Jog Forward Division']='조금 앞으로',
	['Jog Previous Track']='이전 트랙', ['Jog Next Track']='다음 트랙', ['Jog Zoom Out']='가로 축소', ['Jog Zoom In']='가로 확대',
	['Jog Zoom Vertical Out']='세로 축소', ['Jog Zoom Vertical In']='세로 확대',
	['Strip Volume']='볼륨', ['Strip Pan']='팬', ['Strip Send 1']='센드 1', ['Strip Send 2']='센드 2',
}
local AUTOMATION = { [1]='Read', [2]='Touch', [3]='Latch', [4]='Write' }
do
	if LANGUAGE == 'auto' then
		LANGUAGE = MAC_LANGUAGE
		pcall(function()           -- 0 the Mac's language, 1 Korean, 2 English, 3 Japanese (shown in English here)
			local f = io.open(os.getenv('HOME')..'/Library/Application Support/OrbitChop/OrbitChop.settings')
			if not f then return end
			local s = f:read('*a'); f:close()
			local n = string.match(s, 'name="language" val="(%d)"') or '0'
			if n == '0' then n = string.match(s, 'name="system" val="(%d)"') end
			if n == '1' then LANGUAGE = 'ko' elseif n then LANGUAGE = 'en' end
		end)
	end
end
local function labelOf(name)
	if LANGUAGE == 'ko' and LABEL[name] then return LABEL[name] end
	return (string.gsub(string.gsub(string.gsub(name, '^OrbitChop ', ''), '^Jog ', ''), '^Strip ', ''))
end
local function word(ko, en) return LANGUAGE == 'ko' and ko or en end
local TRANSPORT = { ['Play']=true, ['Stop']=true, ['Record']=true }

-- FONT BEGIN (generated by tools/make_font.py)
local FONT_SMALL = {height=16,
["\32"]={7,''},
["\33"]={7,'00000001d0M07@1d0M07@0`0007@1d'},
["\34"]={7,'00000~h;>1R@HT'},
["\35"]={7,'00000003J0fQon7>AcAYdooBW0fP=T'},
["\36"]={7,'00000307n3mAc0>`0^@3~0cFN`_d0`04'},
["\37"]={7,'0000000OA^XgZXOL090603_BZ~cZTO@'},
["\38"]={7,'00000007P3M1g@;`2YQR~XO:3Ram;fP'},
["\39"]={7,'000007@1d0<'},
["\40"]={7,'000000X0X0M0:03@1d0M07@0d0:01d0:00X'},
["\41"]={7,'00000X02P0M02P0L07@1d0M0702P1d0h0X'},
["\42"]={7,'000000000000209b2oPOdNg0<01'},
["\43"]={7,'000000000000201d0M2on1d0M02'},
["\44"]={7,'000000000000000000000000M02P0X0]0Y'},
["\45"]={7,'0000000000000000001om'},
["\46"]={7,'000000000000000000000000]0;@'},
["\47"]={7,'00000000702P0d0L0>07@2`0h0L0:03@'},
["0"]={7,'00000002h3RQd]LKG8ei=N3GAdh~6i'},
["1"]={7,'00000006h3J02P0X0:02P0X0:02P;o@'},
["2"]={7,'0000000;i62`0L0;03P2d1h1h0l0Oo@'},
["3"]={7,'0000000;i12`0M0;0o@0X07@1e@~Ki'},
["4"]={7,'00000000N0?P6h3N2cPhh~>;ol0h0>'},
["5"]={7,'0000000;o2P0h0>03n@@~07@1e@XKh'},
["6"]={7,'00000002n1d@h0M07_Ah~M3C@dX~2i'},
["7"]={7,'0000000Oo@2`0h0M0;03P1d0~0>07@'},
["8"]={7,'00000006i3RadM>;1o@X~M3G0eh]7m'},
["9"]={7,'00000006h3RQdLL7CRdOM07@2`Ad;h'},
["\58"]={7,'000000000000001d0M000000M07@'},
["\59"]={7,'000000000000001d0M000000M02P0X0]0Y'},
["\60"]={7,'0000000000000]0]0l0l0;@0]02d0;@'},
["\61"]={7,'0000000000000000;oh0000;oh'},
["\62"]={7,'000000000001h07P0?00l0N0N0N0N'},
["\63"]={7,'0000000;h53P0~0N0?0;02`000;@2d'},
["\64"]={7,'00000002n3QebnZcZXZZ:ZcWOXh42o'},
["A"]={7,'00000002d0^0>`7=2SPXX?o70f`>h2`'},
["B"]={7,'0000000Oi7BadMM;7oAdMM3W@idMOm'},
["C"]={7,'00000002nBdDh0M07@1d0M03P0]52n@'},
["D"]={7,'0000000Oi7BadMM3W@id>M3WAed~Oi'},
["E"]={7,'0000000?oCP0h0>03odh0>03P0h0?oP'},
["F"]={7,'0000000;oRP0X0:02odX0:02P0X0:'},
["G"]={7,'00000002n3PAd0~0;02am~3G@dhM6n'},
["H"]={7,'0000000M7GAedMM7GoedMM7GAedMM7@'},
["I"]={7,'0000000?o0M07@1d0M07@1d0M07@Oo@'},
["J"]={7,'00000003n02P0X0:02P0X0:03QAdKh'},
["K"]={7,'0000000M7WCQf`Nd7l1o@M~7GQd~M3P'},
["L"]={7,'0000000>03P0h0>03P0h0>03P0h0?oP'},
["M"]={7,'0000000M7GReh]NKGIfc>~3[0j`>~3P'},
["N"]={7,'0000000N7GaemMNWG]eg]M[GGedmM;@'},
["O"]={7,'00000007m3RadML3K0j`>L3GAdh~7m'},
["P"]={7,'0000000?i3Add>=3SBdod=03@0d0='},
["Q"]={7,'00000007m3Ra`ML3K0j`>L3GAdh~7m03`'},
["R"]={7,'0000000Oi7BadMM7GBeohMM7CQd]M3P'},
["S"]={7,'00000006n7PAd0>00]00h07@0j@]Ki'},
["T"]={7,'0000000_oPM07@1d0M07@1d0M07@1d'},
["U"]={7,'0000000M7GAedMM7GAedMM7GA`h~6i'},
["V"]={7,'0000000h3[0idM>;2SP~d7]0o0;P1d'},
["W"]={7,'0000000h2n0ZWJ]g[^ij]OOGcdh~>;'},
["X"]={7,'0000000~3SA`~h3~0^0;P3l2gPh~~3P'},
["Y"]={7,'0000000~3WA`Xh3~0^07@1d0M07@1d'},
["Z"]={7,'0000000Oo@2d0h0]0N0;07P3`1d0_oP'},
["\91"]={7,'00000Ol7@1d0M07@1d0M07@1d0M07@1d0Ol'},
["\92"]={7,'00000@0=02P0M03P0~07@0h0700d0:01`'},
["\93"]={7,'00000od0M07@1d0M07@1d0M07@1d0M07@od'},
["\94"]={7,'00000102h1k@h~H2@'},
["\95"]={7,'000000000000000000000000000000001om'},
["\96"]={7,'00000X07P05'},
["a"]={7,'000000000000_T8:02`OlN772ael;V'},
["b"]={7,'0000000=03@0kd>;3Add==3CAdh~9m'},
["c"]={7,'000000000000;h;A3P0d0=03P0]42n'},
["d"]={7,'00000000701`O~>;7Aa`LL77A`h~7f'},
["e"]={7,'000000000000KT>;7AeomL07@0h42n'},
["f"]={7,'00000000_@L0_i6e0~0;02`0~0;02`'},
["g"]={7,'000000000000O~>;7Aa`LL73R`O~0;17P_P'},
["h"]={7,'0000000M07@1kdO;7AadMM7GAedMM7@'},
["i"]={7,'000007@1d000_@0d0=03@0d0=03@Oo@'},
["j"]={7,'000007P1h000_P0h0>03P0h0>03P0h0>0n'},
["k"]={7,'0000000=03@0d]=]3n0o@?h3K@dl=7P'},
["l"]={7,'0000000;d0M07@1d0M07@1d0M07@0_@'},
["m"]={7,'000000000002^]]fZMZWJYfZMZWJYfP'},
["n"]={7,'000000000000gdN;7AedMM7GAedMM7@'},
["o"]={7,'000000000000OT>;7Ae`=L3GAdh~7m'},
["p"]={7,'000000000000Wd>;3Add==3CAdh~>m3@0d'},
["q"]={7,'000000000000OH>;7Aa`LL77A`h~7k01`0L'},
["r"]={7,'000000000000Ym;PB`0~0;02`0~0;'},
["s"]={7,'000000000000Kh:13P0^02m06aP];m'},
["t"]={7,'00000102P0X0ol2P0X0:02P0X0;00_'},
["u"]={7,'000000000001dMM7GAedMM7GAdh]7g'},
["v"]={7,'000000000002`>M7CR`~h7]0o0;P1d'},
["w"]={7,'000000000003WKYf[Zim]O?Gcdh~>;'},
["x"]={7,'000000000001dM::1k@;P2h1g@h~]7P'},
["y"]={7,'000000000001`>=7BR`LX3M0[07P1d0~1m'},
["z"]={7,'000000000000ol0?0;@7P3d1h0l0?o'},
["\123"]={7,'000002l1d0L0701`0~1m02`0L0701`0M02l'},
["\124"]={7,'00000201d0M07@1d080000P0M07@1d0M07@'},
["\125"]={7,'00001n01d0=03@0d0:01m0h0=03@0d0M1n'},
["\126"]={7,'00000000000000002d2WJTO@'},
["°"]={7,'00000002h2RPd~>:1^'},
["±"]={7,'0000000000M07@1d;oh7@1d041om'},
["−"]={7,'0000000000000000001ZY5E'},
["∞"]={7,'00000000000000406VV32QdVRT'},
["가"]={14,'000000000000;@000]0Oobd00?;@01h]00;Bo@1h;@0^0]0KP2d2d0;@000]0002d000;@'},
["각"]={14,'000000000000;@3ol]003bd00N;@07`_`1m2d1o@;@6@0]000000?oo@000]0002d000;@000D'},
["감"]={14,'000000000000;@7ol]003Rd00];l0;P]0;h2d2i0;@000003ood0>0;@0h0]03ood'},
["그"]={14,'00000000000000000007ood000;0000~0002`000?0000h0007P000M0?ooo`'},
["금"]={14,'000000000000001ool0002`000;0000l0oooo00000000007ood0M0;@1d0]07ood'},
["기"]={14,'0000000000003P000>0Oo`h00?3P00h>00;@h01h3P0N0>0KP0h2d03P000>0000h0003P'},
["꺼"]={14,'0000000000002`000;0_kh~0;3R`0h>;07Aol0l;2`;@h;0D;@~01h2`020;0000~0002`'},
["끔"]={14,'000000000000002o_m00>1d00h7@07@]0oooo00000000007ood0M0;@1d0]07ood'},
["끝"]={14,'000000000000002o_m00>1d01h7@07@]0oooo000001oom07P000Ooo@1h0007ood'},
["넛"]={14,'0000000001h03P7P0>0N00h1h;oP7P0>0N0Eh1ooWP00N>002dh00OP00;gd07h2m0500@'},
["노"]={14,'000000000000000h0003P000>0000h0003P000?oo@00~0002`000;00?ooo`'},
["녹"]={14,'0000000000N0001h0007P000N0001oom003`03oool0000000000Ooo@000]0002d000;@'},
["놈"]={14,'0000000000N0001h0007P000Ooo@00l0003`03oool000007ood0M0;@1d0]07ood'},
["다"]={14,'000000000000;@000]0OoRd1d0;@7@0]0M02oAd0;@7@0]0M0Fd1on[@000]0002d000;@'},
["대"]={14,'000000000002f`00;K0Om]~1d2f`7@;K0M0_l1d2f`7@;K0M5]~1ojf`00;K000]~0002`'},
["되"]={14,'0000000000002`000;0;oh~0~02`2`0;0;00~0_ob`07@;00M1~2ooj`000;0000~0002`'},
["뒤"]={14,'0000000000002`2on;0;00~0~02`2`0;0;oh~000F`;oo[00N0~01h2`07P;00N0~0002`'},
["드"]={14,'000000000000000ool03P000>0000h0003P000?oo@00000000000000?ooo`'},
["디"]={14,'0000000000003P000>0Oo`h1h03P7P0>0N00h1h03P7P0>0N0Eh1ooWP000>0000h0003P'},
["라"]={14,'000000000000;@7od]007Bd00M;@01d]0OoBoAd0;@7@0]0M0Fd1on[@000]0002d000;@'},
["랙"]={14,'000000000001f`7oGK00MM~1oeo`7@7K0M1M~1ojf`002F000000;oo`000;0000~0002`'},
["러"]={14,'0000000000003P7od>007@h00M3P01d>0OoKh1d03P7@0>0M0Dh1onSP000>0000h0003P'},
["레"]={14,'000000000000id7o3W@0L>M01`id073W@OmnM1h0id7P3W@N1NM1oiid003W@00>M0001d'},
["로"]={14,'000000000000000ool0002`000;00ool03P000>0000oon003`000?00?ooo`'},
["롤"]={14,'0000000000Ooo0000~07oo`0M0001oom003`03oool000007ood0007@1oom07@000OooP'},
["륨"]={14,'0000000000Ooo0000~07oo`0N0001h0007ood00000?ooo`0~>00Ooo@1d0]07ood'},
["른"]={14,'0000000000Ooo0000~0002`0Ooo01h0007ood0000000000oooo000001h0007ood'},
["리"]={14,'0000000000003P7oh>007Ph00N3P01h>0OoPh1d03P7@0>0M0Eh1ooWP000>0000h0003P'},
["마"]={14,'000000000000;@7oh]0M3Rd1d>;@7@h]0M3RoAd>;@7@h]0M3Rd1on;@000]0002d000;@'},
["맞"]={14,'000000000000;@7oh]0M3Rd1d>;l7@h]0OoRd000;@000002oo`001n000OP01_n@0_TKd0@01'},
["메"]={14,'000000000000id7ocW@N;>M1h~id7RoW@N;>M1h~id7RcW@N;>M1olid003W@00>M0001d'},
["면"]={14,'0000000000003P7oh>0N3oh1h>3P7Ph>0N3oh1on3P000>0000h07@100M0001ool'},
["모"]={14,'000000000000001oom07P2d0N0;@1h0]07P2d0Ooo@00l0003`000?00?ooo`'},
["뮤"]={14,'000000000000000oom03P1d0>07@0h0M03ood0000000000oooo02`~00;2`00~;002`~0051@'},
["믹"]={14,'0000000000003P7ol>0N2`h1h;3P7P~>0N2`h1oo3P000>000000;ooP000>0000h0003P0005'},
["반"]={14,'000000000000;@7@h]0M3Rd1on;l7@h]0M3Rd1on;@000]0001P0;0000~0002ood'},
["방"]={14,'000000000000;@7@h]0M3Rd1on;l7@h]0M3Rd1on;@000H00[n@0?@O01h0M03d7`02_h'},
["벨"]={14,'0000000001TXj`7CS[0On>~1doj`7CS[0On>~000j`0Ooo0000~07oo`0M0001oom'},
["복"]={14,'000000000050501h0]07ood0N0;@1oom003`000?00?ooo`00000Ooo@000]0002d0006@'},
["볼"]={14,'000000000040101h0]07ood0N0;@1oom003`03oool000007ood000;@1oom07@000OooP'},
["부"]={14,'000000000090601h0]07ood0N0;@1h0]07ood0000000000oooo00?0000l0003`000?'},
["브"]={14,'000000000000000h0~03P2`0?oo00h0~03P2`0>0;00ool0000000000?ooo`'},
["사"]={14,'00000000000@;@0?0]00l2d03P;@0>0]02m2o@N~;@3`m]1m1nd2@0K@000]0002d000;@'},
["삭"]={14,'00000000001@;@0?0]00h2d07`;l1jP]0N3fd2P2[@000003ood000;@000]0002d0006'},
["살"]={14,'00000000003`;@0?0]01h2d0;d;l2jh]0n1jd1@0500oom0002d000;@0oom03ood'},
["생"]={14,'000000000001f`0I7K01dM~07Ao`0]7K0KHM~2P4f`000;00Kn@07P7P0~0;01h1h01_j'},
["서"]={14,'00000000000@3P0;0>00~0h03P3P0?0>01mOh0N]3P3`m>0m1lh2@0CP000>0000h0003P'},
["선"]={14,'00000000000@3P0;0>00~0h03aoP0OP>07WPh1l;cP:06>0000h07@1@0M0001ool'},
["성"]={14,'0000000000003P060>00~0h02aoP0O@>0KGTh2T2SP000:00Kn@0;P;P0~0?02h1h01_i'},
["세"]={14,'000000000000id0I3W@1d>M07@id0M_W@2h>M0>`id2bSW@]7^M2P:id003W@00>M0001d'},
["센"]={14,'000000000060j`0M3[01`>~0;Kj`0j3[0;=>~2d]j`:0W[000>~07P2`0N0001oom'},
["션"]={14,'0000000000003P0;0>00~?h03`3P0OCn07[Ph1l;SP:05>0000h07@000M0001ool'},
["소"]={14,'0000000000000000~0003`000O@007[@06h;T0n07d10X1003`000?00?ooo`'},
["솔"]={14,'0000000000050000l001Oi@0n@K`00D1003`03oool000007ood000;@1oom07@000OooP'},
["스"]={14,'0000000000000000~0003`000O@007[@06h;T0n07d10010000000000?ooo`'},
["시"]={14,'00000000000@3P0;0>00~0h03`3P0?0>01m0h0>]3P3dm>0m0lh2@0CP000>0000h0003P'},
["실"]={14,'0000000000003P0;0>00~0h07h3P1ii>0^1lh1@0000_on0000h0003P0_on02ool'},
["아"]={14,'000000000000;@0_@]0>7Bd1d>;@;0~]0~2boB`;;@7@h]0>7Bd0Kd;@000]0002d000;@'},
["악"]={14,'000000000000;@1_@]0N7Bd2`;;l;0~]0N7Rd0Kd;@000]000000?oo@000]0002d000;@000D'},
["앞"]={14,'000000000000;@1_@]0N7Rd2`;;l;0~]0N7Rd0Kd;@000007ooh02`~00;2`07ooh'},
["역"]={14,'0000000000003P0_P>0>3oh1d7CP7@M>0>3oh0;h3P000>000000;ooP000>0000h0003P0005'},
["연"]={14,'0000000000003P1_P>0>7oh1d;CP7@~>0>3oh0Kd3P000>0000h07@000M0001ool'},
["영"]={14,'0000000000003P0_P>0>3oh1d7CP7@M>0>3oh0;h3P000>00Kn@07P7P0~0?01h1h01_i'},
["오"]={14,'0000000000000006n@02d7P0>0;01d0M07P2`0;@N006n@003`000?00?ooo`'},
["왼"]={14,'0000000000002`0Kh;07Qh~0~2b`1hN;01oP~00h6`;oo[0000~07@2`0M0001oom'},
["우"]={14,'000000000000000;oP03d6`0N07@0m1~00_n@00000?ooo`02`000;0000~0002`000;'},
["운"]={14,'00000000001_X00]1h07P2d0N0;@0]1h00Kj000000?ooo`02`00M;001dH007ooh'},
["웃"]={14,'00000000002oh00m1l07P2d0?@O00;oP000003oool00X0003`000?@002[@01h7P0Y02`'},
["으"]={14,'0000000000000006n@02d7P0N0;01d0M07P2`0;@N006n@0000000000?ooo`'},
["음"]={14,'00000000002oh00m1l07P2d0?@O00;oP000003oool000007ood0M0;@1d0]07ood'},
["이"]={14,'0000000000003P0_P>0;7@h1d;3P7@~>0]2dh1d;3P7@~>0;7@h0;h3P000>0000h0003P'},
["인"]={14,'0000000000;h3P3Qh>0M2dh2d7CP7@]>0>7Ph0;h3P000>0000h07@000M0001ool'},
["작"]={14,'000000000000;@7od]00;Bd01h;l0OP]0;Wfd3h2[@000403ood000;@000]0002d0005'},
["재"]={14,'000000000001f`007K0OmM~02af`0>7K01dOl0?Qf`2gGK0^7]~2P6f`007K000M~0002`'},
["저"]={14,'0000000000003P000>0OoPh00M3P02`>00N?h07h3P1mh>0O2hh2P2SP000>0000h0003P'},
["전"]={14,'0000000000003P3oh>007@h00~3P0;Sn01o0h0_OCP;P:>0400h07@2@0M0001ool'},
["점"]={14,'0000000000003P3oh>00;@h01hoP0O`>0KWdh2d2SP000001ooh07@3P0M0>01ooh'},
["정"]={14,'0000000000003P3oh>00;@h01hoP0O`>0;Wdh2h2SP000500Kn@07P;P0~0?01h2h01_i'},
["제"]={14,'000000000000id7oCW@0]>M01did073W@0YnM0;did1ggW@N3^M1P0id003W@00>M0001d'},
["조"]={14,'00000000000000000003oo@001d001o@06mKh0n06P00X0003`000?00?ooo`'},
["주"]={14,'000000000000000ooh000?0002d006oT0;iKm0T01P?ooo`02`000;0000~0002`000;'},
["즈"]={14,'00000000000000000003ooP000l000;@007i00Ke^@3h0O0400000000?ooo`'},
["지"]={14,'0000000000003P000>0?o`h00>3P01d>00?0h02m3P0]]>0;@^h2d0CP000>0000h0003P'},
["짐"]={14,'0000000000003P7oh>00;@h01l3P0Od>0;fhh3h2SP000001ooh07@3P0M0>01ooh'},
["집"]={14,'0000000000003P7oh>00;@h01l3P0Od>0KVhh2h2SP0M0>01d0h07ooP0M0>01ooh'},
["쪽"]={14,'000000000000002o_l00]3P0Kh^07eK_@47`H00?00?ooo`00000Ooo@000]0002d000;@'},
["차"]={14,'0000000000Oh;@000]0002d2on;@02d]00?2o@2h;@0O`]07Wfd2h7[@500]0002d000;@'},
["창"]={14,'0000000000?l;@000]0OoRd00];l07P]01oBd1nK[@6@5000[n00?@O01h0M03d7`02oh'},
["처"]={14,'0000000000Ol3P000>0000h1on3P01d>00;0h01hoP0O`>07gdh2l7cP601>0000h0003P'},
["축"]={14,'00000000002od0000007ooP006h01KoY0;T6X00000?ooo`03`00Ooo@000]0002d000;@'},
["춤"]={14,'00000000002od0000007ooP006d01[ki0:T1X00000?ooo`03`00Ooo@1d0]07ood'},
["취"]={14,'0000000000;n2`000;0;od~00O2`07d;02oT~1nGf`101K0_on~01h2`07P;00N0~0002`'},
["치"]={14,'0000000000?l3P000>0000h1on3P01h>00?0h02m3P1m]>0_@]h1P0CP000>0000h0003P'},
["카"]={14,'000000000000;@000]0Oofd00;K@00~]0OoRo@0l;@0O@]0KP2d1h0;@000]0002d000;@'},
["커"]={14,'0000000000003P000>0Oodh00;CP00~>0Oo_h00l3P0O@>0Kd0h1h03P000>0000h0003P'},
["케"]={14,'000000000000id003W@?oNM00~id02cW@?onM02`id0]3W@K@>M1d0id003W@00>M0001d'},
["켜"]={14,'0000000000003P000>0Oodh007oP00X>0Oo0h00ioP0N0>0KP0h1d03P000>0000h0003P'},
["퀀"]={14,'0000000000002`2oo;000~~0_ob`00>;0_on~00h2`03Wo0000~0;00@0~0002oom'},
["클"]={14,'000000000000001oom0002d0Ooo0000l0oooo000001oom0002d0Ooo@1d0007@000OooP'},
["타"]={14,'000000000000;@7oh]0M02d1d0;@7@0]0OoRoAd0;@7@5]0OoZd000;@000]0002d000;@'},
["택"]={14,'000000000001f`7oWK0N0M~1h1f`7oGo0N1M~1ojf`007K0005D0;oo`000;0000~0002`'},
["탭"]={14,'000000000001f`7oWK0N0M~1oeo`7P7K0N1M~1ojf`000001d0~07oo`0M0;01ool'},
["터"]={14,'0000000000003P7od>0M00h1d03P7@0>0Oo?h1d03P7@0>0M0Dh1onSP000>0000h0003P'},
["템"]={14,'000000000000i`7oCW0M0>L1ogi`7@3W0M1NL1oii`003W01ool07@2`0M0;01ool'},
["텝"]={14,'000000000000i`7oCW0M0>L1ogi`7@3W0M1NL1oii`000001d0~07oo`0M0;01ool'},
["토"]={14,'000000000000000ool03P000>0000ool03P000>0000oom003`000?00?ooo`'},
["튠"]={14,'0000000000Ooo01h0007P000Ooo01h0007ood00000?ooo`0>;00Mh~01d0007ooh'},
["트"]={14,'000000000000000ool03P000>0000ool03P000>0000oom0000000000?ooo`'},
["패"]={14,'000000000000f`003K0ooM~1edf`7GCo0MM=~1edf`3GCK0=MM~7onf`003K000=~0002`'},
["팬"]={14,'000000000000j`?og[000>~1ddo`3CC[0==N~3onj`003[0009L07P000N0001oom'},
["펀"]={14,'0000000000003P;on>0000h0~>3P2`jn0;3Ph3ooWP000>0000h07@3P0M0001ool'},
["펙"]={14,'000000000000Y`?obW0MM:L0egi`3GBW0=M:L3omY`002W000000;oo`000;0000~0002`0005'},
["편"]={14,'0000000000003P;on>0000h0~M_P2ad>0;7Kh0~M3P?onN0000h07@3P0M0001ool'},
["포"]={14,'000000000000001oom0000003P~00>2`00h;00_ooP00h0003P000>00?ooo`'},
["플"]={14,'000000000000002oon00h;003P~02oon0oooo00000000007ood000;@1oom07@000OooP'},
["피"]={14,'0000000000003P;oo>0000h0~;3P2`~>0;2`h0~;3P2`l>0;omh3oT3P000>0000h0003P'},
["핑"]={14,'0000000000003P;oo>0;3`h0~>3P2`h>0;3Ph3ookP000>00Kn@0;P;P0~0?02h2h01_i'},
["해"]={14,'000000000001f`3o7K000M~3omf`007K07hM~1dio`;2gK0M>M~0OQf`007K000M~0002`'},
["행"]={14,'0000000000Odj`003[0oo^~0OTj`3Rco0>;>~0OTj`002K0000401_n00]0O02d1l01_n'},
["화"]={14,'0000000000007@1odM0001d3oog@1_TM0>2ad0h;7m1_TM00~1d03`G@?on]0001d0007@'},
["확"]={14,'0000000000Om7@000M0_omd0Ki7@3P~O`>2ad0Km7@0;1M0ooi@0?oo@000M0001d0001'},
["활"]={14,'0000000000Om7@;ooM0001d0Kn7@3P]O`7oQd02`G@?onI03ood0007@0oom03P000?ooP'},
}
local FONT_BIG = {height=28,
["\32"]={12,''},
["\33"]={12,'000000000000000000000;h00;h00;h00;h007h007d007d007d007d007d003d003`0000007d00;h00;l007d'},
["\34"]={12,'00000000000000002l?P2l?P2l?P1h?@1h;@1h;@'},
["\35"]={12,'000000000000000000000:6P0O7`0^;P0^;P?oon?oon0l?01lO01lO01hN0_ooloooh3dm03dm03al07al07Qh'},
["\36"]={12,'000000000000000003`003`00_n@3ko`;Sf`;S`0;c`07o`02oi00Ko@03kd03bh03bh43bh>3gd?ooP2on007`003`001@'},
["\37"]={12,'000000000000000000007i00Oo@N^?Plm;Rd^?GPOoO0;i]001h003`00;@00NKd0mom2fl^7RhN?2l^]1om00Od'},
["\38"]={12,'000000000000000000001_@03od07bh0;Qh0;bh07gd02oP01o1@7oCd?[gdO3od^1o`^0_P^0?`OA_h?onm2oPZ'},
["\39"]={12,'000000000000000007d007d007d007`003`003`'},
["\40"]={12,'0000000000000000007`00_001m007h00;`00O@00_000n000n001n001m001n000n000o000_@00?P00;`003h001m000O0007`'},
["\41"]={12,'00000000000000003d001m000O@00;`003h001m000n000_000_000_@00O@00_@00_000o001n002l003h00;`00O@01m003d'},
["\42"]={12,'00000000000000000000000000000000000007`013`@7Sbd;ooh0_n01_n@;kkh7Cad13`@07`'},
["\43"]={12,'00000000000000000000000000000000000001@007d007d007d007d0OoomOoom07d007d007d007d002P'},
["\44"]={12,'00000000000000000000000000000000000000000000000000000000000000000000000007T00?h00;l001l001h00Kd03o@02i'},
["\45"]={12,'0000000000000000000000000000000000000000000000000000;ooh;ooh'},
["\46"]={12,'0000000000000000000000000000000000000000000000000000000000000000000007d00?l00?l007d'},
["\47"]={12,'0000000000000000003h007d00;`00?P00O@00_000n001m002h003d007`00;P00?@00_000n001m002l003h007d00;`'},
["0"]={12,'000000000000000000000Ki01oo@3h?`7d7d;P7h?P?l?P^l?Afl?CQl?KBl?^2l?l2l;d2h7d3d3h;`1oo@0Ki'},
["1"]={12,'0000000000000000000007l02ol07jl022l002l002l002l002l002l001l001l001l001l001l001l02ool2ool'},
["2"]={12,'000000000000000000001_i0;ooP:@Kd407d003h007d00;d00?`00_@02n007l00?d00_@02n007l00;ooh;ooh'},
["3"]={12,'000000000000000000001_i07ooP6@Kd007h003h007d00O`0Oo@0On000K`003h002l002l003h>@Od?ooP6oi'},
["4"]={12,'0000000000000000000000_P00oP02oP07_P0;OP0N?P0m?P2l?P3d?P;`?POP?POoonOoon00?T00?P00?P00?P'},
["5"]={12,'000000000000000000002oo`3oo`3h003d003d003d007oi07ooP1@Od007h003h003h003h007d=@O`?oo@6oh'},
["6"]={12,'0000000000000000000006nP0_od1n1D3l007d00;`00;fn0;oo`?m;h?d3l;`2l;`2l;`2l7d3h3l;d1ooP0Ki'},
["7"]={12,'00000000000000000000?ooh?ooh007h00;d00?`00OP00_@00o001n002l003h007d00;`00?P00O@00_000n'},
["8"]={12,'000000000000000000000Ki02ooP7h;d;`3h;`3h;`3h7h;d1oo@1oo@7h;d;`3h?P2l?P2m?`2l;h;h3oo`0[n'},
["9"]={12,'000000000000000000000Ki02oo@7h?`;`7d?P3h?P2h?P3l;`7l;h;l3onh0_Vh003h007d00;`2@_@3on02oT'},
["\58"]={12,'000000000000000000000000000000000000000007d00?h00?h007d000000000000007d00?h00?h007d'},
["\59"]={12,'000000000000000000000000000000000000000007d00?h00?h007d0000000000000000007T00?h00;l001l001h00Kd03o@02i'},
["\60"]={12,'00000000000000000000000000000000007m00Od01o@07m00O`02o00;l007m001o@00Od007m001o@00Od007m'},
["\61"]={12,'00000000000000000000000000000000000000000000OoomOoom000000000000OoomOoom'},
["\62"]={12,'00000000000000000000000000000000Od007m001o@00Od003m000oP00?h00Od01o@07m00Od01o@07m00Od'},
["\63"]={12,'000000000000000000001_h0;oo@:@OP40;`00;`00?`00_P02o00;m00?d00?P00?P0000007P00?h00?h007P'},
["\64"]={12,'000000000000000000000;n@1ood3m7l;`1m?QnmO7omO;Rm^?@m^?@m^?@m^?@mO?RmO;om?RmY;d003m0D1ood06oT'},
["A"]={12,'000000000000000000000;h00?h00Ol00N]00^^00mO01l?01l?@2h;P3d7`7ood;ooh;P2h?@2lO@1m_00no00o'},
["B"]={12,'00000000000000000000;oi0;ooP;`;d;`3h;`3h;`3h;`;`;oo@;ooP;`7h;`2m;`1m;`1m;`2m;`7l;ood;on'},
["C"]={12,'0000000000000000000006oT0_oh2n1X7h00;d00;`00?`00?P00?P00?P00?`00;`00;d007h002n0~0_ol06oT'},
["D"]={12,'00000000000000000000;oi0;oo@;`Od;`7h;`2l;`2l;`1m;`1m;`1m;`1m;`1m;`2l;`2l;`7h;`Od;oo@;oi'},
["E"]={12,'000000000000000000007ool7ool7d007d007d007d007d007ooh7ooh7d007d007d007d007d007d007oom7oom'},
["F"]={12,'000000000000000000003oom3oom3h003h003h003h003h003ooh3ooh3h003h003h003h003h003h003h003h'},
["G"]={12,'000000000000000000000;nT1ooh7m1X;d00?P00OP00O@00O@00O@olO@olO@2lOP2l?P2l;d2l7m2l1ooh0Kn@'},
["H"]={12,'00000000000000000000;`3h;`3h;`3h;`3h;`3h;`3h;`3h;ooh;ooh;`3h;`3h;`3h;`3h;`3h;`3h;`3h;`3h'},
["I"]={12,'000000000000000000003oo`3oo`07d007d007d007d007d007d007d007d007d007d007d007d007d0;ooh;ooh'},
["J"]={12,'000000000000000000000_o`0_o`00;`00;`00;`00;`00;`00;`00;`00;`00;`00;`00?P00?P:@_@?on06oX'},
["K"]={12,'00000000000000000000;`2m;`7h;`?`;`_@;bn0;gh0;od0;oP0;o`0;oh0;fm0;`o0;`_@;`?`;`;h;`3l;`1n'},
["L"]={12,'000000000000000000007d007d007d007d007d007d007d007d007d007d007d007d007d007d007d007oom7oom'},
["M"]={12,'00000000000000000000?`3l?d7l?d7l?h;l?~?l?]Nl?MMl?J]l?Kil?GelOCamO@1mO@1mO@1mO@1mO@1mO@1m'},
["N"]={12,'00000000000000000000;h2h;l2h;m2h;n2h;o2h;_Bh;[Bh;WRh;Sbh;Rfh;Rjh;Qnh;Pnh;P_h;POh;P?h;P;h'},
["O"]={12,'000000000000000000000Ki02ooP7h;d;`3h?P2l?P2lO@1lO@1mO@1mO@1mO@1l?P2l?P2l;`3h7h;d2ooP0Ki'},
["P"]={12,'00000000000000000000;oj0;ood;`7l;`1m;`1m;`1m;`2m;`;l;ood;oj0;`00;`00;`00;`00;`00;`00;`'},
["Q"]={12,'000000000000000000000Ki02ooP7h;d;`3h?P2l?P2lO@1lO@1mO@1mO@1mO@1l?P2l?P2l;`3h7h;d2ooP0Ko000OP007h'},
["R"]={12,'00000000000000000000;oi0;ooP;`;h;`3l;`2l;`2l;`3l;`;h;ood;oo@;`n0;`_@;`?P;`;d;`7h;`3m;`1n'},
["S"]={12,'000000000000000000000Kn@3ood;h1T?`00?`00;d003m000_T006n000Od007l002m002mD02lN@;hOood1_j'},
["T"]={12,'00000000000000000000_oon_oon07d007d007d007d007d007d007d007d007d007d007d007d007d007d007d'},
["U"]={12,'00000000000000000000;`3h;`3h;`3h;`3h;`3h;`3h;`3h;`3h;`3h;`3h;`3h;`3h;`3h;d7d7h;`2ooP0Ki'},
["V"]={12,'00000000000000000000o00n_@1mO@2m?P3l;`3h;d7d7d;`3h;`2l?P1mO@1m_00n_00_n00Om00?l00?h00;h'},
["W"]={12,'00000000000000000000n00_^00^_00n_00n_3`nO7emOKemOKim?Oml?^^l?^^l;mOl;mOh;l?h;h;h7h;d7d7d'},
["X"]={12,'00000000000000000000O@1m?`3l7d7d3h;`1mO@0n_00Om00?l00;h00?l00On00n_02mOP3h;`;d7h?P2l_@1n'},
["Y"]={12,'00000000000000000000_01nOP2m;`3h7d;`2l?P1mO00^^00?l00;h007d007d007d007d007d007d007d007d'},
["Z"]={12,'00000000000000000000?ool?ool007l00;d00OP00o@02n003l00;d00O`00o@01n003m00;h00?`00OoomOoom'},
["\91"]={12,'00000000000000000ood0ood0n000n000n000n000n000n000n000n000n000n000n000n000n000n000n000n000n000ood0ood'},
["\92"]={12,'0000000000000000:P007`003d002l001m000n000_000O@00?P007`003d002h001l000n000_000O@00?P00;`007d002X'},
["\93"]={12,'00000000000000007oo07oo000_000_000_000_000_000_000_000_000_000_000_000_000_000_000_000_000_07oo07oo'},
["\94"]={12,'000000000000000006T00?l00_n01n_@3h;`;`3hO@1m'},
["\95"]={12,'000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000?ool?ool'},
["\96"]={12,'0000000000005D007m000o@00;d001D'},
["a"]={12,'0000000000000000000000000000000000001_i07ooP7@;`007d00Gd1_od7o[d;d3d?P3d?P7d?dOd7okd1_BT'},
["b"]={12,'0000000000000000;`00;`00;`00;`00;`00;bn0;koP;m;d;d3h;`2l;`2l;`2l;`2l;`2l;d3h;m;d;koP6Rn'},
["c"]={12,'00000000000000000000000000000000000006nP0_oh2n1X3h007d00;`00;`00;`007d007h002m1X0ooh0:oP'},
["d"]={12,'0000000000000000003h003h003h003h003h0_Sh2okh7hOh;`7h?P3h?P3h?P3h?P3h?P3h;`7h7hOh2okh0_RT'},
["e"]={12,'0000000000000000000000000000000000000Ki02ooP7h;d;`3h?P2l?ool?ool?P00?P00;`007i1h1ooh0Kn@'},
["f"]={12,'000000000000000001_d07oh0;dD0;`00;`0;ooh;ooh0;`00;`00;`00;`00;`00;`00;`00;`00;`00;`00;`'},
["g"]={12,'0000000000000000000000000000000000000_VT2ooh7hOh;`7h?P3h?P3h?P3h?P3h?`7h;hOh3ooh0_Wd007d00;`6@_P7oo02_h'},
["h"]={12,'0000000000000000;`00;`00;`00;`00;`00;bn0;koP;m;d;d3h;`3h;`3h;`3h;`3h;`3h;`3h;`3h;`3h;`3h'},
["i"]={12,'00000000000007d00;h00;h007d0000000002oh02oh003h003h003h003h003h003h003h003h003h0;ooh;ooh'},
["j"]={12,'00000000000002h007l007l002h0000000002ol02ol002l002l002l002l002l002l002l002l002l002l002l057l0;od06n@'},
["k"]={12,'00000000000000007d007d007d007d007d007d7l7dOd7eo@7gm07od07o`07oh07om07eo07d_P7d?d7d7l7d2n'},
["l"]={12,'00000000000000002od02od007d007d007d007d007d007d007d007d007d007d007d007d007d007d003oh01oh'},
["m"]={12,'000000000000000000000000000000000000JOGdOoolOWhmO7dmO7dmO7dmO7dmO7dmO7dmO7dmO7dmO7dmO7dm'},
["n"]={12,'0000000000000000000000000000000000006Rn0;ko`;m;d;d3h;`3h;`3h;`3h;`3h;`3h;`3h;`3h;`3h;`3h'},
["o"]={12,'0000000000000000000000000000000000000Ki02ooP7h;d;`3h?P2l?P2l?P2l?P2l?P2l;`3h7h;d2ooP0Ki'},
["p"]={12,'0000000000000000000000000000000000006Rn0;koP;m;d;d3h;`2l;`2l;`2l;`2l;`2l;d3h;l;d;koP;bn0;`00;`00;`00;`'},
["q"]={12,'0000000000000000000000000000000000000_RT2okh7hOh;`7h?P3h?P3h?P3h?P3h?P3h;`7h7h?h2okh0_Sh003h003h003h003h'},
["r"]={12,'0000000000000000000000000000000000001TOh2jom2oPI2n002m002l002l002l002l002l002l002l002l'},
["s"]={12,'0000000000000000000000000000000000000Kn@2oo`7h5P7h003n@01om00KoP01_d00;h403h;D;h;oo`1_i'},
["t"]={12,'0000000000000000000006@00?@00?@00?@0;ood;ood0?@00?@00?@00?@00?@00?@00?@00?P00?`D0;od01_T'},
["u"]={12,'000000000000000000000000000000000000;`3h;`3h;`3h;`3h;`3h;`3h;`3h;`3h;`3h;`7h7hOh3okh0_RT'},
["v"]={12,'000000000000000000000000000000000000O@1n?P2m;`3l7d7h3h;d2l?`1m?P0nO@0__00On00?m00;l007h'},
["w"]={12,'000000000000000000000000000000000000n00_^7d^_7dnO;hmO?hm?Oml?^^l?^^l;mOh;l?h7l?d7h;d3d7`'},
["x"]={12,'000000000000000000000000000000000000OP2m;d7h3l?`1n_@0_n00?l00;h00Om00^^01lO@3h;`;`3hOP2m'},
["y"]={12,'000000000000000000000000000000000000OP1m?`2l7d3h3h7d2l;`1m?P0^?@0OO00?^00;m003l003h007d00;`04?P0;o00;i'},
["z"]={12,'0000000000000000000000000000000000007ood7ood00O`00_@01n003l00;h00O`00o@02n007l00;ood;ood'},
["\123"]={12,'000000000000000001_h07oh0;d00;`00;`00;`00;`00;`00O`0;o@0;n000OP00;`00;`00;`00;`00;`00;`00;d007oh01_h'},
["\124"]={12,'00000000000001@007d007d007d007d007d007d007d007d007d00000000001@007d007d007d007d007d007d007d007d007d001@'},
["\125"]={12,'0000000000000000;n@0;o`007d003h003h003h003h003h003m001oh00_h02m003h003h003h003h003h003h007d0;o`0;n@'},
["\126"]={12,'0000000000000000000000000000000000000000000000002i0^?o@]O7dmN1oh^0OP'},
["°"]={12,'000000000000000000000Ki01oo@3h;`7`7`7`7`3h;P2oo@0Oh'},
["±"]={12,'000000000000000000000000000003`003`003`003`0_oon_oon03`003`003`003`003`00000?ool?ool'},
["−"]={12,'00000000000000000000000000000000000000000000000000000000?ool:ZZX'},
["∞"]={12,'000000000000000000000000000000000000000000002T6P?]NXL7d=X3`:X3`:L;h=;mOh1T6@'},
["가"]={24,'0000000000000000000000000000000000000;d000000;d01oooh;d01oooh;d00007h;d0000;d;d0000?`;d0000OP;d0000o@;oh002n0;oh007m0;d000Oh0;d001oP0;d00;n00;d01oh00;d03o@00;d00h000;d000000;d000000;d000000;d000000;d'},
["각"]={24,'000000000000000000000000000000000_ool;d00_ooh;d0000;h;d0000?d;d0000OP;d0001o@;oh007n0;oh00Oh0;d007oP0;d02on00;d02oT00;d00Y000;d00000000003ooood003ooood000000;d000000;d000000;d000000;d000000;d000000;d'},
["감"]={24,'000000000000000000000000000000000oool;d00oooh;d0000;h;d0000?d;d0000OP;oh000o@;oh003n0;d000Ol0;d002o`0;d01_n00;d03od00;d01i0000000000000002ooood002ooood002m00;d002m00;d002m00;d002m00;d002ooood002ooood'},
["그"]={24,'00000000000000000000000000000000000000000000000007ooood007oooo`000000?`000000?`000000?`000000?`000000OP000000OP000000OP000000_@000000_@000000o0000000o0000001o007ooooood7ooooood'},
["금"]={24,'000000000000000000000000000000000;oooo`00;oooo`000000?`000000?`000000?`000000?`000000OP000000OP0;ooooooh;ooooooh000000000000000007ooood007ooood007h00;d007h00;d007h00;d007h00;d007h00;d007ooood007ooood'},
["기"]={24,'00000000000000000000000000000000000002m0000002m00oool2m00oooh2m00007h2m0000;d2m0000?d2m0000O`2m0000_@2m0001o02m0007m02m000Oh02m001oP02m00;n002m01oh002m02o@002m00X0002m0000002m0000002m0000002m0000002m'},
["꺼"]={24,'00000000000000000000000000000000000002m02omoo2m02omoo2m001m0o2m001m0n2m002m0n2m002l1n2m003l1m2m007h2nom00;d3mom00O`7h2m00_@;d2m02o0O`2m07m0_@2m06d1n02m00@3m02m0002h02m0000002m0000002m0000002m0000002m'},
["끔"]={24,'000000000000000000000000000000000?omooh00?omooh0002m07d0002m07d0002m0;d0002m0;d0002l0;d0003l0;`0;ooooooh;ooooooh000000000000000007ooood007ooood007h00;d007h00;d007h00;d007h00;d007h00;d007ooood007ooood'},
["끝"]={24,'000000000000000000000000000000000?omooh00?omooh0002m07h0002m0;d0002m0;d0003l0;d0003l0;d0;ooooooh;ooooooh000000000000000003ooood003ooood003h0000003h0000003ooood003ooood003h0000003h0000003ooooh003ooooh'},
["넛"]={24,'000000000000000000000000000000000o0002m00o0002m00o0002m00o03oom00o03oom00o0002m00o0002m00o0002m00o01Fbm00oooobm00oooYBm0000002m00001n2m00002n1X00007n000000OoP00002oKm0001_m2oi00;od0OoP03m001o00100004'},
["노"]={24,'000000000000000000000000000000000000000002m0000002m0000002m0000002m0000002m0000002m0000002m0000002m0000002ooooh002ooooh00003l0000003l0000003l0000003l0000003l0007ooooood7ooooood'},
["녹"]={24,'0000000000000000000000000000000007h0000007h0000007h0000007h0000007h0000007ooooh007ooooh0000;d000000;d000000;d000;ooooooh;ooooooh00000000000000000;ooood00;ooood000000;d000000;d000000;d000000;d000000;d0000005@'},
["놈"]={24,'0000000000000000000000000000000007h0000007h0000007h0000007h0000007h0000007ooooh007ooooh0000;d000000;d000000;d000;ooooooh;ooooooh0000000007ooood007ooood007h00;d007h00;d007h00;d007h00;d007ooood007ooood'},
["다"]={24,'0000000000000000000000000000000000000;d000000;d00oood;d00oood;d00o000;d00o000;d00o000;d00o000;d00o000;oh0o000;oh0o000;d00o000;d00o000;d00o05JKd00ooooKd00oonY;d000000;d000000;d000000;d000000;d000000;d'},
["대"]={24,'000000000000000000000000000000000000OQn00000OQn01oohOQn01oohOQn01n00OQn01n00OQn01n00OQn01n00OQn01n00Oon01n00Oon01n00OQn01n00OQn01n00OQn01n1JOQn01oooOQn01onYOQn00000OQn00000OQn00000OQn00000OQn0000001n'},
["되"]={24,'00000000000000000000000000000000000001n00?ooo1n00?ooo1n00?`001n00?`001n00?`001n00?`001n00?`001n00?`001n00?oooAn00?oooAn0003l01n0003l01n0003l01n0003l1En03oooomn03ooojYn0000001n0000001n0000001n0000001n'},
["뒤"]={24,'00000000000000000000000000000000000001n00?oon1n00?oon1n00?P001n00?P001n00?P001n00?P001n00?ooo1n00?ooo1n0000001n0000001n000005En03oooomn03ooonYn0002m01n0002m01n0002m01n0002m01n0002m01n0002m01n0000001n'},
["드"]={24,'000000000000000000000000000000000000000003oooo`003oooo`003l0000003l0000003l0000003l0000003l0000003l0000003ooood003ooood000000000000000000000000000000000000000007ooooood7ooooood'},
["디"]={24,'00000000000000000000000000000000000002m0000002m00oooh2m00oooh2m00o@002m00o@002m00o@002m00o@002m00o@002m00o@002m00o@002m00o@002m00o@002m00o@1FVm00oooofm00oooZBm0000002m0000002m0000002m0000002m0000002m'},
["라"]={24,'0000000000000000000000000000000000000;d01oooP;d01oooP;d0000OP;d0000OP;d0000OP;d0000OP;d0000OP;d01oooP;oh1oooP;oh1n000;d01n000;d01n000;d01n01JKd01ooooKd01oonY;d000000;d000000;d000000;d000000;d000000;d'},
["랙"]={24,'000000000000000000000000000000000000;`n00ool;`n00ool;`n0002l;`n0002l;`n00ool;on00ool;on00o00;`n00o00;`n00o05[`n00oook`n00oojK`n00000;`n00000000001oooon001oooon0000001n0000001n0000001n0000001n0000001n0000000D'},
["러"]={24,'00000000000000000000000000000000000002m00oooP2m00oooP2m0000OP2m0000OP2m0000OP2m0000OP2m00oooSom00oooSom00o0002m00o0002m00o0002m00o0002m00o01JRm00ooooRm00oonYBm0000002m0000002m0000002m0000002m0000002m'},
["레"]={24,'0000000000000000000000000000000000003h_00ood3h_00ood3h_0007d3h_0007d3h_0007d3h_0007d3h_0007foh_00oofoh_00ood3h_00o003h_00o003h_00o003h_00o0FSh_00oooSh_00oojCh_000003h_000003h_000003h_000003h_0000000_'},
["로"]={24,'000000000000000000000000000000000000000003oooo`003oooo`000000?`000000?`000000?`003oooo`003oooo`003l0000003l0000003l0000003ooooh003ooooh0000;d000000;d000000;d0007ooooood7ooooood'},
["롤"]={24,'0000000000000000000000000000000007oooo`007oooo`000000;`007oooo`007oooo`007h0000007ooooh007ooooh0000;d000000;d000;ooooooh;ooooooh0000000007ooood007ooood000000;d007ooood007ooood007h0000007ooool007ooool'},
["륨"]={24,'0000000000000000000000000000000007oooo`007oooo`000000?`007oooo`007oooo`007h0000007h0000007ooooh007ooooh00000000000000000;ooooooh;ooooooh00;d7h0000;d7h0007ooood007ooood007h00;d007h00;d007ooood007ooood'},
["른"]={24,'0000000000000000000000000000000007oooo`007oooo`000000?`000000?`007oooo`007oooo`007h0000007h0000007ooooh007ooooh00000000000000000;ooooooh;ooooooh0000000007h0000007h0000007h0000007h0000007ooooh007ooooh'},
["리"]={24,'00000000000000000000000000000000000002m00ooo`2m00ooo`2m0000?`2m0000?`2m0000?`2m0000?`2m0000?`2m00ooo`2m00ooo`2m00o0002m00o0002m00o0002m00o01FVm00oooofm00oonZBm0000002m0000002m0000002m0000002m0000002m'},
["마"]={24,'0000000000000000000000000000000000000;d00ooo`;d00ooo`;d00o0?`;d00o0?`;d00o0?`;d00o0?`;d00o0?`;oh0o0?`;oh0o0?`;d00o0?`;d00o0?`;d00o0?`;d00ooo`;d00ooo`;d000000;d000000;d000000;d000000;d000000;d000000;d'},
["맞"]={24,'000000000000000000000000000000001ooo`;d01ooo`;d01n0?`;d01n0?`;d01n0?`;oh1n0?`;oh1n0?`;d01n0?`;d01ooo`;d01ooo`;d000000;d00000000001oooo`001ooooP000007o@00001om00000;oP00001ooi0005_o_oi00?oT1_o@07Y001]'},
["메"]={24,'0000000000000000000000000000000000007ho00oon7ho00oon7ho00o0n7ho00o0n7ho00o0n7ho00o0n7ho00o0ooho00o0ooho00o0n7ho00o0n7ho00o0n7ho00o0n7ho00oon7ho00oon7ho000007ho000007ho000007ho000007ho000007ho0000000o'},
["면"]={24,'00000000000000000000000000000000000002m00oood2m00oood2m00o07oom00o07oom00o07d2m00o07d2m00o07d2m00o07oom00o07oom00oood2m00oood2m0000002m0000002m000o002m000o001D000o0000000o0000000oooon000oooon'},
["모"]={24,'000000000000000000000000000000000000000003oooo`003oooo`003h00;`003h00;`003h00;`003h00;`003h00;`003h00;`003h00;`003oooo`003oooo`0000;h000000;h000000;h000000;h0007ooooood7ooooood'},
["뮤"]={24,'0000000000000000000000000000000003ooood003ooood003l00;d003l00;d003l00;d003l00;d003l00;d003ooood003ooood00000000000000000000000007ooooood7ooooood00;`2m0000;`2m0000;`2m0000;`2m0000;`2m0000;`2m0000;`2m00005@1D'},
["믹"]={24,'00000000000000000000000000000000000002m00oooh2m00oooh2m00o07h2m00o07h2m00o07h2m00o07h2m00o07h2m00oooh2m00oooh2m0000002m0000002m00000000001oooom001oooom0000002m0000002m0000002m0000002m0000002m0000002m'},
["반"]={24,'000000000000000000000000000000001Y0:P;d01n0?`;d01n0?`;d01n0?`;d01ooo`;d01ooo`;oh1n0?`;oh1n0?`;d01n0?`;d01n0?`;d01ooo`;d01ooo`;d000000;d000000;d001n00;d001n001@001n0000001n0000001ooooh001ooooh'},
["방"]={24,'000000000000000000000000000000001Y0:P;d01n0?`;d01n0?`;d01n0?`;d01ooo`;d01ooo`;oh1n0?`;oh1n0?`;d01n0?`;d01ooo`;d01ooo`;d000000;d000000;d0006_nU0000_ooo@002n@1_d003l00;h003l00;h002o@1_`000_ooo@0006_nT'},
["벨"]={24,'000000000000000000000000000000000n1m7dn00n1m7dn00n1m7dn00oom7dn00oooodn00n1oodn00n1m7dn00n1m7dn00oom7dn00oom7dn000007dn00000000000oooon000oooon0000001n000_ooon000_ooon000_0000000_0000000_oooo@00_oooo@'},
["복"]={24,'00000000000000000000000001D005@007h00?`007h00?`007oooo`007oooo`007h00;`007h00;`007oooo`007oooo`0000;d000000;d000000;d000;ooooooh;ooooooh000000000;ooood00;ooood000000;d000000;d000000;d000000;d000000:T'},
["볼"]={24,'0000000000000000000000000000000007h00?`007h00?`007oooo`007oooo`007h00;`007oooo`007oooo`0000;d000000;d000;ooooooh;ooooooh000000000000000007ooood007ooood000000;d007ooood007ooood007h0000007ooooh007ooooh'},
["부"]={24,'0000000000000000000000000000000003h00;`003h00;`003h00;`003oooo`003oooo`003h00;`003h00;`003h00;`003oooo`003oooo`000000000000000007ooooood7ooooood000;d000000;d000000;d000000;d000000;d000000;d000000;d'},
["브"]={24,'000000000000000000000000000000000000000002X00:P003l00?`003l00?`003l00?`003oooo`003oooo`003h00?`003h00?`003h00?`003oooo`003oooo`0000000000000000000000000000000007ooooood7ooooood'},
["사"]={24,'00000000000000000000000000000000001@0;d000?d0;d000?`0;d000?`0;d000?`0;d000?`0;d000OP0;d000_`0;oh00oh0;oh01om0;d003mo0;d00;h_P;d00_`;h;d01o@3oKd0;m01o[d07d00:;d01@000;d000000;d000000;d000000;d000000;d'},
["삭"]={24,'0000000000000000000000000000000000000;d000?`0;d000?`0;d000?`0;d000OP0;d000_`0;oh00om0;oh03mo@;d00Od?m;d02o@2o;d07m00I;d01P000;d0000001@003ooood003ooood000000;d000000;d000000;d000000;d000000;d000000;d'},
["살"]={24,'0000000000000000000000000000000000?`0;d000?`0;d000?`0;d000OP0;d000_d0;oh02om0;oh0;moP;d00_dOm;d07o@2oKd03i00M;d00@0005@00000000003ooood003ooood000000;d003ooood003ooood003l0000003l0000003ooooh003ooooh'},
["생"]={24,'00000000000000000000000000E0000000_0;an000_0;an000_0;an000o0;an000o0;on001oP;on003od;an00;gm;an00_QoKan06o0_oan07m0;Kan01P01;an0000001n0001[oi0000Koood000oT0Km001n001n001n001n000oT0Km000Ooood0001[oi'},
["서"]={24,'00000000000000000000000000000000000002m000;d02m000;d02m000;d02m000?`02m000?`02m000O`02m000O`;om000_h;om001om02m002mo02m00;h_P2m00O`;h2m01o@3oBm0;m00oRm07d00:2m01@0002m0000002m0000002m0000002m0000002m'},
["선"]={24,'000000000000000000000000006T000000;d02m000;d02m000;d02m000?`02m000Od;om000_l;om001on02m003n_P2m00;h?m2m01o`3oRm07o00_Bm01h0052m0000002m0000002m000_@02m000_@000000_@000000_@000000_ooon000_ooon'},
["성"]={24,'00000000000000000000000000000000005D02m000;d02m000;d02m000;d02m000?`?om000Od?om000_m02m002m_P2m00;h;n2m01oP1oBm02n0092m00T0002m0000001D0001[oY0000OoooT000oT0Kl002n002m002n002m000oT0Kl000OoooT0001[oY'},
["세"]={24,'0000000000000000000000000000000000J07do000_@7do000_@7do000_@7do000_07do000_07do000o7odo000oGodo001oP7do002od7do007oh7do00;km7do00OaoGdo01o@_kdo07n0;odo03h02Gdo00@007do000007do000007do000007do0000000o'},
["센"]={24,'00000000000000000000000000E0000000o07dn000_07dn000o07dn000n07dn000o7odn001oGodn002o`7dn007oh7dn00?gn7dn00_QoWdn07o0O[dn07l027dn00P007dn000007dn000_P7dn000_P00n000_P000000_P000000_oooo000_oooo'},
["션"]={24,'0000000000000000000000000000000000;h02m000;d02m000;d02m000;d;om000?`;om000Od02m000_l02m001on;om007mo[om00?hOh2m01oP7oBm07n01oBm01h0092m0000002m000_@02m000_@02m000_@000000_@000000_ooon000_ooon'},
["소"]={24,'000000000000000000000000000000000001D0000007h0000007h000000;d000000?h000000_n000002nOP0000;l;i0001od2oP00_o00_n00_h007n00:06T0L0000;h000000;h000000;h000000;h0007ooooood7ooooood'},
["솔"]={24,'0000000000000000000000000001D0000007h000000;d000000_h000006ooP0006oiOnT00ooAFon00OT7h6m00007h040;ooooooh;ooooooh000000000000000007ooood007ooood000000;d007ooood007ooood007h0000007h0000007ooooh007ooooh'},
["스"]={24,'00000000000000000000000000000000000000000001D0000007h0000007h000000;d000000?h000000_n000002n_P0000;l;m0001od2oP00_o@0_n00_h007n00:0000H00000000000000000000000007ooooood7ooooood'},
["시"]={24,'00000000000000000000000000000000001@02m000;d02m000;d02m000;d02m000;d02m000?`02m000?`02m000Od02m000_h02m000om02m002mo02m007lO`2m00Od;l2m01o@2oBm07n00_Rm07h00:2m00@0002m0000002m0000002m0000002m0000002m'},
["실"]={24,'00000000000000000000000000000000006T02m000;h02m000;d02m000;d02m000Oh02m000on02m007n_d2m00Oh;nBm06oP1oRm02m00:2m00@0000000000000000oooom000oooom0000002m000oooom000oooom000o0000000o0000000oooon000oooon'},
["아"]={24,'0000000000000000000000000000000001_T0;d00;on0;d00OP_P;d00o0?`;d01n0;d;d01m07h;d02m07h;d02m07h;oh2m07h;oh2m07h;d01m07h;d01n0;d;d00o0?`;d00OP_P;d00;on0;d001_T0;d000000;d000000;d000000;d000000;d000000;d'},
["악"]={24,'0000000000000000000000000000000002oT0;d00Oon0;d00o@_P;d02n0;d;d02m07h;d03l07h;oh2m07h;oh2n0;d;d00o@_P;d00Oon0;d002oT0;d000000;d00000000003ooood003ooood000000;d000000;d000000;d000000;d000000;d000000;d'},
["앞"]={24,'0000000000000000000000000000000002oT0;d00Ooo0;d00o@_P;d02n0;d;d02m07h;oh3m07h;oh2m07h;d02n0;d;d00o@_P;d00Ooo0;d002oT0;d0000005@00000000007ooooh007ooooh000;`2m0000;`2m0000;`2m0000;`2l000;ooool00;ooool'},
["역"]={24,'0000000000000000000000000000000001_h02m00;oo02m00OTOoom00o07oom01n03l2m01n02m2m01n03l2m00o07oom00OTOoom00;oo@2m001_h02m0000002m00000000001oooom001oooom0000002m0000002m0000002m0000002m0000002m0000002m'},
["연"]={24,'0000000000000000000000000000000001_h02m00;oo02m00_TOoom00o07oom01n03l2m02n02m2m01n03l2m01o07l2m00_TOoom00;oooom001_i02m0000002m0000002m0000002m000o002m000o0000000o0000000o0000000oooon000oooon'},
["영"]={24,'0000000000000000000000000000000001_h02m00;oo@2m00OdOoom00o03oom01n02l2m01n02m2m01n02m2m00o03oom00OTOoom00;ooP2m001_i02m0000002m0001[oZD000;oooP000_T0Kh001o003m001n002m001o003m000_T0Kh000;oooP0001[oY'},
["오"]={24,'0000000000000000000000000000000000000000001_n@0000Ooom0001oT6o@003m00O`007h00;d007h00;d007h00;d003m00O`001oT6o@000Ooom00002_nP00000;h000000;h000000;h000000;h0007ooooood7ooooood'},
["왼"]={24,'0000000000000000000000000000000000KnP1n001oom1n007m1o1n00;d0_An00;`0OQn00;d0_An007m1o1n002oom1n000KoT1n0002m01n0002m1En02oooomn02ooojYn0000001n0000001n000_@01n000_@000000_@000000_oooo000_oooo'},
["우"]={24,'00000000000000000000000000000000001_nT0000Ooon0001oT1oP003m00?d007l00;h007l00;h003m00?d001o@1_P000Ooon00001_nT00000000007ooooood7ooooood0007h0000007h0000007h0000007h0000007h0000007h0000007h0000007h'},
["운"]={24,'000000000000000000000000002_nP0000_oon0002o@1oP003m00O`007h00?d007h00?d003l00O`002o@1oP000_oon00002_nP0000000000;ooooooh;ooooooh0003l0000003l00007h3l00007h3l00007h1D00007h0000007h0000007ooool007ooool'},
["웃"]={24,'000000000000000000000000006_nT0000_oon0002o@1oP007l00?d007h00;d007l00?d002n@1_P000_oon00006_nT0000000000;ooooooh;ooooooh000;d0000006T000000000000007d000000;h000000On000001mOd0001_d7oT00_n00Oo00N@001]'},
["으"]={24,'0000000000000000000000000000000000000000001_n@0000Oooi0001oT6o@003m00OP007l00?d007h00;d007h00;d007l00?d003m00OP001oT6o@000Ooom00001_n@000000000000000000000000007ooooood7ooooood'},
["음"]={24,'000000000000000000000000006_nT0000_oon0002o@1oP007l00?d007h00;d007l00?d002n@1_P000_oon00006_nT0000000000;ooooooh;ooooooh000000000000000007ooood007ooood007h00;d007h00;d007h00;d007h00;d007ooood007ooood'},
["이"]={24,'0000000000000000000000000000000001_d02m007on02m00?d_P2m00_@;d2m00o07h2m01n03h2m01n03l2m01m03l2m02m03l2m01m03l2m01n03l2m01n03h2m00o07h2m00_@;d2m00?d_P2m007on02m001_d02m0000002m0000002m0000002m0000002m'},
["인"]={24,'0000000000000000000000000000000001_i02m00;oo@2m00_TOd2m00o07l2m01n03m2m02n02m2m01n03m2m01o07l2m00_TOd2m00;oo@2m001_i02m0000002m0000002m0000002m000o002m000o0000000o0000000o0000000oooon000oooon'},
["작"]={24,'0000000000000000000000000000000000000;d00ooo`;d00oooP;d0000_@;d0001o0;d0003m0;oh00;m0;oh01oo@;d00;nOh;d01oh7oKd07o@0_Kd01d005;d0000005@003ooood003ooood000000;d000000;d000000;d000000;d000000;d000000:P'},
["재"]={24,'000000000000000000000000000000000000?Qn00000?Qn01ooh?Qn01ooh?Qn0007d?Qn000;d?Qn000;`?Qn000OP?Qn000_@?on001o@?on002o`?Qn00;kh?Qn00OQm?Qn01o@_OQn07m0;oQn02d01?Qn00@00?Qn00000?Qn00000?Qn00000?Qn0000001n'},
["저"]={24,'00000000000000000000000000000000000002m0000002m00ooo`2m00ooo`2m0000OP2m0000_@2m0000o02m0001n;om0003m;om000;m02m000Oo02m001oO`2m007m;m2m00Od2oBm02o@0_Bm03m0092m00T0002m0000002m0000002m0000002m0000002m'},
["전"]={24,'000000000000000000000000000000000_oo`2m00_oo`2m0000OP2m0000_P2m0000o@2m0002n7om0007m7om000On02m001ooP2m00;oOh2m01oh7nBm03o@1oBm00i00:2m0000002m000_@02m000_@000000_@000000_@000000_ooon000_ooon'},
["점"]={24,'00000000000000000000000000000000000002m00_oo`2m00_oo`2m0000OP2m0000o02m0002m7om000;m7om001oo@2m00;nOh2m02oh7nBm02o@1oBm00T00J2m00000000000oooom000oooom000o002m000o002m000o002m000o002m000oooom000oooom'},
["정"]={24,'00000000000000000000000000000000000002m00_oo`2m00_oo`2m0000OP2m0000o02m0002m7om000;n7om000_o@2m007oOh2m01oh7nBm02o@1oBm00h00J2m0000002X0001[oY0000OoooP000oT0Kl001n002m001n002m000oT0Kl000OoooP0001[oY'},
["제"]={24,'0000000000000000000000000000000000007ho00ool7ho00ool7ho0007l7ho0003h7ho0003h7ho0007d7ho000;boho000ORoho000o`7ho002oh7ho007jn7ho00O`_Who01o@?kho03n03Who01h007ho000007ho000007ho000007ho000007ho0000000o'},
["조"]={24,'000000000000000000000000000000000000000003oooo@003oooo0000007m000000?h000000o`000007o000000_o@00007ooi0001_n;oT00_oT1_o00_i5D6m00907h0D00007h0000007h0000007h0007ooooood7ooooood'},
["주"]={24,'0000000000000000000000000000000003oooo@003oooo0000007m000000;h000000_P000007o@0000Foon@00Kom;on00_n@0_n00N@001]000000000000000007ooooood7ooooood0007h0000007h0000007h0000007h0000007h0000007h0000007h'},
["즈"]={24,'000000000000000000000000000000000000000003oooo@003oooo0000003m0000007l000000Od000000o@000007n000001ood0000_nKoP00Kod1on00_m007n00>@000H00000000000000000000000007ooooood7ooooood'},
["지"]={24,'00000000000000000000000000000000000002m0000002m00_ooh2m00_ooh2m0000;d2m0000?`2m0000OP2m0000_@2m0001n02m0003n02m000;oP2m000__h2m002n7n2m00Ol1ofm02oP0Ofm02n002Bm00T0002m0000002m0000002m0000002m0000002m'},
["짐"]={24,'00000000000000000000000000000000000002m00oood2m00ooo`2m0000O@2m0001n02m0007n02m000_oP2m007oKm2m01_h2oRm07oP0O2m01h0012m0000002m00000000000oooom000oooom000o002m000o002m000o002m000o002m000oooom000oooom'},
["집"]={24,'00000000000000000000000000000000000002m00oood2m00ooo`2m0000_@2m0001n02m0007n02m000_oP2m007nKm2m02oh2oRm03n@0N2m01T0002m00000000000o002m000o002m000o002m000oooom000oooom000o002m000o002m000oooom000oooom'},
["쪽"]={24,'000000000000000000000000000000000;on_od00;om_o`0003l0OP000;d0o0001oi2o@00KomOoh02odFoKo00n0Oh1m0000;d040000;d000;ooooooh;ooooooh00000000000000000;ooood00;ooood000000;d000000;d000000;d000000;d000000;d0000001@'},
["차"]={24,'000000000000000000000000000000000;on0;d00;on0;d000000;d000000;d01ooo`;d01oooP;d0000_P;d0000o@;oh001n0;oh007m0;d000?m0;d000oo@;d007nOd;d00_h7n;d07oP1oKd07m00M;d01P000;d000000;d000000;d000000;d000000;d'},
["창"]={24,'00000000000000000000000003on000003on0;d000000;d000000;d00oood;d00ooo`;d0000_@;oh001m0;oh00;n0;d001ood;d00KmOnKd03oT2o;d01i009;d0000005@0006_nT0000_ooo@002n@1_`007l00;d007l00;d002n@1_`000_ooo@0006_nT'},
["처"]={24,'0000000000000000000000000000000007on02m007on02m0000002m0000002m01oood2m01ooo`2m0000OP2m0000_@2m0001o02m0003m7om000;n7om000_oP2m002oOh2m00Ol7n2m02oP1oRm03n00N2m01T0002m0000002m0000002m0000002m0000002m'},
["축"]={24,'00000000000000000000000000;oo`0000;oo`000000000007oooo@007oooo000000Kl000006oP00006ooi000_onKon00On@0Km005@00040;ooooooh;ooooooh000;d000000;d000000;d0000;ooood00;ooood000000;d000000;d000000;d000000;d'},
["춤"]={24,'00000000000000000000000000;oo`0000;oo`000000000007oooo@007ooon000000Oh00000KoP000E_oonU00_oi6on00>U005X000000000;ooooooh;ooooooh000;d000000;d00007ooood007ooood007h00;d007h00;d007h00;d007ooood007ooood'},
["취"]={24,'0000000000000000000000000000000001oo`1n001oo`1n0000001n00?oom1n00?ool1n0000;d1n0000_P1n0007oT1n001oonAn00_nGoen00_T0Kan009005Un03oooomn03ooonYn0002m01n0002m01n0002m01n0002m01n0002m01n0002m01n0000001n'},
["치"]={24,'0000000000000000000000000000000003oo@2m003oo@2m0000002m0000002m00oooh2m00oood2m0000?`2m0000OP2m0000o@2m0002n02m0007o02m000OoP2m002oKh2m00;m2oBm02od0_bm02n00;Bm00T0012m0000002m0000002m0000002m0000002m'},
["카"]={24,'0000000000000000000000000000000000000;d00ooom;d00ooom;d00003l;d00003l;d00003h;d0000Gd;d01ooo`;d01oooP;oh001o@;oh003n0;d000?h0;d001o`0;d007o00;d01oh00;d02oP00;d00X000;d000000;d000000;d000000;d000000;d'},
["커"]={24,'00000000000000000000000000000000000002m00ooom2m00ooom2m00002m2m00003l2m00003l2m0000Gh2m01oood2m01ono[om0000oKom0002n02m000;l02m000_d02m007o@02m01_h002m02oP002m00Y0002m0000002m0000002m0000002m0000002m'},
["케"]={24,'0000000000000000000000000000000000007ho00OooGho00OooGho0000_Gho0000_7ho0000_7ho0005n7ho00_on7ho00_kooho0007ooho000?d7ho000_P7ho002o07ho00;l07ho01od07ho02n007ho00T007ho000007ho000007ho000007ho0000000o'},
["켜"]={24,'00000000000000000000000000000000000002m00ooom2m00ooom2m00002l2m00003oom00003kom0000Gd2m01oooP2m01ooo@2m0000o02m0002m?om000;h?om001oP02m007n002m01oh002m02oP002m00Y0002m0000002m0000002m0000002m0000002m'},
["퀀"]={24,'00000000000000000000000000000000000001n00;oooAn00;oooAn00000OAn00001_An00?oooAn00?ono1n00000o1n00000o1n02oooomn02ooooYn0002m01n0002m;on0002m;on0001X01n001n001n001n0000001n0000001ooooo001ooooo'},
["클"]={24,'0000000000000000000000000000000007ooood007ooood000000;d000000O`007oooo`007oon_`000000OP000000OP0;ooooooh;ooooooh000000000000000007ooood007ooood000000;d007ooood007ooood007h0000007h0000007ooooh007ooooh'},
["타"]={24,'0000000000000000000000000000000000000;d01ooo`;d01ooo`;d01n000;d01n000;d01n000;d01n000;d01ooo`;oh1ooo`;oh1n000;d01n000;d01n000;d01n000;d01n01JKd01ooooKd01oonU;d000000;d000000;d000000;d000000;d000000;d'},
["택"]={24,'000000000000000000000000000000000000;`n00oom;`n00oom;`n00o00;`n00o00;`n00ool;on00ool;on00o00;`n00o00;`n00o05[`n00oook`n00ooZK`n00000;`n00000000001oooon001oooon0000001n0000001n0000001n0000001n0000001n0000000D'},
["탭"]={24,'000000000000000000000000000000000oom;`n00oom;`n00o00;`n00o00;`n00ool;on00ool;on00o00;`n00o00;`n00o05[`n00oook`n00ooZK`n00000000000_@01n000_@01n000_@01n000_ooon000_ooon000_001n000_001n000_ooon000_ooon'},
["터"]={24,'00000000000000000000000000000000000002m00oooP2m00oooP2m00n0002m00n0002m00n0002m00n0002m00n007om00ooo7om00ooo02m00n0002m00n0002m00n0002m00n01JRm00ooooRm00oonYBm0000002m0000002m0000002m0000002m0000002m'},
["템"]={24,'000000000000000000000000000000000ool3hn00ool3hn00o003hn00o003hn00oofohn00oofohn00o003hn00o003hn00o05Shn00ooochn00ooZChn000003hn00000000000_ooon000_ooon000_@01n000_@01n000_@01n000_@01n000_ooon000_ooon'},
["텝"]={24,'000000000000000000000000000000000ool3hn00ool3hn00o003hn00o003hn00oofohn00oofohn00o003hn00o003hn00o05Shn00ooochn00ooZChn00000000000_@01n000_@01n000_@01n000_ooon000_ooon000_001n000_001n000_ooon000_ooon'},
["토"]={24,'000000000000000000000000000000000000000003oooo`003oooo`003l0000003l0000003l0000003ooooP003ooooP003l0000003l0000003l0000003ooood003ooood0000;d000000;d000000;d0007ooooood7ooooood'},
["튠"]={24,'0000000000000000000000000000000003oooo`003oooo`003h0000003oooo`003oooo`003h0000003h0000003ooooh003ooooh00000000000000000;ooooooh;ooooooh001m3l00001m3l0007em3l0007eY1X0007d0000007d0000007ooool007ooool'},
["트"]={24,'000000000000000000000000000000000000000003oooo`003oooo`003l0000003l0000003ooooP003ooooP003l0000003l0000003l0000003ooood003ooood0000000000000000000000000000000007ooooood7ooooood'},
["패"]={24,'000000000000000000000000000000000000;en07oooKen07oooKen00000;en00n3h;en00n3h;en00n3h;en00n3h;on00o3h;on00o3h;en00_3h;en00_3h;en00_3hKen0;oooken0;oonKen00000;en00000;en00000;en00000;en00000;en0000001n'},
["팬"]={24,'0000000000000000000000000000000000007dn03oooGdn03oooGdn000007dn00n2l7dn00o2l7on00_2l7on00_2l7dn00_2l7dn00_2lGdn07oookdn07oonWdn000007dn000007dn000_P7dn000_P00E000_P000000_P000000_oooo000_oooo'},
["펀"]={24,'00000000000000000000000000000000000002m03oooo2m03oooo2m0000002m00?`?`2m00?`?bom00?`?bom00?`?`2m00;`?`2m00;`?aBm07oooobm07ooojBm0000002m0000002m000_@02m000_@01D000_@000000_@000000_ooon000_ooon'},
["펙"]={24,'0000000000000000000000000000000000002ln07ooo2ln07ooo2ln00n3h2ln00n3h2ln00o3ioln00_3ioln00_3h2ln00_3iBln07ooobln07oonRln000002ln0000000000000000001oooon001oooon0000001n0000001n0000001n0000001n0000001n0000001Z'},
["편"]={24,'00000000000000000000000000000000000002m03ooon2m03ooon2m000003om00?`?Som00?`?P2m00?`?P2m00?`?Som00;`?Som00;`?P2m00;`?QBm07oooobm07ooojBm0000002m000_@02m000_@02X000_@000000_@000000_ooon000_ooon'},
["포"]={24,'00000000000000000000000000000000000000000;ooooh00;ooooh00000000000OP2m0000OP2m0000OP2m0000OP2l0000?P2l0000?P2l000?ooool00?ooool0000;d000000;d000000;d000000;d0007ooooood7ooooood'},
["플"]={24,'000000000000000000000000000000000;ooooh00;ooooh00000000000OP2m0000OP2m000?ooool00?ooool000000000;ooooooh;ooooooh000000000000000007ooood007ooood000000;d007ooood007ooood007h0000007h0000007ooooh007ooooh'},
["피"]={24,'00000000000000000000000000000000000002m03ooooBm03ooooBm0000002m00?`7h2m00?`7h2m00?`7h2m00?`7h2m00?`7h2m00?`7d2m00?`7d2m00?`7d2m00?`7dBm07oooofm07ooonVm0000002m0000002m0000002m0000002m0000002m0000002m'},
["핑"]={24,'000000000000000000000000000000003ooooBm03ooooBm0000002m00?`7d2m00?`7d2m00?`7d2m00?`;d2m00?`;dFm07oooojm07ooojVm0000002m0000002m0000002m0001[oY0000OoooP000oT0Kl002n002m002n002m000oT0Kl000OoooT0001[oY'},
["해"]={24,'000000000000000000000000000000000000;an00Ood;an00Ood;an00000;an0;oooKan0;oooKan00000;an00000;an006o@;an00_oh;on01n2m;on01m0n;an01m0n;an01n2m;an00_oh;an006o@;an00000;an00000;an00000;an00000;an0000001n'},
["행"]={24,'0000000000000000000000000;oh00000;oh7dn000007dn03oooWdn03oooWdn000007dn002oT7on00Oom7on00_Ao7dn00n0_7dn00_Ao7dn00Oom7dn002oT6Tn0000000Y000000000001[oi0000Ooooh001oT07n001n001n001oT07n000Ooooh0001[oi'},
["화"]={24,'0000000000000000000000000000000007oo@;d007oo@;d000000;d03ooooKd03ooooKd000000;d001_i0;d00;ooP;d00OT;d;d00_@3h;oh0_@3h;oh0OT;d;d00;ooP;d001_n0;d000?`0;d000?d5Kd0;ooookd0;oooZKd000000;d000000;d000000;d'},
["확"]={24,'00000000000000000000000007ooP00007ooP7d0000007d03ooooGd03ooooGd0000007d001_n@7d00?ooh7oh0_P7l7oh0OP7l7d00?ooh7d002_n@7d000;d5Gd07oooogd07oooZED00000000003ooood003ooood0000007d0000007d0000007d0000006T'},
["활"]={24,'00000000000000000000000007ooP00007ooP7d0000007d03ooooGd03ooooGd00?ooh7d00_P7l7d00OP7l7oh0?ooh7oh02_n@7d000;d5Gd07oooogd07oooZGd0000006T003ooood003ooood0000007d003ooood003ooood003l0000003ooool003ooool'},
}
-- FONT END

local WHITE, AMBER, RED, GREY = 0, 3, 6, 9       -- each colour is a 3 step ramp for smooth text
local LCD_PALETTE = { 12,13,16,  95,96,98, 170,171,173, 240,240,241,  102,66,17, 178,116,30, 255,166,43,
                      92,23,24, 160,40,42, 229,56,59,  50,52,57, 85,88,95, 125,128,138,  20,70,120, 40,43,50, 0,0,0 }
local TRACK_GREY = 14

local XOR = {}
do
	local nibble = {}
	for a = 0, 15 do for b = 0, 15 do
		local r, x, y, bit = 0, a, b, 1
		for _ = 1, 4 do
			if x % 2 ~= y % 2 then r = r + bit end
			x, y, bit = math.floor(x / 2), math.floor(y / 2), bit * 2
		end
		nibble[a * 16 + b] = r
	end end
	for a = 0, 255 do for b = 0, 255 do
		XOR[a * 256 + b] = nibble[math.floor(a / 16) * 16 + math.floor(b / 16)] * 16 + nibble[(a % 16) * 16 + b % 16]
	end end
end
local CRC1, CRC2, CRC3, CRC4 = {}, {}, {}, {}    -- CRC-32 table, one byte each, low byte first
for n = 0, 255 do
	local a, b, c, d = n, 0, 0, 0
	for _ = 1, 8 do
		local odd = a % 2 == 1
		a = math.floor(a / 2) + (b % 2) * 128; b = math.floor(b / 2) + (c % 2) * 128
		c = math.floor(c / 2) + (d % 2) * 128; d = math.floor(d / 2)
		if odd then a, b, c, d = XOR[a*256+0x20], XOR[b*256+0x83], XOR[c*256+0xB8], XOR[d*256+0xED] end
	end
	CRC1[n], CRC2[n], CRC3[n], CRC4[n] = a, b, c, d
end

local function appendChunk(png, kind, data)
	local n = #data
	append(png, 0, 0, math.floor(n / 256), n % 256)
	local a, b, c, d = 255, 255, 255, 255
	local function put(v)
		png[#png+1] = v
		local i = XOR[a * 256 + v]
		a, b, c, d = XOR[CRC1[i]*256+b], XOR[CRC2[i]*256+c], XOR[CRC3[i]*256+d], CRC4[i]
	end
	for i = 1, 4 do put(string.byte(kind, i)) end
	for i = 1, n do put(data[i]) end
	append(png, 255 - d, 255 - c, 255 - b, 255 - a)
end

-- canvas: 160 pixels wide, colour indices, row by row
local function newCanvas(h)
	local c = {h=h}
	for i = 1, 160 * h do c[i] = 0 end
	return c
end
local function fill(c, x, y, w, h, colour)
	for yy = math.max(0, y), math.min(c.h, y + h) - 1 do
		for xx = math.max(0, x), math.min(160, x + w) - 1 do c[yy * 160 + xx + 1] = colour end
	end
end
local UTF8 = '[%z\1-\127\194-\244][\128-\191]*'
local function textWidth(s, font)
	local w = 0
	for ch in string.gmatch(s, UTF8) do w = w + (font[ch] or font['?'])[1] end
	return w
end
local function drawText(c, x, y, s, font, ramp)
	for ch in string.gmatch(s, UTF8) do
		local g = font[ch] or font['?']
		local w, data = g[1], g[2]
		local px, total = 0, w * font.height
		for i = 1, #data do
			local v = string.byte(data, i)
			v = (v == 126 and 92 or v) - 48
			for _, step in ipairs({16, 4, 1}) do
				local level = math.floor(v / step) % 4
				if level > 0 and px < total then
					local xx, yy = x + px % w, y + math.floor(px / w)
					if xx >= 0 and xx < 160 and yy >= 0 and yy < c.h then c[yy * 160 + xx + 1] = ramp + level end
				end
				px = px + 1
			end
		end
		x = x + w
	end
	return x
end

local function tileMessage(c, x0, w, top)
	local raw, s1, s2 = {}, 1, 0
	local function put(v) raw[#raw+1] = v; s1 = (s1 + v) % 65521; s2 = (s2 + s1) % 65521 end
	for y = 0, c.h - 1 do
		put(0)
		local row = y * 160 + x0
		for x = 1, w, 2 do put(c[row + x] * 16 + c[row + x + 1]) end
	end
	local n = #raw
	local lo, hi = n % 256, math.floor(n / 256)
	local idat = {0x78, 0x01, 0x01, lo, hi, 255 - lo, 255 - hi}
	for i = 1, n do idat[#idat+1] = raw[i] end
	append(idat, math.floor(s2 / 256), s2 % 256, math.floor(s1 / 256), s1 % 256)

	local png = {0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A}
	appendChunk(png, 'IHDR', {0, 0, 0, w, 0, 0, 0, c.h, 4, 3, 0, 0, 0})
	appendChunk(png, 'PLTE', LCD_PALETTE)
	appendChunk(png, 'IDAT', idat)
	appendChunk(png, 'IEND', {})

	local body = {0x20, x0, 0, top, 0, #png % 256, math.floor(#png / 256)}
	for i = 1, #png do body[#body+1] = png[i] end
	local size = #body + math.ceil(#body / 7)
	local m = {0xF0, 0x47, 0x7F, 0x4A, 0x04, math.floor(size / 128), size % 128}
	for i = 1, #body, 7 do                      -- 8 bit data: one byte of high bits per 7 bytes
		local at, high, bit = #m + 1, 0, 1
		m[at] = 0
		for k = i, math.min(i + 6, #body) do
			local v = body[k]
			if v >= 128 then high = high + bit; v = v - 128 end
			m[#m+1] = v
			bit = bit * 2
		end
		m[at] = high
	end
	m[#m+1] = 0xF7
	return {midi=m, outport=PORT}
end
local function appendTiles(out, c, top)
	out[#out+1] = tileMessage(c, 0, 60, top)
	out[#out+1] = tileMessage(c, 60, 60, top)
	out[#out+1] = tileMessage(c, 120, 40, top)
end

local lcdTop, lcdBottom, lcdWait = true, true, 0
local action = nil                 -- the function shown; nil shows the touch strip value
local stripText = {}               -- value texts from Logic

local function centred(c, y, s, ramp)
	local font = FONT_BIG
	if textWidth(s, font) > 156 then font = FONT_SMALL; y = y + 6 end
	drawText(c, math.floor((160 - textWidth(s, font)) / 2), y, s, font, ramp)
end
local function drawTop()
	local c = newCanvas(60)
	if action then
		local s = nil
		if action.toggle then
			local v = feedback[action.layer][action.note]
			if v and MAP[action.note][1] == 'auto' then s = v == 0 and word('끔', 'Off') or AUTOMATION[v] or 'Write'
			elseif v then s = v > 0 and word('켜짐', 'On') or word('꺼짐', 'Off') end
		end
		centred(c, s and 7 or 16, action.label, WHITE)
		if s then drawText(c, math.floor((160 - textWidth(s, FONT_SMALL)) / 2), 38, s, FONT_SMALL, feedback[action.layer][action.note] == 0 and GREY or AMBER) end
	else
		local value = stripValue[stripMode]
		drawText(c, 6, 3, labelOf(STRIP[stripMode].name), FONT_SMALL, GREY)
		centred(c, 17, stripText[stripMode] or string.format('%d%%', math.floor(value / 127 * 100 + 0.5)), WHITE)
		local w = math.floor(value / 127 * 148 + 0.5)
		fill(c, 6, 49, 148, 6, TRACK_GREY)
		if STRIP[stripMode].centre then fill(c, math.min(80, 6 + w), 49, math.max(2, math.abs(74 - w)), 6, AMBER + 3)
		else fill(c, 6, 49, w, 6, AMBER + 3) end
	end
	return c
end
local function drawBottom()
	local c = newCanvas(20)
	fill(c, 0, 0, 160, 1, TRACK_GREY)
	local x = drawText(c, 6, 3, 'PAD ', FONT_SMALL, GREY)
	drawText(c, x, 3, string.sub('ABCD', bank + 1, bank + 1), FONT_SMALL, AMBER)
	if fullLevel then drawText(c, 52, 3, 'FULL', FONT_SMALL, RED) end
	if level16 then drawText(c, 88, 3, '16', FONT_SMALL, RED) end
	if shift then
		fill(c, 114, 2, 42, 17, AMBER + 3)
		local w = textWidth('SHIFT', FONT_SMALL)
		for i, v in ipairs((function() local t = newCanvas(20); drawText(t, 114 + math.floor((42 - w) / 2), 3, 'SHIFT', FONT_SMALL, WHITE); return t end)()) do
			if v >= 2 then c[i] = 15 end
		end
	else
		local s = labelOf(STRIP[stripMode].name)
		drawText(c, 154 - textWidth(s, FONT_SMALL), 3, s, FONT_SMALL, GREY)
	end
	return c
end
local function showAction(f, layer, note)
	if action and action.name == f.name then return end
	action = {name=f.name, label=labelOf(f.name), layer=layer, note=note, toggle=f.state and not TRANSPORT[f.name]}
	lcdTop = true
	touch()
end
local function showStrip()
	action = nil
	lcdTop = true
	touch()
end

function controller_timer_trigger()
	local t = {}
	for _, note in ipairs(LED_NOTES) do
		if dirtyButton[note] then appendButton(t, note) end
	end
	for pad = 0, 15 do
		if dirtyPad[pad] then appendPad(t, pad) end
	end
	if dirtyStrip then appendStrip(t) end
	dirtyButton, dirtyPad, dirtyStrip = {}, {}, false
	if #t == 0 and not (lcdTop or lcdBottom) then return nil end

	-- LEDs go out at once; the slower LCD waits for a quiet moment, but not for ever
	local out = {}
	if #t > 0 then out[1] = {midi=t, outport=PORT} end
	if lcdTop or lcdBottom then
		lcdWait = lcdWait + 1
		if #t > 0 and lcdWait < 6 then
			settriggertimer(30)
		else
			lcdWait = 0
			if lcdTop then lcdTop = false; appendTiles(out, drawTop(), 0) end
			if lcdBottom then lcdBottom = false; appendTiles(out, drawBottom(), 60) end
		end
	end
	return out
end

function controller_initialize(applicationName, deviceNewlyDetected)
	local t = {}
	if deviceNewlyDetected then append(t, -1000) end   -- let the device boot first
	for _, note in ipairs(LED_NOTES) do appendButton(t, note) end
	for pad = 0, 15 do appendPad(t, pad) end
	appendStrip(t)
	lcdTop, lcdBottom = true, true
	settriggertimer(deviceNewlyDetected and 2500 or 500)
	return {midi=t, outport=PORT}
end

function controller_finalize()
	local t = {}
	for _, note in ipairs(LED_NOTES) do append(t, 0xB0, note, 0) end
	for i = 0, STRIP_LEDS - 1 do append(t, 0xB0, STRIP_LED + i, 0) end
	for i = 0, 7 do append(t, 0xB0, REPEAT_LED + i, 0) end
	for pad = 0, 15 do append(t, 0xF0, 0x47, 0x47, 0x4A, 0x65, 0x00, 0x04, pad, 0, 0, 0, 0xF7) end
	return {midi=t, outport=PORT}
end

------------------------------------------------------------------ MIDI in
local SWALLOW = {midi={}}

local function onPad(kind, pad, value)
	if kind == 0x90 and value > 0 then
		local note, velocity = 36 + bank * 16 + pad, value
		if level16 then
			note, velocity = lastNote, (pad + 1) * 8 - 1
		else
			lastNote = note
			if fullLevel then velocity = 127 end
		end
		padNote[pad] = note
		dirtyPad[pad] = true
		touch()
		return {midi={0x99, note, velocity}}
	end
	local note = padNote[pad]
	if not note then return SWALLOW end
	if kind == 0xA0 then return {midi={0xA9, note, value}} end
	padNote[pad] = nil                -- release the note that was started, whatever the bank is now
	dirtyPad[pad] = true
	touch()
	return {midi={0x99, note, 0}}
end

local function onButton(note, down)
	if note == SHIFT then
		shift = down
		lcdBottom = true
		markAllButtons()
	elseif note == ZOOM then
		zoom = down
		markButton(note)
	elseif note == STRIP_TOUCH then
		if down then stripTouched = stripMode end
		if not stripTouched then return SWALLOW end
		local id = TOUCH_BASE + stripTouched
		if not down then stripTouched = nil end
		return {midi={JOG_STATUS, id, down and 1 or 0}}
	elseif BANK_BUTTON[note] or note == FULL_LEVEL or note == LEVEL_16 or note == STRIP_BUTTON then
		if note == LEVEL_16 and shift then
			if not down then return SWALLOW end
			showAction({name='OrbitChop 16 Level Tune'})
			return {midi={0x99, 8, 127, 0x99, 8, 0}}
		end
		if down then
			if BANK_BUTTON[note] then bank = BANK_BUTTON[note]
			elseif note == FULL_LEVEL then fullLevel = not fullLevel
			elseif note == LEVEL_16 then level16 = not level16
			else
				stripMode = stripMode % #STRIP + 1
				dirtyStrip = true
				showStrip()
			end
			lcdBottom = true
			markAllButtons()
			markAllPads()
		end
	else
		if note == TRACK_SELECT and (not down or not shift) then
			trackSelect = down
			markButton(note)
		end
		if TRIM[note] then            -- acts on release, unless the jog wheel was used meanwhile
			if down then
				trimHeld, trimUsed = note, false
				markButton(note)
			elseif trimHeld == note then
				trimHeld = nil
				markButton(note)
				local layer = shift and 0xA1 or 0xA0
				if not trimUsed then showAction(MAP[note][shift and 3 or 2], layer, note) end
				if not trimUsed then return {midi={layer, note, 1, layer, note, 0}} end
			end
			return SWALLOW
		end
		if down then
			local f, layer = functionFor(note)
			if not f or held[note] then return SWALLOW end   -- held: same press seen twice
			held[note] = layer
			markButton(note)
			showAction(f, layer, note)
			if note == REPEAT then dirtyStrip = true end
			if f.hold then return {midi={0x99, f.note, 127}} end
			if f.note then return {midi={0x99, f.note, 127, 0x99, f.note, 0}} end
			return {midi={layer, note, 1}}
		elseif held[note] then
			local layer = held[note]
			held[note] = nil
			markButton(note)
			local f = MAP[note][layer == 0xA1 and 3 or 2]
			if note == REPEAT then dirtyStrip = true end
			if f.hold then return {midi={0x99, f.note, 0}} end
			if f.note then return SWALLOW end
			return {midi={layer, note, 0}}
		end
	end
	return SWALLOW
end

local function onJog(value)
	local ticks, id = value, 2
	if value >= 64 then ticks, id = 128 - value, 1 end
	if trimHeld then
		trimUsed = true
		local n = TRIM[trimHeld]
		showAction({name=TRIM_NAME[n]})
		return {midi={0x99, n, id == 2 and math.min(127, 64 + ticks) or math.max(1, 64 - ticks), 0x99, n, 0}}
	end
	local set = 1
	if zoom then set = shift and 5 or 4
	elseif trackSelect then set = 3
	elseif shift then set = 2 end
	showAction(JOG[set][id])
	id = (set - 1) * 2 + id
	local t = {}
	for i = 1, math.min(ticks, 8) do append(t, JOG_STATUS, id, 1, JOG_STATUS, id, 0) end
	return {midi=t}
end

-- Every MIDI event from this device is filtered through this function
function controller_midi_in(midiEvent, portName)
	if portName and string.find(portName, 'MIDI Port', 1, true) then return nil end   -- 5-pin MIDI input
	-- the transport buttons are sent to the Public AND the Private port
	if portName and string.find(portName, 'Private', 1, true) then return SWALLOW end

	local status, d1, d2 = midiEvent[0], midiEvent[1], midiEvent[2]
	if status == 0x99 or status == 0x89 or status == 0xA9 then
		if PAD[d1] then return onPad(status == 0x99 and 0x90 or status == 0x89 and 0x80 or 0xA0, PAD[d1], d2) end
	elseif status == 0x90 or status == 0x80 then
		return onButton(d1, status == 0x90 and d2 > 0)
	elseif status == 0xB0 then
		if d1 == JOG_CC then return onJog(d2) end
		if d1 == STRIP_CC then
			if held[REPEAT] == 0xA0 then            -- with Note Repeat held the strip picks the rate
				local rate = math.floor(d2 / 16)
				if rate == repeatRate then return SWALLOW end
				repeatRate, dirtyStrip = rate, true
				touch()
				return {midi={0x99, 7, rate * 16 + 8, 0x99, 7, 0}}
			end
			stripValue[stripMode] = d2
			dirtyStrip = true
			showStrip()
			return {midi={STRIP_STATUS, STRIP_BASE + stripMode, d2}}
		end
		return SWALLOW
	end
	return nil
end

------------------------------------------------------------------ feedback from Logic
function controller_midi_out(midiEvent, name, valueString, color)
	local status, id, value = midiEvent[0], midiEvent[1], midiEvent[2]
	if status == 0xF0 then return nil end
	if status == 0xA0 or status == 0xA1 then
		feedback[status][id] = value
		if action and action.toggle and action.layer == status and action.note == id then lcdTop = true; touch() end
		local f, layer = functionFor(id)
		if f and layer == status and MAP[id][1] ~= 'none' then
			return {midi={0xB0, id, ledValue(id)}, outport=PORT}
		end
	elseif status == STRIP_STATUS and STRIP[id - STRIP_BASE] then
		stripValue[id - STRIP_BASE] = value
		stripText[id - STRIP_BASE] = type(valueString) == 'string' and string.match(valueString, '%S.*') or nil
		if id - STRIP_BASE == stripMode then
			if not action then lcdTop = true; touch() end
			local t = {}
			appendStrip(t)
			return {midi=t, outport=PORT}
		end
	end
	return {}      -- never send the private control messages to the device
end

------------------------------------------------------------------ description
function controller_info()
	local PARAM = { CS_MUTE=CS_MUTE, CS_SOLO=CS_SOLO, CS_RECRDY=CS_RECRDY, CS_AUTO=CS_AUTO,
	                AUVOLUME=AUVOLUME, AUPAN=AUPAN, AUSEND1=AUSEND1 }
	local items, assignments = {}, {}
	local function add(item)
		items[#items+1] = item
		assignments[#assignments+1] = {control=item.name}
	end
	local function addButton(f, status, id)
		local item = {name=f.name, label=f.name, objectType='Button', midi={status, id, MIDI_LSB},
		              keyCmd=f.keyCmd, CSTrack=f.CSTrack, outport=PORT}
		if f.trackParam then item.trackParam = PARAM[f.trackParam] end
		if f.trackParam == 'CS_AUTO' then      -- toggles between Off and the given mode
			item.valueMode, item.multiply, item.midi = kAssignToggle, f.multiply, {status, id, 0x01}
		end
		add(item)
	end

	local notes = {}
	for note in pairs(MAP) do notes[#notes+1] = note end
	table.sort(notes)
	for _, note in ipairs(notes) do
		if MAP[note][2] and not MAP[note][2].note then addButton(MAP[note][2], 0xA0, note) end
		if MAP[note][3] and not MAP[note][3].note then addButton(MAP[note][3], 0xA1, note) end
	end
	for i, pair in ipairs(JOG) do
		addButton(pair[1], JOG_STATUS, i * 2 - 1)
		addButton(pair[2], JOG_STATUS, i * 2)
	end
	for i, s in ipairs(STRIP) do
		add({name=s.name, label=s.name, objectType=s.objectType, CSTrack=0, trackParam=PARAM[s.trackParam],
		     paramOffset=s.paramOffset, midi={STRIP_STATUS, STRIP_BASE + i, MIDI_LSB},
		     midiTouched={JOG_STATUS, TOUCH_BASE + i, MIDI_LSB}, outport=PORT})
	end

	return {
		model = 'MPC Studio',
		manufacturer = 'Akai Professional',
		version = VERSION,
		items = items,
		assignments = assignments,
	}
end
