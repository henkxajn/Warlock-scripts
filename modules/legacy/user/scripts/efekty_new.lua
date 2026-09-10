-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /2026-02-21#20-32-00/efekty/efekty
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.script{
  path = "/2026-02-21#20-32-00/efekty/efekty/efekty new",
  name = "efekty new",
  active = true,
  code = function()
-- Combined Character Effects and Magic Item Formatter Script
-- Version 1.3 (Added non-splitting exceptions for special effects)
--------------------------------------------------------------------------------
local COMBINED_DEBUG = false -- Ustaw na true, aby włączyć szczegółowe logowanie dla obu części

--------------------------------------------------------------------------------
-- KONFIGURACJA: Kolory (Dla Efektów Postaci)
--------------------------------------------------------------------------------
local CHAR_EFFECT_COLOR = {
  positive = "pale_green",
  negative = "light_coral",
  neutral = "navajo_white",
  boolean = "pale_green",
  bracket = "dodger_blue",
  effectName = "cornflower_blue",
}

--------------------------------------------------------------------------------
-- KONFIGURACJA: Wartości przymiotników (Dla Efektów Postaci)
--------------------------------------------------------------------------------
local CHAR_ADJ = {
  minimalnie = 1,  nieznacznie = 2,
  nieco = 3,  troche = 4,  zauwazalnie = 5,
  sporo = 6,  znacznie = 7,  bardzo = 8,  ogromnie = 9,
}

--------------------------------------------------------------------------------
-- KONFIGURACJA: Kolory (Dla Efektów Przedmiotów i Aur)
--------------------------------------------------------------------------------
local ITEM_COLOR = {
  positive      = "pale_green",
  negative      = "light_coral",
  neutral       = "navajo_white",
  boolean       = "pale_green",
  bracket       = "dodger_blue",
  effectTitleSplugawienie = "violet",
  effectTitleUmagicznienie = "sky_blue",
  specialEffect = "gold",
  defaultText   = "reset",
  propertyName  = "white"
}

--------------------------------------------------------------------------------
-- KONFIGURACJA: Wartości poziomów efektów (przymiotników) (Dla Efektów Przedmiotów i Aur)
--------------------------------------------------------------------------------
local ITEM_EFFECT_LEVELS = {
  minimalnie  = 1, nieznacznie = 2,
  nieco       = 3, troche     = 4, zauwazalnie = 5,
  sporo       = 6, znacznie   = 7, bardzo     = 8, ogromnie    = 9,
}

local ITEM_PROTECTED_PREFIXES = {
    "umiejetnosc w",
    "odpornosc na",
    "odpornosci na",
    "obrazenia od"
}
local ITEM_PROTECTED_I_PLACEHOLDER = " _PROT_I_ "
local ITEM_PROTECTED_ORAZ_PLACEHOLDER = " _PROT_ORAZ_ "

-- NOWA KONFIGURACJA: Wyjątki dla efektów specjalnych, które nie powinny być dzielone
local SPECIAL_EFFECT_EXCEPTION_PHRASES = {
  ["pozwala uzywac tarczy, parowac i unikac podczas czarowania"] = "[[PROTECTEDSPECCOMMA_001]]"
  -- Dodaj kolejne wyjątki tutaj, jeśli potrzebne, np.:
  -- ["inny skomplikowany efekt, z przecinkiem oraz i jeszcze czyms"] = "[[PROTECTEDSPECCOMMA_002]]"
}
local REVERSE_SPECIAL_EFFECT_EXCEPTION_PHRASES = {}
for k, v in pairs(SPECIAL_EFFECT_EXCEPTION_PHRASES) do
  REVERSE_SPECIAL_EFFECT_EXCEPTION_PHRASES[v] = k
end

--------------------------------------------------------------------------------
-- NARZĘDZIA POMOCNICZE
--------------------------------------------------------------------------------
local function stripAnsi_char(s) return s:gsub("\27%[[0-9;]*m", "") end
local function trim_char(s) return s:match("^%s*(.-)%s*$") end

local function stripAnsiCodes_item(text)
  if text then return text:gsub("\27%[[0-9;]*m", "") end; return ""
end
local function trimWhitespace_item(text)
  if text then return text:match("^%s*(.-)%s*$") end; return ""
end
local function normalizeSpaces_item(text)
  if text then text = text:gsub("\194\160", " ") end; return text
end

--------------------------------------------------------------------------------
-- Funkcja dodająca kolorowe formatowanie do GŁÓWNEJ wartości (Dla Efektów Postaci)
--------------------------------------------------------------------------------
local function colorValue_char(value)
  if value == "V" then
    return "<"..CHAR_EFFECT_COLOR.bracket..">[ <"..CHAR_EFFECT_COLOR.boolean..">!!<reset><"..CHAR_EFFECT_COLOR.bracket.."> ]<reset>"
  elseif value > 0 then
    return "<"..CHAR_EFFECT_COLOR.bracket..">[ <"..CHAR_EFFECT_COLOR.positive..">+"..value.."<reset><"..CHAR_EFFECT_COLOR.bracket.."> ]<reset>"
  elseif value < 0 then
    return "<"..CHAR_EFFECT_COLOR.bracket..">[ <"..CHAR_EFFECT_COLOR.negative..">"..value.."<reset><"..CHAR_EFFECT_COLOR.bracket.."> ]<reset>"
  else -- value == 0
    return "<"..CHAR_EFFECT_COLOR.bracket..">[ <"..CHAR_EFFECT_COLOR.neutral..">0 <reset><"..CHAR_EFFECT_COLOR.bracket.."> ]<reset>"
  end
end

--------------------------------------------------------------------------------
-- Funkcja do parsowania efektów postaci (effects_replacer.lua)
--------------------------------------------------------------------------------
function parseCharacterEffects(line)
  line = stripAnsi_char(line)
  local effect, description = line:match("^(.-):%s*(.-)%.$")
  if not effect or not description then return nil end
  local coloredEffectName = "<"..CHAR_EFFECT_COLOR.effectName..">" .. effect .. "<reset>"
  if not description:find("podnosi") and not description:find("obniza") then
    return colorValue_char("V") .. " " .. coloredEffectName .. ": (" .. description .. ")"
  end
  description = description:gsub(" oraz ", ", "):gsub("%s+natomiast%s+", ";")
  local total = 0; local parts = {}
  for section in description:gmatch("[^;]+") do
    section = trim_char(section)
    local direction = nil
    if section:sub(1, 8) == "podnosi " then direction = "podnosi"; section = section:sub(9)
    elseif section:sub(1, 7) == "obniza " then direction = "obniza"; section = section:sub(8) end
    if direction then
      for item in section:gmatch("[^,]+") do
        item = trim_char(item); local found = false
        for adj_name, adj_value in pairs(CHAR_ADJ) do
          local pattern = "%s+" .. adj_name .. "$"
          if item:match(pattern) or item == adj_name then
            local item_name = item:gsub(pattern, ""); item_name = trim_char(item_name)
            local value = adj_value; if direction == "obniza" then value = -value end
            total = total + value
            local color = (value > 0) and CHAR_EFFECT_COLOR.positive or CHAR_EFFECT_COLOR.negative
            local sign = (value > 0) and "+" or ""
            parts[#parts+1] = "<"..color..">"..sign..value.."<reset>" .. " " .. item_name
            found = true; break
          end
        end
        if not found then
          for adj_name, adj_value in pairs(CHAR_ADJ) do
            if item:find(" " .. adj_name .. "$") then
              local item_name = item:sub(1, -(#adj_name + 2)); item_name = trim_char(item_name)
              local value = adj_value; if direction == "obniza" then value = -value end
              total = total + value
              local color = (value > 0) and CHAR_EFFECT_COLOR.positive or CHAR_EFFECT_COLOR.negative
              local sign = (value > 0) and "+" or ""
              parts[#parts+1] = "<"..color..">"..sign..value.."<reset>" .. " " .. item_name
              found = true; break
            end
          end
        end
        if not found and item ~= "" then parts[#parts+1] = "<"..CHAR_EFFECT_COLOR.neutral..">?<reset> " .. item end
      end
    end
  end
  return colorValue_char(total) .. " " .. coloredEffectName .. ": (" .. table.concat(parts, ", ") .. ")"
end

--------------------------------------------------------------------------------
-- Funkcja sprawdzająca, czy linia wygląda jak efekt postaci (effects_replacer.lua)
--------------------------------------------------------------------------------
function isCharacterEffectLine(line)
  line = stripAnsi_char(line)
  if #line > 300 then return false end
  local effect, description = line:match("^(.-):%s*(.-)%.$")
  if not effect or not description then return false end
  if description:match("^%(.-%)$") and description:find(",") then return false end
  if effect:find("widzisz") then return false end
  local knownSources = {"osiagniecia", "slowa runiczne", "kula na lancuchu", "zombie", "totem", "okolica", "obraczka", "kaftan", "aketon", "kaftan z ludzkiej skory"}
  if description:find("podnosi") or description:find("obniza") then return true end
  for _, source in ipairs(knownSources) do if trim_char(description) == source then return true end end
  local boolKeywords = {"pozwala", "widz", "energi", "runy"}; local contextKeywords = {"obraczka", "okolica"}
  local foundBoolKeyword, foundContextKeyword = false, false
  for _, keyword in ipairs(boolKeywords) do if effect:find(keyword) or description:find(keyword) then foundBoolKeyword = true; break end end
  if foundBoolKeyword then for _, keyword in ipairs(contextKeywords) do if description:find(keyword) then foundContextKeyword = true; break end end end
  if foundBoolKeyword and foundContextKeyword then return true end
  local effectNamePatterns = {"^ilosc", "^szczescie", "^regeneracje", "^szybkosc", "^prawdopodobienstwo", "^odpornosc", "^wielkosc", "^pozwala", "^sprawia ze", "^nie pozwala na sprzedaz przedmiotu", "^nikt nie zapyta cie o kompetencje"}
  for _, pattern in ipairs(effectNamePatterns) do if effect:lower():match(pattern) then return true end end
  return false
end

--------------------------------------------------------------------------------
-- GŁÓWNA FUNKCJA PARSUJĄCA (Dla Efektów Przedmiotów i Aur - MagicItemFormatter_v18.lua)
--------------------------------------------------------------------------------
function formatMagicItemProperties_v18(line)
  local originalLine = line; local processedLine = stripAnsiCodes_item(line); processedLine = normalizeSpaces_item(processedLine)
  local effectType, effectTitleText, effectTitleColor, prefixToRemove = nil, "", ITEM_COLOR.defaultText, ""
  local emanujeMatch = {processedLine:match("^(Emanuj[ae] ciemna energia, ktora%s*)")}
  local wyczuwaszItemMatch = {processedLine:match("^(Wyczuwasz, ze posiada aure, ktora%s*)")}
  local wyczuwaszAuraOkolicyMatch = {processedLine:match("^(Wyczuwasz ze ta okolica posiada aure ktora%s*)")}

  if emanujeMatch[1] then
    effectType = "splugawienie"; prefixToRemove = emanujeMatch[1]; effectTitleText = "EFEKTY SPLUGAWIENIA"; effectTitleColor = ITEM_COLOR.effectTitleSplugawienie
    if COMBINED_DEBUG then cecho("<cyan>MAGIC_v18_DEBUG: Wykryto SPLUGAWIENIE. Prefiks: '"..prefixToRemove.."'\n") end
  elseif wyczuwaszItemMatch[1] then
    effectType = "umagicznienie"; prefixToRemove = wyczuwaszItemMatch[1]; effectTitleText = "EFEKTY PRZEDMIOTU"; effectTitleColor = ITEM_COLOR.effectTitleUmagicznienie
    if COMBINED_DEBUG then cecho("<cyan>MAGIC_v18_DEBUG: Wykryto UMAGICZNIENIE (Przedmiot). Prefiks: '"..prefixToRemove.."'\n") end
  elseif wyczuwaszAuraOkolicyMatch[1] then
    effectType = "umagicznienie_okolicy"; prefixToRemove = wyczuwaszAuraOkolicyMatch[1]; effectTitleText = "EFEKTY AURY OKOLICY"; effectTitleColor = ITEM_COLOR.effectTitleUmagicznienie
    if COMBINED_DEBUG then cecho("<cyan>MAGIC_v18_DEBUG: Wykryto UMAGICZNIENIE (Aura Okolicy). Prefiks: '"..prefixToRemove.."'\n") end
  else
    if COMBINED_DEBUG then cecho("<orange_red>SKIP (MAGIC_v18):<reset> Linia '".. originalLine .."' nie pasuje do wzorca.\n") end; return nil
  end
  if COMBINED_DEBUG then cecho("<yellow>RAW (MAGIC_v18):<reset> '" .. processedLine .. "'\n") end
  local propertiesString = processedLine:sub(#prefixToRemove + 1); propertiesString = propertiesString:gsub("%.?$", ""); propertiesString = trimWhitespace_item(propertiesString)
  if COMBINED_DEBUG then cecho("<cyan>MAGIC_v18_DEBUG: Właściwości przed 'natomiast': '".. propertiesString .."'\n") end
  propertiesString = propertiesString:gsub("%s+natomiast%s+", " ponadto ")
  if COMBINED_DEBUG then cecho("<cyan>MAGIC_v18_DEBUG: Właściwości po 'natomiast'->'ponadto': '".. propertiesString .."'\n") end
  local formattedLines, clauses, tempPropertiesString = {}, {}, propertiesString
  if tempPropertiesString ~= "" then repeat
      local s, e = tempPropertiesString:find(" ponadto ", 1, true)
      if s then table.insert(clauses, trimWhitespace_item(tempPropertiesString:sub(1, s - 1))); tempPropertiesString = trimWhitespace_item(tempPropertiesString:sub(e + 1))
      else table.insert(clauses, trimWhitespace_item(tempPropertiesString)); tempPropertiesString = "" end
  until tempPropertiesString == "" end
  if COMBINED_DEBUG and #clauses > 0 then cecho("<cyan>MAGIC_v18_DEBUG: Podział na klauzule ('ponadto'): ".. #clauses .."\n"); for i,c in ipairs(clauses) do cecho("  Klauzula "..i..": '"..c.."'\n") end
  elseif COMBINED_DEBUG and propertiesString ~= "" then cecho("<cyan>MAGIC_v18_DEBUG: Brak 'ponadto', jedna klauzula: '"..propertiesString.."'\n"); table.insert(clauses, propertiesString)
  elseif COMBINED_DEBUG then cecho("<cyan>MAGIC_v18_DEBUG: Brak klauzul.\n") end

  for clause_idx, clause in ipairs(clauses) do
    if COMBINED_DEBUG then cecho("<cyan>MAGIC_v18_DEBUG: Przetwarzanie Klauzuli #"..clause_idx..": '"..clause.."'\n") end
    if clause ~= "" then
        local podnosiPrefix = "podnosi "; local obnizaPrefix = "obniza "
        local numericEffectsString, effectSign, effectValueColor = nil, "+", ITEM_COLOR.positive
        if clause:sub(1, #podnosiPrefix) == podnosiPrefix then numericEffectsString = trimWhitespace_item(clause:sub(#podnosiPrefix + 1)); effectSign = "+"; effectValueColor = ITEM_COLOR.positive
        elseif clause:sub(1, #obnizaPrefix) == obnizaPrefix then numericEffectsString = trimWhitespace_item(clause:sub(#obnizaPrefix + 1)); effectSign = "-"; effectValueColor = ITEM_COLOR.negative end
        if numericEffectsString == "" then numericEffectsString = nil end

        if numericEffectsString then
          if COMBINED_DEBUG then cecho("<green>MAGIC_v18_DEBUG:  Klauzula #"..clause_idx.." numeryczna: '"..numericEffectsString.."'\n") end
          local tempNumEffects = numericEffectsString
          if COMBINED_DEBUG then cecho("<cyan>MAGIC_v18_DEBUG:    tempNumEffects przed ochroną: '"..tempNumEffects.."'\n") end
          for _, prefix in ipairs(ITEM_PROTECTED_PREFIXES) do
              local pattern_i = "(" .. prefix .. "%s*[^,]+)%s+i%s+([^,]+)"; local pattern_oraz = "(" .. prefix .. "%s*[^,]+)%s+oraz%s+([^,]+)"
              local function cr_i(c1,c2) local pa_i=trimWhitespace_item(c2) for l,_ in pairs(ITEM_EFFECT_LEVELS) do if pa_i:sub(1,#l)==l and pa_i:match("^"..l.."%s") then if COMBINED_DEBUG then cecho("<orange>...Nie chronię (i)..\n") end return c1.." i "..c2 end end if COMBINED_DEBUG then cecho("<green>...Chronię (i)..\n") end return c1..ITEM_PROTECTED_I_PLACEHOLDER..c2 end
              local function cr_o(c1,c2) local pa_o=trimWhitespace_item(c2) for l,_ in pairs(ITEM_EFFECT_LEVELS) do if pa_o:sub(1,#l)==l and pa_o:match("^"..l.."%s") then if COMBINED_DEBUG then cecho("<orange>...Nie chronię (oraz)..\n") end return c1.." oraz "..c2 end end if COMBINED_DEBUG then cecho("<green>...Chronię (oraz)..\n") end return c1..ITEM_PROTECTED_ORAZ_PLACEHOLDER..c2 end
              tempNumEffects = tempNumEffects:gsub(pattern_i, cr_i); tempNumEffects = tempNumEffects:gsub(pattern_oraz, cr_o)
          end
          if COMBINED_DEBUG then cecho("<cyan>MAGIC_v18_DEBUG:    tempNumEffects po ochronie: '"..tempNumEffects.."'\n") end
          tempNumEffects = tempNumEffects:gsub("%s+oraz%s+", ", "); tempNumEffects = tempNumEffects:gsub("%s+i%s+", ", ")
          if COMBINED_DEBUG then cecho("<cyan>MAGIC_v18_DEBUG:    tempNumEffects po zamianie i/oraz na ',': '"..tempNumEffects.."'\n") end
          tempNumEffects = tempNumEffects:gsub(ITEM_PROTECTED_I_PLACEHOLDER, " i "); tempNumEffects = tempNumEffects:gsub(ITEM_PROTECTED_ORAZ_PLACEHOLDER, " oraz ")
          if COMBINED_DEBUG then cecho("<cyan>MAGIC_v18_DEBUG:    tempNumEffects po przywróceniu (do gmatch): '"..tempNumEffects.."'\n") end
          local individualNumericEffects = {}
          for effect in tempNumEffects:gmatch("([^,]+)") do local trEf=trimWhitespace_item(effect) if trEf~="" then table.insert(individualNumericEffects,trEf) end end
          if COMBINED_DEBUG and #individualNumericEffects > 0 then cecho("<cyan>MAGIC_v18_DEBUG: Ind. ef. numeryczne: "..#individualNumericEffects.."\n"); for i,ne in ipairs(individualNumericEffects) do cecho("    NumEf "..i..": '"..ne.."'\n") end
          elseif COMBINED_DEBUG then cecho("<orange>MAGIC_v18_DEBUG: Brak ind. ef. numerycznych.\n") end
          for _,effectItem in ipairs(individualNumericEffects) do local foundLvl=false for lvlNm,lvlVal in pairs(ITEM_EFFECT_LEVELS) do local patt="^"..lvlNm.."%s+(.+)"; local pNmMatch={effectItem:match(patt)} if pNmMatch[1] then local pNm=trimWhitespace_item(pNmMatch[1]); local dVal="<"..ITEM_COLOR.bracket..">[ <"..effectValueColor..">"..effectSign..lvlVal.."<"..ITEM_COLOR.defaultText.."><"..ITEM_COLOR.bracket.."> ]<"..ITEM_COLOR.defaultText..">"; table.insert(formattedLines,dVal.." <"..ITEM_COLOR.propertyName..">"..pNm.."<"..ITEM_COLOR.defaultText..">"); foundLvl=true; break end end if not foundLvl then local dBool="<"..ITEM_COLOR.bracket..">[ <"..ITEM_COLOR.boolean..">??<"..ITEM_COLOR.defaultText.."><"..ITEM_COLOR.bracket.."> ]<"..ITEM_COLOR.defaultText..">"; table.insert(formattedLines,dBool.." <"..ITEM_COLOR.specialEffect..">"..effectItem.."<"..ITEM_COLOR.defaultText..">") end end
        else -- Efekty specjalne (nie numeryczne)
          if COMBINED_DEBUG then cecho("<blue>MAGIC_v18_DEBUG:  Klauzula #"..clause_idx.." specjalna: '"..clause.."'\n") end
          local currentSpecialClause = clause; currentSpecialClause = currentSpecialClause:gsub("^sprawia ze%s+", ""); currentSpecialClause = trimWhitespace_item(currentSpecialClause)
          if currentSpecialClause ~= "" then
            local tempSpecialClauseForProcessing = currentSpecialClause
            -- KROK 1: Ochrona fraz-wyjątków
            for phrase, placeholder in pairs(SPECIAL_EFFECT_EXCEPTION_PHRASES) do
                local search_from = 1; local built_clause = ""; local original_len = #tempSpecialClauseForProcessing; local made_replacement = false
                while search_from <= original_len do
                    local s, e = tempSpecialClauseForProcessing:find(phrase, search_from, true) -- true for plain search
                    if s then built_clause = built_clause .. tempSpecialClauseForProcessing:sub(search_from, s - 1) .. placeholder; search_from = e + 1; made_replacement = true
                    else built_clause = built_clause .. tempSpecialClauseForProcessing:sub(search_from); break end
                end
                if made_replacement then tempSpecialClauseForProcessing = built_clause end
            end
            if COMBINED_DEBUG then cecho("<cyan>MAGIC_v18_DEBUG:  Klauzula specjalna po ochronie wyjątków: '"..tempSpecialClauseForProcessing.."'\n") end

            -- KROK 2: Normalizacja separatorów i podział
            local specialSubClauses = {}; local stringToSplit = tempSpecialClauseForProcessing
            stringToSplit = stringToSplit:gsub("%s+oraz%s+", ", "); stringToSplit = stringToSplit:gsub("%s+i%s+", ", ")
            if COMBINED_DEBUG then cecho("<cyan>MAGIC_v18_DEBUG:  String do podziału po normalizacji separatorów: '"..stringToSplit.."'\n") end
            local anything_added_to_subclauses = false
            for subClausePart in stringToSplit:gmatch("([^,]+)") do
                local trimmedSubClausePart = trimWhitespace_item(subClausePart)
                if trimmedSubClausePart ~= "" then table.insert(specialSubClauses, trimmedSubClausePart); anything_added_to_subclauses = true end
            end
            if not anything_added_to_subclauses and trimWhitespace_item(stringToSplit) ~= "" then -- Jeśli gmatch nic nie znalazł, a string nie był pusty (np. był to tylko placeholder)
                if COMBINED_DEBUG then cecho("<cyan>MAGIC_v18_DEBUG:  Gmatch nie podzielił, traktuję '"..trimWhitespace_item(stringToSplit).."' jako całość.\n") end
                table.insert(specialSubClauses, trimWhitespace_item(stringToSplit))
            end
            
            -- KROK 3: Przywracanie placeholderów i dodawanie do wyniku
            for _, subClauseItem in ipairs(specialSubClauses) do
              if subClauseItem ~= "" then
                local finalSubClauseText = subClauseItem
                if REVERSE_SPECIAL_EFFECT_EXCEPTION_PHRASES[subClauseItem] then -- Sprawdź, czy to placeholder
                    finalSubClauseText = REVERSE_SPECIAL_EFFECT_EXCEPTION_PHRASES[subClauseItem] -- Przywróć oryginalną frazę
                    if COMBINED_DEBUG then cecho("<green>MAGIC_v18_DEBUG:    Przywrócono frazę wyjątku: '"..finalSubClauseText.."'\n") end
                end
                local prefix_display = "<"..ITEM_COLOR.bracket..">[ <"..ITEM_COLOR.boolean..">!!<"..ITEM_COLOR.defaultText.."><"..ITEM_COLOR.bracket.."> ]<"..ITEM_COLOR.defaultText..">"
                table.insert(formattedLines, prefix_display .. " <"..ITEM_COLOR.specialEffect..">"..finalSubClauseText.."<"..ITEM_COLOR.defaultText..">")
                if COMBINED_DEBUG then cecho("<green>MAGIC_v18_DEBUG:    Dodano efekt specjalny:<reset> "..prefix_display .. " " .. finalSubClauseText .. "\n") end
              end
            end
          end
        end
    end
  end
  if #formattedLines == 0 and propertiesString ~= "" then
       if COMBINED_DEBUG then cecho("<orange>MAGIC_v18_WARN: Nie sparsowano efektów z: '"..propertiesString.."'. Wyświetlam jako pojedynczy.\n") end
       local dBool = "<"..ITEM_COLOR.bracket..">[ <"..ITEM_COLOR.boolean..">??<"..ITEM_COLOR.defaultText.."><"..ITEM_COLOR.bracket.."> ]<"..ITEM_COLOR.defaultText..">"
       table.insert(formattedLines, dBool .. " <"..ITEM_COLOR.specialEffect..">"..propertiesString.."<"..ITEM_COLOR.defaultText..">")
  elseif #formattedLines == 0 and propertiesString == "" and effectType then
      if COMBINED_DEBUG then cecho("<orange_red>ERROR (MAGIC_v18):<reset> Brak właściwości do sparsowania: '" .. originalLine .. "'\n") end; return nil
  end
  local title = "<"..effectTitleColor..">"..effectTitleText.."<"..ITEM_COLOR.defaultText..">:"; local finalOutput = "\n" .. title
  for _, partLine in ipairs(formattedLines) do finalOutput = finalOutput .. "\n  " .. partLine end
  if COMBINED_DEBUG then cecho("<green>PARSED (MAGIC_v18) Wynik:\n<reset>'" .. finalOutput:gsub("\n", "\\n") .. "'\n") end
  return finalOutput
end

--------------------------------------------------------------------------------
-- TRIGGERY (Dla Efektów Postaci - effects_replacer.lua)
--------------------------------------------------------------------------------
local char_capturing = false; local char_original_lines = {}
if char_ef_repl_hdr then killTrigger(char_ef_repl_hdr) end; if char_ef_repl_line then killTrigger(char_ef_repl_line) end; if char_capture_timer then killTimer(char_capture_timer) end
char_ef_repl_hdr = tempTrigger("Efekty specjalne dzialajace na ciebie.", function() char_capturing = true; char_original_lines = {}; if COMBINED_DEBUG then cecho("<slateblue>[CHAR_EFX] capture ON\n") end; disableTimer(char_capture_timer) end)
char_ef_repl_line = tempRegexTrigger("^([^:]+):.*\\.$", function()
  if not char_capturing then return end; local currentLine = getCurrentLine()
  if isCharacterEffectLine(currentLine) then
      char_original_lines[#char_original_lines + 1] = currentLine; local parsed = parseCharacterEffects(currentLine)
      if parsed then selectCurrentLine(); creplaceLine(parsed); if COMBINED_DEBUG then cecho("\n<gray>CHAR_RAW «"..stripAnsi_char(currentLine).."»\n"); cecho("<green>CHAR_PARSED «"..parsed.."»\n") end
      else if COMBINED_DEBUG then cecho("\n<yellow>CHAR_Linia efektu, parsowanie nieudane: «"..stripAnsi_char(currentLine).."»\n") end end
      enableTimer(char_capture_timer); resetTimer(char_capture_timer)
  else
    if COMBINED_DEBUG then cecho("\n<yellow>CHAR_Pomijam linię (nie efekt): «"..stripAnsi_char(currentLine).."»\n") end
    if trim_char(stripAnsi_char(currentLine)) == "" or currentLine:match("^%[") or currentLine:match("^> ") then stopCharacterEffectCapturing()
    else enableTimer(char_capture_timer); resetTimer(char_capture_timer) end
  end
end)
local CHAR_CAPTURE_TIMEOUT = 2
function stopCharacterEffectCapturing() if char_capturing then char_capturing = false; disableTimer(char_capture_timer); if COMBINED_DEBUG then cecho("<slateblue>[CHAR_EFX] capture OFF\n"); cecho("<yellow>CHAR_Captured: "..#char_original_lines.."\n"); for i,l in ipairs(char_original_lines) do cecho("<white>"..i..". «"..stripAnsi_char(l).."»\n") end end end end
char_capture_timer = tempTimer(CHAR_CAPTURE_TIMEOUT, function() stopCharacterEffectCapturing() end); disableTimer(char_capture_timer)
if char_ef_repl_timer_reset then killTrigger(char_ef_repl_timer_reset); char_ef_repl_timer_reset = nil end

--------------------------------------------------------------------------------
-- TRIGGERY (Dla Efektów Przedmiotów, Aur Okolicy i Książek - MagicItemFormatter_v18.lua)
--------------------------------------------------------------------------------
if item_book_level_trigger then killTrigger(item_book_level_trigger) end
item_book_level_trigger = tempRegexTrigger("^Ta ksiazka zawiera (.+) stron\.$", function() creplaceLine("<white>POZIOM: <pale_green>"..matches[2].."<reset>\n") end)
if item_magic_item_trigger_v18 then killTrigger(item_magic_item_trigger_v18) end
item_magic_item_trigger_v18 = tempRegexTrigger("^(Emanuj[ae] ciemna energia, ktora|Wyczuwasz, ze posiada aure, ktora|Wyczuwasz ze ta okolica posiada aure ktora).*", function()
  local currentLine = getCurrentLine(); if COMBINED_DEBUG then cecho("<magenta>ITEM_AUR_TRIGGER:<reset> '"..currentLine.."'\n") end
  local formatted = formatMagicItemProperties_v18(currentLine)
  if formatted then selectCurrentLine(); deleteLine(); cecho(formatted.."\n"); if COMBINED_DEBUG then cecho("<magenta>...Zastąpiono linię.\n") end
  else if COMBINED_DEBUG then cecho("<magenta>...Funkcja formatująca zwróciła nil.\n") end end
end)

--------------------------------------------------------------------------------
-- Komunikaty po załadowaniu skryptu
--------------------------------------------------------------------------------
cecho("<orange>[EFX‑replacer v1.4 part] aktywny.\n")
cecho("<cyan>[MagicItemFormatter_v18 part]<reset> <pale_green>Aktywny.<reset> Formatowanie przedmiotów/aur. (COMBINED_DEBUG: "..tostring(COMBINED_DEBUG)..")\n")
cecho("<orange>[MagicItemFormatter_v18 part] Ochrona złożonych nazw PRZYWRÓCONA.\n")
  end,
}


end
