-- ---------------------------------------------------------------------------
-- modules/walka_kolory.lua - JEDEN MALARZ na linie walki.
--
-- CZEGO CHCIALES (27.09.2026)
--   "przeanalizuj logi i poprawmy dzialanie obecnych skryptow na kolorowanie
--    opisow walk. niektore zrobilem sam, a niektore sa z paczki dolaczonej do
--    Warlocka. i mam troche chaos w tych kolorach. Chce to zunifikowac (...)"
--
-- Paleta i jej uzasadnienie siedza w modules/wiedza/kolory.lua, drabiny sily
-- ciosu w modules/wiedza/skale.lua. Tutaj jest tylko trzy rzeczy: ROZBIOR
-- linii (kto kogo i jak mocno), MALOWANIE i WYGASZANIE starych malarzy.
--
-- ---------------------------------------------------------------------------
-- CO POKAZAL POMIAR (cztery logi, 85 137 linii logicznych, 30 358 walki)
-- ---------------------------------------------------------------------------
--   * 30% linii walki NIE KOLOROWALO nic. Najwieksze dziury: parowanie ciosu
--     przez kogos trzeciego (2277 linii - paczka ma tylko "ja paruje"
--     i "ktos paruje MOJ cios", nie ma wariantu dla najemnika), cios
--     zatrzymany przez zbroje kogos trzeciego (2591) i "X osuwa sie na ziemie
--     w agonii" (707).
--   * 13% linii malowalo dwa albo trzy triggery po kolei.
--   * Trzy rozne skale sily na ekranie naraz: [CIOS n/8], [CIOS n/7],
--     [SZ n/8]. Ten sam cios, inny ulamek (patrz wl.skale, sekcja WALKA).
--   * Trzy z czterech osi mialy ten sam kolor, bo paczka odroznia tylko "ja"
--     od "nie ja" (triggers/spece.lua, zmienna czy_to_ty).
--
-- ---------------------------------------------------------------------------
-- DLACZEGO ROZBIOR WYCHODZI JEDNOZNACZNIE
-- ---------------------------------------------------------------------------
-- Bo gra mowi o mnie w DRUGIEJ OSOBIE ("nacinasz", "unikasz", "parujesz"),
-- o mnie jako celu przez "cie" / "ciebie" / "twoja", a o najemniku PO IMIENIU
-- - jednym slowem z wielkiej litery, ktore wl.najemnik juz zna. Trzy zrodla,
-- ktore nie moga sie pomylic ze soba.
--
-- Zmierzone: probny klasyfikator na tej samej regule przypisal os 96% linii
-- walki, a KAZDY podejrzany przypadek z pozostalych 4% okazal sie falszywa
-- sklejka tools/rozwin_log.py - dwiema osobnymi wiadomosciami gry w jednej
-- linii pliku. W Mudlecie kazda z nich jest osobna linia, wiec tego problemu
-- tam nie ma.
--
-- ---------------------------------------------------------------------------
-- CZEGO CELOWO NIE ROZBIERAMY: GRANICY MIEDZY CELEM A BRONIA
-- ---------------------------------------------------------------------------
-- W zdaniu "Gladko szeroko kroisz czerwonookiego mlodego hobgoblina lodowatym
-- blyszczacym ostrzem trafiajac w korpus" nie ma znacznika, ktory oddzielalby
-- nazwe celu od nazwy broni. Paczka zgaduje to po zgodnosci koncowek
-- przymiotnikow (triggers/walka.lua, petla po s[i]:sub(-1)), a nasze
-- modules/walka.lua ODRZUCILO ten ksztalt zdania po pomiarze: 11 rozbiorow
-- na 365 wychodzilo krzywo.
--
-- Wiec nie rozbieramy. Malujemy CALA LINIE barwa osi, a jasniej tylko
-- fraze rany i ogon zywiolakowy - jedno i drugie da sie znalezc slownikiem,
-- bez zgadywania. Nazwe celu podswietlamy neutralnie TYLKO tam, gdzie gra
-- sama ja oddzielila ("..., lecz <nazwa> zastawia sie ...").
--
-- ---------------------------------------------------------------------------
-- LICZNIKI /stats def ZOSTAJA
-- ---------------------------------------------------------------------------
-- Statystyki obronne paczki (alias "/stats def", statystyka/counter/counter.lua)
-- byly liczone przez te same triggery, ktore tu wygaszamy. Liczymy je wiec
-- sami, do tej samej globalnej tabeli stats.defensywne - i jestesmy jej
-- JEDYNYM pisarzem, wiec nie ma mowy o podwojnym liczeniu.
--
-- W grze:  wl kolory                       paleta na prawdziwych przykladach
--          wl kolory jasnosc [-3..3]       cala paleta jasniej / ciemniej
--          wl kolory znaczniki wl|wyl      cyfra sily przed linia
--          wl kolory surowe                co rozebral rozbior, bez malowania
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/walka_kolory.lua wymaga wl.txt")
assert(wl.skale and wl.skale.rana, "modules/walka_kolory.lua wymaga wl.skale (wiedza/skale.lua)")
assert(wl.kolory, "modules/walka_kolory.lua wymaga wl.kolory (wiedza/kolory.lua)")
assert(wl.widok, "modules/walka_kolory.lua wymaga wl.widok")

local txt, S, KOL = wl.txt, wl.skale, wl.kolory

local K = {}
wl.walkaKolory = K

K.licznik = {
  linii = 0,          -- ile linii pomalowalismy
  bezOsi = 0,         -- wzorzec zlapal, rozbior nie wskazal osi
  osie = {},          -- ["jaWrog"] = n
  rodzaje = {},       -- ["tarcza"] = n
  zywiolaki = {},     -- ["lod"] = n
  nieznanaRana = 0,
}
K.ostatnie = {}       -- ostatnie rozbiory do "wl kolory surowe"
local MAX_OSTATNICH = 12

-- ===========================================================================
-- Kto jest NASZ
-- ===========================================================================
-- Dwa zrodla naraz, bo zadne samo nie wystarcza:
--   * wl.najemnik zna imiona z tekstu gry ("Wzywasz Brumba, placac",
--     "X dolacza do twojej druzyny", tabela "nalista") - takze PRZED pierwszym
--     rozkazem, i trwale w bazie;
--   * GMCP (gmcp.Objects) wie, kto stoi w lokacji i ma flagi team / mercenary
--     / avatar - stad wychodzi drugi gracz w druzynie, ktorego imienia nie
--     poznalibysmy z zadnej linii.
--
-- Imie wraca odmienione ("Gorzoma", "Gorzomowi", "Gorzomem", "Gorzomie"),
-- wiec porownujemy poczatek slowa z luzem na koncowke - tak samo, jak robi to
-- wl.bossowie.znajdz i W.czesciCiala w modules/walka.lua. Ta sama regula
-- odsiewa "Gorzomie" i nie lapie niczego innego: imiona w Warlocku sa
-- jednowyrazowe i z wielkiej litery.
local LUZ_ODMIANY = 4

K.nasi = {}            -- klucz norm (mianownik) -> skad
K.mojeImie = ""

function K.dodajNaszego(imie, skad)
  local k = txt.norm(imie)
  if k == "" or #k < 3 then return false end
  if K.nasi[k] then return false end
  K.nasi[k] = skad or "?"
  return true
end

-- Odswiezenie listy. Wolane rzadko (przy ladowaniu i raz na kilka sekund
-- z linii walki), bo przechodzi po tabelach GMCP.
K.odswiezoneO = 0
function K.odswiezNaszych(teraz)
  teraz = teraz or os.time()
  if teraz - K.odswiezoneO < 5 then return end
  K.odswiezoneO = teraz

  local n = rawget(wl, "najemnik")
  if type(n) == "table" then
    if type(n.imie) == "string" and n.imie ~= "" then K.dodajNaszego(n.imie, "najemnik") end
    if type(n.znani) == "table" then
      for k in pairs(n.znani) do K.dodajNaszego(k, "najemnik") end
    end
  end

  -- GMCP: sam czytam Objects, zeby nie uzaleznic sie od expowiska (ono
  -- laduje sie pozniej i moze byc wylaczone).
  local g = rawget(_G, "gmcp")
  local info = g and g.Char and g.Char.Info
  if type(info) == "table" and type(info.name) == "string" then
    K.mojeImie = txt.norm(info.name)
  end
  local O = g and g.Objects
  local sc = rawget(_G, "scripts")
  local zebrane = (type(sc) == "table" and type(sc.walka) == "table"
                   and type(sc.walka.objects) == "table") and sc.walka.objects or nil
  local zrodla = {}
  if type(O) == "table" and type(O.Data) == "table" then zrodla[#zrodla + 1] = O.Data end
  if zebrane then zrodla[#zrodla + 1] = zebrane end
  for _, tabela in ipairs(zrodla) do
    for _, v in pairs(tabela) do
      if type(v) == "table" and type(v.desc) == "string" then
        local nasz = (tonumber(v.team) == 1) or (tonumber(v.mercenary) == 1)
                     or (tonumber(v.avatar) == 1) or (v.entity_type == "mercenary")
        if nasz then
          -- desc bywa wielowyrazowe u mobow, ale nasi to zawsze jedno imie.
          local imie = v.desc:match("^(%u%a+)$")
          if imie then K.dodajNaszego(imie, "gmcp") end
        end
      end
    end
  end
end

-- Czy w tym fragmencie stoi ktos z naszych? Zwraca dopasowane slowo (tak, jak
-- stoi w tekscie) albo nil.
function K.naszWe(fragment)
  local f = tostring(fragment or "")
  if f == "" then return nil end
  for slowo in f:gmatch("%u%a+") do
    local k = txt.norm(slowo)
    if K.nasi[k] then return slowo end
    for imie in pairs(K.nasi) do
      if #k > #imie and #k - #imie <= LUZ_ODMIANY and k:sub(1, #imie) == imie then
        return slowo
      end
    end
  end
  return nil
end

-- Czy ktos z naszych jest PODMIOTEM, czyli stoi na samym poczatku zdania?
function K.naszNaPoczatku(fragment)
  local slowo = tostring(fragment or ""):match("^%s*(%u%a+)")
  if not slowo then return nil end
  local k = txt.norm(slowo)
  if K.nasi[k] then return slowo end
  for imie in pairs(K.nasi) do
    if #k > #imie and #k - #imie <= LUZ_ODMIANY and k:sub(1, #imie) == imie then
      return slowo
    end
  end
  return nil
end

-- ===========================================================================
-- Slowka, po ktorych poznajemy osobe
-- ===========================================================================

-- Formy drugiej osoby. Zamknieta lista, nie wzorzec "\w+sz" - inaczej nazwa
-- moba konczaca sie na "sz" wygladalaby jak moj cios.
-- Wszystkie zmierzone w logach poza oznaczonymi; sila ciosu ma wlasne formy
-- w wl.skale.RANY, tu chodzi TYLKO o rozpoznanie osoby.
local DRUGA_OSOBA = {}
for _, w in ipairs({
  -- ataki i obrona
  "wyprowadzasz", "wykonujesz", "atakujesz", "unikasz", "parujesz",
  "zastawiasz", "uchylasz", "zabiles", "trafiasz", "probujesz",
  -- spece szermierza (1084 linie w logach)
  "przemykasz", "przeskakujesz", "markujesz", "napierasz", "mlynkujesz",
  -- czasowniki ran w drugiej osobie
  "nacinasz", "rozcinasz", "kroisz", "tniesz", "rozplatujesz",
  "nakluwasz", "klujesz", "dzgasz", "pchasz", "dziurawisz", "nabijasz",
  "przebijasz", "muskasz", "obijasz", "uderzasz", "tluczesz", "gruchoczesz",
  "kruszysz", "rozgniatasz", "miazdzysz", "ranisz", "masakrujesz",
  "sieczesz", "rabiesz", "rzniesz",
}) do DRUGA_OSOBA[w] = true end

function K.drugaOsoba(fragment)
  local f = txt.male(tostring(fragment or ""))
  for slowo in f:gmatch("%a+") do
    if DRUGA_OSOBA[slowo] then return slowo end
  end
  return nil
end

-- "cie" / "ciebie" / "ci" / "twoj..." - cios skierowany we mnie.
-- "ci" tylko w zwrocie "nie wyrzadzajac ci", bo samo "ci" jest tez koncowka
-- wielu slow i zaimkiem w innych zdaniach.
function K.doMnie(fragment)
  local f = txt.male(tostring(fragment or ""))
  if f:find("%f[%a]cie%f[%A]") then return "cie" end
  if f:find("%f[%a]ciebie%f[%A]") then return "ciebie" end
  if f:find("%f[%a]tob[ie][ei]%f[%A]") then return "tobie" end
  if f:find("%f[%a]twoj") or f:find("%f[%a]twej%f[%A]") or f:find("%f[%a]twa%f[%A]") then return "twoj" end
  if f:find("nie wyrzadzajac ci ") then return "ci" end
  return nil
end

-- ===========================================================================
-- Rozbior
-- ===========================================================================

-- Zdejmuje z linii to, czego nie wypisal serwer: znak zachety przyklejony
-- przy szybkich komendach, znaczek gry przed linia ("? " przed specem
-- szermierza - 560 razy w logach) i liczniki dorysowane przez skrypty.
-- Ta sama funkcja co w modules/walka.lua - jesli tam sie zmieni, zmienic tu.
local function zdejmijPrefiksy(l)
  l = l:gsub("^[>%s]+", "")
  l = l:gsub("^[%^%*#%+~%?]%s+", "")
  while true do
    local reszta = l:match("^%[[^%]]*%]%s+(.*)$")
    if not reszta then break end
    l = reszta
  end
  return l
end
K.zdejmijPrefiksy = zdejmijPrefiksy

-- ===========================================================================
-- Czego NIE tykamy: magii
-- ===========================================================================
-- Lanca i modlitwy maja wlasnego malarza - modules/magia.lua. Ma tam wlasna,
-- osmiostopniowa drabine sily ("Ostrze wloczni zanurza sie w nim wyraznie")
-- i wlasne liczniki, a od 27.09.2026 bierze barwy z tej samej palety
-- (wl.kolory), wiec nic sie nie rozjezdza. Gdybysmy nie odpuscili tych linii,
-- zrobilibysmy dokladnie to, co mielismy naprawic: dwoch malarzy na jednej
-- linii.
--
-- Bez tej listy 326 linii lancy w czterech logach wchodzilo tu jako "spec",
-- bo konczy je "pozostawiajac po sobie ziejacy pustka otwor" - fraza z tej
-- samej rodziny slow, co rany speca rapiera.
K.MAGIA = {
  "spleciona ze swiatla lanca",
  "ostrze wloczni zanurza sie",
  "delikatnym gestem rak posylasz",
  "cel twojego zaklecia",
  "uskakuje przed pedzacym pociskiem",
  "wyciagasz reke nad",
  "otwierasz dlonie",
}

function K.czyMagia(tekstMalymi)
  for _, fraza in ipairs(K.MAGIA) do
    if tostring(tekstMalymi or ""):find(fraza, 1, true) then return fraza end
  end
  return nil
end

-- Kto ATAKUJE w tym czlonie. Podmiot stoi na poczatku, wiec imienia szukamy
-- tylko tam - i UMYSLNIE nie pytamy tu o "cie"/"ciebie": w zdaniu
-- "Hobgoblin pcha cie wlocznia w lewa dlon, lecz ..." slowo "cie" mowi, ze to
-- JA jestem celem, a nie napastnikiem. Pierwsza wersja pytala i wychodzilo
-- z tego "ja bije ja".
local function stronaAtakujacego(fragment)
  if K.drugaOsoba(fragment) then return "ja" end
  if K.naszNaPoczatku(fragment) then return "najm" end
  return "wrog"
end

-- Kto SIE BRONI. Tez podmiot, ale gra wstawia przed imie przyslowek
-- ("lecz Gorzom z trudem paruje"), a czasem zamiast imienia pisze zaimek
-- ("lecz on uchyla sie") - dlatego imienia szukamy w calym czlonie.
local function stronaObroncy(fragment)
  if K.drugaOsoba(fragment) then return "ja" end
  if K.doMnie(fragment) then return "ja" end
  if K.naszWe(fragment) then return "najm" end
  return "wrog"
end

local OSIE_Z_PARY = {
  ["ja|wrog"]   = "jaWrog",
  ["najm|wrog"] = "najmWrog",
  ["wrog|ja"]   = "wrogJa",
  ["wrog|najm"] = "wrogNajm",
}

-- Para stron -> nazwa osi. Nil, gdy pary nie ma w palecie: mob bije moba
-- ("wrog|wrog"), ja lecze najemnika ("ja|najm") albo najemnik zaslania
-- najemnika. Takich linii NIE malujemy - lepiej zostawic domyslny kolor niz
-- sklamac, kto kogo bil.
function K.os(od, do_)
  return OSIE_Z_PARY[tostring(od) .. "|" .. tostring(do_)]
end

-- Rozbior JEDNEJ linii. Czysta funkcja: zero Mudleta, zero malowania -
-- dzieki temu test karmi ja prawdziwymi liniami z logu poza gra.
--
-- Zwraca tablice albo nil:
--   os        "jaWrog" | "najmWrog" | "wrogJa" | "wrogNajm" | nil
--   rodzaj    "trafienie" | "spec" | "unik" | "parowanie" | "tarcza"
--             | "zbroja" | "pudlo" | "zgon" | "agonia" | "atak"
--   moc       0..9 (0 = cios nie wszedl)
--   cel       fragment do neutralnego podswietlenia (albo nil)
--   rana      wynik wl.skale.rana (albo nil)
--   zywiol    wynik wl.skale.zywiolak (albo nil)
--   od, do_   strony, dla diagnostyki
function K.linia(tekst)
  local l = zdejmijPrefiksy(txt.clean(tekst or ""))
  if l == "" then return nil end
  local m = txt.male(l)
  -- Magia ma wlasnego malarza (modules/magia.lua) - patrz K.MAGIA.
  if K.czyMagia(m) then return nil end

  local r = { moc = 0, zywiol = S.zywiolak(l) }

  -- --- 1. dwa czlony: "<atak>, lecz <obrona>" -----------------------------
  -- 10 764 razy z przecinkiem i 363 bez (spec szermierza: "... probujac
  -- trafic stara mumie lecz ona unika trafienia"), wiec przecinka nie
  -- wymagamy. "ale" i "jednak" nie sa tu spojnikami obrony - zmierzone:
  -- zadna linia obrony ich nie uzywa.
  local atak, obrona = l:match("^(.-)%f[%a]lecz%f[%A]%s+(.+)$")
  if atak and obrona then
    local mo = txt.male(obrona)
    local rodzaj
    if mo:find("zastawia sie") or mo:find("zastawiasz sie") then rodzaj = "tarcza"
    elseif mo:find("paruje") or mo:find("parujesz") or mo:find("zblokowac") then rodzaj = "parowanie"
    elseif mo:find("unika") or mo:find("unikasz") or mo:find("uchyla") or mo:find("uchylasz")
        or mo:find("uskakuje") or mo:find("uskakujesz") then rodzaj = "unik"
    elseif mo:find("zatrzymuje sie") or mo:find("krzywdy") or mo:find("wyparowany")
        or mo:find("niweluje sile") then rodzaj = "zbroja"
    end
    if rodzaj then
      r.rodzaj = rodzaj
      r.od = stronaAtakujacego(atak)
      r.do_ = stronaObroncy(obrona)
      -- Czlon ataku moze wprost nazwac cel: "Hobgoblin pcha CIE wlocznia
      -- w lewa dlon, lecz jego bron ... zatrzymuje sie na ...". Ten czlon
      -- obrony nie mowi o mnie ani slowem (gra pisze "jego bron", nie "twoja
      -- zbroja"), wiec bez tego wpisu wyszlaby os wrog -> wrog i linia
      -- o ciosie we MNIE zostalaby bez koloru. Wzorzec paczki zbroja_moja
      -- wymaga "na twojej", ktorego w tych dwoch liniach z logow nie ma -
      -- dlatego paczka tez ich nie kolorowala.
      if K.doMnie(atak) then
        r.do_ = "ja"
      elseif r.do_ == "wrog" and r.od ~= "najm" and K.naszWe(atak) then
        r.do_ = "najm"
      end
      r.os = K.os(r.od, r.do_)
      -- Nazwa obroncy stoi zaraz po "lecz", przed przyslowkiem albo
      -- czasownikiem. Bierzemy ja tylko wtedy, gdy zaczyna sie z wielkiej
      -- litery (imie naszego) - u mobow nazwa jest wielowyrazowa i malymi,
      -- wiec nie ma pewnej granicy.
      r.cel = obrona:match("^(%u%a+)%f[%A]")
      return r
    end
  end

  -- --- 2. zbroja zatrzymala cios ------------------------------------------
  -- "X tnie <bron> Gorzoma w korpus, trafiajac go nieszkodliwie w <zbroja>."
  -- 2620 linii, przysowek ZAWSZE "nieszkodliwie" (2620 na 2620 zmierzone).
  -- MUSI stac przed rozbiorem rany: w tym zdaniu jest czasownik "tnie"
  -- albo "uderza", ktory sam w sobie znaczy trafienie.
  local przedZbroja = m:match("^(.-)trafiajac %a+ nieszkodliwie w ")
  if przedZbroja then
    r.rodzaj = "zbroja"
    local przed = l:sub(1, #przedZbroja)
    r.od = K.naszNaPoczatku(przed) and "najm" or "wrog"
    if K.doMnie(przed) then r.do_ = "ja"
    elseif r.od ~= "najm" and K.naszWe(przed) then r.do_ = "najm"
    else r.do_ = "wrog" end
    r.os = K.os(r.od, r.do_)
    r.cel = K.naszWe(przed)
    return r
  end

  -- "... nie wyrzadzajac ci zadnej krzywdy" / "zatrzymuje sie na twojej ..."
  -- / "caly impet uderzenia wyparowany zostaje przez ..." - te same trzy
  -- zdania, co wzorce zbroja_moja / zbroja_moja_ani paczki. W czterech logach
  -- wariant z "ci" nie padl ani razu (gracz stoi w drugim szeregu), wiec
  -- zostaje tu na wiare wzorca paczki, nie z pomiaru.
  if m:find("nie wyrzadzajac %a+ zadnej krzywdy") or m:find("zatrzymuje sie na ")
     or m:find("wyparowany zostaje przez ") or m:find("niweluje sile ciosu") then
    r.rodzaj = "zbroja"
    r.od = K.naszNaPoczatku(l) and "najm" or "wrog"
    if K.doMnie(l) then r.do_ = "ja"
    elseif r.od ~= "najm" and K.naszWe(l) then r.do_ = "najm"
    else r.do_ = "wrog" end
    r.os = K.os(r.od, r.do_)
    return r
  end

  -- --- 3. uniki bez "lecz" -------------------------------------------------
  -- "Stara mumia powolnie unika twojego ciecia ..." - 1530 linii
  if m:find("unika twoj") then
    r.rodzaj, r.od, r.do_ = "unik", "ja", "wrog"
    r.os = K.os("ja", "wrog")
    return r
  end
  -- "Plynnie unikasz uderzenia zdobionym mlotem starej mumii." - 789 linii
  if m:find("%f[%a]unikasz%f[%A]") or m:find("udaje ci sie uniknac") then
    r.rodzaj, r.od, r.do_ = "unik", "wrog", "ja"
    r.os = K.os("wrog", "ja")
    return r
  end
  -- "<KTO> <przyslowek> unika (ciecia|pchniecia|uderzenia) <bron> <KOGO>."
  -- Unikajacy jest podmiotem, atakujacy stoi w dopelniaczu na koncu.
  local przedUnikiem, poUnikiem = l:match("^(.-)%s+unika%s+(.+)$")
  if przedUnikiem and poUnikiem
     and (txt.male(poUnikiem):find("^ciecia") or txt.male(poUnikiem):find("^pchniecia")
          or txt.male(poUnikiem):find("^uderzenia")) then
    r.rodzaj = "unik"
    local dodgerNasz = K.naszNaPoczatku(przedUnikiem) ~= nil
    local atakujacyNasz = K.naszWe(poUnikiem) ~= nil
    if dodgerNasz and not atakujacyNasz then
      r.od, r.do_ = "wrog", "najm"
      r.cel = K.naszNaPoczatku(przedUnikiem)
    elseif atakujacyNasz and not dodgerNasz then
      r.od, r.do_ = "najm", "wrog"
      r.cel = K.naszWe(poUnikiem)
    else
      -- Nikt nasz w zdaniu: mob unika ciosu moba. Nie nasza sprawa.
      r.od, r.do_ = "wrog", "wrog"
    end
    r.os = K.os(r.od, r.do_)
    return r
  end

  -- --- 4. pudlo ------------------------------------------------------------
  if m:find("nie udaje sie trafic") then
    r.rodzaj = "pudlo"
    local przed = l:match("^(.-)%s+nie udaje sie trafic") or l
    local po = l:match("nie udaje sie trafic%s+(.*)$") or ""
    r.od = K.naszNaPoczatku(przed) and "najm" or "wrog"
    if K.doMnie(po) then r.do_ = "ja"
    elseif K.naszWe(po) then r.do_ = "najm"
    else r.do_ = "wrog" end
    r.os = K.os(r.od, r.do_)
    r.cel = K.naszWe(po)
    return r
  end

  -- --- 5. zgony ------------------------------------------------------------
  if m:find("^zabiles%f[%A]") then
    r.rodzaj, r.moc, r.od, r.do_ = "zgon", 9, "ja", "wrog"
    r.os = K.os("ja", "wrog")
    return r
  end
  local zabojca, ofiara = l:match("^(.-)%s+zabil[ao]?%s+(.+)$")
  if zabojca and ofiara then
    r.rodzaj, r.moc = "zgon", 9
    r.od = K.naszNaPoczatku(zabojca) and "najm" or "wrog"
    if K.doMnie(ofiara) then r.do_ = "ja"
    elseif K.naszWe(ofiara) then r.do_ = "najm"
    else r.do_ = "wrog" end
    r.os = K.os(r.od, r.do_)
    r.cel = K.naszWe(ofiara) or K.naszNaPoczatku(zabojca)
    return r
  end
  -- "X osuwa sie na ziemie w agonii." Gra NIE mowi, kto dobil - 707 linii.
  -- Bez osi, wlasny neutralny kolor (wl.kolory.ZGON_OBCY).
  if m:find("osuwa sie na ziemie w agonii") then
    r.rodzaj, r.moc = "agonia", 9
    return r
  end

  -- --- 6. poczatek walki ---------------------------------------------------
  if m:find("^atakujesz%f[%A]") then
    r.rodzaj, r.od, r.do_ = "atak", "ja", "wrog"
    r.os = K.os("ja", "wrog")
    return r
  end
  local napastnik, cel = l:match("^(.-)%s+atakuje%s+(.+)$")
  if napastnik and cel then
    r.rodzaj = "atak"
    r.od = K.naszNaPoczatku(napastnik) and "najm" or "wrog"
    if K.doMnie(cel) then r.do_ = "ja"
    elseif K.naszWe(cel) then r.do_ = "najm"
    else r.do_ = "wrog" end
    r.os = K.os(r.od, r.do_)
    r.cel = K.naszWe(cel)
    return r
  end

  -- --- 7. cios, ktory wszedl ----------------------------------------------
  -- Fraza rany ze slownika (wl.skale.rana) mowi, ile bolalo; osobe bierzemy
  -- najpierw z niej, a gdy jest bezosobowa (rzeczownik speca: "zostawiajac
  -- nikla ranke"), to z calej linii.
  local rana = S.rana(l)
  if rana then
    r.rana = rana
    r.moc = rana.moc or 1
    -- Trzy drabiny opisuja SPECE (manewry), nie zwykly cios - dostaja wiec
    -- znacznik [SZ n/9], tak jak dawala paczka.
    r.rodzaj = (rana.drabina == "spec" or rana.drabina == "specZywiolak"
                or rana.drabina == "specRapier") and "spec" or "trafienie"
    if rana.osoba == 2 then
      r.od, r.do_ = "ja", "wrog"
    elseif K.doMnie(l) then
      r.od, r.do_ = "wrog", "ja"
    elseif K.drugaOsoba(l) then
      r.od, r.do_ = "ja", "wrog"
    elseif K.naszNaPoczatku(l) then
      r.od, r.do_ = "najm", "wrog"
    elseif K.naszWe(l) then
      r.od, r.do_ = "wrog", "najm"
      r.cel = K.naszWe(l)
    else
      r.od, r.do_ = "wrog", "wrog"
    end
    r.os = K.os(r.od, r.do_)
    return r
  end

  -- --- 8. spec, ktory nie wszedl ------------------------------------------
  -- "? ... wyprowadzasz silne ciecie probujac trafic stara mumie lecz ona
  -- unika trafienia." zostaje zlapane wyzej (czlon "lecz"), ale warianty bez
  -- "lecz" - "mija jednak cel", "uchyla sie" - nie.
  if m:find("mija jednak cel") or m:find("uchyla sie przed tym ciosem") then
    r.rodzaj = "unik"
    if K.drugaOsoba(l) then r.od, r.do_ = "ja", "wrog"
    elseif K.naszNaPoczatku(l) then r.od, r.do_ = "najm", "wrog"
    elseif K.doMnie(l) then r.od, r.do_ = "wrog", "ja"
    elseif K.naszWe(l) then r.od, r.do_ = "wrog", "najm"
    else r.od, r.do_ = "wrog", "wrog" end
    r.os = K.os(r.od, r.do_)
    return r
  end

  return nil
end

-- ===========================================================================
-- Malowanie
-- ===========================================================================
-- Kolejnosc ma znaczenie:
--   1. cala linia barwa osi (szeroko),
--   2. fraza rany o dwa szczeble jasniej (to ona niesie sile),
--   3. ogon zywiolakowy barwa zywiolu (cecha broni, nie ciosu),
--   4. nazwa naszego neutralnie - zeby dalo sie ja przeczytac,
--   5. prefiks NA KONIEC, bo przesuwa wszystkie kolumny w linii.

local function malujLinie(rgb, tlo)
  local wybierz = rawget(_G, "selectCurrentLine")
  local ustaw = rawget(_G, "setFgColor")
  if type(wybierz) ~= "function" or type(ustaw) ~= "function" then return false end
  wybierz()
  ustaw(rgb[1], rgb[2], rgb[3])
  if tlo then
    local ustawTlo = rawget(_G, "setBgColor")
    if type(ustawTlo) == "function" then ustawTlo(tlo[1], tlo[2], tlo[3]) end
  end
  local zresetuj = rawget(_G, "resetFormat")
  if type(zresetuj) == "function" then zresetuj() end
  return true
end

local function malujFragment(fragment, rgb)
  if not fragment or fragment == "" or not rgb then return false end
  local wybierz = rawget(_G, "selectString")
  local ustaw = rawget(_G, "setFgColor")
  if type(wybierz) ~= "function" or type(ustaw) ~= "function" then return false end
  local gdzie = wybierz(fragment, 1)
  -- selectString oddaje pozycje albo -1. Bez tego sprawdzenia pomalowalibysmy
  -- to, co akurat bylo zaznaczone wczesniej (ta sama pulapka, co w magia.lua).
  if type(gdzie) == "number" and gdzie < 0 then return false end
  ustaw(rgb[1], rgb[2], rgb[3])
  local zresetuj = rawget(_G, "resetFormat")
  if type(zresetuj) == "function" then zresetuj() end
  return true
end

-- Liczniki paczki (/stats def). Jestesmy ich jedynym pisarzem, bo triggery,
-- ktore je liczyly, wygaszamy przy ladowaniu.
local DO_STATOW = {
  unik = "uniki", parowanie = "parowanie", tarcza = "tarcza",
  zbroja = "zbroja", pudlo = "miss", trafienie = "hit", spec = "hit",
}
local function liczStaty(r)
  -- Tylko to, co leci w NAS - tak liczyla paczka ("staty DEFENSYWNE").
  if r.do_ ~= "ja" then return end
  local pole = DO_STATOW[r.rodzaj]
  if not pole then return end
  local st = rawget(_G, "stats")
  if type(st) ~= "table" then st = {} rawset(_G, "stats", st) end
  st.defensywne = st.defensywne or {}
  st.defensywne[pole] = (st.defensywne[pole] or 0) + 1
  if r.rana and (r.rodzaj == "trafienie" or r.rodzaj == "spec") then
    st.defensywne.rany = st.defensywne.rany or {}
    st.defensywne.rany[r.rana.fraza] = (st.defensywne.rany[r.rana.fraza] or 0) + 1
  end
end

local function zlicz(gdzie, klucz)
  if not klucz then return end
  K.licznik[gdzie][klucz] = (K.licznik[gdzie][klucz] or 0) + 1
end

K.nieznaneRany = {}

function K.pomaluj(tekst)
  K.odswiezNaszych()
  local r = K.linia(tekst)
  if not r then return false end

  K.ostatnie[#K.ostatnie + 1] = { tekst = txt.clean(tekst or ""), r = r }
  while #K.ostatnie > MAX_OSTATNICH do table.remove(K.ostatnie, 1) end

  if not r.os then
    -- Mob bije moba, ja lecze najemnika, najemnik zaslania najemnika - albo
    -- agonia, ktorej nikt nie podpisal. Agonia ma wlasny kolor, reszta
    -- zostaje w domyslnym.
    if r.rodzaj == "agonia" then
      K.licznik.linii = K.licznik.linii + 1
      zlicz("rodzaje", "agonia")
      malujLinie(KOL.ZGON_OBCY)
      return true
    end
    K.licznik.bezOsi = K.licznik.bezOsi + 1
    return false
  end

  local rgb = KOL.rgb(r.os, r.moc)
  if not rgb then K.licznik.bezOsi = K.licznik.bezOsi + 1 return false end

  malujLinie(rgb, KOL.tlo(r.os, r.moc))

  -- Fraza rany jasniej o dwa szczeble - to ona niesie sile ciosu.
  if r.rana and r.rana.fraza then
    malujFragment(r.rana.fraza, (KOL.rgb(r.os, r.moc, 2)))
  end
  -- Ogon zywiolakowy barwa zywiolu (2667 linii w logach, dotad bez koloru).
  if r.zywiol then
    malujFragment(r.zywiol.fraza,
                  KOL.rgbZywiolu(r.zywiol.zywiol, r.zywiol.stopien, r.zywiol.ile))
    zlicz("zywiolaki", r.zywiol.zywiol)
  end
  -- Imie naszego neutralnie - zeby bylo czytelne nawet na ciemnej osi.
  if r.cel then malujFragment(r.cel, KOL.NEUTRALNY) end

  -- Prefiks NA SAM KONIEC: przesuwa kolumny, wiec po nim selectString
  -- liczyloby sie od innego miejsca.
  -- ZNACZNIK MUSI ISC PRZEZ decho, NIE cecho (poprawione 27.09.2026 po
  -- pierwszym przebiegu w grze). Mudlet rozwija drugi argument prefix()
  -- przez tabele insertFuncs (GUIUtils.lua:2252):
  --     { [echo] = insertText, [cecho] = cinsertText,
  --       [decho] = dinsertText, [hecho] = hinsertText }
  -- ...a rodzina "c" rozumie tylko NAZWY kolorow ("<slate_grey>", tak robi
  -- paczka). Trojka skladowych "<62,107,120>" to skladnia rodziny "d", wiec
  -- cinsertText nie rozpoznalo jej jako znacznika i wypisalo DOSLOWNIE:
  -- na ekranie stalo "<62,107,120>[CIOS 0/9] Wyprowadzasz ciecie ...".
  -- Gdy decho nie ma, wypisujemy cyfre bez koloru - lepiej szara cyfra niz
  -- znacznik koloru w tresci linii.
  local znak = KOL.znacznik(r.moc)
  if znak then
    local pre = rawget(_G, "prefix")
    local de = rawget(_G, "decho")
    if type(pre) == "function" then
      if type(de) == "function" then
        local k = KOL.rgb(r.os, r.moc)
        pcall(pre, string.format("<%d,%d,%d>%s", k[1], k[2], k[3], znak), de)
      else
        pcall(pre, znak)
      end
    end
  end

  K.licznik.linii = K.licznik.linii + 1
  zlicz("osie", r.os)
  zlicz("rodzaje", r.rodzaj)
  liczStaty(r)
  return true
end

-- ===========================================================================
-- Wygaszenie starych malarzy
-- ===========================================================================
-- Robimy to Z KODU przy kazdym ladowaniu, a nie raz w profilu, bo paczka
-- warlock_scripts ma wlasny auto-updater (/aktualizuj_skrypty) i po
-- aktualizacji flagi w profilu wrocilyby na swoje miejsce.
--
-- Gasimy FOLDERY, nie pojedyncze triggery: Mudlet nie wchodzi do wnetrza
-- wylaczonego folderu, a nazwy lisci w paczce sa ogolne ("moje", "unik",
-- "obrazenia") i disableTrigger trafialby tez w cudze elementy.
--
-- NIE RUSZAMY niczego, co wysyla komendy albo liczy cos poza kolorem:
-- gonienie (pogon za uciekajacym), kosztownosci (zbieranie lupu),
-- "Magia rzucanie", kondycja, GMCP, mapper.
K.WYGASZANE = {
  -- paczka warlock_scripts, folder walka:
  "bez_obrazen",        -- uniki, parowania, tarcze, zbroje, pudla
  "ciosy_obrazenia",    -- ciosy z obrazeniami + prefiks [CIOS n/m]
  "spece",              -- szermierz, Bractwo Switu, druid + [SZ n/8]
                        -- (ta sama nazwa nosi tez TWOJ trigger z ikonami)
  "zgony",
  "ataki",
  "opis_walki",
  -- twoje wlasne triggery z profilu:
  "niewielkie rana",    -- malowalo CALA linie na jeden zielony, 635 razy
}

K.uspione = {}
do
  local dis = rawget(_G, "disableTrigger")
  if type(dis) == "function" then
    for _, nazwa in ipairs(K.WYGASZANE) do
      local ok = pcall(dis, nazwa)
      K.uspione[nazwa] = ok and true or false
    end
  end
end

-- ===========================================================================
-- Triggery
-- ===========================================================================
-- Jeden trigger, kilkanascie wzorcow. Wszystkie sa OBSERWATORAMI: czytaja
-- linie i zmieniaja kolor, niczego nie wysylaja. Liczniki /stats def tez nie
-- sa "wspolnym stanem" w sensie kolizji - pisarze, ktorzy je dotad liczyli,
-- sa wygaszeni wyzej, wiec jestesmy jedynym zrodlem.
--
-- Wzorce sa szersze niz rozbior: maja tylko WPUSCIC linie walki do kodu.
-- Decyzje podejmuje K.linia, i ona spokojnie zwraca nil, gdy sie pomylimy.
-- Bramka "raz na linie" z wl.trigger pilnuje, by linia zlapana dwoma
-- wzorcami zostala pomalowana raz.
local spec = {
  path = "/nowe/walka/kolory", name = "walka-kolory", active = true,
  obserwator = true,
  patterns = {
    -- obrona po "lecz" (10 764 + 363 linii)
    { "regex", "\\blecz\\b.{0,80}?(?:zastawia sie|zastawiasz sie|paruje|parujesz"
               .. "|udaje ci sie go zblokowac|unika|unikasz|uchyla sie|uchylasz sie"
               .. "|zatrzymuje sie|wyparowany)" },
    -- zbroja zatrzymala cios (2620)
    { "regex", "trafiajac (?:go|ja|je|cie) nieszkodliwie w " },
    { "regex", "nie wyrzadzajac \\w+ zadnej krzywdy|zatrzymuje sie na (?:twojej|jego|jej)"
               .. "|wyparowany zostaje przez|niweluje sile ciosu" },
    -- uniki (1530 + 789 + 1590)
    { "regex", "unika twoj(?:ego|ej)" },
    { "regex", "\\bunikasz (?:ciecia|pchniecia|uderzenia)\\b|udaje sie uniknac tego ciosu" },
    { "regex", "\\bunika (?:ciecia|pchniecia|uderzenia)\\b" },
    -- ciosy, ktore weszly (7712) - kotwica na "trafiajac w", bo tak konczy sie
    -- kazde zdanie o obrazeniach broni
    { "regex", "\\btrafiajac w \\w" },
    -- spece: "ktorym rani ... zostawiajac <rana>" i "zostawia po sobie <rana>"
    { "regex", "\\bzostawiajac\\b|\\bzostawia po sobie\\b|\\bpozostawiajac\\b" },
    -- pudlo
    { "regex", "nie udaje sie trafic" },
    -- zgony i agonia (590 + 132 + 707)
    { "regex", "^[> ]*(?:[\\^*#+~?] )?Zabiles \\w" },
    { "regex", "\\bzabil[ao]? \\w" },
    { "regex", "osuwa sie na ziemie w agonii" },
    -- poczatek walki (304 + 178 + 93)
    { "regex", "^[> ]*(?:[\\^*#+~?] )?Atakujesz \\w" },
    { "regex", "\\batakuje (?:cie\\b|\\w)" },
  },
  sample = "Przebiegly dojrzaly hobgoblin wyprowadza ciecie zakrzywionym stalowym mieczem, "
           .. "lecz Gorzom zastawia sie lodowa kunsztowna paweza otoczona delikatna szara poswiata.",
  code = function()
    K.pomaluj(rawget(_G, "line"))
  end,
}
if wl.checkConflicts(spec) then wl.trigger(spec) end

-- ===========================================================================
-- Komendy
-- ===========================================================================

local W = wl.widok

local function ileOsi(os) return K.licznik.osie[os] or 0 end

wl.komenda{
  komenda = "wl kolory", regex = "^wl kolory$", sample = "wl kolory",
  grupa = "walka", opis = "paleta walki: cztery osie, skala sily, liczniki sesji",
  code = function()
    W.naglowek("KOLORY WALKI", K.licznik.linii .. " pomalowanych linii")
    W.pusta()
    local szary, akcent = W.k("drugoplan"), W.k("akcent")
    W.linia(akcent .. "BARWA mowi KTO KOGO, JASNOSC mowi JAK MOCNO" .. "<reset>",
            W.dlugosc("BARWA mowi KTO KOGO, JASNOSC mowi JAK MOCNO"))
    W.linia(szary .. "Cyfra przed linia to sila ciosu na skali 0-9, w barwie osi.<reset>",
            W.dlugosc("Cyfra przed linia to sila ciosu na skali 0-9, w barwie osi."))
    W.pusta()

    -- Legenda cyfry. To ona odpowiada na pytanie "co znaczy 4?" - bez niej
    -- cyfra przed linia jest tak samo niema, jak bylo "[SZ 1/9]".
    W.linia(akcent .. "CO ZNACZY CYFRA<reset>", W.dlugosc("CO ZNACZY CYFRA"))
    for moc = 0, 9 do
      local rgb = KOL.rgb("jaWrog", moc)
      local opis = KOL.OPIS_MOCY[moc] or "?"
      W.linia(string.format("  <%d,%d,%d>%d<reset>  %s%s<reset>",
                rgb[1], rgb[2], rgb[3], moc, szary, opis),
              2 + 1 + 2 + W.dlugosc(opis))
    end
    W.akapit("Slowa 1-3 i 5-9 sa wlasne gry (drabina ran manewru szermierza); "
             .. "na czworce zadne slowo gry nie wypada, wiec 'dotkliwa' jest ode mnie. "
             .. "Opis jest orientacyjny: jedna skala niesie siedem drabin gry.",
             2, W.K.drugoplan)
    W.pusta()
    W.przegroda()
    W.pusta()
    for _, os in ipairs(KOL.KOLEJNOSC) do
      local o = KOL.OSIE[os]
      -- Pasek dziesieciu szczebli. Kazdy kwadrat we wlasnym kolorze.
      local pasek, widoczne = "", 0
      for moc = 0, 9 do
        local rgb = KOL.rgb(os, moc)
        pasek = pasek .. string.format("<%d,%d,%d>%d ", rgb[1], rgb[2], rgb[3], moc)
        widoczne = widoczne + 2
      end
      local etykieta = string.format("%-18s", o.etykieta)
      local ogon = string.format("%s  %d x", o.barwa, ileOsi(os))
      W.linia("  " .. akcent .. etykieta .. "<reset>" .. pasek .. "<reset>"
              .. szary .. " " .. ogon .. "<reset>",
              2 + #etykieta + widoczne + 1 + W.dlugosc(ogon))
    end
    W.pusta()
    W.przegroda()
    W.pusta()
    local zyw = {}
    for z in pairs(KOL.ZYWIOL) do zyw[#zyw + 1] = z end
    table.sort(zyw)
    W.linia(akcent .. "ZYWIOLAK BRONI<reset>" .. szary
            .. "  (cecha broni, nie ciosu - ogon linii)<reset>",
            W.dlugosc("ZYWIOLAK BRONI  (cecha broni, nie ciosu - ogon linii)"))
    for _, z in ipairs(zyw) do
      local k = KOL.ZYWIOL[z]
      local ile = K.licznik.zywiolaki[z] or 0
      local lewa = string.format("%-10s", z)
      local prawa = string.format("%d x", ile)
      W.linia(string.format("  <%d,%d,%d>%s<reset><%d,%d,%d>##<reset> %s%s<reset>",
                k.slaby[1], k.slaby[2], k.slaby[3], lewa,
                k.mocny[1], k.mocny[2], k.mocny[3], szary, prawa),
              2 + #lewa + 2 + 1 + #prawa)
    end
    W.pusta()
    W.przegroda()
    W.pusta()
    local rodz = {}
    for k in pairs(K.licznik.rodzaje) do rodz[#rodz + 1] = k end
    table.sort(rodz)
    if #rodz == 0 then
      W.linia(szary .. "Jeszcze nic nie przeszlo - kolory zobaczysz w pierwszej walce.<reset>",
              W.dlugosc("Jeszcze nic nie przeszlo - kolory zobaczysz w pierwszej walce."))
    else
      for _, k in ipairs(rodz) do
        local lewa = string.format("%-14s", k)
        local prawa = string.format("%d x", K.licznik.rodzaje[k])
        W.linia("  " .. szary .. lewa .. " " .. prawa .. "<reset>", 2 + #lewa + 1 + #prawa)
      end
    end
    if K.licznik.bezOsi > 0 then
      local t = string.format("bez osi (mob na mobie, leczenie): %d", K.licznik.bezOsi)
      W.linia("  " .. szary .. t .. "<reset>", 2 + #t)
    end
    W.pusta()
    local uspione = {}
    for nazwa, ok in pairs(K.uspione) do
      uspione[#uspione + 1] = nazwa .. (ok and "" or " (nie udalo sie)")
    end
    table.sort(uspione)
    if #uspione > 0 then
      W.akapit("wygaszone: " .. table.concat(uspione, ", "), 2, W.K.drugoplan)
    end
    W.akapit(string.format("jasnosc %+d, znaczniki %s. Podkrec przez: "
             .. "wl kolory jasnosc [-3..3], wl kolory znaczniki wl|wyl",
             KOL.ust.jasnosc, KOL.ust.znaczniki and "wl" or "wyl"), 2, W.K.drugoplan)
    W.stopka()
  end,
}

wl.komenda{
  komenda = "wl kolory jasnosc [n]", regex = "^wl kolory jasnosc\\s+([+-]?\\d)$",
  sample = "wl kolory jasnosc 1", ukryta = true,
  grupa = "walka", opis = "cala paleta walki jasniej (+) albo ciemniej (-), zakres -3..3",
  code = function()
    local n = tonumber(matches and matches[2]) or 0
    if n < -3 then n = -3 elseif n > 3 then n = 3 end
    KOL.ust.jasnosc = n
    K.zapiszUstawienia()
    wl.info(string.format("kolory walki: jasnosc %+d", n))
  end,
}

wl.komenda{
  komenda = "wl kolory znaczniki wl|wyl", regex = "^wl kolory znaczniki\\s+(wl|wyl)$",
  sample = "wl kolory znaczniki wyl", ukryta = true,
  grupa = "walka", opis = "cyfra sily ciosu przed linia walki - wlacz albo wylacz",
  code = function()
    KOL.ust.znaczniki = (matches and matches[2]) == "wl"
    K.zapiszUstawienia()
    wl.info("kolory walki: znaczniki " .. (KOL.ust.znaczniki and "wlaczone" or "wylaczone"))
  end,
}

wl.komenda{
  komenda = "wl kolory surowe", regex = "^wl kolory surowe$", sample = "wl kolory surowe",
  ukryta = true, grupa = "walka",
  opis = "co rozbior zobaczyl w ostatnich liniach walki - do zglaszania bledow",
  code = function()
    W.naglowek("KOLORY WALKI", "ostatnie " .. #K.ostatnie .. " linii")
    W.pusta()
    local szary = W.k("drugoplan")
    if #K.ostatnie == 0 then
      W.linia(szary .. "Nic jeszcze nie przeszlo.<reset>", W.dlugosc("Nic jeszcze nie przeszlo."))
    end
    for _, w in ipairs(K.ostatnie) do
      local r = w.r
      local opis = string.format("%s -> %s  [%s %d]%s",
        tostring(r.od), tostring(r.do_), tostring(r.rodzaj), r.moc or 0,
        r.zywiol and ("  zywiol: " .. r.zywiol.zywiol) or "")
      local rgb = r.os and KOL.rgb(r.os, r.moc) or KOL.ZGON_OBCY
      W.linia(string.format("  <%d,%d,%d>%s<reset>", rgb[1], rgb[2], rgb[3], opis), 2 + #opis)
      W.akapit(w.tekst, 4, W.K.drugoplan)
      W.pusta()
    end
    W.stopka()
  end,
}

-- ===========================================================================
-- Ustawienia trwale
-- ===========================================================================
-- Jasnosc i znaczniki to rzeczy, ktore gracz dobiera raz i ma miec po
-- restarcie. Jedna tabela, dwa wiersze - przez wl.baza, bo ona sama wie,
-- ze db:create wymazuje schemat calej bazy.
local baza = wl.baza and wl.baza.otworz{
  nazwa = "wlkolory", tabela = "ustawienia",
  pola = { klucz = "", wartosc = "" }, klucz = { "klucz" },
}

function K.zapiszUstawienia()
  if not baza then return end
  baza:zapisz{ klucz = "jasnosc", wartosc = tostring(KOL.ust.jasnosc) }
  baza:zapisz{ klucz = "znaczniki", wartosc = KOL.ust.znaczniki and "1" or "0" }
end

do
  if baza then
    for _, w in ipairs(baza:wszystko() or {}) do
      if w.klucz == "jasnosc" then KOL.ust.jasnosc = tonumber(w.wartosc) or 0 end
      if w.klucz == "znaczniki" then KOL.ust.znaczniki = (w.wartosc ~= "0") end
    end
  end
  K.odswiezNaszych(0)
end

end
