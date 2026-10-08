-- Test alarmu na medrca (modules/medrzec.lua) na zaslepkach.
--
-- CO SPRAWDZA
--   1. 06.10.2026 (log 2026-10-05#17-48-17, fiz. 88785-88823): przeniesienie
--      do medrca -> ramka ze sciagawka, dzwiek, dymek Windows, miganie paska,
--      lazik exp staje; bez odpowiedzi dzwiek wraca co M.POWTORZ_S, dymek co
--      M.POWIADOM_CO_S; werdykt "Nie udalo ci sie zdac" -> OBLANE i cisza;
--   2. 14.09.2026 (log 2026-09-14#09-08-30, fiz. 17629-17700): pierwsze
--      pytanie konczy dzwonienie, "odpowiedz ..." i "'..." (Mowisz) dostaja
--      podpowiedz "wypowiedz", trzy dobre odpowiedzi -> ZDANE;
--   3. 21.09.2026 (log 2026-09-21#10-05-53, fiz. 3533-3560): lazik juz stal
--      ("ruszyles sam" przyszlo przed mgla) - nic nie zatrzymujemy;
--   4. powitanie przed spisem obecnych, brak lazika, "reload" w trakcie testu,
--      M.MAKS_S bez odzewu, "medrzec cisza", "medrzec test", karta, spis;
--   5. modul NIC nie wysyla do gry - ani jednego send/expandAlias.
-- Linie z gry przepisane doslownie z logow, zawiniete linie zlozone.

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
local wyslane, wyslaneRazem = {}, 0
function send(c) wyslane[#wyslane + 1] = tostring(c); wyslaneRazem = wyslaneRazem + 1 end
function expandAlias(c) wyslane[#wyslane + 1] = tostring(c); wyslaneRazem = wyslaneRazem + 1 end
local podswietlone = 0
function selectCurrentLine() end
function setFgColor() podswietlone = podswietlone + 1 end
function resetFormat() end

-- Kontrakty Mudleta 4.19.1 (sygnatury z TLuaInterpreter - napisy w Mudlet.exe:
-- "showNotification.title.message.expiration time in seconds",
-- "alert.alert duration in seconds ... alert: duration, in seconds, is ...").
local dzwieki, dymki, migniecia = {}, {}, {}
function playSoundFile(nazwa, glosnosc)
  assert(type(nazwa) == "string" and nazwa ~= "", "playSoundFile: nazwa pliku jako string")
  assert(glosnosc == nil or (type(glosnosc) == "number" and glosnosc >= 1 and glosnosc <= 100),
         "playSoundFile: glosnosc 1-100")
  dzwieki[#dzwieki + 1] = { nazwa = nazwa, glosnosc = glosnosc }
  return true
end
function showNotification(tytul, tresc, sekundy)
  assert(type(tytul) == "string", "showNotification: tytul jako string")
  assert(tresc == nil or type(tresc) == "string", "showNotification: tresc jako string")
  assert(sekundy == nil or type(sekundy) == "number", "showNotification: czas w sekundach jako liczba")
  dymki[#dymki + 1] = { tytul = tytul, tresc = tresc, sekundy = sekundy }
  return true
end
function alert(sekundy)
  assert(sekundy == nil or (type(sekundy) == "number" and sekundy >= 0), "alert: czas >= 0 albo nic")
  migniecia[#migniecia + 1] = sekundy or 0
end

local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempTrigger", "tempBeginOfLineTrigger", "tempExactMatchTrigger",
                     "tempComplexRegexTrigger", "tempRegexTrigger", "tempKey",
                     "registerAnonymousEventHandler" }) do _G[n] = newId end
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
local aliasy = {}
function tempAlias(regex, kod) aliasy[regex] = kod return newId() end
for _, n in ipairs({ "killAlias", "killTrigger", "killKey", "killAnonymousEventHandler",
                     "disableTrigger", "deleteLine" }) do _G[n] = function() return true end end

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
for _, m in ipairs({ "wspolne/narzedzia.lua", "wspolne/baza.lua", "wiedza/widok.lua",
                     "alarmy.lua", "medrzec.lua" }) do
  assert(loadfile(BASE .. "/modules/" .. m))()(wl)
end
local M, W = wl.medrzec, wl.widok
ok(M ~= nil, "modul wystawia wl.medrzec")
M.teraz = function() return zegar end

-- Lazik na niby: tylko to, czego modul dotyka (stan.aktywny, tryb, zatrzymaj).
local zatrzymania = {}
local function lazik(aktywny, tryb)
  wl.lazik = {
    stan = { aktywny = aktywny },
    tryb = tryb and { nazwa = tryb } or nil,
    zatrzymaj = function(powod)
      zatrzymania[#zatrzymania + 1] = powod
      wl.lazik.stan.aktywny = false
      return true
    end,
  }
end

local function tekstEkranu() return (table.concat(wypisane):gsub("<[^>]+>", "")) end
local function wyczysc()
  wypisane, wyslane, dzwieki, dymki, migniecia, zatrzymania = {}, {}, {}, {}, {}, {}
  podswietlone = 0
end
local function zero()
  M.koniec(false)      -- zamyka ewentualny poprzedni test i jego timer
  M.stan = nil
  M.wyniki = {}
  for k in pairs(M.licznik) do M.licznik[k] = 0 end
  wyczysc()
end

-- Linia z gry przez WSZYSTKIE zarejestrowane triggery, jak w Mudlecie.
local function linia(tekst)
  _G.line = tekst
  for _, t in ipairs(zarejestrowane) do
    for _, p in ipairs(t.patterns or {}) do
      if wl.pasuje("regex", p[2], tekst) == true then
        local m = rex_pcre.new(p[2]):match(tekst) or {}
        _G.matches = { tekst, unpack(m) }
        t.code()
        break
      end
    end
  end
  _G.matches = nil
end
local function linie(lista) for _, l in ipairs(lista) do linia(l) end end

-- ===========================================================================
-- Linie z gry
-- ===========================================================================
local MGLA      = "Posrod mgiel."
local MEDRZEC   = "Tajemniczy surowy medrzec."
local WITAJ     = "Tajemniczy surowy medrzec mowi: Witaj, Indrze. Jestes tu, by poddac sie probie prawdy? Jesli tak to popros o pytanie."
local PAMIETAJ  = "Tajemniczy surowy medrzec mowi: Pamietaj ze musisz wypowiedziec odpowiedz."
local OBLANE    = "Tajemniczy surowy medrzec mowi: Nie udalo ci sie zdac tej proby. Klamstwo lub niepewnosc skazaly cie na kare. Niech to bedzie dla ciebie nauczka."
local ZDANE     = "Tajemniczy surowy medrzec mowi: Pomyslnie przeszedles przez probe. Prawda w tobie jest silna. Zycze ci dalszej drogi bez przeszkod."
local DOBRA1    = "Tajemniczy surowy medrzec mowi: To byla pierwsza prawidlowa odpowiedz. Oto nastepne pytanie."
local DOBRA2    = "Tajemniczy surowy medrzec mowi: To byla druga prawidlowa odpowiedz. Oto nastepne pytanie."
local ZLA       = "Tajemniczy surowy medrzec mowi: To nie byla prawidlowa odpowiedz. Sproboj jeszcze raz, lub popros o nowe pytanie."
local OSTATNIA  = "Tajemniczy surowy medrzec mowi: Ostatnia odpowiedz nie byla prawidlowa. Pamietaj, ze musisz poprawnie odpowiedziec na trzy pytania, aby zdac test."
local EMOTKI = {
  "Tajemniczy surowy medrzec spoglada w dal, jakby widzial cos, czego inni nie dostrzegaja.",
  "Tajemniczy surowy medrzec powoli kroczy wokol, badajac otoczenie z niewzruszonym spokojem.",
  "Tajemniczy surowy medrzec opiera sie na swej lasce i cicho mruczy niezrozumiale slowa.",
}

-- ===========================================================================
print("\n-- rejestracja --")
-- ===========================================================================
local nazwy = {}
for _, t in ipairs(zarejestrowane) do nazwy[t.name] = t end
for _, n in ipairs({ "medrzec-start", "medrzec-powitanie", "medrzec-pytanie",
                     "medrzec-koniec", "medrzec-zla-forma" }) do
  ok(nazwy[n] ~= nil, "trigger " .. n)
end
ok(nazwy["medrzec-start"] and not nazwy["medrzec-start"].obserwator,
   "medrzec-start zatrzymuje lazika (wspolny stan) - nie jest obserwatorem")
rowne(nazwy["medrzec-start"] and nazwy["medrzec-start"].sample, MEDRZEC,
   "  ...i jego probka to linia, na ktorej nie siedzi trigger 'mowienie' paczki")
for _, n in ipairs({ "medrzec-powitanie", "medrzec-pytanie", "medrzec-koniec", "medrzec-zla-forma" }) do
  ok(nazwy[n] and nazwy[n].obserwator == true, n .. ": obserwator (linie 'X mowi:' dzieli z paczka)")
end
ok(aliasy["^medrzec$"] ~= nil and aliasy["^medrzec (test|cisza)$"] ~= nil, "komendy: medrzec, medrzec test|cisza")
local wSpisie = false
for _, k in ipairs(wl.komendy or {}) do if k.komenda == "medrzec" then wSpisie = true end end
ok(wSpisie, "indra-pomoc: 'medrzec' w spisie")
ok(M.wybierzDzwiek() ~= nil, "jest plik dzwieku: " .. tostring(M.dzwiek))

-- ===========================================================================
print("\n-- 06.10.2026: medrzec, a gracz spi (lazik exp w Morii) --")
-- ===========================================================================
zero()
lazik(true, "exp")
linia("Zabiles dlugorekiego krzywonosego hobgoblina.")
linia(MGLA)
rowne(#dzwieki, 0, "'Posrod mgiel.' samo nie dzwoni (nazwa lokacji - nie ryzykujemy pomylki)")
linia(MEDRZEC)
ok(M.stan ~= nil, "'Tajemniczy surowy medrzec.' - test sie zaczal")
rowne(#zatrzymania, 1, "lazik zatrzymany")
ok(zatrzymania[1] and zatrzymania[1]:find("medrzec", 1, true) ~= nil, "  ...z powodem 'medrzec'")
rowne(#dzwieki, 1, "dzwiek")
rowne(dzwieki[1] and dzwieki[1].glosnosc, 100, "  ...na pelna glosnosc")
rowne(#dymki, 1, "dymek Windows")
ok(dymki[1] and dymki[1].tresc:find("popros medrca o pytanie", 1, true) ~= nil, "  ...mowi, co wpisac")
rowne(#migniecia, 1, "miganie paska zadan")
rowne(migniecia[1], 0, "  ...bez czasu (miga, dopoki nie wejdziesz do Mudleta)")
ok(podswietlone > 0, "linia z medrcem pokolorowana")
local ekran = tekstEkranu()
ok(ekran:find(W.rozstrzel("MEDRZEC"), 1, true) ~= nil, "ramka")
ok(ekran:find("popros medrca o pytanie", 1, true) ~= nil, "  ...ze sciagawka: popros medrca o pytanie")
ok(ekran:find("wypowiedz [odpowiedz]", 1, true) ~= nil, "  ...wypowiedz [odpowiedz]")
ok(ekran:find("NIE licza", 1, true) ~= nil, "  ...' i 'odpowiedz' sie nie licza")
ok(ekran:find("zatrzymany", 1, true) ~= nil, "  ...lazik zatrzymany")
ok(not ekran:find("<", 1, true), "w tresci nie ma '<' (cecho zjadloby reszte)")
wyczysc()
linie({ WITAJ, "Gdzies po drodze zagubiles Gorzoma.",
        "Przechodzisz do pierwszego szeregu druzyny, bo z tylu nie ma miejsca.",
        "Gorzom wbiega lekko zdyszany.",
        "Tajemniczy surowy medrzec mowi: Mgly tej krainy skrywaja nie tylko drogi, ale i odpowiedzi. Czy masz odwage, by stanac twarza w twarz z tym, co nieuniknione?" })
rowne(#dzwieki + #dymki + #zatrzymania, 0, "powitanie zaraz po spisie obecnych: drugi alarm NIE idzie")
-- medrzec czeka, nikt nie odpowiada
tyknij(M.POWTORZ_S)
rowne(#dzwieki, 1, "po " .. M.POWTORZ_S .. " s bez odpowiedzi - dzwiek znowu")
ok(tekstEkranu():find("MEDRZEC CZEKA 0:30 - popros medrca o pytanie", 1, true) ~= nil,
   "  ...i linia 'MEDRZEC CZEKA 0:30 - popros medrca o pytanie ...'")
for _, w in ipairs(wypisane) do
  local t = w:gsub("<[^>]+>", ""):gsub("^\n+", ""):gsub("\n+$", "")
  if t:find("MEDRZEC CZEKA", 1, true) then
    ok(#t <= 100, "  ...krotsza niz 100 znakow - Mudlet jej nie zlamie (" .. #t .. ")")
  end
end
rowne(#dymki, 0, "  ...dymek jeszcze nie (co " .. M.POWIADOM_CO_S .. " s)")
linie(EMOTKI)
tyknij(M.POWIADOM_CO_S - M.POWTORZ_S)
rowne(#dzwieki, 4, "po 2 min - cztery powtorki")
rowne(#dymki, 1, "  ...i drugi dymek")
wyczysc()
linia(OBLANE)
ok(M.stan == nil, "werdykt konczy test")
ok(tekstEkranu():find("OBLANE", 1, true) ~= nil, "  ...'OBLANE'")
ok(tekstEkranu():find("kula u nogi", 1, true) ~= nil, "  ...i co bylo kara ostatnio")
ok(tekstEkranu():find("lazik exp start (F10)", 1, true) ~= nil, "  ...jak wznowic lazika exp")
rowne(#timery, 0, "zadnych wiszacych timerow")
tyknij(M.POWTORZ_S * 3)
rowne(#dzwieki, 0, "po werdykcie juz nie dzwoni")
linia("Wielka sala w podziemiach Morii.")
rowne(M.licznik.oblanych, 1, "licznik oblanych")
rowne(M.wyniki[#M.wyniki] and M.wyniki[#M.wyniki].wynik, "OBLANY", "wynik zapamietany do karty")

-- ===========================================================================
print("\n-- 14.09.2026: odpowiadasz, z pomylkami --")
-- ===========================================================================
zero()
lazik(false)
linie({ MGLA, MEDRZEC, WITAJ, "Gdzies po drodze zagubiles Gorzoma.",
        "Alez jestes juz w pierwszym szeregu.", "Nie widzisz przy sobie nikogo takiego.",
        "Gorzom wbiega lekko zdyszany." })
rowne(#dzwieki, 1, "alarm raz")
rowne(#zatrzymania, 0, "lazik nie chodzil - nic do zatrzymania")
ok(not tekstEkranu():find("zatrzymany", 1, true), "  ...i ramka o nim nie wspomina")
-- popros medrca o pytanie
wyczysc()
linie({ "Tajemniczy surowy medrzec mowi: Co dzieje sie z liscmi drzew jesienia?", PAMIETAJ })
ok(M.stan and M.stan.zaangazowany, "pierwsze pytanie = jestes przy klawiaturze")
ok(tekstEkranu():find("odpowiadaj tak: wypowiedz [odpowiedz]", 1, true) ~= nil, "  ...przypomnienie: wypowiedz")
rowne(#timery, 0, "  ...dzwonienie odwolane")
tyknij(M.POWTORZ_S * 2)
rowne(#dzwieki, 0, "  ...i naprawde nie dzwoni")
-- odpowiedz Zolkna / 'Liscie zolkna jesienia i opadaja
wyczysc()
linia("Mozesz odpowiedziec tylko wtedy, gdy ktos ci cos powiedzial.")
ok(tekstEkranu():find("to sie nie liczy", 1, true) ~= nil, "'odpowiedz ...' -> 'to sie nie liczy - wypowiedz'")
wyczysc()
linia("Mowisz: Liscie zolkna jesienia i opadaja")
ok(tekstEkranu():find("to sie nie liczy", 1, true) ~= nil, "'Mowisz: ...' -> to samo")
linie({ EMOTKI[1], "Tajemniczy surowy medrzec mowi: Prawda jest sciezka, ktora kazdy musi przebywac, choc nie kazdy nia podaza.",
        "Mowisz: Czy to pytanie?", EMOTKI[3] })
-- popros medrca o pytanie / wypowiedz Zolkna / wypowiedz Opadaja / popros o nowe pytanie
wyczysc()
linie({ OSTATNIA, "Tajemniczy surowy medrzec mowi: Ile to jest trzy razy dwa?", PAMIETAJ, ZLA, ZLA,
        OSTATNIA, "Tajemniczy surowy medrzec mowi: Jaki dzwiek wydaje wilk w nocy?", PAMIETAJ, EMOTKI[2] })
ok(not tekstEkranu():find("odpowiadaj tak", 1, true), "przypomnienie tylko przy pierwszym pytaniu")
ok(M.stan ~= nil, "zla odpowiedz testu nie konczy")
-- wypowiedz wyje / buty / plaszcz
linie({ DOBRA1, "Tajemniczy surowy medrzec mowi: Co nosisz na stopach, gdy jest zimno?", PAMIETAJ,
        DOBRA2, "Tajemniczy surowy medrzec mowi: Co nosisz, gdy pada deszcz?", PAMIETAJ })
rowne(M.stan and M.stan.pytan, 5, "pytan w tescie (z pomylkami)")
wyczysc()
linie({ ZDANE, "Szczyt baszty polnocno wschodniej.", "Czujesz magiczna energie przeszywajaco cale twoje cialo." })
ok(M.stan == nil and tekstEkranu():find("ZDANE", 1, true) ~= nil, "'Pomyslnie przeszedles' -> ZDANE")
ok(not tekstEkranu():find("lazik", 1, true), "  ...bez slowa o laziku (nie chodzil)")
rowne(M.licznik.zdanych, 1, "licznik zdanych")
rowne(M.wyniki[1] and M.wyniki[1].pytan, 5, "  ...wynik pamieta liczbe pytan")
wyczysc()
linia("Mowisz: czesc")
linia("Mozesz odpowiedziec tylko wtedy, gdy ktos ci cos powiedzial.")
rowne(tekstEkranu(), "", "poza testem 'Mowisz' i 'Mozesz odpowiedziec' - cisza")

-- ===========================================================================
print("\n-- 21.09.2026: lazik zielarski stanal sam, zanim przyszla mgla --")
-- ===========================================================================
zero()
lazik(false, nil)        -- "(lazik) STOP - ruszyles sam" przyszlo przed "Posrod mgiel."
linie({ MGLA, MEDRZEC, WITAJ,
        "Tajemniczy surowy medrzec mowi: Madrosc przychodzi z wiekiem, lecz tylko ci, ktorzy poszukuja prawdy, moga ja posiasc." })
rowne(#zatrzymania, 0, "lazik juz stal - nie zatrzymujemy drugi raz")
linie({ "Tajemniczy surowy medrzec mowi: Czy piasek jest bardziej miekki niz skala?", PAMIETAJ, EMOTKI[3],
        DOBRA1, "Tajemniczy surowy medrzec mowi: Jaki kolor ma slonce?", PAMIETAJ,
        DOBRA2, "Tajemniczy surowy medrzec mowi: Jaki kolor ma niebo w pogodny dzien?", PAMIETAJ, ZDANE })
ok(M.stan == nil and M.licznik.zdanych == 1, "trzy dobre odpowiedzi -> zdany")
rowne(M.wyniki[1] and M.wyniki[1].pytan, 3, "  ...trzy pytania")

-- ===========================================================================
print("\n-- lazik zielarski chodzil: jak go wznowic --")
-- ===========================================================================
zero()
lazik(true, nil)
linie({ MGLA, MEDRZEC, WITAJ })
rowne(#zatrzymania, 1, "lazik zielarski tez staje")
wyczysc()
linia(ZDANE)
ok(tekstEkranu():find("lazik stoi - lazik start", 1, true) ~= nil, "po tescie: 'lazik start' (nie exp)")

-- ===========================================================================
print("\n-- powitanie PRZED spisem obecnych --")
-- ===========================================================================
zero()
lazik(true, "exp")
linia(WITAJ)
rowne(#dzwieki, 1, "samo powitanie wola (obserwator)")
rowne(#zatrzymania, 0, "  ...ale lazika nie rusza")
linia(MEDRZEC)
rowne(#dzwieki, 1, "spis obecnych po nim: alarmu drugi raz nie ma")
rowne(#zatrzymania, 1, "  ...za to lazik staje")
linia(MEDRZEC)
rowne(#zatrzymania, 1, "  ...i tylko raz")
zero()

-- ===========================================================================
print("\n-- bez lazika, reload w trakcie testu --")
-- ===========================================================================
wl.lazik = nil
linie({ MGLA, MEDRZEC, WITAJ })
ok(M.stan ~= nil and #dzwieki == 1, "brak modulu lazika - alarm i tak idzie")
-- "reload": stan modulu przepada, test w grze trwa dalej
M.koniec(true); M.stan = nil
wyczysc()
linie({ "Tajemniczy surowy medrzec mowi: Jaki kolor ma slonce?", PAMIETAJ })
ok(M.stan ~= nil and M.stan.zaangazowany, "pytanie bez stanu (po reloadzie) - stan wraca, bez alarmu")
rowne(#dzwieki, 0, "  ...i bez dzwieku")
zero()

-- ===========================================================================
print("\n-- nikt nie odpowiada przez " .. M.MAKS_S / 60 .. " min --")
-- ===========================================================================
lazik(false)
linie({ MEDRZEC, WITAJ })
tyknij(M.MAKS_S + M.POWTORZ_S)
ok(tekstEkranu():find("przestaje dzwonic", 1, true) ~= nil, "po " .. M.MAKS_S / 60 .. " min: 'przestaje dzwonic'")
local ile = #dzwieki
rowne(ile, 1 + M.MAKS_S / M.POWTORZ_S - 1, "  ...dzwonek co " .. M.POWTORZ_S .. " s do konca")
rowne(#timery, 0, "  ...potem zadnego timera")
wyczysc()
linie({ MEDRZEC, WITAJ })
rowne(#dzwieki, 1, "kolejna wizyta po " .. M.MAKS_S / 60 .. " min to NOWY alarm")
zero()

-- ===========================================================================
print("\n-- medrzec cisza --")
-- ===========================================================================
lazik(false)
linie({ MEDRZEC, WITAJ })
wyczysc()
_G.matches = { "medrzec cisza", "cisza" }
aliasy["^medrzec (test|cisza)$"]()
_G.matches = nil
ok(tekstEkranu():find("wyciszone", 1, true) ~= nil, "'medrzec cisza' - wyciszone")
tyknij(M.POWTORZ_S * 4)
rowne(#dzwieki, 0, "  ...i nie dzwoni")
linia(OBLANE)
ok(tekstEkranu():find("OBLANE", 1, true) ~= nil, "  ...ale wynik testu dalej mowi")
wyczysc()
_G.matches = { "medrzec cisza", "cisza" }
aliasy["^medrzec (test|cisza)$"]()
_G.matches = nil
ok(tekstEkranu():find("medrca nie ma", 1, true) ~= nil, "'medrzec cisza' bez medrca - mowi, ze nie ma czego")
zero()

-- ===========================================================================
print("\n-- medrzec test --")
-- ===========================================================================
lazik(true, "exp")
_G.matches = { "medrzec test", "test" }
aliasy["^medrzec (test|cisza)$"]()
_G.matches = nil
ekran = tekstEkranu()
ok(ekran:find(W.rozstrzel("MEDRZEC"), 1, true) ~= nil and ekran:find("alarm na probe", 1, true) ~= nil,
   "'medrzec test' rysuje ramke na probe")
rowne(#dzwieki, 1, "  ...dzwiek raz")
rowne(#dymki, 1, "  ...dymek")
rowne(#migniecia, 1, "  ...miganie")
rowne(#zatrzymania, 0, "  ...lazik NIE staje")
ok(M.stan == nil and #timery == 0, "  ...bez stanu testu i bez powtorek")
-- plik dzwieku, ktorego nie ma
local stare = M.DZWIEKI
M.DZWIEKI = { "C:/nie/ma/takiego/pliku.wav" }
wyczysc()
_G.matches = { "medrzec test", "test" }
aliasy["^medrzec (test|cisza)$"]()
_G.matches = nil
rowne(#dzwieki, 0, "brak pliku: nie wolamy playSoundFile")
ok(tekstEkranu():find("dzwiek nie zagral", 1, true) ~= nil, "  ...i mowimy to wprost")
M.DZWIEKI = stare
M.dzwiek = nil
-- playSoundFile odrzuca plik ("nil, komunikat")
local prawdziwy = playSoundFile
playSoundFile = function() return nil, "<plik> nie istnieje" end
wyczysc()
_G.matches = { "medrzec test", "test" }
aliasy["^medrzec (test|cisza)$"]()
_G.matches = nil
ok(tekstEkranu():find("Mudlet odrzucil plik", 1, true) ~= nil, "'nil, komunikat' z playSoundFile = nie zagralo")
ok(not table.concat(wypisane):find("<plik>", 1, true), "  ...komunikat bez '<' (cecho)")
-- glosnosc jako drugi argument odrzucona bledem Lua -> druga proba sama nazwa
local proby = {}
playSoundFile = function(nazwa, glosnosc)
  proby[#proby + 1] = glosnosc == nil and "sama nazwa" or "z glosnoscia"
  if glosnosc ~= nil then error("playSoundFile: bad argument #2") end
  return true
end
wyczysc()
ok(M.zadzwon() == true, "blad przy glosnosci -> druga proba sama nazwa pliku i gra")
rowne(table.concat(proby, ", "), "z glosnoscia, sama nazwa", "  ...dokladnie w tej kolejnosci")
playSoundFile = prawdziwy
zero()

-- ===========================================================================
print("\n-- karta --")
-- ===========================================================================
lazik(false)
linie({ MEDRZEC, WITAJ, PAMIETAJ, OBLANE })
wyczysc()
aliasy["^medrzec$"]()
ekran = tekstEkranu()
ok(ekran:find(W.rozstrzel("MEDRZEC"), 1, true) ~= nil, "'medrzec' rysuje karte")
ok(ekran:find("popros medrca o pytanie", 1, true) ~= nil, "  ...ze sciagawka")
ok(ekran:find(M.dzwiek or "?", 1, true) ~= nil, "  ...z plikiem dzwieku")
ok(ekran:find("OBLANY", 1, true) ~= nil, "  ...i wynikiem z tej sesji")
linie({ MEDRZEC, WITAJ })
wyczysc()
aliasy["^medrzec$"]()
ok(tekstEkranu():find("TEST TRWA", 1, true) ~= nil, "w trakcie testu karta mowi 'TEST TRWA'")
zero()

-- ===========================================================================
print("\n-- automatyczny gornik kuje, a gracza nie ma (07.10.2026) --")
-- ===========================================================================
-- Gornik na niby: tylko to, czego modul dotyka (stan.aktywny, zatrzymaj).
local zatrzymanGornik = {}
wl.gornik = { stan = { aktywny = true }, zatrzymaj = function(powod)
  zatrzymanGornik[#zatrzymanGornik + 1] = powod
  wl.gornik.stan.aktywny = false
  return true
end }
lazik(false)
wyczysc()
linia(MGLA)
linia(MEDRZEC)
rowne(#zatrzymanGornik, 1, "test antybotowy zatrzymuje gornika")
ok(zatrzymanGornik[1] and zatrzymanGornik[1]:find("medrzec", 1, true) ~= nil, "  ...z powodem 'medrzec'")
ok(tekstEkranu():find("gornik start", 1, true) ~= nil, "  ...a ramka mowi, jak go wznowic")
rowne(#zatrzymania, 0, "  lazik nie chodzil - jego nie ruszamy")
wl.gornik = nil
zero()

-- ===========================================================================
print("\n-- automatyczny drwal scina, a gracza nie ma (07.10.2026) --")
-- ===========================================================================
local zatrzymanDrwal = {}
wl.drwal = { stan = { aktywny = true }, zatrzymaj = function(powod)
  zatrzymanDrwal[#zatrzymanDrwal + 1] = powod
  wl.drwal.stan.aktywny = false
  return true
end }
lazik(false)
wyczysc()
linia(MGLA)
linia(MEDRZEC)
rowne(#zatrzymanDrwal, 1, "test antybotowy zatrzymuje drwala")
ok(zatrzymanDrwal[1] and zatrzymanDrwal[1]:find("medrzec", 1, true) ~= nil, "  ...z powodem 'medrzec'")
ok(tekstEkranu():find("drwal tutaj / drwal start", 1, true) ~= nil, "  ...a ramka mowi, jak go wznowic")
wl.drwal = nil
zero()

-- ===========================================================================
print("\n-- do gry nic --")
-- ===========================================================================
rowne(wyslaneRazem, 0, "przez caly test modul nie wyslal do gry ani jednej komendy")

-- ===========================================================================
-- Podsumowanie
-- ===========================================================================
print("")
if #failures > 0 then
  print("NIEZALICZONE (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY MEDRCA ZALICZONE")
