-- Zaslepka warstwy db: Mudleta - odwzorowanie KONTRAKTU, nie implementacji.
--
-- Powstala dlatego, ze wl.baza przeszla wszystkie testy na silniku
-- pamieciowym, a w grze wywrocila sie na sqlite. Testy sprawdzaly wlasna
-- warstwe zamiast tego, jak naprawde zachowuje sie db: Mudleta.
--
-- Odwzorowane sa te zachowania, ktore da sie o nie rozbic - wszystkie
-- przepisane z mudlet-lua/lua/DB.lua wersji 4.19.1:
--
--   * db:fetch robi  if query then ... WHERE .. db:AND(unpack(query)),
--     a PUSTA TABLICA W LUA JEST PRAWDZIWA. Pusta lista warunkow daje wiec
--     "WHERE ()" - blad skladni.
--   * db:AND() bez argumentow zwraca "()" (a nie pusty napis).
--   * db:fetch_sql na bledzie skladni zwraca NIL, po cichu - nie rzuca
--     wyjatkiem. Zepsute zapytanie wyglada wiec jak "zero wynikow".
--   * db:update wymaga pola _row_id (assert).
--   * db:delete wymaga argumentu query; true = kasuj wszystko;
--     tablica musi miec _row_id.
--   * wiersze zwracane przez fetch to KOPIE - zmiana pola w wyniku nie
--     rusza bazy, dopoki nie wywolasz db:update.
--
-- Zwraca funkcje, ktora instaluje globalne db i oddaje uchwyt do magazynu.

return function()
  local magazyn = {}

  local function klucz(sheet)
    return sheet._db_name .. "/" .. sheet._sht_name
  end

  local function tabela(sheet)
    return magazyn[klucz(sheet)]
  end

  -- Arkusz: sheet[kolumna] daje obiekt pola z polem .name (tak jak __SheetMT).
  local ArkuszMT = {
    __index = function(t, k)
      return { name = k }
    end,
  }

  local db = {}
  _G.db = db

  function db:Timestamp(domyslna)
    return { __timestamp = domyslna or "CURRENT_TIMESTAMP" }
  end

  function db:create(nazwa, schemat)
    local obiekt = { _db_name = nazwa }
    for arkusz, pola in pairs(schemat) do
      local kolumny = {}
      for k, v in pairs(pola) do
        if k:sub(1, 1) ~= "_" then kolumny[k] = v end      -- klucze z _ to opcje
      end
      local id = nazwa .. "/" .. arkusz
      if magazyn[id] then
        magazyn[id].kolumny = kolumny                       -- db:create jest idempotentne
      else
        magazyn[id] = { nast = 1, wiersze = {}, kolumny = kolumny }
      end
      obiekt[arkusz] = setmetatable({ _db_name = nazwa, _sht_name = arkusz }, ArkuszMT)
    end
    return obiekt
  end

  -- 1:1 z DB.lua
  function db:AND(...)
    local parts = {}
    for _, wyrazenie in ipairs({ ... }) do
      parts[#parts + 1] = "(" .. wyrazenie .. ")"
    end
    return "(" .. table.concat(parts, " AND ") .. ")"
  end

  function db:eq(pole, wartosc)
    local v
    if type(wartosc) == "number" then
      v = tostring(wartosc)
    else
      v = "'" .. tostring(wartosc):gsub("'", "''") .. "'"
    end
    return '"' .. pole.name .. '" == ' .. v
  end

  -- Mini-"silnik SQL": rozumie tylko to, co sam generuje powyzej.
  -- Zwraca nil, gdy WHERE nie zawiera ani jednego warunku - tak jak prawdziwy
  -- sqlite odrzuca "WHERE ()", a db:fetch_sql zamienia to na nil.
  local function wykonaj(sheet, where)
    local t = tabela(sheet)
    local wiersze = t.wiersze

    if where then
      local warunki = {}
      for kol, wart in where:gmatch('"([^"]+)"%s*==%s*([^%)]+)') do
        wart = wart:gsub("%s+$", "")
        if wart:sub(1, 1) == "'" then
          wart = wart:sub(2, -2):gsub("''", "'")
        else
          wart = tonumber(wart)
        end
        warunki[#warunki + 1] = { kol = kol, wart = wart }
      end
      if #warunki == 0 then
        return nil                      -- blad skladni: "WHERE ()" i podobne
      end
      local wynik = {}
      for _, w in ipairs(wiersze) do
        local pasuje = true
        for _, c in ipairs(warunki) do
          if tostring(w[c.kol]) ~= tostring(c.wart) then pasuje = false break end
        end
        if pasuje then wynik[#wynik + 1] = w end
      end
      wiersze = wynik
    end

    local kopie = {}
    for _, w in ipairs(wiersze) do
      local k = {}
      for kk, vv in pairs(w) do k[kk] = vv end
      kopie[#kopie + 1] = k
    end
    return kopie
  end

  -- 1:1 z DB.lua, lacznie z 'if query then' (pusta tablica jest prawdziwa!)
  function db:fetch(sheet, query)
    local where = nil
    if query then
      if type(query) == "table" then
        where = db:AND(unpack(query))
      else
        where = query
      end
    end
    return wykonaj(sheet, where)
  end

  function db:add(sheet, rekord)
    local t = tabela(sheet)
    local w = { _row_id = t.nast }
    for kol, domyslna in pairs(t.kolumny) do
      local v = rekord[kol]
      if v == nil then
        if type(domyslna) == "table" and domyslna.__timestamp then
          v = os.date("%Y-%m-%d %H:%M:%S")
        else
          v = domyslna
        end
      end
      w[kol] = v
    end
    t.nast = t.nast + 1
    t.wiersze[#t.wiersze + 1] = w
    return true
  end

  function db:update(sheet, tbl)
    assert(tbl._row_id, "Can only update a table with a _row_id")
    local t = tabela(sheet)
    for _, w in ipairs(t.wiersze) do
      if w._row_id == tbl._row_id then
        for kol in pairs(t.kolumny) do
          if tbl[kol] ~= nil then w[kol] = tbl[kol] end
        end
        return
      end
    end
  end

  function db:delete(sheet, query)
    assert(query, "must pass a query argument to db:delete()")
    local t = tabela(sheet)
    if query == true then
      t.wiersze = {}
      return
    end
    if type(query) == "table" then
      assert(query._row_id,
             "Passed a non-result table to db:delete, need a _row_id field to continue.")
      for i = #t.wiersze, 1, -1 do
        if t.wiersze[i]._row_id == query._row_id then table.remove(t.wiersze, i) end
      end
      return
    end
    error("zaslepka db:delete obsluguje tylko true oraz pobrany wiersz")
  end

  return magazyn
end
