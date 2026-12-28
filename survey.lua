local sites = json.decode(LoadResourceFile(GetCurrentResourceName(), 'sites.json'))
local function feedback(msg)
    print('[agc-toll] '..msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false,false)
end

RegisterCommand('tollsite', function(_, args)
    local key=(args[1] or 'ocean'):lower()
    local row=sites[key]
    if not row then
        feedback('/tollsite ocean | senora | ls | palomino | olympic | perro')
        return
    end
    local direction=tonumber(args[2])==2 and 2 or 1
    local a=row[direction+1]
    SetNewWaypoint(a[1]+0.0,a[2]+0.0)
    Wait(100)
    local blip=GetFirstBlipInfoId(8)
    if IsWaypointActive() and DoesBlipExist(blip) then
        local p=GetBlipCoords(blip)
        if (p.x-a[1])^2+(p.y-a[2])^2<100^2 then
            feedback(('GPS set to %s (direction %d)'):format(row[1],direction))
            return
        end
    end
    feedback('Could not confirm waypoint for '..row[1]..'. Check your map.')
end, false)

RegisterCommand('tollcheck', function()
    local pos = GetEntityCoords(PlayerPedId())
    for key, row in pairs(sites) do
        for i = 2,3 do
            local x,y,z,h = table.unpack(row[i])
            if #(pos-vector3(x,y,z)) < 65 then
                local ok, ground = GetGroundZFor_3dCoord(x,y,z+2.0,false)
                local street = GetStreetNameAtCoord(x,y,z)
                print(('%s direction %d | %s | base %.3f | pavement %s'):format(
                    key,i-1,GetStreetNameFromHashKey(street),z,ok and ('%.3f'):format(ground) or 'unknown'))
            end
        end
    end
end, false)
