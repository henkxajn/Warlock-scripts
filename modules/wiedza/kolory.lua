-- ---------------------------------------------------------------------------
-- modules/wiedza/kolory.lua - JEDNA PALETA na caly zestaw (wl.kolory).
--
-- CZEGO CHCIALES (27.09.2026)
--   "mam troche chaos w tych kolorach. Chce to zunifikowac i chce widziec
--    kolorami najlepiej rozniczujace odcienie na moje ciosy na wrogach, ten
--    sam kolor ciosy mojego najemnika na wrogach; i innym kolorem ciosy
--    wrogow na mnie i jeszcze inny ciosy wrogow na mojego najemnika."
--
-- Decyzja z 27.09: najemnik dostaje WLASNY odcien w tym samym, zimnym
-- rejestrze - zeby dalo sie odroznic, czyj to byl cios.
--
-- ZASADA, Z KTOREJ WYNIKA CALA RESZTA
-- -----------------------------------
--   BARWA mowi KTO KOGO.      Zimne = cios wychodzi od nas.
--                             Ciepla = cios przychodzi do nas.
--   JASNOSC mowi JAK MOCNO.   0 = cios nie wszedl (unik, parowanie, tarcza,
--                             zbroja). 9 = trup.
--
-- DLACZEGO WLASNIE TAK, A NIE "kazdy wazny kolor jasny"
-- -----------------------------------------------------
-- Zmierzone na czterech logach (85 137 linii logicznych, z tego 30 358 walki):
--
--   wrog -> najemnik   13 326 linii   44%    <- najczestszy widok w grze
--   ja   -> wrog        8 721 linii   29%
--   najemnik -> wrog    4 765 linii   16%
--   wrog -> ja          1 480 linii    5%    <- najwazniejszy, bo o moje zycie
--
-- Gracz stoi w drugim szeregu, wiec ciosy w niego to zaledwie 5% tekstu -
-- i tylko 227 z nich faktycznie weszlo. W paczce warlock_scripts mialy ten sam
-- pomaranczowo-czerwony gradient co 13 tysiecy linii o najemniku, bo paczka
-- odroznia tylko "ja" od "nie ja" (triggers/walka.lua, czy_to_ty). Dlatego:
--   * czerwien jest zarezerwowana WYLACZNIE dla ciosow we mnie i tylko ona
--     dostaje tlo (na najwyzszym szczeblu),
--   * os "wrog -> najemnik" zaczyna sie prawie niewidocznie - 11 194 z tych
--     13 326 linii to cios, ktory NIE wszedl, czyli nic sie nie stalo.
--
-- JASNOSC ROSNIE Z SILA, NIE MALEJE
-- ---------------------------------
-- Pierwsza wersja gradientu w modules/magia.lua sciemniala razem z sila
-- i dolne stopnie ginely na tle. Tutaj kazda rampa idzie od przygaszonej,
-- zdesaturowanej barwy do prawie bialej - mocny cios zawsze jasnieje.
--
-- BARWY SA DOBRANE TAK, BY NIE OPIERAC SIE NA PARZE CZERWONY-ZIELONY
-- (blekit / fiolet / czerwien / piasek). Roznica miedzy osiami zostaje
-- widoczna takze przy najczestszej wadzie widzenia barw.
--
-- Modul NICZEGO NIE RYSUJE i niczego nie wysyla. To sama tabela plus trzy
-- funkcje odczytu - dzieki temu da sie go sprawdzic poza Mudletem.
--
-- W grze paleta jest widoczna komenda "wl kolory" (modules/walka_kolory.lua).
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/wiedza/kolory.lua wymaga wl.txt")

local K = {}
wl.kolory = K

-- ===========================================================================
-- Ustawienia
-- ===========================================================================
-- jasnosc: przesuniecie CALEJ palety po rampie, -3..+3. Nie liczymy tego na
-- RGB, bo wtedy wysokie szczeble wyszlyby za biale, a niskie za czarne -
-- przesuniecie po gotowej rampie zawsze zostaje w zakresie, ktory dobralismy.
K.ust = {
  jasnosc = 0,
  znaczniki = true,     -- cyfra sily (0-9) przed linia
}

-- ===========================================================================
-- Cztery osie
-- ===========================================================================
-- rampa[0..9]; [0] = cios nie wszedl, [9] = trup.
-- etykieta - do komendy "wl kolory"; skrot - do prefiksu.

K.OSIE = {
  jaWrog = {
    etykieta = "ja -> wrog",
    opis = "twoje ciosy na wrogach",
    barwa = "lodowaty blekit",
    rampa = {
      [0] = {  62, 107, 120 },
      [1] = {  71, 130, 143 },
      [2] = {  79, 154, 166 },
      [3] = {  79, 178, 201 },
      [4] = {  66, 194, 224 },
      [5] = {  55, 201, 242 },
      [6] = {  92, 213, 245 },
      [7] = { 138, 226, 248 },
      [8] = { 175, 237, 251 },
      [9] = { 214, 247, 255 },
    },
    -- Zabicie dostaje tlo, zeby nie dalo sie go przeoczyc w lawinie linii.
    -- Ta sama mysl, co stopien 8 lancy w modules/magia.lua.
    tloNaDziewiatce = { 11, 74, 92 },
  },
  najmWrog = {
    etykieta = "najemnik -> wrog",
    opis = "ciosy twojego najemnika na wrogach",
    barwa = "fiolet",
    rampa = {
      [0] = {  91,  85, 140 },
      [1] = { 102,  95, 156 },
      [2] = { 113, 105, 173 },
      [3] = { 125, 116, 190 },
      [4] = { 137, 128, 216 },
      [5] = { 155, 140, 255 },
      [6] = { 172, 159, 255 },
      [7] = { 192, 181, 255 },
      [8] = { 210, 202, 255 },
      [9] = { 230, 225, 255 },
    },
  },
  wrogJa = {
    etykieta = "wrog -> ja",
    opis = "ciosy wrogow na tobie",
    barwa = "czerwien",
    rampa = {
      [0] = { 138,  68,  68 },
      [1] = { 156,  71,  71 },
      [2] = { 179,  74,  74 },
      [3] = { 204,  76,  76 },
      [4] = { 230,  78,  78 },
      [5] = { 255,  79,  79 },
      [6] = { 255, 110, 110 },
      [7] = { 255, 145, 145 },
      [8] = { 255, 181, 181 },
      [9] = { 255, 217, 217 },
    },
    tloNaDziewiatce = { 94, 15, 15 },
  },
  wrogNajm = {
    etykieta = "wrog -> najemnik",
    opis = "ciosy wrogow na twoim najemniku",
    barwa = "piasek",
    rampa = {
      [0] = {  79,  74,  60 },
      [1] = {  92,  85,  68 },
      [2] = { 110, 100,  73 },
      [3] = { 132, 117,  81 },
      [4] = { 160, 135,  89 },
      [5] = { 201, 155,  88 },
      [6] = { 217, 174, 107 },
      [7] = { 229, 192, 131 },
      [8] = { 238, 210, 159 },
      [9] = { 246, 227, 192 },
    },
    tloNaDziewiatce = { 94, 15, 15 },   -- smierc najemnika to tez zla wiadomosc
  },
}

-- Kolejnosc do wypisu - od najczestszej osi do najrzadszej, tak jak w pomiarze.
K.KOLEJNOSC = { "wrogNajm", "jaWrog", "najmWrog", "wrogJa" }

-- Udzial w tekscie walki (z pomiaru na czterech logach). Trzymamy to w kodzie,
-- bo to jedyne uzasadnienie hierarchii jasnosci - ktokolwiek bedzie kiedys
-- podkrecal paleta, ma widziec, czego jest 44%, a czego 5%.
K.UDZIAL = { wrogNajm = 13326, jaWrog = 8721, najmWrog = 4765, wrogJa = 1480 }

-- ===========================================================================
-- Reszta palety
-- ===========================================================================

-- Nazwa celu w linii - neutralna, zeby dalo sie ja przeczytac niezaleznie
-- od tego, jak ciemna jest os.
K.NEUTRALNY = { 200, 207, 214 }

-- "X osuwa sie na ziemie w agonii." Gra NIE mowi, kto zadal ostatni cios,
-- wiec ta linia nie ma osi. Zostaje jasnym, neutralnym punktem orientacyjnym
-- w lawinie przygaszonych linii (707 wystapien w czterech logach).
K.ZGON_OBCY = { 214, 220, 226 }

-- Zywiolak broni. To CECHA BRONI, nie ciosu - ten sam miecz zawsze dopisuje
-- ogon z tej samej rodziny. Stoi zawsze na koncu linii, wiec moze miec wlasna
-- barwe, nie mieszajac sie z osiami. Dwa szczeble: slabszy i mocniejszy efekt.
K.ZYWIOL = {
  lod     = { slaby = { 130, 175, 205 }, mocny = { 159, 216, 255 } },
  ziemia  = { slaby = { 150, 130,  95 }, mocny = { 192, 168, 122 } },
  iskra   = { slaby = { 115, 145, 200 }, mocny = { 143, 184, 255 } },
  ogien   = { slaby = { 200, 120,  60 }, mocny = { 255, 154,  77 } },
  swiatlo = { slaby = { 210, 200, 170 }, mocny = { 255, 243, 212 } },
  mrok    = { slaby = { 145, 110, 175 }, mocny = { 185, 140, 219 } },
}

-- ===========================================================================
-- Magia (modules/magia.lua)
-- ===========================================================================
-- Lanca to tez "ja -> wrog", wiec bierze te sama rampe co ciosy bronia -
-- inaczej ta sama os mialaby dwa kolory, a po to wlasnie byla cala ta robota.
-- Do 27.09.2026 lanca miala wlasny gradient pomaranczowo-czerwony, czyli
-- dokladnie barwe, ktora w nowym ukladzie znaczy "wrog bije MNIE".
--
-- Drabina lancy ma OSIEM szczebli (K.lancaMoc przelicza je na wspolne 1-9),
-- a osmy to nie sila, tylko zabojstwo - stad tlo.

-- Leczenie NIE jest ciosem, wiec nie idzie na zadna os. Blekit = leczysz
-- siebie, turkus = leczysz najemnika; jasnosc = sila zaklecia. Zostaje tak,
-- jak bylo od 12.09.2026 - gracz to zaakceptowal, a pomylic tego z osiami
-- nie da sie, bo zadna z nich nie jest turkusowa.
K.LECZENIE = {
  ja     = { ["kilka ran"] = { 210, 248, 255 }, ["jedna z ran"] = { 160, 225, 255 } },
  gorzom = { ["kilka ran"] = { 110, 235, 235 }, ["jedna z ran"] = {  80, 200, 210 } },
}

-- Reszta linii magicznych. "skupienie" jest CELOWO najciemniejsze: to
-- najczestsza rodzina linii magii (428 w dwoch logach) i chodzi o to, zeby
-- ich PRZYGASIC, a nie podswietlic.
K.MAGIA_INNE = {
  lot        = { 190, 215, 255 },   -- lanca leci do celu
  wystrzal   = { 170, 200, 245 },   -- "Delikatnym gestem rak posylasz..."
  unik       = { 200, 200, 215 },   -- mob uskoczyl
  celZniknal = { 215, 215, 225 },   -- cel padl, zanim lanca doleciala
  skupienie  = { 160, 185, 220 },   -- przygotowanie modlitwy - przygaszone
  nieznany   = { 245, 245, 245 },   -- stopien spoza tabeli: bialy
}

-- ===========================================================================
-- Odczyt
-- ===========================================================================

local function ogranicz(n, od, do_)
  if n < od then return od elseif n > do_ then return do_ end
  return n
end

-- Barwa osi na danej sile. Zwraca tablice { r, g, b } albo nil, gdy os jest
-- nieznana - nie zgadujemy, bo zgadnieta barwa klamie o tym, kto kogo bil.
function K.rgb(os, moc, przesuniecie)
  local o = K.OSIE[os]
  if not o then return nil end
  local m = ogranicz(math.floor((tonumber(moc) or 0) + (tonumber(przesuniecie) or 0)
                                + (tonumber(K.ust.jasnosc) or 0) + 0.5), 0, 9)
  return o.rampa[m], m
end

-- Tlo - tylko na dziewiatce i tylko tam, gdzie os je ma.
function K.tlo(os, moc)
  local o = K.OSIE[os]
  if not o or not o.tloNaDziewiatce then return nil end
  if (tonumber(moc) or 0) < 9 then return nil end
  return o.tloNaDziewiatce
end

-- Barwa ogona zywiolakowego. stopien / ile z wl.skale.zywiolak.
function K.rgbZywiolu(zywiol, stopien, ile)
  local z = K.ZYWIOL[zywiol]
  if not z then return nil end
  stopien, ile = tonumber(stopien) or 1, tonumber(ile) or 1
  -- Polowa drabiny w gore to juz "mocny": drabiny maja od 1 do 6 szczebli,
  -- wiec dzielenie na wiecej niz dwa progi nie mialoby po czym chodzic.
  if ile > 1 and stopien > ile / 2 then return z.mocny end
  return z.slaby
end

-- Znacznik przed linia: JEDNA CYFRA sily, w barwie osi. Dwa znaki zamiast
-- jedenastu.
--
-- HISTORIA TEJ DECYZJI. Najpierw gracz wybral zostawienie ksztaltu z paczki
-- (`[CIOS n/9]`, `[SZ n/9]`), ale po pierwszym przebiegu w grze zmienil zdanie:
-- "nie podobaja mi sie te [SZ 1/9] - co to 214,247 w ogole znaczy? Chce jednak
-- twoja pierwotna rekomendacje na 0-9 i opis". Nawiasy i skrot "SZ" nie mowily
-- mu nic, a "214,247" to byl OSOBNY blad - znacznik koloru wypisany doslownie,
-- bo szedl przez cecho zamiast decho (patrz modules/walka_kolory.lua).
--
-- "i opis" to K.OPIS_MOCY ponizej - komenda "wl kolory" wypisuje, co znaczy
-- kazda cyfra. Cyfra bez legendy jest tak samo niema, jak bylo "[SZ 1/9]".
function K.znacznik(moc)
  if not K.ust.znaczniki then return nil end
  return string.format("%d ", K.mocOgraniczona(moc))
end

function K.mocOgraniczona(moc)
  return ogranicz(math.floor(tonumber(moc) or 0), 0, 9)
end

-- Co znaczy cyfra przed linia. Slowa 1, 2, 3, 5, 6, 7, 8 i 9 sa WLASNE GRY -
-- to drabina ran manewru szermierza (wl.skale.RANY.spec), przelozona na
-- wspolna skale. Na czwórce zadne slowo gry nie wypada (tam schodza sie
-- "plytko dzga" z drabiny klutej, "tlucze" z obuchowej i "broczaca krwia"
-- z manewrow rapiera), wiec to jedyny opis dopisany przeze mnie.
--
-- Opis jest ORIENTACYJNY: jedna skala niesie siedem drabin gry, a gra nie
-- podaje liczb, wiec "5" z miecza i "5" z obucha to nie musi byc dokladnie
-- to samo. Chodzi o to, zeby dalo sie porownac dwa ciosy, a nie o punkty.
K.OPIS_MOCY = {
  [0] = "cios nie wszedl",
  [1] = "nikla ranka",
  [2] = "niewielka rana",
  [3] = "zauwazalna rana",
  [4] = "dotkliwa rana",          -- jedyne slowo nie z gry
  [5] = "spora rana",
  [6] = "gleboka rana",
  [7] = "paskudna rana",
  [8] = "prawie smiertelna",
  [9] = "trup",
}

-- Szczebel lancy (1-8) na wspolna skale 1-9 i barwe osi "ja -> wrog".
-- Zwraca: rgb, tlo (albo nil), moc.
function K.lanca(stopien)
  local st = tonumber(stopien) or 1
  local moc = ogranicz(math.floor(st / 8 * 9 + 0.5), 1, 9)
  return (K.rgb("jaWrog", moc)), K.tlo("jaWrog", moc), moc
end

-- Czy ta os jest w ogole znana? Uzywane przez komendy przy sprawdzaniu nazwy.
function K.czyOs(os) return K.OSIE[os] ~= nil end

end
