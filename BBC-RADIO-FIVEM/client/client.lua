local radioOpen = false
local currentStation = 1
local isPlaying = false
local currentVolume = 0.8
local currentBass = 0.75
local currentSoundId = nil
local currentSoundCreatedServer = false
local currentSoundVehicle = nil
local currentSoundIsDynamic = false

local function sendReactMessage(type, data)
    SendNuiMessage(json.encode({
        type = type,
        data = data
    }))
end

local function setRadioOpen(open)
    radioOpen = open
    SetNuiFocus(open, open)
    SetNuiFocusKeepInput(false)
    sendReactMessage('setVisible', open)

    if open then
        -- send stations and current settings to the NUI
        local stationsForNui = {}
        for i, s in ipairs(Config.Stations or {}) do
            table.insert(stationsForNui, {
                name = s.name or ('Station ' .. tostring(i)),
                icon = s.icon or 'html/assets/icons/default.png',
                url = s.url,
                isCustom = s.isCustom or false
            })
        end

        sendReactMessage('stations', {
            stations = stationsForNui,
            volume = math.floor(currentVolume * 100),
            bass = math.floor(currentBass * 100),
            current = currentStation
        })
    end
end

local function getStation(index)
    if not Config.Stations or not Config.Stations[index] then
        return nil
    end
    return Config.Stations[index]
end

local function getXsoundResource()
    if not Config.UseXsound then
        return nil
    end

    local resourceName = Config.XsoundResourceName or 'xsound'
    local state = GetResourceState(resourceName)
    if state == 'started' or state == 'starting' then
        return resourceName
    end

    return nil
end

local function callXsound(methodName, ...)
    local resourceName = getXsoundResource()
    if not resourceName then
        print("[BBC-Radio] Xsound resource not available")
        return false
    end

    local xsound = exports[resourceName]
    if not xsound then
        print("[BBC-Radio] exports['" .. resourceName .. "'] is nil")
        return false
    end

    local fn = xsound[methodName]
    if type(fn) ~= 'function' then
        print("[BBC-Radio] Xsound method '" .. methodName .. "' not found on exports")
        return false
    end

    local args = {...}
    -- Try multiple invocation styles to match how the export is exposed
    local ok, result

    -- 1) Direct call: fn(...)
    ok, result = pcall(fn, table.unpack(args))
    if ok then return true, result end

    -- 2) Call with exports table as first arg: fn(exports, ...)
    ok, result = pcall(fn, xsound, table.unpack(args))
    if ok then return true, result end

    -- 3) Call via dynamic lookup (some exports behave as metatables)
    ok, result = pcall(function() return exports[resourceName][methodName](table.unpack(args)) end)
    if ok then return true, result end

    print("[BBC-Radio] Failed to call Xsound method '" .. methodName .. "' - last error: " .. tostring(result))
    return false, result
end

local function stopCurrentAudio()
    if currentSoundId then
        local ok, exists = callXsound('soundExists', currentSoundId)
        if ok and exists then
            print("[BBC-Radio] Destroying existing sound: " .. tostring(currentSoundId))
            callXsound('Destroy', currentSoundId)
        else
            print("[BBC-Radio] soundExists returned false or error for: " .. tostring(currentSoundId) .. " (ok=" .. tostring(ok) .. ")")
        end
        -- Always tell server to stop any server-created instance
        TriggerServerEvent('bbcradio:stopServerSound', currentSoundId)
        currentSoundId = nil
        currentSoundCreatedServer = false
        currentSoundVehicle = nil
        currentSoundIsDynamic = false
    end
end

local function getSoundPosition()
    if currentSoundVehicle and DoesEntityExist(currentSoundVehicle) then
        local coords = GetEntityCoords(currentSoundVehicle)
        return vector3(coords.x, coords.y, coords.z)
    end

    local ped = PlayerPedId()
    if ped and ped ~= 0 then
        local coords = GetEntityCoords(ped)
        return vector3(coords.x, coords.y, coords.z)
    end

    return nil
end

local function updateSoundPosition()
    if not currentSoundId then
        return
    end

    local pos = getSoundPosition()
    if not pos then
        return
    end

    local now = GetGameTimer()
    local speed = currentSoundVehicle and GetEntitySpeed(currentSoundVehicle) or 0.0
    local interval = speed > 4.0 and Config.PositionUpdateFastInterval or Config.PositionUpdateInterval
    local threshold = speed > 4.0 and Config.PositionUpdateFastDistance or Config.PositionUpdateDistance
    local shouldSend = false

    if not lastPositionUpdatePos then
        shouldSend = true
    else
        local distanceMoved = GetDistanceBetweenCoords(pos.x, pos.y, pos.z, lastPositionUpdatePos.x, lastPositionUpdatePos.y, lastPositionUpdatePos.z, true)
        shouldSend = (now - lastPositionUpdateAt) >= interval and distanceMoved >= threshold

        if not shouldSend and (now - lastPositionUpdateAt) >= (interval * 2) then
            shouldSend = true
        end
    end

    if not shouldSend then
        return
    end

    lastPositionUpdateAt = now
    lastPositionUpdatePos = pos

    if currentSoundCreatedServer and Config.UseServerFallback then
        TriggerServerEvent('bbcradio:updateServerSoundPosition', currentSoundId, pos.x, pos.y, pos.z)
    else
        callXsound('Position', currentSoundId, pos)
        if Config.Distance then
            callXsound('Distance', currentSoundId, Config.Distance)
        end
    end
end

local function applyAudioVolume()
    local baseVolume = math.max(0.0, math.min(1.0, currentVolume))
    local maxVolume = math.max(0.0, math.min(1.0, currentVolume * (1.0 + (currentBass * 0.5))))

    if currentSoundId then
        if currentSoundCreatedServer then
            -- route volume update to server for server-created sounds
            TriggerServerEvent('bbcradio:setServerVolume', currentSoundId, baseVolume, maxVolume, currentSoundIsDynamic)
            print("[BBC-Radio] Requested server-side volume for " .. tostring(currentSoundId) .. " base=" .. tostring(baseVolume) .. " max=" .. tostring(maxVolume) .. " dynamic=" .. tostring(currentSoundIsDynamic))
        else
            local ok, exists = callXsound('soundExists', currentSoundId)
            if ok and exists then
                if currentSoundIsDynamic then
                    local okVol, resVol = callXsound('setVolume', currentSoundId, baseVolume)
                    local okMax, resMax = callXsound('setVolumeMax', currentSoundId, maxVolume)
                    if okVol then
                        print("[BBC-Radio] setVolume applied to " .. tostring(currentSoundId) .. " -> " .. tostring(baseVolume))
                    else
                        print("[BBC-Radio] setVolume failed for " .. tostring(currentSoundId) .. ": " .. tostring(resVol))
                    end
                    if okMax then
                        print("[BBC-Radio] setVolumeMax applied to " .. tostring(currentSoundId) .. " -> " .. tostring(maxVolume))
                    else
                        print("[BBC-Radio] setVolumeMax failed for " .. tostring(currentSoundId) .. ": " .. tostring(resMax))
                    end
                else
                    local ok2, res = callXsound('setVolume', currentSoundId, baseVolume)
                    if ok2 then
                        print("[BBC-Radio] setVolume applied to " .. tostring(currentSoundId) .. " -> " .. tostring(baseVolume))
                    else
                        print("[BBC-Radio] setVolume failed for " .. tostring(currentSoundId) .. ": " .. tostring(res))
                    end
                end
            else
                print("[BBC-Radio] Not applying volume; soundExists returned " .. tostring(exists) .. " (ok=" .. tostring(ok) .. ") for " .. tostring(currentSoundId))
            end
        end
    end
end

local function playStation(station)
    if not station then
        return false
    end

    if currentSoundId then
        stopCurrentAudio()
    end

    local baseVolume = math.max(0.0, math.min(1.0, currentVolume))
    local maxVolume = math.max(0.0, math.min(1.0, baseVolume + (currentBass * 0.5)))
    local soundName = 'bbc-radio-' .. tostring(currentStation)

    local ped = PlayerPedId()
    local vehicle = nil
    local pos = nil
    if IsPedInAnyVehicle(ped, false) then
        vehicle = GetVehiclePedIsIn(ped, false)
        if vehicle and vehicle ~= 0 then
            local vehicleCoords = GetEntityCoords(vehicle)
            pos = vector3(vehicleCoords.x, vehicleCoords.y, vehicleCoords.z)
        end
    else
        local playerCoords = GetEntityCoords(ped)
        pos = vector3(playerCoords.x, playerCoords.y, playerCoords.z)
    end

    local isDynamic = pos ~= nil
    local options = {
        onPlayStart = function(info)
            print("[BBC-Radio] onPlayStart for " .. tostring(soundName) .. " dynamic=" .. tostring(isDynamic))
            callXsound('setVolume', soundName, baseVolume)
            if isDynamic then
                callXsound('setVolumeMax', soundName, maxVolume)
            end
        end,
        onLoading = function()
            print("[BBC-Radio] onLoading: " .. tostring(soundName))
        end
    }

    local ok, res
    ok, res = callXsound('PlayUrl', soundName, station.url, baseVolume, false, options)
    if ok then
        -- Verify xsound actually registered the sound
        local okExists, exists = callXsound('soundExists', soundName)
        if okExists and exists then
            currentSoundId = soundName
            currentSoundCreatedServer = false
            currentSoundVehicle = vehicle
            currentSoundIsDynamic = pos ~= nil
            print("[BBC-Radio] Playing station: " .. tostring(station.name) .. " as " .. tostring(soundName))
            if pos then
                isDynamic = true
                callXsound('Position', soundName, pos)
                callXsound('setSoundDynamic', soundName, true)
                if Config.Distance then
                    callXsound('Distance', soundName, Config.Distance)
                end
            end
            applyAudioVolume()
            return true
        end

        print("[BBC-Radio] PlayUrl succeeded but soundExists=false for " .. tostring(soundName) .. ", scheduling retry")
        -- Retry after short delay to account for race conditions
        Citizen.SetTimeout(500, function()
            local ok2, exists2 = callXsound('soundExists', soundName)
            if ok2 and exists2 then
                currentSoundId = soundName
                currentSoundVehicle = vehicle
                currentSoundCreatedServer = false
                currentSoundIsDynamic = pos ~= nil
                print("[BBC-Radio] soundExists true after retry for " .. tostring(soundName))
                applyAudioVolume()
                return
            end

            if Config.UseServerFallback then
                print("[BBC-Radio] sound still missing after retry, invoking server fallback")
                currentSoundId = soundName
                currentSoundCreatedServer = true
                currentSoundVehicle = vehicle
                currentSoundIsDynamic = pos ~= nil
                TriggerServerEvent('bbcradio:playServerUrl', soundName, station.url, baseVolume, pos and { x = pos.x, y = pos.y, z = pos.z } or nil)
                TriggerServerEvent('bbcradio:setServerVolume', soundName, baseVolume, maxVolume, currentSoundIsDynamic)
            else
                print("[BBC-Radio] sound still missing after retry and server fallback is disabled; keeping playback local")
                currentSoundId = soundName
                currentSoundCreatedServer = false
                currentSoundVehicle = vehicle
                currentSoundIsDynamic = pos ~= nil
            end
        end)
        return true
    else
        print("[BBC-Radio] PlayUrl failed: " .. tostring(res))
        if Config.UseServerFallback then
            -- Fallback: ask server to play via server-side xsound (uses -1 to play for all)
            currentSoundId = soundName
            currentSoundCreatedServer = true
            currentSoundVehicle = vehicle
            currentSoundIsDynamic = pos ~= nil
            TriggerServerEvent('bbcradio:playServerUrl', soundName, station.url, baseVolume, pos and { x = pos.x, y = pos.y, z = pos.z } or nil)
            TriggerServerEvent('bbcradio:setServerVolume', soundName, baseVolume, maxVolume, currentSoundIsDynamic)
        else
            print("[BBC-Radio] Local playback failed and server fallback is disabled")
            currentSoundId = nil
            currentSoundCreatedServer = false
            currentSoundVehicle = nil
            currentSoundIsDynamic = false
        end
    end

    return false
end

RegisterCommand(Config.Command, function()
    setRadioOpen(not radioOpen)
end, false)

RegisterNUICallback('play', function(data, cb)
    isPlaying = true
    local station = getStation(currentStation)
    if station then
        playStation(station)
    end

    TriggerEvent('chat:addMessage', {
        args = {'BBC Radio', 'Now Playing Station...'},
        color = {0, 200, 100}
    })
    cb('ok')
end)

RegisterNUICallback('pause', function(data, cb)
    isPlaying = false
    -- Try to pause client-side sound; if not available, tell server to pause
    if currentSoundId then
        local ok, exists = callXsound('soundExists', currentSoundId)
        if ok and exists then
            callXsound('Pause', currentSoundId)
        else
            TriggerServerEvent('bbcradio:pauseServerSound', currentSoundId)
        end
    end
    TriggerEvent('chat:addMessage', {
        args = {'BBC Radio', 'Paused'},
        color = {0, 200, 100}
    })
    cb('ok')
end)

RegisterNUICallback('reset', function(data, cb)
    -- Stop audio and reset state
    isPlaying = false
    stopCurrentAudio()
    currentStation = 1
    currentVolume = Config.Volume or currentVolume
    currentBass = Config.Bass or currentBass
    TriggerEvent('chat:addMessage', {
        args = {'BBC Radio', 'Radio Reset'},
        color = {0, 200, 100}
    })
    cb('ok')
end)

RegisterNUICallback('changeStation', function(data, cb)
    currentStation = tonumber(data.station) or currentStation
    if currentStation < 1 then
        currentStation = 1
    elseif currentStation > #Config.Stations then
        currentStation = #Config.Stations
    end

    local station = getStation(currentStation)
    if station then
        if isPlaying then
            playStation(station)
        end

        TriggerEvent('chat:addMessage', {
            args = {'BBC Radio', 'Now Tuned to: ' .. station.name},
            color = {0, 200, 100}
        })
    end
    cb('ok')
end)

RegisterNUICallback('addCustomUrl', function(data, cb)
    if data and data.url then
        table.insert(Config.Stations, {
            name = data.name or 'Custom Stream',
            url = data.url,
            icon = 'html/assets/icons/default.png',
            isCustom = true
        })
    end

    TriggerEvent('chat:addMessage', {
        args = {'BBC Radio', 'Custom URL added: ' .. tostring(data.name or 'Custom Stream')},
        color = {0, 200, 100}
    })
    cb('ok')
end)

RegisterNUICallback('volumeChange', function(data, cb)
    currentVolume = math.max(0.0, math.min(1.0, (tonumber(data.volume) or 100) / 100))
    applyAudioVolume()
    TriggerServerEvent('bbcradio:volumeChange', data.volume)
    cb('ok')
end)

RegisterNUICallback('bassChange', function(data, cb)
    currentBass = math.max(0.0, math.min(1.0, (tonumber(data.bass) or 75) / 100))
    applyAudioVolume()
    TriggerServerEvent('bbcradio:bassChange', data.bass)
    cb('ok')
end)

RegisterNUICallback('closeRadio', function(data, cb)
    setRadioOpen(false)
    cb('ok')
end)

Citizen.CreateThread(function()
    while true do
        Wait(16)
        if currentSoundId and currentSoundVehicle then
            updateSoundPosition()
        end
        if radioOpen and IsControlJustReleased(0, 322) then
            setRadioOpen(false)
        end
    end
end)
