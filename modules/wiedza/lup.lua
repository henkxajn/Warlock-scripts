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
--   rodzaj    "rozklad" | "cialo" | "ziemia" | "pojemnik"
--   zrodlo    nazwa moba (dla "rozklad" i "cialo")
--   rzeczy    lista nazw przedmiotow

function lup.linia(tekst)
  local l = wl.txt.clean(tekst):gsub("^[>%s]+", "")
  if l == "" then return nil end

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

  -- 2. Lup z ciala. Kotwica na "Bierzesz" jest tu konieczna: zdanie rytualu
  --    pogrzebowego takze zawiera "z ciala <mob>".
  local co, kto = l:match("^Bierzesz%s+(.+)%s+z ciala%s+(.+)%.$")
  if co then
    return { rodzaj = "cialo", zrodlo = kto, rzeczy = lup.rozdziel(co) }
  end

  -- 3. Z wlasnego pojemnika - przekladanie, nie lup.
  local coP, pojemnik = l:match("^Bierzesz%s+(.+)%s+z otwartego%s+(.+)%.$")
  if coP then
    return { rodzaj = "pojemnik", pojemnik = pojemnik, rzeczy = lup.rozdziel(coP) }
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
