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
  path = "/2026-02-21#20-32-00/Pojemniki",
  name = "Pojemniki",
  active = true,
  code = function()
-- =========================
--  POJEMNIKI (Warlock) v1.4
--  - /oslo -> ob sloik  + parsuje "zawiera ..." + tabela + Zielnik
--  - /owor -> ob woreczek + parsuje "zawiera ..." + tabela + Zielnik
--  - FIX: lepszy match + rozwiązywanie kolizji (żeby ID nie dublowało się dla różnych ziół)
-- =========================

Poj = Poj or {}
Poj.enabled = (Poj.enabled == nil) and true or Poj.enabled
Poj.gagOriginal = (Poj.gagOriginal == nil) and false or Poj.gagOriginal

Poj.promptRegex = Poj.promptRegex or "^%s*>%s*$"
Poj.watchdogSeconds = Poj.watchdogSeconds or 0.60
Poj.maxCaptureLines = Poj.maxCaptureLines or 500

Poj._aliases = Poj._aliases or {}
Poj.cap = Poj.cap or { active=false, container=nil, lines={}, trigIDs={}, watchdog=nil }

-- ---------- utils ----------
local function trim(s) s = s or ""; return (s:gsub("^%s+",""):gsub("%s+$","")) end
local function stripAngleTags(s) s = s or ""; return (s:gsub("<[^>]+>","")) end
local function cleanLine(s) return trim(stripAngleTags(s or "")) end

local function normPL(s)
  s = cleanLine(s):lower()
  s = s:gsub("ą","a"):gsub("ć","c"):gsub("ę","e"):gsub("ł","l")
       :gsub("ń","n"):gsub("ó","o"):gsub("ś","s"):gsub("ż","z"):gsub("ź","z")
  s = s:gsub("%s+"," ")
  return trim(s)
end

local function killList(list, killer)
  for _,id in ipairs(list or {}) do pcall(killer, id) end
end

-- ---------- ZIELNIK helpers ----------
local function splitKey(key)
  key = trim(stripAngleTags(key or ""))
  local a,b = key:match("^(.-)%s%-%s(.-)$")
  if not a then return nil,nil end
  return trim(a), trim(b)
end

local function herbSortedKeys()
  if not Herb or not Herb.db then return {} end
  local keys = {}
  for k,_ in pairs(Herb.db) do table.insert(keys, k) end
  table.sort(keys)
  return keys
end

local function herbIdForKey(key)
  if not key or key == "" then return nil end
  local keys = herbSortedKeys()
  for i,k in ipairs(keys) do
    if k == key then return i end
  end
  return nil
end

local function herbTrueNameForEntry(key, e)
  if e and e.trueName and trim(e.trueName) ~= "" then return trim(stripAngleTags(e.trueName)) end
  if key then
    local _,r = splitKey(key)
    if r then return trim(stripAngleTags(r)) end
  end
  return "???"
end

local function herbEffectsForEntry(e)
  if not e then return "BRAK" end
  local eff = trim(stripAngleTags(e.effects or ""))
  if eff == "" then eff = "BRAK" end
  return eff
end

-- ---------- MATCHING (TOP candidates + collision resolver) ----------
local function stemTok(tok)
  tok = normPL(tok)
  if tok == "" then return "" end
  if #tok <= 3 then return tok end
  -- mniej agresywnie niż wcześniej (żeby "niepozornych" != "malych" itp.)
  local endings = { "ami","ach","owie","owej","owego","owym","ego","emu","ow","om","em","ie","ia","iu","ych","ich","a","e","i","y","u","o" }
  for _,endg in ipairs(endings) do
    if #tok > (#endg + 3) and tok:sub(-#endg) == endg then
      return tok:sub(1, #tok - #endg)
    end
  end
  return tok
end

local function tokenize(s)
  s = normPL(s)
  s = s:gsub("[^%w%s%-]", " ")
  s = s:gsub("%s+"," ")
  local out = {}
  for w in s:gmatch("%S+") do
    w = stemTok(w)
    if w ~= "" then table.insert(out, w) end
  end
  return out
end

local function tokenSet(tokens)
  local set = {}
  for _,w in ipairs(tokens or {}) do set[w] = true end
  return set
end

local function setSize(set)
  local n=0
  for _ in pairs(set or {}) do n=n+1 end
  return n
end

local function overlap(aSet, bSet)
  local n=0
  for k in pairs(aSet or {}) do
    if bSet and bSet[k] then n=n+1 end
  end
  return n
end

local function jaccard(aSet, bSet)
  local inter = overlap(aSet, bSet)
  local uni = setSize(aSet) + setSize(bSet) - inter
  if uni <= 0 then return 0 end
  return inter / uni
end

local function scorePair(itemRaw, foundRaw)
  local ni = normPL(itemRaw)
  local nf = normPL(foundRaw)

  local itemTokens = tokenize(itemRaw)
  local foundTokens = tokenize(foundRaw)
  local aSet = tokenSet(itemTokens)
  local bSet = tokenSet(foundTokens)

  local jac = jaccard(aSet, bSet)            -- 0..1
  local inter = overlap(aSet, bSet)

  local bonus = 0
  if ni ~= "" and nf ~= "" then
    if ni == nf then bonus = bonus + 120 end
    if ni:find(nf, 1, true) or nf:find(ni, 1, true) then bonus = bonus + 60 end
  end

  -- wynik: jaccard mocno, overlap trochę, bonus dużo
  local score = jac * 100 + inter * 8 + bonus
  return score, inter, jac
end

local function herbCandidates(itemText, maxN)
  maxN = maxN or 3
  if not Herb or not Herb.db then return {} end
  local itemRaw = trim(stripAngleTags(itemText or ""))
  if itemRaw == "" then return {} end

  local cands = {}

  for k,e in pairs(Herb.db) do
    local foundName = ""
    if e and e.foundName and trim(e.foundName) ~= "" then
      foundName = e.foundName
    else
      foundName = select(1, splitKey(k)) or ""
    end

    if trim(foundName) ~= "" then
      local sc, inter, jac = scorePair(itemRaw, foundName)
      -- odfiltruj totalnie słabe dopasowania
      if sc >= 20 then
        table.insert(cands, { key=k, e=e, score=sc, inter=inter, jac=jac, found=foundName })
      end
    end
  end

  table.sort(cands, function(a,b)
    if a.score ~= b.score then return a.score > b.score end
    -- tie-break: większy overlap, potem dłuższy foundName
    if a.inter ~= b.inter then return a.inter > b.inter end
    return #(a.found or "") > #(b.found or "")
  end)

  while #cands > maxN do table.remove(cands) end
  return cands
end

local function assignWithCollisionResolution(items)
  -- dla każdej pozycji: TOP3 kandydatów
  for _,it in ipairs(items) do
    it._cands = herbCandidates(it.found, 3)
    it._pick = 1
  end

  -- pierwsze przypisanie
  local used = {} -- key -> idx item
  for idx,it in ipairs(items) do
    local c = it._cands[1]
    if c then
      it._key = c.key
      it._e   = c.e
      it._score = c.score
    else
      it._key, it._e, it._score = nil, nil, 0
    end
  end

  -- wykryj kolizje i spróbuj rozwiązać:
  -- jeśli dwa różne "found" wskazują na ten sam key, to przerzuć bardziej "elastyczny" na 2. kandydata
  local function normFound(it) return normPL(it.found or "") end

  local changed = true
  local guard = 0
  while changed and guard < 10 do
    guard = guard + 1
    changed = false
    used = {}

    for idx,it in ipairs(items) do
      local key = it._key
      if key then
        if not used[key] then
          used[key] = idx
        else
          local otherIdx = used[key]
          local a = items[otherIdx]
          local b = it

          -- jeśli to dosłownie ten sam found (po normalizacji), kolizja ok (np. dwa stosy tego samego)
          if normFound(a) == normFound(b) then
            -- zostaw
          else
            -- spróbuj przerzucić jednego na 2. kandydata
            local function trySwitch(x)
              local c2 = x._cands[2]
              if not c2 then return false end
              -- tylko jeśli 2. nie jest koszmarnie gorszy
              if (x._score or 0) - c2.score > 35 then return false end
              -- i jeśli nie tworzy nowej kolizji
              if used[c2.key] then return false end
              x._pick = 2
              x._key = c2.key
              x._e = c2.e
              x._score = c2.score
              used[c2.key] = (x == a) and otherIdx or idx
              return true
            end

            -- przerzuć tego, który ma mniejszą pewność (mniejszy score)
            local switched = false
            if (a._score or 0) <= (b._score or 0) then
              switched = trySwitch(a) or trySwitch(b)
            else
              switched = trySwitch(b) or trySwitch(a)
            end

            if switched then
              changed = true
            end
          end
        end
      end
    end
  end

  -- final: wypełnij pola wyświetlania
  for _,it in ipairs(items) do
    local key, e = it._key, it._e
    it.trueName = herbTrueNameForEntry(key, e)
    it.effects  = herbEffectsForEntry(e)
    it.id       = key and herbIdForKey(key) or nil
    -- cleanup
    it._cands, it._pick, it._key, it._e = nil, nil, nil, nil
  end
end

-- ---------- parser Warlocka: "zawiera ..." ----------
local qtyWords = {
  ["jeden"]=1, ["jedna"]=1, ["jedno"]=1,
  ["dwa"]=2, ["dwie"]=2,
  ["trzy"]=3, ["cztery"]=4,
  ["piec"]=5, ["szesc"]=6, ["siedem"]=7, ["osiem"]=8, ["dziewiec"]=9, ["dziesiec"]=10,
  ["jedenascie"]=11, ["dwanascie"]=12, ["trzynascie"]=13, ["czternascie"]=14, ["pietnascie"]=15,
  ["szesnascie"]=16, ["siedemnascie"]=17, ["osiemnascie"]=18, ["dziewietnascie"]=19, ["dwadziescia"]=20,
}

local function parseQtyAndName(fragment)
  fragment = trim(fragment or "")
  if fragment == "" then return nil, nil end

  local raw = fragment
  local t = normPL(raw):gsub("[,%.]+$", ""):gsub("%s+"," ")
  if t == "" then return nil, nil end

  local c,d = t:match("^(%d+)%s+(.+)$")
  if c and d then
    local qty = tonumber(c) or 1
    local name = raw:gsub("^%s*%d+%s+", "")
    name = trim(name:gsub("[,%.]+$", ""))
    return qty, name
  end

  local w, rest = t:match("^(%S+)%s+(.+)$")
  if w and rest and qtyWords[w] then
    local qty = qtyWords[w]
    local name = raw:gsub("^%s*[%aąęłńóśżź%-]+%s+", "")
    name = trim(name:gsub("[,%.]+$", ""))
    return qty, name
  end

  return 1, trim(raw:gsub("[,%.]+$", ""))
end

local function extractZawieraList(lines)
  local joined = {}
  for _,ln in ipairs(lines or {}) do
    local cl = cleanLine(ln)
    if cl ~= "" and not cl:match(Poj.promptRegex) then
      table.insert(joined, cl)
    end
  end
  local text = trim(table.concat(joined, " "):gsub("%s+"," "))

  local lower = normPL(text)
  local idx = lower:match(".*()zawiera%s+")
  if not idx then return nil end

  local cut = text:sub(idx)
  cut = cut:gsub("^[Zz]awiera%s+", "")
  cut = cut:gsub("%.%s*$", "")

  -- " i " jako separator końcowy
  cut = cut:gsub("%s+i%s+", ", ")

  local parts = {}
  for part in cut:gmatch("([^,]+)") do
    part = trim(part)
    if part ~= "" then table.insert(parts, part) end
  end
  return parts
end

local function parseHerbItemsFromCapture(lines)
  local parts = extractZawieraList(lines)
  if not parts then return {} end

  local items = {}
  for _,frag in ipairs(parts) do
    frag = frag:gsub("^%s*[Oo]raz%s+", "")
    local qty, name = parseQtyAndName(frag)
    name = trim(name or "")
    if name ~= "" then
      table.insert(items, { qty = qty or 1, found = name })
    end
  end
  return items
end

-- ---------- UI ----------
local function fitPlain(s, width)
  s = trim(stripAngleTags(s or ""))
  if #s > width then
    if width <= 3 then return s:sub(1, width) end
    return s:sub(1, width-3) .. "..."
  end
  return s .. string.rep(" ", width - #s)
end

local function wrapTextLine(line, maxWidth)
  line = line or ""
  maxWidth = math.max(10, maxWidth or 70)
  if trim(line) == "" then return {""} end
  local out, cur = {}, ""
  for w in line:gmatch("%S+") do
    if cur == "" then cur = w
    elseif #cur + 1 + #w <= maxWidth then cur = cur .. " " .. w
    else table.insert(out, cur); cur = w end
  end
  if cur ~= "" then table.insert(out, cur) end
  return out
end

local function wrapLines(lines, maxWidth)
  local out = {}
  for _,ln in ipairs(lines or {}) do
    local w = wrapTextLine(ln, maxWidth)
    for _,x in ipairs(w) do table.insert(out, x) end
  end
  return out
end

local function box(title, lines)
  local width = 92
  local inner = width - 4
  lines = wrapLines(lines or {}, inner)

  local function pad(s)
    s = s or ""
    if #s > inner then s = s:sub(1, inner) end
    return s .. string.rep(" ", inner - #s)
  end

  cecho("\n<cyan>+" .. string.rep("-", width-2) .. "+\n")
  cecho("<cyan>| " .. pad(title) .. " |\n")
  cecho("<cyan>+" .. string.rep("-", width-2) .. "+\n")
  for _,ln in ipairs(lines) do
    cecho("<cyan>| " .. pad(ln) .. " |\n")
  end
  cecho("<cyan>+" .. string.rep("-", width-2) .. "+\n")
end

function Poj.showTable(container, items)
  container = container or "pojemnik"
  items = items or {}

  local head = {
    "Pojemnik: " .. container,
    "Pozycji: " .. tostring(#items),
    "Uzycie: /oslo  |  /owor",
  }
  box("ZAWARTOSC POJEMNIKA", head)

  local inner = 90
  local w_qty, w_found, w_true, w_eff, w_id = 4, 40, 22, 18, 4

  local CYAN = "<0,220,220>"
  local C1   = "<200,200,200>"
  local C2   = "<190,255,120>"
  local C3   = "<90,210,90>"
  local C4   = "<40,160,40>"
  local C5   = "<180,180,255>"

  decho(CYAN .. "\n+------------------------------------------------------------------------------------------+\n")
  local hdr = fitPlain("IL", w_qty)
          .. fitPlain("ZNALEZIONE", w_found) .. " "
          .. fitPlain("ROZPOZNANE", w_true) .. " "
          .. fitPlain("EFEKT", w_eff) .. " "
          .. fitPlain("ID", w_id)
  local pad = (#hdr < inner) and string.rep(" ", inner - #hdr) or ""
  decho(CYAN .. "| " .. C1 .. hdr .. CYAN .. pad .. " |\n")
  decho(CYAN .. "+------------------------------------------------------------------------------------------+\n")

  if #items == 0 then
    local row = fitPlain("-", w_qty)
            .. fitPlain("(nie wykryto listy po 'zawiera')", w_found) .. " "
            .. fitPlain("-", w_true) .. " "
            .. fitPlain("-", w_eff) .. " "
            .. fitPlain("-", w_id)
    local pad2 = (#row < inner) and string.rep(" ", inner - #row) or ""
    decho(CYAN .. "| " .. C1 .. row .. CYAN .. pad2 .. " |\n")
    decho(CYAN .. "+------------------------------------------------------------------------------------------+\n")
    return
  end

  for _,it in ipairs(items) do
    local qty = tostring(it.qty or 1)
    local found = it.found or ""
    local trueName = it.trueName or "???"
    local eff = it.effects or "BRAK"
    local id = it.id and tostring(it.id) or ""

    local qtyPart   = fitPlain(qty, w_qty)
    local foundPart = fitPlain(found, w_found)
    local truePart  = fitPlain(trueName, w_true)
    local effPart   = fitPlain(eff, w_eff)
    local idPart    = fitPlain(id, w_id)

    local plain = qtyPart .. foundPart .. " " .. truePart .. " " .. effPart .. " " .. idPart
    local pad3 = (#plain < inner) and string.rep(" ", inner - #plain) or ""

    decho(CYAN .. "| "
      .. C1 .. qtyPart
      .. C2 .. foundPart .. " "
      .. C3 .. truePart .. " "
      .. C4 .. effPart .. " "
      .. C5 .. idPart
      .. CYAN .. pad3 .. " |\n")
  end

  decho(CYAN .. "+------------------------------------------------------------------------------------------+\n")
end

-- ---------- capture engine ----------
local function killCaptureTemps()
  killList(Poj.cap.trigIDs, killTrigger)
  Poj.cap.trigIDs = {}
  if Poj.cap.watchdog then
    pcall(killTimer, Poj.cap.watchdog)
    Poj.cap.watchdog = nil
  end
end

local function resetWatchdog()
  local sec = tonumber(Poj.watchdogSeconds or 0.60) or 0.60
  if sec < 0.25 then sec = 0.25 end

  if Poj.cap.watchdog then
    pcall(killTimer, Poj.cap.watchdog)
    Poj.cap.watchdog = nil
  end

  Poj.cap.watchdog = tempTimer(sec, function()
    if Poj.cap.active then
      Poj.captureFinish()
    end
  end)
end

function Poj.captureAbort()
  Poj.cap.active = false
  Poj.cap.container = nil
  Poj.cap.lines = {}
  killCaptureTemps()
end

function Poj.captureStart(container)
  if not Poj.enabled then return end
  if Poj.cap.active then Poj.captureAbort() end

  Poj.cap.active = true
  Poj.cap.container = container
  Poj.cap.lines = {}
  killCaptureTemps()
  resetWatchdog()

  local tAny = tempRegexTrigger("^(.*)$", function()
    if not Poj.cap.active then return end
    local ln = matches[1] or line or ""
    local cl = cleanLine(ln)

    if cl:match(Poj.promptRegex) then
      if Poj.gagOriginal then deleteLine() end
      Poj.captureFinish()
      return
    end

    table.insert(Poj.cap.lines, ln)

    if #Poj.cap.lines > (Poj.maxCaptureLines or 500) then
      if Poj.gagOriginal then deleteLine() end
      Poj.captureFinish()
      return
    end

    if Poj.gagOriginal then deleteLine() end
    resetWatchdog()
  end)
  table.insert(Poj.cap.trigIDs, tAny)
end

function Poj.captureFinish()
  if not Poj.cap.active then return end
  Poj.cap.active = false

  local container = Poj.cap.container or "pojemnik"
  local lines = Poj.cap.lines or {}

  Poj.cap.container = nil
  Poj.cap.lines = {}
  killCaptureTemps()

  local items = parseHerbItemsFromCapture(lines)

  -- NOWE: przypisz Zielnik + rozwiąż kolizje
  assignWithCollisionResolution(items)

  table.sort(items, function(a,b)
    return (a.found or ""):lower() < (b.found or ""):lower()
  end)

  Poj.showTable(container, items)
end

-- ---------- public commands ----------
function Poj.oslo()
  if not Poj.enabled then send("ob sloik"); return end
  Poj.captureStart("sloik")
  send("ob sloik")
end

function Poj.owor()
  if not Poj.enabled then send("ob woreczek"); return end
  Poj.captureStart("woreczek")
  send("ob woreczek")
end

-- ---------- install ----------
local function killInstalled()
  killList(Poj._aliases, killAlias)
  Poj._aliases = {}
end

local function install()
  killInstalled()
  table.insert(Poj._aliases, tempAlias("^/oslo$", function() Poj.oslo() end))
  table.insert(Poj._aliases, tempAlias("^/owor$", function() Poj.owor() end))
  cecho("\n<green>[POJEMNIKI] v1.4 zaladowany. Uzyj: /oslo  /owor\n")
end

install()
  end,
}


end
