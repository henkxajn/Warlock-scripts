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
  path = "/2026-02-21#20-32-00/Gornik",
  name = "Gornik",
  active = true,
  code = function()
Gornik = Gornik or {}

do
  local MOD_NAME     = "Gornik"
  local SAVE_KEY     = "Gornik_state"
  local BUFFER_LINES = 12

  local PH_SUPPORT_DONE_A = "konczysz prace nad podpora"
  local PH_SUPPORT_DONE_B = "Oglednie przygladasz sie calosci"

  local PH_CORRIDOR_A     = "korytarz"
  local PH_CORRIDOR_B     = "przedluza"

  local PH_NO_NAILS_A     = "Masz zbyt malo gwozdzi"
  local PH_NO_NAILS_B     = "aby zbic cala konstrukcje"

  -- prompt / pytanie po nieudanym weź
  local PH_WEZ_CO         = "wez co"

  local VALID_DIR = { n=true,s=true,e=true,w=true, ne=true,nw=true,se=true,sw=true }

  -- okno zbierania loot
  local LOOT_IDLE_TIMEOUT = 2.5  -- ile sekund od OSTATNIEJ linii loot czekamy zanim zakończymy

  -- ===========
  -- Helpers
  -- ===========
  local function _t(x) return type(x) end

  local function _trim(s)
    if _t(s) ~= "string" then return "" end
    s = string.gsub(s, "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    return s
  end

  local function _send(cmd)
    if _t(cmd) ~= "string" or cmd == "" then return end
    send(cmd)
  end

  local function _tableInit(x)
    if _t(x) ~= "table" then return {} end
    return x
  end

  local function _lower(s)
    if _t(s) ~= "string" then return "" end
    return string.lower(s)
  end

  local function _depl(s)
    if _t(s) ~= "string" then return "" end
    local map = {
      ["ą"]="a",["ć"]="c",["ę"]="e",["ł"]="l",["ń"]="n",["ó"]="o",["ś"]="s",["ż"]="z",["ź"]="z",
      ["Ą"]="a",["Ć"]="c",["Ę"]="e",["Ł"]="l",["Ń"]="n",["Ó"]="o",["Ś"]="s",["Ż"]="z",["Ź"]="z",
    }
    return (string.gsub(s, "[ąćęłńóśżźĄĆĘŁŃÓŚŻŹ]", map))
  end

  local function _normalize(s)
    if _t(s) ~= "string" then return "" end
    s = _depl(_lower(s))
    s = string.gsub(s, "[%.,%!%?%;:%)]", " ")
    s = string.gsub(s, "[%(%[%]\"']", " ")
    s = string.gsub(s, "%s+", " ")
    s = _trim(s)
    return s
  end

  local function _contains(hay, needle)
    if _t(hay) ~= "string" or _t(needle) ~= "string" then return false end
    if hay == "" or needle == "" then return false end
    return (string.find(hay, needle, 1, true) ~= nil)
  end

  -- ===========
  -- Ikony/komunikaty
  -- ===========
  local ICON_PICK_LEFT   = "⛏⛏"
  local ICON_PICK_RIGHT  = "⛏⛏"
  local ICON_ORE_LEFT    = "🪨"
  local ICON_ORE_RIGHT   = "🪨"
  local ICON_COAL_LEFT   = "⚫"
  local ICON_COAL_RIGHT  = "⚫"
  local ICON_NAILS_LEFT  = "🔩"
  local ICON_NAILS_RIGHT = "🔩"

  local DIR_WORD = {
    n="polnoc", s="poludnie", e="wschod", w="zachod",
    ne="polnocny wschod", nw="polnocny zachod",
    se="poludniowy wschod", sw="poludniowy zachod",
  }

  function Gornik:_dirToWord(dir)
    if _t(dir) ~= "string" then return "?" end
    dir = _normalize(dir)
    dir = string.gsub(dir, "%s+", "")
    return DIR_WORD[dir] or "?"
  end

  function Gornik:_msgStart(dir)
    local word = self:_dirToWord(dir)
    return string.format("%s  Fedrujesz na %s  %s", ICON_PICK_LEFT, word, ICON_PICK_RIGHT)
  end

  function Gornik:_msgFinishHeader()
    return string.format("%s%s  Konczysz fedrowanie  %s%s", ICON_ORE_LEFT, ICON_COAL_LEFT, ICON_COAL_RIGHT, ICON_ORE_RIGHT)
  end

  function Gornik:_msgNoNails()
    return string.format("%s  Kup gwozdzie  %s", ICON_NAILS_LEFT, ICON_NAILS_RIGHT)
  end

  function Gornik:_print(colorName, msg, newlineBefore, newlineAfter)
    if _t(msg) ~= "string" then return end
    if newlineBefore then echo("\n") end

    local usedColor = false
    if _t(fg) == "function" and _t(resetFormat) == "function"
       and _t(colorName) == "string" and colorName ~= "" then
      local ok = pcall(function() fg(colorName) end)
      if ok then usedColor = true end
    end

    echo(msg)

    if usedColor and _t(resetFormat) == "function" then
      pcall(resetFormat)
    end

    if newlineAfter then echo("\n") end
  end

  -- ===========
  -- Trwałość
  -- ===========
  local function _getStateFilePath()
    local home = "."
    if _t(getMudletHomeDir) == "function" then home = getMudletHomeDir() end

    local profile = "default"
    if _t(getProfileName) == "function" then
      local p = getProfileName()
      if _t(p) == "string" and p ~= "" then profile = p end
    end
    return home .. "/" .. profile .. "/" .. SAVE_KEY .. ".lua"
  end

  local function _hasSaveTable()
    return (_t(saveTable) == "function" and _t(loadTable) == "function")
  end

  local function _hasTableSave()
    return (_t(table) == "table" and _t(table.save) == "function" and _t(table.load) == "function")
  end

  function Gornik:_saveState()
    self.state = _tableInit(self.state)

    if _hasSaveTable() then
      local ok = pcall(function() saveTable(self.state, SAVE_KEY) end)
      if ok then return true end
    end

    if _hasTableSave() then
      local path = _getStateFilePath()
      local ok = pcall(function() table.save(path, self.state) end)
      if ok then return true end
    end

    self:_print("red", MOD_NAME .. ": Nie moge zapisac stanu.", true, true)
    return false
  end

  function Gornik:_loadState()
    local loaded = nil

    if _hasSaveTable() then
      local ok, res = pcall(function() return loadTable(SAVE_KEY) end)
      if ok then loaded = res end
    end

    if (loaded == nil or _t(loaded) ~= "table") and _hasTableSave() then
      local path = _getStateFilePath()
      local ok, res = pcall(function() return table.load(path) end)
      if ok then loaded = res end
    end

    if _t(loaded) ~= "table" then loaded = {} end
    self.state = loaded
    return true
  end

  function Gornik:_defaultState()
    return {
      active = false,
      dir = nil,
      stage = "idle",        -- idle | support_wait | mining_wait | loot_collect
      mined = false,
      looted = false,
      buffer = {},
      lootLines = {},
      stats = {},
      unknownLoot = {},
    }
  end

  function Gornik:_ensureState()
    if _t(self.state) ~= "table" then self.state = self:_defaultState() end
    local def = self:_defaultState()
    for k, v in pairs(def) do
      if self.state[k] == nil then self.state[k] = v end
    end
    if _t(self.state.buffer) ~= "table" then self.state.buffer = {} end
    if _t(self.state.lootLines) ~= "table" then self.state.lootLines = {} end
    if _t(self.state.stats) ~= "table" then self.state.stats = {} end
    if _t(self.state.unknownLoot) ~= "table" then self.state.unknownLoot = {} end
  end

  -- ===========
  -- Runtime
  -- ===========
  function Gornik:_ensureRuntime()
    self.rt = self.rt or {}
    self.rt.alias_gs = self.rt.alias_gs or nil
    self.rt.trig_all = self.rt.trig_all or nil
    self.rt.timer_loot = self.rt.timer_loot or nil
  end

  function Gornik:_armLineTrigger()
    self:_ensureRuntime()
    if self.rt.trig_all then return end

    self.rt.trig_all = tempRegexTrigger("^.*$", function()
      local line = (matches and matches[1]) or ""
      Gornik:_onLine(line)
    end)
  end

  function Gornik:_disarmLineTrigger()
    self:_ensureRuntime()
    if self.rt.trig_all then
      pcall(killTrigger, self.rt.trig_all)
      self.rt.trig_all = nil
    end
  end

  local function _killLootTimer(self)
    if self and self.rt and self.rt.timer_loot then
      pcall(killTimer, self.rt.timer_loot)
      self.rt.timer_loot = nil
    end
  end

  -- ===========
  -- Bufor
  -- ===========
  function Gornik:_pushLine(line)
    table.insert(self.state.buffer, line or "")
    while #self.state.buffer > BUFFER_LINES do table.remove(self.state.buffer, 1) end
  end

  function Gornik:_joinedBufferNorm()
    return _normalize(table.concat(self.state.buffer, "\n"))
  end

  -- ===========
  -- Detekcje
  -- ===========
  function Gornik:_detectSupportDone(bufNorm)
    return _contains(bufNorm, _normalize(PH_SUPPORT_DONE_A)) or _contains(bufNorm, _normalize(PH_SUPPORT_DONE_B))
  end

  function Gornik:_detectNoNails(bufNorm)
    return _contains(bufNorm, _normalize(PH_NO_NAILS_A)) and _contains(bufNorm, _normalize(PH_NO_NAILS_B))
  end

  function Gornik:_detectCorridorExtended(bufNorm)
    return _contains(bufNorm, _normalize(PH_CORRIDOR_A)) and _contains(bufNorm, _normalize(PH_CORRIDOR_B))
  end

  -- ===========
  -- LOOT parsing (segmenty + liczby)
  -- ===========
  local NUM_WORD = {
    jeden=1, jedna=1, jedno=1,
    dwa=2, dwie=2,
    trzy=3, cztery=4,
    piec=5, szesc=6, siedem=7, osiem=8, dziewiec=9, dziesiec=10,
    jedenascie=11, dwanascie=12, trzynascie=13, czternascie=14, pietnascie=15,
    szesnascie=16, siedemnascie=17, osiemnascie=18, dziewietnascie=19, dwadziescia=20,
  }

  local function _cleanSegStart(seg)
    seg = seg or ""
    seg = string.gsub(seg, "^[^%w]+", "")
    return _trim(seg)
  end

  local function _extractQtyFromSegment(segNorm)
    segNorm = _cleanSegStart(segNorm)
    if segNorm == "" then return 1 end

    local n = string.match(segNorm, "^(%d+)%s+")
    if n then return tonumber(n) end

    local w = string.match(segNorm, "^(%a+)%s+")
    if w then
      w = _normalize(w)
      local v = NUM_WORD[w]
      if v then return v end
    end

    local segPad = " " .. segNorm .. " "
    for word, v in pairs(NUM_WORD) do
      if string.find(segPad, " " .. word .. " ", 1, true) then
        return v
      end
    end

    return 1
  end

  local function _splitSegments(s)
    s = " " .. (s or "") .. " "
    s = string.gsub(s, " oraz ", " i ")
    s = _trim(s)

    local out = {}
    local rest = s
    while true do
      local p = string.find(rest, " i ", 1, true)
      if not p then
        local last = _trim(rest)
        if last ~= "" then table.insert(out, last) end
        break
      end
      local left = _trim(string.sub(rest, 1, p - 1))
      if left ~= "" then table.insert(out, left) end
      rest = string.sub(rest, p + 3)
    end
    return out
  end

  function Gornik:_matchSegmentToOre(segNorm)
    if segNorm == "" then return nil end

    if _contains(segNorm, "smolist") or _contains(segNorm, "wegiel") then return "Wegiel" end
    if _contains(segNorm, "granit") then return "Granit" end

    if _contains(segNorm, "bialosrebrzyst") or (_contains(segNorm, "bial") and _contains(segNorm, "srebrzyst")) then
      return "Mithryl"
    end
    if _contains(segNorm, "polyskuj") then return "Platyna" end
    if _contains(segNorm, "srebrzyst") then return "Srebro" end

    if _contains(segNorm, "blekit") and _contains(segNorm, "bial") then return "Cynk" end
    if _contains(segNorm, "matow") and _contains(segNorm, "szar") then return "Cyna" end
    if _contains(segNorm, "ciezk") and _contains(segNorm, "szar") then return "Olow" end
    if _contains(segNorm, "brunat") and _contains(segNorm, "ciemn") then return "Zelazo" end
    if _contains(segNorm, "czerwon") then return "Miedz" end

    if _contains(segNorm, "zloto") then return "Zloto" end
    return nil
  end

  function Gornik:_parseLootCounts(lines)
    local counts, any = {}, false

    for _, raw in ipairs(_tableInit(lines)) do
      local norm = _normalize(raw or "")
      if norm ~= "" then
        local isTake = _contains(norm, "bierzesz") or _contains(norm, "biezesz")
        if isTake then
          local cut = norm
          local p = string.find(cut, "bierzesz", 1, true)
          if not p then p = string.find(cut, "biezesz", 1, true) end
          if p then cut = _trim(string.sub(cut, p + 7)) end

          local segs = _splitSegments(cut)
          for _, seg in ipairs(segs) do
            seg = _normalize(seg)
            local qty = _extractQtyFromSegment(seg)
            local ore = self:_matchSegmentToOre(seg)
            if ore then
              counts[ore] = (counts[ore] or 0) + (qty or 1)
              any = true
            end
          end
        end
      end
    end

    return counts, any
  end

  function Gornik:_incStats(counts)
    self.state.stats = _tableInit(self.state.stats)
    for name, n in pairs(_tableInit(counts)) do
      local prev = tonumber(self.state.stats[name]) or 0
      self.state.stats[name] = prev + (tonumber(n) or 0)
    end
  end

  function Gornik:_rememberUnknownLoot(lines)
    self.state.unknownLoot = _tableInit(self.state.unknownLoot)
    for _, raw in ipairs(_tableInit(lines)) do
      local norm = _normalize(raw or "")
      if norm ~= "" then
        self.state.unknownLoot[norm] = (tonumber(self.state.unknownLoot[norm]) or 0) + 1
      end
    end
  end

  function Gornik:_formatLootSummary(counts)
    local parts = {}
    for name, n in pairs(_tableInit(counts)) do
      table.insert(parts, { name=name, n=tonumber(n) or 0 })
    end
    table.sort(parts, function(a,b)
      if a.n == b.n then return a.name < b.name end
      return a.n > b.n
    end)

    if #parts == 0 then return "Zebrano: (nie rozpoznano)" end

    local out = "Zebrano: "
    for i, it in ipairs(parts) do
      out = out .. string.format("%dx %s", it.n, it.name)
      if i < #parts then out = out .. ", " end
    end
    return out
  end

  -- ===========
  -- Loot collection (NOWE: timer odnawiany przy każdej linii)
  -- ===========
  function Gornik:_armLootIdleTimer()
    _killLootTimer(self)
    self.rt.timer_loot = tempTimer(LOOT_IDLE_TIMEOUT, function()
      Gornik:_finishLootCollection()
    end)
  end

  function Gornik:_startLootCollection()
    self.state.stage = "loot_collect"
    self.state.lootLines = {}
    self:_armLootIdleTimer()
  end

  function Gornik:_finishLootCollection()
    if not self.state or self.state.stage ~= "loot_collect" then return end

    _killLootTimer(self)

    local lines = _tableInit(self.state.lootLines)
    local counts, any = self:_parseLootCounts(lines)

    self:_print("yellow", self:_msgFinishHeader(), true, true)
    self:_print("yellow", self:_formatLootSummary(counts), false, true)

    if any then
      self:_incStats(counts)
    else
      self:_rememberUnknownLoot(lines)
    end

    self.state.looted = true
    self.state.active = false
    self.state.stage = "idle"
    self:_saveState()

    self:_disarmLineTrigger()
  end

  -- ===========
  -- Main
  -- ===========
  function Gornik:_onLine(line)
    if not self.state or not self.state.active then return end

    self:_pushLine(line)
    local bufNorm = self:_joinedBufferNorm()

    if self:_detectNoNails(bufNorm) then
      self.state.active = false
      self.state.stage = "idle"
      self:_saveState()
      self:_disarmLineTrigger()
      self:_print("red", self:_msgNoNails(), true, true)
      return
    end

    -- Loot collect: zbieraj, odnawiaj timer, zakończ przy "> wez co"
    if self.state.stage == "loot_collect" then
      table.insert(self.state.lootLines, line or "")

      local ln = _normalize(line or "")
      if _contains(ln, PH_WEZ_CO) then
        -- prompt wrócił -> kończymy szybko
        _killLootTimer(self)
        self.rt.timer_loot = tempTimer(0.05, function()
          Gornik:_finishLootCollection()
        end)
        return
      end

      -- każda linia loot przedłuża okno
      self:_armLootIdleTimer()
      return
    end

    if self.state.stage == "support_wait" and not self.state.mined then
      if self:_detectSupportDone(bufNorm) then
        local dir = self.state.dir
        if _t(dir) ~= "string" or dir == "" then
          self:_print("yellow", "Brak kierunku. Zatrzymuje.", true, true)
          self.state.active = false
          self.state.stage = "idle"
          self:_saveState()
          self:_disarmLineTrigger()
          return
        end

        _send("kuj na " .. dir)
        self.state.mined = true
        self.state.stage = "mining_wait"
        self:_saveState()
      end
    end

    if self.state.stage == "mining_wait" and not self.state.looted then
      if self:_detectCorridorExtended(bufNorm) then
        _send("wez rudy")
        _send("wez wegle")
        self:_startLootCollection()
        self:_saveState()
        return
      end
    end
  end

  -- ===========
  -- Public: start/stop/stats/debug
  -- ===========
  function Gornik:start(dir)
    self:_loadState()
    self:_ensureState()
    self:_ensureRuntime()

    dir = _normalize(dir or "")
    dir = string.gsub(dir, "%s+", "")

    if not VALID_DIR[dir] then
      self:_print("yellow", "Zly kierunek: '"..tostring(dir).."'. Dozwolone: n,s,e,w,ne,nw,se,sw", true, true)
      return
    end

    self.state.active = true
    self.state.dir = dir
    self.state.stage = "support_wait"
    self.state.mined = false
    self.state.looted = false
    self.state.buffer = {}
    self.state.lootLines = {}

    self:_saveState()
    self:_armLineTrigger()

    _send("ustaw bal;ustaw bal")
    _send("wsun bal")
    self:_print("yellow", self:_msgStart(dir), true, true)
  end

  function Gornik:stop(silent)
    self:_loadState()
    self:_ensureState()
    self:_ensureRuntime()

    self.state.active = false
    self.state.stage = "idle"
    self:_saveState()

    _killLootTimer(self)
    self:_disarmLineTrigger()

    if not silent then
      self:_print("yellow", "Stop.", true, true)
    end
  end

  function Gornik:showStats()
    self:_loadState(); self:_ensureState()

    local stats = _tableInit(self.state.stats)
    local list = {}
    for k, v in pairs(stats) do
      table.insert(list, { name=tostring(k), n=tonumber(v) or 0 })
    end
    table.sort(list, function(a,b)
      if a.n == b.n then return a.name < b.name end
      return a.n > b.n
    end)

    self:_print("yellow", "Statystyki (lacznie):", true, true)
    if #list == 0 then
      self:_print("yellow", "(brak danych)", false, true)
      return
    end
    for _, it in ipairs(list) do
      self:_print("yellow", string.format(" - %s: %d", it.name, it.n), false, true)
    end
  end

  function Gornik:resetStats()
    self:_loadState(); self:_ensureState()
    self.state.stats = {}
    self.state.unknownLoot = {}
    self:_saveState()
    self:_print("yellow", "Statystyki wyzerowane.", true, true)
  end

  function Gornik:showUnknownLoot()
    self:_loadState(); self:_ensureState()
    local u = _tableInit(self.state.unknownLoot)
    local list = {}
    for k, v in pairs(u) do
      table.insert(list, { line=tostring(k), n=tonumber(v) or 0 })
    end
    table.sort(list, function(a,b)
      if a.n == b.n then return a.line < b.line end
      return a.n > b.n
    end)

    self:_print("yellow", "Nieznane linie loot (debug):", true, true)
    if #list == 0 then
      self:_print("yellow", "(brak)", false, true)
      return
    end
    for _, it in ipairs(list) do
      self:_print("yellow", string.format(" - (%d) %s", it.n, it.line), false, true)
    end
  end

  function Gornik:_installAlias()
    self:_ensureRuntime()
    if self.rt.alias_gs then return end

    self.rt.alias_gs = tempAlias("^/gs(?:\\s+(.*))?$", function()
      local arg = _trim((matches and matches[2]) or "")
      if arg == "" then
        Gornik:_print("yellow", "Uzycie: /gs <dir> | /gs stop | /gs stats | /gs resetstat | /gs unknownloot", true, true)
        return
      end

      local low = _normalize(arg)

      if low == "stop" or low == "off" then Gornik:stop(false); return end
      if low == "stat" or low == "stats" then Gornik:showStats(); return end
      if low == "resetstat" or low == "resetstats" then Gornik:resetStats(); return end
      if low == "unknownloot" or low == "unkloot" then Gornik:showUnknownLoot(); return end

      Gornik:start(low)
    end)
  end

  function Gornik:init()
    self:_loadState()
    self:_ensureState()
    self:_ensureRuntime()
    self:_installAlias()

    if self.state.active then
      self:_armLineTrigger()
      self:_print("yellow",
        MOD_NAME .. ": Przywrocono stan aktywny. stage="..tostring(self.state.stage).." dir="..tostring(self.state.dir),
        true, true
      )
    end
  end

end -- do

Gornik:init()
  end,
}


end
