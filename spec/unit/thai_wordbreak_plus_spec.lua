describe("KOReader Plus Thai word breaking", function()
    it("uses a separate layout cache when enabled with the bundled dictionaries", function()
        require("commonrequire")
        local CreDocument = require("document/credocument")
        local DataStorage = require("datastorage")
        local lfs = require("libs/libkoreader-lfs")

        G_reader_settings:makeTrue("use_plus_thai_wordbreak")
        finally(function() G_reader_settings:delSetting("use_plus_thai_wordbreak") end)
        CreDocument:engineInit()

        assert.are.equal("directory", lfs.attributes(DataStorage:getCreCacheDir() .. "/thaiwordbreak-plus", "mode"))
    end)
end)
