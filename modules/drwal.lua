-- ---------------------------------------------------------------------------
-- modules/drwal.lua - AUTOMATYCZNY DRWAL: scinanie drzew, ociosywanie na bale,
-- bale do wozu - drzewo po drzewie, a gdy w lokacji ich zabraknie, z wozem
-- do nastepnej lokacji lasu (silnikiem lazika).
--
-- PO CO
--   Prosba 07.10.2026: "chce drwala" - gornik (modules/gornik.lua) zuzywa
--   3 bale na kazda podpore, a wieczorem w wozie zostaly dwa. Bale robi sie
--   z drzew w lesie: zetnij, ociosaj, bale do wozu - recznie aliasami /zt,
--   /oc i /wbdw, po kilkanascie komend na drzewo.
--
-- CO MOWI GRA (logi 2026-10-07#10-32-27, #11-49-53 i #13-26-02, "Las
-- sosnowy" pod Samotna Gora; liczby = wystapienia w czterech logach dnia)
--   zetnij drzewo   "Ujmujesz mocno swoj stalowy dlugi oskard, po czym stajesz
--                   w odpowiedniej pozycji przy drzewie i zabierasz sie do
--                   pracy."                                              42
--                   potem 4-6 uderzen (gra skleja je z innymi zdaniami):
--                   "Z calej sily uderzasz stalowym dlugim oskardem w pien
--                   drzewa. Wiory wraz z kora opadaja na ziemie."
--                   "Bierzesz zamach i z calej sily rabiesz w drzewo, ..."
--                   "Wykonujesz szeroki zamach ..., po czym uderzasz w pien drzewa."
--                   "Mocnym cieciem swojego ... rabiesz w pien drzewa."
--                   "Drzewo przechyla sie coraz bardziej, po czym nagle
--                   z przerazliwym trzaskiem pada na ziemie."           30
--                   "Nie widzisz takiego drzewa w okolicy."  8 - nie ma tu
--                   juz drzew do sciecia
--   ociosaj drzewo  "Uzywajac swego stalowego dlugiego oskarda udaje ci sie
--                   obciosac wielka sosne."  - jeden bal na ziemi; drzewo
--                   maleje: ogromna (12), wielka (43), dorodna (42), ciezka
--                   (28), lekka (21) - po lekkiej zostaje "malutka sosna"
--                   "Nie mozesz juz bardziej obciosac tego drzewa."     159
--                   "Jestes zbyt zmeczony by obciosywac drzewa."          8
--                   "Musisz miec odpowiednie narzedzie by obciosywac drzewa." 2
--                   (po "Stalowy dlugi oskard peka!!!")
--                   Z jednego drzewa wychodzi 0-6 bali.
--   wez bale        "Bierzesz cztery drewniane bale." - tyle, ile udzwigniesz;
--                   za reszte po linii "\tDrewniany bal jest zbyt ciezki abys
--                   mogl go uniesc." (jak przy wozie w gorniku)
--   wloz bale do wozu  "Wkladasz cztery drewniane bale do prostego drewnianego
--                   wozu zaprzegnietego w wlochatego krepego kuca."
--   "Wez co?" / "Wloz co do czego?" - nie ma czego wziac / wlozyc
--   Lezace sciete drzewa widac w spisie lokacji: "Dorodna sosna.", "Lekka
--   sosna i piec malutkich sosen." (13:26: gracz zaczal od ociosania
--   zastanej "Dorodna sosna." - dwa bale bez scinania).
--   Przed robota gracz zawsze schodzil z wozu ("Schodzisz z prostego
--   drewnianego wozu."), a do nastepnej lokacji jechal na nim ("Wchodzisz na
--   prosty drewniany woz." - woz jedzie z Toba).
--
-- CYKL W LOKACJI
--   (zejdz z wozu) -> ociosaj, co tu lezy -> [wez bale, wloz bale do wozu,
--   az nic nie zostanie] -> zetnij drzewo -> czekamy na "pada na ziemie" ->
--   ociosaj do "Nie mozesz juz bardziej..." -> bale do wozu -> zetnij ...
--   "Nie widzisz takiego drzewa w okolicy." na scinanie = lokacja wycieta.
--   "drwal tutaj" konczy wtedy prace; "drwal start" wsiada na woz i jedzie
--   do nastepnej lokacji lasu - chodzi silnik lazika (tryb "drwal", jak
--   expowisko): mapa, DFS, odmowy ruchu, zasieg, trzymanie sie obszaru.
--   Lokacje inne niz las (rodzaj 8 z GMCP) i wyciete niedawno
--   (D.ust.odstep minut) lazik tylko przejezdza.
--   Stop: walka, kondycja, brak narzedzia, brak wozu, nieznana odpowiedz,
--   ktorej nie umiemy przeczekac, test antybotowy, drwal stop / F9.
--   Zmeczenie: czekamy (co D.ZMECZENIE_S probujemy znowu, a GMCP Fatigue
--   >= D.ODPOCZETY wznawia od razu), najwyzej D.ZMECZENIE_MAX_S.
--
-- CZEGO NIE WIEMY (brak w logach): co mowi "ociosaj drzewo", gdy nic tu nie
-- lezy (traktujemy "Nie widzisz takiego drzewa" i cisze jak "nic"), czy da
-- sie ciac z wozu (zawsze schodzimy), co mowi pelny woz (nieznana odpowiedz
-- = stop), jak szybko las odrasta (stad odstep do ustawienia).
--
-- W grze:  drwal                 karta: stan, liczniki, lokacje
--          drwal tutaj           tylko ta lokacja - do ostatniego drzewa
--          drwal start [kier]    las: lokacja po lokacji, z wozem
--          drwal stop            (F9 tez)
--          drwal zasieg [n] / drwal odstep [min] / drwal obszar wl|wyl
--          wl drwal              diagnostyka
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/drwal.lua wymaga wl.txt (modules/wspolne/narzedzia.lua)")
assert(wl.baza, "modules/drwal.lua wymaga wl.baza (modules/wspolne/baza.lua)")
assert(wl.widok, "modules/drwal.lua wymaga wl.widok (modules/wiedza/widok.lua)")
assert(wl.lup, "modules/drwal.lua wymaga wl.lup (modules/wiedza/lup.lua) - liczebniki")

local D = {}
wl.drwal = D

local txt, W = wl.txt, wl.widok

-- ===========================================================================
-- Stale
-- ===========================================================================

D.KOMENDY = {
  zetnij = "zetnij drzewo",          -- Twoj /zt
  ociosaj = "ociosaj drzewo",        -- Twoj /oc
  wez = "wez bale",                  -- Twoj /wbdw = wez bale;wloz bale do wozu
  wloz = "wloz bale do wozu",
  zejdz = "zejdz z wozu",            -- Twoj /zw
  wejdz = "wejdz na woz",            -- Twoj /ww
}
D.RODZAJ_LAS = 8          -- gmcp.Room.Info.rodzaj (lazik.lua: 8 las)
D.CZEKAJ_S = 4            -- odpowiedz na zwykla komende
D.SCINANIE_START_S = 5    -- na "Ujmujesz mocno ..." po "zetnij drzewo"
D.SCINANIE_CISZA_S = 20   -- tyle bez uderzenia = scinanie stanelo -> zetnij jeszcze raz
D.SCINANIE_MAX_S = 180    -- jedno drzewo dluzej = cos nie tak
D.WZNOWIEN = 3            -- tyle razy wznawiamy scinanie jednego drzewa
D.ZAJETY_S = 2.5          -- "W tej chwili wykonujesz inna czynnosc" -> ta sama komenda po
D.ZAJETY_PROB = 3
D.ODSTEP_S = 0.3          -- miedzy odpowiedzia a nastepna komenda
D.ZMECZENIE_S = 60        -- zmeczony: co tyle probujemy znowu
D.ZMECZENIE_MAX_S = 1800  -- dluzej nie czekamy
D.ODPOCZETY = 7           -- gmcp.Char.Vitals.Fatigue (0..9, wiecej = wypoczety): od tylu wznawiamy
D.HP_STOP = 7             -- kondycja (0..13): nizej stop
D.ROZMIARY = { "ogromn", "wielk", "dorodn", "ciezk", "lekk", "malutk" }

-- ===========================================================================
-- Baza: ustawienia i lokacje (gdzie i kiedy wycielismy)
-- ===========================================================================

local ustawieniaDb = wl.baza.otworz{
  nazwa = "wldrwal", tabela = "ustawienia",
  pola = { klucz = "", wartosc = "" },
  klucz = { "klucz" },
}
local lokacjeDb = wl.baza.otworz{
  nazwa = "wldrwal", tabela = "lokacje",
  pola = { id = "", nazwa = "", obszar = "", kiedy = 0, drzew = 0, bali = 0, wizyt = 0 },
  klucz = { "id" },
}
D.baza = { ustawienia = ustawieniaDb, lokacje = lokacjeDb }

D.DOMYSLNE = {
  zasieg = 6,       -- krokow od startu (lazik zasieg); 0 = bez limitu
  odstep = 120,     -- minut: lokacja wycieta niedawniej - przejezdzamy
  obszar = true,    -- trzymaj sie obszaru startu (gmcp.Room.Info.obszar)
}
D.ust = {}
local function odczytajUstawienia()
  for k, v in pairs(D.DOMYSLNE) do D.ust[k] = v end
  for _, w in ipairs(ustawieniaDb:wszystko()) do
    local d = D.DOMYSLNE[w.klucz]
    if type(d) == "boolean" then D.ust[w.klucz] = (w.wartosc == "1")
    elseif type(d) == "number" then D.ust[w.klucz] = tonumber(w.wartosc) or d end
  end
end
function D.ustaw(klucz, wartosc)
  D.ust[klucz] = wartosc
  local t = type(wartosc) == "boolean" and (wartosc and "1" or "0") or tostring(wartosc)
  ustawieniaDb:zapisz{ klucz = klucz, wartosc = t }
  D.odswiezTryb()
end

-- ===========================================================================
-- Stan, wypisy, timery
-- ===========================================================================

local function nowyStan()
  return {
    aktywny = false, faza = "nic",
    las = false,            -- true = tryb lazika (drwal start), false = drwal tutaj
    czekam = nil, komenda = nil, prob = 0,
    tutaj = nil,            -- { id, nazwa, obszar, drzew, bali, doWozu }
    doZebrania = 0,         -- bale ociosane, a jeszcze nie w wozie
    zaCiezkich = 0, wRekach = 0,
    scinanie = nil,         -- { wznowien, uderzen, od }
    zmeczenie = nil,        -- { od, dalej }
    zejscieProbowane = false,
    tepeMowione = false,
    od = 0, drzew = 0, bali = 0, doWozu = 0, lokacji = 0,
  }
end
D.stan = nowyStan()
D.licznik = { przebiegow = 0, drzew = 0, bali = 0, doWozu = 0, lokacji = 0, zmeczen = 0, wznowien = 0, tepe = 0 }
D.zdarzenia = {}

function D.teraz() return os.time() end     -- podmieniane w testach

local function prefiks() return "\n" .. W.k("ozdoba") .. "(drwal)<reset> " end
local function info(t) cecho(prefiks() .. t .. "\n") end
local function dobrze(t) cecho(prefiks() .. W.k("dobrze") .. t .. "<reset>\n") end
local function uwaga(t) cecho(prefiks() .. W.k("uwaga") .. t .. "<reset>\n") end
local function zle(t) cecho(prefiks() .. W.k("zle") .. t .. "<reset>\n") end

local function zdarzenie(t)
  local z = D.zdarzenia
  z[#z + 1] = os.date("%H:%M:%S") .. " " .. t
  while #z > 30 do table.remove(z, 1) end
end
D.zdarzenie = zdarzenie

local function wyslij(komenda)
  local f = rawget(_G, "send")
  if type(f) ~= "function" then return false end
  f(komenda, false)
  return true
end

local timery = {}
function D.skasuj(nazwa)
  local id = timery[nazwa]
  if id then
    timery[nazwa] = nil
    pcall(killTimer, tostring(id))
  end
end
function D.zaplanuj(nazwa, sekundy, fn)
  D.skasuj(nazwa)
  local f = rawget(_G, "tempTimer")
  if type(f) ~= "function" then return nil end
  local id
  id = f(sekundy, function()
    if timery[nazwa] ~= id then return end
    timery[nazwa] = nil
    fn()
  end)
  timery[nazwa] = id
  wl.remember("timers", id)
  return id
end
local function skasujWszystkie()
  for nazwa in pairs(timery) do D.skasuj(nazwa) end
end
function D.timery()
  local out = {}
  for nazwa in pairs(timery) do out[#out + 1] = nazwa end
  table.sort(out)
  return out
end

local function najemnika()
  local M = rawget(wl, "najemnik")
  return M and type(M.teraz) == "function" and M.teraz() or false
end

local function nazwaN(s) return (txt.norm(s or ""):gsub("%.$", "")) end

-- Lokacja z GMCP: nazwa z Glance, obszar i id z Info (jak lazik i gornik).
function D.lokacja()
  local g = rawget(_G, "gmcp")
  local room = type(g) == "table" and type(g.Room) == "table" and g.Room or nil
  if not room then return { id = "", nazwa = "", obszar = "" } end
  local inf = type(room.Info) == "table" and room.Info or {}
  local gl = type(room.Glance) == "table" and room.Glance or {}
  return { id = tostring(inf.id or gl.id or ""), nazwa = txt.clean(tostring(gl.nazwa or "")),
           obszar = txt.clean(tostring(inf.obszar or "")) }
end

local function naWozie()
  local K = rawget(wl, "kuc")
  return K and type(K.stan) == "table" and K.stan.naWozie == true
end

local function lazik()
  local L = rawget(wl, "lazik")
  if type(L) == "table" and type(L.stan) == "table" then return L end
  return nil
end
local function wLaziku()
  local L = lazik()
  return L and L.stan.aktywny and L.tryb == D.trybLazika
end

-- ===========================================================================
-- Start, stop
-- ===========================================================================

function D.start(opcje)
  opcje = opcje or {}
  local S = D.stan
  if S.aktywny then
    uwaga("juz pracuje (" .. S.faza .. ") - drwal stop przerywa")
    return false
  end
  local Gm = rawget(wl, "gornik")
  if Gm and type(Gm.stan) == "table" and Gm.stan.aktywny then
    uwaga("gornik pracuje - najpierw gornik stop")
    return false
  end
  local L = lazik()
  if L and L.stan.aktywny then
    uwaga("lazik chodzi - najpierw lazik stop (F9)")
    return false
  end
  if opcje.las and not L then
    uwaga("brak lazika (modules/lazik.lua) - 'drwal tutaj' dziala bez niego")
    return false
  end
  D.stan = nowyStan()
  S = D.stan
  S.aktywny, S.las, S.od = true, opcje.las and true or false, D.teraz()
  D.licznik.przebiegow = D.licznik.przebiegow + 1
  zdarzenie("start " .. (S.las and "las" or "tutaj"))
  if S.las then
    D.odswiezTryb()
    info("start: las - scinam tu, a gdy drzew zabraknie, jade wozem dalej (zasieg "
         .. (D.ust.zasieg > 0 and D.ust.zasieg or "bez limitu") .. ", obszar "
         .. (D.ust.obszar and "startu" or "dowolny") .. "). Stop: drwal stop albo F9.")
    if not L.start(opcje.kierunek, D.trybLazika) then
      S.aktywny = false
      S.faza = "nic"
      return false
    end
    return true
  end
  info("start: tylko ta lokacja - do ostatniego drzewa. Stop: drwal stop albo F9.")
  return D.wLokacji()
end

-- spokojnie = koniec zgodny z planem (lokacja wycieta, las przejechany)
function D.zatrzymaj(powod, spokojnie)
  local S = D.stan
  if not S.aktywny then return false end
  S.aktywny = false
  S.faza = "nic"
  skasujWszystkie()
  zdarzenie("stop: " .. tostring(powod))
  local podsumowanie = "sciete drzewa: " .. S.drzew .. ", bali: " .. S.bali .. ", do wozu: " .. S.doWozu
                       .. (S.las and (", lokacji: " .. S.lokacji) or "")
  if spokojnie then
    dobrze("koniec - " .. tostring(powod) .. ". " .. podsumowanie)
  else
    zle("STOP - " .. tostring(powod) .. ". " .. podsumowanie)
  end
  -- Lazik jedzie z nami - staje tez (jego zaczep stop wola nas, ale juz
  -- nieaktywnych, wiec bez drugiego wypisu).
  local L = lazik()
  if S.las and L and L.stan.aktywny and L.tryb == D.trybLazika then
    pcall(L.zatrzymaj, "drwal: " .. tostring(powod), spokojnie)
  end
  return true
end

function D.stop()
  if not D.stan.aktywny then
    info("nic teraz nie robie")
    return false
  end
  return D.zatrzymaj("przerwane (drwal stop)", true)
end

-- ===========================================================================
-- Wysylanie z czekaniem na odpowiedz (jak w gorniku)
-- ===========================================================================

function D.wyslijCzekaj(komenda, czekam, s)
  local S = D.stan
  if not S.aktywny then return false end
  S.czekam, S.komenda = czekam, komenda
  wyslij(komenda)
  D.zaplanuj("czekaj", s or D.CZEKAJ_S, function() D.bezOdpowiedzi(czekam) end)
  return true
end

local function odebrane(czekam, dalej)
  local S = D.stan
  if not S.aktywny or S.czekam ~= czekam then return false end
  D.skasuj("czekaj")
  S.czekam, S.prob = nil, 0
  if dalej then D.zaplanuj("krok", D.ODSTEP_S, dalej) end
  return true
end

local CISZA = {
  ["zetnij-start"] = "gra nie zaczela scinac - zobacz linie wyzej (narzedzie w rekach? siedzisz na wozie?)",
  wloz = "gra nie odpowiedziala na 'wloz bale do wozu' - woz pelny?",
  wsiadanie = "nie wsiadlem na woz - stoi tu?",
}

function D.bezOdpowiedzi(czekam)
  local S = D.stan
  if not S.aktywny or S.czekam ~= czekam then return false end
  S.czekam = nil
  -- Cisza, ktora nie jest bledem: zejscie z wozu (nie siedziales na nim),
  -- ociosywanie (nic tu nie lezalo - brzmienia tej odpowiedzi nie znamy),
  -- branie bali (nic nie lezy).
  if czekam == "zejscie" then return D.ociosuj() end
  if czekam == "ociosaj" then return D.poOciosaniu() end
  if czekam == "wez" then return D.poZbieraniu() end
  -- Scinanie nie ruszylo: moze siedzisz na wozie, a modul o tym nie wie.
  if czekam == "zetnij-start" and not S.zejscieProbowane then
    S.zejscieProbowane = true
    zdarzenie("scinanie nie ruszylo - schodze z wozu i jeszcze raz")
    return D.wyslijCzekaj(D.KOMENDY.zejdz, "zejscie-ponow")
  end
  if czekam == "zejscie-ponow" then return D.zetnij() end
  return D.zatrzymaj(CISZA[czekam] or ("brak odpowiedzi gry (" .. tostring(czekam) .. ")"))
end

-- "W tej chwili wykonujesz inna czynnosc" - ta sama komenda za chwile. W trakcie
-- scinania ta linia dotyczy CUDZEJ komendy (nasza czynnosc trwa) - wtedy nic.
function D.zajety()
  local S = D.stan
  if not S.aktywny or not S.czekam or not S.komenda then return false end
  if S.czekam == "scinanie" then return false end
  D.skasuj("czekaj")
  S.prob = S.prob + 1
  if S.prob > D.ZAJETY_PROB then return D.zatrzymaj("gra zajeta inna czynnoscia (" .. S.komenda .. ")") end
  local komenda, czekam, prob = S.komenda, S.czekam, S.prob
  D.zaplanuj("krok", D.ZAJETY_S, function()
    D.wyslijCzekaj(komenda, czekam, czekam == "zetnij-start" and D.SCINANIE_START_S or nil)
    D.stan.prob = prob
  end)
  return true
end

-- ===========================================================================
-- Lokacja: zejscie z wozu, ociosywanie zastanych, scinanie
-- ===========================================================================

function D.wLokacji()
  local S = D.stan
  if not S.aktywny then return false end
  local T = D.lokacja()
  S.tutaj = { id = T.id, nazwa = T.nazwa, obszar = T.obszar, drzew = 0, bali = 0, doWozu = 0 }
  S.lokacji = S.lokacji + 1
  D.licznik.lokacji = D.licznik.lokacji + 1
  S.doZebrania, S.zejscieProbowane = 0, false
  zdarzenie("lokacja " .. (T.nazwa ~= "" and T.nazwa or T.id))
  S.faza = "zejscie"
  if naWozie() then return D.wyslijCzekaj(D.KOMENDY.zejdz, "zejscie") end
  return D.ociosuj()
end

-- "Schodzisz z prostego drewnianego wozu."
function D.zszedl()
  local S = D.stan
  if odebrane("zejscie", D.ociosuj) then return true end
  return odebrane("zejscie-ponow", D.zetnij)
end

function D.ociosuj()
  local S = D.stan
  if not S.aktywny then return false end
  S.faza = "ociosywanie"
  return D.wyslijCzekaj(D.KOMENDY.ociosaj, "ociosaj")
end

-- "Uzywajac swego ... udaje ci sie obciosac wielka sosne." - jeden bal wiecej.
function D.obciosane(co)
  if najemnika() then return false end
  local S = D.stan
  if not S.aktywny or S.czekam ~= "ociosaj" then return false end
  S.bali, S.doZebrania = S.bali + 1, S.doZebrania + 1
  S.zmeczenie = nil
  if S.tutaj then S.tutaj.bali = S.tutaj.bali + 1 end
  D.licznik.bali = D.licznik.bali + 1
  return odebrane("ociosaj", D.ociosuj)
end

-- "Nie mozesz juz bardziej obciosac tego drzewa." - z tego drzewa wszystko.
function D.ociosane()
  return odebrane("ociosaj", D.poOciosaniu)
end

function D.poOciosaniu()
  local S = D.stan
  if not S.aktywny then return false end
  if S.doZebrania > 0 then return D.zbieraj() end
  return D.zetnij()
end

-- "Nie widzisz takiego drzewa w okolicy." - przy scinaniu: lokacja wycieta;
-- przy ociosywaniu: nic tu nie lezy (brzmienia nie znamy na pewno - ta sama
-- linia albo cisza, oba prowadza do scinania).
function D.brakDrzewa()
  local S = D.stan
  if not S.aktywny then return false end
  if S.czekam == "ociosaj" then return odebrane("ociosaj", D.poOciosaniu) end
  if S.czekam == "zetnij-start" then return odebrane("zetnij-start", D.lokacjaWycieta) end
  return false
end

function D.zetnij()
  local S = D.stan
  if not S.aktywny then return false end
  S.faza = "scinanie"
  S.scinanie = { wznowien = 0, uderzen = 0, od = D.teraz() }
  D.zaplanuj("scinanie", D.SCINANIE_MAX_S, function()
    if D.stan.aktywny and D.stan.faza == "scinanie" then
      D.zatrzymaj("drzewo nie pada od " .. D.SCINANIE_MAX_S .. " s")
    end
  end)
  return D.wyslijCzekaj(D.KOMENDY.zetnij, "zetnij-start", D.SCINANIE_START_S)
end

-- "Ujmujesz mocno swoj ... i zabierasz sie do pracy." - czynnosc czasowa.
function D.scinanieStart()
  if najemnika() then return false end
  local S = D.stan
  if not S.aktywny or S.czekam ~= "zetnij-start" then return false end
  D.skasuj("czekaj")
  S.czekam = "scinanie"
  S.zmeczenie = nil
  D.zaplanuj("czekaj", D.SCINANIE_CISZA_S, D.scinanieCisza)
  return true
end

-- Kazde uderzenie odswieza czekanie (scinanie trwa).
function D.uderzenie()
  local S = D.stan
  if not S.aktywny or S.czekam ~= "scinanie" then return false end
  if S.scinanie then S.scinanie.uderzen = S.scinanie.uderzen + 1 end
  D.zaplanuj("czekaj", D.SCINANIE_CISZA_S, D.scinanieCisza)
  return true
end

function D.scinanieCisza()
  local S = D.stan
  if not S.aktywny or S.faza ~= "scinanie" then return false end
  S.czekam = nil
  S.scinanie.wznowien = S.scinanie.wznowien + 1
  D.licznik.wznowien = D.licznik.wznowien + 1
  if S.scinanie.wznowien > D.WZNOWIEN then
    return D.zatrzymaj("scinanie staje (cisza " .. D.SCINANIE_CISZA_S .. " s) " .. D.WZNOWIEN .. " razy pod rzad")
  end
  zdarzenie("scinam dalej (cisza)")
  D.zaplanuj("krok", 1, function() D.wyslijCzekaj(D.KOMENDY.zetnij, "zetnij-start", D.SCINANIE_START_S) end)
  return true
end

-- "Drzewo przechyla sie coraz bardziej, po czym nagle z przerazliwym trzaskiem pada na ziemie."
function D.drzewoPada()
  local S = D.stan
  if not S.aktywny or S.faza ~= "scinanie" then return false end
  D.skasuj("czekaj"); D.skasuj("scinanie")
  S.czekam = nil
  S.drzew = S.drzew + 1
  if S.tutaj then S.tutaj.drzew = S.tutaj.drzew + 1 end
  D.licznik.drzew = D.licznik.drzew + 1
  zdarzenie("drzewo pada (" .. S.drzew .. "), uderzen " .. (S.scinanie and S.scinanie.uderzen or 0))
  D.zaplanuj("krok", D.ODSTEP_S, D.ociosuj)
  return true
end

-- ===========================================================================
-- Bale: z ziemi do wozu
-- ===========================================================================

function D.zbieraj()
  local S = D.stan
  if not S.aktywny then return false end
  S.faza = "zbieranie"
  S.zaCiezkich, S.wRekach = 0, 0
  return D.wyslijCzekaj(D.KOMENDY.wez, "wez")
end

-- "\tDrewniany bal jest zbyt ciezki abys mogl go uniesc." - po linii na kazdy
-- bal, ktory zostal na ziemi. W trakcie pracy chowamy je (jak gornik).
function D.zbytCiezki()
  local S = D.stan
  if not S.aktywny or S.czekam ~= "wez" then return false end
  S.zaCiezkich = S.zaCiezkich + 1
  local f = rawget(_G, "deleteLine")
  if type(f) == "function" then f() end
  return true
end

-- "Bierzesz cztery drewniane bale." (z ziemi - bez " z ...")
function D.wziete(co)
  if najemnika() then return false end
  local S = D.stan
  if not S.aktywny or S.czekam ~= "wez" then return false end
  local ile = wl.lup.ilosc(txt.clean(co or ""))
  S.wRekach = tonumber(ile) or 1
  return odebrane("wez", function() D.wyslijCzekaj(D.KOMENDY.wloz, "wloz") end)
end

-- "Wez co?" - nic nie lezy.
function D.wezCo()
  return odebrane("wez", D.poZbieraniu)
end

-- "Wkladasz cztery drewniane bale do prostego drewnianego wozu ..."
function D.wlozone(co, doCzego)
  if najemnika() then return false end
  local S = D.stan
  if not S.aktywny or S.czekam ~= "wloz" then return false end
  if not nazwaN(doCzego):find("woz", 1, true) then return false end
  local ile = tonumber((wl.lup.ilosc(txt.clean(co or "")))) or 1
  S.doWozu = S.doWozu + ile
  if S.tutaj then S.tutaj.doWozu = S.tutaj.doWozu + ile end
  D.licznik.doWozu = D.licznik.doWozu + ile
  S.doZebrania = math.max(S.doZebrania - ile, 0)
  zdarzenie("do wozu: " .. ile .. (S.zaCiezkich > 0 and (", na ziemi jeszcze " .. S.zaCiezkich) or ""))
  -- Zostaly bale na ziemi (linie "zbyt ciezki") - po nastepne.
  if S.zaCiezkich > 0 then return odebrane("wloz", D.zbieraj) end
  return odebrane("wloz", D.poZbieraniu)
end

-- "Wloz co do czego?" - po "Bierzesz" to znaczy: nie ma tu wozu.
function D.wlozCo()
  local S = D.stan
  if not S.aktywny or S.czekam ~= "wloz" then return false end
  odebrane("wloz")
  return D.zatrzymaj("nie ma tu wozu - bale (" .. S.wRekach .. ") zostaly przy Tobie")
end

function D.poZbieraniu()
  local S = D.stan
  if not S.aktywny then return false end
  S.doZebrania = 0
  return D.zetnij()
end

-- ===========================================================================
-- Koniec lokacji: tutaj - stop; las - na woz i dalej
-- ===========================================================================

function D.lokacjaWycieta()
  local S = D.stan
  if not S.aktywny then return false end
  D.skasuj("scinanie")
  local T = S.tutaj or { id = "", nazwa = "", drzew = 0, bali = 0, doWozu = 0 }
  if T.id ~= "" then
    local w = lokacjeDb:jeden{ id = T.id }
    lokacjeDb:zapisz{
      id = T.id, nazwa = T.nazwa, obszar = T.obszar or "", kiedy = D.teraz(),
      drzew = (w and tonumber(w.drzew) or 0) + T.drzew,
      bali = (w and tonumber(w.bali) or 0) + T.doWozu,
      wizyt = (w and tonumber(w.wizyt) or 0) + 1,
    }
  end
  local opis = (T.nazwa ~= "" and T.nazwa or "tu") .. ": " .. T.drzew .. " drzew, " .. T.doWozu .. " bali do wozu"
  zdarzenie("wycieta: " .. opis)
  if not S.las then
    return D.zatrzymaj("tu nie ma juz drzew (" .. opis .. ")", true)
  end
  info(opis .. " - jade dalej")
  S.faza = "wsiadanie"
  if naWozie() then return D.jedzDalej() end
  return D.wyslijCzekaj(D.KOMENDY.wejdz, "wsiadanie")
end

-- "Wchodzisz na prosty drewniany woz."
function D.wsiadl()
  return odebrane("wsiadanie", D.jedzDalej)
end

-- "Erm... Slucham?" na "wejdz na woz" - wozu tu nie ma.
function D.niezrozumiane()
  local S = D.stan
  if not S.aktywny or S.czekam ~= "wsiadanie" then return false end
  odebrane("wsiadanie")
  return D.zatrzymaj("nie moge wsiasc na woz (Erm... Slucham?) - nie ma go tu?")
end

function D.jedzDalej()
  local S = D.stan
  if not S.aktywny then return false end
  local L = lazik()
  if not (L and L.stan.aktywny) then
    return D.zatrzymaj("lazik nie jedzie - drwal start jeszcze raz")
  end
  S.faza = "jazda"
  return L.dalej("wycieta - jade dalej")
end

-- ===========================================================================
-- Zmeczenie, narzedzie, walka, zdrowie
-- ===========================================================================

-- "Jestes zbyt zmeczony by obciosywac drzewa." (i pewnie "... scinac drzewa")
function D.zmeczony()
  local S = D.stan
  if not S.aktywny then return false end
  local czekam = S.czekam
  if czekam ~= "ociosaj" and czekam ~= "zetnij-start" then return false end
  D.skasuj("czekaj"); D.skasuj("scinanie")
  S.czekam = nil
  local dalej = czekam == "ociosaj" and D.ociosuj or D.zetnij
  if not S.zmeczenie then
    S.zmeczenie = { od = D.teraz() }
    D.licznik.zmeczen = D.licznik.zmeczen + 1
    uwaga("zmeczony - odpoczywam (probuje co " .. D.ZMECZENIE_S .. " s, wypoczety wznowi od razu)")
  end
  S.zmeczenie.dalej = dalej
  S.faza = "odpoczynek"
  if D.teraz() - S.zmeczenie.od >= D.ZMECZENIE_MAX_S then
    return D.zatrzymaj("zmeczony od " .. math.floor(D.ZMECZENIE_MAX_S / 60) .. " min")
  end
  D.zaplanuj("krok", D.ZMECZENIE_S, D.poOdpoczynku)
  return true
end

function D.poOdpoczynku()
  local S = D.stan
  if not S.aktywny or S.faza ~= "odpoczynek" or not S.zmeczenie then return false end
  local dalej = S.zmeczenie.dalej
  D.skasuj("krok")
  zdarzenie("po odpoczynku")
  return dalej()
end

-- Wypoczety (GMCP) - wznawiamy od razu; zmeczenie zostaje "trwajace" do
-- pierwszej udanej odpowiedzi (zerujemy je w D.poOdpoczynku tylko przez faze).
function D.witalne(v)
  if type(v) ~= "table" then return false end
  local ja = v.self
  if ja ~= nil and not (ja == 1 or ja == true or ja == "1") then return false end
  local S = D.stan
  local hp, zm = tonumber(v.Hp), tonumber(v.Fatigue)
  if hp and hp <= D.HP_STOP and S.aktywny then
    return D.zatrzymaj("malo zdrowia (" .. hp .. "/13)")
  end
  if zm and zm >= D.ODPOCZETY and S.aktywny and S.faza == "odpoczynek" then
    uwaga("wypoczety (" .. zm .. "/9) - wracam do roboty")
    S.zmeczenie.od = D.teraz()
    return D.poOdpoczynku()
  end
  return false
end

-- "Musisz miec odpowiednie narzedzie by obciosywac drzewa."
function D.brakNarzedzia(co)
  local S = D.stan
  if not S.aktywny then return false end
  return D.zatrzymaj("nie masz narzedzia w rekach (" .. txt.clean(co or "") .. ") - dobadz oskarda albo topora")
end

function D.tepe(co)
  D.licznik.tepe = D.licznik.tepe + 1
  local S = D.stan
  if S.aktywny and not S.tepeMowione then
    S.tepeMowione = true
    uwaga(txt.clean(co or "narzedzie") .. " sie tepi - naostrz u kowala")
  end
  return true
end

function D.walka(linia)
  local S = D.stan
  if not S.aktywny then return false end
  return D.zatrzymaj("walka: " .. txt.clean(linia or ""))
end

-- ===========================================================================
-- Tryb dla lazika ("drwal start")
-- ===========================================================================

-- Lokacje, w ktorych nie scinamy: nie las (rodzaj z GMCP, a bez rodzaju -
-- nazwa bez "las") i wyciete niedawno. Lazik je przejezdza.
function D.juzTu(id, m)
  m = type(m) == "table" and m or {}
  local rodzaj = tonumber(m.rodzaj)
  if rodzaj and rodzaj >= 0 then
    if rodzaj ~= D.RODZAJ_LAS then return "nie las - przejezdzam" end
  elseif not nazwaN(m.nazwa):find("las", 1, true) then
    return "nie las (" .. tostring(m.nazwa or "?") .. ") - przejezdzam"
  end
  local w = lokacjeDb:jeden{ id = tostring(id) }
  local kiedy = w and tonumber(w.kiedy) or 0
  if kiedy > 0 and D.ust.odstep > 0 and (D.teraz() - kiedy) < D.ust.odstep * 60 then
    return "wycieta " .. math.floor((D.teraz() - kiedy) / 60) .. " min temu - przejezdzam"
  end
  return nil
end

function D.poStopieLazika(powod)
  if not D.stan.aktywny then return end
  local p = tostring(powod or "")
  if p:find("przeszukalem", 1, true) then
    return D.zatrzymaj("przejechalem caly las w zasiegu ("
                       .. (D.ust.zasieg > 0 and (D.ust.zasieg .. " krokow od startu") or "bez limitu")
                       .. ") - wiecej drzew do sciecia nie ma", true)
  end
  D.zatrzymaj("lazik: " .. p)
end

function D.pomin()
  local S = D.stan
  if not S.aktywny then return false end
  D.skasuj("czekaj"); D.skasuj("krok"); D.skasuj("scinanie")
  S.czekam = nil
  info("pomijam te lokacje")
  return D.lokacjaWycieta()
end

D.trybLazika = {
  nazwa = "drwal",
  ust = {},
  wLokacji = function() return D.wLokacji() end,
  -- walka: lazik staje (ust.powalce = false), a jego zaczep stop zatrzymuje nas
  walka = function() return false end,
  juzTu = function(id, m) return D.juzTu(id, m) end,
  stop = function(powod) return D.poStopieLazika(powod) end,
  pomin = function() return D.pomin() end,
}

-- Teren lazika zostaje (las jest terenem), "obszar" i "zasieg" z ustawien
-- drwala, odstep lazika 0 - o powrotach decyduje D.juzTu. Walka = stop.
function D.odswiezTryb()
  D.trybLazika.ust = {
    teren = true,
    obszar = D.ust.obszar,
    zasieg = D.ust.zasieg,
    odstep = 0,
    hp = D.HP_STOP,
    powalce = false,
  }
end
odczytajUstawienia()
D.odswiezTryb()

-- ===========================================================================
-- Triggery
-- ===========================================================================
-- Nie-obserwatorzy: odpowiedzi, po ktorych maszyna wysyla nastepna komende.
-- Zaden AKTYWNY element starego zestawu tych linii nie lapie (sprawdzone
-- 07.10.2026 pythonowym re na modules/legacy/conflicts.lua). Linie wspolne
-- z gornikiem ("Bierzesz", "Wkladasz", "Wez co?") kazdy modul czyta sam -
-- dziala tylko ten, ktory na nie czeka.

local function trigger(spec)
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end
local function linia() return rawget(_G, "line") or "" end

trigger{
  path = "/nowe/drwal/scinanie-start", name = "drwal-scinanie-start", active = true,
  patterns = { { "regex", "^[> ]*Ujmujesz mocno swoj (.+), po czym stajesz w odpowiedniej pozycji przy drzewie i zabierasz sie do pracy\\.$" } },
  sample = "Ujmujesz mocno swoj stalowy dlugi oskard, po czym stajesz w odpowiedniej pozycji przy drzewie i zabierasz sie do pracy.",
  code = function() D.scinanieStart() end,
}
trigger{
  path = "/nowe/drwal/uderzenie", name = "drwal-uderzenie", active = true, obserwator = true,
  -- bez kotwicy: gra skleja uderzenia ze soba i z innymi zdaniami (log 10:32)
  patterns = {
    { "regex", "w pien drzewa\\." },
    { "regex", "rabiesz w drzewo, utwierdzajac w nim ostrze" },
  },
  sample = "Mocnym cieciem swojego stalowego dlugiego oskarda rabiesz w pien drzewa.",
  code = function() D.uderzenie() end,
}
trigger{
  path = "/nowe/drwal/pada", name = "drwal-pada", active = true,
  -- bez kotwic: doklejone do uderzenia i z ogonem "(skrypty): Nieprawidlowy alias."
  patterns = { { "regex", "Drzewo przechyla sie coraz bardziej, po czym nagle z przerazliwym trzaskiem pada na ziemie\\." } },
  sample = "Drzewo przechyla sie coraz bardziej, po czym nagle z przerazliwym trzaskiem pada na ziemie.",
  code = function() D.drzewoPada() end,
}
trigger{
  path = "/nowe/drwal/brak-drzewa", name = "drwal-brak-drzewa", active = true,
  patterns = { { "regex", "^[> ]*Nie widzisz takiego drzewa w okolicy\\.$" } },
  sample = "Nie widzisz takiego drzewa w okolicy.",
  code = function() D.brakDrzewa() end,
}
trigger{
  path = "/nowe/drwal/obciosane", name = "drwal-obciosane", active = true,
  -- bez kotwicy na poczatku: "Gdzies wsrod nitek ... trzask. Uzywajac swego ..."
  patterns = { { "regex", "Uzywajac swego (.+) udaje ci sie obciosac ([^.]+)\\." } },
  sample = "Uzywajac swego stalowego dlugiego oskarda udaje ci sie obciosac wielka sosne.",
  code = function() D.obciosane(matches[3]) end,
}
trigger{
  path = "/nowe/drwal/ociosane", name = "drwal-ociosane", active = true,
  patterns = { { "regex", "^[> ]*Nie mozesz juz bardziej obciosac tego drzewa\\.$" } },
  sample = "Nie mozesz juz bardziej obciosac tego drzewa.",
  code = function() D.ociosane() end,
}
trigger{
  path = "/nowe/drwal/zmeczony", name = "drwal-zmeczony", active = true,
  patterns = { { "regex", "^[> ]*Jestes zbyt zmeczony by (.+)\\.$" } },
  sample = "Jestes zbyt zmeczony by obciosywac drzewa.",
  code = function() D.zmeczony() end,
}
trigger{
  path = "/nowe/drwal/narzedzie", name = "drwal-narzedzie", active = true,
  patterns = { { "regex", "^[> ]*Musisz miec odpowiednie narzedzie by (.+)\\.$" } },
  sample = "Musisz miec odpowiednie narzedzie by obciosywac drzewa.",
  code = function() D.brakNarzedzia(matches[2]) end,
}
trigger{
  path = "/nowe/drwal/bierzesz", name = "drwal-bierzesz", active = true,
  -- z ziemi: linia konczy sie na balach (z wozu ma jeszcze " z ... wozu ...")
  patterns = { { "regex", "^[> ]*Bierzesz ([^.]*drewnian[a-z]* bal[a-z]*)\\.$" } },
  sample = "Bierzesz cztery drewniane bale.",
  code = function() D.wziete(matches[2]) end,
}
trigger{
  path = "/nowe/drwal/wkladasz", name = "drwal-wkladasz", active = true,
  patterns = { { "regex", "^[> ]*Wkladasz ([^.]*drewnian[a-z]* bal[a-z]*) do (.+)\\.$" } },
  sample = "Wkladasz cztery drewniane bale do prostego drewnianego wozu zaprzegnietego w wlochatego krepego kuca.",
  code = function() D.wlozone(matches[2], matches[3]) end,
}
trigger{
  path = "/nowe/drwal/wez-co", name = "drwal-wez-co", active = true,
  patterns = { { "regex", "^[> ]*Wez co\\?$" } },
  sample = "Wez co?",
  code = function() D.wezCo() end,
}
trigger{
  path = "/nowe/drwal/wloz-co", name = "drwal-wloz-co", active = true,
  patterns = { { "regex", "^[> ]*Wloz co do czego\\?$" } },
  sample = "Wloz co do czego?",
  code = function() D.wlozCo() end,
}
trigger{
  path = "/nowe/drwal/schodzisz", name = "drwal-schodzisz", active = true,
  patterns = { { "regex", "^[> ]*Schodzisz z (.+wozu)\\.$" } },
  sample = "Schodzisz z prostego drewnianego wozu.",
  code = function() D.zszedl() end,
}
trigger{
  path = "/nowe/drwal/wchodzisz", name = "drwal-wchodzisz", active = true,
  patterns = { { "regex", "^[> ]*Wchodzisz na (.+woz)\\.$" } },
  sample = "Wchodzisz na prosty drewniany woz.",
  code = function() D.wsiadl() end,
}
trigger{
  path = "/nowe/drwal/slucham", name = "drwal-slucham", active = true,
  patterns = { { "regex", "^[> ]*Erm\\.\\.\\. Slucham\\?$" } },
  sample = "Erm... Slucham?",
  code = function() D.niezrozumiane() end,
}
-- Ponizsze tylko licza i dopowiadaja stan - obserwatory.
trigger{
  path = "/nowe/drwal/zbyt-ciezki", name = "drwal-zbyt-ciezki", active = true, obserwator = true,
  -- bez kotwicy: gra wcina te linie tabulatorem
  patterns = { { "regex", "Drewniany bal jest zbyt ciezki abys mogl go uniesc\\.$" } },
  sample = "\tDrewniany bal jest zbyt ciezki abys mogl go uniesc.",
  code = function() D.zbytCiezki() end,
}
trigger{
  path = "/nowe/drwal/zajety", name = "drwal-zajety", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*W tej chwili wykonujesz inna czynnosc\\. Przerwij ja by moc zrobic to, co chcesz\\.$" } },
  sample = "W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.",
  code = function() D.zajety() end,
}
trigger{
  path = "/nowe/drwal/stepil", name = "drwal-stepil", active = true, obserwator = true,
  -- bez kotwicy: doklejone do uderzenia ("Wiory ... na ziemie. Zauwazasz, ze ...")
  patterns = { { "regex", "Zauwazasz, ze twoj (.+) wyraznie sie stepil\\." } },
  sample = "Zauwazasz, ze twoj stalowy dlugi oskard wyraznie sie stepil.",
  code = function() D.tepe(matches[2]) end,
}
trigger{
  path = "/nowe/drwal/walka", name = "drwal-walka", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*[A-Z].+ atakuje cie!$" },
    { "regex", "^[> ]*[A-Z].+ przebija sie przez twoja obrone!$" },
    { "regex", "^[> ]*Koncentrujesz sie na walce z .+\\.$" },
    { "regex", "^[> ]*Wpadasz w panike!$" },
  },
  sample = "Agresywny szary wilk atakuje cie!",
  code = function() D.walka(linia()) end,
}

-- ===========================================================================
-- Karta, diagnostyka, komendy
-- ===========================================================================

local function wiersz(etykieta, wartosc)
  W.wiersz(etykieta, W.skroc(tostring(wartosc or ""), W.WNETRZE - 16))
end

function D.najlepszeLokacje(ile)
  local lista = lokacjeDb:wszystko()
  table.sort(lista, function(a, b) return (tonumber(a.bali) or 0) > (tonumber(b.bali) or 0) end)
  local out = {}
  for i = 1, math.min(ile or 5, #lista) do out[#out + 1] = lista[i] end
  return out
end

function D.pokaz()
  local S = D.stan
  W.naglowek("DRWAL", S.aktywny and ("pracuje: " .. S.faza) or "stoi")
  W.pusta()
  local T = D.lokacja()
  wiersz("tutaj", (T.nazwa ~= "" and T.nazwa or "?") .. (T.obszar ~= "" and (" (" .. T.obszar .. ")") or ""))
  if S.aktywny then
    wiersz("ten przebieg", S.drzew .. " drzew, " .. S.bali .. " bali, " .. S.doWozu .. " do wozu"
           .. (S.las and (", lokacji " .. S.lokacji) or ""))
  end
  W.przegroda()
  local L = D.licznik
  wiersz("ta sesja", L.drzew .. " drzew, " .. L.bali .. " bali, " .. L.doWozu .. " do wozu, "
         .. L.lokacji .. " lokacji")
  if L.zmeczen > 0 or L.tepe > 0 then
    wiersz("przerwy", L.zmeczen .. "x zmeczenie, " .. L.tepe .. "x tepe narzedzie")
  end
  wiersz("ustawienia", "zasieg " .. (D.ust.zasieg > 0 and D.ust.zasieg or "bez limitu")
         .. ", odstep " .. D.ust.odstep .. " min, obszar " .. (D.ust.obszar and "startu" or "dowolny"))
  local naj = D.najlepszeLokacje(3)
  if #naj > 0 then
    W.przegroda()
    for _, w in ipairs(naj) do
      wiersz(W.skroc(tostring(w.nazwa ~= "" and w.nazwa or w.id), 14),
             (tonumber(w.drzew) or 0) .. " drzew, " .. (tonumber(w.bali) or 0) .. " bali, "
             .. (tonumber(w.wizyt) or 0) .. "x" .. ((tonumber(w.kiedy) or 0) > 0
             and (", ostatnio " .. os.date("%d.%m %H:%M", tonumber(w.kiedy))) or ""))
    end
  end
  W.przegroda()
  local function komenda(t)
    W.linia(W.k("komenda") .. t .. "<reset>", W.dlugosc(t))
  end
  komenda("drwal tutaj          - ta lokacja, do ostatniego drzewa")
  komenda("drwal start [kier]   - las: lokacja po lokacji, z wozem")
  komenda("drwal stop (F9)      - stoj")
  W.pusta()
  W.akapit("Woz musi stac przy Tobie (bale ida do wozu). Do nastepnej lokacji jade "
           .. "na wozie - kuc ciagnie go sam. Las, ktory juz wycialem, omijam przez "
           .. D.ust.odstep .. " min (drwal odstep).", 2)
  W.stopka()
end

function D.diagnostyka()
  local S = D.stan
  W.naglowek("WL DRWAL", S.aktywny and "aktywny" or "stoi")
  wiersz("faza", S.faza .. (S.czekam and (" / czekam: " .. S.czekam) or "") .. (S.las and " [las]" or ""))
  local T = D.lokacja()
  wiersz("lokacja", (T.nazwa ~= "" and T.nazwa or "?") .. " [" .. T.id .. "]")
  wiersz("do zebrania", S.doZebrania .. ", za ciezkich: " .. S.zaCiezkich .. ", na wozie: " .. tostring(naWozie()))
  wiersz("timery", table.concat(D.timery(), ", "))
  W.przegroda()
  for i = math.max(#D.zdarzenia - 11, 1), #D.zdarzenia do W.akapit(D.zdarzenia[i], 0) end
  W.stopka()
end

wl.komenda{
  komenda = "drwal", regex = "^drwal$", sample = "drwal", grupa = "drwal",
  opis = "automatyczny drwal: scina, ociosuje, bale do wozu; karta i liczniki",
  podkomendy = {
    { "drwal tutaj", "tylko ta lokacja: scina drzewo po drzewie, ociosuje, bale do wozu" },
    { "drwal start [kierunek]", "las: gdy drzew zabraknie, jedzie wozem do nastepnej lokacji (lazik)" },
    { "drwal stop", "zatrzymuje (F9 tez)" },
    { "drwal zasieg [n]", "ile krokow od startu wolno odjechac (0 = bez limitu)" },
    { "drwal odstep [min]", "lokacje wyciete niedawniej - przejezdzam" },
    { "drwal obszar wl|wyl", "trzymaj sie obszaru startu" },
  },
  code = function() D.pokaz() end,
}
local function podkomenda(slowo, regex, sample, fn)
  wl.komenda{
    komenda = "drwal " .. slowo, regex = regex, sample = sample,
    grupa = "drwal", ukryta = true, opis = "podkomenda 'drwal' (w spisie pod 'drwal')", code = fn,
  }
end
podkomenda("tutaj", "^drwal tutaj$", "drwal tutaj", function() D.start() end)
podkomenda("start", "^drwal start$", "drwal start", function() D.start{ las = true } end)
podkomenda("start [kierunek]", "^drwal start (\\S+)$", "drwal start e", function()
  D.start{ las = true, kierunek = matches[2] }
end)
podkomenda("stop", "^drwal stop$", "drwal stop", function() D.stop() end)
podkomenda("zasieg [n]", "^drwal zasieg (\\d+)$", "drwal zasieg 6", function()
  D.ustaw("zasieg", tonumber(matches[2]) or D.DOMYSLNE.zasieg)
  dobrze("zasieg: " .. (D.ust.zasieg > 0 and (D.ust.zasieg .. " krokow od startu") or "bez limitu"))
end)
podkomenda("odstep [min]", "^drwal odstep (\\d+)$", "drwal odstep 120", function()
  D.ustaw("odstep", tonumber(matches[2]) or D.DOMYSLNE.odstep)
  dobrze("odstep: lokacje wyciete w ciagu " .. D.ust.odstep .. " min przejezdzam")
end)
podkomenda("obszar wl|wyl", "^drwal obszar (wl|wyl)$", "drwal obszar wl", function()
  D.ustaw("obszar", matches[2] == "wl")
  dobrze("obszar: " .. (D.ust.obszar and "trzymam sie obszaru startu" or "dowolny"))
end)
wl.komenda{
  komenda = "wl drwal", regex = "^wl drwal$", sample = "wl drwal", grupa = "diagnostyka",
  opis = "drwal od srodka: faza, czekanie, timery, ostatnie zdarzenia",
  code = function() D.diagnostyka() end,
}

-- ===========================================================================
-- GMCP
-- ===========================================================================

local rejestruj = rawget(_G, "registerAnonymousEventHandler")
if type(rejestruj) == "function" then
  wl.remember("handlers", rejestruj("gmcp.Char.Vitals", function()
    local g = rawget(_G, "gmcp")
    local v = g and g.Char and g.Char.Vitals
    if type(v) == "table" then D.witalne(v) end
  end))
end

end
