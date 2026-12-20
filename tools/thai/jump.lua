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
    else
        assert(case=="absent" or case=="tracked")
    end
    r:onPreRenderDocument(config)
    return function(bb)
        local partial=d:isRerenderingDelayed()
        assert(partial==(case~="tracked" and case~="reference"),"unexpected pagination policy")
        doc:_readMetadata()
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
            assert(d:getCurrentPage()==1)
            local count=0
            for line in io.lines(fixture) do
                local n,target=line:match("^(%d+) (.+)$")
                assert(target and d:isXPointerInDocument(target))
                if case=="tracked" then
                    assert(ui.grimmlink:applyRemoteProgress({fileFormat="EPUB",location=target,progress=target}))
                else
                    assert(r:onGotoXPointer(target))
                end
                d:drawCurrentPage(bb,false,false,false,false)
                assert(d:isXPointerInCurrentPage(target),"missed page "..n.." at "..target)
                assert(r.xpointer==target)
                if not partial and not scroll then assert(d:getCurrentPage()==tonumber(n)) end
                count=count+1
            end
            assert(count==4)
            local old,old_page=r.xpointer,d:getCurrentPage()
            assert(not r:onGotoXPointer("/body[1]/DocFragment[999999]/body[1]/p[1]/text()[1].0"))
            assert(old==r.xpointer and old_page==d:getCurrentPage())
        end
        print("OK",case,r.view.view_mode,"partial",partial,"layouts",d:getPartialRerenderingsCount())
        d:close()
    end
end
