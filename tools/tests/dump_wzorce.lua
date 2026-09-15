-- Wypisuje KAZDY wzorzec, ktory zestaw naprawde rejestruje.
--
-- Po co: wzorce sa najslabszym ogniwem calego zestawu - funkcja pod wzorcem
-- moze byc otestowana co do joty i i tak nie odpali sie w grze ani razu
-- (tak bylo z galezia rytualu pogrzebowego, patrz tools/tests/wzorce.lua).
-- Lua 5.1 poza Mudletem nie ma PCRE, a zaslepka tools/tests/zaslepka_rex.lua
-- celowo obsluguje tylko waski podzbior i na reszcie wywala blad.
--
-- Ten plik nie ocenia niczego - tylko ZRZUCA wzorce, zeby sprawdzil je
-- silnik, ktory PCRE naprawde umie:
--
--     lua5.1 tools/tests/dump_wzorce.lua | python tools/sprawdz_wzorce.py <log.txt>
--
-- Format: nazwa <TAB> typ <TAB> wzorzec <TAB> probka   (po jednym na linie)

local BASE = arg[1] or "e:/programy/Warlock-scripts"

function cecho() end
function echo() end
function expandAlias() end
function send() end
function deleteLine() end
function selectCurrentLine() end
function setFgColor() end
function resetFormat() end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempAlias", "tempKey", "tempRegexTrigger", "tempTrigger", "tempBeginOfLineTrigger",
                     "tempExactMatchTrigger", "tempComplexRegexTrigger", "tempTimer",
                     "registerAnonymousEventHandler" }) do _G[n] = newId end
for _, n in ipairs({ "killTrigger", "killAlias", "killKey", "killTimer",
                     "killAnonymousEventHandler" }) do _G[n] = function() return true end end

assert(loadfile(BASE .. "/tools/tests/zaslepka_db.lua"))()()

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
wl.stats = {}
wl.problems = {}
wl.loadId = 1

assert(loadfile(BASE .. "/modules/core.lua"))()(wl)

local wiersze = {}
local function dodaj(nazwa, typ, wzorzec, probka)
  wiersze[#wiersze + 1] = table.concat(
    { tostring(nazwa), tostring(typ), tostring(wzorzec), tostring(probka or "") }, "\t")
end

-- Przechwytujemy rejestracje ZANIM moduly je wywolaja - inaczej dostalibysmy
-- liste wzorcow przepisana recznie, czyli dokladnie to, czego chcemy uniknac.
local prawdziwyTrigger = wl.trigger
wl.trigger = function(spec)
  for _, p in ipairs(spec.patterns or {}) do
    dodaj(spec.name, p[1], p[2], spec.sample)
  end
  return prawdziwyTrigger(spec)
end

local kolejnosc = {}
do
  local f = assert(loadfile(BASE .. "/modules/enabled.lua"))
  kolejnosc = f()
end

for _, sciezka in ipairs(kolejnosc) do
  local f = assert(loadfile(BASE .. "/modules/" .. sciezka))
  local modul = f()
  if sciezka == "wspolne/bloki.lua" then
    modul(wl)
    -- Nasluchy blokow nie tworza wlasnego triggera (dziela jeden staly
    -- podajnik), ale ich wzorzec startowy tak samo moze rozminac sie z gra.
    local prawdziwyNasluch = wl.blok.nasluchuj
    wl.blok.nasluchuj = function(spec)
      if type(spec.od) == "table" then dodaj(spec.nazwa, spec.od[1], spec.od[2], spec.probka) end
      return prawdziwyNasluch(spec)
    end
  else
    modul(wl)
  end
end

print(table.concat(wiersze, "\n"))
