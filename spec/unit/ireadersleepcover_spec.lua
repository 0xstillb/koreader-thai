describe("iReader sleep cover", function()
    local lfs, SleepCover, Blitbuffer, RenderImage
    local directory, store, callbacks, statuses, mode, selected, broadcasts, on_broadcast, setup_cover

    setup(function()
        require("commonrequire")
        lfs = require("libs/libkoreader-lfs")
        SleepCover = require("device/android/ireadersleepcover")
        Blitbuffer = require("ffi/blitbuffer")
        RenderImage = require("ui/renderimage")
    end)

    local function write(path, data)
        local file = assert(io.open(path, "wb"))
        assert(file:write(data))
        assert(file:close())
    end

    local function read(path)
        local file = assert(io.open(path, "rb"))
        local data = file:read("*a")
        file:close()
        return data
    end

    local function request(book, encode_error)
        store:request{
            owner = book,
            key = book,
            width = 24, -- unscaled_size_check: ignore (fixed test image)
            height = 32, -- unscaled_size_check: ignore (fixed test image)
            getImage = function()
                return {
                    getWidth = function() return 24 end,
                    getHeight = function() return 32 end,
                    writePNG = function(_, path)
                        if encode_error then return false, encode_error end
                        write(path, book)
                        return true
                    end,
                    free = function() end,
                }
            end,
            report = function(status) statuses[#statuses + 1] = status end,
        }
    end

    local function poll()
        for _ = 1, 60 do
            local callback = table.remove(callbacks, 1)
            if not callback then return end
            callback()
        end
        error("The iReader selection poll did not finish")
    end

    before_each(function()
        directory = os.tmpname()
        os.remove(directory)
        assert(lfs.mkdir(directory))
        assert(lfs.mkdir(directory .. "/private"))
        setup_cover = directory .. "/koreader_ireader_cover_setup.png"
        statuses, callbacks = {}, {}
        mode, selected, on_broadcast, broadcasts = "3,2", nil, nil, 0
        store = SleepCover:new{
            bridge = {
                directory = directory,
                backup_directory = directory .. "/private",
                readSelection = function() return mode, selected end,
                notifySystem = function()
                    broadcasts = broadcasts + 1
                    if on_broadcast then on_broadcast() end
                    return true
                end,
            },
            schedule = function(_, callback) callbacks[#callbacks + 1] = callback end,
        }
    end)

    after_each(function()
        for name in lfs.dir(directory .. "/private") do
            if name ~= "." and name ~= ".." then os.remove(directory .. "/private/" .. name) end
        end
        lfs.rmdir(directory .. "/private")
        for name in lfs.dir(directory) do
            if name ~= "." and name ~= ".." then os.remove(directory .. "/" .. name) end
        end
        lfs.rmdir(directory)
    end)

    it("creates a setup cover while the user has a different image selected", function()
        selected = directory .. "/readest_ireader_cover_setup.png"
        write(selected, "other app")
        request("first book")
        assert.are.same({ "setup" }, statuses)
        assert.are.equal("first book", read(setup_cover))
        assert.are.equal("other app", read(selected))
        assert.are.equal(0, broadcasts)
    end)

    it("fills the portrait screen for both the setup and replacement cover", function()
        local function requestCover(book, getImage)
            store:request{
                owner = book,
                key = book,
                width = 24, -- unscaled_size_check: ignore (fixed test panel)
                height = 32, -- unscaled_size_check: ignore (fixed test panel)
                getImage = getImage,
                report = function(status) statuses[#statuses + 1] = status end,
            }
        end
        local function assertFullCover(path, shade)
            local image = assert(RenderImage:renderImageFile(path))
            local width, height = image:getWidth(), image:getHeight()
            local first, last = image:getPixel(0, 0):getColor8().a, image:getPixel(width - 1, height - 1):getColor8().a
            image:free()
            assert.are.same({ 24, 32, shade, shade }, { width, height, first, last })
        end

        requestCover("tall cover", function()
            local cover = Blitbuffer.new(12, 24, Blitbuffer.TYPE_BB8)
            cover:fill(Blitbuffer.COLOR_WHITE)
            cover:paintRect(0, 4, 12, 16, Blitbuffer.COLOR_BLACK)
            return cover
        end)
        assert.are.same({ "setup" }, statuses)
        assertFullCover(setup_cover, 0)

        selected = setup_cover
        on_broadcast = function() selected = store.pending.next_path end
        requestCover("wide cover", function()
            local cover = Blitbuffer.new(24, 16, Blitbuffer.TYPE_BB8)
            cover:fill(Blitbuffer.COLOR_BLACK)
            cover:paintRect(6, 0, 12, 16, Blitbuffer.COLOR_WHITE)
            return cover
        end)
        assert.are.same({ "setup", "ready" }, statuses)
        assertFullCover(selected, 255)
    end)

    it("replaces its selected cover with the newest image and keeps another app's image", function()
        local other = directory .. "/personal.png"
        write(other, "personal")
        local future = os.time() + 60
        assert(lfs.touch(other, future, future))
        request("first book")
        selected = setup_cover
        on_broadcast = function()
            selected = store.pending.next_path
        end
        request("second book")
        assert.are.same({ "setup", "ready" }, statuses)
        assert.are.equal("second book", read(selected))
        assert.is_true(lfs.attributes(selected, "modification") > future)
        assert.is_nil(lfs.attributes(setup_cover))
        assert.are.equal("personal", read(other))
        request("second book")
        assert.are.equal(1, broadcasts)
    end)

    it("restores the selected cover if the firmware does not pick the replacement", function()
        request("first book")
        selected = setup_cover
        request("second book")
        local replacement = store.pending.next_path
        assert.is_nil(lfs.attributes(setup_cover))
        poll()
        assert.are.same({ "setup", "error" }, statuses)
        assert.are.equal("first book", read(setup_cover))
        assert.is_nil(lfs.attributes(replacement))
        assert.are.equal(2, broadcasts)
    end)

    it("keeps the selected cover if the PNG encoder fails", function()
        request("first book")
        selected = setup_cover
        request("second book", "Cannot encode PNG")
        assert.are.same({ "setup", "error" }, statuses)
        assert.are.equal("first book", read(setup_cover))
        assert.are.equal(0, broadcasts)
        assert.is_nil(store.pending)
    end)

    it("publishes the latest queued book after a cover selection completes", function()
        request("first book")
        selected = setup_cover
        request("second book")
        request("third book")
        request("fourth book")
        selected = store.pending.next_path
        on_broadcast = function() selected = store.pending.next_path end
        poll()
        assert.are.same({ "setup", "ready", "ready" }, statuses)
        assert.are.equal("fourth book", read(selected))
    end)
end)
