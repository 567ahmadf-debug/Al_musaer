# نسخة PowerShell من setup.sh
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (-not (Test-Path assets/fonts/Cairo.ttf)) {
  New-Item -ItemType Directory -Force assets/fonts | Out-Null
  Invoke-WebRequest 'https://github.com/google/fonts/raw/main/ofl/cairo/Cairo%5Bslnt%2Cwght%5D.ttf' -OutFile assets/fonts/Cairo.ttf
}
if (-not (Test-Path android)) { flutter create --org com.alfarran --project-name almusaer --platforms android . }
Remove-Item test/widget_test.dart -ErrorAction SilentlyContinue
$k = 'android/app/src/main/kotlin/com/alfarran/almusaer'
New-Item -ItemType Directory -Force $k | Out-Null
Copy-Item android_overlay/MainActivity.kt "$k/MainActivity.kt" -Force
Copy-Item android_overlay/AndroidManifest.xml android/app/src/main/AndroidManifest.xml -Force
if (Test-Path android/app/build.gradle.kts) {
  (Get-Content android/app/build.gradle.kts) -replace 'minSdk = flutter.minSdkVersion','minSdk = 24' | Set-Content android/app/build.gradle.kts
} elseif (Test-Path android/app/build.gradle) {
  (Get-Content android/app/build.gradle) -replace 'minSdkVersion flutter.minSdkVersion','minSdkVersion 24' | Set-Content android/app/build.gradle
}
flutter pub get
