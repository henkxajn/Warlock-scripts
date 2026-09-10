-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/postac
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/warlock/postac/cechy",
  name = "cechy",
  active = true,
  patterns = {
    { "regex",    "^Jestes (slabiutk|slabowit|watl|cherlaw|slab|krzepk|siln|mocn|teg|potezn|mocarn|tytaniczn|wszechmocn)(i|y|a)( jak na legende| jak na polboga| jak na polboginie| jak na boga| jak na boginie)?(, .*|).$" },
    { "regex",    "^Jestes (nieskoordynowan|niezdarn|niezreczn|niezgrabn|niewprawn|sprawn|zreczn|szybk|wprawn|zwinn|gibk|akrobatyczn|ekwilibrystyczn)(i|y|a)( jak na legende| jak na polboga| jak na polboginie| jak na boga| jak na boginie)?(, .*|).$" },
    { "regex",    "^Jestes (delikatn|chorowit|rachityczn|mizern|kruch|dobrze zbudowan|wytrzymal|odporn|masywn|tward|umiesnion|muskularn|atletyczn)(i|y|a)( jak na legende| jak na polboga| jak na polboginie| jak na boga| jak na boginie)?(, .*|).$" },
    { "regex",    "^Jestes (bezmysln|ciemn|tep|nierozumn|ograniczon|rozgarniet|pojetn|zmysln|inteligentn|lotn|bystr|blyskotliw|genialn)(i|y|a)( jak na legende| jak na polboga| jak na polboginie| jak na boga| jak na boginie)?(, .*|).$" },
    { "regex",    "^Jestes (glup|durn|zacofan|niemadr|niewyksztalcon|roztropn|wyksztalcon|rozsadn|logiczn|madr|uczon|oswiecon|wszechwiedzac)(i|y|a|ia)( jak na legende| jak na polboga| jak na polboginie| jak na boga| jak na boginie)?(, .*|).$" },
    { "regex",    "^Jestes (tchorzliw|strachliw|bojazliw|lekliw|niepewn|zdecydowan|niezachwian|odwazn|dzieln|nieugiet|mezn|bohatersk|heroiczn)(i|y|a)( jak na legende| jak na polboga| jak na polboginie| jak na boga| jak na boginie)?(, .*|).$" },
  },
  code = function()
trigger_licznik_cech_cechy_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/postac/umiejętności",
  name = "umiejętności",
  active = true,
  patterns = {
    { "regex",    "\\s+[\\w\\s]+: (ledwo|mizernie|slabo|powierzchownie|znosnie|poprawnie|umiejetnie|swietnie|wspaniale|fenomenalnie)" },
  },
  code = function()
colorizeSkillLevel()
  end,
}


end
