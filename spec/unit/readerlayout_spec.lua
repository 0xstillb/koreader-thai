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
