local gates,alerts={},{}
local arm=joaat('prop_sec_barier_02b')
local hut=joaat('prop_air_sechut_01')
local function remove(g)
    for _,obj in pairs({g.obj,g.booth}) do
        if DoesEntityExist(obj) then DeleteEntity(obj) end
    end
end
local function spawn(hash,r,x,y,z)
    local obj=CreateObjectNoOffset(hash,r.x+x*r.c-y*r.s,r.y+x*r.s+y*r.c,r.z+z,false,false,false)
    if obj==0 then return end
    SetEntityAsMissionEntity(obj,true,true)
    FreezeEntityPosition(obj,true)
    SetEntityCollision(obj,false,false)
    SetEntityHeading(obj,r.h)
    return obj
end
local function create(r,k,id)
    local side=k==1 and -1 or 1
    local lo,hi=GetModelDimensions(arm)
    local alongX=hi.x-lo.x>=hi.y-lo.y
    local low,high=lo.y,hi.y
    if alongX then low,high=lo.x,hi.x end
    -- Put the short counterweight outside the lane and rotate about the model origin.
    local sign=high>=-low and 1 or -1
    local yaw=r.h+(side==1 and 180 or 0)-(alongX and 0 or 90)+(sign<0 and 180 or 0)
    local obj=spawn(arm,r,side*4.12,2.56,1.05-(lo.z+hi.z)/2)
    if not obj then return end
    gates[id]={obj=obj,r=r,k=k,angle=88,hold=GetGameTimer()+750,
        yaw=math.rad(yaw)/2,alongX=alongX,sign=sign}
end
local function load(hash)
    if not IsModelInCdimage(hash) or not IsModelValid(hash) then return false end
    RequestModel(hash)
    return HasModelLoaded(hash)
end
CreateThread(function()
    local requested=false
    while true do
        local pos=GetEntityCoords(PlayerPedId())
        local nearby=false
        for _,r in ipairs(Roads) do
            local x,y=LocalRoad(r,pos)
            local near=x*x+y*y<145^2 and math.abs(r.z-pos.z)<50
            if near then nearby=true end
            for k=1,2 do
                local id=r.id..':'..k
                local g=gates[id]
                if g and (not near or not DoesEntityExist(g.obj)) then
                    remove(g)
                    gates[id],g=nil,nil
                end
                if near and not g and load(arm) then
                    create(r,k,id)
                    g=gates[id]
                end
                if g and k==2 and not g.booth and load(hut) then
                    local lo,hi=GetModelDimensions(hut)
                    g.booth=spawn(hut,r,4.65-lo.x,-1.5,-lo.z)
                end
            end
        end
        if requested and not nearby then
            SetModelAsNoLongerNeeded(arm)
            SetModelAsNoLongerNeeded(hut)
        end
        requested=nearby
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
            if DoesEntityExist(g.obj) and (g.angle~=a or not g.ready) then
                g.ready=true
                g.angle=a
                local sh,ch=math.sin(g.yaw),math.cos(g.yaw)
                local b=math.rad(a)*g.sign/2
                local sb,cb=math.sin(b),math.cos(b)
                local qx,qy=0,-sb
                if not g.alongX then qx,qy=sb,0 end
                SetEntityCollision(g.obj,false,false)
                SetEntityQuaternion(g.obj,ch*qx-sh*qy,sh*qx+ch*qy,sh*cb,ch*cb)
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
    SetModelAsNoLongerNeeded(arm)
    SetModelAsNoLongerNeeded(hut)
end)
