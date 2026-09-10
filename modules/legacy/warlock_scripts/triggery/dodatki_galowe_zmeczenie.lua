-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/Dodatki Galowe/Zmeczenie
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie [10/10]",
  name = "Zmeczenie [10/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes w pelni wypoczety." },
  },
  matchAll   = true,
  code = function()
replaceLine("Jestes w pelni wypoczety. [10/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie Kobieta [10/10]",
  name = "Zmeczenie Kobieta [10/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes w pelni wypoczeta." },
  },
  matchAll   = true,
  code = function()
replaceLine("Jestes w pelni wypoczeta. [10/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie [9/10]",
  name = "Zmeczenie [9/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes wypoczety." },
  },
  matchAll   = true,
  code = function()
replaceLine("Jestes wypoczety. [9/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie Kobieta[9/10]",
  name = "Zmeczenie Kobieta[9/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes wypoczeta." },
  },
  matchAll   = true,
  code = function()
replaceLine("Jestes wypoczeta. [9/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie [8/10]",
  name = "Zmeczenie [8/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes troche zmeczony." },
  },
  matchAll   = true,
  code = function()
replaceLine("Jestes troche zmeczony. [8/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie Kobieta[8/10]",
  name = "Zmeczenie Kobieta[8/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes troche zmeczona." },
  },
  matchAll   = true,
  code = function()
replaceLine("Jestes troche zmeczona. [8/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie [7/10]",
  name = "Zmeczenie [7/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes zmeczony." },
  },
  matchAll   = true,
  code = function()
replaceLine("Jestes zmeczony. [7/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie Kobieta[7/10]",
  name = "Zmeczenie Kobieta[7/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes zmeczona." },
  },
  matchAll   = true,
  code = function()
replaceLine("Jestes zmeczona. [7/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie [6/10]",
  name = "Zmeczenie [6/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes bardzo zmeczony." },
  },
  matchAll   = true,
  code = function()
replaceLine("Jestes bardzo zmeczony. [6/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie Kobieta[6/10]",
  name = "Zmeczenie Kobieta[6/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes bardzo zmeczona." },
  },
  matchAll   = true,
  code = function()
replaceLine("Jestes bardzo zmeczona. [6/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie [5/10]",
  name = "Zmeczenie [5/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes nieco wyczerpany.$" },
  },
  code = function()
replaceLine("Jestes nieco wyczerpany. [5/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie Kobieta[5/10]",
  name = "Zmeczenie Kobieta[5/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes nieco wyczerpana.$" },
  },
  code = function()
replaceLine("Jestes nieco wyczerpana. [5/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie [4/10]",
  name = "Zmeczenie [4/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes wyczerpany.$" },
  },
  code = function()
replaceLine("Jestes wyczerpany. [4/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie Kobieta[4/10]",
  name = "Zmeczenie Kobieta[4/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes wyczerpana.$" },
  },
  code = function()
replaceLine("Jestes wyczerpana. [4/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie [3/10]",
  name = "Zmeczenie [3/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes bardzo wyczerpany.$" },
  },
  code = function()
replaceLine("Jestes bardzo wyczerpany. [3/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie Kobieta[3/10]",
  name = "Zmeczenie Kobieta[3/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes bardzo wyczerpana.$" },
  },
  code = function()
replaceLine("Jestes bardzo wyczerpana. [3/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie [2/10]",
  name = "Zmeczenie [2/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes wycienczony.$" },
  },
  code = function()
replaceLine("Jestes wycienczony. [2/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie Kobieta[2/10]",
  name = "Zmeczenie Kobieta[2/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes wycienczona.$" },
  },
  code = function()
replaceLine("Jestes wycienczona. [2/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie [1/10]",
  name = "Zmeczenie [1/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes calkowicie wycienczony.$" },
  },
  code = function()
replaceLine("Jestes calkowicie wycienczony. [1/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Zmeczenie Kobieta[1/10]",
  name = "Zmeczenie Kobieta[1/10]",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Jestes calkowicie wycienczona.$" },
  },
  code = function()
replaceLine("Jestes calkowicie wycienczona. [1/10]")
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Kolor 5/5",
  name = "Kolor 5/5",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "(w pelni wypoczet(y|a).)" },
    { "regex",    "(wypoczet(y|a).)" },
  },
  matchAll   = true,
  highlight  = { fg = "#00ff00", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Kolor 4/5",
  name = "Kolor 4/5",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "(troche zmeczon(y|a).)" },
    { "regex",    "(zmeczon(y|a).)" },
  },
  matchAll   = true,
  highlight  = { fg = "#aaff00", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Kolor 2/5",
  name = "Kolor 2/5",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "(bardzo wyczerpan(y|a).)" },
    { "regex",    "(wyczerpan(y|a).)" },
  },
  highlight  = { fg = "#aa5500", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Kolor 3/5",
  name = "Kolor 3/5",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "(bardzo zmeczon(y|a).)" },
    { "regex",    "(nieco wyczerpan(y|a).)" },
  },
  highlight  = { fg = "#ffaa00", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Zmeczenie/Kolor 1/5",
  name = "Kolor 1/5",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "(calkowicie wycienczon(y|a).)" },
    { "regex",    "(wycienczon(y|a).)" },
  },
  highlight  = { fg = "#ff0000", bg = "#000000" },
  code = function() end,
}


end
