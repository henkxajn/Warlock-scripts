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
--   * KOLUMNY CZASU (db:Timestamp) wracaja z fetch jako TABLICE
--     { _timestamp = <sekundy od epoki> } (DB.lua: db:_coerce_sheet robi
--     db:Timestamp(...) na kazdej kolumnie typu datetime), NIE jako tekst.
--     tostring() takiej wartosci to "table: 0x..." - manekin zbrojmistrza
--     pokazywal w grze ": 0e067b78" zamiast daty (log 17.09.2026), a testy
--     przechodzily, bo zaslepka oddawala tekst. Przy zapisie (db:update)
--     kolumna czasu przyjmuje WYLACZNIE tablice z _timestamp - tekst konczy
--     sie bledem "attempt to concatenate field '_timestamp' (a nil value)"
--     (db:_coerce). Czytaj przez wl.baza.czas(v), pisz przez wl.baza.teraz().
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

  -- Schemat per BAZA - tak jak db.__schema w DB.lua. db:create WYMAZUJE go
  -- w calosci (DB.lua 4.19.1, linia 452: `db.__schema[db_name] = {}`) i wpisuje
  -- tylko te arkusze, ktore dostal w tym wywolaniu. To NIE jest szczegol:
  -- drugie db:create na tej samej bazie zabiera schemat pierwszej tabeli,
  -- a wtedy pierwsze uzycie jej KOLUMNY wywala sie w metatabeli arkusza
  -- (DB.lua:1638 "attempt to index field '?'"). Na tym polegly trzy tabele
  -- w bazie wlexp i - po cichu - ustawienia lazika (26.09.2026).
  local schemat = {}      -- nazwa bazy -> { arkusz = { kolumna = domyslna } }

  -- Arkusz: sheet[kolumna] daje obiekt pola z polem .name (tak jak __SheetMT).
  -- Brak schematu = blad, doslownie jak w DB.lua.
  local ArkuszMT = {
    __index = function(t, k)
      local baza = rawget(t, "_db_name")
      local arkusz = rawget(t, "_sht_name")
      local sch = schemat[baza] and schemat[baza][arkusz]
      if not sch then
        error("DB.lua:1638: attempt to index field '?' (a nil value)"
              .. "  [zaslepka: schemat arkusza " .. tostring(arkusz) .. " w bazie "
              .. tostring(baza) .. " zostal wymazany przez pozniejsze db:create]", 2)
      end
      return { name = k }
    end,
  }

  local db = {}
  _G.db = db

  -- 1:1 z DB.lua: liczba -> epoka, "CURRENT_TIMESTAMP" -> znacznik domyslny,
  -- nil -> false (NULL).
  function db:Timestamp(ts)
    if type(ts) == "number" then return { _timestamp = ts } end
    if type(ts) == "table" then return { _timestamp = os.time(ts) } end
    if ts == nil then return { _timestamp = false } end
    assert(ts == "CURRENT_TIMESTAMP", "db:Timestamp: nieobslugiwana wartosc " .. tostring(ts))
    return { _timestamp = "CURRENT_TIMESTAMP" }
  end

  local function kolumnaCzasu(domyslna)
    return type(domyslna) == "table" and domyslna._timestamp ~= nil
  end

  function db:create(nazwa, arkusze)
    local obiekt = { _db_name = nazwa }
    schemat[nazwa] = {}          -- 1:1 z DB.lua: wymazuje schemat CALEJ bazy
    for arkusz, pola in pairs(arkusze) do
      local kolumny = {}
      for k, v in pairs(pola) do
        if k:sub(1, 1) ~= "_" then kolumny[k] = v end      -- klucze z _ to opcje
      end
      schemat[nazwa][arkusz] = kolumny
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

    -- Kopie; kolumny czasu jako { _timestamp = epoka } - jak db:_coerce_sheet.
    local kopie = {}
    for _, w in ipairs(wiersze) do
      local k = {}
      for kk, vv in pairs(w) do
        if kolumnaCzasu(t.kolumny[kk]) and type(vv) == "number" then
          k[kk] = { _timestamp = vv }
        else
          k[kk] = vv
        end
      end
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
      if kolumnaCzasu(domyslna) then
        -- db:_sql_values: tablica z _timestamp -> datetime(epoka); tekst poszedlby
        -- do kolumny jako TEKST, a fetch nie umialby go sparsowac - u nas blad.
        if v == nil then
          v = os.time()
        elseif type(v) == "table" and type(v._timestamp) == "number" then
          v = v._timestamp
        else
          error("zaslepka_db: kolumna czasu '" .. kol .. "' przyjmuje tylko db:Timestamp(liczba), dostala "
                .. type(v) .. " - uzyj wl.baza.teraz()")
        end
      elseif v == nil then
        v = domyslna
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
        for kol, domyslna in pairs(t.kolumny) do
          if tbl[kol] ~= nil then
            if kolumnaCzasu(domyslna) then
              -- db:_coerce dla datetime: value._timestamp - tekst wywala blad
              local v = tbl[kol]
              if type(v) ~= "table" or type(v._timestamp) ~= "number" then
                error("attempt to concatenate field '_timestamp' (a nil value) - kolumna czasu '" .. kol
                      .. "' w db:update przyjmuje tylko db:Timestamp(liczba)")
              end
              w[kol] = v._timestamp
            else
              w[kol] = tbl[kol]
            end
          end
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
