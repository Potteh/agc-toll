local gates,alerts={},{}
local model=joaat('agc_bar')
local function remove(g)
    if DoesEntityExist(g.obj) then DeleteEntity(g.obj) end
end
local function create(r,k,id)
    local side=k==1 and -1 or 1
    local x,y=side*4.12,2.56
    local obj=CreateObjectNoOffset(model,r.x+x*r.c-y*r.s,r.y+x*r.s+y*r.c,r.z+1.12,false,false,false)
    if obj==0 then return end
    FreezeEntityPosition(obj,true)
    SetEntityCollision(obj,false,false)
    gates[id]={obj=obj,r=r,k=k,angle=88,hold=GetGameTimer()+750}
end
CreateThread(function()
    while true do
        local pos=GetEntityCoords(PlayerPedId())
        local nearby=false
        for _,r in ipairs(Roads) do
            local x,y=LocalRoad(r,pos)
            local near=x*x+y*y<145^2 and math.abs(r.z-pos.z)<50
            if near then nearby=true;RequestModel(model) end
            for k=1,2 do
                local id=r.id..':'..k
                local g=gates[id]
                if near and not g and HasModelLoaded(model) then create(r,k,id)
                elseif not near and g then remove(g);gates[id]=nil end
            end
        end
        if not nearby and HasModelLoaded(model) then SetModelAsNoLongerNeeded(model) end
        Wait(400)
    end
end)
-- Keep the local barrier clear of ambient traffic and vehicles already underneath.
CreateThread(function()
    while true do
        if next(gates) then
            local now=GetGameTimer()
            for _,v in ipairs(GetGamePool('CVehicle')) do
                local p=GetEntityCoords(v)
                for _,g in pairs(gates) do
                    if math.abs(g.r.z-p.z)<4 then
                        local x,y=LocalRoad(g.r,p)
                        if math.abs(x)<4.5 and (x<0 and 1 or 2)==g.k and y>-18 and y<12 then
                            local ped=GetPedInVehicleSeat(v,-1)
                            if (ped~=0 and not IsPedAPlayer(ped)) or (g.angle>0 and y>-1 and y<10) then
                                g.hold=now+1100
                            end
                        end
                    end
                end
            end
        end
        Wait(150)
    end
end)
CreateThread(function()
    while true do
        local dt=GetFrameTime()
        for id,g in pairs(gates) do
            local open=GlobalState[id]~=false or GetGameTimer()<g.hold
            local a=open and math.min(88,g.angle+dt*150) or math.max(0,g.angle-dt*70)
            if g.angle~=a or not g.ready then
                g.ready=true
                g.angle=a
                local h=math.rad(g.r.h+(g.k==2 and 180 or 0))/2
                local b=-math.rad(a)/2
                local sh,ch,sb,cb=math.sin(h),math.cos(h),math.sin(b),math.cos(b)
                SetEntityCollision(g.obj,false,false)
                SetEntityQuaternion(g.obj,-sh*sb,ch*sb,sh*cb,ch*cb)
                if a==0 then SetEntityCollision(g.obj,true,true) end
            end
        end
        Wait(next(gates) and 0 or 300)
    end
end)
RegisterNetEvent('agctoll:alert',function(x,y,z)
    local b=AddBlipForCoord(x,y,z)
    SetBlipColour(b,1)
    SetBlipFlashes(b,true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString('Unpaid toll')
    EndTextCommandSetBlipName(b)
    alerts[b]=true
    SetTimeout(45000,function() if alerts[b] then RemoveBlip(b);alerts[b]=nil end end)
end)
AddEventHandler('onResourceStop',function(res)
    if res~=GetCurrentResourceName() then return end
    for _,g in pairs(gates) do remove(g) end
    for b in pairs(alerts) do RemoveBlip(b) end
    SetModelAsNoLongerNeeded(model)
end)
