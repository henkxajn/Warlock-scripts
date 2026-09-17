-- ---------------------------------------------------------------------------
-- modules/wiedza/zbrojownia_ui.lua - przechwytywanie "ocen" + komenda "zb".
--
-- Dwie rzeczy:
--   1. nasluch - kazdy blok "ocen" leci do bazy (wl.zbrojownia). Dzieje sie to
--      w tle: katalog napelnia sie sam, kiedy grasz. Nowy przedmiot melduje
--      sie jedna linia, powtorny - cisza.
--   2. komenda "zb" - wyszukiwarka po tej bazie, rysowana w ramkach (wl.widok).
--
--      zb                  co jest w bazie
--      zb szabla           szuka po nazwie i po rzeczowniku, z odmiana
--      zb bronie           wszystkie bronie wg Sumy (najlepsze na gorze)
--      zb zbroje           wszystkie zbroje wg poziomu ochrony
--      zb bizuteria        pierscionki, obraczki, amulety
--      zb ? [slowo]        pelna karta przedmiotu
--      zb usun [slowo]     wyjmuje pojedyncze wpisy (z potwierdzeniem)
--      zb wyczysc          kasuje cala baze (z potwierdzeniem)
--
-- ZIOLA TU NIE WCHODZA. Maja wlasny zielnik; rozpoznaje je wl.ocen (r.ziolo)
-- po linii "(Nie )Wiesz jak rozpoznac, ... to ziolo.", a zbrojownia ma na to
-- druga bramke w zapiszPrzedmiot. Blok ziola jest PRZEKAZYWANY do
-- wl.zielnik.zOceny (modules/zielnik.lua) - jeden nasluch "ocen", dwa katalogi.
--      wl ocen             wlacza/wylacza podglad rozbioru
--      wl ocen surowe      wypisuje surowe zlapane linie (do zglaszania bledow)
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.zbrojownia and wl.ocen and wl.blok and wl.widok and wl.lup,
       "zbrojownia_ui wymaga wl.zbrojownia, wl.ocen, wl.blok, wl.widok i wl.lup")

local zb = wl.zbrojownia
local W = wl.widok
local podglad = { wlaczony = false, surowe = false, licznik = 0 }
wl.ocenPodglad = podglad

-- KONIEC BLOKU: PROMPT.
--
-- Po kazdej odpowiedzi gra wysyla znak zachety w osobnej linii. Widac to
-- w zrzucie "wl ocen surowe" - ostatnia linia bloku "ocen" to zawsze samotne
-- ">". To jest pewny terminator i nie trzeba przy nim niczego zgadywac.
--
-- (Paczka warlock_scripts kasuje te linie z EKRANU triggerem "usun_prompt",
-- ale deleteLine nie zabiera jej triggerom - nasz podajnik ja widzi.)
local function koniecNaPrompcie(linia)
  return wl.txt.trim(linia) == ">"
end

-- Cisza zostaje jako WYJSCIE AWARYJNE, na wypadek gdyby promptu zabraklo.
-- Dlatego moze byc teraz dluga: wczesniej 800 ms bylo jedynym koncem i za
-- kazdym razem, gdy serwer przysylal trzecia sekcje "ocen" z opoznieniem,
-- blok zamykal sie za wczesnie i bron ladowala w bazie jako "inne".
local CISZA_MS = 3000

-- Od ilu milisekund rozbior "ocen" uznajemy za wolny i mowimy o tym glosno.
-- 150 ms to gorna granica tego, czego czlowiek jeszcze nie odczuwa jako
-- zacinanie; ponizej nie ma sensu zawracac uzytkownikowi glowy.
local PROG_WOLNO_MS = 150

-- Zegar scienny w milisekundach. os.clock() w Lua 5.1 na Windows mierzy czas
-- PROCESORA, nie uplyw czasu - a zacinanie to wlasnie czas scienny (czekanie
-- na dysk przy zapisie do bazy liczy sie do niego, a do czasu procesora nie).
-- Mudlet daje getEpoch(); poza gra go nie ma, wiec wtedy zwracamy 0 i pomiar
-- po prostu nie zglasza niczego, zamiast klamac.
local function zegar()
  local f = rawget(_G, "getEpoch")
  if type(f) ~= "function" then return 0 end
  local ok, t = pcall(f)
  return (ok and type(t) == "number") and (t * 1000) or 0
end

local ZNANE_STATY = { "Wywazenie", "Skutecznosc", "Parowanie", "Obrazenia krytyczne", "Szybkosc" }

-- "prawej" -> "w prawej rece", ale "oburacz" -> "oburacz": od 14.09.2026
-- wl.ocen zwraca w polu reka takze "oburacz" (miecze dwureczne; 7 z 9 blokow
-- moba z bronia w logu), a doklejenie "w ... rece" dawalo "w oburacz rece".
local function chwyt(reka)
  reka = tostring(reka or "")
  if reka == "oburacz" then return "oburacz" end
  return "w " .. reka .. " rece"
end

local function cena(miedz)
  miedz = tonumber(miedz) or 0
  if miedz == 0 then return "-" end
  return wl.ocen.miedzNaTekst(miedz)
end

-- ===========================================================================
-- Lista
-- ===========================================================================
-- Jedna linia na przedmiot: ocena liczbowa, pasek, nazwa, wartosc.
-- Pasek jest tu najwazniejszy - po nim widac od razu, co jest warte uwagi,
-- bez czytania liczb.

-- Szerokosc tresci w linii zwoju daje W.WNETRZE (nie SZEROKOSC - ta liczy rolki).
local NAZWA_W_LISCIE = W.WNETRZE - 3 - 3 - 16 - 13

local function ocenaPozycji(wiersz)
  if wiersz.rodzaj == "bron" then
    -- Suma to wywazenie + skutecznosc, czyli maksimum 28.
    return tonumber(wiersz.suma) or 0, 28
  elseif wiersz.rodzaj == "zbroja" then
    return tonumber(wiersz.ochronaWartosc) or 0, 14
  end
  return 0, 14
end

local function pozycjaListy(wiersz)
  local wartosc, maks = ocenaPozycji(wiersz)
  local nazwa = W.pole(wiersz.nazwa, NAZWA_W_LISCIE)
  local wart = string.format("%13s", cena(wiersz.wartosc))
  local kolorNazwy = (tonumber(wiersz.splugawiony) == 1) and W.k("uwaga") or W.k("wartosc")

  -- Bizuteria i "pozostale" nie maja oceny jakosci - gra jej dla nich nie
  -- podaje. Pusty pasek wygladalby jak "najgorsze z mozliwych", wiec w tym
  -- miejscu pokazujemy zamiast niego skrot efektow.
  local lewa, dlLewej
  if wartosc > 0 then
    lewa = "<" .. W.kolorOceny(wartosc, maks) .. ">" .. string.format("%3d", wartosc)
           .. "<reset> " .. W.pasek(wartosc, maks, 14)
    dlLewej = 3 + 1 + 14
  else
    local efekty = tostring(wiersz.efekty or ""):gsub("^%u+:%s*", ""):gsub("%s*|%s*", "  ")
    lewa = W.k("drugoplan") .. W.pole(efekty ~= "" and efekty or "-", 18) .. "<reset>"
    dlLewej = 18
  end

  W.linia(lewa .. "  " .. kolorNazwy .. nazwa .. "<reset>" .. W.k("drugoplan") .. wart .. "<reset>",
          dlLewej + 2 + NAZWA_W_LISCIE + 13)
end

local NAGLOWKI = {
  bron = "BRONIE",
  zbroja = "ZBROJE I TARCZE",
  bizuteria = "BIZUTERIA",
  inne = "POZOSTALE",
}

local function wypiszListe(lista, tytul)
  local grupy, kolejnosc = {}, {}
  for _, x in ipairs(lista) do
    if not grupy[x.rodzaj] then grupy[x.rodzaj] = {}; kolejnosc[#kolejnosc + 1] = x.rodzaj end
    table.insert(grupy[x.rodzaj], x)
  end

  W.naglowek(tytul, #lista .. (#lista == 1 and " pozycja" or " pozycji"))
  for i, rodzaj in ipairs(kolejnosc) do
    if i > 1 then W.przegroda() end
    W.linia(W.k("akcent") .. W.rozstrzel(NAGLOWKI[rodzaj] or rodzaj:upper()) .. "<reset>",
            W.dlugosc(W.rozstrzel(NAGLOWKI[rodzaj] or rodzaj:upper())))
    for _, x in ipairs(grupy[rodzaj]) do pozycjaListy(x) end
  end
  W.stopka()
end

-- ===========================================================================
-- Karta przedmiotu
-- ===========================================================================

local function kartaPrzedmiotu(x)
  local znaczniki = {}
  if tonumber(x.splugawiony) == 1 then znaczniki[#znaczniki + 1] = "splugawiony" end
  if tonumber(x.unikalny) == 1 then znaczniki[#znaczniki + 1] = "UNIKAT" end

  W.naglowek(W.skroc(x.nazwa, 64), x.rodzaj)
  W.pusta()

  if #znaczniki > 0 then
    W.wiersz("cechy", table.concat(znaczniki, "   "),
             tonumber(x.splugawiony) == 1 and W.K.uwaga or W.K.tytul)
    W.przegroda()
  end

  -- --- statystyki broni ---------------------------------------------------
  if (tonumber(x.suma) or 0) > 0 then
    local kolumny = {
      Wywazenie = { x.wywazenie, 14 },
      Skutecznosc = { x.skutecznosc, 14 },
      Parowanie = { x.parowanie, 14 },
      ["Obrazenia krytyczne"] = { x.krytyczne, 14 },
      Szybkosc = { x.szybkosc, 7 },
    }
    -- Slowne opisy siedza sklejone w jednym polu ("Wywazenie przyzwoicie
    -- wywazony | Skutecznosc malo skuteczny | ..."). Rozbieramy je po ZNANYCH
    -- nazwach, a nie zgadujac, gdzie konczy sie nazwa - inaczej "Obrazenia
    -- krytyczne kiepsko" rozpada sie na "Obrazenia" i "krytyczne kiepsko".
    local opisy = {}
    for kawalek in tostring(x.statyOpis or ""):gmatch("[^|]+") do
      kawalek = wl.txt.trim(kawalek)
      for _, nazwa in ipairs(ZNANE_STATY) do
        if kawalek:sub(1, #nazwa) == nazwa then
          opisy[nazwa] = wl.txt.trim(kawalek:sub(#nazwa + 1))
          break
        end
      end
    end
    for _, nazwa in ipairs(ZNANE_STATY) do
      local k = kolumny[nazwa]
      if k and (tonumber(k[1]) or 0) > 0 then
        W.wierszOceny(nazwa, opisy[nazwa] or "", tonumber(k[1]), k[2])
      end
    end
    W.ozdobnik("suma " .. x.suma, W.K.tytul)
    -- Typ broni wg gry ("ten miecz") i jego miejsce w tabeli wiki - bo
    -- "szybki mlot" jest wolniejszy od "wolnego sztyletu": szybkosc jest
    -- wzgledna dla typu. Do tego uczciwe "ocena niepewna", gdy to nie Twoj
    -- typ (wiki: 2/3 oceny to bieglosc w danej broni).
    local legendy = rawget(wl, "legendy")
    local typ = legendy and legendy.typBroni(x.typBroni, x.nazwa)
    if typ then
      W.wiersz("typ", typ.dane.nazwa .. (typ.pewne and "" or "  (domysl z nazwy)")
               .. (legendy.MOJE_TYPY[typ.id] and "" or "   - nie Twoj typ: ocena niepewna"),
               legendy.MOJE_TYPY[typ.id] and nil or W.K.uwaga)
      W.wiersz("", legendy.typSkrot(typ), W.K.drugoplan)
    end
    W.przegroda()
  end

  -- --- zbroja -------------------------------------------------------------
  if (x.typZbroi or "") ~= "" then
    W.wiersz("rodzaj", x.typZbroi .. "  ->  " .. (x.zakladaNa or "?"))
    if (tonumber(x.ochronaWartosc) or 0) > 0 then
      W.wierszOceny("chroni", x.ochrona, tonumber(x.ochronaWartosc), 14)
    elseif (x.ochrona or "") ~= "" then
      W.wiersz("chroni", x.ochrona)
    end
    if (tonumber(x.parowanieZbroiWartosc) or 0) > 0 then
      W.wierszOceny("parowanie", x.parowanieZbroi, tonumber(x.parowanieZbroiWartosc), 14)
    end
    W.przegroda()
  end

  if (x.sloty or "") ~= "" then
    W.wiersz("zaklada sie na", W.skroc(x.sloty, 60))
    W.przegroda()
  end

  -- --- wspolne ------------------------------------------------------------
  if (tonumber(x.stanWartosc) or 0) > 0 then
    W.wierszOceny("stan", x.stanOpis ~= "" and x.stanOpis or (x.stan or ""),
                  tonumber(x.stanWartosc), tonumber(x.stanMax) or 10)
  elseif (x.dopasowanie or "") ~= "" then
    W.wiersz("dopasowanie", x.dopasowanie)
  end
  if (x.okresZakres or "") ~= "" then
    W.wierszOceny("wytrzyma jeszcze", x.okresZakres, tonumber(x.okresWartosc) or 0, 8)
  end
  if (tonumber(x.waga) or 0) > 0 then
    W.wiersz("waga", string.format("%d g   /   %d ml", x.waga, x.objetosc or 0))
  end
  W.wiersz("wartosc", cena(x.wartosc), W.K.tytul)
  if (x.reka or "") ~= "" then W.wiersz("chwyt", chwyt(x.reka)) end
  if (x.poswiata or "") ~= "" then
    -- kolor poswiaty -> zywiol (wiki): blekitna = powietrze, czarna = smierc,
    -- szara/teczowa = magia nie-zywiolowa
    local legendy = rawget(wl, "legendy")
    local p = legendy and legendy.poswiata(x.poswiata)
    W.wiersz("poswiata", x.poswiata .. (p and p.zywiol and ("   = " .. p.zywiol
             .. (p.mocWartosc and (", moc " .. p.mocWartosc .. "/" .. legendy.MOC_MAX) or "")) or ""), "green_yellow")
  end

  -- --- runy nazwy i legenda (wiedza z wiki, wl.legendy) --------------------
  local legendy = rawget(wl, "legendy")
  if legendy then
    local runy = legendy.runy(x.nazwa, x.opis, x.rodzaj)
    if #runy > 0 then
      W.przegroda()
      W.linia(W.k("akcent") .. "RUNY NAZWY" .. "<reset>" .. W.k("drugoplan") .. "   (przymiotnik -> cecha wg wiki)<reset>", 10 + 32)
      for _, r in ipairs(runy) do
        local kolor = (r.znak == "+") and W.K.dobrze or ((r.znak == "-") and W.K.zle or W.K.wartosc)
        local opis = r.cecha ~= "" and r.cecha or "wiki nie podaje efektu"
        if r.ukryta then opis = opis .. "   UKRYTA - tylko w opisie, nie w nazwie"
        elseif not r.potwierdzone then opis = opis .. "   (nie potwierdzona opisem)" end
        W.wiersz(r.slowo, W.skroc(opis, 58), kolor)
      end
      if legendy.ileMagicznych(runy) >= 2 then W.wiersz("", legendy.UWAGA_DWIE_MAGIE, W.K.drugoplan) end
    end
    local u = legendy.unikat(x.nazwa)
    if u then
      W.przegroda()
      W.linia(W.k("tytul") .. "* LEGENDA" .. "<reset>" .. W.k("drugoplan") .. "   (spis unikatow z wiki)<reset>", 9 + 27)
      if u.unikat == true then W.wiersz("unikat", "prawdziwy unikat wg wiki", W.K.tytul) end
      if u.typ then W.wiersz("typ wg wiki", u.typ) end
      if u.miejsce then W.wiersz("skad", W.skroc(u.miejsce, 58)) end
      if u.info then W.akapit(u.info, 2, W.K.wartosc) end
      if u.katalog and u.zrodlo then W.akapit("wiki: '" .. u.nazwa .. "'; " .. u.zrodlo, 2) end
    end
  end

  -- --- efekty -------------------------------------------------------------
  local efekty = tostring(x.efekty or "")
  if efekty ~= "" then
    W.przegroda()
    local rodzaj, lista = efekty:match("^(%u+):%s*(.+)$")
    W.linia(W.k("akcent") .. "EFEKTY " .. (rodzaj or "") .. "<reset>", 7 + #(rodzaj or ""))
    for kawalek in (lista or efekty):gmatch("[^|]+") do
      local znak, co = wl.txt.trim(kawalek):match("^(%S+)%s+(.+)$")
      if znak then
        local kolor = znak:sub(1, 1) == "+" and W.K.dobrze
                      or (znak:sub(1, 1) == "-" and W.K.zle or W.K.tytul)
        W.linia("  <" .. kolor .. ">" .. W.pole(znak, 5) .. "<reset>" .. W.k("wartosc")
                .. W.skroc(co, 60) .. "<reset>", 2 + 5 + #W.skroc(co, 60))
      end
    end
  end

  -- --- gdzie --------------------------------------------------------------
  W.przegroda()
  local gdzie = zb.gdzieZnaleziono(x.klucz, x.nazwa)
  if #gdzie == 0 then
    W.wiersz("gdzie", "nie wiadomo", "grey")
  else
    for i, z in ipairs(gdzie) do
      -- Przy lupie najwazniejsze jest ZRODLO ("z czego wypadlo"), bo to
      -- ono odpowiada na pytanie "gdzie znalezc taka bron". Lokacja jest
      -- dodatkiem; przy wpisie z "ocen" zrodla nie ma wcale.
      local opis
      if z.zrodlo ~= "" then
        -- Wpis dopiety po rytuale jest domyslem, nie faktem podanym przez gre -
        -- i tak ma byc widoczny.
        local niepewne = (tonumber(z.pewne) or 1) == 0 and "  (?)" or ""
        opis = z.zrodlo .. niepewne
               .. (z.lokacja ~= "" and ("   " .. z.lokacja) or "")
               .. ((tonumber(z.ile) or 0) > 1 and ("   x" .. z.ile) or "")
      else
        opis = (z.lokacja ~= "" and z.lokacja or "?")
               .. (z.obszar ~= "" and ("   " .. z.obszar) or "")
      end
      W.wiersz(i == 1 and "gdzie" or "", W.skroc(opis, 68))
    end
  end
  -- Rozrzut ocen: ta sama bron oceniona dwa razy daje rozne slowa (wiki:
  -- 2/3 bieglosc, 1/3 ocena obiektu, plus los). Widelki mowia, na ile ufac.
  local rozrzut = ""
  local sMin, sMax = tonumber(x.sumaMin) or 0, tonumber(x.sumaMax) or 0
  local oMin, oMax = tonumber(x.ochronaMin) or 0, tonumber(x.ochronaMax) or 0
  if sMin > 0 and sMin ~= sMax then rozrzut = "   suma " .. sMin .. "-" .. sMax .. " (rozrzut ocen)" end
  if oMin > 0 and oMin ~= oMax then rozrzut = rozrzut .. "   ochrona " .. oMin .. "-" .. oMax .. " (rozrzut ocen)" end
  W.wiersz("ocenione", x.ocen .. " x" .. rozrzut, "grey")

  if (x.opis or "") ~= "" then
    W.przegroda()
    W.akapit(x.opis, 2)
  end
  W.stopka()
end

-- ===========================================================================
-- Nasluch "ocen"
-- ===========================================================================

local function pokazRozbior(r)
  W.naglowek(W.skroc(r.nazwa or "?", 60), "rozbior")
  W.wiersz("rodzaj", r.rodzaj)
  if r.stanWartosc then
    W.wierszOceny("stan", r.stanOpis or r.stan or "", r.stanWartosc, r.stanMax or 10)
  end
  if r.waga then W.wiersz("waga", string.format("%d g / %d ml", r.waga, r.objetosc or 0)) end
  W.wiersz("wartosc", r.wartosc and wl.ocen.miedzNaTekst(r.wartosc) or (r.wartoscOpis or "?"))
  if r.okresZakres then W.wiersz("wytrzyma", r.okresZakres) end
  if r.reka then W.wiersz("chwyt", chwyt(r.reka)) end
  if r.typZbroi then W.wiersz("zbroja", r.typZbroi .. " -> " .. (r.zakladaNa or "?")) end
  if r.ochrona then W.wiersz("chroni", r.ochrona .. (r.ochronaWartosc and ("  " .. r.ochronaWartosc .. "/14") or "")) end
  if r.suma then
    W.przegroda()
    for _, n in ipairs(ZNANE_STATY) do
      local s = r.statystyki[n]
      if s then W.wierszOceny(n, s.opis, s.wartosc, s.max) end
    end
    W.wiersz("SUMA", tostring(r.suma), "yellow")
  end
  if r.efekty and #r.efekty > 0 then
    W.przegroda()
    for _, e in ipairs(r.efekty) do
      W.wiersz(e.znak, W.skroc(e.co, 60))
    end
  end
  W.stopka()
end

wl.blok.nasluchuj{
  nazwa = "ocen-przedmiot",
  -- Regex, nie "begin": serwer potrafi skleic znak zachety z trescia
  -- ("> Starannie oceniasz miecz.") i wtedy kotwica na poczatku linii
  -- w ogole nie trafia - blok nie startuje i skleja sie z poprzednim.
  od = { "regex", "^[> ]*Starannie oceniasz " },
  probka = "Starannie oceniasz stalowy dlugi splugawiony miecz otoczony nikla teczowa poswiata.",
  koniec = koniecNaPrompcie, restart = true, bezczynnoscMs = CISZA_MS, limit = 80,
  gotowe = function(linie, powod)
    podglad.licznik = podglad.licznik + 1
    local start = zegar()
    local r, err = wl.ocen.przedmiot(linie)

    if podglad.surowe then
      cecho(string.format("\n" .. W.k("ozdoba") .. "(ocen)<reset> " .. W.k("drugoplan") .. "surowe linie (%d), zamkniete przez: %s<reset>",
                          #linie, powod))
      for i, l in ipairs(linie) do
        cecho(string.format("\n      %2d| %s", i, l == "" and "<grey>(PUSTA)<reset>" or l))
      end
      cecho("\n")
    end

    if not r then
      wl.warn("ocen: nie umiem rozebrac tego bloku (" .. tostring(err) .. ")")
      return
    end

    -- Ziolo nie jest przedmiotem zbrojowni - milczymy i nie zapisujemy.
    -- Cisza, a nie komunikat: zbierajac ziola robisz "ocen" kilkadziesiat razy
    -- pod rzad, a zielnik i tak wypisuje wtedy swoja linie. Slad zostaje
    -- w podgladzie ("wl ocen"), zeby dalo sie sprawdzic, ze rozpoznanie dziala.
    if r.ziolo then
      -- Ziolo bierze zielnik (modules/zielnik.lua), jesli jest zaladowany.
      -- Szukany w chwili wywolania, nie przy ladowaniu: zielnik stoi
      -- w enabled.lua PO tym module.
      local zielnik = rawget(wl, "zielnik")
      if zielnik and zielnik.zOceny then
        local ok3, err3 = pcall(zielnik.zOceny, r)
        if not ok3 then wl.warn("zielnik: blad przy zapisie oceny (" .. tostring(err3) .. ")") end
      end
      if podglad.wlaczony then
        wl.info("ziolo - pomijam zbrojownie" ..
                (r.gatunek and (" (" .. r.gatunek .. ")") or ""))
        pokazRozbior(r)
      end
      podglad.ostatniMs = zegar() - start
      return
    end

    local ok2, wiersz, nowy = pcall(zb.zapiszPrzedmiot, r)
    if not ok2 then
      wl.warn("zbrojownia: nie udalo sie zapisac (" .. tostring(wiersz) .. ")")
    elseif nowy then
      -- Liczba, po ktorej poznajesz, czy to smiec. Bron ma Sume, zbroja jej
      -- nie ma NIGDY - i przez to 10 z 14 linii w logu z 11.09.2026 konczylo
      -- sie golym slowem "zbroja". Ochrona siedzi w bazie od poczatku, brakowalo
      -- jej tylko tutaj, czyli w jedynym miejscu, ktore widzisz od razu po "ocen".
      local liczba = ""
      if r.suma then
        liczba = "  suma " .. r.suma
      elseif (tonumber(r.ochronaWartosc) or 0) > 0 then
        liczba = "  ochrona " .. r.ochronaWartosc .. "/14"
      end
      cecho("\n" .. W.k("ozdoba") .. "(zb)<reset> " .. W.k("dobrze") .. "nowy<reset> " .. r.nazwa
            .. "  " .. W.k("drugoplan") .. r.rodzaj .. liczba .. "<reset>\n")
    end

    if podglad.wlaczony then pokazRozbior(r) end

    -- Glos zbrojmistrza (modules/zbrojmistrz.lua): runy nazwy, poswiata,
    -- legenda z wiki, porownanie z tym, co dzierzysz, ostrzezenia. Szukany
    -- w chwili wywolania - stoi w enabled.lua PO tym module.
    if ok2 and wiersz then
      local Zm = rawget(wl, "zbrojmistrz")
      if Zm and Zm.poOcenie then
        local ok4, err4 = pcall(Zm.poOcenie, r, wiersz, nowy)
        if not ok4 then wl.warn("zbrojmistrz: " .. tostring(err4)) end
      end
    end

    -- ILE NAS TO KOSZTOWALO.
    --
    -- 12.09.2026 uzytkownik zglosil "laga 1-2 sekundy przy ocen". Zmierzone
    -- poza gra nasze wzorce kosztuja 0,007 ms na linie, a caly zapis to cztery
    -- operacje na bazie - czyli my raczej nie jestesmy sprawca. "Raczej" to za
    -- malo, zeby zamknac sprawe, wiec zestaw mierzy sie teraz sam i mowi
    -- glosno, gdy przekroczy prog. Dzieki temu nastepnym razem nie trzeba
    -- zgadywac, tylko widac liczbe.
    podglad.ostatniMs = zegar() - start
    if podglad.ostatniMs >= PROG_WOLNO_MS then
      wl.warn(string.format("rozbior 'ocen' zajal %d ms - to duzo. Zglos to,"
              .. " podajac te liczbe.", math.floor(podglad.ostatniMs)))
    end
  end,
}

wl.blok.nasluchuj{
  nazwa = "ocen-mob",
  od = { "regex", "^[> ]*Przygladasz sie z bliska " },
  probka = "Przygladasz sie z bliska garbatemu dlugorekiemu goblinowi.",
  koniec = koniecNaPrompcie, restart = true, bezczynnoscMs = CISZA_MS, limit = 80,
  gotowe = function(linie)
    local r = wl.ocen.mob(linie)
    if not r then return end

    -- Zapis idzie ZAWSZE, niezaleznie od podgladu. Do 14.09.2026 caly rozbior
    -- konczyl sie tutaj wczesnym returnem, gdy podglad byl wylaczony - a jest
    -- wylaczony domyslnie. Wynik wl.ocen.mob byl wiec wyrzucany: gra wypisuje,
    -- co mob TRZYMA i czym jest okryty, a my nie zapisywalismy z tego nic.
    --
    -- To jest odpowiedz na "co z niego wypadnie" JESZCZE PRZED zabiciem,
    -- i nie kosztuje ani jednego nowego triggera - blok juz byl lapany.
    --
    -- pewne = 1 dla broni w reku (gra ja wymienia wprost). Nazwa moba przychodzi
    -- tu w CELOWNIKU ("Przygladasz sie z bliska <komu>"), a przy zabiciu
    -- w bierniku - laczy je wl.lup.gatunek i wl.lup.rdzen, tak jak reszte.
    if r.nazwa and r.nazwa ~= "" and not r.najemnik then
      local rzeczy = {}
      for _, b in ipairs(r.bronie or {}) do
        if b.nazwa and b.nazwa ~= "" then rzeczy[#rzeczy + 1] = b.nazwa end
      end
      -- Pancerz przeciwnika - pole dokladane przez wl.ocen.mob. Sprawdzamy
      -- jego obecnosc, bo modul ma dzialac takze bez tej czesci rozbioru.
      for _, c in ipairs(r.pancerz or {}) do
        if c.nazwa and c.nazwa ~= "" then rzeczy[#rzeczy + 1] = c.nazwa end
      end
      if #rzeczy > 0 then
        pcall(zb.zapiszLup, { rodzaj = "oglad", zrodlo = r.nazwa, rzeczy = rzeczy })
      end
    end

    -- "ocen najemnika": pancerz z miejscem od gry i bron w reku ida na manekin
    -- najemnika (modules/zbrojmistrz.lua) - gracz robi to czesciej niz
    -- "narozkaz inwentarz" (log 17.09.2026: 3 do 0).
    if r.najemnik then
      local Zm = rawget(wl, "zbrojmistrz")
      if Zm and Zm.zOcenyNajemnika then
        local ok5, err5 = pcall(Zm.zOcenyNajemnika, r)
        if not ok5 then wl.warn("zbrojmistrz: manekin najemnika: " .. tostring(err5)) end
      end
    end

    if not podglad.wlaczony then return end
    W.naglowek(W.skroc(r.nazwa or "?", 60), "postac")
    if r.waga then W.wiersz("waga", string.format("%.0f kg / %.0f l", r.waga / 1000, (r.objetosc or 0) / 1000)) end
    if r.zdrowie then W.wiersz("zdrowie", r.zdrowie) end
    if r.szereg then W.wiersz("szereg", r.szereg) end
    for _, b in ipairs(r.bronie or {}) do W.wiersz("bron", b.nazwa .. "  (" .. b.reka .. ")") end
    for _, c in ipairs(r.pancerz or {}) do
      W.wiersz("pancerz", c.nazwa .. ((c.miejsce or "") ~= "" and ("  (" .. c.miejsce .. ")") or ""))
    end
    if r.splugawiony then W.wiersz("splugawiony", "tak", "dark_orange") end
    if r.najemnik then
      W.wierszOceny("postepy", r.postepy or "", r.postepyWartosc or 0, r.postepyMax or 17)
    end
    W.stopka()
  end,
}

-- Sama tabelka statystyk, gdy przyjdzie osobno od reszty bloku.
wl.blok.nasluchuj{
  nazwa = "ocen-staty",
  od = { "regex", "^[> ]*Wywazenie:" },
  probka = "Wywazenie: przyzwoicie wywazony [6/14]      Skutecznosc: malo skuteczny [5/14]",
  koniec = koniecNaPrompcie, restart = true, bezczynnoscMs = CISZA_MS, limit = 12,
  gotowe = function(linie)
    local dane = wl.ocen.statystykiBroni(linie)
    if not dane then return end
    local wynik = zb.uzupelnijStatystyki(dane)
    if podglad.wlaczony then
      wl.info("statystyki osobno (suma " .. tostring(dane.suma or "?") .. "): " .. tostring(wynik))
    end
  end,
}

-- ===========================================================================
-- Nasluch lupu
-- ===========================================================================
-- To sa POJEDYNCZE LINIE, nie bloki - wystarczy zwykly trigger. Rozpoznanie,
-- czy to lup z ciala, rozklad, podniesienie z ziemi czy przekladanie we
-- wlasnym plecaku, robi wl.lup.

local specLupu = {
  path = "/nowe/lup",
  name = "lup",
  active = true,
  patterns = { { "regex", "^[> ]*(?:Cialo |Bierzesz )" } },
  sample = "Cialo garbatego malego goblina rozklada sie, pozostawiajac po sobie smetne resztki, w postaci matowego malego toporka.",
  code = function()
    local r = wl.lup.linia(rawget(_G, "line") or "")
    if not r or r.rodzaj == "pojemnik" then return end

    local ok2, ile = pcall(zb.zapiszLup, r)
    if not ok2 then
      wl.warn("lup: nie udalo sie zapisac (" .. tostring(ile) .. ")")
      return
    end
    if ile > 0 and podglad.wlaczony then
      wl.info(string.format("lup (%s%s): %d rzeczy", r.rodzaj,
        r.zrodlo and (" z " .. W.skroc(r.zrodlo, 40)) or "", ile))
    end
  end,
}
if wl.checkConflicts(specLupu) then
  wl.trigger(specLupu)
end

-- Rytual pogrzebowy - czwarta droga, ktora do 11.09.2026 byla martwa.
--
-- wl.lup.linia umie rozpoznac rytual od poczatku (przypadek 0), ale wzorzec
-- powyzej lapie tylko linie zaczynajace sie od "Cialo " albo "Bierzesz ",
-- a rytual zaczyna sie od "Z namaszczeniem". Przez to w logu z 11.09.2026
-- ani jeden z 12 rytualow nie trafil do zestawu - a wraz z nimi przepadlo
-- zrodlo dla wszystkiego, co po pogrzebie podnosi sie z ziemi (w tym dla
-- obu przedmiotow w tamtej sesji, ktore przekraczaly progi).
--
-- Osobny spec, a nie dopisany wzorzec, z dwoch powodow: probka moze byc tylko
-- jedna, wiec dopisanie wzorca do specLupu ukryloby kolizje z /pogrzebki;
-- i dlatego, ze caly rytual przychodzi JEDNA dluga linia logiczna
-- (zmierzone: 4 linie fizyczne na ekranie).
local specRytual = {
  path = "/nowe/lup-rytual",
  name = "lup-rytual",
  active = true,
  -- Czytamy i zapisujemy do wlasnej bazy; do gry nie idzie nic. Na tej linii
  -- siedzi aktywny /pogrzebki, ktory tylko liczy pogrzeby - wspoldzielenie
  -- jest bezpieczne w obie strony.
  obserwator = true,
  patterns = { { "regex", "^[> ]*Z namaszczeniem zaczynasz pradawny rytual pogrzebowy\\." } },
  sample = "Z namaszczeniem zaczynasz pradawny rytual pogrzebowy. Wonnymi olejkami nacierasz cialo okrutnego dojrzalego hobgoblina rownoczesnie proszac Graama by ten w swej laskawosci przyjal ducha wydostajacego sie z ciala okrutnego dojrzalego hobgoblina i pokazal krainy wiecznej szczesliwosci.",
  code = specLupu.code,
}
if wl.checkConflicts(specRytual) then
  wl.trigger(specRytual)
end

-- ===========================================================================
-- Podpowiedz po zabiciu
-- ===========================================================================
-- "Nie wiedzialem, ze jest tam cos wartosciowego, i nie wzialem" - to jest
-- wlasnie ten moment. Stoisz nad cialem i mozesz jeszcze "wez X z ciala",
-- zanim sie rozlozy.
--
-- Milczymy, gdy nie mamy nic do powiedzenia: przy nieznanym mobie albo gdy
-- wszystko, co nosi, jest ponizej progu. Komunikat przy kazdym zabitym goblinie
-- bylby gorszy niz jego brak.

local specZabicia = {
  path = "/nowe/zabicie",
  name = "zabicie",
  active = true,
  -- Niczego nie wysylamy do gry - czytamy baze i wypisujemy tekst. Na linii
  -- "Zabiles ..." siedza juz dwa aktywne triggery starego zestawu (zgony
  -- z paczki i kosztownosci), ktore WYSYLAJA komendy. Wspoldzielenie linii
  -- z nimi jest bezpieczne wlasnie dlatego, ze my nic nie robimy - i to
  -- deklaruje ponizsza flaga. Patrz wl.checkConflicts.
  obserwator = true,
  -- Dwa wzorce, bo zabic jest dwa rodzaje. W logu z 11.09.2026 na 73 zabicia
  -- 15 (20%) zrobil najemnik - i wszystkie przechodzily obok, bo lapalismy samo
  -- "Zabiles". Cialo lezy tak samo, niezaleznie od tego, kto zadal ostatni cios.
  -- Nazwa moba przychodzi w obu przypadkach w tej samej formie, wiec matches[2]
  -- znaczy to samo dla obu wzorcow.
  patterns = {
    { "regex", "^[> ]*Zabiles (.+)\\.$" },
    { "regex", "^[> ]*[A-Z]\\S* zabil (.+)\\.$" },
  },
  sample = "Zabiles wyrosnietego pobliznionego goblina.",
  code = function()
    local mob = matches and matches[2]
    if not mob then return end

    local ok2, wynik = pcall(zb.wartoZabrac, mob)
    if not ok2 or not wynik then return end

    -- O tej samej rzeczy raz na pol godziny - inaczej po kazdym z 22 orkow
    -- w sesji stoi ta sama linia o ciezkich czarnych spodniach. Gdy wszystko
    -- jest wyciszone, milczymy calkiem (nie "nic wartego uwagi", bo jest).
    if #wynik.warte > 0 then
      local nazwy = {}
      for _, x in ipairs(wynik.warte) do nazwy[#nazwy + 1] = x.wpis.nazwa end
      local swieze = {}
      for _, n in ipairs(zb.doPrzypomnienia(nazwy, nil, zb.przypomnianeWarte)) do swieze[wl.txt.norm(n)] = true end
      local zostaja = {}
      for _, x in ipairs(wynik.warte) do
        if swieze[wl.txt.norm(x.wpis.nazwa)] then zostaja[#zostaja + 1] = x end
      end
      if #zostaja == 0 then return end
      wynik.warte = zostaja
    end

    if #wynik.warte > 0 then
      cecho("\n" .. W.k("ozdoba") .. "(zb)<reset> " .. W.k("tytul") .. "warto wziac z ciala<reset>" .. W.k("drugoplan") .. "  ("
            .. W.skroc(mob, 40) .. ")<reset>")
      for _, x in ipairs(wynik.warte) do
        cecho(string.format("\n      " .. W.k("dobrze") .. "%s<reset>  " .. W.k("drugoplan") .. "%s  %s<reset>",
          W.pole(x.wpis.nazwa, 50), W.pole(x.powod, 14), cena(x.wpis.wartosc)))
        -- Trafienie gatunkowe znaczy "widzialem to u INNEGO okazu tego samego
        -- gatunku". Gracz musi to widziec, bo splugawione i bossowskie warianty
        -- nosza co innego niz reszta gatunku - inaczej podpowiedz wprowadzalaby
        -- w blad, zamiast pomagac.
        if x.trafienie == "gatunkowe" then
          cecho(string.format("\n        " .. W.k("drugoplan") .. "^ u innego %s: %s<reset>",
            wl.lup.gatunek(mob), W.skroc(x.uMoba, 46)))
        end
        -- Rzecz z tabeli unikatow wiki: gra w "ocen" nie powie "zwieksza
        -- odwage" ani "poprawia widzenie w ciemnosci" - wiki tak.
        local legendy = rawget(wl, "legendy")
        local u = x.legenda or (legendy and legendy.unikat(x.wpis.nazwa))
        if u then
          cecho(string.format("\n        " .. W.k("tytul") .. "* wiki:<reset> " .. W.k("wartosc") .. "%s<reset>",
            W.skroc(legendy.unikatKrotko(u), 70)))
        end
      end
      if wynik.nieocenione > 0 then
        cecho(string.format("\n      " .. W.k("drugoplan") .. "(nosi tez %d rzeczy, ktorych jeszcze nie ocenialem: %s)<reset>",
                            wynik.nieocenione, W.skroc(table.concat(wynik.nazwy, ", "), 70)))
      end
      cecho("\n")

    -- Milczenie ma dwa rozne znaczenia i do 11.09.2026 wygladaly identycznie:
    -- "sprawdzilem, nie ma czego brac" i "nie mam pojecia, bo nigdy tego nie
    -- ocenialem". Ta druga odpowiedz stala w kodzie pod warunkiem, ktory
    -- konczyl funkcje linie wyzej - nie miala prawa sie pokazac ani razu.
    elseif wynik.nieocenione >= zb.progi.nieocenione then
      -- Sam licznik nie dawal sie na nic zamienic - gracz wiedzial, ZE czegos
      -- nie wiemy, ale nie CZEGO, wiec nie mial jak tego nadrobic. Teraz
      -- komunikat jest lista zadan: widac nazwy i wiadomo, co oplaca sie ocenic.
      -- O tej samej rzeczy - raz na pol godziny (zb.doPrzypomnienia), inaczej
      -- przy 146 hobgoblinach z tym samym toporem jest 146 takich linii.
      local swieze = zb.doPrzypomnienia(wynik.nazwy)
      if #swieze > 0 then
        cecho(string.format(
          "\n" .. W.k("ozdoba") .. "(zb)<reset> " .. W.k("drugoplan") .. "nic wartego uwagi; nie ocenialem jeszcze: %s  (%s)<reset>\n",
          W.skroc(table.concat(swieze, ", "), 70), W.skroc(mob, 40)))
      end
    end
  end,
}
if wl.checkConflicts(specZabicia) then
  wl.trigger(specZabicia)
end

-- ===========================================================================
-- Komendy
-- ===========================================================================

local RODZAJE = { bronie = "bron", bron = "bron", zbroje = "zbroja", zbroja = "zbroja",
                  tarcze = "zbroja", bizuteria = "bizuteria", inne = "inne" }

local function trafienia(n)
  if n == 1 then return "1 trafienie" end
  local d, j = n % 100, n % 10
  if j >= 2 and j <= 4 and not (d >= 12 and d <= 14) then return n .. " trafienia" end
  return n .. " trafien"
end

local function podsumowanie()
  local p = zb.podsumowanie()
  W.naglowek("ZBROJOWNIA", p.razem .. (p.razem == 1 and " przedmiot" or " przedmiotow"))
  W.pusta()
  if p.razem == 0 then
    W.linia(W.k("drugoplan") .. "Baza jest pusta. Ocen cokolwiek w grze - katalog napelni sie sam.<reset>", 62)
  else
    for rodzaj, ile in pairs(p.wg) do
      W.linia("  " .. W.k("wartosc") .. W.pole(NAGLOWKI[rodzaj] or rodzaj, 24) .. "<reset>" .. W.k("drugoplan")
              .. ile .. "<reset>", 2 + 24 + #tostring(ile))
    end
  end
  W.przegroda()
  local pomoc = {
    "zb [slowo]      szuka po nazwie, znosi polska odmiane",
    "zb bronie       zb zbroje       zb bizuteria",
    "zb ? [slowo]    pelna karta przedmiotu",
    "zb usun [slowo] wyjmuje pojedyncze wpisy (pyta o zgode)",
    "zb wyczysc      kasuje baze (pyta o potwierdzenie)",
  }
  for _, l in ipairs(pomoc) do W.linia(W.k("drugoplan") .. l .. "<reset>", #l) end
  W.stopka()
end

local function komendaZb(arg)
  arg = wl.txt.trim(arg or "")

  if arg == "" then return podsumowanie() end

  -- "zb usun <slowo>" - wyjecie pojedynczych wpisow z katalogu.
  --
  -- Powstalo, bo 12.09.2026 w katalogu wyladowaly trzy ziola (od tej wersji
  -- juz tam nie wchodza), a jedynym sposobem, zeby sie ich pozbyc, bylo
  -- skasowanie CALEJ bazy. Kasowanie wszystkiego, zeby usunac trzy wiersze,
  -- to nie jest wybor, ktory wolno komus zostawic.
  local doUsuniecia = arg:match("^[Uu]sun%s+(.+)$")
  if doUsuniecia then
    local potwierdzone = doUsuniecia:match("^(.-)%s+tak$")
    local szukane = potwierdzone or doUsuniecia
    local lista = zb.szukaj(szukane)
    if #lista == 0 then
      wl.info("nic nie pasuje do " .. string.format("%q", szukane) .. " - nic nie usuwam")
      return
    end
    if not potwierdzone then
      wl.info("do usuniecia (" .. trafienia(#lista) .. "):")
      for _, x in ipairs(lista) do
        cecho("\n    " .. W.k("wartosc") .. W.skroc(x.nazwa, 60) .. "<reset> " .. W.k("drugoplan") .. x.rodzaj .. "<reset>")
      end
      cecho("\n\n    potwierdz: " .. W.k("komenda") .. "zb usun " .. szukane .. " tak<reset>\n")
      return
    end
    local ile = 0
    for _, x in ipairs(lista) do
      ile = ile + zb.przedmioty:usun{ klucz = x.klucz }
    end
    wl.info("usuniete z katalogu: " .. ile)
    return
  end

  if wl.txt.norm(arg) == "wyczysc" then
    local p = zb.podsumowanie()
    wl.info("to skasuje " .. p.razem .. " przedmiotow i wszystkie znaleziska.")
    cecho("\n    potwierdz: " .. W.k("komenda") .. "zb wyczysc tak<reset>\n")
    return
  end
  if wl.txt.norm(arg) == "wyczysc tak" then
    local ile, ileZ = zb.przedmioty:usun({}), zb.znaleziska:usun({})
    wl.info("zbrojownia wyczyszczona: " .. ile .. " przedmiotow, " .. ileZ .. " znalezisk")
    return
  end

  -- "zb z goblina" - co wypada z danego moba.
  local zMoba = arg:match("^[zZ]%s+(.+)$")
  if zMoba then
    local lista = zb.coWypadaZ(zMoba)
    if #lista == 0 then
      wl.info("nie widzialem, zeby cokolwiek wypadalo z " .. string.format("%q", zMoba))
      return
    end
    W.naglowek("WYPADA Z  " .. W.Z.romb .. "  " .. W.skroc(zMoba, 40), #lista .. " rzeczy")
    local poprzednieZrodlo = nil
    for _, z in ipairs(lista) do
      if z.zrodlo ~= poprzednieZrodlo then
        if poprzednieZrodlo then W.przegroda() end
        -- Przy trafieniu gatunkowym to jest INNY okaz niz ten, o ktory pytasz -
        -- inaczej gracz uznalby splugawiony wariant za regule gatunku.
        local naglowekZrodla = W.skroc(z.zrodlo, 60)
        local znacznik = (z.trafienie == "gatunkowe") and "  (ten sam gatunek)" or ""
        W.linia(W.k("akcent") .. naglowekZrodla .. "<reset>" .. W.k("drugoplan") .. znacznik .. "<reset>",
                #naglowekZrodla + #znacznik)
        poprzednieZrodlo = z.zrodlo
      end
      local ile = (tonumber(z.ile) or 0) > 1 and ("  x" .. z.ile) or ""
      local skad = z.skad .. ((tonumber(z.pewne) or 1) == 0 and " (?)" or "")
      W.linia("  " .. W.k("wartosc") .. W.pole(z.nazwa, 50) .. "<reset>" .. W.k("drugoplan")
              .. W.pole(skad, 14) .. ile .. "<reset>",
              2 + 50 + 14 + #ile)
    end
    W.przegroda()
    local legenda = {
      "cialo    wyciagnales z ciala wlasnorecznie - to sygnal, ze bylo warto",
      "rozklad  cialo rozlozylo sie samo; gra wypisala PELNY spis, co mob nosil",
      "rytual   podniesione z ziemi po rytuale. (?) znaczy, ze to domysl",
      "ziemia   podniesione z ziemi, zrodla nie da sie ustalic",
      "skrzynia wyjete ze skrzyni albo urny - zrodlem nie jest mob",
      "oglad    z 'ocen [mob]' na zywym przeciwniku - co ma na sobie i w reku",
      "walka    bron, ktora mob machal w walce (nazwa jak w zdaniu: 'bije ...')",
      "",
      "Naglowek 'ten sam gatunek' znaczy, ze to INNY okaz tego gatunku.",
      "Gra indywidualizuje moby przymiotnikami - w jednej sesji 98 roznych",
      "nazw przy dziewieciu gatunkach - wiec bez tego wiekszosc pytan",
      "zostawalaby bez odpowiedzi. Ale splugawione i bossowskie warianty",
      "nosza co innego niz reszta gatunku, dlatego to widac osobno - i na",
      "gatunek przechodzi tylko to, co widziano u co najmniej " .. tostring(zb.progi.okazy) .. " okazow.",
    }
    -- Szerokosc liczymy W.dlugosc, nie #: w tekscie moglyby sie trafic polskie
    -- znaki, a te maja po dwa bajty i zepsulyby wyrownanie ramki.
    for _, l in ipairs(legenda) do W.linia(W.k("drugoplan") .. l .. "<reset>", W.dlugosc(l)) end
    W.stopka()
    return
  end

  local szczegoly = arg:match("^%?%s*(.+)$")
  if szczegoly then
    local lista = zb.szukaj(szczegoly)
    if #lista == 0 then
      wl.info("nic nie pasuje do " .. string.format("%q", szczegoly))
      return
    end
    kartaPrzedmiotu(lista[1])
    if #lista > 1 then
      cecho("  " .. W.k("drugoplan") .. "pasowalo takze " .. (#lista - 1) .. " innych - " .. W.k("komenda") .. "zb " .. szczegoly
            .. W.k("drugoplan") .. " pokaze liste<reset>\n")
    end
    return
  end

  local rodzaj = RODZAJE[wl.txt.norm(arg)]
  local lista = rodzaj and zb.szukaj("", rodzaj) or zb.szukaj(arg)
  if #lista == 0 then
    wl.info("nic nie pasuje do " .. string.format("%q", arg))
    return
  end
  wypiszListe(lista, "ZBROJOWNIA  " .. W.Z.romb .. "  " .. arg)
end

wl.komenda{
  komenda = "zb", regex = "^zb$", sample = "zb",
  grupa = "zbrojownia", opis = "co masz w bazie przedmiotow",
  code = function() komendaZb("") end,
}

-- Jeden alias, siedem znaczen - i to wlasnie te znaczenia sie zapomina,
-- dlatego kazde ma wlasny wiersz w spisie. Rozbiera je komendaZb().
wl.komenda{
  komenda = "zb [slowo]", regex = "^zb (.+)$", sample = "zb szabla",
  grupa = "zbrojownia", opis = "szuka po nazwie i po rzeczowniku, z odmiana",
  podkomendy = {
    { "zb bronie",        "wszystkie bronie wg Sumy, najlepsze na gorze" },
    { "zb zbroje",        "zbroje i tarcze wg poziomu ochrony" },
    { "zb bizuteria",     "pierscionki, obraczki, amulety" },
    { "zb inne",          "reszta: ani bron, ani zbroja, ani bizuteria" },
    { "zb ? [slowo]",     "pelna karta przedmiotu, ze wszystkim, co wiem" },
    { "zb z [mob]",       "co wypada z tego moba" },
    { "zb usun [slowo]",  "wyjmuje z katalogu pojedyncze wpisy (pyta o zgode)" },
    { "zb wyczysc",       "pyta, ile by przepadlo - samo nic nie kasuje" },
    { "zb wyczysc tak",   "dopiero TO kasuje caly katalog, bez cofniecia" },
  },
  code = function() komendaZb(matches[2]) end,
}

wl.komenda{
  komenda = "wl ocen", regex = "^wl ocen$", sample = "wl ocen",
  grupa = "zbrojownia", opis = "wlacza podglad rozbioru 'ocen' (zapis dziala zawsze)",
  code = function()
    podglad.wlaczony = not podglad.wlaczony
    if podglad.wlaczony then
      wl.info("podglad rozbioru <green>WLACZONY<reset>. Zapis do bazy dziala zawsze, niezaleznie.")
    else
      wl.info("podglad rozbioru wylaczony (blokow w tej sesji: " .. podglad.licznik .. ")")
    end
    -- Pomiar z ostatniego "ocen" - odpowiedz na pytanie "czy to zestaw mnie
    -- muli". Jesli tu stoi kilka milisekund, a w grze czujesz sekunde, to
    -- opoznienie bierze sie spoza tego zestawu.
    if podglad.ostatniMs and podglad.ostatniMs > 0 then
      cecho(string.format("\n    ostatni rozbior zajal " .. W.k("akcent") .. "%d ms<reset>"
            .. " " .. W.k("drugoplan") .. "(prog ostrzegania: %d ms)<reset>\n",
            math.floor(podglad.ostatniMs), PROG_WOLNO_MS))
    end
  end,
}

wl.komenda{
  komenda = "wl ocen surowe", regex = "^wl ocen surowe$", sample = "wl ocen surowe",
  grupa = "zbrojownia", opis = "pokazuje surowe linie z gry - do zglaszania bledow",
  code = function()
    podglad.surowe = not podglad.surowe
    wl.info("podglad surowych linii: " .. (podglad.surowe and "<green>WLACZONY" or "wylaczony") .. "<reset>")
  end,
}

end
