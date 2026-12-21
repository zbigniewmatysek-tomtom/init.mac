-- alt + middle-click on a window -> popup menu to move it to another AeroSpace workspace

hs.autoLaunch(true)
require("hs.ipc")
hs.ipc.cliInstall("/opt/homebrew")

local aerospace = "/opt/homebrew/bin/aerospace"

local function windowUnderMouse()
  local pos = hs.mouse.absolutePosition()
  for _, win in ipairs(hs.window.orderedWindows()) do
    local f = win:frame()
    if pos.x >= f.x and pos.x <= f.x + f.w and pos.y >= f.y and pos.y <= f.y + f.h then
      return win
    end
  end
  return nil
end

local function workspaceApps()
  local apps = {}
  local out = hs.execute(aerospace .. " list-windows --monitor all --format '%{workspace}|%{app-name}'")
  for line in out:gmatch("[^\r\n]+") do
    local ws, app = line:match("^([^|]+)|(.+)$")
    if ws then
      apps[ws] = apps[ws] or {}
      if not hs.fnutils.contains(apps[ws], app) then
        table.insert(apps[ws], app)
      end
    end
  end
  return apps
end

local function workspaceList()
  local list, seen = {}, {}
  local out = hs.execute(aerospace .. " list-workspaces --monitor all --empty no")
  for ws in out:gmatch("[^\r\n]+") do
    if not seen[ws] then
      seen[ws] = true
      table.insert(list, ws)
    end
  end
  table.sort(list, function(a, b)
    local na, nb = tonumber(a), tonumber(b)
    if na and nb then return na < nb end
    if na then return true end
    if nb then return false end
    return a < b
  end)
  return list
end

local popup = hs.menubar.new(false)
local menuOpen = false

local function windowWorkspace(winId)
  local out = hs.execute(aerospace .. " list-windows --all --format '%{window-id}|%{workspace}'")
  for line in out:gmatch("[^\r\n]+") do
    local id, ws = line:match("^(%d+)|(.+)$")
    if tonumber(id) == winId then return ws end
  end
  return nil
end

local function showMoveMenu(win)
  local appName = win:application() and win:application():name() or "window"
  local currentWs = windowWorkspace(win:id())
  local items = {
    { title = 'Move "' .. appName .. '" to workspace:', disabled = true },
    { title = "-" },
  }
  local apps = workspaceApps()
  for _, ws in ipairs(workspaceList()) do
    if ws ~= currentWs then
      local title = ws
      if apps[ws] then
        title = ws .. "   —   " .. table.concat(apps[ws], ", ")
      end
      table.insert(items, {
        title = title,
        fn = function()
          hs.execute(string.format('%s move-node-to-workspace %s --window-id %d', aerospace, ws, win:id()))
          hs.execute('open -g "swiftbar://refreshplugin?name=aerospace"')
        end,
      })
    end
  end
  popup:setMenu(items)
  menuOpen = true
  popup:popupMenu(hs.mouse.absolutePosition())
  menuOpen = false
end

moveMenuTap = hs.eventtap.new({ hs.eventtap.event.types.otherMouseDown }, function(e)
  local btn = e:getProperty(hs.eventtap.event.properties.mouseEventButtonNumber)
  local altMiddle = btn == 2 and e:getFlags().alt
  local thumbButton = btn == 3 or btn == 4
  if not (altMiddle or thumbButton) then return false end
  if menuOpen then return false end
  local win = windowUnderMouse()
  if not win then return false end
  hs.timer.doAfter(0, function() showMoveMenu(win) end)
  return true
end)
moveMenuTap:start()

hs.notify.new({ title = "Hammerspoon", informativeText = "alt+middle-click workspace menu loaded" }):send()
