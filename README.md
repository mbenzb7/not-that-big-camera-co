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
| `tools/draw_pixel_art.py` | ออฟฟิศ 3 แบบ, ไอคอนสินค้า, ไอคอน HUD, ไอคอนค่าพลัง |
| `tools/owner_parts.py` | ชิ้นส่วนตัวละคร → `lib/owner_parts.dart` |
| `tools/special_staff.py` | พนักงานพิเศษ 12 ตน (`sp_*.png`) |
| `tools/app_icon.py` | ไอคอนแอป, โลโก้หน้าเปิดแอป, โลโก้ในเกม |

รายละเอียดระบบเกมและโครงสร้างโค้ดอยู่ใน [CLAUDE.md](CLAUDE.md)
