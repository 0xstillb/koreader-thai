describe("Thai word breaking", function()
    it("loads the fiction word list and initializes the Thai layout cache", function()
        require("commonrequire")
        local CreDocument = require("document/credocument")
        local DataStorage = require("datastorage")
        local lfs = require("libs/libkoreader-lfs")
        local cre = require("libs/libkoreader-cre")

        local configure = cre.setThaiWordBreakDict
        local words_loaded
        local binding = stub(cre, "setThaiWordBreakDict", function(...)
            words_loaded = configure(...)
            return words_loaded
        end)
        finally(function() binding:revert() end)
        CreDocument:engineInit()

        assert.is_true(words_loaded > 0)
        assert.are.equal("directory", lfs.attributes(DataStorage:getCreCacheDir() .. "/thai-wordbreak", "mode"))
    end)
end)
