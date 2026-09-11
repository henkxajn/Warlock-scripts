-- ---------------------------------------------------------------------------
-- modules/wiedza/ocen.lua - rozbior wyniku komendy "ocen" (wl.ocen).
--
-- Czyste funkcje, zero triggerow i zero zapisu. Dostaja liste linii bloku
-- (z wl.blok), oddaja rekord. Dzieki temu caly rozbior da sie sprawdzic na
-- materiale wycietym z prawdziwego logu - patrz tools/tests/logi/.
--
-- KSZTALT BLOKU "ocen <przedmiot>" - odczytany z logu z 11.09.2026:
--
--     Starannie oceniasz <nazwa>.
--     <opis, kilka linii>
--     Wyglada na to, ze jest w <stan> stanie. [9/10]        <- bron
--        albo: ... w <stan> stanie i <dopasowanie>.         <- zbroja
--        albo: tej linii w ogole nie ma                     <- bizuteria
--     <PUSTA LINIA>                <-- UWAGA: w SRODKU bloku, nie na koncu
--     Oceniasz, ze <nazwa> wazy <n> <jednostka>, zas <...> objetosc <...>
--     Wydaje ci sie, ze jest wart <cena>.
--     Wyglada na to, ze moglby ci jeszcze <okres> sluzyc. [<zakres>]
--     <czesc zalezna od rodzaju: statystyki broni / oslona zbroi / sloty>
--     [EFEKTY PRZEDMIOTU: albo EFEKTY SPLUGAWIENIA:]
--       [ +2 ] <co>
--     <PUSTA LINIA>                <-- dopiero TA konczy blok
--
-- Stad dwie rzeczy, ktore trzeba bylo zmienic w fundamencie:
--   * blok konczy DRUGA pusta linia, nie pierwsza  -> wl.blok, pole konczNa
--   * serwer zawija linie na ~100 znakach, wiec zdanie potrafi przyjsc
--     w dwoch kawalkach -> przed dopasowaniem sklejamy sekcje przez
--     wl.txt.zlacz i puszczamy wzorzec po calosci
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

-- Linie zwracamy PRZYCIETE z brzegow, ale z zachowanymi odstepami w srodku -
-- statystyki broni przychodza w dwoch kolumnach wyrownanych spacjami i to
-- musi przetrwac. Przycinanie tutaj sprawia, ze rozbior dziala tak samo na
-- liniach z wl.blok (juz oczyszczonych) i na surowych z pliku - a efekty
-- przychodza z gry z wcieciem ("  [ +2 ] obrazenia").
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
  local opisLinie, stanLinia = {}, nil
  for i = 2, #glowa do
    if glowa[i]:match("^Wyglada na to, ze jest w ") then
      stanLinia = glowa[i]
    else
      opisLinie[#opisLinie + 1] = glowa[i]
    end
  end
  if not stanLinia then
    for i = 2, #sek do
      for _, l in ipairs(sek[i]) do
        if not stanLinia and l:match("^Wyglada na to, ze jest w ") then stanLinia = l end
      end
    end
  end
  r.opis = wl.txt.zlacz(opisLinie)

  if stanLinia then
    -- "...jest w dobrym stanie. [9/10]"            (bron)
    -- "...jest w znakomitym stanie i w sam raz jak na ciebie."   (zbroja)
    r.stan = stanLinia:match("^Wyglada na to, ze jest w (.-) stanie")
    local n, max = stanLinia:match("%[(%d+)/(%d+)%]")
    if n then
      r.stanWartosc, r.stanMax = tonumber(n), tonumber(max)
    end
    r.dopasowanie = stanLinia:match(" stanie i (.-)%.%s*$")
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

  r.wartoscOpis = tekst:match("jest wart[a]?%s+([^.]+)%.")
  r.wartosc = ocen.cenaNaMiedz(r.wartoscOpis)

  r.okres = tekst:match("mogl%a*%s+ci%s+jeszcze%s+(.-)%s+sluzyc")
  r.okresZakres = tekst:match("sluzyc%.%s*%[([^%]]+)%]")

  r.poswiata = tekst:match("Jest otoczon[ay]%s+(.-)%s+poswiata%.")
  r.unikalny = tekst:find("wyglada na prawdziwie unikalny", 1, true) ~= nil

  local staty, ileStatow = statystyki(dane)
  r.statystyki = staty
  r.suma = tonumber(tekst:match("Suma:%s*(%d+)"))

  r.efekty, r.efektyRodzaj = efekty(dane)
  r.splugawiony = (r.efektyRodzaj == "SPLUGAWIENIA")

  -- --- rodzaj przedmiotu -------------------------------------------------
  r.reka = tekst:match("przystosowany do chwytania w%s+(.-)%s+rece%.")
  r.typZbroi, r.zakladaNa = tekst:match("Jest to%s+(.-)%s+i zaklada sie na%s+(.-)%.")

  -- Poziom ochrony bywa WIELOSLOWNY ("chroni wyjatkowo zle przed...",
  -- "chroni przyzwoicie przed..."). Wzorzec z %a+ lapal tylko jednoslowne
  -- i przy calej reszcie cicho zwracal nil.
  r.ochrona = tekst:match("chroni%s+(.-)%s+przed obrazeniami fizycznymi")

  -- Tarcze i puklerze maja dodatkowo ocene parowania:
  -- "...przed obrazeniami fizycznymi, dodatkowo kiepsko nadaje sie do
  --  parowania ciosow."
  r.parowanieZbroi = tekst:match("dodatkowo%s+(.-)%s+nadaje sie do parowania")
  r.slotyBizuterii = tekst:match("mozna%s+g[oa]%s+zalozyc na%s+(.+)%.")
                  or tekst:match("mozna%s+j[ae]%s+zalozyc na%s+(.+)%.")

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
      if nazwaBroni then
        r.bronie[#r.bronie + 1] = { nazwa = nazwaBroni, reka = ktora }
      end
    end
  end
  r.bron = r.bronie[1] and r.bronie[1].nazwa or nil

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
