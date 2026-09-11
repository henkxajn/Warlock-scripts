-- ---------------------------------------------------------------------------
-- modules/wiedza/zbrojownia_ui.lua - przechwytywanie "ocen" + komenda "zb".
--
-- Dwie rzeczy:
--   1. nasluch - kazdy blok "ocen" leci do bazy (wl.zbrojownia). Dzieje sie to
--      w tle: katalog napelnia sie sam, kiedy grasz. Nowy przedmiot melduje
--      sie jedna linia, powtorny - cisza.
--   2. komenda "zb" - wyszukiwarka po tej bazie.
--
--      zb                  ile czego jest w bazie
--      zb szabla           szuka po nazwie i po rzeczowniku, z odmiana
--      zb bronie           wszystkie bronie wg Sumy (najlepsze na gorze)
--      zb zbroje           wszystkie zbroje
--      zb bizuteria        pierscionki, obraczki, amulety
--      zb ? <fraza>        pelne szczegoly pierwszego trafienia + gdzie
--      zb wyczysc          kasuje cala baze (z potwierdzeniem)
--      wl ocen             wlacza/wylacza pelny podglad rozbioru
--      wl ocen surowe      wypisuje surowe zlapane linie (do zglaszania bledow)
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.zbrojownia and wl.ocen and wl.blok, "zbrojownia_ui wymaga wl.zbrojownia, wl.ocen, wl.blok")

local zb = wl.zbrojownia
local podglad = { wlaczony = false, surowe = false, licznik = 0 }
wl.ocenPodglad = podglad

-- Ile ciszy konczy blok. 800 ms, bo caly "ocen" przychodzi jedna porcja,
-- ale serwer potrafi rozbic ja na kilka pakietow. Za krotko = blok urwany
-- w polowie (tak zginely raz statystyki broni); za dlugo = do bloku wpadnie
-- linia walki, ktora akurat nadeszla. Rozbior ignoruje nieznane linie, wiec
-- ten drugi blad jest tanszy.
local CISZA_MS = 800

-- ===========================================================================
-- Rysowanie
-- ===========================================================================

local function obetnij(s, n)
  s = tostring(s or "")
  if #s <= n then return s .. string.rep(" ", n - #s) end
  return s:sub(1, n - 1) .. "~"
end

local function kreska(n) return string.rep("\226\148\128", n) end   -- U+2500

local function cena(miedz)
  miedz = tonumber(miedz) or 0
  if miedz == 0 then return "-" end
  return wl.ocen.miedzNaTekst(miedz)
end

local function pole(etykieta, wartosc)
  if wartosc == nil or wartosc == "" or wartosc == 0 then return end
  cecho(string.format("\n    <grey>%-14s<reset>%s", etykieta, tostring(wartosc)))
end

-- --- tabele wg rodzaju ------------------------------------------------------

local function tabelaBroni(lista)
  cecho("\n  <grey>" .. obetnij("nazwa", 44) .. " suma  wyw sku par szy kry   wartosc<reset>")
  cecho("\n  <grey>" .. kreska(82) .. "<reset>")
  for _, w in ipairs(lista) do
    cecho(string.format("\n  %s %s  %3s %3s %3s %3s %3s   %s",
      obetnij(w.nazwa, 44),
      (tonumber(w.suma) or 0) > 0 and string.format("<yellow>%4d<reset>", w.suma) or "   -",
      w.wywazenie, w.skutecznosc, w.parowanie, w.szybkosc, w.krytyczne,
      cena(w.wartosc)))
  end
end

local function tabelaZbroi(lista)
  cecho("\n  <grey>" .. obetnij("nazwa", 44) .. " " .. obetnij("typ", 14) .. " "
        .. obetnij("zaklada na", 18) .. " " .. obetnij("chroni", 13) .. " wartosc<reset>")
  cecho("\n  <grey>" .. kreska(105) .. "<reset>")
  for _, w in ipairs(lista) do
    cecho(string.format("\n  %s %s %s %s %s",
      obetnij(w.nazwa, 44), obetnij(w.typZbroi, 14),
      obetnij(w.zakladaNa, 18), obetnij(w.ochrona, 13), cena(w.wartosc)))
  end
end

local function tabelaReszty(lista)
  cecho("\n  <grey>" .. obetnij("nazwa", 44) .. " " .. obetnij("efekty", 44) .. " wartosc<reset>")
  cecho("\n  <grey>" .. kreska(101) .. "<reset>")
  for _, w in ipairs(lista) do
    cecho(string.format("\n  %s %s %s",
      obetnij(w.nazwa, 44), obetnij((w.efekty or ""):gsub("^%u+:%s*", ""), 44), cena(w.wartosc)))
  end
end

local function wypiszListe(lista)
  local grupy, kolejnosc = {}, {}
  for _, w in ipairs(lista) do
    if not grupy[w.rodzaj] then grupy[w.rodzaj] = {}; kolejnosc[#kolejnosc + 1] = w.rodzaj end
    table.insert(grupy[w.rodzaj], w)
  end
  for _, rodzaj in ipairs(kolejnosc) do
    cecho("\n\n  <cyan>" .. rodzaj:upper() .. "<reset> (" .. #grupy[rodzaj] .. ")")
    if rodzaj == "bron" then tabelaBroni(grupy[rodzaj])
    elseif rodzaj == "zbroja" then tabelaZbroi(grupy[rodzaj])
    else tabelaReszty(grupy[rodzaj]) end
  end
  cecho("\n")
end

-- --- szczegoly jednego przedmiotu -------------------------------------------

local function wypiszSzczegoly(w)
  cecho("\n<DeepSkyBlue>(zb)<reset> <yellow>" .. w.nazwa .. "<reset>")
  pole("rodzaj", w.rodzaj .. (tonumber(w.splugawiony) == 1 and "  <red>splugawiony<reset>" or "")
       .. (tonumber(w.unikalny) == 1 and "  <yellow>UNIKAT<reset>" or ""))
  pole("typ", w.typ)
  if (tonumber(w.waga) or 0) > 0 then
    pole("waga / obj.", string.format("%d g  /  %d ml", w.waga, w.objetosc))
  end
  pole("wartosc", cena(w.wartosc))
  pole("zuzycie", w.okresZakres)
  pole("poswiata", w.poswiata)
  pole("reka", w.reka)
  pole("zbroja", (w.typZbroi ~= "" and w.typZbroi or nil)
       and (w.typZbroi .. " -> " .. w.zakladaNa) or nil)
  pole("chroni", w.ochrona)
  pole("parowanie", w.parowanieZbroi)
  pole("sloty", w.sloty)
  if (tonumber(w.suma) or 0) > 0 then
    pole("suma", w.suma)
    pole("statystyki", w.statyOpis)
  end
  pole("efekty", w.efekty)
  pole("ocen", w.ocen .. " x")

  local gdzie = zb.gdzieZnaleziono(w.klucz)
  if #gdzie == 0 then
    pole("gdzie", "<grey>nie wiadomo<reset>")
  else
    cecho(string.format("\n    <grey>%-14s<reset>", "gdzie"))
    for i, z in ipairs(gdzie) do
      cecho(string.format("%s%s%s", i > 1 and string.rep(" ", 18) or "",
        (z.lokacja ~= "" and z.lokacja or "?") ..
        (z.obszar ~= "" and ("  <grey>(" .. z.obszar .. ")<reset>") or "") ..
        (z.zrodlo ~= "" and ("  z: " .. z.zrodlo) or ""),
        i < #gdzie and "\n" or ""))
    end
  end
  if w.opis and w.opis ~= "" then
    cecho("\n    <grey>" .. obetnij(w.opis, 300) .. "<reset>")
  end
  cecho("\n")
end

-- ===========================================================================
-- Nasluch "ocen"
-- ===========================================================================

local function pokazRozbiorPrzedmiotu(r)
  cecho("\n<DeepSkyBlue>(ocen)<reset> <yellow>" .. (r.nazwa or "?") .. "<reset>")
  pole("rodzaj", r.rodzaj)
  pole("stan", r.stanWartosc and string.format("%s [%d/%d]", r.stan or "?", r.stanWartosc, r.stanMax or 0) or r.stan)
  pole("dopasowanie", r.dopasowanie)
  if r.waga then pole("waga / obj.", string.format("%d g  /  %d ml", r.waga, r.objetosc or 0)) end
  pole("wartosc", r.wartosc and (wl.ocen.miedzNaTekst(r.wartosc) .. "  (" .. r.wartosc .. " md)") or r.wartoscOpis)
  pole("zuzycie", (r.okres or "?") .. (r.okresZakres and ("  [" .. r.okresZakres .. "]") or ""))
  pole("poswiata", r.poswiata)
  pole("reka", r.reka)
  pole("zbroja", r.typZbroi and (r.typZbroi .. " -> " .. (r.zakladaNa or "?")) or nil)
  pole("chroni", r.ochrona)
  pole("parowanie", r.parowanieZbroi)
  pole("sloty", r.slotyBizuterii)
  if r.unikalny then pole("unikat", "tak") end
  if r.suma then
    pole("suma", r.suma)
    for _, n in ipairs({ "Wywazenie", "Skutecznosc", "Parowanie", "Szybkosc", "Obrazenia krytyczne" }) do
      local s = r.statystyki[n]
      if s then cecho(string.format("\n      %-22s %-26s %d/%d", n, s.opis, s.wartosc, s.max)) end
    end
  end
  if r.efekty and #r.efekty > 0 then
    pole("efekty", "EFEKTY " .. (r.efektyRodzaj or "?"))
    for _, e in ipairs(r.efekty) do cecho(string.format("\n      [ %-3s ] %s", e.znak, e.co)) end
  end
  cecho("\n")
end

wl.blok.nasluchuj{
  nazwa = "ocen-przedmiot",
  -- Regex, nie "begin": serwer potrafi skleic znak zachety z trescia
  -- ("> Starannie oceniasz miecz.") i wtedy kotwica na poczatku linii
  -- w ogole nie trafia - blok nie startuje i skleja sie z poprzednim.
  od = { "regex", "^[> ]*Starannie oceniasz " },
  probka = "Starannie oceniasz stalowy dlugi splugawiony miecz otoczony nikla teczowa poswiata.",
  koniec = false, restart = true, bezczynnoscMs = CISZA_MS, limit = 80,
  gotowe = function(linie, powod)
    podglad.licznik = podglad.licznik + 1
    local r, err = wl.ocen.przedmiot(linie)
    if not r then
      wl.warn("ocen: nie umiem rozebrac tego bloku (" .. tostring(err) .. ")")
      for i, l in ipairs(linie) do
        cecho(string.format("\n      %2d| %s", i, l == "" and "(pusta)" or l))
      end
      cecho("\n")
      return
    end

    if podglad.surowe then
      cecho(string.format("\n<DeepSkyBlue>(ocen)<reset> <grey>surowe linie (%d), zamkniete przez: %s<reset>",
                          #linie, powod))
      for i, l in ipairs(linie) do
        cecho(string.format("\n      %2d| %s", i, l == "" and "<grey>(PUSTA)<reset>" or l))
      end
      cecho("\n")
    end

    local ok2, wiersz, nowy = pcall(zb.zapiszPrzedmiot, r)
    if not ok2 then
      wl.warn("zbrojownia: nie udalo sie zapisac (" .. tostring(wiersz) .. ")")
    elseif nowy then
      cecho("\n<DeepSkyBlue>(zb)<reset> <green>nowy przedmiot w bazie<reset>: " .. r.nazwa
            .. "  <grey>(" .. r.rodzaj .. (r.suma and (", suma " .. r.suma) or "") .. ")<reset>\n")
    end

    if podglad.wlaczony then
      pokazRozbiorPrzedmiotu(r)
      cecho(string.format("    <grey>(%d linii, zamkniete przez: %s)<reset>\n", #linie, powod))
    end
  end,
}

wl.blok.nasluchuj{
  nazwa = "ocen-mob",
  od = { "regex", "^[> ]*Przygladasz sie z bliska " },
  probka = "Przygladasz sie z bliska garbatemu dlugorekiemu goblinowi.",
  koniec = false, restart = true, bezczynnoscMs = CISZA_MS, limit = 80,
  gotowe = function(linie, powod)
    if not podglad.wlaczony then return end
    local r, err = wl.ocen.mob(linie)
    if not r then
      wl.warn("ocen-mob: nie umiem rozebrac (" .. tostring(err) .. ")")
      return
    end
    cecho("\n<DeepSkyBlue>(ocen)<reset> <yellow>" .. (r.nazwa or "?") .. "<reset>")
    pole("celownik", r.celownik)
    if r.waga then pole("waga / obj.", string.format("%.0f kg / %.0f l", r.waga / 1000, (r.objetosc or 0) / 1000)) end
    pole("zdrowie", r.zdrowie)
    pole("szereg", r.szereg)
    for _, b in ipairs(r.bronie or {}) do pole("bron", b.nazwa .. "  (" .. b.reka .. " reka)") end
    if r.splugawiony then pole("splugawiony", "tak") end
    if r.najemnik then
      pole("postepy", string.format("%s (%d/%d)", r.postepy or "?", r.postepyWartosc or 0, r.postepyMax or 0))
    end
    cecho(string.format("\n    <grey>(%d linii, zamkniete przez: %s)<reset>\n", #linie, powod))
  end,
}

-- ===========================================================================
-- Nasluch SAMEJ tabelki statystyk broni
-- ===========================================================================
-- Gra potrafi przyslac te tabelke osobno od reszty "ocen" - wtedy nie miesci
-- sie w tamtym bloku i bron zapisalaby sie z zerami. Lapiemy ja wiec drugi
-- raz, niezaleznie, i zszywamy z przedmiotem po stronie wl.zbrojownia
-- (dziala w obie strony: statystyki moga przyjsc przed przedmiotem lub po).
--
-- Gdy tabelka mimo wszystko zmiescila sie w glownym bloku, ten nasluch tez
-- ja zlapie i zapisze te same liczby jeszcze raz. To nie szkodzi - zapis
-- jest po kluczu, wiec idempotentny.

wl.blok.nasluchuj{
  nazwa = "ocen-staty",
  od = { "regex", "^[> ]*Wywazenie:" },
  probka = "Wywazenie: przyzwoicie wywazony [6/14]      Skutecznosc: malo skuteczny [5/14]",
  koniec = false, restart = true, bezczynnoscMs = CISZA_MS, limit = 12,
  gotowe = function(linie, powod)
    local dane = wl.ocen.statystykiBroni(linie)
    if not dane then return end
    local wynik = zb.uzupelnijStatystyki(dane)
    if podglad.wlaczony then
      wl.info(string.format("statystyki broni (%d pozycji, suma %s): %s",
        dane.ile, tostring(dane.suma or "?"),
        wynik == "dopiete" and "dopiete do ostatnio ocenionego przedmiotu"
          or (wynik == "odlozone" and "odlozone - czekam na przedmiot" or "pominiete")))
    end
  end,
}

-- ===========================================================================
-- Komendy
-- ===========================================================================

local RODZAJE = { bronie = "bron", bron = "bron", zbroje = "zbroja", zbroja = "zbroja",
                  bizuteria = "bizuteria", inne = "inne" }

-- "1 trafienie", "2 trafienia", "5 trafien" - polski liczebnik.
local function trafienia(n)
  if n == 1 then return "1 trafienie" end
  local dziesiatki, jednosci = n % 100, n % 10
  if jednosci >= 2 and jednosci <= 4 and not (dziesiatki >= 12 and dziesiatki <= 14) then
    return n .. " trafienia"
  end
  return n .. " trafien"
end

local function komendaZb(arg)
  arg = wl.txt.trim(arg or "")

  if arg == "" then
    local p = zb.podsumowanie()
    wl.info("zbrojownia: " .. p.razem .. " przedmiotow")
    for rodzaj, ile in pairs(p.wg) do
      cecho(string.format("\n    %-12s %d", rodzaj, ile))
    end
    -- Uwaga: w cecho NIE wolno pisac <fraza> - Mudlet uzna to za znacznik
    -- koloru i wytnie razem z trescia. Stad nawiasy kwadratowe.
    cecho("\n    <grey>zb [slowo]     szukaj po nazwie (znosi polska odmiane)<reset>")
    cecho("\n    <grey>zb bronie      zb zbroje      zb bizuteria<reset>")
    cecho("\n    <grey>zb ? [slowo]   pelne szczegoly + gdzie znaleziono<reset>")
    cecho("\n    <grey>zb wyczysc     kasuje cala baze (pyta o potwierdzenie)<reset>\n")
    return
  end

  -- Czyszczenie bazy. Przydaje sie, gdy wpisy powstaly na zepsutym rozbiorze
  -- (np. blok sklejony z poprzednim) - ponowna ocena naprawia pojedynczy wpis,
  -- ale nie usunie takiego, ktory trafil tam pod bledna nazwa.
  if wl.txt.norm(arg) == "wyczysc" then
    local p = zb.podsumowanie()
    wl.info("zbrojownia: to skasuje <red>" .. p.razem .. "<reset> przedmiotow "
            .. "i wszystkie znaleziska.")
    cecho("\n    potwierdz komenda: <cyan>zb wyczysc tak<reset>\n")
    return
  end
  if wl.txt.norm(arg) == "wyczysc tak" then
    local ile = zb.przedmioty:usun({})
    local ileZ = zb.znaleziska:usun({})
    wl.info("zbrojownia wyczyszczona: " .. ile .. " przedmiotow, " .. ileZ .. " znalezisk")
    return
  end

  local szczegoly = arg:match("^%?%s*(.+)$")
  if szczegoly then
    local lista = zb.szukaj(szczegoly)
    if #lista == 0 then
      wl.info("zbrojownia: nic nie pasuje do " .. string.format("%q", szczegoly))
    else
      wypiszSzczegoly(lista[1])
      if #lista > 1 then
        cecho("    <grey>(pasowalo takze " .. (#lista - 1) .. " innych - wpisz <cyan>zb "
              .. szczegoly .. "<grey> zeby zobaczyc liste)<reset>\n")
      end
    end
    return
  end

  local rodzaj = RODZAJE[wl.txt.norm(arg)]
  local lista = rodzaj and zb.szukaj("", rodzaj) or zb.szukaj(arg)

  if #lista == 0 then
    wl.info("zbrojownia: nic nie pasuje do " .. string.format("%q", arg))
    return
  end
  wl.info("zbrojownia: " .. trafienia(#lista) .. " dla " .. string.format("%q", arg))
  wypiszListe(lista)
end

local function alias(regex, probka, fn)
  if wl.checkConflicts{ regex = regex, sample = probka } then
    wl.remember("aliases", tempAlias(regex, fn))
  end
end

alias("^zb$", "zb", function() komendaZb("") end)
alias("^zb (.+)$", "zb szabla", function() komendaZb(matches[2]) end)

alias("^wl ocen surowe$", "wl ocen surowe", function()
  podglad.surowe = not podglad.surowe
  if podglad.surowe then
    wl.info("podglad SUROWYCH linii <green>WLACZONY<reset> - przy kazdym 'ocen' wypisze "
            .. "dokladnie te linie, ktore zlapal blok, z numerami i pustymi liniami.")
    wl.info("to jest narzedzie do zglaszania bledow: wklej mi ten wydruk.")
  else
    wl.info("podglad surowych linii wylaczony")
  end
end)

alias("^wl ocen$", "wl ocen", function()
  podglad.wlaczony = not podglad.wlaczony
  if podglad.wlaczony then
    wl.info("podglad rozbioru 'ocen' <green>WLACZONY<reset> - pokaze wszystko, co wyciagnie z bloku.")
    wl.info("zapis do bazy dziala <yellow>zawsze<reset>, niezaleznie od tego przelacznika.")
  else
    wl.info("podglad rozbioru wylaczony (blokow w tej sesji: " .. podglad.licznik .. ")")
  end
end)

end
