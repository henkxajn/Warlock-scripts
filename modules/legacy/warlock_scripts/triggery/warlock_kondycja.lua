-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/kondycja
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/warlock/kondycja/moje_cudze_hp",
  name = "moje_cudze_hp",
  active = true,
  patterns = {
    { "regex",    "^((Jestes)|(.+) jest) (fizycznie |)(na skraju smierci|ledwo zyw(y|a|e)|zmasakrowan(y|a|e)|ciezko rann(y|a|e)|w zlym stanie|w zlej kondycji|rann(y|a|e)|poranion(y|a|e)|pokiereszowan(y|a|e)|lekko rann(y|a|e)|poturbowan(y|a|e)|w dobrym stanie|w swietnej kondycji|w pelni zdrow(|a|e))[\\.,]" },
  },
  code = function()
trigger_moje_cudze_hp_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/kondycja/moja_mana",
  name = "moja_mana",
  active = true,
  patterns = {
    { "regex",    "(^Jestes|, zas) mentalnie (u kresu sil|wykonczon(y|a)|wyczerpan(y|a)|w zlej kondycji|bardzo zmeczon(y|a)|zmeczon(y|a)|znuzon(y|a)|oslabion(y|a)|nadwyrezon(y|a)|lekko oslabion(y|a)|nadwatlon(y|a)|w pelni sil)\\." },
  },
  code = function()
trigger_moja_mana_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/kondycja/panika",
  name = "panika",
  active = true,
  patterns = {
    { "regex",    "^Czujesz sie (bardzo bezpiecznie|bezpiecznie|spokojnie|zaniepokojon(y|a)|nieswojo|niespokojnie|lekliwie|trwozliwie|strachliwie|nerwowo|przerazon(y|a)|histerycznie przerazon(y|a)|smiertelnie przerazon(y|a))[\\. ]" },
  },
  code = function()
trigger_panika_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/kondycja/picie_jedzenie",
  name = "picie_jedzenie",
  active = true,
  patterns = {
    { "regex",    "^(Chce ci sie bardzo pic|Chce ci sie pic|Troche chce ci sie pic|Nie chce ci sie pic) i jestes (bardzo glodn(y|a)|glodn(y|a)|najedzon(y|a)|bardzo najedzon(y|a))." },
  },
  code = function()
trigger_picie_jedzenie_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/kondycja/zmeczenie",
  name = "zmeczenie",
  active = true,
  patterns = {
    { "regex",    " i jestes (w pelni wypoczet(y|a)|wypoczet(y|a)|troche zmeczon(y|a)|zmeczon(y|a)|bardzo zmeczon(y|a)|nieco wyczerpan(y|a)|wyczerpan(y|a)|bardzo wyczerpan(y|a)|wycienczon(y|a)|calkowicie wycienczon(y|a))[\\., ]" },
  },
  code = function()
trigger_zmeczenie_func()
  end,
}


end
