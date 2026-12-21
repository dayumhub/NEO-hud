local store = {}
local cooldown = {}
local ownNeeds = Framework == 'standalone'
local valid = { hunger = true, thirst = true, stress = true }

local function clamp(v)
    return math.max(0.0, math.min(100.0, (tonumber(v) or 0) + 0.0))
end

local function ensure(src)
    if not GetPlayerName(src) then return nil end
    if store[src] then return store[src] end
    local id = Bridge.GetIdentifier(src)
    local raw = id and GetResourceKvpString('stats:' .. id)
    local saved = raw and json.decode(raw) or {}
    store[src] = {
        id = id,
        hunger = clamp(saved.hunger or 100),
        thirst = clamp(saved.thirst or 100),
        stress = clamp(saved.stress or 0)
    }
    return store[src]
end

local function save(entry)
    if entry and entry.id then
        SetResourceKvp('stats:' .. entry.id, json.encode({
            hunger = entry.hunger, thirst = entry.thirst, stress = entry.stress
        }))
    end
end

local function sync(src)
    if Bridge.UsesMetadata() then return end
    local entry = ensure(src)
    if entry then
        TriggerClientEvent('NEO-hud:client:stats', src, entry.hunger, entry.thirst, entry.stress)
    end
end

local function getStat(src, key)
    src = tonumber(src)
    if not src or not valid[key] then return nil end
    if Bridge.UsesMetadata() then
        return tonumber(Bridge.GetMeta(src, key)) or 0
    end
    if key == 'stress' or ownNeeds then
        local entry = ensure(src)
        return entry and entry[key] or nil
    end
    return nil
end

local function setStat(src, key, value)
    src = tonumber(src)
    if not src or not valid[key] or not GetPlayerName(src) then return false end
    value = clamp(value)
    if Bridge.UsesMetadata() then
        return Bridge.SetMeta(src, key, value)
    end
    if key == 'stress' or ownNeeds then
        local entry = ensure(src)
        if not entry then return false end
        entry[key] = value
        sync(src)
        return true
    end
    TriggerClientEvent('esx_status:set', src, key, math.floor(value * 10000))
    return true
end

local function addStat(src, key, amount)
    src = tonumber(src)
    amount = tonumber(amount) or 0
    if not src or not valid[key] or not GetPlayerName(src) then return false end
    if Framework == 'esx' and key ~= 'stress' then
        TriggerClientEvent(amount >= 0 and 'esx_status:add' or 'esx_status:remove', src, key, math.floor(math.abs(amount) * 10000))
        return true
    end
    local current = getStat(src, key)
    if current == nil then return false end
    return setStat(src, key, current + amount)
end

exports('GetStats', function(src)
    return { hunger = getStat(src, 'hunger'), thirst = getStat(src, 'thirst'), stress = getStat(src, 'stress') }
end)
exports('SetStat', setStat)
exports('AddHunger', function(src, v) return addStat(src, 'hunger', v) end)
exports('AddThirst', function(src, v) return addStat(src, 'thirst', v) end)
exports('AddStress', function(src, v) return addStat(src, 'stress', v) end)
exports('RelieveStress', function(src, v) return addStat(src, 'stress', -math.abs(tonumber(v) or 0)) end)

RegisterNetEvent('NEO-hud:server:requestStats', function()
    sync(source)
end)

local function stressBlocked(src)
    if IsPlayerAceAllowed(src, Config.NoStressAce) then return true end
    if #Config.NoStressJobs > 0 then
        local job = Bridge.GetJob(src)
        for i = 1, #Config.NoStressJobs do
            if Config.NoStressJobs[i] == job then return true end
        end
    end
    return false
end

RegisterNetEvent('hud:server:GainStress', function(amount)
    local src = source
    amount = math.floor(tonumber(amount) or 0)
    if amount < 1 or amount > 3 then return end
    local now = GetGameTimer()
    if cooldown[src] and now - cooldown[src] < 90 then return end
    cooldown[src] = now
    if stressBlocked(src) then return end
    addStat(src, 'stress', amount)
end)

RegisterNetEvent('hud:server:RelieveStress', function(amount)
    local src = source
    if not Config.AllowClientRelief then return end
    amount = math.floor(tonumber(amount) or 0)
    if amount < 1 or amount > 50 then return end
    addStat(src, 'stress', -amount)
end)

AddEventHandler('playerDropped', function()
    local src = source
    save(store[src])
    store[src], cooldown[src] = nil, nil
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, entry in pairs(store) do save(entry) end
end)

CreateThread(function()
    while true do
        Wait(Config.Needs.Tick * 1000)
        for _, id in ipairs(GetPlayers()) do
            local src = tonumber(id)
            if ownNeeds then
                addStat(src, 'hunger', -Config.Needs.Hunger)
                addStat(src, 'thirst', -Config.Needs.Thirst)
            end
            if Config.Needs.StressDecay > 0 and (getStat(src, 'stress') or 0) > 0 then
                addStat(src, 'stress', -Config.Needs.StressDecay)
            end
        end
    end
end)

CreateThread(function()
    while true do
        Wait(Config.Needs.SaveEvery * 60000)
        for _, entry in pairs(store) do save(entry) end
    end
end)

local function reply(src, msg)
    if src == 0 then
        print(msg)
    else
        TriggerClientEvent('chat:addMessage', src, { args = { 'HUD', msg } })
    end
end

RegisterCommand('sethud', function(src, args)
    local target, key, value = tonumber(args[1]), args[2], tonumber(args[3])
    if target and value and setStat(target, key, value) then
        reply(src, ('%s of %d set to %d'):format(key, target, math.floor(clamp(value))))
    else
        reply(src, 'Usage: /sethud [id] [hunger|thirst|stress] [0-100]')
    end
end, true)

RegisterCommand('huddev', function(src)
    if src > 0 then TriggerClientEvent('NEO-hud:client:toggleDev', src) end
end, true)
