<p align="center">
  <a href="https://koreader.rocks/"><img src="https://raw.githubusercontent.com/koreader/koreader.github.io/master/koreader-logo.png" alt="KOReader" width="104"></a>
</p>

<h1 align="center">KOReader Thai</h1>

<p align="center"><strong>อ่านภาษาไทยได้ลื่นตา มีพื้นที่ให้เรื่องราว</strong><br>
KOReader สำหรับเครื่องอ่าน Android พร้อมการจัดหน้าที่เข้าใจภาษาไทยและเครื่องมือสำหรับหนังสือเล่มใหญ่</p>

<p align="center">
  <a href="https://github.com/0xstillb/koreader-thai/releases/latest"><img src="https://img.shields.io/badge/ดาวน์โหลด-Android%20APK-496b68?style=for-the-badge" alt="ดาวน์โหลด APK ล่าสุด"></a>
  &nbsp;
  <a href="README.md"><img src="https://img.shields.io/badge/English-Read%20here-8b6d46?style=for-the-badge" alt="Read in English"></a>
</p>

<p align="center">
  <img src="https://img.shields.io/github/v/release/0xstillb/koreader-thai?label=รุ่นล่าสุด&color=496b68" alt="รุ่นล่าสุด">
  <img src="https://img.shields.io/badge/Android-ARM32%20%7C%20ARM64-496b68" alt="Android ARM32 และ ARM64">
  <img src="https://img.shields.io/badge/ไฟล์-EPUB%20%7C%20PDF%20%7C%20อื่นๆ-8b6d46" alt="รองรับหลายรูปแบบไฟล์">
</p>

---

## อัปเดตล่าสุด

[รุ่นวันที่ 21 ธันวาคม 2026](https://github.com/0xstillb/koreader-thai/releases/tag/v2026.12.21-thai.1) รวมการเปลี่ยนแปลงของ KOReader ถึง [6c1ca45f1](https://github.com/koreader/koreader/commit/6c1ca45f1) เพิ่มตัวเลือกโหลด EPUB ทีละบท และเปิด PDF กับ CBZ แบบเต็มหน้าทีละหน้าเป็นค่าเริ่มต้น ค่าที่ตั้งไว้สำหรับแต่ละเล่มและค่าเริ่มต้นที่คุณเลือกยังมีผลก่อน

## ออกแบบมาเพื่ออ่านหนังสือภาษาไทย

นิยายภาษาไทยควรจัดบรรทัดให้อ่านต่อเนื่องได้อย่างเป็นธรรมชาติ KOReader Thai เพิ่มการตัดบรรทัดตามคำ การจัดข้อความไทยชิดขอบ และช่วยให้เห็นตำแหน่งที่กำลังอ่านใน EPUB เล่มใหญ่มากได้ก่อนจัดหน้าทั้งเล่มเสร็จ ทั้งหมดนี้อยู่ในประสบการณ์การอ่านที่คุ้นเคยของ KOReader

เปิด EPUB หรือ PDF แล้วเริ่มอ่านได้ ส่วนหนังสือที่ใช้เวลาจัดหน้า ระบบจะแสดงความคืบหน้าระหว่างทำงานเบื้องหลัง

## รายละเอียดที่ช่วยให้อ่านต่อได้ยาวๆ

<table>
  <tr>
    <td width="50%" valign="top"><h3>ตัดบรรทัดภาษาไทยให้อ่านเป็นคำ</h3><p>พจนานุกรมภาษาไทยที่รวมมากับแอปช่วยกำหนดจุดขึ้นบรรทัดในหนังสือที่จัดหน้าใหม่ได้ พร้อมคำเสริมและรูปสะกดที่พบบ่อยในนิยายกำลังภายใน นิยายเทพเซียน นิยายจีนย้อนยุค และนิยายแปลญี่ปุ่น</p></td>
    <td width="50%" valign="top"><h3>เห็นหน้าที่อ่านก่อนใน EPUB เล่มใหญ่</h3><p>เมื่อ partial rendering ใช้ได้ ระบบจะแสดงตำแหน่งอ่านปัจจุบันก่อน แล้วจัดหน้าส่วนที่เหลือต่อเบื้องหลังพร้อมแถบความคืบหน้า จำนวนหน้าอาจยังเป็นค่าประมาณจนกว่าจะจัดหน้าเสร็จ</p></td>
  </tr>
  <tr>
    <td width="50%" valign="top"><h3>จัดข้อความไทยชิดขอบให้อ่านสบายขึ้น</h3><p>Thai Justify กระจายช่องว่างส่วนเกินไปตามกลุ่มตัวอักษรไทยในบรรทัดที่จัดชิดขอบ ออกแบบให้เหมาะกับภาษาไทยที่ไม่ได้เว้นวรรคคั่นทุกคำ</p></td>
    <td width="50%" valign="top"><h3>ดูข้อมูลชุดหนังสือได้ใน Library</h3><p>เมื่อมี metadata ฝังอยู่ในไฟล์ ระบบสามารถแสดงชื่อชุดหนังสือ ลำดับในชุด และภาษาใน file manager ของ KOReader</p></td>
  </tr>
  <tr>
    <td width="50%" valign="top"><h3>ใช้ปกหนังสือบนหน้าจอพัก iReader</h3><p>ติดตั้งปลั๊กอิน iReader Book screensaver แยกเพื่อแสดงปกเล่มที่กำลังอ่านบนเครื่องที่รองรับ</p></td>
    <td width="50%" valign="top"><h3>รองรับหนังสือและเครื่องอ่านหลายแบบ</h3><p>อ่าน EPUB ที่จัดหน้าใหม่ได้และ PDF แบบคงหน้า รวมถึงรูปแบบอื่นที่ KOReader รองรับ มี APK สำหรับ Android ทั้ง ARM64 และ ARM32</p></td>
  </tr>
</table>

## เริ่มอ่านได้เลย

1. เปิดหน้า [รุ่นล่าสุด](https://github.com/0xstillb/koreader-thai/releases/latest)
2. เลือก APK ให้ตรงกับสถาปัตยกรรมของเครื่อง:

   | สถาปัตยกรรม | APK |
   |---|---|
   | ARM64 (`arm64-v8a`) | `koreader-thai-android-arm64.apk` |
   | ARM32 (`armeabi-v7a`) | `koreader-thai-android-arm32.apk` |

3. สำรองข้อมูลการอ่าน แล้วติดตั้ง APK สถาปัตยกรรมเดิมทับรุ่นก่อนที่ใช้ลายเซ็นเดียวกัน หาก Android แจ้งว่าลายเซ็นไม่ตรง ให้หยุดและตรวจที่มาของ APK ก่อนถอนแอป

เมื่อติดตั้งรุ่นนี้แล้ว ไปที่ **เมนูหลัก → Update → Check for updates** เพื่อตรวจรุ่น Stable ของ [0xstillb/koreader-thai](https://github.com/0xstillb/koreader-thai/releases/latest) แอปจะเลือก APK ตามสถาปัตยกรรมที่ใช้อยู่ เมื่อมีรุ่นใหม่ให้กด **Update** แล้วกด **Install** และยืนยันใน Android ระบบอาจขอสิทธิ์ติดตั้งแอปจากแหล่งนี้ รุ่นเก่าที่ยังตรวจจาก KOReader ต้นทางต้องติดตั้ง APK รุ่นนี้เองครั้งแรก

APK นี้ติดตั้งแบบ sideload และไม่ได้เผยแพร่ผ่าน Play Store

## ตั้งค่าการจัดหน้าไทย

เปิดหนังสือภาษาไทย แล้วไปที่ **Top menu → Typeset (A⁺) → Paragraph** เปิด **Thai Justify** และตั้ง **Font Kerning** เป็น **best**

| การตั้งค่า | ค่าเริ่มต้นที่แนะนำ |
|---|---:|
| Max word expansion | 20% |
| Word spacing — scaling | 95% |
| Word spacing — reduction | 75% |

ค่านี้เป็นจุดเริ่มต้นสำหรับข้อความไทยที่จัดชิดขอบ สามารถปรับให้เหมาะกับแต่ละเล่มและหน้าจอได้

## ตั้งค่าปกพักหน้าจอ iReader

ระบบปกพักหน้าจอแบบ Custom ที่เคยอยู่ในตัวแอปถูกถอดออกแล้ว หากต้องการแสดงปกหนังสือที่เปิดใน KOReader ให้ติดตั้ง [ปลั๊กอิน iReader Book screensaver](https://github.com/0xstillb/ireaderlight.koplugin/tree/main/ireaderbookcover.koplugin) แยก โดยคัดลอกโฟลเดอร์ปลั๊กอินไปไว้ใน `koreader/plugins/` แล้วรีสตาร์ต KOReader จากนั้นเปิดปลั๊กอินที่ **Tools → More tools → iReader Book screensaver** และเลือก **Display → Screensaver → Book** ในการตั้งค่า iReader ดูรายละเอียดและรุ่นที่รองรับใน README ของปลั๊กอิน

[คลังปลั๊กอิน iReader](https://github.com/0xstillb/ireaderlight.koplugin) ยังมีปลั๊กอินควบคุมความสว่าง ไฟอุ่น และ preset ของไฟหน้าจอด้วย

## เกี่ยวกับ EPUB เล่มใหญ่

เปิด EPUB แล้วไปที่ **เมนูด้านบน → ตั้งค่า → เอกสาร → โหลด EPUB ทีละบท (Lazy Loading)** เปิดการจัดหน้าบางส่วนไว้ แล้วปิดและเปิดหนังสือใหม่เพื่อให้การเปลี่ยนแปลงมีผล

- **อัตโนมัติ** เป็นค่าเริ่มต้นสำหรับ EPUB ที่มีไฟล์ XHTML ในลำดับการอ่านตั้งแต่ 500 ไฟล์ขึ้นไป
- **เปิด** ลดเกณฑ์เหลือ 2 ไฟล์ ทั้งสองโหมดต้องใช้ไฟล์ที่ไม่ซ้ำกัน เรียงตามลำดับการอ่าน และมีขนาดไม่เกินไฟล์ละ 1 MiB หากไม่เข้าเงื่อนไข ระบบจะโหลดตามปกติ
- **ปิด** ใช้วิธีโหลดเดิม

ใช้งานได้โดยไม่ต้องติดตั้ง GrimmLink สำหรับเล่มที่ GrimmLink ติดตาม ระบบจะจัดหน้าครบเพื่อซิงก์ตำแหน่งให้ตรง การค้นหาทั้งเล่มอาจใช้เวลาขณะจัดหน้าที่เหลือ หากมีแคชที่ใช้ได้อยู่แล้ว ความเร็วตอนเปิดอาจไม่ต่างกัน

เมื่อเปิดหนังสือเล่มใหญ่ที่ยังไม่มีแคชการจัดหน้าที่ใช้ได้ partial rendering อาจแสดงตำแหน่งอ่านปัจจุบันก่อนการจัดหน้าทั้งเล่มเสร็จ ความสามารถนี้ขึ้นอยู่กับไฟล์และการตั้งค่า ระหว่างระบบทำงานเบื้องหลัง จำนวนหน้าอาจเป็นค่าประมาณ และเครื่องอ่านที่มีหน่วยความจำน้อยอาจใช้เวลาจัดหน้าเต็มเล่ม

## พัฒนาต่อยอดจาก KOReader

KOReader Thai สร้างต่อจาก [KOReader](https://github.com/koreader/koreader) ซึ่งดูแลโดยผู้ร่วมพัฒนาโอเพนซอร์สหลายคน รายการคำภาษาไทยส่วนหนึ่งพัฒนาจากข้อมูลของ [PyThaiNLP](https://github.com/PyThaiNLP/pythainlp) ภายใต้สัญญาอนุญาต CC0-1.0 KOReader และส่วนประกอบที่รวมมากับแอปยังคงใช้สัญญาอนุญาตและประกาศของตนเอง ดูรายละเอียดที่ [COPYING](COPYING) และประกาศของส่วนประกอบแต่ละรายการ

แจ้งปัญหาเฉพาะของ fork นี้ได้ที่ [issue tracker ของ KOReader Thai](https://github.com/0xstillb/koreader-thai/issues)
