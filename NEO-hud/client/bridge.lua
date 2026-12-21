Bridge = {}

local core
local own = { hunger = 100, thirst = 100, stress = 0 }
local esxStatus = { hunger = 100, thirst = 100 }
local esxDead = false

local function getCore()
    if core then return core end
    local ok, obj = false, nil
    if Framework == 'qbcore' then
        ok, obj = pcall(function() return exports['qb-core']:GetCoreObject() end)
    elseif Framework == 'esx' then
        ok, obj = pcall(function() return exports['es_extended']:getSharedObject() end)
    end
    if ok and obj then core = obj end
    return core
end

local function playerData()
    if Framework == 'qbox' then
        local ok, data = pcall(function() return exports.qbx_core:GetPlayerData() end)
        return ok and data or nil
    end
    if Framework == 'qbcore' then
        local c = getCore()
        if c then
            local ok, data = pcall(c.Functions.GetPlayerData)
            return ok and data or nil
        end
    end
    return nil
end

local function num(v, default)
    return tonumber(v) or default
end

function Bridge.IsLoaded()
    if Framework == 'qbcore' or Framework == 'qbox' then
        return LocalPlayer.state.isLoggedIn == true
    end
    if Framework == 'esx' then
        local c = getCore()
        if not c then return false end
        local ok, loaded = pcall(c.IsPlayerLoaded)
        return ok and loaded == true
    end
    return NetworkIsSessionStarted()
end

function Bridge.GetNeeds()
    if Framework == 'qbcore' or Framework == 'qbox' then
        local data = playerData()
        local meta = data and data.metadata or {}
        return { hunger = num(meta.hunger, 100), thirst = num(meta.thirst, 100), stress = num(meta.stress, 0) }
    end
    if Framework == 'esx' then
        return { hunger = esxStatus.hunger, thirst = esxStatus.thirst, stress = own.stress }
    end
    return { hunger = own.hunger, thirst = own.thirst, stress = own.stress }
end

function Bridge.IsDead(ped)
    local state = LocalPlayer.state
    if IsEntityDead(ped) or state.isDead or state.dead or state.inlaststand or esxDead then
        return true
    end
    if Framework == 'qbcore' or Framework == 'qbox' then
        local data = playerData()
        local meta = data and data.metadata
        if meta and (meta.isdead or meta.inlaststand) then return true end
    end
    return false
end

RegisterNetEvent('NEO-hud:client:stats', function(hunger, thirst, stress)
    own.hunger, own.thirst, own.stress = hunger, thirst, stress
end)

RegisterNetEvent('hud:client:UpdateStress', function(value)
    own.stress = num(value, own.stress)
end)

AddEventHandler('esx_status:onTick', function(status)
    if type(status) ~= 'table' then return end
    for i = 1, #status do
        local s = status[i]
        if s.name == 'hunger' or s.name == 'thirst' then
            esxStatus[s.name] = num(s.percent, 100)
        end
    end
end)

AddEventHandler('esx:onPlayerDeath', function() esxDead = true end)
AddEventHandler('esx:onPlayerSpawn', function() esxDead = false end)
