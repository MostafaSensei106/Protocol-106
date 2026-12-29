# سجل التنفيذ

## 2026-12-28 — skills البيئات وخامات الجبل والبحر

- تثبيت `3d-ultra-realistic-water` و`texture-3d-game-landscapes` من MengTo،
  وWorld Building مع تبعيته من Scenario Labs عبر skill-installer. قراءة المصادر
  وتطبيق المفاهيم في Flutter Scene؛ لم نستبدل المحرك أو نشغل أدوات Unity/Three.js.
- تضاريس Domain-warped/Ridged وقنوات، وتجمعات Talus مزروعة على ارتفاع السطح.
  خامة Landscape فعلية بستة Samplers لثلج Snow 02 وصخر Rock Face وتربة Brown Mud؛
  Triplanar للصخور وSnow Retention حسب الميل/الارتفاع والتعرض، وWet Shore/Macro Detail.
- ٨ موجات Gerstner بمتغيرات CPU/GPU مشتركة ولف Phase، وVertex/Pixel Footprint Fade،
  مشتقات تحليلية لكل بكسل وMicro Detail، رغوة Jacobian/Shore Depth وامتصاص لوني.
  Height Query يعكس الإزاحة الأفقية للعوامات. انعكاس Planar على High فقط بحد دقة 0.35.
- المصدر التقني مراجع Epic/NVIDIA المنشورة، لا نسخ كود محرك مغلق. إشعارات MIT
  والمصادر والـHashes وخريطة التطبيق في [TERRAIN_OCEAN](phase-4/TERRAIN_OCEAN.md).
- تنسيق Dart وتنزيل الأصول فقط؛ **لا Analyze/Tests/Build/Benchmark/Capture**
  حسب طلب المستخدم. القبول البصري والأداء ما زالا مفتوحين لمراجعة اللاعب.

## 2026-12-28 — مراجعة البيئة والبحر والأسلحة

- بطلب اللاعب: إزالة المنصات/البرج المنفصلين خارج الساحة، وإضافة تضاريس صخرية
  متصلة للمحيط والأفق مع استمرار حدود اللاعب. لا عودة للأشجار.
- صورة سماء Poly Haven حقيقية داخل WeatherSky مع استمرار الوقت والسحب والشمس؛
  سطح البحر 65×65 وأربع موجات Gerstner وNormals تحليلية وRipple Shader ورغوة
  متحركة، وعوامتان بقوة طفو تقريبية مخمدة. لا سباحة أو Fluid Solver كامل.
- صوت أمواج مسجل وريح Synthesized SFX، CC0، مع Loop Seam وGain/Pan حسب
  الموقع والاتجاه والتغطية داخل المستودع، وإعدادات الصوت وPause الحالية.
- استبدال ترابيزات الأسلحة بلوحات وحوامل على الحيطة، وEye-distance للمركب منها.
  G يطلق Prop بزخم اللاعب ودوران وجاذبية وتصادم واحتكاك وSleep على Tick اللعبة؛
  الحفاظ على Ammo/Instance، وحد أقصى 24 سلاحًا مرميًا. لا Prop-to-prop solver.
- مصادر Sky/Wind/Surf وأداة إعادة تجهيزها وتفاصيلها في
  [ENVIRONMENT](phase-4/ENVIRONMENT.md). **لا اختبارات أو تحليل أو بناء أو
  Benchmark أو Native Capture** حسب طلب المستخدم؛ التنسيق وتجهيز الأصول فقط.

الحالة المرجعية في [ROADMAP.md](ROADMAP.md). سجّل نتائج القياس الفعلية والقيود، ولا
تعتبر إضافة الوثائق أو API Capability إكمالًا لنظام Gameplay.

## 2026-12-04  خط الأساس والتوثيق

- إنشاء الخطة الكاملة وRoadmap بـ53 بندًا وتدقيق المحرك وسجل التنفيذ داخل `client/docs/`.
- تثبيت قرار الساعة على المعصم الشمال: صحة/فلوس/عناصر/وقت/بوصلة/خريطة مع HUD/Watch/Both/Off.
- تصنيف الأنظمة الحالية على أساس الكود؛ الساعة والـBuy Menu والاقتصاد المحلي وParking ما زالت متبقية.
- خط الأساس السابق: Flutter Scene 0.24.6؛ `flutter analyze --no-pub` دون مشاكل، و67 اختبار Flutter ناجحًا قبل دفعة الحلقة الجديدة.
- الـPerformance Overlay السابق منفذ في المشروع: F3 أو `SHOW_PERFORMANCE`، وليس Benchmark يثبت 60/120 FPS.

## 2026-12-04  F03 / بداية Phase 0

التغيير: استخراج حلقة المحاكاة من `TrainingCubit` إلى
`lib/core/physics/fixed_step_loop.dart`، وربط التدريب بها دون إضافة Ticker ثانٍ أو
تغيير مصدر تحديث Scene Physics.

- الاحتفاظ بخطوة 1/120 ثانية و100 ms Frame Clamp وInterpolation للعرض.
- حد صريح 12 Substeps لكل Advance لمنع تراكم Catch-up غير محدود.
- `totalSteps` و`droppedSeconds` لتشخيص الوقت المستبعد بسبب Clamp أو Step Budget.
- عرض عداد خطوات الجلسة والوقت المستبعد تراكميًا داخل Performance Overlay؛ لا نسميه وقت تنفيذ CPU للفيزياء.
- تجاهل Delta غير الصالحة، وفصل Reset الجلسة عن التخلص من الكسر الزمني عند Resume.
- اختبارات لمعدلات 30/60/120، Interpolation، Stall، Budget، Invalid Delta، Pause/Resume وReset وتكامل التدريب.

التحقق: `flutter analyze --no-pub` دون مشاكل؛ `flutter test --no-pub` نجح بالكامل
بـ76 اختبارًا، منها 9 للحلقة الجديدة، مع تحديث اختبار Overlay لقراءة عداداتها.
جرى التحقق أيضًا من عدد بنود Roadmap وروابط الوثائق المحلية. القبول البصري ومقارنة
أداء Native قبل/بعد متبقيان؛ لا تغلق هذه الدفعة Phase 0 كلها.

## 2026-12-04: A01 + W01 / بداية Phase 1

بأمر المستخدم بدأت مرحلة Asset & Level Pipeline. التنفيذ الأول في
`lib/core/levels/`: Manifest v1 صارمة، AssetBundle Loader، وفحص مساحة Spawn مشتركة
بين التشغيل وأداة `tool/validate_level.dart`. Validator يفحص ملفات المصدر وContainer
GLB وEmbedded Buffers/Textures؛ Scene يبقى مسؤولًا عن Compilation والرندر.

- `tool/levels/export_blender_level.py`: Exporter بأسماء Metadata موثقة وتحويل المحاور، دون استبدال مجلد مستوى موجود.
- `assets/maps/pipeline_lab/`: غرفة أصلية قابلة لإعادة التوليد، GLB + JSON، مسجلة في Flutter Assets وتولد لها Scene ملف `.fsceneb` أثناء البناء.
- `TrainingCubit.configureLevel` و`ArenaLayout.fromLevel`: Collision وFlat Floor وSpawns/Targets/Pickups من الحزمة، مع رفض Spawn غير صالح قبل استبدال العالم.
- `TrainingScene`: تحميل GLB والإضاءة والتصادمات الوصفية، دون إضافة مجسمات التصادم مرتين أو تحميل الغابة في المستوى المستورد.
- اختيار `LEVEL_MANIFEST` في التطبيق والـPreview؛ الغابة الحالية هي الافتراضية.
- Reset يحافظ على Spawn/Yaw، والحدود تأتي من المستوى، والأسلحة المسقطة تراعي ارتفاع أرضيته.

التحقق:

- `dart run tool/validate_level.dart assets/maps/pipeline_lab/level.json`: VALID.
- `flutter analyze --no-pub`: دون مشاكل.
- `flutter test --no-pub`: 87 اختبارًا ناجحًا؛ منها 11 للـPipeline مع تسجيل AssetBundle والحركة والتصادمات والتحويل بين المحاور والبيانات غير الصالحة.
- `python3 -m unittest discover -s tool/levels -p 'test_*.py'`: 4 اختبارات ناجحة لتحويلات Exporter.
- `flutter build linux --debug --no-pub --dart-define=LEVEL_MANIFEST=assets/maps/pipeline_lab/level.json`: نجح، مع Scene-generated artifact للمستوى.

الحدود: لم تجر مراجعة مرئية داخل GPU Runtime لهذه الغرفة؛ Blender غير مثبت ولم يختبر
استدعاء Export الفعلي. Phase 1 لم تغلق: Navigation/Audio Zones/Triggers/LOD/Overview
وتوسعة Collision واعتماد Blender ما زالت متبقية. لا تعني Buy Zones Metadata تنفيذ
Economy. الشرح وأوامر التشغيل في [LEVEL_PIPELINE.md](LEVEL_PIPELINE.md).

## 2026-12-04: A01 + W01 / Schema v2 ومستهلكو Metadata

بعد طلب الاستمرار أضيفت دفعة ثانية من Phase 1، مع إبقاء عداد البنود كما هو:
24 منفذًا و9 جزئيًا و20 متبقيًا؛ توسعة بند جزئي لا تعني إغلاق المرحلة كلها.

- `level_metadata.dart`: Audio Zones/Triggers/Waypoints/Static LOD ضمن Schema v2؛ v1 القديم مدعوم، مع رفض استعمال حقول v2 في v1.
- `level_regions.dart`: أحداث Enter/Exit وOnce/Reset، مع Swept Body Test كي لا تفوت المناطق الرفيعة؛ Listener يحدد منطقة الصوت ذات الأولوية والتعادل بالـID.
- `TrainingCubit`: استهلاك المناطق على Fixed Simulation فقط، Callback للأحداث ورسائل HUD أثناء التواجد. Pause لا يقدم المحاكاة، وReset يعيد تسليح Once Triggers.
- `ambient_playback.dart` و`GameAudio`: تحميل Ambient مسبقًا وLoop واحدة، وتحديث Gain دون إعادة التشغيل كل Tick؛ Stop عند المغادرة/Mute/Pause وإعادة التشغيل عند Resume.
- `level_collision.dart`: Waypoints على Floor وClearance للاعب، وروابط معروفة لا تعبر الحواجز. هذه بيانات Graph وليست Navmesh أو AI مكتملة.
- `level_lod.dart`: ربط Imported Static Single-Primitive Siblings بمكون LOD الموجود في Scene؛ GLB Source Preflight يرفض الأسماء المفقودة والتحويلات المختلفة والأنيميشن/Morph/Skin غير المتوافقة.
- نقل GLB Preflight إلى Core ومشاركته بين AssetBundle Loader وCLI، مع استمرار Export واجهة Validator للاختبارات.
- توسعة Blender Exporter للأدوار والخصائص الجديدة، واختبارات للتحويل والروابط وLOD والـBoolean Properties.
- إعادة توليد Pipeline Lab: Trigger ترحيب وآخر رفيع Once، نغمة Ambient أصلية 60/120 Hz، ثلاث Waypoints، وCube/Tetrahedron LOD. لا تغير LOD التصادم.

التحقق:

- Validator: VALID للمستوى المُحدّث.
- `flutter analyze --no-pub`: دون مشاكل.
- `flutter test --no-pub`: 99 اختبارًا ناجحًا.
- Python exporter tests: 7 اختبارات ناجحة.
- `flutter build linux --debug --no-pub --dart-define=LEVEL_MANIFEST=assets/maps/pipeline_lab/level.json`: نجح.

الحدود: لا مراجعة مرئية/سمعية Native لهذه الدفعة ولا Export فعلي من Blender؛ لا
Navmesh/Bots أو Door Logic أو 3D Audio/Attenuation/Occlusion أو Crossfade. LOD
المحرك يستخدم أعلى التفاصيل في Shadow/Depth Passes. التفاصيل في
[LEVEL_PIPELINE.md](LEVEL_PIPELINE.md).

## قالب دفعة لاحقة

```text
التاريخ / أرقام Roadmap:
المشكلة والسلوك النهائي:
الملفات المتأثرة:
اختبارات / أوامر / نتائج:
Native captures / الجهاز والإعدادات / قياسات الأداء:
ما اكتمل وما لم يكتمل:
تغير قرارات المنتج إن وجد:
```

## 2026-12-04: A02–A07 / Phase 2 graphics and lighting

- استهلاك Concrete PBR فعليًا، Metric UV/Tangents، وربط المواد المستوردة الموسومة بمكتبة PBR وفحص مصدرها قبل التحميل. Pipeline Lab/Blender Exporter معدلان تبعًا لذلك.
- ميزانيات Shadow/Contact/GTAO/SSR، إعدادات AO Strength/Radius وSSR وLive GI محفوظة. GI تتبع الكاميرا وحقنها حي؛ Baking/Reflection Probes متبقية.
- سماء `.fmat` إجرائية وستة إعدادات وقت/طقس وسحب مع رياح ودورة شمس. SunLight وSkyEnvironment يستخدمان نفس البيانات. طلب المستخدم عدم استعمال Skybox ثابتة.
- أضيفت لمبات Emissive/Spot ليلية وأعمدة لها تصادم، بتدرج حسب ارتفاع الشمس وظلال محلية في High.
- المستخدم رفض السحب المسطحة؛ استبدلنا الطبقة المسقطة بكثافة 3D وRay Marching وامتصاص وتظليل داخلي، ثم زدنا العينات وأضفنا Dithering لإزالة الشرائط التي ظهرت في المراجعة الأصلية الأولى. التفاصيل والحدود في [GRAPHICS_QUALITY](GRAPHICS_QUALITY.md).
- شوهدت صور Native للصحو والفجر والغيوم والليل، مع تأكيد إضاءة الأرض بالمصابيح نهارًا/ليلًا واختفاء الشرائط بعد التصحيح. صور المعاينة في `/tmp/protocol106-captures/`؛ ليست Benchmark.
- التحقق: 112 Flutter tests ناجحة، 9 Python tests ناجحة، `flutter analyze --no-pub` دون مشاكل، وبناء Linux Debug للسماء الحجمية نجح. أعدنا المراجعة من `/tmp/p106-graphics-review` لأن ملفات بناء العميل تغيرت أثناء المعاينة؛ النسخة المعزولة تحتوي مصادر العميل نفسها.
- حصل تعارض AOT/Debug في إحدى محاولات المعاينة وجرى تجاوزه ببناء منفصل؛ ليس نجاح البناء وحده دليل القبول البصري. ظهرت تحذيرات Overlaps قديمة في الغابة، لا تزال معالجة جودة المحتوى مطلوبة.
- عدة Isolates للمهام الحسابية الثقيلة محفوظة في خطة الأداء؛ المستخدم أجّلها صراحة أثناء هذه الدفعة. لا يوجد نقل Gameplay أو GPU إلى Isolates.

حالة Master Roadmap: 24 DONE / 10 PARTIAL / 19 TODO = 53. A07 أصبح جزئيًا؛ GI Baking/Volumes/God Rays/مؤثرات الطقس الكاملة والـBenchmarks لم تُغلق. بدء Phase 3 يتم بعد تحقق دفعة الجرافيك، ولا يعني إغلاق هذه المتابعات الاختيارية.

## 2026-12-04: M06 + M07 / Phase 3 movement

- استخرجت قيم PlayerController في `MovementConfig` دون استبدال سرعاته بقيم الخطة النظرية؛ Ground/Air acceleration/friction والـCrouch/Slide/Jump timings تُستهلك فعليًا من Profile.
- `LocomotionMachine` تقدم حالة بعد حل التصادم، بجذور Ground/Air/Traversal؛ Sprint وSlide متنافيان، والـCombat Input لا يُمحى لتحديث أنيميشن الحركة.
- `TerrainLayout.normal` مطابق لمثلثات الارتفاع المرئية، و`KinematicBody` يمنع الصعود فوق حد الميل المعرّف. النزول والعبور بمحاذاة المنحدر مسموحان؛ الانزلاق الفيزيائي على Mesh خارج النطاق.
- `ObstacleTraversal`: Mantle/Vault من الأرض باستخدام Space + Forward أمام AABB مناسبة، وفحص Occupancy وحدود المستوى والأرض على المسار، مع إعادة الفحص أثناء الحركة وإلغاء عند عائق جديد أو Ctrl/Backward، وReset وPause/Resume. الحواف الضيقة والأسقف والجدران الطويلة مرفوضة؛ لا Collision Disable ولا Teleport إلى النهاية.
- `TrainingScene`: Lower/Return إجرائي للسلاح أثناء التسلق والخروج من ADS بصريًا؛ لا Hand IK أو Skeletal Climb Clip مزعومة.
- الاختبارات: **122 Flutter tests ناجحة**؛ اختبارات جديدة للتخصيص والـNormals والمنحدرات والحالات، وعبور بلا تداخل عند 30/60/120 Hz، منع الأسقف والحواف، العوائق الجديدة، الإلغاء/Reset وPause/Resume عبر TrainingCubit. 9 Python tests مستمرة بالنجاح. `flutter analyze --no-pub` دون ملاحظات.
- بناء Linux Debug لمعاينة الحركة نجح. المعاينة الأصلية على Pipeline Lab سجلت `mantling` ثم Idle عند Y=1.4، و`vaulting` ثم Idle خلف المقعد عند Y=0، والإلغاء إلى Crouch على الأرض، والقفز العادي إلى Jump ثم Idle. **CLEAR=true في جميع اللقطات**. شوهدت لقطات أثناء/بعد الحركة، والسلاح ينخفض أثناء التسلق ويرجع بعدها.
- صور `/tmp/protocol106-captures/movement_*.png` مؤقتة. ليست قياسًا للأداء أو اعتمادًا لكل خريطة. Air Ledge Grab وMoving Platforms وMesh Collision/Climb IK متابعات صريحة.

الرودماب: **26 DONE / 10 PARTIAL / 17 TODO = 53**. التنفيذ التالي Phase 4 الخاص بالأنيميشن والأصول. تفاصيل [الحركة](PLAYER_MOVEMENT.md).

التحقق النهائي للدفعة: `flutter build linux --debug --no-pub` لنقطة الدخول الرئيسية `lib/main.dart` نجح أيضًا في نسخة المعاينة المعزولة المطابقة. فحص الرودماب أكد 53 معرفًا فريدًا و26 DONE / 10 PARTIAL / 17 TODO، و`git diff --check` سليم.

## 2026-12-07: N06/N07 — مراجعة نقطة الاستكمال

- راجعنا Git: آخر دفعة committed هي `983abbd` للسماء والرندر، و`62f9dfa` للـLevel Pipeline؛ الحركة وUniversal Arms/Animation Library ضمن تغييرات محلية لم يُنشأ لها Commit.
- التنفيذ الحالي للأنيميشن يستخدم 68 Joint وSkeleton/Skin حية واحدة مع Mesh/Bind variants متوافقة، وPose Layers و6 Skeletal Reload Clips مشتقة من حركات المشروع وقابلة لإعادة التوليد. الاختبارات تقارن مصفوفات الرسم لكل مفصل، وليس موضع اليد وحده؛ فحص الانعكاس والـIK وBaking مستمر.
- إعادة التحقق قبل الدفعة الجديدة: **131 اختبار Flutter ناجح**. أثناء المراجعة الأصلية الحالية ظهر ARMS=1 / JOINTS=68 / RIG=m4a1، مع لقطات Fire/Reload وتبديل مراحل المؤثرات. هذه المراجعة ليست إعادة قبول بصري لكل الأسلحة الستة أو إثبات FPS.
- الوظائف N08/N09 للساعة والفحص باقية؛ المستخدم قدّم تنويع البيئة والجيم بلاي ثم حذف الأشجار على إضافة الساعة في هذه الدفعة.

## 2026-12-07: G06 + W05 — تحدّي التدريب ومزج الخامات وإزالة الأشجار

- **Gameplay:** زر `60 SECOND DRILL` في قائمة البداية وPause، ومؤقت Simulation 60 ثانية يقف مع Pause، ونتيجة ثابتة تشمل Score/Accuracy/Targets. Fire يتوقف عند النهاية، والمشي/النظر مستمران. إعادة التحدّي تصفر العداد والنتيجة والأهداف والمخزون، بينما RESTART يعود للتدريب المفتوح. بدء التحدّي بعد تحميل Level يحافظ عليه رغم Configure Level Reset.
- **Terrain:** خامة Lit واحدة `terrain_blend.fmat` مع أقنعة World-space في Vertex Colors. مزج مجموعتي PBR الحاليتين للأرض والحجر مع تربة مشتقة؛ Normal/ARM/Albedo بمقاييس متناسقة، وممرات بين الأكواخ والميدان وتغير عند النهر/الميل، مع Normals مستمرة عند حدود Chunks. لا Asset تراب/حصى جديد ولا تكديس Geometry أو تعديل تصادم الأرض.
- **إزالة الأشجار بطلب المستخدم:** حذف GLBs وLOD/Impostor وأطلسه وMetadata وأدوات توليده ومصادر Tree Small/Pine؛ إزالة التوليد والتحميل ورسم الأشجار وتصادم الجذوع. تنظيف Importer والـBuild Hook وSource Records والاعتمادات وGenerated Manifest. الحشائش القصيرة والسرخسيات مستقلة وباقية؛ لا Tree Colliders غير مرئية.
- **تحقق:** 134 اختبار Flutter ناجح؛ شملت مهلة التحدّي عبر 30/60/120 Hz وPause/النتيجة/Fire/Retry في اللعبة، والواجهة وأوزان مزج Terrain واتصالها وفحص عدم وجود أصول/أدوات الأشجار. `flutter analyze --no-pub`: لا ملاحظات. 9 اختبارات Python للـPipeline ناجحة، و`git diff --check` سليم.
- **Native:** بُنيت معاينة Linux Debug من نسخة مطابقة معزولة في `/tmp/p106-gameplay-review` لتجنب تعارض تشغيل المستخدم. الجولة الأصلية انتهت بكود 0، وحفظت سبع لقطات Fire/Reload/Flash/Smoke والميدان/النهر/الكابينة/المنحدر في `/tmp/protocol106-captures/`. شوهدت لقطات الميدان والنهر والكابينة، بلا أشجار ومع اختلاف الأرضية عند الميدان وضفة النهر. هذه لقطات Debug وليست Benchmark أو اعتمادًا فنيًا نهائيًا للخريطة.
- **حدود الدفعة:** لا Health/Wallet/Buy/AI أو Tactical Rounds مكتملة، ولا ساعة/Inspect جديدة. الخريطة تحتاج تفاصيل بيئية وأصولًا وتكوينًا فنيًا أكثر؛ مزج Terrain لا يحقق وحده جودة الخريطة النهائية. فصل Isolates متروك لمرحلة الأداء كما طلب المستخدم سابقًا.
- **Roadmap:** G06 أصبح PARTIAL، وR02 تغير إلى Static Prop LOD وPARTIAL بعد إلغاء Tree LOD/Impostors. **27 DONE / 12 PARTIAL / 14 TODO = 53 معرفًا فريدًا**. تفاصيل [GAMEPLAY_ENVIRONMENT.md](GAMEPLAY_ENVIRONMENT.md).

التحقق الختامي لدفعة G06/W05: بناء Linux Debug لنقطة الدخول الرئيسية `lib/main.dart` نجح أيضًا؛ اختبار التحدّي بعد تنظيف اختبار الواجهة أعيد ونجحت الاختبارات الثلاثة. المستخدم أنشأ لاحقًا Commit `ca3063b` للدفعة السابقة أثناء استمرار العمل؛ التعديلات التالية فوقه ولم ننشئ Commit تلقائيًا.

## 2026-12-07: GPU / Settings / Terrain assets — فوق ca3063b

- اكتشاف GPU عبر DRM/sysfs بأسماء lspci اختياريًا، مع PCI IDs وتعريفات ومسار فشل واضح. الاختيار Native محفوظ خارج GameSettings ويطبق في `main.cc` قبل GTK/Flutter. NVIDIA PRIME/Mesa DRI_PRIME، وSystem Default، وإعادة التنفيذ باستخدام بيئة الإقلاع الأصلية؛ إعادة التشغيل تعود للقائمة ولا تنقل جلسة اللعب.
- يتحقق Native من PCI/Display class/التعريف قبل الحفظ، ويرجع Auto إذا اختفى الجهاز. اختيار عدة NVIDIA غير مدعوم دون Provider Mapping، ولا Hot Switch أو Windows/macOS implementation وهمي. Launch Selection طلب للتعريف وليس اسم GPU مقاسًا من API لا تتوفر في Flutter GPU الحالي.
- اختبار التكامل `integration_test/gpu_selection_smoke.dart` استعمل XDG_CONFIG_HOME مؤقتًا. نجح حفظ NVIDIA وإعادة تنفيذ نفس العملية، وعاد Saved/Startup=0000:01:00.0 ثم حفظ Auto. **nvidia-smi أظهر عملية الاختبار PID 50508 على NVIDIA كعملية G**؛ عملية المستخدم الأخرى لم تُستخدم دليلًا للاختبار. فحص AMD بلا نافذة أعاد DRI_PRIME=pci-0000_06_00_0 مع NVIDIA_OFFLOAD=unset؛ الاختيار غير الصالح رجع Auto. لا قياس أداء مستنتج من ذلك.
- فُصل Environment عن Graphics، وأصبحت Settings خمسة تبويبات مع مجموعات Lighting/Atmosphere متقدمة مغلقة. GPU panel يوضح أن التطبيق يحتاج Restart. لا تعني هذه الدفعة إعادة تصميم Buy/Loadout/HUD التي لم تنفذ بعد.
- نُزلت خامتا Gravelly Sand وBrown Mud 03 من Poly Haven، CC0 1K Albedo/Normal/ARM، مع تحقق MD5 وSource URL/SHA-256/Bytes. مجموع الست مجموعات المسجلة **15,843,133 byte** من JPEGs، وليس قياس VRAM. Terrain يمزج المجموعتين فعليًا مع Concrete؛ `p106_gravel`/`p106_soil` متاحان للمستويات.
- التحقق: **137 اختبار Flutter ناجح**، والتحليل النهائي دون ملاحظات. بناء Linux لربط Native نجح، واختبار Restart نجح. بُنيت وشُغلت معاينة اللعبة بالخامات الجديدة مع NVIDIA override مؤقت، وأنتجت 7 Captures ثم خرجت بكود 0؛ شوهدت صورتا الميدان والنهر، بخامات الحصى/التربة ومن دون أشجار. ظهر تحذير واحد عند إعادة تحجيم نافذة OpenGL ثم استمر الرسم والالتقاط؛ هذه ليست جلسة Benchmark.
- تتبع طلبات المستخدم المتبقية صراحة في [GPU_AND_NEXT_BATCHES.md](GPU_AND_NEXT_BATCHES.md): CS Source1/Source2 conversion + drag/drop، Volumetric/procedural smoke وFlash، Performance، شراء/Loadout، أسلحة وأصل ذراعين مع الساعة/HUD. لم نُضف Placeholder APIs تدعي تنفيذها. G03 صار PARTIAL طبقًا لمعيار الدخان الجديد، والـMaster **26 DONE / 13 PARTIAL / 14 TODO = 53**.

إغلاق الدفعة الحالية: بناء `flutter build linux --debug --no-pub` النهائي لنقطة الدخول الرئيسية نجح مع Native GPU selection والخامات والـSettings الحالية. أضيفت `RELEASE_PATH.md` لتجميع المتبقي في دفعات تنتهي بحلقة لعب Offline وخريطة Parking وساعة/ذراعين ومحتوى ومؤثرات واستيراد خرائط وQA. الدفعة التالية G05/W08 للصحة والرصيد والشراء، وليست مواصلة تغييرات جرافيك بلا نهاية. الأداء مسار قياس مستمر مستقل. لم يُنشأ Commit لهذه الدفعة تلقائيًا.
# 2026-12-28 — RANGE 106 warehouse and presentation increment

Current request supersedes Parking-first ordering: build the playable warehouse
to follow the existing concept illustration, add seven material sets and continue
the next presentation phase. Historical entries below retain their original scope.

- Connected `facility_layout.dart`, `facility_environment.dart` and
  `coastal_water.dart` to the default `TrainingScene`, replacing its old range
  environment call. Shared structural boxes drive movement/hitscan, scene
  colliders and rendered walls, stairs, floors and galleries. Spawn faces the
  new entrance; legacy coordinate conversion and imported-level loading remain.
- Added seven 1K CC0 Poly Haven sets, retained original color/normal/ARM maps and
  source records, and registered them in `pubspec.yaml` and `hook/build.dart`.
  Asphalt, corrugated roof, shutter, rusted service props, wooden crates, brick
  lining and rubber mats use them in the actual scene. Geometry caches and
  instanced details avoid new per-frame prop allocations.
- Started Phase 2 with typed `ShotImpact` records, face normals, refined terrain
  intersections, a bounded 32-hit history, material-dependent pooled particles
  and 48 reused static bullet marks. Sky misses create no phantom hits. Reset
  clears marks and particles; moving targets do not leave floating decals.
- Updated map/menu descriptions, credits, README and current phase documents.
  See [warehouse](phase-4/README.md) and [combat effects](phase-2/README.md).
- Per the user's standing instruction: **no analyzer, tests, build, benchmark or
  native capture run**. Source hashes were checked while acquiring assets. No
  frame-time, visual-match or full-phase completion claim is made. Historical
  forest fixtures, native lighting/traversal review, final rig/ADS/inspect work,
  surface audio, overview/nav and measured resource budgets remain open.


# 2026-12-29 — lighting rig, exposure and volumetric warehouse air

- Added `LightingRigDefinition`, `SceneLightingController` and the RANGE 106 JSON
  rig; connected ownership to TrainingScene and removed competing atmosphere and
  night-lamp updates. Four neutral interior spots, two courtyard spots and two
  coral accents replace the old fills. Imported level lights retain their values.
- Unified sky/sun/water basis and simulation time, analytic Rayleigh/Mie daylight,
  photographic cloud contrast only, paced sky IBL and sequential local box probes.
  Optional SSR replaces overlapping environment specular; optional GI suppresses
  probe diffuse. No compute/SDK upgrade or Lumen claim.
- Added GPU luminance eye adaptation, 3 m room blend for +0.15 EV / reduced height
  fog, weather visibility and two bounded air volumes. The new two-pass raw
  shader bundle performs half-resolution Beer–Lambert/HG integration against
  sun/spot shadows and depth-aware HDR compositing. God Rays stay off.
- Added versioned one-time preferences migration, persistent later opt-outs,
  Environment controls and three work budgets. Regenerated settings serialization
  with build_runner and formatted Dart. Added focused migration/schema/bounds/
  blend tests and updated the day-cycle default expectation; **tests not run**.
- No analyzer, game build, benchmark or capture was run, per standing instruction.
  Target shader compilation, runtime appearance and performance remain pending;
  see [implementation and acceptance](phase-4/LIGHTING.md).

# 2026-12-29 — glass destruction and coastal environmental detail

- Connected pane destruction to authoritative box removal and renderer/collider
  removal, including 90 individually oriented roof panes. Added bounded fixed-step
  glass fragments and spatial break/debris/drop audio, with CC0 source records.
- Added 360 modular concrete paving slabs, seeded mountain grass/fern cover and wind sway, outside the paved compound.
  Added terrain-intersecting breakers/run-up, bounded spray and stronger normalized
  surf with continuous doorway shelter and shared breaker timing.
- Fixed reported missing facility constructor and standalone lamp update API.
  Read the player's saved build-hook stderr: materials compiled; raw lighting
  shader compilation aborted. Added `glesLanguageVersion: 300`; a targeted direct
  lighting shader compile then exited 0. No full game build/analyzer/tests/capture
  or benchmark run. New tests are present but not run. Details and limits:
  [environment details](phase-4/ENVIRONMENT_DETAILS.md).

# 2026-12-29 — dry surfaces and graphics stability follow-up

- Inspected ARM channel statistics and material bindings. Fixed concrete roughness
  multiplication, explicit dielectric material classes and nonmetallic glass.
  Removed wet courtyard overlays; lifted slab overlays to avoid competing surfaces.
- Added an explicit sky base for probe blending and made local captures specular
  only, preventing a previous probe blend from becoming the next base/diffuse
  feedback. Added bilinear PCF and reduced local fog/adaptation strength.
- Tuned neutral graphics defaults, made presets restore look gains as well as
  feature switches, and added lightingVersion 2 migration for old default values
  while retaining custom gains and opt-outs. Regenerated settings serialization.
  Added tests but did not run them; no full game build/analyzer/native capture.
  [Findings and current defaults](phase-4/LIGHTING_STABILITY.md).

Shadow-specific follow-up: pinned the first sun cascade to 14 m, enabled 18%
overlap and a 6–18 m far fade through a single quality policy. Removed the app's
camera-distance shadow toggle in favor of the engine's existing view selection;
Balanced requests up to four 512 px interior spots. Probe first captures now
happen during initial warm-up (the SDK's first capture renders all six faces),
with all shading tiers prepared. Subsequent probe slices defer during camera
motion until 350 ms settled. Added a quality-transition regression test; not run.

# 2026-12-29 — multi-district training campus

- Expanded the default playable site to 132 × 191 m with shared physical/render
  structures, roads, accessible CQB/gallery, container perch, precision canopy,
  movement platforms/tunnel and pitched effects hangar. Default targets total 24;
  target yaw now rotates their ray-hit volume as well as their rendered mesh.
- Added a fixed-clock traversal checkpoint run, north-up sector overview,
  one-capture world signs, street/room fixtures and simulation-clock ventilation.
  Extended the coastal support, surf and terrain grading; vegetation remains on
  the mountain outside the site. Added enclosure-aware audio for the new rooms.
- Added targeted campus/route/target/checkpoint tests, updated lighting data tests,
  and formatted Dart. No analyzer, tests, game build, capture or benchmark run.
  Runtime/visual/performance acceptance remains open. [Campus details](phase-4/CAMPUS.md).
