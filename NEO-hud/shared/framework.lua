function ResourceStarted(name)
    local state = GetResourceState(name)
    return state == 'started' or state == 'starting'
end

local function detect()
    if ResourceStarted('qbx_core') then return 'qbox' end
    if ResourceStarted('qb-core') then return 'qbcore' end
    if ResourceStarted('es_extended') then return 'esx' end
    return 'standalone'
end

local valid = { qbcore = true, qbox = true, esx = true, standalone = true }
local selected = tostring(Config.Framework):lower()

Framework = valid[selected] and selected or detect()
