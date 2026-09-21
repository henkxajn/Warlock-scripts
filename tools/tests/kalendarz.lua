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
--   4. ksiezyc: z logow wrzesniowych i zapiskow ze stycznia 2026 (dwie
--      pelnie DOY 199 i 224 roku 265) wynika JEDEN model: cykl 28 dni,
--      now w DOY 70 + k*28 kazdego roku (faza z dnia roku); wrzesniowe
--      obserwacje same zostawialyby 27/28/29 - styczen je rozstrzyga;
--      pelnia 17.09 01:20-09:20 i nastepna 19.09 09:20-17:20; sprzeczna
--      obserwacja daje zero modeli, a nie blad;
--   5. korekty: "data" o inny dzien przesuwa zegar o NAJMNIEJ, ile trzeba
--      (do krawedzi podanego dnia - scenariusz z 19.09.2026, gdy cale doby
--      dawaly kaskade -1/+2); wschod
--      slonca 40 s po modelu trzy razy z rzedu dostraja kotwice; wschod
--      daleko od pelnej godziny NIE stroi sam, ale dwa zgodne (restart
--      serwera) przestawiaja zegar; "kalendarz ustaw HH:MM"; reset;
--   6. alarm pelni: raz "przed", raz "teraz" na okno; "gra mowi pelnia"
--      tez raz na dzien;
--   7. komendy i triggery: 7 komend w spisie, 4 triggery-obserwatory,
--      panel i lista nie przekraczaja 92 znakow w linii, timer tyku
--      zarejestrowany przez wl.remember;
--   8. kwiat paproci (log 19.09.2026): polozenie ksiezyca z "ob ksiezyc",
--      okna szukania = noce pelni od zachodu slonca do zachodu ksiezyca
--      (szacunek 02:15, uczony z kwiatow i "schowany za horyzontem"),
--      podpowiedz raz na okno, ramka mowi "SZUKAJ PAPROTKI".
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
rowne(K.sezon(K.dzienAbs(273, 210)), "jesien", "DOY 210 to jesien (z zapiskow stycznia, rok 265 - po dniu roku)")
rowne(K.sezon(K.dzienAbs(274, 60)), "lato", "DOY 60 przyszlego roku: lato (pory wracaja co rok)")
-- styczen 2026: doba 2 h takze wtedy (24.01 19:38 DOY 200 0-3h -> 23:35 DOY 202 polnoc: 237 min = 2 doby)
rowne(K.SLONCE.jesien.wschod .. "-" .. K.SLONCE.jesien.zachod, "7-17", "jesien: wschod 7, zachod 17 (przypuszczenie z zapiskow)")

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
rowne(model.nowDoy % 28, 70 % 28, "now modelu roboczego: DOY 70 (mod 28 = 14)")
rowne(#zgodne, 1, "styczen + wrzesien zostawiaja DOKLADNIE jeden model")
-- same wrzesniowe obserwacje: 27, 28 i 29 - to styczen rozstrzyga
local wrzesien = {}
for _, o in ipairs(K.obserwacje) do if select(1, K.zDniaAbs(o.abs)) == 273 then wrzesien[#wrzesien + 1] = o end end
local okresy = {}
for _, m in ipairs(K.modele(wrzesien)) do okresy[m.okres] = (okresy[m.okres] or 0) + 1 end
ok(okresy[28] == 1 and okresy[27] == 1 and okresy[29] == 1 and not okresy[26] and not okresy[30],
   "same logi wrzesniowe: po jednym modelu 27, 28 i 29; 26 i 30 wykluczone")
-- styczen 2026 (rok 265) w modelu: dwie pelnie, granice faz
rowne(K.faza(K.dzienAbs(265, 199)), "pelnia", "24.01: DOY 199 = pelnia (ostatni dzien okna 196-199)")
rowne(K.faza(K.dzienAbs(265, 200)), "po pelni", "24.01 19:38: DOY 200 = juz po pelni (faza zmienia sie o polnocy)")
rowne(K.faza(K.dzienAbs(265, 208)), "sierp stary", "25.01: DOY 208 = sierp stary")
rowne(K.faza(K.dzienAbs(265, 219)), "I kwadra", "26.01: DOY 219 = I kwadra")
rowne(K.faza(K.dzienAbs(265, 224)), "pelnia", "26.01 19:38: DOY 224 = pelnia (pierwszy dzien okna 224-227)")
rowne(K.faza(K.dzienAbs(265, 182)), "now", "styczen: now DOY 182 = 70 + 4*28")
rowne(K.faza(K.dzienAbs(274, 70)), "now", "przyszly rok: now znow w DOY 70 (faza z dnia roku)")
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
rowne(K.dzienRozstrzygajacy(K.dzienAbs(273, 93), zgodne), nil, "jeden model - nie ma czego rozstrzygac")
local r = K.dzienRozstrzygajacy(K.dzienAbs(273, 93), K.modele(wrzesien))
rowne(r and select(2, K.zDniaAbs(r)), 94, "bez stycznia rozstrzygalby DOY 94 (27: sierp stary, 28/29: III kwadra)")
-- sprzeczna obserwacja: now w srodku pelni
local sprzeczne = {}
for _, o in ipairs(K.obserwacje) do sprzeczne[#sprzeczne + 1] = o end
sprzeczne[#sprzeczne + 1] = { abs = K.dzienAbs(273, 85), faza = "now" }
rowne(#K.modele(sprzeczne), 0, "sprzeczna obserwacja -> zero modeli, bez bledu")
-- obserwacja z gry: pelnia DOY 114 (zgodna z 28 i 29, niezgodna z 27)
K.licznik.alarmow = 0; K.stan.alarmy = {}   -- alarm "TERAZ" mogl juz pasc przy ladowaniu, gdy test biegnie w realna pelnie
local wynik = K.poKsiezycu("pelnia", "Na niebosklonie wisi ksiezyc w pelni.", unixCEST(2026, 9, 19, 14, 0, 0))
ok(wynik and wynik.modeli == 1 and not wynik.sprzeczne and wynik.przewidywana == "pelnia", "pelnia DOY 114 zgodna z modelem")
rowne(K.ksiezyc.okres, 28, "model roboczy nadal 28")
rowne(K.licznik.alarmow, 1, "pelnia z gry = alarm (ramka)")
rowne(K.poKsiezycu("niewidoczny", "W tej chwili ksiezyc jest gdzies schowany za horyzontem, wiec jest niewidoczny."), "niewidoczny", "niewidoczny nie jest obserwacja fazy")
rowne(K.obserwacjeBaza:ile{ rodzaj = "ksiezyc" }, 1, "obserwacja fazy trafila do bazy (niewidoczny nie)")

-- --- 5. korekty -----------------------------------------------------------------
print("\n== 5. korekty ==")
local t0 = unixCEST(2026, 9, 17, 21, 18, 0)
rowne(K.czasGry(t0).doy, 93, "17.09 21:18 = DOY 93")
-- Scenariusz z 19.09.2026: model o 5 min (gry) za polnoca, gra jeszcze ma
-- stary dzien -> cofniecie o 6 min do konca dnia, NIE o dobe.
local polnoc93 = K.czasGry(t0).startDoby + 7200          -- poczatek DOY 94 wg modelu
local tA = polnoc93 + 5 * 5                              -- 00:05 gry DOY 94
rowne(K.czasGry(tA).doy, 94, "chwila A: model mowi DOY 94 00:05")
local w, przes = K.poDacie({ doy = 93, rok = 273, miesiac = "kosar-ran", dzienMiesiaca = 13, doyZMiesiaca = 93 }, "data", tA)
rowne(w, "korekta", "gra mowi jeszcze DOY 93 -> korekta")
rowne(K.czasGry(tA).doy, 93, "...model cofniety do DOY 93")
rowne(K.godzinaTekst(K.czasGry(tA)), "23:59", "...na jego ostatnia minute (23:59), nie o cala dobe")
ok(przes and przes < 0 and -przes <= 26, "...przesuniecie to -26 s realnych (5 min gry + 1 s), bylo: " .. tostring(przes))
-- 30 s realnych pozniej gra WCIAZ ma stary dzien (model juz 00:06 nowego)
-- -> znow do konca dnia 93; kazdy taki odczyt zaweza kotwice
local tB = tA + 30
rowne(K.czasGry(tB).doy, 94, "chwila B (30 s realnych pozniej): model juz DOY 94")
w, przes = K.poDacie({ doy = 93, rok = 273, miesiac = "kosar-ran", dzienMiesiaca = 13, doyZMiesiaca = 93 }, "data", tB)
rowne(w, "korekta", "gra nadal mowi DOY 93 -> korekta")
rowne(K.godzinaTekst(K.czasGry(tB)), "23:59", "...model znow na 23:59 dnia 93")
ok(przes and przes < 0 and -przes <= 31, "...cofniecie nie wieksze niz odstep miedzy odczytami (bylo " .. tostring(przes) .. " s)")
-- kolejne 30 s: gra ma nowy dzien, model tez (przeskoczyl 1 s po B) -> zgodne
local tC = tB + 30
w = K.poDacie({ doy = 94, rok = 273, miesiac = "kosar-ran", dzienMiesiaca = 14, doyZMiesiaca = 94 }, "data", tC)
rowne(w, "zgodne", "chwila C: gra i model maja DOY 94 - zgodne, kotwica dokladna do 30 s")
-- gra o dzien DO PRZODU wzgledem modelu (model za wolny): do POCZATKU nowego dnia
local tD = K.czasGry(tC).startDoby + 7200 - 10 * 5     -- 23:50 gry DOY 94 wg modelu
w, przes = K.poDacie({ doy = 95, rok = 273, miesiac = "kosar-ran", dzienMiesiaca = 15, doyZMiesiaca = 95 }, "data", tD)
rowne(w, "korekta", "gra juz DOY 95, model 23:50 dnia 94 -> korekta")
rowne(K.godzinaTekst(K.czasGry(tD)), "00:00", "...model na poczatku DOY 95 (00:00)")
ok(przes and przes > 0 and przes <= 51, "...przesuniecie w przod o 10 min gry = 50 s realnych (bylo " .. tostring(przes) .. ")")
rowne(#K.pomiaryFazy, 0, "...stare pomiary fazy skasowane (dotyczyly starej kotwicy)")
local tB = tD
-- duzy skok (serwer stal): gra o 2 dni dalej -> do POCZATKU tego dnia
w = K.poDacie({ doy = 96, rok = 273, miesiac = "kosar-ran", dzienMiesiaca = 16, doyZMiesiaca = 96 }, "data", tB)
rowne(w, "korekta", "data o 2 dni dalej -> korekta")
rowne(K.czasGry(tB).doy, 96, "po korekcie model mowi DOY 96")
rowne(K.godzinaTekst(K.czasGry(tB)), "00:00", "...od jego poczatku (najmniejsze przesuniecie w przod)")
w = K.poDacie({ doy = 96, rok = 273, doyZMiesiaca = 96, miesiac = "kosar-ran", dzienMiesiaca = 16 }, "data", tB)
rowne(w, "zgodne", "ta sama data drugi raz: zgodne")
ok(K.trwanie(26) == "0 min" and K.trwanie(5000) == "1h 23min" and K.trwanie(2 * 86400 + 3 * 3600) == "2d 3h", "K.trwanie: min / h / d")
-- dalsza czesc testu zaklada faze doby z kotwicy domyslnej (polnoc 19:20:30)
-- i DOY 95 o t0 - ustawiamy ja wprost, jak zrobilaby to seria wschodow
K.kotwica = { unix = K.KOTWICA_DOMYSLNA.unix, rok = 273, doy = K.KOTWICA_DOMYSLNA.doy + 2 }
rowne(K.czasGry(t0).doy, 95, "kotwica testowa: 17.09 21:18 = DOY 95")
rowne(hhmmCEST(K.czasGry(t0).startDoby), "19:20", "...faza doby 19:20")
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
K.duzeOdchylki = {}
local w4 = K.poSloncu("wschod", "x", K.czasGry(t0).startDoby + 6 * 300 + 30)
ok(not w4.strojenie and not w4.przestawienie and w4.cel == 4, "wschod o 06:00 latem: 2 h od znanej 04:00 - kandydat na przesuniecie, nie strojenie")
rowne(K.SLONCE.lato.wschod, 4, "...lato zostaje przy 04:00")
K.duzeOdchylki = {}
local w4b = K.poSloncu("wschod", "x", K.czasGry(t0).startDoby + 5 * 300 + 150)
ok(not w4b.strojenie and not w4b.przestawienie, "wschod o 05:30 latem: kandydat (jeden pomiar) - nic")
K.duzeOdchylki = {}
K.SLONCE.zima = nil
K.sezony[#K.sezony + 1] = { abs = K.czasGry(t0).abs, sezon = "zima" }
local w4c = K.poSloncu("wschod", "x", K.czasGry(t0).startDoby + 8 * 300 - 20)
ok(w4c.strojenie and w4c.nauczone and K.SLONCE.zima.wschod == 8, "nieznana pora (zima): wschod o 07:56 uczy 08:00 i stroi (-20 s)")
K.sezony[#K.sezony] = nil
-- restart serwera (jak w styczniu: +14 min realnych = +2,8 h gry): latem wschod
-- o 06:48 zamiast 04:00, potem zachod o 22:48 zamiast 20:00 -> zegar +14 min
K.duzeOdchylki = {}
K.sezony[#K.sezony] = nil   -- zdejmij testowa jesien, znow lato
local startPrzed = K.czasGry(t0).startDoby
local r1 = K.poSloncu("wschod", "x", startPrzed + 4 * 300 + 14 * 60)
ok(not r1.strojenie and not r1.przestawienie and math.abs(r1.odchS - 840) < 1, "1. wschod +14 min realnych (06:48): kandydat, czekamy na drugi")
local r2 = K.poSloncu("zachod", "x", startPrzed + 20 * 300 + 14 * 60 + 30)
ok(r2.przestawienie and math.abs(r2.przestawienie - 855) < 60, "2. pomiar (zachod +14,5 min) zgodny -> zegar przestawiony o ~+14 min")
rowne(K.czasGry(t0).startDoby - startPrzed >= 800 and K.czasGry(t0).startDoby - startPrzed <= 900, true, "kotwica przesunieta o 14-15 min")
-- zmiana pory roku: wschod +3 h i zachod -3 h NIE zgadzaja sie -> bez przestawienia
K.duzeOdchylki = {}
local startTeraz = K.czasGry(t0).startDoby
local s1 = K.poSloncu("wschod", "x", startTeraz + 7 * 300)
local s2 = K.poSloncu("zachod", "x", startTeraz + 17 * 300)
ok(not s1.przestawienie and not s2.przestawienie, "wschod o 07:00 i zachod o 17:00 latem (nowa pora?) - przeciwne odchylki, zegar bez zmian")
rowne(K.czasGry(t0).startDoby, startTeraz, "...kotwica nietknieta")
ok(K.stan.potwierdzenie and K.stan.potwierdzenie.co:find("przestawienie", 1, true) ~= nil, "panel: zegar potwierdzony (przestawienie)")
-- reczne: kalendarz ustaw 12:00 o t0 (model po przestawieniu mowi ~23:16)
local przes = K.ustawGodzine(12, 0, t0)
rowne(K.godzinaTekst(K.czasGry(t0)), "12:00", "kalendarz ustaw 12:00: teraz jest 12:00 gry")
ok(math.abs(przes) <= 3600, "ustaw wybiera mniejsze z dwoch przesuniec (do 1 h realnej)")
local t1 = K.czasGry(t0).startDoby + 50   -- 00:10 gry
local przes2 = K.ustawGodzine(23, 50, t1)
rowne(K.godzinaTekst(K.czasGry(t1)), "23:50", "z 00:10 na 23:50: teraz 23:50 (poprzedniego dnia gry)")
rowne(math.abs(przes2), 100, "...to przesuniecie o 100 s, nie o dobe")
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
rowne(wSpisie, 9, "9 komend kalendarza w spisie indra-pomoc (z 'kalendarz okna')")
matches = { "kalendarz ustaw 12:00", "12", "00" }
local ustawRegex
for re in pairs(aliasy) do if re:find("kalendarz ustaw", 1, true) then ustawRegex = re end end
ok(ustawRegex ~= nil, "alias kalendarz ustaw zarejestrowany")
matches = nil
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
ok(tresc:find("28 dni", 1, true) ~= nil and tresc:find("modele cyklu", 1, true) == nil, "panel: jeden cykl 28 dni, bez listy modeli")
ok(tresc:find("potwierdzony", 1, true) ~= nil, "panel mowi, kiedy zegar byl potwierdzony przez gre")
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

-- --- 8. kwiat paproci: polozenie ksiezyca i okna --------------------------------------
print("\n== 8. kwiat paproci ==")
-- linie z logu 19.09.2026
rowne(K.rozbiorPolozenia("Bezchmurne, czarne niebo upstrzone jest tysiacami gwiazd. Wysoko nad poludniowym horyzontem wedruje ksiezyc, zblizajacy sie wlasnie do pelni."),
      "wysoko nad poludniowym", "polozenie: wysoko nad poludniowym")
rowne(K.rozbiorPolozenia("Na niebosklonie, nad poludniowo-zachodnim horyzontem, wisi ksiezyc, zblizajacy sie wlasnie do pelni."),
      "nad poludniowo-zachodnim", "polozenie: nad poludniowo-zachodnim")
rowne(K.rozbiorPolozenia("Na niebosklonie, tuz nad zachodnim horyzontem, wisi okragla tarcza ksiezyca w pelni."),
      "tuz nad zachodnim", "polozenie: tuz nad zachodnim")
rowne(K.rozbiorPolozenia("W tej chwili ksiezyc jest gdzies schowany za horyzontem, wiec jest niewidoczny."),
      "za horyzontem", "polozenie: za horyzontem")
rowne(K.rozbiorPolozenia("Potezne korony drzew zaslaniaja niebosklon, promienie swiatla docieraja tutaj calkiem rozproszone."),
      nil, "korony drzew: nie ma polozenia (i nie ma slowa ksiezyc)")
rowne(K.rozbiorPolozenia("Slonce zawieszone jest tuz nad wschodnim horyzontem."), nil, "slonce nad horyzontem to nie ksiezyc")
-- kotwica domyslna: pelnia 19.09 09:20:30 - 17:20:30; okna wg szacunku 02:15
aliasy["^wl kalendarz reset$"]()
K.stan.alarmy = {}
-- zdejmij testowa "jesien" z sekcji 5 - 19.09 to lato (zachod 20:00)
while K.sezony[#K.sezony] and K.sezony[#K.sezony].sezon == "jesien" do K.sezony[#K.sezony] = nil end
rowne(K.sezon(K.dzienAbs(273, 112)), "lato", "DOY 112 to lato")
local zk = K.zachodKsiezyca(t0)
ok(zk.szacunek and zk.godzina == K.KSIEZYC_ZACHOD_DOMYSLNY, "bez obserwacji: zachod ksiezyca = szacunek (informacyjnie)")
local gr = K.graniceKwiatu()
ok(gr.od == 21 and gr["do"] == 2.75 and #gr.bezKwiatu == 0, "bez obserwacji: okno 21:00-02:45 gry (trzy noce 19.09)")
local tP = unixCEST(2026, 9, 19, 9, 0, 0)
local okna, pel = K.oknaKwiatu(tP)
rowne(pel.dni, 4, "pelnia 19.09 trwa 4 doby gry")
rowne(#okna, 5, "5 okien: koncowka pierwszej nocy + 4 wieczory")
rowne(hhmmCEST(okna[1].od) .. "-" .. hhmmCEST(okna[1]["do"]), "09:20-09:34", "okno 0: od polnocy pelni do 02:45 gry (13,75 min)")
rowne(okna[1].noc, 0, "...to koncowka nocy, w ktorej pelnia sie zaczyna")
rowne(hhmmCEST(okna[2].od) .. "-" .. hhmmCEST(okna[2]["do"]), "11:05-11:34", "okno 1: 21:00 gry (11:05) - 02:45 gry (11:34)")
rowne(hhmmCEST(okna[5].od) .. "-" .. hhmmCEST(okna[5]["do"]), "17:05-17:20", "okno 4: ostatni wieczor konczy sie z pelnia (17:20)")
ok(K.oknaTekst(okna):match("^sob 09:20%-09:34, 11:05%-11:34, ") ~= nil, "tekst okien: dzien tygodnia raz, potem same godziny: " .. K.oknaTekst(okna))
-- numer nocy
rowne(K.nocPelni(tP + 25 * 60), 0, "09:25 = noc 0 (poranek pierwszego dnia)")
rowne(K.nocPelni(unixCEST(2026, 9, 19, 11, 20, 0)), 1, "11:20 (22:00 gry pierwszego dnia) = noc 1")
rowne(K.nocPelni(unixCEST(2026, 9, 19, 11, 40, 0)), 1, "11:40 (02:00 gry drugiego dnia) = tez noc 1")
rowne(K.nocPelni(unixCEST(2026, 9, 19, 13, 0, 0)), 2, "13:00 (18:00 gry drugiego dnia) = noc 2")
rowne(K.nocPelni(unixCEST(2026, 9, 18, 12, 0, 0)), nil, "poza pelnia: nil")
local tW = unixCEST(2026, 9, 19, 11, 10, 0)
local okno2, nast = K.oknoTeraz(tW)
ok(okno2 and okno2.noc == 1 and nast and nast.noc == 2, "11:10: jestesmy w oknie 1, nastepne to 2")
ok(#K.oknaKwiatu(tW) == 4, "o 11:10 okno 0 juz minelo - zostaja 4")
-- podpowiedzi: raz na okno i rodzaj
wypisane = {}
ok(K.podpowiedzKwiatu("tuz nad zachodnim", tW) ~= nil, "ksiezyc widoczny w oknie -> 'SZUKAJ PAPROTKI'")
ok(table.concat(wypisane):find("SZUKAJ PAPROTKI", 1, true) ~= nil and table.concat(wypisane):find("11:34", 1, true) ~= nil, "...z koncem okna 11:34")
rowne(K.podpowiedzKwiatu("wysoko nad poludniowym", tW + 60), nil, "...drugi raz w tym samym oknie: cisza")
wypisane = {}
ok(K.podpowiedzKwiatu("za horyzontem", tW + 1500) ~= nil, "ksiezyc schowany w pelnie -> podpowiedz z nastepnym oknem")
ok(table.concat(wypisane):find("13:05%-13:34") ~= nil, "...nastepne okno 13:05-13:34")
rowne(K.podpowiedzKwiatu("za horyzontem", tW + 1600), nil, "...i tylko raz")
rowne(K.podpowiedzKwiatu("za horyzontem", unixCEST(2026, 9, 18, 12, 0, 0)), nil, "poza pelnia: zadnych podpowiedzi")
-- kwiat: licznik, obserwacja, pierwszy tej nocy
wypisane = {}
local kw = K.poKwiecie("Po dokladnym przygladnieciu sie dlugiej lisciastej roslinie ktora znalazles zauwazasz cos dziwnego - czerwonozloty pozwijany kwiat, o ktorym mowa glownie w legendach.", tW + 120)
ok(kw.wPelni and math.abs(kw.godzina - 22.3) < 0.1, "kwiat o 11:12 realnie = 22:18 gry, w pelni (bylo " .. string.format("%.2f", kw.godzina) .. ")")
ok(table.concat(wypisane):find("pierwszy kwiat paproci tej nocy", 1, true) ~= nil, "pierwszy kwiat tej nocy zameldowany")
wypisane = {}
K.poKwiecie("x", tW + 180)
rowne(#wypisane, 0, "drugi kwiat tej nocy: cisza")
rowne(K.licznik.kwiaty, 2, "licznik kwiatow: 2")
rowne(K.obserwacjeBaza:ile{ rodzaj = "kwiat" }, 2, "oba kwiaty w bazie obserwacji")
-- uczenie zachodu ksiezyca: kwiat o 01:30 gry i 'schowany' o 02:40 -> srodek 02:05
local noc = K.startDoby(pel.odAbs + 1)
K.poKwiecie("x", noc + 90 * 5)
K.poPolozeniu("za horyzontem", "W tej chwili ksiezyc jest gdzies schowany za horyzontem, wiec jest niewidoczny.", noc + 160 * 5)
zk = K.zachodKsiezyca(noc + 200 * 5)
ok(not zk.szacunek and math.abs(zk.godzina - (1.5 + 2.6667) / 2) < 0.01, "zachod ksiezyca z obserwacji: srodek miedzy ostatnim kwiatem (01:30) a 'schowany' (02:40)")
ok(zk.zrodlo:find("obserwacji w pelnie", 1, true) ~= nil, "...zrodlo: obserwacje w pelnie")
K.poPolozeniu("tuz nad zachodnim", "x", unixCEST(2026, 9, 19, 11, 20, 0))
rowne(K.zachodKsiezyca(noc + 200 * 5).godzina, zk.godzina, "polozenie wieczorem (20:xx) nie zmienia godziny zachodu nad ranem")
-- kwiat poszerza okno: wieczorem o 20:30 -> od 20:30; nad ranem o 03:10 -> do 03:10
local noc2 = K.startDoby(pel.odAbs + 1)
K.poKwiecie("x", noc2 - 3.5 * 300)         -- 20:30 gry poprzedniego dnia
gr = K.graniceKwiatu()
ok(math.abs(gr.od - 20.5) < 0.02 and gr.zrodloOd:find("kwiat 20:30", 1, true) ~= nil, "kwiat o 20:30 przesuwa poczatek okna na 20:30")
K.poKwiecie("x", noc2 + 3 * 300 + 10 * 5)  -- 03:10
gr = K.graniceKwiatu()
ok(math.abs(gr["do"] - 3.1667) < 0.02 and gr.zrodloDo:find("kwiat 03:10", 1, true) ~= nil, "kwiat o 03:10 przesuwa koniec okna na 03:10 (do=" .. tostring(gr["do"]) .. ", zrodlo=" .. tostring(gr.zrodloDo) .. ")")
K.poKwiecie("x", noc2 + 1 * 300)           -- 01:00: w srodku, nic nie zmienia
gr = K.graniceKwiatu()
ok(math.abs(gr.od - 20.5) < 0.02 and math.abs(gr["do"] - 3.1667) < 0.02, "kwiat w srodku okna nic nie zmienia")
-- paprotka bez kwiatu: zapis po chwili, jesli kwiat nie przyszedl
local tPap = noc2 + 3 * 300 + 30 * 5       -- 03:30
local rek = K.poPaprotce("Znajdujesz dluga lisciasta rosline.", tPap)
ok(rek ~= nil, "paprotka w pelnie: czeka na kwiat")
rowne(K.rozstrzygnijPaprotke(rek), "bez-kwiatu", "  ...bez kwiatu po chwili -> obserwacja 'bez-kwiatu'")
rowne(K.rozstrzygnijPaprotke(rek), nil, "  ...rozstrzygana raz")
gr = K.graniceKwiatu()
ok(#gr.bezKwiatu == 1 and math.abs(gr.bezKwiatu[1] - 3.5) < 0.02, "  ...widoczna w granicach jako 03:30")
ok(math.abs(gr["do"] - 3.1667) < 0.02, "  ...ale okna nie zweza (tylko do wgladu)")
local rek2 = K.poPaprotce("Znajdujesz dluga lisciasta rosline.", noc2 + 300)
K.poKwiecie("x", noc2 + 300 + 1)
rowne(K.rozstrzygnijPaprotke(rek2), "kwiat", "paprotka, po ktorej przyszedl kwiat: nie jest 'bez kwiatu'")
rowne(K.poPaprotce("x", unixCEST(2026, 9, 18, 12, 0, 0)), nil, "paprotka poza pelnia: nic")
wypisane = {}
K.poKwiecie("x", unixCEST(2026, 9, 18, 12, 0, 0))
ok(table.concat(wypisane):find("POZA przewidywana pelnia", 1, true) ~= nil, "kwiat poza pelnia z modelu: ostrzezenie")
-- ramka pelni wspomina paprotke i okna
K.stan.alarmy = {}
wypisane = {}
K.alarmPelni("zegar", tP + 30 * 60)
local ramka = table.concat(wypisane)
ok(ramka:find("SZUKAJ PAPROTKI", 1, true) ~= nil and ramka:find("szukaj kwiatu paproci", 1, true) == nil, "ramka: 'SZUKAJ PAPROTKI', bez zlej komendy")
ok(ramka:find("okna", 1, true) ~= nil and ramka:find("11:0%d%-11:3%d") ~= nil, "ramka: lista okien w czasie realnym (poczatek juz z kwiatu o 20:30)")
-- alarm okna z tyku: 5 min przed, na start, przy zamknieciu - kazdy raz
K.stan.alarmy = {}
local okno1 = select(2, K.oknoTeraz(tP + 30 * 60))   -- nastepne po koncowce nocy 0 = noc 1 (11:00)
rowne(okno1 and okno1.noc, 1, "o 09:30 nastepne pelne okno to noc 1")
rowne(K.alarmOkna(okno1.od - 20 * 60), nil, "20 min przed oknem: cisza")
wypisane = {}
ok(K.alarmOkna(okno1.od - 4 * 60) ~= nil, "4 min przed: ramka 'okno za 4min'")
ok(table.concat(wypisane):find("KWIAT PAPROCI: okno za 4min", 1, true) ~= nil, "  ...z czasem do otwarcia")
rowne(K.alarmOkna(okno1.od - 3 * 60), nil, "  ...3 min przed: juz bylo")
wypisane = {}
ok(K.alarmOkna(okno1.od + 30) ~= nil, "pol minuty po otwarciu: ramka 'OKNO TERAZ'")
ok(table.concat(wypisane):find("OKNO TERAZ, do ok. " .. os.date("%H:%M", okno1["do"]), 1, true) ~= nil, "  ...z godzina zamkniecia")
rowne(K.alarmOkna(okno1.od + 120), nil, "  ...2 min pozniej: cisza")
wypisane = {}
local kk = K.alarmOkna(okno1["do"] + 30)
ok(kk and kk:find("/koniec$") ~= nil, "pol minuty po zamknieciu: linia 'okno zamkniete'")
ok(table.concat(wypisane):find("zamkniete wg modelu", 1, true) ~= nil and table.concat(wypisane):find("nastepne", 1, true) ~= nil, "  ...z nastepnym oknem")
rowne(K.alarmOkna(okno1["do"] + 90), nil, "  ...i tylko raz")
rowne(K.alarmOkna(tP - 3600), nil, "godzine przed pelnia (noc 0 ma ramke pelni): brak osobnego alarmu okna")
-- tekst do paska
ok(K.tekstOkna(okno1.od + 60):match("^kwiat: TERAZ do %d%d:%d%d$") ~= nil, "pasek w oknie: 'kwiat: TERAZ do HH:MM'")
ok(K.tekstOkna(okno1["do"] + 60):match("^kwiat: %d%d:%d%d%-%d%d:%d%d %(za ") ~= nil, "pasek miedzy oknami: 'kwiat: HH:MM-HH:MM (za ...)'")
rowne(K.tekstOkna(unixCEST(2026, 9, 18, 12, 0, 0)), nil, "pasek poza pelnia: bez segmentu kwiatu")
ok(K.tekstPaska(okno1.od + 60).okno ~= nil, "tekstPaska niesie segment okna")
-- kalendarz okna
wypisane = {}
aliasy["^kalendarz okna$"]()
local lo = table.concat(wypisane)
ok(lo:find("K W I A T   P A P R O C I", 1, true) ~= nil or lo:find("KWIAT PAPROCI", 1, true) ~= nil, "kalendarz okna: naglowek")
ok(lo:find("noc 1", 1, true) ~= nil and lo:find("20:30 czasu gry", 1, true) ~= nil and lo:find("bez kwiatu", 1, true) ~= nil, "  ...lista nocy, granice godzin (od 20:30 z kwiatu) i paprotki bez kwiatu")
zaSzerokie = 0
for _, s2 in ipairs(wypisane) do
  for l in tostring(s2):gmatch("[^\n]+") do
    local goly = l:gsub("<[%w_,:]+>", "")
    if W.dlugosc(goly) > 92 then zaSzerokie = zaSzerokie + 1; print("    ZA SZEROKA: " .. goly) end
  end
end
rowne(zaSzerokie, 0, "  ...zadna linia szersza niz 92 znaki")

-- --- 21.09.2026: pelnia DOY 140 po recznym "ustaw" (baza Database_wlkalendarz.db) ------------
print("\n-- 21.09.2026: obserwacje przy polnocy, przeskok fazy = pomiar polnocy, lesny zachod --")
-- zachod w lesie nie ma slowa "horyzont" (4 zachody w logach niezapisane)
rowne(K.rozbiorSlonca("Slonce, polyskujac czerwienia, zachodzi. Las okrywa sie cieplym, grajacym glosami owadow i ptakow mrokiem."), "zachod",
      "lesny zachod bez 'horyzontu' -> zachod")
rowne(K.rozbiorSlonca("Slonce wznosi sie nad horyzontem, jasne promienie przebijaja sie przez korony, rozswietlajac las."), "wschod",
      "lesny wschod -> wschod")
rowne(K.rozbiorSlonca("Slonce na krotko chowa sie za chmurami."), nil, "'chowa sie za chmurami' to nie zachod")
-- zegar jak po "kalendarz ustaw 07:00" z 16:00 CEST: polnoc DOY 140 o 17:25:30 CEST (naprawde ~17:30:23)
K.kotwica = { unix = unixCEST(2026, 9, 21, 17, 25, 30), rok = 273, doy = 140 }
K.ksiezyc = { okres = 28, nowDoy = 70 }
K.ostatniKsiezyc = nil
K.stan.alarmy = {}
local obsPrzed = #K.obserwacje
local w1 = K.poKsiezycu("przed pelnia", "Na niebosklonie, nad poludniowo-zachodnim horyzontem, wisi ksiezyc, zblizajacy sie wlasnie do pelni.", unixCEST(2026, 9, 21, 17, 16, 28))
ok(w1.modeli >= 1 and not w1.sprzeczne, "17:16 'przed pelnia' (DOY 139 22:06): modele zgodne")
local w2 = K.poKsiezycu("przed pelnia", "Na niebosklonie, tuz nad zachodnim horyzontem, wisi ksiezyc, zblizajacy sie wlasnie do pelni.", unixCEST(2026, 9, 21, 17, 27, 16))
rowne(K.czasGry(unixCEST(2026, 9, 21, 17, 27, 16)).doy, 140, "  17:27 wg (rozjechanego) zegara to juz DOY 140")
ok(w2.modeli >= 1 and not w2.sprzeczne, "17:27 'przed pelnia' kwadrans po 'polnocy' modelu: modele NADAL zgodne (tolerancja przy polnocy)")
rowne(K.ksiezyc.okres, 28, "  ...model roboczy 28 dni")
local w3 = K.poKsiezycu("przed pelnia", "Na niebosklonie, tuz nad zachodnim horyzontem, wisi ksiezyc, zblizajacy sie wlasnie do pelni.", unixCEST(2026, 9, 21, 17, 29, 33))
ok(w3.modeli >= 1 and w3.przesuniecie == nil, "17:29:33 'przed pelnia': bez przesuniecia (ta sama faza)")
-- podpowiedz kwiatu tuz po "przed pelnia" - nie mowi "w pelni"
K.stan.alarmy = {}
ok(K.podpowiedzKwiatu("tuz nad zachodnim", unixCEST(2026, 9, 21, 17, 29, 40)) == nil, "podpowiedz 'w pelni nad horyzontem' milczy, gdy gra przed chwila mowila 'przed pelnia'")
wypisane = {}
local w4 = K.poKsiezycu("pelnia", "Na niebosklonie, tuz nad zachodnim horyzontem, wisi okragla tarcza ksiezyca w pelni.", unixCEST(2026, 9, 21, 17, 31, 13))
ok(w4.przesuniecie and w4.przesuniecie > 280 and w4.przesuniecie < 305, "17:31:13 'pelnia' 100 s po 'przed pelnia': przeskok fazy = pomiar polnocy, zegar +4 min 53 s  (" .. tostring(w4.przesuniecie) .. ")")
ok(table.concat(wypisane):find("polnoc gry zmierzona z przeskoku fazy", 1, true) ~= nil, "  ...komunikat")
rowne(hhmmCEST(K.czasGry(unixCEST(2026, 9, 21, 17, 31, 13)).startDoby), "17:30", "  polnoc DOY 140 teraz o 17:30 (srodek miedzy obserwacjami)")
local sekPo = K.czasGry(unixCEST(2026, 9, 21, 17, 30, 23)).sekundyDoby
ok(sekPo < 5 or sekPo > K.DOBA_S - 5, "  ...co do sekund: 17:30:23 = 00:00 gry")
ok(w4.modeli >= 1 and not w4.sprzeczne and w4.przewidywana == "pelnia", "  modele zgodne, pelnia przewidziana")
-- obserwacje z 17:27 i 17:29 przeliczone: DOY 139 wieczorem
local przeliczone = 0
for _, o in ipairs(K.obserwacje) do
  if o.czas and o.czas >= unixCEST(2026, 9, 21, 17, 27, 0) and o.czas <= unixCEST(2026, 9, 21, 17, 30, 0) then
    local _, doy = K.zDniaAbs(o.abs)
    if doy == 139 and o.faza == "przed pelnia" and o.godzina and o.godzina > 23 then przeliczone = przeliczone + 1 end
  end
end
rowne(przeliczone, 1, "  obserwacja sprzed przeskoku (17:27; 17:29 to duplikat tej samej fazy i dnia) przepisana na DOY 139 wieczor")
rowne(dataCEST(K.pelnia(unixCEST(2026, 9, 21, 17, 31, 13)).od), "21.09 17:30", "  pelnia od 21.09 17:30")
ok(hhmmCEST(K.pelnia(unixCEST(2026, 9, 21, 17, 31, 13))["do"]) == "01:30", "  ...do 22.09 01:30 (4 doby gry)")
-- przeskok, ktorego model NIE przewiduje (np. 'pelnia' -> 'now' w 2 min): bez ruszania zegara
local w5 = K.poKsiezycu("now", "Na niebie czarna plama.", unixCEST(2026, 9, 21, 17, 33, 0))
ok(w5.przesuniecie == nil, "przeskok niezgodny z modelem (pelnia -> now) nie rusza zegara")
K.obserwacje[#K.obserwacje] = nil   -- sprzatamy sztuczna obserwacje
K.obserwacjeDb:usun{ rodzaj = "ksiezyc", wartosc = "now", doy = 140 }
K.wybierzModel()
-- samonaprawa z bazy przy ladowaniu: kotwica z blednego "ustaw" (16:00), przeskok fazy w bazie (17:31) nowszy
K.kotwica = { unix = unixCEST(2026, 9, 21, 17, 25, 30), rok = 273, doy = 140 }
K.ustawieniaDb:zapisz{ klucz = "kotwica_unix", wartosc = tostring(K.kotwica.unix) }
K.ustawieniaDb:zapisz{ klucz = "kotwica_rok", wartosc = "273" }
K.ustawieniaDb:zapisz{ klucz = "kotwica_doy", wartosc = "140" }
K.ustawieniaDb:zapisz{ klucz = "kotwica_zapis", wartosc = tostring(unixCEST(2026, 9, 21, 16, 0, 47)) }
wypisane = {}
K.wczytajObserwacje()
ok(K.stan.samonaprawa and K.stan.samonaprawa.przes > 280, "wczytanie obserwacji: przeskok fazy z bazy (17:29:33 -> 17:31:13) nowszy niz kotwica -> samonaprawa  (" .. tostring(K.stan.samonaprawa and K.stan.samonaprawa.przes) .. ")")
rowne(hhmmCEST(K.czasGry(unixCEST(2026, 9, 21, 17, 31, 13)).startDoby), "17:30", "  ...polnoc DOY 140 znow o 17:30")
ok(#K.modeleZgodne >= 1 and K.ksiezyc.okres == 28, "  ...model 28 dni zgodny ze wszystkimi obserwacjami")
-- ta sama baza, ale kotwica zapisana PO przeskoku (np. reczna korekta pozniej): nic nie ruszamy
K.kotwica = { unix = unixCEST(2026, 9, 21, 17, 25, 30), rok = 273, doy = 140 }
K.ustawieniaDb:zapisz{ klucz = "kotwica_zapis", wartosc = tostring(unixCEST(2026, 9, 21, 18, 0, 0)) }
K.stan.samonaprawa = nil
K.wczytajObserwacje()
ok(K.stan.samonaprawa == nil, "kotwica ruszana PO przeskoku: samonaprawa nie ingeruje")
rowne(hhmmCEST(K.czasGry(unixCEST(2026, 9, 21, 17, 31, 13)).startDoby), "17:25", "  ...polnoc zostaje, jak zapisano")

-- ustaw z ostrzezeniem (przesuw >= 2 min gry)
wypisane = {}
_G.matches = { "kalendarz ustaw 07:00", "07", "00" }
aliasy["^kalendarz ustaw (\\d{1,2}):(\\d{2})$"]()
ok(table.concat(wypisane):find("godzina gry ustawiona na 07:00", 1, true) ~= nil, "kalendarz ustaw 07:00: ustawia")
ok(table.concat(wypisane):find("odpowiedz na 'czas' jest rozmyta", 1, true) ~= nil, "  ...i ostrzega, ze 'czas' jest rozmyty")
_G.matches = nil

-- --- wynik ---------------------------------------------------------------------------
print("")
if #failures > 0 then
  print("BLEDY (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  - " .. f) end
  os.exit(1)
end
print("kalendarz: wszystkie asercje przeszly")
