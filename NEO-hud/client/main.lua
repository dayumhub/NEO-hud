local visible = true
local fitbit = false
local devMode = false
local seatBelt = false
local beltLoop = false
local harness = false
local pursuitMode = 0
local radioActive = false
local mapLoaded = false
local mapLoading = false
local loaded = false
local fuelResource = nil
local needs = { hunger = 100, thirst = 100, stress = 0 }

local fuelResources = { legacyfuel = 'LegacyFuel', psfuel = 'ps-fuel', lcfuel = 'lc_fuel' }
local fuelOrder = { 'LegacyFuel', 'ps-fuel', 'lc_fuel' }
local noBeltClasses = { [8] = true, [13] = true, [14] = true, [15] = true, [16] = true, [21] = true }

local function round(v) return math.floor(v + 0.5) end
local function clamp(v) return math.max(0, math.min(100, v)) end

local function contains(list, value)
    for i = 1, #list do
        if list[i] == value then return true end
    end
    return false
end

local function speedOf(vehicle)
    return GetEntitySpeed(vehicle) * (Config.SpeedUnit == 'kmh' and 3.6 or 2.23694)
end

local function notify(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, false)
end

local function resolveFuel()
    local key = (tostring(Config.Fuel):lower():gsub('[%-_]', ''))
    if key == 'auto' then
        for i = 1, #fuelOrder do
            if ResourceStarted(fuelOrder[i]) then return fuelOrder[i] end
        end
        return nil
    end
    return fuelResources[key]
end

local function getFuel(vehicle)
    if fuelResource then
        local ok, value = pcall(function() return exports[fuelResource]:GetFuel(vehicle) end)
        if ok and tonumber(value) then return tonumber(value) end
    end
    local state = Entity(vehicle).state.fuel
    if tonumber(state) then return tonumber(state) end
    return GetVehicleFuelLevel(vehicle)
end

local function loadMap()
    if mapLoading then return end
    mapLoading = true

    local default = 1920 / 1080
    local x, y = GetActiveScreenResolution()
    local ratio = x / y
    local offset = 0.0
    if ratio > default then
        offset = ((default - ratio) / 3.6) - 0.008
    end

    RequestStreamedTextureDict('squaremap', false)
    local timeout = GetGameTimer() + 5000
    while not HasStreamedTextureDictLoaded('squaremap') and GetGameTimer() < timeout do
        Wait(10)
    end

    SetMinimapClipType(0)
    AddReplaceTexture('platform:/textures/graphics', 'radarmasksm', 'squaremap', 'radarmasksm')
    AddReplaceTexture('platform:/textures/graphics', 'radarmask1g', 'squaremap', 'radarmasksm')
    SetMinimapComponentPosition('minimap', 'L', 'B', 0.0 + offset, -0.047, 0.1638, 0.183)
    SetMinimapComponentPosition('minimap_mask', 'L', 'B', 0.0 + offset, 0.0, 0.128, 0.20)
    SetMinimapComponentPosition('minimap_blur', 'L', 'B', -0.014 + offset, 0.015, 0.262, 0.300)
    SetBlipAlpha(GetNorthRadarBlip(), 0)
    SetRadarBigmapEnabled(true, false)
    Wait(50)
    SetRadarBigmapEnabled(false, false)

    local scaleform = RequestScaleformMovie('minimap')
    local limit = GetGameTimer() + 5000
    while not HasScaleformMovieLoaded(scaleform) and GetGameTimer() < limit do
        Wait(10)
    end
    if HasScaleformMovieLoaded(scaleform) then
        BeginScaleformMovieMethod(scaleform, 'SETUP_HEALTH_ARMOUR')
        ScaleformMovieMethodAddParamInt(3)
        EndScaleformMovieMethod()
    end

    mapLoaded = true
    mapLoading = false
end

local function setVisible(state)
    visible = state and true or false
    if not visible then
        DisplayRadar(false)
        SendNUIMessage({ action = 'UpdateInfo', Display = false })
    end
end

exports('Hide', setVisible)
exports('SetHudVisible', setVisible)

RegisterCommand(Config.HudCommand, function() setVisible(not visible) end, false)
RegisterNetEvent('TriggerLoadMap', function() CreateThread(loadMap) end)
AddEventHandler('playerSpawned', function() CreateThread(loadMap) end)
RegisterNetEvent('NEO-hud:client:changefitbit', function() fitbit = not fitbit end)
RegisterNetEvent('NEO-hud:client:toggleDev', function() devMode = not devMode end)
RegisterNetEvent('qb-admin:client:ToggleDevmode', function() devMode = not devMode end)

local function setSeatbelt(state)
    seatBelt = state and true or false
    SetPedConfigFlag(PlayerPedId(), 32, not seatBelt)
    SendNUIMessage({ action = 'SeatBelt', SeatBelt = seatBelt })
end

local function toggleSeatbelt()
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then return end
    if noBeltClasses[GetVehicleClass(GetVehiclePedIsIn(ped, false))] then return end
    setSeatbelt(not seatBelt)
    PlaySoundFrontend(-1, 'SELECT', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)

    if seatBelt and not beltLoop then
        beltLoop = true
        CreateThread(function()
            while seatBelt do
                DisableControlAction(0, 75, true)
                Wait(0)
            end
            beltLoop = false
        end)
    end
end

RegisterCommand('seatbelt', toggleSeatbelt, false)
RegisterKeyMapping('seatbelt', 'Toggle seatbelt', 'keyboard', Config.SeatbeltKey)
RegisterNetEvent('seatbelt:client:ToggleSeatbelt', toggleSeatbelt)

exports('IsSeatbeltOn', function() return seatBelt end)
exports('SetHarness', function(state) harness = state and true or false end)
exports('SetPursuitMode', function(value) pursuitMode = tonumber(value) or 0 end)

AddEventHandler('NEO-hud::Client:vehicleModeChanged', function(mode)
    local modes = { B = 50, A = 75, S = 100 }
    pursuitMode = modes[mode] or 0
end)

RegisterNetEvent('hud:client:UpdateNitrous', function(_, level, active)
    SendNUIMessage({ action = 'UpdateNitrous', NitroLevel = level, NitroActive = active })
end)

AddEventHandler('pma-voice:setTalkingMode', function(range)
    SendNUIMessage({ action = 'UpdateVoiceRange', VoiceRange = range })
end)

AddEventHandler('pma-voice:radioActive', function(state)
    radioActive = state and true or false
end)

exports('UpdateVoice', function(data)
    SendNUIMessage({ action = 'UpdateVoice', VoiceActivity = data })
end)

CreateThread(function()
    local lastTalk, lastRange
    while true do
        local talking = NetworkIsPlayerTalking(PlayerId()) and true or false
        local key = tostring(talking) .. tostring(radioActive)
        if key ~= lastTalk then
            lastTalk = key
            SendNUIMessage({ action = 'UpdateVoice', VoiceActivity = { talking = talking, usingRadio = radioActive } })
        end
        local proximity = LocalPlayer.state.proximity
        local range = type(proximity) == 'table' and proximity.index or nil
        if range and range ~= lastRange then
            lastRange = range
            SendNUIMessage({ action = 'UpdateVoiceRange', VoiceRange = range })
        end
        Wait(200)
    end
end)

CreateThread(function()
    local was = false
    while true do
        loaded = Bridge.IsLoaded()
        if loaded and not was then
            TriggerServerEvent('NEO-hud:server:requestStats')
            CreateThread(loadMap)
        end
        was = loaded
        Wait(500)
    end
end)

CreateThread(function()
    while true do
        if loaded then
            needs = Bridge.GetNeeds()
        end

        if loaded and visible and not IsPauseMenuActive() then
            local ped, id = PlayerPedId(), PlayerId()
            local dead = Bridge.IsDead(ped)
            local health = (GetEntityHealth(ped) - 100) / math.max(1, GetEntityMaxHealth(ped) - 100) * 100
            local oxygen
            if IsPedSwimmingUnderWater(ped) then
                oxygen = GetPlayerUnderwaterTimeRemaining(id) * 10
            else
                oxygen = 100 - GetPlayerSprintStaminaRemaining(id)
            end
            local weapon = GetSelectedPedWeapon(ped)

            SendNUIMessage({
                action = 'UpdateInfo',
                Display = true,
                Health = dead and 100 or round(clamp(health)),
                Armor = GetPedArmour(ped),
                Hunger = round(clamp(needs.hunger)),
                Thirst = round(clamp(needs.thirst)),
                Stress = round(clamp(needs.stress)),
                Oxygen = round(clamp(oxygen)),
                SelectWeapon = weapon ~= `WEAPON_UNARMED` and not contains(Config.WhitelistedWeaponArmed, weapon),
                Parachute = GetPedParachuteState(ped),
                DevMode = devMode,
                Dead = dead
            })
            Wait(300)
        else
            SendNUIMessage({ action = 'UpdateInfo', Display = false })
            Wait(500)
        end
    end
end)

CreateThread(function()
    local lowFuelAt = 0
    local lastVehicle = 0
    local lastRadar = nil
    while true do
        local sleep = 500
        local ped = PlayerPedId()
        local vehicle = GetVehiclePedIsIn(ped, false)
        local inVehicle = vehicle ~= 0
        local show = loaded and visible and inVehicle and not IsPauseMenuActive()
            and (Config.PassengerSpeedo or GetPedInVehicleSeat(vehicle, -1) == ped)

        if vehicle ~= lastVehicle then
            lastVehicle = vehicle
            if inVehicle then fuelResource = resolveFuel() end
        end

        if not inVehicle and (seatBelt or harness) then
            harness = false
            setSeatbelt(false)
        end

        if mapLoaded then
            local radar = loaded and visible and (inVehicle or fitbit)
            if radar ~= lastRadar then
                lastRadar = radar
                DisplayRadar(radar)
            end
        end

        if show then
            sleep = 60
            local speed = round(speedOf(vehicle))
            local gear = GetVehicleCurrentGear(vehicle)
            if GetEntitySpeedVector(vehicle, true).y < -0.5 then
                gear = 'R'
            elseif speed == 0 then
                gear = 'N'
            end
            local fuel = math.floor(clamp(getFuel(vehicle)))
            local _, lights = GetVehicleLightsState(vehicle)

            SendNUIMessage({
                action = 'Speedometer',
                opacity = 1,
                EngineSpeed = GetVehicleCurrentRpm(vehicle),
                Speed = speed,
                Gear = gear,
                Fuel = fuel,
                Light = lights,
                Damage = clamp(GetVehicleEngineHealth(vehicle) / 10),
                HasBelt = not noBeltClasses[GetVehicleClass(vehicle)],
                Harness = harness,
                Pursuit = { Has = pursuitMode > 0, Mode = pursuitMode }
            })

            if Config.LowFuel > 0 and fuel <= Config.LowFuel and GetVehicleClass(vehicle) ~= 13
                and GetGameTimer() > lowFuelAt then
                lowFuelAt = GetGameTimer() + 60000
                PlaySoundFrontend(-1, 'Beep_Red', 'DLC_HEIST_HACKING_SNAKE_SOUNDS', true)
                notify(Config.Locale.LowFuel)
            end
        else
            SendNUIMessage({ action = 'Speedometer', opacity = 0 })
        end

        Wait(sleep)
    end
end)

CreateThread(function()
    while true do
        Wait(10000)
        local damage = Config.Needs.Damage
        if Framework == 'standalone' and loaded and damage > 0 and (needs.hunger <= 0 or needs.thirst <= 0) then
            local ped = PlayerPedId()
            if not Bridge.IsDead(ped) then
                local health = GetEntityHealth(ped)
                if health > 110 then
                    SetEntityHealth(ped, math.max(110, health - damage))
                end
            end
        end
    end
end)

CreateThread(function()
    while true do
        Wait(10000)
        if loaded then
            local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
            if vehicle ~= 0 and Config.VehClassStress[GetVehicleClass(vehicle)] then
                local limit = seatBelt and Config.MinimumSpeed or Config.MinimumSpeedUnbuckled
                if speedOf(vehicle) >= limit then
                    TriggerServerEvent('hud:server:GainStress', math.random(1, 3))
                end
            end
        end
    end
end)

CreateThread(function()
    while true do
        local sleep = 500
        if loaded then
            local ped = PlayerPedId()
            local weapon = GetSelectedPedWeapon(ped)
            if weapon ~= `WEAPON_UNARMED` then
                sleep = 0
                if IsPedShooting(ped) and not contains(Config.WhitelistedWeaponStress, weapon) then
                    if math.random() < Config.StressChance then
                        TriggerServerEvent('hud:server:GainStress', math.random(1, 3))
                    end
                    sleep = 100
                end
            end
        else
            sleep = 1000
        end
        Wait(sleep)
    end
end)

local function effectFor(stress)
    for _, e in ipairs(Config.StressEffects) do
        if stress >= e[1] then return e[2], math.random(e[3], e[4]) end
    end
    return 1500, 60000
end

local function blur(ms)
    TriggerScreenblurFadeIn(1000.0)
    Wait(ms)
    TriggerScreenblurFadeOut(1000.0)
end

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        if loaded and needs.stress >= Config.MinimumStress and not Bridge.IsDead(ped) then
            local duration, interval = effectFor(needs.stress)
            blur(duration)
            if needs.stress >= 100 then
                local repeats = math.random(2, 4)
                ped = PlayerPedId()
                if not IsPedRagdoll(ped) and IsPedOnFoot(ped) and not IsPedSwimming(ped) then
                    local f = GetEntityForwardVector(ped)
                    SetPedToRagdollWithFall(ped, repeats * 1750, repeats * 1750, 1, f.x, f.y, f.z, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
                end
                Wait(1000)
                for _ = 1, repeats do
                    Wait(750)
                    DoScreenFadeOut(200)
                    Wait(1000)
                    DoScreenFadeIn(200)
                    blur(duration)
                end
            end
            Wait(interval)
        else
            Wait(1000)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    DisplayRadar(true)
    TriggerScreenblurFadeOut(0.0)
    SetPedConfigFlag(PlayerPedId(), 32, true)
end)
