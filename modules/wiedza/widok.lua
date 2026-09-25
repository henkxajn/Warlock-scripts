-- ---------------------------------------------------------------------------
-- modules/wiedza/widok.lua - rysowanie w ASCII (wl.widok).
--
-- Wspolne klocki do budowania ramek, paskow i tabel w oknie gry. Wydzielone,
-- bo korzystaja z nich zbrojownia, pomoc, alarmy, magia, najemnik i walka -
-- a nie chce, zeby kazdy z nich rysowal ramki po swojemu. Zmiana wygladu
-- w tym pliku przemalowuje wszystko naraz.
--
-- WYGLAD: ILUMINOWANY ZWOJ (15.09.2026, decyzja uzytkownika - "old scroll,
-- hard fantasy", potem "malo artystycznie" -> rolki przestrzenne, kolczuga
-- wokol tytulu, miecz pod naglowkiem, suma jako klinga, romb na zamkniecie):
--
--     .--.__________________________________________________________.--.
--    (    \                                                        /    )
--     `--'|       ><><><><   Z B R O J O W N I A   ><><><><        |`--'
--         | o==[]:::::::::::::::::::::::::::::::::::>  6 przedmiotow |
--         |                                                         |
--         |   Wywazenie        przyzwoicie wywazony   6/14   ██████░ |
--         |                  --==<  suma 10  >==--                  |
--         |   . . . . . . . . . . . . . . . . . . . . . . . . . .   |
--         |                            ◆                            |
--     .--.|_________________________________________________________|.--.
--    (    /                                                        \    )
--     `--'                                                          `--'
--
-- Rolki, krawedzie i ornamenty sa w czystym ASCII, wiec wyrenderuja sie
-- w kazdej czcionce. Wielobajtowe sa tylko paski (█░) i romb - te juz
-- dzialaly w poprzedniej ramce. Kolory: pergamin (tan), cien rolek (peru),
-- zblakly atrament na przegrodach (sienna), zloto na tytulach, stal na
-- ostrzu miecza, kosc na wartosciach. Nazwy kolorow sprawdzone w color_table
-- Mudleta 4.19.1 (GUIUtils.lua); UWAGA: "dark_red" i "silver" tam NIE
-- istnieja - krwista czerwien to "firebrick", stal to "slate_grey".
--
-- DWIE ZASADY, ktore trzeba tu trzymac:
--
--   1. SZEROKOSC LICZ PRZEZ w.dlugosc(), NIGDY przez #. Teksty z gry sa
--      w ASCII, ale paski i wielokropek to po trzy bajty UTF-8 - liczone
--      przez # rozjezdzaja ramke o dwa znaki na kazdy taki symbol.
--
--   2. ZADNEGO <nawiasu ostrego> w tresci. cecho traktuje "<cos>" jako
--      znacznik koloru i wycina go razem z tekstem. Kolory wstawiam tylko
--      sam, w miejscach, nad ktorymi panuje.
-- ---------------------------------------------------------------------------

return function(wl)

local w = {}
wl.widok = w

-- Calkowita szerokosc rysunku na ekranie (z rolkami).
w.SZEROKOSC = 92
-- Uklad kolumn (S = SZEROKOSC), lewy bok "|" na kol. 8, prawy na kol. S-4:
--   gora 1:   "   .--." + "_" x (S-11) + ".--."
--   gora 2:   "  (    \" + " " x (S-14) + "/    )"
--   tytul:    "   `--'|" + " " + tresc(S-15) + " " + "|`--'"
--   linia:    "       |" + " " + tresc(S-15) + " " + "|"
--   dol 1:    "   .--.|" + "_" x (S-13) + "|.--."
--   dol 2:    "  (    /" + " " x (S-14) + "\    )"
--   dol 3:    "   `--'" + " " x (S-11) + "`--'"
-- Szerokosc TRESCI (po odjeciu marginesu z obu stron) to WNETRZE - kto
-- uklada kolumny, liczy od niej, nie od SZEROKOSC.
w.MARGINES = 1
w.WNETRZE = w.SZEROKOSC - 15 - 2 * w.MARGINES

-- ===========================================================================
-- Paleta
-- ===========================================================================
-- Jedno miejsce na kolory motywu. Moduly biora stad, nie wpisuja nazw kolorow
-- na sztywno - dzieki temu zmiana klimatu to zmiana tej tabeli.
-- Kolory OCENY (czerwien -> zielen w kolorOceny) sa poza paleta: to znaczenie,
-- nie ozdoba.

w.K = {
  rama      = "tan",             -- krawedzie i boki zwoju (pergamin)
  rolka     = "peru",            -- zawiniete konce - ciemniejsze, jak w cieniu
  atrament  = "sienna",          -- kropkowane przegrody, zblakly atrament
  stal      = "slate_grey",      -- ostrze miecza pod naglowkiem
  kolczuga  = "burlywood",       -- ornament ><><>< wokol tytulu
  tytul     = "gold",            -- tytul w naglowku
  ozdoba    = "goldenrod",       -- tyldy, ozdobniki, prefiks "(zb)"
  podpis    = "burlywood",       -- podpis po prawej w naglowku
  etykieta  = "dark_khaki",      -- "wywazenie", "stan", "wartosc"
  wartosc   = "antique_white",   -- to, co po etykiecie; nazwy przedmiotow
  drugoplan = "grey",            -- legendy, objasnienia, liczniki
  akcent    = "goldenrod",       -- naglowki sekcji (EFEKTY, zrodlo w "zb z")
  komenda   = "khaki",           -- "wpisz: zb usun ... tak"
  dobrze    = "spring_green",    -- "nowy", plusy
  zle       = "firebrick",       -- minusy, ostrzezenia
  uwaga     = "dark_orange",     -- splugawione
}

-- "<tan>" z nazwy w palecie - zeby w kodzie modulow nie bylo golych nazw.
function w.k(nazwa)
  return "<" .. (w.K[nazwa] or nazwa) .. ">"
end

-- ===========================================================================
-- Znaki
-- ===========================================================================

local Z = {
  poziom = "\226\148\128",   -- ─   (przegroda w listach, gdy trzeba pelnej linii)
  pion   = "|",
  pelny  = "\226\150\136",   -- █
  pusty  = "\226\150\145",   -- ░
  romb   = "\226\151\134",   -- ◆
  strzal = "\226\150\184",   -- ▸
  tylda  = "~",
  kropka = ".",
  ogniwo = "><",             -- kolczuga wokol tytulu
  rekojesc = "o==[]",        -- miecz: rekojesc...
  klinga   = ":",            -- ...ostrze...
  sztych   = ">",            -- ...i sztych
}
w.Z = Z

local function powtorz(znak, ile)
  if ile <= 0 then return "" end
  return string.rep(znak, ile)
end

-- ===========================================================================
-- Tekst
-- ===========================================================================

-- Szerokosc na ekranie, nie w bajtach.
--
-- Tresc z gry jest w ASCII, ale moje wlasne ozdoby (◆, …, paski) to po 3 bajty
-- UTF-8. Liczenie przez # rozjezdzalo ramke o 2 znaki na kazdy taki symbol.
-- Bajty kontynuacji UTF-8 (10xxxxxx) nie zajmuja miejsca na ekranie.
function w.dlugosc(tekst)
  tekst = tostring(tekst or "")
  local _, kontynuacje = tekst:gsub("[\128-\191]", "")
  return #tekst - kontynuacje
end

-- Przycina do n znakow, dopelnia spacjami do rownej dlugosci.
function w.pole(tekst, n)
  tekst = tostring(tekst or "")
  local d = w.dlugosc(tekst)
  if d <= n then return tekst .. string.rep(" ", n - d) end
  if n <= 1 then return tekst:sub(1, n) end
  return tekst:sub(1, n - 1) .. "\226\128\166"      -- wielokropek: 1 znak, 3 bajty
end

-- Jak wyzej, ale bez dopelniania.
function w.skroc(tekst, n)
  tekst = tostring(tekst or "")
  if w.dlugosc(tekst) <= n then return tekst end
  return tekst:sub(1, n - 1) .. "\226\128\166"
end

-- "ZBROJOWNIA" -> "Z B R O J O W N I A". Tylko dla krotkich tytulow pisanych
-- WERSALIKAMI (nazwy sekcji); nazwa przedmiotu czy moba zostaje jak jest,
-- bo rozstrzelona nie zmiescilaby sie w naglowku.
function w.rozstrzel(tekst)
  tekst = tostring(tekst or "")
  if w.dlugosc(tekst) > 14 or tekst:find("[a-z]") or tekst:find("[\128-\255]") then
    return tekst
  end
  local litery = {}
  for c in tekst:gmatch(".") do
    litery[#litery + 1] = (c == " ") and " " or c
  end
  return table.concat(litery, " ")
end

-- ===========================================================================
-- Kolor wg oceny
-- ===========================================================================
-- Jedna skala barw na wszystko, co gra ocenia od najgorszego do najlepszego.
-- Dzieki temu "1/14" wyglada tak samo zle przy broni, zbroi i stanie.

function w.kolorOceny(wartosc, maks)
  wartosc, maks = tonumber(wartosc) or 0, tonumber(maks) or 14
  if maks <= 0 then return "grey" end
  local u = wartosc / maks
  if wartosc <= 0 then return "grey" end
  if u <= 0.20 then return "red" end
  if u <= 0.40 then return "dark_orange" end
  if u <= 0.60 then return "yellow" end
  if u <= 0.80 then return "green_yellow" end
  return "spring_green"
end

-- ===========================================================================
-- Pasek
-- ===========================================================================
-- Pelne kwadraty do wartosci, puste do konca skali. Od razu z kolorem.

function w.pasek(wartosc, maks, dlugosc)
  wartosc, maks = tonumber(wartosc) or 0, tonumber(maks) or 14
  dlugosc = dlugosc or 14
  if maks <= 0 then return powtorz(Z.pusty, dlugosc) end
  local pelnych = math.floor((wartosc / maks) * dlugosc + 0.5)
  if pelnych > dlugosc then pelnych = dlugosc end
  if pelnych < 0 then pelnych = 0 end
  return "<" .. w.kolorOceny(wartosc, maks) .. ">" .. powtorz(Z.pelny, pelnych)
         .. "<" .. w.K.atrament .. ">" .. powtorz(Z.pusty, dlugosc - pelnych) .. "<reset>"
end

-- ===========================================================================
-- Zwoj
-- ===========================================================================
-- Uklad kolumn (S = SZEROKOSC):
--   krawedz:  "  " + "_" x (S-4)                 podkreslenia od kol. 3 do S-2
--   rolka:    "(__)" + " " x (S-8) + "(__)"      rolki na kol. 1-4 i S-3..S
--   linia:    "  | " + "  " + tresc(S-12) + "  " + " |"
--                                                 boki na kol. 3 i S-2, czyli
--                                                 pod drugim "_" kazdej rolki
--   dol:      "(__)" + "_" x (S-8) + "(__)"

local function rama(tekst) return "<" .. w.K.rama .. ">" .. tekst .. "<reset>" end
local function rolka(tekst) return "<" .. w.K.rolka .. ">" .. tekst .. "<reset>" end

-- Srodek linii: " " + margines + tresc + dopelnienie + margines + " ".
local function srodek(tresc, dlugoscWidoczna)
  local wolne = w.WNETRZE - (dlugoscWidoczna or w.dlugosc(tresc))
  local m = powtorz(" ", w.MARGINES)
  return " " .. m .. tresc .. powtorz(" ", math.max(wolne, 0)) .. m .. " "
end

-- Linia w ramce. 'tresc' moze zawierac znaczniki koloru, wiec dlugosc
-- widoczna trzeba podac osobno - inaczej wyrownanie by sie rozjechalo.
function w.linia(tresc, dlugoscWidoczna)
  cecho("\n" .. powtorz(" ", 7) .. rama(Z.pion) .. srodek(tresc, dlugoscWidoczna) .. rama(Z.pion))
end

-- ===========================================================================
-- Tresc wewnatrz ramki - wspolna dla obu motywow
-- ===========================================================================
-- Te funkcje nie rysuja krawedzi. Skladaja tresc (wysrodkowana, "etykieta:
-- wartosc", akapit) i oddaja ja funkcji 'linia' danego motywu. Dzieki temu
-- zwoj i karta zielnika roznia sie TYLKO krawedziami i paleta, a uklad
-- kolumn liczy sie w jednym miejscu.
local function rodzina(linia, K)
  local r = {}

  function r.pusta()
    linia("", 0)
  end

  -- Wysrodkowana tresc w linii.
  function r.srodkiem(tresc, dlugoscWidoczna, kolor)
    local dl = dlugoscWidoczna or w.dlugosc(tresc)
    local lewy = math.max(math.floor((w.WNETRZE - dl) / 2), 0)
    if kolor then tresc = "<" .. kolor .. ">" .. tresc .. "<reset>" end
    linia(powtorz(" ", lewy) .. tresc, lewy + dl)
  end

  -- Kropkowana przegroda - jak linia zblaklego atramentu na pergaminie.
  function r.przegroda()
    local kropki = powtorz(". ", math.floor((w.WNETRZE - 4) / 2))
    r.srodkiem(kropki, w.dlugosc(kropki), K.atrament)
  end

  -- Ozdobnik wysrodkowany w linii, jak klinga:   --==<  suma 10  >==--
  function r.ozdobnik(tekst, kolor)
    tekst = tostring(tekst or "")
    local lewa, prawa = K.ozdobnikLewy or "--==<  ", K.ozdobnikPrawy or "  >==--"
    local tresc = "<" .. K.ozdoba .. ">" .. lewa .. "<reset><" .. (kolor or K.tytul) .. ">" .. tekst
                  .. "<reset><" .. K.ozdoba .. ">" .. prawa .. "<reset>"
    r.srodkiem(tresc, w.dlugosc(lewa) + w.dlugosc(tekst) + w.dlugosc(prawa))
  end

  -- Wiersz "etykieta: wartosc" wewnatrz ramki.
  function r.wiersz(etykieta, wartosc, kolor)
    etykieta = w.pole(etykieta, 16)
    local tekst = tostring(wartosc or "")
    linia("<" .. K.etykieta .. ">" .. etykieta .. "<reset>"
          .. "<" .. (kolor or K.wartosc) .. ">" .. tekst .. "<reset>",
          16 + w.dlugosc(tekst))
  end

  -- Wiersz statystyki: nazwa, slowo gry, liczba i pasek.
  function r.wierszOceny(nazwa, opis, wartosc, maks)
    local liczba = w.pole(string.format("%d/%d", wartosc or 0, maks or 14), 6)
    local nazwaP, opisP = w.pole(nazwa, 20), w.pole(opis, 28)
    -- Dlugosc widoczna licze ze skladnikow, bo w tresci sa znaczniki koloru
    -- i pasek z wielobajtowych kwadratow - # dalby tu bzdure.
    local widoczne = 20 + 28 + 6 + 2 + 14
    linia("<" .. K.etykieta .. ">" .. nazwaP .. "<reset>"
          .. "<" .. K.wartosc .. ">" .. opisP .. "<reset>"
          .. "<" .. w.kolorOceny(wartosc, maks) .. ">" .. liczba .. "<reset>  "
          .. w.pasek(wartosc, maks, 14), widoczne)
  end

  -- Akapit zawiniety na szerokosc ramki, lamany po slowach.
  function r.akapit(tekst, wciecie, kolor)
    wciecie = wciecie or 2
    kolor = kolor or K.drugoplan
    local szerokosc = w.WNETRZE - wciecie
    local biezaca = ""
    local function wypisz(s)
      linia("<" .. kolor .. ">" .. string.rep(" ", wciecie) .. s .. "<reset>",
            wciecie + w.dlugosc(s))
    end
    for slowo in tostring(tekst or ""):gmatch("%S+") do
      if biezaca == "" then
        biezaca = slowo
      elseif w.dlugosc(biezaca) + 1 + w.dlugosc(slowo) <= szerokosc then
        biezaca = biezaca .. " " .. slowo
      else
        wypisz(biezaca)
        biezaca = slowo
      end
    end
    if biezaca ~= "" then wypisz(biezaca) end
  end

  return r
end

-- Zwoj: tresc pod w.* jak dotad (w.pusta, w.srodkiem, w.przegroda, w.ozdobnik,
-- w.wiersz, w.wierszOceny, w.akapit).
for nazwa, f in pairs(rodzina(w.linia, w.K)) do w[nazwa] = f end

-- Wiersz tytulu: ornament po bokach (kolczuga ><><, kolce /\/\) tylko wtedy,
-- gdy zostaje na niego miejsce (co najmniej 2 ogniwa z kazdej strony).
-- Zwraca tresc z lewym dopelnieniem (wysrodkowana) i jej dlugosc widoczna -
-- kazdy motyw oprawia ja we wlasne krawedzie.
local function trescTytulu(K, tytul, ogniwo)
  ogniwo = ogniwo or Z.ogniwo
  tytul = w.skroc(tytul, w.WNETRZE)
  local dlT = w.dlugosc(tytul)
  local naOgniwa = w.WNETRZE - dlT - 6           -- 3 spacje odstepu z kazdej strony
  local ogniw = math.min(math.floor(naOgniwa / 2 / #ogniwo), 6)
  local ornament = ""
  if ogniw >= 2 then ornament = powtorz(ogniwo, ogniw) end
  local dlO = w.dlugosc(ornament)
  local tresc, dl
  if ornament ~= "" then
    tresc = "<" .. K.kolczuga .. ">" .. ornament .. "<reset>   <" .. K.tytul .. ">" .. tytul
            .. "<reset>   <" .. K.kolczuga .. ">" .. ornament .. "<reset>"
    dl = dlO + 3 + dlT + 3 + dlO
  else
    tresc = "<" .. K.tytul .. ">" .. tytul .. "<reset>"
    dl = dlT
  end
  local lewy = math.max(math.floor((w.WNETRZE - dl) / 2), 0)
  return powtorz(" ", lewy) .. tresc, lewy + dl
end

-- Wiersz miecza: rekojesc zlota, ostrze stalowe, sztych wskazuje podpis
-- (jesli jest). Zawsze na cala szerokosc wnetrza.
local function trescMiecza(K, podpis)
  podpis = tostring(podpis or "")
  local dlP = w.dlugosc(podpis)
  local naOstrze = w.WNETRZE - #Z.rekojesc - #Z.sztych - (podpis ~= "" and (dlP + 2) or 0)
  if podpis ~= "" and naOstrze < 8 then
    podpis = w.skroc(podpis, math.max(w.WNETRZE - #Z.rekojesc - #Z.sztych - 2 - 8, 1))
    dlP = w.dlugosc(podpis)
    naOstrze = w.WNETRZE - #Z.rekojesc - #Z.sztych - dlP - 2
  end
  local miecz = "<" .. K.ozdoba .. ">" .. Z.rekojesc .. "<reset><" .. K.stal .. ">"
                .. powtorz(Z.klinga, naOstrze) .. Z.sztych .. "<reset>"
  if podpis ~= "" then
    miecz = miecz .. "  <" .. K.podpis .. ">" .. podpis .. "<reset>"
  end
  return miecz, w.WNETRZE
end

-- Gorna czesc zwoju: rolki, wiersz tytulu w kolczudze, miecz z podpisem.
--
--     .--.______________________________________________.--.
--    (    \                                            /    )
--     `--'|     ><><><><   Z B R O J O W N I A   ><><><><    |`--'
--         | o==[]:::::::::::::::::::::::::::::>  6 przedmiotow |
function w.naglowek(tytul, podpis)
  tytul = w.rozstrzel(tostring(tytul or ""))
  local S = w.SZEROKOSC

  cecho("\n" .. rolka("   .--.") .. rama(powtorz("_", S - 11)) .. rolka(".--."))
  cecho("\n" .. rolka("  (    \\") .. powtorz(" ", S - 14) .. rolka("/    )"))

  local tresc, dl = trescTytulu(w.K, tytul, Z.ogniwo)
  cecho("\n" .. rolka("   `--'") .. rama(Z.pion) .. srodek(tresc, dl) .. rama(Z.pion) .. rolka("`--'"))
  w.linia(trescMiecza(w.K, podpis))
end

-- Dolna czesc zwoju: romb na zamkniecie i rolki.
--         |                            ◆                            |
--     .--.|_________________________________________________________|.--.
--    (    /                                                        \    )
--     `--'                                                          `--'
function w.stopka()
  local S = w.SZEROKOSC
  w.srodkiem(Z.romb, 1, w.K.ozdoba)
  cecho("\n" .. rolka("   .--.") .. rama(Z.pion .. powtorz("_", S - 13) .. Z.pion) .. rolka(".--."))
  cecho("\n" .. rolka("  (    /") .. powtorz(" ", S - 14) .. rolka("\\    )"))
  cecho("\n" .. rolka("   `--'") .. powtorz(" ", S - 11) .. rolka("`--'") .. "\n")
end

-- ===========================================================================
-- Karta zielnika
-- ===========================================================================
-- Drugi motyw, dla zielnika (15.09.2026, zyczenie uzytkownika: "artystyczne
-- ASCII w klimacie fantasy zielarstwo, w ladnych zielonych kolorach").
-- Karta z zielnika: galazka z lisciami po obu stronach, pnacze u gory
-- i u dolu, kwiat na zamkniecie. Tresc ma te sama szerokosc, co
-- w zwoju (WNETRZE), wiec kolumny licza sie tak samo.
--
--       __      __      __      __      __      __      __      __      __      __      __
--     _/  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \_
--          \__/    \__/    \__/    \__/    \__/    \__/    \__/    \__/    \__/    \__/
--     \|             .~*~.   Z I E L N I K   .~*~.              37 ziol, 29 nazwanych  |/
--      |                                                                               |
--      |/   1  dluga lisciasta roslina           Paprotka zwyczajna      7s 15m  x3   \|
--      |    2  rozowo-czerwony grzbiecisty kwiat Amarylis                38s     x1    |
--     \|                                        \|/                                    |/
--      |                                       --*--                                   |
--      |/                                       /|\                                   \|
--       __      __      __      __      __      __      __      __      __      __      __
--     _/  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \_
--          \__/    \__/    \__/    \__/    \__/    \__/    \__/    \__/    \__/    \__/
--
-- Uklad kolumn (S = 92): lodyga lewa w kol. 5, prawa w kol. 87. Lisc po lewej
-- to "\" w kol. 4 albo "/" w kol. 6; po prawej "/" w kol. 88 albo "\" w kol. 86.
-- Liscie zmieniaja sie co dwa wiersze, na przemian po lewej i po prawej -
-- jak na prawdziwej galazce. Pnacze u gory i u dolu: 10 par lisci po 8 znakow
-- plus konce, od kol. 3 do 88 - odrobine szerzej niz galazki.

w.KZ = {
  lodyga    = "olive_drab",          -- pionowa galazka
  lisc      = "forest_green",        -- liscie na galazce
  wieniec   = "medium_sea_green",    -- pnacze u gory i u dolu
  kwiat     = "pale_goldenrod",      -- kwiat na zamkniecie karty
  tytul     = "pale_green",          -- tytul
  ozdoba    = "medium_sea_green",    -- .~*~. wokol tytulu, "(zielnik)"
  podpis    = "dark_sea_green",      -- podpis po prawej w naglowku
  atrament  = "dark_olive_green",    -- kropkowane przegrody
  etykieta  = "dark_sea_green",      -- "znalezione jako", "gatunek"
  wartosc   = "honeydew",            -- to, co po etykiecie; nazwy z gry
  gatunek   = "spring_green",        -- rozpoznany gatunek
  nieznane  = "dark_khaki",          -- "???" - gatunek do nazwania
  lacina    = "dark_sea_green",      -- 'Polypodium vulgare'
  drugoplan = "grey",                -- liczniki, objasnienia
  komenda   = "khaki",               -- "wpisz: zielnik nazwa 5 = ..."
  dobrze    = "spring_green",        -- "nowe", plusy
  zle       = "firebrick",           -- trujace, bledy
  uwaga     = "dark_orange",         -- ostrzezenia
  ozdobnikLewy  = "~.~  ",           -- ozdobnik:  ~.~  tekst  ~.~
  ozdobnikPrawy = "  ~.~",
}

-- "<forest_green>" z nazwy w palecie karty.
function w.kz(nazwa)
  return "<" .. (w.KZ[nazwa] or nazwa) .. ">"
end

local karta = {}
w.karta = karta

local function lodyga(t) return "<" .. w.KZ.lodyga .. ">" .. t .. "<reset>" end
local function lisc(t)   return "<" .. w.KZ.lisc .. ">" .. t .. "<reset>" end
local function wieniec(t) return "<" .. w.KZ.wieniec .. ">" .. t .. "<reset>" end

-- Numer wiersza w biezacej karcie - od niego zalezy, po ktorej stronie
-- wyrasta lisc. Zeruje go naglowek.
local wierszKarty = 0

-- Lewa i prawa krawedz dla danego wiersza (6 i 7 znakow na ekranie).
local function krawedzie(k)
  local faza = k % 4
  if faza == 1 then
    return "   " .. lisc("\\") .. lodyga("|") .. " ", " " .. lodyga("|") .. lisc("/") .. "    "
  elseif faza == 3 then
    return "    " .. lodyga("|") .. lisc("/"), lisc("\\") .. lodyga("|") .. "     "
  end
  return "    " .. lodyga("|") .. " ", " " .. lodyga("|") .. "     "
end

-- Linia w karcie. Jak w.linia, ale miedzy galazkami.
function karta.linia(tresc, dlugoscWidoczna)
  wierszKarty = wierszKarty + 1
  local lewa, prawa = krawedzie(wierszKarty)
  cecho("\n" .. lewa .. srodek(tresc, dlugoscWidoczna) .. prawa)
end

for nazwa, f in pairs(rodzina(karta.linia, w.KZ)) do karta[nazwa] = f end

-- Pnacze z lisci na przemian w gore i w dol - trzy wiersze. Jedna para
-- lisci ma 8 znakow:
--      __
--     /  \__
--         \__/
-- Pnacze jest odrobine szersze niz galazki (kol. 3-88) i konczy sie
-- polowka liscia - wyrasta poza ramke, jak prawdziwe, zamiast urywac sie
-- rowno z lodyga.
local function rysujWieniec()
  local par = 10
  cecho("\n" .. "   " .. wieniec(powtorz(" __     ", par) .. " __"))
  cecho("\n" .. "  " .. wieniec("_" .. powtorz("/  \\__  ", par) .. "/  \\_"))
  cecho("\n" .. "   " .. wieniec(powtorz("    \\__/", par)))
end

-- Gorna czesc karty: pnacze, tytul miedzy ozdobnikami, podpis po prawej.
function karta.naglowek(tytul, podpis)
  tytul = w.rozstrzel(tostring(tytul or ""))
  podpis = tostring(podpis or "")
  wierszKarty = 0
  rysujWieniec()

  local ornament = ".~*~."
  local tytulP = w.skroc(tytul, w.WNETRZE)
  local dlT = w.dlugosc(tytulP)
  local tresc = "<" .. w.KZ.ozdoba .. ">" .. ornament .. "<reset>   <" .. w.KZ.tytul .. ">" .. tytulP
                .. "<reset>   <" .. w.KZ.ozdoba .. ">" .. ornament .. "<reset>"
  local dl = #ornament + 3 + dlT + 3 + #ornament

  if podpis == "" then
    karta.srodkiem(tresc, dl)
    return
  end
  -- Z podpisem: tytul wysrodkowany w tym, co zostaje na lewo od podpisu,
  -- podpis dosuniety do prawej krawedzi.
  podpis = w.skroc(podpis, math.max(w.WNETRZE - dl - 2, 1))
  local dlP = w.dlugosc(podpis)
  local naTytul = w.WNETRZE - dlP - 2
  local lewy = math.max(math.floor((naTytul - dl) / 2), 0)
  local odstep = math.max(w.WNETRZE - lewy - dl - dlP, 1)
  karta.linia(powtorz(" ", lewy) .. tresc .. powtorz(" ", odstep)
              .. "<" .. w.KZ.podpis .. ">" .. podpis .. "<reset>",
              lewy + dl + odstep + dlP)
end

-- Dolna czesc karty: kwiat na zamkniecie i pnacze.
function karta.stopka()
  karta.srodkiem("\\|/", 3, w.KZ.lisc)
  karta.srodkiem("--*--", 5, w.KZ.kwiat)
  karta.srodkiem("/|\\", 3, w.KZ.lisc)
  rysujWieniec()
  cecho("\n")
end


-- ===========================================================================
-- Tablica bossow
-- ===========================================================================
-- Trzeci motyw (16.09.2026, "Bossowie"): zelazo i krew. Tablica zawieszona
-- na lancuchach miedzy dwiema belkami; ogniwa lancucha zmieniaja sie co
-- wiersz ( () i )( ), tytul w kolcach zamiast w kolczudze, miecz jak w zwoju.
-- Tresc ma te sama szerokosc, co w zwoju (WNETRZE), wiec kolumny licza sie
-- tak samo - to ta sama "rodzina" funkcji tresci.
--
--     ._____________________________________________________________________________________.
--     |_____________________________________________________________________________________|
--       ()          /\/\/\/\/\/\   B O S S O W I E   /\/\/\/\/\/\                     ()
--       )(  o==[]::::::::::::::::::::::::::::::::::::::::::::::::::::::::>  14 bossow        )(
--       ()                                                                                 ()
--       )(  Wielki potezny minotaur       Aer_morkir-Carm_morkir / Ruiny    2x  16.09       )(
--       ()                                     -=x=-                                       ()
--     ._____________________________________________________________________________________.
--     |_____________________________________________________________________________________|
--
-- Uklad kolumn (S = 92): belki od kol. 4 do 90; ogniwa w kol. 6-7 i 89-90,
-- czyli pod koncami belek. Wiersz: 5 spacji + ogniwo + spacja + srodek(79)
-- + spacja + ogniwo = 90 znakow.

w.KB = {
  belka     = "dim_grey",        -- belki u gory i u dolu
  lancuch   = "slate_grey",      -- ogniwa po bokach
  tytul     = "indian_red",      -- tytul
  kolczuga  = "firebrick",       -- kolce /\/\ wokol tytulu
  ozdoba    = "firebrick",       -- rekojesc miecza, ozdobniki, prefiks "(boss)"
  stal      = "light_slate_grey",-- ostrze miecza
  podpis    = "rosy_brown",      -- podpis po prawej w naglowku
  atrament  = "maroon",          -- kropkowane przegrody
  etykieta  = "rosy_brown",      -- "domena", "zabity", "bije"
  wartosc   = "misty_rose",      -- to, co po etykiecie; nazwy z gry
  drugoplan = "grey",            -- liczniki, objasnienia
  akcent    = "light_coral",     -- naglowki sekcji
  komenda   = "khaki",           -- "wpisz: bossowie ..."
  dobrze    = "spring_green",    -- rzeczy warte uwagi
  zle       = "firebrick",       -- bledy
  uwaga     = "dark_orange",     -- niepewne wpisy slownika
  ozdobnikLewy  = "=={  ",       -- ozdobnik:  =={  tekst  }==
  ozdobnikPrawy = "  }==",
}

-- "<indian_red>" z nazwy w palecie tablicy.
function w.kb(nazwa)
  return "<" .. (w.KB[nazwa] or nazwa) .. ">"
end

local tablica = {}
w.tablica = tablica

local function belka(t)   return "<" .. w.KB.belka .. ">" .. t .. "<reset>" end
local function lancuch(t) return "<" .. w.KB.lancuch .. ">" .. t .. "<reset>" end

-- Numer wiersza w biezacej tablicy - od niego zalezy ksztalt ogniwa.
local wierszTablicy = 0

local function ogniwo(k)
  return (k % 2 == 1) and "()" or ")("
end

-- Linia w tablicy: miedzy ogniwami lancucha.
function tablica.linia(tresc, dlugoscWidoczna)
  wierszTablicy = wierszTablicy + 1
  local o = lancuch(ogniwo(wierszTablicy))
  cecho("\n" .. "     " .. o .. " " .. srodek(tresc, dlugoscWidoczna) .. " " .. o)
end

for nazwa, f in pairs(rodzina(tablica.linia, w.KB)) do tablica[nazwa] = f end

-- Dwie belki: krawedz i jej cien.
local function rysujBelki()
  local S = w.SZEROKOSC
  cecho("\n" .. belka("   ." .. powtorz("_", S - 7) .. "."))
  cecho("\n" .. belka("   |" .. powtorz("_", S - 7) .. "|"))
end

-- Gorna czesc tablicy: belki, tytul w kolcach, miecz z podpisem.
function tablica.naglowek(tytul, podpis)
  tytul = w.rozstrzel(tostring(tytul or ""))
  wierszTablicy = 0
  rysujBelki()
  tablica.linia(trescTytulu(w.KB, tytul, "/\\"))
  tablica.linia(trescMiecza(w.KB, podpis))
end

-- Dolna czesc tablicy: zamkniecie i belki.
function tablica.stopka()
  -- Bez "<" w tresci: cecho bierze "<" za poczatek znacznika koloru i zjada
  -- je razem z "<reset>" (na ekranie zostawalo ">-x-").
  tablica.srodkiem("-=x=-", 5, w.KB.ozdoba)
  rysujBelki()
  cecho("\n")
end

end
