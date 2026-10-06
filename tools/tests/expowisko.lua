-- Test lazika po expowiskach (modules/expowisko.lua) na zaslepkach.
--
-- CO SPRAWDZA
--   1. odczyt gmcp.Objects: kto jest mobem, kto druzyna, kto graczem, kto
--      cialem; gatunek z nazwy; kto z nami walczy (attack_num);
--   2. biala lista celow NA OBSZAR: zasiew z katalogu znalezisk zbrojowni
--      (>= E.ust.okazy roznych okazow), stala lista zakazanych (elf, czlowiek,
--      straznik), wpis uzytkownika "+/-gatunek", dziedziczenie po regionie;
--      ORKI NA ORCHII: obszar bez historii orkow ich nie dopuszcza;
--   3. cykl lokacji: rozpoznanie -> "gzabij wszystkich" -> (tryb zaslona)
--      "przejdz za najemnika" -> zabicia -> cisza -> lazik idzie dalej;
--   4. tryb "sam" nie wysyla komendy zaslony;
--   5. pusta lokacja i lokacja z mobem spoza listy: idzie dalej, nie bije;
--   6. mob spoza listy, ktory NAS atakuje: stop z podpowiedzia "cele +gatunek";
--   7. gracz w lokacji -> stop; boss w lokacji -> stop;
--   8. nowy mob w trakcie walki ("X przybywa z polnocy.") -> drugi "gzabij";
--   9. szeregi: "Alez X stoi przed toba..." = juz OK, "bo z tylu nie ma
--      miejsca" = ponowienie, cooldown szeregow = ponowienie, "Przejdz gdzie?"
--      = brak najemnika;
--  10. leczenie najemnika: /mlekn przy kondycji <= prog, oba cooldowny modlitw,
--      odstep miedzy rzutami;
--  11. panika najemnika -> stop; "Wpadasz w panike!" -> stop;
--  12. prog zdrowia: nie zaczyna walki poobijany, czeka;
--  13. watchdogi: brak potwierdzenia ataku, cisza przy zywym wrogu, limit czasu;
--  14. runda po respawnie (odstep) i pomijanie swiezo wyczyszczonych lokacji;
--  15. trwalosc: lokacje i biala lista w bazie; komendy w spisie.
-- Linie z gry przepisane doslownie z logow 11-21.09.2026.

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
local wyslane = {}
function send(c) wyslane[#wyslane + 1] = tostring(c) end
function expandAlias(c) wyslane[#wyslane + 1] = tostring(c) end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempTrigger", "tempBeginOfLineTrigger",
                     "tempExactMatchTrigger", "tempComplexRegexTrigger" }) do _G[n] = newId end
local kazdaLinia = {}
function tempRegexTrigger(wzorzec, fn)
  if wzorzec == "^" and type(fn) == "function" then kazdaLinia[#kazdaLinia + 1] = fn end
  return newId()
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
    table.sort(timery, function(a, b) return a.kiedy < b.kiedy end)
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
local klawisze = {}
function tempKey(mod, code, fn) klawisze[#klawisze + 1] = { mod = mod, code = code, fn = fn } return newId() end
-- Jak w Mudlecie: na jedno zdarzenie moze sluchac kilka modulow (lazik
-- i lowiectwo sluchaja gmcp.Room.Info) - wolamy wszystkich po kolei.
local handlery, sluchacze = {}, {}
function registerAnonymousEventHandler(ev, fn)
  sluchacze[ev] = sluchacze[ev] or {}
  table.insert(sluchacze[ev], fn)
  handlery[ev] = function(...) for _, f in ipairs(sluchacze[ev]) do f(...) end end
  return newId()
end
function killAlias(id) return true end
function killTrigger(id) return true end
for _, n in ipairs({ "killKey", "killAnonymousEventHandler", "disableTrigger", "deleteLine" }) do _G[n] = function() return true end end

Lazik = { active = true, _trigs = {}, _aliases = {}, _stopInternal = function() end }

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
local infos = {}
wl.info = function(m) infos[#infos + 1] = tostring(m) end
for _, m in ipairs({ "wspolne/narzedzia.lua", "wspolne/baza.lua", "wspolne/bloki.lua",
                     "wiedza/skale.lua", "wiedza/legendy.lua", "wiedza/ocen.lua", "wiedza/lup.lua",
                     "wiedza/widok.lua", "wiedza/zbrojownia.lua", "wiedza/zbrojownia_ui.lua",
                     "wiedza/ziola.lua", "wiedza/bossowie.lua",
                     "najemnik.lua", "walka.lua", "bossowie.lua", "zielnik.lua", "sloiki.lua",
                     "lazik.lua", "expowisko.lua", "lowiectwo.lua" }) do
  assert(loadfile(BASE .. "/modules/" .. m))()(wl)
end
local L, E, W = wl.lazik, wl.expowisko, wl.widok
ok(E ~= nil, "modul wystawia wl.expowisko")
L.teraz = function() return math.floor(zegar) end
E.teraz = function() return math.floor(zegar) end

local function tekstEkranu() return (table.concat(wypisane):gsub("<[^>]+>", "")) end
-- Tytul w naglowku jest ROZSTRZELONY (w.rozstrzel): "EXPOWISKO" -> "E X P O W I S K O".
local function tytul(t) return W.rozstrzel(t) end
local function wyczysc() wypisane = {}; wyslane = {} end
local function ostatnie() return wyslane[#wyslane] end
local function wyslanoKiedys(k)
  for _, c in ipairs(wyslane) do if c == k then return true end end
  return false
end

-- linia z gry przez wszystkie zarejestrowane triggery (jak Mudlet)
local function linia(tekst)
  _G.line = tekst
  for _, t in ipairs(zarejestrowane) do
    for _, p in ipairs(t.patterns or {}) do
      local wz, tk = p[2], tekst
      local wynik = wl.pasuje("regex", wz, tk)
      if wynik == nil then
        wz = wz:gsub("%(%?![^)]*%)", ""):gsub("\\t%?", ""):gsub("\\w%+", "[a-z]+")
        tk = tk:gsub("^([> ]*)\t", "%1")
        wynik = wl.pasuje("regex", wz, tk)
        if wynik and tk:find("^[> ]*Znajdujesz sie") then wynik = false end
      end
      if wynik == true then
        local m = rex_pcre.new(wz):match(tk) or {}
        _G.matches = { tk, unpack(m) }
        t.code()
        break
      end
    end
  end
  _G.matches = nil
  for _, fn in ipairs(kazdaLinia) do fn() end
end

-- ===========================================================================
-- Swiat testowy: lokacje z GMCP + obiekty w lokacji
-- ===========================================================================

local OBSZAR = "Gobory"
local SOLO = false        -- true = wejdz() nie stawia najemnika w lokacji (gra solo)
local swiat = {}          -- id -> { nazwa, sasiedzi, moby = {opis...} }
local tu = nil
local obiekty = {}        -- biezaca tabela gmcp.Objects.Data (id -> wpis)
local nrObiektu = 1000

local JA = { id = "1", desc = "Indra", avatar = 1, team = 1, player = 1, mercenary = 0,
             enemy = 0, hp = 13, team_rank = 1, attack_num = 0, entity_type = "player" }
local NAJEMNIK = { id = "2", desc = "Gorzom", avatar = 0, team = 1, player = 0, mercenary = 1,
                   enemy = 0, hp = 13, team_rank = 1, attack_num = 0, entity_type = "mercenary" }

-- Wysylka GMCP DOKLADNIE jak paczka warlock_scripts (walka/walka.lua):
--   Nums  = pelna lista obecnych,
--   Data  = TYLKO to, co sie zmienilo (paczka zmian!),
--   scripts.walka.objects = narastajaca pelna tabela, z ktorej paczka wyrzuca
--                           wszystko, czego nie ma w Nums, i doklada delte.
-- Bez tego test nie zlapalby bledu z 25.09.2026 (czytanie samego Data).
_G.scripts = _G.scripts or {}
_G.scripts.walka = _G.scripts.walka or { nums = {}, objects = {} }

local function wyslijObiekty(delta)
  _G.gmcp = _G.gmcp or {}
  local nums, obecni = {}, {}
  for _, o in ipairs(obiekty) do
    nums[#nums + 1] = tonumber(o.id)
    obecni[o.id] = o
  end
  -- paczka: wyrzuc nieobecnych, dolacz delte
  local zebrane = _G.scripts.walka.objects
  for id in pairs(zebrane) do
    if not obecni[id] then zebrane[id] = nil end
  end
  local dane = {}
  for id, o in pairs(obecni) do
    if delta == nil or delta[id] then dane[id] = o end
    zebrane[id] = o
  end
  _G.scripts.walka.nums = nums
  _G.gmcp.Objects = { Nums = nums, Data = dane }
  if handlery["gmcp.Objects.Data"] then handlery["gmcp.Objects.Data"]("gmcp.Objects.Data") end
end

-- Ustawia obecnych: ja + najemnik + podane moby.
local function ustawObecnych(moby, opcje)
  opcje = opcje or {}
  obiekty = {}
  JA.hp = opcje.hp or 13
  JA.team_rank = opcje.szereg or 1
  JA.attack_num = 0
  obiekty[#obiekty + 1] = JA
  if not opcje.bezNajemnika then
    NAJEMNIK.hp = opcje.hpNajemnika or 13
    NAJEMNIK.team_rank = opcje.szeregNajemnika or 1
    obiekty[#obiekty + 1] = NAJEMNIK
  end
  for _, m in ipairs(moby or {}) do
    nrObiektu = nrObiektu + 1
    local o = { id = tostring(nrObiektu), desc = m.desc or m, avatar = 0, team = 0,
                player = m.player or 0, mercenary = m.mercenary or 0, enemy = m.enemy or 1,
                hp = m.hp or 13, team_rank = 0, attack_num = m.atakuje and "1" or 0,
                entity_type = m.typ or "living" }
    if m.bezHp then o.hp = nil end
    obiekty[#obiekty + 1] = o
  end
  wyslijObiekty()
end

-- Usuwa moba o podanym opisie (zabity / uciekl).
local function usunMoba(desc)
  for i = #obiekty, 1, -1 do
    if obiekty[i].desc == desc then table.remove(obiekty, i); break end
  end
  wyslijObiekty()
end

local function lokacja(id, nazwa, sasiedzi, moby)
  local wyjscia = {}
  for _, k in ipairs({ "n", "ne", "e", "se", "s", "sw", "w", "nw", "u", "d" }) do
    if sasiedzi[k] then wyjscia[#wyjscia + 1] = L.PELNE[k] end
  end
  swiat[id] = { id = id, nazwa = nazwa, sasiedzi = sasiedzi, wyjscia = wyjscia, moby = moby or {} }
end

local function wejdz(id)
  local s = swiat[id]
  local prev = tu
  tu = id
  _G.gmcp = _G.gmcp or {}
  _G.gmcp.Room = {
    Info = { id = id, obszar = OBSZAR, rodzaj = 0, idprev = prev },   -- rodzaj 0 = budynek (loch!)
    Glance = { id = id, nazwa = s.nazwa, wyjscia = s.wyjscia, drzwi = {}, usluga = 0 },
  }
  handlery["gmcp.Room.Info"]("gmcp.Room.Info")
  handlery["gmcp.Room.Glance"]("gmcp.Room.Glance")
  ustawObecnych(s.moby, { bezNajemnika = SOLO })
end

local function ruch()
  local k = ostatnie()
  if not k or not L.ODWROTNE[k] then return nil end
  local cel = swiat[tu].sasiedzi[k]
  if cel then wejdz(cel); return "poszedl " .. k end
  linia("Nie widzisz zadnego wyjscia prowadzacego na " .. L.PELNE[k] .. ".")
  return "odmowa " .. k
end

local function witalneMana(hp, zm, mana)
  _G.gmcp = _G.gmcp or {}
  _G.gmcp.Char = { Vitals = { self = 1, Hp = hp, Mana = mana, Fatigue = zm or 9 } }
  handlery["gmcp.Char.Vitals"]("gmcp.Char.Vitals")
end
local function witalne(hp, zm)
  witalneMana(hp, zm, 5)
end

-- Zabicie moba: linia gry + zniknięcie z GMCP (jak w grze).
local function zabij(desc, kto)
  if kto then linia(kto .. " zabil " .. desc .. ".")
  else linia("Zabiles " .. desc .. ".") end
  usunMoba(desc)
end

-- ===========================================================================
print("\n-- rejestracja --")
-- ===========================================================================
ok(aliasy["^wl exp$"] ~= nil, "komenda wl exp")
ok(#klawisze == 3, "trzy klawisze: F9 lazika, F10 expowiska i ctrl+L lowiectwa  (" .. #klawisze .. ")")
local maF10 = false
for _, k in ipairs(klawisze) do if k.code == 0x01000030 + 9 and k.mod == 0 then maF10 = true end end
ok(maF10, "klawisz F10")
ok(aliasy["^wl obiekty$"] ~= nil, "komenda wl obiekty")
ok(type(handlery["gmcp.Objects.Data"]) == "function", "nasluch na gmcp.Objects.Data")
local nazwyTrig = {}
for _, t in ipairs(zarejestrowane) do nazwyTrig[t.name] = true end
for _, n in ipairs({ "exp-atak-przyjety", "exp-nowy-cel", "exp-zabity", "exp-zabity-druzyna",
                     "exp-uciekl", "exp-panika-ucieczka", "exp-przybyl", "exp-szereg",
                     "exp-zaslona-jest", "exp-szereg-cooldown", "exp-brak-najemnika",
                     "exp-modlitwa-wolna", "exp-modlitwa-czekaj", "exp-skupienie-wolne",
                     "exp-skupienie-czekaj" }) do
  ok(nazwyTrig[n] == true, "trigger " .. n)
end
ok(L.tryb == nil, "lazik startuje w trybie zielarskim (L.tryb = nil)")

-- ===========================================================================
print("\n-- odczyt gmcp.Objects: kto jest kim --")
-- ===========================================================================
ustawObecnych({
  { desc = "przygarbiony krepy gobor", atakuje = true },
  { desc = "brudny garbaty gobor" },
  { desc = "cialo starego niskiego gobora" },
  { desc = "Zaremek", player = 1 },
  { desc = "wierzchowiec bojowy", typ = "horse" },
})
local lista = E.obiekty()
ok(lista ~= nil and #lista == 7, "E.obiekty() czyta wszystkie wpisy z Data  (" .. tostring(lista and #lista) .. ")")
local role = {}
for _, o in ipairs(lista) do role[o.desc] = E.rola(o) end
rowne(role["Indra"], "ja", "avatar = 1 to ja")
rowne(role["Gorzom"], "druzyna", "team = 1 to druzyna")
rowne(role["przygarbiony krepy gobor"], "mob", "gobor to mob")
rowne(role["cialo starego niskiego gobora"], "cialo", "'cialo ...' odsiane")
rowne(role["Zaremek"], "gracz", "player = 1 to gracz")
rowne(role["wierzchowiec bojowy"], "sluga", "entity_type = horse to sluga")
local wrogowie = E.wrogowie(lista)
rowne(#wrogowie, 1, "wrog = ten, ktory bije mnie albo druzyne (attack_num)")
-- zabezpieczenie: gdy serwer nie oznaczy mnie avatarem, rozpoznaje mnie po imieniu
_G.gmcp.Char = { Vitals = { self = 1, nazwa = "Indra", Hp = 13, Mana = 5, Fatigue = 9 } }
local bezAvatara = { desc = "Indra", avatar = 0, team = 0, player = 1, mercenary = 0,
                     enemy = 0, hp = 13, team_rank = 0, attack_num = 0, entity_type = "player" }
rowne(E.rola(bezAvatara), "ja", "bez avatara poznaje mnie po imieniu z GMCP")
rowne(E.mojeImie(), "indra", "E.mojeImie() z gmcp.Char.Vitals")
rowne(wrogowie[1].desc, "przygarbiony krepy gobor", "  wlasnie ten")
local gat = {}
for _, o in ipairs(lista) do gat[o.desc] = o.gatunek end
rowne(gat["przygarbiony krepy gobor"], "gobor", "gatunek z nazwy: gobor")
rowne(gat["Indra"], "indr", "gatunek liczony tez dla mnie (nieuzywany)")

-- REGRESJA z gry 25.09.2026: gmcp.Objects.Data to PACZKA ZMIAN, nie stan.
-- Kto jest obecny, mowi Nums; dane bierzemy z narastajacej tabeli paczki.
ustawObecnych({ { desc = "brudny garbaty gobor" }, { desc = "stary niski gobor" } })
local przedtem = #E.obiekty()
rowne(przedtem, 4, "pelna lista: ja, najemnik i dwa moby")
-- serwer przysyla delte tylko o JEDNYM mobie (reszta bez zmian)
local jedenId = nil
for _, o in ipairs(obiekty) do if o.desc == "stary niski gobor" then jedenId = o.id end end
wyslijObiekty({ [jedenId] = true })
local po = E.obiekty()
rowne(#po, 4, "po delcie o jednym obiekcie lista nadal ma wszystkich obecnych")
local function ileMobow(lista)
  local n = 0
  for _, o in ipairs(lista) do if E.rola(o) == "mob" then n = n + 1 end end
  return n
end
rowne(ileMobow(po), 2, "  oba moby sa widoczne")
-- id, ktore ZNIKNELO z Nums, nie moze sie liczyc, choc siedzi jeszcze w Data
local stareData = _G.gmcp.Objects.Data
usunMoba("stary niski gobor")
_G.gmcp.Objects.Data = stareData          -- Data ze starym mobem, Nums juz bez niego
local poWyjsciu = E.obiekty()
rowne(#poWyjsciu, 3, "mob nieobecny w Nums NIE jest liczony (choc jest w Data)")
rowne(ileMobow(poWyjsciu), 1, "  zostal jeden mob")
-- brak Nums (gdyby serwer go nie przyslal): bierzemy, co mamy
_G.gmcp.Objects.Nums = nil
ok(#E.obiekty() >= 3, "bez Nums dziala na tym, co wiemy")

-- entity_type: mob to "living"; cos innego = "inne" i tego nie atakujemy
ustawObecnych({ { desc = "brudny garbaty gobor" }, { desc = "dziwne cos", typ = "vehicle" } })
local role2 = {}
for _, o in ipairs(E.obiekty()) do role2[o.desc] = E.rola(o) end
rowne(role2["brudny garbaty gobor"], "mob", "entity_type = living to mob")
rowne(role2["dziwne cos"], "inne", "nieznany entity_type = 'inne' (nie atakujemy)")

-- ===========================================================================
print("\n-- biala lista celow na obszar --")
-- ===========================================================================
-- Zasiew: katalog znalezisk zbrojowni, skad = walka, rozne okazy.
local zb = wl.zbrojownia
local function dodajHistorie(obszar, zrodlo, ile)
  for i = 1, (ile or 1) do
    zb.znaleziska:dodaj{ nazwa = "co-" .. i, rdzen = "co", zrodlo = zrodlo, skad = "walka",
                         gatunek = wl.lup.gatunek(zrodlo), obszar = obszar, lokacja = "", idLokacji = "x" }
  end
end
dodajHistorie("Gobory", "przygarbiony krepy gobor", 2)
dodajHistorie("Gobory", "brudny garbaty gobor", 1)
dodajHistorie("Gobory", "stary niski gobor", 1)
dodajHistorie("Gobory", "okrutny wladczy hobgobor", 1)   -- tylko 1 okaz
dodajHistorie("Gobory", "zawistny lysy ork", 1)          -- Orchia: 1 ork, za malo
E.zapomnijCache()
local biala, skad = E.bialaLista("Gobory")
ok(biala["gobor"] == true, "gobor wchodzi na liste (3 rozne okazy)")
ok(biala["hobgobor"] == nil, "hobgobor NIE wchodzi (1 okaz, prog 3)")
ok(biala["ork"] == nil, "ORK NIE wchodzi na Orchii (1 okaz) - o to chodzilo")
ok(skad["gobor"]:find("historia"), "karta powie, skad sie wzial: " .. tostring(skad["gobor"]))

-- Srodziemie: tam orki bijemy, bo jest historia
dodajHistorie("Dol-Guldur, Wieza", "smierdzacy krostowaty ork", 1)
dodajHistorie("Dol-Guldur, Wieza", "zawistny dlugoreki ork", 1)
dodajHistorie("Dol-Guldur, Wieza", "nikczemny lysy ork", 1)
E.zapomnijCache()
ok(E.bialaLista("Dol-Guldur, Wieza")["ork"] == true, "ork wchodzi w Dol-Guldur (3 okazy) - tam wolno")
-- dziedziczenie po regionie
dodajHistorie("Moria, Kopalnia03", "wielki troll", 2)
dodajHistorie("Moria, Kopalnia03", "stary troll", 1)
dodajHistorie("Moria, Kopalnia03", "jaskiniowy troll", 1)
E.zapomnijCache()
ok(E.bialaLista("Moria, Kopalnia07")["troll"] == true, "nowa kopalnia dziedziczy liste regionu Moria")
-- REGRESJA z gry 25.09.2026: zapas po regionie pytal o obszar ROWNY regionowi,
-- a w bazie sa tylko pelne sciezki ("Moria, Kopalnia03") - wiec nigdy nie dzialal.
ok(next(E.okazyZHistorii("Moria")) == nil, "obszar dokladnie 'Moria' nie istnieje w bazie")
ok((E.okazyZHistorii("Moria", true)["troll"] or 0) >= 3, "za to region 'Moria' zbiera okazy z podobszarow")
-- i tak samo dla jaskin goblinow (przypadek z gry)
dodajHistorie("Gory, Jaskinie_Goblinow", "wyrosniety pobliskniony goblin", 1)
dodajHistorie("Gory, Jaskinie_Goblinow", "garbaty maly goblin", 1)
dodajHistorie("Gory, Jaskinie_Goblinow", "kablakonogi dlugoreki goblin", 1)
E.zapomnijCache()
ok(E.bialaLista("Gory, Jaskinie_Goblinow2")["goblin"] == true,
   "siostrzana jaskinia goblinow dziedziczy goblina po regionie 'Gory'")
-- stala lista zakazanych
dodajHistorie("Bagna, MartweBagna", "wysoki elf", 1)
dodajHistorie("Bagna, MartweBagna", "stary elf", 1)
dodajHistorie("Bagna, MartweBagna", "mlody elf", 1)
dodajHistorie("Bagna, MartweBagna", "brodaty mezczyzna", 3)
E.zapomnijCache()
local bagna = E.bialaLista("Bagna, MartweBagna")
ok(bagna["elf"] == nil, "elf nigdy nie wchodzi (E.NIGDY), choc sa 3 okazy")
ok(bagna["mezczyzn"] == nil, "mezczyzna nigdy nie wchodzi")
ok(next(bagna) == nil, "Bagna zostaja bez celow - bot tam nie zaatakuje")
-- imiona najemnikow: bramka uczy sie ich z linii gry
ok(E.zakazany("gorzom") == false, "przed poznaniem imienia 'gorzom' nie jest zakazany")
linia("Wzywasz Gorzoma, placac 30 zlotych i 48 srebrnych monet.")
ok(wl.najemnik.czyZnany("Gorzom") == true, "bramka najemnika poznala Gorzoma")
ok(E.zakazany("gorzom") == true, "imie najemnika jest zakazane jako gatunek")

-- wpis uzytkownika
_G.gmcp = _G.gmcp or {}
_G.gmcp.Room = { Info = { id = "start", obszar = "Gobory" }, Glance = { id = "start", nazwa = "W obozie goborow.", wyjscia = {} } }
L.stan.tutaj.obszar = "Gobory"
E.dopusc("hobgobor", true)
ok(E.bialaLista("Gobory")["hobgobor"] == true, "'lazik exp cele +hobgobor' dopuszcza")
E.dopusc("gobor", false)
ok(E.bialaLista("Gobory")["gobor"] == nil, "'lazik exp cele -gobor' zabrania, choc historia mowi inaczej")
E.dopusc("gobor", true)
ok(E.bialaLista("Gobory")["gobor"] == true, "i z powrotem")
ok(E.dopusc("elf", true) == false, "dopuszczenie elfa odrzucone (stala lista)")

-- ===========================================================================
print("\n-- pelny obieg: dwie lokacje, tryb zaslona --")
-- ===========================================================================
lokacja("A", "W obozie goborow.", { e = "B" },
        { { desc = "przygarbiony krepy gobor" }, { desc = "brudny garbaty gobor" } })
lokacja("B", "W obozie goborow.", { w = "A" }, { { desc = "stary niski gobor" } })
tu = nil
wejdz("A")
witalne(13, 9)
E.ustaw("tryb", "zaslona")
E.ustaw("odstep", 0)
-- Czekanie na zasadzki (Moria, 29.09.2026) wydluza KAZDE wejscie do pustej
-- lokacji, a scenografia ponizszych testow zaklada ruch od razu. Wlaczamy je
-- tylko we wlasnym bloku, na koncu pliku.
E.ustaw("czekaj", 0)
wyczysc()
ok(E.start("") == true, "lazik exp start")
rowne(L.tryb and L.tryb.nazwa, "exp", "lazik chodzi w trybie exp")
ok(L.u("teren") == false, "filtr terenu WYLACZONY w trybie exp (obozy i korytarze)")
ok(L.u("obszar") == true, "zamek na obszar wlaczony")
tyknij(1.0)
rowne(ostatnie(), "gzabij wszystkich", "w lokacji poszlo 'gzabij wszystkich'")
linia("Atakujesz przygarbionego krepego gobora i brudnego garbatego gobora.")
tyknij(2.0)
ok(wyslanoKiedys("przejdz za najemnika"), "tryb zaslona: poszlo 'przejdz za najemnika'")
linia("Zaczynasz zmieniac swoja pozycje w szeregu.")
linia("Przechodzisz do drugiego szeregu druzyny, chowajac sie za Gorzoma.")
ok(E.stan.walka.zaslonieta == true, "zaslona potwierdzona")
rowne(E.stan.faza, "walka", "faza: walka")
zabij("przygarbiony krepy gobor")
rowne(E.stan.walka.zabitych, 1, "policzone pierwsze zabicie")
linia("Koncentrujesz sie na walce z brudnym garbatym goborem.")
tyknij(3.0)
ok(E.stan.faza == "walka", "przy zywym mobie nadal walka")
wyczysc()
zabij("brudny garbaty gobor", "Gorzom")
rowne(E.stan.walka.zabitych, 2, "zabicie najemnika tez sie liczy")
tyknij(1.0)
rowne(E.stan.faza, "po-walce", "po ostatnim wrogu: faza po-walce")
ok(ostatnie() == nil, "w fazie po-walce NIC nie wysylamy (Twoj trigger lupu pracuje)")
-- linie lupu odswiezaja cisze
linia("> Wkladasz 42 srebrne monety do otwartego skorzanego mocnego plecaka.")
tyknij(2.0)
ok(ostatnie() == nil, "linia lupu odsunela cisze")
tyknij(3.0)
rowne(ostatnie(), "e", "po ciszy lazik ruszyl dalej")
ok(tekstEkranu():find("czysto: zabitych 2"), "podsumowanie lokacji na ekranie")
ruch()
tyknij(3.0)
ok(wyslanoKiedys("gzabij wszystkich"), "druga lokacja: znowu 'gzabij wszystkich'")
linia("Atakujesz starego niskiego gobora.")
tyknij(1.0)
zabij("stary niski gobor")
tyknij(4.0)
ok(E.licznik.zabic == 3, "licznik zabic = 3")
ok(E.licznik.walk == 2, "licznik walk = 2")
L.zatrzymaj("koniec testu", true)
ok(E.stan.aktywny == false, "stop lazika wygasza expowisko")

-- gesta seria zdarzen nie moze zaglodzic pulsu (przyspieszenie ma OSOBNY timer
-- "pobudka"; gdyby przestawialo "puls", ten nigdy by nie odpalil)
tu = nil
wejdz("A")
witalne(13, 9)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz przygarbionego krepego gobora i brudnego garbatego gobora.")
rowne(E.stan.faza, "walka", "walka trwa")
for i = 1, 40 do
  handlery["gmcp.Objects.Data"]("gmcp.Objects.Data")
  tyknij(0.3)
end
rowne(E.stan.faza, "walka", "po 40 odswiezeniach GMCP nadal walka (a nie zawieszenie)")
usunMoba("przygarbiony krepy gobor")
usunMoba("brudny garbaty gobor")
tyknij(4.0)
rowne(E.stan.faza, "spoczynek", "puls dziala: po smierci ostatniego konczy walke")
L.zatrzymaj("koniec", true)

-- ===========================================================================
print("\n-- tryb 'sam': bez komendy zaslony --")
-- ===========================================================================
lokacja("C", "W obozie goborow.", { e = "D" }, { { desc = "wlochaty zwinny gobor" } })
lokacja("D", "W obozie goborow.", { w = "C" }, {})
tu = nil
wejdz("C")
witalne(13, 9)
E.ustaw("tryb", "sam")
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ok(wyslanoKiedys("gzabij wszystkich"), "tryb sam: atak jest")
ok(not wyslanoKiedys("przejdz za najemnika"), "tryb sam: komendy zaslony NIE MA")
linia("Atakujesz wlochatego zwinnego gobora.")
zabij("wlochaty zwinny gobor")
tyknij(4.0)
ok(wyslanoKiedys("e"), "po wyczyszczeniu idzie dalej")
ruch()
wyczysc()
tyknij(3.0)
ok(not wyslanoKiedys("gzabij wszystkich"), "pusta lokacja: NIE atakuje")
ok(tekstEkranu():find("pusto"), "mowi, ze pusto")
L.zatrzymaj("koniec", true)
E.ustaw("tryb", "zaslona")

-- ===========================================================================
print("\n-- mob spoza listy --")
-- ===========================================================================
lokacja("E1", "W obozie goborow.", { e = "E2" }, { { desc = "okrutny wladczy hobgobor" } })
lokacja("E2", "W obozie goborow.", { w = "E1" }, {})
E.dopusc("hobgobor", false)
tu = nil
wejdz("E1")
witalne(13, 9)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ok(not wyslanoKiedys("gzabij wszystkich"), "mob spoza listy: nie atakuje")
ok(tekstEkranu():find("cele %+hobgobor"), "podpowiada 'lazik exp cele +hobgobor'")
L.zatrzymaj("koniec", true)

-- ten sam mob, ale NAS atakuje -> stop z podpowiedzia
lokacja("E3", "W obozie goborow.", { e = "E4" }, { { desc = "okrutny wladczy hobgobor", atakuje = true } })
lokacja("E4", "W obozie goborow.", { w = "E3" }, {})
tu = nil
wejdz("E3")
witalne(13, 9)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ok(L.stan.aktywny == false, "mob spoza listy, ktory nas bije: STOP")
ok(tekstEkranu():find("atakuje mnie"), "ramka mowi, kto nas bije")

-- ===========================================================================
print("\n-- gracz i boss w lokacji --")
-- ===========================================================================
lokacja("G1", "W obozie goborow.", { e = "G2" }, { { desc = "brudny garbaty gobor" }, { desc = "Zaremek", player = 1 } })
lokacja("G2", "W obozie goborow.", { w = "G1" }, {})
tu = nil
wejdz("G1")
witalne(13, 9)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ok(L.stan.aktywny == false, "gracz w lokacji: STOP")
ok(tekstEkranu():find("jest gracz"), "ramka mowi o graczu")

-- boss ze slownika wl.bossowie
local bossNazwa = nil
for _, w in ipairs(wl.bossowie.SPIS or {}) do
  if w.nazwa and w.nazwa ~= "" then bossNazwa = w.nazwa; break end
end
ok(bossNazwa ~= nil, "slownik bossow ma z czego wziac boss: " .. tostring(bossNazwa))
if bossNazwa then
  lokacja("G3", "W obozie goborow.", { e = "G4" }, { { desc = bossNazwa } })
  lokacja("G4", "W obozie goborow.", { w = "G3" }, {})
  -- boss musi byc tez na bialej liscie, zeby test dotyczyl WYLACZNIE strazy bossa
  E.dopusc(wl.lup.gatunek(bossNazwa), true)
  tu = nil
  wejdz("G3")
  witalne(13, 9)
  L.zapomnij()
  wyczysc()
  E.start("")
  tyknij(3.0)
  ok(L.stan.aktywny == false, "boss w lokacji: STOP")
  ok(tekstEkranu():find("BOSS"), "ramka mowi o bossie")
  E.ustaw("boss", false)
  tu = nil
  wejdz("G3")
  L.zapomnij()
  wyczysc()
  E.start("")
  tyknij(3.0)
  ok(wyslanoKiedys("gzabij wszystkich"), "'lazik exp boss wyl' pozwala go bic")
  L.zatrzymaj("koniec", true)
  E.ustaw("boss", true)
  E.dopusc(wl.lup.gatunek(bossNazwa), false)
end

-- ===========================================================================
print("\n-- nowy mob w trakcie walki --")
-- ===========================================================================
lokacja("H1", "W obozie goborow.", { e = "H2" }, { { desc = "brudny garbaty gobor" } })
lokacja("H2", "W obozie goborow.", { w = "H1" }, {})
tu = nil
wejdz("H1")
witalne(13, 9)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
zabij("brudny garbaty gobor")
-- przed cisza przychodzi nowy
ustawObecnych({ { desc = "stary krepy gobor" } })
wyczysc()
linia("Stary krepy gobor przybywa z polnocy.")
tyknij(2.0)
ok(wyslanoKiedys("gzabij wszystkich"), "nowy mob w lokacji: jeszcze raz 'gzabij wszystkich'")
rowne(E.licznik.nowych, 1, "policzone przybycie")
linia("Atakujesz starego krepego gobora.")
zabij("stary krepy gobor")
tyknij(4.0)
ok(wyslanoKiedys("e"), "po nim idzie dalej")
L.zatrzymaj("koniec", true)

-- ===========================================================================
print("\n-- szeregi --")
-- ===========================================================================
lokacja("S1", "W obozie goborow.", { e = "S2" }, { { desc = "brudny garbaty gobor" } })
lokacja("S2", "W obozie goborow.", { w = "S1" }, {})
-- Do testu odwrotu: O1 ma DWA wyjscia (n, s), O3 tez zajete, O4 puste.
lokacja("O1", "W obozie goborow.", { n = "O3", s = "O2" }, { { desc = "brudny garbaty gobor", atakuje = true } })
lokacja("O2", "W obozie goborow.", { n = "O1" }, {})
lokacja("O3", "W obozie goborow.", { n = "O4", s = "O1" }, { { desc = "stary niski gobor", atakuje = true } })
lokacja("O4", "W obozie goborow.", { s = "O3" }, {})
tu = nil
wejdz("S1")
witalne(13, 9)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
-- juz stoi przed toba = zaslona jest
E.stan.walka.zaslonieta = false
linia("Alez Gorzom stoi przed toba...")
ok(E.stan.walka.zaslonieta == true, "'Alez Gorzom stoi przed toba...' = juz zaslonieta")
-- nie wyszlo: pierwszy szereg -> ponowienie
wyczysc()
linia("Przechodzisz do pierwszego szeregu druzyny, bo z tylu nie ma miejsca.")
ok(E.stan.walka.zaslonieta == false, "pierwszy szereg = bez zaslony")
tyknij(E.ZASLONA_PONOW_S + 0.5)
ok(wyslanoKiedys("przejdz za najemnika"), "ponawia komende zaslony")
-- cooldown szeregow
wyczysc()
linia("Musisz sie skupic po ostatniej zmianie szeregow!")
tyknij(E.ZASLONA_PONOW_S + 0.5)
ok(wyslanoKiedys("przejdz za najemnika"), "po cooldownie szeregow ponawia")
-- brak najemnika: gra nie rozumie komendy
wyczysc()
E.zaslon()
linia("Przejdz gdzie? Do przodu? Do tylu? Za kogo? Przed kogo?")
ok(tekstEkranu():find("najemnika przy mnie nie ma"), "'Przejdz gdzie?' = brak najemnika")
-- ta sama linia bez naszej komendy nie ma znaczenia
E.stan.walka.zaslonaWyslana = 0
wypisane = {}
linia("Nie widzisz przy sobie nikogo takiego.")
ok(tekstEkranu():find("najemnika przy mnie nie ma") == nil, "ta linia poza kontekstem zaslony jest ignorowana")
-- puls: wypadlem do pierwszego szeregu -> wraca za najemnika
E.skasuj("zaslona")
wyczysc()
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { szereg = 1, szeregNajemnika = 1 })
E.puls()
ok(wyslanoKiedys("przejdz za najemnika"), "puls widzi 1. szereg w GMCP i wraca za najemnika")
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { szereg = 2, szeregNajemnika = 1 })
E.puls()
ok(E.stan.walka.zaslonieta == true, "szereg 2 w GMCP = zaslonieta")
L.zatrzymaj("koniec", true)

-- ===========================================================================
print("\n-- leczenie najemnika --")
-- ===========================================================================
tu = nil
wejdz("S1")
witalne(13, 9)
L.zapomnij()
E.ustaw("lecz", 11)
witalneMana(13, 9, 10)
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
wyczysc()
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { hpNajemnika = 12, szereg = 2 })
E.puls()
ok(not wyslanoKiedys("/mlekn"), "zdrowy najemnik (12/13, jedna kreska) - nie lecze")
-- 10/13 przy pelnej manie: leczymy (odwrot dopiero od 6/13, a bez many od 8/13)
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { hpNajemnika = 10, szereg = 2 })
E.puls()
ok(wyslanoKiedys("/mlekn"), "ranny najemnik (10/13) - poszlo /mlekn")
wyczysc()
E.puls()
ok(not wyslanoKiedys("/mlekn"), "nie lecze drugi raz od razu (skupienie zajete)")
linia("W twym umysle pobrzmiewaja jeszcze slowa poprzednich modlitw, ochlon.")
tyknij(E.LECZ_ODSTEP_S + 1)
E.puls()
ok(not wyslanoKiedys("/mlekn"), "cooldown skupienia: nie rzucam")
linia("Czujesz, ze mozesz ponownie oddac sie naboznemu skupieniu przed modlitwa.")
E.puls()
ok(wyslanoKiedys("/mlekn"), "po 'mozesz ponownie oddac sie skupieniu' lecze znowu")
wyczysc()
linia("Czujesz, ze Graam nie wyslucha jeszcze tej modlitwy.")
linia("Czujesz, ze mozesz ponownie oddac sie naboznemu skupieniu przed modlitwa.")
tyknij(E.LECZ_ODSTEP_S + 1)
E.puls()
ok(not wyslanoKiedys("/mlekn"), "cooldown modlitwy: nie rzucam")
linia("Czujesz, ze Graam zezwoli ci ponownie odwolac sie do modlitwy leczenie ciezkich ran.")
E.puls()
ok(wyslanoKiedys("/mlekn"), "po 'Graam zezwoli ... leczenie ciezkich ran' lecze")
-- inna modlitwa nie odblokowuje leczenia
E.stan.modlitwa = false
E.stan.skupienie = true
E.stan.ostatnieLeczenie = 0
wyczysc()
linia("Czujesz, ze Graam zezwoli ci ponownie odwolac sie do modlitwy swietlista lanca.")
E.puls()
ok(not wyslanoKiedys("/mlekn"), "gotowa lanca nie znaczy gotowe leczenie")
E.ustaw("lecz", 0)
wyczysc()
E.stan.modlitwa = true; E.stan.skupienie = true; E.stan.ostatnieLeczenie = 0
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { hpNajemnika = 2 })
E.puls()
ok(not wyslanoKiedys("/mlekn"), "'lazik exp lecz 0' wylacza leczenie")
E.ustaw("lecz", 7)
L.zatrzymaj("koniec", true)

-- ===========================================================================
print("\n-- wsparcie (/nw) --")
-- ===========================================================================
tu = nil
wejdz("S1")
witalne(13, 9)
L.zapomnij()
E.ustaw("wsparcie", true)
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
wyczysc()
linia("Koncentrujesz sie na walce z brudnym garbatym goborem.")
ok(wyslanoKiedys("/nw"), "wsparcie wl: po nowym celu idzie /nw")
E.ustaw("wsparcie", false)
wyczysc()
linia("Koncentrujesz sie na walce z brudnym garbatym goborem.")
ok(not wyslanoKiedys("/nw"), "wsparcie wyl: nic nie idzie")
L.zatrzymaj("koniec", true)

-- ===========================================================================
print("\n-- leczenie wg reguly 'dwie kreski' (uzytkownik 27.09.2026) --")
-- ===========================================================================
rowne(E.DOMYSLNE.lecz, 11, "domyslny prog leczenia najemnika = 11/13 (dwie kreski w dol)")
rowne(E.DOMYSLNE.leczMnie, 0, "siebie w walce NIE leczymy (jeden cooldown, dwoch pacjentow)")
rowne(E.DOMYSLNE.zTylu, true, "czarujemy tylko z 2. szeregu")
tu = nil
wejdz("S1")
witalne(13, 9)
L.zapomnij()
E.ustaw("lecz", 11)
E.ustaw("zTylu", true)
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
E.stan.skupienie = true; E.stan.modlitwa = true; E.stan.ostatnieLeczenie = 0
wyczysc()
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { hpNajemnika = 12, szereg = 2 })
E.puls()
ok(not wyslanoKiedys("/mlekn"), "najemnik 12/13 (jedna kreska) - nie leczymy, bo czar by sie zmarnowal")
E.stan.skupienie = true; E.stan.modlitwa = true; E.stan.ostatnieLeczenie = 0
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { hpNajemnika = 11, szereg = 2 })
wyczysc()
E.puls()
ok(wyslanoKiedys("/mlekn"), "najemnik 11/13 (dwie kreski) - leczymy")

-- z PIERWSZEGO szeregu nie czarujemy: "czesto czary wtedy nie wchodza"
E.stan.skupienie = true; E.stan.modlitwa = true; E.stan.ostatnieLeczenie = 0
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { hpNajemnika = 8, szereg = 1 })
wyczysc()
E.puls()
ok(not wyslanoKiedys("/mlekn"), "z 1. szeregu NIE leczymy, choc najemnik ma 8/13")
ok(wyslanoKiedys(E.KOMENDA_ZASLONY), "  ...zamiast tego chowamy sie za niego")
-- i po zaslonie leczymy
linia("Przechodzisz do drugiego szeregu druzyny, chowajac sie za Gorzoma.")
rowne(E.stan.walka.szereg, 2, "  gra potwierdzila 2. szereg")
E.stan.skupienie = true; E.stan.modlitwa = true; E.stan.ostatnieLeczenie = 0
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { hpNajemnika = 8, szereg = 2 })
wyczysc()
E.puls()
ok(wyslanoKiedys("/mlekn"), "  ...a z 2. szeregu juz tak")

-- odpowiedz gry: "jedna z ran" = rzucone za wczesnie
local przedZ = E.licznik.leczZaWczesnie or 0
linia("Wyciagasz reke nad zranione miejsce Gorzoma, szepczac slowa zaklecia. Chwile pozniej pojawia sie pulsujace, blekitne swiatlo, ktore wnikajac w cialo, zasklepia i leczy jedna z ran.")
rowne(E.licznik.leczZaWczesnie, przedZ + 1, "'jedna z ran' liczy sie jako leczenie za wczesnie")
local przedT = E.licznik.leczTrafione or 0
linia("Wyciagasz reke nad zranione miejsce Gorzoma, szepczac slowa zaklecia. Chwile pozniej pojawia sie pulsujace, blekitne swiatlo, ktore wnikajac w cialo, zasklepia i leczy kilka ran.")
rowne(E.licznik.leczTrafione, przedT + 1, "'kilka ran' liczy sie jako trafione")
L.zatrzymaj("koniec bloku", true)

-- ===========================================================================
print("\n-- mana: pierwszy szereg ZAMIAST leczenia --")
-- ===========================================================================
-- Uzytkownik: "czasami wybieram wejscie przed niego, jak mam malo many".
rowne(E.DOMYSLNE.manaPrzod, 2, "domyslnie: mana 2/11 i mniej -> przed najemnika")
-- Ten blok bada SAM mechanizm szeregow, wiec listy czarow nie ruszamy
-- (29.09.2026: przy 'magia auto' pierwszy szereg jest ostatecznoscia - modul
-- najpierw zdejmuje czary i czeka E.MANA_PO_ZDJECIU_S. Osobny test nizej.)
E.ustaw("magia", "nie")
tu = nil
wejdz("S1")
witalne(13, 9)
L.zapomnij()
E.ustaw("lecz", 11)
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
-- mana pelna: nie ruszamy szeregow
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { hpNajemnika = 8, szereg = 2 })
witalneMana(13, 9, 10)
wyczysc()
E.puls()
ok(not wyslanoKiedys(E.KOMENDA_PRZODU), "mana 10/11 - nie ide przed najemnika")
-- mana na dnie, a najemnik poobijany: zamiana szeregow
witalneMana(13, 9, 1)
wyczysc()
E.puls()
ok(wyslanoKiedys(E.KOMENDA_PRZODU), "mana 1/11 i ranny najemnik - ide przed niego")
ok(wyslanoKiedys(E.KOMENDA_NAJM_TYL), "  ...i rozkazuje mu do tylu (zamiana, nie samo wyjscie)")
ok(E.stan.przodZBrakuMany == true, "  ...zapamietane, ze stoje z przodu swiadomie")
ok(tekstEkranu():find("nie mam czym leczyc", 1, true) ~= nil, "  ...i mowi dlaczego")
-- z przodu nie leczymy i nie wracamy sami za najemnika
E.stan.skupienie = true; E.stan.modlitwa = true; E.stan.ostatnieLeczenie = 0
wyczysc()
E.puls()
ok(not wyslanoKiedys("/mlekn"), "  z przodu nie leczymy")
ok(not wyslanoKiedys(E.KOMENDA_ZASLONY), "  ...i nie chowamy sie z powrotem, dopoki mana nie wroci")
-- mana odrosla: wracamy za niego
tyknij(E.PRZOD_ODSTEP_S + 1)
witalneMana(13, 9, 6)
wyczysc()
E.puls()
ok(wyslanoKiedys(E.KOMENDA_ZASLONY), "mana 6/11 - wracam za najemnika")
ok(E.stan.przodZBrakuMany == false, "  ...i znow moge leczyc")
L.zatrzymaj("koniec bloku", true)
E.ustaw("magia", E.DOMYSLNE.magia)

-- ===========================================================================
print("\n-- odwrot z walki: wyjdz, wylecz sie, wroc --")
-- ===========================================================================
rowne(E.DOMYSLNE.odwrot, true, "odwrot domyslnie wlaczony")
rowne(E.DOMYSLNE.hpOdwrot, 7, "prog odwrotu 7/13")
rowne(E.DOMYSLNE.hpWrot, 11, "lecze sie do 11/13")
tu = nil
wejdz("S2")                          -- zaczynamy tam, gdzie bedzie walka
ustawObecnych({ { desc = "brudny garbaty gobor", atakuje = true } })
witalne(13, 9)
L.zapomnij()
E.lokacja("S1").kiedy = zegar        -- S1 wyczyszczone: jest gdzie uciekac
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
ok(E.stan.faza == "atak" or E.stan.faza == "walka", "walka w S2  (faza: " .. tostring(E.stan.faza) .. ")")
wyczysc()
-- kondycja leci na 6/13 -> odwrot
witalne(6, 9)
ok(E.stan.faza == "odwrot", "kondycja 6/13 (prog 7) -> odwrot  (faza: " .. tostring(E.stan.faza) .. ")")
ok(L.stan.aktywny == true, "  ...lazik NIE stanal")
ok(tekstEkranu():find("ODWROT", 1, true) ~= nil, "  ...ramka o odwrocie")
rowne(E.stan.odwrot and E.stan.odwrot.zId, "S2", "  ...pamietam, skad uciekam")
local k1 = ostatnie()
ok(k1 ~= nil and L.ODWROTNE[k1] ~= nil, "  ...i wyslalem kierunek  (" .. tostring(k1) .. ")")

-- S2 ma jedno wyjscie: po zablokowaniu nie ma czym wyjsc -> stop z powodem
wyczysc()
linia("Brudny garbaty gobor blokuje ci droge ucieczki na " .. tostring(L.PELNE[k1 or ""] or k1) .. ".")
tyknij(E.ODWROT_PONOW_S + 0.3)
ok(L.stan.aktywny == false, "jedyne wyjscie zablokowane -> stop")
ok(tekstEkranu():find("nie mam czym wyjsc", 1, true) ~= nil, "  ...i mowi, ze nie ma czym wyjsc")

-- ...a przy dwoch wyjsciach probuje drugiego. O1 ma n i s; przychodzimy z O2
-- (od poludnia), wiec pierwszy wybor to droga POWROTNA - tam wlasnie bylo pusto.
tu = nil
wejdz("O2")
witalne(13, 9)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ruch()                                -- lazik idzie do O1
tyknij(3.0)
rowne(L.stan.tutaj.id, "O1", "jestem w O1")
rowne(L.stan.ostatniKierunek, "n", "  ...przyszedlem z poludnia")
linia("Atakujesz brudnego garbatego gobora.")
wyczysc()
witalne(6, 9)
ok(E.stan.faza == "odwrot", "odwrot z O1  (faza: " .. tostring(E.stan.faza) .. ")")
rowne(ostatnie(), "s", "  ...pierwszy wybor: droga, ktora przyszedlem (tam bylo pusto)")
wyczysc()
linia("Brudny garbaty gobor blokuje ci droge ucieczki na poludnie.")
tyknij(E.ODWROT_PONOW_S + 0.3)
ok(E.stan.faza == "odwrot", "po zablokowaniu nadal odwrot")
rowne(ostatnie(), "n", "  ...probuje drugiego wyjscia")
ok(not L.mapa["O1"].chwilowe["s"],
   "  ...i nie zamyka poludnia na cala sesje (blokada byla chwilowa)")

-- wychodzimy na polnoc do O3; tam tez ktos jest -> idziemy dalej
ruch()                                -- idziemy tam, gdzie modul kazal
ustawObecnych({ { desc = "stary niski gobor", atakuje = true } }, { hp = 6, szereg = 1 })
witalne(6, 9)
tyknij(3.0 + E.ODWROT_ROZEJRZYJ_S)
rowne(L.stan.tutaj.id, "O3", "wyszedlem do O3")
ok(E.stan.faza == "odwrot", "  ...tam tez mnie bija - odwrot trwa  (faza: " .. tostring(E.stan.faza) .. ")")
rowne(ostatnie(), "n", "  ...i NIE wracam na poludnie do O1, z ktorego uciekam")
-- ...i dalej, do pustego O4
ruch()
ustawObecnych({}, { hp = 6, szereg = 1 })
witalne(6, 9)
tyknij(3.0 + E.ODWROT_ROZEJRZYJ_S)
rowne(L.stan.tutaj.id, "O4", "wyszedlem do O4")
ok(E.stan.faza == "leczenie", "cicha lokacja -> leczenie  (faza: " .. tostring(E.stan.faza) .. ")")
ok(wyslanoKiedys("/mlek"), "  ...i od razu lecze siebie (6/13, cel 11/13)")
ok(not wyslanoKiedys("/mlekn"), "  ...a nie najemnika (jest zdrowy)")
-- kolejne rzucenia po komunikatach gry o cooldownach
wyczysc()
linia("W twym umysle pobrzmiewaja jeszcze slowa poprzednich modlitw, ochlon.")
tyknij(E.LECZ_ODSTEP_S + 1)
ok(not wyslanoKiedys("/mlek"), "  zajete skupienie: nie rzucam")
linia("Czujesz, ze mozesz ponownie oddac sie naboznemu skupieniu przed modlitwa.")
tyknij(1.0)
ok(wyslanoKiedys("/mlek"), "  ...po odblokowaniu skupienia rzucam znowu")
-- wyleczony -> wracamy tam, skad uciekalismy (O1)
wyczysc()
ustawObecnych({}, { hp = 12, szereg = 1 })
witalne(12, 9)
tyknij(E.LECZ_PULS_S + 0.5)
ok(tekstEkranu():find("wyleczony", 1, true) ~= nil, "  ...po wyleczeniu mowi 'wyleczony'")
ok(E.stan.faza == "powrot", "  ...i wraca tam, skad uciekal  (faza: " .. tostring(E.stan.faza) .. ")")
ok(tekstEkranu():find("wracam", 1, true) ~= nil, "  ...mowiac ile krokow")
L.zatrzymaj("koniec bloku", true)

-- drugi odwrot z tej samej lokacji w krotkim czasie = stop
tu = nil
wejdz("S1")
witalne(13, 9)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
E.stan.ostatniOdwrotId = "S1"
E.stan.ostatniOdwrotCzas = zegar
linia("Atakujesz brudnego garbatego gobora.")
wyczysc()
witalne(5, 9)
ok(L.stan.aktywny == false, "drugi odwrot z tej samej lokacji -> STOP")
ok(tekstEkranu():find("za mocne", 1, true) ~= nil, "  ...z podpowiedzia, ze expowisko za mocne")

-- odwrot wylaczony: zostaje stary stop przy hpStop
tu = nil
wejdz("S1")
witalne(13, 9)
L.zapomnij()
E.ustaw("odwrot", false)
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
witalne(6, 9)
ok(L.stan.aktywny == true, "odwrot wyl: przy 6/13 (powyzej hpStop 5) lazik idzie dalej")
witalne(4, 9)
ok(L.stan.aktywny == false, "odwrot wyl: przy 4/13 dziala stary prog hpStop")
E.ustaw("odwrot", true)

-- ===========================================================================
print("\n-- 27.09.2026: dlaczego zginal Gorzom (regresje) --")
-- ===========================================================================
-- Log 2026-09-27#07-22-55, linie logiczne 26211-26823:
--   (exp) 12 celow: ...              <- weszlismy w lokacje z DWUNASTOMA mobami
--   gzabij wszystkich
--   przejdz do przodu / narozkaz przejdz do tylu
--   (exp) mana 0/11 - nie mam czym leczyc, ide przed Gorzom
--   Alez jestes juz w pierwszym szeregu.
--   przejdz za najemnika             <- ZAPLANOWANA zaslona cofnela nas za niego
--   ...600 linii ciosow...
--   Gorzom osuwa sie na ziemie w agonii.
--   Jednooki dojrzaly hobgoblin zabil Gorzoma.
-- Cztery bledy naraz: brak limitu celow, brak bramki many, zaslona kasujaca
-- swiadome wyjscie przed najemnika i - najwazniejsze - kondycja NAJEMNIKA
-- nie byla w ogole powodem odwrotu.

rowne(E.DOMYSLNE.maksCelow, 8, "limit celow w lokacji = 8 (7 dalo sie wyczyscic, 12 zabilo najemnika)")
-- 29.09.2026: bramka many WYLACZONA domyslnie. Trzy logi z 28-29.09 pokazaly,
-- ze chronila przed niczym: 26 razy "czekam, bo bez many", w 25 z nich walka
-- i tak trwala (49 trupow padlo w czasie "czekania"), dwa razy skonczylo sie
-- 10-minutowym STOP-em - a mana nie zablokowala w tych logach ANI JEDNEGO
-- czaru. Mechanizm zostaje (dziala po 'lazik exp manawalka [n]'), zmienil
-- sie tylko domyslny prog.
rowne(E.DOMYSLNE.manaWalka, 0, "bramka many domyslnie WYLACZONA (logi 28-29.09)")
rowne(E.DOMYSLNE.hpOdwrotNajm, 6, "kondycja najemnika 6/13 = odwrot")

-- 1. ZA DUZO CELOW: nie wchodzimy
local tlum = {}
for i = 1, 12 do tlum[i] = { desc = "brudny garbaty gobor" } end
tu = nil
wejdz("S2")
ustawObecnych(tlum, { szereg = 1 })
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ok(not wyslanoKiedys(E.KOMENDA_ATAKU), "12 celow (limit 8) - NIE atakuje")
ok(tekstEkranu():find("za duzo celow: 12", 1, true) ~= nil, "  ...i mowi, ile ich bylo")
ok(tekstEkranu():find("makscelow", 1, true) ~= nil, "  ...z podpowiedzia, jak podniesc limit")
rowne(E.licznik.zaTlumnych, 1, "  ...policzone")
L.zatrzymaj("koniec", true)
-- osiem juz wchodzi
local osiem = {}
for i = 1, 8 do osiem[i] = { desc = "brudny garbaty gobor" } end
tu = nil
wejdz("S2")
ustawObecnych(osiem, { szereg = 1 })
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "8 celow (limit 8) - atakuje")
L.zatrzymaj("koniec", true)

-- ===========================================================================
print("\n-- LIMIT CELOW NA OBSZAR (zgloszenie gracza 28.09.2026) --")
-- ===========================================================================
-- "Sa expowiska gdzie mozemy bic 8 wrogow i jest OK, a sa takie gdzie 1 czy 2
-- to max." Wiec limit jest na obszar, a ustawienie ogolne jest tylko zapasem.
rowne(select(1, E.maksCelow("Gobory")), 8, "bez wpisu obowiazuje limit ogolny")
rowne(select(2, E.maksCelow("Gobory")), "wszedzie", "  ...i tak sie przedstawia")
L.stan.tutaj.obszar = "Gobory"
wyczysc()
E.komenda("makscelow 2")
rowne(select(1, E.maksCelow("Gobory")), 2, "'lazik exp makscelow 2' ustawia limit TEGO obszaru")
rowne(select(2, E.maksCelow("Gobory")), "ten obszar", "  ...i wiadomo, skad sie wzial")
rowne(E.ust.maksCelow, 8, "  ...a limit ogolny zostaje bez zmian")
ok(tekstEkranu():find("obszarze Gobory", 1, true) ~= nil, "  ...i mowi, dla jakiego obszaru")
ok(E.limityDb:jeden{ obszar = "Gobory" } ~= nil, "  ...wpis jest w bazie (trwale)")
-- trzy cele przy limicie 2 -> pomijamy lokacje
local trzy = {}
for i = 1, 3 do trzy[i] = { desc = "brudny garbaty gobor" } end
tu = nil
wejdz("S2")
ustawObecnych(trzy, { szereg = 1 })
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ok(not wyslanoKiedys(E.KOMENDA_ATAKU), "3 cele przy limicie 2 dla obszaru - NIE atakuje")
ok(tekstEkranu():find("limit 2, ten obszar", 1, true) ~= nil, "  ...i mowi, skad ten limit")
L.zatrzymaj("koniec", true)
-- dwa cele przy limicie 2 -> wchodzimy
tu = nil
wejdz("S2")
ustawObecnych({ { desc = "brudny garbaty gobor" }, { desc = "stary niski gobor" } }, { szereg = 1 })
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "2 cele przy limicie 2 - atakuje")
L.zatrzymaj("koniec", true)
-- limit ogolny zmieniany osobno i nie rusza wpisu obszaru
wyczysc()
E.komenda("makscelow wszedzie 5")
rowne(E.ust.maksCelow, 5, "'makscelow wszedzie 5' zmienia limit ogolny")
rowne(select(1, E.maksCelow("Gobory")), 2, "  ...a wpis obszaru nadal wygrywa")
rowne(select(1, E.maksCelow("Inny obszar")), 5, "  ...gdzie indziej obowiazuje ogolny")
-- region: wpis na pierwszy czlon obszaru obejmuje podobszary (jak biala lista)
wyczysc()
E.ustawLimit(1, "Bagna")
rowne(select(1, E.maksCelow("Bagna, MartweBagna")), 1, "wpis na REGION obejmuje podobszary")
rowne(select(2, E.maksCelow("Bagna, MartweBagna")), "region Bagna", "  ...i tak sie przedstawia")
E.ustawLimit(3, "Bagna, MartweBagna")
rowne(select(1, E.maksCelow("Bagna, MartweBagna")), 3, "  ...ale wlasny wpis obszaru jest wazniejszy")
-- usuwanie wpisu: z powrotem jak wszedzie
wyczysc()
L.stan.tutaj.obszar = "Gobory"
E.komenda("makscelow usun")
rowne(select(1, E.maksCelow("Gobory")), 5, "'makscelow usun' wraca do limitu ogolnego")
rowne(select(2, E.maksCelow("Gobory")), "wszedzie", "  ...i tak sie przedstawia")
ok(E.limityDb:jeden{ obszar = "Gobory" } == nil, "  ...wpis skasowany z bazy")
-- karta
wyczysc()
E.komenda("makscelow")
ok(tekstEkranu():find(tytul("LIMIT CELOW"), 1, true) ~= nil, "'lazik exp makscelow' bez liczby pokazuje karte")
ok(tekstEkranu():find("Bagna", 1, true) ~= nil, "  ...ze spisem obszarow z wlasnym limitem")
wyczysc()
E.komenda("makscelow ile")
ok(tekstEkranu():find("makscelow", 1, true) ~= nil, "bzdura w argumencie -> podpowiedz skladni")
-- porzadki: wracamy do stanu domyslnego, zeby dalsze testy mialy limit 8
E.ustawLimit(-1, "Bagna")
E.ustawLimit(-1, "Bagna, MartweBagna")
E.ustaw("maksCelow", 8)
E.zapomnijCache()
rowne(select(1, E.maksCelow("Gobory")), 8, "po porzadkach znowu limit ogolny 8")

-- 2. BRAMKA MANY: bez many nie zaczynamy walki
-- Domyslnie wylaczona (patrz wyzej) - wlaczamy ja na czas tego testu, bo sam
-- mechanizm ma dzialac dla kogos, kto go sobie ustawi.
E.ustaw("manaWalka", 3)
tu = nil
wejdz("S1")
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ustawObecnych({ { desc = "brudny garbaty gobor" }, { desc = "stary niski gobor" } }, { szereg = 1 })
witalneMana(13, 9, 0)                    -- mana na zerze, jak w logu
wyczysc()
E.wLokacji()
ok(not wyslanoKiedys(E.KOMENDA_ATAKU), "mana 0/11 - walki nie zaczynam")
rowne(E.stan.faza, "pauza", "  ...faza: pauza")
ok(tekstEkranu():find("nie wylecze najemnika", 1, true) ~= nil, "  ...i mowi dlaczego")
-- mana wrocila -> wchodzimy
witalneMana(13, 9, 8)
wyczysc()
tyknij(E.ZDROWIE_S + 1)
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "mana 8/11 - ruszam do walki")
-- mana nie wraca przez manaCzekanieMaks -> stop z podpowiedzia
L.zatrzymaj("koniec", true)
tu = nil
wejdz("S1")
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { szereg = 1 })
witalneMana(13, 9, 0)
E.wLokacji()
wyczysc()
tyknij(E.ust.manaCzekanieMaks + E.ZDROWIE_S + 2)
ok(L.stan.aktywny == false, "mana nie wraca " .. math.floor(E.ust.manaCzekanieMaks / 60) .. " min -> stop")
ok(tekstEkranu():find("miksture many", 1, true) ~= nil, "  ...z podpowiedzia: wypij miksture many")

-- ...a przy domyslnym ustawieniu (0 = wyl) ta sama sytuacja ma ISC DO WALKI.
-- To jest wprost zgloszenie z 29.09: "czasami chcialbym aby chodzil i bil
-- bez magii a on nie bije bo mam za malo many".
E.ustaw("manaWalka", 0)
L.zatrzymaj("koniec", true)
tu = nil
wejdz("S1")
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { szereg = 1 })
witalneMana(13, 9, 0)
wyczysc()
E.wLokacji()
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "manaWalka 0: mana 0/11, a mimo to bije (zgloszenie 29.09)")

-- 3. ZASLONA NIE KASUJE SWIADOMEGO WYJSCIA PRZED NAJEMNIKA
tu = nil
wejdz("S1")
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { hpNajemnika = 10, szereg = 1 })
witalneMana(13, 9, 1)                    -- mana na dnie
wyczysc()
E.puls()
ok(wyslanoKiedys(E.KOMENDA_PRZODU), "mana 1/11 - ide przed najemnika")
ok(E.stan.przodZBrakuMany == true, "  ...zapamietane")
wyczysc()
E.zaslon()                               -- to wlasnie robil zaplanowany timer
ok(not wyslanoKiedys(E.KOMENDA_ZASLONY), "E.zaslon() NIE cofa mnie za najemnika, gdy stoje z przodu swiadomie")
linia("Przechodzisz do pierwszego szeregu druzyny.")
tyknij(E.ZASLONA_PONOW_S + 1)
ok(not wyslanoKiedys(E.KOMENDA_ZASLONY), "  ...ani po komunikacie gry o pierwszym szeregu")
L.zatrzymaj("koniec", true)

-- 3b. POSILKI W TRAKCIE WALKI: przybylo ponad limit -> odwrot
tu = nil
wejdz("S2")
ustawObecnych({ { desc = "brudny garbaty gobor", atakuje = true } })
witalneMana(13, 9, 10)
L.zapomnij()
E.lokacja("S1").kiedy = zegar
E.stan.ostatniOdwrotId = nil
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
local posilki = {}
for i = 1, 10 do posilki[i] = { desc = "brudny garbaty gobor", atakuje = true } end
ustawObecnych(posilki, { hp = 13, hpNajemnika = 13, szereg = 2 })
wyczysc()
E.puls()
rowne(E.stan.faza, "odwrot", "w trakcie walki celow przybylo do 10 (limit 8) -> odwrot")
ok(tekstEkranu():find("juz 10 celow", 1, true) ~= nil, "  ...i mowi, ilu ich naliczyl")
L.zatrzymaj("koniec", true)

-- 4. KONDYCJA NAJEMNIKA -> ODWROT (brakujaca bramka, ta ktora go zabila)
tu = nil
wejdz("S2")
ustawObecnych({ { desc = "brudny garbaty gobor", atakuje = true } })
witalneMana(13, 9, 10)
L.zapomnij()
E.lokacja("S1").kiedy = zegar
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
-- ja caly, najemnik ledwo zywy: TO jest przypadek z logu
ustawObecnych({ { desc = "brudny garbaty gobor", atakuje = true } }, { hp = 13, hpNajemnika = 6, szereg = 2 })
E.stan.ostatniOdwrotId = nil               -- poprzedni blok tez uciekal z S2
wyczysc()
E.puls()
rowne(E.stan.faza, "odwrot", "najemnik 6/13, ja 13/13 -> ODWROT (wczesniej modul patrzyl tylko na moje hp)")
ok(tekstEkranu():find("ma 6/13", 1, true) ~= nil, "  ...i mowi, ze to o niego chodzi")
L.zatrzymaj("koniec", true)
-- ...a bez many progi sie podnosza: 8/13 tez wystarcza
tu = nil
wejdz("S2")
ustawObecnych({ { desc = "brudny garbaty gobor", atakuje = true } })
witalneMana(13, 9, 10)
L.zapomnij()
E.lokacja("S1").kiedy = zegar
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
ustawObecnych({ { desc = "brudny garbaty gobor", atakuje = true } }, { hp = 13, hpNajemnika = 8, szereg = 2 })
witalneMana(13, 9, 0)
E.stan.ostatniOdwrotId = nil               -- poprzedni blok tez uciekal z S2
wyczysc()
E.puls()
rowne(E.stan.faza, "odwrot", "najemnik 8/13 i mana 0/11 -> ODWROT (leczenie nie pomoze)")
ok(tekstEkranu():find("nie mam czym leczyc", 1, true) ~= nil, "  ...i mowi, ze nie ma czym leczyc")
L.zatrzymaj("koniec", true)
-- przy pelnej manie 8/13 to jeszcze nie powod do odwrotu - leczymy
tu = nil
wejdz("S2")
ustawObecnych({ { desc = "brudny garbaty gobor", atakuje = true } })
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
E.stan.skupienie = true; E.stan.modlitwa = true; E.stan.ostatnieLeczenie = 0
ustawObecnych({ { desc = "brudny garbaty gobor", atakuje = true } }, { hp = 13, hpNajemnika = 8, szereg = 2 })
witalneMana(13, 9, 10)
wyczysc()
E.puls()
rowne(E.stan.faza, "walka", "najemnik 8/13 przy manie 10/11 - nie uciekam, lecze")
ok(wyslanoKiedys("/mlekn"), "  ...i faktycznie lecze")
L.zatrzymaj("koniec", true)

-- 5. SMIERC NAJEMNIKA = STOP NATYCHMIAST
tu = nil
wejdz("S1")
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
wyczysc()
linia("Jednooki dojrzaly hobgoblin zabil Gorzoma.")
ok(L.stan.aktywny == false, "'X zabil Gorzoma' -> STOP")
ok(tekstEkranu():find("ZGINAL Gorzoma", 1, true) ~= nil or tekstEkranu():find("ZGINAL Gorzom", 1, true) ~= nil,
   "  ...z ramka o smierci najemnika")
ok(tekstEkranu():find("bilbym sie sam", 1, true) ~= nil, "  ...i mowi, ze dalej bilby sie sam")
rowne(E.licznik.zgonowNajemnika, 1, "  ...policzone")
-- druga forma: agonia
tu = nil
wejdz("S1")
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
wyczysc()
linia("Gorzom osuwa sie na ziemie w agonii.")
ok(L.stan.aktywny == false, "'Gorzom osuwa sie na ziemie w agonii.' -> STOP")
-- smierc MOBA tego nie wywoluje
tu = nil
wejdz("S1")
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
linia("Brudny garbaty gobor osuwa sie na ziemie w agonii.")
ok(L.stan.aktywny == true, "smierc MOBA nie jest smiercia najemnika")
linia("Gorzom zabil brudnego garbatego gobora.")
ok(L.stan.aktywny == true, "  ...i 'Gorzom zabil moba' tez nie")
L.zatrzymaj("koniec", true)

-- ===========================================================================
print("\n-- panika: moja i najemnika --")
-- ===========================================================================
tu = nil
wejdz("S1")
witalne(13, 9)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
wyczysc()
linia("Wpadasz w panike!")
-- Od 27.09.2026: panika NIE jest stopem. Gra sama wyrzuca nas z lokacji, wiec
-- uprzedzamy lazika (L.oczekujRuchu), a po wyladowaniu leczymy sie i wracamy.
ok(L.stan.aktywny == true, "'Wpadasz w panike!' nie zatrzymuje lazika")
ok(E.stan.faza == "odwrot", "  ...faza: odwrot  (dostalem: " .. tostring(E.stan.faza) .. ")")
ok(tekstEkranu():find("PANIKA"), "ramka o panice")
ok(L.stan.faza == "ruch" and L.stan.ruch ~= nil and L.stan.ruch.bezKrawedzi == true,
   "  ...lazik wie, ze zmiana lokacji jest oczekiwana (nie 'ruszyles sam')")
rowne(#wyslane, 0, "  ...i nie wysylamy zadnej komendy ruchu")
-- wyladowalismy w cichej lokacji -> leczenie
wejdz("S2")
ustawObecnych({}, { hp = 4, szereg = 1 })   -- pusto: ani mobow, ani wrogow
E.stan.ostatnieLeczenie = 0                 -- odstep miedzy rzuceniami juz minal
linia("Czujesz, ze mozesz ponownie oddac sie naboznemu skupieniu przed modlitwa.")
linia("Czujesz, ze Graam zezwoli ci ponownie odwolac sie do modlitwy leczenie ciezkich ran.")
witalne(4, 9)
tyknij(3.0 + E.ODWROT_ROZEJRZYJ_S)
ok(E.stan.faza == "leczenie", "po wyladowaniu w cichej lokacji: leczenie  (dostalem: " .. tostring(E.stan.faza) .. ")")
ok(wyslanoKiedys("/mlek"), "  ...lecze SIEBIE (to ja jestem poobijany, 4/13)")
ok(not wyslanoKiedys("/mlekn"), "  ...a nie najemnika (ma 13/13)")
-- w leczeniu nie wysylamy ZADNEGO ruchu (w ruchu czary nie wchodza)
for _, k in ipairs(wyslane) do
  ok(not L.ODWROTNE[k], "  w leczeniu zadnej komendy ruchu (bylo: " .. k .. ")")
end
-- wyleczony -> powrot tam, skad uciekalismy
ustawObecnych({}, { hp = 12, szereg = 1 })
witalne(12, 9)
tyknij(E.LECZ_PULS_S + 0.5)
ok(E.stan.faza == "powrot" or E.stan.faza == "rozpoznanie" or E.stan.faza == "spoczynek",
   "po wyleczeniu koniec leczenia  (dostalem: " .. tostring(E.stan.faza) .. ")")
ok(tekstEkranu():find("wyleczony", 1, true) ~= nil, "  ...i mowi, ze wyleczony")
L.zatrzymaj("koniec bloku", true)

tu = nil
wejdz("S1")
witalne(13, 9)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
linia("Gorzom wpada w panike!")
ok(L.stan.aktywny == false, "panika najemnika -> STOP (w trybie zaslony to koniec zaslony)")

-- mob w panice to NIE najemnik
tu = nil
wejdz("S1")
witalne(13, 9)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
usunMoba("brudny garbaty gobor")
linia("Brudny garbaty gobor uciekl ci.")
ok(L.stan.aktywny == true, "'X uciekl ci.' nie zatrzymuje")
rowne(E.stan.walka.uciekli, 1, "policzona ucieczka moba")
tyknij(4.0)
ok(wyslanoKiedys("e"), "po ucieczce ostatniego moba idzie dalej")
L.zatrzymaj("koniec", true)

-- ===========================================================================
print("\n-- prog zdrowia --")
-- ===========================================================================
tu = nil
wejdz("S1")
L.zapomnij()
E.ustaw("hpWalka", 10)
witalne(8, 9)
wyczysc()
E.start("")
tyknij(3.0)
ok(not wyslanoKiedys("gzabij wszystkich"), "przy kondycji 8/13 (prog 10) walki nie zaczynam")
rowne(E.stan.faza, "pauza", "faza: pauza")
ok(tekstEkranu():find("czekam, az sie wylizesz"), "mowi, ze czeka")
witalne(12, 9)
tyknij(E.ZDROWIE_S + 1)
ok(wyslanoKiedys("gzabij wszystkich"), "po wyleczeniu rusza do walki")
L.zatrzymaj("koniec", true)

-- stop przy niskiej kondycji (prog lazika z naszych ustawien)
tu = nil
wejdz("S1")
L.zapomnij()
witalne(13, 9)
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
witalne(4, 9)
ok(L.stan.aktywny == false, "kondycja 4/13 (prog stop 5) -> STOP")

-- ===========================================================================
print("\n-- watchdogi --")
-- ===========================================================================
tu = nil
wejdz("S1")
L.zapomnij()
witalne(13, 9)
wyczysc()
E.start("")
tyknij(1.0)
rowne(ostatnie(), "gzabij wszystkich", "pierwsza proba ataku")
local ile = 0
for _, c in ipairs(wyslane) do if c == "gzabij wszystkich" then ile = ile + 1 end end
rowne(ile, 1, "  raz")
tyknij(E.ATAK_PONOW_S + 0.5)
ile = 0
for _, c in ipairs(wyslane) do if c == "gzabij wszystkich" then ile = ile + 1 end end
rowne(ile, 2, "bez potwierdzenia: ponowienie")
tyknij(3 * (E.ATAK_PONOW_S + 1))
ok(L.stan.aktywny == false, "po E.ATAK_PROB probach: STOP")
ok(tekstEkranu():find("nie odpowiada"), "ramka mowi, ze gra nie odpowiada")

-- cisza przy zywym wrogu
tu = nil
wejdz("S1")
L.zapomnij()
witalne(13, 9)
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
tyknij(E.BEZRUCHU_S + E.PULS_S + 1)
ok(L.stan.aktywny == false, "cisza przy zywym wrogu: STOP")
ok(tekstEkranu():find("cisza"), "ramka mowi o ciszy")

-- limit czasu walki
tu = nil
wejdz("S1")
L.zapomnij()
witalne(13, 9)
E.ustaw("maks", 30)
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
for i = 1, 20 do
  tyknij(2.0)
  linia("Brudny garbaty gobor uderza cie lapa w korpus.")
end
ok(L.stan.aktywny == false, "walka dluzsza niz 'lazik exp maks' -> STOP")
E.ustaw("maks", 600)

-- ===========================================================================
print("\n-- runda po respawnie --")
-- ===========================================================================
lokacja("R1", "W obozie goborow.", { e = "R2" }, { { desc = "brudny garbaty gobor" } })
lokacja("R2", "W obozie goborow.", { w = "R1" }, { { desc = "stary niski gobor" } })
tu = nil
wejdz("R1")
witalne(13, 9)
E.ustaw("odstep", 5)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
zabij("brudny garbaty gobor")
tyknij(4.0)
ruch()
tyknij(3.0)
linia("Atakujesz starego niskiego gobora.")
zabij("stary niski gobor")
tyknij(4.0)
-- obie lokacje czyste, nie ma gdzie isc -> czekamy na odrodzenie
ok(L.stan.aktywny == true, "po wyczyszczeniu wszystkiego nie staje (odstep > 0)")
ok(tekstEkranu():find("czekam na odrodzenie"), "mowi, ze czeka na respawn")
-- po odstepie lokacje wracaja do gry
swiat["R1"].moby = { { desc = "mlody krepy gobor" } }
zegar = zegar + 6 * 60
tyknij(61)
ok(wyslanoKiedys("w") or wyslanoKiedys("e"), "po odstepie rusza w nowa runde")
L.zatrzymaj("koniec", true)
E.ustaw("odstep", 8)

-- pomijanie swiezo wyczyszczonej lokacji
rowne(E.juzTu("R1", nil) and true or false, true, "lokacja wyczyszczona przed chwila jest pomijana")
E.lokacja("R1").kiedy = math.floor(zegar) - 9 * 60
ok(E.juzTu("R1", nil) == nil, "po odstepie wraca do gry")

-- petla pustych obrotow konczy sie stopem, a nie kreceniem bez konca
lokacja("P1", "W obozie goborow.", {}, {})     -- zero wyjsc
tu = nil
wejdz("P1")
witalne(13, 9)
E.ustaw("odstep", 5)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ok(L.stan.aktywny == true, "lokacja bez wyjsc i bez mobow: czeka")
for i = 1, E.RUNDY_PUSTE + 2 do tyknij(61) end
ok(L.stan.aktywny == false, "po E.RUNDY_PUSTE pustych obrotach: STOP")
ok(tekstEkranu():find("kreci sie w miejscu"), "ramka mowi, ze sie kreci")
E.ustaw("odstep", 8)

-- ===========================================================================
print("\n-- trwalosc i komendy --")
-- ===========================================================================
ok(E.lokacjeDb:jeden{ id = "R1" } ~= nil, "lokacja zapisana w bazie")
ok(E.celeDb:jeden{ obszar = "Gobory", gatunek = "hobgobor" } ~= nil, "wpis bialej listy w bazie")
local zapisane = E.lokacjeDb:jeden{ id = "R1" }
ok((tonumber(zapisane.zabic) or 0) >= 1, "baza pamieta zabicia w lokacji")

E.wczytajLokacje()
ok(E.lokacje["R1"] ~= nil, "wczytanie lokacji z bazy dziala")

-- komendy
wypisane = {}
E.komenda("")
ok(tekstEkranu():find(tytul("EXPOWISKO"), 1, true), "'lazik exp' rysuje karte")
wypisane = {}
E.komenda("cele")
ok(tekstEkranu():find(tytul("CELE"), 1, true), "'lazik exp cele' rysuje liste celow")
wypisane = {}
E.komenda("mapa")
ok(tekstEkranu():find(tytul("EXPOWISKO - MAPA"), 1, true), "'lazik exp mapa'")
wypisane = {}
E.diagnostyka()
ok(tekstEkranu():find(tytul("WL EXP"), 1, true), "'wl exp' - diagnostyka")
wypisane = {}
E.pokazObiekty()
ok(tekstEkranu():find(tytul("WL OBIEKTY"), 1, true), "'wl obiekty' - surowe GMCP")
ok(tekstEkranu():find("Nums"), "  pokazuje Nums")
wypisane = {}
E.komenda("tryb bzdura")
ok(tekstEkranu():find("tryb sam|zaslona"), "zla podkomenda tlumaczy sklade")
wypisane = {}
E.komenda("nieistniejaca")
ok(tekstEkranu():find("nie znam"), "nieznana podkomenda")

-- lazik exp przez parser lazika
wypisane = {}
L.komenda("exp")
ok(tekstEkranu():find(tytul("EXPOWISKO"), 1, true), "'lazik exp' idzie przez parser lazika")
-- REGRESJA: blad Lua w module musi wyladowac W GRZE (pcall w galezi "exp"),
-- a nie tylko w konsoli bledow Mudleta - "lazik exp start" bez zadnej
-- odpowiedzi byl najgorszym mozliwym objawem (25.09.2026)
local prawdziwa = E.komenda
E.komenda = function() error("celowy blad testowy") end
wypisane = {}
L.komenda("exp start")
ok(tekstEkranu():find("expowisko sie wywrocilo"), "blad w module widac w grze")
ok(tekstEkranu():find("celowy blad testowy"), "  razem z trescia bledu")
E.komenda = prawdziwa

-- start bez GMCP Objects
_G.gmcp.Objects = nil
wypisane = {}
L.zapomnij()
ok(E.start("") == false, "bez gmcp.Objects nie startuje")
ok(tekstEkranu():find("wl obiekty"), "  i odsyla do 'wl obiekty'")
wyslijObiekty()

-- obszar bez dopuszczonych gatunkow
_G.gmcp.Room.Info.obszar = "Bagna, MartweBagna"
L.stan.tutaj.obszar = "Bagna, MartweBagna"
E.zapomnijCache()
wypisane = {}
ok(E.start("") == false, "w obszarze bez celow nie startuje")
ok(tekstEkranu():find("ani jednego dopuszczonego"), "  i mowi dlaczego")

-- ===========================================================================
print("\n-- 29.09.2026: lista czarow automatycznych ('mustaw') --")
-- ===========================================================================
-- Zgloszenie: "czasami chcialbym aby chodzil i bil bez magii a on nie bije bo
-- mam za malo many". Logi 2026-09-28#19-02-44, #22-05-20 i 2026-09-29#07-16-59:
--   mustaw swietlista lanca / mustaw czysc   -  115 razy RECZNIE w trzech sesjach
--   lanca rzucona 988 razy, leczenie 88 razy -  mana stala na 2-3/11
--   48 ze 136 prob leczenia odbite przez "W twym umysle pobrzmiewaja jeszcze
--   slowa poprzednich modlitw, ochlon." (wspolny cooldown modlitw!)
--   0 (slownie: zero) czarow odbitych z braku many
-- Czyli mana nie byla ograniczeniem - byla nim LANCA na liscie automatycznej.

-- Swiezy przebieg z walka w toku. Faza musi dojsc do "walka", bo dopiero tam
-- pracuje E.puls - i to on pilnuje listy czarow oraz szeregow.
local function zacznijWalke(mana, opcje)
  L.zatrzymaj("koniec", true)
  tu = nil
  wejdz("S1")
  witalneMana(13, 9, mana)
  L.zapomnij()
  wyczysc()
  E.start("")
  tyknij(3.0)
  ustawObecnych({ { desc = "brudny garbaty gobor" } }, opcje or { szereg = 2 })
  witalneMana(13, 9, mana)
  E.wLokacji()
  linia("Atakujesz brudnego garbatego gobora.")
  -- UWAGA: swiadomie NIE czyscimy tu 'wyslane'. Lazik sam wola E.wLokacji
  -- w trakcie tyknij(3.0), wiec decyzja o liscie czarow potrafi zapasc juz
  -- wtedy; skasowanie sladu gubiloby ja i test klamalby o module.
end

local function odswiezUstawienia(magia)
  E.ustaw("magia", magia)
  E.stan.magiaStan = nil
  E.stan.magiaWyslano = 0
end

-- 1. Uczymy sie listy z ODPOWIEDZI GRY (zeby "czysc" bylo odwracalne).
-- Uwaga: catch-all dostaje TE SAMA linie co trigger naglowka, wiec wypis nie
-- moze zamykac sie na wlasnym naglowku - stad stan "naglowek" w module.
E.ustaw("magiaCzary", "nic")
wyczysc()
linia("Aktualna liste czarow do automatycznego rzucania:")
linia(" -- swietlista lanca")
linia(" -- aura zycia")
linia("")                                   -- pusta linia konczy wypis
rowne(E.ust.magiaCzary, "swietlista lanca; aura zycia", "ucze sie listy czarow z wypisu gry")
rowne(E.stan.magiaStan, "wl", "  ...i wiem, ze lista jest pelna")
linia("Czyscisz liste czarow do automatycznego rzucania.")
rowne(E.stan.magiaStan, "wyl", "'Czyscisz liste...' - wiem, ze pusta")
E.ustaw("magiaCzary", "swietlista lanca")

-- 2. magia wyl: na starcie czyscimy liste, a walka rusza mimo zerowej many
odswiezUstawienia("wyl")
L.zatrzymaj("koniec", true)
tu = nil
wejdz("S1")
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
ok(wyslanoKiedys("mustaw czysc"), "magia wyl: na starcie 'mustaw czysc'")
tyknij(3.0)
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { szereg = 1 })
witalneMana(13, 9, 0)
wyczysc()
E.wLokacji()
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "magia wyl: mana 0/11, a bije - o to byla prosba")

-- 3. magia wl: na starcie przywracamy czary z ZAPAMIETANEJ listy
odswiezUstawienia("wl")
E.ustaw("magiaCzary", "swietlista lanca; aura zycia")
L.zatrzymaj("koniec", true)
tu = nil
wejdz("S1")
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
ok(wyslanoKiedys("mustaw swietlista lanca"), "magia wl: przywracam pierwszy czar")
ok(wyslanoKiedys("mustaw aura zycia"), "  ...i drugi (czysc bylo odwracalne)")
E.ustaw("magiaCzary", "swietlista lanca")

-- 4. magia auto: malo many -> zdejmuje liste, a walke i tak zaczynam
odswiezUstawienia("auto")
zacznijWalke(2)
ok(wyslanoKiedys("mustaw czysc"), "magia auto: mana 2/11 -> zdejmuje czary z listy")
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "  ...ale walke i tak zaczynam")
linia("Czyscisz liste czarow do automatycznego rzucania.")

-- ...a gdy mana wrocila i najemnik jest zdrowy - przywracamy
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { szereg = 2, hpNajemnika = 13 })
witalneMana(13, 9, 9)                        -- mana >= magiaDo (8)
wyczysc()
tyknij(E.MAGIA_ODSTEP_S + E.PULS_S + 1)
ok(wyslanoKiedys("mustaw swietlista lanca"), "magia auto: mana 9/11 i najemnik zdrowy -> przywracam")

-- 5. RANNY NAJEMNIK zdejmuje liste nawet przy pelnej manie: konkurencja idzie
--    o cooldown modlitwy, nie o mane (48 odbitych leczen w logach).
odswiezUstawienia("auto")
zacznijWalke(11, { szereg = 2, hpNajemnika = 13 })
E.stan.magiaStan = "wl"
E.stan.magiaWyslano = 0
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { szereg = 2, hpNajemnika = 11 })
witalneMana(13, 9, 11)
wyczysc()
tyknij(E.PULS_S + 1)
ok(wyslanoKiedys("mustaw czysc"), "ranny najemnik przy manie 11/11 tez zdejmuje liste (cooldown modlitw)")

-- 6. magia nie: modul nie rusza listy w ogole
odswiezUstawienia("nie")
zacznijWalke(0, { szereg = 2, hpNajemnika = 9 })
E.stan.magiaStan = "wl"
E.stan.magiaWyslano = 0
wyczysc()
tyknij(E.PULS_S + 1)
ok(not wyslanoKiedys("mustaw czysc"), "magia nie: listy nie ruszam")

-- 7. Odstep: nie przelaczamy listy czesciej niz co E.MAGIA_ODSTEP_S
odswiezUstawienia("auto")
E.stan.magiaStan = "wl"
E.stan.magiaWyslano = 0
witalneMana(13, 9, 0)
wyczysc()
ok(E.magiaZastosuj("wyl") == true, "pierwsze przelaczenie idzie")
E.stan.magiaStan = "wl"
ok(E.magiaZastosuj("wyl") == false, "  ...drugie zaraz po nim juz nie (odstep)")

-- 8. Komenda: parser, karta i bledna skladnia
wyczysc()
E.komenda("magia")
ok(tekstEkranu():find(tytul("MAGIA W WALCE"), 1, true) ~= nil, "'lazik exp magia' pokazuje karte")
wyczysc()
E.komenda("magia wyl")
rowne(E.ust.magia, "wyl", "'lazik exp magia wyl' ustawia tryb")
wyczysc()
E.komenda("magia progi 3 7")
rowne(E.ust.magiaOd, 3, "'lazik exp magia progi 3 7' - prog dolny")
rowne(E.ust.magiaDo, 7, "  ...i gorny")
wyczysc()
E.komenda("magia bzdura")
ok(tekstEkranu():find("wl|wyl|auto|nie", 1, true) ~= nil, "bledna skladnia tlumaczy, co wolno")
E.ustaw("magiaOd", E.DOMYSLNE.magiaOd)
E.ustaw("magiaDo", E.DOMYSLNE.magiaDo)

-- ===========================================================================
print("\n-- 29.09.2026: koniec zakleszczenia w pierwszym szeregu --")
-- ===========================================================================
-- W trzech logach "ide przed Gorzoma" padlo 2 razy, a "wracam za najemnika"
-- ANI RAZU: powrot wymagal many >= manaTyl (5/11), a lanca na liscie
-- automatycznej nie pozwalala manie przekroczyc 3/11. Modul zostawal
-- w pierwszym szeregu na stale - tankowal bez leczenia.
odswiezUstawienia("nie")            -- zeby nie mieszalo sie zdejmowanie czarow
zacznijWalke(1, { szereg = 2, hpNajemnika = 10 })
E.stan.przodZBrakuMany = false
E.stan.przodWyslany = 0
wyczysc()
tyknij(E.PULS_S + 1)
ok(wyslanoKiedys(E.KOMENDA_PRZODU), "mana 1/11 i ranny najemnik -> ide przed niego")
ok(E.stan.przodZBrakuMany == true, "  ...i wiem, ze stoje z przodu z braku many")

-- najemnik wyzdrowial, mana WCIAZ niska - i tak wracamy za niego
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { szereg = 1, hpNajemnika = 13 })
witalneMana(13, 9, 1)
wyczysc()
tyknij(E.PRZOD_ODSTEP_S + E.PULS_S + 1)
ok(wyslanoKiedys(E.KOMENDA_ZASLONY), "najemnik zdrowy -> wracam za niego, choc mana wciaz 1/11")
ok(tekstEkranu():find("najemnik zdrowy", 1, true) ~= nil, "  ...i mowie, dlaczego wracam")

-- Gdy lista czarow jest pod kontrola modulu, TANSZE wyjscie idzie pierwsze:
-- zdejmujemy lance zamiast isc przed najemnika.
odswiezUstawienia("auto")
zacznijWalke(1, { szereg = 2, hpNajemnika = 10 })
E.stan.magiaStan = "wl"
E.stan.magiaWyslano = 0
E.stan.przodZBrakuMany = false
E.stan.przodWyslany = 0
wyczysc()
tyknij(E.PULS_S + 1)
ok(wyslanoKiedys("mustaw czysc"), "malo many: najpierw zdejmuje lance...")
ok(not wyslanoKiedys(E.KOMENDA_PRZODU), "  ...i NIE ide przed najemnika (to bylo drozsze wyjscie)")

-- ...ale gdy zdjecie czarow NIE pomoglo przez E.MANA_PO_ZDJECIU_S, pierwszy
-- szereg wraca do gry. Inaczej naprawa 29.09 zgubilaby ratunek z 27.09.
linia("Czyscisz liste czarow do automatycznego rzucania.")
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { szereg = 2, hpNajemnika = 10 })
witalneMana(13, 9, 1)                        -- mana mimo wszystko nie wrocila
wyczysc()
tyknij(E.MANA_PO_ZDJECIU_S + E.PULS_S + 1)
ok(wyslanoKiedys(E.KOMENDA_PRZODU), "  ...a gdy to nie pomoglo przez 30 s - jednak ide przed niego")

-- ===========================================================================
print("\n-- 29.09.2026: watchdog ciszy nie strzela w srodku walki --")
-- ===========================================================================
-- Log 2026-09-29#07-16-59, dwa razy: "cisza 45 s, a wrog zyje" przy pelnej
-- wymianie ciosow. S.walka.ostatniaLinia odswiezaly tylko cztery typy linii
-- plus DELTY gmcp.Objects.Data - a gdy mob paruje wszystko, obrazen nie ma,
-- wiec HP sie nie zmienia i delty nie ma. Linie ponizej sa przepisane
-- z tamtego logu co do znaku.
local PAT = {
  "0 Wyprowadzasz ciecie azurowym smolistoczarnym ostrzem otoczonym delikatna blekitna poswiata, "
    .. "lecz makabryczny potezny splugawiony ozywieniec szczesliwie paruje je zasniedziala spizowa wlocznia.",
  "0 Makabryczny potezny splugawiony ozywieniec szczesliwie unika twojego ciecia azurowym "
    .. "smolistoczarnym ostrzem otoczonym delikatna blekitna poswiata.",
  "0 Makabryczny potezny splugawiony ozywieniec wyprowadza pchniecie zasniedziala spizowa wlocznia, "
    .. "lecz Gorzom zastawia sie plomienista blekitna paweza otoczona delikatna szara poswiata.",
}
odswiezUstawienia("nie")
zacznijWalke(10)
rowne(E.stan.faza, "walka", "walka trwa")
-- 60 s pelnej wymiany ciosow, bez zadnego trupa i bez zmiany HP w GMCP
for _ = 1, 12 do
  for _, l in ipairs(PAT) do linia(l) end
  tyknij(5)
end
ok(L.stan.aktywny == true, "60 s wymiany ciosow (mob paruje wszystko) NIE zatrzymuje modulu")
rowne(E.stan.faza, "walka", "  ...walka trwa dalej")
-- ...a prawdziwa cisza dalej zatrzymuje
wyczysc()
tyknij(E.BEZRUCHU_S + E.PULS_S + 1)
ok(L.stan.aktywny == false, "prawdziwa cisza (zadnej linii) nadal konczy sie stopem")
ok(tekstEkranu():find("cisza", 1, true) ~= nil, "  ...z powodem 'cisza'")

-- ===========================================================================
print("\n-- 29.09.2026: zasadzki w pozornie pustej lokacji (Moria) --")
-- ===========================================================================
-- Zgloszenie: "jak wchodzimy na lokacje, wydaje sie pusta ale wystarczy chwile
-- poczekac i pojawiaja sie wrogowie". Log 2026-09-29#20-20-36: ze 123 wejsc
-- 104 wygladalo pusto, a mimo to 11 razy przyszla zasadzka - zawsze
-- zapowiedziana zdaniem "Z ciemnych korytarzy Khazad-Dum dobywa sie ciezki
-- tupot stop." (11/11 zakonczone atakiem). Mob nie wchodzi pieszo - w calym
-- logu nie ma ani jednej linii o wejsciu moba - wiec widzi go dopiero GMCP.
rowne(E.DOMYSLNE.czekaj, 6, "domyslnie czekam 6 s w pozornie pustej lokacji")

-- Od 02.10.2026 czekamy TYLKO w regionie z zasadzkami - wiec ten blok dzieje
-- sie naprawde w Morii (obszar "Moria, Kopalnia01", region "Moria").
local OBSZAR_PRZED = OBSZAR
OBSZAR = "Moria, Kopalnia01"
L.stan.tutaj.obszar = OBSZAR
E.dopusc("ork", true)                       -- w obszarze "Moria, Kopalnia01"
lokacja("Z1", "Wysoki korytarz w Morii.", { e = "Z2" }, {})
lokacja("Z2", "Posepny korytarz w Khazad-Dum.", { w = "Z1" }, {})

-- Pusta lokacja Morii; zwraca dopiero po starcie, w fazie czekania.
local function wMorii(sekund)
  L.zatrzymaj("koniec", true)
  E.ustaw("czekaj", sekund)
  E.ustaw("odstep", 0)
  tu = nil
  wejdz("Z1")
  witalneMana(13, 9, 10)
  L.zapomnij()
  wyczysc()
  ok(E.start("") == true, "  [start w Morii]")
  tyknij(1.0)
end

wMorii(6)
rowne(E.stan.faza, "czekam", "pusta lokacja: nie wychodze od razu, czekam")
ok(not wyslanoKiedys("e") and not wyslanoKiedys("w"), "  ...i nie ruszam sie z miejsca")

-- mob pojawia sie w GMCP w trakcie czekania -> bijemy
ustawObecnych({ { desc = "czarny masywny ork" } }, { szereg = 2 })
wyczysc()
tyknij(E.ust.czekaj + 0.5)
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "zasadzka doszla w trakcie czekania - bije")

-- ...a gdy naprawde pusto, po odczekaniu idziemy dalej
wMorii(6)
rowne(E.stan.faza, "czekam", "druga lokacja tez najpierw czeka")
wyczysc()
tyknij(E.ust.czekaj + 0.5)
ok(tekstEkranu():find("pusto", 1, true) ~= nil, "naprawde pusto -> po odczekaniu ide dalej")

-- ZAPOWIEDZ TEKSTEM przedluza czekanie (to jedyne wyprzedzenie, jakie mamy)
wMorii(6)
rowne(E.stan.faza, "czekam", "czekam w pustej lokacji")
tyknij(E.ust.czekaj - 1)
linia("Z ciemnych korytarzy Khazad-Dum dobywa sie ciezki tupot stop.")
rowne(E.stan.faza, "czekam", "zapowiedz zasadzki: dalej czekam")
wyczysc()
tyknij(1.5)                                 -- stare czekanie juz by minelo
ok(tekstEkranu():find("pusto", 1, true) == nil, "  ...i NIE wyszedlem, bo zapowiedz odswiezyla czekanie")
ustawObecnych({ { desc = "czarny masywny ork" } }, { szereg = 2 })
tyknij(E.ZASADZKA_S + 0.5)
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "  ...a gdy ork stanal w lokacji - bije")

-- druga forma zapowiedzi (troll z cienia, 1x w logu)
wMorii(6)
wyczysc()
linia("Z cienia wylania sie wielka, barczysta postac, stawiajaca ciezkie, wprawiajace ziemie w drzenie kroki.")
rowne(E.stan.faza, "czekam", "'z cienia wylania sie' tez zatrzymuje")

-- czekaj 0 = dawne zachowanie
wMorii(0)
ok(tekstEkranu():find("pusto", 1, true) ~= nil, "czekaj 0: pusta lokacja = ide dalej od razu")

-- komenda
wyczysc()
E.komenda("czekaj 10")
rowne(E.ust.czekaj, 10, "'lazik exp czekaj 10' ustawia czekanie")
wyczysc()
E.komenda("czekaj bzdura")
ok(tekstEkranu():find("sekundy", 1, true) ~= nil, "bledna skladnia tlumaczy, o co chodzi")
L.zatrzymaj("koniec bloku", true)
E.ustaw("czekaj", 0)
OBSZAR = OBSZAR_PRZED
L.stan.tutaj.obszar = OBSZAR

-- ===========================================================================
print("\n-- 29.09.2026: odmowy gry na 'gzabij wszystkich' --")
-- ===========================================================================
-- Zgloszenie: "lazik exp w Morii cos sie psuje, nie widzi ze wrog atakuje sam,
-- probuje atakowac mojego najemnika a potem sie wylacza". Log
-- 2026-09-29#21-23-42: 4 razy STOP "gra nie odpowiada na 'gzabij wszystkich'".
-- Przyczyna: dwie odpowiedzi gry, ktorych modul nie znal, wiec wygladaly jak
-- cisza - ponawial komende, a ponowienia robily z tego serie prob ataku na
-- najemnika. Zmierzone w tym logu na 35 wyslaniach:
--   walka NIE trwala -> 11 razy "Atakujesz ...", odmowy ZERO
--   walka juz trwala -> 12 razy "Chcesz zaatakowac Gorzoma?!?!", 2 razy
--                       "Spokojnie... walka dopiero sie zaczela"
-- Czyli odmowa "to najemnik" znaczy: wszystko wrogie jest juz zaatakowane.

-- wejscie w walke z dwoma celami
odswiezUstawienia("nie")
zacznijWalke(10, { szereg = 2 })
rowne(E.stan.faza, "walka", "walka trwa")

-- 1. "Chcesz zaatakowac <najemnik>" = potwierdzenie, nie blad
L.zatrzymaj("koniec", true)
tu = nil
wejdz("S1")
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { szereg = 2 })
wyczysc()
E.wLokacji()
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "poszlo 'gzabij wszystkich'")
rowne(E.stan.faza, "atak", "  ...czekamy na potwierdzenie")
linia("Chcesz zaatakowac Gorzoma?!?! Przeciez jestescie razem w jednej druzynie.")
rowne(E.stan.faza, "walka", "'Chcesz zaatakowac Gorzoma' = walka idzie, nie blad")
ok(E.stan.walka.wszyscyZajeci == true, "  ...i wiem, ze nie ma kogo dolozyc")

-- ...i NIE ponawiamy komendy (to ponowienia robily ataki na najemnika)
wyczysc()
tyknij(E.ATAK_PONOW_S * (E.ATAK_PROB + 2))
ok(not wyslanoKiedys(E.KOMENDA_ATAKU), "nie ponawiam 'gzabij wszystkich' w tym stanie")
ok(L.stan.aktywny, "  ...i NIE staje (dawniej byl tu STOP po 3 probach)")

-- trup zdejmuje znacznik: znowu warto sprobowac
linia("Zabiles brudnego garbatego gobora.")
ok(E.stan.walka.wszyscyZajeci == false, "po trupie znowu wolno wyslac 'gzabij'")

-- nowy cel tez go zdejmuje
E.stan.walka.wszyscyZajeci = true
linia("Stary niski gobor przybywa z polnocy.")
ok(E.stan.walka.wszyscyZajeci == false, "nowy cel tez zdejmuje znacznik")

-- 2. "Spokojnie..." = cierpliwosc, nie porazka
L.zatrzymaj("koniec", true)
tu = nil
wejdz("S1")
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { szereg = 2 })
wyczysc()
E.wLokacji()
rowne(E.stan.faza, "atak", "czekamy na potwierdzenie")
local probPrzed = E.stan.walka.prob
linia("Spokojnie... walka dopiero sie zaczela, musisz chwilke poczekac aby zaatakowac kogos innego.")
ok(E.stan.walka.prob <= probPrzed, "'Spokojnie...' NIE liczy sie do limitu prob")
wyczysc()
tyknij(E.ATAK_COFNIETY_S + 0.5)
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "  ...tylko ponawia po chwili")
linia("Atakujesz brudnego garbatego gobora.")
rowne(E.stan.faza, "walka", "  ...i wtedy walka rusza normalnie")

-- 3. Przebieg z logu: same odmowy przez caly czas nie koncza sie stopem
L.zatrzymaj("koniec", true)
tu = nil
wejdz("S1")
witalneMana(13, 9, 10)
L.zapomnij()
wyczysc()
E.start("")
tyknij(3.0)
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { szereg = 2 })
E.wLokacji()
for _ = 1, 5 do
  linia("Chcesz zaatakowac Gorzoma?!?! Przeciez jestescie razem w jednej druzynie.")
  tyknij(E.ATAK_PONOW_S + 1)
end
ok(L.stan.aktywny, "piec odmowa pod rzad i modul dalej pracuje")
L.zatrzymaj("koniec bloku", true)

-- ===========================================================================
-- ZGLOSZENIE 02.10.2026 - piec spraw naraz
-- ===========================================================================
local function wyslanoZaczynajac(prefiks)
  for _, c in ipairs(wyslane) do if c:sub(1, #prefiks) == prefiks then return true end end
  return false
end
-- Kreci zegarem drobnymi krokami, az modul dojdzie do danej fazy (najwyzej 'maks' s).
local function dojdzDoFazy(f, maks)
  local n = 0
  while E.stan.faza ~= f and n < (maks or 30) * 10 do tyknij(0.1); n = n + 1 end
  return E.stan.faza == f
end
-- Swiezy przebieg w lokacji 'id'.
local function startW(id, opcje)
  opcje = opcje or {}
  L.zatrzymaj("koniec", true)
  -- Ruchy, ktorych test nie wykonal (ruch()), lazik po 6 s uznaje za odmowe
  -- i blokuje kierunek do konca sesji - kazdy scenariusz zaczyna z czysta mapa.
  for _, m in pairs(L.mapa) do m.chwilowe = {} end
  tu = nil
  wejdz(id)
  witalneMana(opcje.hp or 13, 9, opcje.mana or 10)
  L.zapomnij()
  wyczysc()
  local ok1 = E.start(opcje.kierunek or "")
  return ok1
end
E.ustaw("odstep", 0)
odswiezUstawienia("auto")

-- ---------------------------------------------------------------------------
print("\n-- 02.10 (4): zasadzki TYLKO tam, gdzie gra je zapowiada --")
-- ---------------------------------------------------------------------------
-- Zgloszenie: "lazik traktuje kazde expowisko jak Morie, gdzie trzeba czekac
-- 5 sekund na spawn orkow, hobgoblinow itd."
E.ustaw("czekaj", 6)
OBSZAR = "Gobory"
lokacja("Q1", "W obozie goborow.", { e = "Q2" }, {})
lokacja("Q2", "W obozie goborow.", { w = "Q1" }, {})
ok(startW("Q1"), "start w Goborach")
ok(not tekstEkranu():find("zasadzki: czekam", 1, true), "  linia startu NIE obiecuje czekania na zasadzki")
tyknij(1.0)
ok(E.stan.faza ~= "czekam", "Gobory (gra nie zapowiadala tu zasadzek): pusta lokacja - NIE czekam")
ok(wyslanoKiedys("e"), "  ...tylko od razu ide dalej")
L.zatrzymaj("koniec", true)
rowne(E.czekajTu("Gobory"), 0, "E.czekajTu: Gobory = 0 s")
rowne(E.czekajTu("Moria, Kopalnia07"), 6, "E.czekajTu: kazda kopalnia Morii = 6 s (Moria z logow)")
-- Wczesniejszy blok (29.09) widzial w Morii zapowiedzi, wiec region jest juz
-- w bazie jako "zapowiedz w grze"; bez tego bylby "z logow" (E.ZASADZKI_ZNANE).
ok(select(2, E.zasadzkiTu("Moria, Kopalnia07")) == "zapowiedz w grze"
   or select(2, E.zasadzkiTu("Moria, Kopalnia07")) == "z logow", "  ...i karta wie, skad to wiadomo")
ok(E.ZASADZKI_ZNANE["Moria"] ~= nil, "  ...Moria jest na liscie z logow (dziala od pierwszego wejscia)")

-- Morii linia startu MOWI o czekaniu
OBSZAR = "Moria, Kopalnia01"
ok(startW("Z1"), "start w Morii")
ok(tekstEkranu():find("zasadzki: czekam 6 s", 1, true) ~= nil, "  linia startu: 'zasadzki: czekam 6 s'")
tyknij(1.0)
rowne(E.stan.faza, "czekam", "Moria: pusta lokacja - czekam")
L.zatrzymaj("koniec", true)

-- Nowy region uczy sie sam: pierwsza zapowiedz wystarczy, nawet gdy lazik stoi
OBSZAR = "Gundabad, Tunele"
lokacja("U1", "Ciemny tunel.", { e = "U2" }, {})
lokacja("U2", "Ciemny tunel.", { w = "U1" }, {})
tu = nil
wejdz("U1")
E.dopusc("ork", true)
rowne(E.czekajTu(), 0, "Gundabad: zanim gra cos zapowie - nie czekam")
wyczysc()
linia("Z ciemnych korytarzy Khazad-Dum dobywa sie gluchy tupot stop.")
ok(E.zasadzkiDb:jeden{ obszar = "Gundabad" } ~= nil, "pierwsza zapowiedz zapisuje region w bazie (bez zadnej komendy)")
ok(tekstEkranu():find("gra zapowiada zasadzki", 1, true) ~= nil, "  ...i mowi o tym")
rowne(E.czekajTu(), 6, "  ...od teraz tu czekam 6 s")
wyczysc()
linia("Z ciemnych korytarzy Khazad-Dum dobywa sie gluchy tupot stop.")
ok(tekstEkranu():find("gra zapowiada zasadzki", 1, true) == nil, "  ...druga zapowiedz nie powtarza komunikatu")
E.komenda("czekaj tu wyl")
rowne(E.czekajTu(), 0, "'lazik exp czekaj tu wyl' - w tym regionie nie czekam")
linia("Z ciemnych korytarzy Khazad-Dum dobywa sie gluchy tupot stop.")
rowne(E.czekajTu(), 0, "  ...a kolejna zapowiedz NIE nadpisuje decyzji gracza")
E.komenda("czekaj tu wl")
rowne(E.czekajTu(), 6, "'lazik exp czekaj tu wl' - z powrotem")
L.stan.tutaj.obszar = "Moria, Kopalnia01"
E.komenda("czekaj tu wyl")
rowne(E.czekajTu("Moria, Kopalnia02"), 0, "Morie tez da sie wylaczyc (wpis gracza wygrywa z lista z logow)")
E.komenda("czekaj tu wl")
rowne(E.czekajTu("Moria, Kopalnia02"), 6, "  ...i wlaczyc z powrotem")
wyczysc()
E.komenda("czekaj")
ok(tekstEkranu():find(tytul("ZASADZKI"), 1, true) ~= nil, "'lazik exp czekaj' pokazuje karte zasadzek")
ok(tekstEkranu():find("Gundabad", 1, true) ~= nil and tekstEkranu():find("Moria", 1, true) ~= nil,
   "  ...z regionami, w ktorych czekam")
wyczysc()
E.komenda("czekaj tu cos")
ok(tekstEkranu():find("czekaj tu wl|wyl", 1, true) ~= nil, "zla skladnia 'czekaj tu' tlumaczy, co wolno")

-- Wszystkie piec brzmien zapowiedzi z 64 logow (do 02.10 wzorzec znal dwa)
OBSZAR = "Moria, Kopalnia01"
local ZAPOWIEDZI = {
  "Z ciemnych korytarzy Khazad-Dum dobywa sie gluchy tupot stop.",
  "Z ciemnych korytarzy Khazad-Dum dobywa sie ciezki tupot stop.",
  "W ciemnosci rozlega sie metaliczny chrzest i glosny, narastajacy tupot stop.",
  "Slyszysz glosny tupot i skrzeki, a po chwili z ciemnosci wylania sie zgraja krepych postaci.",
  "Z cienia wylania sie wielka, barczysta postac, stawiajaca ciezkie, wprawiajace ziemie w drzenie kroki.",
}
for _, z in ipairs(ZAPOWIEDZI) do
  startW("Z1")
  tyknij(1.0)
  local przed = E.licznik.zasadzek or 0
  linia(z)
  rowne(E.licznik.zasadzek, przed + 1, "zapowiedz rozpoznana: " .. z:sub(1, 48))
  rowne(E.stan.faza, "czekam", "  ...i trzyma mnie w lokacji")
end
L.zatrzymaj("koniec", true)

-- Zapowiedz PO walce (cisza po lupie): zostajemy, a gdy mob stanie - bijemy
lokacja("Z3", "Wielka sala w podziemiach Morii.", { e = "Z4" }, { { desc = "czarny masywny ork" } })
lokacja("Z4", "Wysoki korytarz w Morii.", { w = "Z3" }, {})
startW("Z3")
tyknij(1.0)
linia("Atakujesz czarnego masywnego orka.")
zabij("czarny masywny ork")
ok(dojdzDoFazy("po-walce", 3), "po zabiciu: cisza po walce")
linia("Z ciemnych korytarzy Khazad-Dum dobywa sie gluchy tupot stop.")
rowne(E.stan.faza, "czekam", "zapowiedz po walce: NIE wychodze, czekam na moba")
wyczysc()
tyknij(2.0)
ok(not wyslanoKiedys("e"), "  ...i ruchu nie ma")
ustawObecnych({ { desc = "zielonoskory krepy ork", atakuje = true } }, { szereg = 2 })
tyknij(E.ZASADZKA_S)
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "  ...a gdy ork stanal - bije")
L.zatrzymaj("koniec", true)

-- Zapowiedz tuz po "ide dalej": lazik pyta przed ruchem (E.przedRuchem) i zostaje
startW("Z3")
tyknij(1.0)
linia("Atakujesz czarnego masywnego orka.")
zabij("czarny masywny ork")
ok(dojdzDoFazy("spoczynek", 6), "po ciszy modul powiedzial 'ide dalej'")
wyczysc()
linia("Z ciemnych korytarzy Khazad-Dum dobywa sie gluchy tupot stop.")
tyknij(1.0)
ok(not wyslanoKiedys("e"), "zapowiedz tuz przed ruchem: lazik zostaje")
rowne(E.stan.faza, "czekam", "  ...i czeka na moba")
tyknij(E.ZASADZKA_S + 1)
ok(wyslanoKiedys("e"), "  ...a gdy nikt nie przyszedl - idzie dalej")
L.zatrzymaj("koniec", true)
OBSZAR = "Gobory"

-- ---------------------------------------------------------------------------
print("\n-- 02.10 (5): moby w lokacjach, przez ktore lazik tylko PRZECHODZI --")
-- ---------------------------------------------------------------------------
-- Log 2026-10-02#08-35-07: "(lazik) nic tu wiecej - wracam 10 kroki do: Wielka
-- sala w podziemiach Morii" i osiem lokacji z hobgoblinami bez jednego ciosu.
--   P3
--   |n
--   P0 -e- P1 -e- P2 (slepa)
lokacja("P0", "W obozie goborow.", { n = "P3", e = "P1" }, {})
lokacja("P1", "W obozie goborow.", { w = "P0", e = "P2" }, {})
lokacja("P2", "W obozie goborow.", { w = "P1" }, {})
lokacja("P3", "W obozie goborow.", { s = "P0" }, {})
E.ustaw("czekaj", 0)
ok(startW("P0", { kierunek = "e" }), "start w P0 (najpierw na wschod)")
tyknij(1.0)
rowne(ostatnie(), "e", "P0 pusta - ide na wschod")
ruch(); tyknij(3.0)
rowne(ostatnie(), "e", "P1 pusta - dalej na wschod")
ruch(); tyknij(3.0)
rowne(L.stan.tutaj.id, "P2", "jestem w slepej P2")
ok(L.stan.trasa ~= nil and #L.stan.trasa >= 1, "z P2 lazik wraca trasa do P0 (tam jest niezbadana polnoc)")
-- w miedzyczasie w P1 odrodzil sie gobor
swiat["P1"].moby = { { desc = "brudny garbaty gobor" } }
ruch()                                   -- w P1, w trakcie trasy
wyczysc()
tyknij(3.0)
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "PO DRODZE w P1 stoi gobor - lazik przerywa trase i bije")
ok(L.stan.trasa == nil, "  ...trasa wyrzucona")
rowne(E.licznik.poDrodze, 1, "  ...policzone 'po drodze'")
ok(tekstEkranu():find("po drodze", 1, true) ~= nil, "  ...i mowi o tym")
linia("Atakujesz brudnego garbatego gobora.")
zabij("brudny garbaty gobor")
swiat["P1"].moby = {}
wyczysc()
tyknij(4.0)
rowne(ostatnie(), "w", "po walce wraca do planu: dalej do P0")
L.zatrzymaj("koniec", true)

-- Za duzo celow po drodze: NIE zostajemy (to tylko przejscie, nie wejscie w walke)
local tlum9 = {}
for i = 1, 9 do tlum9[i] = { desc = "brudny garbaty gobor" } end
swiat["P1"].moby = {}
ok(startW("P0", { kierunek = "e" }), "drugi przebieg: start w P0")
tyknij(1.0); ruch(); tyknij(3.0); ruch(); tyknij(3.0)
swiat["P1"].moby = tlum9
ruch(); wyczysc(); tyknij(3.0)
ok(not wyslanoKiedys(E.KOMENDA_ATAKU), "po drodze 9 celow (limit 8) - nie zostaje")
ok(wyslanoKiedys("w"), "  ...trasa idzie dalej")
swiat["P1"].moby = {}
L.zatrzymaj("koniec", true)

-- Swiezo wyczyszczona lokacja (odstep > 0), w ktorej ZNOW sa cele, nie jest pomijana
E.ustaw("odstep", 8)
E.lokacja("P1").kiedy = math.floor(zegar)
ustawObecnych({}, {})
ok(E.juzTu("P1", nil) ~= nil, "lokacja wyczyszczona przed chwila i pusta - pomijana")
ustawObecnych({ { desc = "brudny garbaty gobor" } }, {})
ok(E.juzTu("P1", nil) == nil, "...a gdy znow ktos w niej stoi - NIE pomijana")
E.ustaw("odstep", 0)

-- Mob przyszedl, gdy zbieralismy lup (bez zadnej linii o wejsciu): nie wychodzimy
lokacja("P5", "W obozie goborow.", { e = "P6" }, { { desc = "brudny garbaty gobor" } })
lokacja("P6", "W obozie goborow.", { w = "P5" }, {})
startW("P5")
tyknij(1.0)
linia("Atakujesz brudnego garbatego gobora.")
zabij("brudny garbaty gobor")
ok(dojdzDoFazy("po-walce", 3), "po zabiciu: cisza po walce")
ustawObecnych({ { desc = "stary niski gobor" } }, {})   -- stoi, jeszcze nie bije
wyczysc()
tyknij(4.0)
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "nowy mob w trakcie ciszy po walce - bije, zamiast wychodzic")
ok(not wyslanoKiedys("e"), "  ...i nie ruszam sie z lokacji")
L.zatrzymaj("koniec", true)

-- "lazik pomin" w lokacji z celami: zaczep "zostan" nie moze nas cofnac
E.ustaw("hpWalka", 10)
startW("P5", { hp = 9 })
tyknij(1.0)
rowne(E.stan.faza, "pauza", "pauza na zdrowie w lokacji z gobrem")
wyczysc()
E.pomin()
tyknij(1.0)
ok(wyslanoKiedys("e"), "'lazik pomin': ide dalej mimo celu w lokacji (nie zostaje)")
ok(not wyslanoKiedys(E.KOMENDA_ATAKU), "  ...i nie atakuje")
L.zatrzymaj("koniec", true)

-- Atak w trakcie czekania na zdrowie: walka i tak trwa - bijemy sie, nie czekamy
E.ustaw("hpWalka", 10)
startW("P5", { hp = 9 })
tyknij(1.0)
rowne(E.stan.faza, "pauza", "kondycja 9/13 (prog 10): czekam, az sie wylizesz")
ustawObecnych({ { desc = "brudny garbaty gobor", atakuje = true } }, { hp = 9 })
wyczysc()
linia("Brudny garbaty gobor atakuje cie!")
tyknij(1.0)
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "ktos mnie atakuje w czasie pauzy - 'gzabij wszystkich' mimo progu zdrowia")
L.zatrzymaj("koniec", true)

-- ---------------------------------------------------------------------------
print("\n-- 02.10 (3): SOLO - bez najemnika --")
-- ---------------------------------------------------------------------------
-- Zgloszenie: "lazik nie przewiduje chodzenia solo bez najemnika". Log
-- 2026-10-02#08-35-07: "(exp) tryb zaslony, a najemnika przy mnie nie ma"
-- i na 'przejdz za najemnika' gra: "Alez nie masz zadnej druzyny!".
-- Decyzja gracza: w walce NIE leczyc, doleczac sie dopiero po walce.
SOLO = true
E.ustaw("tryb", "zaslona")
E.ustaw("lecz", 11)
lokacja("V1", "W obozie goborow.", { e = "V2" }, { { desc = "brudny garbaty gobor" } })
lokacja("V2", "W obozie goborow.", { w = "V1" }, {})
ok(startW("V1"), "start solo")
ok(tekstEkranu():find("SOLO", 1, true) ~= nil, "linia startu mowi: SOLO")
tyknij(1.0)
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "solo: atak jest")
tyknij(2.0)
ok(not wyslanoKiedys(E.KOMENDA_ZASLONY), "solo: komendy zaslony NIE MA (choc tryb = zaslona)")
ok(not tekstEkranu():find("tryb zaslony, a najemnika", 1, true), "  ...i nie ma starego ostrzezenia")
linia("Atakujesz brudnego garbatego gobora.")
E.stan.skupienie = true; E.stan.modlitwa = true; E.stan.ostatnieLeczenie = 0
ustawObecnych({ { desc = "brudny garbaty gobor", atakuje = true } }, { hp = 9, bezNajemnika = true })
witalneMana(9, 9, 10)
wyczysc()
tyknij(E.PULS_S + 1)
ok(not wyslanoKiedys("/mlek") and not wyslanoKiedys("/mlekn"), "solo w walce (9/13): NIE lecze - decyzja gracza")
zabij("brudny garbaty gobor")
ok(dojdzDoFazy("dolecz", 6), "po walce solo przy 9/13: doleczam sie")
tyknij(1.0)
ok(wyslanoKiedys("/mlek"), "  ...wysylam /mlek")
ok(not wyslanoKiedys("e"), "  ...i jeszcze nie ide dalej")
ok(tekstEkranu():find("doleczam sie przed dalsza droga", 1, true) ~= nil, "  ...mowie, co robie")
linia("Wyciagasz reke nad zranionym miejscem, szepczac slowa zaklecia. Chwile pozniej pojawia sie pulsujace, blekitne swiatlo, ktore wnikajac w cialo, zasklepia i leczy kilka ran.")
witalneMana(12, 9, 9)
wyczysc()
tyknij(2.0)
ok(wyslanoKiedys("e"), "doleczony (12/13) - ide dalej")
rowne(E.licznik.doleczen, 1, "  ...policzone doleczanie")
L.zatrzymaj("koniec", true)

-- solo i zdrowy po walce: od razu dalej
ok(startW("V1"), "start solo (zdrowy)")
tyknij(1.0)
linia("Atakujesz brudnego garbatego gobora.")
zabij("brudny garbaty gobor")
wyczysc()
tyknij(5.0)
ok(wyslanoKiedys("e") and not wyslanoKiedys("/mlek"), "solo, 13/13 po walce: bez doleczania, od razu dalej")
L.zatrzymaj("koniec", true)

-- Gra mowi wprost: "Alez nie masz zadnej druzyny!" -> solo, choc GMCP mialo najemnika
SOLO = false
ok(startW("V1"), "start z najemnikiem w GMCP")
tyknij(3.0)
ok(wyslanoKiedys(E.KOMENDA_ZASLONY), "z najemnikiem: zaslona idzie")
wyczysc()
linia("Alez nie masz zadnej druzyny!")
ok(E.stan.solo == true, "'Alez nie masz zadnej druzyny!' -> solo")
ok(tekstEkranu():find("nie masz druzyny", 1, true) ~= nil, "  ...i mowi o tym")
L.zatrzymaj("koniec", true)

-- Jedno wejscie bez najemnika (GMCP sie spoznil) to jeszcze nie solo; dwa - juz tak.
-- Najemnik wraca - koniec solo.
SOLO = false
lokacja("V3", "W obozie goborow.", { e = "V4" }, {})
lokacja("V4", "W obozie goborow.", { w = "V3", e = "V5" }, {})
lokacja("V5", "W obozie goborow.", { w = "V4", e = "V6" }, {})
lokacja("V6", "W obozie goborow.", { w = "V5" }, {})
ok(startW("V3"), "start z najemnikiem")
ok(E.stan.solo == false, "  ...nie solo")
tyknij(1.0)
SOLO = true
ruch(); tyknij(3.0)
ok(E.stan.solo == false, "jedno wejscie bez najemnika w GMCP - jeszcze nie solo")
ruch(); tyknij(3.0)
ok(E.stan.solo == true, "drugie pod rzad - solo")
SOLO = false
ruch(); wyczysc(); tyknij(3.0)
ok(E.stan.solo == false, "najemnik znow w GMCP - koniec solo")
ok(tekstEkranu():find("najemnik znow przy mnie", 1, true) ~= nil, "  ...i mowi o tym")
L.zatrzymaj("koniec", true)

-- Poobijany PO walce, nikt nie bije (prog stopu lazika 5): leczymy sie na miejscu,
-- zamiast stawac na 'malo zdrowia'
SOLO = true
ok(startW("V1"), "start solo")
tyknij(1.0)
linia("Atakujesz brudnego garbatego gobora.")
zabij("brudny garbaty gobor")
ok(dojdzDoFazy("po-walce", 3), "po walce")
E.stan.skupienie = true; E.stan.modlitwa = true; E.stan.ostatnieLeczenie = 0
ustawObecnych({}, { hp = 5, bezNajemnika = true })
wyczysc()
witalneMana(5, 9, 10)
ok(L.stan.aktywny, "kondycja 5/13 po walce (nikt nie bije): lazik NIE staje")
rowne(E.stan.faza, "leczenie", "  ...leczy sie na miejscu")
tyknij(1.0)
ok(wyslanoKiedys("/mlek"), "  .../mlek")
ustawObecnych({}, { hp = 12, bezNajemnika = true })
witalneMana(12, 9, 8)
wyczysc()
tyknij(E.LECZ_PULS_S + 2)
ok(wyslanoKiedys("e"), "  ...wyleczony - ide dalej (nie bylo odwrotu, wiec nie ma dokad wracac)")
L.zatrzymaj("koniec", true)
SOLO = false

-- ---------------------------------------------------------------------------
print("\n-- 02.10 (2): magia wyl = NIC nie czaruje --")
-- ---------------------------------------------------------------------------
odswiezUstawienia("wyl")
E.ustaw("lecz", 11)
zacznijWalke(10, { szereg = 2, hpNajemnika = 9 })
E.stan.skupienie = true; E.stan.modlitwa = true; E.stan.ostatnieLeczenie = 0
wyczysc()
tyknij(E.PULS_S + 1)
ok(not wyslanoKiedys("/mlekn"), "magia wyl: ranny najemnik (9/13) - NIE lecze")
ok(not wyslanoKiedys(E.KOMENDA_PRZODU), "  ...i nie zamieniam szeregow z braku many")
ok(E.lecz(E.ALIAS_LECZ_MNIE, "test") == false, "  ...E.lecz odmawia kazdego rzucenia")
-- odwrot dla najemnika jak bez many (8/13), choc mana pelna
ustawObecnych({ { desc = "brudny garbaty gobor", atakuje = true } }, { szereg = 2, hpNajemnika = 8 })
witalneMana(13, 9, 11)
E.stan.ostatniOdwrotId = nil
wyczysc()
E.puls()
rowne(E.stan.faza, "odwrot", "magia wyl: najemnik 8/13 przy PELNEJ manie -> odwrot (leczenia nie bedzie)")
ok(tekstEkranu():find("magia wyl - nie lecze", 1, true) ~= nil, "  ...z powodem")
-- w cichej lokacji: nic nie rzuca, czeka, az kondycja wroci sama
ruch()
ustawObecnych({}, { hp = 8, hpNajemnika = 8, szereg = 1 })
witalneMana(8, 9, 11)
wyczysc()
tyknij(3.0 + E.ODWROT_ROZEJRZYJ_S)
rowne(E.stan.faza, "leczenie", "cicha lokacja - faza leczenia")
ok(not wyslanoKiedys("/mlek") and not wyslanoKiedys("/mlekn"), "  ...ale nic nie rzucam (magia wyl)")
ok(tekstEkranu():find("odpoczywam", 1, true) ~= nil, "  ...mowie, ze odpoczywam")
tyknij(30)
ok(L.stan.aktywny and E.stan.faza == "leczenie", "  ...30 s pozniej dalej czekam (mana pelna, ale czarow nie ma)")
ustawObecnych({}, { hp = 12, hpNajemnika = 12, szereg = 1 })
witalneMana(12, 9, 11)
tyknij(E.LECZ_PULS_S + 0.5)
rowne(E.stan.faza, "powrot", "kondycja wrocila sama - wracam tam, skad uciekalem")
L.zatrzymaj("koniec", true)
-- solo przy magii wyl: bez doleczania
SOLO = true
ok(startW("V1"), "start solo z magia wyl")
ok(tekstEkranu():find("nie czaruje", 1, true) ~= nil, "linia startu: magia WYL - nie czaruje")
tyknij(1.0)
linia("Atakujesz brudnego garbatego gobora.")
ustawObecnych({ { desc = "brudny garbaty gobor", atakuje = true } }, { hp = 9, bezNajemnika = true })
witalneMana(9, 9, 10)
zabij("brudny garbaty gobor")
wyczysc()
tyknij(5.0)
ok(wyslanoKiedys("e") and not wyslanoKiedys("/mlek"), "solo + magia wyl: po walce bez doleczania, od razu dalej")
L.zatrzymaj("koniec", true)
SOLO = false
odswiezUstawienia("auto")
-- karta i pomoc
wyczysc()
E.komenda("magia wyl")
ok(tekstEkranu():find("nic nie czaruje", 1, true) ~= nil, "'lazik exp magia wyl' mowi: nic nie czaruje")
odswiezUstawienia("auto")
local wpisLazika = nil
for _, k in ipairs(wl.komendy or {}) do if k.komenda == "lazik" then wpisLazika = k end end
local maMagie, poExp = false, false
for i, p in ipairs(wpisLazika and wpisLazika.podkomendy or {}) do
  if p[1]:find("lazik exp magia", 1, true) then maMagie = true end
  if p[1] == "lazik exp" and wpisLazika.podkomendy[i + 1]
     and wpisLazika.podkomendy[i + 1][1]:find("^lazik exp ") then poExp = true end
end
ok(maMagie, "indra-pomoc: 'lazik exp magia wl|wyl|auto' jest w spisie (o to bylo zgloszenie)")
ok(poExp, "  ...zaraz pod 'lazik exp'")
E.dopiszDoSpisu()
local ileMagii = 0
for _, p in ipairs(wpisLazika and wpisLazika.podkomendy or {}) do
  if p[1]:find("lazik exp magia", 1, true) then ileMagii = ileMagii + 1 end
end
rowne(ileMagii, 1, "  ...i drugie dopisanie nie dubluje wierszy")

-- ---------------------------------------------------------------------------
print("\n-- 02.10 (1): lowiectwo auto - lazik daje czas na oprawianie --")
-- ---------------------------------------------------------------------------
-- Log 2026-09-29#07-16-59: lowiectwo wycinalo mieso z ogara, a lazik po 2,5 s
-- ciszy wyslal "nw" - szesc razy "W tej chwili wykonujesz inna czynnosc"
-- i STOP "gra odrzuca ruch (zajety) 6 razy".
local Lw = wl.lowiectwo
Lw.komenda("auto wl")
lokacja("W1", "Zniszczone ruiny.", { e = "W2" },
        { { desc = "mocny szczuply piekielny ogar" }, { desc = "wsciekly czujny piekielny ogar" } })
lokacja("W2", "Zniszczone ruiny.", { w = "W1" }, {})
E.dopusc("ogar", true)
ok(startW("W1"), "start: dwa ogary")
tyknij(1.0)
linia("Atakujesz mocnego szczuplego piekielnego ogara i wscieklego czujnego piekielnego ogara.")
ustawObecnych({ { desc = "mocny szczuply piekielny ogar", atakuje = true },
                { desc = "wsciekly czujny piekielny ogar", atakuje = true } }, { szereg = 2 })
zabij("mocny szczuply piekielny ogar")
wyczysc()
linia("Rytual ten podziala tylko na ciala humanoidow.")
tyknij(3.0)
ok(not wyslanoZaczynajac("wytnij"), "pierwszy ogar padl, drugi bije: lowiectwo NIE tnie w walce")
rowne((Lw.zajete()), "czekam z oprawianiem do konca walki", "  ...tylko czeka")
wypisane = {}
zabij("wsciekly czujny piekielny ogar")
tyknij(3.0)
-- od 02.10.2026 lowiectwo NAJPIERW pyta gre, co jest w ciele
ok(wyslanoKiedys("przeszukaj cialo"), "walka skonczona - lowiectwo przeszukuje cialo")
linia("Zaczynasz przeszukiwac cialo wscieklego czujnego piekielnego ogara.")
tyknij(3.0)
-- ta sama lista, co dla tego ogara w logu 2026-09-29#07-16-59
linia("Po dokladnym przeszukaniu ciala stwierdzasz, ze moglbys sprobowac wyrwac lub wyciac czaszke i dwoje uszu oraz upuscic troche krwi.")
tyknij(0.5)
ok(wyslanoKiedys("wytnij czaszke z ciala"), "z listy gry: 'wytnij czaszke' (wycinamy, nie wyrywamy)")
linia("Zaczynasz sprawnie wycinac czaszke z ciala wscieklego czujnego piekielnego ogara.")
ok(tekstEkranu():find("oprawiam ciala - czekam z nastepnym krokiem", 1, true) ~= nil, "lazik mowi, na co czeka")
wyczysc()
tyknij(10.0)
ok(not wyslanoKiedys("e"), "lazik NIE rusza w trakcie oprawiania (dawniej: 'nw' i 6 odbic)")
rowne(L.stan.faza, "czynnosc", "  ...faza lazika: czynnosc")
linia("Wycinasz czaszke piekielnego ogara z ciala wscieklego czujnego piekielnego ogara.")
tyknij(1.0)
ok(wyslanoKiedys("wytnij ucho z ciala"), "po czaszce uszy ('dwoje uszu' -> ucho)")
linia("Nie ma tu niczego takiego.")             -- koniec cial w lokacji
wyczysc()
tyknij(3.0)
ok(wyslanoKiedys("e"), "lowiectwo skonczylo - lazik idzie dalej")
L.zatrzymaj("koniec", true)

-- walka, ktora wybuchnie w trakcie oprawiania, wstrzymuje je do konca walki
lokacja("W3", "Zniszczone ruiny.", { e = "W4" }, { { desc = "mocny szczuply piekielny ogar" } })
lokacja("W4", "Zniszczone ruiny.", { w = "W3" }, {})
ok(startW("W3"), "start: jeden ogar")
tyknij(1.0)
linia("Atakujesz mocnego szczuplego piekielnego ogara.")
zabij("mocny szczuply piekielny ogar")
linia("Rytual ten podziala tylko na ciala humanoidow.")
tyknij(3.0)
ok(Lw.stan.aktywny, "po walce lowiectwo tnie")
-- zasadzka: wsciekly ogar przybiega i bije
ustawObecnych({ { desc = "wsciekly czujny piekielny ogar", atakuje = true } }, { szereg = 2 })
wyczysc()
linia("Wsciekly czujny piekielny ogar atakuje cie!")
tyknij(1.0)
ok(wyslanoKiedys(E.KOMENDA_ATAKU), "atak w trakcie oprawiania: modul wraca do walki")
ok(not Lw.stan.aktywny, "  ...a lowiectwo wstrzymane (cieciem blokowaloby leczenie)")
rowne((Lw.zajete()), "czekam z oprawianiem do konca walki", "  ...i czeka do konca walki")
linia("Atakujesz wscieklego czujnego piekielnego ogara.")
zabij("wsciekly czujny piekielny ogar")
wyczysc()
tyknij(3.0)
ok(wyslanoKiedys("przeszukaj cialo"), "po walce lowiectwo wraca do cial (od przeszukania)")
L.zatrzymaj("koniec", true)
Lw.stop("koniec testu")
Lw.komenda("auto wyl")

-- ---------------------------------------------------------------------------
print("\n-- 03.10: 'wesprzyj najemnika' - nie stoje, gdy moj cel ucieknie --")
-- ---------------------------------------------------------------------------
-- Zgloszenie: "lazik exp czasami, a nawet czesto - ja nie atakuje wrogow.
-- Powinien profilaktycznie raz na jakis czas wysylac podczas walki komende
-- wesprzyj najemnika." Log 2026-10-03#08-10-15: trzy razy STOP "walka trwa
-- 10 min", za kazdym razem to samo - "X uciekl ci.", Gorzom bierze nowy cel,
-- a ja stoje. Linie ponizej sa przepisane z tego logu (bez cyfry sily, ktora
-- dorysowuje malarz walki - trigger jej nie widzi).
do
  local KW = E.KOMENDA_WESPRZYJ
  local function ileWesprzyj()
    local n = 0
    for _, c in ipairs(wyslane) do if c == KW then n = n + 1 end end
    return n
  end
  local HOB = { "przebiegly wychudzony hobgoblin", "jednooki chudy hobgoblin", "wytatuowany doswiadczony hobgoblin" }
  -- log 2026-10-03#08-10-15, linie 14215 i 2951 (moje ciecia, ktore hobgoblin uniknal)
  local MOJ_CIOS = {
    "Przebiegly wychudzony hobgoblin niemrawo unika twojego ciecia lodowatym blyszczacym ostrzem otoczonym wyrazna niebieska poswiata.",
    "Jednooki chudy hobgoblin szczesliwie unika twojego ciecia lodowatym blyszczacym ostrzem otoczonym wyrazna niebieska poswiata.",
  }
  -- linie 3425 i 3418
  local GORZOM_BIJE = "Gorzom prosto plytko dzga przebieglego wychudzonego hobgoblina ciezkim kunsztownym kiscieniem trafiajac w korpus."
  local BIJA_GORZOMA = "Jednooki chudy hobgoblin tnie zakrzywionym stalowym mieczem Gorzoma w korpus, trafiajac go nieszkodliwie w nowy kunsztowny plaszcz."
  -- linie 3457, 3458 i 3464 - ucieczka, po ktorej stalem 148 linii
  local UCIEKL = "Przebiegly wychudzony hobgoblin uciekl ci."
  local WYBIEGA = "Przebiegly wychudzony hobgoblin w panice wybiega na polnoc."
  local GORZOM_NOWY = "Gorzom koncentruje sie na walce z jednookim chudym hobgoblinem."

  rowne(E.DOMYSLNE.wesprzyj, 10, "domyslnie: 10 s bez mojego ciosu -> wesprzyj")
  rowne(KW, "wesprzyj najemnika", "komenda doslownie z prosby gracza")
  for _, n in ipairs({ "exp-cel-zniknal", "exp-wspieram", "exp-juz-walcze" }) do
    ok(nazwyTrig[n] == true or (function()
      for _, t in ipairs(zarejestrowane) do if t.name == n then return true end end
      return false
    end)(), "trigger " .. n)
  end

  E.dopusc("hobgoblin", true)          -- obszar Gobory
  odswiezUstawienia("nie")             -- lista czarow nie miesza sie do wysylek
  E.ustaw("czekaj", 0)
  E.ustaw("wesprzyj", E.DOMYSLNE.wesprzyj)
  lokacja("WS1", "Mur wschodni.", { e = "WS2" }, { { desc = HOB[1] }, { desc = HOB[2] }, { desc = HOB[3] } })
  lokacja("WS2", "Mur polnocny.", { w = "WS1" }, {})
  lokacja("WS3", "Mur zachodni.", { e = "WS2" }, { { desc = HOB[1] } })

  -- Walka w WS1: trzy hobgobliny bija Gorzoma, ja stoje za nim.
  local function walkaWS1(opcje)
    opcje = opcje or {}
    startW("WS1")
    tyknij(1.0)
    linia("Atakujesz przebieglego wychudzonego hobgoblina, jednookiego chudego hobgoblina i wytatuowanego doswiadczonego hobgoblina.")
    ustawObecnych({ { desc = HOB[1], atakuje = true }, { desc = HOB[2], atakuje = true },
                    { desc = HOB[3], atakuje = true } }, { szereg = 2, bezNajemnika = opcje.solo })
    tyknij(2.0)
    linia("Przechodzisz do drugiego szeregu druzyny, chowajac sie za Gorzoma.")
  end
  -- 'sek' sekund walki krokami po 1 s, linie co 2 s (z moim ciosem albo bez).
  -- Zwraca zegar kazdej wysylki "wesprzyj najemnika".
  local function walcz(sek, ja)
    local czasy, bylo = {}, ileWesprzyj()
    for i = 1, sek do
      if i % 2 == 1 then
        if ja then linia(MOJ_CIOS[1]) end
        linia(GORZOM_BIJE)
        linia(BIJA_GORZOMA)
      end
      tyknij(1.0)
      while bylo < ileWesprzyj() do bylo = bylo + 1; czasy[#czasy + 1] = zegar end
    end
    return czasy
  end
  -- Ucieczka mojego celu - jak w logu, razem z GMCP.
  local function ucieczka()
    linia(UCIEKL)
    linia(WYBIEGA)
    usunMoba(HOB[1])
    linia(GORZOM_NOWY)
  end

  -- 1. BEZ malarza walki (walka_kolory) moich ciosow nie widac - wtedy
  --    doslownie to, o co prosil gracz: profilaktycznie co 10 s walki.
  ok(E.licznikCiosow() == nil, "bez malarza walki licznika moich ciosow nie ma")
  walkaWS1()
  rowne(E.stan.faza, "walka", "walka trwa")
  wyczysc()
  walcz(7, true)
  rowne(ileWesprzyj(), 0, "przez pierwsze sekundy walki nic")
  for _ = 1, E.ust.wesprzyj do
    tyknij(1.0)
    if ileWesprzyj() > 0 then break end
  end
  rowne(ileWesprzyj(), 1, "po 10 s walki: profilaktycznie '" .. KW .. "'")
  ok(tekstEkranu():find("profilaktycznie", 1, true) ~= nil, "  ...i mowi, ze profilaktycznie")
  linia("Juz walczysz z przebieglym wychudzonym hobgoblinem.")
  rowne(E.licznik.wesprzyjJuz, 1, "'Juz walczysz z ...' zaraz po wysylce - policzone jako niepotrzebne")
  rowne(E.stan.walka.cel, "przebieglym wychudzonym hobgoblinem", "  ...i wiem, z kim walcze")
  wyczysc()
  walcz(8, true)
  rowne(ileWesprzyj(), 0, "  ...a zegar liczy od nowa: przez nastepne 8 s nic")
  L.zatrzymaj("koniec", true)

  -- 2. Z malarzem walki (tak jest w grze) widac KAZDY moj cios.
  assert(loadfile(BASE .. "/modules/wiedza/kolory.lua"))()(wl)
  assert(loadfile(BASE .. "/modules/walka_kolory.lua"))()(wl)
  ok(E.licznikCiosow() ~= nil, "malarz walki zaladowany - widze swoje ciosy")
  local przed = E.licznikCiosow()
  linia(MOJ_CIOS[1])
  rowne(E.licznikCiosow(), przed + 1, "'... unika twojego ciecia ...' to MOJ cios")
  linia(GORZOM_BIJE)
  linia(BIJA_GORZOMA)
  rowne(E.licznikCiosow(), przed + 1, "ciosy Gorzoma i ciosy w Gorzoma - nie moje")

  -- 3. Zwykla walka: bije co 2 s -> zadnego "wesprzyj" (w srodku walki gra
  --    odpowiedzialaby tylko "Juz walczysz" albo "Spokojnie...").
  walkaWS1()
  wyczysc()
  walcz(30, true)
  rowne(ileWesprzyj(), 0, "30 s walki, bije co 2 s - nic nie wysylam")

  -- 4. MOJ CEL UCIEKA: zaraz "wesprzyj najemnika"
  ucieczka()
  rowne(ileWesprzyj(), 0, "zaraz po 'uciekl ci' jeszcze nic (najemnik bierze nowy cel w tej samej paczce linii)")
  tyknij(1.0)
  rowne(ileWesprzyj(), 1, "po ucieczce mojego celu: '" .. KW .. "'")
  ok(tekstEkranu():find("moj cel uciekl", 1, true) ~= nil, "  ...i mowi dlaczego")
  rowne(E.licznik.ucieczekCelu, 1, "  ...ucieczka celu policzona")
  linia("Wspierasz Gorzoma w walce z jednookim chudym hobgoblinem.")
  rowne(E.licznik.wesprzyjOk, 1, "'Wspierasz Gorzoma w walce z ...' - przyjete")
  rowne(E.stan.walka.cel, "jednookim chudym hobgoblinem", "  ...i wiem, z kim walcze")
  ok(E.stan.walka.celUciekl == nil, "  ...sprawa ucieczki zamknieta")
  wyczysc()
  walcz(20, true)
  rowne(ileWesprzyj(), 0, "bije dalej - zadnego kolejnego 'wesprzyj'")
  L.zatrzymaj("koniec", true)

  -- 5. KOLEJNOSC TRIGGEROW W MUDLECIE: nasz catch-all stoi PRZED malarzem,
  --    wiec ostatni cios w uciekajacego dochodzi do licznika razem z linia
  --    ucieczki. Nie wolno go wziac za cios PO ucieczce.
  walkaWS1()
  walcz(4, true)
  wyczysc()
  local K = wl.walkaKolory
  K.licznik.osie.jaWrog = (K.licznik.osie.jaWrog or 0) + 1   -- malarz doliczyl poprzednia linie dopiero teraz
  ucieczka()
  tyknij(1.0)
  rowne(ileWesprzyj(), 1, "zalegly cios SPRZED ucieczki nie odwoluje wsparcia")
  L.zatrzymaj("koniec", true)

  -- 6. Gra sama dala mi nowy cel -> nic
  walkaWS1()
  walcz(4, true)
  wyczysc()
  linia(UCIEKL)
  linia("Koncentrujesz sie na walce z jednookim chudym hobgoblinem.")
  usunMoba(HOB[1])
  tyknij(4.0)
  rowne(ileWesprzyj(), 0, "po ucieczce gra dala mi nowy cel ('Koncentrujesz sie...') - nie wysylam")
  -- ...a moj cios w innego tez to zalatwia
  linia(UCIEKL)
  linia(MOJ_CIOS[2])
  tyknij(4.0)
  rowne(ileWesprzyj(), 0, "po ucieczce zaraz moj cios w innego - nie wysylam")
  L.zatrzymaj("koniec", true)

  -- 7. "Twoj cel zniknal z pola widzenia." (bez "uciekl ci") - to samo
  walkaWS1()
  walcz(4, true)
  wyczysc()
  linia("Twoj cel zniknal z pola widzenia.")
  usunMoba(HOB[1])
  tyknij(1.0)
  rowne(ileWesprzyj(), 1, "'Twoj cel zniknal z pola widzenia.' - tez '" .. KW .. "'")
  L.zatrzymaj("koniec", true)

  -- 8. Stoje BEZ znanej przyczyny (np. Gorzom dobil moj cel): po ~10 s bez
  --    mojego ciosu, potem nie czesciej niz co 10 s.
  walkaWS1()
  walcz(4, true)                          -- ostatni moj cios ~2 s przed 'od'
  wyczysc()
  local od = zegar
  local czasy = walcz(26, false)
  ok(#czasy >= 2, "26 s bez mojego ciosu: wsparcie idzie (" .. #czasy .. " razy)")
  ok(czasy[1] ~= nil and czasy[1] - od >= 7 and czasy[1] - od <= 13,
     "  ...pierwsze ok. 10 s po ostatnim ciosie (" .. tostring(czasy[1] and (czasy[1] - od)) .. " s od 'od')")
  ok(czasy[2] ~= nil and czasy[2] - czasy[1] >= 9,
     "  ...kolejne nie czesciej niz co 10 s (" .. tostring(czasy[2] and (czasy[2] - czasy[1])) .. " s)")
  ok(tekstEkranu():find("nie bije od", 1, true) ~= nil, "  ...i mowi 'nie bije od N s'")
  L.zatrzymaj("koniec", true)

  -- 9. Gra nie odpowiada na wsparcie (albo "Spokojnie..."): ponawiam przy
  --    pulsach, ale najwyzej E.WESPRZYJ_PILNE_MAX razy na jedna ucieczke.
  walkaWS1()
  walcz(4, true)
  wyczysc()
  ucieczka()
  tyknij(1.0)
  rowne(ileWesprzyj(), 1, "pierwsza proba po ucieczce")
  linia("Spokojnie... walka dopiero sie zaczela, musisz chwilke poczekac aby zaatakowac kogos innego.")
  rowne(E.stan.faza, "walka", "  'Spokojnie...' w walce niczego nie psuje")
  walcz(7, false)
  rowne(ileWesprzyj(), E.WESPRZYJ_PILNE_MAX, "bez odpowiedzi: " .. E.WESPRZYJ_PILNE_MAX .. " proby na ucieczke, potem przerwa")
  ok(tekstEkranu():find("2. raz", 1, true) ~= nil, "  ...ponowienia sa ponumerowane")
  L.zatrzymaj("koniec", true)

  -- 10. Uciekl OSTATNI - nie ma kogo wspierac, walka sie konczy.
  startW("WS3")
  tyknij(1.0)
  linia("Atakujesz przebieglego wychudzonego hobgoblina.")
  ustawObecnych({ { desc = HOB[1], atakuje = true } }, { szereg = 2 })
  tyknij(2.0)
  wyczysc()
  linia(UCIEKL)
  linia(WYBIEGA)
  usunMoba(HOB[1])
  tyknij(2.0)
  rowne(ileWesprzyj(), 0, "uciekl ostatni wrog - nie wysylam")
  rowne(E.stan.faza, "po-walce", "  ...walka sie skonczyla")
  L.zatrzymaj("koniec", true)

  -- 11. SOLO: nie ma kogo wspierac.
  SOLO = true
  walkaWS1({ solo = true })
  ok(E.stan.solo == true, "solo")
  wyczysc()
  ucieczka()
  walcz(15, false)
  rowne(ileWesprzyj(), 0, "SOLO: zadnego '" .. KW .. "'")
  L.zatrzymaj("koniec", true)
  SOLO = false

  -- 12. Bramka najemnika: po rozkazie /nw serwer pisze o najemniku w DRUGIEJ
  --     osobie ("Wspierasz Indre ...", "Juz walczysz ...") - to nie ja.
  walkaWS1()
  walcz(2, true)
  local okPrzed = E.licznik.wesprzyjOk or 0
  local celPrzed = E.stan.walka.cel
  linia("Rozkazujesz Gorzomowi: wesprzyj.")
  linia("Wspierasz Indre w walce z dlugowlosym dojrzalym hobgoblinem.")
  linia("")
  rowne(E.licznik.wesprzyjOk or 0, okPrzed, "'Wspierasz Indre ...' po /nw to najemnik - nie moje wsparcie")
  linia("Rozkazujesz Gorzomowi: wesprzyj.")
  linia("Juz walczysz z przebieglym muskularnym hobgoblinem.")
  linia("")
  rowne(E.stan.walka.cel, celPrzed, "'Juz walczysz ...' najemnika nie zmienia MOJEGO celu")
  linia("Rozkazujesz Gorzomowi: wesprzyj.")
  linia(UCIEKL)
  linia("")
  ok(E.stan.walka.celUciekl == nil, "'uciekl ci' w odpowiedzi na rozkaz - to cel najemnika, nie moj")
  L.zatrzymaj("koniec", true)

  -- 13. Komenda, karta, spis
  wyczysc()
  E.komenda("wesprzyj 0")
  rowne(E.ust.wesprzyj, 0, "'lazik exp wesprzyj 0' wylacza")
  walkaWS1()
  walcz(4, true)
  wyczysc()
  ucieczka()
  walcz(15, false)
  rowne(ileWesprzyj(), 0, "  ...i wtedy nic nie idzie - ani po ucieczce, ani po 10 s")
  L.zatrzymaj("koniec", true)
  E.komenda("wesprzyj wl")
  rowne(E.ust.wesprzyj, 10, "'lazik exp wesprzyj wl' - z powrotem 10 s")
  wyczysc()
  E.komenda("wesprzyj 3")
  rowne(E.ust.wesprzyj, E.WESPRZYJ_MIN_S, "'wesprzyj 3' - najmniej " .. E.WESPRZYJ_MIN_S .. " s")
  ok(tekstEkranu():find("najmniej", 1, true) ~= nil, "  ...i mowi dlaczego")
  E.komenda("wesprzyj 15")
  rowne(E.ust.wesprzyj, 15, "'lazik exp wesprzyj 15'")
  wyczysc()
  E.komenda("wesprzyj")
  ok(tekstEkranu():find("15 s bez mojego ciosu", 1, true) ~= nil, "'lazik exp wesprzyj' mowi, co ustawione")
  wyczysc()
  E.komenda("wesprzyj bzdura")
  ok(tekstEkranu():find("sekundy", 1, true) ~= nil, "bledna skladnia tlumaczy, o co chodzi")
  E.ustaw("wesprzyj", E.DOMYSLNE.wesprzyj)
  wyczysc()
  E.pokaz()
  ok(tekstEkranu():find("ja najemnika", 1, true) ~= nil, "karta 'lazik exp': wiersz 'wesprzyj'")
  wyczysc()
  E.diagnostyka()
  ok(tekstEkranu():find("ucieczek celu", 1, true) ~= nil, "'wl exp': liczniki wsparcia")
  local wSpisie = false
  for _, k in ipairs(wl.komendy or {}) do
    if k.komenda == "lazik" then
      for _, p in ipairs(k.podkomendy or {}) do
        if p[1]:find("lazik exp wesprzyj", 1, true) then wSpisie = true end
      end
    end
  end
  ok(wSpisie, "indra-pomoc: 'lazik exp wesprzyj' jest w spisie")
  odswiezUstawienia("auto")
end

-- ---------------------------------------------------------------------------
print("\n-- 05.10: koniec przejscia i czekanie na odrodzenie --")
-- ---------------------------------------------------------------------------
-- Zgloszenie: "zdarza mu sie chodzic dlugo po morii i wszystko dziala
-- idealnie, a potem on staje bo wszystko uwaza ze wybil. ale nowe npce sie
-- pojawiaja a on stoi i nie rusza sie juz". Log 2026-10-04#07-14-31: po 184
-- lokacjach "(lazik) stop - przeszukalem wszystko", a potem OSIEM razy
-- "lazik exp start" -> "wznawiam z: ..." -> ten sam stop w tej samej sekundzie.
-- Ustawione bylo "odstep 0" (jedno przejscie) - z rady na pierwszy przebieg.
do
  E.ustaw("czekaj", 0)
  odswiezUstawienia("nie")
  local KONIEC = "przeszukalem wszystko"
  lokacja("K1", "W obozie goborow.", { e = "K2" }, { { desc = "brudny garbaty gobor" } })
  lokacja("K2", "W obozie goborow.", { w = "K1" }, { { desc = "stary niski gobor" } })
  local function przejscie()
    tyknij(1.0)
    linia("Atakujesz brudnego garbatego gobora.")
    zabij("brudny garbaty gobor")
    tyknij(6.0)                       -- cisza po walce -> lazik idzie dalej (e)
    rowne(ruch(), "poszedl e", "  [K1 -> K2]")
    tyknij(1.0)
    linia("Atakujesz starego niskiego gobora.")
    zabij("stary niski gobor")
    tyknij(6.0)
  end

  -- 1. Jedno przejscie: stop z wyjasnieniem, a F10 = NOWE przejscie
  E.ustaw("odstep", 0)
  ok(startW("K1"), "[start: jedno przejscie]")
  przejscie()
  ok(L.stan.aktywny == false and L.stan.powod:find(KONIEC, 1, true) ~= nil,
     "jedno przejscie: po ostatniej lokacji lazik staje")
  ok(tekstEkranu():find("KONIEC PRZEJSCIA", 1, true) ~= nil, "  ramka 'KONIEC PRZEJSCIA' - nie sama zielona linia lazika")
  ok(tekstEkranu():find("lazik exp odstep 8", 1, true) ~= nil, "  ...mowi, jak chodzic w kolko")
  ok(tekstEkranu():find("F10", 1, true) ~= nil, "  ...i ze F10 zaczyna nowe przejscie")
  ok(tekstEkranu():find("zabitych 2", 1, true) ~= nil, "  ...z podsumowaniem (2 zabitych)")
  -- REGRESJA: w K2 odrodzil sie gobor, gracz wciska F10
  swiat["K1"].moby = { { desc = "mlody krepy gobor" } }
  swiat["K2"].moby = { { desc = "wlochaty zwinny gobor" } }
  ustawObecnych(swiat["K2"].moby)
  wyczysc()
  ok(E.start("") == true, "F10 po koncu przejscia")
  ok(L.stan.aktywny == true, "  lazik CHODZI (dawniej: 'wznawiam' i stop w tej samej sekundzie)")
  ok(tekstEkranu():find("wznawiam", 1, true) == nil, "  ...nie 'wznawiam'")
  ok(tekstEkranu():find("poprzednie przejscie bylo skonczone", 1, true) ~= nil, "  ...tylko nowe przejscie")
  tyknij(1.0)
  ok(wyslanoKiedys(E.KOMENDA_ATAKU), "  nowe przejscie bije to, co sie odrodzilo")
  L.zatrzymaj("koniec", true)

  -- 2. W kolko (odstep > 0): czekanie na odrodzenie PILNUJE lokacji
  E.ustaw("odstep", 5)
  swiat["K1"].moby = { { desc = "brudny garbaty gobor" } }
  swiat["K2"].moby = { { desc = "stary niski gobor" } }
  ok(startW("K1"), "[start: odstep 5]")
  przejscie()
  ok(L.stan.aktywny == true, "odstep 5: po wyczyszczeniu wszystkiego NIE staje")
  rowne(E.stan.faza, "odrodzenie", "  faza: czekam na odrodzenie")
  ok(tekstEkranu():find("czekam na odrodzenie", 1, true) ~= nil, "  mowi, ze czeka na odrodzenie")
  ok(tekstEkranu():find("najblizsza lokacja za 5 min", 1, true) ~= nil, "  ...i za ile najblizsza lokacja")
  -- zgloszenie: "nowe npce sie pojawiaja a on stoi" - mob staje w NASZEJ lokacji
  wyczysc()
  ustawObecnych({ { desc = "mlody krepy gobor" } })
  tyknij(1.0)
  ok(wyslanoKiedys(E.KOMENDA_ATAKU), "mob staje w naszej lokacji (GMCP) -> bije od razu, nie po minucie")
  linia("Atakujesz mlodego krepego gobora.")
  zabij("mlody krepy gobor")
  wyczysc()
  tyknij(6.0)
  rowne(E.stan.faza, "odrodzenie", "  po walce znowu czeka na odrodzenie")
  ok(tekstEkranu():find("czekam na odrodzenie", 1, true) ~= nil, "  ...i znowu o tym mowi (po walce)")
  ok(not wyslanoKiedys("w") and not wyslanoKiedys("e"), "  ...i nigdzie nie idzie - wszystko swiezo czyste")
  -- bez zdarzenia GMCP (zgubione): zapasowy puls co E.ODRODZENIE_S
  wyczysc()
  obiekty[#obiekty + 1] = { id = "7001", desc = "wlochaty zwinny gobor", avatar = 0, team = 0, player = 0,
                            mercenary = 0, enemy = 1, hp = 13, team_rank = 0, attack_num = 0, entity_type = "living" }
  _G.scripts.walka.objects["7001"] = obiekty[#obiekty]
  _G.scripts.walka.nums[#_G.scripts.walka.nums + 1] = 7001
  _G.gmcp.Objects.Nums = _G.scripts.walka.nums
  tyknij(E.ODRODZENIE_S + 0.5)
  ok(wyslanoKiedys(E.KOMENDA_ATAKU), "bez zdarzenia GMCP mob i tak zauwazony (puls co " .. E.ODRODZENIE_S .. " s)")
  linia("Atakujesz wlochatego zwinnego gobora.")
  zabij("wlochaty zwinny gobor")
  tyknij(6.0)
  rowne(E.stan.faza, "odrodzenie", "  ...i z powrotem czekanie")
  -- komunikat RAZ na czekanie, a nie co minute
  wyczysc()
  tyknij(61)
  tyknij(61)
  ok(tekstEkranu():find("czekam na odrodzenie", 1, true) == nil, "  czekajac, nie powtarza komunikatu co minute")
  rowne(E.stan.faza, "odrodzenie", "  ...a faza dalej 'odrodzenie' (runda co 60 s nic nie zmienila)")
  -- atak w trakcie czekania -> walka od razu (faza 'odrodzenie' jest w PONOWNIE)
  wyczysc()
  linia("Wlochaty zwinny gobor atakuje cie!")
  ustawObecnych({ { desc = "wlochaty zwinny gobor", atakuje = true } })
  tyknij(0.45)                      -- PONOWNIE: 0,3 s; puls z GMCP bylby dopiero po 0,6 s
  ok(wyslanoKiedys(E.KOMENDA_ATAKU), "atak w trakcie czekania -> walka od razu (linia 'atakuje cie!')")
  tyknij(0.6)
  linia("Atakujesz wlochatego zwinnego gobora.")
  zabij("wlochaty zwinny gobor")
  tyknij(6.0)
  -- zapowiedz zasadzki w trakcie czekania -> czekamy na nia, jak w Morii
  wyczysc()
  rowne(E.stan.faza, "odrodzenie", "[znowu czekanie]")
  linia("Z ciemnych korytarzy Khazad-Dum dobywa sie ciezki tupot stop.")
  rowne(E.stan.faza, "czekam", "zapowiedz zasadzki w trakcie czekania -> czekam na nia (faza 'czekam')")
  -- po odstepie lokacje wracaja do gry: nowa runda
  wyczysc()
  zegar = zegar + 6 * 60
  tyknij(E.ZASADZKA_S + 61)
  ok(wyslanoKiedys("w"), "po odstepie: nowa runda - idzie do K1")
  ok(tekstEkranu():find("runda", 1, true) ~= nil, "  ...i mowi o rundzie")
  L.zatrzymaj("koniec", true)
  E.ustaw("odstep", 0)
  odswiezUstawienia("auto")
end

-- ===========================================================================
-- Podsumowanie
-- ===========================================================================
print("")
if #failures > 0 then
  print("NIEZALICZONE (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY EXPOWISKA ZALICZONE")
