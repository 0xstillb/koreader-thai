-- Android's built-in downloader hands the APK to the system package installer.
local ThaiOTA = {
    version = "v2026.12.21-thai.1",
    endpoint = "https://api.github.com/repos/0xstillb/koreader-thai/releases/latest",
    releases = "https://github.com/0xstillb/koreader-thai/releases/",
}

local function parts(tag)
    if type(tag) ~= "string" then return end
    local date, build = tag:match("^v(%d%d%d%d%.%d%d%.%d%d)%-thai%.(%d+)$")
    return date, tonumber(build)
end

function ThaiOTA.select(release, installed, arch)
    local abi = ({arm="arm32", arm64="arm64"})[arch]
    if not abi then return -2 end
    if type(release) ~= "table" or release.draft ~= false or release.prerelease ~= false then
        return nil, "Expected a stable release"
    end
    local date, build = parts(release.tag_name)
    local local_date, local_build = parts(installed)
    if not date or not local_date then return nil, "Invalid Thai release tag" end
    if date < local_date or (date == local_date and build <= local_build) then return 0 end
    local name = "koreader-thai-android-" .. abi .. ".apk"
    local url = ThaiOTA.releases .. "download/" .. release.tag_name .. "/" .. name
    for _, asset in ipairs(type(release.assets) == "table" and release.assets or {}) do
        if type(asset) == "table" and asset.name == name and asset.state == "uploaded"
                and type(asset.size) == "number" and asset.size > 0 and asset.browser_download_url == url then
            -- The launcher reuses existing files by name. Never reuse an older APK.
            return release.tag_name, installed, url, "koreader-thai-" .. release.tag_name .. "-" .. abi .. ".apk"
        end
    end
    return nil, "Missing APK for " .. abi
end

function ThaiOTA.check()
    local socketutil = require("socketutil")
    local http = require("socket.http")
    local json = require("json")
    local chunks = {}
    local request = {
        url = ThaiOTA.endpoint,
        redirect = false,
        headers = { ["user-agent"] = "KOReader-Thai/" .. ThaiOTA.version, accept = "application/vnd.github+json" },
        sink = require("ltn12").sink.table(chunks),
    }
    socketutil:set_timeout()
    local ok, result, code = pcall(http.request, request)
    socketutil:reset_timeout()
    if not ok or not result or code ~= 200 then return nil, code or result or "GitHub unreachable" end
    local decoded, release = pcall(json.decode, table.concat(chunks), json.decode.simple)
    if not decoded then return nil, "Invalid release response" end
    return ThaiOTA.select(release, ThaiOTA.version, jit.arch)
end

return ThaiOTA
