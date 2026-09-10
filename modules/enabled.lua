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

  -- "przyklad.lua",

}
