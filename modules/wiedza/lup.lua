-- ---------------------------------------------------------------------------
-- modules/wiedza/lup.lua - rozbior komunikatow o lupie (wl.lup).
--
-- Czyste funkcje, zero triggerow i zero zapisu.
--
-- JAK W WARLOCKU TRAFIA SIE DO LUPU - wyjasnione przez gracza, bo z samych
-- komunikatow wychodzil falszywy obraz. Sa trzy drogi i kazda mowi co innego:
--
-- 1. WYCIAGNIECIE Z CIALA WLASNORECZNIE ("wez X z ciala").
--
--      Bierzesz cztery splugawione symbole z ciala cuchnacego lysego orka.
--
--    To jest sygnal WARTOSCI: gracz wzial to swiadomie. W praktyce monety,
--    symbole i krysztaly.
--
-- 2. CIALO ROZKLADA SIE SAMO, a rzeczy z niego trafiaja na ziemie.
--
--      Cialo cuchnacego dlugorekiego orka rozklada sie, pozostawiajac po sobie
--      smetne resztki, w postaci rogatego ciezkiego helmu, ... i czarnej
--      ciezkiej szabli.
--
--    UWAGA na interpretacje: jesli cos dotrwalo do rozkladu, to zwykle dlatego,
--    ze nie bylo warte zabierania - ALBO dlatego, ze gracz nie wiedzial, ze
--    warto. Dlatego to nie jest ranking wartosci, tylko PELNY SPIS tego, co
--    mob przy sobie nosil. I wlasnie dlatego warto go zapisywac: zeby nastepnym
--    razem wiedziec, co z tego moba w ogole da sie wyciagnac.
--
-- 3. RYTUAL POGRZEBOWY - postac gracza odprawia go co jakis czas. Cialo znika,
--    a rzeczy trafiaja na ziemie.
--
--      Z namaszczeniem zaczynasz pradawny rytual pogrzebowy. Wonnymi olejkami
--      nacierasz cialo wyrosnietego pobliznionego goblina rownoczesnie
--      proszac Graama ... az w koncu znika.
--
--    Rytual NIE WYPISUJE listy rzeczy. Jedynym sladem jest pozniejsze
--    "Bierzesz <cos>." z ziemi - bez zrodla. Dlatego zapamietujemy, czyje
--    cialo wlasnie zniknelo, i probujemy dopiac do niego to, co podniesiono
--    (patrz wl.zbrojownia). Tak wlasnie wraca do bazy ekwipunek bossa.
--
-- Czwarty komunikat wyglada podobnie, ale lupem NIE JEST:
--
--      Bierzesz czarny kolczasty napiersnik z otwartego skorzanego plecaka.
--
--    To tylko przekladanie rzeczy we wlasnym plecaku.
--
-- PULAPKA: zdanie rytualu pogrzebowego tez zawiera "z ciala <mob>":
--   "...proszac Graama by ten przyjal ducha wydostajacego sie z ciala
--    wyrosnietego pobliznionego goblina..."
-- Dlatego wzorzec musi byc zakotwiczony na poczatku linii, na "Bierzesz".
--
-- ODMIANA. Przedmioty w komunikacie o rozkladzie sa w DOPELNIACZU
-- ("rogatego ciezkiego helmu"), a w katalogu, ktory buduje "ocen", stoja
-- w MIANOWNIKU ("rogaty ciezki helm"). Zeby jedno dalo sie polaczyc z drugim,
-- liczymy dla obu ten sam RDZEN: pierwsze trzy znaki kazdego slowa. Sprawdzone
-- na materiale z gry - dla wszystkich 13 rodzajow rozkladu obie formy daja ten
-- sam rdzen. Rdzen sluzy tylko do wyszukania kandydatow; ostateczna decyzje
-- podejmuje porownanie slowo po slowie (wl.lup.toSamo).
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/wiedza/lup.lua wymaga wl.txt")

local lup = {}
wl.lup = lup

-- ===========================================================================
-- Odmiana: rdzen i porownanie
-- ===========================================================================

local ZNAKOW_RDZENIA = 3

-- "rogatego ciezkiego helmu"  ->  "rog cie hel"
-- "rogaty ciezki helm"        ->  "rog cie hel"
function lup.rdzen(nazwa)
  local czesci = {}
  for slowo in wl.txt.norm(nazwa):gmatch("%S+") do
    czesci[#czesci + 1] = slowo:sub(1, ZNAKOW_RDZENIA)
  end
  return table.concat(czesci, " ")
end

-- Czy to ten sam przedmiot, tylko w innym przypadku?
--
-- Slowo po slowie: dwa slowa uznajemy za te sama formy, gdy maja wspolny
-- poczatek dlugosci co najmniej (dlugosc krotszego minus 3), ale nie mniej
-- niz 3 znaki. "helmu"/"helm" -> wspolne "helm"; "rogatego"/"rogaty" ->
-- wspolne "rogat"; "miecza"/"tarcza" -> nic wspolnego.
local function slowaZgodne(a, b)
  local minimum = math.max(3, math.min(#a, #b) - 3)
  local wspolne = 0
  for i = 1, math.min(#a, #b) do
    if a:sub(i, i) ~= b:sub(i, i) then break end
    wspolne = i
  end
  return wspolne >= minimum
end

function lup.toSamo(a, b)
  local sa, sb = {}, {}
  for w in wl.txt.norm(a):gmatch("%S+") do sa[#sa + 1] = w end
  for w in wl.txt.norm(b):gmatch("%S+") do sb[#sb + 1] = w end
  if #sa == 0 or #sa ~= #sb then return false end
  for i = 1, #sa do
    if not slowaZgodne(sa[i], sb[i]) then return false end
  end
  return true
end

-- ===========================================================================
-- Gatunek moba
-- ===========================================================================
-- Warlock indywidualizuje moby przymiotnikami: w sesji z 14.09.2026 na 162
-- zabicia przypadlo 98 ROZNYCH pelnych nazw, a gatunkow bylo dziewiec.
-- Baza szukajaca po pelnej nazwie rozpoznaje wiec moba prawie nigdy.
--
-- Gatunek to OSTATNIE slowo nazwy. Sprawdzone recznie na wszystkich 98 nazwach:
-- "splugawionego" i "piekielnego" wchodza PRZED slowo gatunkowe, wiec nie ma
-- wyjatku od tej reguly.
--
-- Nazwa przychodzi w bierniku ("Zabiles <mob>") albo dopelniaczu ("z ciala
-- <mob>"). Dla mobow zywotnych obie formy sa takie same; dla nieozywionych
-- roznia sie jedna koncowa samogloska ("szkielet"/"szkieletu", "widmo"/"widma").
-- Dlatego zdejmujemy JEDNA koncowa samogloske.
--
-- NIE liczymy tego przez lup.rdzen. Rdzen ucina slowo do trzech znakow,
-- a "hobgoblina" i "hobgobora" maja te same trzy pierwsze znaki ("hob").
-- Zmierzone na logu z 14.09.2026: to 90 ze 162 zabic - ponad polowa sesji
-- trafilaby do jednego worka, mimo ze te dwa gatunki nie maja ANI JEDNEJ
-- wspolnej czesci wyposazenia (hobgoblin nosi skorzana koszule i wlocznie,
-- hobgobor mosiezny helm i kirys). Tak samo lup.toSamo, ktore dla tej pary
-- zwraca true - wspolny przedrostek "hobgob" ma 6 znakow przy progu 5.
--
-- Klucz gatunkowy porownuje slowa DOKLADNIE, po zdjeciu jednej koncowki.
--
-- MIANOWNIK (od 15.09.2026). Linie walki ("<Mob> wyprowadza ciecie ...",
-- modules/walka.lua) i wynik "ocen <mob>" podaja moba w MIANOWNIKU. Dla
-- mobow zywotnych mianownik to biernik bez koncowego "a" ("minotaur" /
-- "minotaura"), wiec ta sama regula daje ten sam klucz. Zmierzone na
-- wszystkich 13 logach w profilu (79 116 linii): 30 gatunkow w mianowniku,
-- 28 w bierniku, klucz rozny tylko dla dwu:
--   * "ozywieniec" / "ozywienca" - ruchome "e" w przyrostku -ec;
--   * "karzel" / "karla" - ruchome "e" i rz->r naraz.
--   Obie to REGULARNA odmiana polskich rzeczownikow meskich z ruchomym "e"
--   w ostatniej sylabie (po zdjeciu ogonkow):
--     "-rzec" / "-rzel"  ->  "-rc" / "-rl"   medrzec/medrca, starzec/starca,
--                                            dworzec/dworca, karzel/karla,
--                                            orzel/orla
--     "-iec"             ->  "-c"            ozywieniec/ozywienca, jeniec/jenca,
--                                            kupiec/kupca, chlopiec/chlopca
--     "-ec"              ->  "-c"            wisielec/wisielca, strzelec/strzelca
--   Innych koncowek ("-el", "-ek") NIE ruszamy: przyjaciel/przyjaciela,
--   fotel/fotela nie traca "e", wiec regula bylaby zgadywaniem.
--   Zadne slowo z biernika ani dopelniacza nie konczy sie na "-ec" / "-rzel"
--   (sprawdzone na 575 wierszach prawdziwej bazy i na wszystkich logach),
--   wiec reguly nie ruszaja kluczy juz zapisanych. Zmierzony zysk: karzel to
--   205 linii walki i 31 zabic, ozywieniec 150 linii i 11 zabic.

local SAMOGLOSKI = { a = true, e = true, i = true, o = true, u = true, y = true }

function lup.gatunek(nazwa)
  local n = wl.txt.norm(nazwa)
  if n == "" then return "" end
  local ostatnie = n:match("(%S+)%s*$") or n
  if #ostatnie >= 4 and SAMOGLOSKI[ostatnie:sub(-1)] then
    return ostatnie:sub(1, #ostatnie - 1)
  end
  -- mianownik z ruchomym "e" (patrz komentarz wyzej)
  local koncowka = ostatnie:sub(-4)
  if #ostatnie >= 6 and (koncowka == "rzec" or koncowka == "rzel") then
    return ostatnie:sub(1, #ostatnie - 4) .. "r" .. ostatnie:sub(-1)
  end
  if #ostatnie >= 6 and ostatnie:sub(-3) == "iec" then
    return ostatnie:sub(1, #ostatnie - 3) .. "c"
  end
  if #ostatnie >= 5 and ostatnie:sub(-2) == "ec" then
    return ostatnie:sub(1, #ostatnie - 2) .. "c"
  end
  return ostatnie
end

-- ===========================================================================
-- Podzial wyliczenia przedmiotow
-- ===========================================================================
-- "A, B, C i D"  ->  { A, B, C, D }
--
-- Ostatni element gra dokleja przez " i ". Tniemy po przecinkach, a potem
-- ostatni kawalek jeszcze po " i " - ale TYLKO raz i tylko na koncu, bo " i "
-- potrafi wystapic w srodku nazwy.

function lup.rozdziel(tekst)
  local out = {}
  for _, kawalek in ipairs(wl.txt.split(tekst, ",")) do
    out[#out + 1] = kawalek
  end
  if #out > 0 then
    local ostatni = out[#out]
    local a, b = ostatni:match("^(.-)%s+i%s+(.+)$")
    if a then
      out[#out] = wl.txt.trim(a)
      out[#out + 1] = wl.txt.trim(b)
    end
  end
  return out
end

-- ===========================================================================
-- Rozbior linii
-- ===========================================================================
-- Zwraca nil, gdy linia nie jest komunikatem o lupie. Inaczej rekord:
--   rodzaj    "rozklad" | "rozklad-pusty" | "cialo" | "ziemia"
--             | "pojemnik" (wlasny plecak) | "skrzynia" (pojemnik swiata)
--             | "rytual"
--   zrodlo    nazwa moba (dla "rozklad", "rozklad-pusty", "cialo", "rytual")
--   pojemnik  nazwa pojemnika (dla "pojemnik" i "skrzynia")
--   rzeczy    lista nazw przedmiotow

-- Czy fraza po "z " nazywa pojemnik, a jesli tak - czyj?
--
-- Lista jest CELOWO krotka: sa w niej wylacznie rzeczowniki, ktore naprawde
-- padly w logach (plecak, skrzynia, urna). Dopisywanie "typowych" pojemnikow
-- byloby zgadywaniem brzmienia komunikatow, a tego w tym projekcie nie robimy.
-- Nierozpoznany pojemnik zwraca nil i linia idzie dalej, do przypadku "ziemia".
local POJEMNIKI = {
  { rdzen = "plecak", rodzaj = "pojemnik" },   -- wlasny - przekladanie
  { rdzen = "woz",    rodzaj = "pojemnik" },   -- wlasny woz: bale, skaly (log 2026-10-07#10-32-27)
  { rdzen = "skrzyn", rodzaj = "skrzynia" },   -- swiata - prawdziwe nabycie
  { rdzen = "urn",    rodzaj = "skrzynia" },
}

function lup.rodzajPojemnika(fraza)
  -- Zaprzegniety woz nazywa sie dalej: "z prostego drewnianego wozu
  -- ZAPRZEGNIETEGO W wlochatego krepego kuca" - ostatnie slowo to kuc, nie
  -- woz. Bez tego odciecia bale z wozu szly do katalogu jako znalezione na
  -- ziemi, z nazwa wozu i kuca doklejona do nazwy bala (07.10.2026).
  local f = wl.txt.norm(fraza):gsub("%s+zaprzegniet%a*%s+w%s+.+$", "")
  local ostatnie = f:match("(%S+)%s*$")
  if not ostatnie then return nil end
  for _, p in ipairs(POJEMNIKI) do
    if ostatnie:sub(1, #p.rdzen) == p.rdzen then return p.rodzaj end
  end
  return nil
end

function lup.linia(tekst)
  local l = wl.txt.clean(tekst):gsub("^[>%s]+", "")
  if l == "" then return nil end
  -- "Bierzesz zamach i z calej sily rabiesz w drzewo, utwierdzajac w nim
  -- ostrze ..." to zamach przy scinaniu drzewa, nie podniesienie - do 07.10
  -- szly z niego do katalogu dwie "rzeczy" na kazda lokacje (8 wierszy).
  if l:find("^Bierzesz zamach") then return nil end

  -- 0. Rytual pogrzebowy. Nie wypisuje rzeczy - podaje tylko, czyje cialo
  --    znika. To jedyny slad, po ktorym da sie pozniej rozpoznac, czyj jest
  --    ekwipunek podniesiony z ziemi.
  local pochowany = l:match("Wonnymi olejkami nacierasz cialo%s+(.-)%s+rownoczesnie proszac")
  if pochowany then
    return { rodzaj = "rytual", zrodlo = pochowany, rzeczy = {} }
  end

  -- 1. Rozklad ciala - pelny spis tego, co mob nosil.
  local mob, lista = l:match(
    "^Cialo%s+(.-)%s+rozklada sie, pozostawiajac po sobie smetne resztki, w postaci%s+(.+)%.$")
  if mob then
    return { rodzaj = "rozklad", zrodlo = mob, rzeczy = lup.rozdziel(lista) }
  end

  -- 1b. Rozklad ciala, ale mob nic nie nosil. To TEZ jest wiedza: nastepnym
  --     razem nie ma na co czekac ani czego szukac na ziemi. W sesji z 14.09
  --     dziewiec zdarzen na 84 (11%) - same bestie: piekielny ogar, nietoperz.
  --     Bez tego przypadku lup.linia zwracala nil i zdarzenie przepadalo.
  local pusty = l:match(
    "^Cialo%s+(.-)%s+rozklada sie, pozostawiajac po sobie tylko smetne resztki%.$")
  if pusty then
    return { rodzaj = "rozklad-pusty", zrodlo = pusty, rzeczy = {} }
  end

  -- 2. Lup z ciala. Kotwica na "Bierzesz" jest tu konieczna: zdanie rytualu
  --    pogrzebowego takze zawiera "z ciala <mob>".
  local co, kto = l:match("^Bierzesz%s+(.+)%s+z ciala%s+(.+)%.$")
  if co then
    return { rodzaj = "cialo", zrodlo = kto, rzeczy = lup.rozdziel(co) }
  end

  -- 3. Z pojemnika. Trzeba tu rozroznic dwie rzeczy, ktore wygladaja tak samo:
  --
  --    a) WLASNY PLECAK - przekladanie, nie lup. Ignorujemy.
  --    b) POJEMNIK SWIATA (skrzynia, urna) - to JEST nabycie rzeczy, tylko
  --       zrodlem nie jest mob. Musi trafic do bazy, ale NIE WOLNO go puscic
  --       sciezka "ziemia", bo ta dopina rzeczy do swiezo pochowanego moba
  --       (zbrojownia.lua, okno rytualu) i przypisalaby lup ze skrzyni
  --       przypadkowemu trupowi.
  --
  --    Stary wzorzec znal wylacznie "z otwartego" (rodzaj meski/nijaki), wiec:
  --      - "z otwartej masywnej skrzyni" spadalo do przypadku 4 ("ziemia"),
  --      - "z ofiarnej poteznej urny" tez - i poniewaz nie ma tam przecinka
  --        ani samodzielnego " i ", lup.rozdziel niczego nie odcinal, przez co
  --        do katalogu szla nazwa "lodowa kunsztowna pawez otoczona delikatna
  --        szara poswiata z ofiarnej poteznej urny" razem z nazwa urny.
  --      W logu z 14.09 uratowaly nas monety (odsiewa je lup.czyMonety), ale
  --      z urny wypadla pawez - czyli prawdziwy przedmiot.
  local coP, pojemnik = l:match("^Bierzesz%s+(.+)%s+z%s+(.+)%.$")
  if coP then
    local rodzaj = lup.rodzajPojemnika(pojemnik)
    if rodzaj then
      -- "otwartego"/"otwartej" to stan pojemnika, nie czesc jego nazwy.
      pojemnik = pojemnik:gsub("^otwarte[gj]o?%s+", "")
      return { rodzaj = rodzaj, pojemnik = pojemnik, rzeczy = lup.rozdziel(coP) }
    end
  end

  -- 4. Podniesione z ziemi. Zrodla nie znamy, ale lokacje owszem.
  local coZ = l:match("^Bierzesz%s+(.+)%.$")
  if coZ then
    return { rodzaj = "ziemia", rzeczy = lup.rozdziel(coZ) }
  end

  return nil
end

-- ===========================================================================
-- Liczebniki
-- ===========================================================================
-- Gra pisze ilosc slownie ("cztery splugawione symbole") albo cyfra
-- ("29 srebrnych monet"), a czasem nie podaje jej wcale ("wiele zlotych
-- monet"). Odcinamy ja od nazwy, zeby "cztery splugawione symbole"
-- i "splugawiony symbol" trafily w to samo miejsce.

local LICZEBNIKI = {
  dwa = 2, dwie = 2, trzy = 3, cztery = 4, piec = 5, szesc = 6,
  siedem = 7, osiem = 8, dziewiec = 9, dziesiec = 10,
  jedenascie = 11, dwanascie = 12, trzynascie = 13, czternascie = 14,
  pietnascie = 15, szesnascie = 16, siedemnascie = 17, osiemnascie = 18,
  dziewietnascie = 19, dwadziescia = 20,
}

-- Zwraca ilosc (albo nil, gdy nieznana) i nazwe bez liczebnika.
function lup.ilosc(nazwa)
  nazwa = wl.txt.trim(nazwa)
  local cyfra, reszta = nazwa:match("^(%d+)%s+(.+)$")
  if cyfra then return tonumber(cyfra), reszta end

  local pierwsze, ogon = nazwa:match("^(%S+)%s+(.+)$")
  if pierwsze then
    local n = LICZEBNIKI[wl.txt.norm(pierwsze)]
    if n then return n, ogon end
    -- "wiele zlotych monet" - gra nie podaje liczby.
    if wl.txt.norm(pierwsze) == "wiele" then return nil, ogon end
  end
  return 1, nazwa
end

-- Czy to monety? Monet nie wpisujemy do katalogu przedmiotow - to nie jest
-- wyposazenie, tylko pieniadze.
--
-- Samo slowo "monet" nie wystarcza: w logu z 11.09.2026 ze skrzyni wypadla
-- "stara mithrylowa moneta" - przedmiot kolekcjonerski, nie waluta - i wypadala
-- z katalogu razem z pieniedzmi. Dlatego wymagamy jednego z CZTERECH prawdziwych
-- nominalow. Nominaly sa te same, ktore rozpoznaje wl.ocen przy wycenie.
local NOMINALY = { "miedzian", "srebrn", "zlot", "platynow" }

function lup.czyMonety(nazwa)
  local n = wl.txt.norm(nazwa)
  if not n:find("monet", 1, true) then return false end
  for _, rdzen in ipairs(NOMINALY) do
    if n:find(rdzen, 1, true) then return true end
  end
  return false
end

end
