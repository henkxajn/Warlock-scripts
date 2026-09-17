-- Test zbrojmistrza (modules/zbrojmistrz.lua) na zaslepkach.
--
-- CO SPRAWDZA
--   1. rozbior linii z "i": "Masz na sobie A, B i C." (biernik, z poswiata)
--      i "Trzymasz X w lewej rece oraz Y w prawej rece." / "Trzymasz oburacz X.";
--   2. manekin: noszone rzeczy trafiaja na sloty i warstwy wg katalogu
--      (wpisy przepisane z bazy uzytkownika, 16.09.2026); dziury (stopy
--      puste, golenie tylko w plaszczu, glowa bez przeszywki pod kapturem);
--      propozycja z katalogu na pusty slot; nieocenione osobno; uwagi
--      (dogorywa, dopasowanie, naprawa);
--   3. bramka najemnika: te same linie po "Rozkazujesz Gorzomowi: inwentarz."
--      ida na manekin najemnika, nie Twoj;
--   4. kronika ran: wszystkie formy zdan o ciosach w Ciebie z logow
--      11-16.09.2026 (zatrzymany / wyparowany / niegrozny / trafiony / unik /
--      parowanie / przebicie), kilka zdan w jednej linii, Twoje wlasne ciosy
--      pominiete; zestawienie i rada wg wiki;
--   5. glos po "ocen": runy, poswiata, legenda, porownanie z dzierzona bronia
--      i z noszona zbroja na tej samej warstwie, ostrzezenia;
--   6. rysunki: kazda linia zwoju tak samo szeroka; triggery zarejestrowane,
--      wzorce lapia prawdziwe linie, komendy w spisie.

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
function deleteLine() end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempRegexTrigger", "tempTrigger", "tempBeginOfLineTrigger",
                     "tempExactMatchTrigger", "tempComplexRegexTrigger", "tempTimer",
                     "registerAnonymousEventHandler", "tempKey" }) do _G[n] = newId end
local aliasy = {}
function tempAlias(regex, kod) aliasy[regex] = kod return newId() end
function killAlias() return true end
function disableTrigger() return true end
for _, n in ipairs({ "killTrigger", "killKey", "killTimer", "killAnonymousEventHandler" }) do
  _G[n] = function() return true end
end
function getColumnCount() return 135 end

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
local nasluchy = {}      -- nazwa -> spec nasluchu bloku (zeby wolac 'gotowe' wprost)
for _, m in ipairs({ "wspolne/narzedzia.lua", "wspolne/baza.lua", "wspolne/bloki.lua",
                     "wiedza/skale.lua", "wiedza/legendy.lua", "wiedza/ocen.lua", "wiedza/lup.lua",
                     "wiedza/widok.lua", "wiedza/zbrojownia.lua", "wiedza/zbrojownia_ui.lua",
                     "najemnik.lua", "zbrojmistrz.lua" }) do
  assert(loadfile(BASE .. "/modules/" .. m))()(wl)
  if m == "wspolne/bloki.lua" then
    local prawdziwyNasluch = wl.blok.nasluchuj
    wl.blok.nasluchuj = function(spec) nasluchy[spec.nazwa] = spec return prawdziwyNasluch(spec) end
  end
end

local Z, zb, W, L = wl.zbrojmistrz, wl.zbrojownia, wl.widok, wl.legendy
ok(Z ~= nil, "modul wystawia wl.zbrojmistrz")

-- Symulacja Mudleta: linia -> triggery zbrojmistrza w kolejnosci rejestracji.
local function linia(tekst)
  _G.line = tekst
  wl.najemnik.linia(tekst)         -- odliczanie bramki (trigger najemnika)
  for _, spec in ipairs(zarejestrowane) do
    if spec.name and spec.name:sub(1, 12) == "zbrojmistrz-" then
      for _, p in ipairs(spec.patterns) do
        if wl.pasuje(p[1], p[2], tekst) == true then
          spec.code()
          break
        end
      end
    end
  end
end

-- Rysunek: wszystkie linie zwoju miedzy naglowkiem a stopka tak samo szerokie.
local function szerokosciRysunku()
  local szer = {}
  for _, s in ipairs(wypisane) do
    for l in s:gmatch("[^\n]+") do
      local plain = l:gsub("<[^>]->", "")
      if plain:find("^       |") then szer[#szer + 1] = W.dlugosc(plain) end
    end
  end
  return szer
end

-- ===========================================================================
print("\n-- katalog (wpisy jak w bazie uzytkownika) --")
-- ===========================================================================
local function wpis(t)
  t.klucz = wl.txt.norm(t.nazwa)
  t.biernik = t.biernik or t.nazwa
  t.rodzaj = t.rodzaj or "zbroja"
  t.ocen = t.ocen or 1
  zb.przedmioty:zapisz(t)
end
wpis{ nazwa = "starozytny wytrzymaly kaptur kolczy", typZbroi = "lekka zbroja", zakladaNa = "glowe i szyje",
      ochronaWartosc = 8, ochrona = "niezle", waga = 2400, stanWartosc = 9, okresWartosc = 4, okresZakres = "18-24h",
      dopasowanie = "w sam raz jak na ciebie",
      opis = "Kaptur kolczy. Ten egzemplarz wykonany zostal przed wiekami o czym swiadczy starozytna aczkolwiek niezwykle trwala technika zrobienia tejze zbroi. Ponadto jest solidnie wykonany i zapewni swojemu uzytkownikowi dobra ochrone. Patrzac na jakosc wykonania, oceniasz ze mogl by przetrwac wiele bitew." }
wpis{ nazwa = "skorzana prosta koszula otoczona nikla szara poswiata", biernik = "skorzana prosta koszule otoczona nikla szara poswiata",
      typZbroi = "ubranie", zakladaNa = "tulow i rece", ochronaWartosc = 8, waga = 2100, poswiata = "nikla szara",
      stanWartosc = 9, okresWartosc = 4, dopasowanie = "troche obszerna jak na ciebie" }
wpis{ nazwa = "dluga lekka tunika", biernik = "dluga lekka tunike", typZbroi = "tunika", zakladaNa = "tulow i uda",
      ochronaWartosc = 9, waga = 6600, stanWartosc = 9, okresWartosc = 4 }
wpis{ nazwa = "zdobiony lodowy plaszcz otoczony delikatna szara poswiata", typZbroi = "plaszcz",
      zakladaNa = "szyje, barki, tulow, rece, biodra i nogi", ochronaWartosc = 2, waga = 4500, poswiata = "delikatna szara",
      stanWartosc = 9, okresWartosc = 1, okresZakres = "0-4h" }
wpis{ nazwa = "grafitowa skorzana para rekawiczek otoczona nikla szara poswiata",
      biernik = "grafitowa skorzana pare rekawiczek otoczona nikla szara poswiata", typZbroi = "przeszywka",
      zakladaNa = "przedramiona i dlonie", ochronaWartosc = 1, waga = 440, stanWartosc = 3, stanOpis = "jest w bardzo zlym stanie", okresWartosc = 4 }
wpis{ nazwa = "lsniace nowe buty", typZbroi = "przeszywka", zakladaNa = "stopy", ochronaWartosc = 1, waga = 0 }
wpis{ nazwa = "wysoka wojskowa para butow", biernik = "wysoka wojskowa pare butow", typZbroi = "lekka zbroja",
      zakladaNa = "golenie i stopy", ochronaWartosc = 1, waga = 2300 }
wpis{ nazwa = "skorzana wzmacniana para spodni", typZbroi = "przeszywka", zakladaNa = "biodra i nogi", ochronaWartosc = 5, waga = 2100 }
wpis{ nazwa = "ciezka stalowa para nagolennikow", typZbroi = "ciezka zbroja", zakladaNa = "golenie", ochronaWartosc = 4, waga = 3800 }
wpis{ nazwa = "dlugi widmowy miecz dwureczny otoczony delikatna czarna poswiata", rodzaj = "bron", typBroni = "miecz",
      suma = 15, wywazenie = 9, skutecznosc = 6, parowanie = 4, szybkosc = 3, krytyczne = 5, waga = 4500,
      reka = "oburacz", poswiata = "delikatna czarna", wartosc = 360000, stanWartosc = 9, okresWartosc = 4 }
wpis{ nazwa = "krotki blekitny gladius otoczony nikla blekitna poswiata", rodzaj = "bron", typBroni = "miecz",
      suma = 18, wywazenie = 11, skutecznosc = 7, parowanie = 3, szybkosc = 4, krytyczne = 5, waga = 3600,
      reka = "prawej", poswiata = "nikla blekitna", wartosc = 48000, stanWartosc = 10, okresWartosc = 6, ocen = 3, sumaMin = 16, sumaMax = 18 }
wpis{ nazwa = "zdobiony starozytny mlot", rodzaj = "bron", typBroni = "mlot", suma = 16, wywazenie = 7, skutecznosc = 9,
      parowanie = 2, szybkosc = 3, krytyczne = 1, waga = 7100, reka = "dowolnej", wartosc = 210000, stanWartosc = 9, okresWartosc = 1, okresZakres = "0-4h",
      opis = "Mlot, ktory masz przed soba posiada rekojesc stylizowana na glowe orla lub sokola, a misterne zdobienia wykonane z kosci sloniowej pozwalaja mniemac, ze stanowilaby doskonale uzupelnienie paradnego stroju dworskiego. Ten egzemplarz wykonany zostal przed wiekami o czym swiadczy starozytna aczkolwiek niezwykle trwala technika wykucia tejze broni." }
wpis{ nazwa = "kuta dziwerowana szabla otoczona nikla teczowa poswiata", biernik = "kuta dziwerowana szable otoczona nikla teczowa poswiata",
      rodzaj = "bron", typBroni = "szabla", suma = 13, wywazenie = 8, skutecznosc = 5, parowanie = 5, szybkosc = 3, krytyczne = 5,
      waga = 1300, reka = "dowolnej", poswiata = "nikla teczowa", wartosc = 5800000, stanWartosc = 9, okresWartosc = 4 }
rowne(zb.podsumowanie().razem, 13, "katalog: 13 wpisow testowych")

-- ===========================================================================
print("\n-- linie z 'i' --")
-- ===========================================================================
-- log 2026-09-16#20-15-00, linie 4995-4996 (po zlozeniu)
local MASZ = "Masz na sobie zdobiony lodowy plaszcz otoczony delikatna szara poswiata, dluga lekka tunike, skorzany zdobiony pancerz otoczony nikla szara poswiata, starozytny wytrzymaly kaptur kolczy, grafitowa skorzana pare rekawiczek otoczona nikla szara poswiata i skorzana prosta koszule otoczona nikla szara poswiata."
local TRZYMASZ = "Trzymasz oburacz dlugi widmowy miecz dwureczny otoczony delikatna czarna poswiata."

local lista = Z.noszoneZLinii(MASZ)
rowne(#lista, 6, "Masz na sobie: 6 rzeczy")
rowne(lista[1], "zdobiony lodowy plaszcz otoczony delikatna szara poswiata", "pierwsza: plaszcz (z poswiata)")
rowne(lista[6], "skorzana prosta koszule otoczona nikla szara poswiata", "ostatnia po ' i ': koszula")
rowne(Z.noszoneZLinii("Nie masz niczego takiego."), nil, "'Nie masz niczego takiego.' to nie ekwipunek")

local br = Z.trzymaneZLinii(TRZYMASZ)
rowne(#br, 1, "Trzymasz oburacz: jedna bron")
ok(br[1].reka == "oburacz" and br[1].nazwa == "dlugi widmowy miecz dwureczny otoczony delikatna czarna poswiata", "oburacz + nazwa")
br = Z.trzymaneZLinii("Trzymasz stalowy dlugi splugawiony miecz otoczony nikla teczowa poswiata w lewej rece oraz krotki blekitny gladius otoczony nikla blekitna poswiata w prawej rece.")
rowne(#br, 2, "Trzymasz X oraz Y: dwie bronie")
ok(br[1].reka == "lewej" and br[2].reka == "prawej", "lewa i prawa reka")
rowne(br[2].nazwa, "krotki blekitny gladius otoczony nikla blekitna poswiata", "druga bron: gladius")
br = Z.trzymaneZLinii("Trzymasz polyskujaca blekitna szable w prawej rece.")
ok(#br == 1 and br[1].reka == "prawej", "Trzymasz X w prawej rece")

-- przez triggery
linia(MASZ)
linia(TRZYMASZ)
rowne(#Z.stan.ja.noszone, 6, "trigger: noszone zapisane u Ciebie")
rowne(#Z.stan.ja.trzymane, 1, "trigger: trzymane zapisane u Ciebie")
rowne(#Z.stan.najemnik.noszone, 0, "trigger: najemnik nadal pusty")
ok(Z.stan.ja.kiedy ~= nil, "znacznik czasu ostatniego 'i'")

-- ===========================================================================
print("\n-- manekin --")
-- ===========================================================================
local m = Z.manekin("ja")
rowne(#m.sloty.glowa, 1, "glowa: jedna warstwa (kaptur)")
ok(m.sloty.glowa[1].warstwa == "lekka zbroja" and m.sloty.glowa[1].ochrona == 8, "glowa: lekka 8")
rowne(#m.sloty.tulow, 3, "tulow: koszula + tunika + plaszcz (pancerz nieoceniony)")
ok(m.sloty.tulow[1].warstwa == "ubranie" and m.sloty.tulow[2].warstwa == "tunika" and m.sloty.tulow[3].warstwa == "plaszcz",
   "tulow: warstwy posortowane od ciala")
rowne(#m.sloty.stopy, 0, "stopy: nic")
rowne(#m.sloty.golenie, 1, "golenie: tylko plaszcz")
rowne(#m.sloty.dlonie, 1, "dlonie: rekawiczki")
rowne(#m.nieocenione, 1, "jedna rzecz nieoceniona")
rowne(m.nieocenione[1], "skorzany zdobiony pancerz otoczony nikla szara poswiata", "nieoceniony: skorzany zdobiony pancerz")
rowne(#m.bronie, 1, "jedna bron w rekach")
ok(m.bronie[1].wiersz and m.bronie[1].wiersz.suma == 15, "bron w rekach znaleziona w katalogu (suma 15)")
ok(m.waga > 20000, "waga zsumowana z ocenionych (" .. m.waga .. " g)")

local dziury = {}
for _, d in ipairs(m.dziury) do dziury[d.slot] = d end
ok(dziury.stopy and dziury.stopy.puste, "dziura: stopy puste")
ok(dziury.golenie and not dziury.golenie.puste, "dziura: golenie bez fizycznej warstwy (tylko plaszcz)")
ok(dziury.uda and not dziury.uda.puste, "dziura: uda tylko tunika/plaszcz")
ok(dziury.glowa and dziury.glowa.podSpodem and dziury.glowa.brakuje[1] == "przeszywka", "dziura: lekka na glowie bez przeszywki pod spodem")
ok(dziury.dlonie == nil, "dlonie: przeszywka = najnizsza fizyczna, bez dziury")
ok(dziury.tulow and dziury.tulow.brakuje[1] == "przeszywka", "tulow: ubranie+tunika+plaszcz, brak przeszywki/lekkiej")

local p = Z.propozycja("stopy", "przeszywka", Z.stan.ja.noszone)
ok(p and p.wiersz.nazwa == "lsniace nowe buty", "propozycja na stopy/przeszywka: lsniace nowe buty")
p = Z.propozycja("golenie", "ciezka zbroja", Z.stan.ja.noszone)
ok(p and p.wiersz.nazwa == "ciezka stalowa para nagolennikow", "propozycja na golenie/ciezka: nagolenniki")
p = Z.propozycja("uda", "przeszywka", Z.stan.ja.noszone)
ok(p and p.wiersz.nazwa == "skorzana wzmacniana para spodni", "propozycja na uda/przeszywka: spodnie (biodra i nogi)")
ok(Z.propozycja("glowa", "przeszywka", Z.stan.ja.noszone) == nil, "brak przeszywki na glowe w katalogu -> nil")
ok(Z.propozycja("glowa", "lekka zbroja", Z.stan.ja.noszone) == nil, "noszony kaptur nie jest proponowany sam sobie")

local uwagi = {}
for _, u in ipairs(m.uwagi) do uwagi[u.rodzaj .. "/" .. u.nazwa] = u.tekst end
ok(uwagi["dogorywa/zdobiony lodowy plaszcz otoczony delikatna szara poswiata"], "uwaga: plaszcz dogorywa (0-4h)")
ok(uwagi["dopasowanie/skorzana prosta koszula otoczona nikla szara poswiata"], "uwaga: koszula troche obszerna")
ok(uwagi["naprawa/grafitowa skorzana para rekawiczek otoczona nikla szara poswiata"], "uwaga: rekawiczki do naprawy (stan 3)")

wypisane = {}
Z.pokazManekin("ja")
local caly = table.concat(wypisane, "")
ok(caly:find("M A N E K I N", 1, true) ~= nil, "rysunek: tytul MANEKIN")
ok(caly:find("DZIURY W PANCERZU", 1, true) ~= nil, "rysunek: sekcja dziur")
ok(caly:find("lsniace nowe buty", 1, true) ~= nil, "rysunek: propozycja butow")
ok(caly:find("nie oceniane", 1, true) ~= nil and caly:find("skorzany zdobiony pancerz", 1, true) ~= nil, "rysunek: nieoceniony pancerz")
ok(caly:find("dlugi widmowy miecz dwureczny", 1, true) ~= nil and caly:find("suma 15", 1, true) ~= nil, "rysunek: bron w rekach z suma")
ok(caly:find("- pusto -", 1, true) ~= nil, "rysunek: pusty slot oznaczony")
local szer = szerokosciRysunku()
ok(#szer > 20, "rysunek: co najmniej 20 linii zwoju (" .. #szer .. ")")
local rozne = {}
for _, s in ipairs(szer) do rozne[s] = (rozne[s] or 0) + 1 end
local ile = 0
for _ in pairs(rozne) do ile = ile + 1 end
ok(ile == 1, "rysunek: kazda linia zwoju tak samo szeroka (szerokosci: " .. (function()
  local t = {} for k, v in pairs(rozne) do t[#t + 1] = k .. "x" .. v end return table.concat(t, ", ") end)() .. ")")

-- pusty manekin
wypisane = {}
Z.pokazManekin("najemnik")
caly = table.concat(wypisane, "")
ok(caly:find("narozkaz inwentarz / ocen najemnika", 1, true) ~= nil, "pusty manekin najemnika mowi, co zrobic")

-- ===========================================================================
print("\n-- bramka najemnika --")
-- ===========================================================================
-- log 2026-09-14: "Rozkazujesz Gorzomowi: inwentarz." + odpowiedz + pusta linia
wl.najemnik.rozkaz("Gorzomowi", "inwentarz")
linia("Trzymasz polyskujaca blekitna szable w prawej rece.")
linia("Masz na sobie plomienista kunsztowna pawez, pelna czarna zbroje plytowa, ciezka wytrzymala pare butow, matowy solidny helm i ciezkie czarne spodnie.")
linia("  Nie masz nic przy sobie.")
linia("")
rowne(#Z.stan.najemnik.noszone, 5, "najemnik: 5 rzeczy na jego manekinie")
rowne(Z.stan.najemnik.trzymane[1] and Z.stan.najemnik.trzymane[1].nazwa, "polyskujaca blekitna szable", "najemnik: szabla w reku")
rowne(#Z.stan.ja.noszone, 6, "Twoj manekin nietkniety")
rowne(Z.stan.ja.trzymane[1].reka, "oburacz", "Twoja bron nietknieta")
-- po pustej linii bramka zamknieta - znow Ty
linia("Trzymasz krotki blekitny gladius otoczony nikla blekitna poswiata w prawej rece.")
rowne(Z.stan.ja.trzymane[1].nazwa, "krotki blekitny gladius otoczony nikla blekitna poswiata", "po zamknieciu bramki: znow Ty")
linia(TRZYMASZ)

-- ===========================================================================
print("\n-- wielu najemnikow: biezacy przelacza sie po imieniu z gry --")
-- ===========================================================================
-- Uzytkownik 17.09.2026: "moge miec roznych najemnikow, trzeba by to jakos
-- rozgraniczyc". Zaczep: odpowiedz serwera na wezwanie / dolaczenie /
-- przejscie / rozkaz / ocen - nie komenda "nawezwij", ktorej trigger nie widzi.
Z.stan.biezacy = nil
Z.stan.najemnicy = {}
Z.stan.najemnik = Z.stanKogo("najemnik")
local N = wl.najemnik
wypisane = {}
N.zapamietajZnanego("Brumb", "wezwanie")                 -- "Wzywasz Brumba, placac ..."
rowne(Z.stan.biezacy, "brumb", "po 'Wzywasz Brumba' biezacy = Brumb")
ok(table.concat(wypisane, ""):find("manekin najemnika: Brumb", 1, true) ~= nil, "cicha linia o przelaczeniu")
wypisane = {}
N.zapamietajZnanego("Brumb", "towarzysz")                -- "Za toba przybywa Brumb." x204 - bez linii
rowne(#wypisane, 0, "ten sam najemnik drugi raz: cisza")
N.zapamietajZnanego("Elgir", "nalista")                  -- tabela najemnikow do wynajecia
rowne(Z.stan.biezacy, "brumb", "wiersz 'nalista' NIE przelacza (to nie ten, kto jest z Toba)")
ok(Z.stan.najemnicy["elgir"] == nil or #Z.stan.najemnicy["elgir"].noszone == 0, "Elgir znany z listy, bez manekina")

-- inwentarz Brumba (przez bramke)
wl.najemnik.rozkaz("Brumbowi", "inwentarz")
rowne(Z.stan.biezacy, "brumb", "'Rozkazujesz Brumbowi' - nadal Brumb")
linia("Trzymasz grawerowana ozdobna mizerykordie w prawej rece.")
linia("Masz na sobie plomienista czarna pawez otoczona delikatna szara poswiata i ciezkie czarne spodnie.")
linia("")
rowne(#Z.stanKogo("Brumb").noszone, 2, "manekin Brumba: 2 rzeczy")

-- teraz Gorzom: rozkaz przelacza
wypisane = {}
wl.najemnik.rozkaz("Gorzomowi", "inwentarz")
rowne(Z.stan.biezacy, "gorzom", "'Rozkazujesz Gorzomowi' -> biezacy Gorzom")
ok(table.concat(wypisane, ""):find("manekin najemnika: Gorzom", 1, true) ~= nil, "linia o przelaczeniu na Gorzoma")
linia("Trzymasz polyskujaca blekitna szable w prawej rece.")
linia("Masz na sobie plomienista kunsztowna pawez, pelna czarna zbroje plytowa, ciezka wytrzymala pare butow, matowy solidny helm i ciezkie czarne spodnie.")
linia("")
rowne(#Z.stanKogo("Gorzom").noszone, 5, "manekin Gorzoma: 5 rzeczy")
rowne(#Z.stanKogo("Brumb").noszone, 2, "manekin Brumba nietkniety (2 rzeczy)")
rowne(#Z.stan.najemnik.noszone, 5, "Z.stan.najemnik wskazuje na Gorzoma")

-- karta kazdego osobno + lista
wypisane = {}
Z.pokazManekin("Brumb")
caly = table.concat(wypisane, "")
ok(caly:find("MANEKIN: Brumb", 1, true) ~= nil and caly:find("mizerykordie", 1, true) ~= nil, "manekin Brumb: tytul z imieniem, mizerykordia")
wypisane = {}
Z.pokazManekin("najemnik")
ok(table.concat(wypisane, ""):find("MANEKIN: Gorzom", 1, true) ~= nil, "manekin najemnik = biezacy Gorzom")
wypisane = {}
Z.pokazNajemnikow()
caly = table.concat(wypisane, "")
ok(caly:find("N A J E M N I C Y", 1, true) ~= nil and caly:find("Brumb", 1, true) ~= nil and caly:find("Gorzom", 1, true) ~= nil,
   "lista najemnikow: Brumb i Gorzom")
ok(caly:find("biezacy: Gorzom", 1, true) ~= nil, "lista: biezacy Gorzom w podpisie")
-- alias
_G.matches = { "manekin Brumb", "Brumb" }
wypisane = {}
aliasy["^manekin (.+)$"]()
ok(table.concat(wypisane, ""):find("MANEKIN: Brumb", 1, true) ~= nil, "alias 'manekin Brumb'")
_G.matches = { "manekin najemnicy", "najemnicy" }
wypisane = {}
aliasy["^manekin (.+)$"]()
ok(table.concat(wypisane, ""):find("N A J E M N I C Y", 1, true) ~= nil, "alias 'manekin najemnicy'")
_G.matches = { "manekin Nieznany", "Nieznany" }
wypisane = {}
aliasy["^manekin (.+)$"]()
ok(table.concat(wypisane, ""):find("nie znam najemnika", 1, true) ~= nil, "alias: nieznane imie -> podpowiedz")

-- trwalosc: po ponownym wczytaniu stanu (jak po restarcie) kazdy najemnik ma swoje
local zapamietane = {}
for _, w in ipairs(Z.stan and require and {} or {}) do end
Z.stan.najemnicy = {}; Z.stan.biezacy = nil; Z.stan.najemnik = Z.stanKogo("najemnik")
-- symulacja restartu: nowy egzemplarz modulu na tej samej bazie
assert(loadfile(BASE .. "/modules/zbrojmistrz.lua"))()(wl)
Z = wl.zbrojmistrz
rowne(Z.stan.biezacy, "gorzom", "po restarcie: biezacy Gorzom z bazy")
rowne(#Z.stanKogo("Brumb").noszone, 2, "po restarcie: manekin Brumba z bazy (2 rzeczy)")
rowne(#Z.stanKogo("Gorzom").noszone, 5, "po restarcie: manekin Gorzoma z bazy (5 rzeczy)")
ok(Z.stanKogo("Brumb").kiedy ~= nil, "po restarcie: czas ostatniego zapisu Brumba")

-- ===========================================================================
print("\n-- manekin najemnika z 'ocen najemnika' --")
-- ===========================================================================
-- log 17.09.2026 08:29: "ocen najemnika" (Brumb, mag powietrza) - pancerz
-- z miejscem od gry, bron w reku; "narozkaz inwentarz" ani razu w tej sesji.
local rNaj = wl.ocen.mob({
  "Przygladasz sie z bliska Brumbowi.",
  "",
  "Jest pryszczatym dlugobrodym niziolkiem, znanym jako:",
  "Brumb Dobrze wyszkolony Mag Powietrza, niziolek.",
  "Zauwazasz tez, ze jest on duzo nizszy od ciebie.",
  "Walczy z kablakonogim dlugorekim splugawionym goblinem, stojac razem z Indra w pierwszym szeregu. Wyglada na to, ze jest w pelni zdrow.",
  "Trzyma grawerowana ozdobna mizerykordie w prawej rece.",
  "Jego lewe ramie, tulow, lewe przedramie, lewa dlon, uda i golenie oslania plomienista czarna pawez otoczona delikatna szara poswiata.",
  "",
  "Oceniasz, ze Brumb wazy 75 kilogramow, zas jego objetosc wynosi 87 litrow.",
  "",
  "Wydaje ci sie ze poczynil znikome (0/17) postepy jako najemnik.",
  "Wyglada na w pelni wypoczetego, mentalnie nadwatlonego, napitego, najedzonego, i nieobciazonego.",
})
ok(rNaj and rNaj.najemnik, "blok 'ocen najemnika' rozpoznany jako najemnik")
ok(Z.zOcenyNajemnika(rNaj), "manekin najemnika z oceny")
rowne(Z.stan.biezacy, "brumb", "'Oceniasz, ze Brumb wazy' -> biezacy Brumb (byl Gorzom)")
rowne(#Z.stan.najemnik.noszone, 1, "najemnik: jedna rzecz (pawez) z oceny")
rowne(Z.stan.najemnik.trzymane[1] and Z.stan.najemnik.trzymane[1].nazwa, "grawerowana ozdobna mizerykordie", "najemnik: mizerykordia w reku")
local mn = Z.manekin("najemnik")
ok(#mn.sloty.tulow == 1 and mn.sloty.tulow[1].nr == 0 and mn.sloty.tulow[1].nazwa:find("pawez", 1, true) ~= nil,
   "pawez na tulowiu wg miejsca od gry (bez warstwy - nie ma jej w katalogu)")
ok(#mn.sloty.ramiona == 1 and #mn.sloty.przedramiona == 1 and #mn.sloty.dlonie == 1 and #mn.sloty.uda == 1 and #mn.sloty.golenie == 1,
   "pawez na ramionach, przedramionach, dloniach, udach i goleniach")
rowne(#mn.sloty.glowa, 0, "glowa najemnika pusta")
local dz = {}
for _, d in ipairs(mn.dziury) do dz[d.slot] = d end
ok(dz.tulow == nil, "tulow z rzecza nieznanej warstwy nie jest liczony jako dziura")
ok(dz.glowa and dz.glowa.puste, "glowa najemnika: pusta - dziura")
wypisane = {}
Z.pokazManekin("najemnik")
caly = table.concat(wypisane, "")
ok(caly:gsub("<[^>]->", ""):find("pawez ?", 1, true) ~= nil, "rysunek: pawez bez ochrony jako 'pawez ?'")
ok(caly:find("mizerykordie", 1, true) ~= nil, "rysunek: mizerykordia w reku")
-- przez nasluch zbrojowni: blok 'ocen najemnika' trafia do zbrojmistrza sam
Z.stan.najemnik = { noszone = {}, trzymane = {}, kiedy = nil }
local nasluchOcenMob = nasluchy["ocen-mob"]
if nasluchOcenMob then
  nasluchOcenMob.gotowe(rNaj and {
    "Przygladasz sie z bliska Brumbowi.", "", "Jest pryszczatym dlugobrodym niziolkiem, znanym jako:",
    "Brumb Dobrze wyszkolony Mag Powietrza, niziolek.",
    "Trzyma grawerowana ozdobna mizerykordie w prawej rece.",
    "Jego lewe ramie, tulow, lewe przedramie, lewa dlon, uda i golenie oslania plomienista czarna pawez otoczona delikatna szara poswiata.",
    "", "Oceniasz, ze Brumb wazy 75 kilogramow, zas jego objetosc wynosi 87 litrow.", "",
    "Wydaje ci sie ze poczynil znikome (0/17) postepy jako najemnik.",
  } or {}, "koniec")
  rowne(#Z.stan.najemnik.noszone, 1, "nasluch 'ocen-mob' -> manekin najemnika bez udzialu gracza")
else
  ok(false, "nasluch 'ocen-mob' nie zostal zarejestrowany")
end
-- czas z bazy: liczba/tablica, nie 'table: 0x...'
ok(type(Z.stan.najemnik.kiedy) == "number", "kiedy trzymane jako liczba (os.time)")
ok(wl.baza.czasTekst(Z.stan.najemnik.kiedy, "%d.%m %H:%M"):match("^%d%d%.%d%d %d%d:%d%d$") ~= nil, "czasTekst z liczby: 'DD.MM HH:MM'")
ok(wl.baza.czasTekst({ _timestamp = os.time() }, "%Y"):match("^%d%d%d%d$") ~= nil, "czasTekst z tablicy db:Timestamp")

-- ===========================================================================
print("\n-- kronika ran: rozbior zdan (linie z logow) --")
-- ===========================================================================
local function jeden(l)
  local r = Z.rozbierzLinie(l)
  return r[1], #r
end
local r, n = jeden("Wytatuowany wychudzony hobgoblin tnie cie zakrzywionym stalowym mieczem w korpus, lecz jego bron przebijajac masywny starozytny plaszcz otoczony nikla szara poswiata, dluga lekka tunike i skorzany zdobiony pancerz otoczony nikla szara poswiata, zatrzymuje sie na blekitnym lodowym aketonie otoczonym delikatna szara poswiata.")
ok(r and r.wynik == "zatrzymany" and r.slot == "tulow", "A: zatrzymany na aketonie, korpus -> tulow")
rowne(r and r.przedmiot, "blekitnym lodowym aketonie otoczonym delikatna szara poswiata", "A: przedmiot zatrzymujacy")
rowne(r and #r.przebite, 3, "A: trzy warstwy przebite")
r = jeden("Okrutny mlody hobgoblin tnie cie zakrzywionym stalowym mieczem w glowe, lecz jego bron zatrzymuje sie na twoim starozytnym wytrzymalym kapturze kolczym.")
ok(r and r.wynik == "zatrzymany" and r.slot == "glowa" and r.przedmiot == "starozytnym wytrzymalym kapturze kolczym",
   "B: pierwsza warstwa, bez 'twoim'")
r = jeden("Czarna gigantyczna pajeczyca trafia cie prawa przednia noga w korpus, lecz caly impet uderzenia wyparowany zostaje przez zdobiony lodowy plaszcz.")
ok(r and r.wynik == "wyparowany" and r.slot == "tulow" and r.przedmiot == "zdobiony lodowy plaszcz", "C: wyparowany w plaszczu")
r = jeden("Brunatny nieduzy pajak trafia cie szczekoczulkami w korpus nie wyrzadzajac ci zadnej krzywdy.")
ok(r and r.wynik == "niegrozny" and r.slot == "tulow", "E: niegrozny")
r = jeden("Zawistny krepy ork z latwoscia powierzchownie nacina cie czarna ciezka szabla trafiajac w korpus.")
ok(r and r.wynik == "trafiony" and r.slot == "tulow", "F: trafiony w korpus")
r = jeden("Rogaty koszmarny uruk wprawnie plytko nacina cie smolistoczarnym poteznym toporem bitewnym otoczonym wyrazna czarna poswiata trafiajac w lewe przedramie, ciemna platanina mroku otula rane.")
ok(r and r.wynik == "trafiony" and r.slot == "przedramiona", "F: trafiony w lewe przedramie (z ogonem o mroku)")
r = jeden("Uderzenie trafia cie w glowe lekko raniac.")
ok(r and r.wynik == "trafiony" and r.slot == "glowa", "F: 'Uderzenie trafia cie w glowe lekko raniac'")
r = jeden("[1] Dumny wladczy hobgoblin oszczednym ruchem nadgarstka wyprowadza ciecie polyskujaca blekitna szabla otoczona nikla blekitna poswiata, ktorym powaznie rani cie w glowe zostawiajac niewielka rane.")
ok(r and r.wynik == "trafiony" and r.slot == "glowa", "F: 'rani cie w glowe zostawiajac niewielka rane'")
r = jeden("Po chwili jednak wraca i korzystajac z twej nieuwagi wyprowadza szybki cios w efekcie lekko raniac cie w korpus.")
ok(r and r.wynik == "trafiony" and r.slot == "tulow", "F: 'raniac cie w korpus'")
r = jeden("Czarna gigantyczna pajeczyca gwaltownie spina sie i pluje strumieniem cuchnacej cieczy. Struga trafia cie w lewe udo. Czujesz lekkie pieczenie skory w kontakcie z kwasem.")
ok(r and r.wynik == "trafiony" and r.slot == "uda", "F: 'Struga trafia cie w lewe udo' (drugie zdanie w linii)")
r = jeden("Rogaty koszmarny uruk poteznym wymachem smolistoczarnego poteznego topora bitewnego otoczonego wyrazna czarna poswiata probuje cie trafic, lecz udaje ci sie odskoczyc w bok unikajac ciosu.")
ok(r and r.wynik == "unik", "U: unik")
r = jeden("Jednooki mlody hobgoblin niezdarnie kluje cie krotka bojowa wlocznia, lecz z trudem parujesz je dlugim lsniacym mieczem otoczonym wyrazna czarna poswiata.")
ok(r and r.wynik == "parowanie", "P: parowanie")
r = jeden("Rogaty koszmarny uruk przebija sie przez twoja obrone!")
ok(r and r.wynik == "przebicie", "D: przebicie obrony (zapowiedz)")
r, n = jeden("[CIOS 4/8] Wprawnie szeroko kroisz paskudnego wlochatego karla dlugim widmowym mieczem dwurecznym otoczonym delikatna czarna poswiata trafiajac w lewe przedramie, ciemna platanina mroku otula rane. Mastah plynnie unika ciecia polyskujaca blekitna szabla otoczona nikla blekitna poswiata Gorzoma. Paskudny wlochaty karzel uderza cie porecznym stalowym morgensternem w korpus, lecz jego bron przebijajac zdobiony lodowy plaszcz otoczony delikatna szara poswiata i dluga lekka tunike, zatrzymuje sie na skorzanym zdobionym pancerzu otoczonym nikla szara poswiata.")
rowne(n, 1, "kilka zdan w linii: tylko cios W CIEBIE policzony (Twoj cios i unik Mastaha nie)")
ok(r and r.wynik == "zatrzymany" and r.slot == "tulow" and r.przedmiot == "skorzanym zdobionym pancerzu otoczonym nikla szara poswiata",
   "kilka zdan: zatrzymany na pancerzu")
r, n = jeden("Gorzom wspiera cie w walce z okrutnym dojrzalym hobgoblinem.")
rowne(n, 0, "'wspiera cie w walce' to nie cios")
r, n = jeden("Delikatne podmuchy owiewaja ci twarz.")
rowne(n, 0, "'owiewaja ci twarz' to nie cios")
r, n = jeden("Wlochaty niski gobor uderza duza drewniana maczuga Gorzoma w korpus, trafiajac go nieszkodliwie w lodowa kunsztowna pawez.")
rowne(n, 0, "cios w Gorzoma nie jest ciosem w Ciebie")

-- ===========================================================================
print("\n-- kronika ran: zapis i zestawienie --")
-- ===========================================================================
Z.ciosy:usun({})
Z.sesja = {}
Z.sesjaOgolem = { ciosow = 0, unikow = 0, parowan = 0, przebic = 0 }
local PRZEZ_KOSZULE = "Jaskiniowy muskularny ogrylion uderza cie drewniana solidna palka w korpus, lecz jego bron przebijajac zdobiony lodowy plaszcz otoczony delikatna szara poswiata i skorzany zdobiony pancerz otoczony nikla szara poswiata, zatrzymuje sie na skorzanej prostej koszuli otoczonej nikla szara poswiata."
for _ = 1, 3 do linia(PRZEZ_KOSZULE) end
for _ = 1, 12 do linia("Zawistny krepy ork z latwoscia powierzchownie nacina cie czarna ciezka szabla trafiajac w korpus.") end
linia("Okrutny mlody hobgoblin tnie cie zakrzywionym stalowym mieczem w glowe, lecz jego bron zatrzymuje sie na twoim starozytnym wytrzymalym kapturze kolczym.")
linia("Rogaty koszmarny uruk przebija sie przez twoja obrone!")
linia("Rogaty koszmarny uruk poteznym wymachem smolistoczarnego poteznego topora bitewnego otoczonego wyrazna czarna poswiata probuje cie trafic, lecz udaje ci sie odskoczyc w bok unikajac ciosu.")
rowne(Z.sesjaOgolem.ciosow, 16, "sesja: 16 ciosow")
rowne(Z.sesjaOgolem.unikow, 1, "sesja: 1 unik")
rowne(Z.sesjaOgolem.przebic, 1, "sesja: 1 przebicie")
local zest = Z.zestawienie("ogolem")
ok(zest.sloty.tulow and zest.sloty.tulow.ciosow == 15 and zest.sloty.tulow.trafiony == 12 and zest.sloty.tulow.zatrzymany == 3,
   "zestawienie: tulow 15 ciosow, 12 przeszlo, 3 zatrzymane")
ok(zest.sloty.glowa and zest.sloty.glowa.zatrzymany == 1, "zestawienie: glowa 1 zatrzymany")
rowne(zest.sloty.tulow.zatrzymujace[1].przedmiot, "skorzanej prostej koszuli", "zatrzymuje najczesciej: koszula (bez poswiaty, znormalizowane)")
rowne(zest.sloty.tulow.zatrzymujace[1].ile, 3, "koszula zatrzymala 3")
rowne(Z.ciosy:ile(), 5, "trwale: 5 wierszy-licznikow (tulow x2, glowa, przebicie, unik)")
local rada = Z.rada(zest)
ok(rada and rada:find("tulow: 80%", 1, true) ~= nil, "rada: tulow 80% przechodzi")
ok(rada and rada:find("koszuli", 1, true) ~= nil and rada:find("[ubr]", 1, true) ~= nil, "rada: koszula rozpoznana jako ubranie (z katalogu, przez miejscownik)")
ok(rada and rada:find("doloz warstwe", 1, true) ~= nil, "rada: doloz warstwe (wiki)")

-- najemnik w bramce: jego ciosy nie ida do Twojej kroniki
local przedBramka = Z.sesjaOgolem.ciosow
wl.najemnik.rozkaz("Gorzomowi", "atakuj")
linia("Zawistny krepy ork z latwoscia powierzchownie nacina cie czarna ciezka szabla trafiajac w korpus.")
linia("")
rowne(Z.sesjaOgolem.ciosow, przedBramka, "cios w bramce najemnika nie liczony")

wypisane = {}
Z.pokazKronike("ogolem")
caly = table.concat(wypisane, "")
ok(caly:find("K R O N I K A", 1, true) ~= nil, "rysunek kroniki: tytul")
ok(caly:find("tulow", 1, true) ~= nil and caly:find("12 (80%)", 1, true) ~= nil, "rysunek kroniki: tulow 12 (80%)")
ok(caly:find("RADA", 1, true) ~= nil, "rysunek kroniki: rada")
szer = szerokosciRysunku()
rozne = {}
for _, s in ipairs(szer) do rozne[s] = true end
ile = 0
for _ in pairs(rozne) do ile = ile + 1 end
ok(ile == 1, "rysunek kroniki: rowne linie")

wypisane = {}
Z.pokazKronike("sesja")
ok(table.concat(wypisane, ""):find("sesja", 1, true) ~= nil, "kronika sesja rysuje sie")

-- PAROWANIE bez " cie " w zdaniu (log 17.09.2026: 172 takich linii, kronika
-- pokazywala "0 parowan") - przez trigger, z jakoscia (przyslowek gry)
Z.ciosy:usun({}); Z.sesja = {}; Z.brudne = {}
Z.sesjaOgolem = { ciosow = 0, unikow = 0, parowan = 0, przebic = 0 }
linia("Przygarbiony dlugoreki goblin wyprowadza ciecie zebatym dlugim nozem, lecz szczesliwie parujesz je dlugim widmowym mieczem dwurecznym otoczonym delikatna czarna poswiata.")
linia("Kablakonogi paskudny goblin z latwoscia plytko nakluwa cie zebatym dlugim nozem trafiajac w korpus. Przygarbiony dlugoreki goblin wyprowadza ciecie zebatym dlugim nozem, lecz z trudem parujesz je dlugim widmowym mieczem dwurecznym otoczonym delikatna czarna poswiata.")
linia("Wytatuowany chudy hobgoblin wyprowadza uderzenie krotka bojowa wlocznia, lecz niemrawo parujesz je dlugim widmowym mieczem dwurecznym otoczonym delikatna czarna poswiata.")
rowne(Z.sesjaOgolem.parowan, 3, "trzy parowania policzone (dwa bez ' cie ' w linii)")
rowne(Z.sesjaOgolem.ciosow, 1, "...i jeden cios z tej samej linii")
-- BUFOR: nic nie idzie do bazy przy kazdym ciosie
rowne(Z.ciosy:ile(), 0, "bufor: po ciosach baza nadal pusta (zero commitow w walce)")
local wBuforze = 0
for _ in pairs(Z.brudne) do wBuforze = wBuforze + 1 end
rowne(wBuforze, 4, "bufor: 4 klucze (3 jakosci parowan + 1 cios)")
zest = Z.zestawienie("ogolem")
ok(Z.ciosy:ile() == 4, "zestawienie zrzuca bufor do bazy (4 wiersze)")
ok(next(Z.brudne) == nil, "po zrzucie bufor pusty")
ok(zest.parowania["szczesliwie"] == 1 and zest.parowania["z trudem"] == 1 and zest.parowania["niemrawo"] == 1,
   "jakosc parowan policzona osobno")
wypisane = {}
Z.pokazKronike("ogolem")
caly = table.concat(wypisane, "")
ok(caly:find("parowania", 1, true) ~= nil and caly:find("szczesliwie 1, z trudem 1, niemrawo 1", 1, true) ~= nil,
   "rysunek kroniki: parowania wg jakosci od najlepszej")
-- drugi zrzut tego samego klucza: licznik rosnie, nie dubluje wiersza
linia("Wytatuowany chudy hobgoblin wyprowadza uderzenie krotka bojowa wlocznia, lecz niemrawo parujesz je dlugim widmowym mieczem dwurecznym otoczonym delikatna czarna poswiata.")
Z.zrzuc()
rowne(Z.ciosy:ile(), 4, "ten sam klucz po drugim zrzucie: nadal 4 wiersze")
rowne(Z.zestawienie("ogolem").parowania["niemrawo"], 2, "...a licznik 'niemrawo' = 2")

-- RADA: remis 100% - wygrywa slot z wieksza liczba ciosow (tulow), nie kolejnosc pairs()
Z.ciosy:usun({}); Z.sesja = {}; Z.brudne = {}
for _ = 1, 12 do linia("Zawistny krepy ork nacina cie czarna ciezka szabla trafiajac w prawe ramie.") end
for _ = 1, 40 do linia("Zawistny krepy ork nacina cie czarna ciezka szabla trafiajac w korpus.") end
rada = Z.rada(Z.zestawienie("ogolem"))
ok(rada and rada:find("^tulow: 100%%") ~= nil, "rada przy remisie 100%: tulow (40 ciosow), nie ramiona (12)")


-- ===========================================================================
print("\n-- glos po ocen --")
-- ===========================================================================
local function poOcenie(nazwa)
  local w = zb.przedmioty:jeden{ klucz = wl.txt.norm(nazwa) }
  wypisane = {}
  local linie = Z.poOcenie({ nazwa = w.nazwa, rodzaj = w.rodzaj }, w, true)
  local plain = {}
  for _, l in ipairs(linie) do plain[#plain + 1] = (l:gsub("<[^>]->", "")) end
  return plain, table.concat(plain, "\n")
end
local linie, tekst = poOcenie("zdobiony starozytny mlot")
ok(tekst:find("runy:", 1, true) ~= nil and tekst:find("zdobiony", 1, true) ~= nil and tekst:find("starozytny", 1, true) ~= nil,
   "mlot: runy zdobiony + starozytny")
ok(tekst:find("nie potwierdzona", 1, true) == nil, "mlot: obie runy potwierdzone opisem")
ok(tekst:find("typ: mlot", 1, true) ~= nil and tekst:find("nie Twoj typ", 1, true) ~= nil, "mlot: typ z gry + ocena niepewna")
ok(tekst:find("vs dlugi widmowy miecz dwureczny (oburacz)", 1, true) ~= nil and tekst:find("sku 9 vs 6", 1, true) ~= nil
   and tekst:find("wyw 7 vs 9", 1, true) ~= nil and tekst:find("gorsza", 1, true) ~= nil,
   "mlot vs dzierzony widmowy miecz: skutecznosc lepsza, wywazenie gorsze, ogolem gorsza")
ok(tekst:find("<", 1, true) == nil and tekst:find(">", 1, true) == nil, "glos po ocen bez nawiasow ostrych (cecho)")
ok(tekst:find("dogorywa (0-4h)", 1, true) ~= nil, "mlot: ostrzezenie dogorywa")

linie, tekst = poOcenie("kuta dziwerowana szabla otoczona nikla teczowa poswiata")
ok(tekst:find("LEGENDA", 1, true) ~= nil and tekst:find("Eoman", 1, true) ~= nil, "szabla Eomana: legenda z wiki")
ok(tekst:find("poswiata: nikla teczowa = inna magia", 1, true) ~= nil, "szabla: poswiata -> inna magia")
ok(tekst:find("typ: szabla", 1, true) ~= nil, "szabla: typ z gry")

linie, tekst = poOcenie("krotki blekitny gladius otoczony nikla blekitna poswiata")
ok(tekst:find("rozrzut ocen: suma 16-18", 1, true) ~= nil, "gladius: rozrzut ocen (oceniany 3x)")
ok(tekst:find("powietrze", 1, true) ~= nil, "gladius: blekitna poswiata = powietrze")

linie, tekst = poOcenie("ciezka stalowa para nagolennikow")
ok(tekst:find("ciezka", 1, true) ~= nil and tekst:find("wartosc bojowa", 1, true) ~= nil, "nagolenniki: runa 'ciezka' (zbroja)")
ok(tekst:find("zapelnilaby pusty slot", 1, true) == nil, "nagolenniki: golenie nie sa puste (plaszcz)")

linie, tekst = poOcenie("lsniace nowe buty")
ok(tekst:find("zapelnilaby pusty slot: stopy", 1, true) ~= nil, "buty: zapelnilyby pusty slot stopy")

linie, tekst = poOcenie("wysoka wojskowa para butow")
ok(tekst:find("zapelnilaby pusty slot: stopy", 1, true) ~= nil, "buty wojskowe: golenie ma plaszcz, stopy puste - wskazane stopy")

-- porownanie zbroi na tej samej warstwie i slocie
wpis{ nazwa = "ozdobny wytrzymaly helm", typZbroi = "ciezka zbroja", zakladaNa = "glowe", ochronaWartosc = 8, waga = 2400 }
wpis{ nazwa = "wytrzymaly kunsztowny kaptur kolczy", typZbroi = "lekka zbroja", zakladaNa = "glowe i szyje", ochronaWartosc = 10, waga = 2900 }
linie, tekst = poOcenie("wytrzymaly kunsztowny kaptur kolczy")
ok(tekst:find("vs starozytny wytrzymaly kaptur kolczy (lekka, glowa): ochrona 10 vs 8 lepsza", 1, true) ~= nil,
   "kaptur 10 vs noszony kaptur 8 na tej samej warstwie (lekka, glowa)")
linie, tekst = poOcenie("ozdobny wytrzymaly helm")
ok(tekst:find("vs ", 1, true) == nil, "helm (ciezka) nie jest porownywany z kapturem (lekka)")

-- ===========================================================================
print("\n-- rejestracja --")
-- ===========================================================================
local nazwy = {}
for _, s in ipairs(zarejestrowane) do nazwy[s.name] = s end
for _, n in ipairs({ "zbrojmistrz-noszone", "zbrojmistrz-trzymane", "zbrojmistrz-kronika" }) do
  ok(nazwy[n] ~= nil, "trigger zarejestrowany: " .. n)
  ok(nazwy[n] and nazwy[n].obserwator == true, n .. " jest obserwatorem (nic nie wysyla)")
end
rowne(#wyslane, 0, "zbrojmistrz nie wyslal do gry niczego")
local komendy = {}
for _, k in ipairs(wl.komendy or {}) do komendy[k.komenda] = k end
for _, k in ipairs({ "manekin", "manekin najemnik", "kronika", "wl zbrojmistrz" }) do
  ok(komendy[k] ~= nil, "komenda w spisie: " .. k)
end
ok(aliasy["^kronika (.+)$"] ~= nil, "alias 'kronika [co]' zarejestrowany")
-- komenda przez alias
_G.matches = { "kronika sesja", "sesja" }
wypisane = {}
aliasy["^kronika (.+)$"]()
ok(table.concat(wypisane, ""):find("K R O N I K A", 1, true) ~= nil, "alias: kronika sesja rysuje kronike")
wypisane = {}
aliasy["^wl zbrojmistrz$"]()
caly = table.concat(wypisane, "")
ok(caly:find("Z B R O J M I S T R Z", 1, true) ~= nil and caly:find("6 rzeczy", 1, true) ~= nil, "wl zbrojmistrz: stan")

-- ===========================================================================
print("")
if #failures > 0 then
  print("PORAZKI (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY ZBROJMISTRZA ZALICZONE")
