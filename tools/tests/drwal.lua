-- Test automatycznego drwala (modules/drwal.lua) na SYMULOWANYM lesie.
--
-- Swiat odtwarza "Las sosnowy" pod Samotna Gora z logow 2026-10-07
-- (#10-32-27, #13-26-02): lokacje lasu z drzewami do sciecia, lezace sciete
-- drzewa (ile bali jeszcze da sie z nich ociosac), bale na ziemi, woz
-- z kucem, gracz na wozie albo obok. Serwer odpowiada Z OPOZNIENIEM (jak gra)
-- liniami przepisanymi z logow; GMCP jak w paczce (Room.Info z rodzajem,
-- Room.Glance z nazwa i wyjsciami). Zaladowane sa tez lazik (jazda po lesie
-- w trybie "drwal"), kuc (czy siedzisz na wozie) i gornik (te same linie
-- "Bierzesz ... bale" / "Wkladasz ... do wozu" - nie moze ich ruszac).
--
-- CO SPRAWDZA
--   1. rejestracja: kto pcha maszyne, kto tylko czyta; wzorce lapia probki;
--   2. drwal tutaj: ociosaj zastane -> zetnij -> czekaj na "pada" -> ociosaj
--      do "Nie mozesz juz bardziej" -> wez bale / wloz bale do wozu -> nastepne
--      drzewo -> "Nie widzisz takiego drzewa w okolicy." = koniec; w trakcie
--      scinania NIC nie idzie do gry;
--   3. udzwig: "zbyt ciezki" schowane, druga runda wez/wloz;
--   4. zastane sciete drzewo i bale na ziemi; zejscie z wozu (wiadome i nie);
--   5. zmeczenie (czeka, GMCP "wypoczety" wznawia), brak narzedzia, brak wozu,
--      walka, scinanie staje, "wykonujesz inna czynnosc";
--   6. drwal start: las lokacja po lokacji silnikiem lazika - na woz przed
--      ruchem, z wozu po przybyciu, sciezka (nie las) przejechana, koniec
--      lasu = koniec drwala; drugi przebieg omija lokacje wyciete niedawno;
--   7. F9, karty, gornik nie rusza linii drwala.

local BASE = "e:/programy/Warlock-scripts"
local failures = {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end
local function rowne(a, b, msg)
  ok(a == b, msg .. "  (dostalem: " .. string.format("%q", tostring(a)) .. ")")
end

-- --- zaslepki ---------------------------------------------------------------
local wypisane = {}
function cecho(s) wypisane[#wypisane + 1] = tostring(s) end
function echo(s) wypisane[#wypisane + 1] = tostring(s) end
function selectCurrentLine() end
function setFgColor() end
function resetFormat() end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempTrigger", "tempBeginOfLineTrigger", "tempExactMatchTrigger",
                     "tempComplexRegexTrigger" }) do _G[n] = newId end
local kazdaLinia = {}
function tempRegexTrigger(wzorzec, fn)
  if wzorzec == "^" and type(fn) == "function" then kazdaLinia[#kazdaLinia + 1] = fn end
  return newId()
end
local klawisze = {}
function tempKey(mod, code, fn) klawisze[#klawisze + 1] = { mod = mod, code = code, fn = fn } return newId() end
local handlery = {}
function registerAnonymousEventHandler(ev, fn)
  handlery[ev] = handlery[ev] or {}
  table.insert(handlery[ev], fn)
  return newId()
end
local function zdarzenieGmcp(ev, ...)
  for _, fn in ipairs(handlery[ev] or {}) do fn(ev, ...) end
end
local zegar = 0
local timery = {}
function tempTimer(s, fn) local id = newId(); timery[#timery + 1] = { id = id, kiedy = zegar + s, fn = fn } return id end
function killTimer(nazwa)
  assert(type(nazwa) == "string", "killTimer: ID jako STRING (CoreMudlet.lua 4.19.1), dostalem " .. type(nazwa))
  for i = #timery, 1, -1 do
    if tostring(timery[i].id) == tostring(nazwa) then table.remove(timery, i); return true end
  end
  return false
end
local function tyknij(dt)
  local cel = zegar + (dt or 0)
  while true do
    table.sort(timery, function(a, b) if a.kiedy == b.kiedy then return a.id < b.id end return a.kiedy < b.kiedy end)
    local t = timery[1]
    if not t or t.kiedy > cel then break end
    table.remove(timery, 1)
    zegar = t.kiedy
    t.fn()
  end
  zegar = cel
end
local aliasy = {}
function tempAlias(regex, kod) aliasy[regex] = kod return newId() end
for _, n in ipairs({ "killTrigger", "killKey", "killAnonymousEventHandler", "disableTrigger",
                     "killAlias" }) do _G[n] = function() return true end end
local skasowane = 0
function deleteLine() skasowane = skasowane + 1 return true end

-- --- swiat ------------------------------------------------------------------
local wyslane = {}
local SW
local linia            -- nizej

local KIER = { n = "polnoc", s = "poludnie", e = "wschod", w = "zachod" }
local ODWR = { n = "s", s = "n", e = "w", w = "e" }

-- Lokacja: nazwa, rodzaj (8 las, 12 trakt), sasiedzi, drzewa do sciecia,
-- lezace sciete drzewa (lista: ile bali jeszcze da), bale na ziemi.
local function nowySwiat()
  SW = {
    pokoje = {
      F1 = { nazwa = "Las sosnowy", rodzaj = 8, sasiedzi = { e = "F2", s = "P1" }, stoi = 2, lezy = {}, bale = 0 },
      F2 = { nazwa = "Las sosnowy", rodzaj = 8, sasiedzi = { w = "F1", e = "F3" }, stoi = 1, lezy = {}, bale = 0 },
      F3 = { nazwa = "Las sosnowy", rodzaj = 8, sasiedzi = { w = "F2" }, stoi = 0, lezy = {}, bale = 0 },
      P1 = { nazwa = "Sciezka wiodaca przez las", rodzaj = 12, sasiedzi = { n = "F1" }, stoi = 0, lezy = {}, bale = 0 },
    },
    tu = "F1",
    woz = "F1",            -- gdzie stoi woz (nil = nie ma)
    wozBale = 0,
    naWozie = false,
    wRekach = 0, MAKS = 4,
    baleZDrzewa = { 3, 2, 1, 6, 2, 2 },   -- ile bali da kolejne sciete drzewo
    sciete = 0,
    zmeczony = false, bezNarzedzia = false, milczScinanie = false, zajetyRaz = false,
    scinanie = nil, pokolenie = 0,
  }
end

local ROZMIAR = { [6] = "wielka", [5] = "wielka", [4] = "dorodna", [3] = "dorodna", [2] = "ciezka", [1] = "lekka" }

local function kopia(t) local o = {} for i, v in ipairs(t) do o[i] = v end return o end
local function wyjscia(p)
  local out = {}
  for _, k in ipairs({ "n", "e", "s", "w" }) do if p.sasiedzi[k] then out[#out + 1] = KIER[k] end end
  return out
end

local function przejdz(doId)
  local z = SW.tu
  SW.tu = doId
  if SW.naWozie then SW.woz = doId end        -- woz jedzie z Toba
  local p = SW.pokoje[doId]
  _G.gmcp = _G.gmcp or {}
  _G.gmcp.Room = {
    Info = { id = doId, obszar = "Zbocza-Wrzosy", rodzaj = p.rodzaj, idprev = z },
    Glance = { id = doId, nazwa = p.nazwa, wyjscia = wyjscia(p), drzwi = {}, usluga = 0 },
  }
  zdarzenieGmcp("gmcp.Room.Info")
  zdarzenieGmcp("gmcp.Room.Glance")
  linia(p.nazwa .. ".")
  if SW.woz == doId and not SW.naWozie then linia("Prosty drewniany woz zaprzegniety w wlochatego krepego kuca.") end
end

local function zacznijW(id)
  przejdz(id)
  tyknij(1)
end

local LICZ = { [2] = "dwa", [3] = "trzy", [4] = "cztery", [5] = "piec", [6] = "szesc" }
local function balei(n)
  if n == 1 then return "drewniany bal" end
  if n <= 4 then return LICZ[n] .. " drewniane bale" end
  return (LICZ[n] or tostring(n)) .. " drewnianych bali"
end
local function pozniej(s, fn) tempTimer(s, fn) end

local function scinajDalej(gen, n)
  if not SW.scinanie or SW.pokolenie ~= gen then return end
  if SW.milczScinanie then SW.scinanie = nil return end
  local UD = {
    "Bierzesz zamach i z calej sily rabiesz w drzewo, utwierdzajac w nim ostrze stalowego dlugiego oskarda.",
    "Wykonujesz szeroki zamach stalowym dlugim oskardem, po czym uderzasz w pien drzewa.",
    "Mocnym cieciem swojego stalowego dlugiego oskarda rabiesz w pien drzewa.",
  }
  if n <= #UD then
    linia(UD[n])
    pozniej(3, function() scinajDalej(gen, n + 1) end)
    return
  end
  -- log 10:32 fiz. 802: ostatnie uderzenie sklejone z upadkiem
  SW.scinanie = nil
  local p = SW.pokoje[SW.tu]
  p.stoi = p.stoi - 1
  SW.sciete = SW.sciete + 1
  table.insert(p.lezy, 1, SW.baleZDrzewa[SW.sciete] or 1)    -- swiezo sciete na poczatku
  linia("Z calej sily uderzasz stalowym dlugim oskardem w pien drzewa. Wiory wraz z kora opadaja na ziemie. "
        .. "Drzewo przechyla sie coraz bardziej, po czym nagle z przerazliwym trzaskiem pada na ziemie.")
end

local function serwer(c)
  local p = SW.pokoje[SW.tu]
  if SW.scinanie then
    -- kazda komenda w trakcie scinania je przerywa (jak kucie w gorniku)
    SW.scinanie = nil
    linia("Przestajesz scinac drzewo.")
  end
  if SW.zajetyRaz and (c == "ociosaj drzewo" or c == "zetnij drzewo") then
    SW.zajetyRaz = false
    linia("W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.")
    return
  end
  if ODWR[c] then
    local d = p.sasiedzi[c]
    if not d then linia("Nie widzisz zadnego wyjscia prowadzacego na " .. KIER[c] .. ".") return end
    return przejdz(d)
  end
  if c == "zetnij drzewo" then
    if SW.naWozie then linia("Nie mozesz tego zrobic, siedzac na wozie.") return end
    if SW.bezNarzedzia then linia("Musisz miec odpowiednie narzedzie by scinac drzewa.") return end
    if SW.zmeczony then linia("Jestes zbyt zmeczony by scinac drzewa.") return end
    if p.stoi <= 0 then linia("Nie widzisz takiego drzewa w okolicy.") return end
    SW.pokolenie = SW.pokolenie + 1
    SW.scinanie = { od = zegar }
    linia("Ujmujesz mocno swoj stalowy dlugi oskard, po czym stajesz w odpowiedniej pozycji przy drzewie i zabierasz sie do pracy.")
    local gen = SW.pokolenie
    pozniej(3, function() scinajDalej(gen, 1) end)
    return
  end
  if c == "ociosaj drzewo" then
    if SW.bezNarzedzia then linia("Musisz miec odpowiednie narzedzie by obciosywac drzewa.") return end
    if SW.zmeczony then linia("Jestes zbyt zmeczony by obciosywac drzewa.") return end
    local ile = p.lezy[1]
    if not ile then linia("Nie widzisz takiego drzewa w okolicy.") return end
    if ile <= 0 then linia("Nie mozesz juz bardziej obciosac tego drzewa.") return end
    p.lezy[1] = ile - 1
    p.bale = p.bale + 1
    -- log 13:26 fiz. 218: zdanie bywa doklejone do dzwieku ksiegi
    local przed = (ile == 2) and "Gdzies wsrod nitek laczacych okladki makabrycznej zywej ksiegi daje sie slyszec delikatny trzask. " or ""
    linia(przed .. "Uzywajac swego stalowego dlugiego oskarda udaje ci sie obciosac " .. (ROZMIAR[ile] or "lekka") .. " sosne.")
    if SW.zmeczPo and SW.zmeczPo > 0 then
      SW.zmeczPo = SW.zmeczPo - 1
      if SW.zmeczPo == 0 then SW.zmeczony = true end
    end
    return
  end
  if c == "wez bale" then
    if p.bale <= 0 then linia("Wez co?") return end
    local wezme = math.min(SW.MAKS - SW.wRekach, p.bale)
    p.bale = p.bale - wezme
    for _ = 1, p.bale do linia("\tDrewniany bal jest zbyt ciezki abys mogl go uniesc.") end
    SW.wRekach = SW.wRekach + wezme
    linia("Bierzesz " .. balei(wezme) .. ".")
    return
  end
  if c == "wloz bale do wozu" then
    if SW.woz ~= SW.tu or SW.wRekach == 0 then linia("Wloz co do czego?") return end
    SW.wozBale = SW.wozBale + SW.wRekach
    linia("> Wkladasz " .. balei(SW.wRekach) .. " do prostego drewnianego wozu zaprzegnietego w wlochatego krepego kuca.")
    SW.wRekach = 0
    return
  end
  if c == "zejdz z wozu" then
    if not SW.naWozie then return end           -- brzmienia nie znamy - cisza
    SW.naWozie = false
    linia("Schodzisz z prostego drewnianego wozu.")
    return
  end
  if c == "wejdz na woz" then
    if SW.woz ~= SW.tu or SW.naWozie then linia("Erm... Slucham?") return end
    SW.naWozie = true
    linia("Wchodzisz na prosty drewniany woz.")
    return
  end
  linia("Erm... Slucham?")
end

local wTrakcieScinania = 0
local gdzieWyslane = {}
function send(c)
  c = tostring(c)
  wyslane[#wyslane + 1] = c
  gdzieWyslane[#gdzieWyslane + 1] = SW.tu
  if SW.scinanie then wTrakcieScinania = wTrakcieScinania + 1 end
  zdarzenieGmcp("sysDataSendRequest", c)
  pozniej(0.05, function() serwer(c) end)
end
function expandAlias(c) send(c) end

assert(loadfile(BASE .. "/tools/tests/zaslepka_rex.lua"))()()
assert(loadfile(BASE .. "/tools/tests/zaslepka_db.lua"))()()

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
wl.stats = {}; wl.problems = {}; wl.loadId = 1
assert(loadfile(BASE .. "/modules/core.lua"))()(wl)
local zarejestrowane = {}
local prawdziwyTrigger = wl.trigger
wl.trigger = function(spec) zarejestrowane[#zarejestrowane + 1] = spec return prawdziwyTrigger(spec) end
wl.info = function() end
nowySwiat()
_G.gmcp = { Room = { Info = { id = "F1", obszar = "Zbocza-Wrzosy", rodzaj = 8 },
                     Glance = { id = "F1", nazwa = "Las sosnowy", wyjscia = { "wschod", "poludnie" } } } }
for _, m in ipairs({ "wspolne/narzedzia.lua", "wspolne/baza.lua", "wspolne/bloki.lua",
                     "wiedza/skale.lua", "wiedza/ocen.lua", "wiedza/lup.lua", "wiedza/widok.lua",
                     "wiedza/zbrojownia.lua", "wiedza/zbrojownia_ui.lua", "wiedza/ziola.lua",
                     "najemnik.lua", "zielnik.lua", "sloiki.lua", "lazik.lua",
                     "kuc.lua", "gornik.lua", "drwal.lua" }) do
  assert(loadfile(BASE .. "/modules/" .. m))()(wl)
end
local D, L, K, G, W = wl.drwal, wl.lazik, wl.kuc, wl.gornik, wl.widok
ok(D ~= nil, "modul wystawia wl.drwal")
D.teraz = function() return math.floor(zegar) end
L.teraz = function() return math.floor(zegar) end
G.teraz = function() return zegar end
G.zegar = function() return zegar end

local function tekstEkranu() return (table.concat(wypisane):gsub("<[^>]+>", "")) end
local function wyczysc() wypisane = {}; wyslane = {}; gdzieWyslane = {} end

local nieocenione = {}
linia = function(tekst)
  _G.line = tekst
  for _, t in ipairs(zarejestrowane) do
    for _, p in ipairs(t.patterns or {}) do
      local wynik = wl.pasuje("regex", p[2], tekst)
      if wynik == nil then nieocenione[t.name] = p[2] end
      if wynik == true then
        local m = rex_pcre.new(p[2]):match(tekst) or {}
        _G.matches = { tekst, unpack(m) }
        t.code()
        break
      end
    end
  end
  _G.matches = nil
  for _, fn in ipairs(kazdaLinia) do fn() end
end

local function komenda(tekst)
  for rx, kod in pairs(aliasy) do
    if wl.pasuje("regex", rx, tekst) == true then
      _G.matches = { tekst, unpack(rex_pcre.new(rx):match(tekst) or {}) }
      kod()
      _G.matches = nil
      return true
    end
  end
  return false
end

local function ile(c)
  local n = 0
  for _, x in ipairs(wyslane) do if x == c then n = n + 1 end end
  return n
end
local function lista() return table.concat(wyslane, " | ") end

-- ===========================================================================
print("\n-- rejestracja --")
-- ===========================================================================
local nazwy = {}
for _, t in ipairs(zarejestrowane) do nazwy[t.name] = t end
for _, n in ipairs({ "drwal-scinanie-start", "drwal-pada", "drwal-brak-drzewa", "drwal-obciosane",
                     "drwal-ociosane", "drwal-zmeczony", "drwal-narzedzie", "drwal-bierzesz",
                     "drwal-wkladasz", "drwal-wez-co", "drwal-wloz-co", "drwal-schodzisz",
                     "drwal-wchodzisz", "drwal-slucham" }) do
  ok(nazwy[n] ~= nil and not nazwy[n].obserwator, n .. ": pcha maszyne - NIE obserwator")
end
for _, n in ipairs({ "drwal-uderzenie", "drwal-zbyt-ciezki", "drwal-zajety", "drwal-stepil", "drwal-walka" }) do
  ok(nazwy[n] ~= nil and nazwy[n].obserwator == true, n .. ": tylko czyta - obserwator")
end
for _, t in ipairs(zarejestrowane) do
  if t.name:find("^drwal%-") then
    rowne(wl.pasuje("regex", t.patterns[1][2], t.sample), true, t.name .. ": lapie wlasna probke")
  end
end
for _, rx in ipairs({ "^drwal$", "^drwal tutaj$", "^drwal start$", "^drwal start (\\S+)$", "^drwal stop$",
                      "^drwal zasieg (\\d+)$", "^drwal odstep (\\d+)$", "^drwal obszar (wl|wyl)$", "^wl drwal$" }) do
  ok(aliasy[rx] ~= nil, "alias " .. rx)
end
-- linie z logu, ktore gra skleja (wzorce bez kotwic)
rowne(wl.pasuje("regex", nazwy["drwal-pada"].patterns[1][2],
  "Drzewo przechyla sie coraz bardziej, po czym nagle z przerazliwym trzaskiem pada na ziemie. (skrypty): Nieprawidlowy alias."),
  true, "upadek z doklejonym '(skrypty): Nieprawidlowy alias.' (log 10:32)")
rowne(wl.pasuje("regex", nazwy["drwal-obciosane"].patterns[1][2],
  "Gdzies wsrod nitek laczacych okladki makabrycznej zywej ksiegi daje sie slyszec delikatny trzask. Uzywajac swego stalowego dlugiego oskarda udaje ci sie obciosac ciezka sosne."),
  true, "ociosanie doklejone do dzwieku ksiegi (log 13:26)")
rowne(wl.pasuje("regex", nazwy["drwal-bierzesz"].patterns[1][2],
  "Bierzesz trzy drewniane bale z prostego drewnianego wozu zaprzegnietego w wlochatego krepego kuca."),
  false, "bale Z WOZU (gornik) to nie bale z ziemi")
rowne(wl.pasuje("regex", nazwy["drwal-bierzesz"].patterns[1][2],
  "Bierzesz zamach i z calej sily rabiesz w drzewo, utwierdzajac w nim ostrze stalowego dlugiego oskarda."),
  false, "'Bierzesz zamach' to uderzenie, nie bale")

-- ===========================================================================
print("\n-- drwal tutaj: dwa drzewa, bale do wozu, koniec lokacji --")
-- ===========================================================================
zacznijW("F1")
wyczysc()
komenda("drwal tutaj")
ok(D.stan.aktywny, "drwal tutaj startuje")
tyknij(200)
print("  komendy: " .. lista())
rowne(wyslane[1], "ociosaj drzewo", "najpierw ociosuje to, co lezy (nic - 'Nie widzisz takiego drzewa')")
rowne(wyslane[2], "zetnij drzewo", "  ...potem scina")
ok(lista():find("zetnij drzewo | ociosaj drzewo | ociosaj drzewo | ociosaj drzewo | ociosaj drzewo | wez bale | wloz bale do wozu | zetnij drzewo", 1, true) ~= nil,
   "pierwsze drzewo: 3x ociosane + 'Nie mozesz juz bardziej', bale do wozu, nastepne drzewo")
rowne(wTrakcieScinania, 0, "W TRAKCIE SCINANIA ZADNA KOMENDA NIE POSZLA DO GRY")
ok(not D.stan.aktywny and tekstEkranu():find("tu nie ma juz drzew", 1, true) ~= nil, "'Nie widzisz takiego drzewa w okolicy.' na scinanie = koniec")
ok(tekstEkranu():find("Las sosnowy: 2 drzew, 5 bali do wozu", 1, true) ~= nil, "  podsumowanie lokacji: 2 drzewa, 5 bali")
rowne(SW.wozBale, 5, "swiat: 5 bali w wozie (3 + 2)")
rowne(SW.pokoje.F1.bale, 0, "  ...na ziemi nic nie zostalo")
rowne(D.licznik.drzew, 2, "licznik: 2 drzewa")
local wF1 = D.baza.lokacje:jeden{ id = "F1" }
ok(wF1 and tonumber(wF1.drzew) == 2 and tonumber(wF1.bali) == 5 and tonumber(wF1.kiedy) > 0, "lokacja zapisana w bazie (drzewa, bale, kiedy)")
rowne(#timery, 0, "zadnych wiszacych timerow")

-- ===========================================================================
print("\n-- udzwig: 6 bali z drzewa, 4 w rece - druga runda --")
-- ===========================================================================
nowySwiat()
SW.pokoje.F1.stoi = 1
SW.baleZDrzewa = { 6 }
zacznijW("F1")
wyczysc()
skasowane = 0
komenda("drwal tutaj")
tyknij(200)
print("  komendy: " .. lista())
ok(lista():find("wez bale | wloz bale do wozu | wez bale | wloz bale do wozu | zetnij drzewo", 1, true) ~= nil,
   "4 + 2: po 'zbyt ciezki' jeszcze raz wez bale")
rowne(skasowane, 2, "dwie linie 'Drewniany bal jest zbyt ciezki' schowane")
rowne(SW.wozBale, 6, "6 bali w wozie")
ok(not D.stan.aktywny, "  ...i koniec")

-- ===========================================================================
print("\n-- zastane sciete drzewo i bale na ziemi (log 13:26: 'Dorodna sosna.') --")
-- ===========================================================================
nowySwiat()
SW.pokoje.F1.stoi = 0
SW.pokoje.F1.lezy = { 2 }
SW.pokoje.F1.bale = 1
zacznijW("F1")
wyczysc()
komenda("drwal tutaj")
tyknij(120)
print("  komendy: " .. lista())
ok(lista():find("^ociosaj drzewo | ociosaj drzewo | ociosaj drzewo | wez bale | wloz bale do wozu | zetnij drzewo") ~= nil,
   "zastane drzewo: 2 bale ociosane bez scinania, z bala, ktory juz lezal")
rowne(SW.wozBale, 3, "  3 bale w wozie (2 + 1 lezacy)")
ok(not D.stan.aktywny and tekstEkranu():find("tu nie ma juz drzew", 1, true) ~= nil, "  ...i koniec - stojacych drzew nie bylo")

-- ===========================================================================
print("\n-- siedzisz na wozie --")
-- ===========================================================================
nowySwiat()
SW.pokoje.F1.stoi = 1
SW.baleZDrzewa = { 1 }
SW.naWozie = true
zacznijW("F1")
linia("Wchodzisz na prosty drewniany woz.")      -- kuc wie, ze siedzisz
ok(K.stan.naWozie == true, "kuc: siedzisz na wozie")
wyczysc()
komenda("drwal tutaj")
tyknij(120)
rowne(wyslane[1], "zejdz z wozu", "najpierw zejdz z wozu (wiadomo, ze siedzisz)")
ok(not D.stan.aktywny and SW.wozBale == 1, "  ...i cala robota")
-- Siedzisz, a modul o tym nie wie: scinanie nie rusza -> zejdz i jeszcze raz.
nowySwiat()
SW.pokoje.F1.stoi = 1
SW.baleZDrzewa = { 1 }
SW.naWozie = true
K.stan.naWozie = nil
zacznijW("F1")
wyczysc()
komenda("drwal tutaj")
tyknij(200)
print("  komendy: " .. lista())
ok(lista():find("zetnij drzewo | zejdz z wozu | zetnij drzewo", 1, true) ~= nil,
   "nieznana odpowiedz na zetnij -> zejdz z wozu i jeszcze raz")
ok(not D.stan.aktywny and SW.wozBale == 1, "  ...i drzewo sciete")

-- ===========================================================================
print("\n-- zmeczenie: czeka, wypoczety wznawia (log 13:26: 'zbyt zmeczony') --")
-- ===========================================================================
nowySwiat()
SW.pokoje.F1.stoi = 1
SW.baleZDrzewa = { 3 }
SW.zmeczPo = 1
zacznijW("F1")
wyczysc()
komenda("drwal tutaj")
tyknij(30)
ok(D.stan.aktywny and D.stan.faza == "odpoczynek", "po 'Jestes zbyt zmeczony by obciosywac drzewa.' - odpoczynek")
ok(tekstEkranu():find("zmeczony - odpoczywam", 1, true) ~= nil, "  ...mowi o tym")
local przed = #wyslane
tyknij(40)
rowne(#wyslane, przed, "  w trakcie odpoczynku nic nie idzie do gry")
tyknij(30)
ok(#wyslane == przed + 1 and wyslane[#wyslane] == "ociosaj drzewo", "  po " .. D.ZMECZENIE_S .. " s jedna proba")
tyknij(5)
SW.zmeczony = false
_G.gmcp.Char = { Vitals = { self = 1, Hp = 13, Mana = 5, Fatigue = 8 } }
zdarzenieGmcp("gmcp.Char.Vitals")
ok(tekstEkranu():find("wypoczety", 1, true) ~= nil, "GMCP Fatigue 8 - wypoczety, wraca od razu")
tyknij(120)
ok(not D.stan.aktywny and SW.wozBale == 3, "  ...i konczy drzewo (3 bale w wozie)")
rowne(D.licznik.zmeczen >= 1, true, "licznik zmeczen")

-- ===========================================================================
print("\n-- stopy: brak narzedzia, brak wozu, walka, scinanie staje --")
-- ===========================================================================
nowySwiat()
SW.bezNarzedzia = true
zacznijW("F1")
wyczysc()
komenda("drwal tutaj")
tyknij(20)
ok(not D.stan.aktywny and tekstEkranu():find("nie masz narzedzia", 1, true) ~= nil, "'Musisz miec odpowiednie narzedzie...' - STOP")

nowySwiat()
SW.woz = nil
SW.pokoje.F1.stoi = 1
SW.baleZDrzewa = { 1 }
zacznijW("F1")
wyczysc()
komenda("drwal tutaj")
tyknij(120)
ok(not D.stan.aktywny and tekstEkranu():find("nie ma tu wozu", 1, true) ~= nil, "bale wziete, 'Wloz co do czego?' - STOP: nie ma tu wozu")
rowne(SW.wRekach, 1, "  bal zostal w rekach")

nowySwiat()
SW.pokoje.F1.stoi = 1
zacznijW("F1")
wyczysc()
komenda("drwal tutaj")
tyknij(4)
linia("Agresywny szary wilk atakuje cie!")
ok(not D.stan.aktywny and tekstEkranu():find("walka", 1, true) ~= nil, "walka: STOP")
tyknij(30)

nowySwiat()
SW.pokoje.F1.stoi = 1
SW.milczScinanie = true
zacznijW("F1")
wyczysc()
komenda("drwal tutaj")
tyknij((D.SCINANIE_CISZA_S + 7) * (D.WZNOWIEN + 2))
ok(ile("zetnij drzewo") >= 2, "scinanie urwalo sie bez slowa - zetnij jeszcze raz")
ok(not D.stan.aktywny and tekstEkranu():find("scinanie staje", 1, true) ~= nil, "  ..." .. D.WZNOWIEN .. " razy - STOP")

nowySwiat()
SW.pokoje.F1.stoi = 1
SW.baleZDrzewa = { 1 }
SW.zajetyRaz = true
zacznijW("F1")
wyczysc()
komenda("drwal tutaj")
tyknij(120)
rowne(ile("ociosaj drzewo") >= 2, true, "'wykonujesz inna czynnosc' - ta sama komenda jeszcze raz")
ok(not D.stan.aktywny and SW.wozBale == 1, "  ...i dalej normalnie")

-- ===========================================================================
print("\n-- drwal start: las lokacja po lokacji, z wozem (lazik) --")
-- ===========================================================================
nowySwiat()
SW.baleZDrzewa = { 2, 1, 1, 1, 1 }
D.baza.lokacje:usun{ id = "F1" }
zacznijW("F1")
wyczysc()
komenda("drwal start")
tyknij(900)
print("  komendy: " .. lista())
ok(not D.stan.aktywny and not L.stan.aktywny, "koniec lasu: drwal i lazik stoja")
local ekranLasu = tekstEkranu()
print("  koniec: " .. (ekranLasu:match("%(drwal%) [^\n]*koniec[^\n]*") or "?"))
ok(L.stan.powod:find("przeszukalem", 1, true) ~= nil, "  lazik: przeszukalem wszystko (" .. L.stan.powod .. ")")
ok(ekranLasu:find("(drwal) koniec - przejechalem caly las w zasiegu (6 krokow od startu)", 1, true) ~= nil, "  drwal: spokojny koniec - las przejechany")
ok(ekranLasu:find("sciete drzewa: 3, bali: 4, do wozu: 4, lokacji: 3", 1, true) ~= nil, "  ...3 drzewa, 4 bale, 3 lokacje lasu")
rowne(SW.pokoje.F1.stoi + SW.pokoje.F2.stoi, 0, "wszystkie drzewa w F1 i F2 sciete")
rowne(SW.wozBale, 2 + 1 + 1, "bale w wozie: 4 (F1: 2+1, F2: 1)")
ok(ile("wejdz na woz") >= 2, "na woz przed kazdym wyjazdem z lokacji (" .. ile("wejdz na woz") .. "x)")
ok(ile("zejdz z wozu") >= 2, "z wozu po przyjezdzie do lasu (" .. ile("zejdz z wozu") .. "x)")
-- Kazda komenda kierunku szla, gdy gracz siedzial na wozie (woz jechal z nami).
local naWozieBylo, kierunkowBezWozu = false, 0
for _, c in ipairs(wyslane) do
  if c == "wejdz na woz" then naWozieBylo = true elseif c == "zejdz z wozu" then naWozieBylo = false
  elseif ODWR[c] and not naWozieBylo then kierunkowBezWozu = kierunkowBezWozu + 1 end
end
rowne(kierunkowBezWozu, 0, "zaden ruch bez wozu")
local wP1, scinanieWP1 = false, 0
for i, c in ipairs(wyslane) do
  if gdzieWyslane[i] == "P1" then wP1 = true; if c == "zetnij drzewo" or c == "ociosaj drzewo" or c == "zejdz z wozu" then scinanieWP1 = scinanieWP1 + 1 end end
end
ok(lista():find("| s", 1, true) ~= nil, "lazik zajechal na sciezke (P1)")
rowne(scinanieWP1, 0, "  ...i nic tam nie robil (nie las - przejechana)")
local scietW = {}
for id, p in pairs(SW.pokoje) do scietW[id] = p.stoi end
ok(D.baza.lokacje:jeden{ id = "F2" } ~= nil and D.baza.lokacje:jeden{ id = "F3" } ~= nil, "F2 i F3 zapisane jako wyciete")
ok(D.baza.lokacje:jeden{ id = "P1" } == nil, "sciezka nie trafila do bazy (nie scinalem tam)")
rowne(SW.woz, SW.tu, "woz stoi tam, gdzie gracz")

-- Drugi przebieg zaraz potem: wszystko wyciete niedawno - lazik tylko przejezdza.
SW.pokoje.F1.stoi = 1
wyczysc()
komenda("drwal start")
tyknij(600)
rowne(ile("zetnij drzewo"), 0, "drugi przebieg: lokacje wyciete przed chwila - zadnego scinania")
ok(not D.stan.aktywny, "  ...i koniec")
D.ustaw("odstep", 0)
wyczysc()
SW.naWozie = true
komenda("drwal start")
tyknij(600)
ok(ile("zetnij drzewo") >= 1, "drwal odstep 0 - scina znowu tam, gdzie odroslo")
D.ustaw("odstep", D.DOMYSLNE.odstep)

-- ===========================================================================
print("\n-- F9, drwal stop, karty --")
-- ===========================================================================
nowySwiat()
SW.pokoje.F1.stoi = 1
zacznijW("F1")
wyczysc()
komenda("drwal tutaj")
tyknij(4)
local f9
for _, k in ipairs(klawisze) do if k.code == 0x01000030 + 8 then f9 = k.fn end end
ok(f9 ~= nil, "klawisz F9 (lazik)")
if f9 then f9() end
ok(not D.stan.aktywny and tekstEkranu():find("przerwane", 1, true) ~= nil, "F9 zatrzymuje drwala")
tyknij(30)
wyczysc()
komenda("drwal stop")
ok(tekstEkranu():find("nic teraz nie robie", 1, true) ~= nil, "drwal stop bez pracy")
wyczysc()
komenda("drwal")
local e = tekstEkranu()
ok(e:find(W.rozstrzel("DRWAL"), 1, true) ~= nil, "'drwal' rysuje karte")
ok(e:find("drwal tutaj", 1, true) ~= nil and e:find("drwal start", 1, true) ~= nil, "  ...z komendami")
ok(e:find("Las sosnowy", 1, true) ~= nil, "  ...i najlepszymi lokacjami z bazy")
wyczysc()
komenda("wl drwal")
ok(tekstEkranu():find("faza", 1, true) ~= nil, "'wl drwal' - diagnostyka")
local wSpisie
for _, kk in ipairs(wl.komendy or {}) do if kk.komenda == "drwal" then wSpisie = kk end end
ok(wSpisie ~= nil and #wSpisie.podkomendy == 6, "indra-pomoc: 'drwal' z 6 podkomendami")
wyczysc()
komenda("drwal zasieg 3")
rowne(D.ust.zasieg, 3, "drwal zasieg 3")
rowne(D.trybLazika.ust.zasieg, 3, "  ...lazik dostaje to w trybie")
komenda("drwal zasieg 6")

-- ===========================================================================
print("\n-- gornik nie rusza linii drwala, drwal nie rusza gornika --")
-- ===========================================================================
local gb = G.stan.bale
linia("Bierzesz cztery drewniane bale.")
linia("> Wkladasz cztery drewniane bale do prostego drewnianego wozu zaprzegnietego w wlochatego krepego kuca.")
rowne(G.stan.bale, gb, "gornik: bale z ziemi go nie obchodza")
ok(not G.stan.aktywny and not D.stan.aktywny, "nikt nie ruszyl")
G.stan.aktywny = true
wyczysc()
komenda("drwal tutaj")
ok(not D.stan.aktywny and tekstEkranu():find("gornik pracuje", 1, true) ~= nil, "drwal nie startuje, gdy gornik pracuje")
G.stan.aktywny = false

-- ===========================================================================
print("\n-- wzorce, ktorych zaslepka nie umiala ocenic --")
-- ===========================================================================
local n = 0
for nazwa, wz in pairs(nieocenione) do
  if nazwa:find("^drwal%-") then n = n + 1; print("  (poza zaslepka) " .. nazwa .. ": " .. wz) end
end
rowne(n, 0, "wszystkie wzorce drwal-* ocenione przez zaslepke")

print("")
if #failures > 0 then
  print("NIEZALICZONE (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY DRWALA ZALICZONE")
