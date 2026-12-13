#!/usr/bin/env bash
# يجهّز مشروع أندرويد حول ملفات lib/ ويطبّق تعديلات المسعّر (Keystore + بدون صلاحية إنترنت)
set -euo pipefail
cd "$(dirname "$0")"

[ -f assets/fonts/Cairo.ttf ] || bash tools/fetch_font.sh

if [ ! -d android ]; then
  flutter create --org com.alfarran --project-name almusaer --platforms android .
fi
rm -f test/widget_test.dart

KDIR=android/app/src/main/kotlin/com/alfarran/almusaer
mkdir -p "$KDIR"
cp android_overlay/MainActivity.kt "$KDIR/MainActivity.kt"
cp android_overlay/AndroidManifest.xml android/app/src/main/AndroidManifest.xml

# Android Keystore (EC) يحتاج API 23 على الأقل؛ نرفع الحد الأدنى إلى 24
if [ -f android/app/build.gradle.kts ]; then
  sed -i 's/minSdk = flutter.minSdkVersion/minSdk = 24/' android/app/build.gradle.kts
elif [ -f android/app/build.gradle ]; then
  sed -i 's/minSdkVersion flutter.minSdkVersion/minSdkVersion 24/' android/app/build.gradle
fi
grep -q "minSdk" android/app/build.gradle* || echo "تنبيه: اضبط minSdk = 24 يدوياً"
flutter pub get
echo "جاهز. المفتاح العام للمُصدِر موجود في lib/licensing/vendor_public_key.dart (يجب استبداله بمفتاحك قبل البناء)."
