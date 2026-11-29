local RenderImage = require("ui/renderimage")
local ffi = require("ffi")
local ffiutil = require("ffi/util")
local lfs = require("libs/libkoreader-lfs")
local random = require("random")

require("ffi/posix_h")
local C = ffi.C

local SleepCover = {}
local prefix = "koreader_ireader_cover_"
local fixed_custom = "3,2"
local private_mode, public_mode = 384, 420 -- 0600, 0644

function SleepCover:new(options)
    return setmetatable(options, { __index = self })
end

local function isFile(path)
    return lfs.symlinkattributes(path, "mode") == "file"
end

local function copyFile(source, destination)
    local input = assert(io.open(source, "rb"))
    local output, err = io.open(destination, "wb")
    if not output then
        input:close()
        error(err)
    end
    local ok, failure = pcall(function()
        while true do
            local chunk, read_error = input:read(65536)
            assert(not read_error, read_error)
            if not chunk then break end
            assert(output:write(chunk))
        end
    end)
    input:close()
    local closed, close_error = output:close()
    assert(ok, failure)
    assert(closed, close_error)
end

local function publishFile(path, write, mode, modified)
    local template = path .. ".XXXXXX.tmp"
    local buffer = ffi.new("char[?]", #template + 1, template)
    local fd = C.mkstemps(buffer, 4)
    assert(fd >= 0, "Cannot create sleep cover staging file")
    local draft = ffi.string(buffer)
    C.close(fd)
    local ok, err = pcall(function()
        write(draft)
        if modified then
            assert(lfs.touch(draft, modified, modified))
        end
        local draft_fd = C.open(draft, C.O_RDWR)
        assert(draft_fd >= 0, "Cannot reopen staged sleep cover")
        local readable = C.fchmod(draft_fd, mode) == 0
        local synced = ffiutil.fsyncOpenedFile(tonumber(draft_fd), true)
        C.close(draft_fd)
        assert(readable and synced, "Cannot finalize staged sleep cover")
        assert(os.rename(draft, path))
    end)
    if not ok then
        os.remove(draft)
        error(err, 0)
    end
end

local function nextTimestamp(directory)
    local newest = os.time() - 1
    for name in lfs.dir(directory) do
        if name ~= "." and name ~= ".." then
            local modified = lfs.symlinkattributes(directory .. "/" .. name, "modification")
            newest = math.max(newest, modified or 0)
        end
    end
    return newest + 1
end

function SleepCover:isManaged(path)
    if not path or path == "" or not isFile(path) then return false end
    local name = path:match("/([^/]+)$")
    local token = name and name:match("^" .. prefix .. "(%x+)%.png$")
    if name ~= prefix .. "setup.png" and (not token or #token ~= 32) then
        return false
    end
    local directory = ffiutil.realpath(self.bridge.directory)
    return directory and ffiutil.realpath(path) == directory .. "/" .. name
end

function SleepCover:request(job)
    self.queued = job
    self:start()
end

function SleepCover:cancel(owner)
    if self.queued and self.queued.owner == owner then
        self.queued = nil
    end
end

function SleepCover:start()
    if self.pending or not self.queued then return end
    local job = self.queued
    self.queued = nil
    local ok, status = pcall(self.publish, self, job)
    if not ok then
        if self.pending then
            self:complete(status)
        else
            job.report("error", status)
        end
    elseif status then
        job.report(status)
    else
        self:poll(15)
    end
end

function SleepCover:publish(job)
    local directory = self.bridge.directory
    assert(C.access(directory, C.W_OK + C.X_OK) == 0, "iReader screensaver folder is not writable")
    local mode, selected, read_error = self.bridge.readSelection()
    assert(not read_error, read_error)
    local managed = mode == fixed_custom and self:isManaged(selected)
    if managed and selected == self.last_selected and job.key == self.last_key then
        return "ready"
    end

    local setup = directory .. "/" .. prefix .. "setup.png"
    if not managed and job.key == self.setup_key and isFile(setup) then
        return "setup"
    end

    local image = job.getImage()
    if not image then return "no_cover" end
    local ok, status = pcall(self.publishImage, self, job, image, setup, managed and selected)
    image:free()
    if not ok then error(status, 0) end
    return status
end

function SleepCover:publishImage(job, image, setup, previous)
    local function encode(path)
        -- Crop first so extreme aspect ratios never need an oversized scaled buffer.
        local width, height = image:getWidth(), image:getHeight()
        local crop_width = math.min(width, math.max(1, math.floor(height * job.width / job.height + 0.5)))
        local crop_height = math.min(height, math.max(1, math.floor(width * job.height / job.width + 0.5)))
        local crop = image
        if crop_width ~= width or crop_height ~= height then
            crop = image:viewport(math.floor((width - crop_width) / 2), math.floor((height - crop_height) / 2),
                crop_width, crop_height)
        end
        local scaled = RenderImage:scaleBlitBuffer(crop, job.width, job.height, false)
        local ok, written, err = pcall(scaled.writePNG, scaled, path)
        if scaled ~= crop then scaled:free() end
        if not ok then error(written, 0) end
        assert(written, err)
    end
    if not previous then
        local mode = lfs.symlinkattributes(setup, "mode")
        assert(not mode or mode == "file", "KOReader setup cover path is already in use")
        publishFile(setup, encode, public_mode)
        self.setup_key = job.key
        return "setup"
    end

    local token = random.uuid()
    local directory = self.bridge.directory
    assert(self.bridge.backup_directory, "KOReader private backup folder is unavailable")
    local swap = {
        job = job,
        previous = previous,
        previous_modified = lfs.symlinkattributes(previous, "modification"),
        backup = self.bridge.backup_directory .. "/" .. prefix .. token .. ".bak",
        next_path = directory .. "/" .. prefix .. token .. ".png",
    }
    self.pending = swap
    publishFile(swap.backup, function(path) copyFile(previous, path) end, private_mode)
    publishFile(swap.next_path, encode, public_mode, nextTimestamp(directory))
    local mode, selected = self.bridge.readSelection()
    assert(mode == fixed_custom and selected == previous and self:isManaged(previous), "iReader screensaver selection changed")
    assert(os.remove(previous))
    swap.removed = true
    assert(self.bridge.notifySystem())
end

function SleepCover:poll(remaining)
    local mode, selected, err = self.bridge.readSelection()
    if selected == self.pending.next_path then
        self:complete()
    elseif not err and mode == fixed_custom and remaining > 0 then
        self.schedule(0.2, function() self:poll(remaining - 1) end)
    else
        self:complete(err or "iReader did not select the new cover")
    end
end

function SleepCover:complete(reason)
    local swap = self.pending
    local mode, selected, read_error = self.bridge.readSelection()
    local success = not read_error and selected == swap.next_path
    local keep_backup = false
    if success then
        self.last_key, self.last_selected = swap.job.key, swap.next_path
    else
        if swap.removed and (read_error or not selected or selected == "" or selected == swap.previous) then
            local restored, restore_error = pcall(publishFile, swap.previous,
                function(path) copyFile(swap.backup, path) end, public_mode, swap.previous_modified)
            if restored and mode == fixed_custom then
                self.bridge.notifySystem()
            elseif not restored then
                keep_backup = true
                reason = tostring(reason) .. "; could not restore previous cover: " .. tostring(restore_error)
            end
        end
        if not read_error then os.remove(swap.next_path) end
    end
    if not keep_backup then os.remove(swap.backup) end
    self.pending = nil
    swap.job.report(success and "ready" or "error", reason)
    self:start()
end

return SleepCover
