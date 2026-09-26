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
local handlery = {}
function registerAnonymousEventHandler(ev, fn) handlery[ev] = fn return newId() end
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
                     "lazik.lua", "expowisko.lua" }) do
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
  ustawObecnych(s.moby)
end

local function ruch()
  local k = ostatnie()
  if not k or not L.ODWROTNE[k] then return nil end
  local cel = swiat[tu].sasiedzi[k]
  if cel then wejdz(cel); return "poszedl " .. k end
  linia("Nie widzisz zadnego wyjscia prowadzacego na " .. L.PELNE[k] .. ".")
  return "odmowa " .. k
end

local function witalne(hp, zm)
  _G.gmcp = _G.gmcp or {}
  _G.gmcp.Char = { Vitals = { self = 1, Hp = hp, Mana = 5, Fatigue = zm or 9 } }
  handlery["gmcp.Char.Vitals"]("gmcp.Char.Vitals")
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
ok(#klawisze == 2, "dwa klawisze: F9 lazika i F10 expowiska  (" .. #klawisze .. ")")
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
E.ustaw("lecz", 7)
wyczysc()
E.start("")
tyknij(3.0)
linia("Atakujesz brudnego garbatego gobora.")
wyczysc()
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { hpNajemnika = 10 })
E.puls()
ok(not wyslanoKiedys("/mlekn"), "zdrowy najemnik (10/13) - nie lecze")
ustawObecnych({ { desc = "brudny garbaty gobor" } }, { hpNajemnika = 6 })
E.puls()
ok(wyslanoKiedys("/mlekn"), "ranny najemnik (6/13) - poszlo /mlekn")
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
linia("Wpadasz w panike!")
ok(L.stan.aktywny == false, "'Wpadasz w panike!' -> STOP")
ok(tekstEkranu():find("PANIKA"), "ramka o panice")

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
-- Podsumowanie
-- ===========================================================================
print("")
if #failures > 0 then
  print("NIEZALICZONE (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY EXPOWISKA ZALICZONE")
