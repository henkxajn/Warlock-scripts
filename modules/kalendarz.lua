-- ---------------------------------------------------------------------------
-- modules/kalendarz.lua - Kalendarz Orchii: zegar gry, ksiezyc, PELNIA.
--
-- Po co: kwiat paproci rosnie w Orchii tylko w pelnie ksiezyca. Stary skrypt
-- "Kalendarz najnowszy" liczyl czas wirtualnym zegarem o zgadywanej skali
-- (5,5 s na minute gry) i mylil sie o kilkadziesiat minut na cykl. Ten modul
-- opiera sie na trzech faktach zmierzonych na 27 logach z 11-17.09.2026
-- (tools/tests/logi/kalendarz_obserwacje.txt):
--
--   1. DOBA GRY TO DOKLADNIE 2 GODZINY REALNE (godzina = 5 min, minuta = 5 s).
--      Odczyty "data" z szesciu dni zgadzaja sie co do dnia z jednym
--      liniowym zegarem; wschody i zachody slonca powtarzaja sie co 120 min
--      z dokladnoscia do minuty.
--   2. ZEGAR GRY JEST FUNKCJA CZASU REALNEGO, nie osobnym licznikiem:
--      doba zaczyna sie o realnej godzinie nieparzystej + 20 min 30 s
--      (19:20:30, 21:20:30, ...; w UTC 01:20:30 mod 2 h). Latem slonce
--      wschodzi o 04:00 i zachodzi o 20:00 czasu gry.
--   3. KSIEZYC ZMIENIA FAZE RAZ NA DOBE GRY, o polnocy, I ZALEZY OD DNIA
--      ROKU. Osiem faz po okres/8 dnia z calych dni; "czarna plama" na niebie
--      to now (DOY 70 roku 273), I kwadra DOY 80, "zblizajacy sie do pelni"
--      81, "niedawno w pelni" 89, III kwadra 93. Zapiski uzytkownika ze
--      stycznia 2026 (tools/tests/logi/kalendarz_styczen_2026.txt): dwie
--      pelnie DOY 199 (ostatni dzien okna) i 224 (pierwszy) roku 265 -> now
--      DOY 182 i 210 = 70 + k*28. Cykl 28 dni, faza liczona z DOY, wiec now
--      co roku w DOY 14, 42, 70, ..., 350. Cykle 27 i 29 wykluczone.
--   4. ZEGAR GRY STAJE, GDY SERWER STOI: miedzy styczniem a wrzesniem gra
--      naliczyla o ~10 dob (21 h) mniej niz uplynelo realnie, a faza doby
--      przesunela sie (styczen: granica doby o nieparzystej + ~30 min CET,
--      wrzesien: + 20:30 CEST); nawet w ciagu dwoch dni stycznia +14 min.
--      Dlatego model jest scisly MIEDZY restartami, a po restarcie modul
--      przestawia faze z wschodow/zachodow (dwa zgodne pomiary) albo recznie
--      (kalendarz ustaw HH:MM). Panel pokazuje, kiedy zegar byl ostatnio
--      potwierdzony przez gre.
--
-- Wszystko, co gra mowi o czasie, laduje w Database_wlkalendarz.db (ustawienia
-- i kotwica: Database_wlkalendarzust.db) z czasem
-- realnym (os.time), zeby kazda kolejna obserwacja zawezala przewidywanie.
-- Modul nic nie wysyla sam; "kalendarz sync" (data;czas;ob ksiezyc) i "kalendarz
-- auto" (okresowe "ob ksiezyc") sa na wyrazne zyczenie gracza.
--
-- W grze: kalendarz, kalendarz ksiezyc, kalendarz sync, kalendarz pasek,
--         kalendarz auto [min|wyl], wl kalendarz.
-- ---------------------------------------------------------------------------

return function(wl)

local K = {}
wl.kalendarz = K
local W = wl.widok
local txt = wl.txt

-- ===========================================================================
-- Stale zegara
-- ===========================================================================

K.DOBA_S, K.GODZINA_S, K.MINUTA_S = 7200, 300, 5
K.ROK_DNI = 366
K.MIESIACE = {
  { nazwa = "Dagin-ran", dni = 40 }, { nazwa = "Orakt-ran", dni = 40 },
  { nazwa = "Kosar-ran", dni = 40 }, { nazwa = "Gabse-ran", dni = 40 },
  { nazwa = "S-gun-ran", dni = 40 }, { nazwa = "Bgmaa-ran", dni = 40 },
  { nazwa = "Kepon-ran", dni = 40 }, { nazwa = "Bakis-ran", dni = 40 },
  { nazwa = "Shnyk-ran", dni = 40 }, { nazwa = "Kart-ran",  dni = 6  },
}

-- Kotwica: poczatek doby DOY 81 roku 273 = 16.09.2026 19:20:30 CEST
-- (mediana faz z 10 wschodow/zachodow o niepewnosci <= 10 min).
K.KOTWICA_DOMYSLNA = { unix = 1789579230, rok = 273, doy = 81 }

-- Wschod/zachod slonca w godzinach gry wg pory roku. Lato zmierzone
-- (wschod 3.88-3.89 h, zachod 19.95-20.07 h). Innych por jeszcze nie
-- widzielismy - modul uczy sie ich sam z komunikatow.
K.SLONCE = {
  lato = { wschod = 4, zachod = 20 },
  -- jesien: z zapiskow 24-26.01.2026 (o 7-9h slonce "tuz nad wschodnim
  -- horyzontem", o 17-19h "chylace sie ku zachodowi" i juz czarne niebo) -
  -- przypuszczenie do potwierdzenia komunikatem wschodu/zachodu
  jesien = { wschod = 7, zachod = 17, przypuszczenie = true },
}

-- Ksiezyc: osiem faz w kolejnosci; w grze nazwy z "ob niebo" / "ob ksiezyc".
K.FAZY = { "now", "sierp mlody", "I kwadra", "przed pelnia", "pelnia", "po pelni", "III kwadra", "sierp stary" }
K.FAZA_INDEKS = {}
for i, f in ipairs(K.FAZY) do K.FAZA_INDEKS[f] = i end
-- nowDoy: dzien roku nowiu (faza zalezy od DOY - patrz naglowek, pkt 3)
K.KSIEZYC_DOMYSLNY = { okres = 28, nowDoy = 70 }
K.OKRESY = { 26, 27, 28, 29, 30 }   -- kandydaci na dlugosc cyklu

-- Obserwacje ksiezyca odczytane z logow 11-17.09.2026 (dzien gry z modelu
-- zegara, ktory te same logi potwierdzily co do dnia). Zrodlo = plik logu.
K.ARCHIWUM = {
  -- zapiski uzytkownika, styczen 2026 (rok 265)
  { rok = 265, doy = 199, faza = "pelnia",      zrodlo = "zapiski 24.01.2026 19:25" },
  { rok = 265, doy = 200, faza = "po pelni",    zrodlo = "zapiski 24.01.2026 19:38" },
  { rok = 265, doy = 202, faza = "po pelni",    zrodlo = "zapiski 24.01.2026 23:35" },
  { rok = 265, doy = 208, faza = "sierp stary", zrodlo = "zapiski 25.01.2026 11:47" },
  { rok = 265, doy = 219, faza = "I kwadra",    zrodlo = "zapiski 26.01.2026 11:08" },
  { rok = 265, doy = 220, faza = "I kwadra",    zrodlo = "zapiski 26.01.2026 12:32" },
  { rok = 265, doy = 224, faza = "pelnia",      zrodlo = "zapiski 26.01.2026 19:38" },
  -- logi Mudleta, wrzesien 2026 (rok 273)
  { rok = 273, doy = 33, faza = "po pelni",     zrodlo = "log 12.09 21:06" },
  { rok = 273, doy = 70, faza = "now",          zrodlo = "log 15.09 21:46, czarna plama" },
  { rok = 273, doy = 76, faza = "sierp mlody",  zrodlo = "log 16.09 ok. 10:20" },
  { rok = 273, doy = 80, faza = "I kwadra",     zrodlo = "log 16.09 19:07" },
  { rok = 273, doy = 81, faza = "przed pelnia", zrodlo = "log 16.09 20:23 i 21:01" },
  { rok = 273, doy = 89, faza = "po pelni",     zrodlo = "log 17.09 11:42" },
  { rok = 273, doy = 93, faza = "III kwadra",   zrodlo = "log 17.09 20:00" },
}
-- Pory roku widziane w logach (slowo z "czas"/"ob niebo"): DOY -> pora.
K.ARCHIWUM_SEZON = {
  { rok = 273, doy = 22, sezon = "wiosna" }, { rok = 273, doy = 33, sezon = "wiosna" },
  { rok = 273, doy = 58, sezon = "lato" },   { rok = 273, doy = 94, sezon = "lato" },
  { rok = 265, doy = 197, sezon = "jesien" }, { rok = 265, doy = 224, sezon = "jesien" },
}

K.progi = {
  alarmPrzedS = 30 * 60,   -- "pelnia za pol godziny" (realnie)
  oknoPrzedS = 5 * 60,     -- "okno kwiatu paproci za 5 min" (realnie)
  przesuniecieZgodaS = 120,-- dwa duze pomiary slonca zgodne co do 2 min = restart serwera, przestaw zegar
  fazaMaxOdchS = 90,       -- pomiar slonca dalej niz 90 s od pelnej godziny gry - nie stroi zegara
  fazaKorektaS = 15,       -- mediana odchylek powyzej tylu sekund przesuwa kotwice
  fazaPomiarow = 24,       -- ile ostatnich pomiarow trzymac
  granicaKsiezycaH = 2,    -- obserwacja ksiezyca blizej niz tyle godzin gry od polnocy pasuje tez do dnia obok (zegar moze byc o tyle rozjechany)
  przeskokMaxS = 15 * 60,  -- dwa "ob ksiezyc" o roznych fazach nie dalej niz tyle realnie = pomiar polnocy gry
  przeskokMaxKorektaS = 30 * 60, -- najwiekszy przesuw zegara z takiego pomiaru (dalej to nie ten sam dzien)
  pasekS = 30,             -- odswiezanie paska
  autoMinDomyslne = 10,    -- "kalendarz auto" bez liczby
}

K.DNI_TYG = { "nd", "pon", "wt", "sr", "czw", "pt", "sob" }

-- ===========================================================================
-- Baza
-- ===========================================================================

local obserwacje = wl.baza.otworz{
  nazwa = "wlkalendarz", tabela = "obserwacje",
  pola = {
    rodzaj = "", rok = 0, doy = 0, godzina = 0, wartosc = "", tekst = "",
    obszar = "", czas = 0, kiedy = wl.baza.CZAS,
  },
  indeks = { "rodzaj" },
}
-- Osobny plik bazy na ustawienia - jak w zielniku: jedno db:create na jeden
-- plik, zeby dwa schematy nie walczyly o ten sam wpis w db.__schema.
local ustawienia = wl.baza.otworz{
  nazwa = "wlkalendarzust", tabela = "ustawienia",
  pola = { klucz = "", wartosc = "" },
  klucz = { "klucz" },
}
K.obserwacjeBaza, K.ustawieniaBaza = obserwacje, ustawienia

local function ust(klucz, domyslna)
  local w = ustawienia:jeden{ klucz = klucz }
  if w and w.wartosc ~= nil and w.wartosc ~= "" then return w.wartosc end
  return domyslna
end
local function ustaw(klucz, wartosc)
  ustawienia:zapisz{ klucz = klucz, wartosc = tostring(wartosc) }
end
K.ustawieniaDb, K.obserwacjeDb = ustawienia, obserwacje   -- do testow i diagnostyki

-- ===========================================================================
-- Zegar
-- ===========================================================================

local function teraz() return os.time() end

function K.dzienAbs(rok, doy) return rok * K.ROK_DNI + doy end
function K.zDniaAbs(abs)
  local rok = math.floor((abs - 1) / K.ROK_DNI)
  return rok, abs - rok * K.ROK_DNI
end

function K.miesiac(doy)
  local d = tonumber(doy) or 0
  local acc = 0
  for _, m in ipairs(K.MIESIACE) do
    if d <= acc + m.dni then return m.nazwa, d - acc end
    acc = acc + m.dni
  end
  return "?", d
end

function K.doyZMiesiaca(nazwa, dzien)
  local n = txt.norm(nazwa or "")
  local acc = 0
  for _, m in ipairs(K.MIESIACE) do
    if txt.norm(m.nazwa) == n then return acc + (tonumber(dzien) or 0) end
    acc = acc + m.dni
  end
  return nil
end

K.kotwica = { unix = K.KOTWICA_DOMYSLNA.unix, rok = K.KOTWICA_DOMYSLNA.rok, doy = K.KOTWICA_DOMYSLNA.doy }

local function wczytajKotwice()
  local u, r, d = tonumber(ust("kotwica_unix")), tonumber(ust("kotwica_rok")), tonumber(ust("kotwica_doy"))
  if u and r and d then K.kotwica = { unix = u, rok = r, doy = d } end
end
local function zapiszKotwice()
  ustaw("kotwica_unix", K.kotwica.unix); ustaw("kotwica_rok", K.kotwica.rok); ustaw("kotwica_doy", K.kotwica.doy)
  ustaw("kotwica_zapis", teraz())   -- kiedy zegar byl ostatnio ruszany (do samonaprawy z bazy przy ladowaniu)
end

-- Poczatek (czas realny) doby o danym numerze absolutnym.
function K.startDoby(abs)
  return K.kotwica.unix + (abs - K.dzienAbs(K.kotwica.rok, K.kotwica.doy)) * K.DOBA_S
end

-- Czas gry w chwili t (os.time).
function K.czasGry(t)
  t = t or teraz()
  local od = t - K.kotwica.unix
  local dni = math.floor(od / K.DOBA_S)
  local sek = od - dni * K.DOBA_S
  local abs = K.dzienAbs(K.kotwica.rok, K.kotwica.doy) + dni
  local rok, doy = K.zDniaAbs(abs)
  local m, dm = K.miesiac(doy)
  local godzina = math.floor(sek / K.GODZINA_S)
  local minuta = math.floor((sek - godzina * K.GODZINA_S) / K.MINUTA_S)
  return {
    rok = rok, doy = doy, abs = abs, miesiac = m, dzienMiesiaca = dm,
    godzina = godzina, minuta = minuta, sekundyDoby = sek, ulamek = sek / K.DOBA_S,
    startDoby = t - sek,
  }
end

function K.rzeczywisty(rok, doy, godzina, minuta)
  return K.startDoby(K.dzienAbs(rok, doy)) + (godzina or 0) * K.GODZINA_S + (minuta or 0) * K.MINUTA_S
end

function K.godzinaTekst(g)
  local h = math.floor(g.godzina or 0); local m = math.floor(g.minuta or 0)
  return string.format("%02d:%02d", h, m)
end

-- Godzina gry z ulamka (3.1667 -> "03:10"), zaokraglona do minuty.
function K.hhmm(h)
  local m = math.floor((tonumber(h) or 0) * 60 + 0.5)
  return string.format("%02d:%02d", math.floor(m / 60) % 24, m % 60)
end

-- "sob 19.09 09:21"
function K.dataRealna(t)
  local d = os.date("*t", t)
  return string.format("%s %02d.%02d %02d:%02d", K.DNI_TYG[d.wday] or "?", d.day, d.month, d.hour, d.min)
end

-- Koniec okna: "17:20", gdy ten sam dzien co poczatek; inaczej pelna data.
function K.okresDo(od, doo)
  if os.date("%d.%m", od) == os.date("%d.%m", doo) then return os.date("%H:%M", doo) end
  return K.dataRealna(doo)
end

function K.zaIle(sek)
  sek = math.floor(tonumber(sek) or 0)
  local ujemne = sek < 0
  if ujemne then sek = -sek end
  local d = math.floor(sek / 86400); sek = sek - d * 86400
  local h = math.floor(sek / 3600); sek = sek - h * 3600
  local m = math.floor(sek / 60)
  local s
  if d > 0 then s = string.format("%dd %dh %dmin", d, h, m)
  elseif h > 0 then s = string.format("%dh %dmin", h, m)
  else s = string.format("%dmin", m) end
  return ujemne and (s .. " temu") or ("za " .. s)
end

-- ===========================================================================
-- Pory roku i slonce
-- ===========================================================================

K.sezony = {}   -- { {abs=, sezon=} ... } z archiwum + bazy

function K.sezonZTekstu(linia)
  local n = txt.norm(linia or "")
  if n:find("wiosenn") then return "wiosna" end
  if n:find("letni") then return "lato" end
  if n:find("jesienn") then return "jesien" end
  if n:find("zimow") then return "zima" end
  return nil
end

-- Pora roku dla dnia: po DNIU ROKU (pory wracaja co rok) - ostatnia
-- zaobserwowana nie pozniej niz ten dzien roku, a gdy takiej nie ma,
-- ostatnia w roku (zawijamy).
function K.sezon(abs)
  local _, doy = K.zDniaAbs(abs)
  local najlepszy, najlepszyDoy
  for _, s in ipairs(K.sezony) do
    local _, sd = K.zDniaAbs(s.abs)
    if sd <= doy and (not najlepszyDoy or sd > najlepszyDoy) then najlepszy, najlepszyDoy = s.sezon, sd end
  end
  if najlepszy then return najlepszy end
  for _, s in ipairs(K.sezony) do
    local _, sd = K.zDniaAbs(s.abs)
    if not najlepszyDoy or sd > najlepszyDoy then najlepszy, najlepszyDoy = s.sezon, sd end
  end
  return najlepszy or "lato"
end

function K.slonce(sezon)
  local s = K.SLONCE[sezon or "lato"]
  if s then return s.wschod, s.zachod end
  return nil, nil
end

-- ===========================================================================
-- Ksiezyc: modele i fazy
-- ===========================================================================

K.ksiezyc = { okres = K.KSIEZYC_DOMYSLNY.okres, nowDoy = K.KSIEZYC_DOMYSLNY.nowDoy }
K.obserwacje = {}   -- { {abs=, faza=, zrodlo=, czas=} ... }

-- Wiek ksiezyca (0 = now) z DNIA ROKU: styczen (rok 265: now DOY 182, 210)
-- i wrzesien (rok 273: now DOY 70) zgadzaja sie tylko wtedy, gdy faza
-- zalezy od DOY, nie od liczby dni od jakiegos poczatku.
function K.wiek(abs, model)
  model = model or K.ksiezyc
  local _, doy = K.zDniaAbs(abs)
  return (doy - model.nowDoy) % model.okres
end

-- Ostatni now nie pozniejszy niz dany dzien (do wyswietlania).
function K.ostatniNow(abs, model)
  return abs - K.wiek(abs, model)
end

function K.fazaIndeks(abs, model)
  model = model or K.ksiezyc
  local w = K.wiek(abs, model)
  local k = math.floor(w / (model.okres / 8)) + 1
  if k > 8 then k = 8 end
  return k
end

function K.faza(abs, model)
  return K.FAZY[K.fazaIndeks(abs, model)]
end

-- Czy model (okres, nowDoy) zgadza sie ze WSZYSTKIMI obserwacjami.
-- Obserwacja tuz przy polnocy gry (o.godzina blizej niz progi.granicaKsiezycaH
-- od 0:00) moze nalezec do dnia obok - zegar bywa o kilka minut rozjechany
-- (21.09.2026: "kalendarz ustaw 07:00" z rozmytego "czas" przesunal zegar
-- o godzine gry do przodu; "przed pelnia" o 00:15 wg modulu bylo naprawde
-- o 23:15 dnia poprzedniego i wyrzucilo WSZYSTKIE modele).
function K.zgodny(model, obs)
  for _, o in ipairs(obs or K.obserwacje) do
    if K.FAZA_INDEKS[o.faza] and K.faza(o.abs, model) ~= o.faza then
      local h = tonumber(o.godzina)
      local obok = nil
      if h and h < K.progi.granicaKsiezycaH then obok = o.abs - 1
      elseif h and h > 24 - K.progi.granicaKsiezycaH then obok = o.abs + 1 end
      if not (obok and K.faza(obok, model) == o.faza) then return false end
    end
  end
  return true
end

-- Wszystkie modele zgodne z obserwacjami: kazdy okres z K.OKRESY i kazdy
-- mozliwy dzien roku nowiu (1..okres - reszta to ten sam model).
function K.modele(obs)
  obs = obs or K.obserwacje
  local out = {}
  for _, okres in ipairs(K.OKRESY) do
    for nowDoy = 1, okres do
      local m = { okres = okres, nowDoy = nowDoy }
      if K.zgodny(m, obs) then out[#out + 1] = m end
    end
  end
  return out
end

-- Wybor modelu roboczego: domyslny, gdy zgodny; inaczej pierwszy zgodny
-- z najblizszym domyslnemu okresem.
function K.wybierzModel()
  local zgodne = K.modele()
  K.modeleZgodne = zgodne
  local dom = K.KSIEZYC_DOMYSLNY
  local najlepszy
  for _, m in ipairs(zgodne) do
    if m.okres == dom.okres and (m.nowDoy - dom.nowDoy) % m.okres == 0 then najlepszy = m; break end
  end
  if not najlepszy then
    for _, m in ipairs(zgodne) do
      if not najlepszy or math.abs(m.okres - dom.okres) < math.abs(najlepszy.okres - dom.okres) then najlepszy = m end
    end
  end
  if najlepszy then K.ksiezyc = najlepszy end
  return K.ksiezyc, zgodne
end

-- Najblizsze (trwajace albo przyszle) okno fazy k wg modelu, liczone od dnia abs.
-- Zwraca { odAbs, doAbs } - doAbs to pierwszy dzien PO oknie.
function K.oknoFazy(k, abs, model)
  model = model or K.ksiezyc
  local a = abs
  if K.fazaIndeks(a, model) == k then
    -- trwa: cofnij do pierwszego dnia okna
    while K.fazaIndeks(a - 1, model) == k and abs - a < model.okres do a = a - 1 end
  else
    -- przyszle: idz do przodu do pierwszego dnia okna
    local n = 0
    while K.fazaIndeks(a, model) ~= k and n <= model.okres do a = a + 1; n = n + 1 end
  end
  local b = a + 1
  while K.fazaIndeks(b, model) == k and b - a < model.okres do b = b + 1 end
  return { odAbs = a, doAbs = b, od = K.startDoby(a), ["do"] = K.startDoby(b), dni = b - a }
end

function K.pelnia(t, model)
  local g = K.czasGry(t or teraz())
  return K.oknoFazy(K.FAZA_INDEKS["pelnia"], g.abs, model)
end

-- Pierwszy przyszly dzien, w ktorym zgodne modele przewiduja rozne fazy -
-- "ob ksiezyc" tego dnia rozstrzyga, ktory model jest prawdziwy.
function K.dzienRozstrzygajacy(abs, modele)
  modele = modele or K.modeleZgodne or K.modele()
  if #modele < 2 then return nil end
  for a = abs, abs + 40 do
    local pierwsza = K.faza(a, modele[1])
    for i = 2, #modele do
      if K.faza(a, modele[i]) ~= pierwsza then return a end
    end
  end
  return nil
end

-- ===========================================================================
-- Rozbior tekstu z gry
-- ===========================================================================

-- Liczebniki porzadkowe w narzedniku/miejscowniku: "dwudziestym dziewiatym",
-- "trzysta szescdziesiatym szostym", "setnym", "sto pierwszym".
local LICZEBNIKI = {
  pierwszym = 1, drugim = 2, trzecim = 3, czwartym = 4, piatym = 5, szostym = 6, siodmym = 7,
  osmym = 8, dziewiatym = 9, dziesiatym = 10, jedenastym = 11, dwunastym = 12, trzynastym = 13,
  czternastym = 14, pietnastym = 15, szesnastym = 16, siedemnastym = 17, osiemnastym = 18,
  dziewietnastym = 19, dwudziestym = 20, trzydziestym = 30, czterdziestym = 40, piecdziesiatym = 50,
  szescdziesiatym = 60, siedemdziesiatym = 70, osiemdziesiatym = 80, dziewiecdziesiatym = 90,
  setnym = 100, sto = 100, dwusetnym = 200, dwiescie = 200, trzechsetnym = 300, trzysta = 300,
}
function K.liczebnik(fraza)
  local suma, ile = 0, 0
  for slowo in txt.norm(fraza or ""):gmatch("%S+") do
    local v = LICZEBNIKI[slowo]
    if not v then return nil end
    suma = suma + v; ile = ile + 1
  end
  if ile == 0 then return nil end
  return suma
end

-- Godziny z "czas": "piata", "dwudziesta pierwsza", "siodmej".
local GODZINY = {}
do
  local jedn = { "pierwsz", "drug", "trzeci", "czwart", "piat", "szost", "siodm", "osm", "dziewiat",
                 "dziesiat", "jedenast", "dwunast", "trzynast", "czternast", "pietnast", "szesnast",
                 "siedemnast", "osiemnast", "dziewietnast" }
  for i, r in ipairs(jedn) do GODZINY[r] = i end
end
function K.godzinaZeSlow(fraza)
  local n = txt.norm(fraza or ""):gsub(",", "")
  local baza = 0
  local slowa = {}
  for s in n:gmatch("%S+") do slowa[#slowa + 1] = s end
  if #slowa == 0 then return nil end
  local i = 1
  if slowa[1]:find("^dwudziest") then
    baza = 20; i = 2
    if not slowa[2] then return 20 end
  end
  for rdzen, v in pairs(GODZINY) do
    if slowa[i] and slowa[i]:sub(1, #rdzen) == rdzen and slowa[i]:find("^" .. rdzen .. "[aeyj]?j?$") then
      return baza + v
    end
  end
  return nil
end

-- "data": Zastanawiasz sie chwile... Dzisiejszy dzien jest <porz> dniem miesiaca
-- <Miesiac> poswieconego ..., bedacy jednoczesnie <porz> dniem <rok> roku istnienia swiata.
function K.rozbiorData(linia)
  local n = txt.norm(linia or "")
  local porz, miesiac = n:match("dzisiejszy dzien jest (.-) dniem miesiaca (%S+)")
  if not porz then return nil end
  miesiac = miesiac:gsub("[%.,]$", "")
  local dzien = K.liczebnik(porz)
  local doyZM = dzien and K.doyZMiesiaca(miesiac, dzien) or nil
  local porzDoy, rok = n:match("bedacy jednoczesnie (.-) dniem (%d+) roku")
  local doy = porzDoy and K.liczebnik(porzDoy) or nil
  local r = { dzienMiesiaca = dzien, miesiac = miesiac, doy = doy or doyZM, rok = tonumber(rok),
              doyZMiesiaca = doyZM, doyZeSlow = doy, zgodne = (doy == nil or doyZM == nil or doy == doyZM) }
  if not r.doy then return nil end
  return r
end

-- "czas": zakres godzin. Wynik { od=, ["do"]=, rodzaj= } albo nil.
function K.rozbiorCzas(linia)
  local n = txt.norm(linia or "")
  if n:find("jest poludnie") then return { od = 12, ["do"] = 12, rodzaj = "poludnie" } end
  if n:find("jest polnoc") then return { od = 0, ["do"] = 0, rodzaj = "polnoc" } end
  local a, b = n:match("pomiedzy godzina (%a+ ?%a*),? a (%a+ ?%a*)")
  if a then
    local ha, hb = K.godzinaZeSlow(a), K.godzinaZeSlow(b)
    if not hb then hb = K.godzinaZeSlow(b:match("^%a+") or "") end
    if not ha then ha = K.godzinaZeSlow(a:match("^%a+") or "") end
    if ha and hb then return { od = ha, ["do"] = hb, rodzaj = "pomiedzy" } end
  end
  local okolo = n:match("okolo godziny (%a+ ?%a*)")
  if okolo then
    local h = K.godzinaZeSlow(okolo) or K.godzinaZeSlow(okolo:match("^%a+") or "")
    if h then return { od = h, ["do"] = h, rodzaj = "okolo" } end
  end
  local pora = n:match("na zewnatrz jest teraz (%a+)")
  if pora then
    local zakresy = { ranek = { 5, 9 }, poranek = { 5, 9 }, poludnie = { 11, 13 }, popoludnie = { 13, 17 },
                      wieczor = { 18, 22 }, noc = { 22, 4 }, swit = { 4, 6 }, zmierzch = { 19, 21 } }
    local z = zakresy[pora]
    if z then return { od = z[1], ["do"] = z[2], rodzaj = "zgrubnie:" .. pora } end
  end
  return nil
end

-- Slonce: "wschod" / "zachod" / nil. Komunikaty (lato, 2026):
--   Slonce chowa sie za horyzontem. Swiat pograza sie powoli w mroku nocy.
--   Slonce powoli i majestatycznie wylania sie zza horyzontu, zalewajac swiat powodzia swiatla.
--   Slonce powoli wychyla sie nad horyzont, zalewajac okolice swym bezlitosnym blaskiem. (pustynia)
--   Slonce, polyskujac czerwienia, zachodzi. Las okrywa sie cieplym, grajacym glosami owadow i ptakow mrokiem. (las - BEZ slowa "horyzont")
--   Slonce wznosi sie nad horyzontem, jasne promienie przebijaja sie przez korony, rozswietlajac las. (las)
function K.rozbiorSlonca(linia)
  local n = txt.norm(linia or "")
  if not n:find("slonce") then return nil end
  if n:find("polyskujac czerwienia, zachodzi") then return "zachod" end
  if not n:find("horyzont") then return nil end
  if n:find("chowa sie za horyzontem") or n:find("znika za horyzontem") or n:find("zachodzi") then return "zachod" end
  if n:find("wylania sie zza horyzontu") or n:find("wychyla sie nad horyzont") or n:find("wznosi sie nad horyzontem") or n:find("wschodzi") then return "wschod" end
  return nil
end

-- Ksiezyc: faza z "ob niebo" / "ob ksiezyc" albo nil. Kolejnosc ma znaczenie:
-- "niedawno bedacy w pelni" i "zblizajacy sie do pelni" zawieraja "pelni".
local WZORCE_FAZ = {
  { "zblizajac%a* sie %a* ?do pelni", "przed pelnia" },
  { "niedawno bedac%a* w pelni", "po pelni" },
  { "w pierwszej kwadrze", "I kwadra" },
  { "w ostatniej kwadrze", "III kwadra" }, { "w trzeciej kwadrze", "III kwadra" },
  { "wychodzac%a* z nowiu", "sierp mlody" }, { "mlodego ksiezyca", "sierp mlody" }, { "mlody ksiezyc", "sierp mlody" },
  { "zblizajac%a* sie %a* ?do nowiu", "sierp stary" }, { "starego ksiezyca", "sierp stary" }, { "stary ksiezyc", "sierp stary" },
  { "czarna plama", "now" }, { "czarnej plamy", "now" }, { "w nowiu", "now" },
  { "w pelni", "pelnia" }, { "pelnia ksiezyca", "pelnia" },
}
function K.rozbiorKsiezyca(linia)
  local n = txt.norm(linia or "")
  if not n:find("ksiezyc") then
    -- "czarna plama" to now - ale tylko na niebie, nie na zbroi
    if not (n:find("czarn%a plam") and (n:find("niebo") or n:find("horyzont"))) then return nil end
  end
  for _, p in ipairs(WZORCE_FAZ) do
    if n:find(p[1]) then return p[2] end
  end
  if n:find("schowany za horyzontem") or n:find("niewidoczny") then return "niewidoczny" end
  return nil
end

-- ===========================================================================
-- Obserwacje -> baza, model
-- ===========================================================================

local function gdzieJestem()
  local zb = rawget(wl, "zbrojownia")
  if type(zb) == "table" and type(zb.gdzieJestem) == "function" then
    local ok, g = pcall(zb.gdzieJestem)
    if ok and type(g) == "table" then return g end
  end
  return {}
end

K.licznik = { data = 0, czas = 0, slonce = 0, ksiezyc = 0, sezon = 0, korektDnia = 0, korektFazy = 0, alarmow = 0 }

K.stan = { alarmy = {}, potwierdzenie = nil }   -- potwierdzenie: { czas=, co= } ostatniej zgody z gra

local function potwierdz(co, t)
  K.stan.potwierdzenie = { czas = t or teraz(), co = co }
end

function K.zapiszObserwacje(rodzaj, wartosc, linia, t)
  t = t or teraz()
  local g = K.czasGry(t)
  local gdzie = gdzieJestem()
  obserwacje:dodaj{
    rodzaj = rodzaj, rok = g.rok, doy = g.doy, godzina = g.godzina + g.minuta / 60,
    wartosc = tostring(wartosc or ""), tekst = txt.clean(linia or ""):sub(1, 240),
    obszar = gdzie.obszar or "", czas = t,
  }
  return g
end

local function info(tekst)
  cecho("\n" .. W.k("ozdoba") .. "(kalendarz)<reset> " .. tekst .. "\n")
end

-- Czas trwania po ludzku: "6 min", "1h 20min", "2d 3h".
function K.trwanie(sek)
  sek = math.floor(math.abs(tonumber(sek) or 0) + 0.5)
  local d = math.floor(sek / 86400); sek = sek - d * 86400
  local h = math.floor(sek / 3600); sek = sek - h * 3600
  local m = math.floor(sek / 60)
  if d > 0 then return string.format("%dd %dh", d, h) end
  if h > 0 then return string.format("%dh %dmin", h, m) end
  return string.format("%d min", m)
end

-- "data" z gry: sprawdza dzien. Przy rozjezdzie przesuwa zegar o NAJMNIEJ,
-- ile trzeba, zeby model byl w podanym dniu - do jego poczatku (gdy gra jest
-- z przodu) albo do jego konca (gdy z tylu).
--
-- Poprzednia wersja przesuwala o cale doby, zachowujac faze. To jest zle,
-- gdy rozjazd to kilka minut wokol polnocy: 19.09.2026 model mial DOY 112
-- 00:05, gra jeszcze 111 - i zegar cofnal sie o 24 h zamiast o 6 minut;
-- kolejne "data" po polnocy gry dolozylo "+2 doby". Odczyt "data" tuz po
-- zmianie dnia w grze jest za to najlepsza kotwica, jaka mamy: dwa odczyty
-- po obu stronach polnocy daja ja z dokladnoscia do odstepu miedzy nimi.
function K.poDacie(r, linia, t)
  t = t or teraz()
  K.licznik.data = K.licznik.data + 1
  local g = K.zapiszObserwacje("data", tostring(r.rok or "?") .. "/" .. tostring(r.doy), linia, t)
  if not r.doyZMiesiaca then
    -- miesiac spoza kalendarza Orchii (Srodziemie?): zapisane, ale zegara nie ruszamy
    info("data z gry: nieznany miesiac \"" .. tostring(r.miesiac) .. "\" - inny kalendarz? zegar bez zmian")
    return "nieznany-miesiac"
  end
  if r.doyZeSlow and r.doyZeSlow ~= r.doyZMiesiaca then
    info(string.format("data z gry: %s %d to DOY %d, a gra mowi %d - zegar bez zmian, sprawdz K.MIESIACE",
      r.miesiac, r.dzienMiesiaca or 0, r.doyZMiesiaca, r.doyZeSlow))
    return "sprzeczna"
  end
  local rok = r.rok or g.rok
  local absGry = K.dzienAbs(rok, r.doy)
  if absGry ~= g.abs then
    local przes, dokad
    if absGry > g.abs then
      -- gra juz ma nowy dzien: on zaczyna sie TERAZ
      K.kotwica = { unix = t, rok = rok, doy = r.doy }
      przes = (absGry - g.abs) * K.DOBA_S - g.sekundyDoby
      dokad = "poczatku"
    else
      -- gra ma jeszcze stary dzien: TERAZ jest jego ostatnia sekunda
      K.kotwica = { unix = t - K.DOBA_S + 1, rok = rok, doy = r.doy }
      przes = -((g.abs - absGry - 1) * K.DOBA_S + g.sekundyDoby + 1)
      dokad = "konca"
    end
    zapiszKotwice()
    if K.zerujPomiary then K.zerujPomiary() end
    K.licznik.korektDnia = K.licznik.korektDnia + 1
    info(string.format("data z gry: %s %d (DOY %d) - zegar mowil DOY %d %s; %s o %s (do %s dnia %d)",
      r.miesiac, r.dzienMiesiaca or 0, r.doy, g.doy, K.godzinaTekst(g),
      przes > 0 and "przesuwam" or "cofam", K.trwanie(przes), dokad, r.doy))
    return "korekta", przes
  end
  potwierdz("data", t)
  return "zgodne"
end

-- "czas" z gry: tylko porownanie z modelem (odpowiedzi sa rozmyte:
-- "pomiedzy dwudziesta a dwudziesta pierwsza" przy zachodzie pada juz od ~19:50).
function K.poCzasie(r, linia, t)
  t = t or teraz()
  K.licznik.czas = K.licznik.czas + 1
  local g = K.zapiszObserwacje("czas", string.format("%d-%d %s", r.od, r["do"], r.rodzaj), linia, t)
  local h = g.godzina + g.minuta / 60
  local od, doo = r.od, r["do"]
  local w
  if r.rodzaj == "poludnie" then w = math.abs(h - 12) <= 1
  elseif r.rodzaj == "polnoc" then w = h <= 1.5 or h >= 22.5
  elseif od <= doo then w = h >= od - 0.5 and h <= doo + 0.5
  else w = h >= od - 0.5 or h <= doo + 0.5 end
  return w and "zgodne" or "rozjazd", h
end

K.pomiaryFazy = {}   -- odchylki (s) pomiar - model, ostatnie progi.fazaPomiarow
K.duzeOdchylki = {}  -- pomiary spoza progu: { czas=, odchS= } - dwa zgodne = przestawienie zegara

local function wczytajPomiary()
  K.pomiaryFazy = {}
  for v in tostring(ust("faza_pomiary", "")):gmatch("[-%d%.]+") do
    local n = tonumber(v)
    if n then K.pomiaryFazy[#K.pomiaryFazy + 1] = n end
  end
end
local function zapiszPomiary()
  local s = {}
  for _, v in ipairs(K.pomiaryFazy) do s[#s + 1] = string.format("%d", v) end
  ustaw("faza_pomiary", table.concat(s, ","))
end

-- Po przestawieniu zegara (data, kalendarz ustaw) stare pomiary fazy
-- dotycza starej kotwicy - do kosza.
function K.zerujPomiary()
  K.pomiaryFazy = {}
  zapiszPomiary()
  K.duzeOdchylki = {}
end

local function mediana(lista)
  if #lista == 0 then return nil end
  local t = {}
  for i, v in ipairs(lista) do t[i] = v end
  table.sort(t)
  local n = #t
  if n % 2 == 1 then return t[(n + 1) / 2] end
  return (t[n / 2] + t[n / 2 + 1]) / 2
end
K.mediana = mediana

-- Wschod/zachod: zdarzenie o PELNEJ godzinie gry (lato 4/20, jesien 7/17).
-- Odchylka od godziny znanej dla pory roku (gdy pora nieznana - od
-- najblizszej pelnej) to pomiar fazy doby:
--   * mala (do progi.fazaMaxOdchS): mediana ostatnich pomiarow stroi kotwice
--     co do sekund; przy nieznanej porze uczy godziny wschodu/zachodu;
--   * duza: kandydat na przesuniecie zegara (restart serwera zatrzymuje czas
--     gry). Jeden pomiar to za malo - dwa kolejne zgodne co do
--     progi.przesuniecieZgodaS przestawiaja kotwice. Zmiana pory roku daje
--     wschod i zachod przesuniete w PRZECIWNE strony, wiec sie nie zgodza.
function K.poSloncu(rodzaj, linia, t)
  t = t or teraz()
  K.licznik.slonce = K.licznik.slonce + 1
  local g = K.zapiszObserwacje(rodzaj, "", linia, t)
  local h = g.sekundyDoby / K.GODZINA_S
  local pelna = math.floor(h + 0.5)
  local sezon = K.sezon(g.abs)
  local znane = K.SLONCE[sezon] and K.SLONCE[sezon][rodzaj]
  local cel = znane or pelna
  local odchS = (h - cel) * K.GODZINA_S       -- + = zdarzenie pozniej niz model
  local wynik = { godzina = h, pelna = pelna, cel = cel, odchS = odchS, sezon = sezon }
  if math.abs(odchS) > K.progi.fazaMaxOdchS then
    K.duzeOdchylki[#K.duzeOdchylki + 1] = { czas = t, odchS = odchS }
    while #K.duzeOdchylki > 4 do table.remove(K.duzeOdchylki, 1) end
    local n = #K.duzeOdchylki
    if n >= 2 and math.abs(K.duzeOdchylki[n].odchS - K.duzeOdchylki[n - 1].odchS) <= K.progi.przesuniecieZgodaS then
      local sr = (K.duzeOdchylki[n].odchS + K.duzeOdchylki[n - 1].odchS) / 2
      K.kotwica.unix = K.kotwica.unix + sr
      zapiszKotwice()
      K.duzeOdchylki = {}
      K.pomiaryFazy = {}
      zapiszPomiary()
      K.licznik.korektFazy = K.licznik.korektFazy + 1
      wynik.przestawienie = sr
      potwierdz(rodzaj .. " slonca (przestawienie)", t)
    end
    return wynik
  end
  potwierdz(rodzaj .. " slonca", t)
  K.duzeOdchylki = {}
  K.pomiaryFazy[#K.pomiaryFazy + 1] = odchS
  while #K.pomiaryFazy > K.progi.fazaPomiarow do table.remove(K.pomiaryFazy, 1) end
  zapiszPomiary()
  local med = mediana(K.pomiaryFazy)
  if #K.pomiaryFazy >= 3 and math.abs(med) > K.progi.fazaKorektaS then
    K.kotwica.unix = K.kotwica.unix + med
    zapiszKotwice()
    K.pomiaryFazy = {}
    zapiszPomiary()
    K.licznik.korektFazy = K.licznik.korektFazy + 1
    wynik.korekta = med
  end
  if not znane then
    K.SLONCE[sezon] = K.SLONCE[sezon] or {}
    K.SLONCE[sezon][rodzaj] = pelna
    ustaw("slonce/" .. sezon .. "/" .. rodzaj, pelna)
    wynik.nauczone = true
  elseif K.SLONCE[sezon].przypuszczenie then
    K.SLONCE[sezon].przypuszczenie = nil
    ustaw("slonce/" .. sezon .. "/" .. rodzaj, pelna)
    wynik.potwierdzone = true
  end
  wynik.strojenie = true
  return wynik
end

-- Reczne ustawienie godziny gry (po restarcie serwera, gdy nie ma jak czekac
-- na wschod): przesuwa kotwice tak, zeby TERAZ byla podana godzina tego
-- samego dnia gry. Zwraca przesuniecie w sekundach.
function K.ustawGodzine(godzina, minuta, t)
  t = t or teraz()
  local g = K.czasGry(t)
  local chce = (godzina % 24) * K.GODZINA_S + (minuta or 0) * K.MINUTA_S
  local przes = g.sekundyDoby - chce
  -- najblizsza z dwoch mozliwosci (np. z 23:50 na 00:10 to +20 min, nie -23 h)
  if przes > K.DOBA_S / 2 then przes = przes - K.DOBA_S end
  if przes < -K.DOBA_S / 2 then przes = przes + K.DOBA_S end
  K.kotwica.unix = K.kotwica.unix + przes
  zapiszKotwice()
  K.zerujPomiary()
  return przes
end

-- Dwa "ob ksiezyc" o ROZNYCH fazach blisko siebie (do progi.przeskokMaxS)
-- to pomiar polnocy gry: faza zmienia sie o 00:00, wiec polnoc lezy miedzy
-- nimi. Gdy model przewiduje wlasnie te zmiane fazy na najblizszej polnocy,
-- a jego polnoc wypada poza przedzialem - przestawia kotwice na srodek
-- przedzialu. 21.09.2026: 17:29:33 "przed pelnia", 17:31:13 "pelnia";
-- modul mial polnoc o 17:25:30 (po recznym "ustaw") - poprawka +4 min 53 s.
-- Zwraca przesuniecie w sekundach albo nil.
function K.poPrzeskokuFazy(poprzednia, faza, t)
  if not poprzednia or poprzednia.faza == faza then return nil end
  if (t - poprzednia.czas) > K.progi.przeskokMaxS then return nil end
  local srodek = (poprzednia.czas + t) / 2
  local g = K.czasGry(srodek)
  local polnoc = g.sekundyDoby < K.DOBA_S / 2 and g.startDoby or (g.startDoby + K.DOBA_S)
  local absPo = g.sekundyDoby < K.DOBA_S / 2 and g.abs or (g.abs + 1)
  if K.faza(absPo - 1) ~= poprzednia.faza or K.faza(absPo) ~= faza then return nil end
  local przes = srodek - polnoc
  if math.abs(przes) <= K.progi.fazaKorektaS or math.abs(przes) > K.progi.przeskokMaxKorektaS then return nil end
  K.kotwica.unix = K.kotwica.unix + przes
  zapiszKotwice()
  K.zerujPomiary()
  K.licznik.korektFazy = K.licznik.korektFazy + 1
  -- obserwacje z ostatniej godziny (ten sam zegar): dzien i godzina wg poprawionego
  for _, o in ipairs(K.obserwacje) do
    if o.czas and o.czas >= t - 3600 then
      local og = K.czasGry(o.czas)
      o.abs, o.godzina = og.abs, og.godzina + og.minuta / 60
    end
  end
  potwierdz("polnoc z przeskoku fazy ksiezyca", t)
  info(string.format("polnoc gry zmierzona z przeskoku fazy ksiezyca (%s -> %s miedzy %s a %s): zegar przesuniety o %+d min %02d s",
       poprzednia.faza, faza, os.date("%H:%M:%S", poprzednia.czas), os.date("%H:%M:%S", t),
       math.floor(math.abs(przes) / 60) * (przes < 0 and -1 or 1), math.floor(math.abs(przes) % 60)))
  return przes
end

-- Ksiezyc: obserwacja fazy -> baza, przeliczenie modeli, alarm przy pelni.
function K.poKsiezycu(faza, linia, t)
  t = t or teraz()
  if faza == "niewidoczny" then return "niewidoczny" end
  K.licznik.ksiezyc = K.licznik.ksiezyc + 1
  local poprzednia = K.ostatniKsiezyc
  K.ostatniKsiezyc = { faza = faza, czas = t }
  local przes = K.poPrzeskokuFazy(poprzednia, faza, t)
  local g = K.zapiszObserwacje("ksiezyc", faza, linia, t)
  local juz = false
  for _, o in ipairs(K.obserwacje) do
    if o.abs == g.abs and o.faza == faza then juz = true end
  end
  if not juz then K.obserwacje[#K.obserwacje + 1] = { abs = g.abs, faza = faza, zrodlo = "gra", czas = t, godzina = g.godzina + g.minuta / 60 } end
  local przewidywana = K.faza(g.abs)
  local model, zgodne = K.wybierzModel()
  local wynik = { faza = faza, przewidywana = przewidywana, modeli = #zgodne, przesuniecie = przes }
  if #zgodne == 0 then
    wynik.sprzeczne = true
    info("ksiezyc: " .. faza .. " - ZADEN model nie pasuje do wszystkich obserwacji; zostawiam poprzedni ("
         .. K.ksiezyc.okres .. " dni). Sprawdz: kalendarz ksiezyc")
  elseif przewidywana ~= faza then
    info("ksiezyc: gra mowi \"" .. faza .. "\", model przewidywal \"" .. przewidywana .. "\" - przeliczam ("
         .. #zgodne .. " zgodnych modeli, biore " .. K.ksiezyc.okres .. " dni)")
  end
  if faza == "pelnia" then K.alarmPelni("gra", t) end
  return wynik
end

local ramkaPelni   -- zdefiniowana przy alarmie pelni; uzywa jej tez alarm okna

-- ===========================================================================
-- Kwiat paproci: polozenie ksiezyca i okna szukania
-- ===========================================================================
-- Z logu 19.09.2026 (pierwsza pelnia z tym modulem):
--   * "szukaj kwiatu paproci" -> "Nie udalo ci sie znalezc niczego
--     interesujacego." Kwiat przychodzi RAZEM Z PAPROTKA: "szukaj paprotki" ->
--     "Znajdujesz dluga lisciasta rosline." i zaraz "Po dokladnym
--     przygladnieciu sie dlugiej lisciastej roslinie ktora znalazles zauwazasz
--     cos dziwnego - czerwonozloty pozwijany kwiat, o ktorym mowa glownie
--     w legendach." 48 kwiatow na 58 paprotek.
--   * tylko gdy ksiezyc jest W PELNI (faza zmienia sie o polnocy gry) i NAD
--     HORYZONTEM: kwiaty szly od 00:00 do ok. 02:10 czasu gry, potem siedem
--     paprotek bez kwiatu, a "ob ksiezyc": "W tej chwili ksiezyc jest gdzies
--     schowany za horyzontem, wiec jest niewidoczny." Wieczorem (20:15) wisial
--     "wysoko nad poludniowym horyzontem", o 23:00 "tuz nad zachodnim".
--     W gestym lesie: "Potezne korony drzew zaslaniaja niebosklon" - ksiezyc
--     sprawdza sie na trakcie.
-- TRZY NOCE PELNI 19.09.2026 (kwiaty / paprotki bez kwiatu, godziny gry):
--   noc 1 (DOY 112): kwiaty 00:00 - ~02:10, potem 7 paprotek bez kwiatu,
--     ksiezyc "schowany za horyzontem" ~02:30;
--   noc 2 (DOY 112/113): kwiaty od pierwszego szukania (~22:30-23:59) do
--     konca sesji ~02:45 (ksiezyc "tuz nad zachodnim", jeszcze nie zaszedl);
--   noc 3 (DOY 114/115): 20:00-20:12 OSIEM paprotek bez kwiatu (ksiezyc
--     wzeszedl ~17:00, "tuz nad wschodnim"), kwiaty od 21:25 ("wysoko nad
--     poludniowym") do ~02:48 (~85 %), potem 9 paprotek bez kwiatu przy
--     ksiezycu "tuz nad zachodnim horyzontem" - jeszcze widocznym.
-- Wniosek: okno to NIE "od zachodu slonca do zachodu ksiezyca". Kwiat jest
-- od ok. 21:00 do ok. 02:45 czasu gry (gracz: "jak ksiezyc jest nisko nad
-- horyzontem, juz nie da sie znalezc"). Czy granice sa godzinowe, czy zaleza
-- od wysokosci ksiezyca - z trzech nocy nie da sie rozstrzygnac; dla szukania
-- to bez roznicy. Modul zapisuje kazdy kwiat i kazda paprotke bez kwiatu
-- w pelnie z godzina gry - kwiat moze okno tylko POSZERZYC (najwczesniejszy
-- wieczorem, najpozniejszy nad ranem), paprotki bez kwiatu sa pokazywane
-- w "kalendarz okna" do oceny.

K.KWIAT_OD_DOMYSLNY = 21.0        -- h gry: 20:12 na pewno nie, 21:25 na pewno tak (noc 3)
K.KWIAT_DO_DOMYSLNY = 2.75        -- h gry: 02:48 ostatni kwiat (noc 3), 02:45 jeszcze byly (noc 2)
K.KSIEZYC_ZACHOD_DOMYSLNY = 2.5   -- h gry (tylko informacyjnie): noc 1 ~02:30; kolejne noce pozniej

-- "wysoko nad poludniowym" / "nad poludniowo-zachodnim" / "tuz nad zachodnim"
-- / "za horyzontem" / nil (linia nie mowi, gdzie jest ksiezyc).
function K.rozbiorPolozenia(linia)
  local n = txt.norm(linia or "")
  if not n:find("ksiezyc") then return nil end
  if n:find("schowany za horyzontem") then return "za horyzontem" end
  local jak, gdzie = n:match("(%a*)%s*nad ([%a%-]+) horyzontem")
  if gdzie then
    if jak ~= "tuz" and jak ~= "wysoko" and jak ~= "nisko" then jak = "" else jak = jak .. " " end
    return jak .. "nad " .. gdzie
  end
  return nil
end

function K.poPolozeniu(polozenie, linia, t)
  t = t or teraz()
  K.licznik.polozen = (K.licznik.polozen or 0) + 1
  return K.zapiszObserwacje("polozenie", polozenie, linia, t)
end

-- Godzina gry, o ktorej ksiezyc w pelni chowa sie za horyzont (nad ranem).
-- Z obserwacji w pelnie przed wschodem slonca: najpozniejsza z "widoczny" /
-- "kwiat" i najwczesniejsza z "za horyzontem". Zwraca { godzina, zrodlo,
-- widoczny, schowany, szacunek }.
function K.zachodKsiezyca(t)
  t = t or teraz()
  local wschodSlonca = K.slonce(K.sezon(K.czasGry(t).abs)) or 4
  local widoczny, schowany, n = nil, nil, 0
  local function noca(o) return (tonumber(o.godzina) or 99) < wschodSlonca end
  for _, o in ipairs(obserwacje:znajdz{ rodzaj = "polozenie" }) do
    if noca(o) and K.faza(K.dzienAbs(o.rok, o.doy)) == "pelnia" then
      n = n + 1
      local h = tonumber(o.godzina)
      if o.wartosc == "za horyzontem" then
        if not schowany or h < schowany then schowany = h end
      elseif not widoczny or h > widoczny then widoczny = h end
    end
  end
  for _, o in ipairs(obserwacje:znajdz{ rodzaj = "kwiat" }) do
    if noca(o) then
      n = n + 1
      local h = tonumber(o.godzina)
      if not widoczny or h > widoczny then widoczny = h end
    end
  end
  local w = { widoczny = widoczny, schowany = schowany, obserwacji = n }
  if widoczny and schowany and schowany > widoczny then
    w.godzina, w.zrodlo = (widoczny + schowany) / 2, string.format("z %d obserwacji w pelnie", n)
  elseif schowany and not widoczny then
    w.godzina, w.zrodlo = math.max(schowany - 0.25, 0), "przed " .. K.hhmm(schowany) .. " (ob ksiezyc)"
  elseif widoczny and (not schowany or schowany <= widoczny) then
    -- ksiezyc widoczny o tej godzinie: zachod NIE WCZESNIEJ niz wtedy - to
    -- podnosi szacunek, nigdy go nie obniza (19.09 kwiat o 00:56 "skrocil"
    -- okno do 01:11, bo bylo tu widoczny + 15 min)
    w.godzina, w.zrodlo = math.max(K.KSIEZYC_ZACHOD_DOMYSLNY, math.min(widoczny + 0.25, wschodSlonca)),
                          "nie wczesniej niz " .. K.hhmm(widoczny) .. " (ostatni kwiat / ob ksiezyc)"
  else
    w.godzina, w.zrodlo, w.szacunek = K.KSIEZYC_ZACHOD_DOMYSLNY, "szacunek z nocy 19.09.2026", true
  end
  return w
end

-- Granice okna w godzinach gry: { od, do, zrodloOd, zrodloDo, bezKwiatu }.
-- od = min(domyslne, najwczesniejszy kwiat wieczorem >= 18:00),
-- do = max(domyslne, najpozniejszy kwiat nad ranem < 6:00) - kwiaty tylko
-- poszerzaja. bezKwiatu = paprotki bez kwiatu w pelnie (godziny) do wgladu.
function K.graniceKwiatu()
  local od, doo = K.KWIAT_OD_DOMYSLNY, K.KWIAT_DO_DOMYSLNY
  local zOd, zDo = "domyslnie", "domyslnie"
  local bez = {}
  for _, o in ipairs(obserwacje:znajdz{ rodzaj = "kwiat" }) do
    local h = tonumber(o.godzina) or 12
    if h >= 18 and h < od then od, zOd = h, "kwiat " .. K.hhmm(h) end
    if h < 6 and h > doo then doo, zDo = h, "kwiat " .. K.hhmm(h) end
  end
  for _, o in ipairs(obserwacje:znajdz{ rodzaj = "bez-kwiatu" }) do
    local h = tonumber(o.godzina)
    if h and (h >= 18 or h < 6) then bez[#bez + 1] = h end
  end
  table.sort(bez)
  return { od = od, ["do"] = doo, zrodloOd = zOd, zrodloDo = zDo, bezKwiatu = bez }
end

-- Okna szukania kwiatu w najblizszej (trwajacej albo przyszlej) pelni, ktore
-- jeszcze sie nie skonczyly (wszystkie = takze minione): { { od=, do=, noc= } ... },
-- pelnia, granice. noc = 0 to koncowka nocy, w ktorej pelnia sie zaczyna
-- (faza zmienia sie o polnocy); noc n to wieczor n-tego dnia pelni do rana.
-- Ostatni wieczor konczy sie z pelnia (o polnocy faza sie zmienia).
function K.oknaKwiatu(t, model, wszystkie)
  t = t or teraz()
  local p = K.pelnia(t, model)
  local gr = K.graniceKwiatu()
  local out = {}
  local function dodaj(od, doo, noc)
    if doo > od and (wszystkie or doo > t) then out[#out + 1] = { od = od, ["do"] = doo, noc = noc } end
  end
  dodaj(p.od, math.min(p.od + gr["do"] * K.GODZINA_S, p["do"]), 0)
  for abs = p.odAbs, p.doAbs - 1 do
    local start = K.startDoby(abs)
    dodaj(start + gr.od * K.GODZINA_S,
          math.min(start + K.DOBA_S + gr["do"] * K.GODZINA_S, p["do"]), abs - p.odAbs + 1)
  end
  return out, p, gr
end

-- Numer nocy pelni dla chwili t (do kluczy alarmow): 0 = poranek pierwszego
-- dnia, n = wieczor n-tego dnia i poranek po nim; nil poza pelnia.
function K.nocPelni(t)
  local p = K.pelnia(t)
  if not (t >= p.od and t < p["do"]) then return nil, p end
  local g = K.czasGry(t)
  local n = g.abs - p.odAbs
  if g.godzina >= 12 then n = n + 1 end
  return n, p
end

-- "sob 11:14-11:45, 13:14-13:45, nd 01:14-01:45" - dzien tygodnia tylko,
-- gdy sie zmienia.
function K.oknaTekst(okna)
  local czesci, dzien = {}, nil
  for _, o in ipairs(okna) do
    local d = os.date("%d.%m", o.od)
    local pre = ""
    if d ~= dzien then pre = K.DNI_TYG[os.date("*t", o.od).wday] .. " "; dzien = d end
    czesci[#czesci + 1] = pre .. os.date("%H:%M", o.od) .. "-" .. os.date("%H:%M", o["do"])
  end
  return table.concat(czesci, ", ")
end

-- Okno, w ktorym jest chwila t (albo nil), i nastepne po niej.
function K.oknoTeraz(t)
  t = t or teraz()
  local okna = K.oknaKwiatu(t)
  local teraz_, nastepne
  for _, o in ipairs(okna) do
    if t >= o.od and t < o["do"] then teraz_ = o
    elseif o.od > t and not nastepne then nastepne = o end
  end
  return teraz_, nastepne, okna
end

-- Linia z kwiatem paproci (wola zielnik). Liczy, zapisuje godzine gry
-- (doprecyzowuje zachod ksiezyca) i sprawdza, czy model przewidywal pelnie.
function K.poKwiecie(linia, t)
  t = t or teraz()
  K.licznik.kwiaty = (K.licznik.kwiaty or 0) + 1
  local g = K.zapiszObserwacje("kwiat", "1", linia, t)
  K.stan.ostatniKwiat = t
  local noc, p = K.nocPelni(t)
  local wPelni = noc ~= nil
  if not wPelni then
    info("kwiat paproci POZA przewidywana pelnia (" .. K.dataRealna(p.od) .. ") - model ksiezyca do sprawdzenia: kalendarz ksiezyc")
  else
    local okno = K.oknoTeraz(t)
    local klucz = "kwiat/" .. p.odAbs .. "/" .. noc
    if not K.stan.alarmy[klucz] then
      K.stan.alarmy[klucz] = true
      info("pierwszy kwiat paproci tej nocy o " .. K.godzinaTekst(g) .. " czasu gry"
           .. (okno and (" (okno wg modelu do " .. os.date("%H:%M", okno["do"]) .. ")") or " - poza oknem z modelu, poszerzam okno"))
    end
  end
  return { wPelni = wPelni, godzina = g.godzina + g.minuta / 60 }
end

-- Paprotka znaleziona w pelnie (wola zielnik). Kwiat, jesli jest, przychodzi
-- osobna linia zaraz po niej - wiec czekamy chwile i jesli kwiatu nie bylo,
-- zapisujemy "bez-kwiatu" z godzina gry. To jest dowod NEGATYWNY na okno
-- (noc 3: 8 paprotek bez kwiatu o 20:00-20:12, 9 po 02:48).
K.PAPROTKA_CZEKAJ_S = 1.0
function K.poPaprotce(linia, t)
  t = t or teraz()
  if not K.nocPelni(t) then return nil end
  local rekord = { czas = t, linia = linia }
  local tt = rawget(_G, "tempTimer")
  if type(tt) == "function" then
    wl.remember("timers", tt(K.PAPROTKA_CZEKAJ_S, function() K.rozstrzygnijPaprotke(rekord) end))
  end
  return rekord
end

function K.rozstrzygnijPaprotke(rekord)
  if not rekord or rekord.rozstrzygnieta then return nil end
  rekord.rozstrzygnieta = true
  if K.stan.ostatniKwiat and K.stan.ostatniKwiat >= rekord.czas then return "kwiat" end
  K.licznik.bezKwiatu = (K.licznik.bezKwiatu or 0) + 1
  K.zapiszObserwacje("bez-kwiatu", "1", rekord.linia, rekord.czas)
  return "bez-kwiatu"
end

-- Podpowiedz po "ob ksiezyc" w pelnie: raz na okno i rodzaj.
function K.podpowiedzKwiatu(polozenie, t)
  t = t or teraz()
  local p = K.pelnia(t)
  if not (t >= p.od and t < p["do"]) then return nil end
  -- gra przed chwila powiedziala, ze to jeszcze NIE pelnia ("zblizajacy sie
  -- do pelni") - jej slowo jest wazniejsze niz model (21.09: zegar o 5 min
  -- z przodu, podpowiedz "w pelni nad horyzontem" 5 min za wczesnie)
  local o = K.ostatniKsiezyc
  if o and o.faza ~= "pelnia" and (t - o.czas) <= 60 then return nil end
  local okno, nastepne = K.oknoTeraz(t)
  local tekst, klucz
  if polozenie == "za horyzontem" then
    klucz = "schowany/" .. tostring(okno and okno.od or (nastepne and nastepne.od) or 0)
    tekst = "ksiezyc pod horyzontem - kwiatu paproci teraz nie bedzie"
            .. (nastepne and ("; nastepne okno " .. K.oknaTekst({ nastepne })) or "; to byla ostatnia noc tej pelni")
  elseif okno then
    klucz = "widoczny/" .. tostring(okno.od)
    tekst = "ksiezyc w pelni nad horyzontem (" .. polozenie .. ") - SZUKAJ PAPROTKI; okno wg modelu do ok. "
            .. os.date("%H:%M", okno["do"])
  else
    klucz = "widoczny-przed/" .. tostring(nastepne and nastepne.od or 0)
    tekst = "ksiezyc w pelni na niebie (" .. polozenie .. "), ale kwiat pojawia sie dopiero ok. "
            .. K.hhmm(K.graniceKwiatu().od)
            .. " gry (noc 3: o 20:00 osiem paprotek bez kwiatu)"
            .. (nastepne and ("; okno " .. K.oknaTekst({ nastepne })) or "")
  end
  if K.stan.alarmy[klucz] then return nil end
  K.stan.alarmy[klucz] = true
  info(tekst)
  return tekst
end

-- Alarm okna kwiatu paproci, raz na okno i rodzaj: "przed" (progi.oknoPrzedS
-- wczesniej), "teraz" (od otwarcia) i "koniec" (gdy okno sie zamknie wg
-- modelu - ksiezyc zaszedl albo skonczyla sie pelnia). Wolane z tyku (co
-- progi.pasekS). Zwraca klucz alarmu albo nil.
function K.alarmOkna(t)
  t = t or teraz()
  local okno, nastepne, okna = K.oknoTeraz(t)
  local klucz, naglowek, linie
  -- noc 0 (koncowka nocy, w ktorej pelnia sie zaczyna) ma juz ramke pelni
  if okno and okno.noc == 0 then okno = nil end
  if nastepne and nastepne.noc == 0 then nastepne = nil end
  local _, pel = K.nocPelni(t)
  local pre = "okno/" .. pel.odAbs .. "/"
  if okno then
    klucz = pre .. okno.noc .. "/teraz"
    naglowek = "KWIAT PAPROCI: OKNO TERAZ, do ok. " .. os.date("%H:%M", okno["do"]) .. " (" .. K.zaIle(okno["do"] - t):gsub("^za ", "jeszcze ") .. ")"
    linie = { "szukaj paprotki - kwiat przychodzi razem z paprotka; ksiezyc: ob ksiezyc (na trakcie)" }
  elseif nastepne and t >= nastepne.od - K.progi.oknoPrzedS then
    klucz = pre .. nastepne.noc .. "/przed"
    naglowek = "KWIAT PAPROCI: okno " .. K.zaIle(nastepne.od - t) .. " (" .. os.date("%H:%M", nastepne.od) .. "-" .. os.date("%H:%M", nastepne["do"]) .. ")"
    linie = { "idz na paprocie; od ok. " .. K.hhmm(K.graniceKwiatu().od) .. " gry: szukaj paprotki" }
  else
    -- czy jakies okno wlasnie sie zamknelo? (bylo ogloszone "teraz", a juz go nie ma)
    for k in pairs(K.stan.alarmy) do
      local abs, noc = k:match("^okno/(%d+)/(%d+)/teraz$")
      if abs and not K.stan.alarmy["okno/" .. abs .. "/" .. noc .. "/koniec"] then
        K.stan.alarmy["okno/" .. abs .. "/" .. noc .. "/koniec"] = true
        K.licznik.alarmow = K.licznik.alarmow + 1
        info("okno kwiatu paproci zamkniete wg modelu (ok. " .. K.hhmm(K.graniceKwiatu()["do"])
             .. " gry; kwiat znaleziony pozniej poszerzy okno)"
             .. (nastepne and ("; nastepne " .. K.oknaTekst({ nastepne })) or "; to bylo ostatnie w tej pelni"))
        return "okno/" .. abs .. "/" .. noc .. "/koniec"
      end
    end
    return nil
  end
  if K.stan.alarmy[klucz] then return nil end
  K.stan.alarmy[klucz] = true
  K.licznik.alarmow = K.licznik.alarmow + 1
  ramkaPelni(naglowek, linie)
  return klucz
end

-- Krotki tekst o oknie do paska: "kwiat: TERAZ do 13:45" / "kwiat: 13:14-13:45 (za 1h 20min)"
-- / "kwiat: koniec w tej pelni" / nil poza pelnia.
function K.tekstOkna(t)
  t = t or teraz()
  local p = K.pelnia(t)
  if not (t >= p.od and t < p["do"]) then return nil end
  local okno, nastepne = K.oknoTeraz(t)
  if okno then return "kwiat: TERAZ do " .. os.date("%H:%M", okno["do"]) end
  if nastepne then return "kwiat: " .. os.date("%H:%M", nastepne.od) .. "-" .. os.date("%H:%M", nastepne["do"]) .. " (" .. K.zaIle(nastepne.od - t) .. ")" end
  return "kwiat: koniec w tej pelni"
end

-- ===========================================================================
-- Alarm pelni
-- ===========================================================================

ramkaPelni = function(naglowek, linie)
  local k = W.k
  cecho("\n" .. k("ozdoba") .. string.rep("=", 70) .. "<reset>")
  cecho("\n" .. k("ozdoba") .. "(kalendarz)<reset> " .. k("tytul") .. naglowek .. "<reset>")
  for _, l in ipairs(linie) do cecho("\n       " .. k("wartosc") .. l .. "<reset>") end
  cecho("\n" .. k("ozdoba") .. string.rep("=", 70) .. "<reset>\n")
end

-- Alarm raz na okno pelni: "przed" (progi.alarmPrzedS wczesniej) i "teraz".
-- zrodlo = "zegar" (z modelu) albo "gra" (linia z pelnia).
function K.alarmPelni(zrodlo, t)
  t = t or teraz()
  local p = K.pelnia(t)
  local klucz
  if t >= p.od and t < p["do"] then klucz = p.od .. "/teraz"
  elseif t >= p.od - K.progi.alarmPrzedS and t < p.od then klucz = p.od .. "/przed"
  elseif zrodlo == "gra" then klucz = "gra/" .. K.czasGry(t).abs
  else return nil end
  if K.stan.alarmy[klucz] then return nil end
  K.stan.alarmy[klucz] = true
  K.licznik.alarmow = K.licznik.alarmow + 1
  local okna, _, gr = K.oknaKwiatu(t)
  local linie = {
    "od " .. K.dataRealna(p.od) .. " do " .. K.okresDo(p.od, p["do"]) .. "  (" .. p.dni .. " dni gry, cykl " .. K.ksiezyc.okres .. " dni)",
    "kwiat paproci: SZUKAJ PAPROTKI w Orchii - kwiat przychodzi razem z paprotka",
    "okna (" .. K.hhmm(gr.od) .. "-"
      .. K.hhmm(gr["do"]) .. " czasu gry, z 3 nocy 19.09): "
      .. (#okna > 0 and K.oknaTekst(okna) or "juz zadnego"),
  }
  if klucz:find("/przed$") then
    ramkaPelni("PELNIA " .. K.zaIle(p.od - t), linie)
  elseif klucz:find("/teraz$") then
    ramkaPelni("PELNIA TERAZ - koniec " .. K.zaIle(p["do"] - t), linie)
  else
    ramkaPelni("GRA MOWI: KSIEZYC W PELNI (model przewidywal inaczej)", linie)
  end
  return klucz
end

-- ===========================================================================
-- Pasek na dole okna (jak w starym kalendarzu, ale z prawdziwego zegara)
-- ===========================================================================

K.PASEK = "WL_KAL_PASEK"
K.pasekJest = false

local function rgb(r, g, b) return string.format("<%d,%d,%d>", r, g, b) end

function K.tekstPaska(t)
  t = t or teraz()
  local g = K.czasGry(t)
  local sezon = K.sezon(g.abs)
  local ws, za = K.slonce(sezon)
  local slonce = (ws and za) and string.format("slonce %02d:00-%02d:00", ws, za) or "slonce ?"
  local p = K.pelnia(t)
  local pelnia
  if t >= p.od and t < p["do"] then
    pelnia = "PELNIA TERAZ, koniec " .. K.zaIle(p["do"] - t)
  else
    pelnia = "pelnia " .. K.dataRealna(p.od) .. " (" .. K.zaIle(p.od - t) .. ")"
  end
  local modeli = K.modeleZgodne and #K.modeleZgodne or 1
  return {
    data = string.format("%d r. %s %d (%d/%d)", g.rok, g.miesiac, g.dzienMiesiaca, g.doy, K.ROK_DNI),
    czas = K.godzinaTekst(g), sezon = sezon, slonce = slonce,
    ksiezyc = K.faza(g.abs) .. " (" .. K.wiek(g.abs) .. " d)",
    pelnia = pelnia .. (modeli > 1 and ("  [" .. modeli .. " modele]") or ""),
    okno = K.tekstOkna(t),
  }
end

function K.rysujPasek()
  if not K.ust.pasek then return false end
  local cmc = rawget(_G, "createMiniConsole")
  if type(cmc) ~= "function" then return false end
  local ok = pcall(function()
    local w, h = getMainWindowSize()
    local bh = 26
    if not K.pasekJest then
      cmc(K.PASEK, 0, h - bh, w, bh)
      setMiniConsoleFontSize(K.PASEK, 10)
      pcall(setWindowWrap, K.PASEK, 9999)
      K.pasekJest = true
    else
      moveWindow(K.PASEK, 0, h - bh)
      resizeWindow(K.PASEK, w, bh)
    end
    clearWindow(K.PASEK)
    local p = K.tekstPaska()
    local zloty, jasny, szary, blekit, zielen = rgb(220, 200, 120), rgb(200, 180, 140), rgb(140, 140, 140), rgb(160, 190, 220), rgb(180, 220, 180)
    local sep = szary .. "  |  "
    decho(K.PASEK, zloty .. " Orchia " .. jasny .. p.data .. sep .. zielen .. p.czas .. sep .. jasny .. p.sezon .. ", " .. p.slonce
          .. sep .. blekit .. "ksiezyc: " .. p.ksiezyc .. sep .. zloty .. p.pelnia
          .. (p.okno and (sep .. rgb(255, 215, 120) .. p.okno) or ""))
    -- stary pasek KAL_BAR (skrypt "Kalendarz najnowszy") ma zla skale - chowamy go
    pcall(hideWindow, "KAL_BAR")
  end)
  return ok
end

function K.schowajPasek()
  if K.pasekJest then pcall(hideWindow, K.PASEK) end
end

-- ===========================================================================
-- Ustawienia, tykanie
-- ===========================================================================

K.ust = { pasek = true, autoMin = 0 }

local function wczytajUstawienia()
  K.ust.pasek = ust("pasek", "1") ~= "0"
  K.ust.autoMin = tonumber(ust("auto_min", "0")) or 0
  for sezon in pairs({ wiosna = 1, lato = 1, jesien = 1, zima = 1 }) do
    for _, r in ipairs({ "wschod", "zachod" }) do
      local v = tonumber(ust("slonce/" .. sezon .. "/" .. r))
      if v then K.SLONCE[sezon] = K.SLONCE[sezon] or {}; K.SLONCE[sezon][r] = v end
    end
  end
end

local function wczytajObserwacje()
  K.obserwacje = {}
  for _, a in ipairs(K.ARCHIWUM) do
    K.obserwacje[#K.obserwacje + 1] = { abs = K.dzienAbs(a.rok, a.doy), faza = a.faza, zrodlo = a.zrodlo }
  end
  K.sezony = {}
  for _, s in ipairs(K.ARCHIWUM_SEZON) do K.sezony[#K.sezony + 1] = { abs = K.dzienAbs(s.rok, s.doy), sezon = s.sezon } end
  local ok, wiersze = pcall(function() return obserwacje:wszystko() end)
  if ok and type(wiersze) == "table" then
    for _, w in ipairs(wiersze) do
      local abs = K.dzienAbs(tonumber(w.rok) or 0, tonumber(w.doy) or 0)
      if w.rodzaj == "ksiezyc" and K.FAZA_INDEKS[w.wartosc] then
        local juz = false
        for _, o in ipairs(K.obserwacje) do if o.abs == abs and o.faza == w.wartosc then juz = true end end
        if not juz then K.obserwacje[#K.obserwacje + 1] = { abs = abs, faza = w.wartosc, zrodlo = "gra", czas = tonumber(w.czas), godzina = tonumber(w.godzina) } end
      elseif w.rodzaj == "sezon" then
        K.sezony[#K.sezony + 1] = { abs = abs, sezon = w.wartosc }
      end
    end
  end
  -- Samonaprawa zegara z bazy: ostatni przeskok fazy ksiezyca (dwa "ob
  -- ksiezyc" o roznych fazach blisko siebie) zapisany PO ostatnim ruszeniu
  -- kotwicy to pomiar polnocy, ktorego kotwica z bazy moze jeszcze nie znac
  -- (21.09.2026: reczne "ustaw" o 16:00, przeskok o 17:30 - po reload zegar
  -- bylby znow 5 min z przodu).
  if ok and type(wiersze) == "table" then
    local zapis = tonumber(ust("kotwica_zapis")) or 0
    local ksiezycowe = {}
    for _, w in ipairs(wiersze) do
      if w.rodzaj == "ksiezyc" and K.FAZA_INDEKS[w.wartosc] and tonumber(w.czas) then
        ksiezycowe[#ksiezycowe + 1] = { faza = w.wartosc, czas = tonumber(w.czas) }
      end
    end
    table.sort(ksiezycowe, function(a, b) return a.czas < b.czas end)
    for i = #ksiezycowe, 2, -1 do
      local a, b = ksiezycowe[i - 1], ksiezycowe[i]
      if b.czas <= zapis then break end
      if a.faza ~= b.faza and (b.czas - a.czas) <= K.progi.przeskokMaxS then
        local przes = K.poPrzeskokuFazy(a, b.faza, b.czas)
        if przes then K.stan.samonaprawa = { przes = przes, czas = b.czas }; break end
      end
    end
  end
  K.wybierzModel()
end
K.wczytajObserwacje = wczytajObserwacje

local function zapomnijTimer(id)
  local lista = wl.ids and wl.ids.timers
  if not lista then return end
  for i = #lista, 1, -1 do if lista[i] == id then table.remove(lista, i); break end end
end

local idTyku, idAuto

function K.tyk()
  pcall(K.alarmPelni, "zegar")
  pcall(K.alarmOkna)
  pcall(K.rysujPasek)
end

local function zaplanujTyk()
  local t = rawget(_G, "tempTimer")
  if type(t) ~= "function" then return end
  idTyku = wl.remember("timers", t(K.progi.pasekS, function()
    zapomnijTimer(idTyku); idTyku = nil
    K.tyk()
    zaplanujTyk()
  end))
end

local function zaplanujAuto()
  local t = rawget(_G, "tempTimer")
  if type(t) ~= "function" or K.ust.autoMin <= 0 then return end
  idAuto = wl.remember("timers", t(K.ust.autoMin * 60, function()
    zapomnijTimer(idAuto); idAuto = nil
    if K.ust.autoMin > 0 then
      K.autoCzeka = true
      send("ob ksiezyc", false)
      -- w budynku gra odpowiada "Nie ma tu niczego takiego." - bez slowa
      -- "ksiezyc"; flaga nie moze wtedy czekac na cudza linie z ksiezycem
      t(3, function() K.autoCzeka = false end)
      zaplanujAuto()
    end
  end))
end

-- Stary skrypt z profilu ("Kalendarz najnowszy", WARLOCK_KAL): wylaczamy
-- na czas sesji - jego pasek liczyl czas ze zla skala, a trigger ^(.*)$
-- ogladal kazda linie. Trwale: tools/profil_wylacz_przejete.py (Mudlet
-- zamkniety). Nie kasujemy nic z profilu.
function K.uspijStary()
  local kal = rawget(_G, "WARLOCK_KAL")
  if type(kal) ~= "table" then return false end
  pcall(function()
    if type(kal.config) == "table" then kal.config.enabled = false; kal.config.virtualClockEnabled = false end
    local rt = kal.runtime or {}
    for _, id in ipairs(rt.trigs or {}) do pcall(killTrigger, tostring(id)) end
    for _, id in ipairs(rt.aliases or {}) do pcall(killAlias, tostring(id)) end
    if rt.virtualTimer then pcall(killTimer, tostring(rt.virtualTimer)) end
    if rt.syncTimer then pcall(killTimer, tostring(rt.syncTimer)) end
    if rt.resizeHandler then pcall(killAnonymousEventHandler, rt.resizeHandler) end
    rt.trigs, rt.aliases, rt.virtualTimer, rt.resizeHandler = {}, {}, nil, nil
    pcall(hideWindow, "KAL_BAR")
  end)
  return true
end

-- ===========================================================================
-- Triggery (wszystkie tylko czytaja)
-- ===========================================================================

local function trigger(spec)
  spec.obserwator = true
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end

local function linia() return tostring(rawget(_G, "line") or "") end

trigger{
  path = "/nowe/kalendarz/data", name = "kalendarz-data", active = true,
  patterns = { { "substring", "Dzisiejszy dzien jest" } },
  sample = "Zastanawiasz sie chwile... Dzisiejszy dzien jest pierwszym dniem miesiaca Kosar-ran poswieconego Katanowi i Sethowi, bedacy jednoczesnie osiemdziesiatym pierwszym dniem 273 roku istnienia swiata.",
  code = function()
    local l = linia()
    local r = K.rozbiorData(l)
    if r then K.poDacie(r, l) end
    local s = K.sezonZTekstu(l)
    if s then K.poSezonie(s, l) end
  end,
}

trigger{
  path = "/nowe/kalendarz/czas", name = "kalendarz-czas", active = true,
  patterns = {
    { "substring", "pomiedzy godzina" }, { "substring", "ze jest poludnie" },
    { "substring", "iz jest polnoc" }, { "substring", "na zewnatrz jest teraz" },
    { "substring", "okolo godziny" },
  },
  sample = "Przypatrujac sie tarczy slonecznej znikajacej juz za horyzontem wydaje ci sie iz jest pomiedzy godzina dwudziesta a dwudziesta pierwsza.",
  code = function()
    local l = linia()
    local r = K.rozbiorCzas(l)
    if r then
      local w, h = K.poCzasie(r, l)
      if w == "rozjazd" then
        -- "tarczy slonecznej znikajacej za horyzontem" = zachod (20:00 latem),
        -- "wschodzacego slonca" = wschod - to pewniejsze niz sam przedzial godzin
        -- (19.09 gracz ustawil 21:00 przy zachodzie i zegar byl godzine z przodu)
        local g = K.czasGry()
        local ws, za = K.slonce(K.sezon(g.abs))
        local nl = txt.norm(l)
        local sugestia = "HH:MM"
        if nl:find("znikajac") and za then sugestia = string.format("%02d:00 (to zachod slonca)", za)
        elseif nl:find("wschodzac") and ws then sugestia = string.format("%02d:00 (to wschod slonca)", ws) end
        info(string.format("czas z gry: %s, a zegar mowi %s - jesli to sie powtarza, przestaw: kalendarz ustaw %s",
          txt.clean(l):match("pomiedzy godzina.*$") or r.rodzaj, K.godzinaTekst(g), sugestia))
      end
    end
    local s = K.sezonZTekstu(l)
    if s then K.poSezonie(s, l) end
  end,
}

trigger{
  path = "/nowe/kalendarz/slonce", name = "kalendarz-slonce", active = true,
  patterns = {
    { "substring", "Slonce chowa sie za horyzontem" },
    { "substring", "Slonce powoli i majestatycznie wylania sie zza horyzontu" },
    { "substring", "Slonce powoli wychyla sie nad horyzont" },
    -- las (19.09.2026): zachod i wschod maja tam wlasne zdania
    { "substring", "Slonce, polyskujac czerwienia, zachodzi" },
    { "substring", "Slonce wznosi sie nad horyzontem" },
  },
  sample = "Slonce chowa sie za horyzontem. Swiat pograza sie powoli w mroku nocy.",
  code = function()
    local l = linia()
    local rodzaj = K.rozbiorSlonca(l)
    if rodzaj then
      local w = K.poSloncu(rodzaj, l)
      if w.przestawienie then
        info(string.format("%s slonca %s czasu gry zamiast o %02d:00 - zegar przestawiony o %+d min (restart serwera?)",
          rodzaj, K.hhmm(w.godzina), w.pelna,
          math.floor(w.przestawienie / 60 + 0.5)))
      elseif w.korekta then
        info(string.format("%s slonca: zegar dostrojony o %+d s (mediana %d pomiarow)", rodzaj, w.korekta, K.progi.fazaPomiarow))
      elseif w.nauczone or w.potwierdzone then
        info(string.format("%s slonca o %02d:00 czasu gry (%s) - zapamietane", rodzaj, w.pelna, w.sezon))
      elseif not w.strojenie then
        -- Podpowiadamy GODZINE, nie "HH:MM". 26.09.2026: zegar spieszyl sie
        -- o 1 h 08 min, gra napisala tylko "zachod o 18:08 zamiast o 17:00",
        -- a gracz - kierujac sie rozmyta odpowiedzia "czas" ("pomiedzy
        -- siedemnasta a dziewietnasta") - wpisal "kalendarz ustaw 19:00"
        -- i odsunal zegar jeszcze o dwie godziny. Slonce wie lepiej niz "czas":
        -- ta linia PADA w chwili wschodu/zachodu, wiec godzina jest dokladna.
        info(string.format("%s slonca o %s czasu gry zamiast o %02d:00 - jesli to restart serwera, "
          .. "nastepny wschod/zachod przestawi zegar (albo od razu: kalendarz ustaw %02d:00)",
          rodzaj, K.godzinaTekst(K.czasGry()), w.cel, w.cel))
      end
    end
  end,
}

trigger{
  path = "/nowe/kalendarz/ksiezyc", name = "kalendarz-ksiezyc", active = true,
  patterns = { { "substring", "ksiezyc" }, { "substring", "czarna plama" } },
  sample = "Na niebosklonie, tuz nad zachodnim horyzontem, wisi ksiezyc w pierwszej kwadrze.",
  code = function()
    local l = linia()
    local faza = K.rozbiorKsiezyca(l)
    if not faza then return end
    if K.autoCzeka then
      -- odpowiedz na automatyczne "ob ksiezyc" - nie zasmieca ekranu
      K.autoCzeka = false
      pcall(deleteLine)
    end
    -- gdzie ksiezyc wisi (albo ze go nie ma) - do okien kwiatu paproci
    local polozenie = K.rozbiorPolozenia(l)
    if polozenie then K.poPolozeniu(polozenie, l) end
    if faza ~= "niewidoczny" then
      local w = K.poKsiezycu(faza, l)
      if w and not w.sprzeczne and w.przewidywana == faza then
        local p = K.pelnia()
        cecho("\n" .. W.k("drugoplan") .. "(kalendarz) ksiezyc: " .. faza .. ", zgodnie z zegarem; pelnia "
              .. K.dataRealna(p.od) .. " (" .. K.zaIle(p.od - teraz()) .. ")<reset>\n")
      end
    end
    -- po ewentualnym przeliczeniu modelu: czy to pora na kwiat paproci
    if polozenie then K.podpowiedzKwiatu(polozenie) end
    local s = K.sezonZTekstu(l)
    if s then K.poSezonie(s, l) end
  end,
}

function K.poSezonie(sezon, l, t)
  t = t or teraz()
  local g = K.czasGry(t)
  local ostatni = K.sezony[#K.sezony]
  if ostatni and ostatni.abs == g.abs and ostatni.sezon == sezon then return end
  K.licznik.sezon = K.licznik.sezon + 1
  K.sezony[#K.sezony + 1] = { abs = g.abs, sezon = sezon }
  K.zapiszObserwacje("sezon", sezon, l, t)
end

-- ===========================================================================
-- Komendy
-- ===========================================================================

local function wypiszModele(zgodne, t)
  for _, m in ipairs(zgodne) do
    local p = K.pelnia(t, m)
    local _, d = K.zDniaAbs(K.ostatniNow(K.czasGry(t).abs, m))
    W.wiersz(string.format("cykl %d dni", m.okres),
      string.format("pelnia %s - %s (now DOY %d)%s", K.dataRealna(p.od), K.okresDo(p.od, p["do"]), d,
        (m == K.ksiezyc) and "  *" or ""))
  end
end

function K.panel(t)
  t = t or teraz()
  local g = K.czasGry(t)
  local sezon = K.sezon(g.abs)
  local ws, za = K.slonce(sezon)
  local model, zgodne = K.wybierzModel()
  local p = K.pelnia(t)
  W.naglowek("KALENDARZ", "Orchia, " .. g.rok .. " rok istnienia swiata")
  W.pusta()
  W.wiersz("dzis", string.format("%s %d  (dzien %d/%d roku), %s", g.miesiac, g.dzienMiesiaca, g.doy, K.ROK_DNI, sezon))
  W.wiersz("godzina", K.godzinaTekst(g) .. "   (doba gry = 2 h realne, godzina = 5 min)")
  if ws and za then
    local nw, nz = g.startDoby + ws * K.GODZINA_S, g.startDoby + za * K.GODZINA_S
    if nw <= t then nw = nw + K.DOBA_S end
    if nz <= t then nz = nz + K.DOBA_S end
    W.wiersz("slonce", string.format("wschod %02d:00 (najblizszy o %s), zachod %02d:00 (o %s)", ws,
      os.date("%H:%M", nw), za, os.date("%H:%M", nz)))
  end
  W.wiersz("polnoc gry", "co 2 h: " .. os.date("%H:%M", g.startDoby) .. ", " .. os.date("%H:%M", g.startDoby + K.DOBA_S) .. ", ...")
  local pt = K.stan.potwierdzenie
  if pt then
    W.wiersz("zegar", W.skroc("potwierdzony przez gre " .. K.zaIle(pt.czas - t):gsub("^za ", "") .. " (" .. pt.co .. ")", W.WNETRZE - 18))
  else
    W.wiersz("zegar", "w tej sesji jeszcze nie potwierdzony przez gre - kalendarz sync", W.K.uwaga)
  end
  W.przegroda()
  W.wiersz("ksiezyc", string.format("%s (%d. dzien cyklu %d-dniowego)", K.faza(g.abs), K.wiek(g.abs), model.okres))
  if t >= p.od and t < p["do"] then
    W.wiersz("PELNIA", "TERAZ - do " .. K.dataRealna(p["do"]) .. " (" .. K.zaIle(p["do"] - t) .. ")", W.K.dobrze)
  else
    W.wiersz("pelnia", K.dataRealna(p.od) .. " - " .. K.okresDo(p.od, p["do"]) .. "  (" .. K.zaIle(p.od - t) .. ")", W.K.dobrze)
  end
  local okna, _, gr = K.oknaKwiatu(t)
  W.wiersz("kwiat paproci", "szukaj paprotki - w pelnie, od ok. " .. K.hhmm(gr.od)
    .. " do ok. " .. K.hhmm(gr["do"]) .. " czasu gry")
  W.akapit(string.format("okna w czasie realnym: %s  (granice z 3 nocy 19.09.2026; kazdy kwiat wczesniej/pozniej je poszerza - kalendarz okna)",
    #okna > 0 and K.oknaTekst(okna) or "juz zadnego w tej pelni"), 2)
  if #zgodne > 1 then
    W.wiersz("uwaga", #zgodne .. " modele cyklu pasuja do obserwacji (* = roboczy):", W.K.uwaga)
    wypiszModele(zgodne, t)
    local r = K.dzienRozstrzygajacy(g.abs, zgodne)
    if r then
      local od, doo = K.startDoby(r), K.startDoby(r + 1)
      W.akapit("rozstrzygnie jedno \"ob ksiezyc\" miedzy " .. K.dataRealna(od) .. " a " .. K.dataRealna(doo)
               .. " (dzien " .. r - K.dzienAbs(g.rok, 0) .. " roku) - albo szybciej: kalendarz auto", 2)
    end
  elseif #zgodne == 0 then
    W.wiersz("uwaga", "zadne z " .. #K.OKRESY .. " dlugosci cyklu nie pasuje do obserwacji - kalendarz ksiezyc", W.K.zle)
  else
    local _, nowD = K.zDniaAbs(K.ostatniNow(g.abs, model))
    W.wiersz("cykl", string.format("%d dni; now DOY %d, nastepny %d (2 pelnie, styczen 2026)",
      model.okres, nowD, nowD + model.okres))
  end
  W.przegroda()
  W.akapit("obserwacji ksiezyca: " .. #K.obserwacje .. "; kalendarz ksiezyc - lista; kalendarz sync - data, czas i ksiezyc z gry; "
           .. "kalendarz auto [min] - ob ksiezyc co N minut; kalendarz pasek - pasek na dole", 2)
  W.stopka()
end

function K.listaKsiezyca(t)
  t = t or teraz()
  local model, zgodne = K.wybierzModel()
  W.naglowek("KSIEZYC", #K.obserwacje .. " obserwacji, " .. #zgodne .. " zgodnych modeli")
  W.pusta()
  local posortowane = {}
  for _, o in ipairs(K.obserwacje) do posortowane[#posortowane + 1] = o end
  table.sort(posortowane, function(a, b) return a.abs < b.abs end)
  for _, o in ipairs(posortowane) do
    local r, d = K.zDniaAbs(o.abs)
    local ok = K.faza(o.abs) == o.faza
    local kolor = (not ok) and W.K.zle or nil
    local zrodlo = o.zrodlo or "gra"
    if o.zrodlo == "gra" and o.czas then zrodlo = "gra " .. os.date("%d.%m %H:%M", o.czas) end
    W.wiersz(string.format("DOY %d (%d d)", d, K.wiek(o.abs)),
             W.skroc(o.faza .. (ok and "" or "  [model: " .. K.faza(o.abs) .. "]") .. "   " .. zrodlo, W.WNETRZE - 16), kolor)
  end
  W.przegroda()
  wypiszModele(zgodne, t)
  local g = K.czasGry(t)
  W.pusta()
  W.akapit("fazy: " .. table.concat(K.FAZY, ", "), 2)
  W.akapit(string.format("dzis %s = %d. dzien cyklu (faza zmienia sie o polnocy gry, co %.1f dnia); "
    .. "gra nazywa now \"czarna plama\" na niebie", K.faza(g.abs), K.wiek(g.abs), model.okres / 8), 2)
  W.stopka()
end

wl.komenda{
  komenda = "kalendarz", regex = "^kalendarz$", sample = "kalendarz", grupa = "kalendarz",
  opis = "kalendarz Orchii: data i godzina gry, wschod/zachod, ksiezyc i NASTEPNA PELNIA (czas realny)",
  code = function() K.panel() end,
}
function K.listaOkien(t)
  t = t or teraz()
  local okna, p, gr = K.oknaKwiatu(t, nil, true)   -- takze te, ktore juz minely w tej pelni
  local wPelni = t >= p.od and t < p["do"]
  local function hh(h) return K.hhmm(h) end
  W.naglowek("KWIAT PAPROCI", wPelni and "pelnia trwa" or ("pelnia " .. K.dataRealna(p.od)))
  W.pusta()
  W.wiersz("jak", "szukaj paprotki - kwiat przychodzi razem z paprotka (w pelnie)")
  W.wiersz("od", hh(gr.od) .. " czasu gry (" .. gr.zrodloOd .. ")")
  W.wiersz("do", hh(gr["do"]) .. " czasu gry (" .. gr.zrodloDo .. ")")
  W.akapit("z 19.09.2026: o 20:00-20:12 osiem paprotek bez kwiatu, od 21:25 kwiaty, po ~02:48 znow bez kwiatu, "
           .. "choc ksiezyc wisial jeszcze nisko nad zachodnim horyzontem", 2)
  if #gr.bezKwiatu > 0 then
    local godz = {}
    for i, h in ipairs(gr.bezKwiatu) do if i <= 12 then godz[#godz + 1] = hh(h) end end
    W.wiersz("bez kwiatu", #gr.bezKwiatu .. " paprotek w pelnie o: " .. table.concat(godz, " ") .. (#gr.bezKwiatu > 12 and " ..." or ""), W.K.drugoplan)
  end
  W.przegroda()
  local bylo = false
  for _, o in ipairs(okna) do
    local stan, kolor
    if t >= o.od and t < o["do"] then stan, kolor = "TERAZ, do " .. os.date("%H:%M", o["do"]) .. " (" .. K.zaIle(o["do"] - t):gsub("^za ", "jeszcze ") .. ")", W.K.dobrze
    elseif o["do"] <= t then stan, kolor = "minelo", W.K.drugoplan
    else stan = K.zaIle(o.od - t) end
    bylo = true
    W.wiersz(o.noc == 0 and "noc 0 (koncowka)" or ("noc " .. o.noc), K.dataRealna(o.od) .. " - " .. os.date("%H:%M", o["do"]) .. "   " .. stan, kolor)
  end
  if not bylo then W.srodkiem("brak okien do pokazania", nil, W.K.drugoplan) end
  W.pusta()
  W.akapit("alarm: ramka 5 min przed kazdym oknem i na jego poczatku, linia przy zamknieciu; pasek na dole pokazuje najblizsze okno. "
           .. "Godziny zaleza od zegara gry (kalendarz sync). Kwiat znaleziony poza oknem poszerza je; paprotki bez kwiatu sa tylko zapisywane.", 2)
  W.stopka()
end

wl.komenda{
  komenda = "kalendarz okna", regex = "^kalendarz okna$", sample = "kalendarz okna", grupa = "kalendarz",
  opis = "okna kwiatu paproci w tej (albo najblizszej) pelni: ktore minelo, ktore trwa, za ile nastepne",
  code = function() K.listaOkien() end,
}
wl.komenda{
  komenda = "kalendarz ksiezyc", regex = "^kalendarz ksiezyc$", sample = "kalendarz ksiezyc", grupa = "kalendarz",
  opis = "obserwacje ksiezyca i modele cyklu, ktore do nich pasuja",
  code = function() K.listaKsiezyca() end,
}
wl.komenda{
  komenda = "kalendarz sync", regex = "^kalendarz sync$", sample = "kalendarz sync", grupa = "kalendarz",
  opis = "wysyla data, czas i ob ksiezyc - zegar i ksiezyc sprawdzaja sie z gra",
  code = function()
    send("data", false); send("czas", false); send("ob ksiezyc", false)
    info("wyslano: data, czas, ob ksiezyc")
  end,
}
wl.komenda{
  komenda = "kalendarz pasek", regex = "^kalendarz pasek(?: (wl|wyl))?$", sample = "kalendarz pasek wl", grupa = "kalendarz",
  opis = "pasek z data, godzina i pelnia na dole okna: kalendarz pasek wl / wyl",
  code = function()
    local m = matches or {}
    local co = m[2]
    if co == "wyl" then K.ust.pasek = false; ustaw("pasek", "0"); K.schowajPasek(); info("pasek wylaczony")
    elseif co == "wl" then K.ust.pasek = true; ustaw("pasek", "1"); K.rysujPasek(); info("pasek wlaczony")
    else
      local p = K.tekstPaska()
      info("pasek " .. (K.ust.pasek and "wlaczony" or "wylaczony") .. ": " .. p.data .. " | " .. p.czas .. " | " .. p.ksiezyc .. " | " .. p.pelnia)
    end
  end,
}
wl.komenda{
  komenda = "kalendarz auto", regex = "^kalendarz auto(?: (\\d+|wyl))?$", sample = "kalendarz auto 10", grupa = "kalendarz",
  opis = "co N minut wysyla \"ob ksiezyc\" (odpowiedz znika z ekranu) - zaweza model cyklu; kalendarz auto wyl",
  code = function()
    local m = matches or {}
    local co = m[2]
    if co == "wyl" then
      K.ust.autoMin = 0; ustaw("auto_min", "0")
      if idAuto then pcall(killTimer, tostring(idAuto)); zapomnijTimer(idAuto); idAuto = nil end
      info("auto wylaczone")
    elseif co and co ~= "" then
      K.ust.autoMin = math.max(tonumber(co) or K.progi.autoMinDomyslne, 1); ustaw("auto_min", K.ust.autoMin)
      if idAuto then pcall(killTimer, tostring(idAuto)); zapomnijTimer(idAuto); idAuto = nil end
      zaplanujAuto()
      info("co " .. K.ust.autoMin .. " min wysylam ob ksiezyc (odpowiedz kasuje z ekranu; gdy ksiezyc pod horyzontem - nic nie wiadomo)")
    else
      info("auto: " .. (K.ust.autoMin > 0 and ("co " .. K.ust.autoMin .. " min") or "wylaczone") .. "  (kalendarz auto 10 / kalendarz auto wyl)")
    end
  end,
}
wl.komenda{
  komenda = "wl kalendarz", regex = "^wl kalendarz$", sample = "wl kalendarz", grupa = "diagnostyka",
  opis = "stan kalendarza: kotwica zegara, pomiary fazy doby, liczniki, baza",
  code = function()
    local g = K.czasGry()
    W.naglowek("KALENDARZ", "diagnostyka")
    W.pusta()
    W.wiersz("kotwica", string.format("DOY %d roku %d zaczal sie %s (unix %d)", K.kotwica.doy, K.kotwica.rok,
      os.date("%d.%m %H:%M:%S", K.kotwica.unix), K.kotwica.unix))
    W.wiersz("faza doby", string.format("polnoc gry o %s realnie (UTC %s), co 7200 s", os.date("%H:%M:%S", g.startDoby), os.date("!%H:%M:%S", g.startDoby)))
    local med = mediana(K.pomiaryFazy)
    W.wiersz("pomiary slonca", #K.pomiaryFazy .. " odchylek" .. (med and string.format(", mediana %+.0f s", med) or "")
      .. " (korekta powyzej " .. K.progi.fazaKorektaS .. " s przy >= 3 pomiarach)")
    W.wiersz("slonce", (function()
      local out = {}
      for sezon, s in pairs(K.SLONCE) do out[#out + 1] = string.format("%s %s-%s", sezon, tostring(s.wschod or "?"), tostring(s.zachod or "?")) end
      table.sort(out)
      return table.concat(out, "; ")
    end)())
    W.wiersz("sezony", #K.sezony .. " obserwacji, dzis: " .. K.sezon(g.abs))
    W.wiersz("liczniki", string.format("data %d, czas %d, slonce %d, ksiezyc %d (polozen %d), sezon %d, kwiatow %d, paprotek bez kwiatu %d",
      K.licznik.data, K.licznik.czas, K.licznik.slonce, K.licznik.ksiezyc, K.licznik.polozen or 0, K.licznik.sezon,
      K.licznik.kwiaty or 0, K.licznik.bezKwiatu or 0))
    local zk = K.zachodKsiezyca()
    W.wiersz("zachod ksiezyca", string.format("%s gry (%s; widoczny do %s, schowany od %s)",
      K.hhmm(zk.godzina), zk.zrodlo,
      zk.widoczny and string.format("%.2f", zk.widoczny) or "-", zk.schowany and string.format("%.2f", zk.schowany) or "-"))
    W.wiersz("korekty", string.format("dnia %d, fazy doby %d; alarmow pelni %d",
      K.licznik.korektDnia, K.licznik.korektFazy, K.licznik.alarmow))
    W.wiersz("baza", obserwacje.rodzaj .. ", obserwacji " .. tostring(obserwacje:ile{}) .. "; pasek " .. (K.ust.pasek and "wl" or "wyl")
      .. "; auto " .. (K.ust.autoMin > 0 and (K.ust.autoMin .. " min") or "wyl"))
    W.wiersz("stary skrypt", rawget(_G, "WARLOCK_KAL") and "WARLOCK_KAL w pamieci - uspiony na sesje (trwale: tools/profil_wylacz_przejete.py)" or "brak w pamieci")
    W.stopka()
  end,
}

wl.komenda{
  komenda = "kalendarz ustaw", regex = "^kalendarz ustaw (\\d{1,2}):(\\d{2})$", sample = "kalendarz ustaw 12:00", grupa = "kalendarz",
  opis = "reczne ustawienie godziny gry (po restarcie serwera): kalendarz ustaw [HH:MM] - dzien zostaje, faza doby sie przesuwa",
  code = function()
    local m = matches or {}
    local hh, mm = tonumber(m[2]), tonumber(m[3])
    if not hh or not mm or hh > 23 or mm > 59 then info("kalendarz ustaw HH:MM, np. kalendarz ustaw 12:00"); return end
    local przes = K.ustawGodzine(hh, mm)
    info(string.format("godzina gry ustawiona na %02d:%02d (zegar przesuniety o %+d min); pelnia: %s",
      hh, mm, math.floor(przes / 60 + 0.5), K.dataRealna(K.pelnia().od)))
    if math.abs(przes) >= 2 * K.MINUTA_S then
      info(W.k("drugoplan") .. "uwaga: odpowiedz na 'czas' jest rozmyta (tuz po wschodzie gra mowi \"miedzy piata a siodma\", "
           .. "a jest ok. 06:00) - zegar sam sie stroi ze wschodow/zachodow i z przeskoku fazy ksiezyca; "
           .. "'kalendarz ustaw' tylko po restarcie serwera<reset>")
    end
    K.rysujPasek()
  end,
}
wl.komenda{
  komenda = "wl kalendarz reset", regex = "^wl kalendarz reset$", sample = "wl kalendarz reset", grupa = "diagnostyka",
  opis = "przywraca domyslna kotwice zegara (z logow 11-17.09.2026) i kasuje pomiary slonca; obserwacje zostaja",
  code = function()
    K.kotwica = { unix = K.KOTWICA_DOMYSLNA.unix, rok = K.KOTWICA_DOMYSLNA.rok, doy = K.KOTWICA_DOMYSLNA.doy }
    zapiszKotwice()
    K.pomiaryFazy = {}
    zapiszPomiary()
    K.duzeOdchylki = {}
    for sezon in pairs({ wiosna = 1, lato = 1, jesien = 1, zima = 1 }) do
      for _, r in ipairs({ "wschod", "zachod" }) do ustaw("slonce/" .. sezon .. "/" .. r, "") end
    end
    K.SLONCE = { lato = { wschod = 4, zachod = 20 }, jesien = { wschod = 7, zachod = 17, przypuszczenie = true } }
    info("kotwica zegara: " .. os.date("%d.%m.%Y %H:%M:%S", K.kotwica.unix) .. " = poczatek DOY " .. K.kotwica.doy .. " roku " .. K.kotwica.rok)
  end,
}

-- ===========================================================================
-- Start
-- ===========================================================================

wczytajKotwice()
wczytajUstawienia()
wczytajPomiary()
wczytajObserwacje()
K.uspijStary()
K.tyk()
zaplanujTyk()
zaplanujAuto()

local rh = rawget(_G, "registerAnonymousEventHandler")
if type(rh) == "function" then
  wl.remember("handlers", rh("sysWindowResizeEvent", function() pcall(K.rysujPasek) end))
end

end
