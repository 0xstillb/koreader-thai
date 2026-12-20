-- Standalone Lua test of CreDocument:cacheInit, no filesystem or device access.
local available, total, android, override, actual
local function yes() return true end
local modules = {
    ["document/document"] = { extend=function(_, v) return v end },
    ["device"] = { isAndroid=function() return android end },
    ["datastorage"] = { getCreCacheDir=function() return "mock" end },
    ["util"] = { calcFreeMem=function() return available,total end },
    ["libs/libkoreader-lfs"] = { attributes=function(path)
        if path == "mock" then return "directory" end
    end },
}
local environment = setmetatable({
    require=function(name) return modules[name] or {} end,
    G_reader_settings={
        readSetting=function(_,key)
            if key=="cre_storage_size_factor" then return override end
        end,
        nilOrTrue=yes,
    },
    os={},
},{__index=_G})
local path="frontend/document/credocument.lua"
local chunk = setfenv and setfenv(assert(loadfile(path)),environment) or assert(loadfile(path,"t",environment))
local init = chunk().cacheInit
for i=1,20 do
    local name=debug.getupvalue(init,i)
    if name=="cre" then
        debug.setupvalue(init,i,{initCache=function(dir,size,compress,factor)
            assert(dir=="mock/thai-wordbreak" and size==67108864 and compress)
            actual=factor
        end})
        break
    end
end
local function check(is_android,free,ram,custom,expected)
    android,override,actual=is_android,custom,nil
    available=free and free*1048576
    total=ram and ram*1048576
    init()
    assert(actual==expected,tostring(actual))
end
check(true,200,4096,nil,6)
check(true,350,4096,nil,12)
check(true,1500,4096,nil,40)
check(true,700,900,nil,6)
check(true,256,1024,nil,12)
check(true,512,2048,nil,40)
check(true,nil,nil,nil,40)
check(true,100,512,7,7)
check(false,100,512,nil,40)
print("9 cache policy checks passed")
