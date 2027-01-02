#!/usr/bin/env bash
# Duke Remote branding - รันหลัง checkout (รวม submodule) ก่อน build
# เปลี่ยนชื่อโปรแกรม, server, key, ไอคอน, สีหลัก ให้เป็นของ Duke Vo Mo Da Garage Shop
# ใช้ซ้ำได้ทุกครั้งที่ sync โค้ดใหม่จาก RustDesk
set -euo pipefail
cd "$(dirname "$0")/.."

HOST="dukevomoda.synology.me"
KEY="XgL3BoXpYINNjsYgNlh3CEzxSGIy3qxXXXimQhI3GuI="
APP="DukeRemote"

cfg=libs/hbb_common/src/config.rs
perl -0pi -e "s/pub const RENDEZVOUS_SERVERS: &\[&str\] = &\[[^\]]*\];/pub const RENDEZVOUS_SERVERS: &[&str] = &[\"$HOST\"];/" "$cfg"
perl -0pi -e "s/pub const RS_PUB_KEY: &str = \"[^\"]*\";/pub const RS_PUB_KEY: &str = \"$KEY\";/" "$cfg"
perl -0pi -e "s/(pub static ref APP_NAME: RwLock<String> = RwLock::new\()\"RustDesk\"/\$1\"$APP\"/" "$cfg"
perl -0pi -e "s/(pub static ref ORG: RwLock<String> = RwLock::new\()\"com\.carriez\"/\$1\"com.dukevomoda\"/" "$cfg"

# ไฟล์ exe และข้อมูลใน Windows
perl -pi -e "s/std::wstring app_name = L\"RustDesk\";/std::wstring app_name = L\"$APP\";/" flutter/windows/runner/main.cpp
perl -pi -e 's/"RustDesk Remote Desktop"/"Duke Remote - Duke Vo Mo Da Garage Shop"/; s/VALUE "ProductName", "RustDesk"/VALUE "ProductName", "Duke Remote"/; s/VALUE "CompanyName", "[^"]*"/VALUE "CompanyName", "Duke Vo Mo Da Garage Shop"/' flutter/windows/runner/Runner.rc

# สีหลักของหน้าตา: แดงอู่
perl -pi -e 's/Color\(0xFF0071FF\)/Color(0xFFD0101E)/g; s/Color\(0x770071FF\)/Color(0x77D0101E)/g; s/Color\(0xAA0071FF\)/Color(0xAAD0101E)/g' flutter/lib/common.dart

# ไอคอน / โลโก้
cp duke/icons/app_icon.ico flutter/windows/runner/resources/app_icon.ico
cp duke/icons/app_icon.ico res/icon.ico
cp duke/icons/tray-icon.ico res/tray-icon.ico
cp duke/icons/icon.png res/icon.png
for f in 32x32.png 64x64.png 128x128.png 128x128@2x.png; do cp "duke/icons/$f" "res/$f"; done
cp duke/icons/icon.svg flutter/assets/icon.svg

# install_me ของ RustDesk คัดลอก rustdesk.exe แต่เรียกหา DukeRemote.exe → เพิ่มขั้นเปลี่ยนชื่อ exe
win=src/platform/windows.rs
perl -0pi -e 's/(md \\"\{path\}\\"(\r?\n)\{copy_exe\}\r?\n)/$1\{rename_exe\}$2/' "$win"
perl -0pi -e 's/(\r?\n)(        copy_exe = copy_exe_cmd\(&src_exe, &exe, &path\)\?,\r?\n        import_config)/$1        rename_exe = rename_exe_cmd(&src_exe, &path)?,$1$2/' "$win"

# ซ่อนไอคอน tray ของตัวรีโมท (หน้าโปรแกรม Duke Remote มีไอคอน tray ของตัวเองแล้ว)
perl -pi -e 's/crate::ui_interface::get_builtin_option\(keys::OPTION_HIDE_TRAY\) == "Y"/true/g' src/tray.rs

# ตรวจว่าเปลี่ยนจริง (ถ้าโค้ดต้นทางเปลี่ยนรูปแบบ ให้ build ล้มทันที ไม่ปล่อยตัวที่ยังเป็น RustDesk ออกไป)
grep -q "\"$HOST\"" "$cfg"
grep -q "$KEY" "$cfg"
grep -qF "RwLock::new(\"$APP\"" "$cfg"
grep -qF "L\"$APP\"" flutter/windows/runner/main.cpp
echo "Duke branding applied: $APP -> $HOST"
[ "$(grep -c "rename_exe = rename_exe_cmd" "$win")" = 2 ]
[ "$(grep -c "^{rename_exe}" "$win")" = 2 ]
if grep -q "OPTION_HIDE_TRAY) == \"Y\"" src/tray.rs; then echo "tray patch failed"; exit 1; fi
