-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /2026-02-21#20-32-00/efekty
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.script{
  path = "/2026-02-21#20-32-00/efekty/TabletPanel",
  name = "TabletPanel",
  active = true,
  code = function()
-- ===== TABLET MODE: DRAGGABLE PANEL + 6x6 GRID =====

TabletMode = TabletMode or {}
TabletMode.enabled = TabletMode.enabled or false
TabletMode.gui = TabletMode.gui or {}

local function pctForCell(col, row)
  -- siatka 6x6: co 16% + margines 2%
  local x = ((col - 1) * 16 + 2) .. "%"
  local y = ((row - 1) * 16 + 2) .. "%"
  return x, y
end

local function btnStyle(isDir)
  -- Białe przyciski, czarny tekst, duże
  -- delikatnie inny obrys dla kierunków
  if isDir then
    return [[
      background-color: rgba(255,255,255,230);
      border: 4px solid rgba(0,0,0,170);
      border-radius: 16px;
      font-size: 44px;
      font-weight: bold;
      qproperty-alignment: 'AlignCenter';
      color: black;
    ]]
  else
    return [[
      background-color: rgba(255,255,255,200);
      border: 2px solid rgba(0,0,0,110);
      border-radius: 14px;
      font-size: 32px;
      font-weight: bold;
      qproperty-alignment: 'AlignCenter';
      color: black;
    ]]
  end
end

function TabletMode:createGUI()
  if self.gui.panel then
    self.gui.panel:show()
    return
  end

  -- PRZESUWALNY PANEL (cały)
  self.gui.panel = Geyser.Container:new({
    name = "TabletPanelRoot",
    x = "10%",
    y = "15%",
    width = "65%",
    height = "70%",
    drag = true, -- <<< przesuwasz CAŁY panel
  })

  -- Tło błękitne, lekko transparentne
  self.gui.panel:setStyleSheet([[
    background-color: rgba(120,180,255,110);
    border: 3px solid rgba(0,0,0,120);
    border-radius: 22px;
  ]])

  self.gui.buttons = {}

  local function makeButton(name, col, row, label, command, isDir)
    local x, y = pctForCell(col, row)
    local b = Geyser.Label:new({
      name = name,
      x = x, y = y,
      width = "14%",
      height = "14%",
    }, self.gui.panel)

    b:setStyleSheet(btnStyle(isDir))
    b:echo(label or "")

    if command and command ~= "" then
      b:setClickCallback(function()
        send(command)
      end)
    end

    self.gui.buttons[name] = b
  end

  -- 36 placeholderów (puste, nic nie robią)
  for r = 1, 6 do
    for c = 1, 6 do
      makeButton(("P_%d_%d"):format(r, c), c, r, "", "", false)
    end
  end

  -- RÓŻA WIATRÓW w centrum
  -- przyjmujemy centrum wokół (4,4), a kierunki w sąsiednich komórkach
  -- N/S/E/W + diagonale + UP/DOWN wyżej/niżej w osi
  local dirs = {
    {name="DIR_NW", col=3, row=3, label="NW", cmd="nw"},
    {name="DIR_N",  col=4, row=3, label="N",  cmd="n"},
    {name="DIR_NE", col=5, row=3, label="NE", cmd="ne"},

    {name="DIR_W",  col=3, row=4, label="W",  cmd="w"},
    {name="DIR_E",  col=5, row=4, label="E",  cmd="e"},

    {name="DIR_SW", col=3, row=5, label="SW", cmd="sw"},
    {name="DIR_S",  col=4, row=5, label="S",  cmd="s"},
    {name="DIR_SE", col=5, row=5, label="SE", cmd="se"},

    -- UP nad różą, DOWN pod różą
    {name="DIR_UP",   col=4, row=2, label="UP",   cmd="up"},
    {name="DIR_DOWN", col=4, row=6, label="DN",   cmd="down"},
  }

  for _, d in ipairs(dirs) do
    makeButton(d.name, d.col, d.row, d.label, d.cmd, true)
  end

  -- opcjonalnie: środek jako "•" (placeholder)
  makeButton("DIR_CENTER", 4, 4, "•", "", true)
end

function TabletMode:destroyGUI()
  if self.gui.panel then
    self.gui.panel:hide()
  end
end

function TabletMode:on()
  self.enabled = true
  self:createGUI()
  cecho("\n<green>[TabletMode] ON\n")
end

function TabletMode:off()
  self.enabled = false
  self:destroyGUI()
  cecho("\n<red>[TabletMode] OFF\n")
end

-- Alias: tablet on/off
if not TabletMode.alias then
  TabletMode.alias = tempAlias("^tablet (on|off)$", function(m)
    if m[2] == "on" then
      TabletMode:on()
    else
      TabletMode:off()
    end
  end)
end
  end,
}


end
