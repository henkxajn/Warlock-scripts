-- ---------------------------------------------------------------------------
-- modules/wiedza/skale.lua - slowa Warlocka przelozone na liczby (wl.skale).
--
-- DLACZEGO TO W OGOLE ISTNIEJE. Gra NIE podaje liczb. Mowi prozą:
--
--     Jest on przyzwoicie wywazony i malo skuteczny, dodatkowo wyjatkowo zle
--     nadaje sie do parowania ciosow, a jej konstrukcja sprawia, ze kiepsko
--     nadaje sie do zadawania trafien krytycznych i wydaje ci sie ze mozna
--     nim w miare szybko wyprowadzac ataki.
--
-- To, co widac na ekranie jako tabelka z "[6/14]" i "Suma: 11", dorabiaja
-- SKRYPTY: paczka warlock_scripts (triggers/ekwipunek.lua, funkcje
-- ocena_broni_func i poziom_zuzycia_func) oraz wlasny skrypt uzytkownika
-- efekty_new.lua. Robia to przez deleteLine() + cecho(), a echo nie przechodzi
-- przez triggery - wiec nasz zestaw widzi WYLACZNIE oryginalna proze.
--
-- Pierwszy log, ktory dostalem, byl wklejka z EKRANU, czyli tekstem juz
-- przerobionym. Stad testy przechodzily, a w grze nic nie dzialalo.
--
-- Skale ponizej sa przepisane 1:1 z tamtych skryptow, celowo: dzieki temu
-- nasze liczby zgadzaja sie z tym, co uzytkownik widzi w swojej tabelce.
-- Zrodla:
--   warlock_scripts/triggers/ekwipunek.lua  - wywazenie, skutecznosc,
--                                             parowanie, kryty, szybkosc,
--                                             zniszczenie, przetrwanie
--   user/scripts/efekty_new.lua             - sila efektow (ITEM_EFFECT_LEVELS)
-- ---------------------------------------------------------------------------

return function(wl)

local s = {}
wl.skale = s

-- ===========================================================================
-- Wywazenie i skutecznosc - po 14 stopni, w dwoch rodzajach gramatycznych
-- ===========================================================================
-- Gra odmienia przez rodzaj przedmiotu: "miecz jest wywazonY", ale
-- "szabla jest wywazonA". Trzymamy oba warianty w jednej tablicy - koncowka
-- i tak jest czescia klucza, wiec nie ma kolizji.

local function drabina(lista, koncowki)
  local out = {}
  for i, slowo in ipairs(lista) do
    for _, k in ipairs(koncowki) do
      out[(slowo .. k):gsub("%s+$", "")] = i
    end
  end
  return out
end

s.wywazenie = drabina({
  "wyjatkowo zle wywazon", "bardzo zle wywazon", "zle wywazon",
  "bardzo kiepsko wywazon", "kiepsko wywazon", "przyzwoicie wywazon",
  "srednio wywazon", "niezle wywazon", "dosc dobrze wywazon",
  "dobrze wywazon", "bardzo dobrze wywazon", "doskonale wywazon",
  "perfekcyjnie wywazon", "genialnie wywazon",
}, { "y", "a", "e" })

s.skutecznosc = drabina({
  "kompletnie nieskuteczn", "strasznie nieskuteczn", "bardzo nieskuteczn",
  "raczej nieskuteczn", "malo skuteczn", "niezbyt skuteczn",
  "raczej skuteczn", "dosyc skuteczn", "calkiem skuteczn",
  "bardzo skuteczn", "niezwykle skuteczn", "wyjatkowo skuteczn",
  "zabojczo skuteczn", "fantastycznie skuteczn",
}, { "y", "a", "e" })

-- ===========================================================================
-- Jedna drabina przyslowkow na 14 stopni
-- ===========================================================================
-- Tej samej uzywa gra dla PAROWANIA, TRAFIEN KRYTYCZNYCH i - co wazne -
-- dla OCHRONY ZBROI ("chroni wyjatkowo zle / przyzwoicie / doskonale").
-- Dzieki temu zbroje da sie wreszcie uszeregowac liczbowo, a nie tylko
-- pokazac slowo tak, jak przyszlo.

s.stopnie = {
  ["wyjatkowo zle"] = 1, ["bardzo zle"] = 2, ["zle"] = 3,
  ["bardzo kiepsko"] = 4, ["kiepsko"] = 5, ["przyzwoicie"] = 6,
  ["srednio"] = 7, ["niezle"] = 8, ["dosc dobrze"] = 9,
  ["dobrze"] = 10, ["bardzo dobrze"] = 11, ["doskonale"] = 12,
  ["perfekcyjnie"] = 13, ["genialnie"] = 14,
}
s.parowanie = s.stopnie
s.kryty = s.stopnie
s.ochrona = s.stopnie

s.szybkosc = {
  ["bardzo powoli"] = 1, ["powoli"] = 2, ["dosc wolno"] = 3,
  ["w miare szybko"] = 4, ["szybko"] = 5, ["bardzo szybko"] = 6,
  ["blyskawicznie"] = 7,
}

-- ===========================================================================
-- Stan zachowania - 10 stopni
-- ===========================================================================
-- Klucz to fragment zdania "Wyglada na to, ze <...>", bez konczacej kropki.

s.zniszczenie = {
  ["moze peknac w kazdej chwili"] = 1,
  ["wymaga natychmiastowej konserwacji"] = 2,
  ["jest w bardzo zlym stanie"] = 3,
  ["jest w zlym stanie"] = 4,
  ["jest poszczerbiony"] = 5, ["jest poszczerbiona"] = 5, ["jest poszczerbione"] = 5,
  ["jest lekko poszczerbiony"] = 6, ["jest lekko poszczerbiona"] = 6,
  ["jest lekko poszczerbione"] = 6,
  ["widac na nim liczne slady walk"] = 7, ["widac na niej liczne slady walk"] = 7,
  ["widac na nim slady walk"] = 8, ["widac na niej slady walk"] = 8,
  ["jest w dobrym stanie"] = 9,
  ["jest w znakomitym stanie"] = 10,
}

-- ===========================================================================
-- Pozostaly okres uzytkowania - 8 stopni, kazdy z widelkami czasu
-- ===========================================================================
-- Klucz to fragment po "moglby/moglaby ci ".

s.przetrwanie = {
  ["jeszcze chwile sluzyc"] = { 1, "0-4h" },
  ["jeszcze krotko sluzyc"] = { 2, "4-12h" },
  ["jeszcze troche sluzyc"] = { 3, "12-18h" },
  ["jeszcze przecietnie dlugo sluzyc"] = { 4, "18-24h" },
  ["jeszcze dlugo sluzyc"] = { 5, "1-3 dni" },
  ["jeszcze bardzo dlugo sluzyc"] = { 6, "3-7 dni" },
  ["jeszcze nieprawdopodobnie dlugo sluzyc"] = { 7, "7+ dni" },
  ["jeszcze nieskonczenie dlugo sluzyc"] = { 8, "PERM" },
  ["wiecznie sluzyc"] = { 8, "PERM" },
}

-- ===========================================================================
-- Sila efektu przedmiotu - 9 stopni
-- ===========================================================================
-- "podnosi nieznacznie obrazenia" -> +2

s.efekt = {
  ["minimalnie"] = 1, ["nieznacznie"] = 2, ["nieco"] = 3,
  ["troche"] = 4, ["zauwazalnie"] = 5, ["sporo"] = 6,
  ["znacznie"] = 7, ["bardzo"] = 8, ["ogromnie"] = 9,
}

-- ===========================================================================
-- Odczyt
-- ===========================================================================

-- Zwraca liczbe albo nil. Nie zgaduje: nieznane slowo to nil, a nie zero -
-- inaczej brak w skali wygladalby jak najgorsza mozliwa ocena.
function s.wartosc(skala, slowo)
  if not slowo then return nil end
  local k = wl.txt.trim(slowo):lower():gsub("%.%s*$", "")
  return skala[k]
end

-- NAJDLUZSZY pasujacy klucz skali na poczatku tekstu.
--
-- Musi byc najdluzszy, bo stopnie na siebie zachodza: "zle" jest poczatkiem
-- "bardzo zle", a "dobrze" poczatkiem "bardzo dobrze". Krotszy klucz trafilby
-- pierwszy i dalby zla ocene - "bardzo dobrze wywazony" wyszedlby jako 10
-- zamiast 11.
--
-- Zwraca: wartosc, dopasowane slowo, reszte tekstu.
function s.zPoczatku(skala, tekst)
  tekst = wl.txt.trim(tekst or ""):lower()
  local najlepszy, ile = nil, 0
  for slowo, wartosc in pairs(skala) do
    if #slowo > ile and tekst:sub(1, #slowo) == slowo then
      local nastepny = tekst:sub(#slowo + 1, #slowo + 1)
      if nastepny == "" or nastepny == " " then
        najlepszy, ile = wartosc, #slowo
      end
    end
  end
  if not najlepszy then return nil end
  return najlepszy, tekst:sub(1, ile), wl.txt.trim(tekst:sub(ile + 1))
end

function s.stopienZPoczatku(tekst)
  return s.zPoczatku(s.stopnie, tekst)
end

s.MAX = {
  wywazenie = 14, skutecznosc = 14, parowanie = 14, kryty = 14,
  ochrona = 14, szybkosc = 7, zniszczenie = 10, przetrwanie = 8, efekt = 9,
}

end
