-- Test rozbioru na PRAWDZIWYM strumieniu z gry.
--
-- To jest najwazniejszy plik testowy w tym katalogu. Wszystkie wczesniejsze
-- materialy byly wklejkami Z EKRANU - czyli tekstem juz przerobionym przez
-- paczke warlock_scripts (tabelka "[6/14]", "Suma: 11") i przez skrypt
-- uzytkownika efekty_new.lua ("EFEKTY SPLUGAWIENIA: [ +2 ] obrazenia").
-- Tamte skrypty robia to przez deleteLine() + cecho(), a echo NIE przechodzi
-- przez triggery - wiec nasz zestaw nigdy tych linii nie widzi.
--
-- Przez to testy przechodzily, a w grze zbrojownia zapisywala same zera.
--
-- tools/tests/logi/ocen_surowe_z_gry.txt to zrzut z komendy "wl ocen surowe",
-- czyli jedyny zapis tego, co NAPRAWDE dostaje trigger. Gra mowi proza.

local BASE = "e:/programy/Warlock-scripts"
local failures = {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end
local function rowne(a, b, msg)
  ok(a == b, msg .. "  (dostalem: " .. string.format("%q", tostring(a)) .. ")")
end

function cecho() end
function expandAlias() end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempAlias", "tempRegexTrigger", "tempTrigger", "tempBeginOfLineTrigger",
                     "tempExactMatchTrigger", "tempComplexRegexTrigger", "tempTimer" }) do
  _G[n] = newId
end
for _, n in ipairs({ "killTrigger", "killAlias", "killKey", "killTimer" }) do
  _G[n] = function() return true end
end

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
wl.stats = {}
wl.problems = {}
wl.loadId = 1
assert(loadfile(BASE .. "/modules/core.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wspolne/narzedzia.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wspolne/bloki.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/skale.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/ocen.lua"))()(wl)

-- --- wczytanie blokow -------------------------------------------------------

local bloki, biezacy = {}, nil
local f = assert(io.open(BASE .. "/tools/tests/logi/ocen_surowe_z_gry.txt", "r"))
for l in f:lines() do
  l = l:gsub("\r$", "")
  if l:sub(1, 7) == "### BLOK" or l:sub(1, 8) == "### BLOK" then
    if biezacy then bloki[#bloki + 1] = biezacy end
    biezacy = {}
  elseif l:sub(1, 1) == "#" then
    -- komentarz pliku
  elseif biezacy then
    biezacy[#biezacy + 1] = l
  end
end
if biezacy then bloki[#bloki + 1] = biezacy end
f:close()

rowne(#bloki, 2, "dwa bloki w materiale")

-- ===========================================================================
print("\n-- skale: slowa na liczby (przepisane z paczki i z efekty_new) --")
-- ===========================================================================
rowne(wl.skale.wartosc(wl.skale.wywazenie, "przyzwoicie wywazony"), 6, "wywazenie meskie")
rowne(wl.skale.wartosc(wl.skale.wywazenie, "przyzwoicie wywazona"), 6, "wywazenie zenskie - ta sama liczba")
rowne(wl.skale.wartosc(wl.skale.skutecznosc, "malo skuteczny"), 5, "skutecznosc")
rowne(wl.skale.wartosc(wl.skale.szybkosc, "w miare szybko"), 4, "szybkosc ma skale do 7")
rowne(wl.skale.wartosc(wl.skale.zniszczenie, "widac na nim slady walk"), 8, "stan zachowania")
rowne(wl.skale.przetrwanie["jeszcze chwile sluzyc"][2], "0-4h", "widelki czasu")

print("\n-- najdluzszy pasujacy stopien, nie pierwszy lepszy --")
-- Stopnie zachodza na siebie: "zle" jest poczatkiem "bardzo zle".
rowne(wl.skale.zPoczatku(wl.skale.stopnie, "bardzo zle nadaje sie"), 2, "'bardzo zle' to 2, nie 3")
rowne(wl.skale.zPoczatku(wl.skale.stopnie, "zle nadaje sie"), 3, "samo 'zle' to 3")
rowne(wl.skale.zPoczatku(wl.skale.stopnie, "bardzo dobrze cos"), 11, "'bardzo dobrze' to 11, nie 10")
rowne(wl.skale.zPoczatku(wl.skale.stopnie, "dobrze cos"), 10, "samo 'dobrze' to 10")

-- ===========================================================================
print("\n-- miecz: caly rozbior z prozy --")
-- ===========================================================================
local miecz = wl.ocen.przedmiot(bloki[1])
ok(miecz ~= nil, "miecz rozebrany")
if miecz then
  rowne(miecz.nazwa, "stalowy dlugi splugawiony miecz otoczony nikla teczowa poswiata", "nazwa")
  rowne(miecz.rodzaj, "bron", "rodzaj")
  rowne(miecz.waga, 4200, "waga")
  rowne(miecz.objetosc, 1000, "objetosc")
  rowne(miecz.wartosc, 110000, "wartosc")

  print("   statystyki wyliczone ZE ZDANIA, bo gra nie podaje liczb:")
  rowne(miecz.statystyki["Wywazenie"].wartosc, 6, "Wywazenie 6 (przyzwoicie wywazony)")
  rowne(miecz.statystyki["Skutecznosc"].wartosc, 5, "Skutecznosc 5 (malo skuteczny)")
  rowne(miecz.statystyki["Parowanie"].wartosc, 1, "Parowanie 1 (wyjatkowo zle)")
  rowne(miecz.statystyki["Obrazenia krytyczne"].wartosc, 5, "Obrazenia krytyczne 5 (kiepsko)")
  rowne(miecz.statystyki["Szybkosc"].wartosc, 4, "Szybkosc 4 (w miare szybko)")
  rowne(miecz.statystyki["Szybkosc"].max, 7, "Szybkosc ma inna skale")
  rowne(miecz.suma, 11, "Suma 11 - tak samo jak liczy to paczka (wywazenie + skutecznosc)")

  print("   stan i zuzycie tez ze slow:")
  rowne(miecz.stanWartosc, 8, "stan 8/10 ('widac na nim slady walk')")
  rowne(miecz.stanMax, 10, "skala stanu")
  rowne(miecz.okresZakres, "0-4h", "widelki czasu z 'jeszcze chwile sluzyc'")
  rowne(miecz.okresWartosc, 1, "stopien zuzycia")

  print("   efekty ze zdania, nie z tabelki:")
  rowne(#miecz.efekty, 3, "trzy efekty")
  rowne(miecz.efektyRodzaj, "SPLUGAWIENIA", "rodzaj efektow")
  rowne(miecz.efekty[1].znak, "+2", "'nieznacznie obrazenia' -> +2")
  rowne(miecz.efekty[1].co, "obrazenia", "nazwa efektu")
  rowne(miecz.efekty[2].co, "wytrzymalosc broni na zlamania",
        "druga nazwa NIE zostala pociec na ' na ' ani ' i '")
  rowne(miecz.efekty[3].znak, "!!", "efekt bez liczby")
  rowne(miecz.efekty[3].co, "nie pozwala na sprzedaz przedmiotu", "tresc efektu specjalnego")
  ok(miecz.splugawiony, "rozpoznane splugawienie")
end

-- ===========================================================================
print("\n-- gladius: druga bron, inne wartosci --")
-- ===========================================================================
local gladius = wl.ocen.przedmiot(bloki[2])
ok(gladius ~= nil, "gladius rozebrany")
if gladius then
  rowne(gladius.suma, 18, "Suma 18 (11 + 7)")
  rowne(gladius.statystyki["Wywazenie"].wartosc, 11, "Wywazenie 11 (bardzo dobrze wywazony)")
  rowne(gladius.statystyki["Skutecznosc"].wartosc, 7, "Skutecznosc 7 (raczej skuteczny)")
  rowne(gladius.statystyki["Parowanie"].wartosc, 3, "Parowanie 3 (zle, NIE 'bardzo zle')")
  rowne(gladius.stanWartosc, 10, "stan 10/10 (jest w znakomitym stanie)")
  rowne(gladius.okresZakres, "4-12h", "widelki czasu")
  rowne(gladius.reka, "prawej", "reka")
  rowne(#gladius.efekty, 1, "jeden efekt")
  rowne(gladius.efekty[1].znak, "+6", "'sporo okres uzytkowania' -> +6")
  rowne(gladius.efekty[1].co, "okres uzytkowania", "nazwa efektu")
  rowne(gladius.efektyRodzaj, "PRZEDMIOTU", "aura, nie splugawienie")
  ok(not gladius.splugawiony, "gladius nie jest splugawiony")
  ok(gladius.parowanieZbroi == nil,
     "bron NIE dostaje oceny parowania tarczy, choc zdanie ma ten sam zwrot")
end

-- ===========================================================================
print("\n-- PROMPT KONCZY BLOK --")
-- ===========================================================================
-- Po kazdej odpowiedzi gra wysyla znak zachety w osobnej linii. To pewny
-- koniec bloku "ocen" - lepszy niz zgadywanie cisza, bo trzecia sekcja
-- (statystyki broni) potrafi przyjsc z sekundowym opoznieniem i blok
-- zamykany po 800 ms ciszy gubil ja regularnie.
for i, b in ipairs(bloki) do
  rowne(b[#b], ">", "blok " .. i .. " konczy sie samotnym promptem")
end
ok(miecz and miecz.suma == 11, "prompt w buforze nie przeszkadza w rozbiorze")

-- Maszyna stanow z takim wzorcem konca zamyka blok dokladnie na prompcie.
local zebrane
local z = wl.blok.zbieracz{
  nazwa = "ocen",
  od = { "begin", "Starannie oceniasz" },
  koniec = function(l) return wl.txt.trim(l) == ">" end,
  gotowe = function(linie, powod) zebrane = { linie = linie, powod = powod } end,
}
for _, l in ipairs(bloki[1]) do z:linia(l) end
ok(zebrane ~= nil, "blok domkniety na prompcie, bez czekania na cisze")
if zebrane then
  rowne(zebrane.powod, "koniec", "powod zamkniecia: wzorzec konca, nie cisza")
  rowne(#zebrane.linie, #bloki[1] - 1, "prompt NIE trafia do bufora")
  local r = wl.ocen.przedmiot(zebrane.linie)
  rowne(r and r.suma, 11, "i rozbior takiego bloku daje komplet")
end

-- ===========================================================================
print("")
if #failures > 0 then
  print("!!! NIEZALICZONE (" .. #failures .. "):")
  for _, f2 in ipairs(failures) do print("   - " .. f2) end
  os.exit(1)
end
print("WSZYSTKIE TESTY NA SUROWYM STRUMIENIU ZALICZONE")
