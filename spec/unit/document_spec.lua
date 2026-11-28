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
