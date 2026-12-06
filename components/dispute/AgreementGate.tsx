import FormAction from '@/components/FormAction'
import { acceptAgreement, mediatorRespond, withdrawDispute } from '@/app/(app)/disputes/actions'

export default function AgreementGate({ disputeId, disputeNumber, docs, role, status, assignmentId }: {
  disputeId: string
  disputeNumber: string
  role?: string
  status?: string
  assignmentId?: string | null
  docs: { id: string; kind: string; version: number; title: string; body: string; is_placeholder: boolean; accepted: boolean }[]
}) {
  const pending = docs.filter((d) => !d.accepted)
  return (
    <div className="mx-auto max-w-2xl space-y-4">
      <div>
        <p dir="ltr" className="text-start text-sm font-semibold text-gold-700">{disputeNumber}</p>
        <h1 className="text-2xl">وثائق هذا الملف</h1>
        <p className="hint">لا يُفتح ملف النزاع قبل قبول الوثائق الآتية، كلٌّ على حدة. يُسجَّل قبول كل وثيقة بنسختها ووقتها وعنوان اتصالك. وهي خاصة بهذا الملف وحده، ولا علاقة لها بقبولك وثائق استخدام المنصة عند التسجيل.</p>
      </div>
      <FormAction action={acceptAgreement.bind(null, disputeId)} submitLabel="أقبل الوثائق المحدَّدة" variant="gold" className="space-y-4">
        {docs.map((d) => (
          <section key={d.id} className="panel space-y-2">
            <h2 className="text-lg">{d.title} <span className="hint">— النسخة {d.version.toLocaleString('ar-EG')}</span></h2>
            {d.is_placeholder && (
              <p role="alert" className="rounded bg-red-50 p-2 text-sm font-semibold text-red-800">هذا نص مؤقت للتجربة التقنية فقط، ولا يجوز استخدام المنصة في حالة حقيقية قبل استبداله بالنص المعتمد.</p>
            )}
            <div className="max-h-72 overflow-auto whitespace-pre-wrap rounded-md border border-navy-100 bg-navy-50 p-3 leading-8">{d.body}</div>
            {d.accepted ? (
              <p className="text-sm font-semibold text-emerald-700">قبلتَ هذه الوثيقة.</p>
            ) : (
              <label className="flex items-start gap-2 text-sm">
                <input type="checkbox" name={`agree_${d.id}`} required className="mt-1.5" />
                <span>قرأتُ «{d.title}» كاملة وأوافق عليها.</span>
              </label>
            )}
          </section>
        ))}
        {pending.length === 0 && <p className="hint">لا شيء بانتظار قبولك.</p>}
      </FormAction>

      {(role === 'claimant' || role === 'respondent') && ['invited', 'accepted', 'mediator_selection'].includes(status ?? '') && (
        <FormAction action={withdrawDispute.bind(null, disputeId)} submitLabel={role === 'claimant' ? 'لا أقبل: سحب النزاع' : 'لا أقبل: الانسحاب من الوساطة'} variant="danger" className="panel space-y-2" confirmText="سيُلغى الملف نهائيًا وتُسجَّل النتيجة. هل أنت متأكد؟">
          <p className="hint">الوساطة اختيارية. إن لم توافق على هذه الاتفاقية فيمكنك الانسحاب الآن.</p>
        </FormAction>
      )}
      {role === 'mediator_candidate' && assignmentId && (
        <FormAction action={mediatorRespond.bind(null, disputeId, assignmentId, false)} submitLabel="أعتذر عن المهمة" variant="danger" className="panel space-y-2" confirmText="سيُرفض طلب التعيين. هل أنت متأكد؟">
          <p className="hint">إن لم تقبل الاتفاقية أو لا تستطيع تولي الملف فاعتذر هنا.</p>
        </FormAction>
      )}
    </div>
  )
}
