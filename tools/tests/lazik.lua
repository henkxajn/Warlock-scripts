-- Test lazika zielarskiego (modules/lazik.lua) na zaslepkach.
--
-- CO SPRAWDZA
--   1. cykl lokacji sterowany ODPOWIEDZIAMI gry: "szukaj ziol" -> "Rozgladasz"
--      -> wynik; regula 3 znaleziska / 2 pudla pod rzad (uzytkownik 20.09.2026);
--      po znalezisku czeka na cisze (zielnik wysyla "ocen", sloiki chowaja)
--      i nic nie wysyla, dopoki gra nie ucichnie;
--   2. DFS po id z GMCP: 4 wyjscia -> nie tam, skad przyszedl; slepa uliczka
--      -> powrot po stosie i inne wyjscie; petla -> nie szuka drugi raz;
--      wyjscia nazwane pomijane; zamkniete drzwi pomijane; teren (rodzaj)
--      i usluga -> "poza", zaraz wraca; koniec -> stop;
--   3. ruch: przybycie = nowe id (bez linii "Ruszasz"); odmowa ("Nie widzisz
--      zadnego wyjscia...") -> kierunek zablokowany, nastepny; watchdog bez
--      GMCP -> zablokowany; "W tej chwili wykonujesz inna czynnosc" -> ponow;
--   4. WALKA = PAUZA (27.09.2026): "atakuje cie!" nie zatrzymuje, maszyna
--      zamiera, a "Zabiles X." / "<Najemnik> zabil X." / "Uspokajasz sie." /
--      "Uciekles X." wracaja do szukania; nastepny przeciwnik odklada powrot;
--      znalezisko W TRAKCIE walki jest policzone; walka zaczeta w trakcie ruchu
--      pozwala ruchowi sie dokonczyc (krawedz!); panika = ruch bez komendy;
--      watchdog 5 min i smierc najemnika = stop; "po-walce wyl" = dawny stop.
--      WODA: spadniecie do wody -> wyjscie NAZWANE "brzeg" i szukanie dalej;
--      stop: reczny ruch gracza, malo zdrowia; pauza: zgubiony najemnik,
--      zmeczenie z GMCP; zla nazwa szukania -> stop;
--   5. lazik wroc (BFS po znanych krawedziach), lazik pomin, zapomnij;
--   6. trwalosc mapy (baza), stary Lazik z profilu uspiony, komendy w spisie,
--      klawisz F9, wzorce na liniach z logow.
-- Linie z gry przepisane doslownie z logow 11-20.09.2026.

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
local wyslane = {}
function send(c) wyslane[#wyslane + 1] = tostring(c) end
function expandAlias(c) wyslane[#wyslane + 1] = tostring(c) end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempTrigger", "tempBeginOfLineTrigger",
                     "tempExactMatchTrigger", "tempComplexRegexTrigger" }) do _G[n] = newId end
-- triggery "^" (podajnik blokow, kazda linia lazika) dostaja KAZDA linie - jak w Mudlecie
local kazdaLinia = {}
function tempRegexTrigger(wzorzec, fn)
  if wzorzec == "^" and type(fn) == "function" then kazdaLinia[#kazdaLinia + 1] = fn end
  return newId()
end

-- Timery z CZASEM: tempTimer(s, fn) planuje na zegar + s; tyknij(dt) przesuwa
-- zegar i odpala wszystko, co dojrzalo (takze timery zaplanowane w trakcie).
-- killTimer(id-jako-string) NAPRAWDE usuwa - jak w Mudlecie 4.19.1.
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
    table.sort(timery, function(a, b) return a.kiedy < b.kiedy end)
    local t = timery[1]
    if not t or t.kiedy > cel then break end
    table.remove(timery, 1)
    zegar = t.kiedy
    t.fn()
  end
  zegar = cel
end
local function ileTimerow() return #timery end

local aliasy = {}
function tempAlias(regex, kod) aliasy[regex] = kod return newId() end
local klawisze = {}
function tempKey(mod, code, fn) klawisze[#klawisze + 1] = { mod = mod, code = code, fn = fn } return newId() end
local handlery = {}
function registerAnonymousEventHandler(ev, fn) handlery[ev] = fn return newId() end
local ubiteAliasy, ubiteTriggery = {}, {}
function killAlias(id) ubiteAliasy[#ubiteAliasy + 1] = tostring(id) return true end
function killTrigger(id) ubiteTriggery[#ubiteTriggery + 1] = tostring(id) return true end
for _, n in ipairs({ "killKey", "killAnonymousEventHandler", "disableTrigger", "deleteLine" }) do _G[n] = function() return true end end

-- stary Lazik z profilu (globalna tabela, jak w lazik_zielarz_2b.lua)
local staryStop = 0
Lazik = { active = true, _trigs = { 101, 102 }, _aliases = { 201, 202, 203 },
          _stopInternal = function() staryStop = staryStop + 1 end }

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
local infos = {}
wl.info = function(m) infos[#infos + 1] = tostring(m) end
for _, m in ipairs({ "wspolne/narzedzia.lua", "wspolne/baza.lua", "wspolne/bloki.lua",
                     "wiedza/skale.lua", "wiedza/ocen.lua", "wiedza/lup.lua", "wiedza/widok.lua",
                     "wiedza/zbrojownia.lua", "wiedza/zbrojownia_ui.lua", "wiedza/ziola.lua",
                     "najemnik.lua", "zielnik.lua", "sloiki.lua", "lazik.lua" }) do
  assert(loadfile(BASE .. "/modules/" .. m))()(wl)
end
local L, Z, W = wl.lazik, wl.zielnik, wl.widok
ok(L ~= nil, "modul wystawia wl.lazik")
L.teraz = function() return math.floor(zegar) end   -- modul liczy czas sztucznym zegarem testu

local function tekstEkranu() return (table.concat(wypisane):gsub("<[^>]+>", "")) end
local function wyczysc() wypisane = {}; wyslane = {} end
local function ostatnie() return wyslane[#wyslane] end

-- linia z gry przez WSZYSTKIE zarejestrowane triggery (jak Mudlet)
-- Zaslepka PCRE nie umie lookaheadow ((?!sie) w triggerze zielnika) -
-- dla wzorcow "nie umiem ocenic" probujemy bez grupy lookahead. Sam wzorzec
-- sprawdzaja tools/tests/wzorce.lua i tools/sprawdz_wzorce.py.
local function linia(tekst)
  _G.line = tekst
  for _, t in ipairs(zarejestrowane) do
    for _, p in ipairs(t.patterns or {}) do
      local wz = p[2]
      local tk = tekst
      local wynik = wl.pasuje("regex", wz, tk)
      if wynik == nil then
        -- poza podzbiorem zaslepki: lookahead (?!...), \t?, \w+ - uproszczone
        wz = wz:gsub("%(%?![^)]*%)", ""):gsub("\\t%?", ""):gsub("\\w%+", "[a-z]+")
        tk = tk:gsub("^([> ]*)\t", "%1")
        wynik = wl.pasuje("regex", wz, tk)
        if wynik and tk:find("^[> ]*Znajdujesz sie") then wynik = false end
      end
      if wynik == true then
        local m = rex_pcre.new(wz):match(tk) or {}
        _G.matches = { tk, unpack(m) }
        t.code()
        break
      end
    end
  end
  _G.matches = nil
  for _, fn in ipairs(kazdaLinia) do fn() end
end

-- GMCP: Room.Info, potem Room.Glance (jak paczka). Skroty budowanego swiata.
local function przyjdz(id, nazwa, wyjscia, opcje)
  opcje = opcje or {}
  _G.gmcp = _G.gmcp or {}
  _G.gmcp.Room = {
    Info = { id = id, obszar = opcje.obszar or "Las", rodzaj = opcje.rodzaj == nil and 8 or opcje.rodzaj, idprev = opcje.idprev },
    Glance = { id = id, nazwa = nazwa, wyjscia = wyjscia, drzwi = opcje.drzwi or {}, usluga = opcje.usluga or 0 },
  }
  if opcje.bezRodzaju then _G.gmcp.Room.Info.rodzaj = nil end
  handlery["gmcp.Room.Info"]("gmcp.Room.Info")
  if not opcje.bezGlance then handlery["gmcp.Room.Glance"]("gmcp.Room.Glance") end
end
local function witalne(hp, zm)
  _G.gmcp = _G.gmcp or {}
  _G.gmcp.Char = { Vitals = { self = 1, Hp = hp, Mana = 5, Fatigue = zm } }
  handlery["gmcp.Char.Vitals"]("gmcp.Char.Vitals")
end

-- Swiat testowy: siatka lokacji (id -> nazwa, wyjscia, sasiedzi).
-- Ruch symulujemy: po komendzie kierunku "przychodzi" GMCP sasiada.
local swiat = {}
local function lokacja(id, nazwa, sasiedzi, opcje)
  local wyjscia = {}
  for _, k in ipairs({ "n", "ne", "e", "se", "s", "sw", "w", "nw", "u", "d" }) do
    if sasiedzi[k] then wyjscia[#wyjscia + 1] = L.PELNE[k] end
  end
  for _, w in ipairs((opcje or {}).nazwane or {}) do wyjscia[#wyjscia + 1] = w end
  swiat[id] = { id = id, nazwa = nazwa, sasiedzi = sasiedzi, wyjscia = wyjscia, opcje = opcje or {} }
end
local tu = nil
local function wejdz(id)
  local s = swiat[id]
  local op = {}
  for k, v in pairs(s.opcje) do op[k] = v end
  op.idprev = tu   -- gmcp.Room.Info.idprev = poprzednia lokacja (jak serwer)
  tu = id
  przyjdz(id, s.nazwa, s.wyjscia, op)
end
-- Wykonuje ostatnia wyslana komende, jesli to kierunek: przenosi do sasiada
-- albo odpowiada odmowa gry. Zwraca, co zrobil.
local function ruch()
  local k = ostatnie()
  if not k or not L.ODWROTNE[k] then return nil end
  local s = swiat[tu]
  local cel = s.sasiedzi[k]
  if cel then
    wejdz(cel)
    return "poszedl " .. k
  end
  linia("Nie widzisz zadnego wyjscia prowadzacego na " .. L.PELNE[k] .. ".")
  return "odmowa " .. k
end
-- Odpowiedz gry na szukanie: "Rozgladasz", potem wynik po chwili.
local function szukanie(wynik)
  rowne(ostatnie(), "szukaj ziol", "  wyslano 'szukaj ziol'")
  linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
  tyknij(3)
  if wynik then
    linia("Znajdujesz " .. wynik .. ".")
  else
    linia("Szukasz wszedzie, ale nie znajdujesz zadnych ziol.")
  end
end
-- Po znalezisku: zielnik wysyla "ocen X" (0,1 s), gra odpowiada opisem.
local function ocena(co)
  tyknij(0.2)
  rowne(ostatnie(), "ocen " .. co, "  zielnik wyslal 'ocen " .. co .. "'")
  linia("Starannie oceniasz " .. co .. ".")
  linia("Jest to mieta, ktora powachana moze zregenerowac twoje zmeczenie.")
  linia("Wiesz jak rozpoznac, i umiesz znalezc, wiesz gdzie i kiedy rosnie to ziolo.")
end

-- ===========================================================================
print("\n-- rejestracja, stary Lazik uspiony --")
-- ===========================================================================
ok(type(handlery["gmcp.Room.Info"]) == "function", "nasluch na gmcp.Room.Info")
ok(type(handlery["gmcp.Room.Glance"]) == "function", "nasluch na gmcp.Room.Glance")
ok(type(handlery["gmcp.Char.Vitals"]) == "function", "nasluch na gmcp.Char.Vitals")
ok(aliasy["^lazik$"] ~= nil and aliasy["^lazik (.+)$"] ~= nil and aliasy["^wl lazik$"] ~= nil, "komendy lazik / lazik [...] / wl lazik")
ok(#klawisze == 1 and klawisze[1].code == 0x01000030 + 8 and klawisze[1].mod == 0, "klawisz F9")
-- F9 = "stoj" takze dla gornika (modules/gornik.lua, 07.10.2026).
do
  local zatrzymany = false
  wl.gornik = { stan = { aktywny = true }, stop = function() zatrzymany = true; wl.gornik.stan.aktywny = false end }
  klawisze[1].fn()
  ok(zatrzymany and not L.stan.aktywny, "F9 przy pracujacym gorniku zatrzymuje gornika (lazik i tak stal)")
  wl.gornik = nil
end
for _, n in ipairs({ "lazik-rozgladasz", "lazik-nic", "lazik-zla-nazwa", "lazik-zajety", "lazik-ruch-nieudany",
                     "lazik-walka", "lazik-najemnik-zgubiony", "lazik-najemnik-dobiegl", "lazik-sloik-pelny",
                     "lazik-zabity", "lazik-zabity-druzyna", "lazik-koniec-walki", "lazik-najemnik-zginal",
                     "lazik-woda", "lazik-woda-koniec" }) do
  local jest = false
  for _, t in ipairs(zarejestrowane) do if t.name == n then jest = true end end
  ok(jest, "trigger " .. n)
end
ok(staryStop == 1 and Lazik.active == false, "stary Lazik z profilu zatrzymany")
ok(#ubiteAliasy >= 3 and #Lazik._aliases == 0 and #Lazik._trigs == 0, "aliasy i triggery starego Lazika ubite (po nazwie = ID jako string)")
local spis = {}
for _, k in ipairs(wl.komendy or {}) do spis[k.komenda] = k end
ok(spis["lazik"] ~= nil and #spis["lazik"].podkomendy >= 10, "'lazik' w spisie z podkomendami")
ok(spis["wl lazik"] ~= nil, "'wl lazik' w spisie")
rowne(L.ust.znaleziska, 3, "domyslny prog znalezisk 3")
rowne(L.ust.pudla, 2, "domyslny prog pudel 2")
rowne(L.ust.komenda, "szukaj ziol", "domyslna komenda 'szukaj ziol'")
Z.komenda("auto zawsze")

-- ===========================================================================
print("\n-- bez GMCP: start odmawia --")
-- ===========================================================================
_G.gmcp = nil
wyczysc()
L.stan.tutaj.id = ""
ok(L.start() == false, "start bez gmcp.Room.Info -> false")
ok(tekstEkranu():find("brak gmcp", 1, true) ~= nil, "  ...i mowi, ze brak GMCP")
ok(not L.stan.aktywny, "  ...lazik nie chodzi")

-- ===========================================================================
print("\n-- swiat: trakt z rozwidleniem, slepa uliczka, petla --")
-- ===========================================================================
--      [F]
--       |n
-- [A]-e-[B]-e-[C]-e-[D]   D: slepa uliczka (tylko w)
--            |s
--           [E]-e-[G]-n-[C]   petla: E->G->C
lokacja("A", "Trakt Krolewski.", { e = "B" })
lokacja("B", "Rozstaje.", { w = "A", e = "C", n = "F", s = "E" })
lokacja("C", "Gdzies w lesie.", { w = "B", e = "D", s = "G" })
lokacja("D", "Mroczny las.", { w = "C" })
lokacja("E", "Lesna glusza.", { n = "B", e = "G" })
lokacja("F", "Skraj lasu.", { s = "B" })
lokacja("G", "W glebi lasu.", { w = "E", n = "C" })

wejdz("A")
wyczysc()
ok(L.start(), "lazik start na A")
ok(L.stan.aktywny and L.stan.start.id == "A", "  aktywny, start = A")
ok(tekstEkranu():find("start z: Trakt Krolewski", 1, true) ~= nil, "  komunikat startu z nazwa lokacji")
tyknij(0.5)
rowne(ostatnie(), "szukaj ziol", "  po chwili wysyla 'szukaj ziol' (najpierw szuka TU)")
rowne(L.stan.faza, "szukanie", "  faza: szukanie")

print("\n-- A: pudlo, pudlo -> idz (regula: 2 pudla pod rzad) --")
local n0 = #wyslane
linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
ok(L.stan.szukanie.przyjete, "  'Rozgladasz' = przyjete")
tyknij(2)
rowne(#wyslane, n0, "  w trakcie szukania NIC nie wysyla")
linia("Szukasz wszedzie, ale nie znajdujesz zadnych ziol.")
tyknij(0.5)
rowne(ostatnie(), "szukaj ziol", "  po 1. pudle szuka jeszcze raz")
szukanie(nil)
tyknij(0.5)
rowne(L.stan.szukanie.pudla, 2, "  2 pudla")
rowne(ostatnie(), "e", "  po 2. pudle idzie: jedyne wyjscie e")
rowne(L.stan.faza, "ruch", "  faza: ruch")
ok(L.stan.odwiedzone["A"], "  A oznaczone jako przeszukane")

print("\n-- B (4 wyjscia): 3 znaleziska -> idz, nie wraca na w --")
rowne(ruch(), "poszedl e", "  gra: nowa lokacja B (GMCP), bez linii 'Ruszasz'")
rowne(L.stan.faza, "przybycie", "  faza: przybycie")
ok(L.mapa["A"].krawedzie.e == "B", "  mapa: A.e = B")
tyknij(0.6)
rowne(ostatnie(), "szukaj ziol", "  szuka w B")
ok(L.mapa["B"].krawedzie.w == "A", "  mapa: krawedz powrotna B.w = A (B ma wyjscie w)")
szukanie("wlosiasty lisc")
rowne(L.stan.faza, "po-znalezisku", "  po 'Znajdujesz' faza: po-znalezisku")
rowne(L.stan.szukanie.znaleziska, 1, "  1 znalezisko")
ocena("wlosiasty lisc")
tyknij(0.3)
rowne(ostatnie(), "ocen wlosiasty lisc", "  0,5 s po znalezisku: minimum (1,2 s) nie minelo - nic nowego")
tyknij(0.5)
rowne(ostatnie(), "ocen wlosiasty lisc", "  1,0 s: nadal nic")
tyknij(0.4)
rowne(ostatnie(), "szukaj ziol", "  po minimum i ciszy szuka dalej")
szukanie("wlosiasty lisc")
ocena("wlosiasty lisc")
tyknij(1)
rowne(ostatnie(), "szukaj ziol", "  po 2. znalezisku szuka dalej")
szukanie("wlosiasty lisc")
ocena("wlosiasty lisc")
tyknij(1)
rowne(L.stan.szukanie.znaleziska, 3, "  3 znaleziska")
ok(ostatnie() ~= "szukaj ziol", "  po 3. znalezisku NIE szuka")
ok(ostatnie() ~= "w", "  ...i nie wraca na w (skad przyszedl)")
rowne(ostatnie(), "e", "  idzie pierwszym wolnym wyjsciem z gry: e")
rowne(L.licznik.znalezisk, 3, "  licznik znalezisk 3")

print("\n-- C: znalezisko, pudlo, pudlo -> idz --")
rowne(ruch(), "poszedl e", "  jest w C")
tyknij(0.6)
szukanie("bialy dlugi korzen")
ocena("bialy dlugi korzen")
tyknij(1)
rowne(ostatnie(), "szukaj ziol", "  szuka dalej")
szukanie(nil)
tyknij(0.5)
rowne(ostatnie(), "szukaj ziol", "  po pudle (1 znalezisko) szuka jeszcze raz")
szukanie(nil)
tyknij(0.5)
ok(ostatnie() == "e" or ostatnie() == "s", "  po 2 pudlach pod rzad idzie dalej (" .. tostring(ostatnie()) .. ")")
rowne(ostatnie(), "e", "  pierwsze wolne wyjscie wg gry: e (do D)")

print("\n-- D: slepa uliczka -> powrot do C, potem s (inne wyjscie) --")
rowne(ruch(), "poszedl e", "  jest w D")
tyknij(0.6)
szukanie(nil); tyknij(0.5)
szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "w", "  slepa uliczka: wraca w (po stosie)")
rowne(L.licznik.powrotow, 1, "  licznik cofniec 1")
rowne(ruch(), "poszedl w", "  jest z powrotem w C")
tyknij(0.6)
ok(ostatnie() ~= "szukaj ziol", "  C juz przeszukane - NIE szuka drugi raz")
rowne(ostatnie(), "s", "  wybiera niewyprobowane wyjscie s (do G)")

print("\n-- G, potem E (petla), B, F; koniec tam, gdzie nic nie zostalo --")
rowne(ruch(), "poszedl s", "  jest w G")
tyknij(0.6)
szukanie("wlosiasty lisc"); ocena("wlosiasty lisc"); tyknij(1)
szukanie(nil); tyknij(0.5)
szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "w", "  z G idzie w (do E; n prowadzi do C = przeszukane)")
rowne(ruch(), "poszedl w", "  jest w E")
tyknij(0.6)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "n", "  E: e->G przeszukane, n prowadzi w nieznane (to B, ale mapa tego nie wie) - idzie n")
rowne(ruch(), "poszedl n", "  w B (petla zamknieta)")
tyknij(0.6)
ok(ostatnie() ~= "szukaj ziol", "  B przeszukane - nie szuka drugi raz")
ok(L.mapa["E"].krawedzie.n == "B" and L.mapa["B"].krawedzie.s == "E", "  mapa: E.n = B i B.s = E")
rowne(ostatnie(), "n", "  z B zostalo n (do F) - prosto, jak weszlismy")
rowne(ruch(), "poszedl n", "  jest w F")
tyknij(0.6)
szukanie(nil); tyknij(0.5); szukanie(nil)
wyczysc()
tyknij(0.6)
ok(not L.stan.aktywny, "  F slepa i nigdzie nic niezbadanego -> stop (tam, gdzie stoi)")
ok(tekstEkranu():find("przeszukalem wszystko", 1, true) ~= nil, "  komunikat: przeszukalem wszystko")
rowne(L.licznik.lokacji, 7, "  7 lokacji przeszukanych")
rowne(#wyslane, 0, "  po stopie nic nie wysyla")
rowne(ileTimerow(), 0, "  po stopie zadnych timerow")

-- ===========================================================================
print("\n-- trwalosc mapy --")
-- ===========================================================================
local w = L.mapaDb:jeden{ id = "B" }
ok(w ~= nil and w.nazwa == "Rozstaje." and w.znalezisk == 3, "B w bazie: nazwa, 3 znaleziska")
ok(w and w.krawedzie:find("e=C", 1, true) and w.krawedzie:find("w=A", 1, true), "  krawedzie zapisane (e=C, w=A)")
local kopia = L.mapa
L.wczytajMape()
ok(L.mapa["B"] and L.mapa["B"].krawedzie.e == "C" and L.mapa["D"].wyjscia[1] == "zachod", "wczytanie mapy z bazy odtwarza krawedzie i wyjscia")
ok(L.sciezka("A", "G") and table.concat(L.sciezka("A", "G"), " ") == "e e s", "sciezka A -> G po znanych krawedziach: e e s")
ok(L.sciezka("D", "A") and table.concat(L.sciezka("D", "A"), " ") == "w w w", "sciezka D -> A: w w w")
ok(L.sciezka("A", "X") == nil, "sciezka do nieznanej: nil")

-- ===========================================================================
print("\n-- lazik wroc --")
-- ===========================================================================
wejdz("G")
wyczysc()
local szukanPrzed = L.licznik.szukan
ok(L.wroc(), "wroc z G na start (A)")
ok(tekstEkranu():find("3 krokow", 1, true) ~= nil, "  3 kroki (n w w albo w n w - obie rownie krotkie)")
local trasa = table.concat(L.stan.trasa, " ")
ok(trasa == "n w w" or trasa == "w n w", "  trasa: " .. trasa)
tyknij(0.5)
for krok = 1, 3 do
  ok(L.ODWROTNE[ostatnie() or ""] ~= nil, "  krok " .. krok .. ": kierunek " .. tostring(ostatnie()))
  ok(ruch():find("^poszedl"), "  ...ruch udany")
  if krok < 3 then tyknij(0.6) end
end
ok(L.licznik.szukan == szukanPrzed, "  w drodze powrotnej nie szuka (licznik szukan bez zmian: " .. L.licznik.szukan .. ")")
rowne(tu, "A", "  doszedl do A")
wyczysc()
tyknij(0.6)
ok(not L.stan.aktywny, "  na starcie: stop")
ok(tekstEkranu():find("jestem na miejscu", 1, true) ~= nil, "  komunikat: jestem na miejscu")

-- ===========================================================================
print("\n-- start po SKONCZONYM przebiegu = nowy przebieg (zgloszenie 05.10.2026) --")
-- ===========================================================================
-- Log 2026-10-04#07-14-31: po "przeszukalem wszystko" gracz osiem razy pod rzad
-- wpisal "lazik exp start" i osiem razy dostal "wznawiam z: ..." oraz w tej
-- samej sekundzie "stop - przeszukalem wszystko". Skonczony przebieg mial
-- odwiedzone wszystkie lokacje, a wznowienie je zachowywalo.
ok(L.stan.skonczony == true, "po 'przeszukalem wszystko' przebieg jest skonczony ('lazik wroc' tego nie zdejmuje)")
ok(next(L.stan.odwiedzone) ~= nil and L.stan.odwiedzone["A"], "  ...a A jest odwiedzone (dawniej = wznowienie)")
wyczysc()
ok(L.start(), "lazik start na starcie skonczonego przebiegu")
ok(tekstEkranu():find("start z", 1, true) ~= nil and tekstEkranu():find("wznawiam", 1, true) == nil,
   "  'start', nie 'wznawiam'")
ok(tekstEkranu():find("poprzednie przejscie bylo skonczone", 1, true) ~= nil, "  mowi, ze zaczyna od nowa")
ok(L.stan.aktywny and next(L.stan.odwiedzone) == nil, "  nowy przebieg: nic jeszcze nie odwiedzone")
ok(L.stan.skonczony == nil, "  znacznik zdjety")
tyknij(0.5)
rowne(ostatnie(), "szukaj ziol", "  i naprawde rusza: szuka w A od nowa, zamiast stanac")
L.zatrzymaj("koniec testu", true)
ok(L.stan.skonczony == nil, "  zwykly stop NIE oznacza przebiegu jako skonczonego")

-- ===========================================================================
print("\n-- zapomnij + nowy przebieg; odmowa ruchu; watchdog; zajety --")
-- ===========================================================================
L.zapomnij()
ok(L.stan.start == nil and next(L.stan.odwiedzone) == nil, "zapomnij czysci przebieg")
ok(L.mapa["B"] ~= nil, "  ...a mapa zostaje")
-- swiat, w ktorym gra klamie o wyjsciu: H ma w GMCP "polnoc", ale gra odmawia
lokacja("H", "Trakt Krolewski.", { n = false, e = "I" })
swiat["H"].wyjscia = { "polnoc", "wschod" }
lokacja("I", "Trakt Krolewski.", { w = "H", e = "J" })
lokacja("J", "Trakt Krolewski.", { w = "I" })
wejdz("H")
wyczysc()
L.start()
tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "n", "  probuje n")
rowne(ruch(), "odmowa n", "  gra: 'Nie widzisz zadnego wyjscia prowadzacego na polnoc.'")
tyknij(0.5)
ok(L.mapa["H"].zablokowane.n, "  n zablokowane w mapie")
rowne(ostatnie(), "e", "  bierze nastepne: e")
rowne(ruch(), "poszedl e", "  w I")
tyknij(0.6)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "e", "  z I prosto: e (do J)")
-- watchdog: gra milczy po komendzie ruchu (ani GMCP, ani odmowy)
local n1 = #wyslane
tyknij(6.5)
ok(L.mapa["I"].chwilowe.e and not L.mapa["I"].zablokowane.e, "  brak GMCP przez 6 s -> kierunek zablokowany na te sesje (nie w bazie)")
wyczysc(); tyknij(1)
ok(not L.stan.aktywny and L.stan.powod:find("przeszukalem", 1, true) ~= nil, "  nic wiecej do zbadania: stop")
-- zajety: komenda poszla za wczesnie
L.zapomnij()
wejdz("A")
wyczysc(); L.start(); tyknij(0.5)
rowne(ostatnie(), "szukaj ziol", "start: szukaj")
linia("W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.")
local n2 = #wyslane
tyknij(1)
rowne(#wyslane, n2, "  po 'zajety' czeka (nie strzela od razu)")
tyknij(2.5)
rowne(ostatnie(), "szukaj ziol", "  ...i ponawia po 3 s")
rowne(L.licznik.zajetych, 1, "  licznik zajetych 1")
-- brak "Rozgladasz" -> ponawia; po 5 powtorzeniach stop
for i = 1, 6 do tyknij(4.5); tyknij(3.5) end
ok(not L.stan.aktywny, "  gra 6x nie potwierdza szukania -> stop")
ok(L.stan.powod:find("nie potwierdzila", 1, true) ~= nil, "  powod: nie potwierdzila")

-- ===========================================================================
print("\n-- zla nazwa szukania -> stop; lazik szukaj [co] --")
-- ===========================================================================
-- ta sama linia to tez odpowiedz na przeszukanie ciala (lowiectwo, 02.10.2026):
-- gdy przeszukuje lowiectwo, lazik jej nie bierze do siebie
wl.lowiectwo = { stan = { faza = "szukam-trwa" }, zajete = function() return nil end }
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
linia("Nie udalo ci sie znalezc niczego interesujacego.")
ok(L.stan.aktywny, "'Nie udalo ci sie...' w trakcie przeszukania ciala przez lowiectwo - NIE stop")
L.zatrzymaj("koniec", true)
wl.lowiectwo = nil
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
linia("Nie udalo ci sie znalezc niczego interesujacego.")
ok(not L.stan.aktywny and L.stan.powod:find("gra nie zna", 1, true) ~= nil, "'Nie udalo ci sie znalezc niczego interesujacego' -> stop (zla nazwa)")
L.komenda("szukaj paprotki")
rowne(L.ust.komenda, "szukaj paprotki", "lazik szukaj paprotki -> 'szukaj paprotki'")
L.komenda("szukaj szukaj jemioly")
rowne(L.ust.komenda, "szukaj jemioly", "lazik szukaj szukaj jemioly -> bez podwojnego 'szukaj'")
L.komenda("szukaj ziol")
rowne(L.ust.komenda, "szukaj ziol", "z powrotem 'szukaj ziol'")
ok(L.mapaDb ~= nil, "baza mapy istnieje")

-- "Nie znajdujesz tego co chciales, lecz udaje ci sie znalezc X." = znalezisko
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
linia("Nie znajdujesz tego co chciales, lecz udaje ci sie znalezc jasnoszary rozgaleziony korzen.")
rowne(L.stan.szukanie.znaleziska, 1, "'Nie znajdujesz tego co chciales, lecz...' liczy sie jako znalezisko")
-- kwiat paproci: dodatkowa linia, to samo znalezisko
tyknij(0.2)
linia("Po dokladnym przygladnieciu sie dlugiej lisciastej roslinie ktora znalazles zauwazasz cos dziwnego - czerwonozloty pozwijany kwiat, o ktorym mowa glownie w legendach.")
rowne(L.stan.szukanie.znaleziska, 1, "kwiat paproci NIE jest drugim znaleziskiem")
rowne(L.licznik.kwiatow, 1, "  ...ale jest liczony osobno")
L.stop()
ok(not L.stan.aktywny, "lazik stop")

-- ===========================================================================
print("\n-- WALKA = PAUZA, nie stop; po 'Zabiles' wraca do szukania (27.09.2026) --")
-- ===========================================================================
-- Zgloszenie uzytkownika: "jak szukanie ziol przerwie walka, lazik sam nie
-- wraca do szukania i chodzenia". Linie doslownie z logu 21.09.2026 (bagna
-- w Srodziemiu: osmiornica atakuje w trakcie "szukaj jemioly").
linia("Za toba przybywa Gorzom.")   -- najemnik uczy sie imienia (potrzebne nizej)
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
rowne(ostatnie(), "szukaj ziol", "  szuka w A")
linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
linia("Wielka oslizgla osmiornica atakuje cie!")
ok(L.stan.aktywny, "'atakuje cie!' NIE zatrzymuje lazika (pauza, nie stop)")
rowne(L.stan.faza, "walka", "  faza: walka")
ok(tekstEkranu():find("WALKA", 1, true) ~= nil, "  mowi, ze czeka na koniec walki")
local nw = #wyslane
tyknij(60)
rowne(#wyslane, nw, "  w trakcie walki NIC nie wysyla (60 s)")
linia("Zabiles wielka oslizgla osmiornice.")
rowne(#wyslane, nw, "  zaraz po trupie jeszcze nic (lup zbiera trigger profilu)")
tyknij(L.PO_WALCE_S + 0.5)
rowne(ostatnie(), "szukaj ziol", "  po 'Zabiles' i ciszy wraca do szukania")
ok(tekstEkranu():find("koniec walki", 1, true) ~= nil, "  komunikat: koniec walki")
L.stop()

-- znalezisko W TRAKCIE walki: gra konczy szukanie zaczete przed nia
-- (log 21.09.2026 - korzen aralii przyszedl w srodku walki z osmiornica)
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
linia("Wielka oslizgla osmiornica atakuje cie!")
local znal0 = L.licznik.znalezisk
linia("Nie znajdujesz tego co chciales, lecz udaje ci sie znalezc brazowoszary wloknisty korzen.")
rowne(L.stan.szukanie.znaleziska, 1, "znalezisko w trakcie walki jest policzone")
rowne(L.licznik.znalezisk, znal0 + 1, "  ...takze w licznikach przebiegu")
rowne(L.stan.faza, "walka", "  ...ale maszyna nadal stoi")
L.stop()

-- najemnik dobil moba: "Gorzom zabil X." tez konczy walke
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
linia("Zawistny krepy ork przebija sie przez twoja obrone!")
ok(L.stan.aktywny and L.stan.faza == "walka", "'przebija sie przez twoja obrone!' -> pauza")
linia("Gorzom zabil zawistnego krepego orka.")
tyknij(L.PO_WALCE_S + 0.5)
rowne(ostatnie(), "szukaj ziol", "  'Gorzom zabil ...' wraca do szukania")
L.stop()

-- nastepny przeciwnik odklada powrot; "Uspokajasz sie." konczy walke na pewno
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
linia("Wielki niebiezpieczny wilk atakuje cie!")
linia("Zabiles wielkiego niebiezpiecznego wilka.")
tyknij(2)
linia("Koncentrujesz sie na walce z drugim wilkiem.")
local nw2 = #wyslane
tyknij(5)
rowne(L.stan.faza, "walka", "nastepny przeciwnik ('Koncentrujesz sie na walce') odklada powrot")
rowne(#wyslane, nw2, "  ...i nadal nic nie wysyla")
linia("Uspokajasz sie.")
tyknij(L.PO_WALCE_S + 0.5)
rowne(ostatnie(), "szukaj ziol", "  'Uspokajasz sie.' konczy walke")
L.stop()

-- walka zaczeta W TRAKCIE ruchu: ruch sie konczy (krawedz!), pauza na bramce
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "e", "  lazik wyslal e")
linia("Wielki niebiezpieczny wilk atakuje cie!")
rowne(L.stan.faza, "ruch", "walka w trakcie ruchu: faza nadal ruch (ruch ma sie dokonczyc)")
ruch(); tyknij(1)
rowne(L.mapa["A"].krawedzie.e, "B", "  krawedz A.e = B zapisana")
rowne(L.stan.faza, "walka", "  ...a pauza zaczyna sie na bramce przed 'szukaj'")
linia("Zabiles wielkiego niebiezpiecznego wilka.")
tyknij(L.PO_WALCE_S + 0.5)
rowne(ostatnie(), "szukaj ziol", "  po walce szuka w B")
L.stop()

-- PANIKA: gra SAMA wyrzuca z lokacji ("Wpadasz w panike!" -> nowa lokacja ->
-- "Udalo ci sie gdzies uciec!"; 8 x w logach, zawsze tak samo)
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
linia("Wpadasz w panike!")
rowne(L.stan.faza, "ruch", "panika: lazik oczekuje ruchu bez komendy")
wejdz("F")   -- gra wyrzucila nas gdzie indziej
tyknij(1)
ok(L.stan.aktywny, "  ...po wyladowaniu NIE staje ('ruszyles sam')")
rowne(L.stan.faza, "walka", "  ...i nadal czeka na koniec walki")
linia("Uciekles wielkiemu niebiezpiecznemu wilkowi.")
tyknij(L.PO_WALCE_S + 0.5)
rowne(ostatnie(), "szukaj ziol", "  'Uciekles ...' -> szuka w nowej lokacji")
L.stop()

-- walka bez konca: stop po L.WALKA_MAX_S (a nie ciche zawieszenie)
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
linia("Wielki niebiezpieczny wilk atakuje cie!")
tyknij(L.WALKA_MAX_S + 1)
ok(not L.stan.aktywny and L.stan.powod:find("walka trwa", 1, true) ~= nil, "walka dluzsza niz " .. L.WALKA_MAX_S .. " s -> stop")

-- SMIERC NAJEMNIKA -> stop (zabojca ma trzy slowa, wiec wzorzec "zabil X" go nie lapie)
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
linia("Wielki niebiezpieczny wilk atakuje cie!")
linia("Tytaniczny ogromny troll zabil Gorzoma.")
ok(not L.stan.aktywny and L.stan.powod:find("ZGINAL", 1, true) ~= nil, "smierc najemnika -> STOP (nie powrot do szukania)")

-- dawne zachowanie na zyczenie: lazik po-walce wyl
L.komenda("po-walce wyl")
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
linia("Wielki niebiezpieczny wilk atakuje cie!")
ok(not L.stan.aktywny and L.stan.powod:find("WALKA", 1, true) ~= nil, "'lazik po-walce wyl' -> walka znowu zatrzymuje")
L.komenda("po-walce wl")
ok(L.ust.powalce == true, "  'lazik po-walce wl' wraca do pauzy")

-- ===========================================================================
print("\n-- stop: reczny ruch, malo zdrowia; pauza: zmeczenie, najemnik --")
-- ===========================================================================
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
ruch(); tyknij(0.6)
rowne(ostatnie(), "szukaj ziol", "  szuka w B")
wejdz("F")   -- gracz poszedl sam (w trakcie szukania)
tyknij(1)    -- decyzja "woda czy reczny ruch" pada po Glance
ok(not L.stan.aktywny and L.stan.powod:find("ruszyles sam", 1, true) ~= nil, "nowa lokacja bez mojej komendy -> stop (ruszyles sam)")
-- wznowienie z miejsca zatrzymania: ten sam przebieg (A przeszukane, start A)
wyczysc()
L.start()
ok(L.stan.aktywny and L.stan.start.id == "A" and L.stan.odwiedzone["A"], "  'lazik start' wznawia (start nadal A, A przeszukane)")
ok(tekstEkranu():find("wznawiam", 1, true) ~= nil, "  komunikat: wznawiam")
L.stop()
-- z obcego miejsca = nowy przebieg
wejdz("D"); wyczysc(); L.start()
ok(L.stan.start.id == "D" and next(L.stan.odwiedzone) == nil, "  start z obcego miejsca = nowy przebieg (start D)")
L.stop()
-- Lokacja odwiedzona, ale w INNYM obszarze niz start starego przebiegu - przy
-- zamku na obszar to nowy przebieg. Log 2026-10-05#17-48-17: wznowienie ze
-- starym startem (Moria, Miasto01) dawalo "tu nie ma czego szukac (inny
-- obszar: Moria, Kopalnia01)" i lazik nie ruszal wcale.
L.komenda("obszar wl")
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
ok(L.stan.odwiedzone["A"], "  A przeszukane w przebiegu ze startem w obszarze Las")
L.stop()
swiat["A"].opcje.obszar = "Gory"   -- ta sama lokacja, w GMCP juz inny obszar
wejdz("A"); wyczysc(); L.start()
ok(L.stan.aktywny and L.stan.start.obszar == "Gory" and next(L.stan.odwiedzone) == nil,
   "  odwiedzona lokacja z innego obszaru -> nowy przebieg (obszar startu: Gory)")
ok(tekstEkranu():find("inny obszar", 1, true) == nil, "  bez odmowy 'tu nie ma czego szukac (inny obszar)'")
L.stop()
swiat["A"].opcje.obszar = nil
L.komenda("obszar wyl")
-- malo zdrowia
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
witalne(3, 9)
ok(not L.stan.aktywny and L.stan.powod:find("malo zdrowia", 1, true) ~= nil, "Hp 3/13 -> stop (malo zdrowia)")
-- zmeczenie: pauza przed kolejnym krokiem, wznowienie gdy odpoczety
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
witalne(13, 3)
ok(L.stan.zmeczony, "Fatigue 3 -> zmeczony")
szukanie(nil); tyknij(0.5)
local n3 = #wyslane
ok(ostatnie() ~= "szukaj ziol" or #wyslane == n3, "  przed kolejnym szukaniem: pauza")
rowne(L.stan.faza, "pauza", "  faza: pauza")
ok(tekstEkranu():find("zmeczenie 3/9", 1, true) ~= nil, "  komunikat o zmeczeniu")
tyknij(20)
rowne(#wyslane, n3, "  po 20 s nadal zmeczony - nic nie wysyla")
witalne(13, 8)
ok(not L.stan.zmeczony, "  Fatigue 8 -> odpoczety")
tyknij(20)
rowne(ostatnie(), "szukaj ziol", "  ...i szuka dalej")
L.stop()
-- zgubiony najemnik: po przybyciu czeka na "wbiega"
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "e", "  idzie e")
ruch()
linia("Gdzies po drodze zagubiles Gorzoma.")
local n4 = #wyslane
tyknij(3)
rowne(#wyslane, n4, "  zgubiony Gorzom: 3 s bez szukania")
ok(tekstEkranu():find("zgubiony Gorzom", 1, true) ~= nil, "  komunikat: zgubiony Gorzom - czekam")
linia("Gorzom wbiega lekko zdyszany.")
tyknij(1.2)
rowne(ostatnie(), "szukaj ziol", "  po 'wbiega lekko zdyszany' szuka")
L.stop()

-- ===========================================================================
print("\n-- teren: miasto/usluga -> poza (wraca), nazwane i drzwi pomijane --")
-- ===========================================================================
lokacja("T1", "Na trakcie przez las.", { e = "T2", s = "T3" }, { rodzaj = 12 })
lokacja("T2", "Wioska Aer-morkir.", { w = "T1", e = "T4" }, { rodzaj = 14 })
lokacja("T4", "Na ulicy.", { w = "T2" }, { rodzaj = 13 })
lokacja("T3", "Sklep z ekwipunkiem.", { n = "T1" }, { rodzaj = 0, usluga = 3, nazwane = { "wyjscie" } })
L.zapomnij(); wejdz("T1"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "e", "z T1 idzie e (do wioski)")
ruch(); wyczysc(); tyknij(0.6)
ok(tekstEkranu():find("to nie teren", 1, true) ~= nil and tekstEkranu():find("nazwa: wiosk", 1, true) ~= nil, "  wioska (rodzaj 14 + 'Wioska Aer-morkir.') -> 'to nie teren' po nazwie ...")
ok(ostatnie() ~= "szukaj ziol", "  ...nie szuka tam")
rowne(ostatnie(), "w", "  ...i od razu wraca w")
ok(L.mapa["T2"].poza ~= "", "  T2 oznaczone jako poza")
ruch(); tyknij(0.6)
rowne(ostatnie(), "s", "  z T1 probuje s (sklep)")
ruch(); wyczysc(); tyknij(0.6)
ok(tekstEkranu():find("usluga", 1, true) ~= nil, "  sklep (usluga 3) -> poza")
rowne(ostatnie(), "n", "  wraca n")
ruch(); wyczysc(); tyknij(0.6)
ok(not L.stan.aktywny, "  nic wiecej -> stop")
rowne(L.licznik.poza, 2, "  licznik poza 2")
-- nazwane wyjscia i zamkniete drzwi nie sa kandydatami
lokacja("U1", "Przed brama.", { n = "U2", e = "U3" }, { nazwane = { "brama", "schody" }, drzwi = { { "polnoc", 0 } } })
lokacja("U2", "Za brama.", { s = "U1" })
lokacja("U3", "Gdzies w lesie.", { w = "U1" })
L.zapomnij(); wejdz("U1"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "e", "wyjscia 'brama', 'schody' i zamknieta polnoc pominiete: idzie e")
L.stop()
-- teren wyl: wchodzi wszedzie
L.komenda("teren wyl")
ok(L.ust.teren == false, "lazik teren wyl")
L.zapomnij(); wejdz("T1"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
ruch(); tyknij(0.6)
rowne(ostatnie(), "szukaj ziol", "  z 'teren wyl' szuka w wiosce")
L.stop()
L.komenda("teren wl")
-- bez rodzaju z GMCP: nazwa decyduje
lokacja("N1", "Gdzies w lesie.", { e = "N2" }, { bezRodzaju = true })
lokacja("N2", "W korytarzu.", { w = "N1" }, { bezRodzaju = true })
L.zapomnij(); wejdz("N1"); wyczysc(); L.start(); tyknij(0.5)
rowne(ostatnie(), "szukaj ziol", "bez rodzaju: 'Gdzies w lesie.' to teren")
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
ruch(); wyczysc(); tyknij(0.6)
ok(tekstEkranu():find("nazwa: korytarz", 1, true) ~= nil, "  bez rodzaju: 'W korytarzu.' to nie teren (po nazwie)")
L.stop()
-- obszar: inny obszar -> poza
L.komenda("obszar wl")
lokacja("O1", "Gdzies w lesie.", { e = "O2" }, { obszar = "Las" })
lokacja("O2", "Gdzies w lesie.", { w = "O1" }, { obszar = "Stepy" })
L.zapomnij(); wejdz("O1"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
ruch(); wyczysc(); tyknij(0.6)
ok(tekstEkranu():find("inny obszar: Stepy", 1, true) ~= nil, "obszar wl: 'Stepy' poza obszarem startu 'Las'")
L.stop()
L.komenda("obszar wyl")

-- ===========================================================================
print("\n-- progi, zasieg, odstep, pomin, start [kierunek] --")
-- ===========================================================================
L.komenda("progi 1 1")
rowne(L.ust.znaleziska, 1, "lazik progi 1 1: znaleziska 1")
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
szukanie("wlosiasty lisc"); ocena("wlosiasty lisc"); tyknij(1)
rowne(ostatnie(), "e", "  po 1 znalezisku idzie (prog 1)")
L.stop()
L.komenda("progi 3 2")
-- zasieg 1: z B nie idzie dalej, tylko wraca
L.komenda("zasieg 1")
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
ruch(); tyknij(0.6)
szukanie(nil); tyknij(0.5); szukanie(nil); wyczysc(); tyknij(0.6)
ok(not L.stan.aktywny and tekstEkranu():find("przeszukalem wszystko", 1, true) ~= nil,
   "zasieg 1: z B (1 krok od startu) nie idzie dalej - koniec")
L.stop()
L.komenda("zasieg 0")
-- odstep: lokacja przeszukana chwile temu jest pomijana w NOWYM przebiegu
L.komenda("odstep 30")
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
ok(ostatnie() ~= "szukaj ziol", "odstep 30 min: A przeszukane przed chwila - pomija")
ok(tekstEkranu():find("min temu - pomijam", 1, true) ~= nil, "  komunikat: pomijam")
L.stop()
L.komenda("odstep 0")
-- pomin
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
L.komenda("pomin")
ok(L.stan.faza == "szukanie", "pomin w trakcie szukania: czeka na wynik")
linia("Szukasz wszedzie, ale nie znajdujesz zadnych ziol.")
tyknij(0.5)
rowne(ostatnie(), "e", "  ...po wyniku idzie dalej (bez 2. szukania)")
L.stop()
-- start [kierunek]: pierwszy ruch w podanym kierunku
L.zapomnij(); wejdz("B"); wyczysc()
ok(L.start("s"), "lazik start s")
tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "s", "  po przeszukaniu B idzie NAJPIERW s (podany kierunek)")
L.stop()
wyczysc()
ok(L.start("x") == false and tekstEkranu():find("nie znam kierunku", 1, true) ~= nil, "lazik start x -> nie znam kierunku")

-- ===========================================================================
print("\n-- paprotka w oknie kwiatu (kalendarz) --")
-- ===========================================================================
wl.kalendarz = { oknoTeraz = function() return { od = 1, ["do"] = 2, noc = 1 } end }
rowne(L.komendaSzukania(), "szukaj paprotki", "okno kwiatu paproci -> 'szukaj paprotki'")
wl.kalendarz.oknoTeraz = function() return nil end
rowne(L.komendaSzukania(), "szukaj ziol", "poza oknem -> 'szukaj ziol'")
L.komenda("paprotka wyl")
wl.kalendarz.oknoTeraz = function() return { od = 1, ["do"] = 2 } end
rowne(L.komendaSzukania(), "szukaj ziol", "paprotka wyl -> zawsze 'szukaj ziol'")
L.komenda("paprotka wl")
wl.kalendarz = nil

-- ===========================================================================
print("\n-- z przegladu: odstep -> odwiedzone; drzwi bez ping-ponga; watchdog + spozniony Room.Info --")
-- ===========================================================================
-- odstep: pominieta lokacja liczy sie jako odwiedzona (inaczej sasiedzi prowadza do niej w kolko)
L.komenda("odstep 30")
L.zapomnij(); wejdz("B"); wyczysc(); L.start(); tyknij(0.5)
ok(L.stan.odwiedzone["B"] == true and not L.stan.aktywny or L.stan.odwiedzone["B"] == true,
   "odstep: pominieta lokacja trafia do odwiedzonych")
L.stop()
L.komenda("odstep 0")
-- zamkniete drzwi: dwie lokacje, kazda z zamknietymi drzwiami na n - bez ping-ponga
lokacja("P", "Przed brama.", { n = "PN", e = "Q" }, { drzwi = { { "polnoc", 0 } } })
lokacja("Q", "Za brama.", { w = "P", n = "QN" }, { drzwi = { { "polnoc", 0 } } })
lokacja("PN", "Za brama.", { s = "P" })
lokacja("QN", "Za brama.", { s = "Q" })
L.zapomnij(); wejdz("P"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "e", "drzwi: z P tylko e (n = zamkniete drzwi)")
ok(L.mapa["P"].drzwi.n == true, "  mapa pamieta zamkniete drzwi P.n")
ruch(); tyknij(0.6)
szukanie(nil); tyknij(0.5); szukanie(nil); wyczysc(); tyknij(0.6)
ok(not L.stan.aktywny, "  Q: n zamkniete, w przeszukane, P nie ma niezbadanych (drzwi) -> stop, bez ping-ponga")
rowne(L.licznik.powrotow, 0, "  zero cofniec")
-- watchdog + spozniony Room.Info: to nasz ruch, nie reczny
lokacja("W1", "Gdzies w lesie.", { e = "W2" })
lokacja("W2", "Gdzies w lesie.", { w = "W1", e = "W3" })
lokacja("W3", "Gdzies w lesie.", { w = "W2" })
L.zapomnij(); wejdz("W1"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "e", "watchdog: wyslano e")
tyknij(6.5)
ok(L.mapa["W1"].chwilowe.e, "  po 6 s bez GMCP: e chwilowo zablokowane")
ok(not L.stan.aktywny or L.stan.faza ~= "ruch", "  ...i lazik poszedl dalej (tu: nic wiecej -> stop)")
local aktywnyPrzed = L.stan.aktywny
wejdz("W2")   -- spozniony Room.Info z idprev = W1
ok(L.mapa["W1"].krawedzie.e == "W2", "  spozniony Room.Info: krawedz W1.e = W2 zapisana")
ok(not L.mapa["W1"].chwilowe.e, "  ...blokada zdjeta")
if aktywnyPrzed then
  ok(L.stan.aktywny and L.stan.faza == "przybycie", "  ...i to NIE jest 'ruszyles sam' - normalne przybycie")
  L.stop()
end
-- brama zamknieta = chwilowe, 'Nie widzisz zadnego wyjscia' = trwale
lokacja("G1", "Przed brama.", { n = "G2", e = "G3" })
lokacja("G2", "Za brama.", { s = "G1" })
lokacja("G3", "Trakt.", { w = "G1" })
swiat["G1"].sasiedzi.n = false
L.zapomnij(); wejdz("G1"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "n", "brama: probuje n")
linia("Brama prowadzaca na polnoc jest zamknieta.")
tyknij(0.5)
ok(L.mapa["G1"].chwilowe.n and not L.mapa["G1"].zablokowane.n, "  'Brama ... zamknieta' blokuje tylko na sesje")
rowne(ostatnie(), "e", "  ...i bierze e")
ruch(); tyknij(0.6)
szukanie(nil); tyknij(0.5); szukanie(nil); wyczysc(); tyknij(0.6)
ok(not L.stan.aktywny, "  G3 slepa, G1.n chwilowo zablokowane - nic do zbadania -> stop")
local w1 = L.mapaDb:jeden{ id = "G1" }
ok(w1 and not tostring(w1.zablokowane):find("n", 1, true), "  w bazie G1 bez 'n' w zablokowanych")
-- siedzenie
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
linia("Nie mozesz wyjsc siedzac!")
ok(not L.stan.aktywny and L.stan.powod:find("siedzisz", 1, true) ~= nil, "'Nie mozesz wyjsc siedzac!' -> stop (wstan)")

-- ===========================================================================
print("\n-- z przegladu: woda to teren; wroc/pomin w drodze; atak na najemnika; ruch w locie po stopie --")
-- ===========================================================================
lokacja("Z1", "Lesne zrodelko.", { e = "Z2" }, { usluga = 6 })
lokacja("Z2", "Gdzies w lesie.", { w = "Z1" })
L.zapomnij(); wejdz("Z1"); wyczysc()
ok(L.start(), "start przy zrodelku (usluga 6 = woda)")
tyknij(0.5)
rowne(ostatnie(), "szukaj ziol", "  usluga 6 (woda) to teren - szuka")
L.stop()
-- wroc w drodze: konczy krok, potem wraca
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "e", "wroc w drodze: lazik wyslal e")
local n5 = #wyslane
L.komenda("wroc")
rowne(#wyslane, n5, "  'lazik wroc' w fazie ruch NIE wysyla drugiej komendy")
ruch(); tyknij(1.0)
rowne(ostatnie(), "w", "  po przybyciu do B: wraca w (na start A)")
ruch(); wyczysc(); tyknij(0.6)
ok(not L.stan.aktywny and tekstEkranu():find("jestem na miejscu", 1, true) ~= nil, "  ...i staje na starcie")
-- pomin w drodze: nastepna lokacja pominieta
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
L.komenda("pomin")
ruch(); tyknij(0.6)
ok(ostatnie() ~= "szukaj ziol" and L.stan.odwiedzone["B"], "pomin w drodze: B pominiete bez szukania")
L.stop()
-- atak na najemnika: pauza tylko dla NASZEGO najemnika
linia("Za toba przybywa Gorzom.")   -- najemnik uczy sie imienia
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
linia("Wielki niebiezpieczny wilk atakuje Brumbaxa.")
ok(L.stan.aktywny and L.stan.faza ~= "walka", "'atakuje Brumbaxa' (obcy) nic nie robi")
linia("Wielki niebiezpieczny wilk atakuje Gorzoma.")
ok(L.stan.aktywny and L.stan.faza == "walka" and L.stan.walkaStan ~= nil,
   "'atakuje Gorzoma' (nasz najemnik) -> pauza na walke")
L.stop()
-- ruch w locie po stopie: przybycie zapisuje krawedz i miejsce zatrzymania -> wznowienie
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "e", "ruch w locie: wyslano e")
L.stop()
ruch()   -- gra: doszlismy do B juz po stopie
ok(L.stan.zatrzymanyW == "B" and L.mapa["A"].krawedzie.e == "B", "  po stopie przybycie do B: zatrzymanyW = B, krawedz A.e = B")
wyczysc(); L.start()
ok(L.stan.aktywny and L.stan.start.id == "A" and tekstEkranu():find("wznawiam", 1, true) ~= nil, "  'lazik start' w B wznawia przebieg ze startu A")
L.stop()
-- ruch w locie NIE pasuje do przybycia (teleport gdzie indziej, idprev inne) -> bez falszywej krawedzi
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
L.stop()
L.mapa["A"].krawedzie.e = nil
tu = "G"; wejdz("D")   -- Room.Info z idprev = G
ok(L.mapa["A"].krawedzie.e == nil, "  przybycie z innym idprev nie zapisuje krawedzi A.e")
-- najemnik: timeout 30 s na sztucznym zegarze
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
ruch()
linia("Gdzies po drodze zagubiles Gorzoma.")
tyknij(31)
ok(tekstEkranu():find("nie dobiegl w 30 s", 1, true) ~= nil, "zgubiony najemnik nie dobiegl w 30 s -> ide dalej")
rowne(ostatnie(), "szukaj ziol", "  ...i szuka")
L.stop()

-- ===========================================================================
print("\n-- WODA: spadniecie do wody -> wyjscie nazwane 'brzeg' (27.09.2026) --")
-- ===========================================================================
-- Zgloszenie uzytkownika: "zdarza sie ze postac spada z lokacji w ktorej jest
-- do wody, wtedy wyjsciem jest 'brzeg' i chce aby lazik sam wychodzil na brzeg
-- i kontynuowal szukanie ziol". Woda = rodzaj 1 (ROOM_IN_WATER w mapper.lua
-- paczki), z wody GMCP daje JEDNO wyjscie i to nazwane.
lokacja("B1", "Gdzies na bagnach.", { e = "B2" }, { rodzaj = 11 })
lokacja("B2", "Cuchnace bagno.", { w = "B1" }, { rodzaj = 11 })
lokacja("WODA", "W wodzie.", {}, { rodzaj = 1, nazwane = { "brzeg" } })
L.zapomnij(); wejdz("B1"); wyczysc(); L.start(); tyknij(0.5)
rowne(ostatnie(), "szukaj ziol", "  szuka na bagnach (rodzaj 11)")
linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
wejdz("WODA")   -- ziemia usunela sie pod nogami: gra przenosi do wody
tyknij(1)
rowne(ostatnie(), "brzeg", "spadniecie do wody -> wychodzi wyjsciem nazwanym 'brzeg'")
ok(L.stan.aktywny, "  ...i nie staje (to nie 'ruszyles sam')")
ok(L.stan.odwiedzone["WODA"], "  woda oznaczona jako zrobiona (DFS tu nie wroci)")
wejdz("B2"); tyknij(1)
rowne(ostatnie(), "szukaj ziol", "  na brzegu szuka dalej")
rowne(L.mapa["WODA"].krawedzie["brzeg"], "B2", "  krawedz 'brzeg' -> B2 w mapie")
L.stop()
-- ===========================================================================
-- TAK TO WYGLADA W GRZE (log 2026-09-27#09-59-24, trzy wpadniecia): GMCP
-- o wodzie NIE MOWI NIC - id lokacji sie nie zmienia, rodzaj zostaje 11,
-- "brzeg" nie pojawia sie w wyjsciach. Jedyny slad to TEKST. Linie przepisane
-- doslownie z logu.
L.zapomnij(); wejdz("B1"); wyczysc(); L.start(); tyknij(0.5)
rowne(ostatnie(), "szukaj ziol", "  szuka na bagnach")
linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
linia("Muliste podloze pod twoimi stopami obsuwa sie, wciagajac cie do padolu z metna, czarna woda!")
rowne(L.stan.faza, "woda", "wpadniecie do wody (sam TEKST, GMCP bez zmian) -> faza woda")
ok(L.stan.aktywny, "  ...lazik nie staje")
tyknij(L.WODA_PIERWSZA_S + 0.05)
rowne(ostatnie(), "brzeg", "  ...i wysyla 'brzeg'")
-- gra konczy szukanie zaczete przed wpadnieciem (tak bylo w logu: dziurawiec)
linia("Znajdujesz zlocistozolty nakrapiany kwiatek.")
rowne(L.stan.szukanie.znaleziska, 1, "  znalezisko z wody jest policzone")
rowne(L.stan.faza, "woda", "  ...ale maszyna nadal stoi w wodzie")
-- toniemy: kolejne linie nie mnoza komend, ponowienie idzie z timera
local nwoda = #wyslane
linia("Utrzymujesz sie na powierzchni wody.")
linia("Nie udaje ci sie utrzymac na powierzchni i zanurzasz sie pod wode.")
linia("Jestes pod woda.")
linia("Dlawisz sie woda, a twoje pluca nie maja czym oddychac.")
rowne(#wyslane, nwoda, "  kolejne linie z wody NIE wysylaja 'brzeg' od razu")
tyknij(L.WODA_PONOW_S + 0.1)
rowne(ostatnie(), "brzeg", "  ...ponawia po " .. L.WODA_PONOW_S .. " s")
linia("Przeplywasz na brzeg.")
ok(L.stan.woda == nil, "'Przeplywasz na brzeg.' konczy stan wody")
tyknij(L.PO_WODZIE_S + 0.5)
rowne(ostatnie(), "szukaj ziol", "  ...i lazik szuka dalej w tej lokacji")
L.stop()
-- Tak wyszlo w grze 27.09 (log 13-12-10, trzy razy tak samo): wpadamy W TRAKCIE
-- szukania, wiec dwa pierwsze "brzeg" gra odbija ("W tej chwili wykonujesz inna
-- czynnosc"), a przechodzi dopiero to po wyniku szukania. Odbita proba NIE liczy
-- sie do limitu - inaczej dluga czynnosc zjadlaby caly budzet i lazik stanalby
-- w wodzie.
L.zapomnij(); wejdz("B1"); wyczysc(); L.start(); tyknij(0.5)
linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
linia("Muliste podloze pod twoimi stopami obsuwa sie, wciagajac cie do padolu z metna, czarna woda!")
tyknij(L.WODA_PIERWSZA_S + 0.05)
rowne(ostatnie(), "brzeg", "  wyslano 'brzeg'")
rowne(L.stan.woda.prob, 1, "  ...to pierwsza proba")
linia("W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.")
rowne(L.stan.woda.prob, 0, "odbite 'brzeg' (gra w czynnosci czasowej) NIE liczy sie do limitu")
rowne(L.stan.woda.odbitych, 1, "  ...ale jest policzone osobno")
tyknij(L.WODA_ZAJETY_S + 0.05)
rowne(ostatnie(), "brzeg", "  ...i ponawia szybciej (" .. L.WODA_ZAJETY_S .. " s)")
linia("Znajdujesz nerwiasty lancetowaty lisc.")   -- szukanie sie skonczylo, jak w logu
linia("Przeplywasz na brzeg.")
tyknij(L.PO_WODZIE_S + 0.5)
rowne(ostatnie(), "szukaj ziol", "  po wyjsciu szuka dalej w tej lokacji")
L.stop()
-- GMCP dogania tekst PO wyjsciu z wody (jesli woda jest osobna lokacja, Room.Info
-- o powrocie przychodzi po "Przeplywasz na brzeg.") - to nie jest reczny ruch
L.zapomnij(); wejdz("B1"); wyczysc(); L.start(); tyknij(0.5)
linia("Muliste podloze pod twoimi stopami obsuwa sie, wciagajac cie do padolu z metna, czarna woda!")
tyknij(0.3)
linia("Przeplywasz na brzeg.")
wejdz("B2")   -- spoznione GMCP: gra dopiero teraz mowi, gdzie jestesmy
tyknij(3)
ok(L.stan.aktywny, "spoznione GMCP po wyjsciu z wody NIE jest 'ruszyles sam'")
rowne(ostatnie(), "szukaj ziol", "  ...lazik szuka w nowej lokacji")
L.stop()
-- cisza w wodzie (linia o wyjsciu umknela) - nie sypiemy komendami w prozne
L.zapomnij(); wejdz("B1"); wyczysc(); L.start(); tyknij(0.5)
linia("Muliste podloze pod twoimi stopami obsuwa sie, wciagajac cie do padolu z metna, czarna woda!")
tyknij(L.WODA_CISZA_S + L.WODA_PONOW_S + 0.2)
ok(L.stan.woda == nil, "cisza w wodzie " .. L.WODA_CISZA_S .. " s -> koniec stanu wody")
tyknij(L.PO_WODZIE_S + 0.5)
rowne(ostatnie(), "szukaj ziol", "  ...i powrot do roboty, nie kolejne 'brzeg'")
L.stop()
-- 'brzeg' nie pomaga: po L.WODA_PROB probach stop
L.zapomnij(); wejdz("B1"); wyczysc(); L.start(); tyknij(0.5)
linia("Muliste podloze pod twoimi stopami obsuwa sie, wciagajac cie do padolu z metna, czarna woda!")
for i = 1, L.WODA_PROB + 2 do
  linia("Jestes pod woda.")            -- linia co ture: cisza nigdy nie zapada
  tyknij(L.WODA_PONOW_S - 0.5)
  linia("Dlawisz sie woda, a twoje pluca nie maja czym oddychac.")
  tyknij(0.6)
  if not L.stan.aktywny then break end
end
ok(not L.stan.aktywny and L.stan.powod:find("nie moge wyjsc z wody", 1, true) ~= nil,
   "'brzeg' nie pomaga -> stop po " .. L.WODA_PROB .. " probach")

-- zapas 2: gra nazwala wyjscie inaczej, ale z rdzeniem ("na brzeg")
lokacja("WODA3", "W wodzie.", {}, { rodzaj = 1, nazwane = { "na brzeg" } })
L.zapomnij(); wejdz("B1"); wyczysc(); L.start(); tyknij(0.5)
wejdz("WODA3"); tyknij(1)
rowne(ostatnie(), "na brzeg", "wyjscie 'na brzeg' (rdzen w nazwie) tez dziala")
L.stop()
-- zapas 3: woda wg GMCP (rodzaj 1) i DOKLADNIE jedno wyjscie nazwane - bierzemy je
lokacja("WODA4", "W topieli.", {}, { rodzaj = 1, nazwane = { "lad" } })
L.zapomnij(); wejdz("B1"); wyczysc(); L.start(); tyknij(0.5)
wejdz("WODA4"); tyknij(1)
rowne(ostatnie(), "lad", "woda (rodzaj 1) z jednym wyjsciem nazwanym: bierzemy je, jakkolwiek sie zwie")
L.stop()
-- ale poza woda jedno wyjscie nazwane niczego nie uruchamia (sklep ma 'wyjscie')
L.zapomnij(); wejdz("T3"); wyczysc()   -- T3 = sklep, rodzaj 0, nazwane { "wyjscie" }
L.stan.aktywny = true; L.stan.ratunkow = nil
ok(L.wyjscieZWody() == nil, "sklep z wyjsciem nazwanym to NIE woda")
L.stop()
-- 'lazik start' stojac w wodzie: nie odmawia ("przejdz w teren" z wody sie nie da)
L.zapomnij(); wejdz("WODA"); wyczysc()
ok(L.start() == true, "'lazik start' w wodzie nie odmawia (mimo 'nie teren')")
tyknij(1)
rowne(ostatnie(), "brzeg", "  ...tylko wychodzi na brzeg")
L.stop()
-- wybor wyjscia stojac w wodzie (np. po 'lazik pomin') tez wychodzi na brzeg
wejdz("WODA"); L.stan.aktywny = true; L.stan.ratunkow = nil; wyczysc()
L.wybierz()
rowne(ostatnie(), "brzeg", "L.wybierz w wodzie: 'brzeg', nie kierunek")
L.stop()
-- woda za woda: po L.MAX_RATUNKOW probach stop, zamiast krecenia sie w kolko
lokacja("WODA2", "W wodzie.", {}, { rodzaj = 1, nazwane = { "brzeg" } })
L.zapomnij(); wejdz("B1"); wyczysc(); L.start(); tyknij(0.5)
wejdz("WODA"); tyknij(1)
for i = 1, 4 do
  wejdz(i % 2 == 1 and "WODA2" or "WODA")
  tyknij(1)
  if not L.stan.aktywny then break end
end
ok(not L.stan.aktywny and L.stan.powod:find("nie moge wyjsc z wody", 1, true) ~= nil,
   "woda za woda: po " .. L.MAX_RATUNKOW .. " probach stop")

-- ===========================================================================
print("\n-- sloiki naprawde zaladowane: kolejnosc ocen -> sloik -> szukaj --")
-- ===========================================================================
local Sl = wl.sloiki
ok(Sl ~= nil, "modul sloikow zaladowany")
Sl.komenda("auto wl")
ok(Sl.ust.auto, "  sloiki auto wl")
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
rowne(ostatnie(), "szukaj ziol", "  szuka")
linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
tyknij(3)
linia("Znajdujesz wlosiasty lisc.")
tyknij(0.15)
rowne(ostatnie(), "ocen wlosiasty lisc", "  0,15 s: zielnik wyslal ocen")
linia("Starannie oceniasz wlosiasty lisc.")
linia("Jest to mieta, ktora powachana moze zregenerowac twoje zmeczenie.")
linia("Wiesz jak rozpoznac, i umiesz znalezc, wiesz gdzie i kiedy rosnie to ziolo.")
tyknij(0.4)
ok(wyslane[#wyslane - 2] == "otworz sloik" and wyslane[#wyslane - 1]:find("^wloz wlosiasty lisc") and ostatnie() == "zamknij sloik",
   "  0,55 s: sloiki wyslaly otworz / wloz / zamknij  (" .. table.concat(wyslane, " | ") .. ")")
linia("Otwierasz szklany niebieskawy sloik.")
linia("> Wkladasz wlosiasty lisc do otwartego szklanego niebieskawego sloika.")
linia("> Zamykasz szklany niebieskawy sloik.")
tyknij(0.5)
rowne(ostatnie(), "zamknij sloik", "  0,5 s po zamknieciu: jeszcze cisza")
tyknij(0.3)
rowne(ostatnie(), "szukaj ziol", "  po ciszy: szukaj - PO ocenie i PO sloiku")
L.stop()
Sl.komenda("auto wyl")

-- ===========================================================================
print("\n-- z przegladu (2): zajety w szukaniu = cierpliwosc; spoznione Rozgladasz; bez Glance; rodzaj 14; najemnik w sklepie --")
-- ===========================================================================
-- zajety x3 (np. start tuz po recznym szukaniu), wynik cudzego szukania przychodzi po 8 s -> znalezisko, bot zyje
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
rowne(ostatnie(), "szukaj ziol", "zajety: 1. szukaj")
local ileSzukaj = function() local n = 0 for _, k in ipairs(wyslane) do if k == "szukaj ziol" then n = n + 1 end end return n end
linia("W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.")
tyknij(3.2)
rowne(ileSzukaj(), 2, "  po 3 s ponowka (2. szukaj)")
linia("W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.")
tyknij(3.2)
rowne(ileSzukaj(), 2, "  odstep rosnie: po kolejnych 3 s jeszcze nic")
tyknij(3.2)
rowne(ileSzukaj(), 3, "  ...3. szukaj po 6 s")
linia("W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.")
tyknij(1)
linia("Znajdujesz wlosiasty lisc.")   -- wynik trwajacego (cudzego) szukania
ok(L.stan.aktywny and L.stan.szukanie.znaleziska == 1, "  wynik cudzego szukania przyjety: znalezisko 1, bot zyje")
rowne(ileSzukaj(), 3, "  bez dalszych szukaj")
L.stop()
-- zajety bez konca (inna czynnosc, np. wycinanie) -> stop dopiero po ~60 s lacznie
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
local widziane = 0
for t = 1, 120 do
  if not L.stan.aktywny then break end
  if ileSzukaj() > widziane then
    widziane = ileSzukaj()
    linia("W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.")   -- gra odpowiada od razu
  end
  tyknij(1)
end
ok(not L.stan.aktywny and L.stan.powod:find("caly czas zajeta", 1, true) ~= nil, "gra caly czas zajeta -> stop z jasnym powodem")
ok(ileSzukaj() <= 6, "  ...po nie wiecej niz 6 probach (" .. ileSzukaj() .. ")")
ok(zegar > 0, "  ...")
-- spoznione "Rozgladasz" (5 s): dokladnie jedno szukaj
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
tyknij(4.5)   -- watchdog PRZYJECIE_S planuje ponowke za 3 s
linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
tyknij(4)
rowne(ileSzukaj(), 1, "spoznione Rozgladasz (5 s): tylko jedno szukaj")
tyknij(3)
linia("Szukasz wszedzie, ale nie znajdujesz zadnych ziol.")
tyknij(0.5)
rowne(ileSzukaj(), 2, "  ...i po wyniku normalnie szuka drugi raz")
L.stop()
-- wynik po 40 s od przyjecia: jedno ponowienie-ratunek, wynik przyjety
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
tyknij(34)
rowne(ileSzukaj(), 2, "brak wyniku 30 s: jedno ponowienie-ratunek")
linia("W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.")
tyknij(2)
linia("Znajdujesz wlosiasty lisc.")
ok(L.stan.aktywny and L.stan.szukanie.znaleziska == 1, "  wynik po 40 s przyjety, bot zyje")
L.stop()
-- przybycie BEZ Glance: krawedz powrotna domniemana, bot umie wrocic
lokacja("X1", "Gdzies w lesie.", { e = "X2", s = "X3" })
lokacja("X2", "Miedzy drzewami.", { w = "X1" }, { bezGlance = true })
lokacja("X3", "Gdzies w lesie.", { n = "X1" })
L.zapomnij(); wejdz("X1"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "e", "bez Glance: idzie e")
ruch()
ok(L.mapa["X2"].krawedzie.w == "X1", "  po samym Room.Info: krawedz powrotna X2.w = X1 (domniemana)")
tyknij(2.1)   -- GLANCE_S: ruszamy bez wyjsc
rowne(ostatnie(), "szukaj ziol", "  po 2 s bez Glance szuka (teren po nazwie 'Miedzy drzewami.')")
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "w", "  bez wyjsc z Glance: wraca po domniemanej krawedzi do X1 (ma niezbadane s)")
ruch(); tyknij(0.6)
rowne(ostatnie(), "s", "  ...i idzie s")
L.stop()
-- spozniony Glance (po naMiejscu) uzupelnia mape
L.zapomnij(); wejdz("X1"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
ruch()   -- X2 bez Glance
tyknij(2.1)
rowne(#L.mapa["X2"].wyjscia, 0, "spozniony Glance: przed nim mapa X2 bez wyjsc")
_G.gmcp.Room.Glance = { id = "X2", nazwa = "Miedzy drzewami.", wyjscia = { "zachod" }, drzwi = {}, usluga = 0 }
handlery["gmcp.Room.Glance"]("gmcp.Room.Glance")
ok(#L.mapa["X2"].wyjscia == 1 and L.mapa["X2"].wyjscia[1] == "zachod" and L.mapa["X2"].nazwa == "Miedzy drzewami.", "  ...po nim wyjscia i nazwa w mapie")
L.stop()
-- rodzaj 14 rozstrzyga nazwa
lokacja("Z3", "Lesne zrodelko.", { e = "Z4" }, { rodzaj = 14, usluga = 6 })
lokacja("Z4", "Gdzies w lesie.", { w = "Z3" })
L.zapomnij(); wejdz("Z3"); wyczysc()
ok(L.start(), "rodzaj 14 + 'Lesne zrodelko.' + usluga 6: start")
tyknij(0.5)
rowne(ostatnie(), "szukaj ziol", "  ...to teren - szuka")
L.stop()
ok(L.pozaTerenem{ nazwa = "Wioska Aer-morkir.", rodzaj = 14, usluga = 0, obszar = "" } ~= nil, "rodzaj 14 + 'Wioska Aer-morkir.' -> poza (po nazwie)")
ok(L.pozaTerenem{ nazwa = "Na ulicy.", rodzaj = 13, usluga = 0, obszar = "" } ~= nil, "rodzaj 13 (miasto) -> poza")
-- zgubiony najemnik w sklepie: nie czekamy, wracamy
lokacja("K1", "Na trakcie przez las.", { e = "K2" }, { rodzaj = 12 })
lokacja("K2", "Sklep z ekwipunkiem.", { w = "K1" }, { rodzaj = 0, usluga = 3 })
L.zapomnij(); wejdz("K1"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
ruch()
linia("Gdzies po drodze zagubiles Gorzoma.")
tyknij(0.6)
rowne(ostatnie(), "w", "zgubiony najemnik w sklepie: nie czeka, od razu wraca")
ok(L.stan.zgubiony == nil, "  ...pauza najemnika zdjeta")
L.stop()
-- "Za toba przybywa X" zdejmuje pauze
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
ruch()
linia("Gdzies po drodze zagubiles Gorzoma.")
tyknij(2)
linia("Za toba przybywa Gorzom.")
ok(L.stan.zgubiony == nil, "'Za toba przybywa Gorzom.' zdejmuje pauze najemnika")
tyknij(1.2)
rowne(ostatnie(), "szukaj ziol", "  ...i szuka")
L.stop()

-- ===========================================================================
print("\n-- pelny sloik w przebiegu: sloiki biora nowy z plecaka, lazik czeka (log 21.09.2026) --")
-- ===========================================================================
Sl.komenda("auto wl"); Sl.komenda("nowy wl")
Sl.wymiana = nil
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
tyknij(3)
linia("Nie znajdujesz tego co chciales, lecz udaje ci sie znalezc malego zoltego grzyba.")
tyknij(0.15)
linia("Starannie oceniasz malego zoltego grzyba.")
linia("Wiesz jak rozpoznac, i umiesz znalezc, wiesz gdzie i kiedy rosnie to ziolo.")
tyknij(0.4)
rowne(ostatnie(), "zamknij sloik", "  sloiki: otworz / wloz / zamknij")
linia("Otwierasz szklany niebieskawy sloik.")
linia("> \tMaly zolty grzyb jest zbyt ciezki i nie wejdzie do otwartego szklanego niebieskawego sloika.")
ok(Sl.wymiana ~= nil and Sl.wymiana.faza == "biore", "  'zbyt ciezki' -> sloiki: wymiana w toku")
ok(tekstEkranu():find("sloiki biora nowy z plecaka, czekam", 1, true) ~= nil, "  lazik: czekam")
linia("> Zamykasz szklany niebieskawy sloik.")
tyknij(0.35)
rowne(ostatnie(), "wez sloik z plecaka", "  po 0,3 s sloiki wyslaly 'wez sloik z plecaka'")
tyknij(1.0)
rowne(ostatnie(), "wez sloik z plecaka", "  1,3 s po pelnym: lazik NIE wyslal 'szukaj' (czeka na wymiane)")
linia("Bierzesz zamkniety szklany niebieskawy sloik z otwartego skorzanego mocnego plecaka.")
ok(wyslane[#wyslane - 2] == "otworz sloik" and wyslane[#wyslane - 1] == "wloz ziola do sloika" and ostatnie() == "zamknij sloik",
   "  po 'Bierzesz ... sloik z ... plecaka': otworz / wloz ziola / zamknij  (" .. table.concat(wyslane, " | ") .. ")")
linia("Otwierasz szklany niebieskawy sloik.")
linia("> Wkladasz malego zoltego grzyba do otwartego szklanego niebieskawego sloika.")
linia("> Zamykasz szklany niebieskawy sloik.")
rowne(Sl.stanSloika("1").ile, 1, "  licznik nowego 1. sloika: 1 ziolo")
tyknij(0.8)
rowne(ostatnie(), "zamknij sloik", "  0,8 s po wlozeniu: wymiana jeszcze otwarta (3 s) - lazik czeka")
tyknij(3.0)
rowne(ostatnie(), "szukaj ziol", "  po zamknieciu wymiany: szukaj dalej")
ok(L.stan.aktywny and L.stan.szukanie.znaleziska == 1, "  lazik zyje, znalezisko policzone")
L.stop()
-- brak zapasowego sloika: lazik staje
L.zapomnij(); wejdz("A"); wyczysc(); L.start(); tyknij(0.5)
linia("Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.")
tyknij(3)
linia("Znajdujesz wlosiasty lisc.")
tyknij(0.15)
linia("Starannie oceniasz wlosiasty lisc.")
linia("Wiesz jak rozpoznac, i umiesz znalezc, wiesz gdzie i kiedy rosnie to ziolo.")
tyknij(0.4)
linia("Otwierasz szklany niebieskawy sloik.")
linia("> \tWlosiasty lisc jest zbyt ciezki i nie wejdzie do otwartego szklanego niebieskawego sloika.")
linia("> Zamykasz szklany niebieskawy sloik.")
tyknij(0.35)
rowne(ostatnie(), "wez sloik z plecaka", "  brak zapasu: wyslano 'wez sloik z plecaka'")
linia("Nie ma tu niczego takiego.")
ok(not L.stan.aktywny and L.stan.powod:find("brak zapasowego sloika", 1, true) ~= nil, "  'Nie ma tu niczego takiego.' -> lazik STOP: brak zapasowego sloika")
ok(Sl.wymiana == nil, "  ...wymiana zamknieta")
Sl.komenda("auto wyl")

-- ===========================================================================
print("\n-- karty: lazik, lazik mapa, wl lazik --")
-- ===========================================================================
for _, k in ipairs({ "^lazik$", "^wl lazik$" }) do
  wyczysc()
  local okk, err = pcall(aliasy[k])
  ok(okk, "komenda " .. k .. " wykonuje sie bez bledu  " .. tostring(err or ""))
  ok(#wypisane > 3, "  ...i cos wypisuje")
end
wyczysc()
_G.matches = { "lazik mapa", "mapa" }
local okk, err = pcall(aliasy["^lazik (.+)$"])
ok(okk, "lazik mapa bez bledu  " .. tostring(err or ""))
ok(tekstEkranu():find("Rozstaje", 1, true) ~= nil and tekstEkranu():find("lokacji", 1, true) ~= nil, "  karta mapy z lokacja B")
_G.matches = { "lazik cos", "cos" }
wyczysc(); pcall(aliasy["^lazik (.+)$"])
ok(tekstEkranu():find("nie znam: lazik cos", 1, true) ~= nil, "nieznana podkomenda -> podpowiedz")
ok(not tekstEkranu():find("<-", 1, true), "bez '<-' w wypisach")

-- ===========================================================================
print("\n-- wzorce triggerow na liniach z logow --")
-- ===========================================================================
local function lapie(nazwa, tekst)
  for _, t in ipairs(zarejestrowane) do
    if t.name == nazwa then
      for _, p in ipairs(t.patterns) do
        if wl.pasuje("regex", p[2], tekst) == true then return true end
      end
      return false
    end
  end
  return nil
end
ok(lapie("lazik-rozgladasz", "> Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac paprotki."), "rozgladasz z promptem, paprotki")
ok(lapie("lazik-nic", "Szukasz wszedzie, ale nie znajdujesz zadnych ziol."), "nic")
ok(lapie("lazik-nic", "Nie znajdujesz zadnych ziol. Wydaje ci sie ze paprotka tutaj nie rosnie."), "nic: paprotka tu nie rosnie")
ok(not lapie("lazik-nic", "Nie znajdujesz tego co chciales, lecz udaje ci sie znalezc lekki rozowawy kwiat."), "'lecz udaje ci sie znalezc' to NIE pudlo")
ok(lapie("lazik-ruch-nieudany", "Schodzisz z traktu na zachod, lecz zawracasz nie znalazlszy sciezki."), "odmowa: schodzisz z traktu")
ok(lapie("lazik-ruch-nieudany", "Probujesz przedrzec sie przez geste zarosla, ale ci sie to nie udaje."), "odmowa: zarosla")
ok(lapie("lazik-ruch-nieudany", "Brama prowadzaca na poludnie jest zamknieta."), "odmowa: brama")
ok(lapie("lazik-ruch-nieudany", "Zawistny dlugoreki ork zagradza przejscie na gore."), "odmowa: mob zagradza")
ok(lapie("lazik-ruch-nieudany", "Ogromny lysy splugawiony minotaur blokuje ci droge ucieczki na wschod."), "odmowa: blokuje droge ucieczki")
ok(not lapie("lazik-ruch-nieudany", "Ruszasz szybkim biegiem na wschod."), "'Ruszasz' NIE jest odmowa")
ok(not lapie("lazik-ruch-nieudany", "Nie mozesz opanowac otaczajacej cie energii i ruchu jednoczesnie."), "'energii i ruchu' NIE jest odmowa (ruch sie odbywa)")
ok(lapie("lazik-walka", "Wsciekla monstrualna splugawiona wilczyca atakuje cie!"), "walka: atakuje cie")
ok(lapie("lazik-walka", "Koncentrujesz sie na walce z zawistnym krepym orkiem."), "walka: koncentrujesz sie")
ok(lapie("lazik-walka", "Wpadasz w panike!"), "walka: panika")
ok(not lapie("lazik-walka", "Wielki niebiezpieczny wilk atakuje Gorzoma."), "'atakuje Gorzoma' (bez !) NIE zatrzymuje")
ok(not lapie("lazik-walka", "Gorzom koncentruje sie na walce z wilkiem."), "'Gorzom koncentruje sie' NIE zatrzymuje")
ok(lapie("lazik-zabity", "Zabiles wielka oslizgla osmiornice."), "koniec walki: Zabiles")
ok(lapie("lazik-zabity", "> Zabiles wytatuowanego dojrzalego hobgoblina."), "koniec walki: Zabiles z promptem")
ok(lapie("lazik-zabity-druzyna", "Gorzom zabil czerwonookiego wychudzonego hobgoblina."), "koniec walki: Gorzom zabil")
ok(not lapie("lazik-zabity-druzyna", "Tytaniczny ogromny troll zabil Gorzoma."), "smierc najemnika NIE jest koncem walki (trzy slowa)")
ok(lapie("lazik-koniec-walki", "Uspokajasz sie."), "koniec walki: Uspokajasz sie")
ok(lapie("lazik-koniec-walki", "Uciekles widmowemu niebezpiecznemu rycerzowi."), "koniec walki: Uciekles (po panice)")
ok(lapie("lazik-koniec-walki", "Udalo ci sie gdzies uciec!"), "koniec walki: Udalo ci sie gdzies uciec")
ok(lapie("lazik-koniec-walki", "Twoja trwoga mija."), "koniec walki: trwoga mija")
ok(not lapie("lazik-koniec-walki", "Uspokajasz sie po chwili."), "'Uspokajasz sie po chwili' nie istnieje w logach - wzorzec zakotwiczony")
ok(lapie("lazik-najemnik-zginal", "Tytaniczny ogromny troll zabil Gorzoma."), "smierc najemnika: zabojca z trzech slow")
ok(lapie("lazik-najemnik-zginal", "Jednooki dojrzaly hobgoblin zabil Gorzoma."), "smierc najemnika: hobgoblin")
ok(not lapie("lazik-najemnik-zginal", "Gorzom zabil czerwonookiego wychudzonego hobgoblina."), "  ...a zwykly trup moba tu nie pasuje")
ok(lapie("lazik-woda", "Muliste podloze pod twoimi stopami obsuwa sie, wciagajac cie do padolu z metna, czarna woda!"), "woda: wpadniecie")
ok(lapie("lazik-woda", "Utrzymujesz sie na powierzchni wody."), "woda: na powierzchni")
ok(lapie("lazik-woda", "Jestes pod woda."), "woda: pod woda")
ok(lapie("lazik-woda", "Dlawisz sie woda, a twoje pluca nie maja czym oddychac."), "woda: topienie sie")
-- mob wychodzacy z wody tez ma "padolu z woda obsuwa sie" (4 x w logach) - to NIE nasze wpadniecie
ok(not lapie("lazik-woda", "W metnej, cuchnacej wodzie rozblyskaja dwa przycmione, blado-zoltawe punkty. Po chwili mul na brzegu padolu z woda obsuwa sie, gdy trupie, zgnile dlonie wydzieraja ziemie, a z ciemnej toni wylania sie przemoknieta, trupia sylwetka zakrwawionego zatechlego orka."), "mob wylaniajacy sie z wody to NIE nasze wpadniecie")
ok(lapie("lazik-woda-koniec", "Przeplywasz na brzeg."), "woda: wyjscie na brzeg")
ok(not lapie("lazik-woda-koniec", "Przeplywasz na zachod."), "'Przeplywasz na zachod' to plyniecie, nie wyjscie z wody")
ok(lapie("lazik-najemnik-zgubiony", "Gdzies po drodze zagubiles Gorzoma."), "zgubiony Gorzom")
ok(lapie("lazik-najemnik-dobiegl", "Gorzom wbiega lekko zdyszany."), "dobiegl Gorzom")
ok(lapie("lazik-zajety", "> W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz."), "zajety z promptem")
do  -- wzorzec z \t i \w+ jest poza zaslepka PCRE (sprawdza go sprawdz_wzorce.py); tu sam kod
  local kod
  for _, t in ipairs(zarejestrowane) do if t.name == "lazik-sloik-pelny" then kod = t.code end end
  L.stan.aktywny = true; wyczysc()
  L.licznik.pelnychSloikow = 0
  wl.sloiki.ust.nowy = false
  _G.line = "\tWlosiasty lisc jest zbyt ciezki i nie wejdzie do otwartego szklanego niebieskawego sloika."
  _G.matches = { _G.line, "Wlosiasty lisc", "szklanego niebieskawego sloika" }
  kod(); kod()
  L.stan.aktywny = false
  wl.sloiki.ust.nowy = true
  ok(tekstEkranu():find("sloik pelny", 1, true) ~= nil, "pelny sloik (sloiki nowy wyl): ostrzezenie dla chodzacego")
  ok(select(2, tekstEkranu():gsub("sloik pelny", "")) == 1, "  ...tylko raz")
end

-- ===========================================================================
print("\n-- 02.10.2026: czynnosc w toku - lazik nie rusza w srodku oprawiania ani modlitwy --")
-- ===========================================================================
-- Log 2026-09-29#07-16-59: lowiectwo wycinalo mieso z ogara, a lazik wyslal
-- "nw" - szesc razy "W tej chwili wykonujesz inna czynnosc" i STOP.
-- Log 2026-10-02#08-35-07: lazik ruszyl w srodku leczenia gracza - "Nie mozesz
-- opanowac otaczajacej cie energii i ruchu jednoczesnie."
local function wyslanoKiedys_l(k)
  for _, c in ipairs(wyslane) do if c == k then return true end end
  return false
end
local zajeteLw = nil
wl.lowiectwo = { zajete = function() return zajeteLw, zajeteLw ~= nil end }
L.zapomnij()
lokacja("CZ1", "Trakt Krolewski.", { e = "CZ2" })
lokacja("CZ2", "Trakt Krolewski.", { w = "CZ1" })
tu = nil
wejdz("CZ1")
witalne(13, 9)
wyczysc()
L.start()
tyknij(0.5)
szukanie(nil); tyknij(0.5)
zajeteLw = "oprawiam ciala"                -- w trakcie drugiego szukania ktos zaczal ciac
szukanie(nil)
wyczysc()
tyknij(5.0)
ok(not wyslanoKiedys_l("e"), "po 2 pudlach lazik NIE rusza, bo trwa oprawianie")
ok(tekstEkranu():find("oprawiam ciala - czekam z nastepnym krokiem", 1, true) ~= nil, "  ...i mowi, na co czeka (raz)")
rowne(select(2, tekstEkranu():gsub("czekam z nastepnym krokiem", "")), 1, "  ...tylko raz, nie co 1,5 s")
rowne(L.stan.faza, "czynnosc", "  ...faza: czynnosc")
zajeteLw = nil
tyknij(L.CZYNNOSC_S + 0.1)
rowne(ostatnie(), "e", "oprawianie skonczone - lazik idzie")
ruch(); tyknij(0.6)
-- szukanie tez czeka: modlitwa w toku (linia gry)
L.stan.modlitwa = nil
wyczysc()
linia("W naboznym skupieniu wyszeptujesz pierwsze slowa swej modlitwy do Graama.")
ok(L.czynnoscWToku() == "modlitwa w toku", "linia modlitwy: postac zajeta")
linia("Wyciagasz reke nad zranionym miejscem, szepczac slowa zaklecia. Chwile pozniej pojawia sie pulsujace, blekitne swiatlo, ktore wnikajac w cialo, zasklepia i leczy kilka ran.")
ok(L.czynnoscWToku() == nil, "wynik leczenia: koniec modlitwy")
linia("W naboznym skupieniu wyszeptujesz pierwsze slowa swej modlitwy do Graama.")
linia("Skupienie niezbedne od tej modlitwy umyka ci.")
ok(L.czynnoscWToku() == nil, "porazka modlitwy ('umyka ci'): tez koniec")
linia("W naboznym skupieniu wyszeptujesz pierwsze slowa swej modlitwy do Graama.")
tyknij(L.MODLITWA_S + 1)
ok(L.czynnoscWToku() == nil, "modlitwa bez linii konca wygasa po " .. L.MODLITWA_S .. " s")
-- bezpiecznik: czynnosc, ktora nie konczy sie nigdy, nie trzyma lazika na zawsze
L.stan.czynnosc = nil
zajeteLw = "oprawiam ciala"
L.wybierz()
rowne(L.stan.faza, "czynnosc", "zawieszone oprawianie: lazik czeka...")
wyczysc()
tyknij(L.CZYNNOSC_MAX_S + 2)
ok(tekstEkranu():find("ide mimo to", 1, true) ~= nil, "  ...ale po " .. math.floor(L.CZYNNOSC_MAX_S / 60) .. " min idzie mimo to")
zajeteLw = nil
L.zatrzymaj("koniec bloku", true)
wl.lowiectwo = nil

-- Ruch odbity przez nieznana czynnosc czasowa: cierpliwie, a nie piec razy co 3 s
L.zapomnij()
tu = nil
wejdz("CZ1")
wyczysc()
L.start()
tyknij(0.5)
szukanie(nil); tyknij(0.5); szukanie(nil); tyknij(0.5)
rowne(ostatnie(), "e", "lazik wyslal ruch")
-- gra odbija KAZDA probe (jak przy wycinaniu): odpowiedz zaraz po ponowionym ruchu
local odstepy = {}
for _ = 1, 4 do
  wyczysc()
  local przed = zegar
  linia("W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.")
  local n = 0
  while not wyslanoKiedys_l("e") and n < 400 do tyknij(0.1); n = n + 1 end
  odstepy[#odstepy + 1] = math.floor(zegar - przed + 0.5)
end
rowne(table.concat(odstepy, ","), "3,6,12,24", "odbity ruch ponawiany co 3, 6, 12, 24 s (rosnaco)")
ok(L.stan.aktywny, "4 odbicia ruchu (45 s) - lazik dalej czeka (dawniej STOP po 15 s)")
linia("W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.")
ok(not L.stan.aktywny, "  ...a po " .. L.ZAJETY_MAX_S .. " s lacznie staje")
ok(L.stan.powod:find("odrzuca ruch", 1, true) ~= nil, "  ...z powodem")
L.zatrzymaj("koniec bloku", true)

print("")
if #failures > 0 then
  print("BLEDY (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  ZLE: " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY LAZIKA ZALICZONE")
