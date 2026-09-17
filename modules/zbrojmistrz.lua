-- ---------------------------------------------------------------------------
-- modules/zbrojmistrz.lua - ZBROJMISTRZ: manekin, kronika ran, podpowiedzi
-- po "ocen" (wl.zbrojmistrz).
--
-- PO CO
--   Zbrojownia (wl.zbrojownia) pamieta, CO widziales i JAKIE to ma liczby.
--   Nie wie, co masz NA SOBIE, gdzie w Twoim pancerzu sa dziury i gdzie
--   zatrzymuja sie ciosy. Wiki Warlocka (wiedza/sprzet-wiki.md, u nas
--   wl.legendy) mowi, jak to czytac: osiem warstw zbroi od ciala, trzynascie
--   slotow, "warstwa wyzej wymaga wypelnienia warstw pod spodem", "patrz, na
--   ktorej warstwie zatrzymuja sie ciosy", "korpus zbiera 35-40% ciosow".
--   Ten modul sklada jedno z drugim.
--
-- CO ROBI (wszystko CZYTA; do gry nie wysyla nic)
--   1. MANEKIN - z linii "Masz na sobie A, B i C." i "Trzymasz X w lewej
--      rece oraz Y w prawej rece." (odpowiedz na "i"; w logach 11-16.09.2026
--      122 razy) trzyma, co nosisz i czym walczysz. Rysuje manekin
--      zbrojmistrza: slot po slocie, warstwa po warstwie, z ochrona z katalogu,
--      pustymi miejscami i tym, co z katalogu mogloby je zapelnic. Bramka
--      najemnika (wl.najemnik.teraz): po "Rozkazujesz Gorzomowi: inwentarz"
--      te same linie opisuja NAJEMNIKA - trafiaja na jego wlasny manekin.
--   2. KRONIKA RAN - z linii walki o ciosach W CIEBIE (" cie "): gdzie
--      trafiaja, na czym sie zatrzymuja ("...lecz jego bron przebijajac
--      plaszcz i tunike, zatrzymuje sie na koszuli." - 137x w logach),
--      co wyparowuje w plaszczu (40x), ile przechodzi (899x), ile unikasz
--      i parujesz. Liczniki trwale (Database_wlkronika.db) i na sesje.
--   3. PO "ocen" - jedna-cztery linie od zbrojmistrza: runy nazwy (co znaczy
--      "poreczna", "ostry", "lodowy"; potwierdzone opisem, albo nie),
--      poswiata -> zywiol, wpis z tabeli unikatow wiki, porownanie z tym,
--      co dzierzysz / nosisz w tym miejscu, ostrzezenia (dogorywa, nie pasuje,
--      ocena niepewna, bo to nie Twoj typ broni).
--
-- W grze:  manekin, manekin najemnik, kronika, kronika sesja,
--          kronika wyczysc, wl zbrojmistrz
-- Testy:   tools/tests/zbrojmistrz.lua
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.zbrojownia and wl.legendy and wl.widok and wl.txt and wl.baza and wl.skale and wl.lup,
       "zbrojmistrz wymaga wl.zbrojownia, wl.legendy, wl.widok, wl.txt, wl.baza, wl.skale i wl.lup")

local Z = {}
wl.zbrojmistrz = Z

local zb, L, W, txt, lup = wl.zbrojownia, wl.legendy, wl.widok, wl.txt, wl.lup

local PREFIKS = W.k("ozdoba") .. "(zbrojmistrz)<reset> "

local function teraz() return os.time() end

local function najemnikTeraz()
  local N = rawget(wl, "najemnik")
  return N and N.teraz and N.teraz() or false
end

-- ===========================================================================
-- Stan: co masz na sobie i w rekach - Ty i KAZDY najemnik osobno
-- ===========================================================================
-- Trwale (Database_wlzbrojmistrz.db), zeby po restarcie Mudleta manekin
-- nie byl pusty do pierwszego "i".
--
-- WIELU NAJEMNIKOW (17.09.2026, uzytkownik: "moge miec roznych najemnikow,
-- trzeba by to jakos rozgraniczyc"). Kazdy ma wlasny manekin pod swoim
-- imieniem (Z.stan.najemnicy[norm(imie)]); Z.stan.najemnik wskazuje na
-- BIEZACEGO. Biezacy przelacza sie sam, gdy gra wymieni imie:
--   "Wzywasz Brumba, placac ..."         wezwanie      (najpewniejsze)
--   "Brumb dolacza do twojej druzyny."   druzyna
--   "Za toba przybywa Brumb."            towarzysz     (przy kazdym przejsciu)
--   "Rozkazujesz Brumbowi: ..."          rozkaz
--   "ocen najemnika" -> "Oceniasz, ze Brumb wazy ..."  (mianownik z bloku)
-- Imiona przychodza z wl.najemnik (M.naImie) - tam jest ich rozbior; tutaj
-- tylko przelaczenie. "nawezwij <imie>" to komenda, ktora WPISUJESZ - trigger
-- jej nie widzi, a alias na tym slowie zablokowalby ja (CLAUDE.md: alias nie
-- moze zajmowac slowa z gry) - dlatego zaczep jest na odpowiedzi serwera.

local stanDb = wl.baza.otworz{
  nazwa = "wl_zbrojmistrz", tabela = "stan",
  pola = { klucz = "", wartosc = "", kiedy = wl.baza.CZAS },
  klucz = { "klucz" },
}

local function pustyStan(imie)
  return { imie = imie, noszone = {}, trzymane = {}, sloty = {}, kiedy = nil }
end

Z.stan = {
  ja        = pustyStan(nil),
  najemnicy = {},              -- norm(imie) -> stan
  najemnik  = pustyStan(nil),  -- biezacy (ten sam obiekt, co w najemnicy[...])
  biezacy   = nil,             -- norm(imie) biezacego albo nil
}
Z.licznik = { noszone = 0, trzymane = 0, najemnik = 0, ciosow = 0, ocen = 0, przelaczen = 0 }

local SEP = " | "

-- Klucz wiersza stanu: "ja/noszone", "najemnik:brumb/trzymane", "najemnik/biezacy".
local function kluczStanu(kto, pole)
  if kto == "ja" then return "ja/" .. pole end
  return "najemnik:" .. tostring(kto) .. "/" .. pole
end

local function stanKogo(kto)
  if kto == "ja" then return Z.stan.ja end
  if kto == "najemnik" or kto == nil then return Z.stan.najemnik end
  local k = txt.norm(kto)
  local st = Z.stan.najemnicy[k]
  if not st then
    st = pustyStan(kto)
    Z.stan.najemnicy[k] = st
  end
  return st
end
Z.stanKogo = stanKogo

local function slotyNaTekst(sloty)
  local czesci = {}
  for nazwa, lista in pairs(sloty or {}) do
    czesci[#czesci + 1] = nazwa .. "=" .. table.concat(lista, ",")
  end
  table.sort(czesci)
  return table.concat(czesci, SEP)
end

local function slotyZTekstu(tekst)
  local out = {}
  for _, kawalek in ipairs(txt.split(tekst, SEP)) do
    local nazwa, lista = kawalek:match("^(.-)=(.*)$")
    if nazwa and nazwa ~= "" then out[nazwa] = txt.split(lista, ",") end
  end
  return out
end

local function zapiszStan(kto, pole, lista)
  local wartosc
  if pole == "sloty" then
    wartosc = slotyNaTekst(lista)
  else
    local czesci = {}
    for _, x in ipairs(lista) do
      czesci[#czesci + 1] = type(x) == "table" and (x.nazwa .. "#" .. (x.reka or "")) or tostring(x)
    end
    wartosc = table.concat(czesci, SEP)
  end
  -- kiedy = wl.baza.teraz(): bez tego nadpisanie wiersza zostawia czas
  -- PIERWSZEGO zapisu (zapisz uzupelnia tylko podane pola)
  local klucz = kluczStanu(kto == "najemnik" and (Z.stan.biezacy or "najemnik") or kto, pole)
  stanDb:zapisz{ klucz = klucz, wartosc = wartosc, kiedy = wl.baza.teraz() }
end

local function listaZTekstu(tekst, pole)
  local lista = {}
  for _, kawalek in ipairs(txt.split(tekst, SEP)) do
    kawalek = txt.trim(kawalek)
    if kawalek ~= "" then
      if pole == "trzymane" then
        local nazwa, reka = kawalek:match("^(.-)#(.*)$")
        lista[#lista + 1] = { nazwa = nazwa or kawalek, reka = (reka ~= "" and reka) or nil }
      else
        lista[#lista + 1] = kawalek
      end
    end
  end
  return lista
end

-- Przelacza biezacego najemnika. Zwraca true, gdy to zmiana.
function Z.ustawNajemnika(imie, skad)
  imie = txt.trim(tostring(imie or ""))
  local k = txt.norm(imie)
  if k == "" or k == "najemnik" then return false end
  local st = stanKogo(imie)
  if st.imie == nil or st.imie == "" or st.imie == k then st.imie = imie end
  local zmiana = (Z.stan.biezacy ~= k)
  Z.stan.biezacy = k
  Z.stan.najemnik = st
  if zmiana then
    Z.licznik.przelaczen = Z.licznik.przelaczen + 1
    stanDb:zapisz{ klucz = "najemnik/biezacy", wartosc = imie, kiedy = wl.baza.teraz() }
  end
  return zmiana
end

local function wczytajStan()
  local biezacy = nil
  for _, w in ipairs(stanDb:wszystko()) do
    local klucz = tostring(w.klucz or "")
    if klucz == "najemnik/biezacy" then
      biezacy = tostring(w.wartosc or "")
    else
      local kto, pole = klucz:match("^(.-)/(%a+)$")
      local st = nil
      if kto == "ja" then st = Z.stan.ja
      elseif kto == "najemnik" then st = nil     -- zapis sprzed 17.09 (jeden najemnik, bez imienia) - pomijamy
      elseif kto and kto:sub(1, 9) == "najemnik:" then st = stanKogo(kto:sub(10)) end
      if st and (pole == "noszone" or pole == "trzymane" or pole == "sloty") then
        if pole == "sloty" then
          st.sloty = slotyZTekstu(tostring(w.wartosc or ""))
        else
          st[pole] = listaZTekstu(tostring(w.wartosc or ""), pole)
        end
        -- sqlite oddaje czas jako tablice db:Timestamp - czytamy przez wl.baza.czas
        -- (w grze 17.09.2026 naglowek manekina pokazywal ": 0e067b78")
        local t = wl.baza.czas(w.kiedy)
        if t and (not st.kiedy or t > st.kiedy) then st.kiedy = t end
      end
    end
  end
  if biezacy and biezacy ~= "" then Z.ustawNajemnika(biezacy, "baza") end
  -- imiona z wl.najemnik.znani dostaja puste manekiny, zeby "manekin najemnicy"
  -- pokazal, kogo znamy
  local N = rawget(wl, "najemnik")
  for k, z in pairs(N and N.znani or {}) do
    if not Z.stan.najemnicy[k] then Z.stan.najemnicy[k] = pustyStan(z.imie) end
  end
end
wczytajStan()

-- Zaczep na imiona z gry (wl.najemnik.naImie): kazde wystapienie ustawia
-- biezacego. Jedna cicha linia przy ZMIANIE, nie przy kazdym "Za toba
-- przybywa Brumb" (204x w jednej sesji).
do
  local N = rawget(wl, "najemnik")
  if N and N.naImie then
    N.naImie(function(imie, skad)
      if Z.ustawNajemnika(imie, skad) then
        cecho("\n" .. PREFIKS .. W.k("drugoplan") .. "manekin najemnika: " .. imie .. "  (" .. tostring(skad) .. ")<reset>\n")
      end
    end)
  end
end

local function najemnikImie()
  local st = Z.stan.najemnik
  if st and st.imie and st.imie ~= "" then return st.imie end
  local N = rawget(wl, "najemnik")
  local imie = N and N.imie
  if type(imie) == "string" and imie ~= "" then return imie end
  return "najemnik"
end

-- ===========================================================================
-- Rozbior linii z "i"
-- ===========================================================================

-- "Masz na sobie A, B, C i D." -> { A, B, C, D } (biernik, tak jak w grze)
function Z.noszoneZLinii(tekst)
  local tresc = txt.clean(tekst or ""):gsub("^[>%s]+", ""):match("^Masz na sobie%s+(.-)%.?$")
  if not tresc then return nil end
  local out = {}
  for _, n in ipairs(lup.rozdziel(tresc)) do
    n = txt.trim(n)
    if n ~= "" then out[#out + 1] = n end
  end
  return out
end

-- "Trzymasz X w lewej rece oraz Y w prawej rece." / "Trzymasz oburacz X."
-- -> { {nazwa, reka}, ... }
function Z.trzymaneZLinii(tekst)
  local tresc = txt.clean(tekst or ""):gsub("^[>%s]+", ""):match("^Trzymasz%s+(.-)%.?$")
  if not tresc then return nil end
  local out = {}
  for _, czesc in ipairs(txt.split(tresc, " oraz ")) do
    czesc = txt.trim(czesc)
    local nazwa, reka = czesc:match("^(.+)%s+w%s+(%a+)%s+rece$")
    if not nazwa then
      nazwa = czesc:match("^oburacz%s+(.+)$")
      if nazwa then reka = "oburacz" end
    end
    if nazwa then out[#out + 1] = { nazwa = nazwa, reka = reka } end
  end
  return out
end

function Z.zanotujNoszone(lista, kto)
  kto = kto or "ja"
  local st = stanKogo(kto)
  st.noszone = lista
  st.kiedy = os.time()
  zapiszStan(kto, "noszone", lista)
  Z.licznik.noszone = Z.licznik.noszone + 1
  if kto ~= "ja" then Z.licznik.najemnik = Z.licznik.najemnik + 1 end
end

-- "ocen najemnika" (blok wl.ocen.mob z r.najemnik): pancerz z MIEJSCEM od gry
-- ("Jego lewe ramie, tulow, ... oslania plomienista czarna pawez") i bron
-- w reku. Log 17.09.2026: uzytkownik zrobil "ocen najemnika" 3x, "narozkaz
-- inwentarz" ani razu - manekin najemnika byl pusty. Sloty z gry trzymamy
-- obok nazw (Z.stan.najemnik.sloty), zeby rzecz spoza katalogu tez stanela
-- na manekinie (bez warstwy i ochrony, ale na wlasciwym miejscu).
function Z.zOcenyNajemnika(r)
  if not r or not r.najemnik then return false end
  local noszone, sloty = {}, {}
  for _, c in ipairs(r.pancerz or {}) do
    if c.nazwa and c.nazwa ~= "" then
      noszone[#noszone + 1] = c.nazwa
      local lista = {}
      for kawalek in tostring(c.miejsce or ""):gsub("%s+i%s+", ", "):gmatch("[^,]+") do
        local id = L.slotZCzesci(txt.trim(kawalek))
        if id then lista[#lista + 1] = id end
      end
      if #lista > 0 then sloty[txt.norm(c.nazwa)] = lista end
    end
  end
  local trzymane = {}
  for _, b in ipairs(r.bronie or {}) do
    if b.nazwa and b.nazwa ~= "" then trzymane[#trzymane + 1] = { nazwa = b.nazwa, reka = b.reka } end
  end
  -- "Oceniasz, ze Brumb wazy ..." - mianownik imienia: ten najemnik staje sie
  -- biezacym, a jego manekin dostaje ocene
  if r.nazwa and r.nazwa ~= "" and not r.nazwa:find(" ", 1, true) then Z.ustawNajemnika(r.nazwa, "ocen") end
  local st = Z.stan.najemnik
  st.sloty = sloty
  zapiszStan("najemnik", "sloty", sloty)
  Z.zanotujNoszone(noszone, "najemnik")
  Z.zanotujTrzymane(trzymane, "najemnik")
  return true
end

function Z.zanotujTrzymane(lista, kto)
  kto = kto or "ja"
  local st = stanKogo(kto)
  st.trzymane = lista
  st.kiedy = os.time()
  zapiszStan(kto, "trzymane", lista)
  Z.licznik.trzymane = Z.licznik.trzymane + 1
end

-- ===========================================================================
-- Katalog: szukanie noszonej rzeczy
-- ===========================================================================
-- Nazwa z "i" jest w BIERNIKU ("dluga lekka tunike"); katalog ma mianownik
-- (nazwa) i biernik (z "Starannie oceniasz <biernik>"). Najpierw rowno,
-- potem slowo po slowie z poswiata, na koncu bez poswiaty - bo "koszula"
-- i "koszula otoczona nikla szara poswiata" to w katalogu dwa rozne wpisy.

local function katalog()
  return zb.przedmioty:wszystko()
end

function Z.wKatalogu(nazwa, wiersze)
  wiersze = wiersze or katalog()
  local n = txt.norm(nazwa or "")
  if n == "" then return nil end
  for _, w in ipairs(wiersze) do
    if txt.norm(w.nazwa) == n or txt.norm(w.biernik) == n then return w, "rowno" end
  end
  for _, w in ipairs(wiersze) do
    if L.taSamaNazwa(nazwa, w.nazwa, true) or L.taSamaNazwa(nazwa, w.biernik, true) then return w, "odmiana" end
  end
  local bezPoswiaty = n:gsub("%s+otoczon%a*%s+.*$", "")
  for _, w in ipairs(wiersze) do
    if L.taSamaNazwa(bezPoswiaty, w.nazwa) then return w, "bez poswiaty" end
  end
  return nil
end

-- ===========================================================================
-- Manekin - model
-- ===========================================================================
-- Z.manekin(kto) -> {
--   sloty = { [id] = { { nr, warstwa, nazwa, ochrona, wiersz }, ... } }  posortowane od ciala
--   nieocenione = { nazwa, ... }          noszone, ale nie ma ich w katalogu
--   bronie = { { nazwa, reka, wiersz } }
--   waga = gramy (tylko z ocenionych)
--   uwagi = { { rodzaj, nazwa, tekst } }  do naprawy / dogorywa / nie pasuje
--   dziury = { { slot, brakuje = {warstwy...}, puste = bool } }
-- }

local function warstwaWiersza(w)
  local nr, nazwa = L.warstwa(w.typZbroi)
  return nr, nazwa
end

function Z.manekin(kto)
  kto = kto or "ja"
  local S = stanKogo(kto)
  local wiersze = katalog()
  local m = { kto = kto, sloty = {}, nieocenione = {}, bronie = {}, waga = 0, uwagi = {}, dziury = {},
              noszone = #S.noszone, kiedy = S.kiedy }
  for _, s in ipairs(L.SLOTY) do m.sloty[s.id] = {} end

  local function uwaga(rodzaj, nazwa, tekst)
    m.uwagi[#m.uwagi + 1] = { rodzaj = rodzaj, nazwa = nazwa, tekst = tekst }
  end

  local function sprawdzUwagi(nazwa, w)
    if (tonumber(w.stanWartosc) or 0) > 0 and tonumber(w.stanWartosc) <= 4 then
      uwaga("naprawa", nazwa, "do naprawy (stan " .. w.stanWartosc .. "/10)")
    end
    if (tonumber(w.okresWartosc) or 0) > 0 and tonumber(w.okresWartosc) <= 2 then
      uwaga("dogorywa", nazwa, "dogorywa (" .. tostring(w.okresZakres) .. "); w skrzyni stoi")
    end
    local dop, slowo = L.dopasowanie(w.dopasowanie)
    if dop and dop ~= 0 then
      uwaga("dopasowanie", nazwa, slowo .. "; kowal: dopasuj")
    end
  end

  for _, nazwa in ipairs(S.noszone) do
    local w = Z.wKatalogu(nazwa, wiersze)
    local slotyZGry = S.sloty and S.sloty[txt.norm(nazwa)]
    if not w and slotyZGry then
      -- z "ocen najemnika": miejsce zna gra, warstwy i ochrony nie znamy
      for _, id in ipairs(slotyZGry) do
        if m.sloty[id] then
          table.insert(m.sloty[id], { nr = 0, warstwa = "?", nazwa = nazwa, ochrona = 0, wiersz = nil })
        end
      end
      m.nieocenione[#m.nieocenione + 1] = nazwa
    elseif not w then
      m.nieocenione[#m.nieocenione + 1] = nazwa
    else
      m.waga = m.waga + (tonumber(w.waga) or 0)
      local nr, warstwa = warstwaWiersza(w)
      local sloty = L.sloty(w.zakladaNa)
      if nr and #sloty > 0 then
        for _, id in ipairs(sloty) do
          if m.sloty[id] then
            table.insert(m.sloty[id], { nr = nr, warstwa = warstwa, nazwa = w.nazwa,
                                        ochrona = tonumber(w.ochronaWartosc) or 0, wiersz = w })
          end
        end
      else
        -- oceniona, ale gra nie powiedziala, gdzie sie zaklada (bizuteria,
        -- "inne") - nie ma jej gdzie postawic
        m.nieocenione[#m.nieocenione + 1] = nazwa .. " (bez slotu w ocenie)"
      end
      sprawdzUwagi(w.nazwa, w)
    end
  end
  for _, lista in pairs(m.sloty) do
    table.sort(lista, function(a, b) return a.nr < b.nr end)
  end

  for _, b in ipairs(S.trzymane) do
    local w = Z.wKatalogu(b.nazwa, wiersze)
    m.bronie[#m.bronie + 1] = { nazwa = b.nazwa, reka = b.reka, wiersz = w }
    if w then
      m.waga = m.waga + (tonumber(w.waga) or 0)
      sprawdzUwagi(w.nazwa, w)
    end
  end

  -- DZIURY. Wiki: na fizyczne obrazenia licza sie przeszywka, lekka
  -- i ciezka (bielizne i ubranie mozna pominac); tunika, plaszcz i tarcza
  -- sa "obok". Slot atakowany bez zadnej z tych trzech = dziura; slot bez
  -- niczego = pusty.
  local FIZYCZNE = { [3] = "przeszywka", [4] = "lekka zbroja", [5] = "ciezka zbroja" }
  for _, s in ipairs(L.SLOTY) do
    if s.atakowany then
      local lista = m.sloty[s.id]
      local maFizyczna, najwyzsza, nieznana = false, 0, false
      for _, x in ipairs(lista) do
        if FIZYCZNE[x.nr] then maFizyczna = true end
        if x.nr > najwyzsza and x.nr <= 5 then najwyzsza = x.nr end
        if x.nr == 0 then nieznana = true end
      end
      if nieznana then
        -- cos tam jest, ale nie wiemy, jaka to warstwa - nie zgadujemy
      elseif #lista == 0 then
        m.dziury[#m.dziury + 1] = { slot = s.id, puste = true, brakuje = { "przeszywka", "lekka zbroja" } }
      elseif not maFizyczna then
        m.dziury[#m.dziury + 1] = { slot = s.id, puste = false, brakuje = { "przeszywka", "lekka zbroja" } }
      else
        -- warstwa wyzej bez warstw pod spodem (wiki: "uzupelniamy wszystkie
        -- warstwy pod spodem, by uzyskac maksymalne profity")
        local brak = {}
        for nr = 3, najwyzsza - 1 do
          local jest = false
          for _, x in ipairs(lista) do if x.nr == nr then jest = true end end
          if not jest then brak[#brak + 1] = FIZYCZNE[nr] end
        end
        if #brak > 0 then
          m.dziury[#m.dziury + 1] = { slot = s.id, puste = false, brakuje = brak, podSpodem = true }
        end
      end
    end
  end
  return m
end

-- Najlepsza rzecz z katalogu na dany slot i warstwe (po ochronie), z tym,
-- gdzie ja widziano. Pomija to, co juz masz na sobie.
function Z.propozycja(slot, warstwa, noszone)
  local najlepsza = nil
  local noszoneKlucze = {}
  for _, x in ipairs(noszone or {}) do noszoneKlucze[txt.norm(x)] = true end
  for _, w in ipairs(katalog()) do
    if w.rodzaj == "zbroja" then
      local _, nazwaWarstwy = L.warstwa(w.typZbroi)
      if nazwaWarstwy == warstwa then
        local kryje = false
        for _, id in ipairs(L.sloty(w.zakladaNa)) do if id == slot then kryje = true end end
        if kryje and not noszoneKlucze[txt.norm(w.nazwa)] and not noszoneKlucze[txt.norm(w.biernik)] then
          local o = tonumber(w.ochronaWartosc) or 0
          if not najlepsza or o > najlepsza.ochrona then
            najlepsza = { wiersz = w, ochrona = o }
          end
        end
      end
    end
  end
  if not najlepsza then return nil end
  local gdzie = zb.gdzieZnaleziono(najlepsza.wiersz.klucz, najlepsza.wiersz.nazwa)
  local skad = nil
  for _, g in ipairs(gdzie) do
    if g.zrodlo and g.zrodlo ~= "" then skad = g.zrodlo .. ((g.lokacja or "") ~= "" and (", " .. g.lokacja) or ""); break end
  end
  if not skad then
    for _, g in ipairs(gdzie) do
      if (g.lokacja or "") ~= "" then skad = g.lokacja; break end
    end
  end
  najlepsza.skad = skad
  return najlepsza
end

-- ===========================================================================
-- Manekin - rysunek
-- ===========================================================================
-- Manekin zbrojmistrza: helm na stojaku, ramiona-poprzeczka, tulow, nogi
-- i podstawa. 13 wierszy: 11 slotow ciala + 2 wiersze podstawy. Figura ma
-- 15 znakow, potem nazwa slotu (12) i warstwy (reszta wnetrza).

local FIGURA = {
  "   .-\"\"\"-.    ",
  "   |     |     ",
  "   '-.^.-'     ",
  " .--'|_|'--.   ",
  "/    | |    \\  ",
  "(_   | |   _)  ",
  "     |_|       ",
  "    /| |\\      ",
  "   / | | \\     ",
  "  |  | |  |    ",
  "  |__|_|__|    ",
  " ____| |____   ",
  "|___________|  ",
}
local SZER_FIGURY = 15
local SZER_SLOTU = 13

local function skrotWarstwy(nazwa) return L.WARSTWA_SKROT[nazwa] or nazwa end
local DOPELNIACZ = { przeszywka = "przeszywki", ["lekka zbroja"] = "lekkiej", ["ciezka zbroja"] = "ciezkiej" }

-- Warstwy jednego slotu jako tekst z kolorami + dlugosc widoczna.
local function warstwyTekst(lista, szer)
  if #lista == 0 then
    return W.k("zle") .. "- pusto -<reset>", 9
  end
  local czesci, dl = {}, 0
  for i, x in ipairs(lista) do
    local sk = skrotWarstwy(x.warstwa)
    if x.nr == 0 then
      -- rzecz z "ocen najemnika" spoza katalogu: ostatnie slowo nazwy
      local slowa = L.slowa(x.nazwa)
      sk = slowa[#slowa] or "?"
    end
    local liczba = x.ochrona > 0 and tostring(x.ochrona) or "?"
    local kolor = x.ochrona > 0 and W.kolorOceny(x.ochrona, 14) or "grey"
    local kawalek = W.k("etykieta") .. sk .. "<reset> <" .. kolor .. ">" .. liczba .. "<reset>"
    local d = #sk + 1 + #liczba
    if dl + d + (i > 1 and 3 or 0) > szer then break end
    if i > 1 then czesci[#czesci + 1] = W.k("atrament") .. " | <reset>"; dl = dl + 3 end
    czesci[#czesci + 1] = kawalek
    dl = dl + d
  end
  return table.concat(czesci), dl
end

local function rysujWiersz(figura, slot, tresc, dl, kolorSlotu)
  local f = W.pole(figura, SZER_FIGURY)
  local s = W.pole(slot or "", SZER_SLOTU)
  W.linia(W.k("rolka") .. f .. "<reset>" .. "<" .. (kolorSlotu or W.K.etykieta) .. ">" .. s .. "<reset>" .. (tresc or ""),
          SZER_FIGURY + SZER_SLOTU + (dl or 0))
end

-- Wiersz "etykieta: wartosc" z wartoscia przycieta do 59 znakow - tyle
-- miesci sie obok 16-znakowej etykiety we wnetrzu zwoju (75). Dluzsza
-- wartosc wypycha prawa krawedz o jeden znak na kazdy nadmiarowy.
local function wiersz(etykieta, tekst, kolor)
  W.wiersz(etykieta, W.skroc(tostring(tekst or ""), 59), kolor)
end

local function bezPoswiaty(nazwa)
  return (txt.trim(tostring(nazwa or "")):gsub("%s+otoczon%a*%s+.*$", ""))
end

function Z.pokazManekin(kto)
  kto = kto or "ja"
  local m = Z.manekin(kto)
  local S = stanKogo(kto)
  local tytul = "MANEKIN"
  if kto ~= "ja" then tytul = "MANEKIN: " .. ((S.imie and S.imie ~= "") and S.imie or najemnikImie()) end
  local podpis
  if m.noszone == 0 and #S.trzymane == 0 then
    podpis = (kto == "ja") and "pusty - wpisz w grze: i" or "pusty - narozkaz inwentarz / ocen najemnika"
  else
    podpis = m.noszone .. (m.noszone == 1 and " rzecz" or " rzeczy") .. (S.kiedy and ("  " .. wl.baza.czasTekst(S.kiedy, "%d.%m %H:%M")) or "")
  end
  W.naglowek(tytul, podpis)
  W.pusta()

  local szerWarstw = W.WNETRZE - SZER_FIGURY - SZER_SLOTU
  -- Slot atakowany w walce (wiki: tylko te widac w opisach ciosow) - zwykla
  -- etykieta; pozostale (szyja, barki, biodra) przygaszone.
  for i, s in ipairs(L.SLOTY) do
    local lista = m.sloty[s.id]
    local tresc, dl = warstwyTekst(lista, szerWarstw)
    local kolor = nil
    if #lista == 0 and s.atakowany then kolor = W.K.zle
    elseif not s.atakowany then kolor = W.K.drugoplan end
    rysujWiersz(FIGURA[i], s.nazwa, tresc, dl, kolor)
  end
  -- podstawa: waga i liczba warstw
  local ileWarstw = { lekka = 0, ciezka = 0 }
  for _, lista in pairs(m.sloty) do
    for _, x in ipairs(lista) do
      if x.nr == 4 then ileWarstw.lekka = ileWarstw.lekka + 1 end
      if x.nr == 5 then ileWarstw.ciezka = ileWarstw.ciezka + 1 end
    end
  end
  local wagaT = m.waga > 0 and string.format("%.1f kg na sobie (z ocenionych)", m.waga / 1000) or ""
  rysujWiersz(FIGURA[12], "", W.k("drugoplan") .. wagaT .. "<reset>", W.dlugosc(wagaT))
  local karyT = string.format("lekka na %d, ciezka na %d z 11 slotow", ileWarstw.lekka, ileWarstw.ciezka)
  rysujWiersz(FIGURA[13], "", W.k("drugoplan") .. karyT .. "<reset>", W.dlugosc(karyT))
  wiersz("kary wg wiki", "lekka pelna do 33%, ciezka +66%; plytowa: -20% ataku", W.K.drugoplan)

  -- bron
  W.przegroda()
  if #m.bronie == 0 then
    wiersz("w rekach", "nic (nie widzialem jeszcze 'Trzymasz ...')", "grey")
  end
  for _, b in ipairs(m.bronie) do
    local w = b.wiersz
    local opis = W.skroc(bezPoswiaty(b.nazwa), 46)
    if w and (tonumber(w.suma) or 0) > 0 then opis = opis .. "  suma " .. w.suma end
    wiersz(b.reka == "oburacz" and "oburacz" or (b.reka and ("w " .. b.reka) or "w reku"), opis)
    if w then
      local typ = L.typBroni(w.typBroni, w.nazwa)
      if typ then wiersz("", L.typSkrot(typ), W.K.drugoplan) end
    end
  end

  -- nieocenione
  if #m.nieocenione > 0 then
    W.przegroda()
    wiersz("nie oceniane", table.concat(m.nieocenione, ", "), W.K.uwaga)
    wiersz("", "wpisz 'ocen [nazwa]' - wtedy stana na manekinie", W.K.drugoplan)
  end

  -- dziury i propozycje
  if #m.dziury > 0 then
    W.przegroda()
    W.linia(W.k("akcent") .. "DZIURY W PANCERZU" .. "<reset>", 17)
    for _, d in ipairs(m.dziury) do
      local co
      if d.puste then co = "nic"
      elseif d.podSpodem then
        local dop = {}
        for _, b in ipairs(d.brakuje) do dop[#dop + 1] = DOPELNIACZ[b] or b end
        co = "warstwa wyzej bez " .. table.concat(dop, " i ") .. " pod spodem"
      else co = "tylko tunika/plaszcz - brak przeszywki, lekkiej i ciezkiej" end
      wiersz(d.slot, co, W.K.zle)
      for _, warstwa in ipairs(d.brakuje) do
        -- nie proponujemy tego, co ktos z was juz nosi (Twoj kaptur nie jest
        -- "znaleziskiem" dla najemnika)
        local noszonePrzezOboje = {}
        for _, x in ipairs(Z.stan.ja.noszone) do noszonePrzezOboje[#noszonePrzezOboje + 1] = x end
        for _, x in ipairs(Z.stan.najemnik.noszone) do noszonePrzezOboje[#noszonePrzezOboje + 1] = x end
        local p = Z.propozycja(d.slot, warstwa, noszonePrzezOboje)
        if p then
          local nazwa = W.skroc(bezPoswiaty(p.wiersz.nazwa), 36)
          local reszta = W.skroc(skrotWarstwy(warstwa) .. " " .. p.ochrona .. "/14"
                                 .. (p.skad and ("  " .. p.skad) or ""), W.WNETRZE - 6 - W.dlugosc(nazwa))
          W.linia("    " .. W.k("wartosc") .. nazwa .. "<reset>  " .. W.k("drugoplan") .. reszta .. "<reset>",
                  4 + W.dlugosc(nazwa) + 2 + W.dlugosc(reszta))
        end
      end
    end
    wiersz("", "wiki: najpierw tulow (35-40% ciosow), od najlzejszej", W.K.drugoplan)
  end

  -- uwagi
  if #m.uwagi > 0 then
    W.przegroda()
    W.linia(W.k("akcent") .. "UWAGI" .. "<reset>", 5)
    for _, u in ipairs(m.uwagi) do
      local nazwa = W.skroc(bezPoswiaty(u.nazwa), 24)
      wiersz(u.rodzaj, nazwa .. ": " .. u.tekst, W.K.uwaga)
    end
  end

  W.przegroda()
  local legenda = "warstwy: biel > ubr > przesz > lekka > ciezka > tunika > plaszcz > tarcza"
  W.linia(W.k("drugoplan") .. legenda .. "<reset>", W.dlugosc(legenda))
  W.stopka()
end

-- ===========================================================================
-- Kronika ran
-- ===========================================================================
-- Zdania o ciosach w Ciebie, wszystkie z logow 11-16.09.2026 (patrz naglowek):
--   A  "<Mob> uderza cie <bronia> w <czesc>, lecz jego bron przebijajac <A>,
--       <B> i <C>, zatrzymuje sie na <D>."                       zatrzymany
--   B  "..., lecz jego bron zatrzymuje sie na twoim <D>."          zatrzymany
--   C  "..., lecz caly impet uderzenia wyparowany zostaje przez <X>."  wyparowany
--   E  "<Mob> trafia cie <czym> w <czesc> nie wyrzadzajac ci zadnej krzywdy."  niegrozny
--   F  "<Mob> <przyslowek> <czasownik> cie <bronia> trafiajac w <czesc>[, ...]."  trafiony
--      "Uderzenie trafia cie w glowe lekko raniac." / "rani cie w korpus
--       zostawiajac niewielka rane" / "raniac cie w <czesc>"
--   U  "... probuje cie trafic, lecz udaje ci sie odskoczyc w bok unikajac ciosu."  unik
--   P  "<Mob> wyprowadza ciecie <bronia>, lecz szczesliwie parujesz je <bronia>."
--      parowanie - BEZ " cie " w zdaniu (710x w logach: szczesliwie 298,
--      z trudem 127, niemrawo 117, z mozolem 74, z wysilkiem 73, pewnie 11,
--      zgrabnie 10 - przyslowek to JAKOSC parowania, liczona osobno)
--   D  "<Mob> przebija sie przez twoja obrone!"                      przebicie (osobna linia,
--       zapowiedz trafienia - liczona osobno, nie jako cios)
-- W jednej linii bywa kilka zdan (takze o Twoich ciosach) - tniemy po
-- kropkach i patrzymy na kazde z " cie " osobno.

local ciosyDb = wl.baza.otworz{
  nazwa = "wl_kronika", tabela = "ciosy",
  pola = { czesc = "", wynik = "", przedmiot = "", ile = 0, kiedy = wl.baza.CZAS },
  klucz = { "czesc", "wynik", "przedmiot" },
  indeks = { "czesc" },
}
Z.ciosy = ciosyDb
Z.sesja = {}           -- { [czesc .. "/" .. wynik .. "/" .. przedmiot] = ile }
Z.sesjaOgolem = { ciosow = 0, unikow = 0, parowan = 0, przebic = 0 }

local function bezTwoim(przedmiot)
  return (txt.trim(przedmiot or ""):gsub("^twoi%a+%s+", ""):gsub("^twoj%a*%s+", ""))
end

-- Jedno zdanie -> rekord albo nil.
local PRZYSLOWKI_PAROWANIA = { "szczesliwie", "z trudem", "niemrawo", "z mozolem", "z wysilkiem", "pewnie", "zgrabnie" }

function Z.rozbierzCios(zdanie)
  zdanie = txt.clean(zdanie or "")
  if zdanie == "" then return nil end
  if zdanie:find("przebija sie przez twoja obrone", 1, true) then
    return { wynik = "przebicie" }
  end
  -- parowanie: "..., lecz <jak> parujesz je ..." - zdanie bez " cie "
  local jak = zdanie:match(",%s+lecz%s+(.-)%s+parujesz%s")
  if jak or zdanie:find("parujesz", 1, true) or zdanie:find("odbijasz", 1, true) then
    local znany = nil
    for _, pw in ipairs(PRZYSLOWKI_PAROWANIA) do
      if jak == pw then znany = pw end
    end
    return { wynik = "parowanie", przedmiot = znany or (jak and jak ~= "" and jak) or "" }
  end
  if zdanie:find("unikajac ciosu", 1, true) or zdanie:find("udaje ci sie odskoczyc", 1, true)
     or zdanie:find("udaje ci sie uniknac", 1, true) then
    return { wynik = "unik" }
  end
  if not zdanie:find(" cie ", 1, true) then return nil end

  local czesc = zdanie:match("%s+w%s+([%a ]-),%s+lecz%s") or zdanie:match("trafiajac cie w%s+([%a ]+)")
                or zdanie:match("trafiajac w%s+([%a ]+)") or zdanie:match("rani%a*%s+cie%s+w%s+([%a ]+)")
                or zdanie:match("trafia cie w%s+([%a ]+)") or zdanie:match("%s+w%s+([%a ]-)%s+nie wyrzadzajac")
  if czesc then
    -- ogon "korpus nie wyrzadzajac..." / "korpus lekko raniac" - bierzemy
    -- tylko poczatek, ktory jest czescia ciala
    czesc = txt.trim(czesc)
    local dwa = czesc:match("^(%a+%s+%a+)")
    local jeden = czesc:match("^(%a+)")
    if dwa and L.slotZCzesci(dwa) then czesc = dwa
    elseif jeden and L.slotZCzesci(jeden) then czesc = jeden
    else czesc = nil end
  end
  local slot = czesc and L.slotZCzesci(czesc) or nil
  if not slot then return nil end

  local r = { czesc = czesc, slot = slot }
  local na = zdanie:match("zatrzymuje sie na%s+(.-)%.?$")
  if na then
    r.wynik = "zatrzymany"
    r.przedmiot = bezTwoim(na)
    local przebite = zdanie:match("przebijajac%s+(.-),%s+zatrzymuje sie")
    if przebite then r.przebite = lup.rozdziel(przebite) end
    return r
  end
  local przez = zdanie:match("wyparowany zostaje przez%s+(.-)%.?$")
  if przez then
    r.wynik = "wyparowany"
    r.przedmiot = bezTwoim(przez)
    return r
  end
  if zdanie:find("nie wyrzadzajac ci zadnej krzywdy", 1, true) then
    r.wynik = "niegrozny"
    return r
  end
  r.wynik = "trafiony"
  return r
end

-- Cala linia -> lista rekordow (kazde zdanie osobno).
function Z.rozbierzLinie(linia)
  local out = {}
  local tekst = txt.clean(linia or ""):gsub("^[>%s]+", "")
  for zdanie in (tekst .. " "):gmatch("(.-[%.!])%s") do
    local r = Z.rozbierzCios(zdanie)
    if r then out[#out + 1] = r end
  end
  return out
end

local function kluczSesji(r)
  return (r.slot or "-") .. "/" .. r.wynik .. "/" .. txt.norm(r.przedmiot or "")
end

-- BUFOR ZAPISU. Kazdy cios to linia z gry; zapis wprost do sqlite to jeden
-- commit (fsync) na cios - w walce kilka na sekunde, a jeden "ocen" z dwoma
-- commitami potrafil zajac 311 ms (log 16.09.2026). Liczniki rosna w pamieci,
-- do bazy ida co ZRZUT_S sekund (tempTimer) i przy kazdym "kronika". Przy
-- "reload" to, co nie zdazylo, przepada - najwyzej pol minuty walki.
Z.ZRZUT_S = 30
Z.brudne = {}          -- klucz -> { czesc, wynik, przedmiot, ile }
local idZrzutu = nil

function Z.zrzuc()
  local ile = 0
  for k, b in pairs(Z.brudne) do
    local kryteria = { czesc = b.czesc, wynik = b.wynik, przedmiot = b.przedmiot }
    local byl = ciosyDb:jeden(kryteria)
    if byl then
      byl.ile = (tonumber(byl.ile) or 0) + b.ile
      byl.kiedy = wl.baza.teraz()
      ciosyDb.silnik:aktualizuj(byl)
    else
      ciosyDb:dodaj{ czesc = b.czesc, wynik = b.wynik, przedmiot = b.przedmiot, ile = b.ile }
    end
    Z.brudne[k] = nil
    ile = ile + 1
  end
  return ile
end

local function zapomnijTimer(id)
  local lista = wl.ids and wl.ids.timers
  if not lista then return end
  for i = #lista, 1, -1 do
    if lista[i] == id then table.remove(lista, i); break end
  end
end

local function zaplanujZrzut()
  if idZrzutu then return end
  local t = rawget(_G, "tempTimer")
  if type(t) ~= "function" then return end
  idZrzutu = wl.remember("timers", t(Z.ZRZUT_S, function()
    zapomnijTimer(idZrzutu)
    idZrzutu = nil
    local ok, err = pcall(Z.zrzuc)
    if not ok then wl.warn("kronika: zrzut do bazy: " .. tostring(err)) end
    if next(Z.brudne) then zaplanujZrzut() end
  end))
end

function Z.zapiszCios(r)
  if not r or not r.wynik then return end
  if r.wynik == "przebicie" then Z.sesjaOgolem.przebic = Z.sesjaOgolem.przebic + 1
  elseif r.wynik == "unik" then Z.sesjaOgolem.unikow = Z.sesjaOgolem.unikow + 1
  elseif r.wynik == "parowanie" then Z.sesjaOgolem.parowan = Z.sesjaOgolem.parowan + 1
  else Z.sesjaOgolem.ciosow = Z.sesjaOgolem.ciosow + 1 end
  Z.licznik.ciosow = Z.licznik.ciosow + 1

  local przedmiot = txt.norm(r.przedmiot or ""):gsub("%s+otoczon%a*%s+.*$", "")
  local k = (r.slot or "-") .. "/" .. r.wynik .. "/" .. przedmiot
  Z.sesja[k] = (Z.sesja[k] or 0) + 1

  local b = Z.brudne[k]
  if b then
    b.ile = b.ile + 1
  else
    Z.brudne[k] = { czesc = r.slot or "-", wynik = r.wynik, przedmiot = przedmiot, ile = 1 }
  end
  zaplanujZrzut()
end

-- Zestawienie: per slot { ciosow, trafiony, zatrzymany, wyparowany, niegrozny,
-- zatrzymujace = { {przedmiot, ile} } } + ogolem { unikow, parowan, przebic }.
function Z.zestawienie(zakres)
  local wiersze = {}
  if zakres == "sesja" then
    for k, ile in pairs(Z.sesja) do
      local slot, wynik, przedmiot = k:match("^(.-)/(.-)/(.*)$")
      wiersze[#wiersze + 1] = { czesc = slot, wynik = wynik, przedmiot = przedmiot, ile = ile }
    end
  else
    Z.zrzuc()
    wiersze = ciosyDb:wszystko()
  end
  local out = { sloty = {}, ogolem = { unikow = 0, parowan = 0, przebic = 0, ciosow = 0 }, parowania = {} }
  for _, w in ipairs(wiersze) do
    local ile = tonumber(w.ile) or 0
    if w.wynik == "unik" then out.ogolem.unikow = out.ogolem.unikow + ile
    elseif w.wynik == "parowanie" then
      out.ogolem.parowan = out.ogolem.parowan + ile
      local jak = (w.przedmiot or "") ~= "" and w.przedmiot or "?"
      out.parowania[jak] = (out.parowania[jak] or 0) + ile
    elseif w.wynik == "przebicie" then out.ogolem.przebic = out.ogolem.przebic + ile
    elseif w.czesc and w.czesc ~= "-" then
      local s = out.sloty[w.czesc]
      if not s then
        s = { ciosow = 0, trafiony = 0, zatrzymany = 0, wyparowany = 0, niegrozny = 0, zatrzymujace = {} }
        out.sloty[w.czesc] = s
      end
      s.ciosow = s.ciosow + ile
      out.ogolem.ciosow = out.ogolem.ciosow + ile
      s[w.wynik] = (s[w.wynik] or 0) + ile
      if (w.wynik == "zatrzymany" or w.wynik == "wyparowany") and (w.przedmiot or "") ~= "" then
        s.zatrzymujace[#s.zatrzymujace + 1] = { przedmiot = w.przedmiot, ile = ile, wynik = w.wynik }
      end
    end
  end
  for _, s in pairs(out.sloty) do
    table.sort(s.zatrzymujace, function(a, b) return a.ile > b.ile end)
  end
  return out
end

-- Warstwa przedmiotu z kroniki (nazwa w miejscowniku) wg katalogu.
local function warstwaPrzedmiotu(nazwa, wiersze)
  local w = Z.wKatalogu(nazwa, wiersze)
  if not w then return nil end
  local _, warstwa = L.warstwa(w.typZbroi)
  return warstwa, w
end

-- Rada wg wiki: ktory slot przepuszcza najwiecej i na czym sie zatrzymuje.
function Z.rada(zest)
  -- najwiekszy udzial przechodzacych; przy remisie (kilka slotow po 100%)
  -- ten z WIEKSZA liczba ciosow - w logu 17.09.2026 tulow 117/117 przegrywal
  -- z ramionami 37/37 przez kolejnosc pairs()
  local najgorszy, udzial, ciosow = nil, 0, 0
  for slot, s in pairs(zest.sloty) do
    if s.ciosow >= 10 then
      local u = s.trafiony / s.ciosow
      if u > udzial + 0.005 or (math.abs(u - udzial) <= 0.005 and s.ciosow > ciosow) then
        najgorszy, udzial, ciosow = slot, u, s.ciosow
      end
    end
  end
  if not najgorszy or udzial < 0.5 then return nil end
  local s = zest.sloty[najgorszy]
  local wiersze = katalog()
  local ostatnia = s.zatrzymujace[1]
  local tekst = string.format("%s: %d%% ciosow przechodzi (%d z %d)", najgorszy, math.floor(udzial * 100 + 0.5), s.trafiony, s.ciosow)
  if ostatnia then
    local warstwa = warstwaPrzedmiotu(ostatnia.przedmiot, wiersze)
    tekst = tekst .. "; zatrzymuje najczesciej " .. ostatnia.przedmiot
            .. (warstwa and (" [" .. skrotWarstwy(warstwa) .. "]") or "")
    if warstwa == "ubranie" or warstwa == "bielizna" or warstwa == "przeszywka" then
      tekst = tekst .. " - wiki: doloz warstwe wyzej"
    elseif warstwa == "ciezka zbroja" then
      tekst = tekst .. " - wiki: ciosy staja na ciezkiej; mozna zdjac najciezsza i uzupelnic lzejsze"
    end
  else
    tekst = tekst .. " - wiki: doloz warstwe (najpierw przeszywka/lekka)"
  end
  return tekst
end

function Z.pokazKronike(zakres)
  local zest = Z.zestawienie(zakres)
  local og = zest.ogolem
  local podpis = string.format("%s%d ciosow, %d unikow, %d parowan", zakres == "sesja" and "ta sesja: " or "",
                               og.ciosow, og.unikow, og.parowan)
  W.naglowek("KRONIKA RAN", podpis)
  W.pusta()
  if og.ciosow == 0 and og.unikow == 0 and og.parowan == 0 then
    W.linia(W.k("drugoplan") .. "Jeszcze nic nie zapisalem - kronika pisze sie sama podczas walki.<reset>", 66)
    W.stopka()
    return
  end
  -- kolumny: slot 13 | ciosy 7 | przeszlo 12 | stanelo 8 | najczesciej
  local function kolumny(a, b, c, d, e, kolor)
    local t = W.pole(a, 13) .. W.pole(b, 7) .. W.pole(c, 12) .. W.pole(d, 8) .. W.skroc(e, W.WNETRZE - 40)
    W.linia("<" .. (kolor or W.K.wartosc) .. ">" .. t .. "<reset>", W.dlugosc(t))
  end
  kolumny("czesc", "ciosy", "przeszlo", "stanelo", "zatrzymuje najczesciej", W.K.etykieta)
  local wiersze = katalog()
  for _, s in ipairs(L.SLOTY) do
    local st = zest.sloty[s.id]
    if st then
      local przeszlo = st.trafiony
      local stanelo = (st.zatrzymany or 0) + (st.wyparowany or 0) + (st.niegrozny or 0)
      local proc = st.ciosow > 0 and math.floor(przeszlo / st.ciosow * 100 + 0.5) or 0
      local naj = {}
      for i = 1, math.min(2, #st.zatrzymujace) do
        local z = st.zatrzymujace[i]
        local warstwa = warstwaPrzedmiotu(z.przedmiot, wiersze)
        local slowa = L.slowa(z.przedmiot)
        local krotko = slowa[#slowa] or z.przedmiot
        if #slowa >= 2 then krotko = slowa[#slowa - 1] .. " " .. krotko end
        naj[#naj + 1] = krotko .. (warstwa and (" [" .. skrotWarstwy(warstwa) .. "]") or "") .. " " .. z.ile
      end
      local kolor = (proc >= 70 and st.ciosow >= 10) and W.K.zle or nil
      kolumny(s.nazwa, tostring(st.ciosow), string.format("%d (%d%%)", przeszlo, proc), tostring(stanelo),
              table.concat(naj, ", "), kolor)
    end
  end
  W.przegroda()
  wiersz("obrona przebita", tostring(og.przebic) .. "  ('przebija sie przez twoja obrone!')", W.K.drugoplan)
  if og.parowan > 0 then
    -- jakosc parowan: kolejnosc od najlepszej (przyslowki gry)
    local czesci = {}
    for _, pw in ipairs({ "zgrabnie", "pewnie", "szczesliwie", "z trudem", "z wysilkiem", "z mozolem", "niemrawo" }) do
      local n = zest.parowania[pw]
      if n and n > 0 then czesci[#czesci + 1] = pw .. " " .. n end
    end
    local inne = 0
    for jak, n in pairs(zest.parowania) do
      local znany = false
      for _, pw in ipairs({ "zgrabnie", "pewnie", "szczesliwie", "z trudem", "z wysilkiem", "z mozolem", "niemrawo" }) do
        if jak == pw then znany = true end
      end
      if not znany then inne = inne + n end
    end
    if inne > 0 then czesci[#czesci + 1] = "inne " .. inne end
    wiersz("parowania", og.parowan .. ": " .. table.concat(czesci, ", "), W.K.drugoplan)
  end
  local rada = Z.rada(zest)
  if rada then
    W.przegroda()
    W.linia(W.k("akcent") .. "RADA<reset>", 4)
    W.akapit(rada, 2, W.K.wartosc)
  end
  W.przegroda()
  local legenda = "przeszlo = doszedl do ciala; stanelo = warstwa, wyparowanie albo niegrozny"
  W.linia(W.k("drugoplan") .. legenda .. "<reset>", W.dlugosc(legenda))
  W.stopka()
end

-- ===========================================================================
-- Po "ocen": glos zbrojmistrza
-- ===========================================================================
-- Wolane z zbrojownia_ui po zapisie przedmiotu (r = rekord wl.ocen,
-- wiersz = wpis z katalogu po zapisie). Zwraca liste linii (bez prefiksu),
-- ktore ta funkcja tez wypisuje - lista jest do testow.

local function porownajBron(w, moja)
  local pola = { { "wywazenie", "wyw" }, { "skutecznosc", "sku" }, { "parowanie", "par" },
                 { "szybkosc", "szyb" }, { "krytyczne", "kryt" } }
  local czesci, lepsze, gorsze = {}, 0, 0
  for _, p in ipairs(pola) do
    local a, b = tonumber(w[p[1]]) or 0, tonumber(moja[p[1]]) or 0
    if a > 0 and b > 0 then
      -- BEZ "<" i ">": cecho traktuje "<cokolwiek>" jako znacznik koloru
      -- i zjadloby "7<9<reset>" razem z reszta linii. Stad "7 vs 9" + kolor.
      local kolor = W.K.drugoplan
      if a > b then kolor, lepsze = W.K.dobrze, lepsze + 1
      elseif a < b then kolor, gorsze = W.K.zle, gorsze + 1 end
      czesci[#czesci + 1] = p[2] .. " <" .. kolor .. ">" .. a .. " vs " .. b .. "<reset>"
    end
  end
  if #czesci == 0 then return nil end
  return table.concat(czesci, "  "), lepsze, gorsze
end

function Z.poOcenie(r, wiersz, nowy)
  Z.licznik.ocen = Z.licznik.ocen + 1
  local linie = {}
  if not r or not wiersz then return linie end
  local function dodaj(l) linie[#linie + 1] = l end

  -- 1. runy nazwy + poswiata
  local runy = L.runy(wiersz.nazwa, wiersz.opis, wiersz.rodzaj)
  local kawalki = {}
  for _, x in ipairs(runy) do
    local opis = x.cecha ~= "" and x.cecha or "wiki nie podaje efektu"
    local kolor = (x.znak == "+") and W.K.dobrze or ((x.znak == "-") and W.K.zle or W.K.wartosc)
    local znacznik = x.ukryta and " (UKRYTA, tylko w opisie)" or (x.potwierdzone and "" or " (nie potwierdzona opisem)")
    kawalki[#kawalki + 1] = "<" .. kolor .. ">" .. x.slowo .. "<reset> = " .. opis .. W.k("drugoplan") .. znacznik .. "<reset>"
  end
  if #kawalki > 0 then dodaj("runy: " .. table.concat(kawalki, W.k("atrament") .. "  |  <reset>")) end
  if L.ileMagicznych(runy) >= 2 then dodaj(W.k("drugoplan") .. L.UWAGA_DWIE_MAGIE .. "<reset>") end
  local p = L.poswiata(wiersz.poswiata)
  if p then
    dodaj("poswiata: " .. wiersz.poswiata .. " = " .. W.k("wartosc") .. (p.zywiol or "?") .. "<reset>"
          .. (p.mocWartosc and (W.k("drugoplan") .. "  moc " .. p.mocWartosc .. "/" .. L.MOC_MAX .. "<reset>") or ""))
  end

  -- 2. legenda z wiki
  local u = L.unikat(wiersz.nazwa)
  if u then
    dodaj(W.k("tytul") .. "* LEGENDA<reset> (wiki): " .. W.skroc(L.unikatKrotko(u), 80))
  end

  -- 3. typ broni + porownanie z tym, co dzierzysz
  if wiersz.rodzaj == "bron" then
    local typ = L.typBroni(wiersz.typBroni, wiersz.nazwa)
    if typ then
      local t = "typ: " .. typ.dane.nazwa .. (typ.pewne and "" or " (domysl z nazwy)")
      if not L.MOJE_TYPY[typ.id] then
        t = t .. W.k("uwaga") .. "  ocena niepewna - nie Twoj typ broni (wiki: 2/3 oceny to bieglosc)<reset>"
      end
      dodaj(t)
    end
    for _, b in ipairs(Z.stan.ja.trzymane) do
      local moja = Z.wKatalogu(b.nazwa)
      if moja and moja.klucz ~= wiersz.klucz and (tonumber(moja.suma) or 0) > 0 then
        local t, lepsze, gorsze = porownajBron(wiersz, moja)
        if t then
          local werdykt = lepsze > gorsze and W.k("dobrze") .. "lepsza" or (gorsze > lepsze and W.k("zle") .. "gorsza" or W.k("drugoplan") .. "podobna")
          dodaj("vs " .. W.skroc(bezPoswiaty(moja.nazwa), 30) .. " (" .. (b.reka or "?") .. "): " .. t .. "  " .. werdykt .. "<reset>")
        end
      end
    end
  end

  -- 4. zbroja: porownanie z tym, co nosisz na tej samej warstwie i slocie
  if wiersz.rodzaj == "zbroja" and (tonumber(wiersz.ochronaWartosc) or 0) > 0 then
    local nr, warstwa = L.warstwa(wiersz.typZbroi)
    local sloty = L.sloty(wiersz.zakladaNa)
    if nr and #sloty > 0 then
      local m = Z.manekin("ja")
      local porownane = {}
      for _, id in ipairs(sloty) do
        for _, x in ipairs(m.sloty[id] or {}) do
          if x.nr == nr and x.wiersz.klucz ~= wiersz.klucz and not porownane[x.nazwa] then
            porownane[x.nazwa] = true
            local a, b = tonumber(wiersz.ochronaWartosc) or 0, x.ochrona
            local kolor = a > b and W.K.dobrze or (a < b and W.K.zle or W.K.drugoplan)
            dodaj("vs " .. W.skroc(bezPoswiaty(x.nazwa), 40) .. " (" .. skrotWarstwy(warstwa) .. ", " .. id .. "): ochrona <"
                  .. kolor .. ">" .. a .. " vs " .. b .. "<reset>"
                  .. (a > b and (" " .. W.k("dobrze") .. "lepsza<reset>") or (a < b and (" " .. W.k("zle") .. "gorsza<reset>") or "")))
          end
        end
      end
      if next(porownane) == nil then
        local puste = {}
        for _, id in ipairs(sloty) do
          if #(m.sloty[id] or {}) == 0 then puste[#puste + 1] = id end
        end
        if #puste > 0 and m.noszone > 0 then
          dodaj(W.k("dobrze") .. "zapelnilaby pusty slot: " .. table.concat(puste, ", ") .. "<reset>")
        end
      end
    end
  end

  -- 5. ostrzezenia
  local ostrz = {}
  if (tonumber(wiersz.okresWartosc) or 0) > 0 and tonumber(wiersz.okresWartosc) <= 2 then
    ostrz[#ostrz + 1] = "dogorywa (" .. tostring(wiersz.okresZakres) .. ")"
  end
  local dop, slowoDop = L.dopasowanie(wiersz.dopasowanie)
  if dop and dop ~= 0 then ostrz[#ostrz + 1] = slowoDop .. " jak na ciebie (u kowala: dopasuj)" end
  if (tonumber(wiersz.stanWartosc) or 0) > 0 and tonumber(wiersz.stanWartosc) <= 4 then
    ostrz[#ostrz + 1] = "do naprawy (stan " .. wiersz.stanWartosc .. "/10)"
  end
  if (tonumber(wiersz.ocen) or 0) >= 2 then
    local mn, mx = tonumber(wiersz.sumaMin) or 0, tonumber(wiersz.sumaMax) or 0
    if mn > 0 and mn ~= mx then ostrz[#ostrz + 1] = "rozrzut ocen: suma " .. mn .. "-" .. mx .. " (wiki: ocena ma element losowy)" end
    mn, mx = tonumber(wiersz.ochronaMin) or 0, tonumber(wiersz.ochronaMax) or 0
    if mn > 0 and mn ~= mx then ostrz[#ostrz + 1] = "rozrzut ocen: ochrona " .. mn .. "-" .. mx end
  end
  if #ostrz > 0 then dodaj(W.k("uwaga") .. "uwaga: " .. table.concat(ostrz, "; ") .. "<reset>") end

  for _, l in ipairs(linie) do
    cecho("\n" .. PREFIKS .. l)
  end
  if #linie > 0 then cecho("\n") end
  return linie
end

-- ===========================================================================
-- Triggery (wszystkie obserwatory - czytaja, nic nie wysylaja)
-- ===========================================================================

local function trigger(spec)
  spec.active = true
  spec.obserwator = true
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end

trigger{
  path = "/nowe/zbrojmistrz/noszone", name = "zbrojmistrz-noszone",
  patterns = { { "regex", "^[> ]*Masz na sobie (.+)\\.$" } },
  sample = "Masz na sobie zdobiony lodowy plaszcz otoczony delikatna szara poswiata, dluga lekka tunike, skorzany zdobiony pancerz otoczony nikla szara poswiata, starozytny wytrzymaly kaptur kolczy, grafitowa skorzana pare rekawiczek otoczona nikla szara poswiata i skorzana prosta koszule otoczona nikla szara poswiata.",
  code = function()
    local lista = Z.noszoneZLinii(rawget(_G, "line") or "")
    if not lista then return end
    Z.zanotujNoszone(lista, najemnikTeraz() and "najemnik" or "ja")
  end,
}

trigger{
  path = "/nowe/zbrojmistrz/trzymane", name = "zbrojmistrz-trzymane",
  patterns = { { "regex", "^[> ]*Trzymasz (.+)\\.$" } },
  sample = "Trzymasz oburacz dlugi widmowy miecz dwureczny otoczony delikatna czarna poswiata.",
  code = function()
    local lista = Z.trzymaneZLinii(rawget(_G, "line") or "")
    if not lista or #lista == 0 then return end
    Z.zanotujTrzymane(lista, najemnikTeraz() and "najemnik" or "ja")
  end,
}

-- Kronika: linie z " cie " (ciosy, uniki, parowania) oraz zapowiedz
-- przebicia obrony. Wzorzec jest szeroki (w logach 1,2% linii), a rozbior
-- w kodzie decyduje, czy to cios - " cie " pada tez w "Gorzom wspiera cie
-- w walce", ktore rozbior po prostu pomija.
trigger{
  path = "/nowe/zbrojmistrz/kronika", name = "zbrojmistrz-kronika",
  patterns = {
    { "regex", "^[> ]*.+ cie .+" },
    { "regex", "^[> ]*.+ przebija sie przez twoja obrone!$" },
    -- parowanie nie ma " cie ": "<Mob> wyprowadza ciecie ..., lecz szczesliwie parujesz je ..."
    { "regex", "^[> ]*.+, lecz .+ parujesz .+" },
  },
  sample = "Wytatuowany wychudzony hobgoblin tnie cie zakrzywionym stalowym mieczem w korpus, lecz jego bron przebijajac masywny starozytny plaszcz otoczony nikla szara poswiata, dluga lekka tunike i skorzany zdobiony pancerz otoczony nikla szara poswiata, zatrzymuje sie na blekitnym lodowym aketonie otoczonym delikatna szara poswiata.",
  code = function()
    if najemnikTeraz() then return end
    for _, r in ipairs(Z.rozbierzLinie(rawget(_G, "line") or "")) do
      local ok, err = pcall(Z.zapiszCios, r)
      if not ok then wl.warn("kronika: " .. tostring(err)) end
    end
  end,
}

-- ===========================================================================
-- Komendy
-- ===========================================================================

wl.komenda{
  komenda = "manekin", regex = "^manekin$", sample = "manekin",
  grupa = "zbrojmistrz", opis = "co masz na sobie, warstwa po warstwie; dziury i co je zapelni",
  code = function() Z.pokazManekin("ja") end,
}

-- Lista najemnikow, ktorych manekiny znamy.
function Z.pokazNajemnikow()
  W.naglowek("NAJEMNICY", (Z.stan.biezacy and ("biezacy: " .. najemnikImie())) or "zaden nie jest biezacy")
  W.pusta()
  local imiona = {}
  for k, st in pairs(Z.stan.najemnicy) do imiona[#imiona + 1] = { k = k, st = st } end
  table.sort(imiona, function(a, b) return a.k < b.k end)
  if #imiona == 0 then
    wiersz("", "nie znam jeszcze zadnego - wezwij kogos albo wpisz: nalista", W.K.drugoplan)
  end
  for _, x in ipairs(imiona) do
    local st = x.st
    local opis = #st.noszone .. " rzeczy, " .. #st.trzymane .. " w rekach"
    if st.kiedy then opis = opis .. "  " .. wl.baza.czasTekst(st.kiedy, "%d.%m %H:%M") end
    if x.k == Z.stan.biezacy then opis = opis .. "   <- biezacy" end
    wiersz(st.imie or x.k, opis, x.k == Z.stan.biezacy and W.K.tytul or nil)
  end
  W.przegroda()
  wiersz("", "manekin [imie] - manekin danego najemnika; manekin najemnik - biezacego", W.K.drugoplan)
  W.stopka()
end

wl.komenda{
  komenda = "manekin najemnik", regex = "^manekin najemnik$", sample = "manekin najemnik",
  grupa = "zbrojmistrz", opis = "to samo dla BIEZACEGO najemnika (po 'narozkaz inwentarz' albo 'ocen najemnika')",
  code = function() Z.pokazManekin("najemnik") end,
}

wl.komenda{
  komenda = "manekin [imie]", regex = "^manekin (.+)$", sample = "manekin Brumb", ukryta = true,
  grupa = "zbrojmistrz", opis = "manekin najemnika o tym imieniu; 'manekin najemnicy' - lista",
  podkomendy = {
    { "manekin najemnicy", "lista najemnikow, ktorych manekiny znam, i ktory jest biezacy" },
    { "manekin [imie]",    "manekin konkretnego najemnika (np. manekin Brumb)" },
  },
  code = function()
    local arg = txt.trim(matches[2] or "")
    local n = txt.norm(arg)
    if n == "najemnik" then return Z.pokazManekin("najemnik") end
    if n == "najemnicy" then return Z.pokazNajemnikow() end
    if Z.stan.najemnicy[n] then return Z.pokazManekin(arg) end
    wl.info("nie znam najemnika '" .. arg .. "' - lista: manekin najemnicy")
  end,
}

wl.komenda{
  komenda = "kronika", regex = "^kronika$", sample = "kronika",
  grupa = "zbrojmistrz", opis = "kronika ran: gdzie trafiaja ciosy i na ktorej warstwie staja",
  podkomendy = {
    { "kronika sesja",       "tylko od ostatniego reload" },
    { "kronika wyczysc",     "pyta, ile zapisow by przepadlo" },
    { "kronika wyczysc tak", "kasuje trwala kronike (sesja zostaje)" },
  },
  code = function() Z.pokazKronike("ogolem") end,
}

wl.komenda{
  komenda = "kronika [co]", regex = "^kronika (.+)$", sample = "kronika sesja", ukryta = true,
  grupa = "zbrojmistrz", opis = "warianty komendy kronika (sesja / wyczysc)",
  code = function()
    local arg = txt.norm(matches[2] or "")
    if arg == "sesja" then return Z.pokazKronike("sesja") end
    if arg == "wyczysc" then
      wl.info("to skasuje " .. ciosyDb:ile() .. " zapisow kroniki ran.")
      cecho("\n    potwierdz: " .. W.k("komenda") .. "kronika wyczysc tak<reset>\n")
      return
    end
    if arg == "wyczysc tak" then
      Z.brudne = {}
      local ile = ciosyDb:usun({})
      wl.info("kronika ran wyczyszczona: " .. ile .. " zapisow")
      return
    end
    wl.info("kronika: nie znam '" .. tostring(matches[2]) .. "' - jest: kronika, kronika sesja, kronika wyczysc")
  end,
}

wl.komenda{
  komenda = "wl zbrojmistrz", regex = "^wl zbrojmistrz$", sample = "wl zbrojmistrz",
  grupa = "zbrojmistrz", opis = "stan zbrojmistrza: co pamieta, liczniki, ostatnie 'i'",
  code = function()
    W.naglowek("ZBROJMISTRZ", "stan")
    W.pusta()
    wiersz("na sobie", #Z.stan.ja.noszone .. " rzeczy" .. (Z.stan.ja.kiedy and ("  (z " .. wl.baza.czasTekst(Z.stan.ja.kiedy) .. ")") or "  - wpisz: i"))
    local bronie = {}
    for _, b in ipairs(Z.stan.ja.trzymane) do bronie[#bronie + 1] = b.nazwa .. " (" .. (b.reka or "?") .. ")" end
    wiersz("w rekach", #bronie > 0 and table.concat(bronie, "; ") or "-")
    wiersz("najemnik", (Z.stan.biezacy and (najemnikImie() .. ": ") or "(zaden biezacy) ") .. #Z.stan.najemnik.noszone .. " rzeczy"
           .. (Z.stan.najemnik.kiedy and ("  (z " .. wl.baza.czasTekst(Z.stan.najemnik.kiedy) .. ")") or "  - narozkaz inwentarz / ocen najemnika")
           .. "; przelaczen: " .. Z.licznik.przelaczen)
    W.przegroda()
    wiersz("linie 'i'", string.format("na sobie %d, w rekach %d, najemnika %d", Z.licznik.noszone, Z.licznik.trzymane, Z.licznik.najemnik))
    local wBuforze = 0
    for _ in pairs(Z.brudne) do wBuforze = wBuforze + 1 end
    wiersz("kronika", string.format("sesja: %d ciosow, %d unikow, %d parowan, %d przebic; trwale: %d, w buforze: %d",
             Z.sesjaOgolem.ciosow, Z.sesjaOgolem.unikow, Z.sesjaOgolem.parowan, Z.sesjaOgolem.przebic, ciosyDb:ile(), wBuforze))
    wiersz("po ocen", Z.licznik.ocen .. " x glos zbrojmistrza")
    wiersz("baza", wl.baza.silnik())
    W.przegroda()
    local kom = "komendy: manekin, manekin najemnik, manekin najemnicy, manekin [imie], kronika"
    W.linia(W.k("drugoplan") .. kom .. "<reset>", W.dlugosc(kom))
    W.stopka()
  end,
}

end
