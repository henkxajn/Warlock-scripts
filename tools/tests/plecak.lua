-- Test rysunku pojemnika (modules/plecak.lua) na zaslepkach.
--
-- CO SPRAWDZA
--   1. klasyfikacje rzeczy po RZECZOWNIKU, z priorytetem kategorii - w tym
--      cztery pomylki klasyfikatora paczki warlock_scripts (partyzana ->
--      klejnoty, kukri/kolczuga/buty -> inne) i pulapki: "kosc" vs "kosa",
--      "zbroje luskowe" vs luska, "szmaragdowy krysztal" vs szmaragd,
--      "lancuszek z symbolem" vs symbol;
--   2. liczebniki: slowne, cyfry, "wiele", "ogromny stos"; poswiata i jej
--      kolor; splugawienie; "nastepujace zbroje:" jako wskazowka gry;
--   3. zielnik: ziola w sloiku dostaja gatunek, a "male zolte grzyby" (kurka)
--      NIE sa "malego zoltawego grzyba" (opienka) - porownanie po temacie;
--   4. zbrojownia: oceniona bron dostaje kategorie z bazy i dopisek "S<suma>";
--   5. rysunek: kazda linia dokladnie tak szeroka jak okno (92 i 120), szelki
--      tylko dla plecaka/sakwy/torby, pokrywa dla sloika i kufra; szerokosc
--      z getColumnCount z ograniczeniem 80..160;
--   6. trigger, /oslo, /owor, kasowanie oryginalnej linii (i przelacznik),
--      przejecie po paczce (disableTrigger "plecaki") i po skrypcie Pojemniki.
-- Linie z gry przepisane doslownie z logow 11-15.09.2026 (po zlozeniu
-- linii logicznych - tools/rozwin_log.py).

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
local skasowane = 0
function deleteLine() skasowane = skasowane + 1 end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempRegexTrigger", "tempTrigger", "tempBeginOfLineTrigger",
                     "tempExactMatchTrigger", "tempComplexRegexTrigger", "tempTimer",
                     "registerAnonymousEventHandler" }) do _G[n] = newId end
local aliasy = {}
function tempAlias(regex, kod) aliasy[regex] = kod return newId() end
local zabiteAliasy = {}
function killAlias(n) zabiteAliasy[#zabiteAliasy + 1] = n return true end
local wylaczoneTriggery = {}
function disableTrigger(n) wylaczoneTriggery[#wylaczoneTriggery + 1] = n return true end
for _, n in ipairs({ "killTrigger", "killKey", "killTimer", "killAnonymousEventHandler" }) do
  _G[n] = function() return true end
end
local kolumnOkna = nil
function getColumnCount() return kolumnOkna end

assert(loadfile(BASE .. "/tools/tests/zaslepka_rex.lua"))()()
assert(loadfile(BASE .. "/tools/tests/zaslepka_db.lua"))()()

-- stary skrypt "Pojemniki" z profilu
Poj = { enabled = true, _aliases = { 41, 42 } }

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
wl.stats = {}; wl.problems = {}; wl.loadId = 1
assert(loadfile(BASE .. "/modules/core.lua"))()(wl)
local zarejestrowane = {}
local prawdziwyTrigger = wl.trigger
wl.trigger = function(spec) zarejestrowane[#zarejestrowane + 1] = spec return prawdziwyTrigger(spec) end
for _, m in ipairs({ "wspolne/narzedzia.lua", "wspolne/baza.lua", "wspolne/bloki.lua",
                     "wiedza/skale.lua", "wiedza/ocen.lua", "wiedza/lup.lua", "wiedza/widok.lua",
                     "wiedza/zbrojownia.lua", "wiedza/zbrojownia_ui.lua", "wiedza/ziola.lua",
                     "najemnik.lua", "zielnik.lua", "plecak.lua" }) do
  assert(loadfile(BASE .. "/modules/" .. m))()(wl)
end

local P, W = wl.plecak, wl.widok
ok(P ~= nil, "modul wystawia wl.plecak")

local function tekstEkranu() return (table.concat(wypisane):gsub("<[^>]+>", "")) end
local function wyczysc() wypisane = {}; wyslane = {} end

local function kat(nazwa, wskazowka)
  local r = P.rzecz(nazwa, wskazowka)
  return r.kategoria, r
end

-- ============================================================================
print("\n=== 1. klasyfikacja po rzeczowniku ===")
-- ============================================================================
-- cztery pomylki paczki
rowne(kat("starozytna obsydianowa partyzane"), "bronie", "partyzana z obsydianu to bron, nie klejnot")
rowne(kat("blekitne ornamentowane kukri otoczone delikatna teczowa poswiata"), "bronie", "kukri to bron")
rowne(kat("plomienista kunsztowna kolczuga otoczona delikatna szara poswiata"), "zbroje", "kolczuga to zbroja")
rowne(kat("starozytne plomieniste buty kolcze otoczony delikatna szara poswiata"), "zbroje", "buty kolcze to zbroja (rzeczownik przed przymiotnikiem)")
-- pulapki
rowne(kat("kosc trolla"), "trofea", "kosc trolla to trofeum, nie kosa")
rowne(kat("dwie runiczne blekitne zbroje luskowe otoczone nikla szara poswiata"), "zbroje", "zbroje luskowe to zbroja, nie luska")
rowne(kat("mglisty szmaragdowy krysztal"), "magia", "szmaragdowy krysztal to magia, nie szmaragd")
rowne(kat("morska turkusowa ksiazke"), "magia", "turkusowa ksiazka to magia, nie turkus")
rowne(kat("gruby stalowy lancuszek z symbolem Graama"), "bizuteria", "lancuszek z symbolem to bizuteria, nie magia")
rowne(kat("zepsute serce piekielnego ogara"), "trofea", "serce ogara: rzeczownik trzy slowa od konca")
rowne(kat("zamkniety skorzany mocny plecak"), "pojemniki", "plecak w plecaku to pojemnik")
rowne(kat("stara mithrylowa moneta"), "monety", "mithrylowa moneta to monety")
rowne(kat("rzemienne dlugie wodze"), "inne", "wodze bez wskazowki: inne")
rowne(kat("rzemienne dlugie wodze", "zbroje"), "zbroje", "wodze w kufrze 'nastepujace zbroje': zbroje (tak mowi gra)")
-- reszta z logow
rowne(kat("czarna kolczasta pare naramiennikow"), "zbroje", "para naramiennikow")
rowne(kat("grafitowa skorzana pare rekawiczek otoczona nikla szara poswiata"), "zbroje", "para rekawiczek")
rowne(kat("kuta dziwerowana szable otoczona nikla teczowa poswiata"), "bronie", "szabla")
rowne(kat("dlugi widmowy miecz dwureczny otoczony delikatna czarna poswiata"), "bronie", "miecz dwureczny")
rowne(kat("ciezki zakrzywiony topor obosieczny"), "bronie", "topor obosieczny")
rowne(kat("bojowy posrebrzany gwiazdzisty mlot otoczony delikatna blekitna poswiata"), "bronie", "gwiazdzisty mlot (nie 'gwiazdka' z magii)")
rowne(kat("stalowy dlugi oskard"), "bronie", "oskard")
rowne(kat("matowy smukly buzdygan otoczony delikatna czarna poswiata"), "bronie", "buzdygan")
rowne(kat("kunsztowna plomienista pawez otoczona delikatna szara poswiata"), "tarcze", "pawez")
rowne(kat("prostokatna potezna tarcze"), "tarcze", "tarcza")
rowne(kat("matowy solidny splugawiony kirys otoczony delikatna szara poswiata"), "zbroje", "splugawiony kirys")
rowne(kat("karmazynowe kunsztowne nogawice otoczona delikatna szara poswiata"), "zbroje", "nogawice")
rowne(kat("dluga lekka tunika"), "zbroje", "tunika")
rowne(kat("ciezkie czarne spodnie otoczony nikla szara poswiata"), "zbroje", "spodnie")
rowne(kat("kruczoczarna matowa ksiazke"), "magia", "ksiazka")
rowne(kat("wybrzuszony zwoj"), "magia", "zwoj")
rowne(kat("wiele splugawionych symboli"), "magia", "symbole")
rowne(kat("15 gladkich wielobarwnych krysztalow"), "magia", "krysztaly")
rowne(kat("dwa pomaranczowe mandaryny"), "klejnoty", "mandaryn")
rowne(kat("piec bladoniebieskich beryli"), "klejnoty", "beryle")
rowne(kat("nieprzezroczysty turkus"), "klejnoty", "turkus")
rowne(kat("blekitny diament"), "klejnoty", "diament")
rowne(kat("szesc zielonych krwawnikow"), "klejnoty", "krwawniki (klejnot, nie ziolo - nie ma go w zielniku)")
rowne(kat("zloty maly medalik"), "bizuteria", "medalik")
rowne(kat("srebrny zasniedzialy pierscien otoczony nikla szara poswiata"), "bizuteria", "pierscien")
rowne(kat("duzy zeliwny kociol"), "inne", "kociol: inne")
rowne(kat("dwa zepsute kly piekielnego ogara"), "trofea", "kly")
rowne(kat("zielony dlugi lisc"), "ziola", "lisc bez zielnika: ziola po rzeczowniku")
rowne(kat("krasnoludzka moneta z mithrylu"), "monety", "krasnoludzka moneta z mithrylu")

-- ============================================================================
print("\n=== 2. liczebniki, poswiata, splugawienie, wskazowka ===")
-- ============================================================================
local _, r = kat("ogromny stos srebrnych monet")
rowne(r.ileTekst, "stos", "'ogromny stos' -> stos")
rowne(r.nazwa, "srebrnych monet", "  ...nazwa bez 'ogromny stos'")
rowne(r.kolor, "snow", "  ...srebro: kolor snow")
_, r = kat("wiele zlotych monet")
rowne(r.ileTekst, "wiele", "'wiele' -> wiele")
rowne(r.kolor, "gold", "  ...zloto: gold")
_, r = kat("43 platynowe monety")
rowne(r.ile, 43, "'43 platynowe monety' -> 43")
rowne(r.kolor, "pale_turquoise", "  ...platyna")
_, r = kat("jedenascie miedzianych monet")
rowne(r.ile, 11, "'jedenascie' -> 11")
_, r = kat("dwa dlugie lsniace miecze otoczone wyrazna czarna poswiata")
rowne(r.ile, 2, "'dwa ... miecze' -> 2")
rowne(r.nazwa, "dlugie lsniace miecze", "  ...nazwa bez liczebnika i bez poswiaty")
rowne(r.poswiata, "dim_grey", "  ...czarna poswiata -> dim_grey")
_, r = kat("kuta dziwerowana szable otoczona nikla teczowa poswiata")
rowne(r.poswiata, "orchid", "teczowa poswiata -> orchid")
_, r = kat("matowy solidny splugawiony kirys otoczony delikatna szara poswiata")
ok(r.splugawiony == true, "splugawiony rozpoznany")
rowne(r.poswiata, "grey", "  ...szara poswiata -> grey")
_, r = kat("przezroczysty kwarc")
rowne(r.ile, 1, "bez liczebnika -> 1")
ok(r.poswiata == nil and r.splugawiony == false, "  ...bez poswiaty i splugawienia")

local roz = P.rozbierz("Otwarty ciezki kufer", "nastepujace zbroje: ozdobny blekitny kirys, dluga lekka tunika i stary czerniony kirys.")
rowne(roz.pojemnik, "ciezki kufer", "rozbierz: nazwa bez 'Otwarty'")
rowne(roz.stan, "otwarty", "  ...stan otwarty")
rowne(roz.rodzaj, "kufer", "  ...rodzaj kufer")
rowne(roz.wskazowka, "zbroje", "  ...wskazowka 'nastepujace zbroje'")
rowne(#roz.rzeczy, 3, "  ...3 rzeczy (ostatnia po ' i ')")
rowne(roz.rzeczy[3].nazwa, "stary czerniony kirys", "  ...ostatnia bez kropki")

local plecak = "ogromny stos srebrnych monet, ogromny stos miedzianych monet, wiele zlotych monet, trzy platynowe monety, wiele splugawionych symboli, starozytna obsydianowa partyzane, dwa miodowe bursztyny, pomaranczowy mandaryn, czerwony anataz, trzy bladoniebieskie beryle, cztery szaroniebieskie wiwianity, cztery czarne onyksy, piec jasnozielonych turmalinow, szesc zielonkawych wiwianitow, siedem szarych agatow, 15 gladkich wielobarwnych krysztalow, dziewiec przezroczystych teczowych krysztalow, dwa owalne tajemnicze krysztaly, mglisty szmaragdowy krysztal, cztery zielone krwawniki, trzy zielone nefryty, dwa niebieskie lazuryty, dwa niebieskie turkusy, szesc niebieskich akwamarynow, przezroczysty kwarc, trzy przezroczyste syderyty, trzy przezroczyste fluoryty i piec przezroczystych aleksandrytow."
roz = P.rozbierz("Otwarty skorzany mocny plecak", plecak)
rowne(#roz.rzeczy, 28, "plecak z logu 15.09: 28 rzeczy")
rowne(roz.nierozpoznane, 0, "  ...wszystkie rozpoznane")
local ile = {}
for _, rz in ipairs(roz.rzeczy) do ile[rz.kategoria] = (ile[rz.kategoria] or 0) + 1 end
rowne(ile.monety, 4, "  ...4 x monety")
rowne(ile.bronie, 1, "  ...1 x bronie (partyzana)")
rowne(ile.magia, 5, "  ...5 x magia (symbole + 4 krysztaly)")
rowne(ile.klejnoty, 18, "  ...18 x klejnoty")

-- ============================================================================
print("\n=== 3. zielnik w sloiku ===")
-- ============================================================================
local Z = wl.zielnik
Z.ziola:zapisz{ klucz = "maly zoltawy grzyb", nazwa = "maly zoltawy grzyb", biernik = "malego zoltawego grzyba", gatunek = "Opienka miodowa", tagi = "jadalne" }
Z.ziola:zapisz{ klucz = "maly zolty grzyb", nazwa = "maly zolty grzyb", biernik = "malego zoltego grzyba", gatunek = "Pieprznik jadalny", tagi = "jadalne" }
Z.ziola:zapisz{ klucz = "wysoki wlochaty kwiatek", nazwa = "wysoki wlochaty kwiatek", biernik = "wysoki wlochaty kwiatek", gatunek = "Naparstnica zwyczajna", tagi = "trujace" }
Z.ziola:zapisz{ klucz = "czerwony niepozorny owoc", nazwa = "czerwony niepozorny owoc", biernik = "czerwony niepozorny owoc", gatunek = "", tagi = "" }

_, r = kat("malego zoltawego grzyba")
rowne(r.kategoria, "ziola", "sloik: 'malego zoltawego grzyba' -> ziola")
rowne(r.dopisek, "Opienka miodowa", "  ...gatunek z zielnika (po bierniku)")
_, r = kat("dwa male zolte grzyby")
rowne(r.dopisek, "Pieprznik jadalny", "'male zolte grzyby' to kurka - NIE opienka ('zoltawego')")
rowne(r.ile, 2, "  ...x2")
_, r = kat("dwa wysokie wlochate kwiatki")
rowne(r.dopisek, "Naparstnica zwyczajna", "liczba mnoga 'wysokie wlochate kwiatki' -> naparstnica")
ok(r.trujace == true, "  ...oznaczona jako trujaca")
_, r = kat("czerwony niepozorny owoc")
rowne(r.kategoria, "ziola", "ziolo bez gatunku: kategoria ziola")
ok(r.dopisek == nil, "  ...bez dopisku")
ok(P.taSamaNazwa("dlugie lsniace miecze", "dlugi lsniacy miecz"), "taSamaNazwa: miecze / miecz")
ok(P.taSamaNazwa("grafitowe skorzane pary rekawiczek", "grafitowa skorzana para rekawiczek"), "taSamaNazwa: pary / para")
ok(P.taSamaNazwa("okragle zielone kwiatki", "okragly zielony kwiatek"), "taSamaNazwa: kwiatki / kwiatek (e ruchome)")
ok(not P.taSamaNazwa("male zolte grzyby", "malego zoltawego grzyba"), "taSamaNazwa: zolte / zoltawego to NIE to samo")
ok(not P.taSamaNazwa("czerwony maly owoc", "czerwony niepozorny owoc"), "taSamaNazwa: inne slowo w srodku")

-- ============================================================================
print("\n=== 4. zbrojownia: oceniona bron ===")
-- ============================================================================
wl.zbrojownia.przedmioty:zapisz{ klucz = "kuta dziwerowana szabla", nazwa = "kuta dziwerowana szabla",
                                 biernik = "kuta dziwerowana szable", rodzaj = "bron", typ = "szabla", suma = 10 }
wl.zbrojownia.przedmioty:zapisz{ klucz = "rzemienne dlugie wodze", nazwa = "rzemienne dlugie wodze",
                                 biernik = "rzemienne dlugie wodze", rodzaj = "zbroja", typ = "wodze", ochronaWartosc = 3 }
_, r = kat("kuta dziwerowana szable otoczona nikla teczowa poswiata")
rowne(r.skad, "zbrojownia", "szabla: rozpoznana przez zbrojownie")
rowne(r.dopisek, "S10", "  ...z Suma")
_, r = kat("rzemienne dlugie wodze")
rowne(r.kategoria, "zbroje", "wodze ocenione jako zbroja -> zbroje (baza wygrywa z listami)")
rowne(r.dopisek, "O3", "  ...z ochrona")

-- ============================================================================
print("\n=== 5. rysunek ===")
-- ============================================================================
local function sprawdzSzerokosc(W, opis)
  local linii, zle = 0, 0
  for l in tekstEkranu():gmatch("[^\n]+") do
    linii = linii + 1
    if wl.widok.dlugosc(l) ~= W then zle = zle + 1; print("    ZLA SZEROKOSC " .. wl.widok.dlugosc(l) .. ": " .. l) end
  end
  ok(linii > 10 and zle == 0, opis .. ": " .. linii .. " linii, kazda dokladnie " .. W .. " znakow")
end

kolumnOkna = nil
rowne(P.szerokosc(), 92, "bez getColumnCount: 92")
kolumnOkna = 121
rowne(P.szerokosc(), 120, "getColumnCount 121 -> 120 (jeden znak zapasu)")
kolumnOkna = 300
rowne(P.szerokosc(), 160, "za szerokie okno -> 160")
kolumnOkna = 40
rowne(P.szerokosc(), 80, "za waskie okno -> 80")
-- Mudlet zawija linie na "wrapAt" z ustawien profilu (tu 100) - okno moze
-- byc szersze, ale linia i tak sie zlamie. To byl powod "rozjezdzania sie"
-- rysunku 16.09.2026: okno 135 kolumn, zawijanie na 100.
function getWindowWrap(nazwa) return 100 end
kolumnOkna = 135
rowne(P.szerokosc(), 99, "okno 135, zawijanie 100 -> 99 (zawijanie wygrywa)")
kolumnOkna = 90
rowne(P.szerokosc(), 89, "okno 90, zawijanie 100 -> 89 (okno wygrywa)")
kolumnOkna = 135
aliasy["^wl plecak szerokosc (\S+)$"] = aliasy["^wl plecak szerokosc (\S+)$"]
ok(aliasy["^wl plecak szerokosc (\S+)$"] ~= nil, "komenda wl plecak szerokosc zalozona")
_G.matches = { "", "120" }
aliasy["^wl plecak szerokosc (\S+)$"]()
rowne(P.szerokosc(), 120, "wl plecak szerokosc 120 -> 120 mimo zawijania (reczna wygrywa)")
_G.matches = { "", "auto" }
aliasy["^wl plecak szerokosc (\S+)$"]()
rowne(P.szerokosc(), 99, "wl plecak szerokosc auto -> znowu 99")
_G.matches = { "", "500" }
aliasy["^wl plecak szerokosc (\S+)$"]()
rowne(P.szerokosc(), 99, "za duza liczba odrzucona")
getWindowWrap = nil

kolumnOkna = 93
wyczysc()
P.pokaz(P.rozbierz("Otwarty skorzany mocny plecak", plecak))
sprawdzSzerokosc(92, "plecak przy 92")
local ekran = tekstEkranu()
ok(ekran:find("|    |", 1, true) ~= nil, "  ...szelki narysowane")
ok(ekran:find("[==]", 1, true) ~= nil, "  ...klamry na klapie")
ok(ekran:find("skorzany mocny plecak", 1, true) ~= nil, "  ...nazwa na klapie")
ok(ekran:find("28 rzeczy", 1, true) ~= nil, "  ...liczba rzeczy")
ok(ekran:find("KLEJNOTY", 1, true) ~= nil and ekran:find("MONETY", 1, true) ~= nil, "  ...naglowki kategorii")
ok(ekran:find("stos", 1, true) ~= nil and ekran:find("wiele", 1, true) ~= nil and ekran:find("x15", 1, true) ~= nil,
   "  ...liczby: stos, wiele, x15")
ok(ekran:find("starozytna obsydianowa partyzane", 1, true) ~= nil, "  ...partyzana w calosci")

kolumnOkna = 121
wyczysc()
P.pokaz(P.rozbierz("Otwarty skorzany mocny plecak", plecak))
sprawdzSzerokosc(120, "plecak przy 120")
-- przy 120 znakach sa trzy kolumny: naglowki BRONIE, MAGIA i KLEJNOTY w jednej linii
local trzyWJednej = false
for l in tekstEkranu():gmatch("[^\n]+") do
  if l:find("BRONIE", 1, true) and l:find("MAGIA", 1, true) and l:find("KLEJNOTY", 1, true) then trzyWJednej = true end
end
ok(trzyWJednej, "  ...trzy kategorie obok siebie w jednej linii")

wyczysc()
P.pokaz(P.rozbierz("Zamkniety szklany niebieskawy sloik", "malego zoltawego grzyba, dwa male zolte grzyby i dwa wysokie wlochate kwiatki."))
sprawdzSzerokosc(120, "sloik przy 120")
ekran = tekstEkranu()
ok(ekran:find("|    |", 1, true) == nil, "  ...sloik bez szelek")
ok(ekran:find("Opienka miodowa (malego zoltawego grzyba)", 1, true) ~= nil, "  ...gatunek przed nazwa z gry")
ok(ekran:find("Pieprznik jadalny (male zolte grzyby)", 1, true) ~= nil, "  ...kurka jako kurka")
ok(ekran:find("zamkniety", 1, true) ~= nil, "  ...stan na klapie")

wyczysc()
P.pokaz(P.rozbierz("Otwarty ciezki kufer", "nastepujace zbroje: ozdobny blekitny kirys."))
sprawdzSzerokosc(120, "kufer przy 120")

wyczysc()
P.pokaz(P.rozbierz("Otwarty skorzany mocny plecak", ""))
ok(tekstEkranu():find("pusto", 1, true) ~= nil, "pusty pojemnik: 'pusto'")

-- ============================================================================
print("\n=== 6. trigger, komendy, przejecie ===")
-- ============================================================================
local t
for _, z in ipairs(zarejestrowane) do if z.name == "plecak-zawiera" then t = z end end
ok(t ~= nil, "trigger plecak-zawiera zarejestrowany")
ok(t and t.obserwator == true, "  ...jako obserwator (nic nie wysyla)")
local wzorzec = t and t.patterns[1][2]
local dop = wzorzec and wl.pasuje("regex", wzorzec, t.sample)
ok(dop == true or dop == nil, "  ...wzorzec lapie probke (albo zaslepka nie umie ocenic - sprawdza Python)")

-- symulacja trafienia. Rysunek powstaje po chwili ciszy (tempTimer, zeby
-- zebrac dalsze linie "Dodatkowo w srodku widzisz ..."); zaslepka tempTimer
-- nie odpala, wiec konczymy recznie przez P.dokoncz() - tak jak zrobilby timer.
skasowane = 0
wyczysc()
_G.matches = { "", "Otwarty skorzany mocny plecak", "plecak", "przezroczysty kwarc i czerwony anataz" }
t.code()
rowne(skasowane, 1, "po trafieniu: oryginalna linia skasowana (deleteLine)")
ok(P.oczekuje ~= nil and #tekstEkranu() == 0, "  ...rysunek czeka na dalsze linie (jeszcze nic na ekranie)")
ok(P.dokoncz() ~= nil, "  ...dokoncz rysuje")
ok(tekstEkranu():find("KLEJNOTY", 1, true) ~= nil, "  ...i narysowany plecak")
rowne(P.licznik.pokazane, 1, "  ...licznik pokazanych")
ok(P.dokoncz() == nil, "  ...drugi dokoncz nie ma czego rysowac")
P.ustawienia.surowe = true
t.code()
rowne(skasowane, 1, "z 'wl plecak surowe': linia zostaje")
P.dokoncz()
P.ustawienia.surowe = false

-- POJEMNIK W KILKU LINIACH (log 17.09.2026: ofiarna potezna urna = skrzynia
-- gildii; linie kontynuacji zostawaly surowe pod rysunkiem)
local dalej
for _, z in ipairs(zarejestrowane) do if z.name == "plecak-zawiera-dalej" then dalej = z end end
ok(dalej ~= nil and dalej.obserwator == true, "trigger plecak-zawiera-dalej zarejestrowany jako obserwator")
skasowane = 0
wyczysc()
_G.line = "Dodatkowo w srodku widzisz bronie: zdobiony starozytny mlot i lekki niewielki toporek."
dalej.code()
rowne(skasowane, 0, "kontynuacja BEZ czekajacego pojemnika: linia zostaje (to nie nasz rysunek)")
_G.matches = { "", "Ofiarna potezna urna", "urna", "nastepujace zbroje: czarny kolczasty napiersnik, matowy solidny kirys otoczony delikatna szara poswiata i pelna czarna zbroja plytowa otoczona nikla szara poswiata" }
t.code()
_G.line = "Dodatkowo w srodku widzisz bronie: zdobiony starozytny mlot, lekki niewielki toporek i dlugi widmowy miecz dwureczny otoczony delikatna czarna poswiata."
dalej.code()
_G.line = "Oprocz tego wewnatrz zauwazasz pojemniki: zamkniety skorzany mocny plecak i skorzana nabijana pochwa."
dalej.code()
_G.line = "We wnetrzu spostrzegasz przedmioty: cztery niewielkie okragle wegielki i 54 metalowe gwozdzie."
dalej.code()
rowne(skasowane, 4, "urna: cztery linie gry skasowane (zawiera + 3 kontynuacje)")
rowne(P.oczekuje and P.oczekuje.linii, 4, "  ...cztery linie zebrane w jednym rysunku")
local urna = P.dokoncz()
ok(urna ~= nil and #urna.rzeczy == 10, "  ...10 rzeczy razem (3 + 3 + 2 + 2)")
local ekranUrny = tekstEkranu()
ok(ekranUrny:find("ZBROJE", 1, true) ~= nil and ekranUrny:find("BRONIE", 1, true) ~= nil
   and ekranUrny:find("POJEMNIKI", 1, true) ~= nil, "  ...rysunek ma zbroje, bronie i pojemniki")
ok(ekranUrny:find("potezna urna", 1, true) ~= nil and ekranUrny:find("10 rzeczy", 1, true) ~= nil, "  ...urna na klapie, 10 rzeczy")
ok(ekranUrny:find("zdobiony starozytny mlot", 1, true) ~= nil, "  ...mlot z drugiej linii w rysunku")
local katU = {}
for _, rz in ipairs(urna.rzeczy) do katU[rz.nazwa] = rz.kategoria end
rowne(katU["niewielkie okragle wegielki"], "inne", "  ...'przedmioty' to kategoria INNE")
rowne(katU["skorzana nabijana pochwa"], "pojemniki", "  ...pochwa z wskazowka 'pojemniki' (gra tak mowi)")
-- nowy pojemnik, gdy poprzedni jeszcze czeka: poprzedni rysuje sie od razu
wyczysc()
_G.matches = { "", "Zamkniety szklany niebieskawy sloik", "sloik", "malego zoltawego grzyba" }
t.code()
_G.matches = { "", "Otwarty skorzany mocny plecak", "plecak", "przezroczysty kwarc" }
t.code()
ok(tekstEkranu():find("sloik", 1, true) ~= nil and P.oczekuje ~= nil, "nowy pojemnik w trakcie czekania: poprzedni narysowany, nowy czeka")
P.dokoncz()

wyczysc()
ok(aliasy["^/oslo$"] ~= nil and aliasy["^/owor$"] ~= nil, "aliasy /oslo i /owor zalozone na nowo")
aliasy["^/oslo$"]()
rowne(wyslane[1], "ob sloik", "  .../oslo wysyla 'ob sloik'")
aliasy["^/owor$"]()
rowne(wyslane[2], "ob woreczek", "  .../owor wysyla 'ob woreczek'")

local jest = {}
for _, n in ipairs(wylaczoneTriggery) do jest[n] = true end
ok(jest["plecaki"], "trigger paczki 'plecaki' wylaczony przy ladowaniu")
ok(zabiteAliasy[1] == "41" and zabiteAliasy[2] == "42", "aliasy starego skryptu Pojemniki zdjete")
rowne(Poj.enabled, false, "  ...i skrypt uspiony")
ok(#Poj._aliases == 0, "  ...lista jego aliasow wyczyszczona")

local kom = {}
for _, k in ipairs(wl.komendy or {}) do kom[k.komenda] = true end
ok(kom["wl plecak"] and kom["/oslo"] and kom["/owor"], "komendy w spisie indra-pomoc")

-- ============================================================================
print("\n=== 7. wiedza z wiki (wl.legendy): kamienie, mikstury, legendy ===")
-- ============================================================================
-- Legendy ladowane dopiero teraz: plecak ma dzialac bez nich (sekcje 1-6)
-- i z nimi (tutaj). Szuka ich w chwili wywolania, nie przy ladowaniu.
assert(loadfile(BASE .. "/modules/wiedza/legendy.lua"))()(wl)
local rz = P.rzecz("dosc duzy niebieski akwamaryn")
ok(rz.kategoria == "klejnoty" and rz.dopisek == "8/11", "kamien: 'dosc duzy' -> dopisek 8/11")
rz = P.rzecz("dwa szaroniebieskie wiwianity")
ok(rz.kategoria == "klejnoty" and rz.dopisek == nil, "kamien bez wielkosci: bez dopisku")
rz = P.rzecz("czerwona mikstura")
ok(rz.kategoria == "magia" and rz.dopisek == "kondycja", "mikstura: czerwona -> kondycja")
rz = P.rzecz("blekitny eliksir")
ok(rz.dopisek == "mana", "eliksir: blekitny -> mana")
rz = P.rzecz("kuta dziwerowana szable otoczona nikla teczowa poswiata")
ok(rz.legenda == true and rz.kategoria == "bronie", "legenda: szabla Eomana oznaczona (biernik, z poswiata)")
rz = P.rzecz("czarna zlowieszcza maske otoczona nikla szara poswiata")
ok(rz.legenda == true, "legenda: maska uruka oznaczona")
rz = P.rzecz("dluga lekka tunike")
ok(rz.legenda == nil, "dluga lekka tunika to nie legenda")
-- oceniona bron zachowuje dopisek Sumy (zbrojownia ma pierwszenstwo przed wiki)
kolumnOkna = 93
wyczysc()
P.pokaz(P.rozbierz("Otwarty skorzany mocny plecak", "kuta dziwerowana szable otoczona nikla teczowa poswiata, dosc duzy niebieski akwamaryn, czerwona mikstura i dluga lekka tunike."))
sprawdzSzerokosc(92, "plecak z legenda, kamieniem i mikstura przy 92")
ekran = tekstEkranu()
ok(ekran:find("*", 1, true) ~= nil, "  ...gwiazdka legendy w rysunku")
ok(ekran:find("8/11", 1, true) ~= nil and ekran:find("kondycja", 1, true) ~= nil, "  ...dopiski 8/11 i kondycja")

-- ============================================================================
print("")
if #failures > 0 then
  print("NIE ZALICZONE (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY PLECAKA ZALICZONE")
