-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /2026-02-21#20-32-00
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.script{
  path = "/2026-02-21#20-32-00/Lazik zielarz 2B",
  name = "Lazik zielarz 2B",
  active = true,
  code = function()
-- =========================
--  LAZIK ZIELARSKI (Warlock) v2.9a
--  FIX: osobne twarde komendy woreczek+sloik (wczesniej bylo nadpisanie zmiennych)
--  - chowanie po ZAKOŃCZENIU OCENY (stabilnie) + fallback timer
--  - /lazik         : start/stop (toggle)
--  - /lazik status  : status
--  - /lazik stop    : stop
--  - /lazstop       : PANIC: wysyla "przestan" + natychmiast STOP
--  - Kierunki: n;s;e;w;ne;nw;se;sw;u;d
-- =========================

Lazik = Lazik or {}
Lazik._trigs = Lazik._trigs or {}
Lazik._aliases = Lazik._aliases or {}

Lazik.active = Lazik.active or false
Lazik.mode = Lazik.mode or "idle"   -- idle | need_dir | moving | searching | waiting_dir
Lazik.lastMoveDir = Lazik.lastMoveDir or nil
Lazik.awaitingRoom = Lazik.awaitingRoom or false

Lazik.currentExits = Lazik.currentExits or {}
Lazik.searchCount = Lazik.searchCount or 0
Lazik.searching = Lazik.searching or false
Lazik.searchResolved = Lazik.searchResolved or false

Lazik.nextActionTimer = Lazik.nextActionTimer or nil
Lazik._arrivalFallbackTimer = Lazik._arrivalFallbackTimer or nil
Lazik.arrivalFallbackSeconds = Lazik.arrivalFallbackSeconds or 0.6

-- szybkość
Lazik.actionDelaySeconds = 0.0

-- po znalezieniu:
Lazik.bagAfterAssessDelay = 0.1      -- minimalnie po linii końca oceny
Lazik.bagFallbackSeconds  = 1.2      -- jeśli nie ma linii końca oceny

-- odstępy między komendami (żeby serwer nie zjadł)
Lazik.bagStepDelaySeconds = 0.20

-- ---------- CONFIG ----------
Lazik.msgNotFoundPattern = Lazik.msgNotFoundPattern or "znajdujesz zadnych ziol"
Lazik.msgFoundPattern    = Lazik.msgFoundPattern    or "Znajdujesz\\s+(.+)\\."
Lazik.cmdSearch = Lazik.cmdSearch or "szukaj ziol"
Lazik.cmdPanic  = Lazik.cmdPanic or "przestan"

-- koniec oceny (te same co w Zielniku)
Lazik.assessStopPattern1 = Lazik.assessStopPattern1 or "^Wiesz jak rozpoznac,.*$"
Lazik.assessStopPattern2 = Lazik.assessStopPattern2 or "^Nie wiesz jak rozpoznac,.*$"

-- ====== TWARDЕ KOMENDY: WORECZEK ======
Lazik.cmdPouchOpen  = Lazik.cmdPouchOpen  or "otworz woreczek"
Lazik.cmdPouchPut   = Lazik.cmdPouchPut   or "wloz ziola do woreczka"
Lazik.cmdPouchClose = Lazik.cmdPouchClose or "zamknij woreczek"

-- ====== TWARDЕ KOMENDY: SLOIK ======
Lazik.cmdJarOpen  = Lazik.cmdJarOpen  or "otworz sloik"
Lazik.cmdJarPut   = Lazik.cmdJarPut   or "wloz ziola do sloika"
Lazik.cmdJarClose = Lazik.cmdJarClose or "zamknij sloik"

-- watchdog (cichy)
Lazik.searchWatchdogSeconds = 10
Lazik._watchdogTimer = Lazik._watchdogTimer or nil

-- stan “czekam na ocenę -> chowanie”
Lazik.pendingBag = Lazik.pendingBag or false
Lazik._pendingProceedFn = Lazik._pendingProceedFn or nil
Lazik._bagFallbackTimer = Lazik._bagFallbackTimer or nil
Lazik._bagTimers = Lazik._bagTimers or {}

Lazik.verbose = Lazik.verbose or false -- debug na życzenie

-- ---------- utils ----------
local function trim(s)
  s = s or ""
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function stripAngleTags(s)
  s = s or ""
  return (s:gsub("<[^>]+>", ""))
end

local function stripAnsi(s)
  s = s or ""
  return (s:gsub("\27%[[0-9;]*m", ""))
end

local function cleanLine(s)
  return trim(stripAnsi(stripAngleTags(s or "")))
end

local function uniq(list)
  local seen, out = {}, {}
  for _,v in ipairs(list or {}) do
    if v and v ~= "" and not seen[v] then
      seen[v] = true
      table.insert(out, v)
    end
  end
  return out
end

local function dirOpposite(d)
  local m = {
    n="s", s="n",
    e="w", w="e",
    ne="sw", sw="ne",
    nw="se", se="nw",
    u="d", d="u",
  }
  return m[d]
end

local function killAll(list, killerFn)
  for _,id in ipairs(list or {}) do pcall(killerFn, id) end
end

local function lazMsg(color, txt)
  cecho(("\n%s[LAZIK] %s\n"):format(color or "<green>", stripAngleTags(txt or "")))
end

local function lazDebug(color, txt)
  if Lazik.verbose then lazMsg(color, txt) end
end

local function normPL(s)
  s = cleanLine(s):lower()
  s = s:gsub("ą","a"):gsub("ć","c"):gsub("ę","e"):gsub("ł","l")
       :gsub("ń","n"):gsub("ó","o"):gsub("ś","s"):gsub("ż","z"):gsub("ź","z")
  return s
end

local function parseDirsFromText(s)
  s = normPL(s)
  local out = {}
  local function add(d) table.insert(out, d) end

  for token in s:gmatch("[%a%-]+") do
    token = token:gsub("%s+", "")
    if token == "polnoc" then add("n") end
    if token == "poludnie" then add("s") end
    if token == "wschod" then add("e") end
    if token == "zachod" then add("w") end
    if token == "gora" then add("u") end
    if token == "dol" then add("d") end
    if token == "polnocny-wschod" or token == "polnocno-wschod" then add("ne") end
    if token == "polnocny-zachod" or token == "polnocno-zachod" then add("nw") end
    if token == "poludniowy-wschod" or token == "poludniowo-wschod" then add("se") end
    if token == "poludniowy-zachod" or token == "poludniowo-zachod" then add("sw") end
  end

  for token in s:gmatch("%f[%a]([a-z]+)%f[^%a]") do
    if token == "n" or token == "s" or token == "e" or token == "w"
      or token == "ne" or token == "nw" or token == "se" or token == "sw"
      or token == "u" or token == "d"
    then
      add(token)
    end
  end

  return uniq(out)
end

-- ---------- BAG (twardo, po ocenie): woreczek + sloik ----------
local function killBagTimers()
  for _,tid in ipairs(Lazik._bagTimers or {}) do pcall(killTimer, tid) end
  Lazik._bagTimers = {}
end

local function killBagFallback()
  if Lazik._bagFallbackTimer then
    pcall(killTimer, Lazik._bagFallbackTimer)
    Lazik._bagFallbackTimer = nil
  end
end

local function scheduleSend(delay, cmd)
  local t = tempTimer(delay, function()
    if Lazik.active then send(cmd) end
  end)
  table.insert(Lazik._bagTimers, t)
end

function Lazik._bagDoAndProceed()
  if not Lazik.active then return end
  Lazik.pendingBag = false
  killBagFallback()
  killBagTimers()

  local step = tonumber(Lazik.bagStepDelaySeconds or 0.2) or 0.2
  if step < 0 then step = 0 end

  -- PLAN:
  -- woreczek: open -> put -> close
  -- sloik   : open -> put -> close
  -- potem proceed()

  local t = 0.0

  -- woreczek
  scheduleSend(t, Lazik.cmdPouchOpen);  t = t + step
  scheduleSend(t, Lazik.cmdPouchPut);   t = t + step
  scheduleSend(t, Lazik.cmdPouchClose); t = t + step

  -- sloik (fallback)
  scheduleSend(t, Lazik.cmdJarOpen);    t = t + step
  scheduleSend(t, Lazik.cmdJarPut);     t = t + step
  scheduleSend(t, Lazik.cmdJarClose);   t = t + step

  -- proceed na końcu
  local tProceed = tempTimer(t, function()
    if not Lazik.active then return end
    local fn = Lazik._pendingProceedFn
    Lazik._pendingProceedFn = nil
    if type(fn) == "function" then fn() end
  end)
  table.insert(Lazik._bagTimers, tProceed)
end

function Lazik._armBagAfterFind(proceedFn)
  Lazik.pendingBag = true
  Lazik._pendingProceedFn = proceedFn

  killBagFallback()
  local fb = tonumber(Lazik.bagFallbackSeconds or 1.2) or 1.2
  if fb < 0.2 then fb = 0.2 end

  Lazik._bagFallbackTimer = tempTimer(fb, function()
    Lazik._bagFallbackTimer = nil
    if Lazik.active and Lazik.pendingBag then
      Lazik._bagDoAndProceed()
    end
  end)
end

function Lazik._onAssessFinished()
  if not Lazik.active then return end
  if not Lazik.pendingBag then return end

  local d = tonumber(Lazik.bagAfterAssessDelay or 0.1) or 0.1
  if d < 0 then d = 0 end

  tempTimer(d, function()
    if Lazik.active and Lazik.pendingBag then
      Lazik._bagDoAndProceed()
    end
  end)
end

-- ---------- watchdog ----------
local function watchdogKill()
  if Lazik._watchdogTimer then
    pcall(killTimer, Lazik._watchdogTimer)
    Lazik._watchdogTimer = nil
  end
end

local function watchdogReset()
  watchdogKill()
  Lazik._watchdogTimer = tempTimer(Lazik.searchWatchdogSeconds, function()
    if Lazik.active and Lazik.searching and Lazik.mode == "searching" then
      Lazik.searching = false
      Lazik.searchResolved = true
      Lazik._afterSearch(false)
    end
  end)
end

-- ---------- move fallback ----------
local function arrivalFallbackKill()
  if Lazik._arrivalFallbackTimer then
    pcall(killTimer, Lazik._arrivalFallbackTimer)
    Lazik._arrivalFallbackTimer = nil
  end
end

local function arrivalFallbackStart()
  arrivalFallbackKill()
  Lazik._arrivalFallbackTimer = tempTimer(Lazik.arrivalFallbackSeconds, function()
    Lazik._arrivalFallbackTimer = nil
    if Lazik.active and Lazik.awaitingRoom then
      Lazik.awaitingRoom = false
      Lazik._beginRoomCycle()
    end
  end)
end

-- ---------- next action timer ----------
local function nextActionKill()
  if Lazik.nextActionTimer then
    pcall(killTimer, Lazik.nextActionTimer)
    Lazik.nextActionTimer = nil
  end
end

function Lazik.scheduleNextAction(fn, delay)
  nextActionKill()
  delay = tonumber(delay or 0) or 0
  if delay <= 0 then fn(); return end
  Lazik.nextActionTimer = tempTimer(delay, function()
    Lazik.nextActionTimer = nil
    if not Lazik.active then return end
    fn()
  end)
end

-- ---------- stop/start ----------
function Lazik._stopInternal(silent)
  Lazik.active = false
  Lazik.mode = "idle"
  Lazik.awaitingRoom = false
  Lazik.currentExits = {}
  Lazik.searchCount = 0
  Lazik.searching = false
  Lazik.searchResolved = false

  Lazik.pendingBag = false
  Lazik._pendingProceedFn = nil
  killBagFallback()
  killBagTimers()

  nextActionKill()
  arrivalFallbackKill()
  watchdogKill()

  if not silent then lazMsg("<red>", "Stop.") end
end

function Lazik.start()
  Lazik.active = true
  Lazik.mode = "need_dir"
  Lazik.awaitingRoom = false
  Lazik.searchCount = 0
  Lazik.searching = false
  Lazik.searchResolved = false

  Lazik.pendingBag = false
  Lazik._pendingProceedFn = nil
  killBagFallback()
  killBagTimers()

  nextActionKill()
  arrivalFallbackKill()
  watchdogKill()

  lazMsg("<green>", "Start. Podaj kierunek (n/s/e/w/ne/nw/se/sw/u/d).")
end

function Lazik.stop()
  Lazik._stopInternal(false)
end

function Lazik.panicStop()
  send(Lazik.cmdPanic)
  Lazik._stopInternal(false)
  lazMsg("<red>", "PANIC: wyslano 'przestan' i zatrzymano lazika.")
end

function Lazik.toggle()
  if Lazik.active then Lazik.stop() else Lazik.start() end
end

function Lazik.status()
  local ex = table.concat(Lazik.currentExits or {}, ", ")
  lazMsg("<cyan>", ("active=%s mode=%s lastMove=%s search=%d exits=[%s] pendingBag=%s")
    :format(tostring(Lazik.active), tostring(Lazik.mode), tostring(Lazik.lastMoveDir),
      tonumber(Lazik.searchCount or 0), ex, tostring(Lazik.pendingBag)))
end

-- ---------- searching ----------
function Lazik._beginRoomCycle()
  Lazik.searchCount = 0
  Lazik.searching = false
  Lazik.searchResolved = false
  Lazik._doSearch()
end

function Lazik._doSearch()
  if not Lazik.active then return end
  if Lazik.searching then return end
  if Lazik.pendingBag then return end

  Lazik.searchCount = (Lazik.searchCount or 0) + 1
  Lazik.searching = true
  Lazik.searchResolved = false
  Lazik.mode = "searching"

  send(Lazik.cmdSearch)
  watchdogReset()
end

function Lazik._afterSearch(found)
  if not Lazik.active then return end

  Lazik.searching = false
  Lazik.searchResolved = true
  watchdogKill()

  local proceed = function()
    if not Lazik.active then return end
    if (Lazik.searchCount or 0) < 2 then
      Lazik.scheduleNextAction(function() Lazik._doSearch() end, Lazik.actionDelaySeconds)
      return
    end
    Lazik.scheduleNextAction(function() Lazik._moveIfPossibleOrWait() end, Lazik.actionDelaySeconds)
  end

  if found then
    Lazik._armBagAfterFind(proceed)
  else
    proceed()
  end
end

-- ---------- moving ----------
function Lazik._moveIfPossibleOrWait()
  if not Lazik.active then return end
  if Lazik.pendingBag then return end

  local exits = Lazik.currentExits or {}
  local n = #exits

  if n == 0 then
    Lazik.mode = "waiting_dir"
    lazMsg("<yellow>", "Nie znam wyjść (0). Podaj ręcznie kierunek.")
    return
  end

  if n > 2 then
    Lazik.mode = "waiting_dir"
    lazMsg("<yellow>", ("Skrzyżowanie (%d wyjść). Czekam na Twój kierunek."):format(n))
    return
  end

  if n == 1 then
    Lazik.mode = "waiting_dir"
    lazMsg("<yellow>", ("Tylko 1 wyjście (%s). Czekam na Twój kierunek."):format(exits[1]))
    return
  end

  if not Lazik.lastMoveDir then
    Lazik.mode = "waiting_dir"
    lazMsg("<yellow>", "Nie wiem skąd przyszedłem (brak lastMoveDir). Podaj kierunek.")
    return
  end

  local back = dirOpposite(Lazik.lastMoveDir)
  local a, b = exits[1], exits[2]
  local nextDir

  if a ~= back and b == back then nextDir = a
  elseif b ~= back and a == back then nextDir = b
  elseif a ~= back and b ~= back then nextDir = a
  else
    Lazik.mode = "waiting_dir"
    lazMsg("<yellow>", "Nie potrafię wybrać kierunku automatycznie. Podaj kierunek.")
    return
  end

  Lazik._go(nextDir)
end

function Lazik._go(dir)
  if not Lazik.active then return end
  dir = (dir or ""):lower()
  if dir == "" then return end
  if Lazik.pendingBag then return end

  Lazik.lastMoveDir = dir
  Lazik.awaitingRoom = true
  Lazik.mode = "moving"
  Lazik.searching = false
  Lazik.searchResolved = false

  Lazik.currentExits = {}
  arrivalFallbackStart()
  watchdogKill()
  send(dir)
end

function Lazik.onUserDirection(dir)
  dir = (dir or ""):lower()
  local ok = (dir == "n" or dir == "s" or dir == "e" or dir == "w"
    or dir == "ne" or dir == "nw" or dir == "se" or dir == "sw"
    or dir == "u" or dir == "d")
  if not ok then return end

  if not Lazik.active then
    send(dir)
    return
  end

  Lazik.pendingBag = false
  Lazik._pendingProceedFn = nil
  killBagFallback()
  killBagTimers()

  nextActionKill()
  arrivalFallbackKill()
  watchdogKill()

  Lazik._go(dir)
end

-- ---------- handlers ----------
function Lazik._onExitLineFromRawLine(rawLine)
  if not Lazik.active then return end
  local ln = cleanLine(rawLine or "")
  if ln == "" then return end

  local after = ln:match(":%s*(.+)$")
  if not after then return end

  after = after:gsub("%.$", "")
  local dirs = parseDirsFromText(after)
  if #dirs == 0 then
    lazDebug("<yellow>", "Wyjscia: nie sparsowalem: " .. after)
    return
  end

  Lazik.currentExits = dirs

  if Lazik.awaitingRoom then
    Lazik.awaitingRoom = false
    arrivalFallbackKill()
    Lazik._beginRoomCycle()
  end
end

function Lazik._onNotFound()
  if not Lazik.active then return end
  if not Lazik.searching or Lazik.searchResolved then return end
  Lazik.searchResolved = true
  Lazik._afterSearch(false)
end

function Lazik._onFound(foundWhat)
  if not Lazik.active then return end
  if not Lazik.searching or Lazik.searchResolved then return end

  local what = normPL(foundWhat or "")
  if what:match("^sie%s") or what:match("^sie$") then return end

  Lazik.searchResolved = true
  Lazik._afterSearch(true)
end

-- ---------- install ----------
local function killInstalled()
  killAll(Lazik._trigs, killTrigger)
  Lazik._trigs = {}
  killAll(Lazik._aliases, killAlias)
  Lazik._aliases = {}
end

local function install()
  killInstalled()

  local aCmd = tempAlias("^/lazik(.*)$", function()
    local raw = trim(matches[2] or "")
    local low = raw:lower()
    if low == "" then Lazik.toggle(); return end
    if low:match("^stop") then Lazik.stop(); return end
    if low:match("^status") then Lazik.status(); return end
    cecho("\n<yellow>[LAZIK] Uzycie: /lazik | /lazik stop | /lazik status\n")
  end)
  table.insert(Lazik._aliases, aCmd)

  local aPanic = tempAlias("^/lazstop$", function()
    Lazik.panicStop()
  end)
  table.insert(Lazik._aliases, aPanic)

  local aDir = tempAlias("^(n|s|e|w|ne|nw|se|sw|u|d)$", function()
    Lazik.onUserDirection(matches[2] or matches[1] or matches[0])
  end)
  table.insert(Lazik._aliases, aDir)

  -- wyjścia: lekkie "wyj" + parsowanie z raw line
  local tExitAny = tempRegexTrigger("wyj", function()
    Lazik._onExitLineFromRawLine(line or matches[0] or "")
  end)
  table.insert(Lazik._trigs, tExitAny)

  -- wynik szukania: brak
  local tNF = tempRegexTrigger(Lazik.msgNotFoundPattern, function()
    Lazik._onNotFound()
  end)
  table.insert(Lazik._trigs, tNF)

  -- wynik szukania: znaleziono
  local tF = tempRegexTrigger(Lazik.msgFoundPattern, function()
    Lazik._onFound(matches[2] or matches[1] or "")
  end)
  table.insert(Lazik._trigs, tF)

  -- KONIEC OCENY (klucz do stabilnego chowania)
  local tAssess1 = tempRegexTrigger(Lazik.assessStopPattern1, function()
    Lazik._onAssessFinished()
  end)
  table.insert(Lazik._trigs, tAssess1)

  local tAssess2 = tempRegexTrigger(Lazik.assessStopPattern2, function()
    Lazik._onAssessFinished()
  end)
  table.insert(Lazik._trigs, tAssess2)

  cecho("\n<green>[LAZIK] v2.9a zaladowany. /lazik  (panic: /lazstop)\n")
end

install()
  end,
}


end
