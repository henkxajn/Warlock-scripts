-- Test slownika wiedzy z wiki (modules/wiedza/legendy.lua).
--
-- CO SPRAWDZA
--   1. temat slowa i porownanie w roznych przypadkach (mianownik z katalogu,
--      biernik z "Masz na sobie", dopelniacz z rozkladu, narzednik z walki,
--      miejscownik z kroniki ran: "na tunice", "na kolczudze", "na kapturze");
--      "toporek" NIE jest "toporem";
--   2. runy: przymiotnik -> cecha, potwierdzana FRAGMENTEM dlugiego opisu
--      (opisy przepisane z bazy uzytkownika, 16.09.2026); ukryta trzecia cecha;
--      "lodowate" (unikat) to nie "lodowy" (generowany);
--   3. unikaty z wiki: 9 nazw z katalogu uzytkownika, w tym "matowy solidny
--      kirys" (wiki: "solidny matowy kirys" - inna kolejnosc) i "snieznobiala
--      luskowa para butow" (wiki: "snieznobiale luskowe buty"); odmiana z lupu;
--      to, co NIE ma pasowac ("stary zardzewialy korbacz" vs "... buzdygan");
--   4. poswiata -> zywiol i moc; typ broni z rzeczownika gry i z nazwy;
--      warstwy i sloty z "zaklada sie na ..." (wszystkie 24 formy z bazy);
--      czesc ciala z linii walki -> slot; dopasowanie; kamienie; mikstury.

local BASE = "e:/programy/Warlock-scripts"
local failures = {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end
local function rowne(a, b, msg)
  ok(a == b, msg .. "  (dostalem: " .. string.format("%q", tostring(a)) .. ")")
end

local wl = {}
assert(loadfile(BASE .. "/modules/wspolne/narzedzia.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/legendy.lua"))()(wl)
local L = wl.legendy
ok(L ~= nil, "modul wystawia wl.legendy")

-- ===========================================================================
print("\n-- temat i odmiana --")
-- ===========================================================================
rowne(L.temat("mieczem"), "miecz", "narzednik: mieczem -> miecz")
rowne(L.temat("miecza"), "miecz", "dopelniacz: miecza -> miecz")
rowne(L.temat("butow"), "but", "dopelniacz mnogi: butow -> but")
rowne(L.temat("buty"), "but", "mianownik mnogi: buty -> but")
rowne(L.temat("rekawiczek"), "rekawiczk", "ruchome e: rekawiczek -> rekawiczk")
rowne(L.temat("rekawiczki"), "rekawiczk", "rekawiczki -> rekawiczk")
rowne(L.temat("toporek"), "topork", "toporek -> topork (nie zlewa sie z toporem)")
ok(not L.toSamoSlowo("toporek", "topor"), "toporek to NIE topor")
ok(L.toSamoSlowo("tunice", "tunika"), "miejscownik: na tunice = tunika")
ok(L.toSamoSlowo("kolczudze", "kolczuga"), "miejscownik: na kolczudze = kolczuga")
ok(L.toSamoSlowo("kapturze", "kaptur"), "miejscownik: na kapturze = kaptur")
ok(L.toSamoSlowo("zbroi", "zbroja"), "zbroi = zbroja")
ok(L.toSamoSlowo("masce", "maska"), "na masce = maska")
ok(L.toSamoSlowo("szable", "szabla"), "biernik: szable = szabla")
ok(L.toSamoSlowo("czarnej", "czarna"), "czarnej = czarna")
ok(not L.toSamoSlowo("stary", "starozytny"), "stary to NIE starozytny")
ok(not L.toSamoSlowo("miecz", "tarcza"), "miecz to nie tarcza")
ok(L.taSamaNazwa("dluga lekka tunike", "dluga lekka tunika"), "taSamaNazwa: biernik = mianownik")
ok(L.taSamaNazwa("grafitowa skorzana pare rekawiczek otoczona nikla szara poswiata",
                 "grafitowa skorzana para rekawiczek"), "taSamaNazwa: 'para' i poswiata nie przeszkadzaja")
ok(not L.taSamaNazwa("skorzana prosta koszula", "skorzana prosta koszula otoczona nikla szara poswiata", true),
   "z poswiata: koszula bez poswiaty to inny wpis niz w poswiacie")
ok(L.taSamaNazwa("skorzanej prostej koszuli otoczonej nikla szara poswiata",
                 "skorzana prosta koszula otoczona nikla szara poswiata", true),
   "z poswiata: miejscownik z kroniki = mianownik z katalogu")

-- ===========================================================================
print("\n-- runy --")
-- ===========================================================================
-- opisy DOSLOWNIE z bazy uzytkownika (Database_wlprzedmioty.db, 16.09.2026)
local OPIS_MLOT = "Waski i niezbyt dlugi metalowy trzon z osadzona na szczycie glowica. Mlot, ktory masz przed soba posiada rekojesc stylizowana na glowe orla lub sokola, a misterne zdobienia wykonane z kosci sloniowej pozwalaja mniemac, ze stanowilaby doskonale uzupelnienie paradnego stroju dworskiego. Ten egzemplarz wykonany zostal przed wiekami o czym swiadczy starozytna aczkolwiek niezwykle trwala technika wykucia tejze broni."
local OPIS_KAPTUR = "Kaptur kolczy wykonano z tysiecy malych stalowych pierscieni. Ten egzemplarz wykonany zostal przed wiekami o czym swiadczy starozytna aczkolwiek niezwykle trwala technika zrobienia tejze zbroi. Ponadto jest solidnie wykonany i zapewni swojemu uzytkownikowi dobra ochrone. Patrzac na jakosc wykonania, oceniasz ze mogl by przetrwac wiele bitew."

local r = L.runy("zdobiony starozytny mlot", OPIS_MLOT, "bron")
rowne(#r, 2, "mlot: dwie runy w nazwie")
rowne(r[1].slowo, "zdobiony", "mlot: pierwsza runa to 'zdobiony'")
ok(r[1].potwierdzone, "mlot: 'zdobiony' potwierdzone fragmentem opisu (kosc sloniowa, stroj dworski)")
ok(r[2].potwierdzone and r[2].slowo == "starozytny", "mlot: 'starozytny' potwierdzone ('przed wiekami')")

r = L.runy("starozytny wytrzymaly kaptur kolczy", OPIS_KAPTUR, "zbroja")
local slowa = {}
for _, x in ipairs(r) do slowa[x.slowo] = x end
ok(slowa.wytrzymaly and slowa.wytrzymaly.potwierdzone and slowa.wytrzymaly.znak == "+",
   "kaptur: 'wytrzymaly' = zaleta, potwierdzona ('przetrwac wiele bitew')")
ok(slowa.starozytny and slowa.starozytny.potwierdzone, "kaptur: 'starozytny' potwierdzony")

-- ukryta trzecia cecha: w opisie jest fragment, w nazwie nie ma slowa
r = L.runy("srebrna wysadzana bransoleta", "Bransoleta jest wysadzana szlachetnymi i polszlachetnymi kamieniami, ktore jednak sa na tyle niewielkie, ze nie przeszkadzaja w walce.", "zbroja")
rowne(#r, 1, "bransoleta: jedna runa - i to ukryta")
ok(r[1].ukryta and r[1].slowo == "ozdobny", "bransoleta: ukryta cecha 'ozdobny' wykryta z opisu")

-- brak opisu = nie potwierdzone, ale runa z nazwy jest
r = L.runy("grawerowana poreczna szabla", "", "bron")
rowne(#r, 2, "szabla bez opisu: dwie runy z nazwy")
for _, x in ipairs(r) do ok(not x.potwierdzone, "szabla bez opisu: '" .. x.slowo .. "' nie potwierdzona") end
ok((r[1].slowo == "poreczna" and r[1].znak == "+") or (r[2].slowo == "poreczna" and r[2].znak == "+"),
   "szabla: 'poreczna' to zaleta (+wywazenie)")

r = L.runy("lodowate blyszczace ostrze", "", "bron")
local maLodowy = false
for _, x in ipairs(r) do if x.magia == "woda" then maLodowy = true end end
ok(not maLodowy, "'lodowate' (unikat mumii) to NIE generowany 'lodowy'")
rowne(#L.runy("zloty sygnet z onyksem", "", "bizuteria"), 0, "bizuteria: wiki nie spisuje run - pusta lista")

r = L.runy("jasniejaca plomienista wlocznia", "", "bron")
rowne(L.ileMagicznych(r), 2, "dwa magiczne przymiotniki naraz - do uwagi Kyllana")

-- ===========================================================================
print("\n-- unikaty z wiki --")
-- ===========================================================================
local W_KATALOGU = {
  { "snieznobiala luskowa para butow otoczona delikatna szara poswiata", "snieznobiale luskowe buty" },
  { "kolczasta potezna zbroja plytowa otoczona nikla szara poswiata", "kolczasta potezna zbroja plytowa" },
  { "grafitowa skorzana para rekawiczek otoczona nikla szara poswiata", "grafitowa skorzana para rekawiczek" },
  { "kuta dziwerowana szabla otoczona nikla teczowa poswiata", "kuta dziwerowana szabla" },
  { "matowy solidny kirys otoczony delikatna szara poswiata", "solidny matowy kirys" },
  { "matowy smukly buzdygan otoczony delikatna czarna poswiata", "matowy smukly mlot" },
  { "dlugi widmowy miecz dwureczny otoczony delikatna czarna poswiata", "dlugi widmowy miecz dwureczny" },
  { "czarna zlowieszcza maska otoczona nikla szara poswiata", "czarna zlowieszcza maska" },
  { "lodowate blyszczace ostrze otoczone wyrazna teczowa poswiata", "lodowate blyszczace ostrze" },
}
for _, para in ipairs(W_KATALOGU) do
  local u = L.unikat(para[1])
  rowne(u and u.nazwa, para[2], "katalog: " .. para[1]:gsub(" otoczon.*$", ""))
end
ok(L.unikat("snieznobiala luskowa para butow").unikat == true, "buty: wiki oznacza jako prawdziwy unikat")
rowne(L.unikat("kuta dziwerowana szabla").miejsce, "Eoman, Orchia", "szabla: miejsce z wiki")
ok(L.unikatKrotko(L.unikat("lodowate blyszczace ostrze")):find("tylko do lewej reki", 1, true) ~= nil,
   "ostrze mumii: krotki opis zawiera 'tylko do lewej reki'")

-- odmiana z lupu i walki (wiersze z Database_wlznaleziska.db)
local Z_LUPU = {
  "kuta dziwerowana szable otoczona nikla teczowa poswiata",             -- cialo (biernik)
  "czarna zlowieszcza maske otoczona nikla szara poswiata",              -- rytual
  "kolczasta potezna zbroje plytowa otoczona nikla szara poswiata",      -- ziemia
  "lodowatym blyszczacym ostrzem otoczonym wyrazna teczowa poswiata",    -- walka (narzednik)
  "matowym smuklym buzdyganem otoczonym delikatna czarna poswiata",      -- walka
  "smolistoczarnym poteznym toporem bitewnym otoczonym wyrazna czarna poswiata",
  "plomiennym inkrustowanym splugawionym buzdyganem otoczonym delikatna zolta poswiata",  -- + splugawiony
  "grafitowa skorzana pare rekawiczek otoczona nikla szara poswiata",
}
for _, n in ipairs(Z_LUPU) do
  ok(L.unikat(n) ~= nil, "lup/walka: " .. n:gsub(" otoczon.*$", ""))
end
rowne(L.unikat("plomiennym inkrustowanym splugawionym buzdyganem").nazwa, "plomienny inkrustowany buzdygan",
      "'splugawiony' w nazwie nie przeszkadza")

-- to, co NIE ma pasowac
ok(L.unikat("stary zardzewialy korbacz") == nil, "korbacz to nie 'stary zardzewialy buzdygan'")
ok(L.unikat("inkrustowana czarna zbroja plytowa") == nil, "inkrustowana zbroja to nie 'pelna czarna zbroja plytowa'")
ok(L.unikat("dluga lekka tunika") == nil, "dluga lekka tunika to nie 'lekka snieznobiala tunika'")
ok(L.unikat("matowy solidny helm") == nil, "matowy solidny helm to nie kirys")
ok(L.unikat("lodowy blyszczacy kirys") == nil, "lodowy blyszczacy kirys to nie 'lodowate blyszczace ostrze'")
ok(L.unikat("") == nil and L.unikat(nil) == nil, "pusta nazwa -> nil")

-- ===========================================================================
print("\n-- poswiata, typ broni, warstwy, sloty --")
-- ===========================================================================
local p = L.poswiata("nikla blekitna")
ok(p and p.zywiol == "powietrze" and p.mocWartosc == 1, "nikla blekitna = powietrze, moc 1")
p = L.poswiata("delikatna czarna")
ok(p and p.zywiol == "smierc" and p.mocWartosc == 2, "delikatna czarna = smierc, moc 2")
p = L.poswiata("wyrazna teczowa")
ok(p and p.zywiol == "inna magia" and p.mocWartosc == 3, "wyrazna teczowa = inna magia, moc 3")
ok(L.poswiata("") == nil, "brak poswiaty -> nil")

local t = L.typBroni("miecz", "krotki blekitny gladius")
ok(t and t.id == "miecz" and t.pewne, "typ z gry: 'ten miecz' -> miecz (pewne)")
t = L.typBroni(nil, "krotki blekitny gladius otoczony nikla blekitna poswiata")
ok(t and t.id == "miecz" and not t.pewne, "typ z nazwy: gladius -> miecz (domysl)")
t = L.typBroni(nil, "ciezki zakrzywiony topor obosieczny")
ok(t and t.id == "topor", "typ z nazwy: rzeczownik przed 'obosieczny'")
t = L.typBroni("mlot", "bojowy potezny mlot")
ok(t and t.dane.szybkosc == 83 and t.dane.waga == 1.35, "mlot: dane z tabeli wiki")
ok(L.typKrotko(t):find("wolny", 1, true) ~= nil, "typKrotko: mlot jest wolny")
ok(L.typBroni(nil, "zloty sygnet z onyksem") == nil, "sygnet: nie bron")
ok(L.MOJE_TYPY.miecz and not L.MOJE_TYPY.mlot, "moje typy: miecze tak, mloty nie")

rowne(L.warstwa("lekka zbroja"), 4, "warstwa: lekka zbroja = 4")
rowne(L.warstwa("ciezka zbroja"), 5, "warstwa: ciezka zbroja = 5")
rowne(L.warstwa("przeszywka"), 3, "warstwa: przeszywka = 3")
rowne(L.warstwa("tarcza"), 8, "warstwa: tarcza = 8")
rowne(L.warstwa("ubranie"), 2, "warstwa: ubranie = 2")
rowne(L.warstwa(""), nil, "warstwa: pusta -> nil")

local function lista(t) return table.concat(t, ",") end
rowne(lista(L.sloty("glowe i szyje")), "glowa,szyja", "sloty: glowe i szyje")
rowne(lista(L.sloty("tulow, rece, biodra i nogi")), "tulow,ramiona,przedramiona,biodra,uda,golenie", "sloty: rece i nogi rozwijane")
rowne(lista(L.sloty("tulow, dowolna reke, slot prawej broni i nogi")), "tulow,przedramiona,uda,golenie", "sloty: pawez - 'slot prawej broni' pominiety")
rowne(lista(L.sloty("dowolne przedramie")), "przedramiona", "sloty: puklerz")
rowne(lista(L.sloty("stopy")), "stopy", "sloty: stopy")
rowne(lista(L.sloty("")), "", "sloty: puste")

rowne(L.slotZCzesci("lewe przedramie"), "przedramiona", "czesc ciala: lewe przedramie -> przedramiona")
rowne(L.slotZCzesci("korpus"), "tulow", "czesc ciala: korpus -> tulow")
rowne(L.slotZCzesci("prawa golen"), "golenie", "czesc ciala: prawa golen -> golenie")
rowne(L.slotZCzesci("glowe"), "glowa", "czesc ciala: glowe -> glowa")
rowne(L.slotZCzesci("lewa stope"), "stopy", "czesc ciala: lewa stope -> stopy")
rowne(L.slotZCzesci("bok"), nil, "czesc ciala: 'bok' (z uniku) -> nil")

-- ===========================================================================
print("\n-- dopasowanie, kamienie, mikstury --")
-- ===========================================================================
local d, s = L.dopasowanie("troche obszerna jak na ciebie")
ok(d == 1 and s == "troche obszerny", "dopasowanie: troche obszerna = +1")
d = L.dopasowanie("w sam raz jak na ciebie")
rowne(d, 0, "dopasowanie: w sam raz = 0")
d = L.dopasowanie("obcisly jak na ciebie")
rowne(d, -2, "dopasowanie: obcisly = -2")
rowne(L.dopasowanie(""), nil, "dopasowanie: puste -> nil")

local k, slowo = L.kamien("dosc duzy niebieski akwamaryn")
ok(k == 8 and slowo == "dosc duzy", "kamien: dosc duzy = 8/11 (najdluzszy klucz, nie 'duzy')")
rowne(L.kamien("bardzo duzego rubinu"), 10, "kamien: bardzo duzego = 10 (odmiana)")
rowne(L.kamien("ogromny szafir"), 11, "kamien: ogromny = 11")
rowne(L.kamien("niebieski akwamaryn"), nil, "kamien bez wielkosci -> nil")
rowne(L.KAMIENIE_MAX, 11, "11 stopni wielkosci")

rowne(L.mikstura("czerwona mikstura"), "kondycja", "mikstura: czerwona = kondycja")
rowne(L.mikstura("blekitny eliksir"), "mana", "mikstura: blekitny = mana")
rowne(L.mikstura("zolta mikstura"), "zmeczenie", "mikstura: zolta = zmeczenie")
rowne(L.mikstura("fioletowa fiolka"), "wzmocnienie", "mikstura: fioletowa = wzmocnienie")
rowne(L.mikstura("zolta chusta"), nil, "chusta to nie mikstura")

-- ===========================================================================
print("\n-- spojnosc tabel --")
-- ===========================================================================
rowne(#L.UNIKATY, 66, "66 wierszy tabeli unikatow (tyle ma wiki)")
for _, u in ipairs(L.UNIKATY) do
  ok(type(u.nazwa) == "string" and u.nazwa ~= "" and not u.nazwa:find("[^%l%d %-]"),
     "unikat '" .. tostring(u.nazwa) .. "': nazwa ASCII, male litery")
end
for _, rodzaj in ipairs({ "bron", "zbroja" }) do
  for _, x in ipairs(L.RUNY[rodzaj]) do
    ok(x.fragment == nil or x.fragment == x.fragment:lower(),
       "runa " .. rodzaj .. "/" .. x.slowo .. ": fragment malymi literami")
  end
end
rowne(#L.TYPY_KOLEJNOSC, 9, "9 typow broni w tabeli wiki")
rowne(#L.WARSTWY, 8, "8 warstw zbroi")
rowne(#L.SLOTY, 11, "11 slotow ciala")

-- ===========================================================================
print("")
if #failures > 0 then
  print("PORAZKI (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY LEGEND ZALICZONE")
