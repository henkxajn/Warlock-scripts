-- ---------------------------------------------------------------------------
-- modules/wiedza/legendy.lua - wiedza o sprzecie z wiki Warlocka (wl.legendy).
--
-- SKAD. Uzytkownik dostarczyl 16.09.2026 zrzut czterech stron wiki
-- (Sprzet, Zbroje, Bronie, Inne) - lezy w wiedza/sprzet-wiki.md, surowy
-- w wiedza/zrodla/. To jest ten zrzut przepisany na tablice Lua. Wiki to
-- wiedza GRACZY, spisana z obserwacji i sama o sobie mowi, ze moze byc
-- niepelna albo nieaktualna - dlatego wszedzie, gdzie nasz katalog (wl.
-- zbrojownia) widzial co innego, wiarygodniejsze jest to, co widziano w grze.
--
-- CO TU JEST (i skad wiadomo, ze dziala - sprawdzone na kopii bazy
-- uzytkownika z 16.09.2026: 111 przedmiotow, 1955 znalezisk):
--
--   RUNY      przymiotnik w nazwie -> cecha ("poreczny" = lepsze wywazenie,
--             "ostry" = wieksza skutecznosc, "lodowy" = magia wody). Wiki
--             ostrzega, ze STARE przedmioty o statycznych opisach maja
--             przymiotnik BEZ efektu - odroznia je fragment DLUGIEGO opisu,
--             ktory gra dokleja na koncu opisu przedmiotow generowanych.
--             Fragmenty z wiki wystepuja w zapisanych opisach slowo w slowo
--             ("wykonany zostal przed wiekami o czym swiadczy starozytna
--             aczkolwiek niezwykle trwala technika"), wiec cecha z nazwy
--             jest POTWIERDZANA opisem, a cecha, ktorej w nazwie nie ma
--             (wiki: max 3 cechy, w nazwie tylko 2), jest z opisu WYKRYWANA.
--             68 ze 111 przedmiotow w katalogu ma przymiotnik z tych tabel.
--   POSWIATY  kolor poswiaty -> zywiol (blekitna = powietrze, czarna = smierc,
--             szara/teczowa = magia nie-zywiolowa); moc z obserwacji
--             (nikla < delikatna < wyrazna - tak w katalogu, wiki mocy nie
--             stopniuje).
--   UNIKATY   tabela 66 przedmiotow z wiki: gdzie wystepuja i co daja.
--             9 z nich jest juz w katalogu uzytkownika, a 8 zrodel zgadza
--             sie z jego baza: szabla z Eomana, kirys z gobora, maska
--             i topor z uruka, ostrze mumii "tylko do lewej reki" (katalog:
--             reka = lewej), buty "prawdziwie unikalne" (gra tez tak mowi).
--   TYPY      referencyjne statystyki typow broni (penetracja, obrazenia,
--             szybkosc, parowanie, waga wzgledem miecza) - bo "szybki
--             sztylet" jest szybszy od "szybkiego miecza": szybkosc jest
--             wzgledna dla typu. Gra nazywa typ w zdaniu o chwycie
--             ("Zauwazasz, iz ten MIECZ jest przystosowany...") - to jest
--             zrodlo typu; rzeczownik z nazwy jest tylko domyslem.
--   WARSTWY   osiem warstw zbroi od ciala (bielizna ... tarcza) i trzynascie
--             slotow ciala - do manekina (modules/zbrojmistrz.lua).
--   MIKSTURY, KAMIENIE - kolory mikstur i 11 stopni wielkosci kamieni.
--
-- Czyste funkcje, zero triggerow, zero zapisu. Testy: tools/tests/legendy.lua.
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/wiedza/legendy.lua wymaga wl.txt (modules/wspolne/narzedzia.lua)")

local L = {}
wl.legendy = L

local txt = wl.txt

-- ===========================================================================
-- Odmiana: temat slowa
-- ===========================================================================
-- Nazwy przychodza w kazdym przypadku: mianownik z katalogu, biernik z "Masz
-- na sobie", dopelniacz z rozkladu ciala, narzednik z linii walki ("bije
-- matowym smuklym buzdyganem"). Wiki ma mianownik. Porownujemy TEMATY:
-- slowo bez koncowki z listy ponizej (najdluzsza pasujaca), z tym, ze reszta
-- musi miec co najmniej 3 znaki.
--
-- Ruchome "e" (rekawiczEK / rekawiczKI, toporEK / toporKI): koncowke "ek"
-- zamieniamy na "k". Dzieki temu "toporek" NIE zlewa sie z "topor" ("topork"
-- kontra "topor") - lup.toSamo tu nie wystarcza, bo przepuszcza roznice do
-- trzech znakow i wlasnie te dwa sklejalo.

local KONCOWKI = {
  "iego", "iemu", "ich", "ymi", "imi", "ami", "ach", "iem", "iej", "ych",
  "ego", "emu", "ej", "em", "om", "ow", "ym", "im", "ie", "ia", "iu",
  "a", "e", "i", "o", "u", "y",
}

function L.temat(slowo)
  slowo = txt.norm(slowo or "")
  if #slowo <= 3 then return slowo end
  if slowo:sub(-2) == "ek" and #slowo >= 5 then return slowo:sub(1, -3) .. "k" end
  for _, k in ipairs(KONCOWKI) do
    if #slowo - #k >= 3 and slowo:sub(-#k) == k then
      return slowo:sub(1, #slowo - #k)
    end
  end
  return slowo
end

-- Nazwa bez ogona o poswiacie, bez "splugawiony" i bez "para" (gra mowi
-- "para butow", wiki "buty"; w miejscowniku "parze butow"). Zwraca liste slow.
-- zPoswiata = true zostawia slowa poswiaty ("otoczona nikla szara poswiata")
-- - do odrozniania "koszuli" od "koszuli w poswiacie" (dwa wpisy katalogu).
function L.slowa(nazwa, zPoswiata)
  local n = txt.norm(nazwa or "")
  if not zPoswiata then n = n:gsub("%s+otoczon%a*%s+.*$", "") end
  local out = {}
  for s in n:gmatch("%S+") do
    local t = L.temat(s)
    if s:sub(1, 9) ~= "splugawio" and t ~= "par" and t ~= "parz" then out[#out + 1] = s end
  end
  return out
end

-- Wymiany spolgloskowe w miejscowniku ("na tunice" / "tunika", "na
-- kolczudze" / "kolczuga", "na kapturze" / "kaptur", "zbroi" / "zbroja").
-- Kronika ran dostaje przedmiot wlasnie w tym przypadku ("zatrzymuje sie
-- na ..."), wiec sam temat nie wystarcza.
local ALTERNACJE = { { "c", "k" }, { "dz", "g" }, { "rz", "r" }, { "ci", "t" }, { "dzi", "d" },
                     { "si", "s" }, { "zi", "z" }, { "j", "" } }

local function wariantyTematu(t)
  local out = { t }
  for _, alt in ipairs(ALTERNACJE) do
    local od, na = alt[1], alt[2]
    if #t > #od and t:sub(-#od) == od then out[#out + 1] = t:sub(1, #t - #od) .. na end
  end
  return out
end

-- Czy dwa slowa to ta sama forma (rozne przypadki tego samego slowa)?
function L.toSamoSlowo(a, b)
  local ta, tb = L.temat(a), L.temat(b)
  if ta == tb then return true end
  for _, va in ipairs(wariantyTematu(ta)) do
    for _, vb in ipairs(wariantyTematu(tb)) do
      if va == vb then return true end
    end
  end
  return false
end

-- Czy dwie nazwy to ten sam przedmiot? Slowo po slowie, ta sama liczba slow
-- (bez poswiaty, "splugawiony" i "para"). Kolejnosc slow musi sie zgadzac.
-- zPoswiata = true porownuje tez slowa poswiaty.
function L.taSamaNazwa(a, b, zPoswiata)
  local sa, sb = L.slowa(a, zPoswiata), L.slowa(b, zPoswiata)
  if #sa == 0 or #sa ~= #sb then return false end
  for i = 1, #sa do
    if not L.toSamoSlowo(sa[i], sb[i]) then return false end
  end
  return true
end

-- ===========================================================================
-- RUNY - przymiotnik w nazwie -> cecha
-- ===========================================================================
-- slowo     mianownik meski, jak w tabeli wiki
-- cecha     co to znaczy wg wiki (pusta = wiki nie podaje efektu)
-- znak      "+" / "-" / "" - czy to zaleta, wada, czy tylko wyglad
-- fragment  urywek DLUGIEGO opisu (ASCII, male litery), ktorym gra
--           oznacza te ceche u przedmiotow generowanych; po nim
--           potwierdzamy ceche z nazwy i wykrywamy ukryta trzecia
-- magia     zywiol, gdy przymiotnik jest magiczny
--
-- Dwie tabele, bo to samo slowo znaczy co innego przy broni i przy zbroi:
-- "ciezki" miecz jest po prostu ciezki, "ciezka" zbroja wg wiki "nie
-- zwieksza znaczaco wartosci bojowej".

L.RUNY = {}

L.RUNY.bron = {
  { slowo = "kunsztowny",  cecha = "", fragment = "siatka naprzemiennie ulozonych metalowych wlokien" },
  { slowo = "zdobiony",    cecha = "", fragment = "paradnego stroju dworskiego" },
  { slowo = "ostry",       cecha = "zwiekszona skutecznosc", znak = "+", fragment = "wyostrzone tnace krawedzie" },
  { slowo = "zabkowany",   cecha = "zwiekszona skutecznosc", znak = "+", fragment = "wiele zebow i zaczepow" },
  { slowo = "tepy",        cecha = "", fragment = "nie posiada ostrych krawedzi" },
  { slowo = "poreczny",    cecha = "zwiekszone wywazenie", znak = "+", fragment = "przedluzeniem ramienia" },
  { slowo = "nieporeczny", cecha = "obnizone wywazenie", znak = "-", fragment = "niezbyt wygodny uchwyt" },
  { slowo = "pogiety",     cecha = "", fragment = "powyginan" },
  { slowo = "skrzywiony",  cecha = "", fragment = "powyginan" },
  { slowo = "nadlamany",   cecha = "obnizona skutecznosc", znak = "-", fragment = "odlamany czubek" },
  { slowo = "blyszczacy",  cecha = "", fragment = "wypolerowana do tego stopnia" },
  { slowo = "lsniacy",     cecha = "", fragment = "wypolerowana do tego stopnia" },
  { slowo = "matowy",      cecha = "", fragment = "matowe wykonczenie" },
  { slowo = "prosty",      cecha = "", fragment = "topornie zrobion" },
  { slowo = "duzy",        cecha = "zwiekszona objetosc (?)", fragment = "oceniajac po jego rozmiarze" },
  { slowo = "ciezki",      cecha = "zwiekszona waga", znak = "-", fragment = "z uwagi na swoj duzy ciezar" },
  { slowo = "masywny",     cecha = "zwiekszona waga", znak = "-", fragment = "z uwagi na swoj zwiekszony ciezar" },
  { slowo = "lekki",       cecha = "obnizona waga", znak = "+", fragment = "bardzo lekka w porownaniu do innych" },
  { slowo = "delikatny",   cecha = "zabawka lub ozdoba, nie do walki", znak = "-", fragment = "kruche i delikatne" },
  { slowo = "wysluzony",   cecha = "obnizone statystyki (?)", znak = "-", fragment = "liczne rysy i szczerby" },
  { slowo = "nowy",        cecha = "", fragment = "niedawno wykonan" },
  { slowo = "starozytny",  cecha = "", fragment = "przed wiekami" },
  { slowo = "grawerowany", cecha = "", fragment = "wygrawerowany napis" },
  { slowo = "zardzewialy", cecha = "", fragment = "rdzawymi plamami" },
  { slowo = "sfatygowany", cecha = "", fragment = "ma to zwiazek z jego wiekiem" },
  -- magiczne: bron zadaje dodatkowe obrazenia od tego zywiolu
  { slowo = "karmazynowy", cecha = "magia zycia - wykrada (?) zycie dla dobywajacego", znak = "+", magia = "zycie", fragment = "zakrzepla krew" },
  { slowo = "zielonkawy",  cecha = "magia ziemi, czasem zatruwa", znak = "+", magia = "ziemia", fragment = "weza pelznacego" },
  { slowo = "lodowy",      cecha = "obrazenia od magii wody", znak = "+", magia = "woda", fragment = "warstewka krystalicznego lodu" },
  { slowo = "jasniejacy",  cecha = "obrazenia od magii powietrza, swieci", znak = "+", magia = "powietrze", fragment = "wewnetrznym blaskiem" },
  { slowo = "plomienisty", cecha = "obrazenia od magii ognia", znak = "+", magia = "ogien", fragment = "pelgajacymi niezliczonymi plomieniami" },
}

L.RUNY.zbroja = {
  { slowo = "zdobiony",     cecha = "", fragment = "masy perlowej" },
  { slowo = "kunsztowny",   cecha = "", fragment = "siatka naprzemiennie ulozonych metalowych wlokien" },
  { slowo = "ozdobny",      cecha = "kamienie moga zatrzymac niektore ataki", znak = "+", fragment = "polszlachetnymi kamieniami" },
  { slowo = "zuzyty",       cecha = "uszkodzona przez czas i uzytkowanie", znak = "-", fragment = "niejedno starcie" },
  { slowo = "wytrzymaly",   cecha = "wieksza odpornosc na zuzycie", znak = "+", fragment = "przetrwac wiele bitew" },
  { slowo = "masywny",      cecha = "zwiekszona waga", znak = "-", fragment = "z uwagi na jego duzy ciezar" },
  { slowo = "ciezki",       cecha = "ciezka, bez wplywu na wartosc bojowa", znak = "-", fragment = "wartosci bojowej" },
  { slowo = "lsniacy",      cecha = "", fragment = "wypolerowana do tego stopnia" },
  { slowo = "blyszczacy",   cecha = "", fragment = "wypolerowana do tego stopnia" },
  { slowo = "prosty",       cecha = "", fragment = "topornie zrobion" },
  { slowo = "misterny",     cecha = "sprawdzi sie w kazdej walce", znak = "+", fragment = "dbaloscia o kazdy szczegol" },
  { slowo = "delikatny",    cecha = "zabawka lub ozdoba, nie do walki", znak = "-", fragment = "kruche i delikatne" },
  { slowo = "starozytny",   cecha = "starozytna, niezwykle trwala technika", znak = "+", fragment = "przed wiekami" },
  { slowo = "stary",        cecha = "poszczerbiony od dlugiego uzywania", znak = "-", fragment = "ponacinany plytkimi otworami" },
  { slowo = "nowy",         cecha = "", fragment = "niedawno wykonan" },
  { slowo = "podniszczony", cecha = "", znak = "-", fragment = "swoje pietno" },
  { slowo = "sfatygowany",  cecha = "", znak = "-", fragment = "ma to zwiazek z jego wiekiem" },
  { slowo = "poplamiony",   cecha = "", znak = "-", fragment = "rdzawymi plamami" },
  { slowo = "blekitny",     cecha = "", fragment = "polyskuje blekitem" },
  { slowo = "czarny",       cecha = "wygladasz grozniej", fragment = "wyglada o wiele grozniej" },
  { slowo = "matowy",       cecha = "", fragment = "matowe wykonczenie" },
  -- magiczne: zbroja daje odpornosc na ten zywiol (wiki stawia znak zapytania)
  { slowo = "karmazynowy",  cecha = "magia zycia - powoli przywraca wytrzymalosc", znak = "+", magia = "zycie", fragment = "zakrzepla krew" },
  { slowo = "zielonkawy",   cecha = "odpornosc na magie ziemi (?)", znak = "+", magia = "ziemia" },
  { slowo = "lodowy",       cecha = "odpornosc na magie wody (?)", znak = "+", magia = "woda", fragment = "warstewka krystalicznego lodu" },
  { slowo = "jasniejacy",   cecha = "odpornosc na magie powietrza (?), swieci", znak = "+", magia = "powietrze", fragment = "wewnetrznym blaskiem" },
  { slowo = "plomienisty",  cecha = "odpornosc na magie ognia (?)", znak = "+", magia = "ogien", fragment = "pelgajacymi niezliczonymi plomieniami" },
}

-- Uwaga od Kyllana (wiki): dwa magiczne przymiotniki naraz to NIE dwie magie.
-- Bonusy sa z obu, ale magie ma losowo tylko z jednego.
L.UWAGA_DWIE_MAGIE = "dwa magiczne przymiotniki = magia tylko z jednego (losowo), wg wiki"

local function tabelaRun(rodzaj)
  if rodzaj == "bron" then return L.RUNY.bron end
  if rodzaj == "zbroja" then return L.RUNY.zbroja end
  return nil
end

-- Runy w nazwie, potwierdzone opisem lub nie, plus ukryte cechy z opisu.
--
-- L.runy(nazwa, opis, rodzaj) -> { {slowo, cecha, znak, magia, potwierdzone, ukryta}, ... }
--   potwierdzone  true, gdy fragment z wiki jest w opisie (= przedmiot
--                 generowany, cecha prawdziwa); false, gdy go nie ma
--                 (stary przedmiot o statycznym opisie albo brak opisu)
--   ukryta        true, gdy cecha jest w opisie, a slowa NIE ma w nazwie
-- Dla rodzaju innego niz bron/zbroja zwraca pusta liste. Bizuteria ma
-- wlasna pule cech, ktorej wiki nie spisuje.
function L.runy(nazwa, opis, rodzaj)
  local tabela = tabelaRun(rodzaj)
  local out = {}
  if not tabela then return out end
  local opisN = txt.norm(opis or "")
  local slowa = L.slowa(nazwa)
  local wNazwie = {}
  for _, s in ipairs(slowa) do wNazwie[L.temat(s)] = s end

  local widziane = {}
  for _, r in ipairs(tabela) do
    local t = L.temat(r.slowo)
    local wOpisie = (r.fragment ~= nil and r.fragment ~= "" and opisN ~= ""
                     and opisN:find(r.fragment, 1, true) ~= nil)
    if wNazwie[t] then
      out[#out + 1] = { slowo = wNazwie[t], cecha = r.cecha, znak = r.znak or "",
                        magia = r.magia, potwierdzone = wOpisie, ukryta = false }
      widziane[r.fragment or r.slowo] = true
    elseif wOpisie and not widziane[r.fragment] then
      -- Dwa slowa dziela jeden fragment (lsniacy/blyszczacy, pogiety/
      -- skrzywiony) - ukryta cecha zglaszana raz, pod pierwszym z nich.
      widziane[r.fragment] = true
      out[#out + 1] = { slowo = r.slowo, cecha = r.cecha, znak = r.znak or "",
                        magia = r.magia, potwierdzone = true, ukryta = true }
    end
  end
  return out
end

-- Ile magicznych przymiotnikow ma nazwa (do uwagi Kyllana).
function L.ileMagicznych(runy)
  local n = 0
  for _, r in ipairs(runy or {}) do
    if r.magia and not r.ukryta then n = n + 1 end
  end
  return n
end

-- ===========================================================================
-- POSWIATY
-- ===========================================================================
-- Kolor -> zywiol (wiki). Moc -> stopien: z obserwacji katalogu uzytkownika
-- (nikla 12x, delikatna 7x, wyrazna 1x); wiki mocy nie stopniuje, wiec inna
-- moc pokazujemy tak, jak przyszla.

L.POSWIATY = {
  blekitna = "powietrze", brazowa = "ziemia", zolta = "ogien", niebieska = "woda",
  biala = "zycie", czarna = "smierc", szara = "inna magia", teczowa = "inna magia",
}
L.MOC_POSWIATY = { nikla = 1, delikatna = 2, wyrazna = 3 }
L.MOC_MAX = 3

-- "nikla szara" -> { moc = "nikla", mocWartosc = 1, kolor = "szara", zywiol = "inna magia" }
function L.poswiata(tekst)
  tekst = txt.norm(tekst or "")
  if tekst == "" then return nil end
  local out = { moc = nil, mocWartosc = nil, kolor = nil, zywiol = nil }
  for slowo in tekst:gmatch("%S+") do
    local t = L.temat(slowo)
    for moc, v in pairs(L.MOC_POSWIATY) do
      if L.temat(moc) == t then out.moc, out.mocWartosc = moc, v end
    end
    for kolor, zywiol in pairs(L.POSWIATY) do
      if L.temat(kolor) == t then out.kolor, out.zywiol = kolor, zywiol end
    end
  end
  if not out.kolor and not out.moc then return nil end
  return out
end

-- ===========================================================================
-- UNIKATY - tabela z wiki
-- ===========================================================================
-- nazwa    short z wiki (mianownik, ASCII); nazwy - inne shorty tego samego
-- unikat   true = wiki oznacza jako prawdziwy unikat ("Ten przedmiot wyglada
--          na prawdziwie unikalny"), false = wiki mowi wprost "nie",
--          nil = wiki nie wie
-- typ, miejsce, info - kolumny tabeli, doslownie
-- katalog  (dopisane u nas) - jak gra nazywa ten przedmiot wg bazy
--          uzytkownika, gdy wiki ma inny short; z dowodem w polu zrodlo
--
-- Wygenerowane skryptem z wiedza/zrodla/wiki-sprzet-2026-09-16.txt (66 wierszy),
-- potem dopisane pola "katalog".

L.UNIKATY = {
  { nazwa = "kuta dziwerowana szabla", unikat = false, typ = "szabla jednoreczna", miejsce = "Eoman, Orchia", info = "Dodaje obrazenia od ognia." },
  { nazwa = "potrojny zdobiony korbacz", unikat = false, typ = "lancuchowa dwureczna", info = "Nie wymaga ostrzenia." },
  { nazwa = "smoczy zlocisty sygnet", unikat = nil, typ = "bizuteria", miejsce = "Moria", info = "Przywraca zdrowie kiedy nie walczymy" },
  { nazwa = "chropowaty czarny pierscien", unikat = nil, typ = "bizuteria", miejsce = "Zadanie w Edoras, kapitan Leod", info = "Podnosi sile noszacej go osoby." },
  { nazwa = "zdobiona srebrzysta zbroja plytowa", unikat = false, typ = "zbroja ciezka", miejsce = "Dain w Ereborze" },
  { nazwa = "kolczasta potezna zbroja plytowa", unikat = false, typ = "zbroja", miejsce = "Jaskinie koboldow w Gorach Morskich", info = "Zwieksza odwage" },
  { nazwa = "grafitowa skorzana para rekawiczek", unikat = nil, typ = "zbroja", miejsce = "Jaskinie karlow, skrzynia Mastaha", info = "Zwiekszaja zrecznosc" },
  { nazwa = "gnomia rubinowa para gogli", unikat = nil, typ = "inne", miejsce = "Sklep w Habannayi", info = "Zwiekszaja widzenie w ciemnosci." },
  { nazwa = "spekana kamienna plyta", unikat = nil, typ = "tarcza" },
  { nazwa = "pelna czarna zbroja plytowa", unikat = false, typ = "zbroja ciezka", miejsce = "Hobgobor w Orchii", info = "Zwieksza sile i odwage." },
  { nazwa = "srebrna pleciona obrecz", unikat = nil },
  { nazwa = "blekitne falujace ostrze", unikat = nil, typ = "miecz" },
  { nazwa = "drewniane zielone karwasze", unikat = nil, typ = "zbroja" },
  { nazwa = "ostra kunsztowna katana", unikat = nil, typ = "szabla" },
  { nazwa = "ognisty polyskujacy mlot wojenny", unikat = nil, typ = "mlot" },
  { nazwa = "mithrylowy topor bojowy", unikat = nil, typ = "topor" },
  { nazwa = "olbrzymi inkrustowany kafar", unikat = nil, typ = "mlot", info = "dodaje obrazenia od trucizn" },
  { nazwa = "osmolony miecz", unikat = false, typ = "miecz", miejsce = "u koscieja", info = "najprawdopodobniej moze zmieniac short na \"lsniacy dlugi miecz\", Unikat po przemianie?" },
  { nazwa = "kaftan z ludzkiej skory", unikat = nil, typ = "zbroja", info = "podnosi umiejetnosc poslugiwania sie magia mroku. Jest to przeszywka i zaklada sie na tulow." },
  { nazwa = "srebrzysty runiczny kostur", unikat = nil, info = "podnosi cechy mentalne" },
  { nazwa = "elficki starozytny miecz", unikat = nil, typ = "miecz", info = "podnosi umiejetnosc parowania, leczy, ale wymaga dobrego charakteru" },
  { nazwa = "misterny kolorowy amulet", unikat = nil, typ = "bizuteria", info = "zaleznie od charakteru podnosi umiejetnosc poslugiwania sie magia mroku lub magia zycia" },
  { nazwa = "zloty grawerowany pierscien", unikat = nil, typ = "bizuteria", info = "dodaje +3 podcechy do wszystkich cech" },
  { nazwa = "ornamentowany mroczny miecz poltorareczny", nazwy = { "ornamentowany dlugi miecz poltorareczny" }, unikat = nil, typ = "miecz" },
  { nazwa = "swietlisty lodowy topor", nazwy = { "swietlisty lodowy topor dwureczny" }, unikat = nil, typ = "topor", info = "krasnolud moze go dobyc jedna reka" },
  { nazwa = "krwistoczerwony jaspisowy kiscien", unikat = nil, typ = "lancuchowa", info = "zadaje dodatkowe obrazenia od roznych zywiolow" },
  { nazwa = "lodowy runiczny baselard", unikat = nil, typ = "sztylet" },
  { nazwa = "krysztalowy azurowy puklerz", unikat = nil, typ = "tarcza" },
  { nazwa = "czarny kwiat lotosu", unikat = nil, typ = "inne", info = "podnosi szczescie" },
  { nazwa = "nieziemska czarna szata", unikat = true, typ = "plaszcz", miejsce = "Rozne lokacje", info = "podnosi umiejetnosc poslugiwania sie magia mroku, niewielki wzrost umiejetnosci koncentracja" },
  { nazwa = "lodowa bladoblekitna kosa bojowa", unikat = nil, typ = "drzewiec", info = "jedna z najlepszych broni drzewcowych, ale obniza cechy mentale" },
  { nazwa = "mechaniczny gnomi mlot", unikat = nil, typ = "mlot" },
  { nazwa = "mechaniczna gnomia zbroja plytowa", unikat = nil, typ = "zbroja", info = "podnosi sile, wymaga zuzywania kamieni szlachetnych do uruchomienia mechanizmu" },
  { nazwa = "mithrylowy kostur", unikat = nil, info = "sila kostura zalezy najprawdopodobniej od cech mentalnych postaci gracza" },
  { nazwa = "obosieczny ciemny topor runiczny", unikat = true, typ = "topor dwureczny" },
  { nazwa = "starozytny runiczny sztylet", unikat = nil, typ = "sztylet" },
  { nazwa = "stary zardzewialy buzdygan", unikat = nil, typ = "maczuga" },
  { nazwa = "smolistoczarny potezny topor bitewny", unikat = false, typ = "topor jednoreczny", miejsce = "Dol Guldur/uruk random?", info = "podnosi minimalnie umiejetnosc walki toporem, dodaje obrazenia od magii mroku" },
  { nazwa = "czarna zlowieszcza maska", unikat = false, typ = "zbroja ciezka", miejsce = "Dol Guldur/uruk", info = "poprawia widzenie w ciemnosci" },
  { nazwa = "runiczna blekitna zbroja luskowa", unikat = nil, typ = "zbroja" },
  { nazwa = "stalowa zlowieszcza maska", unikat = nil, typ = "zbroja ciezka", info = "pozwala na wykradanie zycia w trakcie walki" },
  { nazwa = "snieznobialy luskowy napiersnik", unikat = true, typ = "zbroja" },
  { nazwa = "snieznobialy luskowy helm", unikat = true, typ = "zbroja" },
  { nazwa = "snieznobiale luskowe rekawice", unikat = true, typ = "zbroja" },
  { nazwa = "snieznobiale luskowe buty", unikat = true, typ = "zbroja" },
  { nazwa = "snieznobiale luskowe naramienniki", unikat = true, typ = "zbroja srednia" },
  { nazwa = "mechaniczny skomplikowany sztylet", unikat = nil, typ = "sztylet", miejsce = "random", info = "mozna go <zlozyc>, rozklada sie w trakcie walki, zadajac dodatkowe obrazenia (?), ale latwo sie lamie" },
  { nazwa = "ostre kunsztowne wakizashi", unikat = nil, typ = "sztylet", miejsce = "random?" },
  { nazwa = "poreczny dlugi lewak", unikat = nil, typ = "sztylet", miejsce = "Ramirez", info = "rozpala sie poprzez parowanie (rozpalenie sie resetuje przy oddaniu broni komus). Rozpalenie nadaje kolejno magie mroku, ziemi lodu i ognia" },
  { nazwa = "misterny czarny miecz bitewny", unikat = nil, typ = "miecz", miejsce = "typ w Ardzie, jakkolwiek sie zwie (???)", info = "podnosi umiejetnosci w walce mieczami i poslugiwania sie magia mroku" },
  { nazwa = "lodowate blyszczace ostrze", unikat = false, typ = "miecz jednoreczny", miejsce = "Mumia w kurhanie Aer Morkir", info = "magia wody, +miecze, tylko do lewej reki" },
  { nazwa = "dlugi zdobiony rapier", unikat = false, typ = "miecz", miejsce = "Ramirez", info = "idealne staty i blyskawiczna szybkosc ataku" },
  { nazwa = "czarny runiczny miecz", unikat = nil, typ = "miecz", miejsce = "Twierdza Morgilith", info = "magia mroku" },
  { nazwa = "azurowe smolistoczarne ostrze", unikat = nil, typ = "miecz", miejsce = "Przywodca Sithe", info = "magia powietrza, +uniki" },
  { nazwa = "plomienny inkrustowany buzdygan", unikat = false, typ = "maczuga", miejsce = "hobgoblin w Orchii, random?", info = "magia ognia" },
  { nazwa = "kunsztowny migoczacy buzdygan", unikat = nil, typ = "maczuga" },
  { nazwa = "stary pordzewialy buzdygan", unikat = nil, typ = "maczuga" },
  { nazwa = "stara zasuszona dlon", unikat = nil, typ = "inne", miejsce = "Rozne lokacje", info = "pozwala dobywac bronie dwureczne jedna reka" },
  { nazwa = "lekka snieznobiala tunika", unikat = nil, typ = "inne/tunika", miejsce = "Rozne lokacje", info = "brak efektu paniki, dodaje nieco odpornosci na magie mroku" },
  { nazwa = "postrzepiony upiorny plaszcz", unikat = false, typ = "plaszcz", miejsce = "Kobieta/harpia w chacie Orchii." },
  { nazwa = "dopasowany czarny stroj", unikat = false, typ = "ubranie", miejsce = "Sklep w Ranhar-gar", info = "podnosi minimalnie umiejetnosc ukrywania sie" },
  { nazwa = "specjalistyczne gnomie okulary", unikat = false, typ = "bizuteria", miejsce = "Thalantyr w lesie gnolli", info = "pozwalaja dostrzec magiczne poswiaty" },
  { nazwa = "swietlisty pulsujacy topor", unikat = false, typ = "topor jednoreczny", miejsce = "Uruk w jaskiniach Ephel Duath", info = "dodaje obrazenia od zywiolu powietrza i magii mroku" },
  { nazwa = "solidny matowy kirys", unikat = false, typ = "zbroja ciezka", miejsce = "Gobor w Orchii", info = "zmniejsza zrecznosc/zwieksza wytrzymalosc 1:2",
    katalog = "matowy solidny kirys", zrodlo = "rytual po 'silnym wielkim goborze' 13.09 i 15.09.2026 - ten sam kirys, inna kolejnosc slow" },
  { nazwa = "dlugi widmowy miecz dwureczny", unikat = false, typ = "miecz dwureczny", miejsce = "Widmowy rycerz w Orchii", info = "spec?" },
  { nazwa = "matowy smukly mlot", unikat = false, typ = "mlot jednoreczny", miejsce = "Potezny minotaur w Orchii", info = "dodaje obrazenia od magii mroku",
    katalog = "matowy smukly buzdygan", zrodlo = "rytual po 'wielkim poteznym minotaurze' 14.09 i 16.09.2026: gra mowi 'buzdygan', w delikatnej czarnej poswiacie (= magia smierci, zgodnie z wiki)" },
}

-- Indeks: temat ostatniego slowa (rzeczownik) -> lista wpisow. Rzeczownik
-- MUSI sie zgadzac; przymiotniki porownujemy jako zbior, bo wiki potrafi
-- zamienic ich kolejnosc ("solidny matowy kirys" vs "matowy solidny kirys").
local indeksUnikatow = {}

local function przymiotniki(slowa)
  local out = {}
  for i = 1, #slowa - 1 do out[#out + 1] = slowa[i] end
  return out
end

local function dodajDoIndeksu(wpis, nazwa)
  local slowa = L.slowa(nazwa)
  if #slowa == 0 then return end
  local rzeczownik = L.temat(slowa[#slowa])
  indeksUnikatow[rzeczownik] = indeksUnikatow[rzeczownik] or {}
  table.insert(indeksUnikatow[rzeczownik],
               { wpis = wpis, slow = #slowa, przymiotniki = przymiotniki(slowa), forma = nazwa })
end

for _, u in ipairs(L.UNIKATY) do
  dodajDoIndeksu(u, u.nazwa)
  for _, n in ipairs(u.nazwy or {}) do dodajDoIndeksu(u, n) end
  if u.katalog then dodajDoIndeksu(u, u.katalog) end
end

-- Czy ta nazwa (w dowolnym przypadku, z poswiata lub bez) to unikat z wiki?
-- Zwraca wpis albo nil. Slowo "splugawiony" w nazwie nie przeszkadza.
function L.unikat(nazwa)
  local slowa = L.slowa(nazwa)
  if #slowa == 0 then return nil end
  local moje = przymiotniki(slowa)
  for _, wariant in ipairs(wariantyTematu(L.temat(slowa[#slowa]))) do
    for _, k in ipairs(indeksUnikatow[wariant] or {}) do
      if k.slow == #slowa then
        -- kazdy przymiotnik z wiki musi miec odpowiednik w nazwie - w dowolnej
        -- kolejnosci, bo wiki potrafi je zamienic
        local zgodne = true
        for _, p in ipairs(k.przymiotniki) do
          local jest = false
          for _, s in ipairs(moje) do
            if L.toSamoSlowo(s, p) then jest = true break end
          end
          if not jest then zgodne = false break end
        end
        if zgodne then return k.wpis end
      end
    end
  end
  return nil
end

-- Krotki opis do jednej linii: "wiki: Eoman, Orchia; dodaje obrazenia od ognia"
function L.unikatKrotko(wpis)
  if not wpis then return "" end
  local czesci = {}
  if wpis.unikat == true then czesci[#czesci + 1] = "PRAWDZIWY UNIKAT" end
  if wpis.miejsce then czesci[#czesci + 1] = wpis.miejsce end
  if wpis.info then czesci[#czesci + 1] = (wpis.info:gsub("%.%s*$", "")) end
  if #czesci == 0 then czesci[1] = "w spisie unikatow" .. (wpis.typ and (" (" .. wpis.typ .. ")") or "") end
  return table.concat(czesci, "; ")
end

-- ===========================================================================
-- TYPY BRONI - tabela referencyjna z wiki (punkt odniesienia: miecz)
-- ===========================================================================

L.TYPY = {
  miecz      = { nazwa = "miecz",           penetracja = 25, obrazenia = 27, szybkosc = 100, parowanie = 40, waga = 1.00 },
  szabla     = { nazwa = "szabla",          penetracja = 26, obrazenia = 26, szybkosc = 97,  parowanie = 45, waga = 0.90 },
  sztylet    = { nazwa = "sztylet",         penetracja = 22, obrazenia = 25, szybkosc = 115, parowanie = 20, waga = 0.60 },
  topor      = { nazwa = "topor",           penetracja = 28, obrazenia = 25, szybkosc = 92,  parowanie = 35, waga = 1.30 },
  mlot       = { nazwa = "mlot",            penetracja = 32, obrazenia = 24, szybkosc = 83,  parowanie = 30, waga = 1.35 },
  maczuga    = { nazwa = "maczuga",         penetracja = 30, obrazenia = 25, szybkosc = 87,  parowanie = 30, waga = 1.30 },
  drzewcowa  = { nazwa = "bron drzewcowa",  penetracja = 30, obrazenia = 23, szybkosc = 86,  parowanie = 50, waga = 1.10 },
  wlocznia   = { nazwa = "wlocznia",        penetracja = 25, obrazenia = 24, szybkosc = 103, parowanie = 30, waga = 1.10 },
  lancuchowa = { nazwa = "bron lancuchowa", penetracja = 35, obrazenia = 23, szybkosc = 78,  parowanie = 15, waga = 1.45 },
}
L.TYPY_KOLEJNOSC = { "miecz", "szabla", "sztylet", "topor", "mlot", "maczuga", "drzewcowa", "wlocznia", "lancuchowa" }

-- Rzeczownik -> typ. Najpierw to, co gra mowi w zdaniu o chwycie ("ten
-- miecz", "ta szabla", "ten mlot" - 7 rzeczownikow zmierzonych w logach),
-- potem domysl z ostatniego slowa nazwy (pewne = false).
L.RZECZOWNIKI = {
  miecz = "miecz", gladius = "miecz", rapier = "miecz", ostrze = "miecz", klinga = "miecz",
  spatha = "miecz", brzeszczot = "miecz",
  szabla = "szabla", szamszir = "szabla", katana = "szabla", bulat = "szabla", jatagan = "szabla",
  sztylet = "sztylet", kukri = "sztylet", wakizashi = "sztylet", lewak = "sztylet",
  baselard = "sztylet", noz = "sztylet", kindzal = "sztylet", puginal = "sztylet",
  topor = "topor", toporek = "topor", berdysz = "topor",
  mlot = "mlot", kafar = "mlot",
  maczuga = "maczuga", buzdygan = "maczuga", pala = "maczuga", palka = "maczuga", morgenstern = "maczuga",
  partyzana = "drzewcowa", halabarda = "drzewcowa", kosa = "drzewcowa", glewia = "drzewcowa",
  drzewiec = "drzewcowa", gizarma = "drzewcowa",
  wlocznia = "wlocznia", dzida = "wlocznia", pika = "wlocznia", oszczep = "wlocznia",
  korbacz = "lancuchowa", kiscien = "lancuchowa", cep = "lancuchowa",
}

-- L.typBroni(zGry, nazwa) -> { id, dane, pewne } albo nil
--   zGry   rzeczownik z "Zauwazasz, iz ten <X> jest przystosowany..." (wl.ocen)
--   nazwa  pelna nazwa - domysl z ostatniego slowa
function L.typBroni(zGry, nazwa)
  local function szukaj(slowo)
    if not slowo or slowo == "" then return nil end
    local t = L.temat(slowo)
    for rz, id in pairs(L.RZECZOWNIKI) do
      if L.temat(rz) == t then return id end
    end
    return nil
  end
  local id = szukaj(zGry)
  if id then return { id = id, dane = L.TYPY[id], pewne = true } end
  local slowa = L.slowa(nazwa)
  -- "miecz dwureczny": rzeczownik stoi przed "dwureczny/poltorareczny/bojowy/wojenny"
  for i = #slowa, 1, -1 do
    id = szukaj(slowa[i])
    if id then return { id = id, dane = L.TYPY[id], pewne = false } end
  end
  return nil
end

-- Typy, w ktorych postac jest bieglą - ocena innych jest wg wiki w 2/3
-- biegloscia w danej broni, wiec dla obcego typu jest niepewna.
-- CLAUDE.md: "Walka: dwa miecze" (od 15.09.2026 w logach: miecz dwureczny
-- oburacz - to wciaz miecze).
L.MOJE_TYPY = { miecz = true }

-- Jedna linia o typie: "mlot: penetracja 32 (najwyzsza po lancuchowych),
-- wolny (83), parowanie 30, 1.35 x waga miecza"
function L.typKrotko(typ)
  if not typ or not typ.dane then return "" end
  local d = typ.dane
  local function szybk(v)
    if v >= 110 then return "bardzo szybki" elseif v >= 100 then return "szybki"
    elseif v >= 90 then return "sredni" elseif v >= 83 then return "wolny" else return "bardzo wolny" end
  end
  return string.format("%s: penetracja %d, obrazenia %d, szybkosc %d (%s), parowanie %d, waga %.2f x miecz",
                       d.nazwa, d.penetracja, d.obrazenia, d.szybkosc, szybk(d.szybkosc), d.parowanie, d.waga)
end

-- To samo w jednej krotkiej linii (do manekina): "pen 25, obr 27, szybk 100
-- (szybki), par 40, 1.00 x miecz"
function L.typSkrot(typ)
  if not typ or not typ.dane then return "" end
  local d = typ.dane
  local w = L.typKrotko(typ):match("%((.-)%)") or ""
  return string.format("pen %d, obr %d, szybk %d (%s), par %d, %.2f x miecz",
                       d.penetracja, d.obrazenia, d.szybkosc, w, d.parowanie, d.waga)
end

-- ===========================================================================
-- WARSTWY I SLOTY ZBROI
-- ===========================================================================
-- Kolejnosc od ciala (wiki). Trzy ostatnie warstwy w grze to magia (bariera,
-- aura, sfera) - nie sa przedmiotami, wiec ich tu nie ma.
L.WARSTWY = { "bielizna", "ubranie", "przeszywka", "lekka zbroja", "ciezka zbroja", "tunika", "plaszcz", "tarcza" }
L.WARSTWA_SKROT = { bielizna = "biel", ubranie = "ubr", przeszywka = "przesz", ["lekka zbroja"] = "lekka",
                    ["ciezka zbroja"] = "ciezka", tunika = "tunika", plaszcz = "plaszcz", tarcza = "tarcza" }
local NR_WARSTWY = {}
for i, w in ipairs(L.WARSTWY) do NR_WARSTWY[w] = i end

-- "lekka zbroja" (pole typZbroi z "Jest to lekka zbroja i zaklada sie na...")
-- -> numer warstwy albo nil. Wiki: "przeszywka (skorznia)".
function L.warstwa(typZbroi)
  local t = txt.norm(typZbroi or "")
  if t == "" then return nil end
  if NR_WARSTWY[t] then return NR_WARSTWY[t], t end
  if t:find("skorzni", 1, true) or t:find("przeszyw", 1, true) then return NR_WARSTWY.przeszywka, "przeszywka" end
  if t:find("lekk", 1, true) then return NR_WARSTWY["lekka zbroja"], "lekka zbroja" end
  if t:find("ciezk", 1, true) then return NR_WARSTWY["ciezka zbroja"], "ciezka zbroja" end
  if t:find("tunik", 1, true) or t:find("tabard", 1, true) then return NR_WARSTWY.tunika, "tunika" end
  if t:find("plaszcz", 1, true) then return NR_WARSTWY.plaszcz, "plaszcz" end
  if t:find("tarcz", 1, true) or t:find("pawez", 1, true) or t:find("puklerz", 1, true) then return NR_WARSTWY.tarcza, "tarcza" end
  if t:find("bielizn", 1, true) then return NR_WARSTWY.bielizna, "bielizna" end
  if t:find("ubran", 1, true) then return NR_WARSTWY.ubranie, "ubranie" end
  return nil
end

-- Sloty ciala (wiki), w kolejnosci od gory. Gwiazdka = tylko te sa atakowane
-- w walce (i tylko te widac w Kronice ran).
L.SLOTY = {
  { id = "glowa",        nazwa = "glowa",        atakowany = true },
  { id = "szyja",        nazwa = "szyja" },
  { id = "barki",        nazwa = "barki" },
  { id = "ramiona",      nazwa = "ramiona",      atakowany = true },
  { id = "przedramiona", nazwa = "przedramiona", atakowany = true },
  { id = "dlonie",       nazwa = "dlonie",       atakowany = true },
  { id = "tulow",        nazwa = "tulow",        atakowany = true },
  { id = "biodra",       nazwa = "biodra" },
  { id = "uda",          nazwa = "uda",          atakowany = true },
  { id = "golenie",      nazwa = "golenie",      atakowany = true },
  { id = "stopy",        nazwa = "stopy",        atakowany = true },
}

-- Slowa z "zaklada sie na <...>" (biernik, wyliczenie przecinkami i "i")
-- -> lista id slotow. "rece" = ramiona + przedramiona, "nogi" = uda + golenie
-- (wiki). "tulow" zostawiamy doslownie: wiki mowi, ze kryje tez biodra,
-- ale gra wymienia biodra osobno ("tulow, ramiona i biodra") - bierzemy
-- to, co gra napisala, i nie dopowiadamy.
local SLOT_Z_BIERNIKA = {
  glowe = "glowa", glowa = "glowa", szyje = "szyja", szyja = "szyja", barki = "barki",
  ramiona = "ramiona", przedramiona = "przedramiona", dlonie = "dlonie", tulow = "tulow",
  biodra = "biodra", uda = "uda", golenie = "golenie", stopy = "stopy",
  przedramie = "przedramiona", reke = "przedramiona", dlon = "dlonie",
}
function L.sloty(zakladaNa)
  local out, widziane = {}, {}
  local function dodaj(id)
    if id and not widziane[id] then widziane[id] = true; out[#out + 1] = id end
  end
  local t = txt.norm(zakladaNa or ""):gsub("%s+i%s+", ", ")
  for kawalek in t:gmatch("[^,]+") do
    kawalek = txt.trim(kawalek)
    if kawalek == "rece" then dodaj("ramiona"); dodaj("przedramiona")
    elseif kawalek == "nogi" then dodaj("uda"); dodaj("golenie")
    else
      local slowo = kawalek:match("(%S+)$")
      -- "dowolna reke", "dowolne przedramie", "slot prawej broni" (tarcze)
      if kawalek:find("slot", 1, true) then
        -- to nie czesc ciala, tylko miejsce broni - pomijamy
      else
        dodaj(SLOT_Z_BIERNIKA[slowo] or SLOT_Z_BIERNIKA[kawalek])
      end
    end
  end
  return out
end

-- Czesc ciala z linii walki ("lewe ramie", "prawa golen", "korpus") -> id slotu.
-- Takze liczba mnoga - "ocen <mob>" wylicza miejsca pancerza zbiorczo
-- ("Jego lewe ramie, tulow, lewe przedramie, lewa dlon, uda i golenie oslania
-- ... pawez" - Brumb, log 17.09.2026).
local CZESC_NA_SLOT = {
  glowe = "glowa", glowa = "glowa", szyje = "szyja", szyja = "szyja", kark = "szyja", twarz = "glowa",
  korpus = "tulow", brzuch = "tulow", plecy = "tulow", tulow = "tulow", biodra = "biodra", bark = "barki",
  barki = "barki", ramie = "ramiona", ramiona = "ramiona", przedramie = "przedramiona",
  przedramiona = "przedramiona", dlon = "dlonie", dlonie = "dlonie", udo = "uda", uda = "uda",
  golen = "golenie", golenie = "golenie", stope = "stopy", stopa = "stopy", stopy = "stopy",
  noge = "uda", nogi = "uda", reke = "ramiona", rece = "ramiona",
}
function L.slotZCzesci(czesc)
  local t = txt.norm(czesc or "")
  local ostatnie = t:match("(%S+)$")
  return CZESC_NA_SLOT[ostatnie] or CZESC_NA_SLOT[t]
end

-- ===========================================================================
-- MIKSTURY I KAMIENIE
-- ===========================================================================

L.MIKSTURY = { czerwon = "kondycja", blekitn = "mana", zolt = "zmeczenie", fiolet = "wzmocnienie" }

-- Kolor z nazwy mikstury -> co robi (wiki). Nazwa musi wygladac na miksture.
function L.mikstura(nazwa)
  local n = txt.norm(nazwa or "")
  if not (n:find("mikstur", 1, true) or n:find("eliksir", 1, true) or n:find("flakon", 1, true)
          or n:find("fiolk", 1, true) or n:find("napoj", 1, true)) then
    return nil
  end
  for rdzen, efekt in pairs(L.MIKSTURY) do
    if n:find(rdzen, 1, true) then return efekt end
  end
  return nil
end

-- 11 stopni wielkosci kamieni szlachetnych (wiki), od najmniejszego.
L.KAMIENIE = {
  "niespotykanie maly", "naprawde malutki", "malutki", "bardzo maly", "maly", "niewielki",
  "sredniej wielkosci", "dosc duzy", "duzy", "bardzo duzy", "ogromny",
}
L.KAMIENIE_MAX = #L.KAMIENIE

-- Wielkosc z nazwy kamienia -> stopien 1..11 i slowo. Najdluzszy pasujacy
-- klucz (tak jak wl.skale.zPoczatku), z odmiana ("duzego", "mala").
function L.kamien(nazwa)
  local slowa = L.slowa(nazwa)
  local najlepszy, ileSlow, slowoOut = nil, 0, nil
  for stopien, klucz in ipairs(L.KAMIENIE) do
    local ks = {}
    for s in klucz:gmatch("%S+") do ks[#ks + 1] = s end
    for start = 1, #slowa - #ks + 1 do
      local ok = true
      for j = 1, #ks do
        if not L.toSamoSlowo(slowa[start + j - 1], ks[j]) then ok = false break end
      end
      if ok and #ks > ileSlow then
        najlepszy, ileSlow, slowoOut = stopien, #ks, klucz
      end
    end
  end
  return najlepszy, slowoOut
end

-- ===========================================================================
-- Dopasowanie
-- ===========================================================================
-- Skala dopasowania zbroi z linii o stanie ("...w dobrym stanie i troche
-- obszerna jak na ciebie"). Z logow: obcisly / troche obcisly / w sam raz /
-- troche obszerny / obszerny. Wiki: nosic mozna dopasowane i o jeden rozmiar
-- za duze/male; "dopasuj <co>" u kowala/platnerza.
function L.dopasowanie(tekst)
  local t = txt.norm(tekst or "")
  if t == "" then return nil end
  if t:find("w sam raz", 1, true) then return 0, "w sam raz" end
  local troche = t:find("troche", 1, true) ~= nil
  if t:find("obszern", 1, true) then return troche and 1 or 2, troche and "troche obszerny" or "obszerny" end
  if t:find("obcisl", 1, true) then return troche and -1 or -2, troche and "troche obcisly" or "obcisly" end
  return nil
end

end
