-- ---------------------------------------------------------------------------
-- modules/wiedza/widok.lua - rysowanie w ASCII (wl.widok).
--
-- Wspolne klocki do budowania ramek, paskow i tabel w oknie gry. Wydzielone,
-- bo korzystaja z nich zbrojownia, pomoc, alarmy, magia, najemnik i walka -
-- a nie chce, zeby kazdy z nich rysowal ramki po swojemu. Zmiana wygladu
-- w tym pliku przemalowuje wszystko naraz.
--
-- WYGLAD: ZWOJ (od 15.09.2026, decyzja uzytkownika - "old scroll, hard
-- fantasy"). Ramka to pergamin z zawinietymi koncami:
--
--     ____________________________________________________________________
--    (__)                                                                (__)
--      |  ~  Z B R O J O W N I A  ~                   czarna ciezka szabla |
--      |  . . . . . . . . . . . . . . . . . . . . . . . . . . . . . . . .  |
--      |                                                                   |
--      |  Wywazenie          przyzwoicie wywazony      6/14   ██████░░░░░░ |
--      |                             ~  suma 10  ~                         |
--    (__)________________________________________________________________(__)
--
-- Rolki i krawedzie sa w czystym ASCII ( _ | ), wiec wyrenderuja sie
-- w kazdej czcionce. Wielobajtowe sa tylko paski (█░) i romb - te juz
-- dzialaly w poprzedniej ramce. Kolory: pergamin (tan), zblakly atrament
-- na przegrodach (sienna), zloto na tytulach, kosc na wartosciach. Nazwy
-- kolorow sprawdzone w color_table Mudleta 4.19.1 (GUIUtils.lua); UWAGA:
-- "dark_red" tam NIE istnieje - krwista czerwien to "firebrick".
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
-- Szerokosc TRESCI w linii ramki: "  | " (4) + margines (2) + tresc
-- + margines (2) + " |" (2), a prawa krawedz stoi 2 znaki przed koncem rolki.
-- Kto uklada kolumny, liczy od tej liczby, nie od SZEROKOSC.
w.MARGINES = 2
w.WNETRZE = w.SZEROKOSC - 8 - 2 * w.MARGINES

-- ===========================================================================
-- Paleta
-- ===========================================================================
-- Jedno miejsce na kolory motywu. Moduly biora stad, nie wpisuja nazw kolorow
-- na sztywno - dzieki temu zmiana klimatu to zmiana tej tabeli.
-- Kolory OCENY (czerwien -> zielen w kolorOceny) sa poza paleta: to znaczenie,
-- nie ozdoba.

w.K = {
  rama      = "tan",             -- rolki, krawedzie, boki zwoju
  atrament  = "sienna",          -- kropkowane przegrody, zblakly atrament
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

local function krawedzGorna()
  cecho("\n" .. rama("  " .. powtorz("_", w.SZEROKOSC - 4)))
end

local function rolka(wypelnienie)
  cecho("\n" .. rama("(__)" .. powtorz(wypelnienie, w.SZEROKOSC - 8) .. "(__)"))
end

-- Linia w ramce. 'tresc' moze zawierac znaczniki koloru, wiec dlugosc
-- widoczna trzeba podac osobno - inaczej wyrownanie by sie rozjechalo.
function w.linia(tresc, dlugoscWidoczna)
  local wolne = w.WNETRZE - (dlugoscWidoczna or w.dlugosc(tresc))
  local m = powtorz(" ", w.MARGINES)
  cecho("\n" .. rama("  " .. Z.pion) .. " " .. m .. tresc
        .. powtorz(" ", math.max(wolne, 0)) .. m .. " " .. rama(Z.pion))
end

function w.pusta()
  w.linia("", 0)
end

-- Kropkowana przegroda - jak linia zblaklego atramentu na pergaminie.
function w.przegroda()
  local ile = math.floor(w.WNETRZE / 2)
  local kropki = powtorz(". ", ile)
  w.linia("<" .. w.K.atrament .. ">" .. kropki .. "<reset>", w.dlugosc(kropki))
end

-- Gorna czesc zwoju: krawedz, rolka, wiersz tytulu, kropkowana przegroda.
--   ~  Z B R O J O W N I A  ~                          czarna ciezka szabla
function w.naglowek(tytul, podpis)
  tytul = w.rozstrzel(tostring(tytul or ""))
  podpis = tostring(podpis or "")
  krawedzGorna()
  rolka(" ")
  local lewa = Z.tylda .. "  " .. tytul .. "  " .. Z.tylda
  local dlLewa = w.dlugosc(lewa)
  local dlPodpis = w.dlugosc(podpis)
  -- podpis, ktory sie nie miesci, jest skracany, a nie wypychany za ramke
  local miejsce = w.WNETRZE - dlLewa - 2
  if podpis ~= "" and dlPodpis > miejsce then
    podpis = w.skroc(podpis, math.max(miejsce, 1))
    dlPodpis = w.dlugosc(podpis)
  end
  local odstep = math.max(w.WNETRZE - dlLewa - dlPodpis, 0)
  w.linia("<" .. w.K.ozdoba .. ">" .. Z.tylda .. "  <reset><" .. w.K.tytul .. ">" .. tytul
          .. "<reset><" .. w.K.ozdoba .. ">  " .. Z.tylda .. "<reset>"
          .. powtorz(" ", odstep)
          .. (podpis ~= "" and ("<" .. w.K.podpis .. ">" .. podpis .. "<reset>") or ""),
          dlLewa + odstep + dlPodpis)
  w.przegroda()
end

function w.stopka()
  rolka("_")
  cecho("\n")
end

-- Ozdobnik wysrodkowany w linii:   ~  suma 10  ~
function w.ozdobnik(tekst, kolor)
  tekst = tostring(tekst or "")
  local srodek = Z.tylda .. "  " .. tekst .. "  " .. Z.tylda
  local dl = w.dlugosc(srodek)
  local lewy = math.max(math.floor((w.WNETRZE - dl) / 2), 0)
  w.linia(powtorz(" ", lewy) .. "<" .. (kolor or w.K.ozdoba) .. ">" .. srodek .. "<reset>",
          lewy + dl)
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
