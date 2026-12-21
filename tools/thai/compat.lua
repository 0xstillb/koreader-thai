-- Offline by default. The optional live callback is supplied by the device lab.
local ffi = require("ffi")
if not os.getenv("LIVE_CHECK") then
ffi.cdef[[
int getpid(void); int getppid(void); int usleep(unsigned);
enum { PROT_READ=1, PROT_WRITE=2, MAP_SHARED=1, MAP_ANONYMOUS=32 };
void *mmap(void *, size_t, int, int, int, long);
int munmap(void *,size_t);
int fork(void); void _exit(int); int waitpid(int,int*,int);
int kill(int,int);
]]
end
local function nothing() end
local function identity(v) return v end
local modules = {
    ["ui/event"] = {new=function(_, name, value) return {name, value} end},
    ["ui/uimanager"] = {unschedule=nothing},
    ["ui/widget/container/inputcontainer"] = {extend=function(_,v) return v end},
    ["ui/time"] = {s=identity, ms=function(n) return n/1000 end},
    device = {isAndroid=function() return true end,enableCPUCores=nothing},
    logger = {dbg=nothing, warn=print},
    ["ffi/util"] = {
        isSubProcessDone=function(pid,wait)
            return ffi.C.waitpid(pid,nil,wait and 0 or 1)==pid
        end,
        terminateSubProcess=function(pid)
            assert(pid>0 and ffi.C.kill(pid,9)==0)
        end,
        usleep=function(delay) return ffi.C.usleep(delay) end,
        runInSubProcess=function(fn)
            local pid = ffi.C.fork()
            assert(pid >= 0)
            if pid == 0 then
                local ok, err=pcall(fn)
                if not ok then io.stderr:write(tostring(err),"\n") end
                ffi.C._exit(ok and 0 or 1)
            end
            return pid
        end,
    },
}
local env=setmetatable({require=function(name)
    return modules[name] or package.loaded[name] or {}
end,G_reader_settings={has=function() return false end}},{__index=_G})
local Rolling=setfenv(assert(loadfile("readerrolling.lua")),env)()
return function(d, book, xp, live)
    local doc = {file=book, _document=d}
    for _,method in ipairs({"getXPointer","getCurrentPage","getCurrentPos","enablePartialRerendering",
            "setInitialPartialRendering","setCallback","gotoXPointer","isRerenderingDelayed"}) do
        doc[method]=function(_,...) return d[method](d,...) end
    end
    function doc:getPageCount() return d:getPages() end
    local ui = {document=doc}
    local rolling=setmetatable({ui=ui,partial_rerendering=true,xpointer=xp,updateBatteryState=nothing},{__index=Rolling})
    ui.rolling=rolling
    local config = {has=function() return false end,readSetting=function() return "test-hash" end}
    local case=os.getenv("JUMP_CASE")
    if case and case~="tracked" and case~="handoff" then
        return dofile("jump.lua")(d, rolling, config, case)
    end
    if os.getenv("WORKER") then
        rolling:onPreRenderDocument(config)
        return function()
            assert(d:isRerenderingDelayed())
            local pid = rolling:_rerenderInBackground()
            local state = rolling._background_render_state
            local function pss(id)
                local f=io.open("/proc/"..id.."/smaps_rollup")
                if not f then return 0 end
                local v=f:read("*a"):match("Pss:%s+(%d+)")
                f:close()
                return tonumber(v) or 0
            end
            local combined=0
            rolling:onSuspend()
            assert(state[4] == 2)
            ffi.C.usleep(100000)
            if os.getenv("EARLY_CLOSE") then
                rolling._current_rerendering_pid=pid
                rolling.xpointer=d:getXPointer()
                ui.doc_settings={saveSetting=nothing}
                for _,name in ipairs({"getEPubCFIFromXPointer","getCacheFilePath","hasCacheFile",
                        "isBuiltDomStale","invalidateCacheFile"}) do
                    doc[name]=function(_,...) return d[name](d,...) end
                end
                rolling:onCloseDocument()
                assert(not rolling._current_rerendering_pid and state[3]==0)
                d:close()
                print("early close OK")
                return
            end
            rolling:onResume()
            assert(state[4] == 0)
            for i=1,300 do
                combined=math.max(combined,pss("self")+pss(pid))
                if state[0] == 100 then break end
                if os.getenv("LAZY") and i<=100 then
                    -- Read different XHTML entries while the fork is importing
                    -- the rest of the same archive. Verify the chapter identity.
                    local chapter=4500-37*i
                    local path="/body[1]/DocFragment["..chapter.."]/body[1]/p[1]/text()[1].0"
                    local stop=path:gsub("%.0$", ".35")
                    local text=d:getTextFromXPointers(path,stop,false)
                    assert(text and text:find(chapter..".1 ",1,true),
                        "expected chapter "..chapter.." during import, got "..tostring(text))
                end
                ffi.C.usleep(os.getenv("LAZY") and i<=100 and 10000 or 100000)
            end
            assert(state[0]==100, "worker timed out")
            d:close()
            state[1]=1
            local exit=ffi.new("int[1]")
            assert(ffi.C.waitpid(pid,exit,0)==pid and exit[0]==0 and state[3]==1)
            print("background render + suspend/resume + save OK, sampled combined PSS kB",combined)
        end
    end
    local plugin={ui=ui,enabled=true,send_reflowable_percentage=true}
    local deps={
        FIXED_PAGE_FORMATS={PDF=true}, REFLOWABLE_FORMATS={EPUB=true},
        safeToString=function(v) return tostring(v or "") end,
        isNonEmpty=function(x) return x and x~="" end,
        isNumericOnlyToken=function(x) return tonumber(x) ~= nil end,
        maybeNumber=function(x) return tonumber(x) end,
        normalizePercent=function(x) return math.floor(x*1000+0.5)/10 end,
        nowUtc=os.time, _=identity,
        safeMethodCall=function(o,key,...)
            if o and o[key] then return o[key](o,...),true end
        end,
        safeDispatchEvent=function(_,ev,location)
            assert(ev=="GotoXPointer")
            return rolling:onGotoXPointer(location),true
        end,
    }
    dofile("grimmlink_progress_controller.lua").install(plugin,deps)
    dofile("grimmlink_tracking_controller.lua").install(plugin,deps)
    ui.grimmlink=plugin
    plugin.db={isTrackingEnabled=function(_,hash,path)
        assert(hash=="test-hash" and path==book)
        return true
    end}
    if case then
        return dofile("jump.lua")(d, rolling, config, case)
    end
    -- Use the reader event path for standalone plugin checks too.
    rolling.view={view_mode="page"}
    ui.handleEvent=nothing
    for _,name in ipairs({"isXPointerInDocument","getPageFromXPointer","getVisiblePageCount","gotoPage"}) do
        doc[name]=function(_,...) return d[name](d,...) end
    end
    local calls=0
    local set_initial = doc.setInitialPartialRendering
    doc.setInitialPartialRendering=function() calls=calls+1 end
    local db=plugin.db
    plugin.db={isTrackingEnabled=function() return false end}
    rolling:onPreRenderDocument(config)
    assert(not rolling._exact_progress and calls==1)
    plugin.enabled=false
    rolling:onPreRenderDocument(config)
    assert(not rolling._exact_progress and calls==2)
    plugin.enabled=true
    plugin.db=db
    doc.setInitialPartialRendering=set_initial
    rolling:onPreRenderDocument(config)
    assert(rolling._exact_progress and rolling.partial_rerendering)
    return function()
        assert(not d:isRerenderingDelayed())
        if live then return live.check(d, plugin) end
        local snapshot=plugin:getCurrentProgressSnapshot("test-hash",book,11,12)
        local payload=plugin:prepareNativeProgressPayload(snapshot)
        assert(payload.currentPage>1 and payload.totalPages==d:getPages())
        assert(payload.location:find("DocFragment",1,true) and payload.progress==payload.location)
        assert(math.abs(payload.percentage-100*payload.currentPage/d:getPages())<=0.051)
        d:gotoPage(1)
        assert(plugin:applyRemoteProgress(payload))
        assert(d:getCurrentPage()==payload.currentPage)
        assert(d:getXPointer()==payload.location)
        assert(d:isXPointerInCurrentPage(payload.location))
        assert(not plugin:applyRemoteProgress({fileFormat="EPUB",progress="123"}))
        print("GrimmLink roundtrip OK",payload.location,payload.currentPage,payload.totalPages,payload.percentage)
        d:close()
    end
end
