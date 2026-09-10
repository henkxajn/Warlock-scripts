-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/Manewry
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.alias{
  path = "/warlock_scripts/warlock/Manewry/zabij po symbolu",
  name = "zabij po symbolu",
  active = true,
  regex = "^/z (.*)",
  code = function()
zabij_po_symbolu()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/Manewry/zaslon po symbolu",
  name = "zaslon po symbolu",
  active = true,
  regex = "^/zas (.*)",
  code = function()
zaslon_po_symbolu()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/Manewry/wycofka za symbol",
  name = "wycofka za symbol",
  active = true,
  regex = "^/wyc (.*)",
  code = function()
wycofka_po_symbolu()
  end,
}


end
