Roads = {}
local data = json.decode(LoadResourceFile(GetCurrentResourceName(),'sites.json'))
for key,row in pairs(data) do
    if Toll.enabled and not Toll.disabledSites[key] then
        for i=2,3 do
            local x,y,z,h=table.unpack(row[i])
            local t=math.rad(h)
            Roads[#Roads+1]={id='agctoll:'..key..':'..i,name=row[1],x=x,y=y,z=z,h=h,
                c=math.cos(t),s=math.sin(t),base=(i-2)*2}
        end
    end
end
function LocalRoad(r,p)
    local x,y=p.x-r.x,p.y-r.y
    return x*r.c+y*r.s,y*r.c-x*r.s
end
