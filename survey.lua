local sites = json.decode(LoadResourceFile(GetCurrentResourceName(), 'sites.json'))
RegisterCommand('tollsite', function(_, args)
    local row = sites[args[1] or '']
    if not row then
        print('Usage /tollsite ocean | senora | ls | palomino | olympic | perro')
        return
    end
    local a = row[tonumber(args[2]) == 2 and 3 or 2]
    SetNewWaypoint(a[1], a[2])
    print(('GPS set to %s'):format(row[1]))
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
