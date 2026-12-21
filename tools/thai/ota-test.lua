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
