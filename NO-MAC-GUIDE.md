# بلا Mac — كيفاش تخرج الـIPA

الـIPA ما كتخرجش من كود، كتخرج من Xcode + iOS SDK (ديال Apple).
هادشي علاش كتخرج من سحابة (GitHub Actions) — مجاني، بلا حساب مطوّر، بلا كارط بنكية.

---

## الطريقة 1 — GitHub Actions (الأسهل، ~8 دقايق)

1. **github.com** → سجّل حساب (مجاني) → **New repository**
   - الاسم: `terminus-ipa`
   - **Public** ✔
   - Create repository

2. فـالريبو الجديد: **Add file → Upload files**
   - سحب **كلشي** اللي داخل هاد الفولدر ما عدا `.github/`
   - Commit changes

3. الـworkflow (الفولدر `.github` مخفي وما كيتسنا فـdrag & drop):
   - **Add file → Create new file**
   - فـاسم الملف كتب بالضبط:
     ```
     .github/workflows/build-ipa.yml
     ```
   - لصق محتوى `workflow-to-paste.txt` (اللي فهاد الفولدر) → **Commit changes**

4. **Actions** (فوق) → `build-ipa` → **Run workflow** → Run workflow

5. تسنّى 6–10 دقايق → دخل للـrun → لتحت فـ**Artifacts** → حمل **Terminus-ipa**
   فيه `Terminus-unsigned.ipa` و `Demo-unsigned.ipa`

> إلا طلع خطأ فـخطوة البناء: عاود Run workflow مرة أخرى (أغلب الحالات مشكل مؤقت فـrunner).

---

## الطريقة 2 — Codemagic (إلا GitHub عيّاك)

1. **codemagic.io** → Sign in with GitHub
2. Add application → اختار نفس الريبو → **codemagic.yaml** (موجود فالفولدر)
3. **Start new build** → من صفحة البناء تحمل `*.ipa`

مجاني ~500 دقيقة فالشهر، وXcode عندو دايما جديد.

---

## الطريقة 3 — Mac بالساعة

MacinCloud / MacStadium: ~$1/الساعة، كدخل ليها من المتصفح من أي جهاز، فيها Xcode.
من بعد: `chmod +x build_ipa.sh && ./build_ipa.sh`

---

## التوقيع (إجباري — iOS ما فيهش TrollStore)

الـipa اللي كتخرج **unsigned**. خاصها توقيع باش تركّب:

- **عندك Windows؟** Sideloadly (مجاني): ipa + Apple ID → Start. 7 أيام ومن بعد عاود.
- **ما عندكش حتى حاسوب؟** خدمة توقيع OTA مدفوعة: AppDB / Signulous / ESign → كتركب من Safari مباشرة بلا كابل.
- **صاحبك عندو Mac؟** Xcode → Window → Devices → + → 15 دقيقة وخرج.

من بعد التثبيت: **Settings → Privacy & Security → Developer Mode → ON** → عاود شعل الجهاز.

---

## مهم قبل ما تعبى

الثغرة مربوطة بـ**موديل الجهاز + build بالضبط**، ماشي غير نسخة iOS.
إلا كان الزوج ديالك خارج اللائحة فـ`device_profiles/`، التطبيق كيرفض من قبل ما يبدا —
هادشي ماشي مشكل فالـipa، الثغرة هي اللي ما كتلقاش الـoffsets.

شوف `device_profiles/readme.md` باش تعرف واش جهازك مدعوم.
