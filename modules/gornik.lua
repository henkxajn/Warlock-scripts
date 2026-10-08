-- ---------------------------------------------------------------------------
-- modules/gornik.lua - AUTOMATYCZNY GORNIK: bale z wozu, podpora, kucie az do
-- przebicia sciany, zbieranie rudy, ruda do wozu, bale - i od nowa.
--
-- PO CO
--   Prosba 07.10.2026: "chce miec automatycznego gornika, czyli skrypt ktory
--   bedzie mi zabieral bale z wozu, ustawial bale i wsuwal bal czyli tworzyl
--   podpore, potem kul az do otworzenia przejscia, zbieral rudy z ziemi
--   i zanosil do wozu, bral bale znowu wracal do kopalni itd." Do tego baza
--   kopaln, "tak aby skrypt wiedzial jakie sa wejscia, jakimi komendami sie
--   wchodzi do kopalni".
--   Nastepca skryptu "Gornik" z profilu (/gs): tamten robil JEDNA runde
--   (ustaw bal x2, wsun bal, JEDNO "kuj na X", "wez rudy" + "wez wegle")
--   i stawal - a gdy kucie urwalo sie przed przebiciem, czekal w nieskonczonosc.
--   Usypiamy go przy ladowaniu, "/gs" przejmuje ten modul.
--
-- CO MOWI GRA (log 2026-10-07#10-32-27, kopalnia cyny i miedzi na stoku
-- Samotnej Gory: 10 przebitych scian, 10 podpor; liczby = wystapienia)
--   Strome, skaliste zbocze Samotnej Gory.        przed kopalnia, tu stoi woz
--   Wchodzisz do starej kopalni w stoku Samotnej Gory.          11   wejscie
--     (komendy log nie pokazuje - brak echa; modul uczy sie jej z pierwszego
--      recznego wejscia, przez sysDataSendRequest, jak mapper paczki)
--   Kopalnia w stokach Ereboru.          21  wejscie, lokacja STALA (wiki: tu
--                                            nic sie nie wykopie, podpora zbedna)
--   Przodek gorniczy pod Ereborem.       92  chodnik; ostatni ma tylko wyjscie
--                                            "wschod" - tam jest sciana
--   wez bale z wozu:   "\tDrewniany bal jest zbyt ciezki abys mogl go uniesc."
--                      (po jednej linii na kazdy bal, ktory zostal - 180), potem
--                      "Bierzesz trzy drewniane bale z prostego drewnianego wozu
--                      zaprzegnietego w wlochatego krepego kuca."          8
--   ustaw bal:         "Z trudem unosisz drewniany bal i opierasz go przy
--                      jednej ze scian."                                  20
--                      "Ustaw co?" (bez bala w rekach)                     2
--   wsun bal:          "Aby zbic stemple, potrzebujesz jeszcze gwozdzi."   1
--                      (gwozdzie byly w plecaku: wez gwozdzie z plecaka)
--                      "Zaczynasz prace nad zbijaniem calej podpory."     10
--                      "Zbijasz pierwszy bal, mocujac go do gornej belki." 10
--                      "Zbijasz drugi bal, mocujac go do gornej belki."    10
--                      "Oglednie przygladasz sie calosci, dobijasz mlotkiem
--                      kilka gwozdzi i konczysz prace nad podpora."       10
--                      "Tunel jest juz wystarczajaco dobrze zabezpieczony." 1
--   ustaw bal przy dwoch stojacych stemplach ("Tunel jest podparty dwoma
--   balami." w opisie): "Nie ustawisz wiekszej ilosci bali."  (log 20:40)
--   kuj na zachod:     "Zaczynasz kuc na zachod."                         12
--                      "Kujesz stalowym dlugim oskardem sciane."         326
--                      "Skala peka, rozsypujac sie. W powstalej stercie
--                      gruzu zauwazasz matowa szara skale."               69
--                      "Sciana peka. Korytarz przedluza sie na zachod."   10
--                      "Przestajesz kuc sciane."  1  - KAZDA komenda w trakcie
--                      kucia je przerywa: w trakcie nic nie wysylamy
--   wez rudy:          "Bierzesz siedem ciemnych czerwonych skal i cztery
--                      matowe szare skaly."  (ruda lezy tam, gdzie kujesz)
--   wloz rudy do wozu: "Wkladasz ... do prostego drewnianego wozu ..."
--   wloz wegle do wozu: "Wloz co do czego?" (wegla tu nie ma)              8
--   spis lokacji:      "Ciemna czerwona skala, osiem piaskowych czarnych
--                      kamieni i dwie matowe szare skaly." - ruda zostawiona
--                      po drodze; "piaskowe czarne kamienie" to gruz
--   Jedna komenda "kuj" kuje do przebicia (26-33 uderzenia). Wiki pisze
--   o przerwie co 3 uderzenia - w tym logu jej nie bylo, ale gdyby kucie
--   stanelo bez "Sciana peka", modul po K.KUCIE_CISZA_S kuje dalej.
-- Z WIKI (zalacznik gracza 07.10.2026, nie z logu):
--   "Skala peka, rozsypujac sie na drobne kawaleczki." - za mala umiejetnosc
--   "Czujesz ze twoje umiejetnosci gornicze poprawily sie."
--   za duzo skal na podlodze = nie da sie chodzic ani kuc (brzmienia nie znamy)
--   podpora = 3 bale: 2 x "ustaw bal" (stemple) + "wsun bal" (stropnica, gwozdzie)
-- Z KODU STAREGO SKRYPTU "Gornik" (nie z dzisiejszego logu):
--   "Masz zbyt malo gwozdzi ... aby zbic cala konstrukcje"
--
-- CYKL (gornik start)
--   przy wozie:  wloz rudy do wozu -> wez bale z wozu (3 na podpore) -> wejscie
--   w kopalni:   idz w kierunku kucia do sciany (lokacja bez tego wyjscia)
--                -> podpora (pomijana w lokacji stalej) -> kuj do przebicia
--                -> wez rudy -> wracaj; po drodze podnies rude, ktora lezy
--   wyjscie:     komenda wyjscia (tu "gora") -> przy wozie -> od nowa
--   Stop: brak bali (albo udzwigniesz mniej niz 3), brak gwozdzi, walka,
--   kondycja <= G.HP_STOP, nieznana odpowiedz, ktorej nie umiemy przeczekac,
--   lokacja spoza kopalni, test antybotowy (medrzec.lua), gornik stop / F9.
--
-- BAZA KOPALN (Database_wlgornik.db, tabela kopalnie)
--   przed / wejscie / chodnik  - nazwy lokacji (gmcp.Room.Glance.nazwa) i
--                                obszary (gmcp.Room.Info.obszar), id z GMCP
--   komenda_wejscia / _wyjscia - jak sie wchodzi i wychodzi
--   kierunek                   - w ktora strone kujemy
--   zbieraj / odkladaj         - komendy po przebiciu i przy wozie (";")
--   Uczy sie sam: id lokacji, komendy wejscia i wyjscia (ostatnia wyslana
--   komenda przy przejsciu przed -> wejscie), kierunku (z "Zaczynasz kuc na
--   X"), nazwy chodnika. Nowa kopalnia: stan przed nia, "gornik nowa [nazwa]",
--   wejdz raz recznie i raz zacznij kuc - reszte modul zapisze sam.
--
-- PIERWSZY DZIEN W GRZE (log 2026-10-07#20-40-24, 6 scian w jednym przebiegu)
--   PO CIEMKU: chodnik rosnie z kazda sciana (przodek po 3, 5, 7, 8, 9 i 10
--     lokacjach), a dziesiata byla CIEMNA: "Panujacy mrok nie pozwala ci
--     dokladnie okreslic gdzie sie znajdujesz." + "Zdaje ci sie ze nie ma stad
--     wyjscia." - gra (i GMCP) nie podaje wtedy wyjsc, choc one sa (15.09:
--     "Zdaje ci sie ze nie ma stad wyjscia." i zaraz "se" do Kuzni). Modul
--     stawal "nie widze drogi powrotnej". Teraz w lokacji ciemnej (linia mroku
--     albo GMCP bez wyjscia, ktorym wlasnie przyszlismy) idzie NA PAMIEC:
--     z powrotem po prostu kierunkiem powrotu, a w strone sciany probuje
--     kierunku kucia - "Nie widzisz zadnego wyjscia prowadzacego na zachod."
--     znaczy wtedy "tu jest sciana" (podpora i kucie), a nie stop.
--     "Tam juz przeciez jest wykopane przejscie!" (odpowiedz na "kuj", gdy
--     przejscie jest) = idziemy dalej. Po ciemku gra gubi drugi przymiotnik
--     rudy ("ciemna skale", "trzy matowe skaly") - G.metal rozstrzyga po
--     pierwszym, wsrod rud tej kopalni.
--   WEGIEL W REKACH: pierwszy start z 13 weglami z drugiej kopalni - "wloz
--     rudy do wozu" -> "Wloz co do czego?" (wegiel to nie "rudy"), z weglem
--     nie udzwignal bali (stop "mam tylko 1 bali"). Przy wozie odkladamy teraz
--     WSZYSTKO, co niesiesz, kazdy metal jego komenda (G.komendyOdkladania).
--   W WOZIE ZOSTALO: "wez bale z wozu" wypisuje po linii "Drewniany bal jest
--     zbyt ciezki..." na kazdy bal, ktory zostal (34, 31, 28, 25, 22) - w
--     trakcie pracy modul je chowa i mowi jednym wierszem, ile bali zostalo
--     i na ile podpor starczy.
--
-- CZEGO NIE ROBI (brak brzmien w logach): wynoszenia gruzu, gdy go za duzo,
-- odnawiania starych podpor (ob podpore), zawalow, ostrzenia narzedzia.
--
-- W grze:  gornik                 karta: kopalnia, stan, urobek, komendy
--          gornik start [n]       cykl (n = ile scian przebic, bez = do konca bali)
--          gornik stop            (F9 tez)
--          gornik raz [kierunek]  jedna runda tutaj: podpora, kucie, zbieranie (= /gs)
--          gornik kopalnie / gornik nowa [nazwa] / gornik wejscie [komenda]
--          gornik kierunek [kierunek]
--          wl gornik              diagnostyka
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/gornik.lua wymaga wl.txt (modules/wspolne/narzedzia.lua)")
assert(wl.baza, "modules/gornik.lua wymaga wl.baza (modules/wspolne/baza.lua)")
assert(wl.widok, "modules/gornik.lua wymaga wl.widok (modules/wiedza/widok.lua)")
assert(wl.lup, "modules/gornik.lua wymaga wl.lup (modules/wiedza/lup.lua) - listy i liczebniki")

local G = {}
wl.gornik = G

local txt, W = wl.txt, wl.widok

-- ===========================================================================
-- Stale
-- ===========================================================================

G.KIERUNKI = {
  ["polnoc"] = "n", ["poludnie"] = "s", ["wschod"] = "e", ["zachod"] = "w",
  ["polnocny-wschod"] = "ne", ["polnocny-zachod"] = "nw",
  ["poludniowy-wschod"] = "se", ["poludniowy-zachod"] = "sw",
  ["gora"] = "u", ["dol"] = "d",
}
G.PELNE = {}
for pelna, skrot in pairs(G.KIERUNKI) do G.PELNE[skrot] = pelna end
G.ODWROTNE = {
  ["polnoc"] = "poludnie", ["poludnie"] = "polnoc", ["wschod"] = "zachod", ["zachod"] = "wschod",
  ["polnocny-wschod"] = "poludniowy-zachod", ["poludniowy-zachod"] = "polnocny-wschod",
  ["polnocny-zachod"] = "poludniowy-wschod", ["poludniowy-wschod"] = "polnocny-zachod",
  ["gora"] = "dol", ["dol"] = "gora",
}

G.BALI_NA_PODPORE = 3     -- wiki: dwa stemple + stropnica; log: 3 bale na kazda z 10 podpor
G.CZEKAJ_S = 4            -- odpowiedz na zwykla komende (gra odpowiada w ulamku sekundy)
G.RUCH_S = 6              -- przybycie po ruchu
G.GLANCE_S = 1.5          -- Room.Info przyszlo, Room.Glance nie - decydujemy bez niego
G.PO_PRZYBYCIU_S = 0.4    -- po Glance: chwila na spis przedmiotow w lokacji (ruda po drodze)
G.ODSTEP_S = 0.3          -- miedzy odpowiedzia a nastepna komenda
G.PODPORA_S = 40          -- zbijanie podpory to czynnosc czasowa - najwyzej tyle
G.KUCIE_START_S = 5       -- na "Zaczynasz kuc" po "kuj na X"
G.KUCIE_CISZA_S = 20      -- tyle bez uderzenia = kucie stanelo -> kuj jeszcze raz
G.KUCIE_MAX_S = 600       -- jedna sciana dluzej = cos nie tak
G.WZNOWIEN = 3            -- tyle razy wznawiamy kucie jednej sciany
G.ZAJETY_S = 2.5          -- "W tej chwili wykonujesz inna czynnosc" -> ta sama komenda po
G.ZAJETY_PROB = 3
G.HP_STOP = 7             -- kondycja z gmcp.Char.Vitals.Hp (0..13): nizej stop
G.KOMENDA_PAMIEC_S = 8    -- komenda wyslana dawniej nie jest "komenda wejscia"

-- Skala w grze -> metal. Wiki (zalacznik gracza 07.10.2026, "Spis kopaln
-- i rudy na swiecie"); cyna i miedz potwierdzone logiem 2026-10-07#10-32-27.
-- Po RDZENIACH slow, bo gra odmienia: "matowa szara skale", "dwie matowe
-- szare skaly", "piec ciemnych czerwonych skal". Kolejnosc ma znaczenie
-- (bialosrebrzysta przed srebrzysta).
G.RUDY = {
  { metal = "mithryl", rdzenie = { "bialosrebrzyst" } },
  { metal = "platyna", rdzenie = { "polyskuj" } },
  { metal = "srebro",  rdzenie = { "srebrzyst" } },
  { metal = "cynk",    rdzenie = { "blekitnobial" } },
  { metal = "cyna",    rdzenie = { "matow", "szar", "skal" } },
  { metal = "olow",    rdzenie = { "ciezk", "szar", "skal" } },
  { metal = "zelazo",  rdzenie = { "brunatn", "ciemn", "skal" } },
  { metal = "miedz",   rdzenie = { "ciemn", "czerwon", "skal" } },
  -- "wloz rudy do wozu" wegla nie bierze (log 20:40: "Wloz co do czego?")
  { metal = "wegiel",  rdzenie = { "smolist" }, odkladaj = "wloz wegle do wozu" },
  { metal = "granit",  rdzenie = { "granit" } },
}
-- Skaly z rudami ("Wkladasz piec matowych szarych skal i cztery ciemne
-- czerwone skaly do ... wozu" po "wloz rudy do wozu" - log 07.10, 20:40).
G.ODKLADAJ = "wloz rudy do wozu"

-- Kopalnie, ktore znamy z logow. Reszte dopisuje gracz (gornik nowa) albo
-- modul sam (nauka). Zasiewane raz - nauczone pola nie sa nadpisywane.
-- Obszary z GMCP odczytane z Database_wlznaleziska.db (podniesienia rudy
-- 07.10.2026); puste = jeszcze nie wiemy - modul dopisze przy pierwszej wizycie.
G.ZNANE = {
  {
    klucz = "erebor-cyna-miedz",
    nazwa = "Stara kopalnia na stoku Samotnej Gory",
    rudy = "cyna, miedz",
    przed = "Strome, skaliste zbocze Samotnej Gory", przed_obszar = "Gory, Zbocza",
    wejscie = "Kopalnia w stokach Ereboru", wejscie_obszar = "",
    chodnik = "Przodek gorniczy pod Ereborem", chodnik_obszar = "Erebor, Podziemia",
    kierunek = "zachod",
    komenda_wejscia = "",            -- log nie ma echa - modul nauczy sie jej sam
    komenda_wyjscia = "gora",        -- wyjscia lokacji wejscia: "gora i zachod"
    zbieraj = "wez rudy",
    odkladaj = "wloz rudy do wozu",
    zrodlo = "log 2026-10-07#10-32-27 (10 scian)",
  },
  {
    klucz = "erebor-wegiel",
    nazwa = "Stara kopalnia wegla na polanie pod Gorami Mirkwoodu",
    rudy = "wegiel",
    przed = "Kamienista polana w cieniu Gor Mirkwoodu", przed_obszar = "",
    wejscie = "Stara kopalnia wegla", wejscie_obszar = "",
    chodnik = "Korytarz w podziemiach Ereboru", chodnik_obszar = "Erebor-Guldur",
    kierunek = "zachod",
    -- wyjscie NAZWANE: "Sa tutaj dwa widoczne wyjscia: poludniowy-wschod i kopalnia."
    komenda_wejscia = "kopalnia",
    komenda_wyjscia = "gora",
    -- "wez rudy" -> "Wez co?", "wez wegle" -> "Bierzesz dwa smoliste wegle." (fiz. 1533-1542)
    zbieraj = "wez wegle",
    odkladaj = "wloz wegle do wozu",
    zrodlo = "log 2026-10-07#11-49-53 (polana: fiz. 1419, kopalnia: fiz. 1440)",
  },
}

-- ===========================================================================
-- Baza
-- ===========================================================================

local POLA_KOPALNI = {
  klucz = "", nazwa = "", rudy = "",
  przed = "", przed_obszar = "", przed_id = "",
  wejscie = "", wejscie_obszar = "", wejscie_id = "",
  chodnik = "", chodnik_obszar = "", kierunek = "",
  komenda_wejscia = "", komenda_wyjscia = "",
  zbieraj = "", odkladaj = "", zrodlo = "",
}
local kopalnie = wl.baza.otworz{
  nazwa = "wlgornik", tabela = "kopalnie", pola = POLA_KOPALNI, klucz = { "klucz" },
}
local urobek = wl.baza.otworz{
  nazwa = "wlgornik", tabela = "urobek",
  pola = { kopalnia = "", metal = "", ile = 0 },
  klucz = { "kopalnia", "metal" },
}
G.baza = { kopalnie = kopalnie, urobek = urobek }

for _, z in ipairs(G.ZNANE) do
  if not kopalnie:jeden{ klucz = z.klucz } then
    local r = {}
    for k in pairs(POLA_KOPALNI) do r[k] = z[k] or "" end
    kopalnie:zapisz(r)
  end
end

local lista = nil
function G.kopalnie()
  if not lista then
    lista = {}
    for _, w in ipairs(kopalnie:wszystko()) do
      local k = {}
      for pole in pairs(POLA_KOPALNI) do k[pole] = tostring(w[pole] or "") end
      lista[#lista + 1] = k
    end
    table.sort(lista, function(a, b) return a.klucz < b.klucz end)
  end
  return lista
end

-- Zapisuje pola kopalni (i w pamieci, i w bazie).
function G.ustawKopalnie(k, zmiany)
  for pole, v in pairs(zmiany) do k[pole] = tostring(v or "") end
  local r = { klucz = k.klucz }
  for pole in pairs(zmiany) do r[pole] = k[pole] end
  kopalnie:zapisz(r)
  lista = nil
  if G.stan and G.stan.kopalnia and G.stan.kopalnia.klucz == k.klucz then G.stan.kopalnia = k end
  return k
end

-- ===========================================================================
-- Stan, wypisy, timery
-- ===========================================================================

local function nowyStan()
  return {
    aktywny = false, faza = "nic",
    kopalnia = nil, gdzie = nil, kier = nil, powrot = nil,
    raz = false, limit = nil, scian = 0,
    bale = nil, gwozdzie = nil, narzedzie = nil, niesione = {},
    czekam = nil, komenda = nil, prob = 0, kolejka = {},
    podpora = nil, kucie = nil, zbieranie = nil,
    rudaTu = false, zaCiezkich = 0, od = 0,
    sonda = nil,          -- id lokacji, w ktorej po ciemku probujemy kierunku kucia
    ruchKier = nil,       -- kierunek ostatniego ruchu (nil = komenda, nie kierunek)
    wWozie = nil,         -- ile bali zostalo w wozie (z linii "zbyt ciezki")
    ciemnoMowione = false,
    tutaj = { id = "", nazwa = "", obszar = "", wyjscia = {}, glance = false, idprev = "",
              ciemno = false, wejscieZ = nil },
  }
end
G.stan = nowyStan()
G.licznik = { przebiegow = 0, scian = 0, podpor = 0, uderzen = 0, wznowien = 0,
              umiejetnosci = 0, zaMalo = 0, skrzypi = 0, tepe = 0, ciemno = 0, poCiemku = 0,
              znalezione = {}, podniesione = {}, doWozu = {} }
G.zdarzenia = {}
G.komendy = {}            -- ostatnie wyslane do gry (sysDataSendRequest): { t, k }

function G.teraz() return os.time() end     -- podmieniane w testach
-- Zegar z ulamkami sekund (getEpoch Mudleta) - do kolejnosci linii i GMCP.
function G.zegar()
  local f = rawget(_G, "getEpoch")
  if type(f) == "function" then return tonumber(f()) or os.time() end
  return os.time()
end

local function prefiks() return "\n" .. W.k("ozdoba") .. "(gornik)<reset> " end
local function info(t) cecho(prefiks() .. t .. "\n") end
local function dobrze(t) cecho(prefiks() .. W.k("dobrze") .. t .. "<reset>\n") end
local function uwaga(t) cecho(prefiks() .. W.k("uwaga") .. t .. "<reset>\n") end
local function zle(t) cecho(prefiks() .. W.k("zle") .. t .. "<reset>\n") end

local function zdarzenie(t)
  local z = G.zdarzenia
  z[#z + 1] = os.date("%H:%M:%S") .. " " .. t
  while #z > 30 do table.remove(z, 1) end
end
G.zdarzenie = zdarzenie

local function wyslij(komenda)
  local f = rawget(_G, "send")
  if type(f) ~= "function" then return false end
  f(komenda, false)
  return true
end
G.wyslij = wyslij     -- podmieniane w testach

-- Jeden timer na nazwe ("czekaj", "krok", "kucie", "przybycie"); stary nigdy nie odpala.
local timery = {}
function G.skasuj(nazwa)
  local id = timery[nazwa]
  if not id then return end
  timery[nazwa] = nil
  local k = rawget(_G, "killTimer")
  if type(k) == "function" then pcall(k, tostring(id)) end
end
function G.zaplanuj(nazwa, sekundy, fn)
  G.skasuj(nazwa)
  local t = rawget(_G, "tempTimer")
  if type(t) ~= "function" then return nil end
  local id
  id = t(sekundy, function()
    if timery[nazwa] ~= id then return end
    timery[nazwa] = nil
    fn()
  end)
  timery[nazwa] = id
  wl.remember("timers", id)
  return id
end
local function skasujWszystkie()
  for nazwa in pairs(timery) do G.skasuj(nazwa) end
end
function G.timery()
  local out = {}
  for nazwa in pairs(timery) do out[#out + 1] = nazwa end
  table.sort(out)
  return out
end

-- Linie w oknie rozkazu najemnikowi to jego odpowiedzi (modules/najemnik.lua).
local function najemnika()
  local N = rawget(wl, "najemnik")
  return N ~= nil and type(N.teraz) == "function" and N.teraz() == true
end

local function nazwaN(s) return (txt.norm(s or ""):gsub("%.$", "")) end

-- "zachod" / "w" / "Zachod." -> "zachod" (albo nil)
function G.kierunekZ(slowo)
  local s = nazwaN(slowo)
  if G.KIERUNKI[s] then return s end
  if G.PELNE[s] then return G.PELNE[s] end
  return nil
end

function G.czyKierunek(komenda)
  return G.kierunekZ(komenda) ~= nil
end

-- "wez rudy;wez wegle" -> { "wez rudy", "wez wegle" }
function G.rozbijKomendy(tekst)
  local out = {}
  for _, c in ipairs(txt.split(tekst or "", ";")) do
    c = txt.trim(c)
    if c ~= "" then out[#out + 1] = c end
  end
  return out
end

local function opisTutaj()
  local T = G.stan.tutaj
  local n = T.nazwa ~= "" and T.nazwa or "?"
  return n .. (T.obszar ~= "" and (" / " .. T.obszar) or "")
end

-- ===========================================================================
-- Rudy
-- ===========================================================================

-- Rudy kopalni ("cyna, miedz") -> { cyna = true, miedz = true }.
function G.rudyKopalni(k)
  if k == nil then k = G.stan.kopalnia end
  local out = {}
  for _, m in ipairs(txt.split(type(k) == "table" and k.rudy or "", ",")) do
    m = nazwaN(m)
    if m ~= "" then out[m] = true end
  end
  return out
end

-- Fraza z gry ("dwie matowe szare skaly") -> metal albo nil.
-- Po ciemku gra gubi DRUGI przymiotnik: "ciemna skale", "trzy matowe skaly"
-- (log 2026-10-07#20-40-24). Wtedy rozstrzyga pierwszy - ale tylko wsrod rud
-- tej kopalni (rudy = { metal = true }; domyslnie biezacej) i tylko przy
-- nazwie z dwoch slow, bo opis lokacji tez bywa o "skalach".
function G.metal(fraza, rudy)
  local slowa = {}
  for s in nazwaN(fraza):gmatch("[%a%-]+") do slowa[#slowa + 1] = s end
  local function jest(rdzen)
    for _, s in ipairs(slowa) do
      if s:sub(1, #rdzen) == rdzen then return true end
    end
    return false
  end
  for _, r in ipairs(G.RUDY) do
    local wszystkie = true
    for _, rdzen in ipairs(r.rdzenie) do
      if not jest(rdzen) then wszystkie = false break end
    end
    if wszystkie then return r.metal end
  end
  if #slowa ~= 2 then return nil end
  rudy = rudy or G.rudyKopalni()
  local trafiony = nil
  for _, r in ipairs(G.RUDY) do
    local rd = r.rdzenie
    if rudy[r.metal] and #rd >= 3 and slowa[1]:sub(1, #rd[1]) == rd[1]
       and slowa[2]:sub(1, #rd[#rd]) == rd[#rd] then
      if trafiony then return nil end      -- dwie rudy pasuja - nie zgadujemy
      trafiony = r.metal
    end
  end
  return trafiony
end

-- "siedem ciemnych czerwonych skal i cztery matowe szare skaly" ->
-- { miedz = 7, cyna = 4 }, razem 11. "wiele X" liczymy jako 1 (gra nie mowi).
function G.policz(lista, rudy)
  local wynik, razem = {}, 0
  for _, poz in ipairs(wl.lup.rozdziel(lista or "")) do
    local ile, nazwa = wl.lup.ilosc(poz)
    local m = G.metal(nazwa, rudy)
    if m then
      ile = ile or 1
      wynik[m] = (wynik[m] or 0) + ile
      razem = razem + ile
    end
  end
  return wynik, razem
end

local function dodaj(do_, z)
  for m, n in pairs(z or {}) do do_[m] = (do_[m] or 0) + n end
end

function G.opisRud(t)
  local czesci = {}
  for m, n in pairs(t or {}) do czesci[#czesci + 1] = { m = m, n = n } end
  table.sort(czesci, function(a, b) if a.n == b.n then return a.m < b.m end return a.n > b.n end)
  local out = {}
  for _, c in ipairs(czesci) do out[#out + 1] = c.m .. " " .. c.n end
  return #out > 0 and table.concat(out, ", ") or "nic"
end

-- ===========================================================================
-- Gdzie jestem: kopalnia z bazy po lokacji z GMCP
-- ===========================================================================

-- -> kopalnia, "przed" | "wejscie" | "chodnik"  (albo nil)
-- Przed kopalnia rozpoznajemy po id, gdy je znamy - na stoku moze byc kilka
-- lokacji o tej samej nazwie. Po nazwie tylko, dopoki id nie znamy.
function G.ktoraKopalnia(T)
  T = T or G.stan.tutaj
  local id, n, o = tostring(T.id or ""), nazwaN(T.nazwa), nazwaN(T.obszar)
  for _, k in ipairs(G.kopalnie()) do
    if id ~= "" and k.wejscie_id ~= "" and id == k.wejscie_id then return k, "wejscie" end
    if id ~= "" and k.przed_id ~= "" and id == k.przed_id then return k, "przed" end
  end
  if n == "" then return nil end
  local function obszar(x) return x == "" or o == "" or nazwaN(x) == o end
  for _, k in ipairs(G.kopalnie()) do
    if k.wejscie ~= "" and n == nazwaN(k.wejscie) and obszar(k.wejscie_obszar)
       and (k.wejscie_id == "" or id == "") then
      return k, "wejscie"
    end
    -- "Korytarz w podziemiach Ereboru" brzmi jak korytarze w miescie - stad obszar.
    if k.chodnik ~= "" and n == nazwaN(k.chodnik) and obszar(k.chodnik_obszar) then return k, "chodnik" end
    if k.przed ~= "" and n == nazwaN(k.przed) and obszar(k.przed_obszar)
       and (k.przed_id == "" or id == "") then
      return k, "przed"
    end
  end
  return nil
end

-- Wejscie jest lokacja stala: nie zawala sie i nic sie w niej nie wykopie
-- (wiki) - podpory tam nie stawiamy (log: pierwsze kucie z wejscia bez podpory).
function G.statyczna(gdzie) return gdzie == "wejscie" end

local function maWyjscie(T, kier)
  for _, w in ipairs(T.wyjscia or {}) do
    if nazwaN(w) == kier then return true end
  end
  return false
end
G.maWyjscie = maWyjscie

-- Czy wyjsciom z GMCP mozna wierzyc? Nie, gdy gra pisze o mroku (G.ciemno)
-- albo gdy w spisie brakuje wyjscia, ktorym WLASNIE tu przyszlismy - w
-- ciemnym przodku GMCP nie mialo "wschod", choc z niego przyszlismy (log
-- 2026-10-07#20-40-24). Wtedy idziemy na pamiec: kierunek kucia i powrotu.
function G.wyjsciaPewne(T)
  T = T or G.stan.tutaj
  if T.ciemno then return false end
  if T.wejscieZ and not maWyjscie(T, T.wejscieZ) then return false end
  return true
end

-- ===========================================================================
-- Nauka: komenda wejscia/wyjscia, id lokacji, chodnik, kierunek
-- ===========================================================================

function G.wyslano(komenda)
  komenda = txt.trim(tostring(komenda or ""))
  if komenda == "" then return end
  local k = G.komendy
  k[#k + 1] = { t = G.teraz(), k = komenda }
  while #k > 10 do table.remove(k, 1) end
end

-- OSTATNIA komenda wyslana nie dawniej niz G.KOMENDA_PAMIEC_S temu (bez "i").
-- Zawsze ostatnia - nigdy starsza: gdyby wejsciem byl kierunek ("d"), siegniecie
-- glebiej zapamietaloby np. "wez bale z wozu". Czy to kierunek - ocenia wolajacy.
function G.ostatniaKomenda()
  local t = G.teraz()
  for i = #G.komendy, 1, -1 do
    local c = G.komendy[i]
    if t - c.t > G.KOMENDA_PAMIEC_S then return nil end
    if c.k ~= "i" then return c.k end
  end
  return nil
end

-- Wolane przy kazdym przybyciu (takze gdy gornik nie pracuje - tak uczy sie
-- z Twoich recznych wejsc). P = lokacja przed ruchem, T = po ruchu.
function G.uczSie(P, T)
  if not P or P.id == "" or P.id == T.id then return end
  local kp, gp = G.ktoraKopalnia(P)
  local kt, gt = G.ktoraKopalnia(T)
  -- 1. Nowa kopalnia (gornik nowa): znamy tylko "przed" - pierwsza lokacja,
  --    do ktorej wejdziesz z niej czyms innym niz kierunkiem, to wejscie.
  if kp and gp == "przed" and kp.wejscie == "" and not kt then
    local cmd = G.ostatniaKomenda()
    if cmd and not G.czyKierunek(cmd) then
      G.ustawKopalnie(kp, { wejscie = T.nazwa, wejscie_obszar = T.obszar, wejscie_id = T.id,
                            przed_id = kp.przed_id ~= "" and kp.przed_id or P.id,
                            komenda_wejscia = cmd })
      dobrze(kp.nazwa .. ": zapamietalem wejscie '" .. T.nazwa .. "' i komende '" .. cmd .. "'")
      zdarzenie("nauka: wejscie " .. T.nazwa .. " (" .. cmd .. ")")
    end
    return
  end
  if not kp or not kt or kp.klucz ~= kt.klucz then return end
  local k = kp
  -- 2. Przed -> wejscie: id obu lokacji i komenda wejscia.
  if gp == "przed" and gt == "wejscie" then
    local zm = {}
    if k.przed_id == "" then zm.przed_id = P.id end
    if k.wejscie_id == "" then zm.wejscie_id = T.id end
    if k.przed_obszar == "" and (P.obszar or "") ~= "" then zm.przed_obszar = P.obszar end
    if k.wejscie_obszar == "" and (T.obszar or "") ~= "" then zm.wejscie_obszar = T.obszar end
    if k.komenda_wejscia == "" then
      local cmd = G.ostatniaKomenda()
      if cmd then zm.komenda_wejscia = G.kierunekZ(cmd) or cmd end
    end
    if next(zm) then
      G.ustawKopalnie(k, zm)
      if zm.komenda_wejscia then
        dobrze(k.nazwa .. ": zapamietalem komende wejscia '" .. zm.komenda_wejscia .. "'")
      end
      zdarzenie("nauka: przed -> wejscie")
    end
    return
  end
  -- 3. Wejscie -> przed: komenda wyjscia (zwykle kierunek - wolno).
  if gp == "wejscie" and gt == "przed" and k.komenda_wyjscia == "" then
    local cmd = G.ostatniaKomenda()
    if cmd then
      G.ustawKopalnie(k, { komenda_wyjscia = G.kierunekZ(cmd) or cmd })
      dobrze(k.nazwa .. ": zapamietalem komende wyjscia '" .. k.komenda_wyjscia .. "'")
    end
    return
  end
end

-- Z wejscia w kierunku kucia - to chodnik (nazwa i obszar do bazy, gdy ich nie ma).
function G.uczSieChodnika(P, T)
  local kp, gp = G.ktoraKopalnia(P)
  if not kp or gp ~= "wejscie" or kp.kierunek == "" then return end
  if kp.chodnik ~= "" and kp.chodnik_obszar ~= "" then return end
  if nazwaN(T.nazwa) == "" or nazwaN(T.nazwa) == nazwaN(kp.wejscie) then return end
  if kp.chodnik ~= "" and nazwaN(T.nazwa) ~= nazwaN(kp.chodnik) then return end
  local cmd = G.ostatniaKomenda()
  if cmd and G.kierunekZ(cmd) == kp.kierunek then
    local nowy = kp.chodnik == ""
    G.ustawKopalnie(kp, { chodnik = T.nazwa, chodnik_obszar = T.obszar or "" })
    if nowy then dobrze(kp.nazwa .. ": zapamietalem chodnik '" .. T.nazwa .. "'") end
  end
end

-- ===========================================================================
-- Inwentarz: "Masz przy sobie ..." i "Trzymasz ..."
-- ===========================================================================

-- "cztery drewniane bale, 69 metalowych gwozdzi, stalowy dlugi oskard, ..."
-- -> { bale = 4, gwozdzie = 69, narzedzi = 1, rudy = {...} }
function G.zInwentarza(tekst)
  local w = { bale = 0, gwozdzie = 0, narzedzi = 0, rudy = {} }
  for _, poz in ipairs(wl.lup.rozdziel(tekst or "")) do
    local ile, nazwa = wl.lup.ilosc(poz)
    local n = nazwaN(nazwa)
    if n:find("bal", 1, true) and n:find("drewnian", 1, true) then
      w.bale = w.bale + (ile or 1)
    elseif n:find("gwozdz", 1, true) then
      w.gwozdzie = w.gwozdzie + (ile or 50)          -- "wiele gwozdzi" - gra nie mowi ile
    elseif n:find("oskard", 1, true) or n:find("kilof", 1, true) then
      w.narzedzi = w.narzedzi + (ile or 1)
    else
      local m = G.metal(nazwa)
      if m then w.rudy[m] = (w.rudy[m] or 0) + (ile or 1) end
    end
  end
  return w
end

function G.przySobie(tekst)
  if najemnika() then return false end
  local S = G.stan
  local w = G.zInwentarza(tekst)
  S.bale, S.gwozdzie, S.niesione = w.bale, w.gwozdzie, w.rudy
  if S.faza == "inwentarz" then
    G.zaplanuj("krok", G.ODSTEP_S, G.poInwentarzu)
  end
  return true
end

function G.trzymasz(tekst)
  if najemnika() then return false end
  local n = nazwaN(tekst)
  if n:find("oskard", 1, true) or n:find("kilof", 1, true) then
    G.stan.narzedzie = txt.clean((tekst:gsub("^oburacz%s+", "")))
  elseif G.stan.faza == "inwentarz" then
    G.stan.narzedzie = false            -- trzymasz cos innego
  end
  return true
end

-- ===========================================================================
-- Start, stop
-- ===========================================================================

function G.start(opcje)
  opcje = opcje or {}
  local S = G.stan
  if S.aktywny then
    uwaga("juz pracuje (" .. S.faza .. ") - gornik stop przerywa")
    return false
  end
  local L = rawget(wl, "lazik")
  if L and type(L.stan) == "table" and L.stan.aktywny then
    uwaga("lazik chodzi - najpierw lazik stop (F9)")
    return false
  end
  local k, gdzie = G.ktoraKopalnia()
  if not k then
    local znane = {}
    for _, x in ipairs(G.kopalnie()) do znane[#znane + 1] = x.nazwa end
    uwaga("nie wiem, w jakiej kopalni jestem (" .. opisTutaj() .. "). Stan przy wozie przed kopalnia "
          .. "albo w kopalni. Znam: " .. table.concat(znane, "; ")
          .. ". Nowa kopalnie dopiszesz: gornik nowa [nazwa] (stojac przed nia).")
    return false
  end
  if opcje.raz and gdzie == "przed" then
    uwaga("'gornik raz' kuje tam, gdzie stoisz - wejdz do kopalni, do sciany")
    return false
  end
  if not opcje.raz and gdzie == "przed" and k.komenda_wejscia == "" then
    uwaga("nie znam komendy wejscia do: " .. k.nazwa .. ". Wejdz raz recznie - zapamietam ja - "
          .. "albo wpisz: gornik wejscie [komenda]")
    return false
  end
  local kier = opcje.kierunek or (k.kierunek ~= "" and k.kierunek or nil)
  if not kier then
    uwaga("nie wiem, w ktora strone kuc w: " .. k.nazwa .. " - gornik kierunek [kierunek]")
    return false
  end
  local tutaj = S.tutaj
  G.stan = nowyStan()
  S = G.stan
  S.tutaj = tutaj
  S.aktywny, S.faza, S.kopalnia, S.gdzie = true, "inwentarz", k, gdzie
  S.kier, S.powrot = kier, G.ODWROTNE[kier]
  S.raz, S.limit, S.od = opcje.raz and true or false, opcje.limit, G.teraz()
  G.licznik.przebiegow = G.licznik.przebiegow + 1
  zdarzenie("start " .. k.klucz .. " (" .. gdzie .. ")" .. (S.raz and " raz" or ""))
  info((S.raz and "jedna runda" or "start") .. ": " .. k.nazwa .. " - kuje na " .. kier
       .. (S.limit and (", " .. S.limit .. " scian") or "")
       .. ". Najpierw sprawdzam, co masz przy sobie (i).")
  -- Inwentarz: ile bali i gwozdzi, czy trzymasz oskard. Odpowiedz konczy
  -- "Masz przy sobie ..." (ostatnia linia "i").
  wyslij("i")
  G.zaplanuj("czekaj", G.CZEKAJ_S, G.poInwentarzu)
  return true
end

function G.poInwentarzu()
  local S = G.stan
  if not S.aktywny or S.faza ~= "inwentarz" then return false end
  G.skasuj("czekaj"); G.skasuj("krok")
  if not S.narzedzie then
    return G.zatrzymaj("nie trzymasz oskarda ani kilofa - dobadz go (np. dobadz oskarda) i wpisz znowu")
  end
  S.bale = S.bale or 0
  zdarzenie("inwentarz: bale " .. S.bale .. ", gwozdzie " .. tostring(S.gwozdzie))
  return G.dalej()
end

-- Co dalej, wedlug tego, gdzie stoisz.
function G.dalej()
  local S = G.stan
  if not S.aktywny then return false end
  local k, gdzie = G.ktoraKopalnia()
  if not k or k.klucz ~= S.kopalnia.klucz then
    return G.zatrzymaj("nie jestem w tej kopalni ani przy niej (" .. opisTutaj() .. ")")
  end
  S.gdzie = gdzie
  if S.raz then
    if G.statyczna(gdzie) then return G.kuj() end
    return G.podpora()
  end
  if gdzie == "przed" then return G.przyWozie() end
  if S.bale >= G.BALI_NA_PODPORE then return G.doPrzodka() end
  return G.doWyjscia()
end

-- spokojnie = koniec zgodny z planem (limit scian, gornik raz)
function G.zatrzymaj(powod, spokojnie)
  local S = G.stan
  if not S.aktywny then return false end
  S.aktywny = false
  S.faza = "nic"
  skasujWszystkie()
  zdarzenie("stop: " .. tostring(powod))
  local podsumowanie = "przebite sciany: " .. S.scian .. "; niesiesz: " .. G.opisRud(S.niesione)
  if spokojnie then
    dobrze("koniec - " .. tostring(powod) .. ". " .. podsumowanie)
  else
    zle("STOP - " .. tostring(powod) .. ". " .. podsumowanie)
  end
  return true
end

function G.stop()
  if not G.stan.aktywny then
    info("nic teraz nie robie")
    return false
  end
  return G.zatrzymaj("przerwane (gornik stop)", true)
end

-- ===========================================================================
-- Wysylanie z czekaniem na odpowiedz
-- ===========================================================================

-- Wysyla komende i czeka na odpowiedz rodzaju 'czekam' (sprawdzaja ja
-- funkcje odpowiedzi). Brak odpowiedzi po 's' sekundach -> G.bezOdpowiedzi.
function G.wyslijCzekaj(komenda, czekam, s)
  local S = G.stan
  if not S.aktywny then return false end
  S.czekam, S.komenda = czekam, komenda
  wyslij(komenda)
  G.zaplanuj("czekaj", s or G.CZEKAJ_S, function() G.bezOdpowiedzi(czekam) end)
  return true
end

-- Odpowiedz przyszla: konczy czekanie i (po odstepie) robi 'dalej'.
local function odebrane(czekam, dalej)
  local S = G.stan
  if not S.aktywny or S.czekam ~= czekam then return false end
  G.skasuj("czekaj")
  S.czekam, S.prob = nil, 0
  if dalej then G.zaplanuj("krok", G.ODSTEP_S, dalej) end
  return true
end

local CISZA = {
  stempel = "gra nie odpowiedziala na 'ustaw bal'",
  zbijanie = "gra nie zaczela zbijac podpory ('wsun bal') - masz trzeci bal?",
  ["podpora-gotowa"] = "podpora nie skonczyla sie w " .. G.PODPORA_S .. " s",
  gwozdzie = "nie mam gwozdzi ani w rekach, ani w plecaku - kup gwozdzie",
  ["kucie-start"] = "gra nie zaczela kuc - zobacz linie wyzej (za duzo gruzu? narzedzie?)",
  bale = "nie dostalem bali z wozu - w wozie pusto albo nie stoi tu woz",
}

function G.bezOdpowiedzi(czekam)
  local S = G.stan
  if not S.aktywny or S.czekam ~= czekam then return false end
  S.czekam = nil
  -- Odpowiedzi, ktorych brak nie jest bledem: przy wozie (wloz ...) i przy
  -- zbieraniu gra mowi cos, czego nie znamy, albo nic - idziemy dalej.
  if czekam == "woz" then return G.nastepnaPrzyWozie() end
  if czekam == "zbieraj" then return G.nastepnaZbierz() end
  if czekam == "zejscie" then return G.nastepnaPrzyWozie() end
  return G.zatrzymaj(CISZA[czekam] or ("brak odpowiedzi gry (" .. tostring(czekam) .. ")"))
end

-- "W tej chwili wykonujesz inna czynnosc" - ta sama komenda za chwile.
-- W trakcie kucia i zbijania podpory ta linia dotyczy CUDZEJ komendy (nasza
-- czynnosc trwa) - wtedy nic: ponowne "kuj" mogloby przerwac wlasne kucie.
function G.zajety()
  local S = G.stan
  if not S.aktywny or not S.czekam or not S.komenda then return false end
  if S.czekam == "kucie" or S.czekam == "podpora-gotowa" then return false end
  G.skasuj("czekaj")
  S.prob = S.prob + 1
  if S.prob > G.ZAJETY_PROB then return G.zatrzymaj("gra zajeta inna czynnoscia (" .. S.komenda .. ")") end
  local komenda, czekam, prob = S.komenda, S.czekam, S.prob
  G.zaplanuj("krok", G.ZAJETY_S, function()
    if czekam == "ruch" then G.ruch(komenda) else G.wyslijCzekaj(komenda, czekam) end
    G.stan.prob = prob
  end)
  return true
end

-- ===========================================================================
-- Ruch
-- ===========================================================================

function G.ruch(kierunekLubKomenda)
  local S = G.stan
  if not S.aktywny then return false end
  local kier = G.kierunekZ(kierunekLubKomenda)
  local komenda = kier and G.KIERUNKI[kier] or kierunekLubKomenda
  S.czekam, S.komenda = "ruch", komenda
  S.ruchZ = S.tutaj.id
  S.ruchKier = kier
  S.rudaTu = false
  zdarzenie("ruch " .. komenda .. " (" .. S.faza .. ")")
  wyslij(komenda)
  G.zaplanuj("czekaj", G.RUCH_S, function()
    if G.stan.aktywny and G.stan.czekam == "ruch" then
      G.zatrzymaj("nie przeszedlem ('" .. komenda .. "') - zobacz linie wyzej")
    end
  end)
  return true
end

-- Wolane po kazdym przybyciu (po Glance i chwili na spis przedmiotow).
function G.poPrzybyciu()
  local S = G.stan
  if not S.aktywny or S.czekam ~= "ruch" then return false end
  G.skasuj("czekaj")
  S.czekam, S.sonda = nil, nil
  if S.ruchKier and S.tutaj.id ~= S.ruchZ then S.tutaj.wejscieZ = G.ODWROTNE[S.ruchKier] end
  local k, gdzie = G.ktoraKopalnia()
  if not k or k.klucz ~= S.kopalnia.klucz then
    return G.zatrzymaj("jestem poza kopalnia (" .. opisTutaj() .. ")")
  end
  S.gdzie = gdzie
  local f = S.faza
  if f == "wejscie" then
    if gdzie ~= "wejscie" then return G.zatrzymaj("po komendzie wejscia jestem w: " .. opisTutaj()) end
    return G.doPrzodka()
  elseif f == "do-przodka" then
    return G.doPrzodka()
  elseif f == "do-wyjscia" then
    return G.doWyjscia()
  elseif f == "wyjscie" then
    if gdzie ~= "przed" then return G.zatrzymaj("po komendzie wyjscia jestem w: " .. opisTutaj()) end
    return G.przyWozie()
  end
  return G.zatrzymaj("przeniesiono mnie (" .. opisTutaj() .. ") w trakcie: " .. f)
end

function G.doPrzodka()
  local S = G.stan
  S.faza = "do-przodka"
  if maWyjscie(S.tutaj, S.kier) then return G.ruch(S.kier) end
  -- Sciana. W lokacji stalej (wejscie) podpory nie trzeba.
  if G.statyczna(S.gdzie) then return G.kuj() end
  -- Po ciemku wyjsc nie widac: probujemy isc. Odmowa gry = sciana (G.brakWyjscia).
  if not G.wyjsciaPewne(S.tutaj) and S.sonda ~= S.tutaj.id then
    G.poCiemku()
    zdarzenie("po ciemku: probuje " .. S.kier)
    G.ruch(S.kier)
    S.sonda = S.tutaj.id
    return true
  end
  return G.podpora()
end

function G.doWyjscia()
  local S = G.stan
  S.faza = "do-wyjscia"
  if S.rudaTu then
    S.rudaTu = false
    return G.zbierz("po-drodze")
  end
  if S.gdzie == "wejscie" then
    S.faza = "wyjscie"
    local wyj = S.kopalnia.komenda_wyjscia
    if wyj == "" then return G.zatrzymaj("nie znam komendy wyjscia - gornik wejscie... albo wyjdz raz recznie") end
    return G.ruch(wyj)
  end
  if not maWyjscie(S.tutaj, S.powrot) then
    if G.wyjsciaPewne(S.tutaj) then
      return G.zatrzymaj("nie widze drogi powrotnej (" .. tostring(S.powrot) .. ") w: " .. opisTutaj())
    end
    -- Po ciemku: przyszlismy z tej strony, wiec tamtedy wracamy.
    G.poCiemku()
    zdarzenie("po ciemku: wracam na " .. S.powrot)
  end
  return G.ruch(S.powrot)
end

-- Raz na przebieg: dlaczego idziemy na pamiec.
function G.poCiemku()
  local S = G.stan
  G.licznik.poCiemku = G.licznik.poCiemku + 1
  if S.ciemnoMowione then return end
  S.ciemnoMowione = true
  uwaga("ciemno - gra nie pokazuje wyjsc. Ide na pamiec: do sciany na " .. tostring(S.kier)
        .. ", z powrotem na " .. tostring(S.powrot) .. ". Zrodlo swiatla (pochodnia) by pomoglo.")
end

-- "Panujacy mrok nie pozwala ci dokladnie okreslic gdzie sie znajdujesz." /
-- "Zdaje ci sie ze ... wyjscia" - lokacja ciemna. Gdy linia przyszla tuz PRZED
-- Room.Info nowej lokacji, nalezy do niej (G.lokacjaInfo przenosi znacznik).
G.ciemnoKiedy = nil
G.CIEMNO_OKNO_S = 0.3
function G.ciemno()
  G.stan.tutaj.ciemno = true
  G.ciemnoKiedy = G.zegar()
  G.licznik.ciemno = G.licznik.ciemno + 1
  return true
end

-- "Nie widzisz zadnego wyjscia prowadzacego na X." - po ciemku w strone
-- kucia to sciana; poza tym ruch odbity (log 11-49-53: "e" zamiast "gora").
function G.brakWyjscia(kier)
  local S = G.stan
  if not S.aktywny or S.czekam ~= "ruch" then return false end
  local pelny = G.kierunekZ(kier) or nazwaN(kier)
  if S.sonda and S.sonda == S.tutaj.id and pelny == S.kier then
    G.skasuj("czekaj")
    S.czekam, S.sonda = nil, nil
    zdarzenie("po ciemku: na " .. pelny .. " sciana")
    G.zaplanuj("krok", G.ODSTEP_S, G.podpora)
    return true
  end
  return G.zatrzymaj("gra: nie ma wyjscia na " .. txt.clean(kier or "?") .. " (" .. opisTutaj() .. ")")
end

-- ===========================================================================
-- Przy wozie
-- ===========================================================================

-- Komenda odkladania metalu do wozu: wlasna (wegiel) albo G.ODKLADAJ.
function G.komendaOdkladania(metal)
  for _, r in ipairs(G.RUDY) do
    if r.metal == metal and r.odkladaj then return r.odkladaj end
  end
  return G.ODKLADAJ
end

-- Komendy kopalni + to, czego wymaga to, co niesiesz (13 wegli przy kopalni
-- cyny - log 20:40). Bez powtorzen, kolejnosc: najpierw kopalni.
function G.komendyOdkladania(k, niesione)
  local out, juz = {}, {}
  local function dodajK(c)
    if not juz[nazwaN(c)] then juz[nazwaN(c)] = true; out[#out + 1] = c end
  end
  for _, c in ipairs(G.rozbijKomendy(type(k) == "table" and k.odkladaj or "")) do dodajK(c) end
  local metale = {}
  for m, n in pairs(niesione or {}) do
    if (tonumber(n) or 0) > 0 then metale[#metale + 1] = m end
  end
  table.sort(metale)
  for _, m in ipairs(metale) do dodajK(G.komendaOdkladania(m)) end
  return out
end

function G.przyWozie()
  local S = G.stan
  S.faza = "woz"
  S.kolejka = {}
  local kuc = rawget(wl, "kuc")
  if kuc and type(kuc.stan) == "table" and kuc.stan.naWozie then
    table.insert(S.kolejka, { komenda = "zejdz z wozu", czekam = "zejscie" })
  end
  for _, c in ipairs(G.komendyOdkladania(S.kopalnia, S.niesione)) do
    table.insert(S.kolejka, { komenda = c, czekam = "woz" })
  end
  table.insert(S.kolejka, { komenda = "limit" })
  table.insert(S.kolejka, { komenda = "wez bale z wozu", czekam = "bale" })
  return G.nastepnaPrzyWozie()
end

function G.nastepnaPrzyWozie()
  local S = G.stan
  if not S.aktywny or S.faza ~= "woz" then return false end
  local nast = table.remove(S.kolejka, 1)
  if not nast then return G.wejdz() end
  if nast.komenda == "limit" then
    if S.limit and S.scian >= S.limit then
      return G.zatrzymaj("przebilem " .. S.scian .. " scian, jak chciales", true)
    end
    return G.nastepnaPrzyWozie()
  end
  S.zaCiezkich = 0
  return G.wyslijCzekaj(nast.komenda, nast.czekam)
end

function G.wejdz()
  local S = G.stan
  if S.bale < G.BALI_NA_PODPORE then
    return G.zatrzymaj("mam tylko " .. S.bale .. " bali, a podpora potrzebuje " .. G.BALI_NA_PODPORE
                       .. (S.zaCiezkich > 0 and " - reszta za ciezka (odloz cos do plecaka albo wozu)"
                                             or " - w wozie ich zabraklo"))
  end
  S.faza = "wejscie"
  return G.ruch(S.kopalnia.komenda_wejscia)
end

-- "Wkladasz X do Y." - przy wozie: ruda do wozu (takze reczne /wrdw - liczymy urobek).
function G.wlozono(co, doCzego)
  if najemnika() then return false end
  if not nazwaN(doCzego):find("woz", 1, true) then return false end
  local rudy, razem = G.policz(co)
  if razem > 0 then
    dodaj(G.licznik.doWozu, rudy)
    local S = G.stan
    if S.niesione then
      for m in pairs(rudy) do S.niesione[m] = nil end
      S.niesione["?"] = nil             -- po ciemku nierozpoznane - wyszly z reszta
    end
    local k = S.kopalnia or (G.ktoraKopalnia())
    for m, n in pairs(rudy) do
      -- wegiel przyniesiony do kopalni cyny liczymy kopalni wegla
      local kk = k
      if type(k) == "table" and next(G.rudyKopalni(k)) and not G.rudyKopalni(k)[m] then
        for _, x in ipairs(G.kopalnie()) do
          if G.rudyKopalni(x)[m] then kk = x break end
        end
      end
      local klucz = kk and kk.klucz or "?"
      local w = urobek:jeden{ kopalnia = klucz, metal = m }
      urobek:zapisz{ kopalnia = klucz, metal = m, ile = (w and tonumber(w.ile) or 0) + n }
    end
    zdarzenie("do wozu: " .. G.opisRud(rudy))
  end
  return odebrane("woz", G.nastepnaPrzyWozie)
end

-- "Wloz co do czego?" - tego tu nie mamy (np. wegla w kopalni cyny).
function G.nieMaCoWlozyc()
  return odebrane("woz", G.nastepnaPrzyWozie)
end

function G.zszedlZWozu()
  return odebrane("zejscie", G.nastepnaPrzyWozie)
end

-- "\tDrewniany bal jest zbyt ciezki abys mogl go uniesc." - po jednej linii na
-- KAZDY bal, ktory zostal w wozie (34, 31, 28... - log 20:40). W trakcie pracy
-- chowamy je; ile zostalo, mowi jeden wiersz po "Bierzesz".
function G.zbytCiezki()
  local S = G.stan
  S.zaCiezkich = (S.zaCiezkich or 0) + 1
  if S.aktywny and S.czekam == "bale" then
    local f = rawget(_G, "deleteLine")
    if type(f) == "function" then f() end
  end
  return true
end

function G.ileWWozie(zostalo)
  local S = G.stan
  S.wWozie = zostalo
  local podpor = math.floor(zostalo / G.BALI_NA_PODPORE)
  if zostalo < G.BALI_NA_PODPORE then
    uwaga("w wozie zostalo " .. zostalo .. " bali - to ostatnia podpora, potem dowiez bale")
  else
    info("w wozie zostalo " .. zostalo .. " bali (starczy na " .. podpor .. " podpor)")
  end
end

-- ===========================================================================
-- "Bierzesz ..." - bale z wozu, gwozdzie z plecaka, ruda z ziemi
-- ===========================================================================

function G.bierzesz(linia)
  if najemnika() then return false end
  local r = wl.lup.linia(linia or "")
  if not r then return false end
  local S = G.stan
  local tekst = table.concat(r.rzeczy or {}, ", ")
  if r.rodzaj == "pojemnik" and nazwaN(r.pojemnik):find("woz", 1, true) then
    local bale = 0
    for _, poz in ipairs(r.rzeczy or {}) do
      local ile, nazwa = wl.lup.ilosc(poz)
      if nazwaN(nazwa):find("bal", 1, true) then bale = bale + (ile or 1) end
    end
    if bale > 0 then
      S.bale = (S.bale or 0) + bale
      zdarzenie("bale z wozu: " .. bale .. (S.zaCiezkich > 0 and (" (" .. S.zaCiezkich .. " za ciezkich)") or ""))
      if S.aktywny and S.czekam == "bale" then G.ileWWozie(S.zaCiezkich or 0) end
      return odebrane("bale", G.nastepnaPrzyWozie)
    end
    return false
  end
  if r.rodzaj == "pojemnik" and nazwaN(r.pojemnik):find("plecak", 1, true)
     and nazwaN(tekst):find("gwozdz", 1, true) then
    return odebrane("gwozdzie", function() G.wyslijCzekaj("wsun bal", "zbijanie") end)
  end
  if r.rodzaj == "ziemia" then
    local rudy, razem = G.policz(tekst)
    if razem == 0 and S.aktywny and S.czekam == "zbieraj" then
      -- odpowiedz na nasze "wez rudy", ale nazw nie poznajemy - liczymy jako "?"
      for _, poz in ipairs(r.rzeczy or {}) do
        local ile = wl.lup.ilosc(poz)
        rudy["?"] = (rudy["?"] or 0) + (ile or 1)
        razem = razem + (ile or 1)
      end
    end
    if razem > 0 then
      dodaj(G.licznik.podniesione, rudy)
      S.niesione = S.niesione or {}
      dodaj(S.niesione, rudy)
      zdarzenie("podniesione: " .. G.opisRud(rudy))
      return odebrane("zbieraj", G.nastepnaZbierz)
    end
  end
  return false
end

-- "Wez co?" - nic do podniesienia.
function G.wezCo()
  return odebrane("zbieraj", G.nastepnaZbierz)
end

-- ===========================================================================
-- Podpora
-- ===========================================================================

function G.podpora()
  local S = G.stan
  S.faza = "podpora"
  S.podpora = { stempli = 0, gwozdzie = false }
  zdarzenie("podpora")
  return G.wyslijCzekaj("ustaw bal", "stempel")
end

-- "Z trudem unosisz drewniany bal i opierasz go przy jednej ze scian."
function G.stempel()
  if najemnika() then return false end
  local S = G.stan
  if S.bale and S.bale > 0 then S.bale = S.bale - 1 end
  if not S.aktywny or S.czekam ~= "stempel" then return false end
  S.podpora.stempli = S.podpora.stempli + 1
  if S.podpora.stempli < 2 then
    return odebrane("stempel", function() G.wyslijCzekaj("ustaw bal", "stempel") end)
  end
  return odebrane("stempel", function() G.wyslijCzekaj("wsun bal", "zbijanie") end)
end

-- "Ustaw co?" - bala w rekach nie ma.
function G.ustawCo()
  local S = G.stan
  if not S.aktywny or S.czekam ~= "stempel" then return false end
  S.bale = 0
  if S.raz then
    odebrane("stempel")
    return G.zatrzymaj("nie masz bali na podpore - wez je z wozu (wez bale z wozu)")
  end
  zdarzenie("brak bali - po nowe")
  return odebrane("stempel", G.doWyjscia)
end

-- "Nie ustawisz wiekszej ilosci bali." - oba stemple juz stoja, brakuje
-- stropnicy (opis lokacji: "Tunel jest podparty dwoma balami."; log 20:40 -
-- stop "gra nie odpowiedziala na 'ustaw bal'", potem recznie wsun bal).
function G.stempleStoja()
  local S = G.stan
  if not S.aktywny or S.czekam ~= "stempel" then return false end
  zdarzenie("stemple juz stoja - wsuwam bal")
  return odebrane("stempel", function() G.wyslijCzekaj("wsun bal", "zbijanie") end)
end

-- "Tunel jest juz wystarczajaco dobrze zabezpieczony." - podpora juz stoi.
function G.juzZabezpieczony()
  local S = G.stan
  if not S.aktywny or (S.czekam ~= "stempel" and S.czekam ~= "zbijanie") then return false end
  zdarzenie("podpora juz stoi")
  return odebrane(S.czekam, G.kuj)
end

-- "Aby zbic stemple, potrzebujesz jeszcze gwozdzi." / "Masz zbyt malo gwozdzi ..."
-- Gwozdzie bierzemy z plecaka (tak bylo 07.10) - raz; drugi raz = koniec gwozdzi.
function G.trzebaGwozdzi()
  local S = G.stan
  if not S.aktywny or S.czekam ~= "zbijanie" then return false end
  if S.podpora.gwozdzie then
    odebrane("zbijanie")
    return G.zatrzymaj("skonczyly sie gwozdzie (w rekach i w plecaku) - kup gwozdzie")
  end
  S.podpora.gwozdzie = true
  return odebrane("zbijanie", function() G.wyslijCzekaj("wez gwozdzie z plecaka", "gwozdzie") end)
end

-- "Zaczynasz prace nad zbijaniem calej podpory." - czynnosc czasowa.
function G.zbijanieStart()
  local S = G.stan
  if not S.aktywny or S.czekam ~= "zbijanie" then return false end
  S.czekam = "podpora-gotowa"
  G.zaplanuj("czekaj", G.PODPORA_S, function() G.bezOdpowiedzi("podpora-gotowa") end)
  return true
end

-- "Zbijasz pierwszy/drugi bal, mocujac go do gornej belki."
function G.zbijanieKrok()
  local S = G.stan
  if not S.aktywny or S.czekam ~= "podpora-gotowa" then return false end
  G.zaplanuj("czekaj", G.PODPORA_S, function() G.bezOdpowiedzi("podpora-gotowa") end)
  return true
end

-- "Oglednie przygladasz sie calosci, ... i konczysz prace nad podpora."
function G.podporaGotowa()
  if najemnika() then return false end
  local S = G.stan
  if S.bale and S.bale > 0 then S.bale = S.bale - 1 end
  G.licznik.podpor = G.licznik.podpor + 1
  if not S.aktywny or S.czekam ~= "podpora-gotowa" then return false end
  zdarzenie("podpora gotowa")
  return odebrane("podpora-gotowa", G.kuj)
end

-- ===========================================================================
-- Kucie
-- ===========================================================================

function G.kuj()
  local S = G.stan
  if not S.aktywny then return false end
  S.faza = "kucie"
  S.kucie = { wznowien = 0, uderzen = 0, od = G.teraz() }
  G.zaplanuj("kucie", G.KUCIE_MAX_S, function()
    if G.stan.aktywny and G.stan.faza == "kucie" then
      G.zatrzymaj("sciana nie peka od " .. G.KUCIE_MAX_S .. " s")
    end
  end)
  return G.kujWyslij()
end

function G.kujWyslij()
  local S = G.stan
  if not S.aktywny or S.faza ~= "kucie" then return false end
  return G.wyslijCzekaj("kuj na " .. S.kier, "kucie-start", G.KUCIE_START_S)
end

-- "Zaczynasz kuc na zachod." - takze reczne: uczy kierunku kopalni.
function G.kucieStart(kier)
  local S = G.stan
  local pelny = G.kierunekZ(kier)
  if pelny then
    local k = (G.ktoraKopalnia())
    if k and k.kierunek == "" then
      G.ustawKopalnie(k, { kierunek = pelny })
      dobrze(k.nazwa .. ": zapamietalem kierunek kucia '" .. pelny .. "'")
    end
  end
  if not S.aktywny or S.czekam ~= "kucie-start" then return false end
  G.skasuj("czekaj")
  S.czekam = "kucie"
  G.zaplanuj("czekaj", G.KUCIE_CISZA_S, G.kucieCisza)
  return true
end

-- "Tam juz przeciez jest wykopane przejscie!" - odpowiedz na "kuj", gdy w tym
-- kierunku przejscie jest (po ciemku nie widac wyjsc). Idziemy nim dalej.
function G.juzWykopane()
  local S = G.stan
  if not S.aktywny or S.czekam ~= "kucie-start" then return false end
  G.skasuj("czekaj"); G.skasuj("kucie")
  S.czekam = nil
  if S.raz then
    return G.zatrzymaj("na " .. S.kier .. " jest juz przejscie - stan przy scianie (gornik raz)")
  end
  zdarzenie("przejscie na " .. S.kier .. " juz jest - ide dalej")
  S.faza = "do-przodka"
  G.zaplanuj("krok", G.ODSTEP_S, function() G.ruch(S.kier) end)
  return true
end

-- Kazde uderzenie, ruda i skrzypienie odswieza czekanie (kucie trwa).
function G.postepKucia()
  local S = G.stan
  if not S.aktywny or S.czekam ~= "kucie" then return false end
  G.zaplanuj("czekaj", G.KUCIE_CISZA_S, G.kucieCisza)
  return true
end

function G.uderzenie()
  G.licznik.uderzen = G.licznik.uderzen + 1
  local S = G.stan
  if S.kucie then S.kucie.uderzen = S.kucie.uderzen + 1 end
  return G.postepKucia()
end

-- "Skala peka, rozsypujac sie. W powstalej stercie gruzu zauwazasz X."
function G.rudaZnaleziona(opis)
  local m = G.metal(opis)
  if m then G.licznik.znalezione[m] = (G.licznik.znalezione[m] or 0) + 1 end
  G.stan.rudaTu = true
  return G.postepKucia()
end

function G.wznow(powod)
  local S = G.stan
  if not S.aktywny or S.faza ~= "kucie" then return false end
  G.skasuj("czekaj")
  S.czekam = nil
  S.kucie.wznowien = S.kucie.wznowien + 1
  G.licznik.wznowien = G.licznik.wznowien + 1
  if S.kucie.wznowien > G.WZNOWIEN then
    return G.zatrzymaj("kucie staje (" .. powod .. ") " .. G.WZNOWIEN .. " razy pod rzad")
  end
  zdarzenie("kuje dalej (" .. powod .. ")")
  G.zaplanuj("krok", 1, G.kujWyslij)
  return true
end

function G.kucieCisza() return G.wznow("cisza " .. G.KUCIE_CISZA_S .. " s") end

-- "Przestajesz kuc sciane." - cos przerwalo kucie.
function G.przestajesz()
  local S = G.stan
  if not S.aktywny or S.faza ~= "kucie" then return false end
  return G.wznow("przerwane")
end

-- "Sciana peka. Korytarz przedluza sie na zachod."
function G.scianaPeka(kier)
  G.licznik.scian = G.licznik.scian + 1
  local S = G.stan
  if not S.aktywny or S.faza ~= "kucie" then return false end
  G.skasuj("czekaj"); G.skasuj("kucie")
  S.czekam = nil
  S.scian = S.scian + 1
  zdarzenie("sciana peka (" .. S.scian .. "), uderzen " .. (S.kucie and S.kucie.uderzen or 0))
  G.zaplanuj("krok", G.ODSTEP_S, function() G.zbierz("sciana") end)
  return true
end

-- ===========================================================================
-- Zbieranie
-- ===========================================================================

function G.zbierz(skad)
  local S = G.stan
  if not S.aktywny then return false end
  S.faza = "zbieranie"
  S.zbieranie = skad
  S.kolejka = {}
  for _, c in ipairs(G.rozbijKomendy(S.kopalnia.zbieraj)) do S.kolejka[#S.kolejka + 1] = c end
  S.rudaTu = false
  return G.nastepnaZbierz()
end

function G.nastepnaZbierz()
  local S = G.stan
  if not S.aktywny or S.faza ~= "zbieranie" then return false end
  local nast = table.remove(S.kolejka, 1)
  if nast then return G.wyslijCzekaj(nast, "zbieraj") end
  if S.zbieranie == "sciana" and S.raz then
    return G.zatrzymaj("runda skonczona (gornik raz)", true)
  end
  return G.doWyjscia()
end

-- Spis przedmiotow lokacji: ruda zostawiona po drodze ("Ciemna czerwona
-- skala, osiem piaskowych czarnych kamieni i dwie matowe szare skaly.").
local NIE_SPIS = { "skala peka", "sciana peka", "bierzesz", "wkladasz", "kujesz", "w powstalej",
                   "zauwazasz", "zaczynasz", "przestajesz" }
function G.przedmiotyWLokacji(linia)
  local n = nazwaN((linia or ""):gsub("^[>%s]+", ""))
  for _, p in ipairs(NIE_SPIS) do
    if n:sub(1, #p) == p then return false end
  end
  local _, razem = G.policz(n)
  if razem > 0 then
    G.stan.rudaTu = true
    return true
  end
  return false
end

-- ===========================================================================
-- Bezpieczenstwo
-- ===========================================================================

function G.walka(linia)
  local S = G.stan
  if not S.aktywny then return false end
  return G.zatrzymaj("walka: " .. txt.clean(linia or ""))
end

function G.witalne(v)
  if type(v) ~= "table" then return false end
  local ja = v.self
  if ja ~= nil and not (ja == 1 or ja == true or ja == "1") then return false end
  local hp = tonumber(v.Hp)
  G.stan.hp = hp
  if hp and hp <= G.HP_STOP and G.stan.aktywny then
    return G.zatrzymaj("malo zdrowia (" .. hp .. "/13) - zawal? walka?")
  end
  return false
end

-- ===========================================================================
-- GMCP: gdzie jestem (Room.Info: id, obszar; Room.Glance: nazwa, wyjscia)
-- ===========================================================================

G.poprzednia = nil

function G.lokacjaInfo(info)
  if type(info) ~= "table" then return end
  local id = tostring(info.id or "")
  if id == "" then return end
  local T = G.stan.tutaj
  if id == T.id then
    if info.obszar ~= nil then T.obszar = tostring(info.obszar) end
    return
  end
  G.poprzednia = { id = T.id, nazwa = T.nazwa, obszar = T.obszar }
  -- Linia mroku tuz przed Room.Info opisuje juz NOWA lokacje.
  local ciemno = G.ciemnoKiedy ~= nil and (G.zegar() - G.ciemnoKiedy) <= G.CIEMNO_OKNO_S
  G.ciemnoKiedy = nil
  G.stan.tutaj = { id = id, nazwa = "", obszar = tostring(info.obszar or ""), wyjscia = {},
                   glance = false, idprev = tostring(info.idprev or ""), ciemno = ciemno }
  G.zaplanuj("przybycie", G.GLANCE_S, G.przybyl)
end

function G.lokacjaGlance(glance)
  if type(glance) ~= "table" then return end
  local id = tostring(glance.id or "")
  local T = G.stan.tutaj
  if id ~= "" and id ~= T.id then
    G.lokacjaInfo({ id = id })
    T = G.stan.tutaj
  end
  if glance.nazwa ~= nil then T.nazwa = txt.clean(tostring(glance.nazwa)) end
  if type(glance.wyjscia) == "table" then
    T.wyjscia = {}
    for _, w in ipairs(glance.wyjscia) do T.wyjscia[#T.wyjscia + 1] = nazwaN(w) end
  end
  if not T.glance then
    T.glance = true
    G.zaplanuj("przybycie", G.PO_PRZYBYCIU_S, G.przybyl)
  end
end

-- Przybycie: nauka (zawsze) i decyzja maszyny (gdy pracuje).
function G.przybyl()
  local P, T = G.poprzednia, G.stan.tutaj
  if P then
    pcall(G.uczSie, P, T)
    pcall(G.uczSieChodnika, P, T)
  end
  return G.poPrzybyciu()
end

-- Odczyt biezacej lokacji wprost z gmcp (po reload).
function G.odczytajGmcp()
  local g = rawget(_G, "gmcp")
  local room = type(g) == "table" and g.Room or nil
  if type(room) ~= "table" or type(room.Info) ~= "table" then return false end
  local T = G.stan.tutaj
  T.id = tostring(room.Info.id or "")
  T.obszar = tostring(room.Info.obszar or "")
  if type(room.Glance) == "table" and tostring(room.Glance.id or "") == T.id then
    T.nazwa = txt.clean(tostring(room.Glance.nazwa or ""))
    T.wyjscia = {}
    for _, w in ipairs(type(room.Glance.wyjscia) == "table" and room.Glance.wyjscia or {}) do
      T.wyjscia[#T.wyjscia + 1] = nazwaN(w)
    end
    T.glance = true
  end
  return true
end

-- ===========================================================================
-- Triggery
-- ===========================================================================
-- Nie-obserwatorzy: odpowiedzi, po ktorych maszyna wysyla nastepna komende.
-- Zaden AKTYWNY element starego zestawu tych linii nie lapie (sprawdzone
-- 07.10.2026 pythonowym re na modules/legacy/conflicts.lua). Stary "Gornik"
-- lapal wszystko swoim "^.*$", ale tylko w trakcie /gs - usypiamy go nizej.
-- Obserwatorzy: linie, ktore tylko licza i dopowiadaja stan; "Masz przy
-- sobie" i "Trzymasz" przerysowuje paczka (Ekwipunek/ekwipunek), a "wykonujesz
-- inna czynnosc" kasuje z ekranu Twoj stary trigger - tam tylko czytamy.

local function trigger(spec)
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end
local function linia() return rawget(_G, "line") or "" end

trigger{
  path = "/nowe/gornik/bierzesz", name = "gornik-bierzesz", active = true,
  patterns = { { "regex", "^[> ]*Bierzesz (.+)\\.$" } },
  sample = "Bierzesz siedem ciemnych czerwonych skal i cztery matowe szare skaly.",
  code = function() G.bierzesz(linia()) end,
}
trigger{
  path = "/nowe/gornik/wkladasz", name = "gornik-wkladasz", active = true,
  patterns = { { "regex", "^[> ]*Wkladasz (.+) do (.+)\\.$" } },
  sample = "Wkladasz cztery matowe szare skaly i siedem ciemnych czerwonych skal do prostego drewnianego wozu zaprzegnietego w wlochatego krepego kuca.",
  code = function() G.wlozono(matches[2], matches[3]) end,
}
trigger{
  path = "/nowe/gornik/wloz-co", name = "gornik-wloz-co", active = true,
  patterns = { { "regex", "^[> ]*Wloz co do czego\\?$" } },
  sample = "Wloz co do czego?",
  code = function() G.nieMaCoWlozyc() end,
}
trigger{
  path = "/nowe/gornik/wez-co", name = "gornik-wez-co", active = true,
  patterns = { { "regex", "^[> ]*Wez co\\?$" } },
  sample = "Wez co?",
  code = function() G.wezCo() end,
}
trigger{
  path = "/nowe/gornik/schodzisz", name = "gornik-schodzisz", active = true,
  patterns = { { "regex", "^[> ]*Schodzisz z (.+wozu)\\.$" } },
  sample = "Schodzisz z prostego drewnianego wozu.",
  code = function() G.zszedlZWozu() end,
}
trigger{
  path = "/nowe/gornik/stempel", name = "gornik-stempel", active = true,
  patterns = { { "regex", "^[> ]*Z trudem unosisz drewniany bal i opierasz go przy jednej ze scian\\.$" } },
  sample = "Z trudem unosisz drewniany bal i opierasz go przy jednej ze scian.",
  code = function() G.stempel() end,
}
trigger{
  path = "/nowe/gornik/ustaw-co", name = "gornik-ustaw-co", active = true,
  patterns = { { "regex", "^[> ]*Ustaw co\\?$" } },
  sample = "Ustaw co?",
  code = function() G.ustawCo() end,
}
trigger{
  path = "/nowe/gornik/stemple-stoja", name = "gornik-stemple-stoja", active = true,
  patterns = { { "regex", "^[> ]*Nie ustawisz wiekszej ilosci bali\\.$" } },
  sample = "Nie ustawisz wiekszej ilosci bali.",
  code = function() G.stempleStoja() end,
}
trigger{
  path = "/nowe/gornik/zabezpieczony", name = "gornik-zabezpieczony", active = true,
  patterns = { { "regex", "^[> ]*Tunel jest juz wystarczajaco dobrze zabezpieczony\\.$" } },
  sample = "Tunel jest juz wystarczajaco dobrze zabezpieczony.",
  code = function() G.juzZabezpieczony() end,
}
trigger{
  path = "/nowe/gornik/gwozdzie", name = "gornik-gwozdzie", active = true,
  patterns = {
    { "regex", "^[> ]*Aby zbic stemple, potrzebujesz jeszcze gwozdzi\\.$" },
    -- Brzmienie ze starego skryptu "Gornik" (szukal obu kawalkow), nie z logu.
    { "regex", "^[> ]*Masz zbyt malo gwozdzi" },
  },
  sample = "Aby zbic stemple, potrzebujesz jeszcze gwozdzi.",
  code = function() G.trzebaGwozdzi() end,
}
trigger{
  path = "/nowe/gornik/zbijanie", name = "gornik-zbijanie", active = true,
  patterns = { { "regex", "^[> ]*Zaczynasz prace nad zbijaniem calej podpory\\.$" } },
  sample = "Zaczynasz prace nad zbijaniem calej podpory.",
  code = function() G.zbijanieStart() end,
}
trigger{
  path = "/nowe/gornik/zbijasz", name = "gornik-zbijasz", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Zbijasz .+ bal, mocujac go do gornej belki\\.$" } },
  sample = "Zbijasz pierwszy bal, mocujac go do gornej belki.",
  code = function() G.zbijanieKrok() end,
}
trigger{
  path = "/nowe/gornik/podpora-gotowa", name = "gornik-podpora-gotowa", active = true,
  patterns = { { "regex", "^[> ]*Oglednie przygladasz sie calosci, dobijasz mlotkiem kilka gwozdzi i konczysz prace nad podpora\\.$" } },
  sample = "Oglednie przygladasz sie calosci, dobijasz mlotkiem kilka gwozdzi i konczysz prace nad podpora.",
  code = function() G.podporaGotowa() end,
}
trigger{
  path = "/nowe/gornik/kuc-start", name = "gornik-kuc-start", active = true,
  patterns = { { "regex", "^[> ]*Zaczynasz kuc na (.+)\\.$" } },
  sample = "Zaczynasz kuc na zachod.",
  code = function() G.kucieStart(matches[2]) end,
}
trigger{
  path = "/nowe/gornik/kujesz", name = "gornik-kujesz", active = true, obserwator = true,
  -- bez kotwicy: gra skleja uderzenie z dzwiekiem otoczenia w jednej linii
  -- ("... daje sie slyszec delikatny trzask. Kujesz stalowym dlugim oskardem sciane.")
  patterns = { { "regex", "Kujesz (.+) sciane\\.$" } },
  sample = "Kujesz stalowym dlugim oskardem sciane.",
  code = function() G.uderzenie() end,
}
trigger{
  path = "/nowe/gornik/ruda", name = "gornik-ruda", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Skala peka, rozsypujac sie\\. W powstalej stercie gruzu zauwazasz (.+)\\.$" } },
  sample = "Skala peka, rozsypujac sie. W powstalej stercie gruzu zauwazasz matowa szara skale.",
  code = function() G.rudaZnaleziona(matches[2]) end,
}
trigger{
  path = "/nowe/gornik/za-malo", name = "gornik-za-malo", active = true, obserwator = true,
  -- z wiki: za mala umiejetnosc na te rude (w logu jeszcze nie padlo)
  patterns = { { "regex", "^[> ]*Skala peka, rozsypujac sie na drobne kawaleczki\\.$" } },
  sample = "Skala peka, rozsypujac sie na drobne kawaleczki.",
  code = function() G.licznik.zaMalo = G.licznik.zaMalo + 1; G.postepKucia() end,
}
trigger{
  path = "/nowe/gornik/sciana-peka", name = "gornik-sciana-peka", active = true,
  patterns = { { "regex", "^[> ]*Sciana peka\\. Korytarz przedluza sie na (.+)\\.$" } },
  sample = "Sciana peka. Korytarz przedluza sie na zachod.",
  code = function() G.scianaPeka(matches[2]) end,
}
trigger{
  path = "/nowe/gornik/przestajesz", name = "gornik-przestajesz", active = true,
  patterns = { { "regex", "^[> ]*Przestajesz kuc sciane\\.$" } },
  sample = "Przestajesz kuc sciane.",
  code = function() G.przestajesz() end,
}
trigger{
  path = "/nowe/gornik/umiejetnosc", name = "gornik-umiejetnosc", active = true, obserwator = true,
  -- z wiki
  patterns = { { "regex", "^[> ]*Czujesz ze twoje umiejetnosci gornicze poprawily sie\\.$" } },
  sample = "Czujesz ze twoje umiejetnosci gornicze poprawily sie.",
  code = function() G.licznik.umiejetnosci = G.licznik.umiejetnosci + 1; G.postepKucia() end,
}
trigger{
  path = "/nowe/gornik/skrzypi", name = "gornik-skrzypi", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Drewniana podpora skrzypi\\.$" } },
  sample = "Drewniana podpora skrzypi.",
  code = function() G.licznik.skrzypi = G.licznik.skrzypi + 1; G.postepKucia() end,
}
trigger{
  path = "/nowe/gornik/stepil", name = "gornik-stepil", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Zauwazasz, ze twoj (.+) wyraznie sie stepil\\.$" } },
  sample = "Zauwazasz, ze twoj stalowy dlugi oskard wyraznie sie stepil.",
  code = function()
    G.licznik.tepe = G.licznik.tepe + 1
    if G.stan.aktywny then uwaga(txt.clean(matches[2] or "narzedzie") .. " sie tepi - naostrz u kowala") end
  end,
}
trigger{
  path = "/nowe/gornik/zbyt-ciezki", name = "gornik-zbyt-ciezki", active = true, obserwator = true,
  -- bez kotwicy: gra wcina te linie tabulatorem (log 07.10, 180 razy)
  patterns = { { "regex", "Drewniany bal jest zbyt ciezki abys mogl go uniesc\\.$" } },
  sample = "\tDrewniany bal jest zbyt ciezki abys mogl go uniesc.",
  code = function() G.zbytCiezki() end,
}
trigger{
  path = "/nowe/gornik/spis-lokacji", name = "gornik-spis-lokacji", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*([A-Z0-9].*skal.*)\\.$" },
    { "regex", "^[> ]*([A-Z0-9].*kamien.*)\\.$" },
    { "regex", "^[> ]*([A-Z0-9].*granit.*)\\.$" },
    -- wegiel: "Smolisty wegiel i trzy piaskowe czarne kamienie." / "Dwa smoliste wegle"
    { "regex", "^[> ]*([A-Z0-9].*smolist.*)\\.$" },
  },
  sample = "Ciemna czerwona skala, osiem piaskowych czarnych kamieni i dwie matowe szare skaly.",
  code = function() G.przedmiotyWLokacji(linia()) end,
}
trigger{
  path = "/nowe/gornik/zajety", name = "gornik-zajety", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*W tej chwili wykonujesz inna czynnosc\\. Przerwij ja by moc zrobic to, co chcesz\\.$" } },
  sample = "W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.",
  code = function() G.zajety() end,
}
trigger{
  path = "/nowe/gornik/przy-sobie", name = "gornik-przy-sobie", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Masz przy sobie (.+)\\.$" } },
  sample = "Masz przy sobie cztery drewniane bale, 69 metalowych gwozdzi, stalowy dlugi oskard.",
  code = function() G.przySobie(matches[2]) end,
}
trigger{
  path = "/nowe/gornik/trzymasz", name = "gornik-trzymasz", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Trzymasz (.+)\\.$" } },
  sample = "Trzymasz oburacz stalowy dlugi oskard.",
  code = function() G.trzymasz(matches[2]) end,
}
-- Ruch odbity (log 2026-10-07#11-49-53: "e" zamiast "gora" w wejsciu kopalni
-- wegla, 3 razy) - stop od razu, zamiast czekac G.RUCH_S. Po ciemku w strone
-- kucia: sciana (G.brakWyjscia). Obserwator jak w laziku: paczka podnosi na tej
-- linii tylko zdarzenie moveNoExit, a podpore wysyla timer maszyny.
trigger{
  path = "/nowe/gornik/brak-wyjscia", name = "gornik-brak-wyjscia", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Nie widzisz zadnego wyjscia prowadzacego na (.+)\\.$" } },
  sample = "Nie widzisz zadnego wyjscia prowadzacego na wschod.",
  code = function() G.brakWyjscia(matches[2]) end,
}
-- Lokacja ciemna (paczka tylko koloruje te linie na czerwono).
trigger{
  path = "/nowe/gornik/ciemno", name = "gornik-ciemno", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Panujacy mrok nie pozwala ci dokladnie okreslic gdzie sie znajdujesz\\.$" },
    -- "Zdaje ci sie ze nie ma stad wyjscia." / "... mozna by stad wyjsc gdzies na X i Y."
    -- / "... jedyne wyjscie stad to X." (wyjscia po ciemku, 15.09 - 07.10)
    { "regex", "^[> ]*Zdaje ci sie ze .*wyj.*\\.$" },
  },
  sample = "Panujacy mrok nie pozwala ci dokladnie okreslic gdzie sie znajdujesz.",
  code = function() G.ciemno() end,
}
-- Odpowiedz na "kuj", gdy przejscie jest (log 20:40, po stopie, recznie).
trigger{
  path = "/nowe/gornik/juz-wykopane", name = "gornik-juz-wykopane", active = true,
  patterns = { { "regex", "^[> ]*Tam juz przeciez jest wykopane przejscie!$" } },
  sample = "Tam juz przeciez jest wykopane przejscie!",
  code = function() G.juzWykopane() end,
}
-- Walka: te same linie, na ktorych lazik przechodzi w pauze (lazik.lua).
trigger{
  path = "/nowe/gornik/walka", name = "gornik-walka", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*[A-Z].+ atakuje cie!$" },
    { "regex", "^[> ]*[A-Z].+ przebija sie przez twoja obrone!$" },
    { "regex", "^[> ]*Koncentrujesz sie na walce z .+\\.$" },
    { "regex", "^[> ]*Wpadasz w panike!$" },
  },
  sample = "Wielki niebiezpieczny wilk atakuje cie!",
  code = function() G.walka(linia()) end,
}

-- ===========================================================================
-- Karta, diagnostyka, komendy
-- ===========================================================================

local function wiersz(etykieta, wartosc)
  W.wiersz(etykieta, W.skroc(tostring(wartosc or ""), W.WNETRZE - 16))
end

function G.pokaz()
  local S = G.stan
  local k, gdzie = G.ktoraKopalnia()
  W.naglowek("GORNIK", S.aktywny and ("pracuje: " .. S.faza) or "stoi")
  W.pusta()
  if k then
    wiersz("kopalnia", k.nazwa .. " (" .. (gdzie or "?") .. ")")
    wiersz("rudy", k.rudy ~= "" and k.rudy or "?")
    wiersz("wejscie", k.komenda_wejscia ~= "" and k.komenda_wejscia or "NIE ZNAM - wejdz raz recznie")
    wiersz("kucie na", k.kierunek ~= "" and k.kierunek or "?")
  else
    wiersz("kopalnia", "zadna ze znanych (" .. opisTutaj() .. ")")
  end
  if S.aktywny then
    wiersz("niesiesz", G.opisRud(S.niesione) .. "; bale " .. tostring(S.bale))
    wiersz("ten przebieg", S.scian .. " scian" .. (S.limit and (" z " .. S.limit) or ""))
  end
  W.przegroda()
  local L = G.licznik
  wiersz("ta sesja", L.scian .. " scian, " .. L.podpor .. " podpor, " .. L.uderzen .. " uderzen")
  wiersz("znalezione", G.opisRud(L.znalezione))
  wiersz("do wozu", G.opisRud(L.doWozu))
  wiersz("umiejetnosc", "+" .. L.umiejetnosci .. " razy" .. (L.zaMalo > 0 and (", za trudna ruda " .. L.zaMalo .. "x") or ""))
  if k then
    local razem = {}
    for _, w in ipairs(urobek:znajdz{ kopalnia = k.klucz }) do razem[w.metal] = tonumber(w.ile) or 0 end
    wiersz("razem w wozie", G.opisRud(razem))
  end
  W.przegroda()
  local function komenda(t)
    W.linia(W.k("komenda") .. t .. "<reset>", W.dlugosc(t))
  end
  komenda("gornik start [n]   - cykl: bale, podpora, kucie, ruda do wozu")
  komenda("gornik stop (F9)   - stoj")
  komenda("gornik raz [kier]  - jedna runda tutaj (= stare /gs)")
  komenda("gornik kopalnie    - co wiem o kopalniach")
  W.pusta()
  W.akapit("Nie umiem jeszcze: wynosic gruzu, gdy zalega za duzo, odnawiac starych "
           .. "podpor, rozpoznawac zawalu. Gdy cos takiego zobaczysz - wklej log.", 2)
  W.stopka()
end

function G.pokazKopalnie()
  W.naglowek("KOPALNIE", #G.kopalnie() .. " w bazie")
  for _, k in ipairs(G.kopalnie()) do
    W.pusta()
    wiersz("nazwa", k.nazwa)
    wiersz("rudy", k.rudy)
    wiersz("przed", k.przed .. (k.przed_id ~= "" and " [id znane]" or ""))
    wiersz("wejscie", k.wejscie .. " - komenda: " .. (k.komenda_wejscia ~= "" and k.komenda_wejscia or "?"))
    wiersz("chodnik", (k.chodnik ~= "" and k.chodnik or "?") .. ", kucie na " .. (k.kierunek ~= "" and k.kierunek or "?"))
    wiersz("wyjscie", k.komenda_wyjscia ~= "" and k.komenda_wyjscia or "?")
    wiersz("po scianie", k.zbieraj)
    wiersz("przy wozie", k.odkladaj)
  end
  W.przegroda()
  W.akapit("Nowa kopalnia: stan przed nia i wpisz 'gornik nowa [nazwa]', potem wejdz raz "
           .. "recznie i zacznij kuc - wejscie, komende i kierunek zapamietam sam.", 2)
  W.stopka()
end

function G.diagnostyka()
  local S = G.stan
  W.naglowek("WL GORNIK", S.aktywny and "aktywny" or "stoi")
  wiersz("faza", S.faza .. (S.czekam and (" / czekam: " .. S.czekam) or ""))
  wiersz("lokacja", opisTutaj() .. " [" .. tostring(S.tutaj.id) .. "]")
  wiersz("wyjscia", table.concat(S.tutaj.wyjscia or {}, ", "))
  wiersz("bale/gwozdzie", tostring(S.bale) .. " / " .. tostring(S.gwozdzie) .. ", narzedzie: " .. tostring(S.narzedzie))
  wiersz("timery", table.concat(G.timery(), ", "))
  wiersz("stary Gornik", G.staryUspiony and "uspiony" or "nie bylo / nie dalo sie")
  local kom = {}
  for i = math.max(#G.komendy - 4, 1), #G.komendy do kom[#kom + 1] = G.komendy[i].k end
  wiersz("ostatnie komendy", table.concat(kom, " | "))
  W.przegroda()
  for i = math.max(#G.zdarzenia - 11, 1), #G.zdarzenia do W.akapit(G.zdarzenia[i], 0) end
  W.stopka()
end

-- "gornik nowa [nazwa]" - kopalnia od miejsca, w ktorym stoisz (przed nia).
function G.nowa(nazwa)
  local T = G.stan.tutaj
  if T.id == "" or T.nazwa == "" then
    uwaga("nie wiem, gdzie stoisz (GMCP) - rusz sie o krok i sprobuj znowu")
    return false
  end
  local klucz = nazwaN(nazwa):gsub("[^%a%d]+", "-"):gsub("^%-+", ""):gsub("%-+$", "")
  if klucz == "" then return false end
  if kopalnie:jeden{ klucz = klucz } then
    uwaga("kopalnia '" .. klucz .. "' juz jest (gornik kopalnie)")
    return false
  end
  local r = {}
  for pole in pairs(POLA_KOPALNI) do r[pole] = "" end
  r.klucz, r.nazwa = klucz, txt.clean(nazwa)
  r.przed, r.przed_obszar, r.przed_id = T.nazwa, T.obszar, T.id
  r.zbieraj, r.odkladaj = "wez rudy;wez wegle", "wloz rudy do wozu;wloz wegle do wozu"
  r.zrodlo = "gornik nowa " .. os.date("%d.%m.%Y")
  kopalnie:zapisz(r)
  lista = nil
  dobrze("nowa kopalnia '" .. r.nazwa .. "' przed: " .. T.nazwa .. ". Teraz wejdz do niej recznie "
         .. "i raz zacznij kuc - zapamietam wejscie, komende i kierunek.")
  return true
end

local function biezacaKopalnia()
  local k = G.ktoraKopalnia()
  if not k then uwaga("nie stoisz przy zadnej znanej kopalni (gornik kopalnie)") end
  return k
end

wl.komenda{
  komenda = "gornik", regex = "^gornik$", sample = "gornik", grupa = "gornictwo",
  opis = "automatyczny gornik: kopalnia, stan, urobek, komendy",
  podkomendy = {
    { "gornik start [n]", "cykl: bale z wozu, podpora, kucie do przebicia, ruda do wozu (n = ile scian)" },
    { "gornik stop", "zatrzymuje (F9 tez)" },
    { "gornik raz [kierunek]", "jedna runda tam, gdzie stoisz: podpora, kucie, zbieranie (dawne /gs)" },
    { "gornik kopalnie", "co wiem o kopalniach: wejscia, komendy, kierunki" },
    { "gornik nowa [nazwa]", "nowa kopalnia od miejsca, w ktorym stoisz (przed nia)" },
    { "gornik wejscie [komenda]", "komenda wejscia do kopalni, przy ktorej stoisz" },
    { "gornik kierunek [kierunek]", "w ktora strone kuc w tej kopalni" },
  },
  code = function() G.pokaz() end,
}
local function podkomenda(slowo, regex, sample, fn)
  wl.komenda{
    komenda = "gornik " .. slowo, regex = regex, sample = sample,
    grupa = "gornictwo", ukryta = true, opis = "podkomenda 'gornik' (w spisie pod 'gornik')", code = fn,
  }
end
podkomenda("start", "^gornik start$", "gornik start", function() G.start() end)
podkomenda("start [n]", "^gornik start (\\d+)$", "gornik start 5", function()
  G.start{ limit = tonumber(matches[2]) }
end)
podkomenda("stop", "^gornik stop$", "gornik stop", function() G.stop() end)
podkomenda("raz", "^gornik raz$", "gornik raz", function() G.start{ raz = true } end)
podkomenda("raz [kierunek]", "^gornik raz (\\S+)$", "gornik raz w", function()
  local kier = G.kierunekZ(matches[2])
  if not kier then return uwaga("nie znam kierunku '" .. tostring(matches[2]) .. "'") end
  G.start{ raz = true, kierunek = kier }
end)
podkomenda("kopalnie", "^gornik kopalnie$", "gornik kopalnie", function() G.pokazKopalnie() end)
podkomenda("nowa [nazwa]", "^gornik nowa (.+)$", "gornik nowa kopalnia wegla", function() G.nowa(matches[2]) end)
podkomenda("wejscie [komenda]", "^gornik wejscie (.+)$", "gornik wejscie wejdz do kopalni", function()
  local k = biezacaKopalnia()
  if not k then return end
  G.ustawKopalnie(k, { komenda_wejscia = txt.trim(matches[2]) })
  dobrze(k.nazwa .. ": komenda wejscia '" .. k.komenda_wejscia .. "'")
end)
podkomenda("kierunek [kierunek]", "^gornik kierunek (\\S+)$", "gornik kierunek zachod", function()
  local k = biezacaKopalnia()
  if not k then return end
  local kier = G.kierunekZ(matches[2])
  if not kier then return uwaga("nie znam kierunku '" .. tostring(matches[2]) .. "'") end
  G.ustawKopalnie(k, { kierunek = kier })
  dobrze(k.nazwa .. ": kuje na " .. kier)
end)
wl.komenda{
  komenda = "wl gornik", regex = "^wl gornik$", sample = "wl gornik", grupa = "diagnostyka",
  opis = "gornik od srodka: faza, lokacja z GMCP, timery, ostatnie komendy i zdarzenia",
  code = function() G.diagnostyka() end,
}

-- ===========================================================================
-- Stary "Gornik" z profilu: usypiamy, "/gs" przejmujemy
-- ===========================================================================
-- Stary skrypt zaklada "/gs" przez tempAlias przy starcie profilu, a w trakcie
-- rundy wlasny trigger "^.*$". Gdyby zyl obok nas, "/gs w" poszloby dwa razy.

function G.usypStaregoGornika()
  local stary = rawget(_G, "Gornik")
  if type(stary) ~= "table" then return false end
  if type(stary.stop) == "function" then pcall(stary.stop, stary, true) end
  if type(stary.rt) == "table" and stary.rt.alias_gs then
    pcall(killAlias, tostring(stary.rt.alias_gs))
    stary.rt.alias_gs = nil
  end
  G.staryUspiony = true
  return true
end
G.usypStaregoGornika()

wl.komenda{
  komenda = "/gs [kierunek]", regex = "^/gs (.+)$", sample = "/gs w", grupa = "gornictwo",
  opis = "jak dawniej: jedna runda tutaj (podpora, kucie do przebicia, zbieranie); /gs stop, /gs stats",
  code = function()
    local a = nazwaN(matches[2])
    if a == "stop" or a == "off" then return G.stop() end
    if a == "stat" or a == "stats" then return G.pokaz() end
    local kier = G.kierunekZ(a)
    if not kier then return uwaga("/gs [kierunek] - np. /gs w; /gs stop; /gs stats") end
    G.start{ raz = true, kierunek = kier }
  end,
}
wl.komenda{
  komenda = "/gs", regex = "^/gs$", sample = "/gs", grupa = "gornictwo", ukryta = true,
  opis = "drugi alias '/gs [kierunek]' - samo /gs pokazuje karte",
  code = function() G.pokaz() end,
}

-- ===========================================================================
-- GMCP i wysylane komendy
-- ===========================================================================

local rejestruj = rawget(_G, "registerAnonymousEventHandler")
if type(rejestruj) == "function" then
  wl.remember("handlers", rejestruj("gmcp.Room.Info", function()
    local g = rawget(_G, "gmcp")
    local info = g and g.Room and g.Room.Info
    if type(info) == "table" then G.lokacjaInfo(info) end
  end))
  wl.remember("handlers", rejestruj("gmcp.Room.Glance", function()
    local g = rawget(_G, "gmcp")
    local glance = g and g.Room and g.Room.Glance
    if type(glance) == "table" then G.lokacjaGlance(glance) end
  end))
  wl.remember("handlers", rejestruj("gmcp.Char.Vitals", function()
    local g = rawget(_G, "gmcp")
    local v = g and g.Char and g.Char.Vitals
    if type(v) == "table" then G.witalne(v) end
  end))
  -- Kazda komenda do gry (takze z aliasow) - stad wiemy, czym wszedles do kopalni.
  wl.remember("handlers", rejestruj("sysDataSendRequest", function(_, komenda)
    G.wyslano(komenda)
  end))
end

G.odczytajGmcp()

end
