# Flutter FPS  خطة التطوير

تاريخ اعتماد النسخة الأولى من الوثيقة: 2026-12-04.
الحالة الفعلية والمتابعة في [ROADMAP.md](ROADMAP.md).

## الرؤية والحدود

تطوير FPS ثلاثية الأبعاد باستخدام Flutter وDart وFlutter Scene، بحركة وGame Feel
مستوحاة من Modern Warfare، وأساليب أسلحة واقتصاد وجولات مستوحاة من Counter-Strike،
مع خرائط وهوية بصرية أصليتين. المشروع لعبة قابلة للعب وTechnical Showcase لقدرات
Flutter؛ نستخرج منه FPS Framework قابلًا لإعادة الاستخدام بعد استقرار الأنظمة.

لا نبني بديلًا كاملًا لـUnity/Unreal. نعيد استخدام أنظمة Scene، ونكتب قواعد اللعبة
وطبقة التنسيق. الصور والألعاب المذكورة مراجع فنية، وليست أصولًا نستخرجها ونوزعها.
الأولوية العملية: 40% إحساس اللعب، 30% البيئة والإضاءة، 20% الأداء، 10% HUD؛ توزيع
اهتمام مقترح، وليس قياس تقدم أو ميزانية ملزمة.

Desktop أولًا وOffline للإصدار الأول. دعم منصات Flutter الأصلية الحالي لا يعني
أن جودة وأداء جميع المنصات قد اعتمدا. Multiplayer مرحلة مستقلة بعد استقرار Offline.

## الواقع الحالي

- Flutter Scene المثبت **0.24.6**؛ ملف `pubspec.yaml` يستخدم نطاق `^0.24.6`، و`pubspec.lock` يحفظ الحل الحالي. تثبيت نطاق الإصدار نفسه قرار ترقية منفصل.
- التدريب الحالي ميدان خارجي بدون أشجار بستة أسلحة، مخزون والتقاط وإسقاط، أهداف ومؤثرات ودخان وفلاش وإعدادات محفوظة.
- المحاكاة المحلية 120 Hz؛ السيرفر 64 Hz. العميل Y-up بالمتر، والسيرفر Z-up بوحداته الحالية، ونموذجا الحركة مختلفان.
- PBR وHDR وظلال وAO وBloom وLOD وCulling ونوابض ارتداد وIK موجودة بدرجات موثقة في [التدقيق](ENGINE_AUDIT.md).
- توجد APIs شبكة وسيرفر Go به اقتصاد وجولات وBots؛ التدريب المحلي لا يستهلك هذه الأنظمة بعد.
- لا توجد ساعة مركبة على الذراع، ولا نظام صحة لاعب يتلقى ضررًا أو محفظة تدريب أو خريطة ساعة أو Buy Menu محلي مكتمل.
- عدد البنود المنفذة في قائمة المتابعة لا يساوي نسبة اكتمال اللعبة أو جودتها البصرية.
- Phase 1 تدعم Level Manifest v1/v2 وValidator/Loader ومستوى `pipeline_lab`، مع AABB/Flat Floor وSpawns/Targets/Pickups/Lights وAudio Zones وTriggers وStatic LOD وWaypoints بروابط خالية من التصادم. Navmesh/Bots وOverview واعتماد Blender وNative ما زالت متبقية. التفاصيل في [LEVEL_PIPELINE.md](LEVEL_PIPELINE.md).

## Technology Stack

| الطبقة | القرار |
| --- | --- |
| اللغة والتطبيق | Dart + Flutter Native. |
| الرندر | Flutter Scene وFlutter GPU / Backend يدعمه الإصدار المستخدم. |
| الفيزياء | محرك حركة Dart الحالي مع Scene `BasicSimulation` للاستعلامات؛ تقييم Backend إضافي عند الحاجة إلى Dynamic Rigid Bodies. |
| الرياضيات | `vector_math`. |
| الحالة | BLoC/Cubit للقوائم والإعدادات ولقطات HUD؛ لا بث Transforms عبر Cubit كل Frame. |
| صناعة الأصول | Blender؛ Unreal ممكن لتأليف هندسة قابلة للتصدير ضمن القيود. |
| الملفات | glTF 2.0 / GLB + JSON للـGameplay Metadata. |
| الخامات | Blender / Material Maker وخامات مرخصة جاهزة. |
| الصوت | SoLoud موجود؛ Spatial Audio وOcclusion وربط الأسطح تحتاج تنفيذًا. |
| التخزين | Shared Preferences للإعدادات الحالية؛ JSON للبيانات وSQLite فقط عند وجود حاجة فعلية. |
| الشبكة المستقبلية | السيرفر Go الموجود، مع Prediction / Reconciliation وتحويل الوحدات والمحاور. |

## المعمارية

التدفق: Flutter UI → Game Session / Match → Player + Combat + Equipment + World
→ Animation / Effects / Audio → طبقة FPS الأساسية → Flutter Scene.

- Player: Input، Character Motor، Locomotion، Camera.
- Combat: قواعد السلاح والذخيرة والتلقيم والـHitscan والمخزون.
- Equipment: تبديل وتجهيز ورمي وفحص، منفصل عن حالة الحركة.
- Animation: Base Clips ثم Locomotion وProcedural Feedback، مع IK/Pose Correction بترتيب يحافظ على المسكات. نثبت الترتيب بالتجربة مع أصول اللعبة.
- World: تحميل مستوى وCollision وNavigation وSpawns وZones وProps.
- Session: Modes وTeams وRounds وEconomy؛ المنطق هو مصدر الحقيقة للعرض.
- Core: التوقيت والأحداث والموارد والمدخلات والتشخيص، مع Adapters فقط عند حد يحتاج العزل.

تعمل Locomotion وCombat وEquipment كحالات مستقلة ينسقها Player Controller؛ لا
State Machine عملاقة ولا Booleans تسمح بالتعارض. Camera وAnimation تستهلكان حالة
المحاكاة ولا تقرران نتائج الحركة أو الضرر. للفيزياء مصدر تحديث واحد لكل World.

نحافظ مبدئيًا على `lib/core/` و`lib/features/` ونستخرج الوحدات تدريجيًا. الهيكل
المستقبلي يضم `fps_core`, `fps_scene_adapter`, `fps_physics`, `fps_animation`,
`fps_input`, `fps_audio`, `fps_effects`, `fps_level_pipeline`؛ لا ننشئ ثماني Packages
فارغة مقدمًا. المحتوى في player/camera/weapons/equipment/inventory/economy/watch/world/
enemies/game_modes، والعرض في hud/menus/settings/shop/scoreboard.

## المراحل ومعايير القبول

المدد التالية تقديرات الخطة الأصلية، وليست مواعيد إنجاز مثبتة. بعض الأساس موجود.

| المرحلة | تقدير | النطاق ومعيار الاكتمال |
| --- | --- | --- |
| 0  Audit & Foundation | 3–5 أيام | تدقيق APIs وإعادة الاستخدام؛ Fixed Loop وInput وLifecycle وموارد وPooling وEvents وDebug Console وProfiling وGraphics Config حسب الحاجة. التدريب يعمل دون تراجع سلوكي، مع مقارنة أداء على جهاز محدد قبل إغلاق المرحلة. |
| 1  Asset & Level Pipeline | 5–8 أيام | Blender Exporter + GLB + Metadata + Validator/Compiler. إضافة خريطة دون تعديل قواعد اللعب؛ رفض الوحدات والمحاور والأصول والـMetadata غير الصالحة برسائل واضحة. |
| 2  Rendering Quality | 5–10 أيام | PBR وHDR وShadows وAO وPost-processing وPresets. التقاط مشاهد مرجعية وقياسها، وإثبات أن الإعدادات تطبق فعليًا. |
| 3  Advanced Movement | 7–12 يومًا | Walking/Sprint/Crouch/Slide/Jump/Fall/Land/Stairs/Air Control/Ground Detection/Slope Handling، ثم Mantle/Vault؛ اختبارات انتقال وتصادم وOverhead Clearance واتساق بين معدلات الإطارات. |
| 4  Universal Animation | 7–14 يومًا | ذراعان موحدان، Profiles وعائلات أسلحة وClips وProcedural وIK؛ تجربة Rifle وPistol بنفس Rig دون كسر ADS أو Grip أو Reload. |
| 5  Wristwatch | 2–4 أيام | ساعة فعلية على المعصم الشمال، شاشة حية وخريطة وبوصلة وقراءة مشتركة مع HUD واختيارات العرض الأربعة؛ اختبار الفحص والتحميل والإخفاء والتخلص من الموارد. |
| 6  Weapons & Equipment | 7–12 يومًا | تعريفات Data-driven تفصل Gameplay عن الأصول والأنيميشن والصوت والمؤثرات، مع Inventory وSlots وSwitching واختبارات قواعد الذخيرة والتلقيم. |
| 7  Throwables & Effects | 5–8 أيام | Smoke/Flash/Molotov/Frag، Particles وDecals وScreen Effects وPooling وAudio Events؛ اختبارات Lifecycle والتأثير والتخلص من العناصر. |
| 8  World & Environment | 10–20 يومًا | خريطة Parking أولًا، ثم Desert/Industrial/Outpost، مع Props وأبواب وAudio/Surface Zones؛ اجتياز مسار لعب وتصادم وإضاءة وأداء لكل خريطة. |
| 9  UI / HUD / Buy | 5–8 أيام | Menus وMap Selection وLoadout وBuy وPause وSettings وScoreboard وResults وLoading Progress؛ Keyboard/Mouse/Touch وتخصيص Bindings وحفظ التفضيلات. |
| 10  Match / Economy | 5–8 أيام | Warmup → Buy → Active Round → End → Settlement → Next/Match End؛ رصيد افتراضي وقواعد شراء ومكافآت واختبارات منع الشراء غير المسموح. |
| 11  AI / Bots | 7–14 يومًا | Navigation وA* وBehavior/Perception وAnimation/Difficulty؛ Bots محلية تصل للأهداف وتتفاعل دون LLM/ML. لا نخلطها بـBots السيرفر الموجودة. |
| 12  Optimization | 5–10 أيام | Before/After لكل تحسين، مع تحميل وذاكرة وFrame Times ومسار ثابت؛ اجتياز ميزانية جهاز مرجعي وليس مجرد وجود Optimization API. |
| 13  Multiplayer | مستقلة مستقبلًا | دمج السيرفر الحالي، Replication/Validation/Prediction/Reconciliation/Lag Compensation/Matchmaking؛ خارج أول إصدار Offline. |

## Asset & Level Pipeline

المسار: مصادر مرخصة → Blender (UV/Materials/Optimization/Colliders/Metadata)
→ Exporter → GLB + JSON → Level Validator/Compiler → Scene Build Pipeline → Runtime.

الـCompiler يعالج Render Meshes، Collision، Navigation، Spawns، Buy Zones، Lights،
Interactive Objects، Audio Zones، LOD Groups ونسخة Manifest ووحداتها ومحاورها.
الخرائط Packages مستقلة، مثل:

```text
assets/maps/<map-id>/
  level.glb
  collision.glb
  navigation.glb
  level.json
  preview.webp
  textures/
```

أسماء Blender المقترحة: `SPAWN_TEAM_A_01`, `SPAWN_TEAM_B_01`, `BUY_ZONE_A`,
`COLLIDER_WALL_01`, `COLLIDER_FLOOR_01`, `PROP_BARREL_01`, `LIGHT_STREET_01`,
`TRIGGER_DOOR_01`. الاتفاق يصبح Schema مختبرًا قبل الاعتماد عليه في Runtime.

مصادر الأصول المرشحة للمراجعة: Poly Haven وambientCG للخامات/HDR، Fab وSketchfab
وCGTrader للبيئات/الذراعين، Quaternius وKenney للنماذج الأولية، Mixamo لحركة الجسم،
OpenGameArt وFreesound للأصول والصوت. ترخيص كل أصل وتاريخ ومصدر التنزيل وHash
ومتطلبات Attribution محفوظة؛ لا نفترض توافق ترخيص متجر كامل مع النشر Open Source.
استخدام أدوات SourceIO/Source 2 Viewer للتحويل لا يمنح حق توزيع خرائط Valve.

## Graphics & Game Feel

قرار المستخدم (2026-12-04): السماء **إجرائية بالكود**، مع Presets للوقت والطقس وسحب متحركة وشمس تتغير زاويتها وتتحرك معها الإضاءة والظلال. لا نعتمد صورة Skybox ثابتة كمصدر افتراضي. اللمبات تضيء عند حلول الليل وتنطفئ نهارًا. واقعية السحب وتدرج الإضاءة جزء من هذه الدفعة.

أولوية الإضاءة: PBR + إضاءة بيئة HDR (ناتجة من السماء الإجرائية) + GI + Soft Shadows + Tone Mapping، ثم بقية المؤثرات. نستخدم Directional للشمس، Point للمصادر المحلية، Spot للكشافات، وArea للوحات الإضاءة عند وجود محتوى مناسب. نعيد استخدام Scene دون إنشاء Controller فارغ لكل خاصية.

تم الإبلاغ عن بطء أثناء اللعب وتحريك الكاميرا. اقتراح عدة Isolates طويلة العمر لتجهيز المهام الحسابية الثقيلة محفوظ لمرحلة الأداء؛ المستخدم طلب **تأجيل تنفيذه حاليًا والاستمرار في الجرافيك**. نحدد المهام بالقياس، مع بقاء Widgets/Scene/GPU على مسارها المدعوم، وحدود للطوابير ونقل البيانات وتجاهل النتائج القديمة. لا نفترض أن تعدد Isolates يعالج اختناق GPU.

تفاصيل التنفيذ الحالي والحدود وخطة الإضاءة في [GRAPHICS_QUALITY.md](GRAPHICS_QUALITY.md).


| الأولوية | الخصائص |
| --- | --- |
| P0 | PBR، Normal Mapping، Environment Lighting، Dynamic Shadows. |
| P1 | AO، Tone Mapping، Color Grading، AA، Bloom، Contact Shadows. |
| P2 | SSR، Volumetric Fog، Vegetation Wind. |
| P3 | Water Shader متقدم، Dynamic Weather. |

نضبط تفاصيل الأسطح والبيئة وContact Shadows وExposure/Fog بدل رفع Polygon Count
دون قياس. نستهدف FPS واقعية مقروءة بصريًا؛ Photorealism ليس شرط الإصدار الأول.
GPU Instancing وLOD وCulling موجودة/مدعومة بدرجات مختلفة: نثبت الاستخدام والتكلفة
في لعبتنا، ولا نعيد بناء Renderer.

Game Feel: Sway وSpring Recoil وSmooth ADS وSprint-to-ADS وMovement Inertia وBob
وLanding Impact وTilt وSpatial Audio وSurface Footsteps وHit Feedback؛ ثم Inspect
وTactical Sprint وDirectional Damage وSurface-dependent Movement. توفر الإعدادات
خيارات لتقليل حركة الكاميرا، مع اختبار القراءة والفلاش والمؤثرات.

السرعات المرجعية القديمة 3.5/6.5/1.8/8.5 m/s وFOV 90 قيم تجريبية وليست إعدادات
المشروع الحالية. نبدأ باستخراج إعدادات الحركة الحالية دون تغيير الإحساس ضمن Refactor.

## الذراعان والأنيميشن

الهدف: قفازات Tactical سوداء، أكمام زيتونية، PBR بدقة 2K–4K حسب القياس، Skeleton
موحد، Weapon/Wrist Sockets، وساعة منفصلة. Skeletal Clips للحركات المؤلفة،
Procedural للتنفس وBob/Sway وADS والهبوط، Springs للارتداد، وIK لضبط اليد.

عائلات Rifle/Pistol/SMG/Shotgun/Bolt-action تعيد استخدام حركات متوافقة مع Profiles
خاصة للمسكات والتوقيت والصوت. لا يعني تشابه السلاح صلاحية نفس Reload لكل تصميم.
دعم Runtime Bone Manipulation وIK مستخدم بالفعل؛ محرك اللعبة يتيح Clip Blending،
لكن لا نفترض دعم Masked Additive Layers/Retargeting كاملًا بمجرد وجود أوزان Clips.
للأصول غير المتوافقة: Retarget ثم Bake في Blender مع حفظ الـBind Pose والمحاور.

نختبر تسلسل Base Clip → Corrections/IK → Viewmodel Feedback بحيث لا تعيد كتابة
العظام مسح نتيجة نظام آخر. شكل الطبقات النهائي يتبع الأصول المستخدمة وقياسات الأداء.
Inspect وReload وEquip وThrow وWatch Inspection لها قواعد إلغاء وانتقال واضحة.

## الساعة والـHUD  قرار المنتج

الساعة هي واجهة Gameplay على **المعصم الشمال** وليست مجرد زينة أو شاشة وقت.
تظل HUD التقليدية خيارًا. للمستخدم أربع حالات محفوظة ومستقلة عن Graphics Preset:

| الحالة | HUD | ساعة المعصم |
| --- | --- | --- |
| HUD فقط | تعمل | مخفية |
| الساعة فقط | مخفية | تعمل |
| الاثنان | تعمل | تعمل |
| بدون عرض معلومات | مخفية | مخفية |

إخفاء العرض لا يوقف Simulation أو قواعد اللعب. تبقى وسائل التحكم اللازمة والـPause
والمؤثرات المؤثرة على الرؤية (Smoke/Flash) تعمل. Crosshair وHit Feedback تخضعان
لقرار إعدادات عرض موثق أثناء التنفيذ، ولا نخفي أثر Flash لتعويض إخفاء HUD.

| المعلومة | مصدر الحقيقة المقصود |
| --- | --- |
| الصحة | Player Health System؛ لا نعرض `100` ثابتة باعتبارها صحة متغيرة. |
| الفلوس | رصيد Economy/Wallet الفعلي؛ Score منفصل عن الأموال. |
| عدد العناصر | Inventory/Equipment Slots وكمية Throwables، مع توضيح العناصر المحتسبة. |
| الوقت | Session Elapsed وRound Countdown عند وجود جولة؛ Device Time وضع منفصل. |
| البوصلة | Heading اللاعب من Transform المحاكاة مع تعريف North للمستوى. |
| خريطة اللعبة | Level Overview/Minimap الفعلية وحدود المستوى ومكان اللاعب واتجاهه. |
| الذخيرة والسلاح | Weapon State، Ammo/Reload/Equipped Slot. |
| Score / Eliminations | Match Statistics؛ عدد Targets منفصل في التدريب. |

HUD والساعة يستهلكان Readout/Snapshot مشتركة؛ لا يدير أي Renderer رصيدًا أو صحة
منفصلين. البيانات غير المتاحة في Training تعرض بوضوح كغير متاحة، ولا نصنع أرقامًا
لتبدو الساعة مكتملة. الخريطة لا تكشف مواقع أعداء لا تسمح بها قواعد اللعبة.

التركيب: WatchController + WatchDataProvider + WatchDisplayRenderer + WatchMaterial
+ WatchMode + WatchInspectionController. شاشة Material مستقلة؛ `WidgetComponent`
و`WidgetTexture` مرشحان من الإصدار المثبت لاستضافة Flutter على سطح 3D. نستخدم
Manual Capture عند تغير البيانات المرئية أو معدل محدود للبوصلة/الخريطة، ونقيس التكلفة.
Fallback إلى Atlas/Shader فقط عند إثبات الحاجة. نوقف Capture عند إخفاء الساعة.

T يطلب الفحص؛ Fire/ADS/Reload/Weapon Switch/Throw/Pause تلغيه وفق قواعد محددة.
تتحرك الساعة مع Wrist Socket ولا تغير اتجاه Hitscan. نتحقق من القراءة والـClipping
والمرآة والمحاور أثناء الوقوف وADS والتلقيم والجري، ومع الأسلحة المختلفة.

Customization لاحقًا: Black Ops / Desert / Woodland / Civilian عبر خامات وMeshes
وإكسسوارات متوافقة، مع الحفاظ على Skeleton وحركات صحيحة.

## الأسلحة والمؤثرات والصوت

هدف المحتوى لاحقًا: 2 Pistols، 2 SMGs، 3 Rifles، Sniper، Shotgun، Melee، و4 Throwables.
الـVertical Slice يستخدم سلاحين فقط؛ الستة الحالية لا تحذف أثناء تجهيز النسخة المصغرة.
لكل تعريف: Model وGameplay Config وAnimation/Audio/VFX Profiles وSockets.

Throwables: Equipped → Preparing → Throwing → Active → Expired. Smoke يحجب الرؤية،
Flash له Exposure وتعافٍ تدريجي وصوت، Molotov منطقة نار وضرر زمني، Frag انفجار وضرر
ومؤثرات. نستعمل Scene Particles وDecals حيث تدعمها النسخة، مع Pooling وAudio Events.
نبدأ Smoke بـBillboards محسنة؛ Volumetrics مرهونة بالأداء والدعم الفعلي.

الصوت المستهدف Spatial Emitters/Listener، Distance Attenuation وOcclusion وخطوات
حسب السطح، مع مستويات Master/Effects/Footsteps محفوظة. مجرد تشغيل SoLoud ليس
تنفيذًا للصوت المكاني.

## الخرائط والواجهات والجولات

| الخريطة | الغرض |
| --- | --- |
| Underground Parking | أول Vertical Slice، مساحة محدودة لضبط الضوء والخامات والحركة والشراء. |
| Desert District | مبانٍ وأزقة وساحات أصلية. |
| Industrial Complex | ارتفاعات متعددة وخامات معدن وخرسانة. |
| Outdoor Outpost | بيئة خارجية بدون أشجار، ممرات ومبانٍ وخامات متمازجة وغطاء صلب؛ المشهد الحالي قاعدة اختبار وليس خريطة نهائية. |

World Systems: Props ثابتة/ديناميكية، Doors، Indoor/Outdoor Lighting، Audio Zones،
Surface System، وChunk Loading عند الحاجة. Wind/Water/Weather مراحل جودة لاحقة.

الشاشات: Main Menu، Map Selection، Loadout، Buy Menu، Pause، Settings، Scoreboard،
Results، Loading Progress. نحافظ على Controls مناسبة للماوس والكيبورد واللمس.
فتح Buy Menu يحرر المؤشر ويوقف مدخلات الحركة/النار ويمنع المدخلات العالقة؛ إغلاقه
يعيد التحكم. الرصيد والوقت والمنطقة والـSlots تتحقق منها قواعد اللعبة، والسيرفر عند الربط.

| المفتاح المقترح مستقبلًا | الفعل |
| --- | --- |
| WASD / Shift / Ctrl / C / Space | Move / Sprint / Crouch / Slide / Jump. |
| B / R / G / F / T / E / Tab / Esc | Buy / Reload / Equipment / Inspect / Watch / Interact / Scoreboard / Pause. |

هذه ليست خريطة المفاتيح الحالية: F حاليًا Pickup وE رمي Smoke وG Drop وQ Flash.
لا نغيرها بصمت؛ تنفيذ Input Actions وRebinding يشمل Migration وحفظ الإعدادات
وتحديث Help/Touch والتعامل مع التعارضات.

Modes: Training + Free Roam للـAlpha؛ Deathmatch وTeam Deathmatch وTactical Rounds
للـBeta. Match Flow: Initialization → Warmup → Buy → Active → Round End → Economy
Settlement → Next Round / Match End. اقتصاد بعملة افتراضية وقواعد شراء ومكافآت.
Bots المحلية تحتاج Navigation/A* وPerception وBehavior وAnimation وDifficulty؛
لا نضيف LLM/ML.

## الأداء والـShowcase

هدف Desktop 1080p المبدئي 60 FPS (16.67 ms) وStretch 120 FPS (8.33 ms).
Ryzen 7 5800H / RTX 3070 / RAM 16GB مواصفات مرجعية وردت بالخطة وتحتاج تأكيد الجهاز
والـGPU المستخدم قبل أي Benchmark؛ ليست دليلًا على نتيجة.

ميزانية 120 FPS التوضيحية: GPU 5 ms، Physics 1، Gameplay .7، Animation .8، Other .83.
ليست قياسات فعلية؛ CPU/GPU قد يتداخلان. نسجل الجهاز/النظام/Build/Resolution/Preset/
Render Scale/Route/Warm-up، ونقيس Median/P95/P99 وLoading وMemory/GC حيث تتاح.
نقارن Before/After تحت الظروف نفسها.

Optimization المرشحة: Frustum/Occlusion Culling، Instancing، LOD، Texture Compression،
Pooling، Spatial Partitioning، Batching، Streaming، Animation Culling، Shader Tuning،
Dynamic Resolution. نستخدم الموجود أولًا، وننفذ فقط ما يخدم اختناقًا مقاسًا.
الـOverlay الحالي يوضح Scene FPS/CPU/Draws/Vertices؛ لا نسمي Vertices «Triangles»
ولا CPU Time «GPU Time». GPU Timing غير متاح في التدقيق الحالي.

لكل تقدم فيديو/بوست X اختياري: Procedural Animations، Shadows، Optimization،
Object Counts. نعرض القياسات وبيئة التشغيل ونفرق بين Prototype وMeasured Result.
لا نشر أو مراسلة تلقائيين ضمن تنفيذ هذه الخطة.

## الـVertical Slice والجدول

القبول الأول: خمس دقائق لعب على Parking، سلاحان، ذراعان Tactical بجودة معتمدة،
ساعة تقرأ بيانات حقيقية وخريطة وبوصلة وخيارات HUD الأربعة، حركة أساسية مصقولة،
إضاءة وخامات، Buy Menu محلي بقواعد صحيحة، وPerformance Overlay بقياسات موثقة.
التدريب والميدان الحالي يظلان مسار Regression خلال التطوير.

تقدير Vertical Slice: 3–5 أسابيع؛ Offline Beta: 3–5 شهور. توزيع 16 أسبوعًا مقترح:
W1–4 Foundations/Pipeline/Graphics/Movement؛ W4–8 Animation/Watch/Equipment/Effects؛
W8–12 Parking/UI/Economy/Modes؛ W12–16 Bots/Optimization/Beta. يعتمد على الأصول
والوقت المتاح والتحقق؛ لا نضع Multiplayer داخل هذا الالتزام.

## المخاطر والمراجع

تغير Scene APIs: قفل الحل والتجربة قبل الترقية. اختلاف Skeleton: اختبار أصلين قبل
التعميم. حدود Blending/IK: Composer أو Baked Clips وفق التدقيق. أداء الخرائط:
قياس ثم LOD/Instancing/Chunks. حقوق الأصول: ترخيص موثق. تضخم المشروع:
Vertical Slice أولًا. لا نفترض أن معرفة API أو وجودها في Engine يعني دمجها بنجاح.

مراجع الخطة للدراسة عند تنفيذ الجزء المختص، وليس ادعاء بمراجعة كل مصادرها:
[Flutter Scene](https://github.com/bdero/flutter_scene)،
[Unity C# Reference](https://github.com/Unity-Technologies/UnityCsReference)،
[Unreal Documentation](https://dev.epicgames.com/documentation/en-us/unreal-engine/)،
[Godot](https://github.com/godotengine/godot)، [Bevy](https://github.com/bevyengine/bevy)،
[Game Programming Patterns](https://gameprogrammingpatterns.com/)،
[LearnOpenGL](https://learnopengl.com/)، [Gaffer On Games](https://gafferongames.com/)،
[glTF Specification](https://registry.khronos.org/glTF/).

## Phase 3 — التنفيذ الحالي للحركة

استخراج إعدادات الحركة الحالية وحالات Ground/Air/Traversal، وحد صعود Terrain من Normal المثلث، وMantle/Vault للـAABB مع فحص المسار والإلغاء وتجميد Pause. الربط في PlayerController وKinematicBody وTrainingScene، دون تغيير نظام وقت المحاكاة أو قواعد الأسلحة. التفاصيل وحدود الدعم في [PLAYER_MOVEMENT.md](PLAYER_MOVEMENT.md). Hand IK وClips التسلق مراحل Animation لاحقة.

## Phase 4 — التنفيذ الحالي للأنيميشن

Skeleton مشترك بـ68 Joint مع Mesh/Bind variants تحافظ على الأصول المؤلفة؛ Wrist Socket يسار، وخامات الذراعين الحالية بتلوين زيتوني. Profiles لخمس عائلات، وPose Composer وBreathing وADS وRecoil/Reload/Equip/Traversal layers. مكتبة Reload GLB مشتقة من Choreography المشروع مع أداة Baking قابلة للإعادة وBone Mask/Weighted Sampling عبر AnimationPlayer المحرك، من دون ساعة أنيميشن ثانية. تفاصيل التحقق وحدود الأصول/Retargeting في [ANIMATION_FRAMEWORK.md](ANIMATION_FRAMEWORK.md). الساعة وعرض بياناتها واختيارات HUD/Watch هي Phase 5 التالية ولم تُنفذ بمجرد إضافة Socket.

## قرار المنتج — 2026-12-07

طلب المستخدم مراجعة Git والتغييرات غير الملتزم بها، والتركيز على Gameplay وبيئة تتنوع فيها الخامات بدل أرضية واحدة. أضيف تحدّي تدريب 60 ثانية وTerrain Material واحدة تمزج الغطاء الأرضي والحجر والتربة حسب الموقع والميل والممرات وضفة النهر. طلب لاحقًا إزالة الأشجار وكل ما يتعلق بها؛ حُذفت النماذج والمصادر والـLOD والـImpostors والتوليد وتصادم الجذوع، ولن يعيدها Importer. الحشائش القصيرة والسرخسيات باقية كغطاء أرضي مستقل. الساعة ما زالت مرحلة تالية وليست منفذة. راجع [GAMEPLAY_ENVIRONMENT.md](GAMEPLAY_ENVIRONMENT.md).

## توسيع الطلبات — 2026-12-07

طلب المستخدم اختيار GPU من الإعدادات وتنظيم UI، ومزيدًا من خامات الإنترنت والأسلحة والمابات، وسحب وإسقاط مابات Counter-Strike، ودخانًا وFlash إجرائيين أكثر واقعية عبر Scene، مع متابعة الأداء منفصلة، ونظام شراء/اختيار أسلحة والذراعين والساعة حسب الخطة. التنفيذ الحالي يغطي اختيار Linux عند إعادة التشغيل وتنظيم Settings وخامتي أرضية إضافيتين؛ لا يعني تنفيذ الاستيراد الخارجي/الدخان الحجمي/الشراء أو أصل ذراعين جديد. [التفاصيل وحدود كل دفعة](GPU_AND_NEXT_BATCHES.md).
