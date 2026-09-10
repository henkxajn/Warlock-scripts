-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/Druzyna
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/warlock/Druzyna/zaprasza",
  name = "zaprasza",
  active = true,
  patterns = {
    { "regex",    "(.+) zaprasza (.+) do swojej druzyny\\.$" },
    { "regex",    "^()Zapraszasz (.+) do druzyny\\.$" },
  },
  code = function()
trigger_druzyna_zaprasza_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Druzyna/dolacza",
  name = "dolacza",
  active = true,
  patterns = {
    { "regex",    "(.+) dolacza do druzyny (.+)\\.$" },
    { "regex",    "(.+) dolacza do (twojej) druzyny\\.$" },
  },
  code = function()
trigger_druzyna_dolacza_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Druzyna/ja dolaczam",
  name = "ja dolaczam",
  active = true,
  patterns = {
    { "regex",    "^Dolaczasz do druzyny (.+)\\.$" },
  },
  code = function()
trigger_druzyna_ja_dolaczam_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Druzyna/porzucanie",
  name = "porzucanie",
  active = true,
  patterns = {
    { "begin",    "Porzucasz swoja druzyne." },
    { "regex",    "(.+) porzuca twoja druzyne\\.$" },
    { "regex",    "(.+) porzuca druzyne (.+)\\.$" },
    { "begin",    "Porzucasz druzyne, ktorej przewodziles." },
  },
  code = function()
trigger_druzyna_porzucanie_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Druzyna/brak_druzyny",
  name = "brak_druzyny",
  active = true,
  patterns = {
    { "begin",    "Nie jestes aktualnie w zadnej druzynie." },
    { "begin",    "Nie jestes czlonkiem zadnej druzyny." },
  },
  highlight  = { fg = "#55aa00", bg = "#000000" },
  code = function()
trigger_druzyna_brak_druzyny_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Druzyna/opis_druzyny/dowodca/opis_szereg_wspolne_i_dalsze",
  name = "opis_szereg_wspolne_i_dalsze",
  active = true,
  patterns = {
    { "regex",    "(W|w ktorej w) (.+?) szeregu(, oprocz ciebie,|) (stoi|stoja) (.+?)\\." },
  },
  matchAll   = true,
  code = function()
trigger_opis_szereg_wspolne_i_dalsze_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Druzyna/opis_druzyny/dowodca/opis_szereg_samotnie",
  name = "opis_szereg_samotnie",
  active = true,
  patterns = {
    { "regex",    "stojac (samotnie) w (.+?) szeregu\\." },
  },
  code = function()
trigger_opis_szereg_samotnie_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Druzyna/opis_druzyny/czlonek/moj_szereg",
  name = "moj_szereg",
  active = true,
  patterns = {
    { "regex",    "Stoisz(, razem (z|ze) (.+?),| ()(samotnie)) w (.+?) szeregu\\." },
  },
  matchAll   = true,
  code = function()
trigger_druzyna_moj_szereg_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Druzyna/opis_druzyny/czlonek/szereg_nie_moj",
  name = "szereg_nie_moj",
  active = true,
  patterns = {
    { "regex",    "W (.+?) szeregu sto(i|ja) (.+?)\\." },
  },
  code = function()
trigger_druzyna_szereg_nie_moj_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Druzyna/przejscia",
  name = "przejscia",
  active = true,
  patterns = {
    { "regex",    "(.+) przechodzi do (.+) szeregu druzyny, chowajac sie za (.+)\\." },
    { "regex",    "(.+) przechodzi do (.+) szeregu druzyny\\." },
  },
  code = function()
trigger_druzyna_przejscia_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Druzyna/rozwiazuje",
  name = "rozwiazuje",
  active = true,
  patterns = {
    { "regex",    "(.+) rozwiazuje druzyne." },
  },
  code = function()
trigger_druzyna_rozwiazuje_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Druzyna/przedstawia",
  name = "przedstawia",
  active = true,
  patterns = {
    { "regex",    "(.+) przedstawia sie jako:" },
  },
  lineDelta  = 1,
  code = function()
trigger_druzyna_przedstawia_func()
  end,
}


end
