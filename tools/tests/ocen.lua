-- Test rozbioru komendy "ocen" na MATERIALE Z PRAWDZIWEJ GRY.
--
-- Zadnych wymyslonych linii: tools/tests/logi/*.txt to fragmenty wyciete 1:1
-- z logu uzytkownika z 11.09.2026, razem z zawijaniem linii przez serwer
-- i jednym bajtem, ktory gra wyslala nie tak jak trzeba.
--
-- Bloki dzielimy tu po linii startowej, czyli tak, jak w grze zrobi to
-- wl.blok.nasluchuj z restart=true i domknieciem po ciszy. Liczby pustych
-- linii NIE da sie uzyc jako konca - zmierzone na tym samym logu: bron ma
-- ich 3, zbroja 2, a dwa pierscienie po 2 i 3.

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
function tempAlias() return newId() end
function tempRegexTrigger() return newId() end
function tempTrigger() return newId() end
function tempBeginOfLineTrigger() return newId() end
function tempExactMatchTrigger() return newId() end
function tempComplexRegexTrigger() return newId() end
function tempTimer() return newId() end
function killTrigger() return true end
function killAlias() return true end
function killKey() return true end
function killTimer() return true end
function registerAnonymousEventHandler() return newId() end
function killAnonymousEventHandler() return true end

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

-- --- wczytanie materialu ----------------------------------------------------

local function wczytaj(plik)
  local f = assert(io.open(BASE .. "/tools/tests/logi/" .. plik, "r"))
  local linie = {}
  for l in f:lines() do
    l = l:gsub("\r$", "")
    if l:sub(1, 1) ~= "#" then linie[#linie + 1] = l end
  end
  f:close()
  return linie
end

-- Dzieli strumien na bloki: nowy blok zaczyna sie na linii pasujacej do wzorca.
local function bloki(linie, prefiks)
  local out, biezacy = {}, nil
  for _, l in ipairs(linie) do
    if l:sub(1, #prefiks) == prefiks then
      if biezacy then out[#out + 1] = biezacy end
      biezacy = { l }
    elseif biezacy then
      biezacy[#biezacy + 1] = l
    end
  end
  if biezacy then out[#out + 1] = biezacy end
  return out
end

-- ===========================================================================
print("\n-- waluta: przelicznik jak w jubiler.lua --")
-- ===========================================================================
rowne(wl.ocen.cenaNaMiedz("4 zlote i 40 srebrnych monet"), 110000, "4 zl + 40 sr")
rowne(wl.ocen.cenaNaMiedz("1 zlota i 92 srebrne monety"), 48000, "1 zl + 92 sr (inna odmiana)")
rowne(wl.ocen.cenaNaMiedz("4 platynowe i 12 zlotych monet"), 5300000, "4 plat + 12 zl")
rowne(wl.ocen.cenaNaMiedz("40 srebrnych monet"), 10000, "same srebrne")
rowne(wl.ocen.cenaNaMiedz("4 zlote monety"), 100000, "same zlote")
ok(wl.ocen.cenaNaMiedz("nic o pieniadzach") == nil, "tekst bez waluty daje nil, nie zero")
rowne(wl.ocen.miedzNaTekst(5300000), "4 plat 12 zl", "z powrotem na tekst")

-- ===========================================================================
print("\n-- przedmioty z logu --")
-- ===========================================================================
local linie = wczytaj("ocen_przedmioty.txt")
local bl = bloki(linie, "Starannie oceniasz")
rowne(#bl, 8, "w materiale jest osiem ocenionych rzeczy (6 przedmiotow + 2 ziola)")

local wg = {}
for _, b in ipairs(bl) do
  local r, err = wl.ocen.przedmiot(b)
  ok(r ~= nil, "rozbior sie udal: " .. tostring(b[1]):sub(1, 50) .. (err and (" -- " .. err) or ""))
  if r then wg[r.klucz] = r end
end

local miecz = wg["stalowy dlugi splugawiony miecz otoczony nikla teczowa poswiata"]
ok(miecz ~= nil, "miecz znaleziony pod kluczem z mianownika")
if miecz then
  rowne(miecz.rodzaj, "bron", "miecz: rodzaj")
  rowne(miecz.stan, "dobrym", "miecz: stan slownie")
  rowne(miecz.stanWartosc, 9, "miecz: stan liczbowo")
  rowne(miecz.stanMax, 10, "miecz: skala stanu")
  rowne(miecz.waga, 4200, "miecz: waga w gramach")
  rowne(miecz.objetosc, 1000, "miecz: objetosc w mililitrach")
  rowne(miecz.wartosc, 110000, "miecz: wartosc przeliczona na miedziaki")
  rowne(miecz.okres, "chwile", "miecz: okres uzytkowania slownie")
  rowne(miecz.okresZakres, "0-4h", "miecz: okres w nawiasie")
  rowne(miecz.reka, "dowolnej", "miecz: reka")
  rowne(miecz.poswiata, "nikla teczowa", "miecz: poswiata")
  rowne(miecz.suma, 11, "miecz: suma statystyk")
  rowne(miecz.statystyki["Wywazenie"].wartosc, 6, "miecz: Wywazenie (lewa kolumna)")
  rowne(miecz.statystyki["Skutecznosc"].wartosc, 5, "miecz: Skutecznosc (PRAWA kolumna)")
  rowne(miecz.statystyki["Parowanie"].opis, "wyjatkowo zle", "miecz: Parowanie slownie")
  rowne(miecz.statystyki["Szybkosc"].max, 7, "miecz: Szybkosc ma inna skale niz reszta")
  rowne(miecz.statystyki["Obrazenia krytyczne"].wartosc, 5, "miecz: dwuczlonowa nazwa statystyki")
  ok(miecz.splugawiony, "miecz: rozpoznane splugawienie")
  rowne(#miecz.efekty, 3, "miecz: trzy efekty")
  rowne(miecz.efekty[3].znak, "!!", "miecz: efekt bez liczby ma znak !!")
  rowne(miecz.efekty[3].co, "nie pozwala na sprzedaz przedmiotu", "miecz: tresc efektu")
end

local gladius = wg["krotki blekitny gladius otoczony nikla blekitna poswiata"]
if gladius then
  rowne(gladius.suma, 18, "gladius: suma")
  rowne(gladius.reka, "prawej", "gladius: tylko prawa reka")
  rowne(gladius.stanWartosc, 10, "gladius: stan 10/10")
  rowne(gladius.wartosc, 48000, "gladius: wartosc")
  rowne(gladius.efektyRodzaj, "PRZEDMIOTU", "gladius: efekty zwykle, nie splugawienia")
  ok(not gladius.splugawiony, "gladius: nie jest splugawiony")
end

local aketon = wg["blekitny lodowy aketon otoczony delikatna szara poswiata"]
ok(aketon ~= nil, "aketon znaleziony")
if aketon then
  rowne(aketon.rodzaj, "zbroja", "aketon: rodzaj")
  rowne(aketon.typZbroi, "przeszywka", "aketon: typ zbroi")
  rowne(aketon.zakladaNa, "tulow i ramiona", "aketon: na co sie zaklada")
  rowne(aketon.ochrona, "przyzwoicie", "aketon: poziom ochrony")
  rowne(aketon.dopasowanie, "w sam raz jak na ciebie", "aketon: dopasowanie obok stanu")
  -- Gra nie podaje przy zbroi zadnej liczby, ale slowa "w znakomitym stanie"
  -- sa w skali - wiec liczymy ja sami. Dopasowanie doklejone po " i " trzeba
  -- przy tym odciac, inaczej fraza nie trafi w skale.
  rowne(aketon.stanWartosc, 10, "aketon: stan wyliczony ze slow mimo doklejonego dopasowania")
  rowne(aketon.ochronaWartosc, 6, "aketon: 'przyzwoicie' -> 6/14, wiec zbroje da sie sortowac")
  rowne(aketon.wartosc, 100000, "aketon: wartosc")
end

-- Ten przedmiot jest najciekawszy: naglowek ma BIERNIK ("pare butow"),
-- a zdanie z waga MIANOWNIK ("para butow").
local buty = wg["snieznobiala luskowa para butow otoczona delikatna szara poswiata"]
ok(buty ~= nil, "buty znalezione pod kluczem z MIANOWNIKA")
if buty then
  rowne(buty.nazwaBiernik, "snieznobiala luskowa pare butow otoczona delikatna szara poswiata",
        "buty: biernik z naglowka zachowany osobno")
  rowne(buty.zakladaNa, "nogi", "buty: slot")
  rowne(buty.ochrona, "doskonale", "buty: ochrona")
  ok(buty.unikalny, "buty: rozpoznany unikat")
  rowne(buty.wartosc, 5300000, "buty: wartosc z platyna")
  rowne(buty.waga, 480, "buty: waga")
end

local pierscien = wg["srebrny zasniedzialy pierscien otoczony nikla szara poswiata"]
ok(pierscien ~= nil, "pierscien znaleziony")
if pierscien then
  rowne(pierscien.rodzaj, "bizuteria", "pierscien: rodzaj")
  ok(pierscien.stan == nil, "pierscien: w ogole nie ma linii o stanie")
  rowne(pierscien.okresZakres, "1-3 dni", "pierscien: okres")
  rowne(#pierscien.efekty, 1, "pierscien: jeden efekt")
  ok((pierscien.slotyBizuterii or ""):find("kciuk prawej dloni", 1, true) ~= nil,
     "pierscien: lista palcow sklejona z kilku linii")
end

local obraczka = wg["wypalana drewniana splugawiona obraczka otoczona nikla szara poswiata"]
ok(obraczka ~= nil, "obraczka znaleziona (biernik 'obraczke' -> mianownik 'obraczka')")
if obraczka then
  rowne(obraczka.okresZakres, "PERM", "obraczka: przedmiot wieczny")
  rowne(obraczka.wartosc, 10000, "obraczka: wartosc")
  ok(obraczka.splugawiony, "obraczka: splugawiona")
end

print("\n-- odpornosc na zawijanie linii przez serwer --")
-- Miecz: zdanie o wadze przyszlo w DWOCH liniach ("...4200 gramow, zas" /
-- "jego objetosc wynosi 1000 mililitrow."). Gdyby wzorzec szedl po jednej
-- linii, waga i objetosc bylyby puste.
ok(miecz and miecz.waga == 4200 and miecz.objetosc == 1000,
   "zdanie rozbite na dwie linie zostalo zlozone i rozebrane")

-- ===========================================================================
print("\n-- prompt serwera, tarcza i stan w drugiej sekcji --")
-- ===========================================================================
-- Trzy rzeczy z drugiej sesji, ktore psuly rozbior. Dziele bloki po wzorcu
-- ZNOSZACYM prompt - tak samo, jak robi to teraz trigger startowy.
local linieP = wczytaj("ocen_prompt_i_tarcza.txt")
local blP, biezacy = {}, nil
for _, l in ipairs(linieP) do
  if wl.ocen.bezPromptu(l):sub(1, 18) == "Starannie oceniasz" then
    if biezacy then blP[#blP + 1] = biezacy end
    biezacy = { l }
  elseif biezacy then biezacy[#biezacy + 1] = l end
end
if biezacy then blP[#blP + 1] = biezacy end
rowne(#blP, 2, "oba bloki zlapane, mimo ze drugi zaczyna sie od promptu")

rowne(wl.ocen.bezPromptu("> Starannie oceniasz miecz."), "Starannie oceniasz miecz.",
      "bezPromptu zdejmuje znak zachety")
rowne(wl.ocen.bezPromptu("Starannie oceniasz miecz."), "Starannie oceniasz miecz.",
      "linia bez promptu zostaje bez zmian")

local puklerz = wl.ocen.przedmiot(blP[1])
ok(puklerz ~= nil, "puklerz rozebrany")
if puklerz then
  rowne(puklerz.nazwa, "drewniany maly puklerz", "puklerz: nazwa")
  rowne(puklerz.rodzaj, "zbroja", "puklerz: to ZBROJA, nie bron")
  rowne(puklerz.typZbroi, "tarcza", "puklerz: typ")
  rowne(puklerz.zakladaNa, "dowolne przedramie", "puklerz: slot")
  rowne(puklerz.ochrona, "wyjatkowo zle", "puklerz: WIELOSLOWNY poziom ochrony")
  rowne(puklerz.parowanieZbroi, "kiepsko", "puklerz: ocena parowania (tylko tarcze ja maja)")
  rowne(puklerz.stanWartosc, 10, "puklerz: stan znaleziony, choc stoi w DRUGIEJ sekcji")
  rowne(puklerz.wartosc, 2255, "puklerz: 9 srebrnych i 5 miedzianych = 2255 md")
end

local koszulka = wl.ocen.przedmiot(blP[2])
ok(koszulka ~= nil, "koszulka rozebrana mimo promptu na pierwszej linii")
if koszulka then
  rowne(koszulka.nazwa, "cienka koszulka kolcza", "koszulka: nazwa bez promptu")
  rowne(koszulka.ochrona, "wyjatkowo zle", "koszulka: wieloslowna ochrona")
  ok(koszulka.parowanieZbroi == nil, "koszulka: zwykla zbroja nie ma parowania")
  rowne(koszulka.dopasowanie, "obcisla jak na ciebie", "koszulka: dopasowanie")
end

print("\n-- sama tabelka statystyk, bez reszty bloku --")
local staty = wl.ocen.statystykiBroni({
  "> Wywazenie: przyzwoicie wywazony [6/14]      Skutecznosc: malo skuteczny [5/14]",
  "Parowanie: wyjatkowo zle [1/14]             Szybkosc: w miare szybko [4/7]",
  "Obrazenia krytyczne: kiepsko [5/14]",
  "Suma: 11",
})
ok(staty ~= nil, "tabelka rozebrana w oderwaniu od przedmiotu")
if staty then
  rowne(staty.suma, 11, "suma z samej tabelki")
  rowne(staty.ile, 5, "piec statystyk")
  rowne(staty.statystyki["Wywazenie"].wartosc, 6, "i to mimo promptu na pierwszej linii")
end
ok(wl.ocen.statystykiBroni({ "cos zupelnie innego" }) == nil,
   "tekst bez statystyk daje nil, nie pusty rekord")

-- ===========================================================================
print("\n-- moby z logu --")
-- ===========================================================================
local linieM = wczytaj("ocen_moby.txt")
local blM = bloki(linieM, "Przygladasz sie z bliska")
ok(#blM >= 5, "w materiale jest co najmniej piec ocenionych postaci (jest " .. #blM .. ")")

local moby = {}
for _, b in ipairs(blM) do
  local r = wl.ocen.mob(b)
  if r then moby[r.klucz] = r end
end

local gorzom = moby["gorzom"]
ok(gorzom ~= nil, "Gorzom znaleziony")
if gorzom then
  rowne(gorzom.celownik, "Gorzomowi", "Gorzom: celownik z naglowka")
  rowne(gorzom.nazwa, "Gorzom", "Gorzom: mianownik ze zdania o wadze")
  rowne(gorzom.waga, 130000, "Gorzom: 130 kilogramow -> gramy")
  rowne(gorzom.objetosc, 110000, "Gorzom: 110 litrow -> mililitry")
  ok(gorzom.najemnik, "Gorzom: rozpoznany jako najemnik (ma postepy)")
  rowne(gorzom.postepyWartosc, 14, "Gorzom: postepy")
  rowne(gorzom.postepyMax, 17, "Gorzom: skala postepow")
  rowne(gorzom.bron, "zakrzywiona lekka szable", "Gorzom: bron w prawej rece")
end

local goblin = moby["garbaty dlugoreki goblin"]
ok(goblin ~= nil, "goblin znaleziony pod mianownikiem")
if goblin then
  rowne(goblin.celownik, "garbatemu dlugorekiemu goblinowi", "goblin: celownik z naglowka")
  rowne(goblin.waga, 80000, "goblin: waga")
  rowne(goblin.zdrowie, "w pelni zdrow", "goblin: stan zdrowia")
  rowne(goblin.bron, "matowy maly toporek", "goblin: bron")
  ok(not goblin.najemnik, "goblin: nie jest najemnikiem")
end

-- Indra to POSTAC GRACZA - gra opisuje ja w drugiej osobie.
local ja = moby["indra otulony czarnym plaszczem"]
ok(ja ~= nil, "wlasna postac znaleziona")
if ja then
  ok(ja.tySam, "wlasna postac: rozpoznana druga osoba")
  rowne(ja.zdrowie, "w pelni zdrow", "wlasna postac: zdrowie z 'Jestes ...', nie z 'Wyglada na to...'")
  rowne(ja.szereg, "w drugim", "wlasna postac: szereg ze 'Stoisz'")
  rowne(#ja.bronie, 2, "wlasna postac: DWIE bronie naraz (styl dwureczny)")
  rowne(ja.bronie[1].reka, "lewej", "wlasna postac: pierwsza bron w lewej rece")
  rowne(ja.bronie[2].reka, "prawej", "wlasna postac: druga bron w prawej rece")
  rowne(ja.bronie[2].nazwa, "krotki blekitny gladius otoczony nikla blekitna poswiata",
        "wlasna postac: nazwa drugiej broni")
  rowne(ja.waga, 80000, "wlasna postac: waga")
end

local energiczny = moby["energiczny maly goblin"]
ok(energiczny ~= nil, "ostatni blok materialu jest kompletny (nie urwany w polowie)")
if energiczny then
  rowne(energiczny.waga, 68000, "energiczny goblin: waga")
  ok(not energiczny.tySam, "energiczny goblin: trzecia osoba")
end

local splug = moby["kablakonogi maly splugawiony goblin"]
ok(splug ~= nil, "splugawiony goblin znaleziony")
if splug then
  ok(splug.splugawiony, "splugawiony goblin: rozpoznane splugawienie")
  rowne(splug.waga, 57000, "splugawiony goblin: waga")
  -- Tu zdanie o wadze przyszlo zawiniete: "...wynosi 72" / "litry."
  rowne(splug.objetosc, 72000, "splugawiony goblin: objetosc ze zdania zawinietego na dwie linie")
end

-- ===========================================================================
print("\n-- ziola nie naleza do zbrojowni --")
-- ===========================================================================
-- 12.09.2026 uzytkownik znalazl w swoim katalogu przedmiotow trzy ziola.
-- Wpadaly tam jako "inne": bez statystyk, bez ochrony, z wartoscia 0.
-- Ziola maja wlasny zielnik. Bloki sa przepisane DOSLOWNIE z logu z tego dnia.

local grzyb = wg["poduszkowaty pekaty grzyb"]
ok(grzyb ~= nil, "blok grzyba rozebrany")
if grzyb then
  ok(grzyb.ziolo, "grzyb rozpoznany jako ZIOLO")
  rowne(grzyb.gatunek, "Borowik szatanski", "grzyb: gatunek ze SRODKA akapitu opisu")
  rowne(grzyb.lacina, "Boletus satanas", "grzyb: nazwa lacinska")
end

local kwiat = wg["lekki rozowawy kwiat"]
ok(kwiat ~= nil, "blok kwiatu rozebrany")
if kwiat then
  ok(kwiat.ziolo, "kwiat rozpoznany jako ZIOLO mimo ze gra nie podala gatunku")
  rowne(kwiat.gatunek, nil, "kwiat: brak gatunku zostaje pusty, nie zgadujemy")
end

-- Kontrola w druga strone i wazniejsza: zaden zwykly przedmiot nie moze zostac
-- uznany za ziolo, bo wtedy caly katalog przestalby sie zapisywac.
local falszywe = {}
for nazwa, r in pairs(wg) do
  if r.ziolo and nazwa ~= "poduszkowaty pekaty grzyb" and nazwa ~= "lekki rozowawy kwiat" then
    falszywe[#falszywe + 1] = nazwa
  end
end
rowne(#falszywe, 0, "zaden zwykly przedmiot nie zostal uznany za ziolo"
      .. (#falszywe > 0 and ("  [" .. table.concat(falszywe, ", ") .. "]") or ""))

-- ===========================================================================
print("\n-- chwyt broni: gra odmienia za TYPEM, nie za nazwa --")
-- ===========================================================================
-- Regresja z logu 11.09.2026. Wzorzec mial wpisane na sztywno "przystosowany",
-- a gra odmienia to zdanie za rzeczownikiem typu broni: "ta wlocznia",
-- "ta szabla", "ta bron lancuchowa" - i tylko "ten mlot" byl meski. Trzy
-- bronie na cztery gubily przez to pole 'reka', po cichu, zostawiajac puste.
-- Linie przepisane doslownie z logu (fiz. 1619, 9576, 14820, 14865).

-- Puste linie sa tu istotne: rozbior szuka danych dopiero OD DRUGIEJ SEKCJI,
-- a sekcje rozdziela wlasnie pusta linia. Blok bez niej nie odwzorowywalby
-- tego, co przychodzi z gry.
local function chwyt(zdanie)
  local r = wl.ocen.przedmiot({
    "Starannie oceniasz krotka bojowa wlocznie.",
    "Wyglada na to, ze jest w znakomitym stanie. [10/10]",
    "",
    "Oceniasz, ze krotka bojowa wlocznia wazy 3300 gramow, zas jej objetosc wynosi 840 mililitrow.",
    "",
    zdanie,
  })
  return r and r.reka
end

rowne(chwyt("Zauwazasz, iz ta wlocznia jest przystosowana do chwytania w dowolnej rece."),
      "dowolnej", "wlocznia (zenska): chwyt zlapany")
rowne(chwyt("Zauwazasz, iz ta szabla jest przystosowana do chwytania w dowolnej rece."),
      "dowolnej", "szabla (zenska): chwyt zlapany")
rowne(chwyt("Zauwazasz, iz ta bron lancuchowa jest przystosowana do chwytania w dowolnej rece."),
      "dowolnej", "bron lancuchowa (gra podaje TYP, nie nazwe): chwyt zlapany")
rowne(chwyt("Zauwazasz, iz ten mlot jest przystosowany do chwytania w dowolnej rece."),
      "dowolnej", "mlot (meski): chwyt nadal dziala")

-- Opis butow tez zawiera slowo "przystosowane" - i nie moze udawac chwytu.
rowne(chwyt("Pomimo ich dosc sporej masy, buty sa wygodne i przystosowane do roznych warunkow pogodowych."),
      nil, "'przystosowane do roznych warunkow' to nie chwyt")

-- ===========================================================================
print("")
if #failures > 0 then
  print("!!! NIEZALICZONE (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("   - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY ROZBIORU 'ocen' ZALICZONE")
