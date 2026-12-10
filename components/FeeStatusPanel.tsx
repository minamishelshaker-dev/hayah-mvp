import { formatDate, formatMoney, CURRENCY_LABEL } from '@/lib/labels'

export type FeeSettlementRow = {
  id: string; stage: 'mediation' | 'arbitration'; method: 'waived_trial' | 'bank_transfer'
  due_usd: number; paid_amount: number | null; paid_currency: string | null; reference: string | null; note: string | null; recorded_at: string
}

// What the file's parties see about fees. Nothing is collected online: the admin records either a trial waiver or a bank transfer received.
export default function FeeStatusPanel({ rows, stage }: { rows: FeeSettlementRow[]; stage: 'mediation' | 'arbitration' }) {
  const label = stage === 'mediation' ? 'الوساطة' : 'التحكيم'
  return (
    <section className="panel space-y-2">
      <h2 className="text-lg">حالة رسوم {label}</h2>
      {rows.length === 0 ? (
        <p className="hint">لا توجد تسوية رسوم مسجَّلة على هذا الملف. لا تُحصَّل رسوم عبر المنصة في التجربة الأولى، وتسجّل إدارة المنصة إعفاءً تجريبيًا أو حوالة مصرفية مستلمة.</p>
      ) : (
        <ul className="divide-y divide-navy-100 text-sm">
          {rows.map((r) => (
            <li key={r.id} className="space-y-1 py-2">
              {r.method === 'waived_trial' ? (
                <p><span className="badge bg-gold-100 text-gold-700">إعفاء تجريبي</span> {formatDate(r.recorded_at)}{r.note ? ` — ${r.note}` : ''}</p>
              ) : (
                <p>
                  <span className="badge bg-emerald-100 text-emerald-700">حوالة مصرفية مسجَّلة</span> {formatDate(r.recorded_at)} —{' '}
                  {r.paid_amount != null && r.paid_currency ? formatMoney(Number(r.paid_amount), r.paid_currency) : ''}
                  {r.paid_currency ? ` (${CURRENCY_LABEL[r.paid_currency] ?? r.paid_currency})` : ''} — مرجع: <span dir="ltr">{r.reference}</span>
                </p>
              )}
            </li>
          ))}
        </ul>
      )}
    </section>
  )
}
