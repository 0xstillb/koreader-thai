-- Run in a private scratch directory, never in the reader's real cache.
local ffi = require("ffi")
if os.getenv("LIVE_CHECK") then
    require("ffi/posix_h")
else
    ffi.cdef[[
struct timespec { long tv_sec; long tv_nsec; };
int clock_gettime(int, struct timespec *);
]]
end
ffi.cdef[[
typedef struct { unsigned w, pixel_stride, h; size_t stride; uint8_t *data; uint8_t config; } GrayBuffer;
]]
local t = ffi.new("struct timespec[1]")
local function now()
    assert(ffi.C.clock_gettime(1, t) == 0)
    return tonumber(t[0].tv_sec)*1000 + tonumber(t[0].tv_nsec)/1000000
end
local cre = assert(package.loadlib("./libkoreader-monolibtic.so", "luaopen_cre"))()
local started = now()
local cpu = os.clock()
cre.initCache(assert(os.getenv("CACHE")), 67108864, true, tonumber(os.getenv("FACTOR")) or 40)
cre.initHyphDict("./data/hyph/")
cre.registerFont("fonts-thai/Sarabun/Sarabun-Regular.ttf")
assert(cre.setThaiWordBreakDict("data/wordbreak/th_words.txt","data/wordbreak/th_weak_words.txt","data/wordbreak/th_fiction_words.txt") > 0)
local w,h = 1264,1680
local d = cre.newDocView(w,h,1)
d:readDefaults()
d:setIntProperty("crengine.render.requested_dom_version", cre.getLatestDomVersion())
d:setIntProperty("crengine.render.block.rendering.flags", 0x7FFFFFFF)
d:setIntProperty("crengine.style.thai.justify", 1)
d:setIntProperty("crengine.cache.filesize.min", 65536)
d:setStyleSheet("data/epub.css")
d:setFontFace("Sarabun")
d:setFontSize(38)
local book = assert(os.getenv("BOOK"))
local xp = os.getenv("XP")
local live
if os.getenv("LIVE_CHECK") then
    -- External device-local harness only. No server settings in the fixture.
    live = assert(dofile("live-check.lua"))
    xp = assert(live.location)
end
local before = now()
if os.getenv("JUMP_SCROLL") then d:setViewMode(0) end
local case = os.getenv("JUMP_CASE")
local lazy = os.getenv("LAZY") and case ~= "reference" and case ~= "tracked"
    and not (live or os.getenv("GRIMMLINK"))
assert(d:loadDocument(book,false,lazy and true or false,tonumber(os.getenv("PREFETCH")) or 0,os.getenv("FORCE_LAZY")~=nil))
local loaded = now()
local finish
if os.getenv("JUMP_CASE") or os.getenv("WORKER") or os.getenv("GRIMMLINK") or live then
    finish = dofile("compat.lua")(d,book,xp,live)
else
    d:setInitialPartialRendering(not os.getenv("FULL"),500000,xp)
end
d:renderDocument()
local rendered = now()
local partial = d:isRerenderingDelayed()
if xp and os.getenv("JUMP_CASE") ~= "resume" then d:gotoXPointer(xp) end
local pixels = ffi.new("uint8_t[?]",w*h)
local bb = ffi.new("GrayBuffer",w,w,h,w,pixels,0)
d:drawCurrentPage(bb,false,false,false,false)
local first = now()
local function peak()
    local f = assert(io.open("/proc/self/status"))
    local kb = f:read("*a"):match("VmHWM:%s+(%d+)")
    f:close()
    return tonumber(kb)
end
local first_peak = peak()
local first_cpu = (os.clock()-cpu)*1000
if os.getenv("REPORT_SPINE") then print("spine",d:getEpubImportStats()) end
if os.getenv("AB_TEST") then
    dofile("ab.lua")(d,bb,book)
    assert(pixels[0]>=0)
    return
end
if os.getenv("EXPECT_IMPORT") then
    local opened,pending=d:getEpubImportStats()
    local policy=os.getenv("EXPECT_IMPORT")
    print("import",policy,opened,pending)
    if policy=="warm" then
        assert(not partial and opened==0 and pending==0, "expected complete cache hit")
    elseif policy=="deferred" then
        -- This fixture visits both the initial viewport and the resume target.
        local ahead=tonumber(os.getenv("PREFETCH")) or 0
        local budget=xp and (5+2*ahead) or (2+ahead)
        assert(partial and opened>0 and opened<=budget and opened+pending==5000,"expected deferred import")
    else
        assert(opened==tonumber(policy) and pending==0,"expected full spine import")
    end
    if os.getenv("EXPECTED_PAGES") then
        assert(d:getPages()==tonumber(os.getenv("EXPECTED_PAGES")), "pagination differs from eager reference")
    end
    if xp then assert(d:isXPointerInCurrentPage(xp),"wrong first page after resume") end
end
local dark = 0
for i=0,w*h-1,31 do if pixels[i]<200 then dark=dark+1 end end
assert(dark > 100 and dark < w*h/32, "blank page")
if os.getenv("JUMP_CASE") then
    if lazy then
        assert(d.getEpubImportStats, "missing native EPUB import counters")
        local opened,pending=d:getEpubImportStats()
        print("first",case,opened,pending,math.floor(first-before),first_peak)
        assert(opened<=8 and pending+opened==5000,"eager import on first draw")
    end
    finish(bb)
    -- The FFI pointer in bb does not keep the backing allocation alive.
    assert(pixels[0] >= 0)
    return
end
if os.getenv("DUMP") then
    local out = assert(io.open("screen.gray","wb"))
    out:write(ffi.string(pixels,w*h))
    out:close()
end
local startpage = d:getCurrentPage()
local turns = now()
for page=startpage+1,startpage+5 do
    d:gotoPage(page)
    d:drawCurrentPage(bb,false,false,false,false)
end
local turn_ms = (now()-turns)/5
if os.getenv("FLAT_CHECK") then
    assert(partial and d:getPartialRerenderingsCount()==1,"first five turns expanded entire XHTML")
end
print(string.format("%s partial=%s load=%.1f render=%.1f first=%.1f cpu=%.1f peakKB=%d turn=%.1f pages=%d start=%d ink=%d",
    book,tostring(partial),loaded-before,rendered-loaded,first-started,first_cpu,first_peak,turn_ms,d:getPages(),startpage,dark))
if finish then return finish() end
if os.getenv("RESIZE") then
    local anchor = d:getXPointer()
    if partial then d:enablePartialRerendering(false) end
    for _,size in ipairs({46, 38}) do
        d:setFontSize(size)
        d:renderDocument()
        d:gotoXPointer(anchor)
        ffi.fill(pixels,w*h,255)
        d:drawCurrentPage(bb,false,false,false,false)
        assert(d:isXPointerInCurrentPage(anchor), "lost anchor after resize")
        local ink = 0
        for i=0,w*h-1,31 do if pixels[i]<200 then ink=ink+1 end end
        assert(ink > 100, "blank after resize")
        print("resize OK", size, d:getPages(), d:getCurrentPage())
    end
end
if os.getenv("JUMP") then
    local dest = os.getenv("JUMP")
    local origin = d:getXPointer()
    for _, target in ipairs({dest, origin}) do
        d:gotoXPointer(target)
        ffi.fill(pixels,w*h,255)
        d:drawCurrentPage(bb,false,false,false,false)
        assert(d:isXPointerInCurrentPage(target), "lost target: "..target)
        local ink = 0
        for i=0,w*h-1,31 do if pixels[i]<200 then ink=ink+1 end end
        assert(ink > 100, "blank after jump")
    end
    print("round trip OK")
end
if os.getenv("CHECK") then
    local toc = d:getToc()
    assert(#toc > 0)
    if os.getenv("CHECK_ANCHOR") then
        assert(#toc==500,"missing internal ToC target")
        local dest=assert(toc[250].xpointer)
        assert(dest:find("DocFragment[250]",1,true) and dest:find("/p[5]",1,true),dest)
        assert(d:isXPointerInDocument(dest))
    end
    local path = xp or "/body[1]/DocFragment[1]/body[1]/p[1]/text()[1].0"
    -- The generated fixture can start a page at a short chapter heading.
    -- EXPECT_IMPORT already checked the exact destination before the page turns.
    if xp and path:find("/h1[1]/text()[1].0", 1, true) then
        assert(d:getPageFromXPointer(xp) == startpage, "lost chapter heading on reopen")
        path = path:gsub("/h1%[1%]/", "/p[1]/")
    end
    local last = path:gsub("%.0$", ".35")
    local text = assert(d:getTextFromXPointers(path,last,true))
    assert(text:find("สวีหว่าน",1,true),text)
    assert(d:getPageFromXPointer(path) > 0)
    if xp then assert(startpage > 1) end
    print("toc=" .. #toc .. " selected=" .. text)
    if not partial then
        d:setFontSize(46)
        d:renderDocument()
        d:gotoXPointer(path)
        assert(d:getTextFromXPointers(path,last,false)==text)
    end
end
if os.getenv("MIDPOINT") then
    d:gotoPage(math.floor(d:getPages()/2))
    print("XP="..d:getXPointer())
end
if os.getenv("FINISH") and partial then
    local start = now()
    d:enablePartialRerendering(false)
    d:renderDocument()
    d:updateTocAndPageMap()
    print(string.format("full_ms=%.1f full_peakKB=%d final_pages=%d",now()-start,peak(),d:getPages()))
end
d:close()
