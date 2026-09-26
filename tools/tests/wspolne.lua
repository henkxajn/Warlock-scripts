-- Testy modulow wspolnych: wl.txt (narzedzia), wl.baza (silnik pamieciowy),
-- wl.blok (maszyna stanow), wl.pasuje (matcher w rdzeniu).
--
-- CZEGO TE TESTY NIE OBEJMUJA - i to jest swiadome:
--   * sciezki sqlite w wl.baza. Poza Mudletem nie ma globalnego db, wiec
--     warstwa wpada na silnik pamieciowy. Prawdziwy obieg sprawdza sie w grze
--     komenda  wl baza test  (ten sam zestaw krokow, inny silnik).
--   * dopasowywania PCRE. Bez rex_pcre wl.pasuje("regex", ...) zwraca nil
--     i tak to tutaj sprawdzamy. Wzorce regex dzialaja dopiero w Mudlecie.
--   * podlaczenia blokow do Mudleta (wl.blok.nasluchuj) - to wymaga
--     prawdziwych triggerow. Testowana jest maszyna stanow pod spodem,
--     czyli cala logika decyzyjna.

local BASE = "e:/programy/Warlock-scripts"
local failures = {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end
local function rowne(a, b, msg)
  ok(a == b, msg .. "  (dostalem: " .. string.format("%q", tostring(a)) .. ")")
end

-- --- zaslepki Mudleta -------------------------------------------------------
local nextId = 0
local function newId() nextId = nextId + 1 return nextId end
function cecho() end
function expandAlias() end
function tempAlias() return newId() end
function tempRegexTrigger() return newId() end
function tempTrigger() return newId() end
function tempBeginOfLineTrigger() return newId() end
function tempExactMatchTrigger() return newId() end
function tempComplexRegexTrigger() return newId() end
function tempKey() return newId() end
function killTrigger() return true end
function killAlias() return true end
function killKey() return true end
function registerAnonymousEventHandler() return newId() end
function killAnonymousEventHandler() return true end

-- --- rdzen + moduly ---------------------------------------------------------
local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {} }
wl.stats = {}
wl.problems = {}
wl.loadId = 1
assert(loadfile(BASE .. "/modules/core.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wspolne/narzedzia.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wspolne/baza.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wspolne/bloki.lua"))()(wl)

local txt = wl.txt

-- ===========================================================================
print("\n-- wl.txt: podstawy, odpornosc na nil --")
-- ===========================================================================
rowne(txt.trim(nil), "", "trim(nil) zwraca pusty tekst, nie wywala sie")
rowne(txt.trim("   miecz   "), "miecz", "trim obcina oba konce")
rowne(txt.trim(42), "42", "trim przyjmuje liczbe")
rowne(txt.stripAnsi("\27[1;32mzielony\27[0m"), "zielony", "stripAnsi zdejmuje kody SGR")
rowne(txt.stripTags("<red>miecz<reset>"), "miecz", "stripTags zdejmuje znaczniki Mudleta")
rowne(txt.nbsp("a\194\160b"), "a b", "nbsp zamienia twarda spacje na zwykla")
rowne(txt.squeeze("a   b \t c"), "a b c", "squeeze sklada biale znaki")

print("\n-- wl.txt: twarda spacja na brzegu (czego stary trim nie umial) --")
rowne(txt.clean("\194\160 miecz \194\160"), "miecz",
      "clean obcina brzeg zaczynajacy sie od twardej spacji")
ok(("\194\160 miecz"):gsub("^%s+", "") == "\194\160 miecz",
   "dla porownania: sam gsub %s+ twardej spacji NIE rusza")

print("\n-- wl.txt: clean nie rusza odstepow w srodku --")
rowne(txt.clean("<green>Miecz    dlugi\27[0m  "), "Miecz    dlugi",
      "kolumny w srodku linii zostaja (potrzebne przy parsowaniu 'ocen')")

-- ===========================================================================
print("\n-- wl.txt: polskie znaki, obie wielkosci liter --")
-- ===========================================================================
local ZMIJA = "\197\187mija"                      -- Zmija z wielkim Z z kropka
local ZDZBLO = "\197\186d\197\186b\197\130o"      -- zdzblo, same male
rowne(txt.ascii(ZDZBLO), "zdzblo", "ascii: male polskie litery")
rowne(txt.ascii(ZMIJA), "Zmija", "ascii: WIELKA polska litera tez")
rowne(txt.male(ZMIJA), "\197\188mija", "male: wielka polska litera na mala, z zachowaniem ogonka")

print("\n-- wl.txt: norm - to jest ta poprawka wzgledem starego normPL --")
rowne(txt.norm("  " .. ZMIJA .. "   LE\197\154NA  "), "zmija lesna",
      "norm sklada do klucza: ASCII + male + pojedyncze spacje")
-- Stara kolejnosc (:lower() przed podmiana liter) gubila wielkie znaki:
local poStaremu = ZMIJA:lower():gsub("\197\188", "z")
ok(poStaremu ~= "zmija",
   "dowod bledu w starym normPL: ta sama nazwa wychodzila jako "
   .. string.format("%q", poStaremu))

-- ===========================================================================
print("\n-- wl.txt: pusta i split --")
-- ===========================================================================
ok(txt.pusta("  <green>  \27[0m "), "pusta(): linia z samych kolorow i spacji jest pusta")
ok(not txt.pusta("x"), "pusta(): linia z trescia nie jest pusta")
ok(txt.pusta(nil), "pusta(nil) = true")

local s = txt.split("miecz, tarcza ,  helm", ",")
ok(#s == 3 and s[1] == "miecz" and s[2] == "tarcza" and s[3] == "helm",
   "split tnie i przycina kazdy kawalek")
ok(#txt.split("", ",") == 0, "split pustego tekstu = pusta lista")
ok(#txt.split("   ", ",") == 0, "split samych spacji = pusta lista")
ok(#txt.split("a,,b", ",") == 2, "split pomija puste kawalki")
local jeden = txt.split("abc", "")
ok(#jeden == 1 and jeden[1] == "abc", "split z pustym separatorem nie zapetla sie")

-- ===========================================================================
print("\n-- wl.pasuje: matcher rdzenia --")
-- ===========================================================================
ok(wl.pasuje("substring", "ziol", "zrywasz ziola") == true, "substring w srodku linii")
ok(wl.pasuje("substring", "xyz", "zrywasz ziola") == false, "substring bez trafienia")
ok(wl.pasuje("begin", "Zrywasz", "Zrywasz ziola") == true, "begin od poczatku linii")
ok(wl.pasuje("begin", "rywasz", "Zrywasz ziola") == false, "begin nie lapie w srodku")
ok(wl.pasuje("exact", "Zrywasz", "Zrywasz") == true, "exact")
ok(wl.pasuje("exact", "Zrywasz", "Zrywasz ziola") == false, "exact nie lapie dluzszej linii")
ok(wl.pasuje("regex", "^Zrywasz", "Zrywasz ziola") == nil,
   "regex bez rex_pcre zwraca nil, czyli 'nie umiem ocenic' - a nie ciche false")
ok(wl.pasuje("cos innego", "x", "x") == nil, "nieznany typ wzorca zwraca nil")

-- ===========================================================================
print("\n-- wl.baza: silnik pamieciowy --")
-- ===========================================================================
rowne(wl.baza.silnik(), "pamiec", "poza Mudletem baza chodzi na pamieci")

print("\n   (ten sam zestaw krokow, ktory w grze robi 'wl baza test')")
for _, k in ipairs(wl.baza.samosprawdzenie()) do
  ok(k.ok, "samosprawdzenie: " .. k.opis)
end

print("\n-- wl.baza: dodaj vs zapisz --")
local log = wl.baza.otworz{
  nazwa = "test_log", tabela = "wpisy",
  pola = { co = "", ile = 0, kiedy = wl.baza.CZAS },
}
log:usun({})
log:dodaj{ co = "miecz" }
log:dodaj{ co = "miecz" }
ok(log:ile() == 2, "dodaj zawsze robi nowy wiersz (log zdarzen)")
rowne(log:jeden{ co = "miecz" }.ile, 0, "brakujace pole dostaje wartosc domyslna ze schematu")
ok(tostring(log:jeden{ co = "miecz" }.kiedy) ~= "", "pole CZAS wypelnia sie samo")

local katalog = wl.baza.otworz{
  nazwa = "test_kat", tabela = "moby",
  pola = { nazwa = "", opis = "", poziom = 0 },
  klucz = { "nazwa" },
}
katalog:usun({})
katalog:zapisz{ nazwa = "zmija", opis = "pierwszy", poziom = 3 }
katalog:zapisz{ nazwa = "zmija", opis = "drugi" }
ok(katalog:ile() == 1, "zapisz z kluczem nadpisuje zamiast dokladac")
local m = katalog:jeden{ nazwa = "zmija" }
rowne(m.opis, "drugi", "nadpisane pole ma nowa wartosc")
rowne(m.poziom, 3, "pole nieprzekazane przy nadpisaniu ZOSTAJE bez zmian")

print("\n-- wl.baza: ten sam uchwyt przy powtornym otwarciu --")
ok(wl.baza.otworz{ nazwa = "test_kat", tabela = "moby",
                   pola = { nazwa = "" } } == katalog,
   "otworz tej samej tabeli zwraca ten sam uchwyt")

-- ===========================================================================
print("\n-- wl.blok: maszyna stanow --")
-- ===========================================================================
local function zbierz(spec, linie)
  local wynik = {}
  spec.gotowe = function(l, powod) wynik[#wynik + 1] = { linie = l, powod = powod } end
  local z = wl.blok.zbieracz(spec)
  local zdarzenia = {}
  for _, l in ipairs(linie) do zdarzenia[#zdarzenia + 1] = z:linia(l) or "-" end
  return wynik, zdarzenia, z
end

local wynik, zdarzenia = zbierz(
  { nazwa = "ocen", od = { "begin", "Oceniasz" } },
  { "cos przed", "Oceniasz miecz.", "Jest ostry.", "Wazy duzo.", "", "cos po" })

rowne(table.concat(zdarzenia, " "), "- start zbieram zbieram koniec -",
      "kolejnosc zdarzen: nic / start / zbieram / koniec / nic")
ok(#wynik == 1, "obsluga zawolana dokladnie raz")
rowne(wynik[1].powod, "koniec", "powod zamkniecia: koniec")
rowne(table.concat(wynik[1].linie, " | "), "Oceniasz miecz. | Jest ostry. | Wazy duzo.",
      "blok zawiera linie startowa i tresc, bez pustej konczacej")

print("\n-- wl.blok: zStartem / zKoncem --")
local w2 = zbierz(
  { nazwa = "b", od = { "begin", "START" }, zStartem = false, zKoncem = true },
  { "START", "tresc", "" })
rowne(table.concat(w2[1].linie, "|"), "tresc|", "zStartem=false i zKoncem=true zmieniaja brzegi bloku")

print("\n-- wl.blok: wlasny wzorzec konca --")
local w3 = zbierz(
  { nazwa = "b", od = { "begin", "START" }, koniec = { "begin", "KONIEC" } },
  { "START", "a", "b", "KONIEC", "c" })
rowne(table.concat(w3[1].linie, "|"), "START|a|b", "koniec moze byc dowolnym wzorcem, nie tylko pusta linia")

print("\n-- wl.blok: bezpiecznik na niedomkniety blok --")
local w4, z4 = zbierz(
  { nazwa = "b", od = { "begin", "START" }, koniec = { "begin", "NIGDY" }, limit = 3 },
  { "START", "a", "b", "c", "d" })
ok(#w4 == 1, "blok bez linii konczacej zamyka sie sam")
rowne(w4[1].powod, "limit", "powod zamkniecia: limit")
ok(#w4[1].linie == 3, "limit liczy linie w buforze - RAZEM z linia startowa")
rowne(table.concat(z4, " "), "start zbieram limit - -",
      "po zamknieciu z limitu kolejne linie juz nie wpadaja")

print("\n-- wl.blok: powtorny start w trakcie --")
local w5 = zbierz(
  { nazwa = "b", od = { "begin", "START" } },
  { "START", "a", "START", "b", "" })
rowne(table.concat(w5[1].linie, "|"), "START|a|START|b",
   "domyslnie powtorny START to zwykla linia tresci")
local w6 = zbierz(
  { nazwa = "b", od = { "begin", "START" }, restart = true },
  { "START", "a", "START", "b", "" })
rowne(table.concat(w6[1].linie, "|"), "START|b", "restart=true zaczyna blok od nowa")

print("\n-- wl.blok: linie trafiaja do bufora oczyszczone --")
local w7 = zbierz(
  { nazwa = "b", od = { "begin", "START" } },
  { "START", "<red>  \27[0mmiecz  ", "" })
rowne(w7[1].linie[2], "miecz", "domyslnie linia idzie przez wl.txt.clean")
local w8 = zbierz(
  { nazwa = "b", od = { "begin", "START" }, surowe = true },
  { "START", "<red>miecz", "" })
rowne(w8[1].linie[2], "<red>miecz", "surowe=true zostawia linie nietknieta")

print("\n-- wl.blok: przerwij nie wola obslugi --")
local przerwane = 0
local z9 = wl.blok.zbieracz{ nazwa = "b", od = { "begin", "START" },
                             gotowe = function() przerwane = przerwane + 1 end }
z9:linia("START")
ok(z9:aktywny(), "po linii startowej zbieracz jest aktywny")
z9:przerwij()
ok(not z9:aktywny() and przerwane == 0, "przerwij czysci stan i NIE wola obslugi")

print("\n-- wl.blok: wzorzec jako funkcja --")
local w10 = zbierz(
  { nazwa = "b",
    od = function(l) return l:find("^%[") ~= nil end,
    koniec = function(l) return l:find("^%]") ~= nil end },
  { "x", "[otwarcie", "tresc", "]zamkniecie", "y" })
rowne(table.concat(w10[1].linie, "|"), "[otwarcie|tresc", "wzorzec moze byc zwykla funkcja")

-- ===========================================================================
print("\n-- wl.blok.nasluchuj: podlaczenie do Mudleta (mini-symulator) --")
-- ===========================================================================
-- Zaslepki wyzej tylko zliczaly wywolania. Tutaj podmieniamy je na maly
-- symulator, ktory naprawde trzyma zywe triggery i podaje im linie - zeby
-- sprawdzic to, czego czysta maszyna stanow nie obejmuje: cykl zycia triggera
-- zbierajacego i strażnika linii startowej.
--
-- Symulator celowo odtwarza gorszy przypadek: trigger dolozony w trakcie
-- obslugi linii dostaje TE SAMA linie jeszcze raz. Jesli wl.blok tego nie
-- pilnuje, linia startowa wpadnie do bufora dwa razy.

local zywe = {}          -- kolejnosc ma znaczenie: nowe ida na koniec
local nrBiezacy = 0

-- Zaslepki timerow odwzorowuja KONTRAKT Mudleta, nie wygode naszego kodu:
--   "Deletes a tempTimer. Use the Timer ID returned by tempTimer() as name
--    parameter. ID is a string and not a number."   (CoreMudlet.lua 4.19.1)
-- Podanie liczby nic nie ubija i NIE zglasza bledu - wiec zaslepka musi
-- zachowac sie tak samo, inaczej przepusci dokladnie ten blad, ktory raz juz
-- uciął blok "ocen" w polowie (timer zalozony po linii startowej nigdy nie
-- ginal i zamykal blok 400 ms pozniej, przed statystykami).
local timery, zleKasowaneTimery = {}, 0
function tempTimer(sekundy, fn)
  local id = newId()
  timery[id] = { sekundy = sekundy, fn = fn }
  return id
end
function killTimer(id)
  if type(id) ~= "string" then
    zleKasowaneTimery = zleKasowaneTimery + 1
    return false                       -- tak samo cicho jak Mudlet
  end
  local n = tonumber(id)
  if n == nil or timery[n] == nil then return false end
  timery[n] = nil
  return true
end
local function ileZywychTimerow()
  local i = 0
  for _ in pairs(timery) do i = i + 1 end
  return i
end
local function odpalTimery()
  local doOdpalenia = {}
  for id, t in pairs(timery) do doOdpalenia[#doOdpalenia + 1] = { id = id, fn = t.fn } end
  timery = {}
  for _, t in ipairs(doOdpalenia) do t.fn() end
end

local function rejestruj(rodzaj, wzorzec, fn)
  local id = newId()
  zywe[#zywe + 1] = { id = id, rodzaj = rodzaj, wzorzec = wzorzec, fn = fn }
  return id
end

function tempBeginOfLineTrigger(p, c) return rejestruj("begin", p, c) end
function tempRegexTrigger(p, c) return rejestruj("regex", p, c) end
function tempTrigger(p, c) return rejestruj("substring", p, c) end
function tempExactMatchTrigger(p, c) return rejestruj("exact", p, c) end
function killTrigger(id)
  id = tonumber(id)
  for i = #zywe, 1, -1 do
    if zywe[i].id == id then table.remove(zywe, i); return true end
  end
  return false
end
function getLineNumber() return nrBiezacy end

local function pasujeWSymulatorze(t, linia)
  -- "^" to wzorzec triggera zbierajacego - w PCRE lapie kazda linie.
  if t.rodzaj == "regex" then
    if t.wzorzec == "^" then return true end
    return string.find(linia, t.wzorzec) ~= nil    -- uproszczenie: wzorzec Lua
  end
  return wl.pasuje(t.rodzaj, t.wzorzec, linia) == true
end

local function podaj(linia)
  nrBiezacy = nrBiezacy + 1
  _G.line = linia
  local i = 1
  while i <= #zywe do            -- #zywe czytane za kazdym razem: nowe TEZ dostana te linie
    local t = zywe[i]
    if pasujeWSymulatorze(t, linia) then t.fn() end
    if zywe[i] == t then i = i + 1 end   -- trigger ubity w trakcie: nie przeskakuj
  end
end

local przechwycone = {}
local zywychPrzed = #zywe
local sluch = wl.blok.nasluchuj{
  nazwa = "ocen",
  od = { "begin", "Oceniasz" },
  probka = "Oceniasz miecz dlugi.",
  gotowe = function(linie, powod)
    przechwycone[#przechwycone + 1] = { linie = linie, powod = powod }
  end,
}
ok(sluch ~= nil, "nasluchuj zarejestrowal sie i zwrocil zbieracz")
rowne(#zywe, zywychPrzed + 1, "caly nasluch to JEDEN staly trigger (podajnik linii)")
local poRejestracji = #zywe

-- Drugi nasluch nie tworzy drugiego triggera - dzieli ten sam podajnik.
local drugiNasluch = wl.blok.nasluchuj{
  nazwa = "drugi", od = { "begin", "INNY" }, probka = "INNY cos",
  gotowe = function() end,
}
ok(drugiNasluch ~= nil, "drugi nasluch zarejestrowany")
rowne(#zywe, poRejestracji, "drugi nasluch NIE doklada triggera - podajnik jest wspolny")

podaj("nic ciekawego")
rowne(#zywe, poRejestracji, "zwykla linia niczego nie tworzy ani nie ubija")

podaj("Oceniasz miecz dlugi.")
ok(sluch:aktywny(), "zbieracz jest w stanie 'zbiera'")
rowne(#zywe, poRejestracji, "start bloku tez nie rusza triggerow")

podaj("Jest bardzo ostry.")
podaj("Wazy niewiele.")
podaj("")

rowne(#przechwycone, 1, "obsluga bloku zawolana raz")
rowne(table.concat(przechwycone[1].linie, " | "),
      "Oceniasz miecz dlugi. | Jest bardzo ostry. | Wazy niewiele.",
      "linia startowa trafia do bufora DOKLADNIE raz")

print("\n-- wl.blok.nasluchuj: DRUGI blok lapie KOMPLET linii --")
-- Regresja na bledzie z gry: drugi z kolei "ocen" zlapal JEDNA linie i sie
-- zamknal. Winna byla poprzednia konstrukcja - trigger zbierajacy tworzony
-- i ubijany przy kazdym bloku, plus straznik numeru linii startowej.
podaj("Oceniasz tarcze.")
podaj("Jest ciezka.")
podaj("Ma debowe okucia.")
podaj("")
rowne(#przechwycone, 2, "drugi blok tez sie lapie")
rowne(table.concat(przechwycone[2].linie, " | "),
      "Oceniasz tarcze. | Jest ciezka. | Ma debowe okucia.",
      "i ma WSZYSTKIE swoje linie, nie tylko startowa")

print("\n-- trzy kolejne bloki pod rzad --")
for i = 1, 3 do
  podaj("Oceniasz przedmiot numer " .. i .. ".")
  podaj("opis " .. i)
  podaj("")
end
rowne(#przechwycone, 5, "piec blokow pod rzad, zaden nie zgubiony")
rowne(#przechwycone[5].linie, 2, "ostatni ma komplet linii")
rowne(#zywe, poRejestracji, "przez caly czas zyje tylko podajnik")
rowne(#wl.ids.triggers, 1, "i tylko on siedzi w rejestrze sprzatania")

print("\n-- wl.blok.nasluchuj: domkniecie po ciszy (bezczynnoscMs) --")
-- To jest regresja na bledzie, ktory w grze ucial blok "ocen" tuz przed
-- statystykami: killTimer dostawal LICZBE zamiast stringa, wiec nie ubijal
-- niczego, a najstarszy timer zamykal blok po czasie liczonym od linii
-- startowej, a nie od ostatniej.
local przezCisze = {}
local sluchCisza = wl.blok.nasluchuj{
  nazwa = "cisza",
  od = { "begin", "OCEN" },
  probka = "OCEN cos",
  koniec = false,              -- zaden wzorzec nie konczy - tylko cisza
  restart = true,
  bezczynnoscMs = 400,
  gotowe = function(linie, powod)
    przezCisze[#przezCisze + 1] = { linie = linie, powod = powod }
  end,
}
ok(sluchCisza ~= nil, "nasluch z domknieciem po ciszy zarejestrowany")

zleKasowaneTimery = 0
podaj("OCEN miecz")
rowne(ileZywychTimerow(), 1, "po linii startowej zyje DOKLADNIE jeden timer")
podaj("opis raz")
podaj("opis dwa")
podaj("")
podaj("statystyki tutaj")
rowne(ileZywychTimerow(), 1,
      "po czterech kolejnych liniach NADAL jeden timer - kazdy nowy ubija poprzedni")
rowne(zleKasowaneTimery, 0,
      "killTimer ani razu nie dostal liczby zamiast stringa")
rowne(#przezCisze, 0, "blok jeszcze otwarty, bo linie wciaz przychodza")

odpalTimery()
rowne(#przezCisze, 1, "cisza domknela blok")
rowne(przezCisze[1].powod, "cisza", "powod zamkniecia")
rowne(table.concat(przezCisze[1].linie, "|"), "OCEN miecz|opis raz|opis dwa||statystyki tutaj",
      "w bloku sa WSZYSTKIE linie, lacznie z ta po pustej - to jest ta regresja")
rowne(ileZywychTimerow(), 0, "po domknieciu nie zostaje zaden timer")

print("\n-- wl.blok.nasluchuj: blad w obsludze nie zostawia wiszacego triggera --")
local zly = wl.blok.nasluchuj{
  nazwa = "zly", od = { "begin", "BUM" }, probka = "BUM",
  gotowe = function() error("celowy blad") end,
}
local przedBum = #zywe
wl.problems = {}
podaj("BUM")
podaj("")
rowne(#zywe, przedBum, "trigger zbierajacy ubity mimo bledu w obsludze")
ok(#wl.problems == 1, "blad w obsludze zglaszany przez wl.warn, nie przemilczany")
ok(not zly:aktywny(), "zbieracz wrocil do stanu spoczynku")

-- ===========================================================================
print("\n-- wl.baza na zaslepce db: Mudleta (kontrakt sqlite) --")
-- ===========================================================================
-- Silnik pamieciowy przechodzil wszystko, a w grze baza wywrocila sie na
-- sqlite: odczyt BEZ kryteriow zwracal zero wierszy. Powod byl w kontrakcie
-- db:, nie w naszej warstwie - wiec od teraz testujemy tez przeciwko
-- zaslepce odwzorowujacej ten kontrakt (tools/tests/zaslepka_db.lua).

local instalujDb = assert(loadfile(BASE .. "/tools/tests/zaslepka_db.lua"))()
instalujDb()
assert(loadfile(BASE .. "/modules/wspolne/baza.lua"))()(wl)   -- przeladuj: niech wykryje db

rowne(wl.baza.silnik(), "sqlite", "modul wykryl warstwe db: i przeszedl na nia")

for _, k in ipairs(wl.baza.samosprawdzenie()) do
  ok(k.ok, "sqlite: " .. k.opis)
end

print("\n-- regresja: pusta lista warunkow nie moze trafic do db:fetch --")
local reg = wl.baza.otworz{ nazwa = "regresja", tabela = "r", pola = { a = "" } }
reg:dodaj{ a = "x" }
reg:dodaj{ a = "y" }
ok(#reg:wszystko() == 2, "odczyt bez kryteriow zwraca WSZYSTKIE wiersze")
ok(reg:ile() == 2, "ile() bez kryteriow liczy wszystkie wiersze")
ok(reg:usun({}) == 2 and reg:ile() == 0, "usun({}) kasuje wszystko i zwraca liczbe")

-- Dowod, ze zaslepka faktycznie odtwarza pulapke, na ktorej to pekalo:
ok(db:fetch(reg.arkusz, {}) == nil,
   "dowod pulapki: db:fetch z PUSTA tablica warunkow zwraca nil (WHERE ())")
ok(db:fetch(reg.arkusz) ~= nil,
   "dowod poprawki: db:fetch bez drugiego argumentu zwraca wiersze")

-- ===========================================================================
print("\n-- regresja: KILKA TABEL w jednej bazie (db:create wymazuje schemat) --")
-- ===========================================================================
-- db:create(nazwa, arkusze) robi `db.__schema[nazwa] = {}` i wpisuje tylko te
-- arkusze, ktore dostal (DB.lua 4.19.1, linia 452). Drugie otworz() na tej
-- samej bazie zabieralo wiec schemat pierwszej tabeli, a jej pierwsze uzycie
-- KOLUMNY wywalalo sie w metatabeli arkusza:
--     DB.lua:1638: attempt to index field '?' (a nil value)
-- Objawy w grze (26.09.2026): "lazik exp cele" i "lazik exp start" umieraly bez
-- slowa (trzy tabele w bazie wlexp), a `L.ustaw` lazika po cichu nie zapisywal
-- nic (baza wllazik: `ustawienia` + `mapa`, zero wierszy w ustawieniach przy
-- 1586 lokacjach w mapie). Odczyt "wszystko" jeszcze dzialal, bo db:fetch bez
-- warunkow nie tyka kolumn - dlatego blad byl niewidoczny przy ladowaniu.
local pierwsza = wl.baza.otworz{ nazwa = "wielotabela", tabela = "ustawienia",
                                 pola = { klucz = "", wartosc = "" }, klucz = { "klucz" } }
local druga = wl.baza.otworz{ nazwa = "wielotabela", tabela = "mapa",
                              pola = { id = "", nazwa = "" }, klucz = { "id" } }
local trzecia = wl.baza.otworz{ nazwa = "wielotabela", tabela = "lokacje",
                                pola = { id = "", ile = 0 }, klucz = { "id" } }
pierwsza:zapisz{ klucz = "tryb", wartosc = "zaslona" }
pierwsza:zapisz{ klucz = "tryb", wartosc = "sam" }
ok(pierwsza:ile() == 1, "PIERWSZA tabela: zapisz po kluczu nadpisuje, nie dubluje")
rowne((pierwsza:jeden{ klucz = "tryb" } or {}).wartosc, "sam",
      "  i odczyt PO KOLUMNIE dziala (to tu lecial DB.lua:1638)")
druga:zapisz{ id = "A", nazwa = "Wysoka jaskinia" }
rowne((druga:jeden{ id = "A" } or {}).nazwa, "Wysoka jaskinia", "DRUGA tabela dziala")
trzecia:zapisz{ id = "A", ile = 7 }
rowne((trzecia:jeden{ id = "A" } or {}).ile, 7, "TRZECIA tabela dziala")
ok(pierwsza:ile() == 1 and druga:ile() == 1 and trzecia:ile() == 1,
   "wszystkie trzy tabele zyja obok siebie w jednej bazie")

-- Dowod, ze zaslepka NAPRAWDE odtwarza pulapke: recznie robimy to, co robil
-- kod przed poprawka - db:create tylko z jednym arkuszem - i pierwsza tabela
-- ma sie wywrocic na dostepie do kolumny.
local obiekt = db:create("wielotabela", { lokacje = { id = "", ile = 0 } })
ok(obiekt ~= nil, "dowod pulapki: db:create z jednym arkuszem przechodzi...")
local ok2, err = pcall(function() return pierwsza.arkusz.klucz end)
ok(not ok2 and tostring(err):find("1638", 1, true) ~= nil,
   "...ale schemat pierwszej tabeli znika i kolumna wywala DB.lua:1638")

-- ===========================================================================
print("")
if #failures > 0 then
  print("!!! NIEZALICZONE (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("   - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY MODULOW WSPOLNYCH ZALICZONE")
