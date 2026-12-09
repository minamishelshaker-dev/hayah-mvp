-- Migration 21: publish the third set of reviewed legal documents (phase C): model forms for neutrals and parties.
-- Source texts: docs/legal/v1/ (files 29-32 and 34-39), copied unchanged from the founder's reviewed set. Read-only models (scope 'public'):
-- nothing is accepted or collected through them, so signing up and the per-file consents are untouched.
-- Document 11 (digital negotiation rules) is NOT published: negotiation belongs to release 2 (text kept in docs/legal/v2/).
insert into public.legal_kinds (kind, scope, position, short_title) values
  ('neutral_disclosure', 'public', 50, 'نموذج إفصاح المحايد عن الاستقلال والحياد'),
  ('mission_acceptance', 'public', 51, 'نموذج قبول مهمة المحايد'),
  ('challenge_form', 'public', 52, 'نموذج طلب رد المحايد والرد عليه'),
  ('terms_of_reference', 'public', 53, 'محضر المهمة أو الشروط المرجعية'),
  ('settlement_agreement', 'public', 54, 'نموذج اتفاق التسوية'),
  ('award_on_agreed_terms', 'public', 55, 'طلب تحويل التسوية إلى حكم بشروط متفق عليها'),
  ('first_procedural_order', 'public', 56, 'نموذج الأمر الإجرائي الأول'),
  ('session_minutes', 'public', 57, 'نموذج محضر الجلسة الرقمية'),
  ('admin_certificate', 'public', 58, 'نموذج شهادة إدارية بسير الإجراءات والإخطارات'),
  ('delivery_receipt', 'public', 59, 'نموذج تسليم الحكم أو اتفاق التسوية');
update public.legal_documents set is_current = false where kind = 'neutral_disclosure' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'neutral_disclosure', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'neutral_disclosure'), $t$نموذج إفصاح المحايد عن الاستقلال والحياد$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$يقر المحايد بأنه أجرى فحصاً معقولاً للعلاقات، وأنه مستقل ومحايد وقادر على أداء المهمة في المدة المحددة.
ويلتزم بالإفصاح عن كل علاقة سابقة أو حالية مع الأطراف أو ممثليهم أو الشركات المرتبطة، وكل مصلحة مالية أو مهنية، وكل ظرف قد يثير شكوكاً جدية حول استقلاله أو حياده.
ويقر بواجب الإفصاح المستمر، وبأن الإفصاح لا يعني تلقائياً وجود تعارض، وإنما يتيح للأطراف تقييم الظرف وممارسة حقوقهم.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'mission_acceptance' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'mission_acceptance', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'mission_acceptance'), $t$نموذج قبول مهمة المحايد$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$أقبل المهمة المحددة في ملف النزاع بصفتي محايداً مستقلاً، وأتعهد بالالتزام بالقانون والقواعد ومدونة السلوك والسرية والمواعيد.
أقر بتوافر الوقت والكفاءة، وبعدم ربط أتعابي بالنتيجة، وبعدم وجود تعارض غير مفصح عنه، وبعدم تفويض وظيفتي أو استخدام أداة ذكاء اصطناعي لإصدار قرار أو حكم نيابة عني.
ألتزم بإخطار الأطراف والمنصة فور ظهور أي ظرف جديد يؤثر في قدرتي أو استقلالي أو حيادي.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'challenge_form' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'challenge_form', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'challenge_form'), $t$نموذج طلب رد المحايد والرد عليه$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$طلب الرد
يبين طالب الرد سبب الطلب وتاريخ العلم به والوقائع والأدلة، ويقر بأن الطلب مقدم بحسن نية وليس لتعطيل الإجراء.

رد المحايد
يجيب المحايد عن الوقائع ويقرر التنحي أو الاستمرار، دون مناقشة موضوع النزاع.

رد الطرف الآخر
يبين الطرف الآخر موقفه وأسانيده خلال المدة المحددة.

الإجراء
في التحكيم تطبق المواعيد والآثار المنصوص عليها في قانون التحكيم المصري، وتحفظ الطلبات والردود في سجل مستقل، ولا تحل المنصة محل المحكمة المختصة في اختصاصاتها الآمرة.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'terms_of_reference' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'terms_of_reference', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'terms_of_reference'), $t$محضر المهمة أو الشروط المرجعية$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$يتضمن محضر المهمة:
- بيانات الأطراف وممثليهم وعناوين الإخطار.
- اتفاق التحكيم ونطاقه.
- ملخص الوقائع والطلبات والطلبات المقابلة.
- المسائل الأولية المتنازع عليها.
- اسم المحكم وإفصاحه.
- المقر واللغة والقانون.
- الجدول الإجرائي.
- قواعد الأدلة والسرية والجلسات.
- الرسوم والأتعاب.
- طريقة إصدار الحكم وتسليمه.
اعتماد المحضر لا يمنع المحكم من تعديل المسائل أو الجدول بما يحقق العدالة والكفاءة بعد سماع الأطراف.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'settlement_agreement' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'settlement_agreement', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'settlement_agreement'), $t$نموذج اتفاق التسوية$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$يثبت اتفاق التسوية وصف النزاع، والتزامات كل طرف، ومواعيد وطريقة التنفيذ أو السداد، وأثر التأخير، والمصروفات، والسرية، والتنازلات المتبادلة، وإنهاء الإجراءات، والقانون والاختصاص المتفق عليهما.
يقر كل طرف بأنه فهم الاتفاق، وأتيحت له فرصة الاستشارة القانونية، وأن ممثله مخول بالتوقيع.
لا تسري التسوية إلا بعد قبول النص النهائي كاملاً، ولا يجوز تعديلها إلا كتابة وبموافقة جميع الأطراف.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'award_on_agreed_terms' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'award_on_agreed_terms', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'award_on_agreed_terms'), $t$طلب تحويل التسوية إلى حكم بشروط متفق عليها$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$يطلب الطرفان من هيئة التحكيم، بعد التحقق من وجود تحكيم قائم واختصاصها، إثبات شروط التسوية في حكم تحكيم بشروط متفق عليها وفق القانون.
يقر الطرفان بأن الطلب طوعي، وأن الحكم تترتب عليه آثار الحكم التحكيمي، وأن الهيئة غير ملزمة بإثبات شرط غير مشروع أو خارج اختصاصها.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'first_procedural_order' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'first_procedural_order', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'first_procedural_order'), $t$نموذج الأمر الإجرائي الأول$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$يقرر المحكم في الأمر الإجرائي الأول:
- تثبيت المقر واللغة والقانون.
- تثبيت وسائل الإخطار.
- تحديد جدول المذكرات والمستندات.
- تنظيم الطلبات المقابلة والدفع بعدم الاختصاص.
- تحديد طريقة تقديم الأدلة والشهود والخبراء.
- تقرير الحاجة إلى جلسة مرئية.
- تنظيم السرية وحماية البيانات.
- حظر التواصل المنفرد.
- تحديد موعد إقفال باب المرافعة والموعد المستهدف للحكم.
- بيان عواقب التخلف وعدم الامتثال.
يجوز تعديل الأمر بعد سماع الأطراف إذا اقتضت العدالة أو الكفاءة ذلك.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'session_minutes' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'session_minutes', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'session_minutes'), $t$نموذج محضر الجلسة الرقمية$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$يثبت المحضر تاريخ ووقت الجلسة، وأسماء الحاضرين وصفاتهم، والتحقق من الهوية، ومكان كل مشارك، وأي اعتراض تقني، والطلبات والقرارات الإجرائية، والمستندات المشار إليها، وأقوال الشهود بإيجاز، وموعد الخطوة التالية.
يرسل المحضر للأطراف للتعليق على الأخطاء المادية خلال المدة التي يحددها المحكم، ثم يعتمد ويحفظ في سجل الملف.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'admin_certificate' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'admin_certificate', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'admin_certificate'), $t$نموذج شهادة إدارية بسير الإجراءات والإخطارات$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$تشهد إدارة المنصة، في حدود سجلاتها التقنية فقط، بتاريخ إنشاء الملف، وتقديم الطلب، وإرسال الإخطارات، والقنوات المستخدمة، وحالات التسليم، وتواريخ قبول الاتفاقات، وتشكيل الهيئة، وإتاحة المستندات، وتسليم النسخة الإلكترونية من النتيجة.
لا تتضمن الشهادة رأياً في الاختصاص أو صحة الأدلة أو موضوع الحكم، ولا تحل محل أي شهادة أو إجراء تتطلبه المحكمة المختصة.$b$::text as body) d;
update public.legal_documents set is_current = false where kind = 'delivery_receipt' and is_current;
insert into public.legal_documents (kind, version, title, body, body_hash, is_placeholder)
select 'delivery_receipt', (select coalesce(max(version), 0) + 1 from public.legal_documents where kind = 'delivery_receipt'), $t$نموذج تسليم الحكم أو اتفاق التسوية$t$, d.body, encode(extensions.digest(convert_to(d.body, 'UTF8'), 'sha256'), 'hex'), false
  from (select $b$يثبت النموذج هوية المستلم وصفته، ونوع المستند، ورقمه وبصمته الرقمية، وتاريخ ووقت الإتاحة والإرسال والاستلام، وما إذا كانت النسخة إلكترونية أو أصلاً موقعاً أو صورة معتمدة.
يبين النموذج أن النسخة الإلكترونية لا تغني عن الأصل أو إجراءات الإيداع أو الترجمة أو التنفيذ إذا تطلب القانون ذلك.
يحفظ إثبات التسليم في ملف النزاع وملف التنفيذ.$b$::text as body) d;
