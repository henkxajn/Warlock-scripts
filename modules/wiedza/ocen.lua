-- ---------------------------------------------------------------------------
-- modules/wiedza/ocen.lua - rozbior wyniku komendy "ocen" (wl.ocen).
--
-- Czyste funkcje, zero triggerow i zero zapisu. Dostaja liste linii bloku
-- (z wl.blok), oddaja rekord. Dzieki temu caly rozbior da sie sprawdzic na
-- materiale wycietym z prawdziwego logu - patrz tools/tests/logi/.
--
-- UWAGA NAJWAZNIEJSZA: GRA NIE PODAJE ZADNYCH LICZB.
--
-- Tak wyglada blok "ocen miecz" NAPRAWDE - to, co dostaje trigger:
--
--     Starannie oceniasz stalowy dlugi splugawiony miecz otoczony nikla...
--     Stalowa glowica utwierdzona do prostej... (caly opis jedna linia)
--     Wyglada na to, ze widac na nim slady walk.
--     <PUSTA LINIA>                <-- UWAGA: w SRODKU bloku, nie na koncu
--     Oceniasz, ze <nazwa> wazy 4200 gramow, zas jego objetosc wynosi 1000...
--     Wydaje ci sie, ze jest wart 4 zlote i 40 srebrnych monet.
--     Wyglada na to, ze moglby ci jeszcze chwile sluzyc.
--     <PUSTA LINIA>
--     Zauwazasz, iz ten miecz jest przystosowany do chwytania w dowolnej rece.
--     Jest otoczony nikla teczowa poswiata.
--     Jest on przyzwoicie wywazony i malo skuteczny, dodatkowo wyjatkowo zle
--       nadaje sie do parowania ciosow, a jej konstrukcja sprawia, ze kiepsko
--       nadaje sie do zadawania trafien krytycznych i wydaje ci sie ze mozna
--       nim w miare szybko wyprowadzac ataki.
--     Emanuje ciemna energia, ktora podnosi nieznacznie obrazenia oraz
--       nieznacznie wytrzymalosc broni na zlamania ponadto nie pozwala na
--       sprzedaz przedmiotu.
--     >
--
-- Tabelke "Wywazenie: ... [6/14]", "Suma: 11", "[9/10]", "[0-4h]" oraz
-- "EFEKTY SPLUGAWIENIA: [ +2 ] obrazenia" dorabiaja SKRYPTY: paczka
-- warlock_scripts (triggers/ekwipunek.lua) i wlasny skrypt uzytkownika
-- efekty_new.lua. Robia to przez deleteLine() + cecho(), a echo NIE przechodzi
-- przez triggery - wiec my tego nie widzimy nigdy.
--
-- Przeliczaniem slow na liczby zajmuje sie wl.skale (modules/wiedza/skale.lua),
-- gdzie te same drabiny sa przepisane 1:1 z tamtych skryptow - zeby nasze
-- liczby zgadzaly sie z tym, co uzytkownik widzi na ekranie.
--
-- Rozbior przyjmuje OBIE formy: proze z gry i tabelke (gdyby ktos ogladal
-- zestaw bez tamtych skryptow albo wklejal tekst z ekranu).
--
-- Wzorce sa wzorcami Lua (nie PCRE) - dzialaja na tekscie juz zlapanym,
-- wiec nie ma tu nic, co musialoby przejsc przez silnik triggerow.
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/wiedza/ocen.lua wymaga wl.txt")

local ocen = {}
wl.ocen = ocen

-- ===========================================================================
-- Waluta
-- ===========================================================================
-- Przelicznik wziety z modules/legacy/user/scripts/jubiler.lua - ten sam,
-- ktorego uzywa Twoj istniejacy skrypt. Nie zakladamy drugiego.

local MIEDZ_ZA_SREBRO   = 250
local SREBRO_ZA_ZLOTO   = 100
local ZLOTO_ZA_PLATYNE  = 50

local MIEDZ_ZA_ZLOTO    = MIEDZ_ZA_SREBRO * SREBRO_ZA_ZLOTO       -- 25 000
local MIEDZ_ZA_PLATYNE  = MIEDZ_ZA_ZLOTO * ZLOTO_ZA_PLATYNE       -- 1 250 000

-- Gra odmienia nazwy walut przez przypadki i liczby: "4 zlote", "1 zlota",
-- "80 srebrnych", "4 platynowe", "12 zlotych". Rozpoznajemy po rdzeniu.
local RDZENIE = {
  { "platyn", MIEDZ_ZA_PLATYNE },
  { "zlot",   MIEDZ_ZA_ZLOTO },
  { "srebr",  MIEDZ_ZA_SREBRO },
  { "miedz",  1 },
}

-- "4 platynowe i 12 zlotych monet" -> 5 300 000 (w miedziakach)
-- Zwraca nil, gdy nie rozpoznal ani jednej waluty.
function ocen.cenaNaMiedz(tekst)
  if not tekst then return nil end
  local suma, znaleziono = 0, false
  for ile, slowo in tostring(tekst):gmatch("(%d+)%s+(%a+)") do
    for _, r in ipairs(RDZENIE) do
      if slowo:sub(1, #r[1]) == r[1] then
        suma = suma + tonumber(ile) * r[2]
        znaleziono = true
        break
      end
    end
  end
  if not znaleziono then return nil end
  return suma
end

function ocen.miedzNaTekst(miedz)
  miedz = tonumber(miedz) or 0
  local p = math.floor(miedz / MIEDZ_ZA_PLATYNE);  miedz = miedz - p * MIEDZ_ZA_PLATYNE
  local z = math.floor(miedz / MIEDZ_ZA_ZLOTO);    miedz = miedz - z * MIEDZ_ZA_ZLOTO
  local s = math.floor(miedz / MIEDZ_ZA_SREBRO);   miedz = miedz - s * MIEDZ_ZA_SREBRO
  local czesci = {}
  if p > 0 then czesci[#czesci + 1] = p .. " plat" end
  if z > 0 then czesci[#czesci + 1] = z .. " zl" end
  if s > 0 then czesci[#czesci + 1] = s .. " sr" end
  if miedz > 0 or #czesci == 0 then czesci[#czesci + 1] = miedz .. " md" end
  return table.concat(czesci, " ")
end

-- ===========================================================================
-- Jednostki
-- ===========================================================================
-- Gra odmienia takze jednostki: "72 litry", "71 litrow", "5 mililitrow",
-- "52 mililitry", "4200 gramow", "130 kilogramow". Sprowadzamy wszystko
-- do gramow i mililitrow, zeby dalo sie sortowac i porownywac.
local function naGramy(ile, jednostka)
  ile = tonumber(ile)
  if not ile then return nil end
  if jednostka:sub(1, 8) == "kilogram" then return ile * 1000 end
  return ile
end

local function naMililitry(ile, jednostka)
  ile = tonumber(ile)
  if not ile then return nil end
  if jednostka:sub(1, 5) == "litr" or jednostka:sub(1, 4) == "litr" then return ile * 1000 end
  if jednostka:sub(1, 8) == "mililitr" then return ile end
  return ile * 1000        -- "litry", "litrow", "litr"
end

-- ===========================================================================
-- Podzial bloku na sekcje
-- ===========================================================================
-- Pusta linia w srodku bloku nie jest smieciem - to granica sekcji.
-- wl.blok zostawia ja w buforze wlasnie po to.

-- Zdejmuje prompt gry z poczatku linii.
--
-- Gdy serwer wysyla znak zachety bez konca linii, Mudlet skleja go z tym, co
-- przyjdzie zaraz potem - i dostajemy "> Starannie oceniasz miecz." zamiast
-- "Starannie oceniasz miecz.". Zdarza sie to nieregularnie (przy szybko
-- wysylanych komendach), wiec wzorzec zakotwiczony na poczatku linii raz
-- dziala, a raz nie. Przez to bloki "ocen" czasem w ogole sie nie lapaly
-- i sklejaly z poprzednim.
function ocen.bezPromptu(linia)
  return (wl.txt.trim(linia):gsub("^[>%s]+", ""))
end

-- Linie zwracamy bez promptu i PRZYCIETE z brzegow, ale z zachowanymi
-- odstepami w srodku - tabelka statystyk (gdy w ogole przyjdzie) ma dwie
-- kolumny wyrownane spacjami. Przycinanie tutaj sprawia, ze rozbior dziala
-- tak samo na liniach z wl.blok i na surowych z pliku.
function ocen.sekcje(linie)
  local out, biezaca = {}, {}
  for _, l in ipairs(linie or {}) do
    local t = ocen.bezPromptu(l)
    if t == "" then
      if #biezaca > 0 then out[#out + 1] = biezaca; biezaca = {} end
    else
      biezaca[#biezaca + 1] = t
    end
  end
  if #biezaca > 0 then out[#out + 1] = biezaca end
  return out
end

-- ===========================================================================
-- Przedmiot
-- ===========================================================================

local function statystyki(linie)
  -- Statystyki broni przychodza w DWOCH KOLUMNACH:
  --   Wywazenie: przyzwoicie wywazony [6/14]   Skutecznosc: malo skuteczny [5/14]
  -- wiec skanujemy kazda linie gmatchem, a nie od poczatku linii.
  local out, ile = {}, 0
  for _, l in ipairs(linie) do
    for nazwa, opis, n, max in l:gmatch("(%a[%a ]*):%s*([^%[]-)%s*%[(%d+)/(%d+)%]") do
      out[wl.txt.trim(nazwa)] = {
        opis = wl.txt.trim(opis),
        wartosc = tonumber(n),
        max = tonumber(max),
      }
      ile = ile + 1
    end
  end
  return out, ile
end

-- Rozbior SAMEJ tabelki statystyk broni, bez reszty bloku.
--
-- Wydzielone, bo gra potrafi przyslac te tabelke z opoznieniem wzgledem
-- reszty "ocen" - i wtedy nie miesci sie juz w tym samym bloku. Dzieki temu
-- da sie ja zlapac osobno i dopiac do przedmiotu, ktory wlasnie oceniono.
--
-- Zwraca nil, jesli w liniach nie ma ani jednej statystyki i nie ma Sumy.
function ocen.statystykiBroni(linie)
  local czyste = {}
  for _, l in ipairs(linie or {}) do
    local t = ocen.bezPromptu(l)
    if t ~= "" then czyste[#czyste + 1] = t end
  end
  local staty, ile = statystyki(czyste)
  local suma = tonumber(wl.txt.zlacz(czyste):match("Suma:%s*(%d+)"))
  if ile == 0 and not suma then return nil end
  return { statystyki = staty, ile = ile, suma = suma }
end

-- Dzieli wyliczenie efektow na kawalki.
--
-- Pulapka: separatorem jest " oraz " albo " i ", ale " i " potrafi wystapic
-- TAKZE W SRODKU nazwy efektu. Tniemy wiec tylko wtedy, gdy zaraz za
-- separatorem stoi przyslowek ze skali sily ("nieznacznie", "sporo"...).
-- Tak samo rozwiazuje to Twoj efekty_new.lua.
local function podzielEfekty(tekst)
  local out = {}
  local function tnij(s)
    for _, sep in ipairs({ " oraz ", " i " }) do
      local pos = 1
      while true do
        local a, b = s:find(sep, pos, true)
        if not a then break end
        if wl.skale.zPoczatku(wl.skale.efekt, s:sub(b + 1)) then
          tnij(s:sub(1, a - 1))
          tnij(s:sub(b + 1))
          return
        end
        pos = a + 1
      end
    end
    s = wl.txt.trim(s)
    if s ~= "" then out[#out + 1] = s end
  end
  tnij(tekst)
  return out
end

-- Efekty w formie, w jakiej podaje je GRA:
--   "Emanuje ciemna energia, ktora podnosi nieznacznie obrazenia oraz
--    nieznacznie wytrzymalosc broni na zlamania ponadto nie pozwala na
--    sprzedaz przedmiotu."
--   "Wyczuwasz, ze posiada aure, ktora podnosi sporo okres uzytkowania."
-- Tabelke "EFEKTY SPLUGAWIENIA: [ +2 ] obrazenia" robi z tego dopiero
-- Twoj skrypt efekty_new.lua - my musimy czytac oryginal.
local function efektyZProzy(tekst)
  if not wl.skale then return nil end
  local rodzaj, tresc

  tresc = tekst:match("Emanuj[ea]%s+ciemna energia, ktora%s+([^.]+)%.")
  if tresc then rodzaj = "SPLUGAWIENIA" end
  if not tresc then
    tresc = tekst:match("Wyczuwasz, ze posiada aure, ktora%s+([^.]+)%.")
    if tresc then rodzaj = "PRZEDMIOTU" end
  end
  if not tresc then return nil end

  local out = {}
  local liczbowe, specjalne = tresc:match("^(.-)%s+ponadto%s+(.+)$")
  liczbowe = liczbowe or tresc

  local znak, reszta = "+", liczbowe:match("^podnosi%s+(.+)$")
  if not reszta then
    reszta = liczbowe:match("^obniza%s+(.+)$")
    if reszta then znak = "-" end
  end

  if reszta then
    for _, kawalek in ipairs(podzielEfekty(reszta)) do
      local wartosc, _, nazwa = wl.skale.zPoczatku(wl.skale.efekt, kawalek)
      if wartosc then
        out[#out + 1] = { znak = znak .. wartosc, co = nazwa,
                          sila = (znak == "-") and -wartosc or wartosc }
      else
        out[#out + 1] = { znak = "!!", co = kawalek }
      end
    end
  elseif wl.txt.trim(liczbowe) ~= "" then
    out[#out + 1] = { znak = "!!", co = wl.txt.trim(liczbowe) }
  end

  if specjalne then
    out[#out + 1] = { znak = "!!", co = wl.txt.trim(specjalne) }
  end
  return out, rodzaj
end

local function efekty(linie)
  local out, rodzaj = {}, nil
  local wSekcji = false
  for _, l in ipairs(linie) do
    local r = l:match("^EFEKTY%s+(.-):%s*$")
    if r then
      rodzaj = r
      wSekcji = true
    elseif wSekcji then
      local znak, co = l:match("^%[%s*(.-)%s*%]%s*(.+)$")
      if znak then
        out[#out + 1] = { znak = znak, co = wl.txt.trim(co) }
      else
        wSekcji = false
      end
    end
  end
  return out, rodzaj
end

-- Zwraca rekord albo nil + powod.
function ocen.przedmiot(linie)
  local sek = ocen.sekcje(linie)
  if #sek == 0 then return nil, "pusty blok" end

  local glowa = sek[1]
  local biernik = glowa[1] and glowa[1]:match("^Starannie oceniasz (.+)%.$")
  if not biernik then
    return nil, "pierwsza linia to nie 'Starannie oceniasz <nazwa>.'"
  end

  -- Gra odmienia nazwe przez przypadki: naglowek ma BIERNIK ("oceniasz
  -- snieznobiala luskowa PARE BUTOW"), a zdanie z waga MIANOWNIK
  -- ("snieznobiala luskowa PARA BUTOW wazy 480 gramow"). Do klucza katalogu
  -- idzie mianownik - inaczej ten sam przedmiot trafialby do bazy pod dwiema
  -- nazwami, zaleznie od tego, ktora linia go zglosila.
  local r = { nazwaBiernik = biernik }

  -- --- opis + stan -------------------------------------------------------
  -- Linii o stanie szukamy w CALYM bloku, nie tylko w pierwszej sekcji:
  -- przy niektorych przedmiotach (np. drewniany maly puklerz) gra wstawia
  -- pusta linie miedzy opis a stan, wiec stan laduje juz w drugiej sekcji.
  -- Linia o stanie ma w grze rozne postaci, nie tylko "jest w <X> stanie":
  --   "Wyglada na to, ze widac na nim slady walk."
  --   "Wyglada na to, ze jest poszczerbiony."
  --   "Wyglada na to, ze moze peknac w kazdej chwili."
  -- Zdaniem "Wyglada na to, ze" zaczyna sie jednak TAKZE linia o pozostalym
  -- okresie uzytkowania - ja trzeba odsiac, inaczej nadpisze stan.
  local function czyStan(l)
    if not l:match("^Wyglada na to, ze ") then return false end
    return l:match("mogl%a*%s+ci%s") == nil and l:match("sluzyc") == nil
  end

  local opisLinie, stanLinia = {}, nil
  for i = 2, #glowa do
    if czyStan(glowa[i]) then
      stanLinia = glowa[i]
    else
      opisLinie[#opisLinie + 1] = glowa[i]
    end
  end
  if not stanLinia then
    for i = 2, #sek do
      for _, l in ipairs(sek[i]) do
        if not stanLinia and czyStan(l) then stanLinia = l end
      end
    end
  end
  r.opis = wl.txt.zlacz(opisLinie)

  if stanLinia then
    -- Formy, ktore trzeba obsluzyc:
    --   "Wyglada na to, ze widac na nim slady walk."          <- TAK MOWI GRA
    --   "Wyglada na to, ze jest w dobrym stanie. [9/10]"      <- po obrobce skryptami
    --   "Wyglada na to, ze jest w znakomitym stanie i obcisla jak na ciebie."
    r.stan = stanLinia:match("^Wyglada na to, ze jest w (.-) stanie")
    r.dopasowanie = stanLinia:match(" stanie i (.-)%.%s*$")

    local n, max = stanLinia:match("%[(%d+)/(%d+)%]")
    if n then
      r.stanWartosc, r.stanMax = tonumber(n), tonumber(max)
    else
      -- Liczby nie ma, bo gra jej nie podaje - liczymy sami ze skali.
      local fraza = stanLinia:match("^Wyglada na to, ze (.+)$")
      if fraza then
        fraza = wl.txt.trim(fraza:gsub("%.%s*$", ""))
        local v = wl.skale and wl.skale.wartosc(wl.skale.zniszczenie, fraza)
        if not v then
          -- Przy zbroi doklejone jest dopasowanie ("... i obcisla jak na
          -- ciebie"), ktorego w skali nie ma. Ucinamy je i probujemy jeszcze raz.
          local bez = fraza:match("^(.-)%s+i%s+")
          v = bez and wl.skale and wl.skale.wartosc(wl.skale.zniszczenie, bez)
          if v then r.stanOpis = bez end
        else
          r.stanOpis = fraza
        end
        if v then r.stanWartosc, r.stanMax = v, 10 end
      end
    end
  end

  -- --- reszta bloku: liczby, rodzaj, statystyki --------------------------
  -- Bierzemy WSZYSTKO po pierwszej sekcji, a nie tylko sekcje drugą: liczba
  -- pustych linii zalezy od przedmiotu. Bron ma trzy sekcje (opis / waga
  -- i cena / statystyki), zbroja i wiekszosc bizuterii dwie. Zliczanie sekcji
  -- byloby wiec zgadywaniem - sklejamy ogon i szukamy w calosci.
  local dane = {}
  for i = 2, #sek do
    for _, l in ipairs(sek[i]) do dane[#dane + 1] = l end
  end
  local tekst = wl.txt.zlacz(dane)        -- sklejone: odporne na zawijanie linii

  local mianownik, ileWagi, jedWagi, ileObj, jedObj =
    tekst:match("Oceniasz, ze%s+(.-)%s+wazy%s+(%d+)%s+(%a+),%s+zas%s+%a+%s+objetosc%s+wynosi%s+(%d+)%s+(%a+)")
  if mianownik then
    r.nazwa = mianownik
    r.waga = naGramy(ileWagi, jedWagi)
    r.objetosc = naMililitry(ileObj, jedObj)
  else
    r.nazwa = biernik          -- awaryjnie: lepiej biernik niz nic
  end
  r.klucz = wl.txt.norm(r.nazwa)

  -- "jest wart", "jest warta", ale takze "to ubranie jest WARTE ..." -
  -- gra odmienia przez rodzaj przedmiotu, a %a? lapalo tylko dwie formy.
  -- Ziola maja jeszcze inna: "Wydaje ci sie, ze jest to 1 sztuka warta
  -- 38 srebrnych monet." - cena za sztuke, z liczba sztuk przed nia.
  r.wartoscOpis = tekst:match("jest wart[aeo]?%s+([^.]+)%.")
                  or tekst:match("jest to %d+ sztuk%a*%s+wart[aeo]?%s+([^.]+)%.")
  r.wartosc = ocen.cenaNaMiedz(r.wartoscOpis)
  r.sztuk = tonumber(tekst:match("jest to (%d+) sztuk"))

  r.okres = tekst:match("mogl%a*%s+ci%s+jeszcze%s+(.-)%s+sluzyc")
  r.okresZakres = tekst:match("sluzyc%.%s*%[([^%]]+)%]")
  if wl.skale then
    -- Widelek czasu gra NIE podaje - dopisuje je paczka. Liczymy sami, ze
    -- skali, po fragmencie zdania "moglby ci <...>". Robimy to takze wtedy,
    -- gdy "[0-4h]" juz jest: stopien zuzycia (1-8) jest potrzebny do paska,
    -- a z samego napisu go nie wyczytamy.
    local fraza = tekst:match("mogl%a*%s+ci%s+([^.%[]+)")
    local wpis = fraza and wl.skale.przetrwanie[wl.txt.trim(fraza):lower()]
    if wpis then
      r.okresWartosc = wpis[1]
      r.okresZakres = r.okresZakres or wpis[2]
    end
  end

  r.poswiata = tekst:match("Jest otoczon[ay]%s+(.-)%s+poswiata%.")
  r.unikalny = tekst:find("wyglada na prawdziwie unikalny", 1, true) ~= nil

  local staty, ileStatow = statystyki(dane)

  -- Forma, ktora NAPRAWDE przychodzi z gry - jedno zdanie zamiast tabelki:
  --   "Jest on przyzwoicie wywazony i malo skuteczny, dodatkowo wyjatkowo zle
  --    nadaje sie do parowania ciosow, a jej konstrukcja sprawia, ze kiepsko
  --    nadaje sie do zadawania trafien krytycznych i wydaje ci sie ze mozna
  --    nim w miare szybko wyprowadzac ataki."
  -- Tabelke z "[6/14]" dorabia dopiero paczka warlock_scripts, a jej echo
  -- nie przechodzi przez triggery - wiec to zdanie jest jedynym zrodlem.
  if ileStatow == 0 and wl.skale then
    local wyw, sku, par, kry, szy = tekst:match(
      "Jest on[ae]?%s+(.-)%s+i%s+(.-),%s*dodatkowo%s+(.-)%s+nadaje sie do parowania ciosow," ..
      "%s*a je%a+ konstrukcja sprawia, ze%s+(.-)%s+nadaje sie do zadawania trafien krytycznych" ..
      "%s+i wydaje ci sie ze mozna%s+ni[ame]%s+(.-)%s+wyprowadzac ataki")
    if wyw then
      local function dodaj(nazwa, skala, slowo, maks)
        local v = wl.skale.wartosc(skala, slowo)
        if v then staty[nazwa] = { opis = slowo, wartosc = v, max = maks } end
        return v
      end
      local w = dodaj("Wywazenie", wl.skale.wywazenie, wyw, 14)
      local sk = dodaj("Skutecznosc", wl.skale.skutecznosc, sku, 14)
      dodaj("Parowanie", wl.skale.parowanie, par, 14)
      dodaj("Obrazenia krytyczne", wl.skale.kryty, kry, 14)
      dodaj("Szybkosc", wl.skale.szybkosc, szy, 7)
      ileStatow = 0
      for _ in pairs(staty) do ileStatow = ileStatow + 1 end
      -- Suma liczona tak samo jak w paczce: wywazenie + skutecznosc.
      -- Dzieki temu nasza liczba zgadza sie z ta, ktora widzisz na ekranie.
      if w and sk then r.suma = w + sk end
    end
  end

  r.statystyki = staty
  r.suma = r.suma or tonumber(tekst:match("Suma:%s*(%d+)"))

  r.efekty, r.efektyRodzaj = efekty(dane)
  if #r.efekty == 0 then
    local zProzy, rodzajProzy = efektyZProzy(tekst)
    if zProzy then r.efekty, r.efektyRodzaj = zProzy, rodzajProzy end
  end
  r.splugawiony = (r.efektyRodzaj == "SPLUGAWIENIA")
                  or (r.nazwa or ""):find("splugawion", 1, true) ~= nil

  -- --- rodzaj przedmiotu -------------------------------------------------
  -- Gra odmienia to zdanie za RZECZOWNIKIEM TYPU, nie za nazwa przedmiotu:
  -- "ta wlocznia jest przystosowana", "ten mlot jest przystosowany". W logu
  -- z 11.09.2026 trzy bronie na cztery byly zenskie, wiec wersja tylko meska
  -- gubila chwyt w wiekszosci przypadkow - i to po cichu, bo pole po prostu
  -- zostawalo puste.
  r.reka = tekst:match("przystosowan[ay] do chwytania w%s+(.-)%s+rece%.")
  if not r.reka then
    -- Drugi szyk zdania: "Zauwazasz, iz ten miecz jest przystosowany do
    -- chwytania OBURACZ." - bez przyimka i bez slowa "rece", wiec wzorzec
    -- wyzej nie pasowal i pole zostawalo puste PO CICHU. W logu z 14.09.2026
    -- takich zdan jest 4 (na 8 zdan o chwycie w ogole).
    if tekst:match("przystosowan[ay] do chwytania oburacz") then
      r.reka = "oburacz"
    end
  end
  -- TYP BRONI podaje sama gra, w tym samym zdaniu o chwycie: "Zauwazasz, iz
  -- ten MIECZ jest przystosowany...", "iz ta SZABLA...", "iz ten MLOT...".
  -- W logach 11-16.09.2026: miecz 28x, szabla 6, mlot 6, maczuga 4, wlocznia 2,
  -- topor 2, sztylet 1. To jedyne pewne zrodlo typu - rzeczownik z nazwy
  -- ("gladius", "kafar", "partyzana") jest tylko domyslem (wl.legendy).
  r.typBroni = tekst:match("Zauwazasz, iz t[ae]n?%s+(%a+)%s+jest przystosowan")

  r.typZbroi, r.zakladaNa = tekst:match("Jest to%s+(.-)%s+i zaklada sie na%s+(.-)%.")

  -- Poziom ochrony bywa WIELOSLOWNY ("chroni wyjatkowo zle przed...",
  -- "chroni przyzwoicie przed..."). Wzorzec z %a+ lapal tylko jednoslowne
  -- i przy calej reszcie cicho zwracal nil.
  r.ochrona = tekst:match("chroni%s+(.-)%s+przed obrazeniami fizycznymi")

  -- Tarcze i puklerze maja dodatkowo ocene parowania:
  -- "...przed obrazeniami fizycznymi, dodatkowo kiepsko nadaje sie do
  --  parowania ciosow."
  -- Uwaga: tego samego zwrotu "dodatkowo ... nadaje sie do parowania ciosow"
  -- uzywa zdanie o statystykach BRONI. Bierzemy je tylko wtedy, gdy to
  -- naprawde zbroja, inaczej miecz dostawalby ocene parowania tarczy.
  if r.typZbroi then
    r.parowanieZbroi = tekst:match("dodatkowo%s+(.-)%s+nadaje sie do parowania")
  end

  -- Slowa na liczby - ta sama drabina, ktorej gra uzywa dla parowania
  -- i trafien krytycznych. Dzieki temu zbroje daja sie porownac liczbowo,
  -- a nie tylko pokazac slowem.
  if wl.skale then
    r.ochronaWartosc = wl.skale.wartosc(wl.skale.ochrona, r.ochrona)
    r.parowanieZbroiWartosc = wl.skale.wartosc(wl.skale.ochrona, r.parowanieZbroi)
  end
  -- --- ziolo? -----------------------------------------------------------
  -- Ziola NIE NALEZA do zbrojowni - maja wlasny zielnik. Rozpoznajemy je po
  -- linii o znajomosci ziola, ktora gra dokleja na koncu bloku:
  --
  --   "Wiesz jak rozpoznac, i umiesz znalezc, wiesz gdzie i kiedy rosnie to ziolo."
  --
  -- Oba warianty ("Wiesz" i "Nie wiesz") sa wziete z Twojego wlasnego zielnika
  -- (modules/legacy/user/scripts/zielnik_2_6.lua:413 i :420), ktory uzywa ich
  -- jako konca bloku - czyli z kodu pisanego na zywym materiale z gry, a nie
  -- z domyslu. Dlatego kotwiczymy sie na czesci wspolnej, bez konca zdania:
  -- reszta zdania zalezy od tego, jak dobrze postac zna ziolo, a tych stopni
  -- nie znamy jeszcze wszystkich.
  r.ziolo = tekst:match("[Ww]iesz jak rozpoznac,") ~= nil
  r.znajomoscZiola = tekst:match("(N?i?e?%s*[Ww]iesz jak rozpoznac,[^\n]-ziolo%.)")

  -- Gatunek podaje gra WPROST, w srodku akapitu opisu:
  --   "Rozpoznajesz, iz jest to Borowik szatanski czyli 'Boletus satanas', ..."
  -- Bez kotwicy na poczatku linii - to zdanie stoi w srodku dluzszego akapitu,
  -- a trigger dostaje caly akapit jako jedna linie.
  local gatunek, lacina = (r.opis or ""):match("Rozpoznajesz, iz jest to%s+(.-)%s+czyli%s+'(.-)'")
  r.gatunek, r.lacina = gatunek, lacina

  -- Klasa "[^.]+", nie "(.+)": wzorzec czyta ze SKLEJONEGO ogona bloku, wiec
  -- zachlanne ".+" dociagalo do ostatniej kropki w calym ogonie i do listy
  -- slotow wpadala jeszcze linia o poswiacie ("...i na maly palec lewej dloni.
  -- Jest otoczona nikla szara poswiata"). Kropka konczy zdanie o slotach.
  r.slotyBizuterii = tekst:match("mozna%s+g[oa]%s+zalozyc na%s+([^.]+)%.")
                  or tekst:match("mozna%s+j[ae]%s+zalozyc na%s+([^.]+)%.")

  if ileStatow > 0 or r.reka then
    r.rodzaj = "bron"
  elseif r.typZbroi then
    r.rodzaj = "zbroja"
  elseif r.slotyBizuterii then
    r.rodzaj = "bizuteria"
  else
    r.rodzaj = "inne"
  end

  return r
end

-- ===========================================================================
-- Mob / postac
-- ===========================================================================
-- KSZTALT BLOKU "ocen <mob>":
--
--     Przygladasz sie z bliska <mob w celowniku>.
--     <PUSTA>                      <-- zaraz po pierwszej linii!
--     <opis, kilka linii>
--     Jest on duzo nizszy od ciebie.
--     Stoi razem z ... w pierwszym szeregu.
--     Wyglada na to, ze jest w pelni zdrow.
--     [Ten <mob> wydaje sie byc splugawiony przez ciemne moce.]
--     Trzyma <bron> w prawej rece.
--     <opis pancerza, kilka linii>
--     <PUSTA>
--     Oceniasz, ze <mob> wazy <n> kilogramow, zas jego objetosc wynosi <n> litrow.
--
-- Nazwa w pierwszej linii jest w CELOWNIKU ("garbatemu dlugorekiemu
-- goblinowi"), a w ostatniej w MIANOWNIKU ("garbaty dlugoreki goblin").
-- Do klucza bierzemy mianownik - ten sam, ktorym gra nazywa moba w komunikacie
-- o zabiciu i w opisie lokacji.

-- --- pancerz przeciwnika ---------------------------------------------------
-- Blok "ocen <mob>" wypisuje CALY pancerz. Gra robi to na kilka sposobow -
-- oto wszystkie, ktore udalo sie zmierzyc na logach z 11 i 14.09.2026
-- (razem dziesiec blokow "ocen <mob>"):
--
--   "Jego lewe przedramie oslania matowy niewielki puklerz."
--   "Glowe ochrania mu ozdobny wytrzymaly helm."
--   "Uda oraz golenie ochraniaja mu karmazynowe kunsztowne nogawice."  <- mnoga
--   "Z szyi na ramiona, ... az po golenie splywa mu masywny starozytny plaszcz."
--   "Z ramion na tulow, ... splywa ci postrzepiony upiorny plaszcz."   <- Ty sam
--   "Na glowie zauwazasz czesciowo przysloniety starozytny kaptur kolczy."
--
-- W JEDNYM zdaniu potrafi stac kilka przedmiotow. Kolejne oddziela przecinek
-- albo slowo "natomiast", a kazdy nastepny ma wlasne miejsce przed myslnikiem:
--   "Glowe ochrania mu matowy solidny helm, tulow - matowy solidny kirys,
--    ramiona - matowa wytrzymala para naramiennikow natomiast stopy - ..."
--
-- Pierwsza grupa wzorca to CZESC CIALA, druga - caly ogon zdania.
--
-- Uwaga na czasowniki: "oslania" i "splywa" bez %a* na koncu, bo inaczej
-- lapia opisy przedmiotow ("oslaniajacy szyje kolnierz", "reke oslaniaja
-- cztery palce") i komunikaty bojowe ("iskry splywaja z klingi" - 652 razy
-- w logu z 14.09.2026). Zaimek "[mc][ui]" to "mu" (mob) albo "ci" (Ty sam).
--
-- Drugi wzorzec ("Twoje ... oslania ...") jest jedynym NIEPOTWIERDZONYM:
-- w logach nie pada ani razu, bo postac walczy dwoma mieczami i przy "ocen
-- siebie" nie miala tarczy. Dopisany przez symetrie - gra na pewno odmienia
-- ten blok przez osobe ("splywa mu" / "splywa ci", "Trzyma" / "Trzymasz").
-- Na 25 470 liniach logu nie zlapal nic, wiec nie moze niczego popsuc.
local PANCERZ = {
  "^Jego%s+(.-)%s+oslania%s+(.+)$",
  "^Twoj%a*%s+(.-)%s+oslania%s+(.+)$",
  "^(.-)%s+ochrania%a*%s+[mc][ui]%s+(.+)$",
  "^(.-)%s+splywa%s+[mc][ui]%s+(.+)$",
  "^Na%s+(.-)%s+zauwazasz%s+czesciowo%s+przyslonie%a*%s+(.+)$",
}

-- Tnie ogon zdania na pary "miejsce - przedmiot" i dopisuje je do 'out'.
-- Pierwszy kawalek myslnika nie ma - to przedmiot dla miejsca z poczatku
-- zdania.
--
-- Dalszy kawalek bez myslnika to NIE jest przedmiot, tylko poczatek listy
-- miejsc nastepnego przedmiotu - gra wylicza czesci ciala przecinkami:
--   "Glowe ochrania mu rogaty ciezki helm, ramiona, tulow oraz przedramiona
--    - dluga ciezka kolczuga, stopy - obreczowa prosta para butow ..."
-- (ork, log 15.09.2026; to samo u hobgoblina: "natomiast ramiona, tulow
-- i przedramiona - skorzana prosta koszula"). Do 16.09 "ramiona" szly do
-- katalogu znalezisk jako przedmiot i po kazdym zabitym "okrutnym chudym
-- hobgoblinie" stala linia "nie ocenialem jeszcze: ramiona". Takie kawalki
-- sklejamy z powrotem az do najblizszego myslnika. Gdy myslnika do konca
-- zdania juz nie ma, zostaje stare zachowanie: przedmiot bez miejsca -
-- lepiej puste niz zmyslone.
local function pancerzZOgona(miejsce, ogon, out)
  ogon = ogon:gsub("%s+natomiast%s+", ", ")
  local kawalki = wl.txt.split(ogon, ", ")
  local czekajace = {}   -- kawalki bez myslnika, ktore czekaja na swoj przedmiot
  for i, kawalek in ipairs(kawalki) do
    local gdzie, nazwa = kawalek:match("^(.-)%s+%-%s+(.+)$")
    if nazwa then
      czekajace[#czekajace + 1] = gdzie
      out[#out + 1] = { nazwa = nazwa, miejsce = (table.concat(czekajace, ", "):gsub("^na%s+", "")) }
      czekajace = {}
    elseif i == 1 then
      out[#out + 1] = { nazwa = kawalek, miejsce = miejsce }
    else
      czekajace[#czekajace + 1] = kawalek
    end
  end
  for _, kawalek in ipairs(czekajace) do
    out[#out + 1] = { nazwa = kawalek, miejsce = "" }
  end
end

function ocen.mob(linie)
  local sek = ocen.sekcje(linie)
  if #sek == 0 then return nil, "pusty blok" end

  local celownik = sek[1][1] and sek[1][1]:match("^Przygladasz sie z bliska (.+)%.$")
  if not celownik then
    return nil, "pierwsza linia to nie 'Przygladasz sie z bliska <kto>.'"
  end

  local r = { celownik = celownik }

  -- Ostatnia sekcja zawiera zdanie "Oceniasz, ze <mianownik> wazy ...".
  -- Sklejamy CALY blok, bo to zdanie bywa zawiniete na dwie linie.
  local caly = wl.txt.zlacz(linie)
  local nazwa, ileWagi, jedWagi, ileObj, jedObj =
    caly:match("Oceniasz, ze%s+(.-)%s+wazy%s+(%d+)%s+(%a+),%s+zas%s+%a+%s+objetosc%s+wynosi%s+(%d+)%s+(%a+)")
  if nazwa then
    r.nazwa = nazwa
    r.klucz = wl.txt.norm(nazwa)
    r.waga = naGramy(ileWagi, jedWagi)
    r.objetosc = naMililitry(ileObj, jedObj)
  else
    r.nazwa = celownik
    r.klucz = wl.txt.norm(celownik)
  end

  local tresc = sek[2] or {}
  local tekstTresci = wl.txt.zlacz(tresc)

  r.opis = tekstTresci
  r.wzrost = tekstTresci:match("[Jj]est on%s+(.-)%s+od ciebie%.")
  r.splugawiony = tekstTresci:find("splugawiony przez ciemne moce", 1, true) ~= nil

  -- TRZECIA OSOBA (mob, najemnik, ktos inny) kontra DRUGA OSOBA (Ty sam).
  -- "ocen <swoja postac>" opisuje gracza w drugiej osobie, wiec ten sam blok
  -- brzmi inaczej:
  --     Wyglada na to, ze jest w pelni zdrow.  <->  Jestes w pelni zdrow.
  --     Stoi w pierwszym szeregu przed Indra.  <->  Stoisz w drugim szeregu za Gorzomem.
  --     Trzyma <bron> w prawej rece.           <->  Trzymasz <bron> w lewej rece oraz <bron2> w prawej rece.
  r.tySam = tekstTresci:find("Trzymasz ", 1, true) ~= nil
            or tekstTresci:find("Stoisz ", 1, true) ~= nil

  r.szereg = tekstTresci:match("Stoi%s+(.-)%s+szeregu")
             or tekstTresci:match("Stoisz%s+(.-)%s+szeregu")

  r.zdrowie = tekstTresci:match("Wyglada na to, ze jest%s+(.-)%.")
  if not r.zdrowie and r.tySam then
    -- Dla samego siebie linia o zdrowiu brzmi "Jestes <stan>." i jest OSOBNA
    -- LINIA. Szukamy po liniach, nie w sklejonym tekscie: po sklejeniu
    -- naglowek "Jestes ... elfem, znanym jako:" zlewa sie z nastepna linia
    -- i wzorzec lapie imie zamiast stanu zdrowia.
    -- Odsiewamy zdanie o budowie ciala ("Jestes chudy i bardzo wysoki
    -- JAK NA lesnego elfa.") oraz naglowek konczacy sie dwukropkiem.
    for _, l in ipairs(tresc) do
      local stan = l:match("^Jestes%s+(.+)%.$")
      if stan and not stan:find(" jak na ", 1, true) then
        r.zdrowie = stan
        break
      end
    end
  end

  -- Bron. W trzeciej osobie jedna reka ("Trzyma X w prawej rece."), ale przy
  -- wlasnej postaci gra wypisuje OBIE naraz - "Trzymasz X w lewej rece oraz
  -- Y w prawej rece." Postac walczy dwiema broniami, wiec to normalny
  -- przypadek, nie wyjatek.
  --
  -- Najpierw wycinamy CALE ZDANIE od "Trzyma..." do pierwszej kropki, i dopiero
  -- w nim szukamy. Bez tego wzorzec z ".-" przeskakuje przez pol bloku: w opisie
  -- wlasnej postaci slowo "oraz" pada tez przy wyliczaniu bizuterii.
  r.bronie = {}
  local zdanieBroni = tekstTresci:match("(Trzyma%a*%s+[^.]+%.)")
  if zdanieBroni then
    for _, czesc in ipairs(wl.txt.split(zdanieBroni, " oraz ")) do
      czesc = czesc:gsub("^Trzyma%a*%s+", ""):gsub("%.%s*$", "")
      local nazwaBroni, ktora = czesc:match("^(.+)%s+w%s+(%a+)%s+rece$")
      if not nazwaBroni then
        -- Drugi szyk zdania, i to z odwrotna KOLEJNOSCIA SLOW: przy broni
        -- dwureczna gra pisze "Trzyma OBURACZ dlugi widmowy miecz dwureczny."
        -- - slowo chwytu stoi PRZED nazwa, a slowa "rece" w zdaniu nie ma.
        -- Dlatego to musi byc osobny wzorzec, nie uogolniony tamten. W logu
        -- z 14.09.2026: 7 zdan "Trzyma oburacz ..." i 7 "Trzymasz oburacz ...".
        nazwaBroni = czesc:match("^oburacz%s+(.+)$")
        if nazwaBroni then ktora = "oburacz" end
      end
      if nazwaBroni then
        r.bronie[#r.bronie + 1] = { nazwa = nazwaBroni, reka = ktora }
      end
    end
  end
  r.bron = r.bronie[1] and r.bronie[1].nazwa or nil

  -- Pancerz. Idziemy ZDANIAMI (kropka), a nie liniami: sklejony tekst sekcji
  -- jest odporny na zawijanie, ale w jednej linii gry stoja po trzy zdania
  -- o pancerzu naraz. Szykow zdania gra ma wiecej, niz zdazylismy zobaczyc,
  -- wiec zdanie, ktorego nie rozumiemy, po prostu POMIJAMY - nieznana forma
  -- nie ma prawa zepsuc wagi, zdrowia ani broni.
  r.pancerz = {}
  for zdanie in tekstTresci:gmatch("[^.]+") do
    zdanie = wl.txt.trim(zdanie)
    for _, wzorzec in ipairs(PANCERZ) do
      local miejsce, ogon = zdanie:match(wzorzec)
      if miejsce then
        pancerzZOgona(miejsce, ogon, r.pancerz)
        break
      end
    end
  end

  -- Najemnik/gracz: dodatkowy ogon po ostatniej pustej linii.
  r.postepy = caly:match("poczynil%s+(.-)%s+%((%d+)/%d+%)%s+postepy")
  local p, pmax = caly:match("poczynil%s+.-%s+%((%d+)/(%d+)%)%s+postepy")
  if p then
    r.postepyWartosc, r.postepyMax = tonumber(p), tonumber(pmax)
    r.najemnik = true
  end

  return r
end

end
