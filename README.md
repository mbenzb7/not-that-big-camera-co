# Not That Big Camera Company

เกมบริหารบริษัทกล้องแบบพิกเซล สไตล์ Game Dev Story ทำด้วย Flutter (Android)

เริ่มจากบริษัทเล็ก ๆ ปี 1960 พัฒนากล้อง เลนส์ อุปกรณ์เสริม และฟิล์ม ผ่านยุคฟิล์ม → ดิจิทัล → มิเรอร์เลส
จ้างพนักงาน (รวมถึงตัวละครพิเศษจากกาแล็กซี่แอนโดรเมด้า) ย้ายออฟฟิศ ล่ารางวัล Camera of the Year

## รันเกม

```bash
flutter pub get
flutter run
```

- กด `r` = hot reload, `R` = restart, `q` = ออก
- ถ้าเพิ่ม/เปลี่ยนรูปใน `assets/` หรือไฟล์ใน `android/` ต้อง `q` แล้ว `flutter run` ใหม่

## ทดสอบ

```bash
flutter test                           # unit + widget tests
dart run tools/sim_check.dart 30 1     # บอทเล่นอัตโนมัติ 30 ปี ดูสมดุลเกม
```

## รูปพิกเซล

รูปทั้งหมดสร้างจากสคริปต์ Python (ต้องมี Pillow: `pip install pillow`) รันจากโฟลเดอร์โปรเจกต์

| สคริปต์ | สร้างอะไร |
|---|---|
| `tools/draw_office.py` | ออฟฟิศไอโซเมตริก 3 แบบ, โต๊ะ, ของตกแต่ง → `lib/office_layouts.dart` |
| `tools/draw_icons.py` | ไอคอนร้านค้า, ไอคอน HUD, ไอคอนค่าพลังฟิล์ม |
| `tools/draw_pixel_art.py` | ไอคอนสินค้า, อวตาร, ไอคอนค่าพลัง |
| `tools/owner_parts.py` | ชิ้นส่วนตัวละคร → `lib/owner_parts.dart` |
| `tools/special_staff.py` | พนักงานพิเศษ 12 ตน (`sp_*.png`) |
| `tools/app_icon.py` | ไอคอนแอป, โลโก้หน้าเปิดแอป, โลโก้ในเกม |

## ล็อกอิน Google + เซฟบนคลาวด์ (Firebase)

ถ้ายังไม่ได้ตั้งค่า เกมจะเล่นได้ปกติและเซฟในเครื่องอย่างเดียว ทำครั้งเดียวตามนี้:

1. เข้า https://console.firebase.google.com → **Add project** (ตั้งชื่ออะไรก็ได้)
2. ในโปรเจกต์ กด **Add app → Android** ใส่ package name `com.mbenzb.notthatbigcamera`
3. ใส่ **SHA-1** ของเครื่องที่ build: เปิด terminal ที่โฟลเดอร์ `android` แล้วรัน `./gradlew signingReport` (Windows: `gradlew signingReport`) คัดลอกค่า `SHA1` ของ `debug` ไปใส่ (ถ้ามีคีย์ release ก็ใส่ด้วย)
4. ดาวน์โหลด **google-services.json** วางไว้ที่ `android/app/google-services.json`
5. เมนูซ้าย **Authentication → Sign-in method → Google → Enable** (เลือกอีเมลซัพพอร์ต) แล้ว **ดาวน์โหลด google-services.json ใหม่อีกรอบ** (จะมี web client ที่ Google sign-in ต้องใช้)
6. เมนูซ้าย **Firestore Database → Create database** แล้วที่แท็บ **Rules** วาง:
   ```
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /saves/{uid} {
         allow read, write: if request.auth != null && request.auth.uid == uid;
         match /slots/{slot} {
           allow read, write: if request.auth != null && request.auth.uid == uid;
         }
       }
     }
   }
   ```
7. `flutter pub get` แล้ว `flutter run` ใหม่ (ต้อง build ใหม่ ไม่ใช่ hot reload)
8. ในเกม: หน้าแรก **บัญชี / คลาวด์** หรือ **เมนู → ระบบ → บัญชี / คลาวด์** → **ล็อกอินด้วย Google**

เกมจะเซฟขึ้นคลาวด์ทุกครั้งที่กด **บันทึก** และอัตโนมัติไม่เกินทุก 2 นาที เปิดเกมในเครื่องใหม่แล้วล็อกอินบัญชีเดิม เกมจะโหลดเซฟที่ใหม่กว่าให้เอง

รายละเอียดระบบเกมและโครงสร้างโค้ดอยู่ใน [CLAUDE.md](CLAUDE.md)
