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

function w.pusta()
  w.linia("", 0)
end

-- Wysrodkowana tresc w linii.
function w.srodkiem(tresc, dlugoscWidoczna, kolor)
  local dl = dlugoscWidoczna or w.dlugosc(tresc)
  local lewy = math.max(math.floor((w.WNETRZE - dl) / 2), 0)
  if kolor then tresc = "<" .. kolor .. ">" .. tresc .. "<reset>" end
  w.linia(powtorz(" ", lewy) .. tresc, lewy + dl)
end

-- Kropkowana przegroda - jak linia zblaklego atramentu na pergaminie.
function w.przegroda()
  local kropki = powtorz(". ", math.floor((w.WNETRZE - 4) / 2))
  w.srodkiem(kropki, w.dlugosc(kropki), w.K.atrament)
end

-- Gorna czesc zwoju: rolki, wiersz tytulu w kolczudze, miecz z podpisem.
--
--     .--.______________________________________________.--.
--    (    \                                            /    )
--     `--'|     ><><><><   Z B R O J O W N I A   ><><><><    |`--'
--         | o==[]:::::::::::::::::::::::::::::>  6 przedmiotow |
function w.naglowek(tytul, podpis)
  tytul = w.rozstrzel(tostring(tytul or ""))
  podpis = tostring(podpis or "")
  local S = w.SZEROKOSC

  cecho("\n" .. rolka("   .--.") .. rama(powtorz("_", S - 11)) .. rolka(".--."))
  cecho("\n" .. rolka("  (    \\") .. powtorz(" ", S - 14) .. rolka("/    )"))

  -- Tytul: skrocony, gdy dluzszy niz wnetrze; kolczuga po bokach tylko wtedy,
  -- gdy zostaje na nia miejsce (co najmniej 2 ogniwa z kazdej strony).
  tytul = w.skroc(tytul, w.WNETRZE)
  local dlT = w.dlugosc(tytul)
  local naOgniwa = w.WNETRZE - dlT - 6           -- 3 spacje odstepu z kazdej strony
  local ogniw = math.min(math.floor(naOgniwa / 2 / #Z.ogniwo), 6)
  local ornament = ""
  if ogniw >= 2 then ornament = powtorz(Z.ogniwo, ogniw) end
  local dlO = w.dlugosc(ornament)
  local tresc, dl
  if ornament ~= "" then
    tresc = "<" .. w.K.kolczuga .. ">" .. ornament .. "<reset>   <" .. w.K.tytul .. ">" .. tytul
            .. "<reset>   <" .. w.K.kolczuga .. ">" .. ornament .. "<reset>"
    dl = dlO + 3 + dlT + 3 + dlO
  else
    tresc = "<" .. w.K.tytul .. ">" .. tytul .. "<reset>"
    dl = dlT
  end
  local lewy = math.max(math.floor((w.WNETRZE - dl) / 2), 0)
  cecho("\n" .. rolka("   `--'") .. rama(Z.pion)
        .. srodek(powtorz(" ", lewy) .. tresc, lewy + dl) .. rama(Z.pion) .. rolka("`--'"))

  -- Miecz: rekojesc zlota, ostrze stalowe, sztych wskazuje podpis (jesli jest).
  local dlP = w.dlugosc(podpis)
  local naOstrze = w.WNETRZE - #Z.rekojesc - #Z.sztych - (podpis ~= "" and (dlP + 2) or 0)
  if podpis ~= "" and naOstrze < 8 then
    podpis = w.skroc(podpis, math.max(w.WNETRZE - #Z.rekojesc - #Z.sztych - 2 - 8, 1))
    dlP = w.dlugosc(podpis)
    naOstrze = w.WNETRZE - #Z.rekojesc - #Z.sztych - dlP - 2
  end
  local miecz = "<" .. w.K.ozdoba .. ">" .. Z.rekojesc .. "<reset><" .. w.K.stal .. ">"
                .. powtorz(Z.klinga, naOstrze) .. Z.sztych .. "<reset>"
  if podpis ~= "" then
    miecz = miecz .. "  <" .. w.K.podpis .. ">" .. podpis .. "<reset>"
  end
  w.linia(miecz, w.WNETRZE)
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

-- Ozdobnik wysrodkowany w linii, jak klinga:   --==<  suma 10  >==--
function w.ozdobnik(tekst, kolor)
  tekst = tostring(tekst or "")
  local lewa, prawa = "--==<  ", "  >==--"
  local tresc = "<" .. w.K.ozdoba .. ">" .. lewa .. "<reset><" .. (kolor or w.K.tytul) .. ">" .. tekst
                .. "<reset><" .. w.K.ozdoba .. ">" .. prawa .. "<reset>"
  w.srodkiem(tresc, #lewa + w.dlugosc(tekst) + #prawa)
end

-- Wiersz "etykieta: wartosc" wewnatrz ramki.
function w.wiersz(etykieta, wartosc, kolor)
  etykieta = w.pole(etykieta, 16)
  local tekst = tostring(wartosc or "")
  w.linia("<" .. w.K.etykieta .. ">" .. etykieta .. "<reset>"
          .. "<" .. (kolor or w.K.wartosc) .. ">" .. tekst .. "<reset>",
          16 + w.dlugosc(tekst))
end

-- Wiersz statystyki: nazwa, slowo gry, liczba i pasek.
function w.wierszOceny(nazwa, opis, wartosc, maks)
  local liczba = w.pole(string.format("%d/%d", wartosc or 0, maks or 14), 6)
  local nazwaP, opisP = w.pole(nazwa, 20), w.pole(opis, 28)
  -- Dlugosc widoczna licze ze skladnikow, bo w tresci sa znaczniki koloru
  -- i pasek z wielobajtowych kwadratow - # dalby tu bzdure.
  local widoczne = 20 + 28 + 6 + 2 + 14
  w.linia("<" .. w.K.etykieta .. ">" .. nazwaP .. "<reset>"
          .. "<" .. w.K.wartosc .. ">" .. opisP .. "<reset>"
          .. "<" .. w.kolorOceny(wartosc, maks) .. ">" .. liczba .. "<reset>  "
          .. w.pasek(wartosc, maks, 14), widoczne)
end

-- Akapit zawiniety na szerokosc ramki, lamany po slowach.
function w.akapit(tekst, wciecie, kolor)
  wciecie = wciecie or 2
  kolor = kolor or w.K.drugoplan
  local szerokosc = w.WNETRZE - wciecie
  local biezaca = ""
  local function wypisz(s)
    w.linia("<" .. kolor .. ">" .. string.rep(" ", wciecie) .. s .. "<reset>",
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

end
