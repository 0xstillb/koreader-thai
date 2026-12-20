-- Run from the KOReader root with Lua 5.1+ or LuaJIT. No installed plugins required.
local function noop() end
local function identity(x) return x end
local modules = {
    ["ui/widget/container/inputcontainer"] = {extend=function(_, t) return t end},
    ["ui/event"] = {new=function(_, name, value) return {name, value} end},
    ["ui/time"] = {s=identity, ms=identity},
    ["ui/uimanager"] = {unschedule=noop},
    logger = {dbg=noop},
    ffi = {sizeof=function() return 4 end, C={getpid=function() return 0 end}},
}
local env = setmetatable({
    require=function(name) return modules[name] or {} end,
    G_reader_settings={has=function() return false end},
}, {__index=_G})
local path = "frontend/apps/reader/modules/readerrolling.lua"
local chunk = setfenv and setfenv(assert(loadfile(path)),env) or assert(loadfile(path,"t",env))
local Rolling = chunk()
local function xp(i) return "/body/DocFragment["..i.."]/body/p/text().0" end
local function reader(mode)
    local doc = {file="novel.EPUB", page=1, count=1, info={doc_height=1000}, calls=0}
    function doc:setInitialPartialRendering(enabled, min, target)
        assert(enabled and min>0)
        self.calls,self.initial=self.calls+1,target
    end
    function doc:getVisiblePageCount() return 1 end
    function doc:getCurrentPage() return self.page end
    function doc:getCurrentPos() return self.pos or 0 end
    function doc:getPartialRerenderingsCount() return self.count end
    function doc:isXPointerInDocument(x) return x==xp(1) or x==xp(50) or x==xp(300) end
    function doc:resetCallCache() self.stale=false end
    function doc:_readMetadata() self.info.doc_height=40000 end
    function doc:getPageCount() return 400 end
    function doc:getPageFromXPointer(x)
        if self.stale then return 4 end
        if not self:isXPointerInDocument(x) then return 1 end -- native fallback
        self.count=self.count+1
        return tonumber(x:match("%[(%d+)%]"))
    end
    function doc:getPosFromXPointer(x) return 100*self:getPageFromXPointer(x) end
    function doc:gotoPage(n) self.page=n end
    function doc:gotoPos(n) self.pos=n end
    local ui={document=doc, dimen={h=100}, events={}}
    function ui:handleEvent(e) table.insert(self.events,e) end
    local view={view_mode=mode or "page",footer={getHeight=function() return 0 end},dim_area={clear=noop}}
    return setmetatable({ui=ui,view=view,partial_rerendering=true,rendering_state=1,
        xpointer=xp(1),current_page=1,current_pos=0}, {__index=Rolling}),doc
end
local total,failed=0,0
local function test(name,fn)
    total=total+1
    local ok,err=pcall(fn)
    if not ok then failed=failed+1; print("FAIL", name,err) end
end
local function tracking(value)
    return {enabled=true,isTrackingEnabled=function(_,hash,file)
        assert(hash=="hash" and file=="novel.EPUB")
        return value
    end}
end
local config={readSetting=function() return "hash" end,has=function() return false end}
for _,case in ipairs({
    {"absent",nil,false}, {"disabled",{enabled=false,isTrackingEnabled=error},false},
    {"untracked",tracking(false),false}, {"tracked",tracking(true),true},
    {"unknown",tracking(nil),true}, {"lookup failure",{enabled=true,isTrackingEnabled=error},true},
    {"old plugin",{enabled=true},true},
}) do
    test(case[1].." open and resume",function()
        local r,d=reader()
        r.ui.grimmlink=case[2]
        r.xpointer=xp(300)
        r:onPreRenderDocument(config)
        assert(r._exact_progress==case[3])
        assert(d.calls==(case[3] and 0 or 1))
        if not case[3] then assert(d.initial==xp(300)) end
    end)
end
for _,kind in ipairs({"reload","legacy","opt-out"}) do
    test(kind,function()
        local r,d=reader()
        r.ui.reloading=kind=="reload"
        r.partial_rerendering=kind~="opt-out"
        r.xpointer=nil
        r:onPreRenderDocument({has=function(_,key) return kind=="legacy" and key=="last_percent" end})
        assert(d.calls==0)
    end)
end
for _,mode in ipairs({"page","scroll"}) do
    for _,kind in ipairs({"absent","disabled","untracked"}) do
        test(kind.." "..mode.." bookmark, ToC, back",function()
            local r,d=reader(mode)
            if kind=="untracked" then r.ui.grimmlink=tracking(false)
            elseif kind=="disabled" then r.ui.grimmlink={enabled=false} end
            r:onPreRenderDocument(config)
            for _,n in ipairs({50,300,1}) do
                d.stale=true -- another fragment was laid out since the last draw
                assert(r:onGotoXPointer(xp(n)))
                assert(r.xpointer==xp(n))
                if mode=="page" then assert(d.page==n,"stale page "..d.page)
                else assert(d.pos==100*n,"clamped scroll "..tostring(d.pos)) end
            end
        end)
    end
    test(mode.." invalid target keeps current bookmark",function()
        local r,d=reader(mode)
        r.xpointer,d.page,d.pos=xp(50),50,5000
        assert(not r:onGotoXPointer(xp(999)))
        assert(r.xpointer==xp(50) and d.page==50 and d.pos==5000 and #r.ui.events==0)
    end)
end
test("scroll uses updated bounds after target is laid out",function()
    local r,d=reader("scroll")
    assert(r:onGotoXPointer(xp(300)))
    assert(d.pos==30000,"unexpected y "..d.pos)
end)
test("restore scroll bookmark before the background worker starts",function()
    local r,d=reader("scroll")
    r.rendering_state=nil
    function d:isRerenderingDelayed() return true end
    r:_gotoXPointer(xp(300))
    assert(d.pos==30000)
end)
test("changing from tracked to ordinary books never inherits the exact-layout guard",function()
    local r,d=reader()
    r.ui.grimmlink=tracking(true)
    r:onPreRenderDocument(config)
    r.ui.grimmlink=nil
    r:onPreRenderDocument(config)
    assert(not r._exact_progress and d.calls==1)
end)
test("non-EPUB jumps leave legacy providers alone",function()
    local r,d=reader()
    d.file="book.fb2"
    d.isXPointerInDocument=error
    d.resetCallCache=error
    function d:getPageFromXPointer() return 9 end
    assert(r:onGotoXPointer("/body/section/p") and d.page==9)
end)
test("complete layout does not reset caches for valid jumps",function()
    local r,d=reader()
    r.rendering_state=nil
    function d:isRerenderingDelayed() return false end
    d.resetCallCache=error
    r.ui.grimmlink=tracking(true)
    r:onPreRenderDocument(config)
    assert(r:onGotoXPointer(xp(300)) and d.page==300)
end)
test("direct document fallback also rejects missing EPUB targets",function()
    modules["document/document"]={extend=function(_, t) return t end}
    modules.logger.dbg=noop
    local file="frontend/document/credocument.lua"
    local load=setfenv and setfenv(assert(loadfile(file)),env) or assert(loadfile(file,"t",env))
    local Cre=load()
    local moves=0
    local d=setmetatable({file="book.epub",_document={
        isXPointerInDocument=function(_,x) return x==xp(50) end,
        gotoXPointer=function() moves=moves+1 end,
    }},{__index=Cre})
    assert(d:gotoXPointer(xp(999))==false and moves==0)
    d:gotoXPointer(xp(50))
    assert(moves==1)
end)
modules.device={isAndroid=function() return true end}
local available,total_ram=768,4096
modules.util={calcFreeMem=function() return available*1048576,total_ram*1048576 end}
local mode
env.G_reader_settings.readSetting=function(_,key,default)
    if key=="epub_lazy_loading" then return mode or default end
end
for _,spec in ipairs({
    {"default",nil,nil,2}, {"off","off",nil,false}, {"on","on",nil,2},
    {"disabled","auto",{enabled=false},2}, {"tracked","on",tracking(true),false},
    {"unknown","on",tracking(nil),false}, {"untracked","auto",tracking(false),2},
    {"low RAM","auto",nil,0,200}, {"mid RAM","auto",nil,1,400},
}) do
    test("lazy policy "..spec[1],function()
        local r,d=reader()
        mode,available=spec[2],spec[5] or 768
        r.ui.grimmlink=spec[3]
        d._document={getEpubImportStats=noop}
        local level,force=r:epubLoadOptions(config)
        assert(level==spec[4])
        if level then assert(force==(mode=="on")) end
    end)
end
test("no lazy override of reload, legacy progress, other formats or old native library",function()
    local r,d=reader()
    mode="on"
    assert(not r:epubLoadOptions(config))
    d._document={getEpubImportStats=noop}
    r.ui.reloading=true
    assert(not r:epubLoadOptions(config))
    r.ui.reloading=nil
    r.xpointer=nil
    assert(not r:epubLoadOptions({has=function() return true end}))
    d.file="example.fb2"
    assert(not r:epubLoadOptions(config))
end)
test("mid-session sync suppresses provisional page totals only",function()
    local r,d=reader()
    local plugin={getCurrentPageInfo=function() return 5,9 end}
    r.ui.grimmlink=plugin
    plugin.ui=r.ui
    function d:isRerenderingDelayed() return true end
    r:guardEpubProgress()
    assert(plugin:getCurrentPageInfo()==nil)
    r.rendering_state=nil
    function d:isRerenderingDelayed() return false end
    local page,pages=plugin:getCurrentPageInfo()
    assert(page==5 and pages==9)
end)
test("search completes partial layout once and keeps bookmark",function()
    local r,d=reader()
    local order={}
    d._lazy_epub=true
    function r:tearDownRerenderingAutomation() order[#order+1]="stop" end
    function d:enablePartialRerendering(b) assert(not b) order[#order+1]="disable" end
    function d:render() order[#order+1]="render" end
    function r:updatePos(force) assert(force) order[#order+1]="refresh" end
    r:prepareEpubSearch()
    r:prepareEpubSearch()
    assert(table.concat(order,",")=="stop,disable,render,refresh" and r.xpointer==xp(1))
end)
print(total-failed.." passed, "..failed.." failed")
assert(failed==0)
