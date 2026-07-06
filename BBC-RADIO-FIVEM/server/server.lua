
Config.Debug = false


local function DebugPrint(...)
    if Config.Debug then
        print(...)
    end
end


-- Server-side radio resource
print("^2" .. GetCurrentResourceName() .. " started with Xsound support^7")

RegisterNetEvent('bbcradio:volumeChange')
AddEventHandler('bbcradio:volumeChange', function(volume)
    local source = source
    print("^3[BBC Radio]^7 Player " .. source .. " changed volume to " .. tostring(volume))
end)

RegisterNetEvent('bbcradio:bassChange')
AddEventHandler('bbcradio:bassChange', function(bass)
    local source = source
    print("^3[BBC Radio]^7 Player " .. source .. " changed bass to " .. tostring(bass))
end)

exports('getStations', function()
    return Config.Stations
end)

exports('getPlayingInfo', function()
    return {
        isPlaying = false,
        stations = Config.Stations,
        xsoundEnabled = Config.UseXsound
    }
end)

-- Server-side fallback to call xsound PlayUrl from server context
RegisterNetEvent('bbcradio:playServerUrl')
AddEventHandler('bbcradio:playServerUrl', function(soundName, url, volume, pos)
    local src = source
    local posString = 'nil'
    if pos and type(pos) == 'table' then
        posString = 'x=' .. tostring(pos.x) .. ',y=' .. tostring(pos.y) .. ',z=' .. tostring(pos.z)
    end
    print('[BBC-Radio] Server received playServerUrl for ' .. tostring(soundName) .. ' url=' .. tostring(url) .. ' pos=' .. posString .. ' source=' .. tostring(src))
    -- Server-side PlayUrl signatures per xsound readme:
    -- PlayUrl(source, name, URL, volume, loop)
    -- PlayUrlPos(source, name, url, volume, Vector3 vec, loop)
    local tried = false
    local function tryCall(fn)
        local ok, err = pcall(fn)
        if not ok then
            DebugPrint('[BBC-Radio] Server xsound PlayUrl error: ' .. tostring(err))
        end
        return ok
    end

    if pos and type(pos) == 'table' then
        -- Try PlayUrlPos
        if exports and exports['xsound'] and type(exports['xsound'].PlayUrlPos) == 'function' then
            tried = tryCall(function() exports['xsound']:PlayUrlPos(src, soundName, url, volume or 1.0, vector3(pos.x, pos.y, pos.z), false) end)
        end
        if not tried and exports and exports.xsound and type(exports.xsound.PlayUrlPos) == 'function' then
            tried = tryCall(function() exports.xsound.PlayUrlPos(src, soundName, url, volume or 1.0, vector3(pos.x, pos.y, pos.z), false) end)
        end
    end

    -- Fallback to local PlayUrl if positional failed or no pos
    if not tried then
        if exports and exports['xsound'] and type(exports['xsound'].PlayUrl) == 'function' then
            tried = tryCall(function() exports['xsound']:PlayUrl(src, soundName, url, volume or 1.0, false) end)
        end
        if not tried and exports and exports.xsound and type(exports.xsound.PlayUrl) == 'function' then
            tried = tryCall(function() exports.xsound.PlayUrl(src, soundName, url, volume or 1.0, false) end)
        end
    end

    if not tried then
        DebugPrint('[BBC-Radio] xsound PlayUrl not available on server; cannot fallback')
    end
end)

-- Stop a server-side sound by name (source -1)
RegisterNetEvent('bbcradio:stopServerSound')
AddEventHandler('bbcradio:stopServerSound', function(soundName)
    if not soundName then return end
    local src = source
    print('[BBC-Radio] Server stopServerSound for ' .. tostring(soundName) .. ' source=' .. tostring(src))
    local tried = false
    local function tryCall(fn)
        local ok, err = pcall(fn)
        if not ok then DebugPrint('[BBC-Radio] Server xsound Destroy error: ' .. tostring(err)) end
        return ok
    end

    if exports and exports['xsound'] and type(exports['xsound'].Destroy) == 'function' then
        tried = tryCall(function() exports['xsound']:Destroy(src, soundName) end)
    end

    if not tried and exports and exports.xsound and type(exports.xsound.Destroy) == 'function' then
        tried = tryCall(function() exports.xsound.Destroy(src, soundName) end)
    end

    if not tried then
        print('[BBC-Radio] xsound Destroy not available on server')
    end
end)

-- Pause a server-side sound by name (source -1)
RegisterNetEvent('bbcradio:pauseServerSound')
AddEventHandler('bbcradio:pauseServerSound', function(soundName)
    if not soundName then return end
    local src = source
    print('[BBC-Radio] Server pauseServerSound for ' .. tostring(soundName) .. ' source=' .. tostring(src))
    local tried = false
    local function tryCall(fn)
        local ok, err = pcall(fn)
        if not ok then DebugPrint('[BBC-Radio] Server xsound Pause error: ' .. tostring(err)) end
        return ok
    end

    if exports and exports['xsound'] and type(exports['xsound'].Pause) == 'function' then
        tried = tryCall(function() exports['xsound']:Pause(src, soundName) end)
    end

    if not tried and exports and exports.xsound and type(exports.xsound.Pause) == 'function' then
        tried = tryCall(function() exports.xsound.Pause(src, soundName) end)
    end

    if not tried then
        DebugPrint('[BBC-Radio] xsound Pause not available on server')
    end
end)

RegisterNetEvent('bbcradio:updateServerSoundPosition')
AddEventHandler('bbcradio:updateServerSoundPosition', function(soundName, x, y, z)
    if not soundName or not x or not y or not z then return end
    DebugPrint('[BBC-Radio] Server updateServerSoundPosition for ' .. tostring(soundName) .. ' -> x=' .. tostring(x) .. ', y=' .. tostring(y) .. ', z=' .. tostring(z))
    local tried = false
    local function tryCall(fn)
        local ok, err = pcall(fn)
        if not ok then DebugPrint('[BBC-Radio] Server xsound Position error: ' .. tostring(err)) end
        return ok
    end

    local pos = vector3(x, y, z)
    local src = source
    if exports and exports['xsound'] and type(exports['xsound'].Position) == 'function' then
        tried = tryCall(function() exports['xsound']:Position(src, soundName, pos) end)
    end
    if not tried and exports and exports.xsound and type(exports.xsound.Position) == 'function' then
        tried = tryCall(function() exports.xsound.Position(src, soundName, pos) end)
    end

    if not tried then
        DebugPrint('[BBC-Radio] xsound Position not available on server')
    end

    local triedDistance = false
    local function tryDistance(fn)
        local ok, err = pcall(fn)
        if not ok then DebugPrint('[BBC-Radio] Server xsound Distance error: ' .. tostring(err)) end
        return ok
    end

    if Config.Distance then
        if exports and exports['xsound'] and type(exports['xsound'].Distance) == 'function' then
            triedDistance = tryDistance(function() exports['xsound']:Distance(src, soundName, Config.Distance) end)
        end
        if not triedDistance and exports and exports.xsound and type(exports.xsound.Distance) == 'function' then
            triedDistance = tryDistance(function() exports.xsound.Distance(src, soundName, Config.Distance) end)
        end
        if not triedDistance then
            DebugPrint('[BBC-Radio] xsound Distance not available on server')
        end
    end
end)

-- Set volume for a server-created sound
RegisterNetEvent('bbcradio:setServerVolume')
AddEventHandler('bbcradio:setServerVolume', function(soundName, baseVolume, maxVolume, isDynamic)
    if not soundName then return end
    local src = source
    DebugPrint('[BBC-Radio] Server setServerVolume for ' .. tostring(soundName) .. ' -> base=' .. tostring(baseVolume) .. ' max=' .. tostring(maxVolume) .. ' dynamic=' .. tostring(isDynamic))
    local tried = false
    local function tryCall(fn)
        local ok, err = pcall(fn)
        if not ok then DebugPrint('[BBC-Radio] Server xsound setVolume error: ' .. tostring(err)) end
        return ok
    end

    if exports and exports['xsound'] and type(exports['xsound'].setVolume) == 'function' then
        tried = tryCall(function() exports['xsound']:setVolume(src, soundName, baseVolume) end)
    end

    if not tried and exports and exports.xsound and type(exports.xsound.setVolume) == 'function' then
        tried = tryCall(function() exports.xsound.setVolume(src, soundName, baseVolume) end)
    end

    if not tried then
        DebugPrint('[BBC-Radio] xsound setVolume not available on server')
    end

    if isDynamic then
        local triedMax = false
        local function tryMaxCall(fn)
            local ok, err = pcall(fn)
            if not ok then DebugPrint('[BBC-Radio] Server xsound setVolumeMax error: ' .. tostring(err)) end
            return ok
        end

        if exports and exports['xsound'] and type(exports['xsound'].setVolumeMax) == 'function' then
            triedMax = tryMaxCall(function() exports['xsound']:setVolumeMax(src, soundName, maxVolume) end)
        end

        if not triedMax and exports and exports.xsound and type(exports.xsound.setVolumeMax) == 'function' then
            triedMax = tryMaxCall(function() exports.xsound.setVolumeMax(src, soundName, maxVolume) end)
        end

        if not triedMax then
            DebugPrint('[BBC-Radio] xsound setVolumeMax not available on server')
        end
    end
end)
