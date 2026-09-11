-- ---------------------------------------------------------------------------
-- modules/wiedza/ocen_podglad.lua - podglad rozbioru "ocen" w grze.
--
-- NIC NIE ZAPISUJE. Lapie blok, rozbiera go przez wl.ocen i wypisuje, co z
-- niego wyszlo. Jest po to, zeby sprawdzic na zywym Warlocku trzy rzeczy,
-- ktorych nie da sie sprawdzic w testach:
--
--   1. czy trigger zbierajacy dostaje takze LINIE PUSTE (a puste linie stoja
--      w srodku bloku "ocen", wiec bez nich rozbior sie rozjedzie),
--   2. czy domkniecie po ciszy trafia we wlasciwy moment,
--   3. czy rozbior dziala na przedmiotach, ktorych nie bylo w logu.
--
-- Wlaczanie i wylaczanie:  wl ocen
--
-- Dopiero kiedy to przejdzie, ma sens podpiecie zapisu do bazy (zbrojownia).
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.ocen, "modules/wiedza/ocen_podglad.lua wymaga wl.ocen")
assert(wl.blok, "modules/wiedza/ocen_podglad.lua wymaga wl.blok")

local podglad = { wlaczony = false, ostatni = nil, licznik = 0 }
wl.ocenPodglad = podglad

-- ===========================================================================
-- Wypisywanie
-- ===========================================================================

local function pole(etykieta, wartosc)
  if wartosc == nil or wartosc == "" then return end
  cecho(string.format("\n    <grey>%-14s<reset>%s", etykieta, tostring(wartosc)))
end

local function pokazPrzedmiot(r)
  cecho("\n<DeepSkyBlue>(ocen)<reset> <yellow>" .. r.nazwa .. "<reset>")
  pole("rodzaj", r.rodzaj)
  if r.stanWartosc then
    pole("stan", string.format("%s [%d/%d]", r.stan or "?", r.stanWartosc, r.stanMax or 0))
  else
    pole("stan", r.stan)
  end
  pole("dopasowanie", r.dopasowanie)
  if r.waga then
    pole("waga / obj.", string.format("%d g  /  %d ml", r.waga, r.objetosc or 0))
  end
  if r.wartosc then
    pole("wartosc", string.format("%s  (%d md)", wl.ocen.miedzNaTekst(r.wartosc), r.wartosc))
  else
    pole("wartosc", r.wartoscOpis)
  end
  pole("zuzycie", (r.okres or "?") .. (r.okresZakres and ("  [" .. r.okresZakres .. "]") or ""))
  pole("poswiata", r.poswiata)
  pole("reka", r.reka)
  pole("zbroja", r.typZbroi and (r.typZbroi .. " -> " .. (r.zakladaNa or "?")) or nil)
  pole("ochrona", r.ochrona)
  pole("sloty", r.slotyBizuterii)
  if r.unikalny then pole("unikat", "tak") end

  if r.suma then
    cecho(string.format("\n    <grey>%-14s<reset>suma %d", "statystyki", r.suma))
    for _, n in ipairs({ "Wywazenie", "Skutecznosc", "Parowanie", "Szybkosc", "Obrazenia krytyczne" }) do
      local s = r.statystyki[n]
      if s then
        cecho(string.format("\n      %-22s %-26s %d/%d", n, s.opis, s.wartosc, s.max))
      end
    end
    -- Gdyby gra podala statystyke, ktorej nie znamy z nazwy - pokaz ja tez.
    for n, s in pairs(r.statystyki) do
      if n ~= "Wywazenie" and n ~= "Skutecznosc" and n ~= "Parowanie"
         and n ~= "Szybkosc" and n ~= "Obrazenia krytyczne" then
        cecho(string.format("\n      <orange>%-22s %-26s %d/%d  (nieznana)<reset>",
                            n, s.opis, s.wartosc, s.max))
      end
    end
  end

  if r.efekty and #r.efekty > 0 then
    cecho(string.format("\n    <grey>%-14s<reset>EFEKTY %s", "efekty", r.efektyRodzaj or "?"))
    for _, e in ipairs(r.efekty) do
      cecho(string.format("\n      [ %-3s ] %s", e.znak, e.co))
    end
  end
  cecho("\n")
end

local function pokazMoba(r)
  cecho("\n<DeepSkyBlue>(ocen)<reset> <yellow>" .. (r.nazwa or "?") .. "<reset>")
  pole("celownik", r.celownik)
  if r.waga then
    pole("waga / obj.", string.format("%.1f kg  /  %.1f l", r.waga / 1000, (r.objetosc or 0) / 1000))
  end
  pole("zdrowie", r.zdrowie)
  pole("wzrost", r.wzrost)
  pole("szereg", r.szereg)
  pole("bron", r.bron)
  if r.splugawiony then pole("splugawiony", "tak") end
  if r.najemnik then
    pole("postepy", string.format("%s (%d/%d)", r.postepy or "?",
                                  r.postepyWartosc or 0, r.postepyMax or 0))
  end
  cecho("\n")
end

-- ===========================================================================
-- Nasluch
-- ===========================================================================
-- koniec = false, bo w "ocen" nie ma linii, ktora zawsze konczy blok.
-- Zamyka go cisza albo start nastepnego (restart = true).

local function obsluga(rozbior, pokaz, etykieta)
  return function(linie, powod)
    podglad.licznik = podglad.licznik + 1
    if not podglad.wlaczony then return end

    local r, err = rozbior(linie)
    podglad.ostatni = r or linie

    if not r then
      wl.warn(etykieta .. ": nie umiem rozebrac tego bloku (" .. tostring(err) .. ")")
      cecho("\n    <grey>surowe linie (" .. #linie .. "), powod zamkniecia: " .. powod .. "<reset>")
      for i, l in ipairs(linie) do
        cecho(string.format("\n      %2d| %s", i, l == "" and "<grey>(pusta)<reset>" or l))
      end
      cecho("\n")
      return
    end
    pokaz(r)
    cecho(string.format("    <grey>(%d linii, zamkniete przez: %s)<reset>\n", #linie, powod))
  end
end

wl.blok.nasluchuj{
  nazwa = "ocen-przedmiot",
  od = { "begin", "Starannie oceniasz " },
  probka = "Starannie oceniasz stalowy dlugi splugawiony miecz otoczony nikla teczowa poswiata.",
  koniec = false,
  restart = true,
  bezczynnoscMs = 400,
  limit = 80,
  gotowe = obsluga(wl.ocen.przedmiot, pokazPrzedmiot, "ocen-przedmiot"),
}

wl.blok.nasluchuj{
  nazwa = "ocen-mob",
  od = { "begin", "Przygladasz sie z bliska " },
  probka = "Przygladasz sie z bliska garbatemu dlugorekiemu goblinowi.",
  koniec = false,
  restart = true,
  bezczynnoscMs = 400,
  limit = 80,
  gotowe = obsluga(wl.ocen.mob, pokazMoba, "ocen-mob"),
}

-- ===========================================================================
-- Przelacznik
-- ===========================================================================

if wl.checkConflicts{ regex = "^wl ocen$", sample = "wl ocen" } then
  wl.remember("aliases", tempAlias("^wl ocen$", function()
    podglad.wlaczony = not podglad.wlaczony
    if podglad.wlaczony then
      wl.info("podglad rozbioru 'ocen' <green>WLACZONY<reset>. Wpisz w grze np. "
              .. "<cyan>ocen miecz<reset> albo <cyan>ocen goblina<reset>.")
      wl.info("nic nie jest zapisywane - to tylko podglad. Wylaczysz tym samym <cyan>wl ocen<reset>.")
    else
      wl.info("podglad rozbioru 'ocen' wylaczony (przechwyconych blokow w tej sesji: "
              .. podglad.licznik .. ")")
    end
  end))
end

end
