-- Test WZORCOW, nie funkcji pod nimi.
--
-- DLACZEGO TEN PLIK POWSTAL
-- -------------------------
-- Log z gry z 11.09.2026 pokazal usterke, ktorej caly dotychczasowy zestaw
-- testow nie mial szansy zlapac. Galaz rytualu pogrzebowego w wl.lup byla
-- napisana, otestowana (tools/tests/lup.lua) i opisana w commicie - a w grze
-- nie odpalila ANI RAZU przy dwunastu rytualach. Powod: trigger mial wzorzec
-- "^[> ]*(?:Cialo |Bierzesz )", a rytual zaczyna sie od "Z namaszczeniem".
-- Testy wolaly wl.lup.linia() wprost, z pominieciem wzorca, wiec przechodzily.
--
-- Ten plik zamyka te dziure: sprawdza, ze PRAWDZIWE linie z gry sa objete
-- przez wzorce, ktore naprawde zostaly zarejestrowane. Wzorce dopasowuje
-- tools/tests/zaslepka_rex.lua - tlumacz waskiego podzbioru PCRE, ktory na
-- wszystkim spoza podzbioru wywala blad zamiast zgadywac.
--
-- Wszystkie linie ponizej sa przepisane DOSLOWNIE z logu
-- profiles/Warlock/log/2026-09-11#20-20-56.txt, po zlozeniu linii logicznych
-- (tools/rozwin_log.py). Numer w komentarzu to pierwsza linia fizyczna.

local BASE = "e:/programy/Warlock-scripts"
local failures = {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end
local function rowne(a, b, msg)
  ok(a == b, msg .. "  (dostalem: " .. string.format("%q", tostring(a)) .. ")")
end

-- --- srodowisko -------------------------------------------------------------

function cecho() end
function expandAlias() end
function send() end
function deleteLine() end
function selectString() end
function setFgColor() end
function resetFormat() end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempAlias", "tempRegexTrigger", "tempTrigger", "tempBeginOfLineTrigger",
                     "tempExactMatchTrigger", "tempComplexRegexTrigger", "tempTimer",
                     "registerAnonymousEventHandler" }) do _G[n] = newId end
for _, n in ipairs({ "killTrigger", "killAlias", "killKey", "killTimer",
                     "killAnonymousEventHandler" }) do _G[n] = function() return true end end

assert(loadfile(BASE .. "/tools/tests/zaslepka_rex.lua"))()()   -- instaluje rex_pcre
assert(loadfile(BASE .. "/tools/tests/zaslepka_db.lua"))()()    -- instaluje db

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
wl.stats = {}
wl.problems = {}
wl.loadId = 1

assert(loadfile(BASE .. "/modules/core.lua"))()(wl)

-- Sanity zaslepki: bez tego caly plik moglby "przechodzic" dlatego, ze
-- dopasowanie nie dziala wcale. Krok, ktory przechodzi dlatego, ze cos nie
-- dziala, jest gorszy niz brak kroku.
ok(wl.pasuje("regex", "^[> ]*Zabiles (.+)\\.$", "Zabiles goblina.") == true,
   "zaslepka rex dopasowuje wzorzec, ktory ma trafic")
ok(wl.pasuje("regex", "^[> ]*Zabiles (.+)\\.$", "Gorzom zabil goblina.") == false,
   "zaslepka rex odrzuca wzorzec, ktory trafic nie ma")

-- --- przechwycenie rejestracji ---------------------------------------------

local zarejestrowane = {}     -- { path, name, patterns }

local prawdziwyTrigger = wl.trigger
wl.trigger = function(spec)
  zarejestrowane[#zarejestrowane + 1] =
    { path = spec.path, name = spec.name, patterns = spec.patterns or {},
      sample = spec.sample }
  return prawdziwyTrigger(spec)
end

-- Ladujemy DOKLADNIE to, co laduje gra - z modules/enabled.lua, a nie z listy
-- przepisanej tutaj recznie. Inaczej nowy modul wchodzilby do gry nieobjety
-- tym testem i nikt by tego nie zauwazyl.
for _, sciezka in ipairs(assert(loadfile(BASE .. "/modules/enabled.lua"))()) do
  local modul = assert(loadfile(BASE .. "/modules/" .. sciezka))()
  modul(wl)
  if sciezka == "wspolne/bloki.lua" then
    -- Nasluchy blokow nie tworza wlasnego triggera (dziela jeden staly
    -- podajnik), ale ich wzorzec startowy jest tak samo wzorcem i tak samo
    -- moze sie rozminac z gra. Lapiemy go tak samo.
    local prawdziwyNasluch = wl.blok.nasluchuj
    wl.blok.nasluchuj = function(spec)
      zarejestrowane[#zarejestrowane + 1] =
        { path = "/nowe/blok/" .. tostring(spec.nazwa), name = spec.nazwa,
          patterns = { spec.od }, sample = spec.probka }
      return prawdziwyNasluch(spec)
    end
  end
end

ok(#zarejestrowane > 0, "cokolwiek sie zarejestrowalo")

-- --- pomocnicze -------------------------------------------------------------

local function lapie(wpis, linia)
  for _, p in ipairs(wpis.patterns) do
    if p and wl.pasuje(p[1], p[2], linia) == true then return true end
  end
  return false
end

local function ktoLapie(linia)
  local out = {}
  for _, w in ipairs(zarejestrowane) do
    if lapie(w, linia) then out[#out + 1] = w.name end
  end
  return out
end

-- Czy linia jest objeta przez element o danej nazwie?
local function objeta(nazwa, linia, opis)
  local znalezione = ktoLapie(linia)
  local trafil = false
  for _, n in ipairs(znalezione) do if n == nazwa then trafil = true end end
  ok(trafil, string.format("%s  [lapia: %s]", opis,
     #znalezione > 0 and table.concat(znalezione, ", ") or "NIKT"))
end

local function nieObjeta(nazwa, linia, opis)
  local trafil = false
  for _, n in ipairs(ktoLapie(linia)) do if n == nazwa then trafil = true end end
  ok(not trafil, opis)
end

-- ===========================================================================
print("\n-- lup: wszystkie cztery drogi maja wzorzec --")
-- ===========================================================================

-- fiz. 551, prompt doklejony przez serwer; cala ceremonia to JEDNA linia
-- logiczna (na ekranie rozbita na cztery).
objeta("lup-rytual",
  "> Z namaszczeniem zaczynasz pradawny rytual pogrzebowy. Wonnymi olejkami nacierasz cialo okrutnego dojrzalego hobgoblina rownoczesnie proszac Graama by ten w swej laskawosci przyjal ducha wydostajacego sie z ciala okrutnego dojrzalego hobgoblina i pokazal krainy wiecznej szczesliwosci. W miare postepowania rytualu cialo robi sie coraz bardziej eteryczne az w koncu znika.",
  "rytual pogrzebowy ma wzorzec (regresja: 12 rytualow bez reakcji, 11.09.2026)")

-- fiz. 4293
objeta("lup",
  "Cialo przebieglego muskularnego hobgoblina rozklada sie, pozostawiajac po sobie smetne resztki, w postaci drewnianej okutej tarczy, stalowego lekkiego helmu, stalowej ciezkiej kolczugi, wysokiej wojskowej pary butow, skorzanej wzmacnianej pary spodni, skorzanej prostej koszuli i krotkiej bojowej wloczni.",
  "rozklad ciala ma wzorzec")

-- fiz. 1557
objeta("lup", "Bierzesz stalowy lekki helm z ciala przebieglego doswiadczonego hobgoblina.",
  "lup z ciala ma wzorzec")

-- fiz. 15333 - z doklejonym promptem
objeta("lup", "> Bierzesz 77 srebrnych monet i dwanascie miedzianych monet z ciala wladczego dlugorekiego karla.",
  "lup z doklejonym promptem ma wzorzec")

-- ===========================================================================
print("\n-- podpowiedz po zabiciu: oba rodzaje zabic --")
-- ===========================================================================

-- fiz. 1515
objeta("zabicie", "Zabiles przebieglego doswiadczonego hobgoblina.",
  "wlasne zabicie")
objeta("zabicie", "> Zabiles przebieglego doswiadczonego hobgoblina.",
  "wlasne zabicie z doklejonym promptem")

-- fiz. 2283 - 15 z 73 zabic w sesji zrobil najemnik
objeta("zabicie", "Gorzom zabil dlugowlosego wychudzonego hobgoblina.",
  "zabicie najemnika (regresja: 20% zabic przechodzilo obok, 11.09.2026)")

-- Zdanie rytualu tez zawiera slowo "cialo", ale zabiciem nie jest.
nieObjeta("zabicie",
  "> Z namaszczeniem zaczynasz pradawny rytual pogrzebowy. Wonnymi olejkami nacierasz cialo okrutnego dojrzalego hobgoblina rownoczesnie proszac Graama.",
  "rytual nie udaje zabicia")

-- ===========================================================================
print("\n-- blok 'ocen' startuje na prawdziwej linii --")
-- ===========================================================================

-- fiz. 1552
objeta("ocen-przedmiot", "Starannie oceniasz stalowy lekki helm.",
  "blok ocen startuje")
objeta("ocen-przedmiot", "> Starannie oceniasz stalowy lekki helm.",
  "blok ocen startuje mimo doklejonego prompta")

-- ===========================================================================
print("\n-- kazdy wzorzec kotwiczony z lewej znosi prompt --")
-- ===========================================================================
-- W logu z 11.09.2026 prompt "> " byl doklejony do 359 linii, w tym do
-- czterech linii "Bierzesz". Wzorzec bez tej tolerancji lapie raz, a raz nie.

for _, w in ipairs(zarejestrowane) do
  for _, p in ipairs(w.patterns) do
    if p and p[1] == "regex" and p[2]:sub(1, 1) == "^" then
      ok(p[2]:sub(1, #"^[> ]*") == "^[> ]*",
         string.format("%s: wzorzec kotwiczony z lewej znosi prompt  (%s)", w.name, p[2]))
    end
  end
end

-- ===========================================================================
print("\n-- kazdy trigger ma probke --")
-- ===========================================================================
-- Probka to jedyne, co pozwala sprawdzic wzorzec przeciwko prawdziwej linii
-- z gry - i po niej chodzi tools/sprawdz_wzorce.py. Trigger bez probki jest
-- niesprawdzalny z obu stron.

for _, w in ipairs(zarejestrowane) do
  ok(type(w.sample) == "string" and w.sample ~= "",
     string.format("%s: ma probke", tostring(w.name)))
end

-- ===========================================================================
print("\n-- spis komend (to, co wypisuje 'indra') --")
-- ===========================================================================
-- Spis komend, ktory klamie, jest gorszy niz jego brak: gracz wpisuje cos,
-- czego nie ma, i mysli, ze zestaw jest zepsuty. Dlatego sprawdzamy tu spis,
-- a nie tylko to, ze aliasy sie zarejestrowaly.

ok(type(wl.komendy) == "table" and #wl.komendy > 0, "cokolwiek trafilo do spisu komend")

local widziane = {}
for _, k in ipairs(wl.komendy or {}) do
  ok(type(k.opis) == "string" and k.opis ~= "",
     string.format("komenda %s: ma opis", tostring(k.komenda)))
  ok(not widziane[k.komenda],
     string.format("komenda %s: nie powtarza sie w spisie", tostring(k.komenda)))
  widziane[k.komenda] = true

  -- Argument pisze sie w nawiasach KWADRATOWYCH. Ostre sa w cecho znacznikiem
  -- koloru - Mudlet zjadlby je bez sladu i gracz zobaczylby "zb" zamiast
  -- "zb [slowo]". Ta pomylka juz raz przeszla, stad ta asercja.
  ok(not tostring(k.komenda):find("<"),
     string.format("komenda %s: bez nawiasow ostrych (cecho zjada je jako kolor)",
                   tostring(k.komenda)))
  for _, p in ipairs(k.podkomendy or {}) do
    ok(not tostring(p[1]):find("<"),
       string.format("podkomenda %s: bez nawiasow ostrych", tostring(p[1])))
    ok(type(p[2]) == "string" and p[2] ~= "",
       string.format("podkomenda %s: ma opis", tostring(p[1])))
  end
end

local maSpis, golaIndra = false, false
for _, k in ipairs(wl.komendy or {}) do
  if k.komenda == "indra-pomoc" then maSpis = true end
  if k.komenda == "indra" then golaIndra = true end
end
ok(maSpis, "'indra-pomoc' jest w spisie - inaczej gracz nie ma jak go otworzyc")

-- Regresja z 12.09.2026: komenda nazwana po prostu "indra" uniemozliwila
-- zalogowanie sie do gry, bo Mudlet przepuszcza przez aliasy takze to, co
-- wpisujesz na ekranie logowania - a tam podaje sie imie postaci.
ok(not golaIndra, "zadna komenda nie nazywa sie samym imieniem postaci")

-- ===========================================================================
print("\n-- alarmy: kolory --")
-- ===========================================================================

ok(wl.alarmy ~= nil, "modul alarmow sie zaladowal")
if wl.alarmy then
  local zadane = nil
  local wybrano = false
  _G.selectCurrentLine = function() wybrano = true end
  _G.setFgColor = function(r, g, b) zadane = { r, g, b } end
  _G.resetFormat = function() end

  ok(wl.alarmy.podswietl("krytyczne"), "podswietlenie zglasza sukces")
  ok(wybrano, "podswietlenie wybiera CALA linie, nie fragment")
  rowne(zadane and zadane[1], 255, "krytyczne: skladowa czerwona na maksimum")
  ok(zadane and zadane[2] < 120 and zadane[3] < 120,
     "krytyczne: zielona i niebieska nisko, czyli to naprawde czerwony")

  wl.alarmy.podswietl("okazja")
  ok(zadane and zadane[2] > zadane[1], "okazja: dominuje zielona")

  ok(not wl.alarmy.podswietl("nie-ma-takiego"), "nieznany poziom nie koloruje niczego")

  -- Kazdy wpis listy musi miec poziom, dla ktorego istnieje kolor - inaczej
  -- alarm zarejestrowalby sie i po cichu nic nie robil.
  for _, w in ipairs(wl.alarmy.lista) do
    ok(wl.alarmy.kolory[w.poziom] ~= nil,
       string.format("alarm %s: poziom '%s' ma kolor", w.nazwa, tostring(w.poziom)))
  end

  _G.selectCurrentLine, _G.setFgColor, _G.resetFormat = nil, nil, nil
end

-- ===========================================================================
print("\n-- wzorce, ktorych zaslepka nie umie ocenic --")
-- ===========================================================================
-- Zaslepka PCRE celowo obsluguje waski podzbior i na reszcie zwraca "nie umiem
-- ocenic". To NIE jest cicha luka: wypisujemy je co do jednego, a sprawdza je
-- druga droga, mocniejsza:
--     lua5.1 tools/tests/dump_wzorce.lua | python tools/sprawdz_wzorce.py <log.txt>

local nieocenione = 0
for _, w in ipairs(zarejestrowane) do
  for _, p in ipairs(w.patterns) do
    if p and p[1] == "regex" and w.sample and wl.pasuje("regex", p[2], w.sample) == nil then
      nieocenione = nieocenione + 1
      print(string.format("  (poza podzbiorem) %s: %s", tostring(w.name), p[2]))
    end
  end
end
print(string.format("  razem poza podzbiorem zaslepki: %d - sprawdza je tools/sprawdz_wzorce.py",
                    nieocenione))

-- ===========================================================================
if #failures == 0 then
  print("\nWSZYSTKIE TESTY WZORCOW ZALICZONE")
else
  print("\nBLEDY (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  ZLE: " .. f) end
  os.exit(1)
end
