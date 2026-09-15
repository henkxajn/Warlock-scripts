-- Zaslepka rex_pcre dla testow poza Mudletem.
--
-- PO CO TO JEST
-- -------------
-- Do 11.09.2026 zaden test nie sprawdzal WZORCOW, tylko funkcje pod nimi.
-- Skutek widac bylo dopiero w logu z gry: gałąź rytualu pogrzebowego byla
-- napisana, otestowana i opisana w commicie - a w grze nie odpalila ani razu,
-- bo wzorzec triggera lapal wylacznie linie zaczynajace sie od "Cialo "
-- albo "Bierzesz ". Test wolal wl.lup.linia() wprost i przechodzil.
--
-- Lua 5.1 poza Mudletem nie ma rex_pcre, wiec wl.pasuje("regex", ...) zwraca
-- nil ("nie umiem ocenic"). Ta zaslepka dokleja globalne rex_pcre o kontrakcie,
-- ktorego uzywa modules/core.lua:
--
--     engine.new(wzorzec)  ->  obiekt
--     obiekt:find(tekst)   ->  pozycja poczatku albo nil
--
-- CZEGO TO NIE JEST
-- -----------------
-- To NIE jest implementacja PCRE. To tlumacz WASKIEGO PODZBIORU na wzorce
-- Lua - dokladnie tyle, ile uzywaja nasze wlasne wzorce.
--
-- Zasada nadrzedna: **cokolwiek spoza podzbioru ma wywalic blad**, a nie
-- zostac zgadniete. Zaslepka, ktora po cichu dopasowuje "mniej wiecej",
-- jest gorsza niz jej brak - dalaby dokladnie ten rodzaj falszywej pewnosci,
-- ktory ten plik ma zlikwidowac. Gdy dopiszesz wzorzec z nowa konstrukcja,
-- test padnie z komunikatem "nieobslugiwane" i trzeba tu swiadomie dolozyc
-- obsluge.
--
-- OBSLUGIWANY PODZBIOR
--   ^  $            kotwice (tylko na samym poczatku / koncu wzorca)
--   .               dowolny znak
--   \. \\ \/        znak dosłowny
--   \S \s \w \d     klasy skrocone
--   [abc] [A-Z]     klasa znakow (bez zagniezdzen i bez \ w srodku)
--   *  +            powtorzenie pojedynczego znaku albo klasy
--   ( ... )         grupa przechwytujaca (bez kwantyfikatora)
--   (?: a | b )     grupa nieprzechwytujaca z alternatywa (bez zagniezdzen,
--                   bez kwantyfikatora) - rozwijana na kilka wzorcow Lua
--
-- NIEOBSLUGIWANE (celowo): ?, {n,m}, |, poza (?:...), lookaround, \b,
-- wsteczne referencje, kwantyfikator po grupie, flagi.

local MAGICZNE = "^$()%.[]*+-?"

local function escLiteral(c)
  if MAGICZNE:find(c, 1, true) then return "%" .. c end
  return c
end

local SKROTY = { S = "%S", s = "%s", w = "%w", d = "%d",
                 W = "%W", D = "%D" }

-- Tlumaczy wzorzec PCRE bez alternatyw na jeden wzorzec Lua.
local function tlumaczProsty(wzorzec)
  local out, i, n = {}, 1, #wzorzec
  while i <= n do
    local c = wzorzec:sub(i, i)

    if c == "\\" then
      local d = wzorzec:sub(i + 1, i + 1)
      if d == "" then error("zaslepka_rex: wzorzec konczy sie ukosnikiem: " .. wzorzec) end
      if SKROTY[d] then out[#out + 1] = SKROTY[d]
      else out[#out + 1] = escLiteral(d) end
      i = i + 2

    elseif c == "[" then
      local koniec = wzorzec:find("]", i + 1, true)
      if not koniec then error("zaslepka_rex: niezamknieta klasa w: " .. wzorzec) end
      local wnetrze = wzorzec:sub(i + 1, koniec - 1)
      if wnetrze:find("\\", 1, true) or wnetrze:find("%%", 1) then
        error("zaslepka_rex: nieobslugiwana klasa [" .. wnetrze .. "] w: " .. wzorzec)
      end
      out[#out + 1] = "[" .. wnetrze .. "]"
      i = koniec + 1

    elseif c == "(" then
      if wzorzec:sub(i + 1, i + 2) == "?:" then
        error("zaslepka_rex: (?: ... ) obsluguje tylko rozwijanie alternatyw")
      end
      out[#out + 1] = "("
      i = i + 1

    elseif c == ")" then
      out[#out + 1] = ")"
      i = i + 1

    elseif c == "." then
      out[#out + 1] = "."
      i = i + 1

    elseif c == "*" or c == "+" then
      if #out == 0 then error("zaslepka_rex: kwantyfikator bez znaku w: " .. wzorzec) end
      local poprz = out[#out]
      if poprz == "(" or poprz == ")" then
        error("zaslepka_rex: kwantyfikator po grupie jest nieobslugiwany w: " .. wzorzec)
      end
      out[#out + 1] = c
      i = i + 1

    elseif c == "^" then
      if i ~= 1 then error("zaslepka_rex: '^' poza poczatkiem jest nieobslugiwane w: " .. wzorzec) end
      out[#out + 1] = "^"
      i = i + 1

    elseif c == "$" then
      if i ~= n then error("zaslepka_rex: '$' poza koncem jest nieobslugiwane w: " .. wzorzec) end
      out[#out + 1] = "$"
      i = i + 1

    elseif c == "?" or c == "{" or c == "|" then
      error("zaslepka_rex: nieobslugiwana konstrukcja '" .. c .. "' w: " .. wzorzec)

    else
      out[#out + 1] = escLiteral(c)
      i = i + 1
    end
  end
  return table.concat(out)
end

-- Rozwija (?:a|b|c) na osobne wzorce. Bez zagniezdzen - kazda grupa
-- nieprzechwytujaca musi byc plaska.
local function rozwin(wzorzec)
  local przed, wnetrze, po = wzorzec:match("^(.-)%(%?:(.-)%)(.*)$")
  if not przed then return { wzorzec } end
  if wnetrze:find("(", 1, true) then
    error("zaslepka_rex: zagniezdzona grupa w (?: ... ) jest nieobslugiwana: " .. wzorzec)
  end
  local out = {}
  local start = 1
  while true do
    local kreska = wnetrze:find("|", start, true)
    local wariant = kreska and wnetrze:sub(start, kreska - 1) or wnetrze:sub(start)
    for _, reszta in ipairs(rozwin(po)) do
      out[#out + 1] = przed .. wariant .. reszta
    end
    if not kreska then break end
    start = kreska + 1
  end
  return out
end

return function()
  local Obiekt = {}
  Obiekt.__index = Obiekt

  function Obiekt:find(tekst)
    tekst = tekst or ""
    for _, wz in ipairs(self.warianty) do
      local od = string.find(tekst, wz)
      if od then return od end
    end
    return nil
  end

  -- Przechwycenia (od 15.09.2026): jak :find, ale zwraca grupy z pierwszego
  -- pasujacego wariantu - tablica jak matches[2..] w Mudlecie. Bez grup we
  -- wzorcu zwraca pusta tablice (string.match dalby wtedy caly dopasowany
  -- tekst, a to nie jest grupa). Sluzy testom, ktore karmia kod triggera.
  function Obiekt:match(tekst)
    tekst = tekst or ""
    for _, wz in ipairs(self.warianty) do
      if string.find(tekst, wz) then
        local bezEsc = wz:gsub("%%.", "")
        if not bezEsc:find("(", 1, true) then return {} end
        return { string.match(tekst, wz) }
      end
    end
    return nil
  end

  _G.rex_pcre = {
    new = function(wzorzec)
      local warianty = {}
      for _, plaski in ipairs(rozwin(wzorzec)) do
        warianty[#warianty + 1] = tlumaczProsty(plaski)
      end
      return setmetatable({ zrodlo = wzorzec, warianty = warianty }, Obiekt)
    end,
  }
  return _G.rex_pcre
end
