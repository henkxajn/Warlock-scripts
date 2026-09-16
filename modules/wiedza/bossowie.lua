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
-- SKAD TA LISTA
--   Z bazy uzytkownika (Database_wlznaleziska.db, 1772 wierszy, 16.09.2026):
--   moby, po ktorych rytual albo oglad zostawily kilka rzeczy naraz, w tym
--   rzeczy w poswiacie, albo ktore maja imie wlasne. Kazdy wpis ma w polu
--   "zrodlo" dowod z bazy. Wpisy z "niepewny = true" to domysl (wodz, ktory
--   moze byc zwyklym mobem) - karta pokazuje je z "(?)". Lista bossow z dwoch
--   domen gry, o ktorej mowil uzytkownik, dojdzie tutaj, gdy ja przysle.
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
    zrodlo = "rytual 16.09: lodowate blyszczace ostrze w teczowej poswiacie (suma 12, 31 zl)" },
  { nazwa = "tytaniczny ogromny troll", domena = "Jaskinie", obszar = "Jaskinia2",
    zrodlo = "rytual 14.09 i 15.09: lodowy blyszczacy kirys w poswiacie, misterny nowy puklerz, masywny ciezki kafar, ciezki napiersnik, kosc trolla" },
  { nazwa = "monstrualny tepooki ogr", domena = "Gory_archonie-Ranhar_gar", obszar = "Las_Gnolli",
    zrodlo = "oglad i rytual 16.09: jasniejacy ozdobny mlot w poswiacie (suma 15), blekitny nowy kirys, zdobiona masywna kolczuga, lsniace rekawice kolcze i buty" },
  { nazwa = "wytatuowany muskularny ozywieniec", domena = "Poludniowa", obszar = "Nekropolis",
    zrodlo = "rytual 14.09: caly komplet spizowy - miecz, pancerz, nagolenniki, okragla tarcza" },
  { nazwa = "silny wielki gobor", domena = "Gobory",
    zrodlo = "rytual 13.09 i 15.09, oglad 15.09: matowy solidny kirys w poswiacie (47 zl); 'ocen': 'najwiekszy i zapewne najgrozniejszy gobor, jakiego kiedykolwiek widziales'" },
  { nazwa = "silny wielki hobgobor", domena = "Gobory",
    zrodlo = "rytual 13.09: dluga lekka tunika (ochrona 9), ciezki czarny helm; cialo: posrebrzany klucz" },
  { nazwa = "Mastah", domena = "Impur_kir-Dargor_kir", obszar = "Jaskinie_Karlow",
    zrodlo = "rytual 12.09: bojowy posrebrzany gwiazdzisty mlot w poswiacie (40 zl), grafitowa skorzana para rekawiczek w poswiacie, stara mithrylowa moneta; walka 16.09: jasniejacy ozdobny kafar w poswiacie; imie wlasne",
    uwaga = "krzyczy 'Do broni! Atakuja!!' - zbiega sie straz" },
  { nazwa = "rogaty koszmarny uruk", domena = "Dol-Guldur", obszar = "Wieza",
    zrodlo = "oglad i rytual 15.09: czarna zlowieszcza maska w poswiacie, starozytny grawerowany topor bojowy, prostokatna potezna tarcza, czarna kolczasta para naramiennikow (ochrona 9)" },
  { nazwa = "wytatuowany okrutny kobold", domena = "Camond-Adar", obszar = "Jaskinie",
    zrodlo = "oglad i rytual 15.09: kolczasta potezna zbroja plytowa w poswiacie, bojowy ciezki buzdygan; cialo: rozmyta niebieska ksiazka (37 zl, PERM, +6 do walki)" },
  { nazwa = "Uguluk", domena = "Wioska_Goblinow",
    zrodlo = "cialo 11.09 i oglad 15.09: starozytna obsydianowa partyzana (suma 18), stalowy ciezki kirys, ciezka stalowa para nareczakow i nagolennikow; imie wlasne" },
  { nazwa = "dumny wladczy hobgoblin", domena = "Trakt_Krolewski", obszar = "hobgobliny", niepewny = true,
    zrodlo = "oglad 15.09 (wariant splugawiony): plomienny inkrustowany buzdygan i skorzany zdobiony pancerz w poswiacie; ale 'wladczy' nosza tez zwykli wodzowie hobgoborow",
    uwaga = "wodz - moze byc zwyklym mobem; zdecyduj po liscie z gry" },
}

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
