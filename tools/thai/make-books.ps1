param([Parameter(Mandatory)][string]$Output, [int[]]$Chapters = @(50,300,1000,3000,5000))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
[void][IO.Directory]::CreateDirectory($Output)
function Add-BookText([string]$Name, [string]$Text) {
    $level = if ($Name -eq 'mimetype') { 'NoCompression' } else { 'Optimal' }
    $stream = $archive.CreateEntry($Name, [IO.Compression.CompressionLevel]$level).Open()
    try {
        $bytes = [Text.Encoding]::UTF8.GetBytes($Text)
        $stream.Write($bytes, 0, $bytes.Length)
    } finally { $stream.Dispose() }
}
function New-SampleBook([int]$Count, [string]$Kind) {
    $id = "$Kind-$Count"
    $path = Join-Path $Output "$id.epub"
    $archive = [IO.Compression.ZipFile]::Open($path, 'Create')
    try {
        Add-BookText 'mimetype' 'application/epub+zip'
        Add-BookText 'META-INF/container.xml' '<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles><rootfile full-path="book.opf" media-type="application/oebps-package+xml"/></rootfiles></container>'
        $manifest = [Text.StringBuilder]::new()
        $spine = [Text.StringBuilder]::new()
        $nav = [Text.StringBuilder]::new()
        $body = [Text.StringBuilder]::new()
        $line = 'หญิงสาวชื่อสวีหว่านหันหน้าไปดูท้องฟ้า “เจ้าจะเดินทางไปเชียงใหม่หรือ” เฉินเกอไม่ตอบ เขาส่งกระบี่วิญญาณคืนให้ศิษย์พี่ เด็กๆกำลังเล่นอยู่ข้างบ้าน '
        if ($Kind -eq 'mixed') { $line += 'อ่านหนังสือ KOReader บน Kindle 第三章 日本語 English 100% ' }
        if ($Kind -eq 'images' -or $Kind -eq 'rich') {
            [void]$manifest.Append('<item id="pic" href="pic.svg" media-type="image/svg+xml"/>')
            Add-BookText 'pic.svg' '<svg xmlns="http://www.w3.org/2000/svg" width="600" height="800"><circle cx="300" cy="400" r="260"/></svg>'
            $line += '<img src="pic.svg" alt="circle"/>'
        }
        for ($i=1; $i -le $Count; $i++) {
            [void]$body.Append("<h1>บทที่ $i</h1>")
            for ($j=1; $j -le 12; $j++) { [void]$body.Append("<p>$i.$j $line</p>") }
            if ($Kind -eq 'single' -and $i -lt $Count) { continue }
            [void]$manifest.Append(('<item id="c{0}" href="{0}.xhtml" media-type="application/xhtml+xml"/>' -f $i))
            [void]$spine.Append(('<itemref idref="c{0}"/>' -f $i))
            $anchor = ''
            if ($Kind -eq 'dense') {
                [void]$body.Replace("<p>$i.5 ", ('<p id="section">{0}.5 ' -f $i))
                $anchor = '#section'
                if ($i -eq 1) { [void]$body.Append('<p><a href="420.xhtml#section">Jump</a></p>') }
            }
            if ($Kind -eq 'broken' -and $i -eq 250) {
                Add-BookText "$i.xhtml" 'invalid chapter without html'
                continue
            }
            if ($Kind -eq 'anchor' -and $i -eq 250) {
                [void]$body.Replace('<p>250.5 ', '<p id="section">250.5 ')
                $anchor = '#section'
            }
            [void]$nav.Append(('<li><a href="{0}.xhtml{1}">{0}</a></li>' -f $i,$anchor))
            $style = if ($Kind -eq 'styles') { '<style>p { margin-left: 2em; text-indent: 1em } h1 { text-align: right }</style>' } else { '' }
            if ($Kind -eq 'rich') {
                $style = '<style>body { margin: 2% } body p { text-indent: 1em } p:nth-child(3n) { font-weight: bold } p img { width: 1.5em; height: 2em } h1 { text-align: right; page-break-before: always }</style>'
            }
            Add-BookText "$i.xhtml" ('<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="th"><head><title>{0}</title>{2}</head><body>{1}</body></html>' -f $i,$body,$style)
            [void]$body.Clear()
        }
        Add-BookText 'nav.xhtml' ('<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops"><head><title>Contents</title></head><body><nav epub:type="toc"><ol>{0}</ol></nav></body></html>' -f $nav)
        Add-BookText 'book.opf' ('<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="id"><metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:title>{0}</dc:title><dc:identifier id="id">urn:koreader:{0}</dc:identifier><dc:language>th</dc:language><meta property="dcterms:modified">2026-12-20T00:00:00Z</meta></metadata><manifest><item id="nav" properties="nav" href="nav.xhtml" media-type="application/xhtml+xml"/>{1}</manifest><spine>{2}</spine></package>' -f $id,$manifest,$spine)
    } finally { $archive.Dispose() }
}
foreach ($n in $Chapters) { New-SampleBook $n 'thai' }
New-SampleBook 300 'single'
New-SampleBook 600 'single'
New-SampleBook 100 'styles'
New-SampleBook 50 'mixed'
New-SampleBook 20 'images'
New-SampleBook 500 'anchor'
New-SampleBook 500 'dense'
New-SampleBook 500 'broken'
New-SampleBook 500 'styles'
New-SampleBook 500 'rich'
