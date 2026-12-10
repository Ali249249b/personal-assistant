# Personal Assistant — ابتدائی Flutter پروجیکٹ

یہ ایک ابتدائی Android ایپ پروٹوٹائپ ہے۔ اس میں ہوم اسکرین، اردو/انگلش ٹوگل، چیٹ UI، ٹولز اور سیٹنگز شامل ہیں۔

## اہم وضاحت
یہ ابھی مکمل AI ایپ نہیں ہے۔ چیٹ میں فی الحال نمونہ جواب آتا ہے۔ AI API، Firebase Login، محفوظ Backend، حقیقی وائس، تصاویر/ویڈیو اور نوٹیفکیشن اگلے مراحل میں جوڑے جائیں گے۔ API Key کو کبھی بھی `lib/main.dart` یا APK میں نہ رکھیں۔

## APK بنانے کا طریقہ
Flutter SDK اور Android build tools درکار ہیں۔ سرکاری گائیڈ:
https://docs.flutter.dev/platform-integration/android/setup

پروجیکٹ فولڈر میں:
```bash
flutter pub get
flutter create .
flutter build apk --release
```

APK کا راستہ:
`build/app/outputs/flutter-apk/app-release.apk`

## GitHub Actions
`.github/workflows/build-apk.yml` فائل ہر push پر APK بنائے گی اور اسے Actions artifact کے طور پر محفوظ کرے گی۔
