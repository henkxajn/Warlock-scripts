-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/Kontenery
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.alias{
  path = "/warlock_scripts/warlock/Kontenery/cont_reset",
  name = "cont_reset",
  active = true,
  regex = "^/cont_reset$",
  code = function()
function deleteSaveFile(cont)
  --display(cont.name)
  cont:deleteSaveFile()
end

Adjustable.Container:doAll(deleteSaveFile)
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/Kontenery/cont_show_all",
  name = "cont_show_all",
  active = true,
  regex = "^/cont_show_all$",
  code = function()
alias_cont_show_all_func()
  end,
}


end
