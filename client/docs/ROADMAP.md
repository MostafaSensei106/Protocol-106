# Flutter FPS  متابعة التنفيذ

## الدفعة الحالية — 2026-12-29

توسعة المجمّع: [ست مناطق تدريب مترابطة](phase-4/CAMPUS.md)، بمبانٍ وطرق وتصادم
وأهداف فعلية ومسار حركة مؤقت وخريطة تنقّل. المساحة الحالية نحو ثمانية أضعاف
الساحة السابقة، والقبول البصري والأداء غير معتمدين بعد.

إصلاح الجرافيك والظلال: [خامات جافة وانتقال ظلال مستقر](phase-4/LIGHTING_STABILITY.md).
مزج Cascades وتثبيت القريب وتدرج البعيد، إزالة تبديل ظلال المسافة المكرر،
وتجهيز المجسات ودرجات الشيدر وقت التحميل بدل أول دخول. لا قياس FPS مزعوم.

متابعة البيئة: [زجاج قابل للكسر وحشائش وبلاطات وتكسر أمواج](phase-4/ENVIRONMENT_DETAILS.md).
تجميع باندل الضباب المحدد نجح بعد إصلاح GLSL؛ القبول داخل اللعبة وقياسات الأداء
ما زالا مفتوحين.

أحدث تنفيذ: [Lighting Rig وEye Adaptation وLocal Volumetric Fog](phase-4/LIGHTING.md).
أضيفت تعريفات الإضاءة والانعكاسات والضباب ببيانات، ومزج التعريض داخل المستودع،
وظلال محلية بميزانيات Low/Balanced/High. البناء والاختبارات والقبول البصري مؤجلة.

أحدث متابعة: [تطبيق skills البيئات وتحسين الجبل والبحر](phase-4/TERRAIN_OCEAN.md)،
بثلج وصخر وتربة فعليين، Talus/Ridges وPer-pixel Ocean Shading. لا قياسات أو قبول بصري مزعوم.

متابعة مراجعة البيئة: [السماء والبحر والصوت ورمي السلاح](phase-4/ENVIRONMENT.md).
استبدلت العناصر المنفصلة بتضاريس متصلة، وأضيفت خلفية مصورة وموج ورغوة، وصوتان
للبيئة، وأسلحة معلقة على الحائط ورمي G بفيزياء Prop. القبول البصري والأداء ما زالا مفتوحين.

طلب المستخدم تقديم مستودع التدريب على توسعة الخرائط القديمة. الحالة الحالية
في [Phase 4](phase-4/README.md): بناء ساحلي فعلي وثلاثة أسقف زجاجية وسلالم
وبلكونات وسبع خامات PBR إضافية. وبدأت [Phase 2](phase-2/README.md) بإصابات
حسب الخامة وآثار طلقات محدودة. التحكم وبيانات الأسلحة في [Phase 1](phase-1/README.md).

ما زال متبقيًا اعتماد الشكل أثناء اللعب، معايرة الذراعين/ADS، Inspection والساعة،
Surface Audio وNav/Overview وميزانيات الأداء. لا نعتبر الفيز كاملة أو مقاسة.
التشغيل والتحقق والبنشمارك مؤجلون بطلب المستخدم.

**الجداول والعدادات التالية لقطة تاريخية بتاريخ 2026-12-07**؛ سجلات الدفعات
الأحدث أعلاه تحدد النطاق الحالي، ولا نحولها تلقائيًا إلى نسب اكتمال.

آخر تحديث: 2026-12-07. النطاق والقرارات في [الخطة](PROJECT_PLAN.md)، وأدلة الدفعات في
[سجل التنفيذ](IMPLEMENTATION_LOG.md). هذه حالات الكود الحالي، وليست اعتماد جودة AAA
أو إثباتًا لتحقيق هدف FPS. لا نحسب نسبة اكتمال زمنية من عدد البنود.

## الحالة الحالية

| المجموعة | منفذ | جزئي | متبقٍ | الإجمالي |
| --- | ---: | ---: | ---: | ---: |
| Foundation | 3 | 2 | 1 | 6 |
| Assets & Graphics | 5 | 2 | 0 | 7 |
| Player Movement | 7 | 0 | 0 | 7 |
| Animation & ViewModel | 7 | 0 | 2 | 9 |
| Gameplay | 1 | 3 | 3 | 7 |
| World & UI | 1 | 2 | 6 | 9 |
| Release | 2 | 4 | 2 | 8 |
| **المجموع** | **26** | **13** | **14** | **53** |

`DONE` = تنفيذ موجود ومحدد النطاق. `PARTIAL` = جزء موجود والباقي مذكور. `TODO` =
لم يتحقق معيار البند. نضيف `IN_PROGRESS` فقط لدفعة جارية فعلًا، ولا نعد وجود API
في Scene تنفيذًا في اللعبة. بند منفذ قد يحتاج تحسينًا بصريًا أو قياسًا قبل إصدار اللعبة.

## Foundation  6 بنود / Phase 0

| ID | الحالة | البند | الدليل / المتبقي ومعيار القبول |
| --- | --- | --- | --- |
| F01 | PARTIAL | تدقيق Flutter Scene | [ENGINE_AUDIT](ENGINE_AUDIT.md): تحقق من Rendering/Animation/Texture/Physics APIs؛ Custom Terrain/Sky Materials اختبرت Native؛ ما زالت Shape Cast وSpatial Audio وCompression Measurements تحتاج تجارب محددة. |
| F02 | DONE | تدقيق المشروع الحالي | [الخطة](PROJECT_PLAN.md) و[التدقيق](ENGINE_AUDIT.md) وهذا الجدول يربطون الأنظمة بملفاتها وحدود Offline/Server. حدثها عند تغيير التكامل. |
| F03 | DONE | Fixed Timestep / فصل المحاكاة | `core/physics/fixed_step_loop.dart` مستخدم في `TrainingCubit` على 120 Hz؛ Interpolation وFrame Clamp وStep Budget وDropped Time وPause/Reset واختبارات سلوكية. قبول أداء Phase 0 ما زال يتطلب مقارنة Native. |
| F04 | PARTIAL | Input Manager / Lifecycle | Raw Mouse/Touch وPause/Focus/Pointer Capture موجودة؛ متبقٍ Actions موحدة وRebinding ومنع التعارضات عبر الشاشات. |
| F05 | TODO | Resource / Events / Debug foundations | توجد Load/Dispose وEffect Pools محلية، لا Manager عام. أضف Cache/Lifecycle/Events/Debug Console عند أول استخدام ملموس مع إلغاء التحميل وحدود الموارد؛ لا تنشئ Abstractions فارغة. |
| F06 | DONE | Performance Profiler الأساسي | `render_performance.dart` و`render_performance_overlay.dart`: F3 وSHOW_PERFORMANCE، قياسات Scene حقيقية واختبارات. قياس GPU والـBenchmarks ليسا مكتملين. |

## Assets & Graphics  7 بنود / Phases 1–2

| ID | الحالة | البند | الدليل / المتبقي ومعيار القبول |
| --- | --- | --- | --- |
| A01 | PARTIAL | Blender / GLB Asset Pipeline | Exporter/Validator/Loader يدعمون Schema v1/v2 مع Audio Zones وTriggers وWaypoints وStatic LOD، موثقة في [LEVEL_PIPELINE](LEVEL_PIPELINE.md). متبقٍ اختبار Blender الفعلي وNavmesh وOverview وقبول Native بصري/سمعي. |
| A02 | DONE | PBR / Normal / ARM Materials | `arena_materials.dart` و`material_assets_test.dart`: مصادر أصلية وخامات مستخدمة بالفعل؛ الجودة البصرية لكل خريطة تحتاج مراجعة. |
| A03 | DONE | HDR / Environment Lighting | `scene_sky.dart` و`weather_sky.fmat`: سماء HDR إجرائية وسحب متحركة و6 Presets ودورة شمس مرتبطة بالظلال؛ SkyEnvironment يحدث إضاءة البيئة دوريًا. |
| A04 | DONE | Shadows / Contact Shadows | Cascades وQuality Budgets وContact Shadows مرتبطة بالإعدادات؛ القبول النهائي يقيس التكلفة والـArtifacts على الخريطة. |
| A05 | DONE | AO / Tone Mapping / Grading / AA / Bloom / Fog الأساسي | التنفيذ في Scene وإعداداته؛ وجود Height Fog لا يعني اكتمال Volumetric Fog. |
| A06 | DONE | Graphics Presets / Persistence | Low/Balanced/High وRender Scale/Frame Limit في Settings مع اختبارات؛ الأرقام ليست ضمان FPS. |
| A07 | PARTIAL | Rendering المتقدم | SSR وLive GI اختياريان بميزانيات جودة، وطقس السماء والسحب والشمس ولمبات ليلية. راجع [GRAPHICS_QUALITY](GRAPHICS_QUALITY.md). متبقٍ GI Baking/Reflection Probes/God Rays/Volumes/Wind/Water والأداء وقبول المشاهد النهائية. |

## Player Movement  7 بنود / Phase 3

| ID | الحالة | البند | الدليل / المتبقي ومعيار القبول |
| --- | --- | --- | --- |
| M01 | DONE | Character Motor / Collision / Stairs | `kinematic_body.dart` و`scene_body_component.dart`: جسم حركة قابل للاختبار ومزامنة Capsule؛ لا Dynamic Solver مكرر. |
| M02 | DONE | Walking / Sprint / Inertia / Air Control | `player_controller.dart` و`tactical_movement_test.dart` و`forest_and_animation_test.dart`. Tactical Sprint إضافي مستقبلًا. |
| M03 | DONE | Crouch / Clearance / Slide | انتقال الكاميرا وارتفاع الجسم وMomentum وStand Clearance موجودة؛ تُعاد مراجعة الحالات عند إضافة Mantle. |
| M04 | DONE | Jump / Fall / Ground / Landing | Gravity وCoyote/Jump Buffer وهبوط ونوابض وكشف Terrain/Cover؛ اختبارات حركة وتصادم. |
| M05 | DONE | Camera / ADS / FOV / Motion Settings الأساسية | الكود الحالي يطبق Sway/Bob/Tilt/FOV/Landing وSensitivity؛ فصل Composer وتحسين Accessibility مراحل متابعة. |
| M06 | DONE | Mantling / Vaulting للـAABB من الأرض | `obstacle_traversal.dart`: كشف وتخطيط وفحص الجسم والمسار قبل/أثناء العبور، منع الأسقف والحواف الضيقة والإلغاء وPause/Reset. Native Lab أكد Mantle/Vault/Cancel/Jump مع CLEAR=true. Hand IK/Air Grab/Moving Platforms ليست ضمن هذا التنفيذ؛ [التفاصيل](PLAYER_MOVEMENT.md). |
| M07 | DONE | Locomotion Config / State Machine / Slope Policy | `movement_config.dart`, `locomotion_state.dart`, `TerrainLayout.normal` و`KinematicBody`: القيم الحالية محفوظة في Profile، حالات Ground/Air/Traversal، رفض صعود Terrain فوق 50° مع نزول/حركة بمحاذاته. لا انزلاق فيزيائي تلقائي على Mesh؛ اختبارات سلوك وانتقال وNormals ناجحة. |

## Animation & ViewModel  9 بنود / Phases 4–5

| ID | الحالة | البند | الدليل / المتبقي ومعيار القبول |
| --- | --- | --- | --- |
| N01 | DONE | Spring Recoil / Landing | `weapon_feedback.dart`: نوابض تحليلية مع Interpolation وربط Camera/Hitscan. لا نستبدلها بـEuler بلا داعٍ. |
| N02 | DONE | Procedural Bob / Sway / Carry | `pose_composer.dart` يركب Locomotion/Procedural/Reload/Feedback/Equip/Traversal/Obstruction مع Shortest Quaternion Blend؛ Breathing يستجيب لـADS وإعداد تقليل الحركة. |
| N03 | DONE | Smooth ADS / Sprint-to-ADS | وضع السلاح وFOV وSensitivity يتبعان Aim Blend؛ السلاح والسيرفر ليسا مربوطين Multiplayer بعد. |
| N04 | DONE | Runtime Arm Control / Two-bone IK / Sockets | `DetailedWeaponRig` و`solveArm` ومسكات/Muzzle/Ejection/Magazine؛ Watch/Inspection ليست منفذة لمجرد وجود Sockets. |
| N05 | DONE | Procedural Reloads / Foley | `reload_motion.dart` وFoley بزمن WeaponState، ومكتبة GLB بست Reload Clips مخبوزة من Choreography المشروع؛ ليست حزمة تسجيلات أنيميشن احترافية جديدة. |
| N06 | DONE | Universal Tactical Arms / Compatible variants | `UniversalArmsRig`: Skeleton واحد و68 Joint وربط Skin حي واحد؛ Mesh/Bind variants مطابقة لكل سلاح، خامات أصلية بتلوين زيتوني وWrist Socket يسار. فحص مصفوفات الرسم لجميع العظام وNative Hip/ADS/Reload. تحميل أصول المصدر المكررة وتحسين الفن العام متابعات موارد/QA؛ [التفاصيل](ANIMATION_FRAMEWORK.md). |
| N07 | DONE | Families / Layers / Compatible retarget / Baked reloads | Profiles لخمس عائلات وPose Composer وBone Masks وWeighted Sampling عبر AnimationPlayer؛ ست Clips فعلية مع Baker قابل للإعادة، وعدم إعادة تطبيق IK المخبوزة. التوافق بالهيكل/الاسم وBind variants؛ Retargeting عام وBlender Add-on لأصول مختلفة غير منفذين، ويلزمان Pipeline خارجيًا. |
| N08 | TODO | Functional Left Wristwatch | صحة وفلوس ومخزون ووقت وبوصلة وخريطة وذخيرة/إحصاءات من مصادر فعلية؛ Widget-to-Texture + Watch Mesh/Wrist Attachment. القبول: لا أرقام تجريبية توصف كبيانات حقيقية ولا Captures أثناء الإخفاء. |
| N09 | TODO | Inspect / Watch Inspection / Customization | T للفحص وقواعد إلغاء Fire/ADS/Reload/Switch/Throw/Pause، مع عدم تغيير Hitscan؛ خامات وإكسسوارات متوافقة دون كسر Skeleton. |

## Gameplay  7 بنود / Phases 6–7، 10–11

| ID | الحالة | البند | الدليل / المتبقي ومعيار القبول |
| --- | --- | --- | --- |
| G01 | PARTIAL | Data-driven Weapons / Equipment | ستة أسلحة لها Specifications وRig Profiles؛ ما زال Enum/Branches وصوت/أنيميشن موزعة. استخرج Definitions/Profiles دون تغيير قواعد الذخيرة. |
| G02 | DONE | Inventory / Slots / Switching / Pickup / Drop | `weapon_state.dart` و`TrainingCubit` و`weapon_pickup.dart` مع اختبارات Ammo/Slots/Pickup؛ الاقتصاد ليس جزءًا مكتملًا منه. |
| G03 | PARTIAL | Smoke / Flash / Basic Combat VFX | Lifecycle وFlash Exposure وSmoke Visibility وScene Particle Emitters موجودة؛ المستخدم طلب استبدال Sprites بدخان حجمي/إجرائي وFlash أكثر واقعية. هذا الجزء لم ينفذ بعد؛ لا نعتبر ParticleSystem وحده إغلاقًا له. |
| G04 | TODO | Frag / Molotov / Decals / Effect Framework | ضرر منطقي واختبارات نطاق/زمن ومؤثرات وصوت وPooling وتنظيف الموارد؛ لا Particle بلا أثر Gameplay مطلوب. |
| G05 | TODO | Health / Wallet / Economy / Purchase Rules | Player Health حقيقية ورصيد مستقل عن Score وشراء بحدود Zone/Time/Slots ومكافآت؛ مصدر بيانات HUD/Watch مشترك. عرض +100 الحالي ليس Health System. |
| G06 | PARTIAL | Offline Match / Rounds / Game Modes | تحدّي 60 ثانية من القائمة: مؤقت Simulation يقف مع Pause ونتيجة Score/Accuracy/Targets محفوظة عند النهاية ومنع Fire بعدها وإعادة المحاولة. Free training مستمر؛ Rounds/Economy/DM/TDM/Tactical لم تنفذ. [التفاصيل](GAMEPLAY_ENVIRONMENT.md). |
| G07 | TODO | Local Bots / Navigation / Perception | Waypoints وروابط خالية من التصادم أصبحت بيانات مستوى مدعومة؛ Navmesh/A*/Behavior/Difficulty/Animation وحركة Bots محلية ما زالت متبقية. Bots Go لا تغني عن دمج Runtime العميل. |

## World & UI  9 بنود / Phases 1، 8–9

| ID | الحالة | البند | الدليل / المتبقي ومعيار القبول |
| --- | --- | --- | --- |
| W01 | PARTIAL | Level Package / Metadata / Loader | Manifest v2 وAssetBundle/GLB/LOD Preflight، Trigger Enter/Exit وAmbient Loops ومناطق صوت وStatic LOD وWaypoints بروابط مفحوصة، مع استمرار v1. Navmesh/Overview وMesh Collision واعتماد Blender/Native متبقية؛ Buy Rules والأبواب ليست منفذة لمجرد وجود Metadata. |
| W02 | TODO | Underground Parking | أول Vertical Slice: أصلية، حدود واضحة، خامات وإضاءة وSpawns/Buy Zones ومسار 5 دقائق وتصادم وأداء مقاسان. |
| W03 | TODO | Desert District | بعد قبول Parking؛ أزقة/ساحات وخامات وهوية أصلية، مع قبول الحركة والقراءة والأداء. |
| W04 | TODO | Industrial Complex | بعد ثبات Pipeline؛ ارتفاعات متعددة وعبور وSurface/Audio Zones واختبارات سقوط/تصادم. |
| W05 | PARTIAL | Outdoor Outpost / Environment | أزيلت الأشجار وأصولها وتصادمها بطلب المستخدم؛ أرضية PBR بمزج مسارات/حجر/تربة وضفة نهر مع المباني والحشائش القصيرة. Level Package/أبواب/Audio Zones/Surface Footsteps واعتماد نهائي ما زالت متبقية. |
| W06 | DONE | Existing Menu / HUD / Pause / Settings | Launcher وLoading وPause وTouch وSettings وHUD موجودة؛ لا يعني ذلك اكتمال كل شاشات الإصدار أو اختيارات الساعة. |
| W07 | TODO | HUD/Watch Modes / Rebinding / Accessibility | أربع حالات محفوظة: HUD فقط/Watch فقط/Both/Off؛ Readout واحدة، إخفاء العرض لا يلغي التحكم أو Smoke/Flash. Actions وBindings قابلة للتعديل مع معالجة تعارض F/E الحاليين. |
| W08 | TODO | Buy Menu / Loadout | Flutter UI يتبع قواعد G05؛ تحرير/استعادة Pointer، إيقاف حركة/Fire في القائمة، منع الطلبات غير الصحيحة وتكرار الشراء. |
| W09 | TODO | Map Select / Scoreboard / Results / Loading Progress | الشاشات تقرأ Session/Level فعلية، Keyboard/Mouse/Touch؛ Progress حقيقي وخيارات HUD/Watch لا تكسرها. |

## Release  8 بنود / Phase 12 وما بعدها

| ID | الحالة | البند | الدليل / المتبقي ومعيار القبول |
| --- | --- | --- | --- |
| R01 | DONE | Frustum Culling | `view_visibility.dart` و`visible_instance.dart` واختباراتهما؛ مراجعة Shadow Casters خارج الكاميرا عند ضبط الجودة. |
| R02 | PARTIAL | Static Prop LOD | ألغي Tree LOD/Impostors وأزيل كوده وأصوله بطلب المستخدم؛ Static LOD لمستويات GLB متاح في Pipeline Lab. توسيعه لعناصر البيئة الفعلية وقياسه متبقٍ. |
| R03 | PARTIAL | Instancing / Batching / Spatial Queries / Occlusion | Scene يوفر أساسًا للرندر، واللعبة تختار Vegetation؛ متبقٍ إثبات batching/occlusion الفعلية وقياس اختناقات التصادم قبل إضافة Spatial Index. |
| R04 | TODO | Repeatable Performance Benchmarks | Native Profile/Release، جهاز/Resolution/Preset/Route ثابتة، Frame Percentiles وLoading/Memory، Before/After؛ 60/120 FPS أهداف وليست نتائج. |
| R05 | PARTIAL | Texture / Resource / Memory Budgets | Scene build outputs وMaterial Loading وCasings Pool موجودة؛ متبقٍ VRAM/GC/Cancellation/Streaming/Compression Measurements وحدود ميزانية معتمدة. |
| R06 | PARTIAL | Accessibility / Platform / Spatial Audio QA | Settings/Mouse/Touch وAmbient Zones مع Pause/Mute/Gain موجودة؛ Spatial Emitters/Attenuation/Occlusion وSurface Footsteps وفحص motion/flash والأنظمة الأصلية المختلفة لم تعتمد. |
| R07 | DONE | Current Asset Provenance | `THIRD_PARTY_ASSETS.md` وLicenses/Source Hashes للأصول الحالية؛ أي Arms/Watch/Map جديدة تحتاج سجلًا قبل الدمج. |
| R08 | TODO | Offline Slice / Beta / Open Source / Multiplayer Gate | قبول 5 دقائق Parking والسلاحين والذراعين/الساعة/Buy/الأداء؛ ثم Beta واستخراج Packages مستقرة. Multiplayer مستقل ولا يعتبر مكتملًا بسبب وجود السيرفر. |

## الدفعات التالية بالترتيب

الدفعة الحالية **GPU/UI/Materials مغلقة ضمن نطاق Linux المحدد**؛ 137 اختبارًا وتحليل وبناء ومراجعة Native ناجحة. الخريطة الكاملة للإغلاق في [RELEASE_PATH.md](RELEASE_PATH.md).

1. **G05 + W08**: Health/Wallet/Purchase Rules وBuy Menu واختيار الأسلحة ببيانات حقيقية.
2. **G06 + W09**: Match/Rounds/Settlement/Scoreboard/Results؛ ثم **G07** Bots محلية.
3. **W02 + W01**: Parking أصلية مصقولة مع مواد متنوعة وProps ومسار خمس دقائق، دون أشجار.
4. **N08 + N09 + W07**: ساعة وInspection وHUD/Watch/Both/Off مع المصدر نفسه للصحة/الرصيد/المخزون؛ واعتماد الفن النهائي للذراعين.
5. **G01/G02/G04 + G03**: أسلحة ومعدات أكثر، ثم دخان وFlash إجرائيان وتحسين الصوت؛ متطلبات المستخدم موثقة في [GPU_AND_NEXT_BATCHES.md](GPU_AND_NEXT_BATCHES.md).
6. **A01/W01/W09**: Drop لحزم خارجية، ثم Source1/Source2 conversion لخرائط Counter-Strike مع تحقق وتصادم ومصادر محلية.
7. **R04 مسار مستمر**: Profile/Release لكل توسعة ثقيلة، وتحسين CPU/GPU/موارد وفق القياس. Alpha/Beta/إصدار Framework بعد اجتياز بوابة القبول.

## بوابة قبول الـVertical Slice

- [ ] Parking أصلية قابلة للتحميل عبر الـPipeline.
- [ ] سلاحان مع Arms Tactical معتمدة وReload/ADS/Movement دون Clipping مؤثر.
- [ ] ساعة على المعصم الشمال تعرض البيانات الحقيقية والخريطة والبوصلة ويمكن فحصها.
- [ ] HUD فقط، Watch فقط، Both، Off تعمل وتحفظ الاختيار، دون تعطيل مدخلات أو مؤثرات Gameplay.
- [ ] Health/Wallet/Inventory/Time مشتركة بين العرضين، وBuy Menu بقواعد فعلية.
- [ ] جلسة خمس دقائق كاملة مع Pause/Resume/Reload/Switch/Purchase دون أخطاء مانعة.
- [ ] اختبارات ومراجعة Native وقياسات على جهاز وإعدادات موثقين.
- [ ] تراخيص جميع الأصول موزعة وموثقة، مع حدود الأداء والخصائص المعروفة.

هذه بوابة إصدار وليست ثمانية بنود إضافية في عداد الـ53.

## تحديث Phase 2 — الجرافيك والإضاءة

- Concrete PBR فعلية وMetric UV/Tangents، ومواد مستوردة بعلامات `p106_*` مع فحص المصدر؛ لا نستبدل مواد الفنان غير الموسومة.
- AO قابل للضبط وGTAO في High، وContact Shadows وSSR وLive GI اختياريان. الميزانيات تجريبية وليست ضمان FPS.
- سماء إجرائية بدل HDR ثابتة: 6 Presets، Time/Day Length/Cloud Speed محفوظة، سحب مشكّلة بالضوضاء وإضاءة اتجاهية، SunLight واحد يتبع نفس اتجاه القرص.
- لمبات Emissive + Spot تشتغل تدريجيًا عند الغروب؛ Shadow Maps محلية في High فقط. نهارًا صفر شدة.
- المرحلة ما زالت جزئية؛ لم ننه GI Baking ولا مؤثرات الطقس الكاملة ولا Benchmarks. عمل Isolates مؤجل بطلب المستخدم.

## تحديث Phase 3 — الحركة

أنجزت دفعة M06/M07 بعد مراجعة دفعة الجرافيك. التفاصيل في [PLAYER_MOVEMENT.md](PLAYER_MOVEMENT.md). 122 اختبار Flutter ناجح، والتحليل سليم، وNative Capture سجل وضعًا خاليًا من التداخل أثناء وبعد التسلق والعبور والإلغاء والقفز. الدفعة التالية بحسب الخطة: Phase 4، الأصول والـAnimation Families/IK/Universal Rig؛ لا يعني إغلاق بنود الحركة اعتماد أنيميشن يدين للتسلق لم تُضف بعد. Master: 26 DONE / 10 PARTIAL / 17 TODO.

## تحديث Phase 4 — الأنيميشن

Rig/Skin مشتركة مع Bind/Geometry variants للأسلحة الستة، وProfiles وPose Layers وSkeletal Reload GLB مشتقة من حركات المشروع الحالية. تصلح المعايرة M24 لقراءة المنظار دون الذراع، وتصلح IK تحت Parent معكوسة. توجد Wrist Socket للمرحلة التالية؛ لا ساعة أو HUD/Watch modes فعليًا بعد. راجع [ANIMATION_FRAMEWORK.md](ANIMATION_FRAMEWORK.md). Master: 28 DONE / 10 PARTIAL / 15 TODO.

## تحديث 2026-12-07 — استكمال الجيم بلاي والبيئة

تحدّي 60 ثانية ومزج أرضية PBR، وإزالة الأشجار نهائيًا من المحتوى الحالي والأدوات والاستيراد والتصادم. احتفظنا بالحشائش والسرخسيات المستقلة. أصبح G06 جزئيًا، وR02 جزئيًا بعد إلغاء مسار الأشجار لصالح Static Prop LOD. العداد الحالي: **27 DONE / 12 PARTIAL / 14 TODO = 53**. السجلات الأقدم توثق الحالة وقتها وليست وصفًا للمشهد الحالي.

## تحديث GPU/UI/Materials — 2026-12-07

- Linux يكتشف PCI GPUs ويطبق اختيارًا محفوظًا قبل GTK/Flutter، مع Restart وSystem Default. NVIDIA وAMD على جهاز المراجعة ظاهران؛ اختبار Native أعاد تشغيل نفسه على NVIDIA وظهرت عملية الاختبار على الكرت في nvidia-smi. لا تبديل حي أو دعم اختيار Windows/macOS مزعوم.
- Settings إلى خمسة تبويبات، مع فصل Environment وإخفاء تفاصيل Lighting/Atmosphere المتقدمة. Buy/Loadout/HUD الكامل لم تنته لمجرد تنظيم Settings.
- خامتا Gravelly Sand وBrown Mud 03، 1K CC0، مستخدمتان فعليًا في Terrain مع Concrete، وProfiles للمستويات المستوردة. لا إعادة للأشجار.
- G03 أصبح PARTIAL لأن شرط الدخان الإجرائي/الحجمي الجديد ما زال مفتوحًا. بقية طلبات الأسلحة واليدين والساعة والشراء وCS map drag-and-drop والأداء موثقة بحدود القبول في [GPU_AND_NEXT_BATCHES.md](GPU_AND_NEXT_BATCHES.md).
- العداد الحالي **26 DONE / 13 PARTIAL / 14 TODO = 53**؛ عدادات الدفعات السابقة تاريخية.
