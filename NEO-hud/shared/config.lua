Config = {}

-- Framework: 'auto', 'qbcore', 'qbox', 'esx', 'standalone'
Config.Framework = 'auto'

-- Fuel script: 'auto', 'LegacyFuel', 'ps-fuel', 'lc_fuel', 'native'
Config.Fuel = 'auto'

-- Command to show/hide the HUD
Config.HudCommand = 'hud'
-- Default seatbelt key (players can change it in GTA keybinds)
Config.SeatbeltKey = 'B'
-- Speed unit: 'mph' or 'kmh'
Config.SpeedUnit = 'mph'
-- Show the speedometer to passengers too
Config.PassengerSpeedo = true
-- Low fuel warning percent (0 = off)
Config.LowFuel = 20

Config.Locale = {
    LowFuel = '~r~Low fuel!'
}

-- Needs system (hunger/thirst only used in standalone, stress used in esx and standalone)
Config.Needs = {
    Tick = 60,          -- seconds between updates
    Hunger = 1.0,       -- hunger lost per tick
    Thirst = 1.5,       -- thirst lost per tick
    StressDecay = 0.5,  -- stress lost per tick
    Damage = 2,         -- health lost every 10s at 0 hunger/thirst (standalone only, 0 = off)
    SaveEvery = 5       -- save to database every X minutes
}

-- Stress
Config.StressChance = 0.1               -- chance to gain stress while shooting (0 to 1)
Config.MinimumStress = 35               -- screen effects start at this stress
Config.MinimumSpeedUnbuckled = 100      -- speed that gives stress without seatbelt
Config.MinimumSpeed = 130               -- speed that gives stress with seatbelt
Config.NoStressAce = 'NEO-hud.nostress' -- ace permission that disables stress
Config.NoStressJobs = {}                -- jobs that never gain stress, example: { 'police' }
Config.AllowClientRelief = true         -- allow old hud:server:RelieveStress event

-- Weapons that do not show the armed icon
Config.WhitelistedWeaponArmed = {
    `weapon_petrolcan`, `weapon_hazardcan`, `weapon_fireextinguisher`,
    `weapon_dagger`, `weapon_bat`, `weapon_bottle`, `weapon_crowbar`, `weapon_flashlight`,
    `weapon_golfclub`, `weapon_hammer`, `weapon_hatchet`, `weapon_knuckle`, `weapon_knife`,
    `weapon_machete`, `weapon_switchblade`, `weapon_nightstick`, `weapon_wrench`,
    `weapon_battleaxe`, `weapon_poolcue`, `weapon_briefcase`, `weapon_briefcase_02`,
    `weapon_garbagebag`, `weapon_handcuffs`, `weapon_bread`, `weapon_stone_hatchet`,
    `weapon_grenade`, `weapon_bzgas`, `weapon_molotov`, `weapon_stickybomb`, `weapon_proxmine`,
    `weapon_snowball`, `weapon_pipebomb`, `weapon_ball`, `weapon_smokegrenade`, `weapon_flare`
}

-- Weapons that do not give stress when shooting
Config.WhitelistedWeaponStress = {
    `weapon_petrolcan`, `weapon_hazardcan`, `weapon_fireextinguisher`
}

-- { minimum stress, blur time ms, min wait ms, max wait ms } (highest first)
Config.StressEffects = {
    { 90, 3000, 15000, 20000 },
    { 80, 2700, 20000, 30000 },
    { 70, 2500, 30000, 40000 },
    { 60, 2000, 40000, 50000 },
    { 0,  1500, 50000, 60000 }
}

-- Vehicle classes that give stress when speeding
Config.VehClassStress = {
    [0] = true, [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true,
    [7] = true, [8] = true, [9] = true, [10] = true, [11] = true, [12] = true
}
