-- ---------------------------------------------------------------------------
-- modules/enabled.lua - lista NOWYCH modulow do zaladowania.
--
-- Sciezki wzgledem katalogu modules/. Kolejnosc ma znaczenie: modul moze
-- korzystac z rzeczy zdefiniowanych przez wczesniejszy.
--
-- Kazdy modul to plik, ktory ZWRACA funkcje przyjmujaca wl:
--
--     return function(wl)
--       if wl.checkConflicts{ regex = "^/cos$" } then
--         wl.remember("aliases", tempAlias("^/cos$", function()
--           wl.info("dziala")
--         end))
--       end
--     end
--
-- Wzorzec startowy: modules/przyklad.lua (wylaczony, do skopiowania).
--
-- WAZNE: nowe rzeczy rejestruj zawsze przez wl.remember(...), inaczej nie
-- zostana posprzatane przy przeladowaniu i zrobia sie duplikaty.
-- ---------------------------------------------------------------------------

return {

  -- Fundament (krok 2 planu). Kolejnosc ma znaczenie: baza i bloki korzystaja
  -- z wl.txt. Same nie robia nic widocznego w grze poza trzema aliasami
  -- diagnostycznymi: "wl baza", "wl baza test", "wl bloki".
  "wspolne/narzedzia.lua",   -- wl.txt   - trim, clean, norm, split...
  "wspolne/baza.lua",        -- wl.baza  - trwaly zapis nad db: Mudleta
  "wspolne/bloki.lua",       -- wl.blok  - przechwytywanie wieloliniowych blokow

  -- Wiedza o grze (krok 2b planu).
  "wiedza/skale.lua",         -- wl.skale      - slowa Warlocka na liczby (gra NIE podaje liczb)
  "wiedza/ocen.lua",          -- wl.ocen       - rozbior "ocen" (czyste funkcje, zero triggerow)
  "wiedza/lup.lua",           -- wl.lup        - rozbior komunikatow o lupie
  "wiedza/widok.lua",         -- wl.widok      - ramki, paski, tabele w ASCII
  "wiedza/zbrojownia.lua",    -- wl.zbrojownia - baza przedmiotow + szukanie
  "wiedza/zbrojownia_ui.lua", -- nasluch "ocen" -> baza, oraz komenda "zb"

  -- Kolorowanie linii, ktore nie powinny umknac. Nic nie wysyla do gry -
  -- czyta linie i zmienia jej kolor. W grze: "wl alarmy".
  "alarmy.lua",

  -- Kolory czarow i modlitw: gradient czerwieni wg sily uderzenia lancy,
  -- blekity na leczeniu. Nic nie wysyla do gry. W grze: "wl magia".
  "magia.lua",

  -- Spis komend. MUSI byc ostatni: czyta wl.komendy, ktore wypelniaja
  -- wszystkie wczesniejsze moduly przez wl.komenda{...}. W grze: "indra-pomoc".
  "pomoc.lua",

  -- "przyklad.lua",

}
