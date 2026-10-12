local M = {}

local CHECK_INTERVAL_SECONDS = 60
local SLEEP_THROTTLE_SECONDS = 300
local SECONDS_PER_DAY = 24 * 60 * 60

local screensaver_active = false
local quiet_hours_enabled = false
local last_sleep_attempt = 0
local timers = {}
local watcher = nil
M.log = _G.log or {
    debug = function(_) end,
    info  = function(_) end,
    warn  = function(_) end,
    error = function(_) end,
}

local function parse_time_string(time_str)
    local hour, min = time_str:match("^(%d%d?):(%d%d)$")
    if not hour or not min then
        error("invalid time format, expected HH:MM")
    end
    return tonumber(hour), tonumber(min)
end

local function minutes_from(hour, min)
    return hour * 60 + min
end

local function screensaver_is_active()
    local props = hs.caffeinate.sessionProperties()
    log.debug("Caffeinate properties: %s", hs.inspect(props))
    if props and props.CGSSessionScreenIsLocked ~= nil then
        return props.CGSSessionScreenIsLocked
    end
    return screensaver_active
end

local function maybe_sleep(reason)
    log.debug("maybe_sleep")
    local screensaver_active_now = screensaver_is_active()
    log.debug("is screensaver active: %s", screensaver_active_now)
    if not quiet_hours_enabled or not screensaver_active_now then
        return
    end
    local now = hs.timer.secondsSinceEpoch()
    log.debug("now: %s - last_sleep_attempt: %s", now, last_sleep_attempt)
    if now - last_sleep_attempt < SLEEP_THROTTLE_SECONDS then
        return
    end
    last_sleep_attempt = now
    log.info("Quiet hours: sleeping due to screensaver (" .. reason .. ")")
    hs.caffeinate.systemSleep()
end

local function stop_timer(name)
    local timer = timers[name]
    if timer then
        timer:stop()
        timers[name] = nil
    end
end

local function stop_all_timers()
    for name, timer in pairs(timers) do
        timer:stop()
        timers[name] = nil
    end
end

local function seconds_until_next_occurrence(target_minutes)
    local now = os.date("*t")
    local target = {
        year = now.year,
        month = now.month,
        day = now.day,
        hour = math.floor(target_minutes / 60),
        min = target_minutes % 60,
        sec = 0,
        isdst = now.isdst,
    }
    local now_seconds = os.time(now)
    local target_seconds = os.time(target)

    if target_seconds <= now_seconds then
        target_seconds = target_seconds + SECONDS_PER_DAY
    end

    return target_seconds - now_seconds
end

function M.start(start_time, end_time)
    local start_hour, start_min = parse_time_string(start_time)
    local end_hour, end_min = parse_time_string(end_time)
    local start_minutes = minutes_from(start_hour, start_min)
    local end_minutes = minutes_from(end_hour, end_min)
    local periodic_running = false

    local function is_quiet_hours()
        local now = os.date("*t")
        local minutes = minutes_from(now.hour, now.min)
        if start_minutes == end_minutes then
            return true
        end
        if start_minutes < end_minutes then
            return minutes >= start_minutes and minutes < end_minutes
        end
        return minutes >= start_minutes or minutes < end_minutes
    end

    local function next_transition()
        if start_minutes == end_minutes then
            return nil, nil
        end

        if is_quiet_hours() then
            return seconds_until_next_occurrence(end_minutes), "quiet hours end"
        end

        return seconds_until_next_occurrence(start_minutes), "quiet hours start"
    end

    local function start_periodic_checks()
        if periodic_running then
            return
        end
        timers.periodic = hs.timer.doEvery(CHECK_INTERVAL_SECONDS, function()
            maybe_sleep("periodic check")
        end)
        periodic_running = true
        log.debug("Started periodic quiet-hours checks every %ss", CHECK_INTERVAL_SECONDS)
    end

    local function stop_periodic_checks()
        stop_timer("periodic")
        periodic_running = false
    end

    local set_quiet_hours_enabled

    local function schedule_next_transition()
        stop_timer("transition")

        local seconds_until_transition, reason = next_transition()
        if not seconds_until_transition then
            return
        end

        log.debug("Next quiet-hours transition (%s) in %ss", reason, seconds_until_transition)
        timers.transition = hs.timer.doAfter(seconds_until_transition, function()
            local enabled = is_quiet_hours()
            set_quiet_hours_enabled(enabled, reason)
            schedule_next_transition()
        end)
    end

    set_quiet_hours_enabled = function(enabled, reason)
        quiet_hours_enabled = enabled
        if enabled then
            start_periodic_checks()
            maybe_sleep(reason or "quiet hours start")
        else
            stop_periodic_checks()
        end
    end

    stop_all_timers()
    if watcher then
        watcher:stop()
        watcher = nil
    end

    quiet_hours_enabled = is_quiet_hours()

    watcher = hs.caffeinate.watcher.new(function(event)
        if event == hs.caffeinate.watcher.screensaverDidStart then
            screensaver_active = true
            maybe_sleep("screensaver started")
        elseif event == hs.caffeinate.watcher.screensaverDidStop
            or event == hs.caffeinate.watcher.screensaverWillStop then
            screensaver_active = false
        elseif event == hs.caffeinate.watcher.systemDidWake
            or event == hs.caffeinate.watcher.sessionDidBecomeActive then
            set_quiet_hours_enabled(is_quiet_hours(), "state refresh")
            schedule_next_transition()
        end
    end)
    watcher:start()

    set_quiet_hours_enabled(quiet_hours_enabled, "startup")
    schedule_next_transition()
end

return M
