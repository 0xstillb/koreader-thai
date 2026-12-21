local ota = dofile("frontend/ui/thaiota.lua")
local function release(tag, arch)
    local name = "koreader-thai-android-"..arch..".apk"
    return {tag_name=tag, draft=false, prerelease=false, assets={{
        name=name, state="uploaded", size=12345,
        browser_download_url="https://github.com/0xstillb/koreader-thai/releases/download/"..tag.."/"..name,
    }}}
end
local installed = "v2026.12.20-thai.9"
local current = "v2026.12.20-thai.10"
for arch, suffix in pairs({arm="arm32", arm64="arm64"}) do
    local item = release(current, suffix)
    local new, old, url, file = ota.select(item, installed, arch)
    assert(new==current and old==installed and url==item.assets[1].browser_download_url)
    assert(file=="koreader-thai-"..current.."-"..suffix..".apk")
    assert(ota.select(item,current,arch)==0)
    assert(ota.select(item,"v2026.12.21-thai.1",arch)==0)
    assert(ota.select(item,installed,"x86")==-2)
    assert(not ota.select(item,installed,arch=="arm" and "arm64" or "arm"))
    item.prerelease=true
    assert(not ota.select(item,installed,arch))
    item.prerelease=false
    item.draft=true
    assert(not ota.select(item,installed,arch))
    item.draft=false
    item.assets[1].browser_download_url="https://example.org/fake.apk"
    assert(not ota.select(item,installed,arch))
end
assert(not ota.select(release("nightly","arm64"),installed,"arm64"))
assert(not ota.select({},installed,"arm64"))
assert(ota.select(release("v2027.01.01-thai.1","arm64"),current,"arm64"))
assert(ota.endpoint=="https://api.github.com/repos/0xstillb/koreader-thai/releases/latest")
assert(not os.getenv("ANDROID_NAME") or ota.version==os.getenv("ANDROID_NAME"))
print("Thai Android release selection passed")

-- Drive the real menu callback. Only the network, widgets and OS are fakes.
local shown, download, request, response, reset
local function no() return false end
local device = {
    isAndroid = function() return true end, isDeprecated = no, hasOTARunning = no,
    otaModel = function() return "android-arm64", "link" end,
    download = function(_,url,name) download = {url,name} end,
}
local modules = {
    device = device,
    ["ui/thaiota"] = ota,
    datastorage = {getDataDir=function() return "." end},
    ["ui/network/manager"] = {willRerunWhenConnected=no},
    ["ui/uimanager"] = {show=function(_,widget) shown=widget end},
    ["ui/bidi"] = {ltr=function(s) return s end},
    ["ffi/util"] = {template=function(s) return s end},
    gettext = setmetatable({pgettext=function(_,s) return s end},{__call=function(_,s) return s end}),
    logger = {warn=function() end},
    socketutil = {set_timeout=function() reset=false end,reset_timeout=function() reset=true end},
    ["socket.http"] = {request=function(req)
        request=req
        if not response then error("offline") end
        return 1,200
    end},
    ltn12 = {sink={table=function() return function() end end}},
    json = {decode=setmetatable({},{__call=function() return response end})},
}
local widget={new=function(_,o) return o end}
local env=setmetatable({
    require=function(name) return modules[name] or widget end,
    jit={arch="arm64"},
    G_reader_settings={readSetting=function() error("must ignore legacy OTA settings") end},
},{__index=_G})
local function source(path)
    if setfenv then return setfenv(assert(loadfile(path)),env)() end
    return assert(loadfile(path,"t",env))()
end
modules["ui/thaiota"]=source("frontend/ui/thaiota.lua")
modules["ui/thaiota"].version=installed
local manager=source("frontend/ui/otamanager.lua")
local menu=manager:getOTAMenuTable().sub_item_table
assert(manager:getOTAServer()==ota.endpoint and manager:getOTAChannel()=="stable")
assert(menu[2].text:find("0xstillb/koreader-thai",1,true))
local function check(item)
    response,download,shown=item,nil,nil
    coroutine.wrap(menu[1].callback)()
    assert(reset and request.url==ota.endpoint and request.redirect==false and shown and not download)
end
check(release(current,"arm64"))
shown.ok_callback()
assert(download[1]==response.assets[1].browser_download_url)
assert(download[2]=="koreader-thai-"..current.."-arm64.apk")
check(release(installed,"arm64"))
assert(not shown.ok_callback and shown.text:find("up to date"))
check(nil)
assert(not shown.ok_callback and shown.text:find("GitHub"))
print("Thai OTA menu, download confirmation and offline checks passed")
