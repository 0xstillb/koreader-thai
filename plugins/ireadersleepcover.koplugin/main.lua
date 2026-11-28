local Device = require("device")
if not Device:isAndroid() then
    return { disabled = true }
end

local android = require("android")
local lfs = require("libs/libkoreader-lfs")
local bridge = require("device/android/ireadersleepcoverbridge")
local function isIReader()
    if lfs.attributes(bridge.directory, "mode") == "directory" then return true end
    for _, field in ipairs({ "manufacturer", "brand", "model", "product" }) do
        local value = (android.prop[field] or ""):lower()
        if value:find("ireader", 1, true) or value:find("zhangyue", 1, true) then
            return true
        end
    end
    return false
end
if not isIReader() then
    return { disabled = true }
end

local BookInfo = require("apps/filemanager/filemanagerbookinfo")
local DocSettings = require("docsettings")
local InfoMessage = require("ui/widget/infomessage")
local RenderImage = require("ui/renderimage")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local logger = require("logger")
local _ = require("gettext")

local setting = "ireader_sleep_cover"
local publisher = require("device/android/ireadersleepcover"):new{
    bridge = bridge,
    schedule = function(delay, action) UIManager:scheduleIn(delay, action) end,
}

local IReaderSleepCover = WidgetContainer:extend{ name = "ireadersleepcover" }

function IReaderSleepCover:init()
    self.ui.menu:registerToMainMenu(self)
end

local function getImage(document)
    local image = BookInfo:getCoverImage(document)
    if not image then return end
    local width, height = image:getWidth(), image:getHeight()
    local screen_width, screen_height = Device.screen:getWidth(), Device.screen:getHeight()
    local scale = math.min(1, math.min(screen_width, screen_height) / width,
        math.max(screen_width, screen_height) / height)
    if scale < 1 then
        local ok, resized = pcall(RenderImage.scaleBlitBuffer, RenderImage, image,
            math.max(1, width * scale), math.max(1, height * scale), false)
        if not ok then
            image:free()
            error(resized, 0)
        end
        if resized ~= image then image:free() end
        image = resized
    end
    return image
end

function IReaderSleepCover:updateCover()
    local document = self.document
    if not document or not G_reader_settings:isTrue(setting) then return end
    UIManager:nextTick(function()
        if self.document ~= document or not G_reader_settings:isTrue(setting) then return end
        local image_path = DocSettings:findCustomCoverFile(document.file) or document.file
        local key = document.file .. "\n" .. image_path .. "\n" .. tostring(lfs.attributes(image_path, "modification"))
        publisher:request{
            owner = self,
            key = key,
            getImage = function() return getImage(document) end,
            report = function(status, err)
                if err then logger.warn("iReader sleep cover:", err) end
                if self.document ~= document or not G_reader_settings:isTrue(setting) then return end
                if self.last_status == status then return end
                self.last_status = status
                local message
                if status == "setup" then
                    message = _("On iReader, go to Settings → Display → Screensaver → Custom. Select the KOReader cover and choose Fixed.")
                elseif status == "error" then
                    message = _("Could not update the iReader sleep cover. Check the Custom screensaver setting and folder access.")
                end
                if message then UIManager:show(InfoMessage:new{ text = message, timeout = 10 }) end
            end,
        }
    end)
end

function IReaderSleepCover:onReaderReady()
    self.document = self.ui.document
    self:updateCover()
end

function IReaderSleepCover:onResume()
    self:updateCover()
end

function IReaderSleepCover:onCloseDocument()
    self.document = nil
    publisher:cancel(self)
end

function IReaderSleepCover:addToMainMenu(menu_items)
    menu_items.ireadersleepcover = {
        text = _("Show book cover on iReader sleep screen"),
        checked_func = function() return G_reader_settings:isTrue(setting) end,
        help_text = _("Open a book with a cover, then select the KOReader image in the iReader Custom screensaver menu using Fixed mode."),
        callback = function()
            G_reader_settings:flipNilOrFalse(setting)
            self.last_status = nil
            if G_reader_settings:isTrue(setting) then
                self:updateCover()
            else
                publisher:cancel(self)
            end
        end,
    }
end

return IReaderSleepCover
