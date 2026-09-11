-- Test rozbioru komunikatow o lupie, na materiale z gry.
--
-- tools/tests/logi/lup.txt to zdania wyciete z trzech logow z 11.09.2026
-- i zlozone z powrotem w pojedyncze linie (log zapisuje je zawiniete na
-- szerokosc ekranu, a trigger dostaje kazda wiadomosc w jednej linii).

local BASE = "e:/programy/Warlock-scripts"
local failures = {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end
local function rowne(a, b, msg)
  ok(a == b, msg .. "  (dostalem: " .. string.format("%q", tostring(a)) .. ")")
end

function cecho() end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempAlias", "tempRegexTrigger", "tempTimer" }) do _G[n] = newId end
for _, n in ipairs({ "killTrigger", "killAlias", "killTimer" }) do _G[n] = function() return true end end

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
wl.stats = {}
wl.problems = {}
wl.loadId = 1
assert(loadfile(BASE .. "/modules/core.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wspolne/narzedzia.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/lup.lua"))()(wl)

-- --- wczytanie materialu ----------------------------------------------------

local sekcje, biezaca = {}, nil
local f = assert(io.open(BASE .. "/tools/tests/logi/lup.txt", "r"))
for l in f:lines() do
  l = l:gsub("\r$", "")
  local naglowek = l:match("^### (%S+)")
  if naglowek then
    biezaca = {}
    sekcje[naglowek] = biezaca
  elseif l:sub(1, 1) ~= "#" and l ~= "" and biezaca then
    biezaca[#biezaca + 1] = l
  end
end
f:close()

ok(sekcje["ROZKLAD"] and #sekcje["ROZKLAD"] > 0, "material zawiera komunikaty o rozkladzie ciala")
ok(sekcje["LUP"] and #sekcje["LUP"] > 0, "material zawiera lup z ciala")

-- ===========================================================================
print("\n-- rdzen nazwy: dopelniacz i mianownik daja to samo --")
-- ===========================================================================
rowne(wl.lup.rdzen("rogatego ciezkiego helmu"), wl.lup.rdzen("rogaty ciezki helm"),
      "helm")
rowne(wl.lup.rdzen("czarnej ciezkiej szabli"), wl.lup.rdzen("czarna ciezka szabla"),
      "szabla")
rowne(wl.lup.rdzen("obreczowej prostej pary butow"), wl.lup.rdzen("obreczowa prosta para butow"),
      "para butow")
rowne(wl.lup.rdzen("matowego malego toporka"), wl.lup.rdzen("matowy maly toporek"),
      "toporek")
rowne(wl.lup.rdzen("cwiekowanej lekkiej palki"), wl.lup.rdzen("cwiekowana lekka palka"),
      "palka")

print("\n-- porownanie slowo po slowie --")
ok(wl.lup.toSamo("rogatego ciezkiego helmu", "rogaty ciezki helm"), "helm w dwoch przypadkach")
ok(wl.lup.toSamo("dlugiej ciezkiej kolczugi", "dluga ciezka kolczuga"), "kolczuga")
ok(wl.lup.toSamo("skorzanych smierdzacych spodni", "skorzane smierdzace spodnie"), "spodnie")
ok(not wl.lup.toSamo("czarnej ciezkiej szabli", "czarnego ciezkiego miecza"),
   "szabla to nie miecz, choc przymiotniki te same")
ok(not wl.lup.toSamo("rogaty ciezki helm", "rogaty ciezki helm bojowy"),
   "rozna liczba slow to inny przedmiot")

-- ===========================================================================
print("\n-- rozklad ciala: stad biora sie bronie i zbroje --")
-- ===========================================================================
local ork = wl.lup.linia(
  "Cialo cuchnacego dlugorekiego orka rozklada sie, pozostawiajac po sobie smetne resztki, " ..
  "w postaci rogatego ciezkiego helmu, obreczowej prostej pary butow, ciezkich czarnych spodni, " ..
  "dlugiej ciezkiej kolczugi i czarnej ciezkiej szabli.")
ok(ork ~= nil, "rozklad rozebrany")
if ork then
  rowne(ork.rodzaj, "rozklad", "rodzaj komunikatu")
  rowne(ork.zrodlo, "cuchnacego dlugorekiego orka", "mob, z ktorego wypadlo")
  rowne(#ork.rzeczy, 5, "piec przedmiotow")
  rowne(ork.rzeczy[1], "rogatego ciezkiego helmu", "pierwszy")
  rowne(ork.rzeczy[4], "dlugiej ciezkiej kolczugi", "czwarty, sprzed ' i '")
  rowne(ork.rzeczy[5], "czarnej ciezkiej szabli", "ostatni, po ' i '")
end

print("\n-- caly material przechodzi przez rozbior --")
local ileRozkladow, ileRzeczy = 0, 0
for _, l in ipairs(sekcje["ROZKLAD"] or {}) do
  local r = wl.lup.linia(l)
  ok(r ~= nil and r.rodzaj == "rozklad", "rozklad: " .. l:sub(7, 45))
  if r then
    ileRozkladow = ileRozkladow + 1
    ileRzeczy = ileRzeczy + #r.rzeczy
    ok(#r.rzeczy >= 3, "  wypadlo co najmniej trzy rzeczy (" .. #r.rzeczy .. ")")
  end
end
ok(ileRozkladow >= 10, "rozebranych rozkladow: " .. ileRozkladow)
ok(ileRzeczy >= 40, "razem przedmiotow: " .. ileRzeczy)

-- ===========================================================================
print("\n-- lup z ciala --")
-- ===========================================================================
local symbole = wl.lup.linia("Bierzesz cztery splugawione symbole z ciala cuchnacego lysego splugawionego orka.")
ok(symbole ~= nil, "lup rozebrany")
if symbole then
  rowne(symbole.rodzaj, "cialo", "rodzaj")
  rowne(symbole.zrodlo, "cuchnacego lysego splugawionego orka", "mob")
  rowne(#symbole.rzeczy, 1, "jedna pozycja")
  rowne(symbole.rzeczy[1], "cztery splugawione symbole", "z liczebnikiem")
end

local monety = wl.lup.linia(
  "Bierzesz dziewiec zlotych monet, 29 srebrnych monet i 15 miedzianych monet z ciala wyrosnietego pobliznionego goblina.")
ok(monety ~= nil, "lup z polbossa rozebrany")
if monety then
  rowne(monety.zrodlo, "wyrosnietego pobliznionego goblina", "polboss jako zrodlo")
  rowne(#monety.rzeczy, 3, "trzy rodzaje monet")
  rowne(monety.rzeczy[3], "15 miedzianych monet", "ostatni po ' i '")
end

-- ===========================================================================
print("\n-- RYTUAL POGRZEBOWY --")
-- ===========================================================================
-- Rytual nie wypisuje rzeczy - podaje tylko, czyje cialo znika. To jedyny
-- slad, po ktorym da sie pozniej rozpoznac, czyj byl ekwipunek podniesiony
-- z ziemi (patrz wl.zbrojownia). Uwaga: to zdanie TEZ zawiera "z ciala <mob>",
-- wiec bez wlasnego wzorca zostaloby wziete za wypadniecie lupu.
local rytual = wl.lup.linia(
  "Z namaszczeniem zaczynasz pradawny rytual pogrzebowy. Wonnymi olejkami nacierasz cialo " ..
  "wyrosnietego pobliznionego goblina rownoczesnie proszac Graama by ten w swej laskawosci " ..
  "przyjal ducha wydostajacego sie z ciala wyrosnietego pobliznionego goblina i pokazal krainy.")
ok(rytual ~= nil, "rytual rozpoznany")
if rytual then
  rowne(rytual.rodzaj, "rytual", "wlasny rodzaj, nie 'cialo'")
  rowne(rytual.zrodlo, "wyrosnietego pobliznionego goblina", "czyje cialo znika")
  rowne(#rytual.rzeczy, 0, "rytual NIE wypisuje rzeczy")
end

-- ===========================================================================
print("\n-- wlasny pojemnik to nie lup --")
-- ===========================================================================
local zPlecaka = wl.lup.linia("Bierzesz czarny kolczasty napiersnik z otwartego skorzanego mocnego plecaka.")
ok(zPlecaka ~= nil, "linia rozpoznana")
if zPlecaka then
  rowne(zPlecaka.rodzaj, "pojemnik", "rodzaj: pojemnik, nie lup")
  rowne(zPlecaka.pojemnik, "skorzanego mocnego plecaka", "z czego wyjete")
end

local zZiemi = wl.lup.linia("Bierzesz plytkowa ciezka brygantyne.")
ok(zZiemi ~= nil, "podniesienie z ziemi rozpoznane")
if zZiemi then
  rowne(zZiemi.rodzaj, "ziemia", "rodzaj")
  rowne(zZiemi.rzeczy[1], "plytkowa ciezka brygantyne", "co podniesione")
  ok(zZiemi.zrodlo == nil, "zrodla nie znamy - lezalo na ziemi")
end

ok(wl.lup.linia("Zabiles wyrosnietego pobliznionego goblina.") == nil,
   "komunikat o zabiciu to nie lup")
ok(wl.lup.linia("Wyprowadzasz ciecie mieczem.") == nil, "linia walki to nie lup")

-- ===========================================================================
print("\n-- liczebniki --")
-- ===========================================================================
local n, nazwa = wl.lup.ilosc("cztery splugawione symbole")
rowne(n, 4, "liczebnik slowny")
rowne(nazwa, "splugawione symbole", "nazwa bez liczebnika")

n, nazwa = wl.lup.ilosc("29 srebrnych monet")
rowne(n, 29, "liczebnik cyfra")
rowne(nazwa, "srebrnych monet", "nazwa bez liczby")

n, nazwa = wl.lup.ilosc("wiele zlotych monet")
ok(n == nil, "'wiele' to nieznana ilosc - nil, nie zgadywana liczba")
rowne(nazwa, "zlotych monet", "nazwa bez 'wiele'")

n, nazwa = wl.lup.ilosc("splugawiony symbol")
rowne(n, 1, "bez liczebnika to jedna sztuka")
rowne(nazwa, "splugawiony symbol", "nazwa bez zmian")

ok(wl.lup.czyMonety("29 srebrnych monet"), "monety rozpoznane")
ok(not wl.lup.czyMonety("czarna ciezka szabla"), "szabla to nie monety")

-- Wszystkie cztery nominaly, dokladnie tak jak pisze je gra.
ok(wl.lup.czyMonety("41 platynowych monet"), "platyna to monety")
ok(wl.lup.czyMonety("wiele zlotych monet"), "zloto bez liczby to monety")
ok(wl.lup.czyMonety("osiem miedzianych monet"), "miedz z liczebnikiem slownym to monety")
ok(wl.lup.czyMonety("3 srebrne monety"), "mianownik liczby mnogiej tez")

-- Regresja z logu 11.09.2026 (fiz. 14804): ze skrzyni Mastaha wypadla
-- "stara mithrylowa moneta" - przedmiot kolekcjonerski, nie waluta. Filtr
-- na samo slowo "monet" wyrzucal ja z katalogu razem z pieniedzmi.
ok(not wl.lup.czyMonety("stara mithrylowa moneta"),
   "mithrylowa moneta to przedmiot, nie waluta")

-- ===========================================================================
print("")
if #failures > 0 then
  print("!!! NIEZALICZONE (" .. #failures .. "):")
  for _, f2 in ipairs(failures) do print("   - " .. f2) end
  os.exit(1)
end
print("WSZYSTKIE TESTY ROZBIORU LUPU ZALICZONE")
