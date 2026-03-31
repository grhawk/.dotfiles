-- karabiner_profiles.lua
-- Helper to switch Karabiner profiles via CLI.

local M = {}
M.log = _G.log or {
    debug = function(_) end,
    info  = function(_) end,
    warn  = function(_) end,
    error = function(_) end,
}
M._lastProfile = nil

local KARABINER_CLI = "/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_cli"

function M.selectProfile(profileName)
    local cmd = string.format("%q --select-profile %q", KARABINER_CLI, profileName)
    M.log.debug("[karabiner_profiles] selecting profile: %s", profileName)
    local ok, out, _, rc = hs.execute(cmd)
    if ok then
        M._lastProfile = profileName
        M.log.info("[karabiner_profiles] switched to %s", profileName)
        return true
    else
        hs.alert.show("❌ Failed to switch Karabiner profile (rc=" .. tostring(rc) .. ")")
        M.log.warn("[karabiner_profiles] error switching profile (rc=%s, out=%s)", tostring(rc), tostring(out))
        return false
    end
end

function M.getLastProfile()
    return M._lastProfile
end

function M.ensureProfile(profileName)
    if M._lastProfile == profileName then
        M.log.debug("[karabiner_profiles] profile already active: %s", profileName)
        return false
    end

    return M.selectProfile(profileName)
end

return M
