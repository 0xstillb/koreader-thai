-- Device integration. Get anchors from a full layout, never assume page == fragment.
return function(d,r,config,case)
    local ui=r.ui
    local doc=ui.document
    local scroll=os.getenv("JUMP_SCROLL")
    local fixture=assert(os.getenv("ANCHORS"))
    local function noop() end
    ui.dimen={h=1680}
    ui.handleEvent=function(_,e)
        if e[1]=="PageUpdate" then r.current_page=e[2] end
        if e[1]=="PosUpdate" then r.current_pos=e[2] end
    end
    r.view={view_mode=scroll and "scroll" or "page",footer={getHeight=function() return 0 end},
        dim_area={clear=noop}}
    for _,name in ipairs({"isXPointerInDocument","getPageFromXPointer","getPosFromXPointer",
            "getVisiblePageCount","getPartialRerenderingsCount","gotoPage","gotoPos"}) do
        doc[name]=function(_,...) return d[name](d,...) end
    end
    doc.resetCallCache=noop
    doc.info={}
    function doc:_readMetadata() self.info.doc_height=d:getFullHeight() end
    if case=="reference" then
        r.partial_rerendering=false
    elseif case=="disabled" then
        ui.grimmlink={enabled=false}
    elseif case=="untracked" then
        ui.grimmlink={enabled=true,isTrackingEnabled=function() return false end}
    elseif case=="handoff" then
        -- Offline only. Apply a remote locator to an already partially laid
        -- out book. No session, network, or upload is enabled in this harness.
        ui.grimmlink.enabled=false
    else
        assert(case=="absent" or case=="tracked" or case=="resume")
    end
    r:onPreRenderDocument(config)
    return function(bb)
        local partial=d:isRerenderingDelayed()
        assert(partial==(case~="tracked" and case~="reference"),"unexpected pagination policy")
        doc:_readMetadata()
        if case=="handoff" then ui.grimmlink.enabled=true end
        if case=="resume" then
            assert(r.xpointer)
            r:_gotoXPointer(r.xpointer)
            d:drawCurrentPage(bb,false,false,false,false)
            assert(d:isXPointerInCurrentPage(r.xpointer),"lost resume target")
        end
        if partial then r.rendering_state=1 end
        if case=="reference" then
            local f=assert(io.open(fixture,"w"))
            assert(d:getPages()>300)
            for _,page in ipairs({50,300,d:getPages()-1,10}) do
                d:gotoPage(page)
                f:write(page," ",assert(d:getXPointer()),"\n")
            end
            f:close()
        else
            if case~="resume" then assert(d:getCurrentPage()==1) end
            local count=0
            for line in io.lines(fixture) do
                local n,target=line:match("^(%d+) (.+)$")
                -- Resolving the destination here would pre-load the chapter
                -- and hide failures in the real event or plugin path.
                assert(target)
                local start=os.clock()
                local before=os.getenv("LAZY") and d:getEpubImportStats()
                if case=="tracked" or case=="handoff" then
                    assert(ui.grimmlink:applyRemoteProgress({fileFormat="EPUB",location=target,progress=target}))
                    if case=="handoff" then
                        local snapshot=ui.grimmlink:getCurrentProgressSnapshot("test-hash",doc.file,11,12)
                        assert(snapshot.percentage==nil and snapshot.totalPages==nil and snapshot.currentPage==nil)
                        assert(snapshot.location and snapshot.location:find("DocFragment",1,true))
                    end
                else
                    assert(r:onGotoXPointer(target))
                end
                d:drawCurrentPage(bb,false,false,false,false)
                assert(d:isXPointerInCurrentPage(target),"missed page "..n.." at "..target)
                if before then
                    local opened=d:getEpubImportStats()
                    if case=="handoff" then
                        print("remote",n,"reads",opened-before,"cpu_ms",math.floor((os.clock()-start)*1000))
                    end
                    if partial then assert(opened-before<=8,"unbounded reads for page "..n) end
                end
                assert(r.xpointer==target)
                if not partial and not scroll then assert(d:getCurrentPage()==tonumber(n)) end
                count=count+1
            end
            assert(count==4)
            if partial then
                -- A jump to the final chapter should not pay for intervening
                -- layouts. Adjacent short fragments can share the viewport.
                assert(d:getPartialRerenderingsCount()<32,"unbounded chapter layout")
            end
            local old,old_page=r.xpointer,d:getCurrentPage()
            local before=os.getenv("LAZY") and d:getEpubImportStats()
            assert(not r:onGotoXPointer("/body[1]/DocFragment[999999]/body[1]/p[1]/text()[1].0"))
            if before then assert(d:getEpubImportStats()==before,"invalid target opened a chapter") end
            assert(old==r.xpointer and old_page==d:getCurrentPage())
            if case~="tracked" and case~="handoff" then
                local saved=r:getBookLocation()
                local toc=d:getToc()
                local chapter=math.max(1,math.floor(#toc/2))
                local target=assert(toc[chapter].xpointer)
                assert(r:onGotoXPointer(target))
                d:drawCurrentPage(bb,false,false,false,false)
                local start="/body[1]/DocFragment["..chapter.."]/body[1]/p[1]/text()[1].0"
                local stop=start:gsub("%.0$", ".35")
                assert(d:getTextFromXPointers(start,stop,false):find("สวีหว่าน",1,true))
                if #toc>1 then assert(d:isXPointerInCurrentPage(start),"missed ToC entry") end
                assert(r:onRestoreBookLocation({xpointer=saved}))
                d:drawCurrentPage(bb,false,false,false,false)
                assert(d:isXPointerInCurrentPage(saved),"back navigation missed saved position")
                if not scroll then
                    local previous=d:getCurrentPage()
                    assert(r:onGotoRelativePage(1))
                    d:drawCurrentPage(bb,false,false,false,false)
                    assert(d:getCurrentPage()==previous+1,"page turn failed")
                end
            end
        end
        if os.getenv("LAZY") then
            assert(d.getEpubImportStats, "missing native EPUB import counters")
            local opened,pending=d:getEpubImportStats()
            if partial then
                print("after jumps",opened,pending)
                assert(opened<32 and opened+pending==5000,"jump imported intervening chapters")
                if case=="handoff" then
                    local target=r.xpointer
                    d:enablePartialRerendering(false)
                    d:renderDocument()
                    opened,pending=d:getEpubImportStats()
                    assert(opened==5000 and pending==0,"incomplete full import")
                    if not scroll then
                        local f=assert(io.open(fixture..".pages"))
                        local expected=tonumber(f:read("*l"))
                        f:close()
                        assert(d:getPages()==expected,"full layout page count changed")
                    end
                    d:gotoXPointer(target)
                    d:drawCurrentPage(bb,false,false,false,false)
                    assert(d:isXPointerInCurrentPage(target),"lost target during full layout")
                end
            else
                assert(opened==5000 and pending==0,"expected complete book")
                if case=="reference" then
                    local f=assert(io.open(fixture..".pages","w"))
                    f:write(d:getPages(),"\n")
                    f:close()
                end
            end
        end
        print("OK",case,r.view.view_mode,"partial",partial,"layouts",d:getPartialRerenderingsCount())
        d:close()
    end
end
