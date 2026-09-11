-- ---------------------------------------------------------------------------
-- modules/wiedza/widok.lua - rysowanie w ASCII (wl.widok).
--
-- Wspolne klocki do budowania ramek, paskow i tabel w oknie gry. Wydzielone,
-- bo korzystac z nich beda takze bestiariusz i logger lootu - a nie chce,
-- zeby kazdy z nich rysowal ramki po swojemu.
--
-- DWIE ZASADY, ktore trzeba tu trzymac:
--
--   1. SZEROKOSC LICZ PRZEZ w.dlugosc(), NIGDY przez #. Teksty z gry sa
--      w ASCII, ale ramki, paski i wielokropek to po trzy bajty UTF-8 -
--      liczone przez # rozjezdzaja ramke o dwa znaki na kazdy taki symbol.
--
--   2. ZADNEGO <nawiasu ostrego> w tresci. cecho traktuje "<cos>" jako
--      znacznik koloru i wycina go razem z tekstem. Kolory wstawiam tylko
--      sam, w miejscach, nad ktorymi panuje.
-- ---------------------------------------------------------------------------

return function(wl)

local w = {}
wl.widok = w

w.SZEROKOSC = 92

-- ===========================================================================
-- Znaki
-- ===========================================================================

local Z = {
  poziom = "\226\148\128",   -- ─
  pion   = "\226\148\130",   -- │
  lg     = "\226\149\173",   -- ╭
  pg     = "\226\149\174",   -- ╮
  ld     = "\226\149\176",   -- ╰
  pd     = "\226\149\175",   -- ╯
  lewy   = "\226\148\156",   -- ├
  prawy  = "\226\148\164",   -- ┤
  pelny  = "\226\150\136",   -- █
  pusty  = "\226\150\145",   -- ░
  romb   = "\226\151\134",   -- ◆
  strzal = "\226\150\184",   -- ▸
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
-- Tresc z gry jest w ASCII, ale moje wlasne ozdoby (◆, …, ramki) to po 3 bajty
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
         .. "<grey>" .. powtorz(Z.pusty, dlugosc - pelnych) .. "<reset>"
end

-- ===========================================================================
-- Ramka
-- ===========================================================================

-- Gorna belka z tytulem po lewej i podpisem po prawej:
--   ╭─ ZBROJOWNIA · bronie ──────────────────────────────── 5 pozycji ─╮
function w.naglowek(tytul, podpis)
  tytul = tostring(tytul or "")
  podpis = tostring(podpis or "")
  local uzyte = 2 + 1 + w.dlugosc(tytul) + 1
                + (podpis ~= "" and (w.dlugosc(podpis) + 2) or 0) + 2
  local wypelnienie = w.SZEROKOSC - uzyte
  cecho("\n<ansi_blue>" .. Z.lg .. Z.poziom .. "<reset> <yellow>" .. tytul .. "<reset> "
        .. "<ansi_blue>" .. powtorz(Z.poziom, math.max(wypelnienie, 0)) .. "<reset>"
        .. (podpis ~= "" and (" <grey>" .. podpis .. "<reset> ") or "")
        .. "<ansi_blue>" .. Z.poziom .. Z.pg .. "<reset>")
end

function w.przegroda()
  cecho("\n<ansi_blue>" .. Z.lewy .. powtorz(Z.poziom, w.SZEROKOSC - 2) .. Z.prawy .. "<reset>")
end

function w.stopka()
  cecho("\n<ansi_blue>" .. Z.ld .. powtorz(Z.poziom, w.SZEROKOSC - 2) .. Z.pd .. "<reset>\n")
end

-- Linia w ramce. 'tresc' moze zawierac znaczniki koloru, wiec dlugosc
-- widoczna trzeba podac osobno - inaczej wyrownanie by sie rozjechalo.
function w.linia(tresc, dlugoscWidoczna)
  local wolne = w.SZEROKOSC - 4 - (dlugoscWidoczna or w.dlugosc(tresc))
  cecho("\n<ansi_blue>" .. Z.pion .. "<reset> " .. tresc
        .. powtorz(" ", math.max(wolne, 0)) .. " <ansi_blue>" .. Z.pion .. "<reset>")
end

function w.pusta()
  w.linia("", 0)
end

-- Wiersz "etykieta: wartosc" wewnatrz ramki.
function w.wiersz(etykieta, wartosc, kolor)
  etykieta = w.pole(etykieta, 16)
  local tekst = tostring(wartosc or "")
  w.linia("<grey>" .. etykieta .. "<reset>" .. (kolor and ("<" .. kolor .. ">") or "")
          .. tekst .. "<reset>", 16 + w.dlugosc(tekst))
end

-- Wiersz statystyki: nazwa, slowo gry, liczba i pasek.
function w.wierszOceny(nazwa, opis, wartosc, maks)
  local liczba = w.pole(string.format("%d/%d", wartosc or 0, maks or 14), 6)
  local nazwaP, opisP = w.pole(nazwa, 20), w.pole(opis, 28)
  -- Dlugosc widoczna licze ze skladnikow, bo w tresci sa znaczniki koloru
  -- i pasek z wielobajtowych kwadratow - # dalby tu bzdure.
  local widoczne = 20 + 28 + 6 + 2 + 14
  w.linia("<grey>" .. nazwaP .. "<reset>"
          .. "<white>" .. opisP .. "<reset>"
          .. "<" .. w.kolorOceny(wartosc, maks) .. ">" .. liczba .. "<reset>  "
          .. w.pasek(wartosc, maks, 14), widoczne)
end

-- Akapit zawiniety na szerokosc ramki, lamany po slowach.
function w.akapit(tekst, wciecie)
  wciecie = wciecie or 2
  local szerokosc = w.SZEROKOSC - 4 - wciecie
  local biezaca = ""
  for slowo in tostring(tekst or ""):gmatch("%S+") do
    if biezaca == "" then
      biezaca = slowo
    elseif w.dlugosc(biezaca) + 1 + w.dlugosc(slowo) <= szerokosc then
      biezaca = biezaca .. " " .. slowo
    else
      w.linia("<grey>" .. string.rep(" ", wciecie) .. biezaca .. "<reset>",
              wciecie + w.dlugosc(biezaca))
      biezaca = slowo
    end
  end
  if biezaca ~= "" then
    w.linia("<grey>" .. string.rep(" ", wciecie) .. biezaca .. "<reset>",
            wciecie + w.dlugosc(biezaca))
  end
end

end
