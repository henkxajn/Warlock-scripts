-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /2026-02-21#20-32-00
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.alias{
  path = "/2026-02-21#20-32-00/balon",
  name = "balon",
  active = true,
  regex = "^/t$",
  command = "zz;wmzp;kup bilet;wejdz na zeppelin;wejdz na balon;nawezwij;wmdp;",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/sloik",
  name = "sloik",
  active = true,
  regex = "^/slo$",
  command = "otworz sloik;wloz ziola do sloika;zamknij sloik",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/wor",
  name = "wor",
  active = true,
  regex = "^/wor$",
  command = "otworz woreczek;wloz ziola do woreczka;zamknij woreczek",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/worr",
  name = "worr",
  active = true,
  regex = "^/worr$",
  command = "otworz woreczek;wez ziola z woreczka;zamknij woreczek",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/dob",
  name = "dob",
  active = true,
  regex = "^/dob$",
  command = "dobadz broni;dobadz drugiej broni",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/dobnoz",
  name = "dobnoz",
  active = true,
  regex = "^/dobn$",
  command = "op;dobn",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/balon out",
  name = "balon out",
  active = true,
  regex = "^/y$",
  command = "wyjdz z zeppelina;zejdz z balonu;",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/tab",
  name = "tab",
  active = true,
  regex = "^/tab$",
  command = "ob tablice;ob tabliczke;przeczytaj tablice;przeczytaj tabliczke;przejrzyj",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/miesai skory",
  name = "miesai skory",
  active = true,
  regex = "^/wsmdp$",
  command = "wloz miesa do plecaka;wloz skory do plecaka",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/miesa i skory off",
  name = "miesa i skory off",
  active = true,
  regex = "^/wsmzp",
  command = "wez skory z plecaka;wez miesa z plecaka",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/idz do",
  name = "idz do",
  active = true,
  regex = "^/idz (.*)",
  code = function()
gotoRoom(matches[2])
  end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/sloikout",
  name = "sloikout",
  active = true,
  regex = "^/sloo$",
  command = "otworz sloik;wez ziola ze sloika;zamknij sloik",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/skrzynia",
  name = "skrzynia",
  active = true,
  regex = "^/skr$",
  command = "otworz skrzynie kluczem;otworz skrzynie;wez wszystko ze skrzyni",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/wodospad",
  name = "wodospad",
  active = true,
  regex = "^/woda$",
  command = "przejdz przez wodospad",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/przejdz do tylu",
  name = "przejdz do tylu",
  active = true,
  regex = "^/pdt$",
  command = "narozkaz przejdz przed indre",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/przejdz do przodu",
  name = "przejdz do przodu",
  active = true,
  regex = "^/pdp$",
  command = "przejdz przed najemnika",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/ocen najemnika",
  name = "ocen najemnika",
  active = true,
  regex = "^/on$",
  command = "ocen najemnika",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/rzeka",
  name = "rzeka",
  active = true,
  regex = "^/rzeka$",
  command = "przepraw sie przez rzeke",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/skrzynia karly",
  name = "skrzynia karly",
  active = true,
  regex = "^/skrzynia$",
  command = "otworz skrzynie kluczem;otworz skrzynie;wez wszystko ze skrzyni",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/brama",
  name = "brama",
  active = true,
  regex = "^/brama$",
  command = "uderz w brame;otworz brame;zastukaj w brame;krzyknij Otwierac!;zastukaj we wrota;zadzwon;przyloz dlon do bramy",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/zskpogrzeb",
  name = "zskpogrzeb",
  active = true,
  regex = "^/zsk$",
  command = "zskpogrzeb cialo",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/zsk",
  name = "zsk",
  active = true,
  regex = "^/ritual$",
  code = function()
alias_ritual()
  end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/zsk reset",
  name = "zsk reset",
  active = true,
  regex = "^/resetritual$",
  command = "alias_reset_ritual()",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/czary swiatlo",
  name = "czary swiatlo",
  active = true,
  regex = "^/msfera$",
  command = "mwypowiedz sfera blasku zakreslajac krag",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/czary leczenie",
  name = "czary leczenie",
  active = true,
  regex = "^/mlek$",
  command = "mwypowiedz leczenie ciezkich ran wskazujac siebie",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/czary leczenie zikadek",
  name = "czary leczenie zikadek",
  active = true,
  regex = "^/mlekn$",
  command = "mwypowiedz leczenie ciezkich ran wskazujac najemnika",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/czar zmeczenie",
  name = "czar zmeczenie",
  active = true,
  regex = "^/mzme$",
  command = "mwypowiedz usuniecie zmeczenia wskazujac siebie",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/najm wesprzyj",
  name = "najm wesprzyj",
  active = true,
  regex = "^/nw$",
  command = "narozkaz wesprzyj",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/magia zmeczenie najma",
  name = "magia zmeczenie najma",
  active = true,
  regex = "^/mzmen$",
  command = "mwypowiedz usuniecie zmeczenia wskazujac najemnika",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/najemnik stan",
  name = "najemnik stan",
  active = true,
  regex = "^/nns",
  command = "narozkaz stan",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/czwr lanca",
  name = "czwr lanca",
  active = true,
  regex = "^/mlan$",
  command = "mwypowiedz swiecaca lanca wskazujac na",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/szczelina",
  name = "szczelina",
  active = true,
  regex = "^/szcze$",
  command = "wejdz w szczeline",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/otwor",
  name = "otwor",
  active = true,
  regex = "^/otwor$",
  command = "wejdz do otworu",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/lowiectwo",
  name = "lowiectwo",
  active = true,
  regex = "^/low$",
  command = "wytnij skore z ciala;wytnij mieso z ciala; wytnij nerke z ciala;wytnij ucho z ciala;wytnij serce z ciala;wytnij kiel z ciala;wyrwij czaszke z ciala;wytnij czaszke z ciala;wytnij zab z ciala;wytnij lapke z ciala;wytnij igielke z ciala;wytnij kosc z ciala;wytnij pioro z ciala;wytnij oko z ciala;wytnij lopatke z ciala;wytnij nos z ciala;wytnij lopatke z ciala;wytnij skalp z ciala;wytnij rzepke z ciala;wytnij paznokiec z ciala;wytnij odnoze z ciala;wytnij gruczol z ciala;wytnij skrzydlo z ciala;wytnij pancerz z ciala;przeszukaj cialo",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/skladniki do sakwy",
  name = "skladniki do sakwy",
  active = true,
  regex = "^/sak$",
  command = "otworz sakwe;wloz gruczoly do sakwy;wloz odnoza do sakwy;wloz nerki do sakwy;wloz uszy do sakwy;wloz serca do sakwy;wloz kly do sakwy;wloz czaszki do sakwy;wloz czaszki do sakwy;wloz zeby do sakwy;wloz lapki do sakwy;wloz igielki do sakwy;wloz kosci do sakwy;wloz piora do sakwy;wloz oczy do sakwy;wloz lopatki do sakwy;wloz rzepki do sakwy;wloz paznokcie do sakwy;wloz skalpy do sakwy;wloz nosy do sakwy;wloz skrzydla do sakwy;wloz pancerze do sakwy;zamknij sakwe",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/skladniki z sakwy",
  name = "skladniki z sakwy",
  active = true,
  regex = "^/sakk$",
  command = "otworz sakwe;wez nerki z sakwy;wez uszy z sakwy;wez serca z sakwy;wez kly z sakwy;wez czaszki z sakwy;wez czaszki z sakwy;wez zeby z sakwy;wez lapki z sakwy;wez odnoza z sakwy;wez gruczoly z sakwy;wez igielki z sakwy;wez kosci z sakwy;wez piora z sakwy;wez oczy z sakwy;wez lopatki z sakwy;wez paznokcie z sakwy;wez nosy z sakwy;wez rzepki z sakwy;wez skalpy z sakwy;wez skrzydla z sakwy;wez pancerze z sakwy;zamknij sakwe",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/czas",
  name = "czas",
  active = true,
  regex = "^/czas$",
  command = "data;czas;ob niebo;ob ksiezyc",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/zmeczenie lisc",
  name = "zmeczenie lisc",
  active = true,
  regex = "^/zme$",
  command = "otworz sloik;wez wlosiasty lisc ze sloika;zamknij sloik;powachaj lisc;stan",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/leczenie lisc",
  name = "leczenie lisc",
  active = true,
  regex = "^/lecz$",
  command = "otworz sloik;wez nerwiasty lancetowaty lisc ze sloika;zamknij sloik;przyloz lisc",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/zmeczenie i leczenie",
  name = "zmeczenie i leczenie",
  active = true,
  regex = "^/dosloika",
  command = "otworz woreczek;wez wlosiaste liscie z woreczka;wez nerwiaste lancetowate liscie z woreczka;zamknij woreczek;otworz drugi woreczek;wez wlosiaste liscie z drugiego woreczka;wez nerwiaste lancetowate liscie z drugiego woreczka;zamknij drugi woreczek;otworz sloik;wloz wlosiaste liscie do sloika;wloz nerwiaste lancetowate liscie do sloika;zamknij sloik;",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/kosci",
  name = "kosci",
  active = true,
  regex = "^/kos$",
  command = "wytnij kosc z pierwszego ciala;wytnij kosc z drugiego ciala;wytnij kosc z trzeciego ciala;wytnij kosc z czwartego ciala;wytnij kosc z piatego ciala;wytnij kosc z szostego ciala",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/wejdz na woz",
  name = "wejdz na woz",
  active = true,
  regex = "^/ww$",
  command = "wejdz na woz",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/zejdz z wozu",
  name = "zejdz z wozu",
  active = true,
  regex = "^/zw$",
  command = "zejdz z wozu",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/zetnij drzewo",
  name = "zetnij drzewo",
  active = true,
  regex = "^/zt$",
  command = "zetnij drzewo",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/ociosaj drzewo",
  name = "ociosaj drzewo",
  active = true,
  regex = "^/oc$",
  command = "ociosaj drzewo",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/wez bale i do wozu",
  name = "wez bale i do wozu",
  active = true,
  regex = "^/wbdw",
  command = "wez bale;wloz bale do wozu",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/wez bale z wozu",
  name = "wez bale z wozu",
  active = true,
  regex = "^/wbzw$",
  command = "wez bale z wozu",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/wez rudy",
  name = "wez rudy",
  active = true,
  regex = "^/wr$",
  command = "wez rudy",
  code = function() end,
}

wl.alias{
  path = "/2026-02-21#20-32-00/wloz rudy do wozu",
  name = "wloz rudy do wozu",
  active = true,
  regex = "^/wrdw",
  command = "wloz rudy do wozu;wloz wegle do wozu",
  code = function() end,
}


end
