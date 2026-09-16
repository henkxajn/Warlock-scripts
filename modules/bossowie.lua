-- ---------------------------------------------------------------------------
-- modules/bossowie.lua - BOSSOWIE: dziennik zabic, alarm, karta.
--
-- PO CO
--   Uzytkownik (16.09.2026): "zrobmy nowa rzecz: Bossowie; i tutaj bedziemy
--   zapisywac z logow co bossy dropuja, co nosza itd." Co nosza i zostawiaja,
--   zbiera juz zbrojownia (rozklad, oglad, walka, cialo, rytual) - dla kazdego
--   moba. Ten modul doklada to, czego tam nie ma:
--
--   1. SLOWNIK - kto jest bossem (modules/wiedza/bossowie.lua). Bez niego baza
--      nie odroznia bossa od splugawionego wariantu zwyklego gobora.
--   2. DZIENNIK ZABIC - po "Zabiles <boss>." / "<Gorzom> zabil <boss>." zapis
--      czasu i miejsca (GMCP). Z czasem wyjdzie z tego, co ile odradza sie
--      ktory boss. Dotad nigdzie nie bylo zapisu, KIEDY cos zginelo.
--   3. ALARM - gdy boss pojawi sie w linii z gry (opis lokacji, "przybywa",
--      pierwszy cios), jedna ramka: kto, gdzie, co nosi wartego uwagi, czym
--      bije, kiedy ostatnio zabity. Czyli podpowiedz PRZED walka, nie po.
--      O jednym bossie raz na progi.alarmS (10 min) - inaczej przy kazdym
--      ciosie bylaby ramka.
--   4. KARTA - "bossowie" (lista) i "bossowie [imie]" (wszystko, co wiem).
--
-- MODUL NICZEGO NIE WYSYLA DO GRY. Czyta linie, pisze do wlasnej bazy
-- (Database_wlbossowie.db) i rysuje. Oba triggery sa obserwatorami: linie
-- "Zabiles ..." dzieli juz z podpowiedzia zbrojowni i dwoma triggerami
-- starego zestawu - zaden z nich nie zmienia wspolnego stanu.
--
-- W grze:  bossowie, bossowie [imie], bossowie dziennik, wl bossowie
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/bossowie.lua wymaga wl.txt (modules/wspolne/narzedzia.lua)")
assert(wl.baza, "modules/bossowie.lua wymaga wl.baza (modules/wspolne/baza.lua)")
assert(wl.bossowie and wl.bossowie.SPIS, "modules/bossowie.lua wymaga slownika wl.bossowie (modules/wiedza/bossowie.lua)")
assert(wl.widok and wl.widok.tablica, "modules/bossowie.lua wymaga wl.widok.tablica (modules/wiedza/widok.lua)")

local B = wl.bossowie
local W = wl.widok
local T = W.tablica

B.progi = {
  alarmS = 10 * 60,     -- o tym samym bossie - raz na 10 minut
  wRamceRzeczy = 4,     -- ile rzeczy pokazac w alarmie, zanim skrocimy
  wRamceBroni = 2,      -- ile broni z walki pokazac w alarmie
  wRamceNazwa = 36,     -- do ilu znakow ciac nazwe rzeczy w alarmie
}

-- ===========================================================================
-- Dziennik zabic
-- ===========================================================================
-- Jeden wiersz na zabicie. "boss" to nazwa ze slownika (mianownik), "nazwa" -
-- tak, jak stala w linii (biernik, z ewentualnym "splugawiony").

local dziennik = wl.baza.otworz{
  nazwa = "wlbossowie", tabela = "zabicia",
  pola = {
    boss = "", nazwa = "", kto = "",
    domena = "", obszar = "", lokacja = "", idLokacji = "",
    kiedy = wl.baza.CZAS,
  },
  indeks = { "boss" },
}
B.dziennik = dziennik

B.licznik = { zabic = 0, alarmow = 0, wyciszonych = 0, liniiAlarmu = 0 }
B.ostatniAlarm = {}   -- nazwa bossa -> os.time() ostatniej ramki

local function teraz() return os.time() end

-- Gdzie jestem - z GMCP paczki, tak jak zbrojownia.
local function gdzieJestem()
  local zb = rawget(wl, "zbrojownia")
  if type(zb) == "table" and type(zb.gdzieJestem) == "function" then
    local ok, g = pcall(zb.gdzieJestem)
    if ok and type(g) == "table" then return g end
  end
  return {}
end

-- "2026-09-16 19:24:40" -> sekundy (os.time) albo nil.
function B.czasZTekstu(tekst)
  local Y, M, D, h, m, s = tostring(tekst or ""):match("^(%d+)%-(%d+)%-(%d+)%s+(%d+):(%d+):?(%d*)")
  if not Y then return nil end
  return os.time{ year = tonumber(Y), month = tonumber(M), day = tonumber(D),
                  hour = tonumber(h), min = tonumber(m), sec = tonumber(s) or 0 }
end

-- "2 dni temu", "3 godz. temu", "15 min temu", "przed chwila".
function B.ileTemu(tekst, terazS)
  local t = B.czasZTekstu(tekst)
  if not t then return "" end
  local d = (terazS or teraz()) - t
  if d < 60 then return "przed chwila" end
  if d < 3600 then return math.floor(d / 60) .. " min temu" end
  if d < 86400 then return math.floor(d / 3600) .. " godz. temu" end
  local dni = math.floor(d / 86400)
  return dni .. (dni == 1 and " dzien temu" or " dni temu")
end

-- "2026-09-16 19:24:40" -> "16.09 19:24"
function B.krotkaData(tekst)
  local M, D, h, m = tostring(tekst or ""):match("^%d+%-(%d+)%-(%d+)%s+(%d+):(%d+)")
  if not M then return tostring(tekst or "") end
  return D .. "." .. M .. " " .. h .. ":" .. m
end

-- Zabicia danego bossa, od najnowszego.
function B.zabicia(wpis)
  local lista = dziennik:znajdz{ boss = wpis.nazwa }
  table.sort(lista, function(a, b) return tostring(a.kiedy) > tostring(b.kiedy) end)
  return lista
end

-- Zapis zabicia. 'nazwa' - jak w linii gry, 'kto' - "ja" albo imie najemnika.
-- Zwraca wpis slownika i numer zabicia (ktory to raz) albo nil, gdy to nie boss.
function B.zabity(nazwa, kto)
  local wpis = B.znajdz(nazwa)
  if not wpis then return nil end
  local g = gdzieJestem()
  local domena, obszar = B.domenaZObszaru(g.obszar)
  dziennik:dodaj{
    boss = wpis.nazwa, nazwa = wl.txt.clean(nazwa), kto = kto or "ja",
    domena = domena, obszar = obszar,
    lokacja = g.lokacja or "", idLokacji = g.idLokacji or "",
  }
  B.licznik.zabic = B.licznik.zabic + 1
  return wpis, #B.zabicia(wpis)
end

-- ===========================================================================
-- Co wiem o bossie - z katalogu zbrojowni
-- ===========================================================================
-- Nazwy, pod ktorymi ten boss siedzi w katalogu: mianownik ze slownika
-- i wariant "splugawiony" (slowo stoi przed rzeczownikiem: "dumny wladczy
-- splugawiony hobgoblin").
function B.warianty(wpis)
  local n = wpis.nazwa
  local przed, ostatnie = n:match("^(.*%s)(%S+)$")
  if przed then return { n, przed .. "splugawiony " .. ostatnie } end
  return { n, "splugawiony " .. n }
end

-- Wiersze katalogu znalezisk o TYM okazie (trafienie dokladne), z obu wariantow
-- nazwy, bez powtorek.
local function wierszeBossa(wpis)
  local zb = rawget(wl, "zbrojownia")
  if type(zb) ~= "table" then return {} end
  local out, widziane = {}, {}
  for _, nazwa in ipairs(B.warianty(wpis)) do
    for _, z in ipairs(zb.coWypadaZ(nazwa)) do
      local klucz = tostring(z._row_id or (z.skad .. "|" .. z.zrodlo .. "|" .. z.nazwa))
      if z.trafienie == "dokladne" and not widziane[klucz] then
        widziane[klucz] = true
        out[#out + 1] = z
      end
    end
  end
  return out
end

-- Rzeczy widziane przy tym bossie (kazde zrodlo: rozklad, oglad, walka, cialo,
-- rytual), polaczone z katalogiem przedmiotow po rdzeniu - tak samo, jak robi
-- to podpowiedz po zabiciu. Zwraca liste { nazwa, skadLista = {...}, wpis = <z
-- katalogu albo nil>, powod = "suma 15" | nil, ile = n } posortowana: najpierw
-- warte uwagi, potem ocenione, potem reszta - oraz osobno liste broni z walki.
function B.rzeczy(wpis)
  local zb = rawget(wl, "zbrojownia")
  if type(zb) ~= "table" then return {}, {} end
  local katalog = zb.przedmioty:wszystko()
  local wg = {}
  local kolejnosc = {}
  local bije = {}
  for _, z in ipairs(wierszeBossa(wpis)) do
    if z.skad ~= "rozklad-pusty" and (z.nazwa or "") ~= "" then
      if z.skad == "walka" then bije[#bije + 1] = z.nazwa end
      local r = wg[z.rdzen]
      if not r then
        r = { nazwa = z.nazwa, zWalki = (z.skad == "walka"), skady = {}, skadLista = {}, ile = 0, rdzen = z.rdzen }
        wg[z.rdzen] = r
        kolejnosc[#kolejnosc + 1] = r
      elseif r.zWalki and z.skad ~= "walka" then
        -- mianownik/dopelniacz z rozkladu albo ogladu jest czytelniejszy
        -- niz narzednik z walki ("matowym smuklym buzdyganem")
        r.nazwa, r.zWalki = z.nazwa, false
      end
      r.ile = r.ile + (tonumber(z.ile) or 1)
      if not r.skady[z.skad] then
        r.skady[z.skad] = true
        r.skadLista[#r.skadLista + 1] = z.skad
      end
    end
  end
  for _, r in ipairs(kolejnosc) do
    for _, p in ipairs(katalog) do
      if wl.lup.rdzen(p.nazwa) == r.rdzen and wl.lup.toSamo(p.nazwa, r.nazwa) then
        r.wpis = p
        r.nazwa = p.nazwa
        local tak, powod = zb.warteUwagi(p)
        if tak then r.powod = powod end
        break
      end
    end
  end
  table.sort(kolejnosc, function(a, b)
    local wa = (a.powod and 0 or (a.wpis and 1 or 2))
    local wb = (b.powod and 0 or (b.wpis and 1 or 2))
    if wa ~= wb then return wa < wb end
    return a.nazwa < b.nazwa
  end)
  -- czym bije: bez powtorek
  local widziane, bron = {}, {}
  for _, n in ipairs(bije) do
    local k = wl.txt.norm(n)
    if not widziane[k] then widziane[k] = true; bron[#bron + 1] = n end
  end
  return kolejnosc, bron
end

-- Ostatnie miejsce, w ktorym cokolwiek po nim znaleziono (obszar z GMCP).
function B.gdzieWidziany(wpis)
  local najnowszy = nil
  for _, z in ipairs(wierszeBossa(wpis)) do
    if (z.obszar or "") ~= "" then
      if not najnowszy or tostring(z.kiedy) > tostring(najnowszy.kiedy) then najnowszy = z end
    end
  end
  if not najnowszy then return "", "" end
  return najnowszy.obszar, najnowszy.kiedy
end

local function cena(miedz)
  miedz = tonumber(miedz) or 0
  if miedz <= 0 then return "" end
  local o = rawget(wl, "ocen")
  if type(o) == "table" and type(o.miedzNaTekst) == "function" then return o.miedzNaTekst(miedz) end
  return tostring(miedz)
end

-- Krotki opis rzeczy do alarmu: "matowy smukly buzdygan (32 zl 80 sr)".
local function rzeczKrotko(r)
  local nazwa = W.skroc(r.nazwa, B.progi.wRamceNazwa)
  if r.powod then
    local w = r.wpis
    local dopisek = r.powod
    if r.powod == "wartosc" then dopisek = cena(w and w.wartosc) end
    return nazwa .. " (" .. dopisek .. ")"
  end
  if r.wpis then return nazwa end
  return nazwa .. " (?)"
end

-- ===========================================================================
-- Alarm
-- ===========================================================================
-- Kolor linii jak w alarmach (RGB, bo setFgColor bierze skladowe).
B.kolorLinii = { 230, 80, 80 }

local function podswietl()
  local wybierz = rawget(_G, "selectCurrentLine")
  local ustaw = rawget(_G, "setFgColor")
  if type(wybierz) ~= "function" or type(ustaw) ~= "function" then return false end
  wybierz()
  ustaw(B.kolorLinii[1], B.kolorLinii[2], B.kolorLinii[3])
  local zresetuj = rawget(_G, "resetFormat")
  if type(zresetuj) == "function" then zresetuj() end
  return true
end

-- Linie, na ktorych boss juz NIE ZYJE albo o ktorych mowi inny trigger:
-- zabicie, rozklad, branie z ciala, rytual.
local NIE_ALARMUJ = {
  "^zabiles ", "^%S+ zabil ", "^cialo ", "^bierzesz ", "^zauwazasz przy",
  "^wez ", "^rozkazujesz ", "^pogrzeb", "^odprawiasz",
}

function B.liniaDoAlarmu(linia)
  local n = wl.txt.norm(linia or ""):gsub("^[> ]+", "")
  if n == "" then return false end
  for _, wz in ipairs(NIE_ALARMUJ) do
    if n:find(wz) then return false end
  end
  return true
end

-- Tresc alarmu (bez rysowania) - do testu. Zwraca liste linii tekstu.
function B.trescAlarmu(wpis, terazS)
  local rzeczy, bron = B.rzeczy(wpis)
  local zabicia = B.zabicia(wpis)
  local out = {}

  local gdzie = wpis.domena or ""
  if (wpis.obszar or "") ~= "" then gdzie = gdzie .. " / " .. wpis.obszar end
  local kiedy = ""
  if #zabicia > 0 then
    kiedy = "zabity " .. #zabicia .. "x, ostatnio " .. B.ileTemu(zabicia[1].kiedy, terazS)
  else
    local obszar, data = B.gdzieWidziany(wpis)
    if data and data ~= "" then kiedy = "lup ostatnio " .. B.ileTemu(data, terazS) else kiedy = "jeszcze nie zabity" end
  end
  local kto = wpis.nazwa .. (wpis.niepewny and " (?)" or "")
  if wpis.przydomek then
    kto = kto .. " = " .. wpis.przydomek .. (wpis.przydomekPewny == false and " (?)" or "")
  end
  out[#out + 1] = { rodzaj = "kto", tekst = kto, gdzie = gdzie, kiedy = kiedy }

  local warte, reszta = {}, 0
  for _, r in ipairs(rzeczy) do
    if r.powod and #warte < B.progi.wRamceRzeczy then warte[#warte + 1] = rzeczKrotko(r)
    else reszta = reszta + 1 end
  end
  if #warte > 0 then
    out[#out + 1] = { rodzaj = "nosi", tekst = table.concat(warte, ", ")
                      .. (reszta > 0 and ("  (+" .. reszta .. " innych)") or "") }
  elseif #rzeczy > 0 then
    local nazwy = {}
    for i = 1, math.min(#rzeczy, B.progi.wRamceRzeczy) do nazwy[#nazwy + 1] = rzeczy[i].nazwa end
    out[#out + 1] = { rodzaj = "nosi", tekst = "nic powyzej progow; " .. table.concat(nazwy, ", ")
                      .. (#rzeczy > B.progi.wRamceRzeczy and ("  (+" .. (#rzeczy - B.progi.wRamceRzeczy) .. ")") or "") }
  else
    out[#out + 1] = { rodzaj = "nosi", tekst = "nic jeszcze nie widzialem - ocen go: ocen " .. wpis.nazwa }
  end
  if #bron > 0 then
    local kilka = {}
    for i = 1, math.min(#bron, B.progi.wRamceBroni) do kilka[#kilka + 1] = W.skroc(bron[i], B.progi.wRamceNazwa + 8) end
    out[#out + 1] = { rodzaj = "bije", tekst = table.concat(kilka, ", ")
                      .. (#bron > B.progi.wRamceBroni and ("  (+" .. (#bron - B.progi.wRamceBroni) .. ")") or "") }
  end
  if (wpis.uwaga or "") ~= "" then out[#out + 1] = { rodzaj = "uwaga", tekst = wpis.uwaga } end
  return out
end

local function rysujAlarm(wpis)
  local k = W.kb
  local linie = B.trescAlarmu(wpis)
  for _, l in ipairs(linie) do
    if l.rodzaj == "kto" then
      cecho("\n" .. k("ozdoba") .. "(boss)<reset> " .. k("tytul") .. l.tekst .. "<reset>"
            .. k("drugoplan") .. "  -  " .. l.gdzie .. "  -  " .. l.kiedy .. "<reset>")
    elseif l.rodzaj == "nosi" then
      cecho("\n       " .. k("etykieta") .. "nosi: <reset>" .. k("wartosc") .. W.skroc(l.tekst, 180) .. "<reset>")
    elseif l.rodzaj == "bije" then
      cecho("\n       " .. k("etykieta") .. "bije: <reset>" .. k("wartosc") .. W.skroc(l.tekst, 120) .. "<reset>")
    elseif l.rodzaj == "uwaga" then
      cecho("\n       " .. k("uwaga") .. l.tekst .. "<reset>")
    end
  end
  cecho("\n")
end

-- Boss w linii: raz na progi.alarmS ramka i kolor linii.
-- Zwraca wpis, gdy ramka poszla; nil, gdy cicho.
function B.alarm(linia, terazS)
  B.licznik.liniiAlarmu = B.licznik.liniiAlarmu + 1
  if not B.liniaDoAlarmu(linia) then return nil end
  local wpis = B.wLinii(linia)
  if not wpis then return nil end
  local t = terazS or teraz()
  local ostatnio = B.ostatniAlarm[wpis.nazwa]
  if ostatnio and (t - ostatnio) < B.progi.alarmS then
    B.licznik.wyciszonych = B.licznik.wyciszonych + 1
    return nil
  end
  -- Kolor tylko na linii, ktora otwiera ramke. Kolorowanie kazdej linii
  -- z imieniem bossa zamienialoby cala walke w czerwona sciane i zaglusza
  -- alarmy krytyczne (pekniecie broni), ktore tez sa czerwone.
  podswietl()
  B.ostatniAlarm[wpis.nazwa] = t
  B.licznik.alarmow = B.licznik.alarmow + 1
  rysujAlarm(wpis)
  return wpis
end

-- ===========================================================================
-- Triggery
-- ===========================================================================

local function trigger(spec)
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end

-- Zabicie. Te same dwa wzorce, co podpowiedz zbrojowni (zbrojownia_ui.lua):
-- Twoje "Zabiles X." i "<Gorzom> zabil X." - cialo lezy tak samo. Obserwator:
-- nic nie wysyla, pisze tylko do wlasnej bazy.
trigger{
  path = "/nowe/bossowie/zabicie", name = "bossowie-zabicie", active = true,
  obserwator = true,
  patterns = {
    { "regex", "^[> ]*Zabiles (.+)\\.$" },
    { "regex", "^[> ]*([A-Z]\\S*) zabil (.+)\\.$" },
  },
  sample = "Zabiles wielkiego poteznego minotaura.",
  code = function()
    local m = matches or {}
    local nazwa, kto
    if m[3] then nazwa, kto = m[3], m[2] else nazwa, kto = m[2], "ja" end
    if not nazwa then return end
    local wpis, ktory = B.zabity(nazwa, kto)
    if not wpis then return end
    local zabicia = B.zabicia(wpis)
    local poprzednio = zabicia[2] and ("  poprzednio " .. B.ileTemu(zabicia[2].kiedy)) or "  pierwszy raz w dzienniku"
    cecho("\n" .. W.kb("ozdoba") .. "(boss)<reset> " .. W.kb("tytul") .. wpis.nazwa .. "<reset>"
          .. W.kb("drugoplan") .. "  zapisany w dzienniku: " .. tostring(ktory) .. ". raz" .. poprzednio .. "<reset>\n")
  end,
}

-- Alarm: boss wspomniany w linii. Wzorzec zbudowany ze slownika (rdzenie
-- slow + koncowka do 4 liter, (?i)). Zaslepka rex nie zna \w{0,4} ani (?i) -
-- sprawdza go tools/sprawdz_wzorce.py, a rozbior w Lua (B.wLinii) test
-- karmi prawdziwymi liniami.
trigger{
  path = "/nowe/bossowie/alarm", name = "bossowie-alarm", active = true,
  obserwator = true,
  patterns = { { "regex", B.wzorzecTriggera() } },
  sample = "Wielki potezny minotaur wyprowadza uderzenie ozdobnym starozytnym buzdyganem, lecz Gorzom zastawia sie plomienista kunsztowna paweza otoczona delikatna szara poswiata.",
  code = function()
    B.alarm(tostring(rawget(_G, "line") or ""))
  end,
}

-- ===========================================================================
-- Karta i lista
-- ===========================================================================

-- Domena do listy: "Aer_morkir-Carm_morkir" -> "Aer_morkir" (dwa czlony
-- z podkresleniem to nazwa dwoch krain jednej domeny), ale "Dol-Guldur"
-- i "Camond-Adar" zostaja - tam myslnik jest czescia nazwy.
function B.krotkaDomena(domena)
  domena = tostring(domena or "")
  local przed = domena:match("^([^-]+)-")
  if przed and przed:find("_", 1, true) then return przed end
  return domena
end

local function podpisZabic(wpis)
  local zabicia = B.zabicia(wpis)
  if #zabicia == 0 then return "-", "" end
  return #zabicia .. "x", B.krotkaData(zabicia[1].kiedy)
end

function B.lista()
  local doOdkrycia = B.nierozpoznane()
  T.naglowek("BOSSOWIE", #B.SPIS .. " rozpoznanych, " .. #doOdkrycia .. " do odkrycia")
  T.pusta()
  -- kolumny: nazwa 34 (najdluzsza w slowniku ma 33), domena/obszar 28,
  -- zabic 3, kiedy 5 (sama data) = 34+2+28+2+3+1+5 = 75 = WNETRZE
  local k = W.kb
  local naglowek = k("drugoplan") .. W.pole("boss", 34) .. "  " .. W.pole("domena / obszar", 28) .. "  "
                   .. W.pole("zab", 3) .. " " .. W.pole("kiedy", 5) .. "<reset>"
  T.linia(naglowek, 75)
  local posortowane = {}
  for _, w in ipairs(B.SPIS) do posortowane[#posortowane + 1] = w end
  table.sort(posortowane, function(a, b)
    if a.domena ~= b.domena then return (a.domena or "") < (b.domena or "") end
    return wl.txt.norm(a.nazwa) < wl.txt.norm(b.nazwa)
  end)
  for _, w in ipairs(posortowane) do
    local gdzie = B.krotkaDomena(w.domena)
    if (w.obszar or "") ~= "" then gdzie = gdzie .. " / " .. w.obszar end
    local ile, kiedy = podpisZabic(w)
    kiedy = kiedy:match("^(%S+)") or kiedy      -- sama data; godzina jest na karcie
    local nazwa = w.nazwa .. (w.niepewny and " (?)" or "")
    T.linia(k(w.niepewny and "uwaga" or "wartosc") .. W.pole(nazwa, 34) .. "<reset>  "
            .. k("drugoplan") .. W.pole(gdzie, 28) .. "<reset>  "
            .. k(ile == "-" and "drugoplan" or "akcent") .. W.pole(ile, 3) .. "<reset> "
            .. k("drugoplan") .. W.pole(kiedy, 5) .. "<reset>", 75)
  end
  -- Tabliczki kapitana: ilu bossow z rejestru gry nie ma jeszcze twarzy.
  T.przegroda()
  local naSwiat = {}
  for _, t in ipairs(doOdkrycia) do naSwiat[t.swiat] = (naSwiat[t.swiat] or 0) + 1 end
  local czesci = {}
  for _, sw in ipairs(B.SWIATY) do
    if naSwiat[sw] then czesci[#czesci + 1] = sw .. " " .. naSwiat[sw] end
  end
  T.ozdobnik("do odkrycia: " .. (#czesci > 0 and table.concat(czesci, ", ") or "nic"))
  T.akapit("Tabliczki kapitana balonu wymieniaja bossow po przydomkach ('Krol Minotaurow'), nie po nazwach z walki. "
           .. "Wpisz: bossowie orchia / bossowie srodziemie - cala tabliczka z tym, co juz rozpoznane.")
  T.pusta()
  local legenda = "bossowie [imie] - karta;  bossowie dziennik - ostatnie zabicia;  zab = ile razy w dzienniku"
  T.linia(k("drugoplan") .. W.skroc(legenda, 75) .. "<reset>", W.dlugosc(W.skroc(legenda, 75)))
  T.stopka()
end

-- Cala tabliczka jednego swiata: przydomek i mob, gdy go znamy.
function B.tabliczkaLista(swiat)
  local k = W.kb
  local wpisy = {}
  for _, t in ipairs(B.PRZYDOMKI) do
    if t.swiat == swiat then wpisy[#wpisy + 1] = t end
  end
  local rozpoznanych = 0
  for _, t in ipairs(wpisy) do if B.mobPrzydomka(t.przydomek) then rozpoznanych = rozpoznanych + 1 end end
  T.naglowek(swiat:upper(), #wpisy .. " na tabliczce, rozpoznanych " .. rozpoznanych)
  T.pusta()
  -- kolumny: nr 3, przydomek 44, odstep 1, mob 27 = 75
  T.linia(k("drugoplan") .. W.pole("nr", 3) .. W.pole("przydomek z tabliczki", 44) .. " " .. W.pole("mob w grze", 27) .. "<reset>", 75)
  for i, t in ipairs(wpisy) do
    local mob = B.mobPrzydomka(t.przydomek)
    local kim = mob and (mob.nazwa .. (mob.przydomekPewny == false and " (?)" or "")) or "?"
    T.linia(k("drugoplan") .. W.pole(tostring(i), 3) .. "<reset>"
            .. k(mob and "wartosc" or "drugoplan") .. W.pole(t.przydomek, 44) .. "<reset> "
            .. k(mob and (mob.przydomekPewny == false and "uwaga" or "dobrze") or "drugoplan") .. W.pole(kim, 27) .. "<reset>", 75)
  end
  T.pusta()
  T.akapit("'?' = nie wiem jeszcze, ktory mob to jest. Gdy go spotkasz i zabijesz, powiedz mi - dopisze do slownika. "
           .. "Karta: bossowie [nazwa moba].")
  T.stopka()
end

function B.karta(wpis)
  local k = W.kb
  local rzeczy, bron = B.rzeczy(wpis)
  local zabicia = B.zabicia(wpis)
  local gdzie = wpis.domena or ""
  if (wpis.obszar or "") ~= "" then gdzie = gdzie .. " / " .. wpis.obszar end

  T.naglowek(wpis.nazwa, gdzie)
  T.pusta()
  if wpis.niepewny then T.wiersz("uwaga", "czy to na pewno boss? - domysl, nie dowod", W.KB.uwaga) end
  if wpis.przydomek then
    T.wiersz("przydomek", W.skroc(wpis.przydomek, W.WNETRZE - 16 - 1)
             .. (wpis.przydomekPewny == false and "  (domysl)" or ""),
             wpis.przydomekPewny == false and W.KB.uwaga or nil)
    local sw = B.swiat(wpis)
    if sw ~= "" then T.wiersz("swiat", sw) end
  else
    T.wiersz("przydomek", "brak na tabliczce kapitana (moze nie byc oficjalnym bossem)", W.KB.drugoplan)
  end
  -- Wiersz "etykieta: wartosc" ma 16 znakow etykiety, wiec na wartosc
  -- zostaje WNETRZE - 16 = 59; tniemy do 58, bo T.wiersz sam nie tnie.
  local NA_WARTOSC = W.WNETRZE - 16 - 1
  local obszar, data = B.gdzieWidziany(wpis)
  T.wiersz("widziany", W.skroc(obszar ~= "" and (obszar .. "  (" .. B.krotkaData(data) .. ")") or "-", NA_WARTOSC))
  if #zabicia > 0 then
    T.wiersz("zabity", W.skroc(#zabicia .. "x, ostatnio " .. B.krotkaData(zabicia[1].kiedy)
             .. " (" .. B.ileTemu(zabicia[1].kiedy) .. ")", NA_WARTOSC))
    if (zabicia[1].lokacja or "") ~= "" then T.wiersz("ostatnio w", W.skroc(zabicia[1].lokacja, NA_WARTOSC)) end
  else
    T.wiersz("zabity", "nic w dzienniku (dziennik liczy od 16.09.2026)", W.KB.drugoplan)
  end
  if #bron == 0 then
    T.wiersz("bije", "-")
  else
    for i, b in ipairs(bron) do T.wiersz(i == 1 and "bije" or "", W.skroc(b, NA_WARTOSC)) end
  end
  if (wpis.uwaga or "") ~= "" then T.wiersz("notka", W.skroc(wpis.uwaga, NA_WARTOSC)) end

  T.przegroda()
  if #rzeczy == 0 then
    T.akapit("Nic jeszcze przy nim nie widzialem. Zrob 'ocen " .. wpis.nazwa .. "' w walce albo nie chowaj ciala - rozklad wypisze pelny spis.")
  else
    T.ozdobnik("nosi i zostawia  " .. #rzeczy)
    -- nazwa 44, skad 16, ocena 13 = 44+1+16+1+13 = 75
    for _, r in ipairs(rzeczy) do
      local skad = table.concat(r.skadLista or {}, ",")
      local ocena, kolor
      if r.powod then
        ocena = (r.powod == "wartosc") and cena(r.wpis and r.wpis.wartosc) or r.powod
        kolor = "dobrze"
      elseif r.wpis then
        local w = r.wpis
        if w.rodzaj == "bron" then ocena = "suma " .. tostring(w.suma or 0)
        elseif w.rodzaj == "zbroja" then ocena = "ochrona " .. tostring(w.ochronaWartosc or 0)
        else ocena = cena(w.wartosc) end
        kolor = "wartosc"
      else
        ocena = "nie ocenialem"
        kolor = "drugoplan"
      end
      T.linia(k(r.powod and "dobrze" or "wartosc") .. W.pole(r.nazwa, 44) .. "<reset> "
              .. k("drugoplan") .. W.pole(skad, 16) .. "<reset> "
              .. k(kolor) .. W.pole(ocena, 13) .. "<reset>", 75)
    end
  end
  if (wpis.zrodlo or "") ~= "" then
    T.przegroda()
    T.akapit("skad wiem, ze to boss: " .. wpis.zrodlo)
  end
  T.stopka()
end

function B.dziennikLista()
  local wszystkie = dziennik:wszystko()
  table.sort(wszystkie, function(a, b) return tostring(a.kiedy) > tostring(b.kiedy) end)
  T.naglowek("DZIENNIK", #wszystkie .. " zabic")
  T.pusta()
  if #wszystkie == 0 then
    T.akapit("Pusto. Dziennik zapelnia sie sam po 'Zabiles <boss>' - i liczy od 16.09.2026.")
  else
    local k = W.kb
    for i = 1, math.min(#wszystkie, 20) do
      local z = wszystkie[i]
      local gdzie = z.lokacja ~= "" and z.lokacja or (z.obszar ~= "" and z.obszar or z.domena)
      -- data 11, boss 30, kto 8, gdzie 22 = 11+2+30+2+8+2+22 = 77 -> gdzie 20
      T.linia(k("drugoplan") .. W.pole(B.krotkaData(z.kiedy), 11) .. "<reset>  "
              .. k("wartosc") .. W.pole(z.boss, 30) .. "<reset>  "
              .. k("drugoplan") .. W.pole(z.kto, 8) .. "<reset>  "
              .. k("drugoplan") .. W.pole(gdzie, 20) .. "<reset>", 75)
    end
    if #wszystkie > 20 then T.linia(k("drugoplan") .. "  ... i " .. (#wszystkie - 20) .. " wczesniejszych<reset>", 10 + #tostring(#wszystkie - 20) + 14) end
  end
  T.stopka()
end

-- Szuka bossa po fragmencie nazwy ("minotaur", "mastah", "uruk").
function B.szukaj(fraza)
  local f = wl.txt.norm(fraza)
  local wpis = B.znajdz(f)
  if wpis then return wpis end
  for _, w in ipairs(B.SPIS) do
    if wl.txt.norm(w.nazwa):find(f, 1, true) then return w end
  end
  for _, w in ipairs(B.SPIS) do
    if B.wLinii(f) == w then return w end
  end
  -- po przydomku z tabliczki ("bossowie krol minotaurow")
  for _, w in ipairs(B.SPIS) do
    if w.przydomek and wl.txt.norm(w.przydomek):find(f, 1, true) then return w end
  end
  return nil
end

-- Przydomek z tabliczki pasujacy do frazy, gdy zaden mob nie pasuje.
function B.szukajPrzydomka(fraza)
  local f = wl.txt.norm(fraza)
  if f == "" then return nil end
  for _, t in ipairs(B.PRZYDOMKI) do
    if wl.txt.norm(t.przydomek):find(f, 1, true) then return t end
  end
  return nil
end

function B.komenda(arg)
  arg = wl.txt.trim(arg or "")
  if arg == "" then return B.lista() end
  local n = wl.txt.norm(arg)
  if n == "dziennik" then return B.dziennikLista() end
  for _, sw in ipairs(B.SWIATY) do
    if n == wl.txt.norm(sw) then return B.tabliczkaLista(sw) end
  end
  local wpis = B.szukaj(arg)
  if wpis then return B.karta(wpis) end
  local t = B.szukajPrzydomka(arg)
  if t then
    wl.info("'" .. t.przydomek .. "' (" .. t.swiat .. ") jest na tabliczce kapitana, ale nie wiem jeszcze, ktory mob to jest"
            .. " - gdy go spotkasz, powiedz mi. Cala tabliczka: bossowie " .. wl.txt.norm(t.swiat))
    return
  end
  wl.info("nie znam bossa " .. string.format("%q", arg) .. " - spis: bossowie")
end

wl.komenda{
  komenda = "bossowie", regex = "^bossowie$", sample = "bossowie",
  grupa = "bossowie", opis = "bossowie: spis ze slownika, ile razy zabity i kiedy ostatnio",
  code = function() B.komenda("") end,
}
wl.komenda{
  komenda = "bossowie [imie]", regex = "^bossowie (.+)$", sample = "bossowie minotaur",
  grupa = "bossowie", opis = "karta bossa: gdzie, co nosi i zostawia (z ocena), czym bije, zabicia",
  podkomendy = {
    { "bossowie dziennik", "ostatnie zabicia bossow: kiedy, kto, gdzie" },
    { "bossowie orchia", "tabliczka kapitana: 25 przydomkow Orchii i ktore moby juz rozpoznane" },
    { "bossowie srodziemie", "tabliczka kapitana: 35 przydomkow Srodziemia i ktore moby juz rozpoznane" },
  },
  code = function() B.komenda(matches[2]) end,
}
wl.komenda{
  komenda = "wl bossowie", regex = "^wl bossowie$", sample = "wl bossowie",
  grupa = "diagnostyka",
  opis = "stan bossow: slownik, dziennik, alarmy w tej sesji",
  code = function()
    local ile = #dziennik:wszystko()
    wl.info(string.format("bossowie: %d rozpoznanych, %d przydomkow na tabliczkach (%d do odkrycia), %d zabic w dzienniku, baza: %s; ta sesja: zabic %d, alarmow %d (wyciszonych %d, linii sprawdzonych %d)",
      #B.SPIS, #B.PRZYDOMKI, #B.nierozpoznane(), ile, wl.baza.silnik(), B.licznik.zabic, B.licznik.alarmow, B.licznik.wyciszonych, B.licznik.liniiAlarmu))
  end,
}

end
