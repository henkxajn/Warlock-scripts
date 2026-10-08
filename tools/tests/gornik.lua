-- Test automatycznego gornika (modules/gornik.lua) na SYMULOWANYM swiecie.
--
-- Swiat odtwarza kopalnie cyny i miedzi na stoku Samotnej Gory z logu
-- 2026-10-07#10-32-27: stok z wozem ("Strome, skaliste zbocze Samotnej Gory",
-- obszar "Gory, Zbocza"), wejscie ("Kopalnia w stokach Ereboru", stale,
-- wyjscie "gora"), chodnik ("Przodek gorniczy pod Ereborem" - ostatni ma
-- tylko "wschod"). Serwer odpowiada Z OPOZNIENIEM (jak gra) liniami
-- przepisanymi z logu; GMCP jak w paczce: Room.Info (id, obszar, idprev)
-- i Room.Glance (nazwa, wyjscia).
--
-- CO SPRAWDZA
--   1. rozpoznawanie rud po odmianie, rozbior "Masz przy sobie", kopalnia po
--      lokacji z GMCP (przed / wejscie / chodnik);
--   2. nauka komendy wejscia z recznego wejscia (sysDataSendRequest);
--   3. pelny cykl x2: bale z wozu, podpora (gwozdzie z plecaka), kucie do
--      przebicia, wez rudy, powrot, ruda do wozu, limit scian;
--   4. w trakcie kucia NIC nie idzie do gry; "Przestajesz kuc" i cisza = kuj
--      dalej; ruda zostawiona po drodze podnoszona w drodze powrotnej;
--   5. stopy: pusty woz, za malo bali, brak gwozdzi, brak oskarda, walka,
--      zdrowie, kucie staje, nieznana lokacja;
--   6. gornik raz / /gs, podpora juz stoi, "Ustaw co?" = po bale, lokacja
--      stala bez podpory, gornik nowa + nauka nowej kopalni, uspienie starego
--      skryptu "Gornik", karty;
--   7. z pierwszego dnia w grze (log 2026-10-07#20-40-24): CIEMNY przodek
--      (GMCP bez wyjsc - na pamiec, odmowa gry = sciana), rudy po ciemku bez
--      drugiego przymiotnika, "Tam juz przeciez jest wykopane przejscie!",
--      wegiel w rekach przy kopalni cyny (odklada wszystko, co niesie),
--      ile bali zostalo w wozie (linie "zbyt ciezki" schowane).

local BASE = "e:/programy/Warlock-scripts"
local failures = {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end
local function rowne(a, b, msg)
  ok(a == b, msg .. "  (dostalem: " .. string.format("%q", tostring(a)) .. ")")
end

-- --- zaslepki ---------------------------------------------------------------
local wypisane = {}
function cecho(s) wypisane[#wypisane + 1] = tostring(s) end
function echo(s) wypisane[#wypisane + 1] = tostring(s) end
function selectCurrentLine() end
function setFgColor() end
function resetFormat() end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempTrigger", "tempBeginOfLineTrigger", "tempExactMatchTrigger",
                     "tempComplexRegexTrigger", "tempRegexTrigger", "tempKey" }) do _G[n] = newId end
local handlery = {}
function registerAnonymousEventHandler(ev, fn)
  handlery[ev] = handlery[ev] or {}
  table.insert(handlery[ev], fn)
  return newId()
end
local function zdarzenieGmcp(ev, ...)
  for _, fn in ipairs(handlery[ev] or {}) do fn(ev, ...) end
end
local zegar = 0
local timery = {}
function tempTimer(s, fn) local id = newId(); timery[#timery + 1] = { id = id, kiedy = zegar + s, fn = fn } return id end
function killTimer(nazwa)
  assert(type(nazwa) == "string", "killTimer: ID jako STRING (CoreMudlet.lua 4.19.1), dostalem " .. type(nazwa))
  for i = #timery, 1, -1 do
    if tostring(timery[i].id) == tostring(nazwa) then table.remove(timery, i); return true end
  end
  return false
end
local function tyknij(dt)
  local cel = zegar + (dt or 0)
  while true do
    table.sort(timery, function(a, b) if a.kiedy == b.kiedy then return a.id < b.id end return a.kiedy < b.kiedy end)
    local t = timery[1]
    if not t or t.kiedy > cel then break end
    table.remove(timery, 1)
    zegar = t.kiedy
    t.fn()
  end
  zegar = cel
end
local aliasy = {}
function tempAlias(regex, kod) aliasy[regex] = kod return newId() end
local zabiteAliasy = {}
function killAlias(id) zabiteAliasy[#zabiteAliasy + 1] = id return true end
for _, n in ipairs({ "killTrigger", "killKey", "killAnonymousEventHandler",
                     "disableTrigger" }) do _G[n] = function() return true end end
local skasowane = 0
function deleteLine() skasowane = skasowane + 1 return true end

-- Stary skrypt "Gornik" z profilu (jak w modules/legacy/user/scripts/gornik.lua):
-- alias /gs zalozony przez tempAlias i stop(silent).
local staryStop = 0
_G.Gornik = { rt = { alias_gs = 4242 }, stop = function(self, cicho) staryStop = staryStop + 1 end }

-- --- swiat ------------------------------------------------------------------
local wyslane = {}
local SW
local linia            -- niżej

-- Dwie kopalnie z logow 07.10.2026: cyny i miedzi (#10-32-27) i wegla (#11-49-53).
local KOPALNIE_SW = {
  cyna = { przed = "Z1", wejscie = "K0", pref = "P", chodnikNazwa = "Przodek gorniczy pod Ereborem",
           chodnikObszar = "Erebor, Podziemia", rudy = { "miedz", "cyna" },
           wezRude = "wez rudy", wlozRude = "wloz rudy do wozu", komendaWejscia = "wejdz do kopalni",
           wchodzisz = "Wchodzisz do starej kopalni w stoku Samotnej Gory." },
  -- wejscie wyjsciem nazwanym "kopalnia"; "wez rudy" -> "Wez co?" (fiz. 1533)
  wegiel = { przed = "PL", wejscie = "KW", pref = "C", chodnikNazwa = "Korytarz w podziemiach Ereboru",
             chodnikObszar = "Erebor-Guldur", rudy = { "wegiel" },
             wezRude = "wez wegle", wlozRude = "wloz wegle do wozu", komendaWejscia = "kopalnia" },
}

local function nowySwiat(wariant)
  local cfg = KOPALNIE_SW[wariant or "cyna"]
  SW = {
    cfg = cfg,
    pokoje = {
      Z1 = { nazwa = "Strome, skaliste zbocze Samotnej Gory", obszar = "Gory, Zbocza",
             wyjscia = { "poludniowy-wschod", "poludnie" }, woz = cfg.przed == "Z1" },
      Z2 = { nazwa = "Strome, skaliste zbocze Samotnej Gory", obszar = "Gory, Zbocza",
             wyjscia = { "polnoc", "poludnie" } },
      K0 = { nazwa = "Kopalnia w stokach Ereboru", obszar = "Erebor, Podziemia", wyjscia = { "gora" } },
      PL = { nazwa = "Kamienista polana w cieniu Gor Mirkwoodu", obszar = "Gory, Polany",
             wyjscia = { "poludniowy-wschod", "kopalnia" }, woz = cfg.przed == "PL" },
      KW = { nazwa = "Stara kopalnia wegla", obszar = "Erebor-Guldur", wyjscia = { "gora" } },
    },
    chodnik = {},                  -- id kolejnych przodkow: P1, P2...
    gracz = { pokoj = cfg.przed, bale = 0, gwozdzieRece = 0, gwozdziePlecak = 50, rudy = {},
              narzedzie = "oburacz stalowy dlugi oskard", hp = 13 },
    woz = { bale = 9, rudy = {} },
    podloga = {},                  -- [id] = { cyna, miedz, gruz }
    podpory = {},                  -- [id] = { stemple, gotowa }
    kucie = nil, pokolenie = 0,
    komendaWejscia = cfg.komendaWejscia,
    zablokuj = nil,                -- kierunek, na ktory serwer powie "Nie widzisz zadnego wyjscia" 
    MAKS_BALI = 3,
    uderzenNaSciane = 6,           -- w logu 26-33; tu mniej, zeby test byl krotki
    przerwij = false,              -- czy w trakcie kucia wpasc z "Przestajesz kuc sciane."
    milczKucie = false,            -- kucie urywa sie bez slowa
    wozPusty = false,
    ciemne = {},                   -- [id] = true: mrok, GMCP bez wyjsc (log 20:40)
    klamie = {},                   -- [id] = { wyjscia }: GMCP podaje inne wyjscia niz sa
    tekstPrzedGmcp = false,        -- kolejnosc: linie lokacji przed Room.Info
  }
end

local function kopia(t) local o = {} for i, v in ipairs(t) do o[i] = v end return o end

local LICZ = { [2] = "dwie", [3] = "trzy", [4] = "cztery", [5] = "piec", [6] = "szesc", [7] = "siedem",
               [8] = "osiem", [9] = "dziewiec" }
local FORMY = {   -- biernik / mianownik, jak w logu
  cyna  = { b1 = "matowa szara skale", m1 = "matowa szara skala", m24 = "matowe szare skaly", m5 = "matowych szarych skal" },
  miedz = { b1 = "ciemna czerwona skale", m1 = "ciemna czerwona skala", m24 = "ciemne czerwone skaly", m5 = "ciemnych czerwonych skal" },
  wegiel = { b1 = "smolisty wegiel", m1 = "smolisty wegiel", m24 = "smoliste wegle", m5 = "smolistych wegli", dwa = "dwa" },
}
-- Po ciemku gra gubi drugi przymiotnik (log 20:40: "zauwazasz ciemna skale",
-- "Bierzesz trzy matowe skaly i siedem ciemnych skal.").
local FORMY_CIEMNO = {
  cyna  = { b1 = "matowa skale", m1 = "matowa skala", m24 = "matowe skaly", m5 = "matowych skal" },
  miedz = { b1 = "ciemna skale", m1 = "ciemna skala", m24 = "ciemne skaly", m5 = "ciemnych skal" },
}
local ciemnoTeraz = false
local function fraza(metal, n, mianownik)
  local f = (ciemnoTeraz and FORMY_CIEMNO[metal]) or FORMY[metal]
  if n == 1 then return mianownik and f.m1 or f.b1 end
  local licz = (n == 2 and f.dwa) or LICZ[n] or tostring(n)
  return licz .. " " .. (n <= 4 and f.m24 or f.m5)
end
local WSZYSTKIE_RUDY = { "miedz", "cyna", "wegiel" }
local function listaRud(rudy, mianownik, gruz)
  local czesci = {}
  for _, m in ipairs(WSZYSTKIE_RUDY) do
    if (rudy[m] or 0) > 0 then czesci[#czesci + 1] = fraza(m, rudy[m], mianownik) end
  end
  if gruz and gruz > 0 then
    table.insert(czesci, mianownik and 2 or 1, (LICZ[gruz] or tostring(gruz)) .. " piaskowych czarnych kamieni")
  end
  if #czesci == 0 then return nil end
  local t = czesci[1]
  for i = 2, #czesci do t = t .. (i == #czesci and " i " or ", ") .. czesci[i] end
  return t
end
local function balei(n)
  if n == 1 then return "drewniany bal" end
  return ({ [2] = "dwa", [3] = "trzy", [4] = "cztery" })[n] .. " drewniane bale"
end

local function pozniej(s, fn) tempTimer(s, fn) end

local function wyjsciaTekst(w)
  if #w == 1 then return "Jedyne widoczne wyjscie to: " .. w[1] .. "." end
  local slowo = ({ [2] = "dwa", [3] = "trzy", [4] = "cztery" })[#w] or tostring(#w)
  return "Sa tutaj " .. slowo .. " widoczne wyjscia: " .. table.concat(w, ", ", 1, #w - 1) .. " i " .. w[#w] .. "."
end

local function przejdz(doId)
  local z = SW.gracz.pokoj
  SW.gracz.pokoj = doId
  local p = SW.pokoje[doId]
  local ciemno = SW.ciemne[doId]
  local function gmcpLokacji()
    _G.gmcp = _G.gmcp or {}
    _G.gmcp.Room = _G.gmcp.Room or {}
    _G.gmcp.Room.Info = { id = doId, obszar = p.obszar, idprev = z }
    zdarzenieGmcp("gmcp.Room.Info")
    -- po ciemku GMCP nie podaje wyjsc (log 20:40: stop "nie widze drogi powrotnej")
    local wyj = SW.klamie[doId] or (ciemno and {} or p.wyjscia)
    _G.gmcp.Room.Glance = { id = doId, nazwa = p.nazwa, wyjscia = kopia(wyj) }
    zdarzenieGmcp("gmcp.Room.Glance")
  end
  local function tekst()
    if ciemno then
      linia("Panujacy mrok nie pozwala ci dokladnie okreslic gdzie sie znajdujesz.")
      linia("Zdaje ci sie ze nie ma stad wyjscia.")
      return
    end
    linia(p.nazwa .. ".")
    linia(wyjsciaTekst(p.wyjscia))
    local pod = SW.podloga[doId]
    if pod then
      local spis = listaRud(pod, true, pod.gruz)
      if spis then linia((spis:gsub("^%l", string.upper)) .. ".") end
    end
    if p.woz then linia("Prosty drewniany woz zaprzegniety w wlochatego krepego kuca.") end
  end
  if SW.tekstPrzedGmcp then tekst(); gmcpLokacji() else gmcpLokacji(); tekst() end
end

-- Gracz staje w lokacji i GMCP o tym mowi (po nowySwiat() modul pamieta
-- jeszcze poprzednia lokacje - jak w grze po teleporcie).
local function zacznijW(id)
  przejdz(id)
  tyknij(1)
end

local function nowyPrzodek(zId)
  local id = SW.cfg.pref .. (#SW.chodnik + 1)
  SW.chodnik[#SW.chodnik + 1] = id
  SW.pokoje[id] = { nazwa = SW.cfg.chodnikNazwa, obszar = SW.cfg.chodnikObszar, wyjscia = { "wschod" } }
  table.insert(SW.pokoje[zId].wyjscia, "zachod")
  return id
end

local function zachod(id)
  if id == SW.cfg.wejscie then return SW.chodnik[1] end
  for i, p in ipairs(SW.chodnik) do if p == id then return SW.chodnik[i + 1] end end
end
local function wschod(id)
  for i, p in ipairs(SW.chodnik) do if p == id then return SW.chodnik[i - 1] or SW.cfg.wejscie end end
end

local function kujDalej(gen)
  if not SW.kucie or SW.pokolenie ~= gen then return end
  local K = SW.kucie
  K.n = K.n + 1
  if SW.milczKucie and K.n == 3 then SW.kucie = nil return end
  linia("Kujesz stalowym dlugim oskardem sciane.")
  local pod = SW.podloga[K.pokoj] or { gruz = 0 }
  SW.podloga[K.pokoj] = pod
  pod.gruz = pod.gruz + 1
  if K.n == 2 or K.n == 4 then
    if K.pokoj ~= SW.cfg.wejscie then
      local m = K.n == 2 and SW.cfg.rudy[#SW.cfg.rudy] or SW.cfg.rudy[1]
      pod[m] = (pod[m] or 0) + 1
      ciemnoTeraz = SW.ciemne[K.pokoj] or false
      linia("Skala peka, rozsypujac sie. W powstalej stercie gruzu zauwazasz " .. fraza(m, 1) .. ".")
      ciemnoTeraz = false
    end
  end
  if K.n == 3 then linia("Drewniana podpora skrzypi.") end
  if K.n >= SW.uderzenNaSciane then
    SW.kucie = nil
    nowyPrzodek(K.pokoj)
    linia("Sciana peka. Korytarz przedluza sie na zachod.")
    return
  end
  pozniej(3, function() kujDalej(gen) end)
end

-- Serwer: odpowiedz na komende (z opoznieniem, jak gra).
local function serwer(c)
  local G0 = SW.gracz
  local tu = G0.pokoj
  if SW.kucie then
    -- kazda komenda w trakcie kucia je przerywa (log 07.10, fiz. 1891)
    SW.kucie = nil
    linia("Przestajesz kuc sciane.")
  end
  if c == "i" then
    if G0.narzedzie then linia("Trzymasz " .. G0.narzedzie .. ".") end
    local poz = {}
    if G0.bale > 0 then poz[#poz + 1] = balei(G0.bale) end
    if G0.gwozdzieRece > 0 then poz[#poz + 1] = G0.gwozdzieRece .. " metalowych gwozdzi" end
    if (G0.rudy.wegiel or 0) > 0 then poz[#poz + 1] = fraza("wegiel", G0.rudy.wegiel) end
    poz[#poz + 1] = "stalowy dlugi oskard"
    poz[#poz + 1] = "male pomarszczone jablko"
    local t = poz[1]
    for i = 2, #poz do t = t .. (i == #poz and " i " or ", ") .. poz[i] end
    linia("Masz przy sobie " .. t .. ".")
    return
  end
  if c == SW.komendaWejscia then
    if tu ~= SW.cfg.przed then linia("Gdzie chcesz wejsc?") return end
    if SW.cfg.wchodzisz then linia(SW.cfg.wchodzisz) end
    return przejdz(SW.cfg.wejscie)
  end
  -- "Nie widzisz zadnego wyjscia prowadzacego na wschod." (log 11-49-53, fiz. 1555)
  if c == SW.zablokuj then
    linia("Nie widzisz zadnego wyjscia prowadzacego na " .. (c == "w" and "zachod" or "wschod") .. ".")
    return
  end
  if c == "u" then
    if tu ~= SW.cfg.wejscie then linia("Nie widzisz zadnego wyjscia prowadzacego na gore.") return end
    return przejdz(SW.cfg.przed)
  end
  if c == "w" then
    local d = zachod(tu)
    if not d then linia("Nie widzisz zadnego wyjscia prowadzacego na zachod.") return end
    return przejdz(d)
  end
  if c == "e" then
    local d = wschod(tu)
    if not d then linia("Nie widzisz zadnego wyjscia prowadzacego na wschod.") return end
    return przejdz(d)
  end
  if c == "ustaw bal" then
    local P = SW.podpory[tu] or { stemple = 0, gotowa = false }
    SW.podpory[tu] = P
    if P.gotowa then linia("Tunel jest juz wystarczajaco dobrze zabezpieczony.") return end
    -- dwa stemple bez stropnicy (log 20:40: "Tunel jest podparty dwoma balami.")
    if P.stemple >= 2 then linia("Nie ustawisz wiekszej ilosci bali.") return end
    if G0.bale == 0 then linia("Ustaw co?") return end
    G0.bale = G0.bale - 1
    P.stemple = P.stemple + 1
    linia("Z trudem unosisz drewniany bal i opierasz go przy jednej ze scian.")
    return
  end
  if c == "wsun bal" then
    local P = SW.podpory[tu] or { stemple = 0, gotowa = false }
    if P.gotowa then linia("Tunel jest juz wystarczajaco dobrze zabezpieczony.") return end
    if G0.gwozdzieRece < 8 then linia("Aby zbic stemple, potrzebujesz jeszcze gwozdzi.") return end
    if G0.bale == 0 then linia("Wsun co?") return end
    linia("Zaczynasz prace nad zbijaniem calej podpory.")
    pozniej(2, function() linia("Zbijasz pierwszy bal, mocujac go do gornej belki.") end)
    pozniej(4, function() linia("Zbijasz drugi bal, mocujac go do gornej belki.") end)
    pozniej(6, function()
      G0.bale = G0.bale - 1
      G0.gwozdzieRece = G0.gwozdzieRece - 8
      P.gotowa = true
      SW.podpory[tu] = P
      linia("Oglednie przygladasz sie calosci, dobijasz mlotkiem kilka gwozdzi i konczysz prace nad podpora.")
    end)
    return
  end
  if c == "wez gwozdzie z plecaka" then
    if G0.gwozdziePlecak <= 0 then linia("Nie ma tu niczego takiego.") return end
    G0.gwozdzieRece = G0.gwozdzieRece + G0.gwozdziePlecak
    G0.gwozdziePlecak = 0
    linia("Bierzesz wiele metalowych gwozdzi z otwartego skorzanego mocnego plecaka.")
    return
  end
  if c == "kuj na zachod" then
    -- log 20:40 (recznie, po stopie w ciemnym przodku)
    if zachod(tu) then linia("Tam juz przeciez jest wykopane przejscie!") return end
    SW.pokolenie = SW.pokolenie + 1
    SW.kucie = { pokoj = tu, n = 0 }
    linia("Zaczynasz kuc na zachod.")
    local gen = SW.pokolenie
    pozniej(3, function() kujDalej(gen) end)
    return
  end
  if c == "wez rudy" or c == "wez wegle" then
    if c ~= SW.cfg.wezRude then linia("Wez co?") return end
    local pod = SW.podloga[tu]
    local rudy = {}
    if pod then for _, m in ipairs(SW.cfg.rudy) do rudy[m] = pod[m] or 0 end end
    ciemnoTeraz = SW.ciemne[tu] or false
    local t = listaRud(rudy, false)
    ciemnoTeraz = false
    if not t then linia("Wez co?") return end
    for m, n in pairs(rudy) do G0.rudy[m] = (G0.rudy[m] or 0) + n; pod[m] = 0 end
    linia("Bierzesz " .. t .. ".")
    return
  end
  if c == "wloz rudy do wozu" or c == "wloz wegle do wozu" then
    -- "rudy" to skaly; wegla nie bierze (log 20:40: "Wloz co do czego?" przy 13 weglach)
    if not SW.pokoje[tu].woz then linia("Wloz co do czego?") return end
    local metale = c == "wloz wegle do wozu" and { "wegiel" } or { "miedz", "cyna" }
    local co = {}
    for _, m in ipairs(metale) do if (G0.rudy[m] or 0) > 0 then co[m] = G0.rudy[m] end end
    local t = listaRud(co, false)
    if not t then linia("Wloz co do czego?") return end
    for m, n in pairs(co) do SW.woz.rudy[m] = (SW.woz.rudy[m] or 0) + n; G0.rudy[m] = nil end
    linia("Wkladasz " .. t .. " do prostego drewnianego wozu zaprzegnietego w wlochatego krepego kuca.")
    return
  end
  if c == "wez bale z wozu" then
    if not SW.pokoje[tu].woz or SW.wozPusty then linia("Wez co z czego?") return end
    local miejsca = math.max(SW.MAKS_BALI - G0.bale - ((G0.rudy.wegiel or 0) > 0 and 2 or 0), 0)
    local wezme = math.min(miejsca, SW.woz.bale)
    SW.woz.bale = SW.woz.bale - wezme
    for _ = 1, SW.woz.bale do linia("\tDrewniany bal jest zbyt ciezki abys mogl go uniesc.") end
    if wezme > 0 then
      G0.bale = G0.bale + wezme
      linia("Bierzesz " .. balei(wezme) .. " z prostego drewnianego wozu zaprzegnietego w wlochatego krepego kuca.")
    end
    return
  end
  if c == "zejdz z wozu" then linia("Schodzisz z prostego drewnianego wozu.") return end
  linia("Erm... Slucham?")
end

function send(c)
  c = tostring(c)
  wyslane[#wyslane + 1] = c
  zdarzenieGmcp("sysDataSendRequest", c)
  pozniej(0.05, function() serwer(c) end)
end
function expandAlias(c) send(c) end

assert(loadfile(BASE .. "/tools/tests/zaslepka_rex.lua"))()()
assert(loadfile(BASE .. "/tools/tests/zaslepka_db.lua"))()()

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
wl.stats = {}; wl.problems = {}; wl.loadId = 1
assert(loadfile(BASE .. "/modules/core.lua"))()(wl)
local zarejestrowane = {}
local prawdziwyTrigger = wl.trigger
wl.trigger = function(spec) zarejestrowane[#zarejestrowane + 1] = spec return prawdziwyTrigger(spec) end
wl.info = function() end
nowySwiat()
_G.gmcp = { Room = { Info = { id = "Z1", obszar = "Gory, Zbocza" },
                     Glance = { id = "Z1", nazwa = "Strome, skaliste zbocze Samotnej Gory",
                                wyjscia = { "poludniowy-wschod", "poludnie" } } } }
for _, m in ipairs({ "wspolne/narzedzia.lua", "wspolne/baza.lua", "wiedza/widok.lua", "wiedza/lup.lua",
                     "najemnik.lua", "kuc.lua", "gornik.lua" }) do
  assert(loadfile(BASE .. "/modules/" .. m))()(wl)
end
local G, W = wl.gornik, wl.widok
ok(G ~= nil, "modul wystawia wl.gornik")
G.teraz = function() return zegar end
G.zegar = function() return zegar end

local function tekstEkranu() return (table.concat(wypisane):gsub("<[^>]+>", "")) end
local function wyczysc() wypisane = {}; wyslane = {} end

local nieocenione = {}
linia = function(tekst)
  _G.line = tekst
  for _, t in ipairs(zarejestrowane) do
    for _, p in ipairs(t.patterns or {}) do
      local wynik = wl.pasuje("regex", p[2], tekst)
      if wynik == nil then nieocenione[t.name] = p[2] end
      if wynik == true then
        local m = rex_pcre.new(p[2]):match(tekst) or {}
        _G.matches = { tekst, unpack(m) }
        t.code()
        break
      end
    end
  end
  _G.matches = nil
end

local function komenda(tekst)
  for rx, kod in pairs(aliasy) do
    local m = rex_pcre.new(rx):match(tekst)
    if wl.pasuje("regex", rx, tekst) == true then
      _G.matches = { tekst, unpack(m or {}) }
      kod()
      _G.matches = nil
      return true
    end
  end
  return false
end

local function wyslaneZawiera(c)
  for _, x in ipairs(wyslane) do if x == c then return true end end
  return false
end
local function ileWyslanych(c)
  local n = 0
  for _, x in ipairs(wyslane) do if x == c then n = n + 1 end end
  return n
end
-- Kolejnosc komend (bez ruchu i "i") - do porownan.
local function rdzen(lista)
  local out = {}
  for _, x in ipairs(lista) do out[#out + 1] = x end
  return table.concat(out, " | ")
end

local erebor = (function()
  for _, k in ipairs(G.kopalnie()) do if k.klucz == "erebor-cyna-miedz" then return k end end
end)()

-- ===========================================================================
print("\n-- rejestracja i stary Gornik --")
-- ===========================================================================
local nazwy = {}
for _, t in ipairs(zarejestrowane) do nazwy[t.name] = t end
for _, n in ipairs({ "gornik-bierzesz", "gornik-wkladasz", "gornik-wloz-co", "gornik-wez-co", "gornik-schodzisz",
                     "gornik-stempel", "gornik-ustaw-co", "gornik-zabezpieczony", "gornik-gwozdzie",
                     "gornik-zbijanie", "gornik-podpora-gotowa", "gornik-kuc-start", "gornik-sciana-peka",
                     "gornik-przestajesz", "gornik-juz-wykopane", "gornik-stemple-stoja" }) do
  ok(nazwy[n] ~= nil and not nazwy[n].obserwator, n .. ": pcha maszyne - NIE obserwator")
end
for _, n in ipairs({ "gornik-zbijasz", "gornik-kujesz", "gornik-ruda", "gornik-za-malo", "gornik-umiejetnosc",
                     "gornik-skrzypi", "gornik-stepil", "gornik-zbyt-ciezki", "gornik-spis-lokacji",
                     "gornik-zajety", "gornik-przy-sobie", "gornik-trzymasz", "gornik-walka",
                     "gornik-brak-wyjscia", "gornik-ciemno" }) do
  ok(nazwy[n] ~= nil and nazwy[n].obserwator == true, n .. ": tylko czyta - obserwator")
end
for _, t in ipairs(zarejestrowane) do
  if t.name:find("^gornik%-") then
    rowne(wl.pasuje("regex", t.patterns[1][2], t.sample), true, t.name .. ": lapie wlasna probke")
  end
end
for _, rx in ipairs({ "^gornik$", "^gornik start$", "^gornik start (\\d+)$", "^gornik stop$", "^gornik raz$",
                      "^gornik raz (\\S+)$", "^gornik kopalnie$", "^gornik nowa (.+)$", "^gornik wejscie (.+)$",
                      "^gornik kierunek (\\S+)$", "^wl gornik$", "^/gs (.+)$", "^/gs$" }) do
  ok(aliasy[rx] ~= nil, "alias " .. rx)
end
rowne(staryStop, 1, "stary Gornik: stop(silent) przy ladowaniu")
rowne(zabiteAliasy[1], "4242", "stary Gornik: jego /gs zabity (killAlias z ID jako tekstem)")
ok(G.staryUspiony, "  ...i karta wl gornik o tym wie")
ok(erebor ~= nil, "kopalnia pod Ereborem zasiana w bazie")
rowne(erebor and erebor.kierunek, "zachod", "  kuje na zachod (log)")
rowne(erebor and erebor.komenda_wyjscia, "gora", "  wychodzi 'gora' (wyjscia wejscia: gora i zachod)")
rowne(erebor and erebor.komenda_wejscia, "", "  komendy wejscia nie znamy (log bez echa) - nauczy sie")

-- ===========================================================================
print("\n-- rudy po odmianie (forma z logu) --")
-- ===========================================================================
for _, p in ipairs({
  { "matowa szara skale", "cyna" }, { "dwie matowe szare skaly", "cyna" }, { "matowych szarych skal", "cyna" },
  { "ciemna czerwona skale", "miedz" }, { "piec ciemnych czerwonych skal", "miedz" }, { "Ciemna czerwona skala", "miedz" },
  { "smolisty kamien", "wegiel" }, { "brunatna ciemna skala", "zelazo" }, { "ciezka szara skala", "olow" },
  { "bialosrebrzysta skala", "mithryl" }, { "srebrzysta skala", "srebro" }, { "szary granit", "granit" },
}) do rowne(G.metal(p[1]), p[2], "'" .. p[1] .. "' -> " .. p[2]) end
rowne(G.metal("osiem piaskowych czarnych kamieni"), nil, "gruz (piaskowe czarne kamienie) to nie ruda")
local r, razem = G.policz("siedem ciemnych czerwonych skal i cztery matowe szare skaly")
ok(r.miedz == 7 and r.cyna == 4 and razem == 11, "policz: 7 miedzi i 4 cyny (log fiz. 2355)")
local inw = G.zInwentarza("cztery drewniane bale, 69 metalowych gwozdzi, dlugi widmowy miecz dwureczny otoczony delikatna czarna poswiata, stalowy dlugi oskard, male pomarszczone jablko")
ok(inw.bale == 4 and inw.gwozdzie == 69 and inw.narzedzi == 1, "Masz przy sobie (log fiz. 2470): 4 bale, 69 gwozdzi, oskard")

-- ===========================================================================
print("\n-- gdzie jestem (GMCP) --")
-- ===========================================================================
G.odczytajGmcp()
local k, gdzie = G.ktoraKopalnia()
ok(k == erebor or (k and k.klucz == "erebor-cyna-miedz"), "stok z GMCP = kopalnia pod Ereborem")
rowne(gdzie, "przed", "  ...przed nia")
rowne(select(2, G.ktoraKopalnia({ id = "K0", nazwa = "Kopalnia w stokach Ereboru", obszar = "Erebor, Podziemia" })), "wejscie", "wejscie")
rowne(select(2, G.ktoraKopalnia({ id = "P9", nazwa = "Przodek gorniczy pod Ereborem", obszar = "Erebor, Podziemia" })), "chodnik", "przodek = chodnik")
rowne(G.ktoraKopalnia({ id = "X", nazwa = "Glowna aleja w Ereborze", obszar = "Erebor" }), nil, "aleja w Ereborze to nie kopalnia")

-- ===========================================================================
print("\n-- start bez komendy wejscia: najpierw nauka z recznego wejscia --")
-- ===========================================================================
wyczysc()
komenda("gornik start")
ok(not G.stan.aktywny and tekstEkranu():find("nie znam komendy wejscia", 1, true) ~= nil,
   "bez komendy wejscia nie startuje i mowi, co zrobic")
-- Reczne wejscie (tak, jak 07.10): najpierw kierunek gdzie indziej, potem wejscie.
wyczysc()
send("wejdz do kopalni")
tyknij(1)
rowne(SW.gracz.pokoj, "K0", "swiat: jestem w wejsciu")
erebor = (function() for _, x in ipairs(G.kopalnie()) do if x.klucz == "erebor-cyna-miedz" then return x end end end)()
rowne(erebor.komenda_wejscia, "wejdz do kopalni", "nauczyl sie komendy wejscia (sysDataSendRequest)")
rowne(erebor.przed_id, "Z1", "  ...id lokacji przed kopalnia")
rowne(erebor.wejscie_id, "K0", "  ...i id wejscia")
local wpis = G.baza.kopalnie:jeden{ klucz = "erebor-cyna-miedz" }
rowne(wpis and wpis.komenda_wejscia, "wejdz do kopalni", "  ...trwale (baza)")
ok(tekstEkranu():find("zapamietalem komende wejscia", 1, true) ~= nil, "  ...i mowi o tym")
-- Z drugiego stoku o tej samej nazwie to juz nie "przed" (id znane).
rowne(G.ktoraKopalnia({ id = "Z2", nazwa = "Strome, skaliste zbocze Samotnej Gory", obszar = "Gory, Zbocza" }), nil,
      "inny stok o tej samej nazwie - po nauce id nie udaje 'przed'")
send("u")
tyknij(1)
rowne(SW.gracz.pokoj, "Z1", "swiat: z powrotem przy wozie")

-- ===========================================================================
print("\n-- pierwsza sciana z wejscia (lokacja stala, bez podpory) --")
-- ===========================================================================
-- Gracz stoi w wejsciu bez chodnika: gornik raz = samo kucie.
send("wejdz do kopalni"); tyknij(1)
wyczysc()
komenda("gornik raz")
tyknij(0.5)
ok(G.stan.aktywny, "gornik raz w wejsciu startuje")
tyknij(2)
ok(wyslaneZawiera("kuj na zachod") and not wyslaneZawiera("ustaw bal"), "w lokacji stalej kuje BEZ podpory (log fiz. 1215)")
tyknij(40)
ok(not G.stan.aktywny and tekstEkranu():find("runda skonczona", 1, true) ~= nil, "po przebiciu i zbieraniu - koniec rundy")
rowne(#SW.chodnik, 1, "swiat: jest pierwszy przodek")
ok(wyslaneZawiera("wez rudy"), "po przebiciu: wez rudy")
send("u"); tyknij(1)

-- ===========================================================================
print("\n-- pelny cykl: 2 sciany --")
-- ===========================================================================
-- Ruda zostawiona po drodze (jak 07.10 w pierwszym przodku: "Ciemna czerwona
-- skala, osiem piaskowych czarnych kamieni i dwie matowe szare skaly.").
SW.podloga["P1"] = { cyna = 2, miedz = 1, gruz = 8 }
wyczysc()
komenda("gornik start 2")
ok(G.stan.aktywny, "gornik start 2 przy wozie")
local poczatek = #wyslane
tyknij(1)
rowne(wyslane[1], "i", "najpierw inwentarz (i)")
-- Kucie: w jego trakcie nic nie idzie do gry.
local wTrakcieKucia = 0
local stareSend = send
local kuje = false
send = function(c)
  if SW.kucie then wTrakcieKucia = wTrakcieKucia + 1 end
  stareSend(c)
end
tyknij(400)
send = stareSend
print("  komendy cyklu: " .. rdzen(wyslane))
ok(not G.stan.aktywny, "po dwoch scianach stoi")
ok(tekstEkranu():find("przebilem 2 scian", 1, true) ~= nil, "  ...bo tyle chcial gracz (limit)")
rowne(wTrakcieKucia, 0, "W TRAKCIE KUCIA ZADNA KOMENDA NIE POSZLA DO GRY")
rowne(#SW.chodnik, 3, "swiat: chodnik dluzszy o 2 przodki")
rowne(G.licznik.podpor, 2, "dwie podpory")
ok(SW.podpory["P1"] and SW.podpory["P1"].gotowa and SW.podpory["P2"] and SW.podpory["P2"].gotowa, "  ...w P1 i P2 (sciana byla tam)")
rowne(ileWyslanych("wez gwozdzie z plecaka"), 1, "gwozdzie z plecaka raz (potem sa w rekach)")
rowne(ileWyslanych("wez bale z wozu"), 2, "bale z wozu: raz na podpore")
rowne(ileWyslanych("ustaw bal"), 4, "ustaw bal 2 x na podpore")
ok(ileWyslanych("wsun bal") >= 2, "wsun bal na kazda podpore")
rowne(ileWyslanych("kuj na zachod"), 2, "kuj na zachod raz na sciane (gra kuje do przebicia)")
local wWozie = (SW.woz.rudy.cyna or 0) + (SW.woz.rudy.miedz or 0)
ok(wWozie >= 7, "ruda wyladowala w wozie (" .. wWozie .. " skal, z ta z P1)")
rowne(SW.podloga["P1"].miedz + SW.podloga["P1"].cyna, 0, "ruda zostawiona w P1 podniesiona po drodze")
local ur = {}
for _, w in ipairs(G.baza.urobek:znajdz{ kopalnia = "erebor-cyna-miedz" }) do ur[w.metal] = w.ile end
ok((ur.cyna or 0) + (ur.miedz or 0) == wWozie, "urobek w bazie = to, co w wozie")
rowne(#timery == 0 or (function() for _, t in ipairs(timery) do if t.kiedy < zegar + 100 then return false end end return true end)(), true,
      "zadnych wiszacych timerow modulu")
rowne(SW.gracz.pokoj, "Z1", "konczy przy wozie")

-- ===========================================================================
print("\n-- ruda zostawiona PO DRODZE (nie przy scianie) --")
-- ===========================================================================
-- Sciana w P2, ruda lezy w P1. Bez bali gornik idzie do wozu - i po drodze,
-- w P1, ma ja podniesc (spis lokacji pokazuje rude obok gruzu).
nowySwiat()
SW.chodnik = {}
nowyPrzodek("K0"); nowyPrzodek("P1")
SW.podloga["P1"] = { cyna = 1, miedz = 3, gruz = 8 }
zacznijW("Z1")
send("wejdz do kopalni"); tyknij(1)
send("w"); tyknij(1)
send("w"); tyknij(1)
rowne(SW.gracz.pokoj, "P2", "swiat: stoje przy scianie w P2")
wyczysc()
komenda("gornik start")
tyknij(30)
local poRudzie = rdzen(wyslane)
ok(poRudzie:find("e | wez rudy | e | u", 1, true) ~= nil, "bez bali: na wschod, W P1 wez rudy, dalej na wschod i 'u' (" .. poRudzie .. ")")
rowne(SW.podloga["P1"].miedz + SW.podloga["P1"].cyna, 0, "  ruda z P1 podniesiona")
ok((SW.woz.rudy.miedz or 0) == 3 and (SW.woz.rudy.cyna or 0) == 1, "  ...i wylozona do wozu")
G.stop()

-- ===========================================================================
print("\n-- kopalnia wegla: wejscie wyjsciem 'kopalnia', wez wegle --")
-- ===========================================================================
-- Z bazy startowej, bez nauki: komenda wejscia to wyjscie nazwane z listy
-- wyjsc polany ("poludniowy-wschod i kopalnia"), wegiel zbiera "wez wegle".
nowySwiat("wegiel")
nowyPrzodek("KW")
zacznijW("PL")
local kw, gkw = G.ktoraKopalnia()
rowne(kw and kw.klucz, "erebor-wegiel", "polana pod Gorami Mirkwoodu = kopalnia wegla")
rowne(gkw, "przed", "  ...przed nia")
wyczysc()
komenda("gornik start 1")
tyknij(300)
local cyklWegla = rdzen(wyslane)
print("  komendy (wegiel): " .. cyklWegla)
ok(wyslaneZawiera("kopalnia"), "wchodzi wyjsciem 'kopalnia' (z bazy, bez nauki)")
ok(wyslaneZawiera("wez wegle") and not wyslaneZawiera("wez rudy"), "po scianie: wez wegle (wez rudy daje tu 'Wez co?')")
ok(wyslaneZawiera("wloz wegle do wozu") and not wyslaneZawiera("wloz rudy do wozu"), "przy wozie: wloz wegle do wozu")
ok((SW.woz.rudy.wegiel or 0) >= 2, "wegiel w wozie (" .. tostring(SW.woz.rudy.wegiel) .. ")")
ok(not G.stan.aktywny and tekstEkranu():find("przebilem 1 scian", 1, true) ~= nil, "limit 1 sciany - koniec przy wozie")
rowne(SW.gracz.pokoj, "PL", "  ...na polanie")
rowne(select(2, G.ktoraKopalnia({ id = "X1", nazwa = "Korytarz w podziemiach Ereboru", obszar = "Erebor" })), nil,
      "'Korytarz w podziemiach Ereboru' w MIESCIE (inny obszar) to nie chodnik kopalni")

-- ===========================================================================
print("\n-- ruch odbity: 'Nie widzisz zadnego wyjscia prowadzacego na ...' --")
-- ===========================================================================
nowySwiat()
SW.chodnik = {}
nowyPrzodek("K0")
zacznijW("Z1")
SW.zablokuj = "w"
wyczysc()
komenda("gornik start")
tyknij(3)
tyknij(G.RUCH_S + 5)
ok(not G.stan.aktywny and tekstEkranu():find("nie ma wyjscia na zachod", 1, true) ~= nil,
   "gra odbila ruch - STOP od razu, z kierunkiem w powodzie")

-- ===========================================================================
print("\n-- kucie przerwane i kucie, ktore stanelo --")
-- ===========================================================================
nowySwiat()
send("wejdz do kopalni"); tyknij(1)
send("w"); tyknij(1)             -- P? nie ma - chodnik pusty w nowym swiecie
-- nowy swiat ma chodnik pusty: kopiemy z wejscia
wyczysc()
SW.milczKucie = true
komenda("gornik raz")
tyknij(2)
tyknij(G.KUCIE_CISZA_S + 10)
ok(ileWyslanych("kuj na zachod") >= 2, "kucie urwalo sie bez slowa - po " .. G.KUCIE_CISZA_S .. " s kuje dalej")
SW.milczKucie = false
tyknij(60)
ok(not G.stan.aktywny and tekstEkranu():find("runda skonczona", 1, true) ~= nil, "  ...i konczy runde")
-- Przestajesz kuc
nowySwiat()
send("wejdz do kopalni"); tyknij(1)
wyczysc()
komenda("gornik raz")
tyknij(5)
linia("Przestajesz kuc sciane.")
SW.kucie = nil
tyknij(2)
ok(ileWyslanych("kuj na zachod") >= 2, "'Przestajesz kuc sciane.' - kuje jeszcze raz")
tyknij(60)
ok(not G.stan.aktywny, "  ...i konczy")
-- Kucie staje za kazdym razem -> stop po G.WZNOWIEN
nowySwiat()
send("wejdz do kopalni"); tyknij(1)
wyczysc()
SW.milczKucie = true
SW.uderzenNaSciane = 99
komenda("gornik raz")
tyknij((G.KUCIE_CISZA_S + 6) * (G.WZNOWIEN + 2))
ok(not G.stan.aktywny and tekstEkranu():find("kucie staje", 1, true) ~= nil, "kucie staje " .. G.WZNOWIEN .. " razy - STOP")
SW.milczKucie = false
SW.uderzenNaSciane = 6

-- ===========================================================================
print("\n-- stopy przy wozie: pusty woz, za malo bali --")
-- ===========================================================================
nowySwiat()
SW.wozPusty = true
zacznijW("Z1")
wyczysc()
komenda("gornik start")
tyknij(20)
ok(not G.stan.aktywny and tekstEkranu():find("nie dostalem bali z wozu", 1, true) ~= nil, "pusty woz: STOP i dlaczego")
nowySwiat()
SW.woz.bale = 2
zacznijW("Z1")
wyczysc()
komenda("gornik start")
tyknij(20)
ok(not G.stan.aktywny and tekstEkranu():find("mam tylko 2 bali", 1, true) ~= nil, "2 bale z wozu - STOP (podpora potrzebuje 3)")
ok(not wyslaneZawiera("wejdz do kopalni"), "  ...i nie wchodzi do kopalni")
nowySwiat()
SW.MAKS_BALI = 2
zacznijW("Z1")
wyczysc()
komenda("gornik start")
tyknij(20)
ok(tekstEkranu():find("reszta za ciezka", 1, true) ~= nil, "udzwigniesz 2 - mowi, ze reszta za ciezka")

-- ===========================================================================
print("\n-- brak gwozdzi, brak oskarda --")
-- ===========================================================================
nowySwiat()
SW.gracz.gwozdziePlecak = 0
SW.chodnik = {}
nowyPrzodek("K0")
zacznijW("Z1")
wyczysc()
komenda("gornik start")
tyknij(120)
ok(not G.stan.aktywny and tekstEkranu():find("gwozdz", 1, true) ~= nil, "bez gwozdzi: STOP z gwozdziami w powodzie")
ok(not wyslaneZawiera("kuj na zachod"), "  ...i nie kuje bez podpory")
nowySwiat()
SW.gracz.narzedzie = "dlugi widmowy miecz dwureczny otoczony delikatna czarna poswiata"
zacznijW("Z1")
wyczysc()
komenda("gornik start")
tyknij(10)
ok(not G.stan.aktywny and tekstEkranu():find("nie trzymasz oskarda", 1, true) ~= nil, "miecz zamiast oskarda: STOP przy inwentarzu")
nowySwiat()
SW.gracz.narzedzie = nil
zacznijW("Z1")
wyczysc()
komenda("gornik start")
tyknij(10)
ok(not G.stan.aktywny and tekstEkranu():find("nie trzymasz oskarda", 1, true) ~= nil, "nic w rekach: STOP")

-- ===========================================================================
print("\n-- podpora juz stoi; 'Ustaw co?' = po bale --")
-- ===========================================================================
nowySwiat()
SW.chodnik = {}
nowyPrzodek("K0")
SW.podpory["P1"] = { stemple = 2, gotowa = true }
send("wejdz do kopalni"); tyknij(1)
send("w"); tyknij(1)
SW.gracz.bale = 3
wyczysc()
komenda("gornik raz")
tyknij(60)
ok(wyslaneZawiera("kuj na zachod") and ileWyslanych("ustaw bal") == 1, "'Tunel jest juz ... zabezpieczony' - od razu kuje")
rowne(SW.gracz.bale, 3, "  ...bale zostaja przy Tobie")
-- Ustaw co? w trybie cyklu
nowySwiat()
SW.chodnik = {}
nowyPrzodek("K0")
send("wejdz do kopalni"); tyknij(1)
send("w"); tyknij(1)
wyczysc()
SW.gracz.bale = 0
G.start{}
-- inwentarz mowi 0 bali, wiec od razu po bale - wymuszamy przypadek "Ustaw co?":
tyknij(0.2)
G.stan.bale = 3
tyknij(30)
ok(wyslaneZawiera("ustaw bal") and wyslaneZawiera("e"), "'Ustaw co?' w cyklu - wraca po bale (idzie na wschod)")
G.stop()

-- ===========================================================================
print("\n-- walka i zdrowie --")
-- ===========================================================================
nowySwiat()
send("wejdz do kopalni"); tyknij(1)
wyczysc()
komenda("gornik raz")
tyknij(4)
linia("Wielki niebiezpieczny wilk atakuje cie!")
ok(not G.stan.aktywny and tekstEkranu():find("walka", 1, true) ~= nil, "walka: STOP")
nowySwiat()
send("wejdz do kopalni"); tyknij(1)
wyczysc()
komenda("gornik raz")
tyknij(4)
G.witalne({ Hp = 5 })
ok(not G.stan.aktywny and tekstEkranu():find("malo zdrowia", 1, true) ~= nil, "kondycja 5/13: STOP")
G.witalne({ Hp = 13 })

-- ===========================================================================
print("\n-- /gs jak dawniej, gornik stop, F9-podobny stop --")
-- ===========================================================================
nowySwiat()
send("wejdz do kopalni"); tyknij(1)
wyczysc()
komenda("/gs w")
ok(G.stan.aktywny and G.stan.raz and G.stan.kier == "zachod", "/gs w = gornik raz na zachod")
komenda("/gs stop")
ok(not G.stan.aktywny, "/gs stop zatrzymuje")
wyczysc()
komenda("gornik stop")
ok(tekstEkranu():find("nic teraz nie robie", 1, true) ~= nil, "gornik stop bez pracy: 'nic teraz nie robie'")

-- ===========================================================================
print("\n-- poza kopalnia --")
-- ===========================================================================
_G.gmcp.Room.Info = { id = "AL", obszar = "Erebor", idprev = SW.gracz.pokoj }
zdarzenieGmcp("gmcp.Room.Info")
_G.gmcp.Room.Glance = { id = "AL", nazwa = "Glowna aleja w Ereborze", wyjscia = { "wschod", "zachod" } }
zdarzenieGmcp("gmcp.Room.Glance")
tyknij(1)
wyczysc()
komenda("gornik start")
ok(not G.stan.aktywny and tekstEkranu():find("nie wiem, w jakiej kopalni jestem", 1, true) ~= nil,
   "na alei: nie startuje, mowi, jakie kopalnie zna")

-- ===========================================================================
print("\n-- nowa kopalnia: gornik nowa + nauka --")
-- ===========================================================================
SW.pokoje.AL = { nazwa = "Glowna aleja w Ereborze", obszar = "Erebor", wyjscia = { "wschod", "zachod" } }
SW.pokoje.W0 = { nazwa = "Ciemna sztolnia", obszar = "Gory, Kopalnia_Wegla", wyjscia = { "wyjscie" } }
SW.gracz.pokoj = "AL"
wyczysc()
komenda("gornik nowa kopalnia wegla")
local nowa = G.baza.kopalnie:jeden{ klucz = "kopalnia-wegla" }
ok(nowa ~= nil and nowa.przed == "Glowna aleja w Ereborze" and nowa.przed_id == "AL", "gornik nowa: zapisana od miejsca, w ktorym stoisz")
rowne(nowa and nowa.zbieraj, "wez rudy;wez wegle", "  domyslnie zbiera rudy i wegiel")
-- reczne wejscie inna komenda
send("wejdz do sztolni")
tyknij(0.1)
_G.gmcp.Room.Info = { id = "W0", obszar = "Gory, Kopalnia_Wegla", idprev = "AL" }
zdarzenieGmcp("gmcp.Room.Info")
_G.gmcp.Room.Glance = { id = "W0", nazwa = "Ciemna sztolnia", wyjscia = { "wyjscie" } }
zdarzenieGmcp("gmcp.Room.Glance")
tyknij(1)
nowa = G.baza.kopalnie:jeden{ klucz = "kopalnia-wegla" }
rowne(nowa and nowa.wejscie, "Ciemna sztolnia", "nauka: wejscie nowej kopalni")
rowne(nowa and nowa.komenda_wejscia, "wejdz do sztolni", "  ...i komenda wejscia")
linia("Zaczynasz kuc na poludnie.")
nowa = G.baza.kopalnie:jeden{ klucz = "kopalnia-wegla" }
rowne(nowa and nowa.kierunek, "poludnie", "nauka: kierunek z 'Zaczynasz kuc na poludnie.'")

-- ===========================================================================
print("\n-- nauka bierze OSTATNIA komende, nawet gdy to kierunek --")
-- ===========================================================================
G.stan.tutaj = { id = "TA", nazwa = "Polana testowa", obszar = "Testy", wyjscia = {} }
G.nowa("testowa kopalnia")
G.komendy = { { t = zegar - 2, k = "wez bale z wozu" }, { t = zegar - 1, k = "d" } }
local P0 = { id = "TA", nazwa = "Polana testowa", obszar = "Testy" }
local T0 = { id = "TB", nazwa = "Sztolnia testowa", obszar = "Testy" }
G.uczSie(P0, T0)
local kt = G.baza.kopalnie:jeden{ klucz = "testowa-kopalnia" }
rowne(kt and kt.wejscie, "", "nowa kopalnia: wejscie kierunkiem ('d') nie jest zgadywane jako wejscie")
rowne(kt and kt.komenda_wejscia, "", "  ...i starsza komenda ('wez bale z wozu') NIE zostaje komenda wejscia")
for _, x in ipairs(G.kopalnie()) do
  if x.klucz == "testowa-kopalnia" then G.ustawKopalnie(x, { wejscie = "Sztolnia testowa" }) end
end
G.komendy = { { t = zegar - 2, k = "wez bale z wozu" }, { t = zegar - 1, k = "d" } }
G.uczSie(P0, T0)
kt = G.baza.kopalnie:jeden{ klucz = "testowa-kopalnia" }
rowne(kt and kt.komenda_wejscia, "dol", "znane wejscie, a wchodzi sie kierunkiem: komenda wejscia 'dol'")

-- ===========================================================================
print("\n-- rudy po ciemku: bez drugiego przymiotnika (log 20:40) --")
-- ===========================================================================
local CM = { cyna = true, miedz = true }
rowne(G.metal("ciemna skale", CM), "miedz", "'ciemna skale' w kopalni cyny i miedzi -> miedz")
rowne(G.metal("matowe skaly", CM), "cyna", "'matowe skaly' -> cyna")
rowne(G.metal("ciemna skale", { wegiel = true }), nil, "  ...w kopalni wegla nie zgadujemy")
rowne(G.metal("ciemna skale", {}), nil, "  ...bez kopalni tez nie (ciemna bywa i zelazem)")
rowne(G.metal("brunatna skala", { zelazo = true, miedz = true }), "zelazo", "'brunatna skala' -> zelazo (pierwszy przymiotnik)")
rowne(G.metal("ogarniety poteznymi zwalami skal", CM), nil, "opis lokacji o 'skalach' to nie ruda")
local rc, rr = G.policz("trzy matowe skaly i siedem ciemnych skal", CM)
ok(rc.cyna == 3 and rc.miedz == 7 and rr == 10, "policz po ciemku: 3 cyny i 7 miedzi (log fiz. 3011)")
rowne(G.metal("matowa szara skale", { wegiel = true }), "cyna", "pelna nazwa rozpoznawana zawsze, kopalnia bez znaczenia")

-- ===========================================================================
print("\n-- odkladanie: wszystko, co niesiesz, swoja komenda --")
-- ===========================================================================
local kopW = (function() for _, x in ipairs(G.kopalnie()) do if x.klucz == "erebor-wegiel" then return x end end end)()
rowne(table.concat(G.komendyOdkladania(erebor, { wegiel = 13 }), " | "), "wloz rudy do wozu | wloz wegle do wozu",
      "kopalnia cyny + 13 wegli w rekach: obie komendy")
rowne(table.concat(G.komendyOdkladania(erebor, { cyna = 2, miedz = 1 }), " | "), "wloz rudy do wozu",
      "  ...sama ruda: jedna")
rowne(table.concat(G.komendyOdkladania(kopW, { wegiel = 2 }), " | "), "wloz wegle do wozu",
      "  kopalnia wegla: bez powtorki")
rowne(table.concat(G.komendyOdkladania(erebor, { ["?"] = 4 }), " | "), "wloz rudy do wozu",
      "  nierozpoznane po ciemku: komenda kopalni")

-- Pierwszy start 07.10 20:40: 13 wegli z drugiej kopalni w rekach.
nowySwiat()
SW.chodnik = {}
nowyPrzodek("K0")
SW.gracz.rudy = { wegiel = 13 }
zacznijW("Z1")
local urW = (function() local w = G.baza.urobek:jeden{ kopalnia = "erebor-wegiel", metal = "wegiel" } return w and tonumber(w.ile) or 0 end)()
local urC = (function() local w = G.baza.urobek:jeden{ kopalnia = "erebor-cyna-miedz", metal = "wegiel" } return w and tonumber(w.ile) or 0 end)()
wyczysc()
komenda("gornik start 1")
tyknij(300)
local cyklZWeglem = rdzen(wyslane)
print("  komendy (z weglem w rekach): " .. cyklZWeglem)
ok(cyklZWeglem:find("i | wloz rudy do wozu | wloz wegle do wozu | wez bale z wozu", 1, true) ~= nil,
   "najpierw oddaje wegiel, potem bierze bale")
rowne(SW.woz.rudy.wegiel, 13, "13 wegli w wozie")
ok(tekstEkranu():find("przebilem 1 scian", 1, true) ~= nil, "  ...i normalny cykl (nie STOP 'mam tylko 1 bali')")
local urW2 = (function() local w = G.baza.urobek:jeden{ kopalnia = "erebor-wegiel", metal = "wegiel" } return w and tonumber(w.ile) or 0 end)()
local urC2 = (function() local w = G.baza.urobek:jeden{ kopalnia = "erebor-cyna-miedz", metal = "wegiel" } return w and tonumber(w.ile) or 0 end)()
rowne(urW2 - urW, 13, "urobek: wegiel zapisany kopalni wegla")
rowne(urC2 - urC, 0, "  ...a nie kopalni cyny, przy ktorej go oddales")

-- ===========================================================================
print("\n-- ile bali w wozie: linie 'zbyt ciezki' schowane, jeden wiersz --")
-- ===========================================================================
nowySwiat()
SW.chodnik = {}
nowyPrzodek("K0")
SW.woz.bale = 37
zacznijW("Z1")
wyczysc()
skasowane = 0
komenda("gornik start 1")
tyknij(3)
rowne(skasowane, 34, "34 linie 'Drewniany bal jest zbyt ciezki...' schowane (jak w logu 20:40)")
ok(tekstEkranu():find("w wozie zostalo 34 bali (starczy na 11 podpor)", 1, true) ~= nil, "  ...zamiast nich: 'w wozie zostalo 34 bali (starczy na 11 podpor)'")
tyknij(300)
G.stop()
nowySwiat()
SW.chodnik = {}
nowyPrzodek("K0")
SW.woz.bale = 5
zacznijW("Z1")
wyczysc()
komenda("gornik start 1")
tyknij(3)
ok(tekstEkranu():find("w wozie zostalo 2 bali - to ostatnia podpora", 1, true) ~= nil, "5 bali: ostrzega, ze to ostatnia podpora")
tyknij(300)
G.stop()
skasowane = 0
linia("\tDrewniany bal jest zbyt ciezki abys mogl go uniesc.")
rowne(skasowane, 0, "recznie (gornik nie pracuje) linii nie chowa")

-- ===========================================================================
print("\n-- CIEMNY przodek: na pamiec (log 20:40, stop 'nie widze drogi powrotnej') --")
-- ===========================================================================
nowySwiat()
SW.chodnik = {}
nowyPrzodek("K0"); nowyPrzodek("P1"); nowyPrzodek("P2")
SW.ciemne["P3"] = true
zacznijW("Z1")
wyczysc()
komenda("gornik start 1")
tyknij(400)
local cyklCiemno = rdzen(wyslane)
print("  komendy (ciemny przodek): " .. cyklCiemno)
ok(cyklCiemno:find("w | w | w | w | ustaw bal", 1, true) ~= nil,
   "w ciemnym P3 probuje 'w' (odmowa gry = sciana) i stawia podpore")
ok(cyklCiemno:find("kuj na zachod | wez rudy | e | e | e | u", 1, true) ~= nil,
   "po przebiciu wraca NA PAMIEC: e z ciemnego P3 (GMCP bez wyjsc)")
ok(not G.stan.aktywny and tekstEkranu():find("przebilem 1 scian", 1, true) ~= nil, "  ...i konczy przy wozie, bez STOP")
ok(tekstEkranu():find("nie widze drogi powrotnej", 1, true) == nil, "zadnego 'nie widze drogi powrotnej'")
ok(tekstEkranu():find("ciemno - gra nie pokazuje wyjsc", 1, true) ~= nil, "mowi raz, ze idzie na pamiec")
rowne(SW.podpory["P3"] and SW.podpory["P3"].gotowa, true, "podpora stanela w ciemnym P3 (tam jest sciana)")
rowne((SW.woz.rudy.cyna or 0) + (SW.woz.rudy.miedz or 0), 2, "ruda spod ciemnej sciany w wozie")
ok(G.licznik.podniesione["?"] == nil, "rudy po ciemku rozpoznane (nie '?')")

-- Ciemny chodnik PO DRODZE (P2), przodek dalej (P3): proba 'w' przechodzi.
nowySwiat()
SW.chodnik = {}
nowyPrzodek("K0"); nowyPrzodek("P1"); nowyPrzodek("P2")
SW.ciemne["P2"] = true
zacznijW("Z1")
wyczysc()
komenda("gornik start 1")
tyknij(400)
ok(SW.podpory["P2"] == nil and SW.podpory["P3"] and SW.podpory["P3"].gotowa,
   "ciemny P2 po drodze: proba 'w' przeszla, podpora dopiero w P3")
ok(not G.stan.aktywny and tekstEkranu():find("przebilem 1 scian", 1, true) ~= nil, "  ...cykl do konca")

-- GMCP podaje za malo wyjsc, ale bez mroku: 'Tam juz przeciez jest wykopane przejscie!'
nowySwiat()
SW.chodnik = {}
nowyPrzodek("K0"); nowyPrzodek("P1")
SW.klamie["P1"] = { "wschod" }
SW.podpory["P1"] = { stemple = 2, gotowa = true }
zacznijW("Z1")
wyczysc()
komenda("gornik start 1")
tyknij(400)
local cyklKlamie = rdzen(wyslane)
print("  komendy (GMCP bez wyjscia na zachod): " .. cyklKlamie)
ok(cyklKlamie:find("ustaw bal | kuj na zachod | w | ustaw bal", 1, true) ~= nil,
   "'Tam juz przeciez jest wykopane przejscie!' - idzie dalej na zachod")
ok(SW.podpory["P2"] and SW.podpory["P2"].gotowa and not G.stan.aktywny, "  ...podpora i kucie w P2, cykl do konca")
-- gornik raz w takim miejscu: stop z wyjasnieniem
nowySwiat()
SW.chodnik = {}
nowyPrzodek("K0"); nowyPrzodek("P1")
SW.klamie["P1"] = { "wschod" }
SW.podpory["P1"] = { stemple = 2, gotowa = true }
zacznijW("K0")
send("w"); tyknij(1)
wyczysc()
komenda("gornik raz")
tyknij(20)
ok(not G.stan.aktywny and tekstEkranu():find("jest juz przejscie", 1, true) ~= nil, "gornik raz przy przejsciu: STOP 'jest juz przejscie'")

-- Dwa stemple juz stoja, brak stropnicy (log 20:40: STOP "gra nie
-- odpowiedziala na 'ustaw bal'", gracz dokonczyl recznie "wsun bal").
nowySwiat()
SW.chodnik = {}
nowyPrzodek("K0"); nowyPrzodek("P1")
SW.podpory["P2"] = { stemple = 2, gotowa = false }
zacznijW("Z1")
wyczysc()
komenda("gornik start 1")
tyknij(400)
local cyklStemple = rdzen(wyslane)
print("  komendy (stemple juz stoja): " .. cyklStemple)
ok(cyklStemple:find("w | w | ustaw bal | wsun bal", 1, true) ~= nil,
   "'Nie ustawisz wiekszej ilosci bali.' - od razu wsun bal")
ok(SW.podpory["P2"].gotowa and not G.stan.aktywny and tekstEkranu():find("przebilem 1 scian", 1, true) ~= nil,
   "  ...podpora dokonczona, sciana przebita, bez STOP")
ok(tekstEkranu():find("gra nie odpowiedziala na 'ustaw bal'", 1, true) == nil, "  zadnego 'gra nie odpowiedziala'")

-- Linia mroku PRZED Room.Info (druga mozliwa kolejnosc) nalezy do nowej lokacji.
nowySwiat()
SW.chodnik = {}
nowyPrzodek("K0"); nowyPrzodek("P1")
zacznijW("K0")
SW.tekstPrzedGmcp = true
SW.ciemne["P1"] = true
send("w"); tyknij(1)
rowne(G.stan.tutaj.id, "P1", "tekst przed GMCP: jestem w P1")
rowne(G.stan.tutaj.ciemno, true, "  ...i P1 jest ciemny (znacznik przeniesiony)")
SW.ciemne["K0"] = nil
send("e"); tyknij(1)
rowne(G.stan.tutaj.ciemno, false, "  K0 juz nie (mrok z P1 nie przechodzi dalej)")
SW.tekstPrzedGmcp = false

-- ===========================================================================
print("\n-- bramka najemnika --")
-- ===========================================================================
G.stan.bale = 7
linia("Rozkazujesz Gorzomowi: inwentarz.")
linia("Masz przy sobie trzy drewniane bale i stalowy dlugi oskard.")
rowne(G.stan.bale, 7, "'Masz przy sobie' w oknie rozkazu to najemnik - nie zmienia bali")
linia("")

-- ===========================================================================
print("\n-- karty --")
-- ===========================================================================
_G.gmcp.Room.Info = { id = "Z1", obszar = "Gory, Zbocza", idprev = "W0" }
zdarzenieGmcp("gmcp.Room.Info")
_G.gmcp.Room.Glance = { id = "Z1", nazwa = "Strome, skaliste zbocze Samotnej Gory", wyjscia = { "poludnie" } }
zdarzenieGmcp("gmcp.Room.Glance")
tyknij(1)
wyczysc()
komenda("gornik")
local ekran = tekstEkranu()
ok(ekran:find(W.rozstrzel("GORNIK"), 1, true) ~= nil, "'gornik' rysuje karte")
ok(ekran:find("Stara kopalnia na stoku Samotnej Gory", 1, true) ~= nil, "  ...z kopalnia, przy ktorej stoisz")
ok(ekran:find("wejdz do kopalni", 1, true) ~= nil, "  ...i nauczona komenda wejscia")
ok(ekran:find("razem w wozie", 1, true) ~= nil, "  ...i urobkiem z bazy")
wyczysc()
komenda("gornik kopalnie")
ekran = tekstEkranu()
ok(ekran:find("kopalnia wegla", 1, true) ~= nil and ekran:find("Ciemna sztolnia", 1, true) ~= nil, "'gornik kopalnie' - obie kopalnie")
wyczysc()
komenda("wl gornik")
ok(tekstEkranu():find("stary Gornik", 1, true) ~= nil, "'wl gornik' - diagnostyka")
local wSpisie
for _, kk in ipairs(wl.komendy or {}) do if kk.komenda == "gornik" then wSpisie = kk end end
ok(wSpisie ~= nil and #wSpisie.podkomendy == 7, "indra-pomoc: 'gornik' z 7 podkomendami")

-- ===========================================================================
print("\n-- wzorce, ktorych zaslepka nie umiala ocenic --")
-- ===========================================================================
local n = 0
for nazwa, wz in pairs(nieocenione) do
  if nazwa:find("^gornik%-") then n = n + 1; print("  (poza zaslepka) " .. nazwa .. ": " .. wz) end
end
rowne(n, 0, "wszystkie wzorce gornik-* ocenione przez zaslepke")

print("")
if #failures > 0 then
  print("NIEZALICZONE (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY GORNIKA ZALICZONE")
