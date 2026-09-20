-- ---------------------------------------------------------------------------
-- modules/plecak.lua - zawartosc pojemnika jako rysunek plecaka (wl.plecak).
--
-- Nastepca funkcji wyswietlZawartoscPlecaka z paczki warlock_scripts
-- (triggers/ekwipunek.lua, trigger "plecaki") i skryptu "Pojemniki" z profilu
-- (/oslo, /owor). Tamten rysunek to jedna kolumna wiersz po wierszu, a jego
-- klasyfikator szukal wzorca W CALEJ NAZWIE, w stalej kolejnosci zbroje >
-- tarcze > magia > klejnoty > bronie. Skutki, wszystkie z logow 11-15.09.2026:
--
--   "starozytna obsydianowa partyzane"  -> klejnoty  (bo "obsydia")
--   "blekitne ornamentowane kukri"      -> inne      (brak "kukri" na liscie)
--   "plomienista kunsztowna kolczuga"   -> inne      (brak "kolczug")
--   "starozytne plomieniste buty kolcze"-> inne      (brak "but")
--   a "kosc trolla" zlapalby "kos" (kosa), gdyby doszla do broni.
--
-- TUTAJ: klasyfikujemy po RZECZOWNIKU (ostatnie slowo nazwy bez ogona
-- o poswiacie; "para X" -> X), a zanim spojrzymy na listy slow, pytamy tych,
-- ktorzy WIEDZA: zielnik (nazwy ziol, z odmiana) i zbrojownie (przedmioty,
-- ktore oceniales - z rodzajem, Suma i ochrona). Dopiero potem rdzenie.
-- Dla "nastepujace zbroje:" i podobnych gra sama mowi, co jest w srodku -
-- to ostatnia deska ratunku dla rzeczy, ktorych nie znamy.
--
-- RYSUNEK: plecak - szelki, klapa z klamrami, korpus. Szerokosc bierze
-- z okna gry (getColumnCount), kategorie stoja OBOK SIEBIE w kolumnach,
-- dobierane do najkrotszej kolumny, zeby nic nie wisialo samotnie na dole.
-- Sloik, kufer, sejf i stojak dostaja ten sam korpus bez szelek (z pokrywa);
-- powierzchnia ("Na wielkiej hubie leza ...") - plaski blat.
--
-- Nic nie wysyla do gry. Jedyne, co robi poza rysowaniem: kasuje z ekranu
-- oryginalna linie "X zawiera ..." (deleteLine), zeby nie stala nad rysunkiem
-- jako sciana tekstu - "wl plecak surowe" to wylacza. Trigger paczki
-- "plecaki" jest przy ladowaniu wylaczany (disableTrigger), a aliasy /oslo
-- i /owor starego skryptu "Pojemniki" zdejmowane i zakladane na nowo tutaj -
-- inaczej kazdy pojemnik rysowalby sie dwa razy. Trwale: patrz
-- tools/profil_wylacz_przejete.py.
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt and wl.lup and wl.widok, "plecak wymaga wl.txt, wl.lup i wl.widok")

local P = {}
wl.plecak = P

local W = wl.widok
local txt = wl.txt
local lup = wl.lup

-- ===========================================================================
-- Kategorie
-- ===========================================================================
-- Kolejnosc = kolejnosc na rysunku. Kolor to kolor naglowka i nazw w bloku.

P.KATEGORIE = {
  { id = "bronie",    nazwa = "BRONIE",     kolor = "light_slate_grey" },
  { id = "tarcze",    nazwa = "TARCZE",     kolor = "tan" },
  { id = "zbroje",    nazwa = "ZBROJE",     kolor = "burlywood" },
  { id = "bizuteria", nazwa = "BIZUTERIA",  kolor = "gold" },
  { id = "magia",     nazwa = "MAGIA",      kolor = "orchid" },
  { id = "klejnoty",  nazwa = "KLEJNOTY",   kolor = "medium_aquamarine" },
  { id = "ziola",     nazwa = "ZIOLA",      kolor = "pale_green" },
  { id = "monety",    nazwa = "MONETY",     kolor = "gold" },
  { id = "trofea",    nazwa = "TROFEA",     kolor = "rosy_brown" },
  { id = "pojemniki", nazwa = "POJEMNIKI",  kolor = "tan" },
  { id = "inne",      nazwa = "INNE",       kolor = "grey" },
}
local KATEGORIA = {}
for _, k in ipairs(P.KATEGORIE) do KATEGORIA[k.id] = k end

-- Rdzenie RZECZOWNIKA (poczatek slowa, ASCII, male litery). Nazwy w pojemniku
-- sa odmienione ("miecze", "szable", "onyksow"), wiec rdzen ma byc na tyle
-- krotki, zeby objac odmiane, i na tyle dlugi, zeby nie zlapac cudzego slowa.
-- Slowa za krotkie na rdzen (kij, kosa, pas, but) sa wyliczone w CALOSCI
-- w tabeli SLOWA, z odmiana.
local RDZENIE = {
  tarcze = { "tarcz", "pawez", "puklerz", "pokrywk" },
  bronie = {
    "dard", "multon", "kord", "puginal", "gladius", "topor", "topory", "berdysz", "siekier",
    "czekan", "oskard", "kilof", "tasak", "tabar", "nadziak", "macan", "miecz", "sihill",
    "drannach", "szabl", "szabel", "rapier", "scimitar", "katzbalger", "stilet", "sztylet",
    "halabard", "falchion", "mlot", "obusz", "wloczni", "maczug", "morgenstern", "kordelas",
    "mizerykordi", "buzdygan", "korbacz", "bulaw", "kiscien", "floret", "wekier", "walek",
    "kostur", "szponton", "partyzan", "glewi", "gizarm", "dzid", "naginat", "rohatyn",
    "korsek", "trojz", "ronkon", "runk", "flamberg", "poltorak", "bulat", "nimsz", "szamszir",
    "schiavon", "lewak", "sierp", "saif", "koncerz", "espadon", "claymor", "cinqued", "szpad",
    "karabel", "jatagan", "baselard", "katar", "bastard", "kafar", "kindzal", "harpun",
    "chepesz", "talwar", "pejcz", "kanczug", "parazoni", "lancuch", "kropacz", "piernacz",
    "estok", "bosak", "fink", "tulich", "navaj", "kukri", "kusz", "bicz", "berl",
    "sekator", "widel", "widl",
  },
  zbroje = {
    "aketon", "rekawic", "koszul", "spodni", "spodenk", "naramiennik", "kirys", "nogawic",
    "plaszcz", "nagolennik", "kaptur", "karwasz", "helm", "zbroj", "nareczak", "nalokietnik",
    "pancerz", "tunik", "dzelab", "mask", "przylbic", "kolczug", "napiersnik", "opask",
    "peleryn", "kamizel", "kurtk", "sandal", "trzewik", "kaftan", "tog", "skorzn", "nagolenic",
    "sukni", "sukienk", "bechter", "brygantyn", "lamelk", "zupan", "kubrak",
  },
  bizuteria = {
    "pierscien", "pierscionk", "obraczk", "sygnet", "naszyjnik", "amulet", "medalik",
    "lancuszek", "lancuszk", "bransolet", "kolczyk", "diadem", "tiar", "wisior", "brosz",
    "talizman", "korale", "koral",
  },
  magia = {
    "zwoj", "zwoje", "zwoju", "zwojow", "ksiazk", "ksieg", "grymuar", "symbol", "gwiazdk",
    "kryszta", "rozdzk", "mikstur", "eliksir", "flakon", "fiolk", "kadzidl", "pergamin",
  },
  klejnoty = {
    "turmalin", "obsydian", "nefryt", "labrador", "oliwin", "gagat", "fluoryt", "bursztyn",
    "ametyst", "kwarc", "rubin", "piryt", "serpentyn", "perl", "perel", "malachit", "karneol",
    "lazuryt", "aleksandryt", "celestyn", "monacyt", "azuryt", "jaspis", "onyks", "awenturyn",
    "turkus", "opal", "hematyt", "rodolit", "agat", "apatyt", "kyanit", "akwamaryn", "iolit",
    "diopsyd", "cyrkon", "zoisyt", "granat", "almandyn", "ortoklaz", "topaz", "tytanit",
    "krwawnik", "diament", "szafir", "szmaragd", "chryzoberyl", "spinel", "chryzopraz",
    "rodochrozyt", "heliodor", "anataz", "rutyl", "syderyt", "beryl", "wiwianit", "mandaryn",
    "klejnot", "brylant", "jadeit", "tanzanit", "morganit", "sodalit", "selenit",
  },
  ziola = {
    "kwiat", "kwiatostan", "lisc", "lisci", "korzen", "korzon", "grzyb", "owoc", "roslin",
    "galazk", "ziol", "zdzbl", "klacz", "bulw", "nasion", "szyszk", "jagod", "orzech",
  },
  trofea = {
    "serce", "serc", "czaszk", "kosc", "kosci", "pazur", "szpon",
    "jezyk", "skrzydl", "ogon", "lusk", "trofe", "futr", "sierc", "pior",
  },
  pojemniki = {
    "plecak", "sakw", "szkatulk", "sloik", "sloj", "woreczek", "woreczk", "worek", "work",
    "kufer", "kufr", "skrzyni", "skrzynk", "sakiewk", "mieszek", "mieszk", "kiesz", "sejf",
    "urn", "torb", "tobol",
  },
}

-- Cale slowa (z odmiana) - dla nazw za krotkich na rdzen.
local SLOWA = {
  bronie = { "kij", "kije", "kija", "kijem", "kijow", "laska", "laske", "laski", "lasek",
             "widly", "widel", "widlami", "daga", "dage", "dagi", "dag", "kosa", "kose", "kosy", "kos",
             "pika", "pike", "piki", "pik", "noz", "noze", "noza", "nozem", "nozy", "luk", "luki", "luku",
             "lukiem", "cep", "cepy", "cepa", "cepem", "drag", "dragi", "draga", "dragiem", "bat", "baty",
             "batem", "kolec", "kolce", "kolcem", "proca", "proce", "procy", "proc" },
  zbroje = { "pas", "pasy", "pasa", "pasem", "pasow", "buty", "butow", "butami", "but",
             "czapka", "czapke", "czapki", "czapek", "szata", "szate", "szaty", "szat", "toga", "toge", "togi" },
  trofea = { "rog", "rogi", "rogow", "rogiem", "lapa", "lape", "lapy", "lap", "glowa", "glowe", "glowy",
             "glow", "zab", "zeby", "zebow", "oko", "oczy", "oczu", "ucho", "uszy", "uszu", "skora",
             "skore", "skory", "skor", "skorami", "mieso", "miesa", "miesem", "kiel", "kly", "klow", "klami" },
  magia = { "runa", "runy", "rune", "run", "kula", "kule", "kuli" },
  ziola = { "ziele", "ziela", "zielem" },
}

-- Kolory monet wg kruszcu (jak w paczce: platyna chlodna, zloto zolte,
-- srebro biale, miedz brazowa, mithryl blekitny).
local KRUSZCE = {
  { "platyn", "pale_turquoise" }, { "zlot", "gold" }, { "srebrn", "snow" },
  { "miedzian", "peru" }, { "mithryl", "sky_blue" },
}

-- Kolor poswiaty wg slowa gry. Nieznany kolor -> lawn_green (tak malowala paczka).
local POSWIATY = {
  czarn = "dim_grey", szar = "grey", teczow = "orchid", blekitn = "deep_sky_blue",
  niebiesk = "dodger_blue", zielon = "green", czerwon = "red", krwist = "red",
  zlot = "gold", zlocist = "gold", bial = "white", fiolet = "medium_orchid",
  purpur = "purple", srebrn = "snow", pomarancz = "orange", zolt = "yellow",
  brazow = "sienna", rozow = "pink", krem = "wheat", bursztyn = "dark_orange",
}

-- ===========================================================================
-- Rozbior jednej nazwy
-- ===========================================================================

-- "ogromny stos srebrnych monet" - gra nie podaje liczby, ale mowi, ze duzo.
-- Reszte liczebnikow zna wl.lup.ilosc ("wiele" -> nil).
function P.ilosc(nazwa)
  nazwa = txt.trim(nazwa)
  local ogon = nazwa:match("^ogromny stos%s+(.+)$") or nazwa:match("^stos%s+(.+)$")
  if ogon then return nil, ogon, "stos" end
  local ile, reszta = lup.ilosc(nazwa)
  if ile == nil then return nil, reszta, "wiele" end
  return ile, reszta, tostring(ile)
end

-- Ogon "otoczony delikatna czarna poswiata" -> kolor poswiaty, nazwa bez ogona.
local function odetnijPoswiate(nazwa)
  local przed, opis = nazwa:match("^(.-)%s+otoczon%a*%s+(.-)%s+poswiata%s*$")
  if not przed then return nazwa, nil end
  local kolor = "lawn_green"
  for slowo in txt.norm(opis):gmatch("%S+") do
    for rdzen, k in pairs(POSWIATY) do
      if slowo:sub(1, #rdzen) == rdzen then kolor = k end
    end
  end
  return txt.trim(przed), kolor
end

-- Slowa nazwy od konca. Rzeczownik jest zwykle ostatni, ale nie zawsze:
-- "zbroje plytowe", "buty kolcze", "miecz dwureczny" maja go przed
-- przymiotnikiem, a "zepsute serce piekielnego ogara" - trzy slowa od konca.
-- Dlatego patrzymy na WSZYSTKIE slowa, a o wyniku decyduje najsilniejsza
-- kategoria (patrz poListach), nie pozycja.
local function slowaOdKonca(nazwa)
  local slowa = {}
  for s in txt.norm(nazwa):gmatch("%S+") do table.insert(slowa, 1, s) end
  return slowa
end

local function pasujeRdzen(slowo, lista)
  for _, r in ipairs(lista or {}) do
    if slowo:sub(1, #r) == r then return true end
  end
  return false
end

local function pasujeSlowo(slowo, lista)
  for _, s in ipairs(lista or {}) do
    if slowo == s then return true end
  end
  return false
end

-- Po listach slow. Kazde slowo nazwy moze trafic w jakas kategorie; wygrywa
-- ta, ktora stoi NAJWCZESNIEJ w P.KATEGORIE. Kolejnosc jest wiec tez
-- priorytetem: "starozytna obsydianowa partyzane" to bron (partyzana),
-- nie klejnot (obsydian); "mglisty szmaragdowy krysztal" to magia, nie
-- szmaragd; "runiczne zbroje luskowe" to zbroja, nie luska (trofeum).
-- Cale slowa (SLOWA) i rdzenie (RDZENIE) licza sie tak samo.
local KOLEJNOSC = {}
for i, k in ipairs(P.KATEGORIE) do KOLEJNOSC[k.id] = i end

local function poListach(nazwa)
  local najlepsza, poziom = nil, math.huge
  for _, slowo in ipairs(slowaOdKonca(nazwa)) do
    for _, k in ipairs(P.KATEGORIE) do
      if KOLEJNOSC[k.id] < poziom
         and (pasujeSlowo(slowo, SLOWA[k.id]) or pasujeRdzen(slowo, RDZENIE[k.id])) then
        najlepsza, poziom = k.id, KOLEJNOSC[k.id]
      end
    end
  end
  return najlepsza
end

-- Czy to ta sama nazwa w innej odmianie? Slowo po slowie, po TEMACIE:
-- zdejmujemy koncowke fleksyjna i porownujemy reszte doslownie. wl.lup.toSamo
-- liczy wspolny poczatek "z luzem" i mylilo "male zolte grzyby" (kurka)
-- z "malego zoltawego grzyba" (opienka): "zolte"/"zoltawego" maja wspolne
-- "zolt", a to dla tamtej reguly wystarczalo. Po temacie: "zolt" vs "zoltaw".
local KONCOWKI = { "iego", "iemu", "ego", "emu", "ych", "ich", "ymi", "imi", "ami", "ach",
                   "iej", "ej", "om", "ow", "em", "ie", "ia", "iu", "a", "e", "i", "o", "u", "y" }

local function temat(slowo)
  for _, k in ipairs(KONCOWKI) do
    if #slowo > #k + 2 and slowo:sub(-#k) == k then return slowo:sub(1, #slowo - #k) end
  end
  return slowo
end

local function slowaZgodne(a, b)
  if a == b then return true end
  local ta, tb = temat(a), temat(b)
  if ta == tb then return true end
  -- "e" ruchome: kwiatEk / kwiatki, rekawiczEk / rekawiczki
  local fa, fb = ta:gsub("e(%a)$", "%1"), tb:gsub("e(%a)$", "%1")
  return fa == tb or ta == fb or fa == fb
end

function P.taSamaNazwa(a, b)
  local sa, sb = {}, {}
  for w in txt.norm(a):gmatch("%S+") do sa[#sa + 1] = w end
  for w in txt.norm(b):gmatch("%S+") do sb[#sb + 1] = w end
  if #sa == 0 or #sa ~= #sb then return false end
  for i = 1, #sa do
    if sa[i] ~= sb[i] and not slowaZgodne(sa[i], sb[i]) then return false end
  end
  return true
end

-- Slowo z "nastepujace X:" -> kategoria.
-- Slowa z linii kontynuacji ("Dodatkowo w srodku widzisz POJEMNIKI:",
-- "We wnetrzu spostrzegasz PRZEDMIOTY:") tez, od 17.09.2026.
local WSKAZOWKI = {
  bronie = "bronie", zbroje = "zbroje", kosztownosci = "klejnoty", jedzenie = "inne",
  ziola = "ziola", napoje = "inne", klejnoty = "klejnoty", magia = "magia", ksiegi = "magia",
  pojemniki = "pojemniki", mikstury = "magia", bizuteria = "bizuteria", trofea = "trofea",
  kamienie = "klejnoty", monety = "monety", tarcze = "tarcze", przedmioty = "inne",
}

-- Zielnik: nazwa z pojemnika (biernik, bywa w liczbie mnogiej: "dwa male
-- fioletowe owoce") vs biernik/mianownik z bazy - slowo po slowie, z odmiana.
local function zZielnika(nazwa)
  local Z = rawget(wl, "zielnik")
  if not Z or not Z.ziola then return nil end
  local prosto = Z.poBierniku(nazwa)
  if prosto then return prosto end
  for _, w in ipairs(Z.ziola:wszystko()) do
    if P.taSamaNazwa(nazwa, w.biernik) or P.taSamaNazwa(nazwa, w.nazwa) then return w end
  end
  return nil
end

-- Zbrojownia: przedmiot, ktory oceniales - z rodzajem i liczbami.
local function zeZbrojowni(nazwa)
  local zb = rawget(wl, "zbrojownia")
  if not zb or not zb.przedmioty then return nil end
  local n = txt.norm(nazwa)
  for _, w in ipairs(zb.przedmioty:wszystko()) do
    if txt.norm(w.nazwa) == n or txt.norm(w.biernik) == n
       or P.taSamaNazwa(nazwa, w.nazwa) or P.taSamaNazwa(nazwa, w.biernik) then
      return w
    end
  end
  return nil
end

local RODZAJ_NA_KATEGORIE = { bron = "bronie", zbroja = "zbroje", bizuteria = "bizuteria" }

-- P.rzecz(fragment, wskazowka) -> rekord:
--   nazwa      bez liczebnika i bez ogona o poswiacie
--   ile        liczba albo nil ("wiele", "stos")
--   ileTekst   "2", "wiele", "stos"
--   poswiata   kolor poswiaty albo nil
--   splugawiony  true/false
--   kategoria  id z P.KATEGORIE
--   kolor      kolor nazwy (monety wg kruszcu, inaczej nil = kolor kategorii)
--   dopisek    "S10" (Suma broni) / "O7" (ochrona zbroi) / gatunek ziola /
--              wielkosc kamienia "9/11" / dzialanie mikstury ("mana")
--   legenda    true, gdy rzecz jest w tabeli unikatow wiki (wl.legendy) - "*"
--   skad       "zielnik" / "zbrojownia" / "slowa" / "wskazowka" / "monety" / nil
function P.rzecz(fragment, wskazowka)
  local r = P.rzeczBezWiedzy(fragment, wskazowka)
  -- Wiedza z wiki (wl.legendy), dokladana po klasyfikacji: nie zmienia
  -- kategorii, tylko dopisuje. Modul dziala tez bez legend.
  local Lg = rawget(wl, "legendy")
  if Lg then
    if Lg.unikat(r.nazwa) then r.legenda = true end
    if not r.dopisek then
      if r.kategoria == "klejnoty" then
        -- 11 stopni wielkosci kamienia (wiki) - cena zalezy od wielkosci
        local stopien = Lg.kamien(r.nazwa)
        if stopien then r.dopisek = stopien .. "/" .. Lg.KAMIENIE_MAX end
      elseif r.kategoria == "magia" or r.kategoria == "inne" then
        -- kolor mikstury -> co robi (czerwona = kondycja, blekitna = mana...)
        local efekt = Lg.mikstura(r.nazwa)
        if efekt then r.dopisek = efekt end
      end
    end
  end
  return r
end

function P.rzeczBezWiedzy(fragment, wskazowka)
  local ile, bezLiczby, ileTekst = P.ilosc(txt.clean(fragment))
  local nazwa, poswiata = odetnijPoswiate(bezLiczby)
  local r = {
    nazwa = nazwa, ile = ile, ileTekst = ileTekst, poswiata = poswiata,
    splugawiony = txt.norm(nazwa):find("splugawion", 1, true) ~= nil,
    kategoria = "inne", kolor = nil, dopisek = nil, skad = nil,
  }

  -- 1. monety
  if lup.czyMonety(nazwa) or txt.norm(nazwa):find("monet", 1, true) then
    r.kategoria, r.skad = "monety", "monety"
    for _, k in ipairs(KRUSZCE) do
      if txt.norm(nazwa):find(k[1], 1, true) then r.kolor = k[2] end
    end
    return r
  end

  -- 2. zielnik - ziolo, ktore juz oceniales
  local z = zZielnika(nazwa)
  if z then
    r.kategoria, r.skad = "ziola", "zielnik"
    if z.gatunek and z.gatunek ~= "" then
      -- "?" = pod ta nazwa widziano tez inny gatunek (zielnik ? <nazwa>)
      r.dopisek = z.gatunek .. (((z.takze or "") ~= "") and "?" or "")
    end
    if (z.tagi or ""):find("trujace", 1, true) then r.trujace = true end
    return r
  end

  -- 3. zbrojownia - przedmiot, ktory oceniales
  local w = zeZbrojowni(nazwa)
  if w and RODZAJ_NA_KATEGORIE[w.rodzaj] then
    r.kategoria, r.skad = RODZAJ_NA_KATEGORIE[w.rodzaj], "zbrojownia"
    if r.kategoria == "zbroje" and pasujeRdzen(slowaOdKonca(nazwa)[1] or "", RDZENIE.tarcze) then
      r.kategoria = "tarcze"
    end
    if w.rodzaj == "bron" and (tonumber(w.suma) or 0) > 0 then
      r.dopisek = "S" .. w.suma
    elseif w.rodzaj == "zbroja" and (tonumber(w.ochronaWartosc) or 0) > 0 then
      r.dopisek = "O" .. w.ochronaWartosc
    end
    return r
  end

  -- 4. listy slow
  local k = poListach(nazwa)
  if k then
    r.kategoria, r.skad = k, "slowa"
    return r
  end

  -- 5. gra sama powiedziala, co jest w pojemniku
  if wskazowka and WSKAZOWKI[wskazowka] then
    r.kategoria, r.skad = WSKAZOWKI[wskazowka], "wskazowka"
    return r
  end

  return r
end

-- ===========================================================================
-- Rozbior calej linii
-- ===========================================================================
-- "Otwarty skorzany mocny plecak zawiera nastepujace zbroje: A, B i C."
-- -> { pojemnik = "skorzany mocny plecak", rodzaj = "plecak", stan = "otwarty",
--      wskazowka = "zbroje", rzeczy = { rekordy z P.rzecz } }

-- Rzeczowniki pojemnikow, po ktorych poznajemy linie "X zawiera A, B i C."
-- BEZ slowa "nastepujace" (tak gra opisuje pojemniki noszone: plecak, sloik,
-- skrzyneczka z monetami). Pojemniki posiadlosci i gildii ("Otwarty drewniany
-- regal zawiera nastepujace przedmioty: ...") lapie osobny wzorzec po samym
-- "nastepujace <kategoria>:" - dowolny rzeczownik, bo to slowo nie pada
-- w zadnym innym zdaniu gry (ksiega "zawiera osiem stron" go nie ma).
-- regal, sloj, skrzyneczka, pochwa: logi 16-19.09.2026 (regal zostawal surowy).
P.POJEMNIKI = { "plecak", "sakwa", "torba", "szkatulka", "sloik", "woreczek", "kufer",
                "sejf", "skrzynia", "urna", "stojak", "worek", "sakiewka", "mieszek",
                "regal", "sloj", "skrzyneczka", "pochwa" }

-- opcje.powierzchnia = true: to nie wnetrze, tylko blat ("Na wielkiej hubie
-- leza nastepujace jedzenie: ..."); pojemnik przychodzi w miejscowniku
-- ("wielkiej hubie") i tak zostaje na klapie - z "na" z przodu.
function P.rozbierz(pojemnik, tresc, opcje)
  pojemnik = txt.clean(pojemnik or "")
  tresc = txt.clean(tresc or ""):gsub("%.%s*$", "")
  local r = { pojemnik = pojemnik, rzeczy = {}, nierozpoznane = 0 }

  local stan, reszta = pojemnik:match("^(%a+)%s+(.+)$")
  local sn = stan and txt.norm(stan) or ""
  if sn:match("^otwart") or sn:match("^zamkniet") then
    r.stan = sn:match("^otwart") and "otwarty" or "zamkniety"
    r.pojemnik = reszta
  end
  r.rodzaj = txt.norm(r.pojemnik):match("(%S+)$") or ""
  if opcje and opcje.powierzchnia then
    r.powierzchnia = true
    r.pojemnik = "na " .. r.pojemnik
  end

  local wsk, lista = tresc:match("^nastepujace%s+(%a+):%s*(.+)$")
  if wsk then r.wskazowka = txt.norm(wsk); tresc = lista end

  for _, kawalek in ipairs(lup.rozdziel(tresc)) do
    if txt.trim(kawalek) ~= "" then
      local rz = P.rzecz(kawalek, r.wskazowka)
      r.rzeczy[#r.rzeczy + 1] = rz
      if rz.kategoria == "inne" and rz.skad == nil then r.nierozpoznane = r.nierozpoznane + 1 end
    end
  end
  return r
end

-- ===========================================================================
-- Rysunek
-- ===========================================================================

P.KP = {
  skora    = "saddle_brown",   -- obrys plecaka
  szew     = "sienna",         -- szwy, szelki
  klapa    = "peru",           -- klapa
  klamra   = "goldenrod",      -- [==]
  tytul    = "wheat",          -- nazwa pojemnika na klapie
  podpis   = "burlywood",      -- "67 rzeczy" na klapie
  liczba   = "grey",           -- x2, wiele, stos
  dopisek  = "dark_khaki",     -- S10, O7
  splug    = "dark_orange",    -- "!" przy splugawionym
  legenda  = "gold",           -- "*" przy rzeczy z tabeli unikatow wiki (wl.legendy)
  nazwa    = "antique_white",  -- nazwy przedmiotow
  gatunek  = "spring_green",   -- gatunek ziola
  trujace  = "firebrick",
}

P.MIN_SZEROKOSC, P.MAX_SZEROKOSC = 80, 160
P.KOLUMNA_MIN = 36          -- najwezsza kolumna kategorii

-- Ustawienia trwale (przezywaja restart Mudleta): reczna szerokosc rysunku.
local ustawienia = wl.baza and wl.baza.otworz{
  nazwa = "wlplecak", tabela = "ustawienia",
  pola = { klucz = "", wartosc = "" }, klucz = { "klucz" },
}

local function ustawienie(klucz)
  if not ustawienia then return nil end
  local w = ustawienia:jeden{ klucz = klucz }
  return w and w.wartosc ~= "" and w.wartosc or nil
end

local function ustaw(klucz, wartosc)
  if ustawienia then ustawienia:zapisz{ klucz = klucz, wartosc = tostring(wartosc or "") } end
end

local function liczbaZ(f, ...)
  if type(f) ~= "function" then return nil end
  local ok, v = pcall(f, ...)
  v = ok and tonumber(v) or nil
  if v and v > 20 then return math.floor(v) end
  return nil
end

-- Ile znakow NAPRAWDE miesci sie w jednej linii okna gry.
--
-- To NIE jest sama szerokosc okna. Mudlet zawija linie na tyle znakow, ile
-- stoi w ustawieniach profilu ("Wrap lines at", w tym profilu 100 - stad tez
-- logi polamane na 100 znakach). Pierwsza wersja brala tylko getColumnCount()
-- (135 znakow okna) i kazda linia rysunku lamala sie na dwie - rysunek
-- "rozjezdzal sie" (zgloszenie z 16.09.2026). Liczy sie wiec MNIEJSZA
-- z dwu liczb: kolumn okna i granicy zawijania. Jeden znak zapasu, zeby
-- ostatni znak nie wyladowal na granicy.
--
-- "wl plecak szerokosc N" wymusza szerokosc recznie (zapamietywana);
-- "wl plecak szerokosc auto" wraca do liczenia.
function P.szerokosc()
  local reczna = tonumber(ustawienie("szerokosc"))
  local w
  if reczna then
    w = reczna
  else
    local kolumny = liczbaZ(rawget(_G, "getColumnCount"))
    local zawijanie = liczbaZ(rawget(_G, "getWindowWrap"), "main")
                      or liczbaZ(rawget(_G, "getWindowWrap"))
    if kolumny and zawijanie then w = math.min(kolumny, zawijanie)
    else w = kolumny or zawijanie end
    if w then w = w - 1 end
  end
  w = w or P.szerokoscDomyslna or 92
  if w < P.MIN_SZEROKOSC then w = P.MIN_SZEROKOSC end
  if w > P.MAX_SZEROKOSC then w = P.MAX_SZEROKOSC end
  return w
end

-- Do "wl plecak": skad wzieta szerokosc.
function P.skadSzerokosc()
  local reczna = tonumber(ustawienie("szerokosc"))
  if reczna then return "recznie (wl plecak szerokosc)" end
  local kolumny = liczbaZ(rawget(_G, "getColumnCount"))
  local zawijanie = liczbaZ(rawget(_G, "getWindowWrap"), "main") or liczbaZ(rawget(_G, "getWindowWrap"))
  return string.format("okno %s kolumn, zawijanie na %s", tostring(kolumny or "?"), tostring(zawijanie or "?"))
end

local function powtorz(z, n) if n <= 0 then return "" end return string.rep(z, n) end
local function kol(nazwa, tekst) return "<" .. nazwa .. ">" .. tekst .. "<reset>" end

-- Nadpisuje kawalek tekstu w plain-stringu od kolumny 'od' (1-based).
local function naloz(plain, od, kawalek)
  return plain:sub(1, od - 1) .. kawalek .. plain:sub(od + #kawalek)
end

-- Maluje plain-string: 'zakresy' = { {od, do, kolor}, ... }, reszta w 'tlo'.
local function maluj(plain, tlo, zakresy)
  local out, i = {}, 1
  table.sort(zakresy or {}, function(a, b) return a[1] < b[1] end)
  for _, z in ipairs(zakresy or {}) do
    if z[1] > i then out[#out + 1] = kol(tlo, plain:sub(i, z[1] - 1)) end
    out[#out + 1] = kol(z[3], plain:sub(z[1], z[2]))
    i = z[2] + 1
  end
  if i <= #plain then out[#out + 1] = kol(tlo, plain:sub(i)) end
  return table.concat(out)
end

local function czyZSzelkami(rodzaj)
  return rodzaj == "plecak" or rodzaj == "sakwa" or rodzaj == "torba" or rodzaj == "worek"
         or rodzaj == "woreczek" or rodzaj == "tobolek"
end

-- Gora: szelki (albo pokrywa) i klapa z klamrami.
--
--              ____                                              ____
--             |    |                                            |    |
--     ________|    |____________________________________________|    |________
--    /        |____|                                            |____|        \
--   |   ________________________________________________________________________   |
--   |  |                                                                        |  |
--   |  |  [==]      skorzany mocny plecak  .  67 rzeczy                  [==]   |  |
--   |  |________________________________________________________________________|  |
local function rysujGore(S, r, ileRzeczy)
  local KP = P.KP
  local linie = {}
  if czyZSzelkami(r.rodzaj) then
    local s1 = math.floor(S / 7)
    local s2 = S - math.floor(S / 7) - 5
    local a = naloz(naloz(powtorz(" ", S), s1 + 1, "____"), s2 + 1, "____")
    local b = naloz(naloz(powtorz(" ", S), s1, "|    |"), s2, "|    |")
    local c = naloz(naloz(" " .. powtorz("_", S - 2) .. " ", s1, "|    |"), s2, "|    |")
    local d = naloz(naloz("/" .. powtorz(" ", S - 2) .. "\\", s1, "|____|"), s2, "|____|")
    linie[#linie + 1] = maluj(a, KP.szew, {})
    linie[#linie + 1] = maluj(b, KP.szew, {})
    linie[#linie + 1] = maluj(c, KP.skora, { { s1, s1 + 5, KP.szew }, { s2, s2 + 5, KP.szew } })
    linie[#linie + 1] = maluj(d, KP.skora, { { s1, s1 + 5, KP.szew }, { s2, s2 + 5, KP.szew } })
  elseif r.powierzchnia then
    -- blat: huba, stol - sama krawedz, bez pokrywy
    linie[#linie + 1] = maluj("/" .. powtorz("_", S - 2) .. "\\", KP.skora, {})
  else
    -- pokrywa: kufer, sejf, sloik, stojak
    linie[#linie + 1] = maluj("   " .. powtorz("_", S - 6) .. "   ", KP.szew, {})
    linie[#linie + 1] = maluj("  /" .. powtorz(" ", S - 6) .. "\\  ", KP.szew, {})
    linie[#linie + 1] = maluj("/" .. powtorz("_", S - 2) .. "\\", KP.skora, {})
  end

  -- klapa
  local wn = S - 6
  linie[#linie + 1] = kol(KP.skora, "|") .. kol(KP.klapa, "  " .. powtorz("_", wn) .. "  ") .. kol(KP.skora, "|")
  linie[#linie + 1] = kol(KP.skora, "|") .. kol(KP.klapa, " |" .. powtorz(" ", wn) .. "| ") .. kol(KP.skora, "|")

  local tytul = r.pojemnik ~= "" and r.pojemnik or "pojemnik"
  local podpis = ileRzeczy .. (ileRzeczy == 1 and " rzecz" or " rzeczy")
  if r.stan == "zamkniety" then podpis = podpis .. ", zamkniety" end
  local srodekTekst = tytul .. "  .  " .. podpis
  local miejsce = wn - 2 * 8        -- 8 = "  [==]  " z kazdej strony
  if W.dlugosc(srodekTekst) > miejsce then
    tytul = W.skroc(tytul, math.max(miejsce - W.dlugosc(podpis) - 5, 8))
    srodekTekst = tytul .. "  .  " .. podpis
  end
  local lewy = math.max(math.floor((miejsce - W.dlugosc(srodekTekst)) / 2), 0)
  local prawy = math.max(miejsce - lewy - W.dlugosc(srodekTekst), 0)
  linie[#linie + 1] = kol(KP.skora, "|") .. kol(KP.klapa, " |") .. "  " .. kol(KP.klamra, "[==]") .. "  "
                      .. powtorz(" ", lewy) .. kol(KP.tytul, tytul) .. kol(KP.klapa, "  .  ")
                      .. kol(KP.podpis, podpis) .. powtorz(" ", prawy)
                      .. "  " .. kol(KP.klamra, "[==]") .. "  " .. kol(KP.klapa, "| ") .. kol(KP.skora, "|")
  linie[#linie + 1] = kol(KP.skora, "|") .. kol(KP.klapa, " |" .. powtorz("_", wn) .. "| ") .. kol(KP.skora, "|")
  return linie
end

--   |__________________________________________________________________________|
--    \________________________________________________________________________/
local function rysujDol(S)
  local KP = P.KP
  return {
    kol(KP.skora, "|" .. powtorz("_", S - 2) .. "|"),
    kol(KP.szew, " \\" .. powtorz("_", S - 4) .. "/ "),
  }
end

-- Wiersz korpusu: "|  " + tresc(S-6) + "  |"
local function wierszKorpusu(S, tresc, dl)
  local wn = S - 6
  return kol(P.KP.skora, "|") .. "  " .. tresc .. powtorz(" ", math.max(wn - dl, 0)) .. "  " .. kol(P.KP.skora, "|")
end

-- Lamie nazwe po slowach na szerokosc; kolejne linie wciete o 2.
local function polam(nazwa, szer)
  local out, biez = {}, ""
  for s in nazwa:gmatch("%S+") do
    local kandydat = biez == "" and s or (biez .. " " .. s)
    local limit = (#out == 0) and szer or (szer - 2)
    if W.dlugosc(kandydat) <= limit or biez == "" then
      biez = kandydat
    else
      out[#out + 1] = biez
      biez = s
    end
  end
  if biez ~= "" then out[#out + 1] = biez end
  if #out == 0 then out[1] = "" end
  return out
end

-- Blok jednej kategorii: naglowek + wiersze rzeczy. Kazdy wiersz to
-- { tekst = <z kolorami>, dl = <dlugosc widoczna> } o szerokosci 'cw'.
local function blokKategorii(k, rzeczy, cw)
  local KP = P.KP
  local wiersze = {}
  local ile = 0
  for _, rz in ipairs(rzeczy) do ile = ile + (rz.ile or 1) end
  local naglowek = k.nazwa
  local licznik = (#rzeczy > 1) and ("  " .. #rzeczy) or ""
  wiersze[#wiersze + 1] = { tekst = kol(k.kolor, naglowek) .. kol(KP.liczba, licznik),
                            dl = W.dlugosc(naglowek) + W.dlugosc(licznik) }
  local kropki = powtorz(". ", math.floor(cw / 2))
  wiersze[#wiersze + 1] = { tekst = kol(KP.szew, kropki), dl = W.dlugosc(kropki) }

  -- Prawa czesc wiersza: znaczniki (poswiata, splugawienie) + dopisek (Suma /
  -- ochrona) + liczba. Szerokosc liczona z tego, co w bloku NAPRAWDE jest -
  -- w plecaku pelnym klejnotow nie ma po co rezerwowac miejsca na "S10".
  local function liczbaTekst(rz)
    if rz.ileTekst == "stos" then return "stos" end
    if rz.ileTekst == "wiele" then return "wiele" end
    if (rz.ile or 1) > 1 then return "x" .. rz.ile end
    return ""
  end
  local szerDopisku, szerLiczby = 0, 0
  for _, rz in ipairs(rzeczy) do
    if rz.dopisek and rz.kategoria ~= "ziola" then szerDopisku = math.max(szerDopisku, W.dlugosc(rz.dopisek)) end
    szerLiczby = math.max(szerLiczby, W.dlugosc(liczbaTekst(rz)))
  end
  -- Trzy znaczniki: "~" poswiata (w jej kolorze), "!" splugawienie,
  -- "*" legenda z wiki (rzecz z tabeli unikatow - patrz wl.legendy).
  local PRAWE = 3 + (szerDopisku > 0 and (szerDopisku + 1) or 0) + (szerLiczby > 0 and (szerLiczby + 1) or 0)
  for _, rz in ipairs(rzeczy) do
    local znaczniki = (rz.poswiata and kol(rz.poswiata, "~") or " ")
                      .. (rz.splugawiony and kol(KP.splug, "!") or " ")
                      .. (rz.legenda and kol(KP.legenda, "*") or " ")
    local prawa = znaczniki
    if szerDopisku > 0 then
      local d = (rz.kategoria ~= "ziola" and rz.dopisek) or ""
      prawa = prawa .. " " .. kol(KP.dopisek, W.pole(d, szerDopisku))
    end
    if szerLiczby > 0 then
      local l = liczbaTekst(rz)
      prawa = prawa .. " " .. kol(KP.liczba, powtorz(" ", szerLiczby - W.dlugosc(l)) .. l)
    end

    local szerNazwy = cw - PRAWE - 1
    local nazwa = rz.nazwa
    local kolorNazwy = rz.kolor or KP.nazwa
    if rz.kategoria == "ziola" and rz.dopisek then
      -- gatunek na pierwszym planie, nazwa z gry w nawiasie
      nazwa = rz.dopisek .. " (" .. rz.nazwa .. ")"
      kolorNazwy = rz.trujace and KP.trujace or KP.gatunek
    elseif rz.kategoria == "ziola" then
      kolorNazwy = KP.nazwa
    end
    local linie = polam(nazwa, szerNazwy)
    for i, l in ipairs(linie) do
      local wciecie = (i == 1) and "" or "  "
      local tekst = wciecie .. kol(kolorNazwy, l)
      local dl = W.dlugosc(wciecie) + W.dlugosc(l)
      if i == 1 then
        tekst = tekst .. powtorz(" ", math.max(szerNazwy - dl, 0) + 1) .. prawa
        dl = math.max(szerNazwy, dl) + 1 + PRAWE
      end
      wiersze[#wiersze + 1] = { tekst = tekst, dl = dl }
    end
  end
  wiersze[#wiersze + 1] = { tekst = "", dl = 0 }
  return wiersze
end

-- Uklada bloki kategorii w kolumnach: kazdy nastepny blok idzie do
-- najkrotszej kolumny. Zwraca liste kolumn (lista wierszy) i szerokosc kolumny.
local function ukladKolumn(bloki, wn)
  local ncol = math.max(1, math.floor((wn + 2) / (P.KOLUMNA_MIN + 2)))
  if ncol > #bloki then ncol = math.max(#bloki, 1) end
  local cw = math.floor((wn - 2 * (ncol - 1)) / ncol)
  local kolumny = {}
  for i = 1, ncol do kolumny[i] = {} end
  for _, b in ipairs(bloki) do
    local naj, najIle = 1, #kolumny[1]
    for i = 2, ncol do
      if #kolumny[i] < najIle then naj, najIle = i, #kolumny[i] end
    end
    for _, w in ipairs(b(cw)) do kolumny[naj][#kolumny[naj] + 1] = w end
  end
  return kolumny, cw
end

-- Rysuje caly pojemnik. 'r' to wynik P.rozbierz.
function P.pokaz(r)
  local S = P.szerokosc()
  local wn = S - 6

  -- pogrupuj
  local wgKategorii = {}
  for _, rz in ipairs(r.rzeczy) do
    wgKategorii[rz.kategoria] = wgKategorii[rz.kategoria] or {}
    table.insert(wgKategorii[rz.kategoria], rz)
  end
  local bloki = {}
  for _, k in ipairs(P.KATEGORIE) do
    local lista = wgKategorii[k.id]
    if lista then
      bloki[#bloki + 1] = function(cw) return blokKategorii(k, lista, cw) end
    end
  end

  local linie = rysujGore(S, r, #r.rzeczy)

  if #bloki == 0 then
    local t = "pusto"
    local lewy = math.floor((wn - #t) / 2)
    linie[#linie + 1] = wierszKorpusu(S, powtorz(" ", lewy) .. kol(P.KP.liczba, t), lewy + #t)
  else
    local kolumny, cw = ukladKolumn(bloki, wn)
    local wysokosc = 0
    for _, k in ipairs(kolumny) do if #k > wysokosc then wysokosc = #k end end
    -- ostatni pusty wiersz bloku nie musi zamykac rysunku
    if wysokosc > 0 then
      local wszystkiePuste = true
      for _, k in ipairs(kolumny) do
        if k[wysokosc] and k[wysokosc].dl > 0 then wszystkiePuste = false end
      end
      if wszystkiePuste then wysokosc = wysokosc - 1 end
    end
    for y = 1, wysokosc do
      local czesci, dl = {}, 0
      for i, k in ipairs(kolumny) do
        local w = k[y] or { tekst = "", dl = 0 }
        local tekst = w.tekst .. powtorz(" ", math.max(cw - w.dl, 0))
        if i < #kolumny then tekst = tekst .. "  " end
        czesci[#czesci + 1] = tekst
        dl = dl + cw + (i < #kolumny and 2 or 0)
      end
      linie[#linie + 1] = wierszKorpusu(S, table.concat(czesci), dl)
    end
  end

  linie[#linie + 1] = wierszKorpusu(S, "", 0)
  for _, l in ipairs(rysujDol(S)) do linie[#linie + 1] = l end

  cecho("\n" .. table.concat(linie, "\n") .. "\n")
end

-- ===========================================================================
-- Trigger i komendy
-- ===========================================================================

P.ustawienia = { surowe = false }
P.ostatni = nil
P.licznik = { pokazane = 0, rzeczy = 0, nierozpoznane = 0 }

-- ---------------------------------------------------------------------------
-- Pojemnik w KILKU LINIACH. Gra dzieli zawartosc na kategorie, kazda w osobnej
-- linii (log 17.09.2026, ofiarna potezna urna = skrzynia gildii, 28 zbroi
-- i 30 broni; skrzynia z 12.09: jedzenie / mikstury / pojemniki / przedmioty):
--
--   Ofiarna potezna urna zawiera nastepujace zbroje: A, B i C.
--   Dodatkowo w srodku widzisz bronie: D, E i F.
--   Oprocz tego wewnatrz zauwazasz pojemniki: G i H.
--   We wnetrzu spostrzegasz przedmioty: I, J i K.
--   Ponadto dostrzegasz przedmioty: L i M.
--
-- Wstep kazdej kolejnej linii gra SKLADA z czesci - przyslowek (Dodatkowo /
-- Oprocz tego / Ponadto / We wnetrzu), miejsce (w srodku / wewnatrz / nic;
-- dla blatu: polozone / na wierzchu / na niej), czasownik (widzisz /
-- zauwazasz / spostrzegasz / dostrzegasz, bywa "spostrzegasz tez"). Do 20.09
-- modul znal trzy zestawienia z jednego logu i piata linia skrzyni
-- w posiadlosci ("Ponadto dostrzegasz przedmioty: 54 metalowe gwozdzie, ...",
-- 20 rzeczy) zostawala surowa pod rysunkiem. Teraz linie poznaje sie po
-- CZASOWNIKU przed "<kategoria>:" - wstep dowolny (P.rozbierzKontynuacje),
-- slownik czasownikow i miejsc jest ten sam, ktory zna trigger "Skrzynie"
-- paczki warlock_scripts (warlock_scripts.xml).
--
-- Do 17.09 rysunek powstawal z PIERWSZEJ linii, a reszta zostawala pod nim
-- surowa. Teraz pierwsza linia otwiera rysunek "w oczekiwaniu", kazda linia
-- kontynuacji dopisuje swoje rzeczy (z wlasna wskazowka kategorii) i wszystkie
-- sa kasowane z ekranu; rysunek powstaje po P.OKNO_MS ciszy (tempTimer) - gra
-- wysyla je jedna porcja. Poza Mudletem (testy) konczy P.dokoncz().
P.OKNO_MS = 400
P.CZASOWNIKI = { widzisz = true, zauwazasz = true, spostrzegasz = true, dostrzegasz = true }
P.oczekuje = nil        -- { r = rekord, linii = n }

-- "Oprocz tego wewnatrz zauwazasz pojemniki: A i B." -> "pojemniki", "A i B"
-- Warunki: wielka litera na poczatku, 1-4 slowa wstepu ("Oprocz tego na
-- wierzchu"), czasownik z listy, ewentualne "tez", jedno slowo kategorii,
-- dwukropek. Inaczej nil.
function P.rozbierzKontynuacje(linia)
  local tekst = txt.clean(linia or ""):gsub("^[>%s]+", "")
  local przed, lista = tekst:match("^(%u[%l%s]-):%s*(.+)$")
  if not przed then return nil end
  local slowa = {}
  for s in przed:gmatch("%S+") do slowa[#slowa + 1] = s end
  local n = #slowa
  if n < 2 then return nil end
  local i = n - 1
  if slowa[i] == "tez" then i = i - 1 end
  if i < 1 or i > 5 or not P.CZASOWNIKI[slowa[i]] then return nil end
  return txt.norm(slowa[n]), (lista:gsub("%.%s*$", ""))
end
local idOkna = nil

local function zapomnijTimer(id)
  local lista = wl.ids and wl.ids.timers
  if not lista then return end
  for i = #lista, 1, -1 do
    if lista[i] == id then table.remove(lista, i); break end
  end
end

local function skasujLinie()
  if P.ustawienia.surowe then return end
  local del = rawget(_G, "deleteLine")
  if type(del) == "function" then pcall(del) end
end

-- Rysuje to, co czeka. Zwraca rekord albo nil.
function P.dokoncz()
  if idOkna then
    pcall(killTimer, tostring(idOkna))
    zapomnijTimer(idOkna)
    idOkna = nil
  end
  local o = P.oczekuje
  P.oczekuje = nil
  if not o then return nil end
  local r = o.r
  P.ostatni = r
  -- sloiki.lua: rysunek sloika to autorytatywny stan jego licznika
  local S = rawget(wl, "sloiki")
  if S and S.zPojemnika then pcall(S.zPojemnika, r) end
  P.licznik.pokazane = P.licznik.pokazane + 1
  P.licznik.rzeczy = P.licznik.rzeczy + #r.rzeczy
  P.licznik.nierozpoznane = P.licznik.nierozpoznane + r.nierozpoznane
  P.pokaz(r)
  return r
end

local function odswiezOkno()
  local t = rawget(_G, "tempTimer")
  if type(t) ~= "function" then return end
  if idOkna then
    pcall(killTimer, tostring(idOkna))
    zapomnijTimer(idOkna)
  end
  idOkna = wl.remember("timers", t(P.OKNO_MS / 1000, function()
    idOkna = nil
    P.dokoncz()
  end))
end

-- Pierwsza linia ("X zawiera ..." / "Na X leza ...") - otwiera oczekiwanie.
-- Gdy poprzedni pojemnik jeszcze czeka, najpierw go rysujemy.
function P.zLinii(pojemnik, tresc, opcje)
  if P.oczekuje then P.dokoncz() end
  local r = P.rozbierz(pojemnik, tresc, opcje)
  P.oczekuje = { r = r, linii = 1 }
  skasujLinie()
  odswiezOkno()
  return r
end

-- Linia kontynuacji ("Dodatkowo w srodku widzisz bronie: ...") - doklada
-- rzeczy do czekajacego pojemnika. Bez czekajacego to zwykla linia gry
-- (moze dotyczyc pojemnika, ktorego wzorzec nie zna) - zostawiamy ja.
function P.zKontynuacji(linia)
  if not P.oczekuje then return false end
  local wskazowka, lista = P.rozbierzKontynuacje(linia)
  if not wskazowka then return false end
  local r = P.oczekuje.r
  for _, kawalek in ipairs(lup.rozdziel(lista)) do
    if txt.trim(kawalek) ~= "" then
      local rz = P.rzecz(kawalek, wskazowka)
      r.rzeczy[#r.rzeczy + 1] = rz
      if rz.kategoria == "inne" and rz.skad == nil then r.nierozpoznane = r.nierozpoznane + 1 end
    end
  end
  P.oczekuje.linii = P.oczekuje.linii + 1
  skasujLinie()
  odswiezOkno()
  return true
end

local POJEMNIKI_WZORZEC = table.concat(P.POJEMNIKI, "|")

-- Czyta linie i rysuje - obserwator (nic nie wysyla). Trigger paczki
-- "plecaki" na tej samej linii jest wylaczany nizej, zeby nie bylo dwoch
-- rysunkow. Dwa wzorce: po rzeczowniku pojemnika (forma bez kategorii)
-- i po "nastepujace <kategoria>:" (dowolny pojemnik, takze w liczbie mnogiej:
-- "zawieraja"). Linia kufra pasuje do obu - bramka rdzenia po numerze
-- i tresci linii odpala kod raz. Tresc jest zawsze OSTATNIA grupa.
local spec = {
  path = "/nowe/plecak/zawiera", name = "plecak-zawiera", active = true,
  obserwator = true,
  patterns = {
    { "regex", "^[> ]*(.*(" .. POJEMNIKI_WZORZEC .. ")) zawiera (.+)\\.$" },
    { "regex", "^[> ]*(.+) (?:zawiera|zawieraja) (nastepujace [a-z]+: .+)\\.$" },
  },
  sample = "Otwarty skorzany mocny plecak zawiera wiele srebrnych monet, wiele zlotych monet i trzy platynowe monety.",
  code = function() P.zLinii(matches[2], matches[#matches]) end,
}
if wl.checkConflicts(spec) then wl.trigger(spec) end

-- Blat zamiast wnetrza: "Na wielkiej hubie leza nastepujace jedzenie: ..."
-- (gildia, log 18.09.2026). Tylko z "nastepujace" - "Na ziemi lezy ..."
-- to nie pojemnik.
local specBlatu = {
  path = "/nowe/plecak/lezy", name = "plecak-lezy", active = true,
  obserwator = true,
  patterns = { { "regex", "^[> ]*Na (.+) (?:leza|lezy) (nastepujace [a-z]+: .+)\\.$" } },
  sample = "Na wielkiej hubie leza nastepujace jedzenie: czaszka czarnotrupa, 23 krwiste kawalki miesa jelenia, 21 krwistych kawalkow miesa borsuka, 54 krwiste kawalki miesa losia, piec krwistych kawalkow miesa lisa, 47 krwistych kawalkow miesa dzika, krwisty kawalek miesa wiewiorki, dwa krwiste kawalki miesa wilka, szesc krwistych kawalkow miesa kuny i krwisty kawalek miesa jeza.",
  code = function() P.zLinii(matches[2], matches[3], { powierzchnia = true }) end,
}
if wl.checkConflicts(specBlatu) then wl.trigger(specBlatu) end

-- Kolejne kategorie tej samej zawartosci (patrz P.rozbierzKontynuacje).
-- Obserwator: czyta i kasuje linie z ekranu tylko wtedy, gdy czeka rysunek -
-- dlatego wzorzec moze byc szeroki (wstep dowolny, czasownik z listy).
local specKontynuacji = {
  path = "/nowe/plecak/zawiera-dalej", name = "plecak-zawiera-dalej", active = true,
  obserwator = true,
  patterns = {
    { "regex", "^[> ]*[A-Z][a-z ]+ (?:widzisz|zauwazasz|spostrzegasz|dostrzegasz) [a-z ]+: .+\\.$" },
  },
  sample = "Ponadto dostrzegasz przedmioty: 54 metalowe gwozdzie, cztery niewielkie okragle wegielki, trzy plaskie kamienne miseczki, dziesiec niewielkich czarnych brylek wegla drzewnego, szesc flakonikow, dwie dlugie srebrne lyzki, szesc gruboziarnistych bialych proszkow, niewielki alchemiczny palnik, niewielki alchemiczny zakraplacz, niewielki zelazny mozdzierz, 30 gladkich wielobarwnych krysztalow, 13 bialych sypkich proszkow, drobna pogieta kartka, drobna biala kartka, mala pogieta kartka, 30 czarnych grudek smoly, delikatne biale krysztalki, trzy mgliste szmaragdowe krysztaly, 25 przezroczystych teczowych krysztalow i ogromny stos splugawionych symboli.",
  code = function() P.zKontynuacji(rawget(_G, "line") or "") end,
}
if wl.checkConflicts(specKontynuacji) then wl.trigger(specKontynuacji) end

-- Aliasy starego skryptu "Pojemniki" (/oslo, /owor) - te same slowa, ale
-- teraz tylko wysylaja "ob ..."; rysunek robi trigger wyzej.
wl.komenda{
  komenda = "/oslo", regex = "^/oslo$", sample = "/oslo",
  grupa = "zielarstwo", opis = "ob sloik - zawartosc sloika z gatunkami ziol",
  code = function() send("ob sloik") end,
}
wl.komenda{
  komenda = "/owor", regex = "^/owor$", sample = "/owor",
  grupa = "zielarstwo", opis = "ob woreczek - zawartosc woreczka z gatunkami ziol",
  code = function() send("ob woreczek") end,
}

wl.komenda{
  komenda = "wl plecak", regex = "^wl plecak$", sample = "wl plecak",
  grupa = "diagnostyka", opis = "rysunek pojemnika: szerokosc, liczniki, co nie zostalo rozpoznane",
  podkomendy = {
    { "wl plecak surowe",        "zostawia oryginalna linie gry nad rysunkiem (przelacznik)" },
    { "wl plecak test",          "rysuje ostatni pojemnik jeszcze raz (do ogladania kolorow)" },
    { "wl plecak dokoncz",       "rysuje pojemnik, ktory czeka na dalsze linie (gdyby nie doszly)" },
    { "wl plecak szerokosc [N]", "wymusza szerokosc rysunku (80-160); 'auto' wraca do liczenia z okna" },
  },
  code = function()
    wl.info(string.format("plecak: rysunek %d znakow (%s); pokazane %d pojemnikow, %d rzeczy, %d nierozpoznanych; surowa linia: %s",
                          P.szerokosc(), P.skadSzerokosc(),
                          P.licznik.pokazane, P.licznik.rzeczy, P.licznik.nierozpoznane,
                          P.ustawienia.surowe and "zostaje" or "kasowana"))
    if P.ostatni then
      cecho("\n    ostatni: " .. P.ostatni.pojemnik .. " (" .. #P.ostatni.rzeczy .. " rzeczy)")
      for _, rz in ipairs(P.ostatni.rzeczy) do
        if rz.kategoria == "inne" and rz.skad == nil then
          cecho("\n      nierozpoznane: " .. rz.nazwa)
        end
      end
    end
    cecho("\n    trigger paczki 'plecaki': " .. (P.wylaczonoPaczke and "wylaczony na te sesje" or "nie ruszany")
          .. "; stary skrypt Pojemniki: " .. (P.uspionoPojemniki and "aliasy zdjete" or "nie bylo go") .. "\n")
  end,
}
wl.komenda{
  komenda = "wl plecak surowe", regex = "^wl plecak surowe$", sample = "wl plecak surowe",
  grupa = "diagnostyka", opis = "przelacza: zostawiac oryginalna linie gry nad rysunkiem", ukryta = true,
  code = function()
    P.ustawienia.surowe = not P.ustawienia.surowe
    wl.info("plecak: oryginalna linia gry " .. (P.ustawienia.surowe and "zostaje na ekranie" or "jest kasowana"))
  end,
}
wl.komenda{
  komenda = "wl plecak szerokosc [N]", regex = "^wl plecak szerokosc (\S+)$", sample = "wl plecak szerokosc 99",
  grupa = "diagnostyka", opis = "wymusza szerokosc rysunku pojemnika", ukryta = true,
  code = function()
    local arg = txt.norm(matches[2])
    if arg == "auto" then
      ustaw("szerokosc", "")
      wl.info("plecak: szerokosc liczona z okna - teraz " .. P.szerokosc() .. " (" .. P.skadSzerokosc() .. ")")
      return
    end
    local n = tonumber(arg)
    if not n or n < P.MIN_SZEROKOSC or n > P.MAX_SZEROKOSC then
      wl.info("plecak: podaj liczbe od " .. P.MIN_SZEROKOSC .. " do " .. P.MAX_SZEROKOSC .. " albo 'auto'")
      return
    end
    ustaw("szerokosc", math.floor(n))
    wl.info("plecak: szerokosc " .. math.floor(n) .. " zapamietana")
    if P.ostatni then P.pokaz(P.ostatni) end
  end,
}
wl.komenda{
  komenda = "wl plecak test", regex = "^wl plecak test$", sample = "wl plecak test",
  grupa = "diagnostyka", opis = "rysuje ostatni pojemnik jeszcze raz", ukryta = true,
  code = function()
    if not P.ostatni then wl.info("plecak: jeszcze nic nie pokazalem - wpisz: ob plecak") return end
    P.pokaz(P.ostatni)
  end,
}
wl.komenda{
  komenda = "wl plecak dokoncz", regex = "^wl plecak dokoncz$", sample = "wl plecak dokoncz",
  grupa = "diagnostyka", opis = "rysuje pojemnik czekajacy na dalsze linie", ukryta = true,
  code = function()
    if not P.dokoncz() then wl.info("plecak: nic nie czeka na dokonczenie") end
  end,
}

-- ===========================================================================
-- Start: przejecie po paczce i po starym skrypcie
-- ===========================================================================

do
  local dis = rawget(_G, "disableTrigger")
  if type(dis) == "function" then
    local ok = pcall(dis, "plecaki")
    P.wylaczonoPaczke = ok
  end
  local Poj = rawget(_G, "Poj")
  if type(Poj) == "table" then
    for _, id in ipairs(Poj._aliases or {}) do pcall(killAlias, tostring(id)) end
    Poj._aliases = {}
    Poj.enabled = false
    P.uspionoPojemniki = true
  end
end

end
