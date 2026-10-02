-- Test sloikow (modules/sloiki.lua) na zaslepkach.
--
-- CO SPRAWDZA
--   1. adresowanie sloika: numer (1-8), "sloik", "drugi sloik", kolor
--      ("czerwonawy", takze w dopelniaczu "czerwonawego sloika") -> formy
--      "otworz X" / "wloz ... do X" / "wez ... z(e) X"; bledy dla "9" i "";
--   2. reguly gatunek -> sloik, "reszta", usuwanie; dokad(wpis);
--   3. sortowanie w locie: paprotka + kwiat paproci (przychodza razem)
--      -> po JEDNYM opoznieniu dwie grupy komend, kazdy sloik otwarty raz;
--      auto wylaczone = nic; zaczep z zielnika (Z.znaleziono -> sloiki);
--   4. przesyp: gatunek (liczba mnoga z zielnika), "wszystko", "reszta"
--      (zostaja gatunki z regula na sloik zrodlowy), ten sam sloik = blad,
--      nieznane ziolo = nazwa doslownie; "z B do A" (litery z pomocy) = blad;
--   4b. odpowiedzi gry po przesypie (19.09.2026 wieczorem): "Bierzesz 50"
--      ksieguje sie na sloik zrodlowy, "Wkladasz 13" na docelowy (oba
--      sloiki maja te sama nazwe), 37 sztuk wraca do zrodlowego; dopelniacz
--      po liczebniku 5+ NIE trafia do zielnika jako liczba mnoga;
--      "Wez co?" w przesypie = ostrzezenie; "reszta" wklada do A, potem B;
--   5. licznik: "Wkladasz A i B do otwartego ... sloika" z wagami z zielnika,
--      liczba mnoga z gry ("dwa rozowe miesiste kwiaty") trafia do zielnika,
--      ostrzezenie raz przy 80 %, "zbyt ciezka" = PELNY + nauka pojemnosci,
--      "Bierzesz ... z otwartego sloika" odejmuje, rysunek sloika (plecak)
--      przelicza od zera;
--   6. komendy i triggery: 3 triggery-obserwatory (nic nie wysylaja),
--      3 komendy w spisie, karta "sloiki" nie szersza niz 92 znaki.
-- Linie z gry przepisane z logu 19.09.2026 (rozwiniete z zawijania).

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
                     "tempExactMatchTrigger", "tempComplexRegexTrigger", "registerAnonymousEventHandler" }) do _G[n] = newId end
local timery = {}
function tempTimer(s, fn) timery[#timery + 1] = { s = s, fn = fn } return newId() end
local function odpalTimery()
  local t = timery; timery = {}
  for _, x in ipairs(t) do x.fn() end
end
local aliasy = {}
function tempAlias(regex, kod) aliasy[regex] = kod return newId() end
for _, n in ipairs({ "killTrigger", "killAlias", "killKey", "killTimer",
                     "killAnonymousEventHandler", "disableTrigger", "deleteLine" }) do _G[n] = function() return true end end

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
                     "wiedza/skale.lua", "wiedza/ocen.lua", "wiedza/lup.lua", "wiedza/widok.lua",
                     "wiedza/zbrojownia.lua", "wiedza/zbrojownia_ui.lua", "wiedza/ziola.lua",
                     "najemnik.lua", "zielnik.lua", "plecak.lua", "sloiki.lua" }) do
  assert(loadfile(BASE .. "/modules/" .. m))()(wl)
end
local S, Z, W = wl.sloiki, wl.zielnik, wl.widok
ok(S ~= nil, "modul wystawia wl.sloiki")
Z.komenda("auto nie")   -- zielnik nie wysyla "ocen" - liczymy tylko komendy sloikow

local function tekstEkranu() return (table.concat(wypisane):gsub("<[^>]+>", "")) end
local function wyczysc() wypisane = {}; wyslane = {} end
local function triggerKod(nazwa)
  for _, spec in ipairs(zarejestrowane) do if spec.name == nazwa then return spec.code end end
end
local function odpalTrigger(nazwa, linia, m)
  _G.line = linia; _G.matches = m
  triggerKod(nazwa)()
  _G.matches = nil
end

-- ziola z zielnika (jak po ocenach z 19.09.2026)
Z.ziola:zapisz{ klucz = "czerwonozloty pozwijany kwiat", nazwa = "czerwonozloty pozwijany kwiat",
  biernik = "czerwonozloty pozwijany kwiat", gatunek = "Kwiat paproci", lacina = "Osmunda regalis", jak = "lacina",
  waga = 10, objetosc = 3, wartosc = 22 * 25000, ile = 48 }
Z.ziola:zapisz{ klucz = "dluga lisciasta roslina", nazwa = "dluga lisciasta roslina",
  biernik = "dluga lisciasta rosline", gatunek = "Paprotka zwyczajna", lacina = "Polypodium vulgare", jak = "lacina",
  waga = 10, objetosc = 3, wartosc = 7 * 250, ile = 69 }
Z.ziola:zapisz{ klucz = "rozowy miesisty kwiat", nazwa = "rozowy miesisty kwiat",
  biernik = "rozowy miesisty kwiat", gatunek = "Kwiat brzoskwini", jak = "rdzen", waga = 4, objetosc = 1, ile = 8 }
Z.ziola:zapisz{ klucz = "poduszkowaty pekaty grzyb", nazwa = "poduszkowaty pekaty grzyb",
  biernik = "poduszkowatego pekatego grzyba", gatunek = "Borowik szatanski", jak = "lacina", waga = 21, objetosc = 6, ile = 7 }

-- ============================================================================
print("\n=== 1. adresowanie sloika ===")
-- ============================================================================
local s = S.sloik("1")
rowne(s and s.mianownik, "sloik", "1 -> 'sloik'")
rowne(s and s.z, "ze sloika", "  ...'ze sloika' (z + s-)")
rowne(s and s.do_, "do sloika", "  ...'do sloika'")
s = S.sloik("2")
rowne(s and s.mianownik, "drugi sloik", "2 -> 'drugi sloik'")
rowne(s and s.dopelniacz, "drugiego sloika", "  ...'drugiego sloika'")
rowne(s and s.z, "z drugiego sloika", "  ...'z drugiego sloika'")
rowne(S.sloik("3").mianownik, "trzeci sloik", "3 -> trzeci")
rowne(S.sloik("trzeciego sloika").id, "3", "'trzeciego sloika' -> 3")
rowne(S.sloik("czwarty").dopelniacz, "czwartego sloika", "czwarty -> czwartego sloika")
s = S.sloik("czerwonawy")
rowne(s and s.id, "czerwonawy", "kolor: id = czerwonawy")
rowne(s and s.mianownik, "czerwonawy sloik", "  ...'czerwonawy sloik'")
rowne(s and s.z, "z czerwonawego sloika", "  ...'z czerwonawego sloika'")
rowne(S.sloik("czerwonawego sloika").id, "czerwonawy", "'czerwonawego sloika' -> czerwonawy")
rowne(S.sloik("sloik").id, "1", "'sloik' -> 1")
rowne(S.sloik("drugi sloik").id, "2", "'drugi sloik' -> 2")
ok(S.sloik("9") == nil, "9 -> blad (1-8)")
ok(S.sloik("") == nil, "pusty -> blad")
ok(S.sloik("dwa slowa kolor") == nil, "trzy slowa -> blad")
-- 19.09.2026: gracz wpisal "z B do A" jak w pomocy i do gry poszlo "otworz b sloik"
local sl, err = S.sloik("b")
ok(sl == nil and err:find("'b' to nie sloik", 1, true) ~= nil and err:find("ob drugi sloik", 1, true) ~= nil,
   "'b' -> blad z podpowiedzia (numer jak w 'ob drugi sloik')")
ok(S.sloik("A") == nil, "'A' -> blad")
ok(S.sloik("xy") == nil, "'xy' (2 litery) -> blad")
ok(S.sloik("niebieskawy") ~= nil and S.sloik("zielonkawy") ~= nil and S.sloik("lekki") ~= nil, "przymiotniki na -y/-i to kolory")
ok(S.sloik("czerwon") == nil, "'czerwon' (nie konczy sie na -y/-i) -> blad")

-- ============================================================================
print("\n=== 2. reguly ===")
-- ============================================================================
rowne(S.dokad({ gatunek = "Kwiat paproci" }), "1", "bez regul: wszystko do 1")
local r, err = S.ustawRegule("Kwiat paproci", "2")
ok(r and r.id == "2", "regula kwiat paproci = 2")
rowne(S.regulaDla("kwiat paproci"), "2", "  ...odczyt (bez wielkosci liter)")
rowne(S.dokad({ gatunek = "Kwiat paproci" }), "2", "  ...dokad: 2")
rowne(S.dokad({ gatunek = "Paprotka zwyczajna" }), "1", "  ...paprotka bez reguly i bez 'reszta': 1")
S.ustawRegule("reszta", "czerwonawy")
rowne(S.reszta(), "czerwonawy", "regula reszta = czerwonawy")
rowne(S.dokad({ gatunek = "Paprotka zwyczajna" }), "czerwonawy", "  ...paprotka -> reszta -> czerwonawy")
rowne(S.dokad({ gatunek = "" }), "czerwonawy", "  ...nieznany gatunek -> reszta")
ok(S.usunRegule("reszta"), "usun reszta")
rowne(S.dokad({ gatunek = "Paprotka zwyczajna" }), "1", "  ...znow 1")
ok(not S.usunRegule("nie ma"), "usun nieistniejacej: false")
ok(S.ustawRegule("x", "9") == nil, "regula ze zlym sloikiem (9): blad")
ok(S.ustawRegule("x", "zielonkawy") ~= nil and S.usunRegule("x"), "dowolny przymiotnik to kolor sloika (zielonkawy)")

-- ============================================================================
print("\n=== 3. sortowanie w locie ===")
-- ============================================================================
S.ust.auto = false
wyczysc()
ok(S.poZnalezieniu("dluga lisciasta rosline", Z.poKluczu("dluga lisciasta roslina")) == false, "auto wyl: nic")
rowne(#timery, 0, "  ...bez timera")
S.ust.auto = true
S.ustawRegule("reszta", "1")
wyczysc()
-- paprotka i kwiat w tej samej chwili (jak w grze: dwie linie pod rzad)
ok(S.poZnalezieniu("dluga lisciasta rosline", Z.poKluczu("dluga lisciasta roslina")), "auto wl: paprotka do kolejki")
ok(S.poZnalezieniu("czerwonozloty pozwijany kwiat", Z.poKluczu("czerwonozloty pozwijany kwiat")), "  ...kwiat do kolejki")
rowne(#timery, 1, "  ...jeden timer na oba")
rowne(#wyslane, 0, "  ...nic jeszcze nie wyslane")
odpalTimery()
rowne(table.concat(wyslane, "; "),
  "otworz sloik; wloz dluga lisciasta rosline do sloika; zamknij sloik; otworz drugi sloik; wloz czerwonozloty pozwijany kwiat do drugiego sloika; zamknij drugi sloik",
  "po opoznieniu: dwie grupy, kazdy sloik otwarty raz")
ok(tekstEkranu():find("dluga lisciasta rosline -> 1. sloik", 1, true) ~= nil and tekstEkranu():find("czerwonozloty pozwijany kwiat -> 2. sloik", 1, true) ~= nil,
   "  ...jedna linia (sloiki) z podsumowaniem (bez '<', ktore cecho zjada)")
rowne(S.biezacy, "2", "  ...biezacy sloik = ostatnio uzyty (2)")
rowne(S.licznik.schowane, 2, "  ...licznik schowanych 2")
-- dwa znaleziska do tego samego sloika
wyczysc()
S.poZnalezieniu("poduszkowatego pekatego grzyba", Z.poKluczu("poduszkowaty pekaty grzyb"))
S.poZnalezieniu("rozowy miesisty kwiat", Z.poKluczu("rozowy miesisty kwiat"))
odpalTimery()
rowne(table.concat(wyslane, "; "),
  "otworz sloik; wloz poduszkowatego pekatego grzyba do sloika; wloz rozowy miesisty kwiat do sloika; zamknij sloik",
  "dwa do tego samego sloika: otworz raz, dwa wloz, zamknij raz")
-- zaczep z zielnika: Z.znaleziono wola sloiki
wyczysc()
Z.znaleziono("czerwonozloty pozwijany kwiat", { kwiat = true })
odpalTimery()
rowne(wyslane[#wyslane], "zamknij drugi sloik", "Z.znaleziono -> sloiki: kwiat schowany do 2. sloika")
ok(tekstEkranu():find("KWIAT PAPROCI!", 1, true) ~= nil, "  ...(zielnik) wykrzyknik nadal jest")
-- komenda przez alias
wyczysc()
_G.matches = { "sloiki auto wyl", "auto wyl" }
aliasy["^sloiki (.+)$"]()
_G.matches = nil
ok(not S.ust.auto and tekstEkranu():find("wylaczone", 1, true) ~= nil, "sloiki auto wyl")
S.ust.auto = true

-- ============================================================================
print("\n=== 4. przesyp ===")
-- ============================================================================
local komendy, opis = S.planPrzesypu("kwiat paproci", "1", "2")
ok(komendy ~= nil, "plan: kwiat paproci z 1 do 2")
rowne(table.concat(komendy or {}, "; "),
  "otworz sloik; wez czerwonozlote pozwijane kwiaty ze sloika; zamknij sloik; otworz drugi sloik; wloz czerwonozlote pozwijane kwiaty do drugiego sloika; zamknij drugi sloik",
  "  ...liczba mnoga z zielnika, 6 komend")
komendy = S.planPrzesypu("Kwiat Paproci", "sloika", "czerwonawego")
rowne(komendy and komendy[2], "wez czerwonozlote pozwijane kwiaty ze sloika", "gatunek wielka litera, sloik w dopelniaczu: to samo")
rowne(komendy and komendy[5], "wloz czerwonozlote pozwijane kwiaty do czerwonawego sloika", "  ...do czerwonawego sloika")
komendy = S.planPrzesypu("wszystko", "2", "1")
rowne(table.concat(komendy or {}, "; "),
  "otworz drugi sloik; wez ziola z drugiego sloika; zamknij drugi sloik; otworz sloik; wloz ziola do sloika; zamknij sloik",
  "wszystko z 2 do 1")
-- reszta: w 1 zostaja gatunki z regula na 1 - najpierw zadnej -> blad
S.usunRegule("reszta")
komendy, err = S.planPrzesypu("reszta", "1", "2")
ok(komendy == nil and err:find("zadna regula", 1, true) ~= nil, "reszta bez reguly na sloik zrodlowy: blad z podpowiedzia")
S.ustawRegule("Paprotka zwyczajna", "1")
komendy = S.planPrzesypu("reszta", "1", "2")
rowne(table.concat(komendy or {}, "; "),
  "otworz sloik; wez ziola ze sloika; wloz dlugie lisciaste rosliny do sloika; zamknij sloik; otworz drugi sloik; wloz ziola do drugiego sloika; zamknij drugi sloik",
  "reszta z 1 do 2: paprotki wracaja do 1, cala reszta idzie do 2")
S.usunRegule("Paprotka zwyczajna")
komendy, err = S.planPrzesypu("kwiat paproci", "2", "2")
ok(komendy == nil and err == "to ten sam sloik", "ten sam sloik: blad")
komendy, err = S.planPrzesypu("kwiat paproci", "B", "A")
ok(komendy == nil and err:find("sloik zrodlowy: 'b' to nie sloik", 1, true) ~= nil, "'z B do A': blad, nic nie idzie do gry")
local _, _, pA, pB = S.planPrzesypu("kwiat paproci", "1", "2")
ok(pA and pA.id == "1" and pB and pB.id == "2", "plan zwraca tez oba sloiki (do kontekstu)")
komendy, opis = S.planPrzesypu("smocze jezyki", "1", "2")
rowne(komendy and komendy[2], "wez smocze jezyki ze sloika", "nieznane ziolo: nazwa doslownie")
ok(opis:find("doslownie", 1, true) ~= nil, "  ...z ostrzezeniem w opisie")
komendy = S.planPrzesypu("borowik", "1", "2")
rowne(komendy and komendy[2], "wez poduszkowate pekate grzyby ze sloika", "'borowik' -> po gatunku 'Borowik szatanski' -> nazwa z gry w mnogiej")
wyczysc()
_G.matches = { "", "przesyp kwiat paproci z 1 do 2" }
aliasy["^sloiki (.+)$"]()
_G.matches = nil
rowne(#wyslane, 6, "komenda 'sloiki przesyp kwiat paproci z 1 do 2' wysyla 6 komend")
ok(tekstEkranu():find("czerwonozlote pozwijane kwiaty: 1. sloik -> 2. sloik", 1, true) ~= nil, "  ...i opisuje, co robi")
rowne(S.licznik.przesypan, 1, "  ...licznik przesypan")
wyczysc()
_G.matches = { "", "przesyp" }
aliasy["^sloiki (.+)$"]()
_G.matches = nil
ok(#wyslane == 0 and tekstEkranu():find("np. sloiki przesyp", 1, true) ~= nil, "samo 'przesyp': podpowiedz, nic nie wysyla")
ok(tekstEkranu():find("[A]", 1, true) == nil and tekstEkranu():find("z [nr] do [nr]", 1, true) ~= nil, "  ...podpowiedz bez '[A]'/'[B]' (gracz wpisywal je doslownie)")
wyczysc()
_G.matches = { "", "przesyp wszystko z B do A" }
aliasy["^sloiki (.+)$"]()
_G.matches = nil
ok(#wyslane == 0 and tekstEkranu():find("'b' to nie sloik", 1, true) ~= nil, "'sloiki przesyp wszystko z B do A': blad, nic nie wysyla")

-- ============================================================================
print("\n=== 4b. odpowiedzi gry po przesypie (19.09.2026) ===")
-- ============================================================================
-- po 'sloiki przesyp kwiat paproci z 1 do 2' (wyzej, przez alias) kontekst czeka
ok(S.wTrakcie ~= nil and S.wTrakcie.A.id == "1" and S.wTrakcie.B.id == "2" and S.wTrakcie.wloz == 1,
   "po przesypie: kontekst 1 -> 2, jedno 'wloz'")
S.wyzeruj("1"); S.wyzeruj("2")
S.biezacy = "1"
local s1 = S.stanSloika("1"); s1.ile = 51; s1.gramy = 510; S.stan:zapisz(s1)
local s2 = S.stanSloika("2"); s2.ile = 40; s2.gramy = 400; S.stan:zapisz(s2)
wyczysc()
odpalTrigger("sloiki-bierzesz", "> Bierzesz 50 czerwonozlotych pozwijanych kwiatow z otwartego szklanego niebieskawego sloika.",
  { "", "50 czerwonozlotych pozwijanych kwiatow", "szklanego niebieskawego sloika" })
rowne(S.stanSloika("1").ile, 1, "'Bierzesz 50' w przesypie: odjete od sloika zrodlowego (1)")
rowne(S.stanSloika("1").gramy, 10, "  ...i 500 g (waga z zielnika po temacie slow: 'kwiatow' = kwiat)")
rowne(Z.poKluczu("czerwonozloty pozwijany kwiat").mnoga or "", "", "  ...'50 ... kwiatow' (dopelniacz) NIE trafia do zielnika jako liczba mnoga")
rowne(#wyslane, 0, "  ...jeszcze nic nie wysylamy")
odpalTrigger("sloiki-wkladasz", "> Wkladasz 13 czerwonozlotych pozwijanych kwiatow do otwartego szklanego niebieskawego sloika.",
  { "", "13 czerwonozlotych pozwijanych kwiatow", "szklanego niebieskawego sloika" })
rowne(S.stanSloika("2").ile, 40 + 13, "'Wkladasz 13': doliczone do sloika docelowego (2), nie do biezacego")
rowne(S.stanSloika("2").pelny, 1, "  ...przyjal 13 z 50 = PELNY")
rowne(S.stanSloika("1").ile, 1, "  ...sloik 1 bez zmian")
rowne(table.concat(wyslane, "; "), "otworz sloik; wloz czerwonozlote pozwijane kwiaty do sloika; zamknij sloik",
  "  ...37 sztuk wraca do 1: otworz/wloz/zamknij, liczba mnoga z reguly (nie 'kwiatow')")
ok(tekstEkranu():find("2. sloik PELNY", 1, true) ~= nil and tekstEkranu():find("przyjal tylko 13 z 50", 1, true) ~= nil
   and tekstEkranu():find("37 szt. wraca do 1. sloik", 1, true) ~= nil, "  ...komunikat: ile weszlo, ile wraca")
rowne(S.wTrakcie and S.wTrakcie.faza, "zwrot", "  ...faza zwrotu")
wyczysc()
odpalTrigger("sloiki-wkladasz", "> Wkladasz 37 czerwonozlotych pozwijanych kwiatow do otwartego szklanego niebieskawego sloika.",
  { "", "37 czerwonozlotych pozwijanych kwiatow", "szklanego niebieskawego sloika" })
rowne(S.stanSloika("1").ile, 1 + 37, "odpowiedz na zwrot ('Wkladasz 37'): doliczone do sloika 1")
rowne(S.stanSloika("2").ile, 53, "  ...sloik 2 bez zmian")
rowne(#wyslane, 0, "  ...i nic wiecej nie wysylamy (zadnej petli)")
odpalTimery()
ok(S.wTrakcie == nil, "po czasie: kontekst zamkniety")
rowne(S.licznik.zwroty, 1, "  ...licznik zwrotow: 1")
-- poza przesypem 'Wkladasz' liczy sie po staremu (biezacy)
S.biezacy = "2"
odpalTrigger("sloiki-wkladasz", "Wkladasz czerwonozloty pozwijany kwiat do otwartego szklanego niebieskawego sloika.",
  { "", "czerwonozloty pozwijany kwiat", "szklanego niebieskawego sloika" })
rowne(S.stanSloika("2").ile, 54, "poza przesypem: 'Wkladasz' idzie do biezacego")
S.biezacy = "1"
-- wszystko weszlo: zadnego zwrotu, kontekst znika od razu
S.wyzeruj("1"); S.wyzeruj("2"); wyczysc()
S.przesyp("wszystko", "1", "2")
rowne(#wyslane, 6, "przesyp wszystko z 1 do 2: 6 komend")
wyczysc()
odpalTrigger("sloiki-bierzesz", "> Bierzesz 34 czerwonozlote pozwijane kwiaty i 23 dlugie lisciaste rosliny z otwartego szklanego niebieskawego sloika.",
  { "", "34 czerwonozlote pozwijane kwiaty i 23 dlugie lisciaste rosliny", "szklanego niebieskawego sloika" })
rowne(Z.poKluczu("czerwonozloty pozwijany kwiat").mnoga, "czerwonozlote pozwijane kwiaty", "'34 czerwonozlote pozwijane kwiaty' (mianownik po 2-4): liczba mnoga zapamietana")
odpalTrigger("sloiki-wkladasz", "> Wkladasz 34 czerwonozlote pozwijane kwiaty i 23 dlugie lisciaste rosliny do otwartego szklanego niebieskawego sloika.",
  { "", "34 czerwonozlote pozwijane kwiaty i 23 dlugie lisciaste rosliny", "szklanego niebieskawego sloika" })
rowne(#wyslane, 0, "wszystko weszlo: zadnego zwrotu")
ok(S.wTrakcie == nil, "  ...kontekst zamkniety od razu")
rowne(S.stanSloika("2").ile, 57, "  ...sloik 2: 57 sztuk")
rowne(S.stanSloika("2").pelny, 0, "  ...nie jest pelny")
-- 'zbyt ciezka' w przesypie: nic nie weszlo, wraca do zrodlowego
S.wyzeruj("1"); S.wyzeruj("2"); wyczysc()
S.przesyp("borowik", "1", "2")
wyczysc()
odpalTrigger("sloiki-bierzesz", "> Bierzesz dwa poduszkowate pekate grzyby z otwartego szklanego niebieskawego sloika.",
  { "", "dwa poduszkowate pekate grzyby", "szklanego niebieskawego sloika" })
odpalTrigger("sloiki-pelny", "> \tPoduszkowaty pekaty grzyb jest zbyt ciezki i nie wejdzie do otwartego szklanego niebieskawego sloika.",
  { "", "Poduszkowaty pekaty grzyb", "szklanego niebieskawego sloika" })
rowne(S.stanSloika("2").pelny, 1, "'zbyt ciezki' w przesypie: sloik 2 PELNY")
rowne(table.concat(wyslane, "; "), "otworz sloik; wloz poduszkowate pekate grzyby do sloika; zamknij sloik", "  ...grzyby wracaja do 1")
ok(tekstEkranu():find("odkladam do 1. sloik", 1, true) ~= nil, "  ...komunikat 'odkladam do 1. sloik'")
odpalTimery()
-- gra nie zrozumiala 'wez': ostrzezenie, nic nie wraca (nic nie wzieto)
wyczysc()
S.przesyp("smocze jezyki", "1", "2")
wyczysc()
odpalTrigger("sloiki-niezrozumiane", "> Wez co?", { "", "Wez co" })
ok(tekstEkranu():find("gra nie zrozumiala komendy z przesypu", 1, true) ~= nil and tekstEkranu():find("Wez co", 1, true) ~= nil,
   "'Wez co?' w przesypie: ostrzezenie z trescia odpowiedzi")
wyczysc()
odpalTrigger("sloiki-niezrozumiane", "> Wloz co do czego?", { "", "Wloz co do czego" })
rowne(tekstEkranu(), "", "  ...drugie 'nie rozumiem' w tym samym przesypie: cisza")
odpalTimery()
ok(S.wTrakcie == nil and #wyslane == 0, "  ...po czasie: nic nie wzieto, nic nie wraca, kontekst zamkniety")
wyczysc()
odpalTrigger("sloiki-niezrozumiane", "> Wez co?", { "", "Wez co" })
rowne(tekstEkranu(), "", "'Wez co?' poza przesypem: cisza")
-- 'reszta': najpierw 'wloz' do A (zostaja), potem do B
S.ustawRegule("Paprotka zwyczajna", "1")
S.przesyp("reszta", "1", "2")
rowne(table.concat(S.wTrakcie.cele, ","), "1,2", "plan 'reszta': kolejne 'wloz' ida do 1, potem do 2")
S.usunRegule("Paprotka zwyczajna")
odpalTimery()
ok(S.wTrakcie == nil, "  ...kontekst zamkniety")
wyczysc()

-- ============================================================================
print("\n=== 5. licznik ===")
-- ============================================================================
S.biezacy = "1"
S.wyzeruj("1")
wyczysc()
odpalTrigger("sloiki-wkladasz",
  "Wkladasz czerwonozloty pozwijany kwiat i dluga lisciasta rosline do otwartego szklanego niebieskawego sloika.",
  { "", "czerwonozloty pozwijany kwiat i dluga lisciasta rosline", "szklanego niebieskawego sloika" })
local st = S.stanSloika("1")
rowne(st.ile, 2, "Wkladasz kwiat i paprotke: 2 sztuki")
rowne(st.gramy, 20, "  ...20 g (10 + 10 z zielnika)")
rowne(#wyslane, 0, "  ...trigger nic nie wysyla")
odpalTrigger("sloiki-wkladasz",
  "Wkladasz dwa rozowe miesiste kwiaty do otwartego szklanego niebieskawego sloika.",
  { "", "dwa rozowe miesiste kwiaty", "szklanego niebieskawego sloika" })
st = S.stanSloika("1")
rowne(st.ile, 4, "'dwa rozowe miesiste kwiaty': +2")
rowne(st.gramy, 28, "  ...+8 g (2 x 4)")
rowne(Z.poKluczu("rozowy miesisty kwiat").mnoga, "rozowe miesiste kwiaty", "  ...liczba mnoga z gry zapamietana w zielniku")
-- nieznane ziolo: waga domyslna
odpalTrigger("sloiki-wkladasz", "Wkladasz zielony maly listek do otwartego szklanego niebieskawego sloika.",
  { "", "zielony maly listek", "szklanego niebieskawego sloika" })
rowne(S.stanSloika("1").gramy, 28 + S.WAGA_DOMYSLNA_G, "nieznane ziolo: waga domyslna")
-- ostrzezenie przy 80 %: dosypujemy paprotek do 79 %, potem jedna
local lim = S.limit(S.stanSloika("1"))
rowne(lim, S.LIMIT_G_DOMYSLNY, "limit domyslny 680 g")
local st1 = S.stanSloika("1")
st1.gramy = math.floor(lim * 0.79); st1.ile = 50
S.stan:zapisz(st1)
wyczysc()
S.wlozono("dluga lisciasta rosline", "szklanego niebieskawego sloika")
ok(tekstEkranu():find("~8%d%%") ~= nil and tekstEkranu():find("wez pod reke nastepny", 1, true) ~= nil, "przekroczenie 80 %: ostrzezenie")
wyczysc()
S.wlozono("dluga lisciasta rosline", "szklanego niebieskawego sloika")
rowne(tekstEkranu(), "", "  ...kolejne wlozenie ponizej 90 %: cisza")
-- pelny przy liczniku NIEPEWNYM (zaczetym w polowie sloika - 19.09 dalo "441 g"): bez nauki
wyczysc()
st1 = S.stanSloika("1"); st1.gramy = 668; st1.ile = 66; st1.pewny = 0; S.stan:zapisz(st1)
odpalTrigger("sloiki-pelny",
  "> \tDluga lisciasta roslina jest zbyt ciezka i nie wejdzie do otwartego szklanego niebieskawego sloika.",
  { "", "Dluga lisciasta roslina", "szklanego niebieskawego sloika" })
st = S.stanSloika("1")
rowne(st.pelny, 1, "'zbyt ciezka': sloik oznaczony jako pelny")
rowne(st.limit, 0, "  ...licznik niepewny: pojemnosci NIE uczy")
ok(tekstEkranu():find("licznik niepelny", 1, true) ~= nil, "  ...i mowi, ze licznik niepelny")
-- pelny przy liczniku PEWNYM (po ob sloik / wyzerowaniu): uczy
S.wyzeruj("1")
st1 = S.stanSloika("1"); st1.gramy = 668; st1.ile = 66; S.stan:zapisz(st1)
rowne(st1.pewny, 1, "po wyzerowaniu licznik jest pewny")
wyczysc()
odpalTrigger("sloiki-pelny",
  "> \tDluga lisciasta roslina jest zbyt ciezka i nie wejdzie do otwartego szklanego niebieskawego sloika.",
  { "", "Dluga lisciasta roslina", "szklanego niebieskawego sloika" })
st = S.stanSloika("1")
rowne(st.limit, 668, "  ...pojemnosc nauczona z pewnego licznika (668 g)")
rowne(S.limit(S.stanSloika("2")), 668, "  ...i obowiazuje tez dla innych sloikow")
ok(tekstEkranu():find("PELNY", 1, true) ~= nil and tekstEkranu():find("Dluga lisciasta roslina", 1, true) ~= nil
   and tekstEkranu():find("masz w rekach", 1, true) ~= nil, "  ...komunikat: PELNY, co nie weszlo, gdzie to jest")
-- pewny licznik, ale za malo (441 g jak 19.09): to niedoliczony sloik, nie pojemnosc
S.wyzeruj("2"); S.biezacy = "2"
st1 = S.stanSloika("2"); st1.gramy = 441; st1.ile = 47; S.stan:zapisz(st1)
S.pelny("Sluzowaty oliwkowozielony grzyb", "szklanego niebieskawego sloika")
rowne(S.stanSloika("2").limit, 0, "pelny przy 441 g: ponizej minimum 600 g - nie uczy")
S.stan:zapisz{ sloik = "2", limit = 441 }
rowne(S.limit(S.stanSloika("2")), 668, "zapisany limit 441 g (stara wersja) jest ignorowany")
S.wyzeruj("2")
S.biezacy = "1"
-- wyjecie
wyczysc()
odpalTrigger("sloiki-bierzesz",
  "Bierzesz dluga lisciasta rosline, malego zoltego grzyba, dwa rozowe miesiste kwiaty i dwa poduszkowate pekate grzyby z otwartego szklanego niebieskawego sloika.",
  { "", "dluga lisciasta rosline, malego zoltego grzyba, dwa rozowe miesiste kwiaty i dwa poduszkowate pekate grzyby", "szklanego niebieskawego sloika" })
st = S.stanSloika("1")
rowne(st.ile, 66 - 6, "Bierzesz 6 sztuk: licznik 60")
rowne(st.pelny, 0, "  ...juz nie pelny")
rowne(Z.poKluczu("poduszkowaty pekaty grzyb").mnoga, "poduszkowate pekate grzyby", "  ...mnoga grzyba z gry")
-- rysunek sloika z plecaka: stan od zera
local rys = wl.plecak.rozbierz("Zamkniety szklany niebieskawy sloik", "dwa czerwonozlote pozwijane kwiaty, trzy dlugie lisciaste rosliny i rozowy miesisty kwiat.")
rowne(rys.rodzaj, "sloik", "plecak rozbiera 'sloik zawiera ...'")
S.zPojemnika(rys)
st = S.stanSloika("1")
rowne(st.ile, 6, "po rysunku: 6 sztuk (2 + 3 + 1)")
rowne(st.gramy, 2 * 10 + 3 * 10 + 4, "  ...54 g")
rowne(Z.poKluczu("czerwonozloty pozwijany kwiat").mnoga, "czerwonozlote pozwijane kwiaty", "  ...mnoga kwiatu z rysunku")
rowne(S.zPojemnika(wl.plecak.rozbierz("Otwarty skorzany mocny plecak", "zawiera wiele zlotych monet.")), nil, "plecak (nie sloik): pomijany")
-- schowanie sloika do plecaka: dawny 2. jest teraz 1.
S.wyzeruj("1"); S.wyzeruj("2"); S.wyzeruj("3")
S.wlozono("dluga lisciasta rosline", "szklanego niebieskawego sloika")          -- 1: 1 szt
S.biezacy = "2"; S.wlozono("czerwonozloty pozwijany kwiat", "szklanego niebieskawego sloika")  -- 2: 1 szt
S.wlozono("czerwonozloty pozwijany kwiat", "szklanego niebieskawego sloika")  -- 2: 2 szt
S.biezacy = "3"; S.wlozono("rozowy miesisty kwiat", "szklanego niebieskawego sloika")  -- 3: 1 szt
wyczysc()
S.ustawRegule("jemiola", "3"); S.ustawRegule("reszta", "1")
odpalTrigger("sloiki-schowany", "Wkladasz zamkniety szklany niebieskawy sloik do otwartego skorzanego mocnego plecaka.", { "" })
rowne(S.stanSloika("1").ile, 2, "po schowaniu sloika: licznik 1 = dawny 2 (2 szt)")
rowne(S.stanSloika("2").ile, 1, "  ...licznik 2 = dawny 3 (1 szt)")
rowne(S.stan:jeden{ sloik = "3" }, nil, "  ...dawny 3 zniknal")
ok(tekstEkranu():find("liczniki przesuniete", 1, true) ~= nil, "  ...komunikat")
rowne(S.regulaDla("jemiola"), "2", "  regula jemiola 3 -> 2 (schowany byl 1., reszta ida w dol)")
rowne(S.reszta(), "1", "  regula reszta = 1 zostaje na 1.")
ok(tekstEkranu():find("jemiola -> 2.", 1, true) ~= nil, "  ...komunikat o regule")
S.usunRegule("jemiola"); S.usunRegule("reszta")
wyczysc()
S.wymiana = nil   -- reczne wyjecie, nie nasza wymiana po pelnym
S.ustawRegule("jemiola", "2")
odpalTrigger("sloiki-wyjete", "Bierzesz dwa zamkniete szklane niebieskawe sloiki z otwartego skorzanego mocnego plecaka.", { "", "dwa zamkniete szklane niebieskawe sloiki", "skorzanego mocnego plecaka" })
ok(tekstEkranu():find("2 sloiki wyjete z plecaka: nowy jest 1., dawny 1. jest teraz 3.", 1, true) ~= nil, "wyjecie 2 sloikow z plecaka: nowe sa 1. i 2., dawny 1. jest 3.")
rowne(S.stanSloika("3").ile, 2, "  licznik 3 = dawny 1 (2 szt)")
rowne(S.stanSloika("4").ile, 1, "  licznik 4 = dawny 2 (1 szt)")
rowne(S.stanSloika("1").ile, 0, "  nowy 1. pusty")
rowne(S.stanSloika("1").pewny, 0, "  ...licznik nowego niepewny (nie wiemy, czy sloik z plecaka byl pusty)")
rowne(S.regulaDla("jemiola"), "4", "  regula jemiola: 2 -> 4 (recznie wyjete, zaden nie byl pelny)")
ok(tekstEkranu():find("jemiola -> 4.", 1, true) ~= nil, "  ...komunikat o przesunietej regule")
S.usunRegule("jemiola")
S.biezacy = "3"
-- kolor w opisie sloika -> osobny licznik
S.ustawRegule("reszta", "czerwonawy")
S.wlozono("rozowy miesisty kwiat", "szklanego czerwonawego sloika")
rowne(S.stanSloika("czerwonawy").ile, 1, "'do otwartego szklanego czerwonawego sloika' liczy do sloika 'czerwonawy'")
rowne(S.stanSloika("3").ile, 2, "  ...a nie do biezacego (3. sloik zostaje przy 2 szt)")
S.usunRegule("reszta")
S.biezacy = "1"

-- ============================================================================
print("\n=== 6. komendy i triggery ===")
-- ============================================================================
local obs, wysylajace = 0, 0
for _, spec in ipairs(zarejestrowane) do
  if spec.path:find("/nowe/sloiki/", 1, true) then
    obs = obs + 1
    if not spec.obserwator then wysylajace = wysylajace + 1 end
  end
end
rowne(obs, 9, "9 triggerow sloikow")
rowne(wysylajace, 0, "  ...wszystkie obserwatorami (tylko licza)")
local wSpisie = 0
for _, k in ipairs(wl.komendy or {}) do if k.komenda:find("sloiki", 1, true) then wSpisie = wSpisie + 1 end end
rowne(wSpisie, 3, "3 komendy sloikow w spisie indra-pomoc")
wyczysc()
_G.matches = { "", "regula kwiat paproci = czerwonawy" }
aliasy["^sloiki (.+)$"]()
_G.matches = nil
rowne(S.regulaDla("kwiat paproci"), "czerwonawy", "sloiki regula kwiat paproci = czerwonawy")
ok(tekstEkranu():find("zapamietane", 1, true) ~= nil, "  ...potwierdzenie")
wyczysc()
_G.matches = { "", "regula usun kwiat paproci" }
aliasy["^sloiki (.+)$"]()
_G.matches = nil
rowne(S.regulaDla("kwiat paproci"), nil, "sloiki regula usun kwiat paproci")
-- bez "=": tak wpisal gracz 19.09.2026
wyczysc()
_G.matches = { "", "regula kwiat paproci 2" }
aliasy["^sloiki (.+)$"]()
_G.matches = nil
rowne(S.regulaDla("kwiat paproci"), "2", "'sloiki regula kwiat paproci 2' (bez '=') tez dziala")
wyczysc()
_G.matches = { "", "regula kwiat paproci" }
aliasy["^sloiki (.+)$"]()
_G.matches = nil
ok(tekstEkranu():find("sloiki regula [gatunek] = [nr]", 1, true) ~= nil, "'sloiki regula kwiat paproci' (bez sloika): podpowiedz skladni")
S.ustawRegule("Kwiat paproci", "2")
wyczysc()
_G.matches = { "", "biezacy 3" }
aliasy["^sloiki (.+)$"]()
_G.matches = nil
rowne(S.biezacy, "3", "sloiki biezacy 3")
wyczysc()
aliasy["^sloiki$"]()
local zaSzerokie, linii = 0, 0
for _, s in ipairs(wypisane) do
  for l in tostring(s):gmatch("[^\n]+") do
    linii = linii + 1
    local goly = l:gsub("<[%w_,:]+>", "")
    if W.dlugosc(goly) > 92 then zaSzerokie = zaSzerokie + 1; print("    ZA SZEROKA: " .. goly) end
  end
end
ok(linii > 6, "karta 'sloiki' wypisana (" .. linii .. " linii)")
rowne(zaSzerokie, 0, "  ...zadna linia szersza niz 92 znaki")
local ekran = tekstEkranu()
ok(ekran:find("S L O I K I", 1, true) ~= nil, "  ...naglowek")
ok(ekran:find("Kwiat paproci", 1, true) ~= nil and ekran:find("2. sloik", 1, true) ~= nil, "  ...regula na karcie")
ok(ekran:find("PELNY", 1, true) == nil or ekran:find("2. sloik", 1, true) ~= nil, "  ...stany sloikow")
wyczysc()
aliasy["^wl sloiki$"]()
ok(infos[#infos]:find("sloiki: pojemnik sloik, auto", 1, true) ~= nil, "wl sloiki: linia stanu")
wyczysc()
_G.matches = { "", "cos dziwnego" }
aliasy["^sloiki (.+)$"]()
_G.matches = nil
ok(tekstEkranu():find("nie rozumiem", 1, true) ~= nil, "nieznana podkomenda: podpowiedz")

-- --- wynik ------------------------------------------------------------------
-- ============================================================================
print("\n=== 7. nowy sloik po pelnym (uzytkownik 21.09.2026) ===")
-- ============================================================================
ok(S.ust.nowy, "domyslnie 'sloiki nowy' wlaczone")
-- stan jak w logu 21.09 o 10:xx: 1. sloik pewny, ~689 g, 64 ziol; regula jemiola -> 2
for _, st in ipairs(S.stan:wszystko()) do S.stan:usun{ sloik = st.sloik } end
S.stan:zapisz{ sloik = "1", ile = 64, gramy = 689, pelny = 0, limit = 0, pewny = 1, ostatni = "" }
S.stan:zapisz{ sloik = "2", ile = 5, gramy = 40, pelny = 0, limit = 0, pewny = 1, ostatni = "" }
S.ustawRegule("jemiola", "2")
S.biezacy = "1"
S.wymiana = nil   -- wczesniejsze sekcje odpalaly 'sloiki-pelny' bez timerow
timery = {}
wyczysc()
odpalTrigger("sloiki-pelny", "> \tMaly zolty grzyb jest zbyt ciezki i nie wejdzie do otwartego szklanego niebieskawego sloika.",
             { "", "Maly zolty grzyb", "szklanego niebieskawego sloika" })
ok(tekstEkranu():find("1. sloik PELNY", 1, true) ~= nil, "'zbyt ciezki' -> 1. sloik PELNY")
ok(tekstEkranu():find("biore nowy sloik z plecaka", 1, true) ~= nil, "  ...i komunikat: biore nowy sloik z plecaka")
ok(S.wymiana ~= nil and S.wymiana.faza == "biore" and S.wymiana.pelnyId == "1", "  wymiana w toku: biore, pelny = 1")
rowne(#wyslane, 0, "  nic nie wyslane od razu (0,3 s odstepu)")
rowne(#timery, 1, "  jeden timer: wysylka (timeout dopiero po wyslaniu)")
timery[1].fn()
rowne(wyslane[#wyslane], "wez sloik z plecaka", "  po 0,3 s: 'wez sloik z plecaka' (komenda gracza z logu)")
wyczysc()
odpalTrigger("sloiki-wyjete", "Bierzesz zamkniety szklany niebieskawy sloik z otwartego skorzanego mocnego plecaka.",
             { "", "zamkniety szklany niebieskawy sloik", "skorzanego mocnego plecaka" })
rowne(S.stanSloika("2").ile, 64, "po 'Bierzesz ... sloik z ... plecaka': dawny 1. (64 ziol) jest teraz 2.")
rowne(S.stanSloika("2").pelny, 1, "  ...i jest PELNY")
rowne(S.stanSloika("3").ile, 5, "  dawny 2. jest 3.")
rowne(S.stanSloika("1").ile, 0, "  nowy 1. pusty")
rowne(S.regulaDla("jemiola"), "3", "  regula jemiola: 2 -> 3")
rowne(S.biezacy, "1", "  biezacy = 1 (nowy)")
ok(wyslane[1] == "otworz sloik" and wyslane[2] == "wloz ziola do sloika" and wyslane[3] == "zamknij sloik",
   "  wyslano otworz sloik / wloz ziola do sloika / zamknij sloik  (" .. table.concat(wyslane, " | ") .. ")")
ok(tekstEkranu():find("nowy sloik jest 1.", 1, true) ~= nil and tekstEkranu():find("jemiola -> 3.", 1, true) ~= nil, "  komunikat: nowy jest 1., regula przesunieta")
ok(S.wymiana ~= nil and S.wymiana.faza == "wkladam", "  wymiana: wkladam")
timery[2].fn()   -- timeout brania - juz nieaktualny
ok(S.wymiana ~= nil, "  timeout brania po sukcesie nic nie robi")
odpalTrigger("sloiki-wkladasz", "> Wkladasz maly zolty grzyb do otwartego szklanego niebieskawego sloika.",
             { "", "maly zolty grzyb", "szklanego niebieskawego sloika" })
rowne(S.stanSloika("1").ile, 1, "  'Wkladasz' po wymianie liczy do NOWEGO 1. sloika")
rowne(S.stanSloika("2").ile, 64, "  ...pelny 2. bez zmian")
odpalTimery()
ok(S.wymiana == nil, "  po 3 s wymiana zamknieta")
-- brak zapasowego sloika: "Wez co?" / "Nie ma tu niczego takiego." / timeout
local brakLazik = 0
wl.lazik = { brakSloika = function() brakLazik = brakLazik + 1 end }
wyczysc(); timery = {}
S.pelny("Wlosiasty lisc", "szklanego niebieskawego sloika")
timery[1].fn()
rowne(wyslane[#wyslane], "wez sloik z plecaka", "brak zapasu: wyslano wez sloik z plecaka")
wyczysc()
odpalTrigger("sloiki-niezrozumiane", "> Wez co?", { "", "Wez co" })
ok(S.wymiana == nil and tekstEkranu():find("nie mam nowego sloika", 1, true) ~= nil, "  'Wez co?' -> nie mam nowego sloika, ziolo zostaje w rekach")
rowne(brakLazik, 1, "  ...lazik powiadomiony (stop)")
S.stanSloika("1").pelny = 0
wyczysc(); timery = {}
S.pelny("Wlosiasty lisc", "szklanego niebieskawego sloika")
timery[1].fn(); wyczysc()
odpalTrigger("sloiki-nie-ma", "Nie ma tu niczego takiego.", { "" })
ok(S.wymiana == nil and tekstEkranu():find("Nie ma tu niczego takiego", 1, true) ~= nil, "  'Nie ma tu niczego takiego.' -> brak sloika")
wyczysc(); timery = {}
S.pelny("Wlosiasty lisc", "szklanego niebieskawego sloika")
timery[1].fn(); wyczysc()
timery[2].fn()
ok(S.wymiana == nil and tekstEkranu():find("nie oddal sloika w 5 s", 1, true) ~= nil, "  cisza 5 s -> brak sloika (timeout)")
rowne(brakLazik, 3, "  lazik powiadomiony 3x")
-- gra zajeta na "wez sloik" (reczne /slo;szukaj): ponowienie po 6 s, po 3 probach brak
S.stanSloika("1").pelny = 0
wyczysc(); timery = {}
S.pelny("Wlosiasty lisc", "szklanego niebieskawego sloika")
timery[1].fn(); wyczysc()
odpalTrigger("sloiki-zajety", "W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.", { "" })
ok(S.wymiana ~= nil and S.wymiana.czekaPonowka and tekstEkranu():find("ponowie za 6 s", 1, true) ~= nil, "'zajety' na wez sloik: ponowienie za 6 s")
timery[2].fn()   -- timeout pierwszej proby - zawieszony, bo czeka ponowka
ok(S.wymiana ~= nil, "  timeout pierwszej proby nie konczy wymiany (czeka ponowka)")
wyczysc()
timery[3].fn()   -- ponowka
rowne(wyslane[#wyslane], "wez sloik z plecaka", "  po 6 s znowu 'wez sloik z plecaka'")
odpalTrigger("sloiki-wyjete", "Bierzesz zamkniety szklany niebieskawy sloik z otwartego skorzanego mocnego plecaka.",
             { "", "zamkniety szklany niebieskawy sloik", "skorzanego mocnego plecaka" })
ok(S.wymiana ~= nil and S.wymiana.faza == "wkladam", "  ...i wymiana idzie dalej")
S.wymiana = nil
-- sloiki nowy wyl: po pelnym nic nie wysyla
S.komenda("nowy wyl")
ok(not S.ust.nowy, "sloiki nowy wyl")
wyczysc(); timery = {}
S.pelny("Wlosiasty lisc", "szklanego niebieskawego sloika")
rowne(#timery, 0, "  po pelnym bez wymiany: zadnego timera")
ok(S.wymiana == nil, "  ...i bez wymiany")
S.komenda("nowy wl")
ok(S.ust.nowy, "sloiki nowy wl")
wl.lazik = nil
-- zatruta pojemnosc (21.09: 2101 g z licznika dwoch sloikow) nie jest uczona
local st1 = S.stanSloika("1")
st1.gramy = 1396; st1.pewny = 1; S.stan:zapisz(st1)
S.wymiana = nil; timery = {}
S.pelny("Wlosiasty lisc", "szklanego niebieskawego sloika")
rowne(S.stanSloika("1").limit, 0, "pelny przy 1396 g (ponad LIMIT_G_MAX 1000): NIE uczy pojemnosci")
S.wymiana = nil
S.usunRegule("jemiola")

-- ============================================================================
print("\n=== 8. pojemnik: sloik / woreczek / plecak (uzytkownik 21.09.2026) ===")
-- ============================================================================
rowne(S.ust.pojemnik, "sloik", "domyslnie pojemnik = sloik")
S.komenda("auto wl")
S.ustawRegule("jemiola", "2")
-- plecak: samo "wloz X do plecaka" (plecak u gracza zawsze otwarty - 47x "juz jest otwarty")
wyczysc()
S.komenda("pojemnik plecak")
rowne(S.ust.pojemnik, "plecak", "sloiki pojemnik plecak")
ok(tekstEkranu():find("ziola w plecaku nie schna", 1, true) ~= nil, "  ...komunikat o bugu gry")
wyczysc(); S.kolejka = {}; S.czekaWysylka = false
S.poZnalezieniu("wlosiasty lisc", { gatunek = "Mieta" })
S.poZnalezieniu("dluga lisciasta rosline", { gatunek = "Jemiola" })   -- regula na 2. sloik NIE dziala
odpalTimery()
rowne(#wyslane, 2, "  plecak: dwie komendy, bez otworz/zamknij")
rowne(wyslane[1], "wloz wlosiasty lisc do plecaka", "  'wloz X do plecaka'")
rowne(wyslane[2], "wloz dluga lisciasta rosline do plecaka", "  ...tez dla gatunku z regula na sloik (reguly tylko dla sloikow)")
ok(tekstEkranu():find("-> plecak", 1, true) ~= nil, "  komunikat: -> plecak")
-- 'Wkladasz ... do plecaka' nie liczy do sloikow
local ile1 = S.stanSloika("1").ile
odpalTrigger("sloiki-wkladasz", "> Wkladasz wlosiasty lisc do otwartego skorzanego mocnego plecaka.", { "", "wlosiasty lisc", "skorzanego mocnego plecaka" })
rowne(S.stanSloika("1").ile, ile1, "  'Wkladasz ... do plecaka' nie liczy do sloika (wzorzec wymaga 'sloika')")
-- pelny plecak (brzmienie przez analogie): ostrzezenie + lazik.pojemnikPelny
local pelnyLazik = nil
wl.lazik = { pojemnikPelny = function(co) pelnyLazik = co end }
wyczysc(); S.wymiana = nil; timery = {}
odpalTrigger("sloiki-pelny", "> \tWlosiasty lisc jest zbyt ciezki i nie wejdzie do otwartego skorzanego mocnego plecaka.",
             { "", "Wlosiasty lisc", "skorzanego mocnego plecaka" })
ok(tekstEkranu():find("plecaka PELNY", 1, true) ~= nil or tekstEkranu():find("plecak PELNY", 1, true) ~= nil, "  pelny plecak: ostrzezenie  (" .. tekstEkranu():gsub("\n", " "):sub(1, 90) .. ")")
rowne(pelnyLazik, "plecaka", "  ...lazik powiadomiony (stop)")
rowne(#timery, 0, "  ...bez 'wez sloik z plecaka' (to nie sloik)")
wl.lazik = nil
-- woreczek: otworz / wloz / zamknij, nie sprawdzone w grze
wyczysc()
S.komenda("pojemnik woreczek")
ok(tekstEkranu():find("nie sprawdzone w grze", 1, true) ~= nil, "sloiki pojemnik woreczek: mowi, ze nie sprawdzone")
wyczysc(); S.kolejka = {}; S.czekaWysylka = false
S.poZnalezieniu("wlosiasty lisc", { gatunek = "Mieta" })
odpalTimery()
ok(wyslane[1] == "otworz woreczek" and wyslane[2] == "wloz wlosiasty lisc do woreczka" and wyslane[3] == "zamknij woreczek",
   "  woreczek: otworz / wloz / zamknij  (" .. table.concat(wyslane, " | ") .. ")")
-- zla nazwa
wyczysc()
S.komenda("pojemnik kufer")
ok(tekstEkranu():find("sloik  |  woreczek  |  plecak", 1, true) ~= nil and S.ust.pojemnik == "woreczek", "sloiki pojemnik kufer: odrzucone, zostaje woreczek")
-- powrot do sloika: reguly znow dzialaja
wyczysc(); S.komenda("pojemnik sloik")
rowne(S.ust.pojemnik, "sloik", "sloiki pojemnik sloik")
wyczysc(); S.kolejka = {}; S.czekaWysylka = false
S.poZnalezieniu("dluga lisciasta rosline", { gatunek = "Jemiola" })
odpalTimery()
rowne(wyslane[1], "otworz drugi sloik", "  z powrotem: jemiola -> 2. sloik")
S.usunRegule("jemiola")
S.komenda("auto wyl")

-- ============================================================================
print("\n=== 9. ile sloikow naprawde niose (regresja 26.09.2026) ===")
-- ============================================================================
-- W bazie gracza stala regula "jemiola -> 23." przy JEDNYM sloiku w rekach:
-- kazde "Bierzesz ... sloik z ... plecaka" przesuwalo numery w gore, a w dol
-- szly tylko po "Wkladasz ... sloik do ... plecaka" - czyli prawie nigdy.
rowne(S.policzSloiki("zakonserwowane cialo waskookiego smuklego czlowieka, otwarta ciemnozielona zdobiona torbe, zamkniety szklany niebieskawy sloik, bladoniebieski opal i dwie platynowe monety"),
      1, "'Masz przy sobie ...' z jednym sloikiem -> 1")
rowne(S.policzSloiki("dwa zamkniete szklane sloiki, bladoniebieski opal i dluga srebrna lyzke"),
      2, "liczebnik 'dwa ... sloiki' -> 2")
rowne(S.policzSloiki("piec zamknietych szklanych sloikow i opal"), 5, "'piec ... sloikow' -> 5")
rowne(S.policzSloiki("bladoniebieski opal i dluga srebrna lyzke"), 0, "bez sloikow -> 0")
rowne(S.policzSloiki(""), nil, "pusta linia -> nic nie wiemy")

-- przyciecie: regula spoza skali wraca na ziemie
S.ustawRegule("jemiola", "2")
S.reguly:zapisz{ gatunek = "jemiola", sloik = "23" }      -- stan z bazy gracza
S.stan:zapisz{ sloik = "9", ile = 11, gramy = 93, pelny = 0, limit = 0, pewny = 1, ostatni = "" }
wyczysc()
S.ileSloikow(1)
rowne(S.regulaDla("jemiola"), "1", "jeden sloik w rekach -> regula 23. sciagnieta na 1.")
ok(S.stanSloika("9") == nil or (tonumber(S.stanSloika("9").ile) or 0) == 0, "licznik 9. sloika zniknal")
ok(tekstEkranu():find("regula wskazywala na sloik", 1, true) ~= nil, "...i modul powiedzial o tym glosno")

-- od tej pory przesuniecie nie wyjezdza ponad sufit
wyczysc()
S.przesunWGore(1, nil)
rowne(S.regulaDla("jemiola"), "1", "przy jednym sloiku przesuniecie nie rusza reguly z 1.")
S.wReku = 3
S.reguly:zapisz{ gatunek = "jemiola", sloik = "3" }
S.przesunWGore(1, nil)
rowne(S.regulaDla("jemiola"), "3", "przy trzech sloikach regula na 3. zostaje na 3. (sufit)")
S.reguly:zapisz{ gatunek = "jemiola", sloik = "1" }
S.przesunWGore(1, nil)
rowne(S.regulaDla("jemiola"), "2", "...a z 1. idzie normalnie na 2.")

-- pelny sloik idzie do plecaka, nowy jest pierwszy - to dalej dziala
S.reguly:zapisz{ gatunek = "jemiola", sloik = "2" }
S.przesunWGore(1, "2")
rowne(S.regulaDla("jemiola"), "1", "regula na sloik PELNY przechodzi na nowy (1.)")

-- sloik spoza skali w kolejce: nic nie ginie po cichu
S.wReku = 1
S.reguly:zapisz{ gatunek = "jemiola", sloik = "7" }
wyczysc()
local komendy = S.komendyDlaKolejki({ { biernik = "dluga lisciasta rosline", sloikId = "23", gatunek = "Jemiola" } })
ok(#komendy == 3 and komendy[1] == "otworz sloik", "kolejka do sloika 23.: wklada do 1., zamiast milczec  (" .. table.concat(komendy, " | ") .. ")")
ok(tekstEkranu():find("ktorego nie ma", 1, true) ~= nil, "...z ostrzezeniem")
S.usunRegule("jemiola")
S.wReku = nil

-- sufit rosnie razem z rzeczywistoscia: sloik wyjety z plecaka to sloik wiecej
S.wReku = 1
S.stan:zapisz{ sloik = "1", ile = 40, gramy = 400, pelny = 1, limit = 0, pewny = 1, ostatni = "" }
S.reguly:zapisz{ gatunek = "jemiola", sloik = "1" }
S.wymiana = nil
odpalTrigger("sloiki-wyjete", "Bierzesz zamkniety szklany niebieskawy sloik z otwartego skorzanego mocnego plecaka.",
             { "", "zamkniety szklany niebieskawy sloik", "skorzanego mocnego plecaka" })
rowne(S.wReku, 2, "po wyjeciu sloika z plecaka niose o jeden wiecej")
rowne(S.stanSloika("2").ile, 40, "  ...dawny 1. (40 ziol) jest teraz 2., nie zginal pod sufitem")
rowne(S.regulaDla("jemiola"), "2", "  ...regula poszla za nim na 2.")
rowne(S.stanSloika("1").ile, 0, "  ...nowy 1. pusty")
-- a schowanie z powrotem zdejmuje sufit
odpalTrigger("sloiki-schowany", "Wkladasz zamkniety szklany niebieskawy sloik do otwartego skorzanego mocnego plecaka.", { "" })
rowne(S.wReku, 1, "po schowaniu sloika niose o jeden mniej")
rowne(S.regulaDla("jemiola"), "1", "  ...regula wrocila na 1.")
S.usunRegule("jemiola")
S.wReku = nil



print("")
if #failures > 0 then
  print("BLEDY (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  ZLE: " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY SLOIKOW ZALICZONE")
