-- device_reconciler.lua
-- Debounced, idempotent reconciliation for device-dependent automations.

local M = {}

M.log = _G.log or {
    debug = function(_) end,
    info  = function(_) end,
    warn  = function(_) end,
    error = function(_) end,
}

M._rules = {}
M._timer = nil
M._running = false
M._rerunRequested = false
M._lastReason = nil

local function clearTimer()
    if M._timer then
        M._timer:stop()
        M._timer = nil
    end
end

function M.registerRule(name, fn)
    assert(type(name) == "string" and name ~= "", "rule 'name' is required")
    assert(type(fn) == "function", "rule 'fn' must be a function")

    table.insert(M._rules, { name = name, fn = fn })
    M.log.info("[device_reconciler] Registered rule '%s'", name)
end

function M.schedule(reason, delaySeconds)
    local delay = delaySeconds or 0
    M._lastReason = reason or "unknown"

    clearTimer()
    M.log.debug("[device_reconciler] Scheduling reconciliation in %.2fs (%s)", delay, M._lastReason)
    M._timer = hs.timer.doAfter(delay, function()
        M._timer = nil
        M.run(M._lastReason)
    end)
end

function M.run(reason)
    local runReason = reason or M._lastReason or "manual"

    if M._running then
        M._rerunRequested = true
        M.log.debug("[device_reconciler] Reconciliation already running; queueing rerun (%s)", runReason)
        return
    end

    clearTimer()

    M._running = true
    M._lastReason = runReason
    M.log.info("[device_reconciler] Starting reconciliation (%s)", runReason)

    for _, rule in ipairs(M._rules) do
        M.log.debug("[device_reconciler] Running rule '%s'", rule.name)
        local ok, changedOrErr = xpcall(function()
            return rule.fn({
                reason = runReason,
                lastReason = M._lastReason,
            })
        end, debug.traceback)

        if ok then
            if changedOrErr then
                M.log.info("[device_reconciler] Rule '%s' changed state", rule.name)
            else
                M.log.debug("[device_reconciler] Rule '%s' already satisfied", rule.name)
            end
        else
            M.log.error("[device_reconciler] Rule '%s' failed: %s", rule.name, changedOrErr)
        end
    end

    M._running = false
    M.log.info("[device_reconciler] Completed reconciliation (%s)", runReason)

    if M._rerunRequested then
        M._rerunRequested = false
        M.log.debug("[device_reconciler] Scheduling deferred rerun")
        M.schedule("rerun:" .. runReason, 0.1)
    end
end

return M
