## KOReader Thai สำหรับ Android

- รวม [KOReader upstream 6c1ca45f1](https://github.com/koreader/koreader/commit/6c1ca45f1) พร้อมการแก้ไขการค้นหาและจัดหน้าใน crengine และคงระบบตัดคำไทยไว้
- เปิด EPUB แล้วไปที่ **ตั้งค่า → เอกสาร → โหลด EPUB ทีละบท (Lazy Loading)** ค่าอัตโนมัติใช้กับเล่มที่เข้าเงื่อนไขและมีไฟล์ XHTML ตั้งแต่ 500 ไฟล์ขึ้นไป เปิดการจัดหน้าบางส่วนไว้และเปิดเล่มใหม่หลังเปลี่ยนค่า
- จำนวนหน้าอาจเป็นค่าประมาณระหว่างจัดหน้า การค้นหาจะจัดหน้าที่เหลือให้เสร็จก่อน จึงอาจต้องรอเมื่อค้นหาในเล่มใหญ่
- อ่านได้โดยไม่ต้องใช้ GrimmLink เล่มที่เปิดติดตามผ่าน GrimmLink จะใช้การจัดหน้าเต็มเล่มเพื่อให้ตำแหน่งตรงกัน ไม่ต้องแก้ปลั๊กอิน
- PDF และ CBZ เปิดเต็มหน้าทีละหน้าเมื่อยังไม่ได้กำหนดค่าเอง ระบบใช้ค่ารายเล่มก่อนค่าเริ่มต้นส่วนกลาง

เลือก APK ให้ตรงกับสถาปัตยกรรมเดิม สำรองข้อมูลการอ่าน แล้วติดตั้งทับรุ่นที่ใช้ลายเซ็นเดียวกันได้โดยไม่ต้องถอนแอป ตรวจ SHA-256 ได้จากไฟล์ที่แนบมา

## Android release

- Updated to upstream KOReader `6c1ca45f1` with search and layout fixes, retaining Thai word breaking.
- Under **Settings → Document → EPUB lazy loading**, Automatic applies to eligible books with 500 or more XHTML spine entries. Enable partial renderings and reopen the book. Page counts may be provisional. Search finishes layout and can take time.
- GrimmLink is optional. Tracked books use exact pagination for sync. No plugin changes are required.
- PDF and CBZ default to a single whole page. Book preferences and global overrides take precedence.

Back up reading data and install the matching architecture over an earlier version signed with the same key. See the attached SHA256SUMS.txt for file checksums.

[Android build and tests](https://github.com/0xstillb/koreader-thai/actions/runs/50714016764) · [Source](https://github.com/0xstillb/koreader-thai/commit/1bc05cd45553e6f49b0c2b1f918ada406bcc5bf3)
