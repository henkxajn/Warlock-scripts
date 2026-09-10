-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/Chodzik
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.alias{
  path = "/warlock_scripts/warlock/Chodzik/opoz",
  name = "opoz",
  active = true,
  regex = "^/opoz (.*)$",
  code = function()
alias_opoz_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/Chodzik/chodzik_stop",
  name = "chodzik_stop",
  active = true,
  regex = "^/stop$",
  code = function()
alias_chodzik_stop_func()
  end,
}


end
