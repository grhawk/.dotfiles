hs.loadSpoon("EmmyLua")
hs.console.clearConsole()
local log = require("logger")
_G.log = log
hs.loadSpoon("ReloadConfiguration")
spoon.ReloadConfiguration:start()
spoon.ReloadConfiguration:bindHotkeys({ reloadConfiguration = { { "cmd", "alt", "ctrl" }, "R", message = "Reloading config" } })

hs.hotkey.bind({ "cmd", "alt", "ctrl", "shift" }, "P", function()
    local laptopScreen = "Built-in Retina Display"
    local ghostty = hs.application.launchOrFocus("Ghostty")
    local safari = hs.application.launchOrFocus("Safari")
    local windowLayout = {
        { "Safari",  nil, laptopScreen, hs.geometry.rect(0, 0.5, 0.5, 0.5), nil, nil },
        { "Mail",    nil, laptopScreen, hs.layout.right50,                  nil, nil },
        { "Ghostty", nil, laptopScreen, nil,                                nil, hs.geometry.rect(0, 48, 4000, 48) },
    }
    hs.layout.apply(windowLayout)
end)

--k = hs.hotkey.modal.new('cmd-shift', 'd')
--function k:entered() hs.alert.show('Entered mode\nasdasd') end

--function k:exited() hs.alert 'Exited mode' end
--
--k:bind('', 'escape', function() k:exit() end)
--k:bind('', 'J', 'Pressed J', function() print 'let the record show that J was pressed' end)


local windowcycle = require("windowCycle")

-- Bind ⌘ + Shift + Ctrl + Alt + Space
hs.hotkey.bind({ "cmd", "shift", "ctrl", "alt" }, "space", windowcycle.maximize)

-- Bind ⌘ + ⌥ + ⌃ + ⇧ + Z
hs.hotkey.bind({ "cmd", "alt", "ctrl", "shift" }, "z", windowcycle.undo)

-- Bind ⌘ + Ctrl + Shift + ⌥ + X
hs.hotkey.bind({ "cmd", "ctrl", "shift", "alt" }, "x", windowcycle.center)

-- Bind to ctrl+alt+↑ and ctrl+alt+↓
hs.hotkey.bind({ "ctrl", "alt", "cmd", "shift" }, "up", windowcycle.moveUp)
hs.hotkey.bind({ "ctrl", "alt", "cmd", "shift" }, "down", windowcycle.moveDown)

-- Bind to ctrl+alt+←
hs.hotkey.bind({ "ctrl", "alt", "cmd", "shift" }, "left", windowcycle.moveLeft)

-- Bind to ctrl+alt+→
hs.hotkey.bind({ "ctrl", "alt", "cmd", "shift" }, "right", windowcycle.moveRight)


-----------------------------------------------------------------
-- Manage Karabiner profile depending on the attached keyboard --
-----------------------------------------------------------------
local usb_config = {
    show_events_on_screen = false
}

Usb = require("usb_events") -- This is global to allow the usage of `hs.inspect(Usb.getLastEvent())` from the console.
local karabiner = require("karabiner_profiles")
local audio = require("audio_autoroute")
local reconciler = require("device_reconciler")
local wake_reconciler = nil
audio.log = log

Usb.log = log
karabiner.log = log
reconciler.log = log

-- Show events on screen
if usb_config["show_events_on_screen"] then
    Usb.onAny(function(e)
        hs.alert.show(string.format("%s: %s (%s)", e.eventType, e.productName or "?", e.vendorName or "?"))
    end)
end

-- Later, from the Hammerspoon console:
-- hs.inspect(Usb.getLastEvent())


--[[
Glorious Keyboard device:
{
  eventType = "added",
  productID = 25903,
  productName = "USB DEVICE",
  vendorID = 3141,
  vendorName = "SONiX"
}
]] --

local gloriousKeyboardPattern = {
    productID = 25903,
    productName = "USB DEVICE",
    vendorID = 3141,
    vendorName = "SONiX"
}


-- Audio routing
audio.addRoute({
    name = "Sony WH1000X M3",
    match = "WH-1000XM3",
    input = "WH-1000XM3",
    output = "WH-1000XM3",
    priority = 90,
})

audio.addRoute({
    name = "Plantronics Calisto 3200",
    match = "Plantronics Calisto 3200",
    input = "Plantronics Calisto 3200",
    output = "Plantronics Calisto 3200",
    priority = 80,
})

--- Fallback: MacBook everything
audio.setFallback{
    name   = "MacBook",
    input  = "MacBook Pro Microphone",
    output = "MacBook Pro Speakers",
}

reconciler.registerRule("karabiner_profile", function(_)
    if Usb.isAttached(gloriousKeyboardPattern) then
        return karabiner.ensureProfile("Glorious")
    end

    return karabiner.ensureProfile("CTRL")
end)

reconciler.registerRule("audio_route", function(_)
    return audio.reconcile("device_reconciler")
end)

Usb.onAny(function(e)
    reconciler.schedule("usb:" .. tostring(e.eventType), 1.0)
end)

audio.onEvent(function(event)
    reconciler.schedule("audio:" .. tostring(event), 1.0)
end)

wake_reconciler = hs.caffeinate.watcher.new(function(event)
    local wakeEvents = {
        [hs.caffeinate.watcher.systemDidWake] = "systemDidWake",
        [hs.caffeinate.watcher.screensDidWake] = "screensDidWake",
        [hs.caffeinate.watcher.screensDidUnlock] = "screensDidUnlock",
        [hs.caffeinate.watcher.sessionDidBecomeActive] = "sessionDidBecomeActive",
    }

    local reason = wakeEvents[event]
    if reason then
        log.info("[init] Wake event received: %s", reason)
        reconciler.schedule(reason, 2.0)
    end
end)
wake_reconciler:start()

Usb.start()
audio.start()
reconciler.schedule("startup", 1.5)

local quiet_hours_start = "20:00"
local quiet_hours_end = "17:30"
require("quiet_hours_sleep").start(quiet_hours_start, quiet_hours_end)
