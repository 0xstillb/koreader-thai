describe("PDF document module", function()
    local DocumentRegistry

    setup(function()
        require("commonrequire")
        DocumentRegistry = require("document/documentregistry")
    end)

    local doc
    it("should open document", function()
        local sample_pdf = "spec/front/unit/data/tall.pdf"
        doc = DocumentRegistry:openDocument(sample_pdf)
        assert.truthy(doc)
    end)
    it("should get page dimensions", function()
        local dimen = doc:getPageDimensions(1, 1, 0)
        assert.are.same(dimen.w, 567)
        assert.are.same(dimen.h, 1418)
    end)
    it("should get cover image", function()
        local image = doc:getCoverPageImage()
        assert.truthy(image)
        assert.are.same(320, image:getWidth())
        assert.are.same(800, image:getHeight())
    end)
    local pos0 = {page = 1, x = 0, y = 20}
    local pos1 = {page = 1, x = 300, y = 120}
    local pboxes = {
        {x = 26, y = 42, w = 240, h = 22},
        {x = 48, y = 82, w = 185, h = 22},
    }
    it("should clip page rect to PNG file", function()
        doc:clipPagePNGFile(pos0, pos1, nil, nil, "/tmp/clip0.png")
        doc:clipPagePNGFile(pos0, pos1, pboxes, "lighten", "/tmp/clip1.png")
    end)
    it("should clip page rect to PNG string", function()
        local clip0 = doc:clipPagePNGString(pos0, pos1, nil, nil)
        assert.truthy(clip0)
        local clip1 = doc:clipPagePNGString(pos0, pos1, pboxes, "lighten")
        assert.truthy(clip1)
    end)
    it("should close document", function()
        doc:close()
    end)
end)

describe("EPUB document module", function()
    local DocumentRegistry, cre

    setup(function()
        require("commonrequire")
        cre = require("libs/libkoreader-cre")
        DocumentRegistry = require("document/documentregistry")
    end)

    local doc
    it("should open document", function()
        doc = DocumentRegistry:openDocument("spec/front/unit/data/juliet.epub")
        assert.truthy(doc)
    end)
    it("should get cover image", function()
        local image = doc:getCoverPageImage()
        assert.truthy(image)
        assert.are.same(520, image:getWidth())
        assert.are.same(800, image:getHeight())
    end)
    it("should register droid sans fallback", function()
        local face_list = cre.getFontFaces()
        local has_droid_sans = false
        for i, v in ipairs(face_list) do
            if v == "Droid Sans Mono" then
                has_droid_sans = true
                break
            end
        end
        assert.is_true(has_droid_sans)
        assert.is_true(#face_list >= 10)
    end)
    it("should close document", function()
        doc:close()
    end)
end)

describe("crengine Thai justification", function()
    local DocumentRegistry
    local doc, filename

    setup(function()
        require("commonrequire")
        DocumentRegistry = require("document/documentregistry")
    end)

    teardown(function()
        if doc then doc:close() end
        if filename then os.remove(filename) end
    end)

    it("should adjust Thai glyph spacing without changing line breaks or English text", function()
        local temp = os.tmpname()
        os.remove(temp)
        filename = temp .. ".html"
        local fixture = assert(io.open(filename, "w"))
        fixture:write([[<!doctype html><html lang="th"><head><meta charset="utf-8"></head><body>
<p style="text-align: justify">ภาษาไทยอ่านง่าย ]], string.rep("หนังสือภาษาไทยอ่านสนุก ", 6), [[</p>
<p lang="en" style="text-align: justify">English words stay the same when the Thai justification option is enabled.</p>
</body></html>]])
        fixture:close()

        doc = assert(DocumentRegistry:openDocument(filename))
        doc:setViewDimen({ w = 280, h = 640 })
        doc:setFontFace("Sarabun")
        doc:setFontSize(25)
        doc:setFontKerning(3)
        doc:render()

        local function sample(text, count)
            local matches = assert(doc:findText(text, 0, 0, false, nil, false, 1))
            local xp = matches[1].start
            local xs, ys = {}, {}
            for i = 1, count do
                ys[i], xs[i] = doc:getPosFromXPointer(xp)
                xp = doc:getNextVisibleChar(xp)
            end
            return xs, ys
        end

        local thai_x, thai_y = sample("ภาษาไทยอ่านง่าย", 12)
        local english_x, english_y = sample("English words", 12)
        doc:setThaiJustify(1)
        doc:render()
        local justified_thai_x, justified_thai_y = sample("ภาษาไทยอ่านง่าย", 12)
        local justified_english_x, justified_english_y = sample("English words", 12)

        assert.are_not.same(thai_x, justified_thai_x)
        assert.are.same(thai_y, justified_thai_y)
        assert.are.same(english_x, justified_english_x)
        assert.are.same(english_y, justified_english_y)

        doc:setThaiJustify(0)
        doc:render()
        local restored_thai_x = sample("ภาษาไทยอ่านง่าย", 12)
        assert.are.same(thai_x, restored_thai_x)
    end)
end)

describe("EPUB initial partial rendering", function()
    local Archiver, DocumentRegistry, LuaSettings, ReaderRolling
    local doc, filename, cache_path

    setup(function()
        require("commonrequire")
        Archiver = require("ffi/archiver")
        DocumentRegistry = require("document/documentregistry")
        LuaSettings = require("luasettings")
        ReaderRolling = require("apps/reader/modules/readerrolling")
    end)

    teardown(function()
        if doc then doc:close() end
        if cache_path then os.remove(cache_path) end
        if filename then os.remove(filename) end
    end)

    it("should resume a chapter, lay out a bookmark on demand, and finish layout on reopening", function()
        local temp = os.tmpname()
        os.remove(temp)
        filename = temp .. ".epub"
        local archive = Archiver.Writer:new{}
        assert(archive:open(filename, "epub"))
        archive:setZipCompression("store") -- Keep it large enough for crengine's disk cache.
        assert(archive:addFileFromMemory("mimetype", "application/epub+zip"))
        assert(archive:addFileFromMemory("META-INF/container.xml", [[
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles>
<rootfile full-path="content.opf" media-type="application/oebps-package+xml"/></rootfiles></container>]]))

        local manifest, spine = {}, {}
        local paragraph = "<p>" .. string.rep("ภาษาไทย and English text for testing the layout of a long EPUB. ", 24) .. "</p>"
        for i = 1, 5 do
            local id = "chapter" .. i
            local href = id .. ".xhtml"
            manifest[i] = string.format('<item id="%s" href="%s" media-type="application/xhtml+xml"/>', id, href)
            spine[i] = string.format('<itemref idref="%s"/>', id)
            assert(archive:addFileFromMemory(href,
                '<html xmlns="http://www.w3.org/1999/xhtml" lang="th"><head><title>' .. id .. '</title></head><body>'
                .. string.rep(paragraph, i == 2 and 4 or 88) .. '</body></html>'))
        end
        assert(archive:addFileFromMemory("content.opf", [[
<package version="2.0" unique-identifier="id" xmlns="http://www.idpf.org/2007/opf">
<metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:identifier id="id">partial-render-test</dc:identifier>
<dc:title>Partial render test</dc:title><dc:language>th</dc:language></metadata><manifest>]]
            .. table.concat(manifest) .. '</manifest><spine>' .. table.concat(spine) .. '</spine></package>'))
        archive:close()

        local function openBook(resume, width)
            doc = assert(DocumentRegistry:openDocument(filename))
            doc:setupDefaultView()
            doc:setViewDimen({ w = width or 600, h = 800 })
            doc:setFontFace("Sarabun")
            doc:setBlockRenderingFlags(0x03375131) -- Book rendering mode.
            assert.is_true(doc:loadDocument())
            local rolling = { partial_rerendering = true, ui = { document = doc }, xpointer = resume }
            ReaderRolling.onPreRenderDocument(rolling, LuaSettings:wrap({}))
        end

        local resume = "/body[1]/DocFragment[3]/body[1]/p[8]"
        local bookmark = "/body[1]/DocFragment[5]/body[1]/p[8]"
        local short_chapter = "/body[1]/DocFragment[2]/body[1]/p[2]"
        openBook(resume)
        assert.is_true(doc:isXPointerInDocument(resume))
        assert.is_true(doc:isXPointerInDocument(bookmark))
        doc:render()
        cache_path = doc:getCacheFilePath()
        assert.is_true(doc:isRerenderingDelayed())
        local opening_layouts = doc:getPartialRerenderingsCount()
        assert.is_true(opening_layouts >= 1 and opening_layouts <= 2)
        assert.is_true(doc:getPageFromXPointer(resume) > 1)
        assert.are.equal(opening_layouts, doc:getPartialRerenderingsCount())

        -- Opening the resume location must leave unrelated short chapters
        -- unformatted until the reader actually visits them.
        doc:gotoXPointer(short_chapter)
        assert.is_true(doc:isXPointerInCurrentPage(short_chapter))
        assert.are.equal(opening_layouts + 1, doc:getPartialRerenderingsCount())

        doc:gotoXPointer(bookmark)
        assert.is_true(doc:isXPointerInCurrentPage(bookmark))
        assert.are.equal(opening_layouts + 2, doc:getPartialRerenderingsCount())
        assert.is_true(doc:enablePartialRerendering(false))
        doc:render()
        local pages = doc:getPageCount()
        local bookmark_page = doc:getPageFromXPointer(bookmark)
        doc:close()
        doc = nil

        openBook(bookmark)
        assert.is_true(doc:hasCacheFile())
        doc:render()
        assert.is_false(doc:isRerenderingDelayed())
        assert.are.equal(pages, doc:getPageCount())
        assert.are.equal(bookmark_page, doc:getPageFromXPointer(bookmark))
        doc:close()
        doc = nil

        -- A different width makes the cached pages unusable and requires a complete render.
        openBook(bookmark, 520)
        assert.is_true(doc:hasCacheFile())
        doc:render()
        assert.is_false(doc:isRerenderingDelayed())
        assert.is_true(doc:isCacheFileStale())
    end)

    it("keeps GrimmLink sessions on exact EPUB pages without changing preferences", function()
        local config = LuaSettings:wrap({ partial_md5_checksum = "abc" })
        local doc = { file = "Novel.EPUB", setInitialPartialRendering = spy.new(function() end) }
        local plugin = { enabled = true }
        local rolling = { partial_rerendering = true, ui = { document = doc, grimmlink = plugin } }
        for _, check in ipairs({
            function() return true end,
            function() error("tracking database unavailable") end,
        }) do
            plugin.isTrackingEnabled = check
            ReaderRolling.onPreRenderDocument(rolling, config)
            assert.is_true(rolling._exact_progress)
            assert.is_true(rolling.partial_rerendering)
            assert.spy(doc.setInitialPartialRendering).was_not_called()
        end
        plugin.isTrackingEnabled = function(_, hash, path)
            return hash ~= "abc" or path ~= doc.file
        end
        ReaderRolling.onPreRenderDocument(rolling, config)
        assert.is_false(rolling._exact_progress)
        assert.spy(doc.setInitialPartialRendering).was_called(1)
        plugin.enabled = false
        ReaderRolling.onPreRenderDocument(rolling, config)
        assert.spy(doc.setInitialPartialRendering).was_called(2)
    end)

    it("should use full layout for a saved percentage without an XPointer", function()
        local config = LuaSettings:wrap({ last_percent = 0.50 })
        local document = { setInitialPartialRendering = spy.new(function() end) }
        ReaderRolling.onPreRenderDocument({ partial_rerendering = true, ui = { document = document } }, config)
        assert.spy(document.setInitialPartialRendering).was_not_called()
    end)

    it("should use full layout on a reader reload if it cannot use a cache", function()
        local document = { setInitialPartialRendering = spy.new(function() end) }
        ReaderRolling.onPreRenderDocument({ partial_rerendering = true, ui = { document = document, reloading = true } },
            LuaSettings:wrap({}))
        assert.spy(document.setInitialPartialRendering).was_not_called()
    end)
end)
