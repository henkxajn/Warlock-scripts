-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/Mowienie/mowa
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/warlock/Mowienie/mowa/mowienie",
  name = "mowienie",
  active = true,
  patterns = {
    { "regex",    "(.+) (mamrocze|mowi|dudni|szepce|szelesci|skrzeczy|warczy|zawodzi|spiewa|pomrukuje|piszczy|bulgocze|krzyczy|wrzeszczy|szepcze|mruczy|syczy|huczy|charczy|grzmi|nuci)()( do (.+)|): (.+)" },
    { "regex",    "(.+) (mamrocze|mowi|dudni|szepce|szelesci|skrzeczy|warczy|zawodzi|spiewa|pomrukuje|piszczy|bulgocze|krzyczy|wrzeszczy|szepcze|mruczy|syczy|huczy|charczy|grzmi|nuci)( .*?|)( do (.+)|): (.+)" },
  },
  code = function()
trigger_mowienie_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Mowienie/mowa/ja mowie",
  name = "ja mowie",
  active = true,
  patterns = {
    { "regex",    "^(Mowisz|Krzyczysz|Wrzeszczysz|Szepczesz)( .*?|)( do (.+)|): (.+)" },
  },
  code = function()
trigger_ja_mowie_func()
  end,
}


end
