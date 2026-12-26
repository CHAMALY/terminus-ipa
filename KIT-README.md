# Terminus — kit dyal l-build (bash nخرجو `.ipa` ونحربو الثغرة)

> 🟢 **ما عندكش Mac؟** → خود **`NO-MAC-GUIDE.md`**: فيه ٣ طرق كلها بلا Mac
> (GitHub Actions مجاني، Codemagic مجاني، Mac بالساعة)، والتوقيع والتثبيت بلا Mac،
> ولائحة الأجهزة اللي كتخدم عليها الثغرة.
>
> 🔧 **v2 ديال `build_ipa.sh`**: كيبني بلا schemes (`-target`)، كينزّل deployment target
> أوتوماتيكياً إلا كان Xcode قديم من الـSDK المطلوب، وكيعاود بـ`arm64` إلا رفض `arm64e`.
> يعني البناء على أي Xcode حديث كيدوز — ماشي شرط iOS 27 SDK.

## شنو كاين فهاد الـkit

- `Terminus.xcodeproj` — التطبيق اللي كيدير الـexploit (ANE kernel read/write + KASLR slide resolver)
- `demo/Demo.xcodeproj` — الـdemo ديال SpringBoard RemoteCall (كيخلي overlay كيبقى حتى بعد ما يخرج التطبيق)
- `sources/` `resources/` `third_party/` `device_profiles/` — الكود، الـHWX templates، وles profiles
- `build_ipa.sh` — سكريبت كيخرج `Terminus-unsigned.ipa` (ولا `Demo-unsigned.ipa`)
- `.github/workflows/build-ipa.yml` — نفس البناء ولكن فـmacOS ديال GitHub (إلا ما عندكش Mac)

## علاش ما لقيتش `.ipa` واجد هنا

هاد المشروع ماشي سكريبت ولا APK: هو **Xcode project** لـiOS، deployment target **27.0** وarch **arm64e**.
باش يخرج `.ipa` خاصك **Xcode اللي فيه iOS 27 SDK** (macOS). هادشي ما كاينش فـالبيئة اللي كنبني فيها،
والتوقيع (signing) كيحتاج Apple ID ديالك. داكشي علاش الـkit هنا واجد باش تخرجو بـأمر واحد.

## 1) البناء على Mac

```bash
cd Terminus
chmod +x build_ipa.sh
./build_ipa.sh          # -> Terminus-unsigned.ipa
DEMO=1 ./build_ipa.sh   # -> Demo-unsigned.ipa
```

السكريبت كيبني بلا signing (`CODE_SIGNING_ALLOWED=NO`) وكيدير `Payload/` + zip = ipa عادية.

إلا بغيتي من Xcode مباشرة:
`open Terminus.xcodeproj` → Signing & Capabilities → Team ديالك + Bundle ID خاصك
→ اختار الـdevice → Product → Archive → Distribute App → Development → خرج `.ipa`.

## 2) البناء بلا Mac (GitHub Actions)

دير fork ولا push لهاد الفولدر فـrepo ديالك، وغادي يخدم `build-ipa.yml` ويطلع الـipa فـArtifacts.
شرط واحد: الrunner يكون عندو Xcode فيه iOS 27 SDK (إلا كان قديم، بدل `macos-latest` بimage جديد).

## 3) التثبيت على الآيفون

الـipa غير موقعة ما كتتركبش. خاصك توقعها بـApple ID ديالك:

- **Sideloadly** (Windows/Mac) — أسهل طريق، كتعطي الـipa + Apple ID وكيركب مباشرة
- **AltStore / SideStore** — توقيع أسبوعي، كيعاود يتجدد
- من بعد التثبيت: **Settings → Privacy & Security → Developer Mode → ON** وكعاود تشعل الجهاز

ملاحظة: فـiOS 27 ما كاينش TrollStore، يعني التوقيع إجباري.

## 4) واش الثغرة غادي تخدم عندك؟ (مهم بزاف)

Terminus مرتبط بـ**exact device + exact build**. إلا ما كانش الزوج ديالك فهاد اللائحة،
التطبيق كيرفض من قبل ما يبدا (`fail closed`) — ماشي عيب فـالبناء:

| Device | iOS | Build |
| --- | --- | --- |
| iPad mini (A17 Pro) `iPad16,1` | 27.2.1 | `24B156` |
| iPhone 11 `iPhone12,1` | 27.2.1 | `24B156` |
| iPhone 11 Pro `iPhone12,3` | 27.2.1 | `24B156` |
| iPhone SE 2 `iPhone12,8` | 27.0.1 | `24A446` |
| iPhone SE 2 `iPhone12,8` | 27.2.1 | `24B156` |
| iPhone 18 Pro `iPhone19,2` | 27.0.1 | `24A446` |
| iPhone 18 Pro Max `iPhone19,7` | 27.0.1 | `24A446` |
| iPhone Duo `iPhone19,4` | 27.1 | `24A94425` |

- **iOS 27.3+ مصلّحة** (plane ID > 3 كيترفض، وLZFSE leak مسدود) → ما غاديش تخدم
- **iOS 26.x / 18.x** ما كايناش فيها هاد الـbug
- أول تشغيل كيحتاج إنترنت: كيجيب `kernelcache` ديال نفس الـbuild من CDN ديال Apple وكيكاشيه فـ`Caches/`
  (تقدر تحط `kernelcache` ولا `kernelcache.<profile>` فـbundle إلا بغيتي تشغيل offline)

## 5) الـdemo

`Demo` كيدير RemoteCall على SpringBoard وكيخلي overlay كيبقى نشيط حتى من بعد ما يخرج.
إلا بقا `Documents/bulk_session.open` من run قديم، **عاود شعل الجهاز** قبل ما تعاود.

## 6) إلا طلع خطأ فـالبناء

- `SDK < 27.0` → بدل Xcode بواحد فيه iOS 27 SDK
- `No signing certificate` → هادي غير إلا بنيتي من Xcode بلا ما تحيد signing؛ استعمل `build_ipa.sh`
- التطبيق كيدوز مباشرة على "unsupported" → الجهاز/الbuild ماشي فاللائحة، ماشي مشكل فـالـipa
