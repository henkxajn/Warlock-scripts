-- Test lowiectwa (modules/lowiectwo.lua) na zaslepkach.
--
-- CO SPRAWDZA
--   1. klucz gatunku (wl.lup.gatunek) zgadza sie z zasiewem z logow -
--      "jaguara" -> jaguar, "strzygi" -> strzyg, "zombiego" -> zombieg;
--   2. KOLEJNOSC PROB - serce modulu i odpowiedz na uwage uzytkownika
--      (26.09.2026), ze "co mozemy wyciac zalezy od umiejetnosci, a 1 cialo
--      na typ nie wystarczy": pewne -> nowe -> awans -> ponowka, a pudlo
--      z TEJ epoki i sprzed mniej niz L.PONOW_CIAL cial jest pomijane;
--   3. awans umiejetnosci ("Czujesz ze twoje umiejetnosci w lowieniu dzikich
--      zwierzat poprawily sie.") otwiera z powrotem wszystkie pudla;
--   4. pelny obieg na PRAWDZIWYCH liniach z logu 2026-09-17#19-56-45
--      (strzyga: trzy zeby i dwie lopatki z jednego ciala) i z logu
--      2026-09-26#20-35-49 (puma: skora od pierwszej komendy);
--   5. ta sama czesc powtarzana po kazdym "Wycinasz", dopiero "W ciele X nie
--      ma niczego takiego." przechodzi do nastepnej;
--   6. "nie ma" PO udanym wycieciu tej samej czesci nie zapisuje pudla
--      (znaczy tylko "wiecej tu nie ma", nie "gatunek tego nie ma");
--   7. cisza gry NIE jest pudlem (moze ja zjadl inny skrypt);
--   8. "W tej chwili wykonujesz inna czynnosc" -> ta sama komenda po chwili,
--      z limitem prob;
--   9. gra przeszla na inne cialo w lokacji - nowy gatunek, nowe cialo;
--  10. "przeszukaj cialo" domyslnie WYLACZONE (20 przeszukan w logach, 20 razy nic);
--  11. tryb auto na "Rytual ten podziala tylko na ciala humanoidow.";
--  12. triggery sa obserwatorami, komendy w spisie, klawisz ctrl+L, uspienie
--      triggerow profilu ("lowca" wysyla /low, "w ciele nie ma" kasuje linie);
--  13. rysunki (spis i karta) nie szersze niz 92 znaki.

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
for _, n in ipairs({ "tempRegexTrigger", "tempTrigger", "tempBeginOfLineTrigger",
                     "tempExactMatchTrigger", "tempComplexRegexTrigger",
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
local klawisze = {}
function tempKey(mod, code, fn) klawisze[#klawisze + 1] = { mod = mod, code = code, fn = fn } return newId() end
local wylaczone = {}
function disableTrigger(nazwa) wylaczone[#wylaczone + 1] = tostring(nazwa) return true end
for _, n in ipairs({ "killTrigger", "killAlias", "killKey",
                     "killAnonymousEventHandler", "deleteLine" }) do _G[n] = function() return true end end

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
                     "wiedza/skale.lua", "wiedza/ocen.lua", "wiedza/lup.lua",
                     "wiedza/widok.lua", "lowiectwo.lua" }) do
  assert(loadfile(BASE .. "/modules/" .. m))()(wl)
end
local L, W = wl.lowiectwo, wl.widok
ok(L ~= nil, "modul wystawia wl.lowiectwo")

local function tekstEkranu() return (table.concat(wypisane):gsub("<[^>]+>", "")) end
local function wyczysc() wypisane = {}; wyslane = {} end
local function ostatnie() return wyslane[#wyslane] end
local function triggerKod(nazwa)
  for _, spec in ipairs(zarejestrowane) do if spec.name == nazwa then return spec.code end end
end
local function odpal(nazwa, linia, m)
  local kod = triggerKod(nazwa)
  ok(kod ~= nil, "trigger " .. nazwa .. " istnieje")
  if not kod then return end
  _G.line = linia; _G.matches = m
  kod()
  _G.matches = nil
end

-- ============================================================================
print("\n=== 1. klucz gatunku ===")
-- ============================================================================
-- Zasiew L.ZNANE musi uzywac DOKLADNIE tych kluczy, ktore wyliczy
-- wl.lup.gatunek z nazwy moba w dopelniaczu - inaczej wiedza z logow nie
-- trafi do gatunku, ktorego dotyczy.
local przypadki = {
  { "czerwonozoltego ogromnego jaguara", "jaguar" },
  { "plamiastego zoltego lamparta", "lampart" },
  { "zwinnej czarnej pumy", "pum" },
  { "rudego zwinnego ocelota", "ocelot" },
  { "kuszacej czerwonookiej strzygi", "strzyg" },
  { "nadgnilego zastrupialego ghoula", "ghoul" },
  { "polamanego zombiego", "zombieg" },
  { "wielkiego klekoczacego koscieja", "kosciej" },
  { "czarnej gigantycznej pajeczycy", "pajeczyc" },
  { "sporego czarnego pajaka", "pajak" },
  { "ogoniastego zlocistego jaszczura", "jaszczur" },
  -- wariant splugawiony to ten sam gatunek
  { "czerwonozoltego ogromnego splugawionego jaguara", "jaguar" },
}
for _, p in ipairs(przypadki) do
  rowne(wl.lup.gatunek(p[1]), p[2], "gatunek: " .. p[1])
end
local wZasiewie = {}
for _, w in ipairs(L.ZNANE) do wZasiewie[w.gatunek] = true end
for _, p in ipairs(przypadki) do
  ok(wZasiewie[p[2]] == true, "zasiew ma klucz " .. p[2])
end

-- ============================================================================
print("\n=== 2. zasiew z logow ===")
-- ============================================================================
rowne(L.zasianych, nil, "przed pierwszym uzyciem nic nie zasiane (zapis to commit bazy)")
local ile = L.zasiej()
ok(ile >= 30, "zasiane " .. ile .. " par gatunek-czesc")
rowne(L.zasiej(), 0, "drugie wywolanie nic nie robi")
rowne(L.cialGatunku("jaguar"), 0, "zasiew nie udaje, ze cos oprawialismy")
local w = L.wpisCzesci("jaguar", "zab")
rowne(w and tonumber(w.udane), 6, "jaguar oddal zab 6 razy (z logow)")
ok(L.wpisCzesci("strzyg", "lopatke") ~= nil, "strzyga: lopatka z logow")
ok(L.wpisCzesci("strzyg", "skore") == nil, "strzyga: skory nikt nie probowal")

-- ============================================================================
print("\n=== 3. kolejnosc prob (umiejetnosc rosnie) ===")
-- ============================================================================
local kol = L.kolejkaDla("jaguar")
local pierwsze = {}
for i = 1, 8 do pierwsze[i] = kol[i].czesc end
rowne(kol[1].powod, "pewne", "na czele stoja czesci PEWNE")
rowne(kol[1].czesc, "zab", "najwiecej wyciec pierwsze (zab, 6x)")
local pewnych = 0
for _, x in ipairs(kol) do if x.powod == "pewne" then pewnych = pewnych + 1 end end
rowne(pewnych, 8, "jaguar: 8 pewnych czesci")
rowne(kol[9] and kol[9].powod, "nowe", "po pewnych ida nieprobowane")
rowne(#kol, #L.CZESCI, "nic nie pomijamy, bo jeszcze nie bylo pudla")

-- czesc czestsza u innych gatunkow idzie wyzej wsrod nieznanych
local kolStrzyga = L.kolejkaDla("strzyg")
local nowePoKolei = {}
for _, x in ipairs(kolStrzyga) do if x.powod == "nowe" then nowePoKolei[#nowePoKolei + 1] = x.czesc end end
rowne(nowePoKolei[1], "skore", "u strzygi pierwsza nieznana to skora (5 gatunkow ja oddaje)")

-- pudlo w TEJ epoce: pomijane
L.zapiszPudlo("strzyg", "skore")
kolStrzyga = L.kolejkaDla("strzyg")
local jest = false
for _, x in ipairs(kolStrzyga) do if x.czesc == "skore" then jest = true end end
ok(not jest, "pudlo z tej epoki i sprzed chwili: czesc pomijana")

-- ...ale wraca po awansie umiejetnosci
wyczysc()
L.awans()
rowne(L.epoka, 1, "awans podnosi epoke")
ok(tekstEkranu():find("umiejetnosc lowiectwa w gore", 1, true) ~= nil, "...i mowi o tym jedna linia")
kolStrzyga = L.kolejkaDla("strzyg")
local powod
for _, x in ipairs(kolStrzyga) do if x.czesc == "skore" then powod = x.powod end end
rowne(powod, "awans", "po awansie pudlo wraca do prob z powodem 'awans'")

-- ...i wraca tez BEZ awansu, gdy minelo dosc cial gatunku
L.zapiszPudlo("strzyg", "skore")          -- pudlo w epoce 1
kolStrzyga = L.kolejkaDla("strzyg")
jest = false
for _, x in ipairs(kolStrzyga) do if x.czesc == "skore" then jest = true end end
ok(not jest, "swieze pudlo w epoce 1: znowu pomijane")
L.gatunki:zapisz{ gatunek = "strzyg", nazwa = "strzyga", cial = L.PONOW_CIAL, wyciete = 0 }
kolStrzyga = L.kolejkaDla("strzyg")
powod = nil
for _, x in ipairs(kolStrzyga) do if x.czesc == "skore" then powod = x.powod end end
rowne(powod, "ponowka", "po " .. L.PONOW_CIAL .. " cialach gatunku probujemy znowu ('1 cialo na typ nie wystarczy')")
L.gatunki:zapisz{ gatunek = "strzyg", nazwa = "strzyga", cial = 0, wyciete = 0 }
L.czesci:usun{ gatunek = "strzyg", czesc = "skore" }

-- Od 02.10.2026 domyslnie NAJPIERW przeszukanie (blok 19). Bloki 4-18 badaja
-- tryb prob czesc po czesci - on zostaje ("lowiectwo przeszukuj wyl") i jest
-- tez zapasem, gdy gra nie odpowie na "przeszukaj".
rowne(L.ust.przeszukuj, true, "od 02.10.2026 domyslnie NAJPIERW przeszukanie")
L.komenda("przeszukuj wyl")
rowne(L.ust.przeszukuj, false, "'lowiectwo przeszukuj wyl' - proby czesc po czesci")

-- ============================================================================
print("\n=== 4. pelny obieg: strzyga (log 2026-09-17#19-56-45) ===")
-- ============================================================================
-- Trzy zeby i dwie lopatki z JEDNEGO ciala, potem nic.
wyczysc(); timery = {}
L.tnij("kuszacej czerwonookiej strzygi")
rowne(L.stan.gatunek, "strzyg", "gatunek rozpoznany")
rowne(L.cialGatunku("strzyg"), 1, "cialo policzone")
rowne(ostatnie(), "wytnij lopatke z ciala", "pierwsza komenda: czesc z najwieksza liczba wyciec (lopatke 4x)")

-- gra przyjmuje i wycina
odpal("lowiectwo-zaczynam", "> Zaczynasz sprawnie wycinac lopatke z ciala kuszacej czerwonookiej strzygi.",
      { "", "lopatke", "kuszacej czerwonookiej strzygi" })
rowne(L.stan.faza, "ciecie", "faza: ciecie")
wyczysc()
odpal("lowiectwo-wyciete", "Wycinasz lopatke strzygi z ciala kuszacej czerwonookiej strzygi.",
      { "", "lopatke strzygi", "kuszacej czerwonookiej strzygi" })
rowne(#wyslane, 0, "po 'Wycinasz' nie wysylamy od razu (odstep)")
tyknij(L.ODSTEP_S)
rowne(ostatnie(), "wytnij lopatke z ciala", "TA SAMA czesc jeszcze raz (jedno cialo daje kilka)")

-- druga lopatka
odpal("lowiectwo-zaczynam", "> Zaczynasz sprawnie wycinac lopatke z ciala kuszacej czerwonookiej strzygi.",
      { "", "lopatke", "kuszacej czerwonookiej strzygi" })
odpal("lowiectwo-wyciete", "Wycinasz lopatke strzygi z ciala kuszacej czerwonookiej strzygi.",
      { "", "lopatke strzygi", "kuszacej czerwonookiej strzygi" })
tyknij(L.ODSTEP_S)
rowne(L.stan.wyciete["lopatke"], 2, "dwie lopatki z tego ciala")

-- trzecia proba: juz nie ma
local przedPudlem = L.wpisCzesci("strzyg", "lopatke")
local pudelPrzed = tonumber(przedPudlem.pudel) or 0
wyczysc()
odpal("lowiectwo-nie-ma", "W ciele kuszacej czerwonookiej strzygi nie ma niczego takiego.",
      { "", "kuszacej czerwonookiej strzygi" })
local poPudle = L.wpisCzesci("strzyg", "lopatke")
rowne(tonumber(poPudle.pudel), pudelPrzed, "'nie ma' PO udanym wycieciu tej czesci NIE jest pudlem gatunku")
tyknij(L.ODSTEP_S)
rowne(ostatnie(), "wytnij rzepke z ciala", "przechodzimy do nastepnej czesci (rzepke 4x)")

-- czesc, ktorej w tym ciele nie ma od poczatku -> to JEST pudlo
wyczysc()
odpal("lowiectwo-nie-ma", "W ciele kuszacej czerwonookiej strzygi nie ma niczego takiego.",
      { "", "kuszacej czerwonookiej strzygi" })
local rzepka = L.wpisCzesci("strzyg", "rzepke")
rowne(tonumber(rzepka.pudel), 1, "'nie ma' bez zadnego wyciecia = pudlo zapisane")
rowne(tonumber(rzepka.epokaProby), L.epoka, "...ze znacznikiem biezacej epoki umiejetnosci")

-- ============================================================================
print("\n=== 5. cisza gry nie jest pudlem ===")
-- ============================================================================
tyknij(L.ODSTEP_S)
local czekana = L.stan.czesc
local przed = L.wpisCzesci("strzyg", czekana)
local pudelPrzedCisza = przed and (tonumber(przed.pudel) or 0) or 0
wyczysc()
tyknij(L.ODPOWIEDZ_S + 0.1)        -- gra milczy
local po = L.wpisCzesci("strzyg", czekana)
rowne(po and (tonumber(po.pudel) or 0) or 0, pudelPrzedCisza, "cisza nie zapisuje pudla (moze ja zjadl inny skrypt)")
tyknij(L.ODSTEP_S)
ok(ostatnie() ~= nil and ostatnie() ~= "wytnij " .. czekana .. " z ciala", "...ale idziemy do nastepnej czesci")
L.stop("koniec testu")

-- ============================================================================
print("\n=== 6. puma: skora od pierwszej komendy (log 2026-09-26#20-35-49) ===")
-- ============================================================================
wyczysc(); timery = {}
L.tnij(nil)                         -- bez nazwy: gatunku jeszcze nie znamy
rowne(L.stan.gatunek, "", "start bez nazwy moba")
rowne(ostatnie(), "wytnij skore z ciala", "pierwsza z listy: skore")
odpal("lowiectwo-zaczynam", "Zaczynasz sprawnie wycinac skore z ciala zwinnej czarnej pumy.",
      { "", "skore", "zwinnej czarnej pumy" })
rowne(L.stan.gatunek, "pum", "gatunek poznany z odpowiedzi gry")
rowne(L.stan.nazwa, "puma", "...z ladna nazwa z zasiewu")
wyczysc()
odpal("lowiectwo-wyciete", "Wycinasz aksamitna czarna skore z ciala zwinnej czarnej pumy.",
      { "", "aksamitna czarna skore", "zwinnej czarnej pumy" })
local skora = L.wpisCzesci("pum", "skore")
rowne(skora.rzecz, "aksamitna czarna skore", "nazwa rzeczy zapisana (skora nosi przymiotniki moba)")
tyknij(L.ODSTEP_S)
odpal("lowiectwo-nie-ma", "> W ciele zwinnej czarnej pumy nie ma niczego takiego.",
      { "", "zwinnej czarnej pumy" })
tyknij(L.ODSTEP_S)
rowne(ostatnie(), "wytnij mieso z ciala", "po skorze mieso (tak jak w logu)")

-- ============================================================================
print("\n=== 7. nowe odkrycie jest oglaszane ===")
-- ============================================================================
wyczysc()
odpal("lowiectwo-zaczynam", "> Zaczynasz sprawnie wycinac mieso z ciala zwinnej czarnej pumy.",
      { "", "mieso", "zwinnej czarnej pumy" })
odpal("lowiectwo-wyciete", "Wycinasz krwisty kawalek miesa pumy z ciala zwinnej czarnej pumy.",
      { "", "krwisty kawalek miesa pumy", "zwinnej czarnej pumy" })
ok(tekstEkranu():find("NOWE", 1, true) == nil, "mieso pumy bylo w zasiewie - to nie nowosc")
wyczysc()
tyknij(L.ODSTEP_S)
-- przechodzimy kolejke az do czesci, o ktorej gatunek nic nie wie
local kroki = 0
while L.stan.aktywny and kroki < 30 do
  local wpis = L.wpisCzesci("pum", L.stan.czesc)
  if not wpis or (tonumber(wpis.udane) or 0) == 0 then break end
  odpal("lowiectwo-nie-ma", "W ciele zwinnej czarnej pumy nie ma niczego takiego.", { "", "zwinnej czarnej pumy" })
  tyknij(L.ODSTEP_S)
  kroki = kroki + 1
end
local nowa = L.stan.czesc
ok(L.wpisCzesci("pum", nowa) == nil, "doszlismy do czesci, ktorej puma jeszcze nie oddala: " .. tostring(nowa))
wyczysc()
odpal("lowiectwo-zaczynam", "Zaczynasz sprawnie wycinac " .. nowa .. " z ciala zwinnej czarnej pumy.",
      { "", nowa, "zwinnej czarnej pumy" })
odpal("lowiectwo-wyciete", "Wycinasz " .. nowa .. " pumy z ciala zwinnej czarnej pumy.",
      { "", nowa .. " pumy", "zwinnej czarnej pumy" })
ok(tekstEkranu():find("NOWE: puma oddaje " .. nowa, 1, true) ~= nil,
   "nowa czesc u gatunku: glosne 'NOWE'  (" .. tekstEkranu():gsub("\n", " "):sub(1, 70) .. ")")
L.stop("koniec testu")

-- ============================================================================
print("\n=== 8. 'W tej chwili wykonujesz inna czynnosc' ===")
-- ============================================================================
wyczysc(); timery = {}
L.tnij("czerwonozoltego ogromnego jaguara")
local komenda = ostatnie()
wyczysc()
odpal("lowiectwo-zajety", "> W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.", { "" })
rowne(#wyslane, 0, "zajety: nie ponawiamy od razu")
tyknij(L.ZAJETY_S)
rowne(ostatnie(), komenda, "...po " .. L.ZAJETY_S .. " s ta sama komenda")
for i = 1, L.ZAJETY_PROB do
  odpal("lowiectwo-zajety", "W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.", { "" })
  tyknij(L.ZAJETY_S)
end
ok(not L.stan.aktywny, "po " .. L.ZAJETY_PROB .. " odbiciach przerywamy")
ok(tekstEkranu():find("gra zajeta", 1, true) ~= nil, "...z powodem")

-- ============================================================================
print("\n=== 9. gra przeszla na inne cialo ===")
-- ============================================================================
wyczysc(); timery = {}
L.tnij("plamiastego zoltego lamparta")
rowne(L.stan.gatunek, "lampart", "zaczynamy na lamparcie")
local cialPumy = L.cialGatunku("pum")
odpal("lowiectwo-zaczynam", "Zaczynasz sprawnie wycinac skore z ciala zwinnej czarnej pumy.",
      { "", "skore", "zwinnej czarnej pumy" })
rowne(L.stan.gatunek, "pum", "gra wziela inne cialo - przestawiamy sie na pume")
rowne(L.cialGatunku("pum"), cialPumy + 1, "...i liczymy nowe cialo")
rowne(L.stan.czesc, "skore", "czesc z odpowiedzi gry")
L.stop("koniec testu")

-- ============================================================================
print("\n=== 10. przeszukiwanie i tryb auto ===")
-- ============================================================================
rowne(L.ust.auto, false, "tryb auto domyslnie wylaczony")
wyczysc(); timery = {}
L.komenda("auto wl")
rowne(L.ust.auto, true, "lowiectwo auto wl")
wyczysc(); timery = {}
odpal("lowiectwo-nie-humanoid", "Rytual ten podziala tylko na ciala humanoidow.", { "" })
tyknij(L.ODSTEP_S)
ok(L.stan.aktywny, "po 'Rytual ten podziala tylko na ciala humanoidow' zaczyna sam")
ok(ostatnie() ~= nil and ostatnie():find("^wytnij "), "...i wysyla 'wytnij ...'  (" .. tostring(ostatnie()) .. ")")
L.stop("koniec testu")
L.komenda("auto wyl")
rowne(L.ust.auto, false, "lowiectwo auto wyl")
wyczysc(); timery = {}
odpal("lowiectwo-nie-humanoid", "Rytual ten podziala tylko na ciala humanoidow.", { "" })
tyknij(L.ODSTEP_S)
ok(not L.stan.aktywny, "z wylaczonym auto ta linia nic nie robi")
rowne(#wyslane, 0, "...i nic nie idzie do gry")

-- (przeszukanie - blok 19: od 02.10.2026 idzie NA POCZATKU, nie na koncu)

-- ============================================================================
print("\n=== 11. lista czesci ===")
-- ============================================================================
local ileCzesci = #L.CZESCI
wyczysc()
L.komenda("czesc +grzywe")
rowne(#L.CZESCI, ileCzesci + 1, "lowiectwo czesc +grzywe")
ok(tekstEkranu():find("dolozone do listy", 1, true) ~= nil, "...z potwierdzeniem")
wyczysc()
L.komenda("czesc +grzywe")
ok(tekstEkranu():find("juz jest na liscie", 1, true) ~= nil, "drugi raz: juz jest")
L.komenda("czesc -grzywe")
rowne(#L.CZESCI, ileCzesci, "lowiectwo czesc -grzywe")
wyczysc()
L.komenda("czesc -czegostakiegoniema")
ok(tekstEkranu():find("nie ma na liscie", 1, true) ~= nil, "zdejmowanie nieistniejacej: informacja")
ok(L.CZESCI[1] == "skore", "kolejnosc listy nietknieta")
local maWyrwij = false
for _, c in ipairs(L.CZESCI) do if c:find("wyrwij") then maWyrwij = true end end
ok(not maWyrwij, "na liscie nie ma wariantu 'wyrwij' (gra kaze uzyc noza)")

-- ============================================================================
print("\n=== 12. triggery, komendy, klawisz, uspienie profilu ===")
-- ============================================================================
local ileTrig, wysylajace = 0, 0
for _, spec in ipairs(zarejestrowane) do
  if spec.path:find("/nowe/lowiectwo/", 1, true) then
    ileTrig = ileTrig + 1
    if not spec.obserwator then wysylajace = wysylajace + 1 end
  end
end
rowne(ileTrig, 14, "14 triggerow lowiectwa (4 doszly 29.09: rejestr cial; 2 - 02.10: przeszukanie)")
rowne(wysylajace, 0, "...wszystkie obserwatorami (komendy wysyla maszyna stanow z timerow)")
local ileKom = 0
for _, k in ipairs(wl.komendy or {}) do
  if k.komenda:find("lowiectwo") then ileKom = ileKom + 1 end
end
rowne(ileKom, 3, "3 komendy lowiectwa w spisie indra-pomoc")
-- /om musi byc naprawde zalozone i widoczne w spisie, inaczej gracz go nie ma.
local maOm = false
for _, k in ipairs(wl.komendy or {}) do if k.komenda == "/om" then maOm = true end end
ok(maOm, "/om zalozone i stoi w spisie indra-pomoc")
local maKlawisz = false
local kodKlawisza = nil
for _, k in ipairs(klawisze) do
  if k.code == 76 and k.mod == 67108864 then maKlawisz = true; kodKlawisza = k.fn end
end
ok(maKlawisz, "klawisz ctrl+L zalozony")

-- ctrl+L to GLOWNE wejscie gracza i musi robic to samo, co "lowiectwo tnij".
-- 29.09.2026 klawisz wolal L.tnij(nil) bez opcji, wiec oprawial dalej tylko
-- ostatnio zabitego - a testy tego nie zlapaly, bo sprawdzaly komende.
if kodKlawisza then
  L.komenda("stop")
  L.nowaLokacja()
  wyczysc()
  kodKlawisza()
  ok(L.stan.wszystkie == true, "ctrl+L bierze WSZYSTKIE ciala (nie tylko ostatnie)")
  rowne(L.stan.cialo, 1, "  ...zaczynajac od ostatnio zabitego")
  kodKlawisza()
  ok(not L.stan.aktywny, "drugie ctrl+L przerywa")
end
local uspione = {}
for _, n in ipairs(wylaczone) do uspione[n] = true end
ok(uspione["lowca"] == true, "trigger profilu 'lowca' (wysyla /low) uspiony")
ok(uspione["w ciele nie ma"] == true, "trigger profilu 'w ciele nie ma' (deleteLine) uspiony")
ok(uspione["wykonujesz inna czynnosc"] == nil,
   "'wykonujesz inna czynnosc' ZOSTAJE (pierwsze wystapienie zawsze puszcza)")

-- ============================================================================
print("\n=== 13. wzorce na liniach z gry ===")
-- ============================================================================
local function lapie(nazwa, tekst)
  for _, t in ipairs(zarejestrowane) do
    if t.name == nazwa then
      for _, p in ipairs(t.patterns or {}) do
        if wl.pasuje(p[1], p[2], tekst) == true then return true end
      end
      return false
    end
  end
  return nil
end
ok(lapie("lowiectwo-zaczynam", "Zaczynasz sprawnie wycinac skore z ciala zwinnej czarnej pumy."), "zaczynam")
ok(lapie("lowiectwo-zaczynam", "> Zaczynasz sprawnie wycinac zab z ciala kuszacej czerwonookiej strzygi."), "zaczynam z promptem")
ok(lapie("lowiectwo-wyciete", "Wycinasz krwisty kawalek miesa jaguara z ciala czerwonozoltego ogromnego jaguara."), "wyciete")
ok(lapie("lowiectwo-wyciete", "Wycinasz czerwonozolta ogromna skore z ciala czerwonozoltego ogromnego jaguara."), "wyciete: skora z przymiotnikami moba")
ok(lapie("lowiectwo-nie-ma", "W ciele czerwonozoltego ogromnego jaguara nie ma niczego takiego."), "nie ma")
ok(lapie("lowiectwo-zajety", "W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz."), "zajety")
ok(lapie("lowiectwo-zly-czasownik", "Nie mozesz tego tak po prostu wyrwac. Uzyj noza, albo czegos w tym stylu..."), "zly czasownik")
ok(lapie("lowiectwo-przeszukanie", "Nie udalo ci sie znalezc niczego interesujacego."), "przeszukanie bez wyniku")
ok(lapie("lowiectwo-awans", "Czujesz ze twoje umiejetnosci w lowieniu dzikich zwierzat poprawily sie."), "awans umiejetnosci")
ok(lapie("lowiectwo-nie-humanoid", "Rytual ten podziala tylko na ciala humanoidow."), "rytual tylko na humanoidow")
ok(lapie("lowiectwo-przeszukuje", "> Zaczynasz przeszukiwac cialo ponetnej dlugowlosej strzygi."), "przeszukuje (z promptem, log 17.09)")
ok(lapie("lowiectwo-przeszukanie-lista", "Po dokladnym przeszukaniu ciala stwierdzasz, ze moglbys sprobowac wyrwac lub wyciac dwie kosci, dwie lopatki i dwie nerki oraz upuscic troche krwi."),
   "lista z przeszukania (log 29.09)")
-- rytual pogrzebowy tez ma "z ciala X" - nie moze wpasc w nasze wzorce
ok(not lapie("lowiectwo-wyciete",
   "Wonnymi olejkami nacierasz cialo silnego kedzierzawego kmarana rownoczesnie proszac Graama by ten w swej laskawosci przyjal ducha wydostajacego sie z ciala silnego kedzierzawego kmarana."),
   "zdanie rytualu pogrzebowego NIE lapie")
ok(not lapie("lowiectwo-wyciete", "Wycinasz cos tam."), "'Wycinasz' bez 'z ciala' NIE lapie")

-- ============================================================================
print("\n=== 14. rysunki ===")
-- ============================================================================
wyczysc()
L.lista()
local linie = 0
local zaSzerokie = 0
for _, s in ipairs(wypisane) do
  for l in tostring(s):gmatch("[^\n]+") do
    local goly = l:gsub("<[^>]+>", "")
    linie = linie + 1
    if W.dlugosc(goly) > 92 then zaSzerokie = zaSzerokie + 1; print("    ZA SZEROKA: " .. goly) end
  end
end
ok(linie > 10, "spis 'lowiectwo' wypisany (" .. linie .. " linii)")
rowne(zaSzerokie, 0, "...zadna linia nie szersza niz 92 znaki")
ok(tekstEkranu():find("nieznan", 1, true) ~= nil, "...z kolumna 'nieznan' (gdzie jeszcze mozna odkrywac)")

wyczysc()
ok(L.karta("jaguar"), "karta gatunku")
zaSzerokie = 0
for _, s in ipairs(wypisane) do
  for l in tostring(s):gmatch("[^\n]+") do
    local goly = l:gsub("<[^>]+>", "")
    if W.dlugosc(goly) > 92 then zaSzerokie = zaSzerokie + 1; print("    ZA SZEROKA: " .. goly) end
  end
end
rowne(zaSzerokie, 0, "karta: zadna linia nie szersza niz 92 znaki")
ok(tekstEkranu():find("pewne", 1, true) ~= nil, "karta pokazuje, co probuje nastepnym razem")
wyczysc()
ok(not L.karta("smok"), "nieznany gatunek: bez karty")
local ekran = tekstEkranu()
ok(ekran:find("nie oprawialem", 1, true) ~= nil, "...z podpowiedzia, co wpisac")
ok(ekran:find("=x=", 1, true) == nil, "...i bez ramki tablicy")

-- ============================================================================
print("\n=== 14b. nauka bierna (gracz cial starym /low) ===")
-- ============================================================================
-- Alias /low zostaje w profilu, wiec gracz moze z niego skorzystac. Linia
-- "Zaczynasz sprawnie wycinac <czesc> z ciala <mob>" i tak mowi wszystko,
-- czego nam trzeba, wiec uczymy sie takze wtedy, gdy nie my tniemy.
ok(not L.stan.aktywny, "modul nic nie oprawia")
ok(L.wpisCzesci("warg", "skore") == nil, "warga nikt jeszcze nie oprawial")
wyczysc()
odpal("lowiectwo-zaczynam", "Zaczynasz sprawnie wycinac skore z ciala brunatnego szybkiego warga.",
      { "", "skore", "brunatnego szybkiego warga" })
rowne(#wyslane, 0, "biernie: nic nie wysylamy")
ok(not L.stan.aktywny, "...i nie zaczynamy oprawiania")
odpal("lowiectwo-wyciete", "Wycinasz brunatna szybka skore z ciala brunatnego szybkiego warga.",
      { "", "brunatna szybka skore", "brunatnego szybkiego warga" })
local wargSkora = L.wpisCzesci("warg", "skore")
rowne(wargSkora and tonumber(wargSkora.udane), 1, "wyciecie gracza zapisane w wiedzy")
rowne(wargSkora and wargSkora.rzecz, "brunatna szybka skore", "...z nazwa rzeczy")
ok(L.wpisGatunku("warg") ~= nil, "gatunek dopisany do spisu")
rowne(L.cialGatunku("warg"), 0, "...ale bez zliczania ciala (nie my liczylismy)")
ok(tekstEkranu():find("zapisane z Twojego ciecia", 1, true) ~= nil, "...i jedna linia o nowym odkryciu")
-- samo "Wycinasz" bez wczesniejszego "Zaczynasz" niczego nie zapisuje
L.obserwacja = nil
wyczysc()
odpal("lowiectwo-wyciete", "Wycinasz lape niedzwiedzia z ciala wielkiego brunatnego niedzwiedzia.",
      { "", "lape niedzwiedzia", "wielkiego brunatnego niedzwiedzia" })
ok(L.wpisGatunku("niedzwiedz") == nil, "samo 'Wycinasz' bez 'Zaczynasz' nic nie zapisuje (nie wiemy, o ktora czesc chodzilo)")
-- obserwacja z innego gatunku nie przykleja sie do tego wyciecia
odpal("lowiectwo-zaczynam", "Zaczynasz sprawnie wycinac oko z ciala brunatnego szybkiego warga.",
      { "", "oko", "brunatnego szybkiego warga" })
odpal("lowiectwo-wyciete", "Wycinasz lape niedzwiedzia z ciala wielkiego brunatnego niedzwiedzia.",
      { "", "lape niedzwiedzia", "wielkiego brunatnego niedzwiedzia" })
ok(L.wpisCzesci("warg", "oko") == nil, "obserwacja warga nie przykleja sie do niedzwiedzia")

-- ============================================================================
print("\n=== 15. nic nie poszlo do gry poza maszyna stanow ===")
-- ============================================================================
wyczysc()
L.komenda("")
L.komenda("jaguar")
rowne(#wyslane, 0, "komendy pokazujace nic nie wysylaja")

-- ============================================================================
print("\n=== 16. wiele cial w jednej lokacji (29.09.2026) ===")
-- ============================================================================
-- Zgloszenie: "moge ciac z jednego ciala tylko, tego ktore zabilem jako
-- ostatnie". Zmierzone na logu 2026-09-29#20-20-36 (Moria): przy TRZECH
-- trupach w lokacji gole "wytnij ... z ciala" trafialo w zabitego NAJPOZNIEJ,
-- a 49 z 60 cial wyszlo z lokacji nietknietych.
-- Do reszty siega sie liczebnikiem: "wez miecz z drugiego ciala" ->
-- "Bierzesz wysluzony masywny miecz z ciala prostonosego zielonowlosego orka."
-- (trzy takie pary w logach - forma potwierdzona odpowiedzia gry).

rowne(L.adresCiala(1), "z ciala", "1. cialo: 'z ciala' (ostatnio zabite)")
rowne(L.adresCiala(2), "z drugiego ciala", "2. cialo: 'z drugiego ciala' (forma z logu)")
rowne(L.adresCiala(3), "z trzeciego ciala", "3. cialo")
rowne(L.adresCiala(8), "z osmego ciala", "8. cialo")
ok(L.adresCiala(9) == nil, "dziewiatego juz nie nazywamy")

-- rejestr cial: swieze na poczatek, zmiana lokacji zeruje
L.nowaLokacja()
rowne(L.iloscCial(), 0, "nowa lokacja: zero cial")
odpal("lowiectwo-trup", "9 Zabiles dlugorekiego jednookiego splugawionego goblina.",
      { "", "dlugorekiego jednookiego splugawionego goblina" })
odpal("lowiectwo-trup", "9 Gorzom zabil silnego ohydnego goblina.",
      { "", "silnego ohydnego goblina" })
rowne(L.iloscCial(), 2, "dwa zabicia = dwa ciala")
rowne(L.trupy[1], "silnego ohydnego goblina", "swiezsze cialo jest PIERWSZE (tak widzi je gra)")

-- pogrzeb zabiera cialo (alias gracza; 622 udane rytualy w logach)
odpal("lowiectwo-pogrzeb",
      "Z namaszczeniem zaczynasz pradawny rytual pogrzebowy. Wonnymi olejkami nacierasz cialo "
      .. "silnego ohydnego goblina rownoczesnie proszac Graama by ten w swej laskawosci przyjal ducha.",
      { "", "silnego ohydnego goblina" })
rowne(L.iloscCial(), 1, "pogrzeb zabiera cialo z rejestru")
rowne(L.trupy[1], "dlugorekiego jednookiego splugawionego goblina", "  ...wlasnie to pogrzebane")

odpal("lowiectwo-rozklad", "Cialo dlugorekiego jednookiego splugawionego goblina rozklada sie, "
      .. "pozostawiajac po sobie tylko smetne resztki.",
      { "", "dlugorekiego jednookiego splugawionego goblina" })
rowne(L.iloscCial(), 0, "rozklad tez zabiera cialo")

-- --- ciecie po kolei --------------------------------------------------------
L.nowaLokacja()
wyczysc()
L.komenda("tnij")
rowne(ostatnie():match("z .* ciala$") or ostatnie():match("z ciala$"), "z ciala",
      "'lowiectwo tnij' zaczyna od ciala nr 1")
ok(L.stan.wszystkie == true, "  ...i jedzie przez wszystkie")

-- pierwsze cialo: sama odmowa na kazda czesc -> koniec ciala, przechodzimy na drugie
local strazak = 0
while L.stan.aktywny and L.stan.cialo == 1 and strazak < 120 do
  strazak = strazak + 1
  odpal("lowiectwo-nie-ma", "W ciele czarnego masywnego orka nie ma niczego takiego.",
        { "", "czarnego masywnego orka" })
  tyknij(1.0)
end
ok(L.stan.aktywny, "po pierwszym ciele dalej pracuje")
rowne(L.stan.cialo, 2, "  ...i siega po drugie cialo")
tyknij(1.0)
-- Komenda na drugie cialo mogla juz pojsc w trakcie petli wyzej (timery),
-- wiec szukamy jej w CALEJ liscie wyslanych, nie tylko w ostatniej.
local naDrugie = false
for _, c in ipairs(wyslane) do
  if c:find("z drugiego ciala", 1, true) then naDrugie = true break end
end
ok(naDrugie, "  ...komenda idzie na 'z drugiego ciala'")

-- drugie cialo to TO SAMO, co pierwsze (lista przesunela sie po pogrzebie)
odpal("lowiectwo-nie-ma", "W ciele czarnego masywnego orka nie ma niczego takiego.",
      { "", "czarnego masywnego orka" })
tyknij(1.0)
rowne(L.stan.cialo, 3, "juz obrobione cialo pomijam od razu")
ok(L.stan.pominiete == 1, "  ...i licze, ze jedno bylo pominiete")

-- gra mowi, ze kolejnego ciala nie ma -> koniec lokacji
wyczysc()
odpal("lowiectwo-nie-ma-ciala", "Nie ma tu niczego takiego.", { "" })
ok(not L.stan.aktywny, "'Nie ma tu niczego takiego.' konczy prace w lokacji")
ok(tekstEkranu():find("koniec lokacji", 1, true) ~= nil, "  ...z podsumowaniem lokacji")

-- Gdy gra na kolejny liczebnik MILCZY (zamiast powiedziec "Nie ma tu niczego
-- takiego."), to tez jest koniec stosu - a nie blad. Blad tylko przy PIERWSZYM.
L.komenda("stop")
L.nowaLokacja()
wyczysc()
L.komenda("tnij")
L.stan.cialo = 3                      -- udajemy, ze jestesmy juz przy trzecim
L.stan.gatunek = ""                   -- ...i gra nic o nim nie powiedziala
L.bezOdpowiedzi()
ok(not L.stan.aktywny, "cisza przy kolejnym ciele konczy lokacje")
ok(tekstEkranu():find("koniec lokacji", 1, true) ~= nil, "  ...spokojnie, bez bledu")

wyczysc()
L.komenda("tnij")
L.stan.gatunek = ""
L.bezOdpowiedzi()
ok(tekstEkranu():find("nie ma tu ciala", 1, true) ~= nil,
   "cisza przy PIERWSZYM ciele to nadal ostrzezenie")
L.komenda("stop")

-- --- wybor jednego ciala ----------------------------------------------------
wyczysc()
L.komenda("tnij 2")
ok((ostatnie() or ""):find("z drugiego ciala", 1, true) ~= nil, "'lowiectwo tnij 2' tnie drugie cialo")
ok(L.stan.wszystkie == false, "  ...i tylko je (bez przechodzenia dalej)")
L.komenda("stop")

wyczysc()
L.komenda("tnij 1")
ok((ostatnie() or ""):find("z ciala", 1, true) ~= nil, "'lowiectwo tnij 1' = dawne zachowanie")
ok(L.stan.wszystkie == false, "  ...tylko ostatnio zabite")
L.komenda("stop")

wyczysc()
L.komenda("tnij 99")
ok(tekstEkranu():find("tnij", 1, true) ~= nil, "zly numer ciala tlumaczy skladnie")
rowne(#wyslane, 0, "  ...i nic nie wysyla do gry")

-- ============================================================================
print("\n=== 17. /om - odkladanie czesci ciala (29.09.2026) ===")
-- ============================================================================
-- Zgloszenie: "/om mialo odkladac czesci ciala ktore mam w inwentarzu wyciete
-- z cial, nie chcialem zebys cos chowal; to co ci wkleilem mialo byc
-- przykladem i miales uzyc z tego NAZW czesci ciala, aby miec je wszystkie".
-- Czyli: komenda gry "odloz" (198 razy "Odkladasz ..." w logach), zaden
-- pojemnik. Wklejony alias /sak jest tu WYLACZNIE zrodlem nazw.
-- Formy mnogie sa dodatkowo potwierdzone wlasnymi komendami gracza z logow:
-- "odloz czaszki", "odloz kly", "odloz uszy", "odloz zeby", "odloz lopatki",
-- "odloz rzepki", "odloz serca", "odloz miesa".

-- nazwy z aliasu /sak (20 trofeow) + miesa i skory z ctrl+M gracza
local SAK = "otworz sakwe;wloz gruczoly do sakwy;wloz odnoza do sakwy;wloz nerki do sakwy;"
         .. "wloz uszy do sakwy;wloz serca do sakwy;wloz kly do sakwy;wloz czaszki do sakwy;"
         .. "wloz czaszki do sakwy;wloz zeby do sakwy;wloz lapki do sakwy;wloz igielki do sakwy;"
         .. "wloz kosci do sakwy;wloz piora do sakwy;wloz oczy do sakwy;wloz lopatki do sakwy;"
         .. "wloz rzepki do sakwy;wloz paznokcie do sakwy;wloz skalpy do sakwy;wloz nosy do sakwy;"
         .. "wloz skrzydla do sakwy;wloz pancerze do sakwy;zamknij sakwe"
local NAZWY = {}
for k in SAK:gmatch("wloz (%a+) do sakwy") do NAZWY[k] = true end
NAZWY["miesa"] = true                      -- /wsmdp (ctrl+M) gracza
NAZWY["skory"] = true

local komendy, bezMnogiej = L.planOdkladania()

rowne(#bezMnogiej, 0, "kazda czesc z L.CZESCI ma znana liczbe mnoga")
rowne(#komendy, #L.CZESCI, "jedna komenda na czesc, bez nadmiaru")

-- NIC nie chowamy: zaden pojemnik, zadne otwieranie
local podejrzane = {}
for _, k in ipairs(komendy) do
  if k:find("wloz ") or k:find("otworz ") or k:find("zamknij ") or k:find("sakw") or k:find("plecak") then
    podejrzane[#podejrzane + 1] = k
  end
end
rowne(#podejrzane, 0, "zadnego chowania do pojemnika"
      .. (#podejrzane > 0 and (": " .. table.concat(podejrzane, ", ")) or ""))

-- kazda komenda to "odloz <mnoga>", a nazwy pochodza z aliasu gracza
local obce, nasze = {}, {}
for _, k in ipairs(komendy) do
  local co = k:match("^odloz (%a+)$")
  if co then nasze[co] = true; if not NAZWY[co] then obce[#obce + 1] = co end
  else obce[#obce + 1] = k end
end
rowne(#obce, 0, "wszystko to 'odloz [czesc]' z nazw gracza"
      .. (#obce > 0 and (": " .. table.concat(obce, ", ")) or ""))

local zgubione = {}
for k in pairs(NAZWY) do if not nasze[k] then zgubione[#zgubione + 1] = k end end
rowne(#zgubione, 0, "zadna nazwa z Twojego wpisu nie zginela"
      .. (#zgubione > 0 and (": " .. table.concat(zgubione, ", ")) or ""))
rowne(#komendy, 22, "  ...czyli 22 rodzaje czesci (20 trofeow + miesa i skory)")

-- nieregularne formy, ktorych zadna regula by nie wyliczyla
rowne(L.MNOGA["ucho"], "uszy", "ucho -> uszy")
rowne(L.MNOGA["oko"], "oczy", "oko -> oczy")
rowne(L.MNOGA["kiel"], "kly", "kiel -> kly")
rowne(L.MNOGA["zab"], "zeby", "zab -> zeby")

-- --- lista rosnie sama razem z L.CZESCI ------------------------------------
L.komenda("czesc +grzywe")
local _, brak2 = L.planOdkladania()
rowne(#brak2, 1, "nowa czesc bez formy mnogiej jest zgloszona")
rowne(brak2[1], "grzywe", "  ...i wiadomo ktora")
L.komenda("mnoga grzywe = grzywy")
rowne(L.MNOGA["grzywe"], "grzywy", "'lowiectwo mnoga grzywe = grzywy' uczy formy")
local k3, brak3 = L.planOdkladania()
rowne(#brak3, 0, "  ...i juz nie brakuje zadnej")
local maGrzywy = false
for _, k in ipairs(k3) do if k == "odloz grzywy" then maGrzywy = true end end
ok(maGrzywy, "nowa czesc wchodzi do /om sama (bez ruszania aliasu)")
L.komenda("czesc -grzywe")

-- --- wyslanie --------------------------------------------------------------
wyczysc()
L.odloz()
rowne(#wyslane, #komendy, "/om wysyla tyle komend, ile zaplanowal")
ok((wyslane[1] or ""):find("^odloz "), "  ...i kazda zaczyna sie od 'odloz'")
ok(tekstEkranu():find("odkladam", 1, true) ~= nil, "  ...a modul mowi, co zrobil")

-- ============================================================================
print("\n=== 18. w walce nie oprawiamy (02.10.2026) ===")
-- ============================================================================
-- Zgloszenie: "lazik exp z wlaczonym lowiectwem auto nie przewiduje czasu na
-- lowiectwo". Wycinanie to czynnosc czasowa - w jej trakcie gra odbija leczenie
-- najemnika i atak. Tryb auto dostaje sygnal po PIERWSZYM trupie, czyli zwykle
-- w srodku walki z reszta stada - wiec w walce tylko odkladamy.
local walka = true
wl.expowisko = {
  stan = { aktywny = true, faza = "walka" },
  wrogowie = function() return walka and { { desc = "wsciekly czujny piekielny ogar" } } or {} end,
}
L.komenda("stop")
L.nowaLokacja()
L.komenda("auto wl")
wyczysc(); timery = {}
rowne(L.zajete(), nil, "nic nie robie - L.zajete() = nil")
odpal("lowiectwo-nie-humanoid", "Rytual ten podziala tylko na ciala humanoidow.", { "" })
tyknij(5.0)
ok(not L.stan.aktywny, "Rytual w trakcie walki: NIE zaczynam ciac")
rowne(#wyslane, 0, "  ...nic nie idzie do gry")
local co, tnie = L.zajete()
rowne(co, "czekam z oprawianiem do konca walki", "  ...L.zajete() mowi lazikowi, ze czekam")
rowne(tnie, false, "  ...ale jeszcze nie tne")
ok(tekstEkranu():find("gdy skonczy sie walka", 1, true) ~= nil, "  ...i mowi o tym raz")
-- walka sie skonczyla
walka = false
wl.expowisko.stan.faza = "po-walce"
tyknij(L.PO_WALCE_S + 0.1)
ok(L.stan.aktywny, "koniec walki - biore sie za ciala")
ok((ostatnie() or ""):find("^wytnij ") ~= nil, "  ...pierwsze 'wytnij'")
co, tnie = L.zajete()
rowne(co, "oprawiam ciala", "  ...L.zajete() = oprawiam")
rowne(tnie, true, "  ...i naprawde tne")

-- walka wybucha w trakcie: wstrzymane, po walce wznowione bez obrobionych cial
odpal("lowiectwo-zaczynam", "Zaczynasz sprawnie wycinac mieso z ciala mocnego szczuplego piekielnego ogara.",
      { "", "mieso", "mocnego szczuplego piekielnego ogara" })
L.stan.zrobione["innego obrobionego ogara"] = true
walka = true
wl.expowisko.stan.faza = "walka"
wyczysc()
ok(L.wstrzymaj("walka") == true, "L.wstrzymaj - przerywam oprawianie")
ok(not L.stan.aktywny, "  ...nie tne")
rowne((L.zajete()), "czekam z oprawianiem do konca walki", "  ...czekam do konca walki")
tyknij(6.0)
rowne(#wyslane, 0, "  ...w walce nic nie wysylam")
walka = false
wl.expowisko.stan.faza = "po-walce"
tyknij(L.PO_WALCE_S + 0.1)
ok(L.stan.aktywny, "po walce wracam do cial")
ok(L.stan.zrobione["innego obrobionego ogara"] == true, "  ...pamietajac, ktore juz obrobilem")
ok(L.stan.wszystkie == true, "  ...wszystkie ciala po kolei")

-- poza walka auto zaczyna od razu, ale i tak przez "zaraz" (lazik nie ruszy w tej chwili)
L.komenda("stop")
wyczysc(); timery = {}
walka = false
wl.expowisko.stan.faza = "po-walce"
odpal("lowiectwo-nie-humanoid", "Rytual ten podziala tylko na ciala humanoidow.", { "" })
rowne((L.zajete()), "zaraz oprawiam ciala", "poza walka: od pierwszej chwili L.zajete() mowi 'zaraz'")
tyknij(L.ODSTEP_S)
ok(L.stan.aktywny, "  ...i po chwili tne")
-- reczne "lowiectwo stop" odwoluje tez odlozone oprawianie
L.komenda("stop")
walka = true
wl.expowisko.stan.faza = "walka"
odpal("lowiectwo-nie-humanoid", "Rytual ten podziala tylko na ciala humanoidow.", { "" })
ok(L.czeka ~= nil, "znowu odlozone na koniec walki")
L.komenda("stop")
ok(L.czeka == nil and L.zajete() == nil, "'lowiectwo stop' odwoluje odlozone oprawianie")
-- zmiana lokacji: ciala zostaly w tamtej - nie wracamy do nich
odpal("lowiectwo-nie-humanoid", "Rytual ten podziala tylko na ciala humanoidow.", { "" })
L.nowaLokacja()
ok(L.czeka == nil, "nowa lokacja odwoluje odlozone oprawianie")
-- bez modulu expowiska nie wiemy, czy trwa walka - jak dawniej, tniemy od razu
wl.expowisko = nil
ok(L.wWalce() == false, "bez expowiska: L.wWalce() = false (jak dawniej)")
L.komenda("auto wyl")
L.komenda("stop")

-- ============================================================================
print("\n=== 19. NAJPIERW PRZESZUKANIE, potem 'wytnij' z listy gry (02.10.2026) ===")
-- ============================================================================
-- Zgloszenie: "zrob branie listy z wyszukanych czesci cial do wyrwania lub
-- wyciecia, ale zawsze wycinaj bez wyrywania". Linie DOSLOWNIE z logow
-- 2026-09-29#07-16-59, #20-20-36 i #21-23-42 (12 list, 10 roznych).
local function wyslanoKiedys(k)
  for _, c in ipairs(wyslane) do if c == k then return true end end
  return false
end
local function wyslanoZaczynajac(prefiks)
  for _, c in ipairs(wyslane) do if c:sub(1, #prefiks) == prefiks then return true end end
  return false
end
-- Kazda komenda wyslana w tym bloku - do sprawdzenia warunku gracza na koncu.
local prawdziwySend = send
local wszystkieKomendy = {}
send = function(c, ...) wszystkieKomendy[#wszystkieKomendy + 1] = tostring(c); return prawdziwySend(c, ...) end
local function lista(tekst)
  return "Po dokladnym przeszukaniu ciala stwierdzasz, ze moglbys sprobowac wyrwac lub wyciac "
         .. tekst .. " oraz upuscic troche krwi."
end
local function rozbior(tekst)
  local czesci, nieznane = L.rozbierzPrzeszukanie(lista(tekst))
  local out = {}
  for _, x in ipairs(czesci or {}) do out[#out + 1] = x.czesc .. "=" .. x.ile end
  return table.concat(out, ","), nieznane
end
rowne((rozbior("dwie rzepki")), "rzepke=2", "'dwie rzepki' -> rzepke x2 (pojedyncza do 'wytnij')")
rowne((rozbior("dwie nerki")), "nerke=2", "'dwie nerki' -> nerke x2")
rowne((rozbior("trzy paznokcie i dwie nerki")), "paznokiec=3,nerke=2", "'trzy paznokcie i dwie nerki'")
rowne((rozbior("dwie lopatki")), "lopatke=2", "'dwie lopatki'")
rowne((rozbior("dwie kosci, dwie lopatki i dwie nerki")), "kosc=2,lopatke=2,nerke=2",
      "'dwie kosci, dwie lopatki i dwie nerki' - KOSC, nie 'kosci' (gracz probowal 'wytnij kosci': 'nie ma')")
rowne((rozbior("dwa zeby i piec paznokci")), "zab=2,paznokiec=5", "'piec paznokci' - dopelniacz po pieciu")
rowne((rozbior("cztery zeby")), "zab=4", "'cztery zeby'")
rowne((rozbior("cztery paznokcie")), "paznokiec=4", "'cztery paznokcie'")
rowne((rozbior("czaszke")), "czaszke=1", "'czaszke' - pojedyncza bez liczebnika")
rowne((rozbior("czaszke i dwoje uszu")), "czaszke=1,ucho=2", "'dwoje uszu' - liczebnik zbiorowy")
local _, obce = rozbior("dwa rogi")
rowne(#obce, 1, "nieznana czesc z liczebnikiem idzie do 'nie znam'")
ok(L.rozbierzPrzeszukanie("Nie udalo ci sie znalezc niczego interesujacego.") == nil, "inna linia - nil")
local samaKrew = L.rozbierzPrzeszukanie("Po dokladnym przeszukaniu ciala stwierdzasz, ze moglbys sprobowac upuscic troche krwi.")
rowne(samaKrew and #samaKrew, 0, "sama krew (gdyby gra tak powiedziala) - nic do wyciecia")

-- Wiedza z wczesniejszych cial: oko i czaszka JUZ wychodzily z hobgoblina.
-- Czaszke przeszukanie wymienia (z logow), oka - jeszcze nigdy.
L.zapiszUdane("hobgoblin", "oko", "oko hobgoblina")
L.zapiszUdane("hobgoblin", "czaszke", "czaszke hobgoblina")
ok(L.zaufane["czaszke"] and not L.zaufane["oko"], "przeszukanie wymienia czaszke (logi), o oku nic nie wiemy")

L.komenda("przeszukuj wl")
L.komenda("stop")
L.nowaLokacja()
wyczysc(); timery = {}
L.tnij(nil, { wszystkie = true })
rowne(ostatnie(), "przeszukaj cialo", "NAJPIERW 'przeszukaj cialo' - zadnych prob na slepo")
rowne(L.stan.faza, "szukam", "  ...faza: szukam")
rowne((L.zajete()), "oprawiam ciala", "  ...lazik wie, ze jestem zajety")
odpal("lowiectwo-przeszukuje", "Zaczynasz przeszukiwac cialo krzywozebego pobliznionego hobgoblina.",
      { "", "krzywozebego pobliznionego hobgoblina" })
rowne(L.stan.gatunek, "hobgoblin", "'Zaczynasz przeszukiwac' nazywa cialo - stad gatunek")
wyczysc()
local przedRzepka = L.wpisCzesci("hobgoblin", "rzepke")
odpal("lowiectwo-przeszukanie-lista", lista("dwie rzepki"), { lista("dwie rzepki") })
tyknij(L.ODSTEP_S)
rowne(ostatnie(), "wytnij rzepke z ciala", "z listy: 'wytnij rzepke' - wycinamy, NIE wyrywamy")
ok(tekstEkranu():find("w ciele rzepke x2", 1, true) ~= nil, "  ...i mowi, co jest w ciele")
odpal("lowiectwo-zaczynam", "Zaczynasz sprawnie wycinac rzepke z ciala krzywozebego pobliznionego hobgoblina.",
      { "", "rzepke", "krzywozebego pobliznionego hobgoblina" })
odpal("lowiectwo-wyciete", "Wycinasz rzepke hobgoblina z ciala krzywozebego pobliznionego hobgoblina.",
      { "", "rzepke hobgoblina", "krzywozebego pobliznionego hobgoblina" })
tyknij(L.ODSTEP_S)
rowne(ostatnie(), "wytnij rzepke z ciala", "druga rzepka (gra podala dwie)")
odpal("lowiectwo-zaczynam", "Zaczynasz sprawnie wycinac rzepke z ciala krzywozebego pobliznionego hobgoblina.",
      { "", "rzepke", "krzywozebego pobliznionego hobgoblina" })
odpal("lowiectwo-wyciete", "Wycinasz rzepke hobgoblina z ciala krzywozebego pobliznionego hobgoblina.",
      { "", "rzepke hobgoblina", "krzywozebego pobliznionego hobgoblina" })
wyczysc()
tyknij(L.ODSTEP_S)
rowne(ostatnie(), "wytnij oko z ciala",
      "po dwoch rzepkach nie probuje trzeciej; sprawdza OKO (gatunek je oddaje, a przeszukanie o oku milczy)")
ok(not wyslanoKiedys("wytnij czaszke z ciala"), "  ...czaszki nie sprawdza - przeszukanie ja zglasza, a tu jej nie bylo")
rowne(tonumber(L.wpisCzesci("hobgoblin", "rzepke").udane), (przedRzepka and tonumber(przedRzepka.udane) or 0) + 2,
      "rzepki zapisane w wiedzy o gatunku")
-- oka w tym ciele nie ma: to NIE jest pudlo gatunku (brak w jednym ciele)
local okoPrzed = tonumber(L.wpisCzesci("hobgoblin", "oko").pudel) or 0
odpal("lowiectwo-nie-ma", "W ciele krzywozebego pobliznionego hobgoblina nie ma niczego takiego.",
      { "", "krzywozebego pobliznionego hobgoblina" })
rowne(tonumber(L.wpisCzesci("hobgoblin", "oko").pudel) or 0, okoPrzed,
      "po przeszukaniu 'nie ma' NIE zapisuje pudla (to pudla kazaly pomijac rzepki)")
wyczysc()
tyknij(L.ODSTEP_S * 2)
rowne(ostatnie(), "przeszukaj drugie cialo", "cialo zrobione - przeszukuje DRUGIE ('ob drugie cialo' z logu)")
-- drugie: pusto
odpal("lowiectwo-przeszukuje", "Zaczynasz przeszukiwac cialo czarnego umiesnionego orka.",
      { "", "czarnego umiesnionego orka" })
wyczysc()
odpal("lowiectwo-przeszukanie", "Nie udalo ci sie znalezc niczego interesujacego.", { "" })
tyknij(L.ODSTEP_S * 2)
rowne(ostatnie(), "przeszukaj trzecie cialo", "'Nie udalo ci sie...' = pusto - od razu nastepne cialo")
ok(not wyslanoZaczynajac("wytnij"), "  ...bez zadnej proby wyciecia z pustego")
odpal("lowiectwo-nie-ma-ciala", "Nie ma tu niczego takiego.", { "" })
ok(not L.stan.aktywny, "'Nie ma tu niczego takiego.' na przeszukanie - koniec lokacji")
ok(L.licznik.przeszukan >= 2 and L.licznik.pustych >= 1, "liczniki: przeszukania i puste")

-- Gatunek oddal czesc, o ktorej przeszukanie milczalo -> komunikat, dalej sprawdzamy
L.nowaLokacja()
wyczysc(); timery = {}
L.tnij(nil, { wszystkie = true })
odpal("lowiectwo-przeszukuje", "Zaczynasz przeszukiwac cialo dlugorekiego ciemnozielonego hobgoblina.",
      { "", "dlugorekiego ciemnozielonego hobgoblina" })
odpal("lowiectwo-przeszukanie-lista", lista("dwa zeby i piec paznokci"), { "" })
tyknij(L.ODSTEP_S)
rowne(ostatnie(), "wytnij zab z ciala", "lista: najpierw zeby (kolejnosc gry), forma 'zab'")
odpal("lowiectwo-wyciete", "Wycinasz zab hobgoblina z ciala dlugorekiego ciemnozielonego hobgoblina.",
      { "", "zab hobgoblina", "dlugorekiego ciemnozielonego hobgoblina" })
tyknij(L.ODSTEP_S)
odpal("lowiectwo-wyciete", "Wycinasz zab hobgoblina z ciala dlugorekiego ciemnozielonego hobgoblina.",
      { "", "zab hobgoblina", "dlugorekiego ciemnozielonego hobgoblina" })
tyknij(L.ODSTEP_S)
rowne(ostatnie(), "wytnij paznokiec z ciala", "po dwoch zebach paznokcie ('piec paznokci' -> paznokiec)")
for _ = 1, 5 do
  odpal("lowiectwo-wyciete", "Wycinasz paznokiec hobgoblina z ciala dlugorekiego ciemnozielonego hobgoblina.",
        { "", "paznokiec hobgoblina", "dlugorekiego ciemnozielonego hobgoblina" })
  tyknij(L.ODSTEP_S)
end
rowne(ostatnie(), "wytnij oko z ciala", "piec paznokci i dalej: sprawdzam oko")
wyczysc()
odpal("lowiectwo-wyciete", "Wycinasz oko hobgoblina z ciala dlugorekiego ciemnozielonego hobgoblina.",
      { "", "oko hobgoblina", "dlugorekiego ciemnozielonego hobgoblina" })
ok(tekstEkranu():find("przeszukanie nie wymienilo 'oko'", 1, true) ~= nil,
   "oko wyszlo, choc lista go nie wymienila - mowi o tym")
rowne(L.licznik.sprawdzonych, 1, "  ...i liczy")
L.komenda("stop")

-- przeszukanie bez ciala: "Co chcesz przeszukac?" (odpowiedz gry z logu) = koniec stosu
L.nowaLokacja()
wyczysc(); timery = {}
L.tnij(nil, { wszystkie = true })
rowne(ostatnie(), "przeszukaj cialo", "start: przeszukaj cialo")
odpal("lowiectwo-nie-ma-ciala", "> Co chcesz przeszukac?", { "" })
ok(not L.stan.aktywny, "'Co chcesz przeszukac?' - nie ma ciala, koniec bez czekania")
ok(lapie("lowiectwo-nie-ma-ciala", "> Co chcesz przeszukac?"), "  ...wzorzec lapie odpowiedz z promptem")

-- gra zajeta w trakcie przeszukania: ta sama komenda po chwili
L.nowaLokacja()
wyczysc(); timery = {}
L.tnij(nil, { wszystkie = true })
wyczysc()
odpal("lowiectwo-zajety", "W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.", { "" })
tyknij(L.ZAJETY_S)
rowne(ostatnie(), "przeszukaj cialo", "zajety w trakcie przeszukania: ponawia 'przeszukaj cialo'")
-- gra milczy na przeszukanie pierwszego ciala: wracamy do prob czesc po czesci
wyczysc()
tyknij(L.ODPOWIEDZ_S + L.ODSTEP_S + 0.1)
ok(wyslanoZaczynajac("wytnij"), "brak odpowiedzi na przeszukanie: zapas - proby czesc po czesci")
ok(tekstEkranu():find("probuje czesc po czesci", 1, true) ~= nil, "  ...i mowi o tym")
L.komenda("stop")

-- cialo juz obrobione (lista przesunela sie po pogrzebie) - nastepne
L.nowaLokacja()
wyczysc(); timery = {}
L.tnij(nil, { wszystkie = true, zrobione = { [wl.txt.norm("krzywozebego pobliznionego hobgoblina")] = true } })
odpal("lowiectwo-przeszukuje", "Zaczynasz przeszukiwac cialo krzywozebego pobliznionego hobgoblina.",
      { "", "krzywozebego pobliznionego hobgoblina" })
tyknij(L.ODSTEP_S)
rowne(ostatnie(), "przeszukaj drugie cialo", "przeszukanie nazwalo cialo juz obrobione - biore nastepne")
L.komenda("stop")

-- nauka bierna: gracz sam przeszukal i lista wymienila oko - od teraz mu ufamy
ok(not L.stan.aktywny, "modul nic nie robi")
odpal("lowiectwo-przeszukanie-lista", lista("dwoje oczu i serce"), { "" })
ok(L.zaufane["oko"] == true and L.zaufane["serce"] == true, "lista z recznego przeszukania: oko i serce zaufane")
local wZaufane = L.ustawienia:jeden{ klucz = "zaufane" }
ok(wZaufane and tostring(wZaufane.wartosc):find("oko", 1, true) ~= nil, "  ...zapisane trwale (ustawienie 'zaufane')")
L.komenda("przeszukuj wyl")
wyczysc()
L.komenda("przeszukuj wl")
ok(tekstEkranu():find("najpierw 'przeszukaj cialo'", 1, true) ~= nil, "'lowiectwo przeszukuj wl' tlumaczy, co robi")
local wyrwij, wytnij = 0, 0
for _, k in ipairs(wszystkieKomendy) do
  if k:find("^wyrwij") then wyrwij = wyrwij + 1 end
  if k:find("^wytnij") then wytnij = wytnij + 1 end
end
ok(wytnij > 0, "w tym bloku poszlo " .. wytnij .. " x 'wytnij'")
rowne(wyrwij, 0, "...i ANI JEDNEGO 'wyrwij' - warunek gracza 02.10.2026")
send = prawdziwySend

print("")
if #failures > 0 then
  print("BLEDY (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  ZLE: " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY LOWIECTWA ZALICZONE")
