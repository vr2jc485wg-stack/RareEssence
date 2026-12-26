-- RareEssence 1.0 | ACS mobile
-- Minimum Rate per existing DevourData row, not a multiplier on final inventory.
local mod = GameMain:NewMod("RareEssence")
local prefix = "Item_BodyPractice_"
local minima = {
    JieMie=.25, XuanTian=.25, TaiXu=.75, ShengMingLv3=.50,
    EXJin=.40, EXMu=.40, EXShui=.40, EXHuo=.40, EXTu=.40,
    JiaoLongYuanJing=.35, XiongFengYuanJing=.35, ZhuLongYuanJing=.35
}
local bonus = {
    Item_Yao_RabbitLuck={"XuanYue",.60}, Item_ShuiEssence={"XuanYue",.25},
    Item_Yao_ChickenGuan={"JiuYang",.60}, Item_HuoEssence={"JiuYang",.25}
}
local sources = {
    "ThunderAir","YanDaoGuo","QieDaoGuo","BenYuan_None",
    "ZaoHuaYuLu","ZaoHuaYuZi","Dan_ExtremeLofty","Dan_LingYuanSha",
    "JinEssence","MuEssence","ShuiEssence","HuoEssence","TuEssence",
    "BenYuan_Jin","BenYuan_Mu","BenYuan_Shui","BenYuan_Huo","BenYuan_Tu",
    "Yao_RabbitLuck","Yao_ChickenGuan",
    "DragonScale","BossLong_Jiao","BossLong_Zhua","BossLong_Lin","BossLong_NiLin","BossLong_Jing",
    "BossFeng_HuoYu","BossFeng_GangYu","BossFeng_TouYu","BossFeng_WeiYu","BossFeng_Gu","BossFeng_HongYu",
    "BossZhuLong_BaiLin","BossZhuLong_HeiLin","BossZhuLong_Eye","BossZhuLong_TianLin","BossZhuLong_LongYu"
}
-- Retain only references to changed definitions for rollback, never to disciples.
local edits = {}
local function get(name)
    local def=ThingMgr:GetDef(g_emThingType.Item,name,false)
    if def and def.Name==name then return def end
end
local function patch(name)
    local def=get(name)
    local list=def and def.Item and def.Item.DevourDatas
    if not list then return end
    local extra=bonus[name]
    local found=false
    for i=0,list.Count-1 do
        local row=list[i]
        local key=row.Name or ""
        if extra and key==prefix..extra[1] then found=true end
        if key:sub(1,#prefix)==prefix then
            local kind=key:sub(#prefix+1)
            local target=minima[kind]
            if kind=="ShengMingLv3" and name=="Item_ZaoHuaYuZi" then target=.25 end
            if target and row.Rate>0 and row.Rate+0.000001<target then
                local old=row.Rate
                row.Rate=target
                edits[#edits+1]={row=row,old=old,applied=row.Rate}
            end
        end
    end
    if extra and not found and get(prefix..extra[1]) then
        local entry=CS.XiaWorld.DevourData()
        entry.Name=prefix..extra[1]
        entry.Count=1
        entry.Rate=extra[2]
        list:Add(entry)
        edits[#edits+1]={list=list,row=entry}
    end
end
local function undo(change)
    if change.list then change.list:Remove(change.row)
    elseif change.row.Rate==change.applied then change.row.Rate=change.old end
end
local function restore()
    for i=#edits,1,-1 do pcall(undo,edits[i]) end
    edits={}
end
local function apply()
    if not ThingMgr or not g_emThingType then return end
    restore()
    for _,id in ipairs(sources) do
        local ok,err=pcall(patch,"Item_"..id)
        if not ok then print("[RareEssence] "..id..": "..tostring(err)) end
    end
    print("[RareEssence] changes: "..#edits)
end
function mod:OnEnter() apply() end
function mod:OnAfterLoad() apply() end
function mod:OnLeave() restore() end
