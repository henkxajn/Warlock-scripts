-- Test bossow (modules/wiedza/bossowie.lua + modules/bossowie.lua) na zaslepkach.
--
-- CO SPRAWDZA
--   1. slownik: rdzenie slow i rozpoznawanie bossa w KAZDYM przypadku
--      gramatycznym, na nazwach przepisanych z linii gry (biernik z "Zabiles",
--      narzednik z "Koncentrujesz sie na walce z", celownik z "Przygladasz
--      sie z bliska", mianownik z opisu lokacji); zwykle moby tego samego
--      gatunku NIE sa bossami; wariant "splugawiony" to ten sam boss;
--   2. boss wspomniany w srodku linii (opis lokacji z kilkoma mobami, linia
--      walki, tytul lokacji "Jaskinia Mastaha.") i linie, ktore NIE maja
--      alarmowac (zabicie, rozklad, branie z ciala);
--   3. wzorzec triggera zbudowany ze slownika: (?i), po jednej alternatywie
--      na bossa;
--   4. dziennik zabic: "Zabiles <boss>." i "Gorzom zabil <boss>." ida do bazy
--      z tym, kto zabil; zwykly mob nie; kolejnosc od najnowszego;
--   5. alarm: ramka raz na progi.alarmS na bossa, tresc z katalogu zbrojowni
--      (rzeczy warte uwagi z powodem, bron z walki, kiedy zabity);
--   6. komendy: lista, karta, dziennik, nieznany boss; zadna linia tablicy
--      nie jest szersza niz 92 znaki;
--   7. rejestracja: oba triggery obserwatorami, komendy w spisie.
--
-- Czego NIE sprawdza: Mudleta i samego wzorca PCRE alarmu - ten uzywa (?i)
-- i \w{0,4}, czyli konstrukcji poza zaslepka rex; sprawdza go druga droga
-- z CLAUDE.md: tools/tests/dump_wzorce.lua | tools/sprawdz_wzorce.py na
-- surowym logu (16.09.2026: 4 sesje, zero linii spoza bossow).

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
                     "tempExactMatchTrigger", "tempComplexRegexTrigger", "tempTimer",
                     "registerAnonymousEventHandler" }) do _G[n] = newId end
local aliasy = {}
function tempAlias(regex, kod) aliasy[regex] = kod return newId() end
for _, n in ipairs({ "killTrigger", "killAlias", "killKey", "killTimer",
                     "killAnonymousEventHandler", "disableTrigger" }) do _G[n] = function() return true end end
local podswietlenia = 0
function selectCurrentLine() end
function setFgColor() podswietlenia = podswietlenia + 1 end
function resetFormat() end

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
for _, m in ipairs({ "wspolne/narzedzia.lua", "wspolne/baza.lua",
                     "wiedza/skale.lua", "wiedza/ocen.lua", "wiedza/lup.lua", "wiedza/widok.lua",
                     "wiedza/zbrojownia.lua", "wiedza/bossowie.lua", "bossowie.lua" }) do
  assert(loadfile(BASE .. "/modules/" .. m))()(wl)
end

local B, W, zb = wl.bossowie, wl.widok, wl.zbrojownia
ok(B ~= nil and B.SPIS ~= nil and B.dziennik ~= nil, "modul wystawia wl.bossowie ze slownikiem i dziennikiem")

-- Tak jak parser cecho: znacznikiem jest tylko "<" + [a-zA-Z0-9_,:]+ + ">".
local function tekstEkranu()
  return (table.concat(wypisane):gsub("<[%w_,:]+>", ""))
end
local function wyczysc() wypisane = {}; wyslane = {}; infos = {} end
local function znajdz(nazwa)
  for _, t in ipairs(zarejestrowane) do if t.name == nazwa then return t end end
end
-- Odpala trigger o danej nazwie na linii (jak Mudlet: pierwszy pasujacy wzorzec).
local function linia(nazwaTriggera, tekst)
  local t = assert(znajdz(nazwaTriggera), "brak triggera " .. nazwaTriggera)
  _G.line = tekst
  for _, p in ipairs(t.patterns or {}) do
    if wl.pasuje("regex", p[2], tekst) == true then
      local m = rex_pcre.new(p[2]):match(tekst) or {}
      _G.matches = { tekst, unpack(m) }
      t.code()
      return true
    end
  end
  return false
end

-- ===========================================================================
print("\n-- 1. slownik: rdzenie i rozpoznawanie w kazdym przypadku --")
-- ===========================================================================
rowne(B.rdzenSlowa("wielki"), "wielk", "wielki -> wielk")
rowne(B.rdzenSlowa("mumia"), "mumi", "mumia -> mumi")
rowne(B.rdzenSlowa("ozywieniec"), "ozywien", "ozywieniec -> ozywien (ruchome e)")
rowne(B.rdzenSlowa("minotaur"), "minotaur", "minotaur bez zmian")
rowne(B.rdzenSlowa("Mastah"), "mastah", "Mastah -> mastah (mala litera)")
rowne(B.rdzenSlowa("ogr"), "ogr", "ogr (3 litery) bez zmian")

local przypadki = {
  -- { nazwa z linii gry, oczekiwany boss ze slownika, skad }
  { "wielkiego poteznego minotaura", "Wielki potezny minotaur", "biernik: 'Zabiles wielkiego poteznego minotaura.'" },
  { "wielkim poteznym minotaurem", "Wielki potezny minotaur", "narzednik: 'Koncentrujesz sie na walce z ...'" },
  { "wielkiemu poteznemu minotaurowi", "Wielki potezny minotaur", "celownik: 'Przygladasz sie z bliska ...'" },
  { "Wielki potezny minotaur", "Wielki potezny minotaur", "mianownik: opis lokacji" },
  { "Mastaha", "Mastah", "Mastaha (biernik)" },
  { "Mastahem", "Mastah", "Mastahem (narzednik)" },
  { "stara mumie", "stara mumia", "'Atakujesz stara mumie.'" },
  { "starej mumii", "stara mumia", "'w strone starej mumii'" },
  { "silnego wielkiego gobora", "silny wielki gobor", "gobor (biernik)" },
  { "silnego wielkiego hobgobora", "silny wielki hobgobor", "hobgobor to INNY boss niz gobor" },
  { "monstrualnym tepookim ogrem", "monstrualny tepooki ogr", "ogr (narzednik)" },
  { "wytatuowanego muskularnego ozywienca", "wytatuowany muskularny ozywieniec", "ozywieniec/ozywienca" },
  { "rogatemu koszmarnemu urukowi", "rogaty koszmarny uruk", "uruk (celownik)" },
  { "Uguluka", "Uguluk", "Uguluka (biernik)" },
  { "dumnego wladczego splugawionego hobgoblina", "dumny wladczy hobgoblin", "wariant splugawiony = ten sam boss" },
  -- Mroczny Kmaran Sithe (Wyspa Edorral, 26.09.2026) - w lokacji stoi kilka
  -- kmaranow naraz, wiec sam "kmaran" nie moze wystarczyc.
  { "dzikiego szalonego kmarana", "dziki szalony kmaran", "kmaran (biernik): 'Zabiles dzikiego szalonego kmarana.'" },
  { "dzikiemu szalonemu kmaranowi", "dziki szalony kmaran", "kmaran (celownik): 'Przygladasz sie z bliska ...'" },
  { "Dziki szalony kmaran", "dziki szalony kmaran", "kmaran (mianownik): opis lokacji" },
}
for _, p in ipairs(przypadki) do
  local w = B.znajdz(p[1])
  rowne(w and w.nazwa, p[2], p[3])
end
for _, nie in ipairs({ "poteznego niezrownowazonego minotaura", "olbrzymiego smierdzacego minotaura",
                       "wlochatego zwinnego gobora", "zarosnietego zwinnego splugawionego gobora",
                       "grubego niedojrzalego ogra", "tepego spasionego ogra", "starozytna mumie",
                       "okrutnego chudego hobgoblina", "Gorzoma",
                       "silnego kedzierzawego kmarana", "muskularnego opanowanego kmarana",
                       "dobrze zbudowanego kedzierzawego splugawionego kmarana", "" }) do
  ok(B.znajdz(nie) == nil, "NIE boss: " .. string.format("%q", nie))
end

-- Ugluk (uruk z Isengardu, z tabliczki) to NIE Uguluk (goblin spod Samotnej Gory).
ok(B.znajdz("Ugluka") == nil and B.wLinii("Ugluk, uruk z Isengardu przybywa.") == nil, "Ugluk z tabliczki nie jest Ugulukiem")

-- ===========================================================================
print("\n-- 1b. tabliczki kapitana: przydomki --")
-- ===========================================================================
local tabliczki = {}
for l in io.lines(BASE .. "/tools/tests/logi/bossowie_tabliczki.txt") do
  if l:sub(1, 1) ~= "#" then tabliczki[#tabliczki + 1] = (l:gsub("\r$", "")) end
end
local zTabliczek = B.przydomkiZTabliczki(tabliczki)
rowne(#zTabliczek, 60, "rozbior tabliczek: 60 przydomkow")
local ileS, ileO = 0, 0
for _, t in ipairs(zTabliczek) do
  if t.swiat == "Srodziemie" then ileS = ileS + 1 elseif t.swiat == "Orchia" then ileO = ileO + 1 end
end
rowne(ileS, 35, "...35 w Srodziemiu")
rowne(ileO, 25, "...25 w Orchii")
rowne(zTabliczek[5].przydomek, "Bardat Horv, Wladca Twierdzy Lowcow Nieumarlych", "przecinek z konca tabliczki zdjety")
rowne(#B.PRZYDOMKI, 60, "slownik ma wszystkie 60 przydomkow")
local zgodne = 0
for i, t in ipairs(zTabliczek) do
  if B.PRZYDOMKI[i] and B.PRZYDOMKI[i].przydomek == t.przydomek and B.PRZYDOMKI[i].swiat == t.swiat then zgodne = zgodne + 1 end
end
rowne(zgodne, 60, "slownik = tabliczki co do znaku i kolejnosci")

rowne(B.mobPrzydomka("Mastah, Szef Karlow") and B.mobPrzydomka("Mastah, Szef Karlow").nazwa, "Mastah", "przydomek -> mob: Mastah")
rowne(B.mobPrzydomka("Przywodca Goblinow Spod Samotnej Gory") and B.mobPrzydomka("Przywodca Goblinow Spod Samotnej Gory").nazwa, "Uguluk", "przydomek -> mob: Uguluk")
ok(B.mobPrzydomka("Krol Minotaurow") == nil, "Krol Minotaurow: jeszcze bez moba")
rowne(B.swiat(B.znajdz("Mastah")), "Orchia", "swiat Mastaha z tabliczki")
rowne(B.swiat(B.znajdz("Uguluk")), "Srodziemie", "swiat Uguluka z tabliczki")
rowne(B.swiat(B.znajdz("Eoman")), "", "Eoman bez przydomka - bez swiata")
rowne(#B.nierozpoznane(), 51, "51 przydomkow bez moba (60 - 9 polaczonych)")
rowne(#B.nierozpoznane("Orchia"), 17, "...w Orchii 17 (25 - 8)")
rowne(#B.nierozpoznane("Srodziemie"), 34, "...w Srodziemiu 34 (35 - 1)")
for _, w in ipairs(B.SPIS) do
  if w.przydomek then ok(B.tabliczka(w.przydomek) ~= nil, "przydomek ze SPISU istnieje na tabliczce: " .. w.przydomek) end
end

-- ===========================================================================
print("\n-- 2. boss w srodku linii --")
-- ===========================================================================
local wLinii = {
  { "Wsciekly dziki piekielny ogar, muskularny dziki piekielny ogar, potezny niezrownowazony minotaur i wielki potezny minotaur.",
    "Wielki potezny minotaur", "opis lokacji: boss na koncu listy mobow" },
  { "Wielki potezny minotaur wyprowadza uderzenie jasniejacym starozytnym morgensternem otoczonym nikla blekitna poswiata, lecz Gorzom zastawia sie lodowa kunsztowna paweza otoczona delikatna szara poswiata.",
    "Wielki potezny minotaur", "linia walki (probka triggera)" },
  { "Koncentrujesz sie na walce z monstrualnym tepookim ogrem.", "monstrualny tepooki ogr", "narzednik w srodku zdania" },
  { "Jaskinia Mastaha.", "Mastah", "tytul lokacji z imieniem bossa" },
  { "[SZ 1/8] Gorzom markuje cios w kierunku Mastaha.", "Mastah", "z licznikiem paczki na poczatku" },
  { "> Z cichym pomrukiem stara mumia podnosi sie i wychodzi z otwartego kamiennego sarkofagu.", "stara mumia", "z przyklejonym promptem" },
  { "Odpychajacy chudy ork, plugawy lysy ork, zawistny dlugoreki ork i rogaty koszmarny uruk.", "rogaty koszmarny uruk", "uruk na koncu listy" },
}
for _, p in ipairs(wLinii) do
  local w = B.wLinii(p[1])
  rowne(w and w.nazwa, p[2], p[3])
end
for _, nie in ipairs({
  "Atakujesz grubego niedojrzalego ogra, tepego niedoswiadczonego ogra i masywnego spasionego ogra.",
  "Cialo starozytnej mumii rozklada sie, pozostawiajac po sobie tylko smetne resztki.",
  "Wlochaty zwinny gobor wyprowadza ciecie sekata drewniana maczuga.",
  "Silnego wielkiego hobgoblina nie ma.",
}) do
  ok(B.wLinii(nie) == nil, "NIE w linii: " .. nie:sub(1, 60))
end
-- Linie, na ktorych boss juz nie zyje - alarm ma milczec, choc imie pada.
ok(not B.liniaDoAlarmu("Zabiles wielkiego poteznego minotaura."), "'Zabiles' nie alarmuje")
ok(not B.liniaDoAlarmu("> Gorzom zabil Mastaha."), "'zabil' nie alarmuje")
ok(not B.liniaDoAlarmu("Cialo wielkiego poteznego minotaura rozklada sie, pozostawiajac po sobie smetne resztki, w postaci ozdobnego starozytnego buzdygana."), "rozklad nie alarmuje")
ok(not B.liniaDoAlarmu("Bierzesz morska turkusowa ksiazke z ciala widmowego niebezpiecznego rycerza."), "branie z ciala nie alarmuje")
ok(B.liniaDoAlarmu("Widmowy niebezpieczny rycerz wyprowadza ciecie dlugim widmowym mieczem dwurecznym."), "linia walki alarmuje")

-- ===========================================================================
print("\n-- 3. wzorzec triggera ze slownika --")
-- ===========================================================================
local wz = B.wzorzecTriggera()
ok(wz:sub(1, 4) == "(?i)", "wzorzec jest niewrazliwy na wielkosc liter")
local alternatyw = select(2, wz:gsub("|", "|")) + 1
rowne(alternatyw, #B.SPIS, "po jednej alternatywie na bossa")
ok(wz:find("\\bwielk\\w{0,4}\\s+potezn\\w{0,4}\\s+minotaur\\w{0,4}\\b", 1, true) ~= nil, "minotaur: rdzenie + koncowka do 4 liter")
ok(wz:find("\\bmastah\\w{0,4}\\b", 1, true) ~= nil, "Mastah: jedno slowo")
rowne(B.domenaZObszaru("Aer_morkir-Carm_morkir, Ruiny"), "Aer_morkir-Carm_morkir", "domena z pola obszar GMCP")
rowne(select(2, B.domenaZObszaru("Aer_morkir-Carm_morkir, Ruiny")), "Ruiny", "obszar z pola obszar GMCP")
rowne(B.domenaZObszaru("Gobory"), "Gobory", "sama domena, bez obszaru")

-- ===========================================================================
print("\n-- 4. dziennik zabic --")
-- ===========================================================================
_G.gmcp = { Room = { Info = { id = "r-ruiny-1", nazwa = "Zniszczone ruiny.", obszar = "Aer_morkir-Carm_morkir, Ruiny" } } }
rowne(#B.dziennik:wszystko(), 0, "dziennik na start pusty")
wyczysc()
ok(linia("bossowie-zabicie", "Zabiles wielkiego poteznego minotaura."), "trigger zabicia lapie 'Zabiles'")
rowne(#B.dziennik:wszystko(), 1, "jedno zabicie w dzienniku")
local z1 = B.dziennik:wszystko()[1]
rowne(z1.boss, "Wielki potezny minotaur", "boss zapisany pod nazwa ze slownika")
rowne(z1.nazwa, "wielkiego poteznego minotaura", "...i tak, jak stal w linii")
rowne(z1.kto, "ja", "kto: ja")
rowne(z1.domena, "Aer_morkir-Carm_morkir", "domena z GMCP")
rowne(z1.obszar, "Ruiny", "obszar z GMCP")
rowne(z1.lokacja, "Zniszczone ruiny.", "lokacja z GMCP")
-- sqlite Mudleta oddaje kolumne czasu jako tablice db:Timestamp { _timestamp }
-- (zaslepka odwzorowuje to od 17.09.2026) - czyta sie ja przez wl.baza.czas
ok(wl.baza.czas(z1.kiedy) ~= nil and wl.baza.czasTekst(z1.kiedy):match("^%d%d%d%d%-%d%d%-%d%d %d%d:%d%d") ~= nil,
   "czas wypelniony przez baze (tablica _timestamp -> wl.baza.czas)")
ok(tekstEkranu():find("zapisany w dzienniku: 1. raz", 1, true) ~= nil, "linia potwierdzenia: 1. raz")

wyczysc()
ok(linia("bossowie-zabicie", "> Gorzom zabil Mastaha."), "trigger zabicia lapie 'Gorzom zabil' z promptem")
local mastah = B.dziennik:znajdz{ boss = "Mastah" }
rowne(#mastah, 1, "Mastah w dzienniku")
rowne(mastah[1] and mastah[1].kto, "Gorzom", "kto: Gorzom")

wyczysc()
ok(linia("bossowie-zabicie", "Zabiles wlochatego zwinnego gobora."), "wzorzec lapie tez zwykle zabicie...")
rowne(#B.dziennik:wszystko(), 2, "...ale zwykly mob NIE trafia do dziennika")
rowne(#wypisane, 0, "...i nic nie wypisuje")

linia("bossowie-zabicie", "Zabiles wielkiego poteznego minotaura.")
local zabicia = B.zabicia(B.znajdz("wielki potezny minotaur"))
rowne(#zabicia, 2, "minotaur zabity dwa razy")
ok((wl.baza.czas(zabicia[1].kiedy) or 0) >= (wl.baza.czas(zabicia[2].kiedy) or 0), "od najnowszego")
ok(B.krotkaData(zabicia[1].kiedy):match("^%d%d%.%d%d %d%d:%d%d$") ~= nil, "krotka data z tablicy czasu: 'DD.MM HH:MM'")
ok(B.ileTemu(zabicia[1].kiedy) == "przed chwila", "ileTemu z tablicy czasu: przed chwila")
ok(tekstEkranu():find("2. raz", 1, true) ~= nil, "linia potwierdzenia: 2. raz")

-- czas
rowne(B.ileTemu("2026-09-16 19:24:40", B.czasZTekstu("2026-09-16 19:25:10")), "przed chwila", "ileTemu: przed chwila")
rowne(B.ileTemu("2026-09-16 19:24:40", B.czasZTekstu("2026-09-16 19:40:00")), "15 min temu", "ileTemu: minuty")
rowne(B.ileTemu("2026-09-16 19:24:40", B.czasZTekstu("2026-09-16 22:30:00")), "3 godz. temu", "ileTemu: godziny")
rowne(B.ileTemu("2026-09-14 05:18:07", B.czasZTekstu("2026-09-16 10:29:39")), "2 dni temu", "ileTemu: dni")
rowne(B.ileTemu("2026-09-15 05:18:07", B.czasZTekstu("2026-09-16 10:29:39")), "1 dzien temu", "ileTemu: jeden dzien")
rowne(B.ileTemu("smieci"), "", "ileTemu: zly tekst -> pusto, bez bledu")
rowne(B.krotkaData("2026-09-16 19:24:40"), "16.09 19:24", "krotka data")

-- ===========================================================================
print("\n-- 5. alarm: raz na 10 minut, tresc z katalogu --")
-- ===========================================================================
-- Katalog: rozklad i walka z prawdziwych linii, plus ocena buzdygana (suma 17).
zb.zapiszLup(wl.lup.linia(
  "Cialo wielkiego poteznego minotaura rozklada sie, pozostawiajac po sobie smetne resztki, w postaci matowego smuklego buzdygana otoczonego delikatna czarna poswiata i ozdobnego starozytnego buzdygana."))
zb.zapiszLup{ rodzaj = "walka", zrodlo = "Wielki potezny minotaur", rzeczy = { "matowym smuklym buzdyganem otoczonym delikatna czarna poswiata" } }
zb.przedmioty:zapisz{
  klucz = "ozdobny starozytny buzdygan", nazwa = "ozdobny starozytny buzdygan", biernik = "ozdobny starozytny buzdygan",
  rodzaj = "bron", typ = "buzdygan", suma = 17, wartosc = 240000, wywazenie = 8, skutecznosc = 9,
}

local rzeczy, bron = B.rzeczy(B.znajdz("wielki potezny minotaur"))
rowne(#rzeczy, 2, "dwie rozne rzeczy przy minotaurze (buzdygan z walki i rozkladu policzony raz)")
rowne(rzeczy[1].nazwa, "ozdobny starozytny buzdygan", "warte uwagi na poczatku, nazwa z katalogu (mianownik)")
rowne(rzeczy[1].powod, "suma 17", "...z powodem")
ok(rzeczy[2].wpis == nil and rzeczy[2].powod == nil, "matowy smukly buzdygan: nieoceniony")
ok(rzeczy[2].nazwa:find("^matowego smuklego buzdygana") ~= nil, "nazwa z rozkladu, nie narzednik z walki")
rowne(#bron, 1, "bije jedna bronia")
ok(bron[1]:find("^matowym smuklym buzdyganem") ~= nil, "...ta z linii walki")

local tresc = B.trescAlarmu(B.znajdz("wielki potezny minotaur"))
ok(tresc[1] and tresc[1].rodzaj == "kto" and tresc[1].tekst == "Wielki potezny minotaur", "alarm: kto (bez przydomka - nie ma go na tabliczce)")
local trescM = B.trescAlarmu(B.znajdz("Mastah"))
rowne(trescM[1].tekst, "Mastah = Mastah, Szef Karlow", "alarm: kto z przydomkiem")
ok(tresc[1] and tresc[1].gdzie == "Aer_morkir-Carm_morkir / Ruiny", "alarm: gdzie ze slownika")
ok(tresc[1] and tresc[1].kiedy:find("zabity 2x, ostatnio", 1, true) ~= nil, "alarm: ile razy i kiedy zabity  (" .. tostring(tresc[1] and tresc[1].kiedy) .. ")")
ok(tresc[2] and tresc[2].rodzaj == "nosi" and tresc[2].tekst:find("ozdobny starozytny buzdygan (suma 17)", 1, true) ~= nil,
   "alarm: nosi z powodem  (" .. tostring(tresc[2] and tresc[2].tekst) .. ")")
ok(tresc[3] and tresc[3].rodzaj == "bije" and tresc[3].tekst:find("matowym smuklym buzdyganem", 1, true) ~= nil, "alarm: bije")

local nic = B.trescAlarmu(B.znajdz("Uguluk"))
ok(nic[1].kiedy == "jeszcze nie zabity", "boss bez zabic: 'jeszcze nie zabity'")
ok(nic[2].tekst:find("nic jeszcze nie widzialem", 1, true) ~= nil, "boss bez rzeczy: podpowiedz 'ocen'")

wyczysc(); podswietlenia = 0
local t0 = 1000000
local a1 = B.alarm("Wielki potezny minotaur wyprowadza uderzenie jasniejacym starozytnym morgensternem otoczonym nikla blekitna poswiata, lecz Gorzom zastawia sie lodowa kunsztowna paweza otoczona delikatna szara poswiata.", t0)
ok(a1 ~= nil and a1.nazwa == "Wielki potezny minotaur", "pierwsza linia z bossem: ramka")
ok(tekstEkranu():find("(boss) Wielki potezny minotaur", 1, true) ~= nil, "ramka zaczyna sie od '(boss) <imie>'")
ok(tekstEkranu():find("nosi:", 1, true) ~= nil and tekstEkranu():find("bije:", 1, true) ~= nil, "ramka ma 'nosi:' i 'bije:'")
rowne(podswietlenia, 1, "linia otwierajaca ramke podswietlona")
wyczysc()
local a2 = B.alarm("Wielki potezny minotaur z wysilkiem obija Gorzoma matowym smuklym buzdyganem otoczonym delikatna czarna poswiata.", t0 + 30)
ok(a2 == nil and #wypisane == 0, "30 s pozniej ten sam boss: cicho")
rowne(podswietlenia, 1, "...i bez podswietlenia (czerwona sciana walki nie zagluszalaby alarmow krytycznych)")
local a3 = B.alarm("Widmowy niebezpieczny rycerz, czerwonooki klekoczacy szkielet i rozwiane migotliwe widmo.", t0 + 40)
ok(a3 ~= nil and a3.nazwa == "widmowy niebezpieczny rycerz", "INNY boss w tym czasie: ramka")
wyczysc()
local a4 = B.alarm("Wielki potezny minotaur wyprowadza uderzenie ozdobnym starozytnym buzdyganem.", t0 + B.progi.alarmS)
ok(a4 ~= nil, "po uplywie progu ten sam boss znowu")
ok(B.alarm("Zabiles wielkiego poteznego minotaura.", t0 + 5000) == nil, "'Zabiles' przez B.alarm: cicho")
ok(B.alarm("Wlochaty zwinny gobor wyprowadza ciecie sekata drewniana maczuga.", t0 + 5000) == nil, "zwykly mob: cicho")
rowne(B.licznik.alarmow, 3, "licznik ramek = 3")
rowne(B.licznik.wyciszonych, 1, "licznik wyciszonych = 1")

-- ===========================================================================
print("\n-- 6. komendy: lista, karta, dziennik --")
-- ===========================================================================
wyczysc()
B.komenda("")
local ekran = tekstEkranu()
for _, w in ipairs(B.SPIS) do
  ok(ekran:find(w.nazwa, 1, true) ~= nil, "lista: jest " .. w.nazwa)
end
ok(ekran:find("2x", 1, true) ~= nil, "lista: minotaur ma 2x")
ok(ekran:find("B O S S O W I E", 1, true) ~= nil, "lista: tytul rozstrzelony")

wyczysc()
B.komenda("minotaur")
ekran = tekstEkranu()
ok(ekran:find("Wielki potezny minotaur", 1, true) ~= nil, "karta po fragmencie nazwy")
ok(ekran:find("ozdobny starozytny buzdygan", 1, true) ~= nil, "karta: rzecz z katalogu")
ok(ekran:find("suma 17", 1, true) ~= nil, "karta: ocena rzeczy")
ok(ekran:find("nie ocenialem", 1, true) ~= nil, "karta: nieoceniona rzecz oznaczona")
ok(ekran:find("2x, ostatnio", 1, true) ~= nil, "karta: zabity 2x")
ok(ekran:find("Zniszczone ruiny.", 1, true) ~= nil, "karta: gdzie ostatnio zabity")
rowne(B.krotkaDomena("Aer_morkir-Carm_morkir"), "Aer_morkir", "krotka domena: dwie krainy -> pierwsza")
rowne(B.krotkaDomena("Dol-Guldur"), "Dol-Guldur", "krotka domena: myslnik w nazwie zostaje")
rowne(B.krotkaDomena("Gobory"), "Gobory", "krotka domena: bez myslnika bez zmian")
ok(ekran:find("skad wiem, ze to boss", 1, true) ~= nil, "karta: dowod ze slownika")

wyczysc()
B.komenda("Mastaha")
ok(tekstEkranu():find("Mastah", 1, true) ~= nil and tekstEkranu():find("Impur_kir-Dargor_kir", 1, true) ~= nil, "karta po nazwie w bierniku")
wyczysc()
B.komenda("dumny wladczy hobgoblin")
ok(tekstEkranu():find("domysl", 1, true) ~= nil, "karta niepewnego bossa mowi, ze to domysl")

wyczysc()
B.komenda("szef karlow")
ok(tekstEkranu():find("Mastah, Szef Karlow", 1, true) ~= nil and tekstEkranu():find("Impur_kir", 1, true) ~= nil, "karta po przydomku z tabliczki")
ok(tekstEkranu():find("swiat", 1, true) ~= nil and tekstEkranu():find("Orchia", 1, true) ~= nil, "karta: swiat z tabliczki")
wyczysc()
B.komenda("krol minotaurow")
ok(#infos == 1 and infos[1]:find("nie wiem jeszcze, ktory mob", 1, true) ~= nil and infos[1]:find("Srodziemie", 1, true) ~= nil,
   "przydomek bez moba: info z nazwa swiata, bez ramki")
rowne(#wypisane, 0, "...i nic na ekranie")
wyczysc()
B.komenda("orchia")
ekran = tekstEkranu()
ok(ekran:find("O R C H I A", 1, true) ~= nil and ekran:find("25 na tabliczce, rozpoznanych 8", 1, true) ~= nil, "tabliczka Orchii: tytul i podpis")
ok(ekran:find("Mastah, Szef Karlow", 1, true) ~= nil and ekran:find("Harpia Wampirzyca", 1, true) ~= nil, "tabliczka Orchii: pierwszy i ostatni przydomek")
ok(ekran:find("dumny wladczy hobgoblin (?)", 1, true) ~= nil, "tabliczka: domysl oznaczony (?)")
wyczysc()
B.komenda("Srodziemie")
ok(tekstEkranu():find("35 na tabliczce, rozpoznanych 1", 1, true) ~= nil, "tabliczka Srodziemia: 35, rozpoznany Uguluk")
wyczysc()
B.komenda("")
ok(tekstEkranu():find("do odkrycia: Srodziemie 34, Orchia 17", 1, true) ~= nil, "lista: ilu do odkrycia per swiat")
wyczysc()
B.komenda("dziennik")
ekran = tekstEkranu()
ok(ekran:find("D Z I E N N I K", 1, true) ~= nil and ekran:find("Mastah", 1, true) ~= nil and ekran:find("Gorzom", 1, true) ~= nil,
   "dziennik: tytul, boss i kto")

wyczysc()
B.komenda("smok trzyglowy")
ok(#infos == 1 and infos[1]:find("nie znam bossa", 1, true) ~= nil, "nieznany boss: jedna linia info, bez ramki")
rowne(#wypisane, 0, "...i nic na ekranie poza info")

-- szerokosc: zadna linia tablicy nie jest szersza niz 92 znaki
wyczysc()
B.komenda("")
B.komenda("minotaur")
B.komenda("uguluk")
B.komenda("dziennik")
B.komenda("orchia")
B.komenda("srodziemie")
local zaSzerokie, linii, szerokosci = 0, 0, {}
for l in tekstEkranu():gmatch("[^\n]+") do
  linii = linii + 1
  local d = W.dlugosc((l:gsub("%s+$", "")))
  szerokosci[d] = (szerokosci[d] or 0) + 1
  if d > 92 then zaSzerokie = zaSzerokie + 1; print("    ZA SZEROKA: " .. l) end
end
ok(linii > 30 and zaSzerokie == 0, "zadna z " .. linii .. " linii tablicy nie jest szersza niz 92 znaki")
ok((szerokosci[90] or 0) > 20, "wiersze tablicy maja rowno 90 znakow (" .. tostring(szerokosci[90]) .. ")")

-- ===========================================================================
print("\n-- 7. rejestracja --")
-- ===========================================================================
ok(znajdz("bossowie-zabicie") ~= nil and znajdz("bossowie-zabicie").obserwator == true, "trigger zabicia jest obserwatorem")
ok(znajdz("bossowie-alarm") ~= nil and znajdz("bossowie-alarm").obserwator == true, "trigger alarmu jest obserwatorem")
rowne(znajdz("bossowie-alarm").patterns[1][2], B.wzorzecTriggera(), "trigger alarmu ma wzorzec ze slownika")
local jest = {}
for _, k in ipairs(wl.komendy or {}) do jest[k.komenda] = true end
ok(jest["bossowie"] and jest["bossowie [imie]"] and jest["wl bossowie"], "komendy w spisie indra-pomoc")
ok(aliasy["^bossowie$"] ~= nil and aliasy["^bossowie (.+)$"] ~= nil and aliasy["^wl bossowie$"] ~= nil, "aliasy zalozone")
rowne(#wyslane, 0, "przez caly test nic nie poszlo do gry")

-- ===========================================================================
print("")
if #failures > 0 then
  print("BLEDY (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  ZLE: " .. f) end
  os.exit(1)
else
  print("WSZYSTKIE TESTY BOSSOW ZALICZONE")
end
