# خط لولهٔ دارایی‌ها (مدل‌ها و بافت‌ها)

- محیط سندباکس فقط برای ارسال دستور است؛ ساخت مدل و بیلد روی GitHub Actions (رانر سنگی) انجام می‌شود.
- مدل‌ها در `tools/blender/build_assets.py` با Blender 4.2.4 ساخته می‌شوند و در `assets/models/*.glb` ذخیره می‌شوند.
- اجرا: GitHub → Actions → **build-models** → Run workflow. خروجی به‌صورت خودکار به `master` commit می‌شود.
- بافت‌ها CC0 از ambientCG هستند (`assets/textures/pbr`)؛ جزئیات در `assets/CREDITS.md`.
- قاعدهٔ کار: هر دارایی واقعی باید بافت PBR داشته باشد؛ مکعب و استوانهٔ ساده فقط موقت‌اند.

## مدل‌های فعلی

- `shelf_refah`، `counter_refah`، `ceiling_fixture`، `door_refah`، `phone_refah`، `flashlight_refah`
- `father_refah`، `cashier_refah` (انسان ساده با پارچه و پوست بافت‌دار؛ بدون انیمیشن)
- `storefront_refah` (نمای بیرونی با تابلوی قرمز؛ متن «رفاه» در بازی با Label3D نوشته می‌شود)
