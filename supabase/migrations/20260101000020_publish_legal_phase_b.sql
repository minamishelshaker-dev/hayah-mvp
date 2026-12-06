-- Migration 20: publish the second set of reviewed legal documents (phase B): the per-file agreements and the procedure protocols.
-- Source texts: docs/legal/v1/. The mediation agreement gets a new current version (files opened before keep the version they froze).
update public.legal_documents set is_current = false where kind = 'mediation_rules' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'mediation_rules', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'mediation_rules'), $t$قواعد الوساطة والتوفيق$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$النطاق: يقتصر الإصدار الأول على الوساطة، وتتاح خدمة التوفيق في الإصدار الثاني.

1. البدء
تبدأ الوساطة أو التوفيق بعد قبول جميع الأطراف للاتفاق المخصص، وسداد الرسوم، وقبول المحايد المهمة.

2. التعيين
يتفق الأطراف على المحايد من الدليل. وعند عدم الاتفاق تطبق آلية الترشيح العشوائي الموثقة، مع جواز رفض القائمة وإعادة الجولة وفق القواعد.

3. الاستقلال
يقدم المحايد إفصاحاً مكتوباً ويلتزم بالإفصاح المستمر، ولا يجوز له تمثيل أحد الأطراف في موضوع مرتبط بالنزاع.

4. السرية
تظل العروض والمذكرات الخاصة والمناقشات سرية وغير قابلة للاستخدام كدليل في الحدود القانونية، باستثناء اتفاق التسوية النهائي وما يلزم لإثباته وتنفيذه.

5. الاجتماعات المنفردة
يجوز للمحايد عقد اجتماع منفرد، ولا يكشف ما يتلقاه خلاله إلا بإذن واضح من الطرف الذي قدمه.

6. النتيجة
تنتهي الوساطة أو التوفيق باتفاق تسوية، أو إعلان عدم جدوى الاستمرار، أو انسحاب طرف، أو انقضاء المدة. ولا يملك المحايد فرض نتيجة ملزمة.

7. الجمع بين الأدوار
لا يصبح الوسيط أو الموفق محكماً في النزاع ذاته إلا بموافقة مكتوبة مستقلة بعد انتهاء المسار الرضائي والإفصاح عن المخاطر.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'protocol_notices' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'protocol_notices', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'protocol_notices'), $t$بروتوكول الإخطارات الإلكترونية وإثبات التسليم$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$1. العناوين المعتمدة
يحدد كل طرف بريداً إلكترونياً ورقم هاتف وعنوان مقر صالحاً للإخطارات، ويلتزم بتحديثه فوراً.

2. القنوات
ترسل الإخطارات داخل المنصة وبالبريد الإلكتروني، ويجوز دعمها برسالة هاتفية أو بريد مسجل أو شركة توصيل للمستندات الجوهرية.

3. الإثبات
يحفظ النظام وقت الإرسال والتسليم والفشل والفتح والتنزيل والبصمة الرقمية، ولا يعد إشعار القراءة الوسيلة الوحيدة للإثبات.

4. الإخفاق
إذا فشل الإرسال تستخدم القنوات البديلة والعنوان التجاري الأخير المعروف بعد بحث معقول، ويحفظ سجل المحاولات.

5. الأحكام والتسويات
تسلم الأحكام واتفاقات التسوية وفق القانون ومتطلبات الإيداع والتنفيذ، ويجوز إتاحة نسخة إلكترونية للاطلاع دون أن تحل محل الأصل المطلوب.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'protocol_evidence' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'protocol_evidence', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'protocol_evidence'), $t$بروتوكول إدارة الأدلة والمستندات الرقمية$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$ترفع الملفات بصيغ مقبولة وخالية من البرمجيات الضارة، ويحفظ النظام النسخة الأصلية وبصمتها ووقت رفعها.
لا يستبدل مستند بعد تقديمه؛ ويقدم التعديل كنسخة جديدة مع تفسير. ويخصص لكل مستند رقم وفئة ووصف ومقدم وتاريخ.
يجوز طلب البيانات الوصفية أو الأصل الورقي أو ترجمة أو فحص خبير. ويعرض كل مستند على الطرف الآخر ما لم يكن موجهاً للوسيط في اجتماع سري.
لا يحذف مستند من سجل التحكيم بعد اعتماده إلا بأمر مسبب، مع بقاء سجل الحذف. وتخضع المستندات السرية لضوابط وصول خاصة.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'protocol_sessions' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'protocol_sessions', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'protocol_sessions'), $t$بروتوكول الجلسات المرئية وتسجيلها$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$يختبر الاتصال والهوية قبل الجلسة، ويلتزم المشاركون بالحضور من مكان يضمن السرية.
يحظر وجود شخص غير معلن أو استخدام وسيلة تلقين خفية، ويعلن كل مشارك الموجودين في الغرفة.
لا تسجل الجلسة إلا بقرار المحكم وموافقة الأطراف أو سند قانوني. وعند التسجيل يحدد الغرض والوصول والمدة، ويعتمد محضر مكتوب.
يجوز تعليق الجلسة عند خلل تقني يخل بالمساواة أو بحق الدفاع.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'protocol_awards' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'protocol_awards', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'protocol_awards'), $t$بروتوكول إصدار وحفظ وتسليم التسويات والأحكام$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$1. اتفاقات التسوية
يثبت النص النهائي في ملف مستقل، ويعرض كاملاً على الأطراف، وتؤخذ موافقة مستقلة من ممثليهم بعد إقرار السلطة. ويحفظ النص وبصمته وسجل قبوله.

2. الأحكام
يعد المحكم الحكم خارج أدوات الإدارة التي تسمح باطلاع غير ضروري، ويصدره كتابة وموقعاً وفق القانون. وتحفظ نسخة إلكترونية مؤمنة ويسلم الأصل بالطريقة اللازمة للتنفيذ.

3. المراجعة الشكلية
يجوز للإدارة التحقق من وجود البيانات الشكلية والتوقيعات دون مراجعة الأسباب أو المنطوق أو اقتراح تعديلات موضوعية.

4. ملف التنفيذ
يجمع ملف التنفيذ اتفاق التحكيم والإخطارات وإثبات التشكيل والإفصاحات والأوامر والحكم وشهادة التسليم والترجمات والإيداعات المطلوبة.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'multistage_clause' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'multistage_clause', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'multistage_clause'), $t$شرط التفاوض والوساطة والتحكيم متعدد المراحل$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$كل نزاع أو خلاف أو مطالبة تنشأ عن العقد أو تتعلق به، بما في ذلك تفسيره أو تنفيذه أو إنهاؤه أو بطلانه، يخضع أولاً لتفاوض مباشر لمدة عشرة أيام عمل من تاريخ الإخطار المكتوب بالنزاع.
إذا لم تتم التسوية، يحال النزاع إلى وساطة رقمية تديرها منصة حياة للعدالة الرقمية بواسطة وسيط مستقل وفق قواعد الوساطة التي قبلها الطرفان.
إذا لم تنته الوساطة بتسوية خلال عشرين يوم عمل من تعيين الوسيط، يفصل في النزاع نهائياً بواسطة محكم فرد وفق قواعد التحكيم السريع لمنصة حياة التي قبلها الطرفان.
يكون مقر التحكيم القاهرة – جمهورية مصر العربية، ولغته العربية، ويخضع لقانون التحكيم المصري. ويقر الطرفان بأن مشغل المنصة يقدم خدمات تقنية وإدارية ولا يكون محكماً أو طرفاً في النزاع. وفي جميع الإجراءات، تسري قواعد مركز القاهرة الإقليمي للتحكيم التجاري الدولي (CRCICA) السارية وقت بدء الإجراء بالقدر الذي يتيحه قانون التحكيم المصري من حرية الأطراف في الاتفاق على قواعد الإجراءات، وتكون لها الأولوية في التطبيق والتفسير عند أي اختلاف في التفسير أو تعارض مع هذه الوثائق، دون إخلال بالنصوص الآمرة في قانون التحكيم المصري وقواعد النظام العام، وهي الأعلى مرتبة في كل حال. ولا يعد ذلك إحالة لإدارة الإجراء إلى المركز، ولا يفيد أن المنصة تابعة له أو معتمدة منه. وتتولى المنصة وحدها الوظائف الإدارية والتقنية المبينة في قواعدها، ولا تحل محل المركز في أي سلطة قضائية أو تقديرية تخولها قواعده له أو لمجلسه، ويرجع في هذه المسائل إلى قواعد المنصة وما اتفق عليه الأطراف، أو إلى القضاء المختص حيث يوجب القانون ذلك.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'mediation_agreement' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'mediation_agreement', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'mediation_agreement'), $t$اتفاق إحالة نزاع قائم إلى الوساطة$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$يتفق الطرفان، بعد التحقق من هويتهما وصفة ممثليهما، على إحالة النزاع المحدد في طلب الوساطة المثبت داخل المنصة إلى وسيط مستقل وفق قواعد الوساطة لمنصة حياة.
الوساطة طوعية وسرية، ولا يملك الوسيط فرض نتيجة. ويجوز لأي طرف الانسحاب، ولا تصبح أي تسوية ملزمة إلا بعد اعتماد نصها النهائي من ممثلين ذوي سلطة.
لا يعد هذا الاتفاق اتفاق تحكيم، ولا يمنع أي طرف من المحافظة على حقوقه واتخاذ الإجراءات العاجلة التي يسمح بها القانون.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'arbitration_referral' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'arbitration_referral', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'arbitration_referral'), $t$اتفاق إحالة نزاع قائم إلى التحكيم$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$يتفق الطرفان كتابة على إحالة النزاع المحدد تفصيلاً في بيان نطاق النزاع المثبت داخل الملف إلى تحكيم نهائي ملزم بواسطة محكم فرد وفق قواعد التحكيم السريع لمنصة حياة.
يقتصر التحكيم على الطلبات والمسائل المبينة في بيان النطاق وأي طلب مقابل يقبله المحكم وفق القانون.
مقر التحكيم القاهرة، ولغته العربية، والقانون الإجرائي هو قانون التحكيم المصري.
يقر الطرفان باستقلال اتفاق التحكيم عن العقد الأصلي، وبسلطة ممثليهما في التصرف في الحق محل النزاع، وبأنهما أتيحت لهما فرصة الحصول على مشورة قانونية مستقلة.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'seat_law_language' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'seat_law_language', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'seat_law_language'), $t$اتفاق اختيار مقر التحكيم والقانون واللغة$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$يؤكد الطرفان أن مقر التحكيم القانوني هو القاهرة – جمهورية مصر العربية، وأن عقد الجلسات عن بعد لا يغير المقر.
يخضع الإجراء لقانون التحكيم المصري. ويطبق على موضوع النزاع القانون الذي حدده العقد، فإن خلا العقد من ذلك يحدد المحكم القانون الأكثر اتصالاً وفق القواعد واجبة التطبيق.
لغة الإجراء العربية، مع جواز قبول مستندات أجنبية وترجمتها بالقدر الذي يحدده المحكم.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'authority' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'authority', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'authority'), $t$إقرار الصفة وسلطة التمثيل$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$أقر بصفتي مستخدم الحساب أنني ممثل مفوض عن الشركة المبينة في بيانات الملف، وأن بيانات هويتي وصفتي صحيحة، وأنني أملك السلطة اللازمة لتقديم الطلبات واستلام الإخطارات والمشاركة في الإجراء.
إذا كان الإجراء يتضمن اتفاق تحكيم أو تسوية أو تنازلاً عن حق، أقر بأن لدي تفويضاً خاصاً وكافياً لذلك، وألتزم بتقديمه عند الطلب.
أتحمل المسؤولية عن أي بيان غير صحيح، دون إخلال بحقوق الشركة أو الغير أو سلطة المحكم أو المحكمة المختصة في التحقق من الصفة والسلطة.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'confidentiality' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'confidentiality', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'confidentiality'), $t$اتفاق السرية$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$يتعهد الأطراف والمحايدون والخبراء بعدم إفشاء معلومات النزاع أو استخدامها خارج الإجراء.
يستثنى من السرية ما يلزم لتنفيذ تسوية أو حكم، أو الامتثال للقانون أو أمر قضائي، أو استشارة المستشارين والممولين والمؤمنين الملزمين بالسرية.
يستمر الالتزام بعد انتهاء الإجراء، ويجوز اتخاذ التدابير القانونية المناسبة عند الإخلال به.$b$::text as body) d;
