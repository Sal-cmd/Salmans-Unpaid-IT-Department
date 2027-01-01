# Salman’s Unpaid IT Department v1.2.0-beta.3 · Gaming & Drivers Edition

This is the third Windows 11 test build. Windows PowerShell 5.1 is built in. The app is unsigned. Review the source and follow your device policy. Use a new folder and keep the files together. Find [startup help](Startup-Help.html) and the [picture guide](First-Test.html) in docs.

## What changed in Beta 3

- Fixed a startup failure after selecting a game. Record A and B now share their PowerShell entry point with the Windows integration test. The recorder checks the selected process before fetching the helper and again before launch.
- Separate messages identify a closed game, missing output, helper failure, mismatched process or too few usable frames. When the timer ends, press **Alt + Tab** to see your FPS in **Game test**.
- Higher FPS settings covers MW4 and Marvel Rivals at 1080p, 2K (1440p) and 4K. Choose one change in the game yourself. The matching offline guide works without a download.
- Enter average FPS by hand if recording is unavailable. Each game and resolution keeps separate readings while this window is open. These entries never create recordings, frame charts or 1% lows.

## Carried over from Beta 2

- Search all 18 tools from the main window, including English and Arabic game names. Press Enter to open instructions. Press Escape to clear the search.
- **MW4** and **Marvel Rivals** have separate test routes. Select the game window before recording. Supported process names help identify the right window. The app does not modify game files, attach to a game or turn off protection.
- Compare average FPS, 1% low and the 99th percentile of frame time. **Game test** shows the time allowed for your target FPS and counts frames taking more than twice that long. A high average can hide uneven delivery.
- Keep the target, route and frame generation state fixed between A and B. The profiles offer a manual change to test. The app cannot check what you selected inside the game.
- Keep the matching **.mint.json** next to the CSV to restore the route, settings, note and readings. An altered CSV loses its automatic connection to those notes. Plain CSVs from other tools need an Application column for comparisons.
- Use **Slowest frame in A** or **Slowest frame in B** to jump directly to a hitch. **Save result PNG** exports one picture with the profile, timing values and frame charts. Notes, process names, file paths and device identifiers are excluded. Demo pictures are marked **EXAMPLE ONLY**.
- If B is cut short, A remains available. Settings stay locked during a pair, apart from your test goal, cap and notes. Keep the recording mode and ping option consistent. If only one file has matching settings, the app asks you to check the files.
- First preview recordings and presets remain readable. Use a new installation folder and keep your recordings. The main release is unchanged.

**Start without a game** — Double-click `START-HERE.cmd`, choose **Game test → Open game test → Try example**. Click a red bar. Those are sample numbers. The first real recording asks before fetching the pinned x64 PresentMon helper. **Import CSV** works offline.

| Try this | What to look for |
| --- | --- |
| Record the same route twice | Average FPS, 1% low and frames over 25 ms. |
| Click any bar | The worst frame that second and nearby CPU, GPU, dedicated memory and disk readings where available. |
| Opt in to ping | Compare router and internet replies alongside slower frames. |
| Select your display | Check the current Hz against your target and the game limit you enter. |
| Choose Smoothness or Image quality | Try one suggested change in the game and repeat. |
| Save a preset | Preview and restore the test fields. Apply the settings in your game manually. |

**Driver manager** now separates Windows offers, installed components, device errors and manufacturer listings. **Manufacturer** checks selected ASUS models with permission. It can compare a version you read in another app. This screen never installs drivers. For the first test, stop after reviewing results.

## النسخة التجريبية الثالثة للألعاب والتعريفات ١٫٢

أصلحنا مشكلة كانت تمنع بدء التسجيل بعد اختيار اللعبة. اختر **إعدادات لرفع الإطارات** عشان تشوف اقتراحات MW4 ومارفل رايفلز لدقة 1080p أو 2K أو 4K. غيّر خيار واحد بنفسك. تقدر تقارن متوسطين يدويًا بشكل منفصل إذا التسجيل ما اشتغل. النتائج تظهر بعد انتهاء المؤقّت.

النسخة غير موقّعة. راجع الملفات وتعليمات جهازك. فك الضغط في مجلد جديد وافتح `START-HERE.cmd`. اضغط **العربية** ثم **اختبار اللعب ← افتح اختبار اللعب ← جرّب المثال**. [الشرح بالصور](First-Test.html#ar) و[مساعدة التشغيل](Startup-Help.html) موجودين في مجلد docs.

جرّب نفس المسار قبل وبعد تعديل خيار واحد. قارن الإطارات البطيئة والقراءات والبنق الاختياري. تأكد من تردد الشاشة والحد داخل اللعبة. تقدر تحفظ إعدادات الاختبار وترجعها، وتعدّل خيارات اللعبة بنفسك.

بعد تسجيل A وB اضغط زر أبطأ إطار لكل تجربة لمراجعة التقطيع. تقدر تحفظ صورة النتيجة محليًا بدون ملاحظاتك وأسماء الملفات. إذا كانت التجربة الثانية قصيرة، أعدها وبتبقى الأولى عندك.

من إدارة التعريفات شوف وش عرض ويندوز وقارنه بصفحة الشركة أو برقم الإصدار المقترح من برنامج ثاني. في أول تجربة اكتفِ بالمقارنة بدون تثبيت.


في النسخة الثالثة ابحث عن **كود** أو **مارفل** من أول شاشة. اختر اللعبة في اختبار اللعب. ثبّت الهدف والمسار وتوليد الإطارات وغيّر إعداد واحد فقط. قارن أبطأ ١٪ وزمن P99. الرقم الأقل في P99 يعني إن ٩٩٪ من الإطارات خلصت في وقت أقصر. لحفظ الملاحظات والقراءات خلّ ملف **.mint.json** بجانب ملف CSV.
