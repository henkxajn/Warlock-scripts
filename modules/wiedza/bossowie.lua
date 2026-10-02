-- ---------------------------------------------------------------------------
-- modules/wiedza/bossowie.lua - SLOWNIK BOSSOW (wl.bossowie).
--
-- PO CO
--   Uzytkownik (16.09.2026): "zrobmy nowa rzecz: Bossowie; i tutaj bedziemy
--   zapisywac z logow co bossy dropuja, co nosza itd." Co nosza i co zostawiaja,
--   zbiera juz zbrojownia - dla kazdego moba. Baza nie wie tylko, KTORY mob
--   jest bossem: "splugawiony" wariant zwyklego gobora tez nosi rzecz
--   w poswiacie. Ten plik jest odpowiedzia na to pytanie.
--
-- SKAD TA LISTA - DWIE WARSTWY
--   1. PRZYDOMKI: tabliczki kapitana balonu ("zapytaj karla o bossow",
--      16.09.2026, przepisane doslownie: tools/tests/logi/bossowie_tabliczki.txt).
--      Gra prowadzi rejestr bossow per swiat - Srodziemie 35, Orchia 25 - ale
--      pod PRZYDOMKAMI ("Krol Minotaurow", "Mastah, Szef Karlow"), nie pod
--      nazwami, ktorymi mob wystepuje w linii walki. Gra nigdy nie wypisuje
--      przydomka przy zabiciu (sprawdzone na 21 logach) - laczenie przydomka
--      z mobem to nasza wiedza.
--   2. SPIS: moby, ktore znamy z gry - z bazy uzytkownika (rytualy i oglady
--      z rzeczami w poswiacie, imiona wlasne). Kazdy ma w "zrodlo" dowod
--      z bazy, a w "przydomek" wpis z tabliczki, gdy da sie go dopasowac
--      (przydomekPewny = false, gdy to domysl). Wpis bez przydomka to mob,
--      ktorego na tabliczce nie ma - moze nie byc "oficjalnym" bossem.
--
--   Dopasowania pewne (imie / gatunek + miejsce zgodne z GMCP): Mastah,
--   Uguluk (Wioska_Goblinow pod Samotna Gora), kobold "okrutny" z jaskin
--   Camond-Adar, mumia z Kurhanu, gobor z Gobor, troll z Jaskini2, ozywieniec
--   z Nekropolis na Poludniu. Domysly: hobgoblin "wladczy" jako Wladca
--   Hobgoblinow z Zamku. Swiat domen odczytany z lotow balonem w logach:
--   po "Dolecielismy do Orchii" gracz laduje przy jeziorze Ban-Ugar, Myshan-kir
--   i Trakcie Krolewskim; Kurhan, Ruiny, Gobory, hobgobliny, Impur-kir
--   i Las Gnolli zwiedzal bez przesiadki - to Orchia.
--
-- JAK GRA NAZYWA BOSSA
--   Odmienia jak kazdego moba: "Wielki potezny minotaur wyprowadza..."
--   (mianownik), "Zabiles wielkiego poteznego minotaura." (biernik),
--   "Koncentrujesz sie na walce z wielkim poteznym minotaurem." (narzednik),
--   "Przygladasz sie z bliska wielkiemu poteznemu minotaurowi." (celownik).
--   Dlatego slownik nie porownuje calych nazw, tylko RDZENIE slow
--   (B.rdzenSlowa): "wielk", "potezn", "minotaur" sa poczatkiem kazdej z tych
--   form. Wariant "splugawiony" tego samego bossa liczy sie jako ten sam boss
--   (slowo jest zdejmowane przed porownaniem).
--
-- CZYSTE FUNKCJE. Zero triggerow, zero zapisu - to jest slownik. Dziennik
-- zabic, alarm i karta sa w modules/bossowie.lua, ktore doklada swoje
-- funkcje do tej samej tabeli wl.bossowie.
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/wiedza/bossowie.lua wymaga wl.txt (modules/wspolne/narzedzia.lua)")
assert(wl.lup, "modules/wiedza/bossowie.lua wymaga wl.lup (modules/wiedza/lup.lua)")

local B = rawget(wl, "bossowie") or {}
wl.bossowie = B

-- ===========================================================================
-- Spis
-- ===========================================================================
-- nazwa    - mianownik, tak jak gra pisze go w opisie lokacji (wielkosc liter
--            bez znaczenia)
-- domena   - pierwszy czlon pola obszar z GMCP ("Aer_morkir-Carm_morkir, Ruiny")
-- obszar   - drugi czlon, jesli jest
-- zrodlo   - dowod: skad wiadomo, ze to boss
-- niepewny - domysl, nie dowod
-- uwaga    - krotka notka pokazywana na karcie

B.SPIS = {
  { nazwa = "Wielki potezny minotaur", domena = "Aer_morkir-Carm_morkir", obszar = "Ruiny",
    zrodlo = "rytual 14.09 i 16.09: matowy smukly buzdygan i zdobiony lodowy plaszcz w poswiacie, karmazynowe kunsztowne nogawice, ozdobny starozytny buzdygan (suma 17)",
    uwaga = "odradza sie: zabity 14.09 i 16.09" },
  { nazwa = "widmowy niebezpieczny rycerz", domena = "Aer_morkir-Carm_morkir", obszar = "Ruiny",
    zrodlo = "rytual 14.09 i 16.09: dlugi widmowy miecz dwureczny w poswiacie (suma 15), morska turkusowa ksiazka, masywny starozytny plaszcz",
    uwaga = "paralizuje: 'Czujesz, ze twoja krew zamienia sie w lod' - 5x w logu 16.09" },
  { nazwa = "Eoman", domena = "Aer_morkir-Carm_morkir", obszar = "Ruiny",
    zrodlo = "cialo 12.09: kuta dziwerowana szabla i blekitne ornamentowane kukri w poswiacie; imie wlasne, 'Wedrowny Mistrz Szabli'",
    uwaga = "Wedrowny Mistrz Szabli, wczesniej widziany jako 'Lysy brodaty czlowiek'" },
  { nazwa = "stara mumia", domena = "Aer_morkir", obszar = "Kurhan",
    przydomek = "Mumia w kurhanie",
    zrodlo = "rytual 16.09: lodowate blyszczace ostrze w teczowej poswiacie (suma 12, 31 zl); przydomek: jedyna mumia w kurhanie na tabliczce" },
  { nazwa = "tytaniczny ogromny troll", domena = "Jaskinie", obszar = "Jaskinia2",
    przydomek = "Ogromny Troll z Jaskini za Wodospadem",
    zrodlo = "rytual 14.09 i 15.09: lodowy blyszczacy kirys w poswiacie, misterny nowy puklerz, masywny ciezki kafar, ciezki napiersnik, kosc trolla; przydomek: 'ogromny troll' + jaskinia" },
  { nazwa = "monstrualny tepooki ogr", domena = "Gory_archonie-Ranhar_gar", obszar = "Las_Gnolli",
    zrodlo = "oglad i rytual 16.09: jasniejacy ozdobny mlot w poswiacie (suma 15), blekitny nowy kirys, zdobiona masywna kolczuga, lsniace rekawice kolcze i buty" },
  { nazwa = "wytatuowany muskularny ozywieniec", domena = "Poludniowa", obszar = "Nekropolis",
    przydomek = "Ozywieniec na pustyni",
    zrodlo = "rytual 14.09: caly komplet spizowy - miecz, pancerz, nagolenniki, okragla tarcza; przydomek: jedyny ozywieniec na tabliczce, Nekropolis lezy na Poludniu" },
  { nazwa = "silny wielki gobor", domena = "Gobory",
    przydomek = "Przywodca Goborow z Rownin",
    zrodlo = "rytual 13.09 i 15.09, oglad 15.09: matowy solidny kirys w poswiacie (47 zl); 'ocen': 'najwiekszy i zapewne najgrozniejszy gobor, jakiego kiedykolwiek widziales'; przydomek: jedyny gobor na tabliczce" },
  { nazwa = "silny wielki hobgobor", domena = "Gobory",
    zrodlo = "rytual 13.09: dluga lekka tunika (ochrona 9), ciezki czarny helm; cialo: posrebrzany klucz" },
  { nazwa = "Mastah", domena = "Impur_kir-Dargor_kir", obszar = "Jaskinie_Karlow",
    przydomek = "Mastah, Szef Karlow",
    zrodlo = "rytual 12.09: bojowy posrebrzany gwiazdzisty mlot w poswiacie (40 zl), grafitowa skorzana para rekawiczek w poswiacie, stara mithrylowa moneta; walka 16.09: jasniejacy ozdobny kafar w poswiacie; imie wlasne, na tabliczce",
    uwaga = "krzyczy 'Do broni! Atakuja!!' - zbiega sie straz" },
  { nazwa = "rogaty koszmarny uruk", domena = "Dol-Guldur", obszar = "Wieza",
    zrodlo = "oglad i rytual 15.09: czarna zlowieszcza maska w poswiacie, starozytny grawerowany topor bojowy, prostokatna potezna tarcza, czarna kolczasta para naramiennikow (ochrona 9)" },
  { nazwa = "wytatuowany okrutny kobold", domena = "Camond-Adar", obszar = "Jaskinie",
    przydomek = "Herszt Koboldow z Jaskin zwany Okrutnym",
    zrodlo = "oglad i rytual 15.09: kolczasta potezna zbroja plytowa w poswiacie, bojowy ciezki buzdygan; cialo: rozmyta niebieska ksiazka (37 zl, PERM, +6 do walki); przydomek: 'okrutny' kobold z jaskin" },
  { nazwa = "Uguluk", domena = "Wioska_Goblinow",
    przydomek = "Przywodca Goblinow Spod Samotnej Gory",
    zrodlo = "cialo 11.09 i oglad 15.09: starozytna obsydianowa partyzana (suma 18), stalowy ciezki kirys, ciezka stalowa para nareczakow i nagolennikow; imie wlasne; przydomek: wioska goblinow lezy u podnoza Samotnej Gory (Erebor). UWAGA: 'Ugluk, uruk z Isengardu' z tabliczki to KTOS INNY" },
  { nazwa = "dziki szalony kmaran", domena = "Sithe", obszar = "lokacje",
    przydomek = "Mroczny Kmaran Sithe",
    zrodlo = "oglad i rytual 26.09 (Wyspa Edorral, obszar 'Sithe, lokacje'): azurowe smolistoczarne ostrze otoczone delikatna blekitna poswiata (wiki: unikat 'Przywodca Sithe', magia powietrza + uniki - jedyny kmaran w logu z bronia w poswiacie), caly komplet drewniany posrebrzany (pancerz, naramienniki, nagolenniki, karwasze), czarny futrzany splugawiony plaszcz w poswiacie; cialo: morska turkusowa ksiazka. Przydomek: jedyny kmaran na tabliczce Orchii",
    uwaga = "bije magia powietrza ('Bezsilny podmuch wiatru otacza trafione miejsce') i dobrze unika; 26.09 raz trzeba bylo od niego uciec" },
  { nazwa = "dumny wladczy hobgoblin", domena = "Trakt_Krolewski", obszar = "hobgobliny",
    przydomek = "Wladca Hobgoblinow z Zamku", przydomekPewny = false,
    zrodlo = "oglad 15.09 (wariant splugawiony): plomienny inkrustowany buzdygan i skorzany zdobiony pancerz w poswiacie; przydomek dopasowany po 'wladczy' i hobgoblinach z Traktu Krolewskiego (Orchia) - 'z Zamku' niesprawdzone",
    uwaga = "przydomek to domysl: 'wladczy' ~ Wladca; sprawdz, czy stoi w zamku" },
}

-- ===========================================================================
-- Przydomki z tabliczek kapitana
-- ===========================================================================
-- Doslownie, w kolejnosci z tabliczek (tools/tests/logi/bossowie_tabliczki.txt).
-- "Bardat Horv, ..., " mial na tabliczce przecinek na koncu - zdjety.

B.SWIATY = { "Srodziemie", "Orchia" }

B.PRZYDOMKI = {
  -- Srodziemie (tabliczka kapitana balonu, 16.09.2026)
  { przydomek = "Arviald Stareg, Straznik Klatw", swiat = "Srodziemie" },
  { przydomek = "Gurlag, Troll z Morii", swiat = "Srodziemie" },
  { przydomek = "Przeogromny Olog'hai z Gor Mglistych", swiat = "Srodziemie" },
  { przydomek = "Newall Stareg, Straznik Przejscia", swiat = "Srodziemie" },
  { przydomek = "Bardat Horv, Wladca Twierdzy Lowcow Nieumarlych", swiat = "Srodziemie" },
  { przydomek = "Mumakil na okrecie", swiat = "Srodziemie" },
  { przydomek = "Herszt Zbojow z Warowni", swiat = "Srodziemie" },
  { przydomek = "Upior z jaskin pod Mrocznym Lasem", swiat = "Srodziemie" },
  { przydomek = "Przywodca Goblinow Spod Samotnej Gory", swiat = "Srodziemie" },
  { przydomek = "Demon z Morii", swiat = "Srodziemie" },
  { przydomek = "Krol Minotaurow", swiat = "Srodziemie" },
  { przydomek = "Shagoth, Olog Hai z Dol Guldur", swiat = "Srodziemie" },
  { przydomek = "Varedor rodu Barahira, Dowodca Rycerzy Gondoru", swiat = "Srodziemie" },
  { przydomek = "Jasnie Pani Sheloba", swiat = "Srodziemie" },
  { przydomek = "Zbielaly kosciej", swiat = "Srodziemie" },
  { przydomek = "Leo Demonhart, Lamiacy Pieczecie", swiat = "Srodziemie" },
  { przydomek = "Azhag 'Rzeznik', uruk", swiat = "Srodziemie" },
  { przydomek = "Ugluk, uruk z Isengardu", swiat = "Srodziemie" },
  { przydomek = "Thrungor Zelazna Piesc, Lowca Nieumarlych", swiat = "Srodziemie" },
  { przydomek = "Jaskiniowy Troll", swiat = "Srodziemie" },
  { przydomek = "Zguba Durina, Czarny Plomien Undunu", swiat = "Srodziemie" },
  { przydomek = "Duch rycerza z Twierdzy w Gorach Mglistych", swiat = "Srodziemie" },
  { przydomek = "Shawn Stareg, Straznik Wiedzy", swiat = "Srodziemie" },
  { przydomek = "Demon z Mrocznego Lasu", swiat = "Srodziemie" },
  { przydomek = "Aelindra Silvaris, Lowca Cieni", swiat = "Srodziemie" },
  { przydomek = "Troll Morgotha, Straznik kufra", swiat = "Srodziemie" },
  { przydomek = "Rzecznik Saurona", swiat = "Srodziemie" },
  { przydomek = "Thasser 'Pozeracz', Przywodca gnolli z Twierdzy w Gorach Mglistych", swiat = "Srodziemie" },
  { przydomek = "Poblizniony warg z Gor Mglistych", swiat = "Srodziemie" },
  { przydomek = "Krol Dain", swiat = "Srodziemie" },
  { przydomek = "Lugdul, Poltroll z Morii", swiat = "Srodziemie" },
  { przydomek = "Vadomar Stareg, Straznik Krwii", swiat = "Srodziemie" },
  { przydomek = "Emmyrson Stareg, Straznik Pieczeci", swiat = "Srodziemie" },
  { przydomek = "Thalgor Wladca krain mroku, ten ktory nigdy nie zasnie", swiat = "Srodziemie" },
  { przydomek = "Oblakany Szaman", swiat = "Srodziemie" },
  -- Orchia (tabliczka kapitana balonu, 16.09.2026)
  { przydomek = "Frolan Zlowrogi, Straznik Krwawej Twierdzy w Chmurnych Szczytach", swiat = "Orchia" },
  { przydomek = "Ogrza Banda", swiat = "Orchia" },
  { przydomek = "Krolowa Harpii", swiat = "Orchia" },
  { przydomek = "Seneszal Zakonu Morglitha", swiat = "Orchia" },
  { przydomek = "Mumia w kurhanie", swiat = "Orchia" },
  { przydomek = "Mumia w grobowcu", swiat = "Orchia" },
  { przydomek = "Swiatynny Golem z kamienia", swiat = "Orchia" },
  { przydomek = "Lodowy Smok Zagadka", swiat = "Orchia" },
  { przydomek = "Grishnuk zwany Wscieklym, Prawa Reka Straznika Twierdzy w Chmurnych Szczytach", swiat = "Orchia" },
  { przydomek = "Przywodca Goborow z Rownin", swiat = "Orchia" },
  { przydomek = "Wazzock Nazrah, Herszt Goblinskiej Watahy", swiat = "Orchia" },
  { przydomek = "Ogromny Troll z Jaskini za Wodospadem", swiat = "Orchia" },
  { przydomek = "Herszt Koboldow z Jaskin zwany Okrutnym", swiat = "Orchia" },
  { przydomek = "Kolos, Potwor z Jaskini Trolli", swiat = "Orchia" },
  { przydomek = "Ogromny Galaterowaty Potwor", swiat = "Orchia" },
  { przydomek = "Kaplan Zmijoszponow", swiat = "Orchia" },
  { przydomek = "Licz w piramidzie", swiat = "Orchia" },
  { przydomek = "Prastary duch lodowego krola", swiat = "Orchia" },
  { przydomek = "Berserker Barbarzynca", swiat = "Orchia" },
  { przydomek = "Ramirez Nieumarly Kapitan Krwawej Mary", swiat = "Orchia" },
  { przydomek = "Wladca Hobgoblinow z Zamku", swiat = "Orchia" },
  { przydomek = "Ozywieniec na pustyni", swiat = "Orchia" },
  { przydomek = "Mroczny Kmaran Sithe", swiat = "Orchia" },
  { przydomek = "Mastah, Szef Karlow", swiat = "Orchia" },
  { przydomek = "Harpia Wampirzyca", swiat = "Orchia" },
}

-- Wpis tabliczki po dokladnym przydomku (bez wzgledu na wielkosc liter).
function B.tabliczka(przydomek)
  local n = wl.txt.norm(przydomek or "")
  if n == "" then return nil end
  for _, t in ipairs(B.PRZYDOMKI) do
    if wl.txt.norm(t.przydomek) == n then return t end
  end
  return nil
end

-- Wpis SPISU, do ktorego przypisano ten przydomek, albo nil.
function B.mobPrzydomka(przydomek)
  local n = wl.txt.norm(przydomek or "")
  for _, w in ipairs(B.SPIS) do
    if w.przydomek and wl.txt.norm(w.przydomek) == n then return w end
  end
  return nil
end

-- Swiat bossa: z przydomka (tabliczki), gdy go ma.
function B.swiat(wpis)
  local t = wpis and wpis.przydomek and B.tabliczka(wpis.przydomek)
  return t and t.swiat or ""
end

-- Przydomki z tabliczek, ktorych jeszcze nie polaczylismy z zadnym mobem -
-- "do odkrycia". Zwraca liste wpisow tabliczki (z polem swiat).
function B.nierozpoznane(swiat)
  local out = {}
  for _, t in ipairs(B.PRZYDOMKI) do
    if (swiat == nil or t.swiat == swiat) and not B.mobPrzydomka(t.przydomek) then
      out[#out + 1] = t
    end
  end
  return out
end

-- Rozbior tabliczki kapitana z linii gry (do testu na doslownym pliku
-- i na wypadek nowej tabliczki): "... z napisem 'S-R-O-D-Z-I-E-M-I-E'"
-- otwiera swiat, wiersze "| Przydomek |" to naglowki, "| xxx |" to wpisy.
function B.przydomkiZTabliczki(linie)
  local out, swiat = {}, nil
  for _, l in ipairs(linie or {}) do
    local napis = l:match("z napisem '([^']+)'")
    if napis then
      napis = napis:gsub("%-", "")
      swiat = napis:sub(1, 1):upper() .. napis:sub(2):lower()
    else
      local tresc = l:match("^%s*|%s*(.-)%s*|%s*$")
      if tresc and tresc ~= "" and tresc ~= "Przydomek" then
        tresc = tresc:gsub(",%s*$", "")
        out[#out + 1] = { przydomek = tresc, swiat = swiat or "" }
      end
    end
  end
  return out
end

-- ===========================================================================
-- Rdzenie slow i dopasowanie
-- ===========================================================================

-- Rdzen slowa: to, co zostaje wspolne we wszystkich przypadkach.
--   wielki -> wielk (wielkiego, wielkim, wielkiemu)
--   mumia  -> mumi  (mumii, mumie)
--   ozywieniec -> ozywien (ozywienca - ruchome "e")
--   minotaur, Mastah, troll, ogr -> bez zmian (minotaura, Mastahem, trolla, ogrem)
function B.rdzenSlowa(slowo)
  local s = wl.txt.norm(slowo)
  if #s > 5 and s:sub(-3) == "iec" then return s:sub(1, -4) end
  if #s > 3 and s:sub(-1):match("[aeiouy]") then return s:sub(1, -2) end
  return s
end

-- Zdejmuje "splugawiony" (w kazdej odmianie) - wariant splugawiony to ten sam boss.
function B.bezSplugawienia(nazwa)
  local slowa = {}
  for s in wl.txt.norm(nazwa):gmatch("%S+") do
    if s:sub(1, 9) ~= "splugawio" then slowa[#slowa + 1] = s end
  end
  return table.concat(slowa, " ")
end

-- Po rdzeniu moze stac koncowka odmiany - najdluzsze polskie to cztery
-- litery ("-iego", "-iemu"). Wiecej niz cztery to juz inne slowo: "star"
-- + "ozytna" nie ma prawa zrobic ze "starozytnej mumii" naszej "starej mumii".
local KONCOWKA_LUA = "%a?%a?%a?%a?"
local KONCOWKA_PCRE = "\\w{0,4}"

-- Wzorzec Lua na bossa w dowolnym przypadku:
-- "%f[%a]wielk%a?%a?%a?%a?%s+potezn%a?%a?%a?%a?%s+minotaur%a?%a?%a?%a?%f[%A]".
local function wzorzecLua(wpis)
  local czesci = {}
  for s in wl.txt.norm(wpis.nazwa):gmatch("%S+") do
    czesci[#czesci + 1] = B.rdzenSlowa(s) .. KONCOWKA_LUA
  end
  return "%f[%a]" .. table.concat(czesci, "%s+") .. "%f[%A]"
end

-- Wzorzec PCRE (do triggera) na to samo:
-- "\bwielk\w{0,4}\s+potezn\w{0,4}\s+minotaur\w{0,4}\b".
local function wzorzecPcre(wpis)
  local czesci = {}
  for s in wl.txt.norm(wpis.nazwa):gmatch("%S+") do
    czesci[#czesci + 1] = B.rdzenSlowa(s) .. KONCOWKA_PCRE
  end
  return "\\b" .. table.concat(czesci, "\\s+") .. "\\b"
end

-- Wpis slownika dla NAZWY moba (w dowolnym przypadku, z "splugawiony" albo
-- bez) albo nil. Cala nazwa musi pasowac do wzorca z rdzeni - NIE przez
-- wl.lup.toSamo: tamto uznaje "starozytna mumie" za "stara mumie" (wspolne
-- "star" wystarcza mu przy nazwach przedmiotow), a tu to bylby falszywy boss.
function B.znajdz(nazwa)
  local n = B.bezSplugawienia(nazwa or "")
  if n == "" then return nil end
  for _, wpis in ipairs(B.SPIS) do
    if n:match("^" .. wzorzecLua(wpis) .. "$") then return wpis end
  end
  return nil
end

function B.czyBoss(nazwa)
  return B.znajdz(nazwa) ~= nil
end

-- Boss wspomniany GDZIEKOLWIEK w linii ("Koncentrujesz sie na walce
-- z wielkim poteznym minotaurem.", opis lokacji "Mastah i Gorzom."). Zwraca
-- wpis i dopasowany fragment albo nil.
function B.wLinii(linia)
  local n = wl.txt.norm(linia or "")
  if n == "" then return nil end
  for _, wpis in ipairs(B.SPIS) do
    local od, do_ = n:find(wzorzecLua(wpis))
    if od then return wpis, n:sub(od, do_) end
  end
  return nil
end

-- Jeden wzorzec PCRE na wszystkich bossow naraz - dla triggera alarmu.
-- (?i), bo w opisie lokacji imie stoi z wielkiej litery, a w walce po
-- przecinku z malej.
function B.wzorzecTriggera()
  local alternatywy = {}
  for _, wpis in ipairs(B.SPIS) do alternatywy[#alternatywy + 1] = wzorzecPcre(wpis) end
  return "(?i)(?:" .. table.concat(alternatywy, "|") .. ")"
end

-- "Aer_morkir-Carm_morkir, Ruiny" -> "Aer_morkir-Carm_morkir", "Ruiny"
function B.domenaZObszaru(obszar)
  obszar = wl.txt.trim(obszar or "")
  local d, o = obszar:match("^(.-),%s*(.+)$")
  if d then return wl.txt.trim(d), wl.txt.trim(o) end
  return obszar, ""
end

end
