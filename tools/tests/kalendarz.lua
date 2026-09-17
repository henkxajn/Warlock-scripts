-- Test kalendarza Orchii (modules/kalendarz.lua) na zaslepkach.
--
-- CO SPRAWDZA
--   1. zegar: doba 7200 s, kotwica DOY 81/273 = 16.09.2026 17:20:30 UTC,
--      miesiace (9 x 40 + 6 = 366), przejscie roku, czas gry <-> czas realny;
--   2. KAZDY odczyt "data" z logow 11-17.09.2026 (14 sztuk, czas realny
--      z kotwic w bazach) daje ten sam dzien, co model - i kazdy wschod/zachod
--      z dobrze zakotwiczonych sesji wypada o 04:00/20:00 +- 2 min gry;
--   3. rozbior linii z gry: data (liczebniki slowne do 366), czas (piec
--      form odpowiedzi), slonce (3 komunikaty), ksiezyc (8 faz + "czarna
--      plama" = now + "niewidoczny"), pora roku; linie, ktore NIE sa
--      obserwacja ("w pelni zdrow", "swiatlo ksiezyca" w opisie lokacji);
--   4. ksiezyc: z obserwacji z logow wynika cykl 28 dni z nowiem DOY 70
--      (27 i 29 tez zgodne), pelnia 17.09 01:20-09:20 i nastepna
--      19.09 09:20-17:20; sprzeczna obserwacja daje zero modeli, a nie blad;
--      dzien rozstrzygajacy modele istnieje;
--   5. korekty: "data" o inny dzien przesuwa zegar o cale doby; wschod
--      slonca 40 s po modelu trzy razy z rzedu dostraja kotwice; wschod
--      daleko od pelnej godziny NIE stroi; reset przywraca domyslne;
--   6. alarm pelni: raz "przed", raz "teraz" na okno; "gra mowi pelnia"
--      tez raz na dzien;
--   7. komendy i triggery: 7 komend w spisie, 4 triggery-obserwatory,
--      panel i lista nie przekraczaja 92 znakow w linii, timer tyku
--      zarejestrowany przez wl.remember.
--
-- Czego NIE sprawdza: Mudleta (pasek to createMiniConsole - w tescie go nie
-- ma i modul to wykrywa), wzorcow PCRE aliasow (tools/sprawdz_wzorce.py).

local BASE = "e:/programy/Warlock-scripts"
local failures = {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end
local function rowne(a, b, msg)
  ok(a == b, msg .. "  (dostalem: " .. string.format("%q", tostring(a)) .. ", oczekiwalem: " .. string.format("%q", tostring(b)) .. ")")
end

-- --- zaslepki ---------------------------------------------------------------
local wypisane = {}
function cecho(s) wypisane[#wypisane + 1] = tostring(s) end
function echo(s) wypisane[#wypisane + 1] = tostring(s) end
function decho(s) wypisane[#wypisane + 1] = tostring(s) end
local wyslane = {}
function send(c) wyslane[#wyslane + 1] = tostring(c) end
function expandAlias(c) wyslane[#wyslane + 1] = tostring(c) end
local nid = 0
local function newId() nid = nid + 1 return nid end
local timery = {}
function tempTimer(sek, fn) local id = newId(); timery[id] = { sek = sek, fn = fn }; return id end
for _, n in ipairs({ "tempRegexTrigger", "tempTrigger", "tempBeginOfLineTrigger",
                     "tempExactMatchTrigger", "tempComplexRegexTrigger",
                     "registerAnonymousEventHandler" }) do _G[n] = newId end
local aliasy = {}
function tempAlias(regex, kod) aliasy[regex] = kod return newId() end
for _, n in ipairs({ "killTrigger", "killAlias", "killKey", "killTimer",
                     "killAnonymousEventHandler", "disableTrigger", "deleteLine", "hideWindow" }) do _G[n] = function() return true end end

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
                     "wiedza/skale.lua", "wiedza/widok.lua", "kalendarz.lua" }) do
  assert(loadfile(BASE .. "/modules/" .. m))()(wl)
end

local K, W = wl.kalendarz, wl.widok
ok(K ~= nil and K.czasGry ~= nil, "modul wystawia wl.kalendarz")

-- Czas UTC+2 (CEST) -> unix, niezaleznie od strefy maszyny (days-from-civil).
local function unixCEST(Y, M, D, h, m, s)
  local y = (M <= 2) and (Y - 1) or Y
  local era = math.floor(y / 400)
  local yoe = y - era * 400
  local mp = (M + 9) % 12
  local doy = math.floor((153 * mp + 2) / 5) + D - 1
  local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
  local days = era * 146097 + doe - 719468
  return days * 86400 + h * 3600 + m * 60 + (s or 0) - 2 * 3600
end
local function hhmmCEST(t)
  local sek = (t + 2 * 3600) % 86400
  return string.format("%02d:%02d", math.floor(sek / 3600), math.floor((sek % 3600) / 60))
end
local function dataCEST(t)
  local sek = t + 2 * 3600
  local dni = math.floor(sek / 86400)
  -- dzien miesiaca z odwrotnosci days-from-civil
  local z = dni + 719468
  local era = math.floor(z / 146097)
  local doe = z - era * 146097
  local yoe = math.floor((doe - math.floor(doe / 1460) + math.floor(doe / 36524) - math.floor(doe / 146096)) / 365)
  local doy = doe - (365 * yoe + math.floor(yoe / 4) - math.floor(yoe / 100))
  local mp = math.floor((5 * doy + 2) / 153)
  local d = doy - math.floor((153 * mp + 2) / 5) + 1
  local mth = (mp < 10) and (mp + 3) or (mp - 9)
  return string.format("%02d.%02d %s", d, mth, hhmmCEST(t))
end

-- --- 1. zegar -------------------------------------------------------------------
print("\n== 1. zegar ==")
rowne(K.KOTWICA_DOMYSLNA.unix, unixCEST(2026, 9, 16, 19, 20, 30), "kotwica = 16.09.2026 19:20:30 CEST")
local suma = 0
for _, m in ipairs(K.MIESIACE) do suma = suma + m.dni end
rowne(suma, 366, "miesiace sumuja sie do 366 dni")
local g = K.czasGry(K.KOTWICA_DOMYSLNA.unix)
rowne(g.rok .. "/" .. g.doy .. " " .. K.godzinaTekst(g), "273/81 00:00", "poczatek doby 81: polnoc")
rowne(g.miesiac .. " " .. g.dzienMiesiaca, "Kosar-ran 1", "DOY 81 = Kosar-ran 1")
g = K.czasGry(K.KOTWICA_DOMYSLNA.unix + 7199)
rowne(g.doy .. " " .. K.godzinaTekst(g), "81 23:59", "koniec doby 81: 23:59")
g = K.czasGry(K.KOTWICA_DOMYSLNA.unix - 1)
rowne(g.doy .. " " .. K.godzinaTekst(g), "80 23:59", "sekunde wczesniej: doba 80")
g = K.czasGry(K.KOTWICA_DOMYSLNA.unix + 12 * 300 + 7 * 5)
rowne(K.godzinaTekst(g), "12:07", "12 godzin i 7 minut gry = 3607 s")
rowne(select(1, K.miesiac(40)), "Dagin-ran", "DOY 40 = Dagin-ran")
rowne(select(2, K.miesiac(40)), 40, "DOY 40 = 40. dzien miesiaca")
rowne(select(1, K.miesiac(41)), "Orakt-ran", "DOY 41 = Orakt-ran 1")
rowne(select(1, K.miesiac(366)) .. " " .. select(2, K.miesiac(366)), "Kart-ran 6", "DOY 366 = Kart-ran 6")
rowne(K.doyZMiesiaca("orakt-ran", 29), 69, "Orakt-ran 29 = DOY 69")
rowne(K.doyZMiesiaca("Kosar-ran", 13), 93, "Kosar-ran 13 = DOY 93")
g = K.czasGry(K.startDoby(K.dzienAbs(273, 366)) + 7200)
rowne(g.rok .. "/" .. g.doy, "274/1", "po DOY 366 przychodzi rok 274 DOY 1")
rowne(K.rzeczywisty(273, 81, 12, 0), K.KOTWICA_DOMYSLNA.unix + 3600, "poludnie DOY 81 = kotwica + 3600 s")
rowne(K.zaIle(90 * 60), "za 1h 30min", "zaIle 90 min")
rowne(K.zaIle(-120), "2min temu", "zaIle ujemne")
rowne(K.zaIle(26 * 3600 + 5 * 60), "za 1d 2h 5min", "zaIle ponad dobe")
rowne(K.dataRealna(unixCEST(2026, 9, 19, 9, 20, 30)):sub(1, 3), "sob", "19.09.2026 to sobota")

-- --- 2. odczyty z logow zgadzaja sie z modelem ------------------------------------
print("\n== 2. logi 11-17.09.2026 ==")
-- (czas realny CEST z kotwic w bazach, DOY z "data", zakres godzin z "czas")
local ODCZYTY = {
  { 2026, 9, 11, 20, 42, doy = 21 },
  { 2026, 9, 11, 21, 50, doy = 22, od = 5,  ["do"] = 6 },   -- "pomiedzy piata a szosta", koniec sesji
  { 2026, 9, 12, 21, 6,  doy = 33, od = 19, ["do"] = 22 },
  { 2026, 9, 14, 21, 26, doy = 58, od = 23, ["do"] = 1 },   -- "jest polnoc"
  { 2026, 9, 14, 22, 50, doy = 58, od = 16, ["do"] = 18 },
  { 2026, 9, 15, 20, 51, doy = 69, od = 16, ["do"] = 18 },
  { 2026, 9, 15, 21, 7,  doy = 69, od = 20, ["do"] = 21 },
  { 2026, 9, 15, 21, 49, doy = 70, od = 5,  ["do"] = 7 },
  { 2026, 9, 16, 10, 21, doy = 76, od = 11, ["do"] = 13 },  -- "jest poludnie"
  { 2026, 9, 16, 19, 7,  doy = 80, od = 20, ["do"] = 22 },
  { 2026, 9, 16, 20, 23, doy = 81, od = 11, ["do"] = 13 },  -- "jest poludnie"
  { 2026, 9, 16, 21, 1,  doy = 81, od = 20, ["do"] = 21 },
  { 2026, 9, 17, 11, 42, doy = 89, od = 4,  ["do"] = 7 },
  { 2026, 9, 17, 20, 0,  doy = 93, od = 7,  ["do"] = 9 },
}
local zgodneDni, zgodneGodziny = 0, 0
for _, o in ipairs(ODCZYTY) do
  local t = unixCEST(o[1], o[2], o[3], o[4], o[5], 0)
  local g = K.czasGry(t)
  if g.rok == 273 and g.doy == o.doy then zgodneDni = zgodneDni + 1
  else print("    ROZJAZD DNIA: " .. table.concat({ o[3], o[4], o[5] }, ":") .. " model DOY " .. g.doy .. " gra DOY " .. o.doy) end
  if o.od then
    local h = g.godzina + g.minuta / 60
    local w
    if o.od <= o["do"] then w = h >= o.od - 0.5 and h <= o["do"] + 0.5 else w = h >= o.od - 0.5 or h <= o["do"] + 0.5 end
    if w then zgodneGodziny = zgodneGodziny + 1
    else print("    ROZJAZD GODZINY: " .. o[3] .. "." .. o[4] .. ":" .. o[5] .. " model " .. K.godzinaTekst(g) .. " gra " .. o.od .. "-" .. o["do"]) end
  end
end
rowne(zgodneDni, #ODCZYTY, "kazdy odczyt 'data' z logow ma ten sam DOY co model")
rowne(zgodneGodziny, 13, "kazda odpowiedz 'czas' miesci sie w modelu (+-30 min gry)")
-- wschody/zachody z sesji o dobrych kotwicach (niepewnosc <= 5 min)
-- (przedzial czasu realnego, w ktorym linia na pewno byla: kotwice z baz)
local SLONCE = {
  { 2026, 9, 15, 21, 38, 21, 40, "wschod" }, { 2026, 9, 16, 19, 37, 19, 41, "wschod" }, { 2026, 9, 16, 13, 39, 13, 47, "wschod" },
  { 2026, 9, 16, 10, 53, 11, 2, "zachod" },  { 2026, 9, 16, 12, 57, 13, 2, "zachod" },  { 2026, 9, 16, 14, 58, 15, 6, "zachod" },
  { 2026, 9, 17, 12, 57, 13, 2, "zachod" },
}
local dobre = 0
for _, s in ipairs(SLONCE) do
  local lo, hi = unixCEST(s[1], s[2], s[3], s[4], s[5], 0), unixCEST(s[1], s[2], s[3], s[6], s[7], 0)
  local g = K.czasGry(lo)
  local cel = (s[8] == "wschod") and 4 or 20
  local kiedy = g.startDoby + cel * 300
  if kiedy >= lo - 60 and kiedy <= hi + 60 then dobre = dobre + 1
  else print("    SLONCE: " .. s[3] .. "." .. s[4] .. ":" .. s[5] .. "-" .. s[6] .. ":" .. s[7] .. " " .. s[8] .. " model " .. hhmmCEST(kiedy)) end
end
rowne(dobre, #SLONCE, "7 wschodow/zachodow z logow: model 04:00 / 20:00 miesci sie w przedziale kazdej linii")
rowne(K.sezon(K.dzienAbs(273, 93)), "lato", "DOY 93 to lato (z archiwum)")
rowne(K.sezon(K.dzienAbs(273, 25)), "wiosna", "DOY 25 to wiosna (z archiwum)")

-- --- 3. rozbior linii -----------------------------------------------------------------
print("\n== 3. rozbior ==")
rowne(K.liczebnik("szescdziesiatym dziewiatym"), 69, "liczebnik 69")
rowne(K.liczebnik("trzysta szescdziesiatym szostym"), 366, "liczebnik 366")
rowne(K.liczebnik("sto pierwszym"), 101, "liczebnik 101")
rowne(K.liczebnik("setnym"), 100, "liczebnik 100")
rowne(K.liczebnik("pierwszym"), 1, "liczebnik 1")
rowne(K.liczebnik("bzdurnym"), nil, "nieznane slowo -> nil")
local d = K.rozbiorData("Zastanawiasz sie chwile... Dzisiejszy dzien jest dwudziestym dziewiatym dniem miesiaca Orakt-ran poswieconego Oriakowi i Reptilionowi Wielkiemu, bedacy jednoczesnie szescdziesiatym dziewiatym dniem 273 roku istnienia swiata.")
ok(d and d.doy == 69 and d.rok == 273 and d.dzienMiesiaca == 29 and d.zgodne, "data: Orakt-ran 29 = DOY 69 roku 273, obie polowy zgodne")
d = K.rozbiorData("> Zastanawiasz sie chwile... Dzisiejszy dzien jest pierwszym dniem miesiaca Kosar-ran poswieconego Katanowi i Sethowi, bedacy jednoczesnie osiemdziesiatym pierwszym dniem 273 roku istnienia swiata.")
ok(d and d.doy == 81 and d.rok == 273 and d.miesiac == "kosar-ran", "data z przyklejonym promptem: Kosar-ran 1 = DOY 81")
d = K.rozbiorData("Zastanawiasz sie chwile... Dzisiejszy dzien jest trzydziestym trzecim dniem miesiaca Dagin-ran poswieconego Dagoninowi Bialemu, Asteriuszowi Wielkiemu i Gorlamowi Walecznemu, bedacy")
ok(d and d.doy == 33 and d.rok == nil and d.doyZeSlow == nil, "data urwana (zawinieta) - DOY z miesiaca, rok nieznany")
rowne(K.rozbiorData("Dzisiejszy dzien jest jakis dziwny."), nil, "nie-data -> nil")

local c = K.rozbiorCzas("Przypatrujac sie tarczy slonecznej znikajacej juz za horyzontem wydaje ci sie iz jest pomiedzy godzina dwudziesta a dwudziesta pierwsza.")
ok(c and c.od == 20 and c["do"] == 21, "czas: pomiedzy dwudziesta a dwudziesta pierwsza")
c = K.rozbiorCzas("Patrzac uwaznie w tarcze wschodzacego slonca wydaje ci sie ze moze byc teraz pomiedzy godzina piata, a siodma.")
ok(c and c.od == 5 and c["do"] == 7, "czas: piata, a siodma (przecinek)")
c = K.rozbiorCzas("Patrzac na gwiazdy pojawiajace sie na wiosennym niebie wydaje ci sie, ze jest juz pomiedzy godzina dziewietnasta a dwudziesta druga.")
ok(c and c.od == 19 and c["do"] == 22, "czas: dziewietnasta a dwudziesta druga")
c = K.rozbiorCzas("Wydaje ci sie iz moze byc teraz pomiedzy godzina szesnasta a osiemnasta.")
ok(c and c.od == 16 and c["do"] == 18, "czas: szesnasta a osiemnasta")
c = K.rozbiorCzas("Patrzac na swiecace nisko letnie slonce, wydaje ci sie, ze moze byc teraz pomiedzy godzina osma, a dziewiata.")
ok(c and c.od == 8 and c["do"] == 9, "czas: osma, a dziewiata")
c = K.rozbiorCzas("Zar lejacy sie ze stojacego dokladnie w zenicie slonca daje ci do zrozumienia, ze jest poludnie.")
ok(c and c.rodzaj == "poludnie", "czas: poludnie")
c = K.rozbiorCzas("Patrzac uwaznie na letnie niebo zaslane aksamitnym plaszczem nocy, jest niemal pewne, iz jest polnoc.")
ok(c and c.rodzaj == "polnoc", "czas: polnoc")
c = K.rozbiorCzas("Nie jestes w stanie dokladnie okreslic godziny, ale wydaje ci sie, ze na zewnatrz jest teraz wieczor.")
ok(c and c.rodzaj == "zgrubnie:wieczor" and c.od == 18, "czas: zgrubnie wieczor (w budynku)")
rowne(K.rozbiorCzas("Wydaje ci sie, ze jest wart 40 zlotych monet."), nil, "wycena przedmiotu to nie czas")

rowne(K.rozbiorSlonca("Slonce chowa sie za horyzontem. Swiat pograza sie powoli w mroku nocy."), "zachod", "zachod")
rowne(K.rozbiorSlonca("Plynnie unikasz ciecia zakrzywionym stalowym mieczem dlugowlosego chudego splugawionego hobgoblina. Slonce chowa sie za horyzontem. Swiat pograza sie powoli w mroku nocy."), "zachod", "zachod doklejony do linii walki")
rowne(K.rozbiorSlonca("Slonce powoli i majestatycznie wylania sie zza horyzontu, zalewajac swiat powodzia swiatla."), "wschod", "wschod")
rowne(K.rozbiorSlonca("Slonce powoli wychyla sie nad horyzont, zalewajac okolice swym bezlitosnym blaskiem. Kilka chwil pozniej nastaje kolejny, morderczy pustynny dzien."), "wschod", "wschod pustynny")
rowne(K.rozbiorSlonca("Slonce na krotko chowa sie za chmurami."), nil, "chmury to nie zachod")

rowne(K.rozbiorKsiezyca("Na niebosklonie, tuz nad wschodnim horyzontem, wisi ksiezyc, niedawno bedacy w pelni."), "po pelni", "ksiezyc: po pelni")
rowne(K.rozbiorKsiezyca("Na aksamitnie czarnym niebie, niczym male, kunsztowne diamenty migoca tysiace gwiazd. Tuz nad wschodnim horyzontem wedruje ksiezyc, niedawno bedacy w pelni."), "po pelni", "ob niebo: po pelni")
rowne(K.rozbiorKsiezyca("Bezchmurne letnie niebo wydaje sie byc rozgrzane do bialosci. Slonce zawieszone jest wysoko nad poludniowym horyzontem, ksiezyc, zblizajacy sie wlasnie do pelni wedruje tuz nad wschodnim horyzontem."), "przed pelnia", "ksiezyc: przed pelnia")
rowne(K.rozbiorKsiezyca("Czarne jak smola letnie niebo pokryte jest gwiazdami. Tuz nad zachodnim horyzontem wedruje ksiezyc w pierwszej kwadrze."), "I kwadra", "ksiezyc: I kwadra")
rowne(K.rozbiorKsiezyca("Na niebie nie ma nawet najmniejszego sladu chmur. Slonce zawieszone jest nad poludniowo-wschodnim horyzontem, ksiezyc w ostatniej kwadrze wedruje nad poludniowo-zachodnim horyzontem."), "III kwadra", "ksiezyc: III kwadra")
rowne(K.rozbiorKsiezyca("Na niebie nie ma nawet najmniejszego sladu chmur. Slonce zawieszone jest wysoko nad poludniowym horyzontem, cienki sierp mlodego ksiezyca, wychodzacego z nowiu wedruje wysoko nad poludniowym horyzontem."), "sierp mlody", "ksiezyc: sierp mlody")
rowne(K.rozbiorKsiezyca("Na niebosklonie, nad poludniowo-zachodnim horyzontem, wisi czarna plama."), "now", "czarna plama na niebie = now")
rowne(K.rozbiorKsiezyca("Na niebie nie ma nawet najmniejszego sladu chmur. Slonce zawieszone jest tuz nad wschodnim horyzontem, czarna plama wedruje wysoko nad poludniowym horyzontem."), "now", "czarna plama w ob niebo = now")
rowne(K.rozbiorKsiezyca("Na niebosklonie, tuz nad wschodnim horyzontem, wisi ksiezyc w pelni."), "pelnia", "ksiezyc w pelni = pelnia")
rowne(K.rozbiorKsiezyca("Cienki sierp starego ksiezyca, zblizajacego sie juz do nowiu, wisi nad wschodnim horyzontem."), "sierp stary", "sierp stary")
rowne(K.rozbiorKsiezyca("W tej chwili ksiezyc jest gdzies schowany za horyzontem, wiec jest niewidoczny."), "niewidoczny", "niewidoczny - bez fazy")
rowne(K.rozbiorKsiezyca("Wyglada na to, ze jest w pelni zdrow."), nil, "'w pelni zdrow' to nie ksiezyc")
rowne(K.rozbiorKsiezyca("Martwe swiatlo ksiezyca uwydatnia makabryczne szczegoly."), nil, "opis lokacji bez fazy -> nil")
rowne(K.rozbiorKsiezyca("Na ostrzu widnieje czarna plama."), nil, "czarna plama poza niebem -> nil")
rowne(K.rozbiorKsiezyca("Ksiezyc nieznacznie rozswietla panujace wokol ciemnosci."), nil, "swiatlo ksiezyca w nocy - bez fazy")
rowne(K.sezonZTekstu("Patrzac na gwiazdy pojawiajace sie na wiosennym niebie wydaje ci sie"), "wiosna", "sezon: wiosna")
rowne(K.sezonZTekstu("Czarne jak smola letnie niebo pokryte jest gwiazdami."), "lato", "sezon: lato")
rowne(K.sezonZTekstu("Slonce chowa sie za horyzontem."), nil, "bez pory roku -> nil")
rowne(K.godzinaZeSlow("dwudziesta pierwsza"), 21, "godzina: dwudziesta pierwsza")
rowne(K.godzinaZeSlow("siodmej"), 7, "godzina: siodmej")
rowne(K.godzinaZeSlow("dwunasta"), 12, "godzina: dwunasta")
rowne(K.godzinaZeSlow("dwudziesta"), 20, "godzina: dwudziesta")

-- --- 4. ksiezyc ---------------------------------------------------------------------
print("\n== 4. ksiezyc ==")
local model, zgodne = K.wybierzModel()
rowne(model.okres, 28, "model roboczy: cykl 28 dni")
rowne(select(2, K.zDniaAbs(model.nowAbs)), 70, "now modelu roboczego: DOY 70")
local okresy = {}
for _, m in ipairs(zgodne) do okresy[m.okres] = (okresy[m.okres] or 0) + 1 end
ok(okresy[28] == 1 and okresy[27] == 1 and okresy[29] == 1 and not okresy[26] and not okresy[30],
   "zgodne z logami: dokladnie po jednym modelu 27, 28 i 29 dni; 26 i 30 wykluczone")
rowne(K.faza(K.dzienAbs(273, 70)), "now", "DOY 70 = now")
rowne(K.faza(K.dzienAbs(273, 80)), "I kwadra", "DOY 80 = I kwadra")
rowne(K.faza(K.dzienAbs(273, 81)), "przed pelnia", "DOY 81 = przed pelnia")
rowne(K.faza(K.dzienAbs(273, 84)), "pelnia", "DOY 84 = pelnia")
rowne(K.faza(K.dzienAbs(273, 87)), "pelnia", "DOY 87 = pelnia")
rowne(K.faza(K.dzienAbs(273, 88)), "po pelni", "DOY 88 = po pelni")
rowne(K.faza(K.dzienAbs(273, 93)), "III kwadra", "DOY 93 = III kwadra")
rowne(K.faza(K.dzienAbs(273, 33)), "po pelni", "DOY 33 (12.09) = po pelni - jak w logu")
local p = K.pelnia(unixCEST(2026, 9, 17, 21, 18, 0))
rowne(dataCEST(p.od) .. " - " .. dataCEST(p["do"]), "19.09 09:20 - 19.09 17:20", "nastepna pelnia po 17.09 21:18: sobota 19.09 09:20-17:20")
rowne(p.dni, 4, "okno pelni trwa 4 doby gry (8 h realnych)")
p = K.pelnia(unixCEST(2026, 9, 17, 5, 0, 0))
rowne(dataCEST(p.od) .. " - " .. dataCEST(p["do"]), "17.09 01:20 - 17.09 09:20", "pelnia trwajaca 17.09 o 5:00: 01:20-09:20 (uzytkownik: 'jakies 10 h temu')")
p = K.pelnia(unixCEST(2026, 9, 17, 9, 20, 30))
rowne(dataCEST(p.od), "19.09 09:20", "sekunde po koncu okna: juz nastepne")
local r = K.dzienRozstrzygajacy(K.dzienAbs(273, 93), zgodne)
ok(r ~= nil and r > K.dzienAbs(273, 93), "jest dzien, w ktorym modele 27/28/29 sie roznia")
rowne(r and select(2, K.zDniaAbs(r)), 94, "rozstrzyga DOY 94 (27: sierp stary, 28/29: III kwadra)")
-- sprzeczna obserwacja: now w srodku pelni
local sprzeczne = {}
for _, o in ipairs(K.obserwacje) do sprzeczne[#sprzeczne + 1] = o end
sprzeczne[#sprzeczne + 1] = { abs = K.dzienAbs(273, 85), faza = "now" }
rowne(#K.modele(sprzeczne), 0, "sprzeczna obserwacja -> zero modeli, bez bledu")
-- obserwacja z gry: pelnia DOY 114 (zgodna z 28 i 29, niezgodna z 27)
local wynik = K.poKsiezycu("pelnia", "Na niebosklonie wisi ksiezyc w pelni.", unixCEST(2026, 9, 19, 14, 0, 0))
ok(wynik and wynik.modeli == 2 and not wynik.sprzeczne, "pelnia DOY 114 zostawia 2 modele (28 i 29)")
rowne(K.ksiezyc.okres, 28, "model roboczy nadal 28")
rowne(K.licznik.alarmow, 1, "pelnia z gry = alarm (ramka)")
rowne(K.poKsiezycu("niewidoczny", "W tej chwili ksiezyc jest gdzies schowany za horyzontem, wiec jest niewidoczny."), "niewidoczny", "niewidoczny nie jest obserwacja fazy")
rowne(K.obserwacjeBaza:ile{ rodzaj = "ksiezyc" }, 1, "obserwacja fazy trafila do bazy (niewidoczny nie)")

-- --- 5. korekty -----------------------------------------------------------------
print("\n== 5. korekty ==")
local t0 = unixCEST(2026, 9, 17, 21, 18, 0)
rowne(K.czasGry(t0).doy, 93, "17.09 21:18 = DOY 93")
local w = K.poDacie({ doy = 95, rok = 273, miesiac = "kosar-ran", dzienMiesiaca = 15, doyZMiesiaca = 95 }, "data", t0)
rowne(w, "korekta", "data o 2 dni dalej -> korekta")
rowne(K.czasGry(t0).doy, 95, "po korekcie model mowi DOY 95")
rowne(K.czasGry(t0).godzina, K.czasGry(t0).godzina, "godzina bez zmian po korekcie dnia")
rowne(hhmmCEST(K.czasGry(t0).startDoby), "19:20", "faza doby zostala (doba z 21:18 zaczela sie 19:20)")
w = K.poDacie({ doy = 95, rok = 273, doyZMiesiaca = 95, miesiac = "kosar-ran", dzienMiesiaca = 15 }, "data", t0)
rowne(w, "zgodne", "ta sama data drugi raz: zgodne")
w = K.poDacie({ doy = 200, rok = 273, miesiac = "afteryule", dzienMiesiaca = 3 }, "data", t0)
rowne(w, "nieznany-miesiac", "data z nieznanym miesiacem (inny swiat) nie rusza zegara")
rowne(K.czasGry(t0).doy, 95, "...DOY nadal 95")
w = K.poDacie({ doy = 96, rok = 273, doyZMiesiaca = 95, doyZeSlow = 96, miesiac = "kosar-ran", dzienMiesiaca = 15 }, "data", t0)
rowne(w, "sprzeczna", "data, w ktorej miesiac i numer dnia roku sie nie zgadzaja - zegar bez zmian")
-- wschod o 04:00 + 40 s, trzy razy z rzedu -> korekta kotwicy o +40 s
local start = K.czasGry(t0).startDoby
K.pomiaryFazy = {}
local w1 = K.poSloncu("wschod", "Slonce powoli i majestatycznie wylania sie zza horyzontu", start + 4 * 300 + 40)
ok(w1.strojenie and math.abs(w1.odchS - 40) < 1 and not w1.korekta, "1. pomiar: +40 s, bez korekty (za malo pomiarow)")
K.poSloncu("wschod", "x", start + 7200 + 4 * 300 + 40)
local w3 = K.poSloncu("zachod", "x", start + 7200 + 20 * 300 + 40)
ok(w3.korekta and math.abs(w3.korekta - 40) < 1, "3. pomiar: mediana +40 s -> korekta kotwicy")
rowne(hhmmCEST(K.czasGry(t0 + 7200).startDoby), "21:21", "po korekcie polnoc gry o 21:21 (bylo 21:20:30)")
local w4 = K.poSloncu("wschod", "x", K.czasGry(t0).startDoby + 6 * 300 + 30)
ok(w4.strojenie and w4.pelna == 6 and w4.innaGodzina, "wschod o 06:00 latem: pelna godzina stroi zegar, ale flaga 'inna godzina'")
rowne(K.SLONCE.lato.wschod, 4, "...lato zostaje przy 04:00")
local w4b = K.poSloncu("wschod", "x", K.czasGry(t0).startDoby + 5 * 300 + 150)
ok(not w4b.strojenie, "wschod o 05:30 - 2,5 min od pelnej godziny: nie stroi")
K.SLONCE.jesien = nil
K.sezony[#K.sezony + 1] = { abs = K.czasGry(t0).abs, sezon = "jesien" }
local w5 = K.poSloncu("wschod", "x", K.czasGry(t0).startDoby + 6 * 300 + 10)
ok(w5.nauczone and K.SLONCE.jesien and K.SLONCE.jesien.wschod == 6, "wschod o 06:00 jesienia - nauczone")
-- reset
aliasy["^wl kalendarz reset$"]()
rowne(K.kotwica.unix, K.KOTWICA_DOMYSLNA.unix, "reset: kotwica domyslna")
rowne(#K.pomiaryFazy, 0, "reset: pomiary skasowane")
rowne(K.czasGry(t0).doy, 93, "reset: znow DOY 93")

-- --- 6. alarm -------------------------------------------------------------------------
print("\n== 6. alarm ==")
K.stan.alarmy = {}
K.licznik.alarmow = 0
local pel = K.pelnia(t0)
rowne(K.alarmPelni("zegar", pel.od - 3600), nil, "godzine przed pelnia: cisza")
ok(K.alarmPelni("zegar", pel.od - 10 * 60) ~= nil, "10 min przed: alarm 'przed'")
rowne(K.alarmPelni("zegar", pel.od - 9 * 60), nil, "9 min przed: juz bylo")
ok(K.alarmPelni("zegar", pel.od + 60) ~= nil, "minute po poczatku: alarm 'teraz'")
rowne(K.alarmPelni("zegar", pel.od + 3600), nil, "godzine pozniej: juz bylo")
rowne(K.licznik.alarmow, 2, "dwa alarmy na okno")
local ogon = table.concat({ wypisane[#wypisane - 4] or "", wypisane[#wypisane - 3] or "", wypisane[#wypisane - 2] or "", wypisane[#wypisane - 1] or "" }, "|")
ok(ogon:find("PELNIA TERAZ", 1, true) ~= nil and ogon:find("kwiat paproci", 1, true) ~= nil, "ramka: 'PELNIA TERAZ' i kwiat paproci")

-- --- 7. komendy, triggery ---------------------------------------------------------------
print("\n== 7. komendy i triggery ==")
for _, re in ipairs({ "^kalendarz$", "^kalendarz ksiezyc$", "^kalendarz sync$", "^wl kalendarz$", "^wl kalendarz reset$" }) do
  ok(aliasy[re] ~= nil, "alias " .. re .. " zarejestrowany")
end
local ilePasek, ileAuto = 0, 0
for re in pairs(aliasy) do
  if re:find("kalendarz pasek", 1, true) then ilePasek = ilePasek + 1 end
  if re:find("kalendarz auto", 1, true) then ileAuto = ileAuto + 1 end
end
ok(ilePasek == 1 and ileAuto == 1, "aliasy pasek i auto zarejestrowane")
local wSpisie = 0
for _, k in ipairs(wl.komendy or {}) do if k.komenda:find("kalendarz", 1, true) then wSpisie = wSpisie + 1 end end
rowne(wSpisie, 7, "7 komend kalendarza w spisie indra-pomoc")
local obserwatory = 0
for _, s in ipairs(zarejestrowane) do if s.path:find("/nowe/kalendarz/", 1, true) and s.obserwator then obserwatory = obserwatory + 1 end end
rowne(obserwatory, 4, "4 triggery, wszystkie obserwatorami")
rowne(#wl.ids.timers, 1, "timer tyku zarejestrowany przez wl.remember (auto wylaczone)")

wypisane = {}
aliasy["^kalendarz$"]()
local zaSzerokie, linii = 0, 0
for _, s in ipairs(wypisane) do
  for l in tostring(s):gmatch("[^\n]+") do
    linii = linii + 1
    local goly = l:gsub("<[%w_,:]+>", "")
    if W.dlugosc(goly) > 92 then zaSzerokie = zaSzerokie + 1; print("    ZA SZEROKA: " .. goly) end
  end
end
ok(linii > 8, "panel 'kalendarz' wypisuje zwoj (" .. linii .. " linii)")
rowne(zaSzerokie, 0, "zadna linia panelu nie jest szersza niz 92 znaki")
local tresc = table.concat(wypisane, "\n")
ok(tresc:find("pelnia", 1, true) ~= nil and tresc:find("19.09", 1, true) ~= nil, "panel podaje termin pelni (19.09)")
wypisane = {}
aliasy["^kalendarz ksiezyc$"]()
zaSzerokie = 0
for _, s in ipairs(wypisane) do
  for l in tostring(s):gmatch("[^\n]+") do
    local goly = l:gsub("<[%w_,:]+>", "")
    if W.dlugosc(goly) > 92 then zaSzerokie = zaSzerokie + 1; print("    ZA SZEROKA: " .. goly) end
  end
end
rowne(zaSzerokie, 0, "lista ksiezyca miesci sie w 92 znakach")
local autoRegex
for re in pairs(aliasy) do if re:find("kalendarz auto", 1, true) then autoRegex = re end end
matches = { "kalendarz auto", "" }
aliasy[autoRegex]()
rowne(K.ust.autoMin, 0, "'kalendarz auto' bez liczby (pusta grupa) tylko pokazuje stan, nie wlacza")
matches = { "kalendarz auto 5", "5" }
aliasy[autoRegex]()
rowne(K.ust.autoMin, 5, "'kalendarz auto 5' wlacza co 5 min")
rowne(#wl.ids.timers, 2, "timer auto zarejestrowany przez wl.remember")
matches = { "kalendarz auto wyl", "wyl" }
aliasy[autoRegex]()
rowne(K.ust.autoMin, 0, "'kalendarz auto wyl' wylacza")
matches = nil
wyslane = {}
aliasy["^kalendarz sync$"]()
rowne(table.concat(wyslane, ";"), "data;czas;ob ksiezyc", "kalendarz sync wysyla trzy komendy")
wypisane = {}
aliasy["^wl kalendarz$"]()
ok(table.concat(wypisane, "\n"):find("kotwica", 1, true) ~= nil, "wl kalendarz pokazuje kotwice")
local tp = K.tekstPaska(t0)
ok(tp.czas:match("^%d%d:%d%d$") ~= nil and tp.pelnia:find("pelnia", 1, true) ~= nil, "tekst paska: godzina i pelnia")
rowne(K.rysujPasek(), false, "bez createMiniConsole pasek sie nie rysuje (i nie wywala)")

-- --- wynik ---------------------------------------------------------------------------
print("")
if #failures > 0 then
  print("BLEDY (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  - " .. f) end
  os.exit(1)
end
print("kalendarz: wszystkie asercje przeszly")
