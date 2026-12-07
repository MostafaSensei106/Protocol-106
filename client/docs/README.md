# Flutter FPS  وثائق التنفيذ

هذه الوثائق تجمع الخطة المتفق عليها وقرارات المنتج وحالة التنفيذ الفعلية.

| الملف | الاستخدام |
| --- | --- |
| [PROJECT_PLAN.md](PROJECT_PLAN.md) | الرؤية، المعمارية، المراحل، الساعة والـHUD، حدود الإصدار الأول ومعايير القبول. |
| [ROADMAP.md](ROADMAP.md) | قائمة متابعة بـ53 بندًا، المنفذ والجزئي والمتبقي، والخطوة الحالية. |
| [ENGINE_AUDIT.md](ENGINE_AUDIT.md) | قدرات المحرك التي تحققنا منها، وحدود التحقق، وقرار Reuse / Implement / Extend. |
| [IMPLEMENTATION_LOG.md](IMPLEMENTATION_LOG.md) | سجل دفعات التنفيذ والملفات المتأثرة والتحقق لكل دفعة. |
| [LEVEL_PIPELINE.md](LEVEL_PIPELINE.md) | صيغة المستوى وأوامر الـValidator والـBlender Exporter وتجربة مستوى الاختبار. |
| [GRAPHICS_QUALITY.md](GRAPHICS_QUALITY.md) | خامات PBR والسماء والطقس ولمبات الليل وخطة الإضاءة والتحقق البصري. |
| [PLAYER_MOVEMENT.md](PLAYER_MOVEMENT.md) | إعدادات وحالات الحركة وSlope Policy وMantle/Vault والتحقق. |
| [ANIMATION_FRAMEWORK.md](ANIMATION_FRAMEWORK.md) | Rig مشترك وSkin variants وPose layers وSkeletal Reload وBaking والتحقق. |

| [GAMEPLAY_ENVIRONMENT.md](GAMEPLAY_ENVIRONMENT.md) | تحدّي التدريب، مزج خامات الأرضية، إزالة الأشجار والاختبارات وحدود التنفيذ. |

| [GPU_AND_NEXT_BATCHES.md](GPU_AND_NEXT_BATCHES.md) | اختيار GPU في Linux وتنظيم Settings والخامات الجديدة وتفاصيل طلبات الخرائط والمؤثرات والشراء والذراعين القادمة. |

| [RELEASE_PATH.md](RELEASE_PATH.md) | إغلاق الدفعة الحالية وترتيب ما يلزم لإصدار لعبة Offline قابلة للعب ومعايير قبول كل دفعة. |

## طريقة التحديث

1. قبل بدء دفعة: حدد أرقام بنودها في `ROADMAP.md`، وتبعياتها ومعيار قبولها.
2. بعد التنفيذ: أضف سجلًا في `IMPLEMENTATION_LOG.md` بالملفات والاختبارات والقيود.
3. حدّث الحالة والعدادات في `ROADMAP.md`. وجود API في المحرك وحده لا يعني تنفيذ الخاصية في اللعبة.
4. غيّر قرارات المنتج في `PROJECT_PLAN.md` إذا تغير الاتفاق؛ احتفظ بسبب التغيير في السجل.
5. لا تعتبر مرور الاختبارات إثباتًا للأداء أو اعتمادًا بصريًا؛ سجل الجهاز والإعدادات والقياسات للقبول البصري والأداء.

العميل يعمل Offline حاليًا، والسيرفر موجود بالفعل داخل `server/`. إنشاء هذه الوثائق لا يعني اكتمال مراحل الخطة.
