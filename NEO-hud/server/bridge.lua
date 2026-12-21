Bridge = {}

local core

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

local function getPlayer(src)
    if Framework == 'qbox' then
        local ok, player = pcall(function() return exports.qbx_core:GetPlayer(src) end)
        return ok and player or nil
    end
    local c = getCore()
    if not c then return nil end
    if Framework == 'qbcore' then return c.Functions.GetPlayer(src) end
    if Framework == 'esx' then return c.GetPlayerFromId(src) end
    return nil
end

function Bridge.UsesMetadata()
    return Framework == 'qbcore' or Framework == 'qbox'
end

function Bridge.GetIdentifier(src)
    if Framework == 'esx' then
        local player = getPlayer(src)
        if player and player.identifier then return player.identifier end
    end
    for _, id in ipairs(GetPlayerIdentifiers(src)) do
        if id:sub(1, 8) == 'license:' then return id end
    end
    return nil
end

function Bridge.GetJob(src)
    local player = getPlayer(src)
    if not player then return nil end
    if Framework == 'esx' then
        return player.job and player.job.name or nil
    end
    local data = player.PlayerData
    return data and data.job and data.job.name or nil
end

function Bridge.GetMeta(src, key)
    local player = getPlayer(src)
    local data = player and player.PlayerData
    local meta = data and data.metadata
    return meta and meta[key] or nil
end

function Bridge.SetMeta(src, key, value)
    local player = getPlayer(src)
    if not player then return false end
    player.Functions.SetMetaData(key, value)
    return true
end
