-- Test modulu "czym bije ktory mob" (modules/walka.lua), na materiale z gry.
--
-- CO TEN TEST SPRAWDZA
-- --------------------
-- 1. ROZBIOR (wl.walka.linia) na liniach przepisanych DOSLOWNIE z logow
--    (tools/tests/logi/walka.txt): mob w mianowniku bez ozdobnika, bron jak
--    w zdaniu, odsiew najemnika / Ciebie / czesci ciala.
-- 2. WZORZEC TRIGGERA - przez tools/tests/zaslepka_rex.lua, tak jak robi to
--    tools/tests/wzorce.lua. Kazda linia, ktora rozbior ma rozpoznac, musi tez
--    przejsc przez zarejestrowany wzorzec - inaczej powtorzylibysmy blad
--    rytualu pogrzebowego (funkcja dziala, trigger nigdy nie odpala).
-- 3. ZAPIS do zbrojowni: para (mob, bron) trafia do znalezisk jako
--    skad = "walka", druga taka sama linia NIE dubluje wiersza, a wpis jest
--    potem widoczny przez zb.coWypadaZ - takze przy pytaniu w BIERNIKU
--    ("Zabiles wielkiego poteznego minotaura"), bo tak pyta podpowiedz po
--    zabiciu. To jest sedno: linia walki jest w mianowniku, reszta zestawu
--    zna moby z biernika i dopelniacza.
-- 4. Bramka najemnika: gdy wl.najemnik.teraz() mowi "to najemnik", linia
--    nie idzie do bazy nawet, gdy podmiot wyglada jak mob.
-- 5. Komenda "wl walka" naprawde sie wywoluje i cos wypisuje.
--
-- Czego NIE sprawdza: Mudleta. Wszystko chodzi na zaslepkach.

local BASE = "e:/programy/Warlock-scripts"
local failures = {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end
local function rowne(a, b, msg)
  ok(a == b, msg .. "  (dostalem: " .. string.format("%q", tostring(a)) .. ")")
end

-- --- zaslepki Mudleta (te same, co w tools/tests/zbrojownia.lua) ------------

local wypisane = {}
function cecho(s) wypisane[#wypisane + 1] = tostring(s) end
function echo(s) wypisane[#wypisane + 1] = tostring(s) end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempRegexTrigger", "tempTrigger", "tempBeginOfLineTrigger",
                     "tempExactMatchTrigger", "tempComplexRegexTrigger", "tempTimer",
                     "registerAnonymousEventHandler" }) do _G[n] = newId end
local zarejestrowaneAliasy = {}
function tempAlias(regex, kod)
  zarejestrowaneAliasy[regex] = kod
  return newId()
end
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

local ostrzezenia = {}
assert(loadfile(BASE .. "/modules/core.lua"))()(wl)

-- Przechwycenie rejestracji triggerow (jak w tools/tests/wzorce.lua): rdzen
-- pamieta tylko ID, a test potrzebuje wzorca, probki i kodu.
local zarejestrowane = {}
local prawdziwyTrigger = wl.trigger
wl.trigger = function(spec)
  zarejestrowane[#zarejestrowane + 1] = spec
  return prawdziwyTrigger(spec)
end
assert(loadfile(BASE .. "/modules/wspolne/narzedzia.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wspolne/baza.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/skale.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/ocen.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/lup.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/widok.lua"))()(wl)
assert(loadfile(BASE .. "/modules/najemnik.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/zbrojownia.lua"))()(wl)
-- wl.warn przechwytujemy PO core (core je definiuje), a PRZED walka.lua,
-- zeby zliczyc ostrzezenia o nieznanych ozdobnikach.
local warnOryg = wl.warn
wl.warn = function(m) ostrzezenia[#ostrzezenia + 1] = tostring(m) end
assert(loadfile(BASE .. "/modules/walka.lua"))()(wl)

local W = wl.walka
local zb = wl.zbrojownia
ok(W ~= nil, "modul wystawia wl.walka")
ok(type(W.linia) == "function", "wl.walka.linia istnieje")

-- --- wzorzec triggera -------------------------------------------------------

local wzorzec, probka
for _, t in ipairs(zarejestrowane) do
  if t.name == "walka-bron-moba" then
    for _, p in ipairs(t.patterns or {}) do
      if p[1] == "regex" then wzorzec = p[2] end
    end
    ok(type(t.sample) == "string" and t.sample ~= "", "trigger ma probke")
    probka = t.sample
  end
end
ok(wzorzec ~= nil, "trigger walka-bron-moba jest zarejestrowany z wzorcem regex")
ok(wzorzec and wzorzec:sub(1, #"^[> ]*") == "^[> ]*", "wzorzec znosi przyklejony prompt (^[> ]*)")

-- Wzorzec triggera uzywa "?" i "{n,m}" (opcjonalny znaczek przed linia,
-- liczniki "[CIOS 4/8] " paczki warlock_scripts, granica dlugosci nazwy), czyli
-- konstrukcji, ktorych zaslepka rex CELOWO nie tlumaczy. wl.pasuje zwraca dla
-- niego nil - "nie umiem ocenic". Nie udajemy tu zieleni: liczymy takie
-- przypadki i mowimy o nich na koncu, a wzorzec sprawdza druga droga z
-- CLAUDE.md - tools/tests/dump_wzorce.lua | tools/sprawdz_wzorce.py na
-- SUROWYM logu (pelne PCRE; 15.09.2026: lapie probke, 2865 trafien na logach
-- z 14.09, kazdy podmiot z fixture w zbiorze trafien).
local pozaPodzbiorem = 0
local function wzorzecLapie(tekst, etykieta)
  local r = wl.pasuje("regex", wzorzec, tekst)
  if r == nil then
    pozaPodzbiorem = pozaPodzbiorem + 1
    return
  end
  ok(r == true, etykieta)
end
if probka then wzorzecLapie(probka, "trigger lapie wlasna probke") end

-- --- material ---------------------------------------------------------------
--
-- Format opisany w naglowku tools/tests/logi/walka.txt.

local przypadki = {}
do
  local f = assert(io.open(BASE .. "/tools/tests/logi/walka.txt", "r"))
  local znacznik, komentarz = nil, ""
  for l in f:lines() do
    if l:sub(1, 1) == "#" then
      komentarz = l:gsub("^#%s*", "")
    elseif l == "" then
      -- separator
    elseif znacznik == nil then
      znacznik = l
    else
      przypadki[#przypadki + 1] = { znacznik = znacznik, linia = l, komentarz = komentarz }
      znacznik = nil
    end
  end
  f:close()
end
ok(#przypadki >= 20, "wczytano material (" .. #przypadki .. " linii z gry)")

-- --- 1 + 2: rozbior i wzorzec na kazdej linii ------------------------------
print("\n-- rozbior linii z gry --")

for _, p in ipairs(przypadki) do
  local rek, powod = W.linia(p.linia)
  local etykieta = p.komentarz:gsub("^.-%-%s+", "")   -- sam opis, bez "plik fiz."
  if p.znacznik:sub(1, 1) == "=" then
    local mob, bron = p.znacznik:match("^=(.-)|(.*)$")
    ok(rek ~= nil, etykieta .. ": rozpoznane  [" .. tostring(powod) .. "]")
    if rek then
      rowne(rek.mob, mob, etykieta .. ": mob")
      rowne(rek.bron, bron, etykieta .. ": bron")
    end
    -- Wzorzec triggera musi te linie zlapac, inaczej rozbior nigdy nie dostanie
    -- szansy. Zaslepka zwraca nil, gdy wzorzec wychodzi poza jej podzbior -
    -- wtedy mowimy to wprost, zamiast udawac zielone.
    wzorzecLapie(p.linia, etykieta .. ": wzorzec triggera lapie te linie")
  else
    local oczekiwany = p.znacznik:sub(2)
    ok(rek == nil, etykieta .. ": odsiane")
    rowne(powod, oczekiwany, etykieta .. ": powod odsiewu")
  end
end

rowne(#ostrzezenia, 0, "zaden ozdobnik z materialu nie jest 'nieznany' (spis W.ozdoby kompletny)")

-- --- siatka na nieznany ozdobnik -------------------------------------------
print("\n-- siatka na ozdobnik, ktorego nie ma w spisie --")
-- Chowamy spis i podajemy PRAWDZIWA nazwe z ozdobnikiem: regula "-ac" ma
-- odciac imieslow i ZGLOSIC to raz - bez spisu mob nie moze trafic do bazy
-- z ozdobnikiem w nazwie.
do
  local spis = W.ozdoby
  W.ozdoby = {}
  local mob, ogon = W.bezOzdoby("Dumny wladczy hobgoblin krecac mlynka drzewcem")
  rowne(mob, "Dumny wladczy hobgoblin", "bez spisu: imieslow na -ac odcina ozdobnik")
  rowne(ogon, "krecac mlynka drzewcem", "bez spisu: ogon to caly ozdobnik")
  rowne(#ostrzezenia, 1, "nieznany ozdobnik zglaszany przez wl.warn")
  W.bezOzdoby("Okrutny mlody hobgoblin krecac mlynka drzewcem")
  rowne(#ostrzezenia, 1, "...ale tylko RAZ na ten sam zwrot")
  local mob2 = W.bezOzdoby("Wrzeszczacy wyniosly hobgobor")
  rowne(mob2, "Wrzeszczacy wyniosly hobgobor", "przymiotnik na -acy w nazwie moba NIE jest ozdobnikiem")
  W.ozdoby = spis
  ostrzezenia = {}
end

-- --- czesci ciala ------------------------------------------------------------
print("\n-- czesci ciala vs bron --")
rowne(W.czescCiala("lewa lapa"), "lap", "lapa to czesc ciala")
rowne(W.czescCiala("najezona zebami paszcza"), "zeb", "paszcza (i zeby) to czesc ciala")
rowne(W.czescCiala("koscista piescia"), "piesc", "piesc to czesc ciala")
ok(W.czescCiala("krotka bojowa wlocznia") == nil, "wlocznia NIE jest czescia ciala")
ok(W.czescCiala("zakrzywionym stalowym mieczem") == nil, "miecz NIE jest czescia ciala")
ok(W.czescCiala("popekanym lekkim mlotem") == nil, "mlot NIE jest czescia ciala")
ok(W.czescCiala("ozdobnym starozytnym buzdyganem") == nil, "buzdygan NIE jest czescia ciala")
rowne(W.czescCiala("rozmyta lewa konczyna"), "konczyn", "konczyna zjawy to czesc ciala (log 16.09)")
rowne(W.czescCiala("rozmytymi konczynami"), "konczyn", "...takze w narzedniku l. mnogiej")
rowne(W.czescCiala("ramiona"), "ramion", "'ramiona' z rozbioru 'ocen' to czesc ciala")
ok(W.czescCiala("matowa wytrzymala para naramiennikow") == nil, "naramienniki NIE sa czescia ciala (rdzen 'ramion' nie siedzi w srodku slowa)")

-- --- sprzatanie katalogu po dawnych przeciekach -----------------------------
print("\n-- sprzatanie katalogu: czesci ciala i przyklejone ozdobniki --")
-- Wiersze przepisane z bazy uzytkownika (Database_wlznaleziska.db, 16.09.2026):
-- trzy "ramiona" z ogladu, "rozmyta lewa konczyna" z walki i mob z doklejonym
-- ozdobnikiem bez imieslowu. Do tego wiersz KONTROLNY, ktorego sprzatanie nie
-- ma prawa ruszyc.
do
  local function wiersz(skad, zrodlo, nazwa)
    zb.znaleziska:dodaj{
      klucz = "", nazwa = nazwa, rdzen = wl.lup.rdzen(nazwa), zrodlo = zrodlo,
      skad = skad, ile = 1, pewne = 1, gatunek = wl.lup.gatunek(zrodlo),
      obszar = "", lokacja = "", idLokacji = "",
    }
  end
  wiersz("oglad", "odpychajacy chudy ork", "ramiona")
  wiersz("oglad", "smierdzacy krostowaty ork", "ramiona")
  wiersz("oglad", "okrutny chudy hobgoblin", "ramiona")
  wiersz("walka", "Rozmazana mglista zjawa", "rozmyta lewa konczyna")
  wiersz("walka", "Dumny wladczy splugawiony hobgoblin z przerazliwym swistem obucha",
         "plomiennym inkrustowanym splugawionym buzdyganem otoczonym delikatna zolta poswiata")
  wiersz("walka", "Okrutny chudy hobgoblin", "krotka bojowa wlocznia")   -- kontrolny
  wiersz("cialo", "odpychajacego chudego orka", "ramiona")               -- inny rodzaj: nie ruszamy
  local przedSprzataniem = #zb.znaleziska:wszystko()

  local w = W.sprzatnijKatalog()
  rowne(w.czesci, 4, "usuniete cztery wiersze z czescia ciala (3x ramiona, konczyna)")
  rowne(w.ozdobniki, 1, "odklejony jeden ozdobnik")
  rowne(#zb.znaleziska:wszystko(), przedSprzataniem - 4, "w katalogu ubylo dokladnie cztery wiersze")
  rowne(#zb.znaleziska:znajdz{ nazwa = "ramiona", skad = "oglad" }, 0, "zadnych 'ramion' z ogladu")
  rowne(#zb.znaleziska:znajdz{ nazwa = "ramiona", skad = "cialo" }, 1, "wiersz innego rodzaju nietkniety (nie oceniamy go)")
  rowne(#zb.znaleziska:znajdz{ zrodlo = "Okrutny chudy hobgoblin", nazwa = "krotka bojowa wlocznia" }, 1, "wiersz kontrolny nietkniety")
  local poprawiony = zb.znaleziska:jeden{ nazwa = "plomiennym inkrustowanym splugawionym buzdyganem otoczonym delikatna zolta poswiata" }
  ok(poprawiony ~= nil, "wiersz z ozdobnikiem nadal jest")
  if poprawiony then
    rowne(poprawiony.zrodlo, "Dumny wladczy splugawiony hobgoblin", "...ale zrodlo bez ozdobnika, z wielka litera")
    rowne(poprawiony.gatunek, wl.lup.gatunek("Dumny wladczy splugawiony hobgoblin"), "...i gatunek przeliczony")
  end

  local w2 = W.sprzatnijKatalog()
  rowne(w2.czesci + w2.ozdobniki + w2.najemnicy, 0, "drugi przebieg nie ma juz czego robic (leniwy, cichnie)")

  -- najemnik zapisany jako mob (log 17.09.2026: Brumb miedzy reload a rozkazem)
  wiersz("walka", "Brumb", "grawerowana ozdobna mizerykordia")
  wiersz("oglad", "brumb", "plomienista czarna pawez otoczona delikatna szara poswiata")
  local wPrzed = W.sprzatnijKatalog()
  rowne(wPrzed.najemnicy, 0, "Brumb nieznany: wiersze zostaja (nie zgadujemy, kto jest najemnikiem)")
  wl.najemnik.zapamietajZnanego("Brumb", "wezwanie")
  local wPo = W.sprzatnijKatalog()
  rowne(wPo.najemnicy, 2, "Brumb znany: dwa wiersze (walka + oglad) usuniete z katalogu")
  rowne(#zb.znaleziska:znajdz{ zrodlo = "Brumb" }, 0, "...i nie ma go w znaleziskach")

  -- W bazie uzytkownika czysta nazwa JUZ MA swoj wiersz z ta bronia (inne
  -- ciosy szly bez ozdobnika) - wtedy nie ma byc dubla, tylko licznik.
  wiersz("walka", "Dumny wladczy splugawiony hobgoblin z przerazliwym swistem obucha",
         "plomiennym inkrustowanym splugawionym buzdyganem otoczonym delikatna zolta poswiata")
  local w3 = W.sprzatnijKatalog()
  rowne(w3.ozdobniki, 1, "przyklejony wiersz obok czystego: policzony jako odklejony")
  local takie = zb.znaleziska:znajdz{ nazwa = "plomiennym inkrustowanym splugawionym buzdyganem otoczonym delikatna zolta poswiata" }
  rowne(#takie, 1, "...ale bez dubla - jeden wiersz")
  if takie[1] then
    rowne(takie[1].zrodlo, "Dumny wladczy splugawiony hobgoblin", "...pod czysta nazwa")
    rowne(tonumber(takie[1].ile), 2, "...z licznikiem zsumowanym (1 + 1)")
  end
  zb.znaleziska:usun{ nazwa = "ramiona" }
  zb.znaleziska:usun{ zrodlo = "Dumny wladczy splugawiony hobgoblin" }
  zb.znaleziska:usun{ zrodlo = "Okrutny chudy hobgoblin" }
end

-- --- 3: zapis do zbrojowni i odczyt w bierniku -------------------------------
print("\n-- zapis pary do zbrojowni --")

local przed = #zb.znaleziska:wszystko()
local rek = assert(W.linia("Wielki potezny minotaur wyprowadza uderzenie ozdobnym starozytnym buzdyganem, lecz Gorzom zastawia sie plomienista kunsztowna paweza otoczona delikatna szara poswiata."))
ok(W.zapisz(rek) == true, "pierwsza para idzie do katalogu")
rowne(#zb.znaleziska:wszystko() - przed, 1, "w znaleziskach przybyl jeden wiersz")
ok(W.zapisz(rek) == false, "ta sama para drugi raz NIE idzie do katalogu")
rowne(#zb.znaleziska:wszystko() - przed, 1, "...i wierszy dalej jest o jeden wiecej")
rowne(W.licznik.zapisow, 1, "licznik zapisow = 1")
rowne(W.licznik.powtorek, 1, "licznik powtorek = 1")

local wiersz
for _, z in ipairs(zb.znaleziska:wszystko()) do
  if z.skad == "walka" then wiersz = z end
end
ok(wiersz ~= nil, "wiersz ma skad = 'walka'")
if wiersz then
  rowne(wiersz.zrodlo, "Wielki potezny minotaur", "zrodlo = mob w mianowniku, bez ozdobnika")
  rowne(wiersz.nazwa, "ozdobnym starozytnym buzdyganem", "nazwa = bron tak, jak stoi w zdaniu")
  rowne(wiersz.gatunek, "minotaur", "gatunek z mianownika")
  rowne(tonumber(wiersz.pewne), 1, "wpis jest pewny (gra powiedziala to wprost)")
end

-- Podpowiedz po zabiciu pyta w BIERNIKU: "Zabiles wielkiego poteznego minotaura".
local lista = zb.coWypadaZ("wielkiego poteznego minotaura")
local znalazl = nil
for _, z in ipairs(lista) do
  if z.skad == "walka" and z.zrodlo == "Wielki potezny minotaur" then znalazl = z end
end
ok(znalazl ~= nil, "coWypadaZ w BIERNIKU znajduje wiersz z walki (ten sam okaz)")
if znalazl then rowne(znalazl.trafienie, "dokladne", "...jako trafienie dokladne (lup.toSamo laczy przypadki)") end

-- Inny okaz tego samego gatunku - trafienie gatunkowe, bo "walka" jest
-- w GATUNKOWE. Ale dopiero od DWOCH okazow (zb.progi.okazy): boss "Wielki
-- potezny minotaur" sam jeden nie robi reguly gatunku (16.09.2026: jego
-- buzdygan i plaszcz w poswiacie wracaly po kazdym zwyklym minotaurze).
lista = zb.coWypadaZ("ogromnego posepnego minotaura")
znalazl = nil
for _, z in ipairs(lista) do
  if z.skad == "walka" and z.zrodlo == "Wielki potezny minotaur" then znalazl = z end
end
ok(znalazl == nil, "jeden okaz z ta bronia: inny minotaur jej NIE dostaje")

local rek2 = assert(W.linia("Muskularny niebezpieczny minotaur wyprowadza uderzenie ozdobnym starozytnym buzdyganem, lecz Gorzom zastawia sie plomienista kunsztowna paweza otoczona delikatna szara poswiata."))
ok(W.zapisz(rek2) == true, "drugi okaz z ta sama bronia idzie do katalogu")
lista = zb.coWypadaZ("ogromnego posepnego minotaura")
znalazl = nil
for _, z in ipairs(lista) do
  if z.skad == "walka" and z.zrodlo == "Wielki potezny minotaur" then znalazl = z end
end
ok(znalazl ~= nil, "od dwoch okazow: inny okaz gatunku widzi bron z walki")
if znalazl then rowne(znalazl.trafienie, "gatunkowe", "...jako trafienie gatunkowe") end

-- Inny gatunek NIE widzi.
lista = zb.coWypadaZ("dumnego wladczego hobgoblina")
znalazl = false
for _, z in ipairs(lista) do
  if z.skad == "walka" and z.zrodlo == "Wielki potezny minotaur" then znalazl = true end
end
ok(not znalazl, "hobgoblin NIE widzi broni minotaura")

-- Katalog laczy bron z walki (narzednik) z wpisem z 'ocen' (mianownik).
ok(wl.lup.toSamo("ozdobny starozytny buzdygan", "ozdobnym starozytnym buzdyganem"),
   "toSamo: mianownik z katalogu = narzednik z linii walki (buzdygan)")
ok(wl.lup.toSamo("krotka bojowa wlocznia", "krotka bojowa wlocznia"),
   "toSamo: wlocznia (rodz. zenski, ta sama forma po zdjeciu ogonkow)")
ok(wl.lup.toSamo("zakrzywiony stalowy miecz", "zakrzywionym stalowym mieczem"),
   "toSamo: miecz")
ok(wl.lup.toSamo("masywny stalowy trojzab", "masywnym stalowym trojzebem"),
   "toSamo: trojzab/trojzebem (przeglos a/e w srodku slowa)")
ok(not wl.lup.toSamo("czarna ciezka szabla", "zakrzywiona lekka szabla"),
   "toSamo: inna szabla to inna szabla")

-- --- klucz gatunkowy: mianownik vs biernik -----------------------------------
print("\n-- klucz gatunkowy z mianownika --")
local G = wl.lup.gatunek
rowne(G("Wielki potezny minotaur"), G("wielkiego poteznego minotaura"), "minotaur = minotaura")
rowne(G("Dumny wladczy hobgoblin"), G("dumnego wladczego hobgoblina"), "hobgoblin = hobgoblina")
rowne(G("Silny pyszny hobgobor"), G("silnego pysznego hobgobora"), "hobgobor = hobgobora")
rowne(G("Czerwonooki klekoczacy szkielet"), G("czerwonookiego klekoczacego szkieletu"), "szkielet = szkieletu")
rowne(G("Rozwiane migotliwe widmo"), G("rozwianego migotliwego widma"), "widmo = widma")
rowne(G("Odrazajacy atletyczny ozywieniec"), G("odrazajacego atletycznego ozywienca"), "ozywieniec = ozywienca (regula -ec)")
rowne(G("Odrazajacy atletyczny ozywieniec"), "ozywienc", "klucz ozywienca to 'ozywienc'")
ok(G("Silny wielki gobor") ~= G("Garbaty maly goblin"), "gobor i goblin to rozne gatunki")
ok(G("Silny pyszny hobgobor") ~= G("Dumny wladczy hobgoblin"), "hobgobor i hobgoblin to rozne gatunki")
rowne(G("Masywny dlugoreki karzel"), G("masywnego dlugorekiego karla"), "karzel = karla (regula -rzel)")
ok(wl.lup.toSamo("Masywny dlugoreki karzel", "masywnego dlugorekiego karla"),
   "karzel/karla: ten sam okaz laczy tez toSamo")

-- --- 4: bramka najemnika -----------------------------------------------------
print("\n-- bramka najemnika --")
-- Trigger pyta wl.najemnik.teraz() PO rozbiorze. Otwieramy okno najemnika
-- prawdziwa linia rozkazu i sprawdzamy, ze podmiot-mob NIE trafia do bazy.
do
  local N = wl.najemnik
  local kod
  for _, t in ipairs(zarejestrowane) do
    if t.name == "walka-bron-moba" then kod = t.code end
  end
  ok(type(kod) == "function", "kod triggera jest dostepny")
  local przedZ = W.licznik.zapisow
  local przedN = W.licznik.najemnik

  -- otwieramy okno najemnika tak, jak zrobilaby to gra
  local otwarty = false
  for _, t in ipairs(zarejestrowane) do
    if t.name == "najemnik-rozkaz" then
      _G.line = "Rozkazujesz Gorzomowi: wesprzyj."
      _G.matches = { _G.line, "Gorzomowi", "wesprzyj." }
      t.code()
      otwarty = true
    end
  end
  ok(otwarty, "trigger otwierajacy okno najemnika istnieje")
  ok(N.teraz() == true, "okno najemnika otwarte")

  _G.line = "Okrutny mlody hobgoblin wyprowadza pchniecie krotka bojowa wlocznia, lecz Gorzom szczesliwie paruje je czarna ciezka szabla."
  _G.matches = { _G.line }
  kod()
  rowne(W.licznik.zapisow, przedZ, "w oknie najemnika: NIC nie poszlo do bazy")
  rowne(W.licznik.najemnik, przedN + 1, "w oknie najemnika: linia policzona jako najemnik")

  -- zamykamy okno pusta linia
  for _, t in ipairs(zarejestrowane) do
    if t.name == "najemnik-odliczanie" then
      _G.line = ""
      _G.matches = { "" }
      t.code()
    end
  end
  ok(N.teraz() == false, "okno najemnika zamknieta pusta linia")

  -- Nowy najemnik BEZ zadnego rozkazu (log 17.09.2026: Brumb, 222 linie walki):
  -- imie z "Wzywasz Brumba, placac ..." wystarcza, zeby nie trafil do katalogu.
  N.zapamietajZnanego("Brumb", "wezwanie")
  local przedZ2, przedN2 = W.licznik.zapisow, W.licznik.najemnik
  _G.line = "Brumb wyprowadza pchniecie grawerowana ozdobna mizerykordia, lecz energiczny dlugoreki goblin zastawia sie drewniana popekana tarcza."
  _G.matches = { _G.line }
  kod()
  rowne(W.licznik.zapisow, przedZ2, "Brumb (znany z wezwania, bez rozkazu): nic nie poszlo do bazy")
  rowne(W.licznik.najemnik, przedN2 + 1, "...policzony jako najemnik")
  ok(W.czyNajemnik("Brumb"), "czyNajemnik zna Brumba przez wl.najemnik.czyZnany")

  _G.line = "Okrutny mlody hobgoblin wyprowadza pchniecie krotka bojowa wlocznia, lecz Gorzom szczesliwie paruje je czarna ciezka szabla."
  _G.matches = { _G.line }
  kod()
  rowne(W.licznik.zapisow, przedZ + 1, "po zamknieciu okna ta sama linia idzie do bazy")

  -- sam Gorzom przez trigger: odsiew po imieniu, nie po oknie
  _G.line = "Gorzom wyprowadza ciecie polyskujaca blekitna szabla otoczona nikla blekitna poswiata, lecz wysoki krwistooki minotaur szczesliwie paruje je dluga ostra halabarda."
  _G.matches = { _G.line }
  kod()
  rowne(W.licznik.zapisow, przedZ + 1, "Gorzom jako podmiot nie idzie do bazy")
end

-- --- 5: komenda -------------------------------------------------------------
print("\n-- komenda 'wl walka' --")
do
  local kod = zarejestrowaneAliasy["^wl walka$"]
  ok(type(kod) == "function", "alias 'wl walka' zarejestrowany")
  if kod then
    wypisane = {}
    local okk, err = pcall(kod)
    ok(okk, "komenda wykonuje sie bez bledu  " .. tostring(err or ""))
    local tekst = table.concat(wypisane, "\n")
    ok(tekst:find("minotaur", 1, true) ~= nil, "wypis zawiera zapisana pare (minotaur)")
    ok(tekst:find("buzdyganem", 1, true) ~= nil, "wypis zawiera bron z pary")
  end
  local wpis
  for _, k in ipairs(wl.komendy or {}) do
    if k.komenda == "wl walka" then wpis = k end
  end
  ok(wpis ~= nil and type(wpis.opis) == "string" and wpis.opis ~= "",
     "komenda jest w spisie 'indra-pomoc' z opisem")
end

-- --- podsumowanie -----------------------------------------------------------
print("")
if pozaPodzbiorem > 0 then
  print(string.format("UWAGA: %d dopasowan wzorca triggera poza podzbiorem zaslepki rex - "
    .. "sprawdza je tools/sprawdz_wzorce.py (patrz naglowek testu)", pozaPodzbiorem))
end
if #failures > 0 then
  print("BLEDY (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  ZLE: " .. f) end
  os.exit(1)
else
  print("WSZYSTKIE TESTY WALKI ZALICZONE")
end
