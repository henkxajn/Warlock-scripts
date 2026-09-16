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
  -- OB-2: wzorzec czytal ze SKLEJONEGO ogona bloku zachlannym "(.+)%.", wiec
  -- dociagal do OSTATNIEJ kropki w calym ogonie - a za lista palcow stoi
  -- jeszcze "Jest otoczony nikla szara poswiata." i sekcja efektow.
  ok((pierscien.slotyBizuterii or ""):find("poswiata", 1, true) == nil,
     "pierscien: lista slotow nie polyka linii o poswiacie (OB-2)")
  rowne(pierscien.slotyBizuterii,
        "kciuk prawej dloni, na palec wskazujacy prawej dloni, na srodkowy palec prawej dloni, "
        .. "na serdeczny palec prawej dloni, na maly palec prawej dloni, na kciuk lewej dloni, "
        .. "na palec wskazujacy lewej dloni, na srodkowy palec lewej dloni, "
        .. "na serdeczny palec lewej dloni i na maly palec lewej dloni",
        "pierscien: lista slotow konczy sie na ostatnim palcu")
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

-- OB-3a. Bron dwureczna ma INNY SZYK ZDANIA: nie ma w nim ani przyimka "w",
-- ani slowa "rece", wiec wzorzec wyzej nie pasowal i pole zostawalo puste
-- PO CICHU. W logu z 14.09.2026 takich zdan jest 4 na 8 zdan o chwycie.
rowne(chwyt("Zauwazasz, iz ten miecz jest przystosowany do chwytania oburacz."),
      "oburacz", "miecz dwureczny: chwyt OBURACZ (zdanie bez slowa 'rece')")
rowne(chwyt("Zauwazasz, iz ten topor jest przystosowany do chwytania oburacz."),
      "oburacz", "topor: chwyt oburacz")

-- ===========================================================================
print("\n-- bizuteria: sloty koncza sie na kropce, nie na koncu bloku --")
-- ===========================================================================
-- OB-2 na drugim wariancie wzorca ("mozna JA zalozyc") i na bloku z innego
-- dnia. Linie przepisane doslownie z logu z 14.09.2026 (fiz. 3906-3922),
-- juz bez zawijania na 100 znakach - trigger dostaje je wlasnie w calosci.
local bransoleta = wl.ocen.przedmiot({
  "Starannie oceniasz srebrna wysadzana bransolete otoczona nikla szara poswiata.",
  "Patrzysz na srebrna wysadzana bransolete otoczona nikla szara poswiata, bardzo popularna ozdobe noszona przez ludzi pustyni i nie tylko. Wysadzana wstega wykonana ze srebra jest tez wygodnym srodkiem platniczym w momencie gdy zabraknie monet lub innej twardej waluty. W wielu miejscach bransolety takie nosi sie zamiast obraczek jako symbol przywiazania.",
  "",
  "Oceniasz, ze srebrna wysadzana bransoleta otoczona nikla szara poswiata wazy 400 gramow, zas jej objetosc wynosi 5 mililitrow.",
  "Wydaje ci sie, ze jest warta 4 zlote i 40 srebrnych monet.",
  "Wyglada na to, ze moglaby ci jeszcze bardzo dlugo sluzyc. [3-7 dni]",
  "Wydaje sie, ze mozna ja zalozyc na prawy nadgarstek, na lewy nadgarstek, na prawa kostke, na lewa kostke, na prawy biceps i na lewy biceps.",
  "Jest otoczona nikla szara poswiata.",
})
ok(bransoleta ~= nil, "bransoleta rozebrana")
if bransoleta then
  rowne(bransoleta.rodzaj, "bizuteria", "bransoleta: rodzaj")
  rowne(bransoleta.slotyBizuterii,
        "prawy nadgarstek, na lewy nadgarstek, na prawa kostke, na lewa kostke, "
        .. "na prawy biceps i na lewy biceps",
        "bransoleta: sloty ucinaja sie na kropce (OB-2)")
  rowne(bransoleta.poswiata, "nikla szara",
        "bransoleta: linia o poswiacie nadal czytana osobno, nie wciagnieta w sloty")
end

-- ===========================================================================
print("\n-- mob: chwyt 'oburacz' i pancerz przeciwnika --")
-- ===========================================================================
-- OB-3b i OB-9. Blok przepisany doslownie z logu z 14.09.2026 (fiz. 29727-29743),
-- razem z akapitem opisu - to on jest tu najwazniejszy jako proba kontrolna:
-- pada w nim slowo "zbroje", a mimo to nie ma prawa trafic do pancerza.
local gobor = wl.ocen.mob({
  "Przygladasz sie z bliska silnemu wielkiemu goborowi.",
  "",
  "Patrzysz na najwiekszego i zapewne najgrozniejszego gobora, jakiego kiedykolwiek widziales. Osobnik ten jest niezwykle umiesniony, a jego ruchy zdradzaja niepospolita zrecznosc slabo maskowana przez ciezka zbroje. Z cala pewnoscia nie jest to latwy przeciwnik. Dochodzisz do wniosku, ze najlepiej dla ciebie byloby opuscic to miejsce.",
  "Jest on troszke wyzszy od ciebie.",
  "Walczy z toba.",
  "Wyglada na to, ze jest w pelni zdrow.",
  "Trzyma oburacz bojowy potezny mlot.",
  "Jego lewe przedramie oslania matowy niewielki puklerz. Glowe ochrania mu matowy solidny helm, tulow - matowy solidny kirys otoczony delikatna szara poswiata, ramiona - matowa wytrzymala para naramiennikow, golenie - matowa solidna para nagolennikow natomiast stopy - ciezka wytrzymala para butow. Na prawym przedramieniu zauwazasz czesciowo przyslonieta matowa solidna kolczuge natomiast na udach - kolcza czerniona pare spodenek.",
  "",
  "Oceniasz, ze silny wielki gobor wazy 190 kilogramow, zas jego objetosc wynosi 200 litrow.",
})
ok(gobor ~= nil, "gobor rozebrany")
if gobor then
  rowne(gobor.klucz, "silny wielki gobor", "gobor: klucz z mianownika")
  rowne(gobor.waga, 190000, "gobor: waga")
  -- Przed poprawka lista broni zostawala PUSTA: "Trzyma oburacz X." ma slowo
  -- chwytu PRZED nazwa, a stary wzorzec szukal "... w <ktorej> rece" za nia.
  rowne(#gobor.bronie, 1, "gobor: bron znaleziona mimo szyku 'Trzyma oburacz ...' (OB-3b)")
  rowne(gobor.bron, "bojowy potezny mlot", "gobor: nazwa broni bez slowa chwytu")
  rowne(gobor.bronie[1].reka, "oburacz", "gobor: chwyt zapisany jako 'oburacz'")

  -- OB-9: w jednym zdaniu stoi po kilka przedmiotow - tnie je przecinek
  -- i slowo "natomiast", a miejsce kazdego kolejnego stoi przed myslnikiem.
  rowne(#gobor.pancerz, 8, "gobor: osiem sztuk pancerza z trzech zdan (OB-9)")
  local oczekiwany = {
    { "matowy niewielki puklerz",                             "lewe przedramie" },
    { "matowy solidny helm",                                  "Glowe" },
    { "matowy solidny kirys otoczony delikatna szara poswiata", "tulow" },
    { "matowa wytrzymala para naramiennikow",                 "ramiona" },
    { "matowa solidna para nagolennikow",                     "golenie" },
    { "ciezka wytrzymala para butow",                         "stopy" },
    { "matowa solidna kolczuge",                              "prawym przedramieniu" },
    { "kolcza czerniona pare spodenek",                       "udach" },
  }
  for i, para in ipairs(oczekiwany) do
    local p = gobor.pancerz[i] or {}
    rowne(p.nazwa, para[1], "gobor: pancerz[" .. i .. "] nazwa")
    rowne(p.miejsce, para[2], "gobor: pancerz[" .. i .. "] miejsce")
  end
end

-- Lista czesci ciala wyliczona PRZECINKAMI przed myslnikiem: "ramiona, tulow
-- oraz przedramiona - dluga ciezka kolczuga". Do 16.09.2026 "ramiona" szly do
-- katalogu jako osobny przedmiot (3 takie wiersze w bazie uzytkownika: dwa
-- orki i hobgoblin) i po kazdym zabitym "okrutnym chudym hobgoblinie" stala
-- linia "nie ocenialem jeszcze: ramiona". Oba zdania przepisane doslownie
-- z logow 2026-09-15#08-21-29 (fiz. 11179) i 2026-09-15#21-07-10 (fiz. 918).
local ork = wl.ocen.mob({
  "Przygladasz sie z bliska odpychajacemu chudemu orkowi.",
  "",
  "Jest on tego samego wzrostu co ty.",
  "Walczy z Gorzomem.",
  "Wyglada na to, ze jest ciezko ranny.",
  "Trzyma czarna ciezka szable w prawej rece.",
  "Glowe ochrania mu rogaty ciezki helm, ramiona, tulow oraz przedramiona - dluga ciezka kolczuga, stopy - obreczowa prosta para butow natomiast uda i golenie - ciezkie czarne spodnie.",
  "",
  "Oceniasz, ze odpychajacy chudy ork wazy 100 kilogramow, zas jego objetosc wynosi 70 litrow.",
})
ok(ork ~= nil, "ork rozebrany")
if ork then
  rowne(#ork.pancerz, 4, "ork: cztery sztuki pancerza - 'ramiona' NIE jest przedmiotem")
  local oczekiwanyOrk = {
    { "rogaty ciezki helm",           "Glowe" },
    { "dluga ciezka kolczuga",        "ramiona, tulow oraz przedramiona" },
    { "obreczowa prosta para butow",  "stopy" },
    { "ciezkie czarne spodnie",       "uda i golenie" },
  }
  for i, para in ipairs(oczekiwanyOrk) do
    local p = ork.pancerz[i] or {}
    rowne(p.nazwa, para[1], "ork: pancerz[" .. i .. "] nazwa")
    rowne(p.miejsce, para[2], "ork: pancerz[" .. i .. "] miejsce")
  end
end

local hobgoblin = wl.ocen.mob({
  "Przygladasz sie z bliska okrutnemu chudemu hobgoblinowi.",
  "",
  "Jest on niewiele nizszy od ciebie.",
  "Wyglada na to, ze jest pokiereszowany.",
  "Trzyma krotka bojowa wlocznie w prawej rece.",
  "Golenie i stopy ochrania mu wysoka wojskowa para butow natomiast ramiona, tulow i przedramiona - skorzana prosta koszula. Na biodrach i udach zauwazasz czesciowo przyslonieta skorzana wzmacniana pare spodni.",
  "",
  "Oceniasz, ze okrutny chudy hobgoblin wazy 80 kilogramow, zas jego objetosc wynosi 60 litrow.",
})
ok(hobgoblin ~= nil, "hobgoblin rozebrany")
if hobgoblin then
  rowne(#hobgoblin.pancerz, 3, "hobgoblin: trzy sztuki pancerza po 'natomiast ramiona, tulow i przedramiona - ...'")
  rowne(hobgoblin.pancerz[1].nazwa, "wysoka wojskowa para butow", "hobgoblin: buty")
  rowne(hobgoblin.pancerz[2].nazwa, "skorzana prosta koszula", "hobgoblin: koszula, nie 'ramiona'")
  rowne(hobgoblin.pancerz[2].miejsce, "ramiona, tulow i przedramiona", "hobgoblin: miejsce koszuli to cala lista")
  rowne(hobgoblin.pancerz[3].nazwa, "skorzana wzmacniana pare spodni", "hobgoblin: spodnie z 'Na ... zauwazasz'")
  for _, p in ipairs(hobgoblin.pancerz) do
    ok(p.nazwa ~= "ramiona", "hobgoblin: zadna sztuka pancerza nie nazywa sie 'ramiona'")
  end
end

-- Cztery szyki zdania o pancerzu naraz - z materialu, ktory juz lezy w repo.
-- Gorzom ma "Jego X oslania Y", "Glowe ochrania mu Y natomiast Z - W"
-- i "Na X zauwazasz czesciowo przyslonieta Y" w JEDNEJ linii gry.
if gorzom then
  rowne(#gorzom.pancerz, 4, "Gorzom: cztery sztuki pancerza z trzech zdan w jednej linii")
  rowne(gorzom.pancerz[1].nazwa, "plomienista kunsztowna pawez otoczona delikatna szara poswiata",
        "Gorzom: 'Jego ... oslania ...'")
  rowne(gorzom.pancerz[1].miejsce, "lewe ramie, tulow, lewe przedramie, lewa dlon, uda i golenie",
        "Gorzom: miejsce bywa wyliczeniem z przecinkami")
  rowne(gorzom.pancerz[3].nazwa, "ciezka wytrzymala para butow", "Gorzom: czlon po 'natomiast'")
  rowne(gorzom.pancerz[3].miejsce, "stopy", "Gorzom: miejsce czlonu po 'natomiast'")
  rowne(gorzom.pancerz[4].nazwa, "pelna czarna zbroje plytowa otoczona nikla szara poswiata",
        "Gorzom: 'Na ... zauwazasz czesciowo przyslonieta ...'")
end

-- Liczba mnoga czesci ciala: "Uda i golenie OCHRANIAJA mu ...".
if goblin then
  rowne(#goblin.pancerz, 3, "goblin: trzy sztuki pancerza")
  rowne(goblin.pancerz[2].nazwa, "kolcze lekkie spodenki", "goblin: 'ochraniaja mu' (l. mnoga)")
  rowne(goblin.pancerz[2].miejsce, "Uda i golenie", "goblin: miejsce przy l. mnogiej")
end

-- Wlasna postac: gra mowi "splywa CI", nie "splywa mu".
if ja then
  rowne(#ja.pancerz, 2, "wlasna postac: dwie sztuki pancerza")
  rowne(ja.pancerz[1].nazwa, "postrzepiony upiorny plaszcz otoczony nikla szara poswiata",
        "wlasna postac: 'splywa ci ...' (druga osoba)")
  rowne(ja.pancerz[2].miejsce, "dloniach", "wlasna postac: rekawiczki na dloniach")
end

-- Proba kontrolna w druga strone i wazniejsza: zdania z tymi samymi
-- czasownikami, ktore pancerzem NIE SA. Obie przepisane doslownie z logu
-- z 14.09.2026 - pierwsza pada tam 459 razy, druga siedzi w opisie broni.
local kontrola = wl.ocen.mob({
  "Przygladasz sie z bliska silnemu wielkiemu goborowi.",
  "",
  "Niebieskie iskry splywaja z klingi i wnikaja wglab rany.",
  "Miast jelca reke oslaniaja cztery wygiete w polokregi krysztalowe palce, ze zlaczenia ktorych wyrasta przedziwne ostrze.",
  "Wysoki, oslaniajacy szyje przed wiatrem kolnierz pokryto misternymi zdobieniami.",
  "",
  "Oceniasz, ze silny wielki gobor wazy 190 kilogramow, zas jego objetosc wynosi 200 litrow.",
})
rowne(#(kontrola and kontrola.pancerz or {}), 0,
      "iskry z klingi i opis jelca nie sa pancerzem")

-- ===========================================================================
print("")
if #failures > 0 then
  print("!!! NIEZALICZONE (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("   - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY ROZBIORU 'ocen' ZALICZONE")
