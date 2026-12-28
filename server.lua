local QB=exports['qb-core']:GetCoreObject()
assert(Toll.fee>=0 and Toll.fee%1==0 and (Toll.account=='bank' or Toll.account=='cash'))
local visits,untilTime={},{}
local function set(id,open)
    GlobalState[id]=open
end
for _,r in ipairs(Roads) do
    for k=1,2 do set(r.id..':'..k,false) end
end
local function exempt(p,v)
    local job=p.PlayerData.job
    if not job or not job.onduty then return false end
    for _,model in ipairs(Toll.emergency[job.name] or {}) do
        if GetEntityModel(v)==joaat(model) then return true end
    end
    return false
end
local function notify(src,msg,kind)
    TriggerClientEvent('QBCore:Notify',src,msg,kind,5500)
end
local function violation(r,lane,v,src)
    local plate=GetVehicleNumberPlateText(v) or 'unknown'
    local msg=('Unpaid toll | %s | Lane %02d | %s'):format(r.name,r.base+lane,plate)
    print(('[agc-toll] %s | driver %s'):format(msg,src))
    for _,id in ipairs(GetPlayers()) do
        local cop=QB.Functions.GetPlayer(tonumber(id))
        local j=cop and cop.PlayerData.job
        if j and j.onduty and Toll.police[j.name] and GetPlayerRoutingBucket(tonumber(id))==0 then
            notify(tonumber(id),msg,'error')
            TriggerClientEvent('agctoll:alert',tonumber(id),r.x,r.y,r.z)
        end
    end
end
local function scan(src,now)
    if GetPlayerRoutingBucket(src)~=0 then return end
    local ped=GetPlayerPed(src)
    if ped==0 then return end
    local v=GetVehiclePedIsIn(ped,false)
    if v==0 or GetPedInVehicleSeat(v,-1)~=ped then return end
    local pos=GetEntityCoords(v)
    for _,r in ipairs(Roads) do
        if math.abs(pos.z-r.z)<3.5 and math.abs(pos.x-r.x)<48 and math.abs(pos.y-r.y)<48 then
            local x,y=LocalRoad(r,pos)
            if math.abs(x)<4.2 and y>=-40 and y<=20 then
                local lane=x<0 and 1 or 2
                local id=r.id..':'..lane
                local key=r.id..'/'..NetworkGetNetworkIdFromEntity(v)
                local s=visits[key]
                if not s then s={last=y,nextTry=0};visits[key]=s end
                local prev=s.last
                s.last=y
                s.seen=now
                if y < -20 then s.passed=false end
                if prev < -3 and y>prev and y-prev<24 then s.approach=true end
                if s.approach and not s.passed and not s.paid and y>=-9 and prev<2.56 and now>=s.nextTry then
                    local p=QB.Functions.GetPlayer(src)
                    if not p then return end
                    s.nextTry=now+Toll.retryMs
                    local free=Toll.fee==0 or exempt(p,v)
                    s.paid=free or ((p.PlayerData.money[Toll.account] or 0)>=Toll.fee and
                        p.Functions.RemoveMoney(Toll.account,Toll.fee,'agc-highway-toll')==true)
                    if s.paid then
                        notify(src,free and 'Toll exempt' or ('%s | $%d toll paid'):format(r.name,Toll.fee),'success')
                    elseif not s.warned then
                        s.warned=true
                        notify(src,'Toll unpaid. Stop and add funds or turn back safely.','error')
                    end
                end
                if s.paid and y>=-10 and y<8 then
                    if not untilTime[id] then set(id,true) end
                    untilTime[id]=now+Toll.holdMs
                end
                if s.approach and not s.passed and prev<2.56 and y>=2.56 then
                    s.passed=true
                    if not s.paid then violation(r,lane,v,src) end
                end
                return
            end
        end
    end
end
CreateThread(function()
    while true do
        local now=GetGameTimer()
        for _,src in ipairs(GetPlayers()) do
            local ok,err=pcall(scan,tonumber(src),now)
            if not ok then print('[agc-toll] '..tostring(err)) end
        end
        for key,s in pairs(visits) do
            if now-s.seen>3000 then visits[key]=nil end
        end
        for id,t in pairs(untilTime) do
            if now>=t then set(id,false);untilTime[id]=nil end
        end
        Wait(100)
    end
end)
