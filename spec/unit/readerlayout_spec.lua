describe("Saving an EPUB layout in the background", function()
    local ReaderRolling, ProgressbarDialog, UIManager, ffiutil
    local callbacks, progress, exited, redraw, shown, standby, outcomes, state

    setup(function()
        require("commonrequire")
        ReaderRolling = require("apps/reader/modules/readerrolling")
        ProgressbarDialog = require("ui/widget/progressbardialog")
        UIManager = require("ui/uimanager")
        ffiutil = require("ffi/util")
    end)

    before_each(function()
        callbacks = {}
        state = { [0] = 100, 0, 0, 0 }
        exited, redraw, shown, standby, outcomes = false, true, false, 0, {}
        stub(UIManager, "scheduleIn", function(_, _, callback)
            table.insert(callbacks, callback)
        end)
        stub(UIManager, "unschedule", function(_, callback)
            for i = #callbacks, 1, -1 do
                if callbacks[i] == callback then
                    table.remove(callbacks, i)
                end
            end
        end)
        stub(UIManager, "preventStandby", function() standby = standby + 1 end)
        stub(UIManager, "allowStandby", function() standby = standby - 1 end)
        stub(ffiutil, "isSubProcessDone", function() return exited end)
        stub(ffiutil, "terminateSubProcess")
        stub(ProgressbarDialog, "new", function(_, options)
            progress = options
            progress.show = function() shown = true end
            progress.close = function(self)
                shown = false
                if self.dismiss_callback then
                    self.dismiss_callback()
                end
            end
            progress.reportProgress = spy.new(function() return redraw end)
            return progress
        end)
        ReaderRolling:_saveBackgroundLayout(42, state, function(saved)
            table.insert(outcomes, saved)
        end)
        assert.is_true(shown)
        assert.are.equal(1, standby)
        assert.are.equal(1, state[1])
    end)

    after_each(function()
        ProgressbarDialog.new:revert()
        ffiutil.terminateSubProcess:revert()
        ffiutil.isSubProcessDone:revert()
        UIManager.allowStandby:revert()
        UIManager.preventStandby:revert()
        UIManager.unschedule:revert()
        UIManager.scheduleIn:revert()
    end)

    local function poll()
        assert(table.remove(callbacks, 1))()
    end

    it("retries a progress update the screen has not drawn yet", function()
        state[2] = 37
        redraw = false
        poll()
        redraw = true
        poll()
        poll()
        assert.spy(progress.reportProgress).was.called(2)
        assert.spy(progress.reportProgress).was.called_with(progress, 35)
    end)

    it("waits for the worker to exit even after it reports a saved cache", function()
        state[3] = 1
        poll()
        assert.are.same({}, outcomes)
        assert.is_true(shown)
        exited = true
        poll()
        assert.are.same({ true }, outcomes)
        assert.is_false(shown)
        assert.are.equal(0, standby)
        assert.are.same({}, callbacks)
    end)

    it("requests a normal reopen when the worker exits without saving", function()
        exited = true
        poll()
        assert.are.same({ false }, outcomes)
        assert.is_false(shown)
        assert.are.equal(0, standby)
        assert.are.same({}, callbacks)
    end)

    it("cleans up the old worker without reopening its book if another book opens", function()
        progress:onShowingReader()
        assert.stub(ffiutil.terminateSubProcess).was.called_with(42)
        assert.is_false(shown)
        assert.are.equal(0, standby)
        exited = true
        poll()
        assert.are.same({}, outcomes)
        assert.are.same({}, callbacks)
    end)
end)

describe("Starting an EPUB layout in the background", function()
    local ReaderRolling, Geom, Screen, UIManager

    setup(function()
        require("commonrequire")
        ReaderRolling = require("apps/reader/modules/readerrolling")
        Geom = require("ui/geometry")
        Screen = require("device").screen
        UIManager = require("ui/uimanager")
    end)

    it("refreshes the 0% badge when the layout worker starts", function()
        local dialog = {}
        local rolling = setmetatable({
            view = {
                dialog = dialog,
                flipping = { getRefreshRegion = function() return Geom:new{ x = 9, y = 4, w = 30, h = 15 } end }, -- unscaled_size_check: ignore (fixed test region)
            },
            _rerenderInBackground = function() return 42 end,
        }, { __index = ReaderRolling })
        local refresh
        local dirty = stub(UIManager, "setDirty", function(_, widget, mode, region)
            refresh = { widget, mode, region.x, region.y, region.w, region.h }
        end)
        finally(function()
            rolling:tearDownRerenderingAutomation()
            dirty:revert()
        end)

        rolling:setupRerenderingAutomation()
        rolling._stepRerenderingAutomation(rolling.RENDERING_STATE.PARTIALLY_RERENDERED)
        assert.are.equal(0, rolling.background_render_percent)
        rolling._stepRerenderingAutomation(rolling.RENDERING_STATE.FULL_RENDERING_IN_BACKGROUND)

        assert.are.equal(42, rolling._current_rerendering_pid)
        assert.are.same({ dialog, "ui", 0, 4, Screen:getWidth(), 15 }, refresh)
    end)

    it("clears the 100% badge while waiting to apply the completed layout", function()
        local dialog = {}
        local reload = spy.new(function() end)
        local rolling = setmetatable({
            ui = { highlight = {}, reloadDocument = reload },
            view = {
                dialog = dialog,
                flipping = { getRefreshRegion = function() return Geom:new{ x = 9, y = 4, w = 30, h = 15 } end }, -- unscaled_size_check: ignore (fixed test region)
            },
        }, { __index = ReaderRolling })
        local widget = { name = "ConfirmBox" }
        local now = 0
        local top = stub(UIManager, "getTopmostVisibleWidget", function() return widget end)
        local clock = stub(UIManager, "getTime", function() return now end)
        local refresh
        local dirty = stub(UIManager, "setDirty", function(_, target, mode, region)
            refresh = { target, mode, region.x, region.y, region.w, region.h }
        end)
        finally(function()
            rolling:tearDownRerenderingAutomation()
            dirty:revert()
            clock:revert()
            top:revert()
        end)

        rolling:setupRerenderingAutomation()
        rolling._stepRerenderingAutomation(rolling.RENDERING_STATE.FULL_RENDERING_READY)
        assert.are.equal(100, rolling.background_render_percent)
        refresh = nil
        rolling._stepRerenderingAutomation()
        assert.is_nil(rolling.background_render_percent)
        assert.are.equal(rolling.RENDERING_STATE.FULL_RENDERING_READY, rolling.rendering_state)
        assert.are.same({ dialog, "ui", 0, 4, Screen:getWidth(), 15 }, refresh)
        assert.spy(reload).was_not.called()

        widget = { name = "ReaderUI" }
        now = require("ui/time").s(6)
        rolling._stepRerenderingAutomation()
        assert.is_nil(rolling.background_render_percent)
        rolling._stepRerenderingAutomation()
        assert.spy(reload).was.called(1)
    end)
end)
