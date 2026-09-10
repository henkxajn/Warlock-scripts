-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/Magia rzucanie
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/warlock/Magia rzucanie/koncentracja",
  name = "koncentracja",
  active = true,
  patterns = {
    { "regex",    "(.+) zaczyna miarowo oddychac, czujesz bijaca od (niego|niej) fale spokoju i gromadzacej sie mocy.$" },
    { "substring", "Oddalasz sie myslami, pograzajac umysl w glebokiej koncentracji." },
    { "regex",    "^Miarowo oddychasz, a fala spokoju zalewa twe mysli. Czujesz narastajaca w sobie moc, twoj umysl jest wyciszony a ty jestes w pelni skoncentrowan(y|a|e). Nic nie rozprasza juz twej uwagi.$" },
    { "regex",    "(.+) odcina swoj umysl od wszelkich bodzcow i pograza sie w glebokiej modlitwie.$" },
    { "substring", "koncentruje sie i zaczyna powtarzac jakas cicha mantre." },
    { "regex",    "(.+) koncentruje swoje moce\\." },
  },
  code = function()
trigger_magia_koncentracja_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Magia rzucanie/koncentracja/oddychasz",
  name = "oddychasz",
  active = true,
  patterns = {
    { "substring", "Nic nie rozprasza juz twej uwagi." },
    { "substring", "Osiagasz stan naboznego skupienia niezbedny do odprawienia modlitwy." },
  },
  highlight  = { fg = "#55aaff", bg = "#000000" },
  parents = {
    { name = "koncentracja", patterns = {
      { "regex",    "(.+) zaczyna miarowo oddychac, czujesz bijaca od (niego|niej) fale spokoju i gromadzacej sie mocy.$" },
      { "substring", "Oddalasz sie myslami, pograzajac umysl w glebokiej koncentracji." },
      { "regex",    "^Miarowo oddychasz, a fala spokoju zalewa twe mysli. Czujesz narastajaca w sobie moc, twoj umysl jest wyciszony a ty jestes w pelni skoncentrowan(y|a|e). Nic nie rozprasza juz twej uwagi.$" },
      { "regex",    "(.+) odcina swoj umysl od wszelkich bodzcow i pograza sie w glebokiej modlitwie.$" },
      { "substring", "koncentruje sie i zaczyna powtarzac jakas cicha mantre." },
      { "regex",    "(.+) koncentruje swoje moce\\." },
    } },
  },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Magia rzucanie/brak_koncentracji",
  name = "brak_koncentracji",
  active = true,
  patterns = {
    { "regex",    "^Nie jestes skoncentrowan(y|a|e)." },
    { "substring", "Nie udaje ci sie skoncentrowac nad zakleciem." },
    { "regex",    "Nie udaje ci sie dostatecznie skoncentrowac.$" },
  },
  highlight  = { fg = "#ffa200", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Magia rzucanie/wyciszony",
  name = "wyciszony",
  active = true,
  patterns = {
    { "substring", "Wyciszasz umysl. Mozesz sie ponownie skoncentrowac." },
  },
  code = function()
trigger_magia_wyciszony_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Magia rzucanie/cooldown",
  name = "cooldown",
  active = true,
  patterns = {
    { "substring", "Ochlon, zanim ponownie sie skoncentrujesz." },
    { "substring", "Jeszcze nie jestes gotowy aby ponownie uzyc tego zaklecia." },
  },
  highlight  = { fg = "#ffa200", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Magia rzucanie/porazka_czarowania",
  name = "porazka_czarowania",
  active = true,
  patterns = {
    { "substring", "Probujesz opanowac zaklecie, ale masz zbyt male umiejetnosci, by temu sprostac." },
    { "regex",    "Jestes zbyt oslabion(y|a|e) mentalnie, aby stworzyc jakakolwiek rune." },
  },
  code = function()
trigger_magia_porazka_czarowania_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Magia rzucanie/mozliwy_ponownie",
  name = "mozliwy_ponownie",
  active = true,
  patterns = {
    { "regex",    "Mozesz sie ponownie skoncentrowac nad (zakleciem|runa) (.+)." },
  },
  code = function()
trigger_magia_mozliwy_ponownie_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Magia rzucanie/dekoncentracja",
  name = "dekoncentracja",
  active = true,
  patterns = {
    { "regex",    "(.+) dekoncentruje sie.$" },
    { "exact",    "Dekoncentrujesz sie." },
  },
  highlight  = { fg = "#ffa200", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Magia rzucanie/poczatek_czarowania",
  name = "poczatek_czarowania",
  active = true,
  patterns = {
    { "substring", "Bierzesz gleboki oddech, probujac skoncentrowac sie i wyciszyc swoj umysl." },
    { "substring", "unosi do gory rece i koncentruje sie nad modlitwa." },
    { "substring", "Unosisz do gory rece i koncentrujesz sie nad modlitwa." },
    { "substring", "bierze gleboki oddech, probujac skoncentrowac sie i wyciszyc swoj umysl." },
    { "substring", "inkantuje slowa zaklecia." },
    { "substring", "Powtarzajac cicho ezoteryczna mantre, koncentrujesz sie na zrodlach wewnetrznej sily swojego umyslu." },
  },
  highlight  = { fg = "#55aaff", bg = "#000000" },
  code = function() end,
}


end
