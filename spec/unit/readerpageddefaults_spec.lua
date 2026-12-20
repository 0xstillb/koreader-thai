describe("PDF and CBZ view defaults", function()
    local Configurable, LuaSettings, PdfDocument, ReaderConfig, ReaderZooming

    setup(function()
        require("commonrequire")
        Configurable = require("configurable")
        LuaSettings = require("luasettings")
        PdfDocument = require("document/pdfdocument")
        ReaderConfig = require("apps/reader/modules/readerconfig")
        ReaderZooming = require("apps/reader/modules/readerzooming")
    end)

    local function openSettings(file, defaults, saved)
        local read = stub(G_reader_settings, "readSetting", function(_, key) return defaults[key] end)
        finally(function() read:revert() end)
        -- Only the file name and provider matter here. Avoid touching a real sidecar.
        local mupdf = require("ffi/mupdf")
        local open = stub(mupdf, "openDocument", function()
            return { isDocumentReflowable = function() return false end,
                     needsPassword = function() return false end }
        end)
        finally(function() open:revert() end)
        local function noop() end
        local doc = { file = file, configurable = Configurable:new(), info = {},
            updateColorRendering = noop, convertKoptToReflowableFontSize = noop,
            layoutDocument = noop, _readMetadata = noop }
        PdfDocument.init(doc)
        local panel = { document = doc, configurable = doc.configurable,
            registerKeyEvents = noop, initGesListener = noop }
        ReaderConfig.init(panel)
        local book = LuaSettings:wrap(saved)
        ReaderConfig.onReadSettings(panel, book)
        return {doc.configurable.page_scroll, ReaderZooming:initialZoomMode(doc, book)}
    end

    for _, name in ipairs({"story.PDF", "comic.CbZ"}) do
        it("fits one whole page by default for " .. name, function()
            assert.are.same({0, "page"}, openSettings(name, {}, {}))
        end)
        it("respects global scrolling and fit width for " .. name, function()
            assert.are.same({1, "pagewidth"}, openSettings(name,
                {kopt_page_scroll = 1, kopt_zoom_mode_type = 1}, {}))
        end)
        it("prefers book settings to global defaults for " .. name, function()
            assert.are.same({0, "contentheight"}, openSettings(name,
                {kopt_page_scroll = 1}, {kopt_page_scroll = 0, kopt_zoom_mode_genus = 3, kopt_zoom_mode_type = 0}))
        end)
    end

    for _, name in ipairs({"comic.cbr", "other.epub"}) do
        it("retains MuPDF defaults for " .. name, function()
            assert.are.same({1, "contentwidth"}, openSettings(name, {}, {}))
        end)
    end
end)
