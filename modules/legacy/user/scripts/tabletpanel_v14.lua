-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /2026-02-21#20-32-00
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.script{
  path = "/2026-02-21#20-32-00/TabletPanel_v14",
  name = "TabletPanel_v14",
  active = false,
  code = function()
-- ===== TabletPanel_v13a (UserWindow + more transparent panel + one custom button) =====
TabletMode = TabletMode or {}
TabletMode.enabled = TabletMode.enabled or false
TabletMode.gui = TabletMode.gui or {}

-- cleanup alias/handlers/timers from earlier attempts
if TabletMode.alias then pcall(killAlias, TabletMode.alias) end
TabletMode.alias = nil

if TabletMode._eh_press then pcall(killAnonymousEventHandler, TabletMode._eh_press) end
if TabletMode._eh_release then pcall(killAnonymousEventHandler, TabletMode._eh_release) end
TabletMode._eh_press, TabletMode._eh_release = nil, nil

if TabletMode._poll then pcall(killTimer, TabletMode._poll) end
TabletMode._poll = nil

-- === panel size: 40% smaller than 640 -> 384 (60% of original) ===
local PANEL_W = 384
local PANEL_H = 384

-- positioning knobs
local MARGIN_RIGHT  = 20
local MARGIN_BOTTOM = 70
local Y_FACTOR      = 0.60 -- 0.50 = połowa, 0.60 = niżej

TabletMode.state = {
  dragging=false, resizing=false,
  offsetX=0, offsetY=0,
  startMouseX=0, startMouseY=0,
  startW=PANEL_W, startH=PANEL_H,
}

local WINROOT = "TabletPanelWin"      -- floating window
local GRID    = "TabletPanelGrid"
local HEADER  = "TabletPanelHeader"
local RESIZER = "TabletPanelResizer"

local function applyStyle(name, css)
  if type(setLabelStyleSheet) == "function" then setLabelStyleSheet(name, css) end
end

local function htmlText(txt)
  return string.format([[<center><span style="color:#000000; font-weight:700;">%s</span></center>]], txt or "")
end

local function pctForCell(col, row)
  local x = ((col - 1) * 16 + 2) .. "%"
  local y = ((row - 1) * 16 + 2) .. "%"
  return x, y
end

local function cssPanel()
  return [[
    background-color: rgba(120,180,255,90);  -- <<< ZMIANA: było 140, jest 90 (bardziej transparentne)
    border: 3px solid rgba(0,0,0,140);
    border-radius: 22px;
  ]]
end

local function cssHeader()
  return [[
    background-color: rgba(0,0,0,90);
    border: 0px;
    border-radius: 22px;
    font-size: 24px;
    font-weight: bold;
    qproperty-alignment: 'AlignCenter';
    color: white;
  ]]
end

local function cssResizer()
  return [[
    background-color: rgba(255,255,255,220);
    border: 2px solid rgba(0,0,0,180);
    border-radius: 14px;
    font-size: 18px;
    font-weight: bold;
    qproperty-alignment: 'AlignCenter';
    color: black;
  ]]
end

local function cssButton(isDir)
  if isDir then
    return [[
      background-color: rgba(255,255,255,235);
      border: 4px solid rgba(0,0,0,180);
      border-radius: 16px;
      font-size: 44px;
      font-weight: bold;
      qproperty-alignment: 'AlignCenter';
      color: black;
    ]]
  end
  return [[
    background-color: rgba(255,255,255,210);
    border: 2px solid rgba(0,0,0,120);
    border-radius: 14px;
    font-size: 30px;
    font-weight: bold;
    qproperty-alignment: 'AlignCenter';
    color: black;
  ]]
end

local function getMouse()
  if type(getMousePosition) == "function" then
    return getMousePosition()
  end
  return nil, nil
end

local function getPos(name)
  if type(getWindowPosition) == "function" then
    return getWindowPosition(name)
  end
  return nil, nil
end

local function getSize(name)
  if type(getWindowSize) == "function" then
    return getWindowSize(name)
  end
  return nil, nil
end

local function headerSet(txt)
  if TabletMode and TabletMode.gui and TabletMode.gui.header then
    TabletMode.gui.header:echo(txt or "")
  end
end

-- get desktop size
local function getDesktopWH()
  if type(getDesktopSize) == "function" then
    local w, h = getDesktopSize()
    if w and h then return w, h end
  end
  if type(getScreenSize) == "function" then
    local w, h = getScreenSize()
    if w and h then return w, h end
  end
  return 1920, 1080
end

local function calcStartXY()
  local sw, sh = getDesktopWH()
  local x = math.max(0, sw - PANEL_W - MARGIN_RIGHT)

  local maxY = math.max(0, sh - PANEL_H - MARGIN_BOTTOM)
  local y = math.floor(maxY * Y_FACTOR)

  return x, y
end

local function stopPoll()
  TabletMode.state.dragging = false
  TabletMode.state.resizing = false
  if TabletMode._poll then pcall(killTimer, TabletMode._poll) end
  TabletMode._poll = nil
  if TabletMode.gui.header then
    TabletMode.gui.header:echo("PRZESUŃ PANEL (przeciągnij tutaj)")
  end
end

local function startPoll()
  if TabletMode._poll then return end
  TabletMode._poll = tempTimer(0.02, function()
    if not TabletMode.enabled then stopPoll() return end
    if not (TabletMode.state.dragging or TabletMode.state.resizing) then stopPoll() return end

    local mx, my = getMouse()
    if not (mx and my) then return end

    if TabletMode.state.dragging then
      local nx = mx - (TabletMode.state.offsetX or 0)
      local ny = my - (TabletMode.state.offsetY or 0)
      if type(moveWindow) == "function" then moveWindow(WINROOT, nx, ny) end
      return
    end

    if TabletMode.state.resizing then
      local dw = mx - (TabletMode.state.startMouseX or mx)
      local dh = my - (TabletMode.state.startMouseY or my)
      local newW = (TabletMode.state.startW or PANEL_W) + dw
      local newH = (TabletMode.state.startH or PANEL_H) + dh

      if newW < 260 then newW = 260 end
      if newH < 260 then newH = 260 end
      if newW > 1200 then newW = 1200 end
      if newH > 1200 then newH = 1200 end

      if type(resizeWindow) == "function" then resizeWindow(WINROOT, newW, newH) end
      return
    end
  end, true)
end

function TabletMode:createGUI()
  if self.gui.win then
    local x, y = calcStartXY()
    if type(resizeWindow) == "function" then resizeWindow(WINROOT, PANEL_W, PANEL_H) end
    if type(moveWindow) == "function" then moveWindow(WINROOT, x, y) end
    if self.gui.win.show then self.gui.win:show() end
    return
  end

  if type(enableMouseTracking) == "function" then enableMouseTracking() end

  local x, y = calcStartXY()

  -- FLOATING WINDOW ROOT
  self.gui.win = Geyser.UserWindow:new({
    name  = WINROOT,
    x = x, y = y,
    width = PANEL_W, height = PANEL_H,
    titleText = "TabletPanel",
  })

  -- inner panel label for styling (rounded bg)
  self.gui.panel = Geyser.Label:new({
    name = WINROOT .. "_Panel",
    x = 0, y = 0,
    width = "100%", height = "100%",
  }, self.gui.win)
  applyStyle(self.gui.panel.name, cssPanel())

  -- GRID
  self.gui.grid = Geyser.Container:new({
    name = GRID,
    x = "0%",
    y = "14%",
    width = "100%",
    height = "76%",
  }, self.gui.panel)

  -- HEADER
  self.gui.header = Geyser.Label:new({
    name = HEADER,
    x = "2%",
    y = "2%",
    width = "96%",
    height = "12%",
  }, self.gui.panel)
  applyStyle(HEADER, cssHeader())
  self.gui.header:echo("PRZESUŃ PANEL (przeciągnij tutaj)")

  -- RESIZER
  self.gui.resizer = Geyser.Label:new({
    name = RESIZER,
    x = "80%",
    y = "88%",
    width = "18%",
    height = "10%",
  }, self.gui.panel)
  applyStyle(RESIZER, cssResizer())
  self.gui.resizer:echo(htmlText("↘ RESIZE"))

  -- buttons
  self.gui.buttons = {}

  for r = 1, 6 do
    for c = 1, 6 do
      local name = ("P_%d_%d"):format(r, c)
      local bx, by = pctForCell(c, r)
      local b = Geyser.Label:new({
        name = name,
        x = bx, y = by,
        width = "14%",
        height = "14%",
      }, self.gui.grid)

      applyStyle(name, cssButton(false))
      b:echo(htmlText(""))

      b:setClickCallback(function()
        b:echo(htmlText("•"))
        tempTimer(0.12, function() if b then b:echo(htmlText("")) end end)
      end)

      self.gui.buttons[name] = b
    end
  end

  -- >>> NOWY PRZYCISK: lewy górny (P_1_1) = G_Zabij -> "gzabij wszystkich"
  local killBtn = self.gui.buttons["P_1_1"]
  if killBtn then
    killBtn:echo(htmlText("G_Zabij"))
    killBtn:setClickCallback(function() send("gzabij wszystkich") end)
  end
  
  -- >>> NOWY PRZYCISK: lewy dolny (P_6_1) = SZYK_1 -> "przejdz przed najemnika"
  local killBtn = self.gui.buttons["P_6_1"]
  if killBtn then
    killBtn:echo(htmlText("SZYK_1"))
    killBtn:setClickCallback(function() send("przejdz przed najemnika") end)
  end
  
    -- >>> NOWY PRZYCISK: lewy dolny (P_6_2) = SZYK_2 -> "przejdz za najemnika"
  local killBtn = self.gui.buttons["P_6_2"]
  if killBtn then
    killBtn:echo(htmlText("SZYK_2"))
    killBtn:setClickCallback(function() send("przejdz za najemnika") end)
  end
  
  -- nowe przyciski do magii
    -- >>> NOWY PRZYCISK: lewy dolny (P_5_1) = LANCA_+ -> "mustaw swietlista lanca"
  local killBtn = self.gui.buttons["P_5_1"]
  if killBtn then
    killBtn:echo(htmlText("LANCA_+"))
    killBtn:setClickCallback(function() send("mustaw swietlista lanca") end)
  end
  
    -- >>> NOWY PRZYCISK: lewy dolny (P_5_2) = LANCA_- -> "mustaw czysc"
  local killBtn = self.gui.buttons["P_5_2"]
  if killBtn then
    killBtn:echo(htmlText("LANCA_-"))
    killBtn:setClickCallback(function() send("mustaw czysc") end)
  end
  
  -- noweeee
      -- >>> NOWY PRZYCISK: lewy srode (P_4_2) = GIBKI -> "mwypowiedz pajecza wspinaczka z ksiegi wskazujac siebie"
  local killBtn = self.gui.buttons["P_4_2"]
  if killBtn then
    killBtn:echo(htmlText("GIBKI"))
    killBtn:setClickCallback(function() send("mwypowiedz pajecza wspinaczka z ksiegi wskazujac siebie") end)
  end
  
        -- >>> NOWY PRZYCISK: lewy srode (P_1_6) = WMDP -> "wmdp"
  local killBtn = self.gui.buttons["P_1_6"]
  if killBtn then
    killBtn:echo(htmlText("WMDP"))
    killBtn:setClickCallback(function() send("wmdp") end)
  end
  
          -- >>> NOWY PRZYCISK: lewy srode (P_1_5) = WMZP -> "wmzp"
  local killBtn = self.gui.buttons["P_1_5"]
  if killBtn then
    killBtn:echo(htmlText("WMZP"))
    killBtn:setClickCallback(function() send("wmzp") end)
  end
  
            -- >>> NOWY PRZYCISK: lewy srode (P_6_3) = WYJSCIE -> "wyjscie"
  local killBtn = self.gui.buttons["P_6_3"]
  if killBtn then
    killBtn:echo(htmlText("WYJSCIE"))
    killBtn:setClickCallback(function() send("wyjscie") end)
  end
  
              -- >>> NOWY PRZYCISK: lewy srode (P_1_3) = STAN -> "stan"
  local killBtn = self.gui.buttons["P_1_3"]
  if killBtn then
    killBtn:echo(htmlText("STAN"))
    killBtn:setClickCallback(function() send("stan") end)
  end
  
                -- >>> NOWY PRZYCISK: lewy srode (P_3_6) = INW -> "i"
  local killBtn = self.gui.buttons["P_3_6"]
  if killBtn then
    killBtn:echo(htmlText("INW"))
    killBtn:setClickCallback(function() send("i") end)
  end
  
                -- >>> NOWY PRZYCISK: lewy srode (P_1_4) = CECHY -> "cechy"
  local killBtn = self.gui.buttons["P_1_4"]
  if killBtn then
    killBtn:echo(htmlText("CECHY"))
    killBtn:setClickCallback(function() send("cechy") end)
  end
  
  
  
  
  -- noweeee koniec
  
  -- >>> NOWY PRZYCISK: (P_1_2) = BRAMA -> alias "/brama"
  local bramaBtn = self.gui.buttons["P_1_2"]
  if bramaBtn then
    bramaBtn:echo(htmlText("BRAMA"))
    bramaBtn:setClickCallback(function()
      if type(expandAlias) == "function" then
        expandAlias("/brama")   -- lub: expandAlias("brama") jeśli tak masz zdefiniowane
      else
        send("brama")           -- fallback: bez slasha
      end
    end)
  end
  
    -- >>> NOWY PRZYCISK: (P_4_1) = MLEKN -> alias "/mlekn"
  local bramaBtn = self.gui.buttons["P_4_1"]
  if bramaBtn then
    bramaBtn:echo(htmlText("MLEKN"))
    bramaBtn:setClickCallback(function()
      if type(expandAlias) == "function" then
        expandAlias("/mlekn")   -- lub: expandAlias("mlekn") jeśli tak masz zdefiniowane
      else
        send("mlekn")           -- fallback: bez slasha
      end
    end)
  end
  
      -- >>> NOWY PRZYCISK: (P_3_1) = MLEK -> alias "/mlek"
  local bramaBtn = self.gui.buttons["P_3_1"]
  if bramaBtn then
    bramaBtn:echo(htmlText("MLEK"))
    bramaBtn:setClickCallback(function()
      if type(expandAlias) == "function" then
        expandAlias("/mlek")   -- lub: expandAlias("mlek") jeśli tak masz zdefiniowane
      else
        send("mlek")           -- fallback: bez slasha
      end
    end)
  end
  
        -- >>> NOWY PRZYCISK: (P_3_2) = MZME -> alias "/mzme"
  local bramaBtn = self.gui.buttons["P_3_2"]
  if bramaBtn then
    bramaBtn:echo(htmlText("MZME"))
    bramaBtn:setClickCallback(function()
      if type(expandAlias) == "function" then
        expandAlias("/mzme")   -- lub: expandAlias("mzme") jeśli tak masz zdefiniowane
      else
        send("mzme")           -- fallback: bez slasha
      end
    end)
  end
  
          -- >>> NOWY PRZYCISK: (P_6_6) = T -> alias "/t"
  local bramaBtn = self.gui.buttons["P_6_6"]
  if bramaBtn then
    bramaBtn:echo(htmlText("T"))
    bramaBtn:setClickCallback(function()
      if type(expandAlias) == "function" then
        expandAlias("/t")   -- lub: expandAlias("t") jeśli tak masz zdefiniowane
      else
        send("t")           -- fallback: bez slasha
      end
    end)
  end
  
            -- >>> NOWY PRZYCISK: (P_5_6) = T -> alias "/y"
  local bramaBtn = self.gui.buttons["P_5_6"]
  if bramaBtn then
    bramaBtn:echo(htmlText("Y"))
    bramaBtn:setClickCallback(function()
      if type(expandAlias) == "function" then
        expandAlias("/y")   -- lub: expandAlias("y") jeśli tak masz zdefiniowane
      else
        send("y")           -- fallback: bez slasha
      end
    end)
  end
  
-- P_6_5 = keypad + (to co robi Key Binding: scripts.speedwalk:wyjdzSpecjalnym())
local npPlusBtn = self.gui.buttons["P_6_5"]
if npPlusBtn then
  npPlusBtn:echo(htmlText("+"))
  npPlusBtn:setClickCallback(function()
    if scripts and scripts.speedwalk and scripts.speedwalk.wyjdzSpecjalnym then
      -- metoda może być zdefiniowana jako function obj:wyjdzSpecjalnym()
      -- więc wywołujemy ją z dwukropkiem
      pcall(function() scripts.speedwalk:wyjdzSpecjalnym() end)
    else
      cecho("\n<red>[TabletMode] Brak scripts.speedwalk:wyjdzSpecjalnym()\n")
    end
  end)
end


-- P_4_6 = F (wysyła komendę "f")
local fBtn = self.gui.buttons["P_4_6"]
if fBtn then
  fBtn:echo(htmlText("F"))
  fBtn:setClickCallback(function()
    send("f")
  end)
end


  -- kierunki (jak wcześniej)
  local function setDir(col, row, label, cmd)
    local cellName = ("P_%d_%d"):format(row, col)
    local b = self.gui.buttons[cellName]
    if not b then return end
    applyStyle(b.name, cssButton(true))
    b:echo(htmlText(label))
    if cmd and cmd ~= "" then
      b:setClickCallback(function() send(cmd) end)
    else
      b:setClickCallback(function() end)
    end
  end

  setDir(3, 3, "NW", "nw")
  setDir(4, 3, "N",  "n")
  setDir(5, 3, "NE", "ne")
  setDir(3, 4, "W",  "w")
  setDir(4, 4, "SP",  "sp")
  setDir(5, 4, "E",  "e")
  setDir(3, 5, "SW", "sw")
  setDir(4, 5, "S",  "s")
  setDir(5, 5, "SE", "se")
  setDir(4, 2, "UP", "u")
  setDir(4, 6, "DN", "d")
end

function TabletMode:destroyGUI()
  if self.gui.win and self.gui.win.hide then self.gui.win:hide() end
end

function TabletMode:on()
  self.enabled = true
  self:createGUI()
  cecho("\n<green>[TabletMode] ON\n")
end

function TabletMode:off()
  self.enabled = false
  stopPoll()
  self:destroyGUI()
  cecho("\n<red>[TabletMode] OFF\n")
end

-- PRESS
local function onPress(event, button, mx, my, win)
  if not TabletMode.enabled then return end
  button = tonumber(button) or 1
  mx = tonumber(mx); my = tonumber(my)
  if button ~= 1 then return end
  if not (mx and my) then mx, my = getMouse() end
  if not (mx and my) then return end

  if win == HEADER then
    local px, py = getPos(WINROOT)
    TabletMode.state.dragging = true
    TabletMode.state.resizing = false
    TabletMode.state.offsetX = mx - (px or 0)
    TabletMode.state.offsetY = my - (py or 0)
    headerSet("DRAG…")
    startPoll()
    return
  end

  if win == RESIZER then
    local w, h = getSize(WINROOT)
    TabletMode.state.resizing = true
    TabletMode.state.dragging = false
    TabletMode.state.startMouseX = mx
    TabletMode.state.startMouseY = my
    TabletMode.state.startW = w or PANEL_W
    TabletMode.state.startH = h or PANEL_H
    headerSet("RESIZE…")
    startPoll()
    return
  end
end

local function onRelease(event, button)
  button = tonumber(button) or 1
  if button ~= 1 then return end
  stopPoll()
end

TabletMode._eh_press = registerAnonymousEventHandler("sysWindowMousePressEvent", onPress)
TabletMode._eh_release = registerAnonymousEventHandler("sysMouseReleaseEvent", onRelease)

TabletMode.alias = tempAlias("^tablet (on|off|stop)$", function()
  local cmd = matches and matches[2] or ""
  if cmd == "on" then
    TabletMode:on()
  elseif cmd == "off" then
    TabletMode:off()
  else
    stopPoll()
    cecho("\n<yellow>[TabletMode] STOP\n")
  end
end)
  end,
}


end
