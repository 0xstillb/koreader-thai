return function(d,bb,book)
    local function path(i,j)
        return "/body[1]/DocFragment["..i.."]/body[1]/p["..j.."]/text()[1].0"
    end
    local opened,pending=d:getEpubImportStats()
    print("first",book,opened,pending)
    assert(opened<12 and pending>0)
    if book:find("broken",1,true) then
        local warning=path(250,1)
        assert(d:isXPointerInDocument(warning))
        d:gotoXPointer(warning)
        d:drawCurrentPage(bb,false,false,false,false)
        assert(d:isXPointerInCurrentPage(warning))
        assert(d:isXPointerInDocument(path(251,5)))
        local _,_,failed=d:getEpubImportStats()
        assert(failed)
    elseif book:find("dense",1,true) then
        local toc=d:getToc()
        assert(#toc==500 and d:getEpubImportStats()<12)
        for _,target in ipairs({toc[320].xpointer,"#_doc_fragment_419_ section",path(475,5)}) do
            d:gotoXPointer(target)
            d:drawCurrentPage(bb,false,false,false,false)
            assert(d:isXPointerInCurrentPage(target),target)
        end
        local a=path(475,5)
        local b=a:gsub("%.0$",".35")
        assert(d:getTextFromXPointers(a,b,true):find("475.5 ",1,true))
        d:clearSelection()
        assert(d:getEpubImportStats()<24)
        d:enablePartialRerendering(false)
        d:renderDocument()
        d:updateTocAndPageMap()
        assert(d:getToc()[320].xpointer:find("/p[5]",1,true))
        local hits=d:findAllText("499.12 ",false,false,10,true,0)
        assert(hits and hits[1].start:find("DocFragment[499]",1,true),"unvisited chapter missing from search")
        d:gotoXPointer(a)
        d:drawCurrentPage(bb,false,false,false,false)
        assert(d:isXPointerInCurrentPage(a) and d:getTextFromXPointers(a,b,false):find("475.5 ",1,true))
    else
        assert(opened>=3,"prefetch did not run")
    end
    print("AB OK",book,d:getEpubImportStats())
    d:close()
end
