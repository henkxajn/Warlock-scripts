-- Testy jednostkowe rdzenia: akumulacja wzorcow, konwersja typow wzorcow,
-- pole command, straznik lancucha, sprzatanie.

local BASE = "e:/programy/Warlock-scripts"
local log, live, nextId, failures = {}, {}, 0, {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end

function cecho(s) end
local sent = {}
function expandAlias(c) sent[#sent + 1] = c end

local function newId(info) nextId = nextId + 1 live[nextId] = info return nextId end
function tempRegexTrigger(p, c) log[#log+1]={"regex",p,c} return newId("R:"..p) end
function tempTrigger(p, c) log[#log+1]={"sub",p} return newId("S:"..p) end
function tempBeginOfLineTrigger(p, c) log[#log+1]={"bol",p} return newId("B:"..p) end
function tempExactMatchTrigger(p, c) log[#log+1]={"exact",p} return newId("E:"..p) end
function tempAlias(r, c) log[#log+1]={"alias",r,c} return newId("A:"..r) end
function tempKey(m, k, c) log[#log+1]={"key",m,k,c} return newId("K") end
function killTrigger(id) live[tonumber(id)] = nil return true end
function killAlias(id) live[tonumber(id)] = nil return true end
function killKey(id) live[tonumber(id)] = nil return true end
function registerAnonymousEventHandler() return newId("H") end
function killAnonymousEventHandler(id) live[tonumber(id)] = nil return true end

local complex = {}
function tempComplexRegexTrigger(name, pat, code, ml, fg, bg, fil, ma, hf, hb, snd, fl, ld)
  local prev = complex[name]
  local pats = prev and { unpack(prev) } or {}
  pats[#pats+1] = pat
  complex[name] = pats
  log[#log+1] = {"complex", name, pat, ml, fil, ma, hf, hb, snd, fl, ld}
  return newId("C:" .. name .. ":" .. #pats)
end

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {} }
wl.stats = {}
wl.problems = {}
wl.loadId = 1
local core = assert(loadfile(BASE .. "/modules/core.lua"))()
core(wl)

print("\n-- akumulacja wzorcow (3 wzorce -> 1 zywy trigger) --")
local before = 0 for _ in pairs(live) do before = before + 1 end
wl.trigger{ path="/t/multi", name="multi", active=true,
  patterns={ {"regex","^a$"}, {"regex","^b$"}, {"regex","^c$"} },
  code=function() end }
local after = 0 for _ in pairs(live) do after = after + 1 end
ok(after - before == 1, "po 3 wywolaniach zostaje dokladnie 1 zywy trigger (jest " .. (after-before) .. ")")
ok(#complex["wl#1:/t/multi"] == 3, "koncowy trigger ma wszystkie 3 wzorce")

print("\n-- konwersja typow wzorcow na PCRE w sciezce zlozonej --")
complex, log = {}, {}
wl.trigger{ path="/t/mix", name="mix", active=true,
  patterns={ {"substring","a.b (c)"}, {"begin","x+y"}, {"exact","koniec."} },
  code=function() end }
local p = complex["wl#1:/t/mix"]
ok(p[1] == "a\\.b\\ \\(c\\)", "substring -> escapowany PCRE: " .. tostring(p[1]))
ok(p[2] == "^x\\+y", "begin -> ^escape: " .. tostring(p[2]))
ok(p[3] == "^koniec\\.$", "exact -> ^escape$: " .. tostring(p[3]))

print("\n-- polskie znaki nie sa escapowane (PCRE_UTF8) --")
complex = {}
wl.trigger{ path="/t/pl", name="pl", active=true,
  patterns={ {"substring","zdrów?"}, {"regex","x"} }, code=function() end }
ok(complex["wl#1:/t/pl"][1] == "zdrów\\?", "UTF-8 nietkniety: " .. complex["wl#1:/t/pl"][1])

print("\n-- sciezka prosta uzywa natywnej funkcji dla typu --")
log = {}
wl.trigger{ path="/t/s1", name="s1", active=true, patterns={{"substring","abc"}}, code=function() end }
wl.trigger{ path="/t/s2", name="s2", active=true, patterns={{"begin","abc"}}, code=function() end }
wl.trigger{ path="/t/s3", name="s3", active=true, patterns={{"exact","abc"}}, code=function() end }
wl.trigger{ path="/t/s4", name="s4", active=true, patterns={{"regex","abc"}}, code=function() end }
ok(log[1][1]=="sub" and log[2][1]=="bol" and log[3][1]=="exact" and log[4][1]=="regex",
   "kazdy typ trafia do wlasciwej funkcji temp*")
ok(log[1][2]=="abc", "wzorzec doslowny NIE jest escapowany w sciezce prostej")

print("\n-- flagi trafiaja na wlasciwe pozycje argumentow --")
complex, log = {}, {}
wl.trigger{ path="/t/flags", name="flags", active=true, patterns={{"regex","z"}},
  multiline=true, matchAll=true, filter=true, fireLength=3, lineDelta=2,
  highlight={fg="#aabbcc", bg="#000000"}, sound="c:/x.wav", code=function() end }
local e = log[1]
ok(e[4]==1, "arg4 multiline=1")
ok(e[5]==1, "arg7 filter=1")
ok(e[6]==1, "arg8 matchAll=1")
ok(e[7]=="#aabbcc" and e[8]=="#000000", "arg9/10 kolory podswietlenia jako stringi")
ok(e[9]=="c:/x.wav", "arg11 plik dzwiekowy")
ok(e[10]==3, "arg12 fireLength=3")
ok(e[11]==2, "arg13 lineDelta=2")

print("\n-- brak podswietlenia => arg9/10 to liczby --")
complex, log = {}, {}
wl.trigger{ path="/t/nohl", name="nohl", active=true, patterns={{"regex","z"}},
  matchAll=true, code=function() end }
ok(type(log[1][7])=="number" and type(log[1][8])=="number", "arg9/10 = 0 gdy brak podswietlenia")

print("\n-- pole command: expandAlias PRZED kodem --")
sent = {}
local orderLog = {}
local realExpand = expandAlias
expandAlias = function(c) orderLog[#orderLog+1] = "cmd:" .. c end
log = {}
wl.alias{ path="/t/a", name="a", active=true, regex="^x$", command="idz na polnoc",
  code=function() orderLog[#orderLog+1] = "kod" end }
log[1][3]()
ok(orderLog[1]=="cmd:idz na polnoc" and orderLog[2]=="kod", "najpierw komenda, potem kod")
expandAlias = realExpand

print("\n-- straznik lancucha (rodzic substring) --")
log = {}
local fired = 0
wl.trigger{ path="/t/child", name="child", active=true, patterns={{"regex","trafia"}},
  parents={ { name="ciecie", patterns={ {"substring","ciecie"}, {"substring","tnie"} } } },
  code=function() fired = fired + 1 end }
local childFn = log[1][3]
_G.line = "cos tam trafia"          -- rodzic NIE pasuje
childFn()
ok(fired == 0, "dziecko nie odpala, gdy linia nie spelnia warunku rodzica")
_G.line = "ciecie i trafia"         -- rodzic pasuje
childFn()
ok(fired == 1, "dziecko odpala, gdy rodzic pasuje do tej samej linii")

print("\n-- element nieaktywny nie jest rejestrowany --")
log = {}
wl.trigger{ path="/t/off", name="off", active=false, patterns={{"regex","q"}}, code=function() end }
ok(#log == 0, "active=false => zero rejestracji")

print("\n-- brokenCode zglasza blad i nie rejestruje --")
log = {}
wl.problems = {}
wl.trigger{ path="/t/broken", name="broken", active=true, patterns={{"regex","q"}},
  brokenCode = "setFgColor(r,  setFgColor(r, g, b)" }
ok(#log == 0, "zepsuty kod => brak rejestracji")
ok(#wl.problems == 1, "zepsuty kod => dokladnie jedno ostrzezenie")

print("\n-- kolizje: obserwator vs element, ktory cos robi --")
-- Podstawiamy wlasny indeks legacy - test ma sprawdzac ZASADE, nie to, co
-- akurat siedzi w profilu uzytkownika (conflicts.lua sie zmienia).
wl._conflicts = {
  aliases = {},
  keys = {},
  triggers = {
    { type = "substring", pattern = "Zabiles", path = "/stare/kosztownosci", active = true },
    { type = "substring", pattern = "Zabiles", path = "/stare/wylaczone", active = false },
  },
}

local function swiezeLiczniki()
  wl.problems, wl.kolizjeWylaczone, wl.kolizjeObserwatora = {}, {}, {}
end

-- Liczymy same KOLIZJE, nie wszystkie ostrzezenia: bez rex_pcre findConflicts
-- slusznie dorzuca "sprawdzenie po probce jest niepelne", a to inna sprawa.
local function ileKolizji()
  local n = 0
  for _, m in ipairs(wl.problems) do
    if m:find("KOLIZJA", 1, true) then n = n + 1 end
  end
  return n
end

-- 1. Element, ktory COS ROBI: kolizja z aktywnym musi blokowac i krzyczec.
swiezeLiczniki()
local wolno = wl.checkConflicts{ path = "/nowe/zbieracz", name = "zbieracz",
  patterns = { { "regex", "^Zabiles (.+)$" } }, sample = "Zabiles goblina." }
ok(wolno == false, "kolizja z AKTYWNYM elementem blokuje rejestracje")
ok(ileKolizji() == 1, "  i zglasza dokladnie jedna kolizje")
ok(#wl.kolizjeWylaczone == 1, "  kolizja z wylaczonym idzie do osobnego spisu")

-- 2. Ten sam wzorzec, ale zadeklarowany jako obserwator: wolno, i po cichu.
swiezeLiczniki()
wolno = wl.checkConflicts{ path = "/nowe/podpowiedz", name = "podpowiedz",
  obserwator = true,
  patterns = { { "regex", "^Zabiles (.+)$" } }, sample = "Zabiles goblina." }
ok(wolno == true, "obserwator moze wspoldzielic linie")
ok(ileKolizji() == 0, "  i nie zglasza problemu przy kazdym przeladowaniu")
ok(#wl.kolizjeObserwatora == 1, "  wspoldzielona linia trafia do wlasnego spisu")

-- 3. Flaga nie moze byc furtka: obserwator nadal LICZY kolizje, tylko inaczej
--    je raportuje. Gdyby ktos ja wpisal do elementu wysylajacego komendy,
--    spis nadal pokaze, ze linia jest dzielona.
ok(type(wl.kolizjeObserwatora[1]) == "string"
   and wl.kolizjeObserwatora[1]:find("kosztownosci", 1, true) ~= nil,
   "  spis mowi, z CZYM linia jest dzielona")

swiezeLiczniki()
wolno = wl.checkConflicts{ path = "/nowe/wolne", name = "wolne", obserwator = true,
  patterns = { { "regex", "^Nic takiego$" } }, sample = "Nic takiego" }
ok(wolno == true and #wl.kolizjeObserwatora == 0,
   "obserwator bez kolizji niczego nie dopisuje")
wl._conflicts = nil

print("\n-- sprzatanie ubija wszystko z rejestru --")
local n = 0 for _ in pairs(live) do n = n + 1 end
ok(n > 0, "przed sprzataniem cos zyje (" .. n .. ")")
wl.cleanup()
local leftIds = 0
for _, id in ipairs(wl.ids.triggers) do leftIds = leftIds + 1 end
ok(leftIds == 0, "rejestr wyczyszczony")

print("")
if #failures > 0 then
  print("!!! NIEZALICZONE (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("   - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY JEDNOSTKOWE ZALICZONE")
