import Link from 'next/link'
import { createClient } from '@/lib/supabase/server'
import FormAction from '@/components/FormAction'
import { recordFeeSettlement } from '../actions'
import { CURRENCIES, CURRENCY_LABEL, formatDate } from '@/lib/labels'
import { inBand, quotePath } from '@/lib/fees'

type Row = { id: string; number: string; title: string; status: string; value_usd: number | null; source_dispute_id?: string | null }
type Ledger = { id: string; dispute_id: string | null; arbitration_id: string | null; method: 'waived_trial' | 'bank_transfer'; due_usd: number; recorded_at: string }

const METHOD = { waived_trial: 'إعفاء تجريبي', bank_transfer: 'حوالة مصرفية' } as const

export default async function AdminFeesPage() {
  const supabase = await createClient()
  const [dq, aq, lq] = await Promise.all([
    supabase.from('disputes').select('id, dispute_number, title, status, value_usd').order('created_at', { ascending: false }),
    supabase.from('arbitrations').select('id, arb_number, title, status, value_usd, source_dispute_id').order('created_at', { ascending: false }),
    supabase.from('fee_settlements').select('id, dispute_id, arbitration_id, method, due_usd, recorded_at').order('recorded_at'),
  ])
  const disputes: Row[] = (dq.data ?? []).map((d) => ({ id: d.id, number: d.dispute_number, title: d.title, status: d.status, value_usd: d.value_usd == null ? null : Number(d.value_usd) }))
  const arbs: Row[] = (aq.data ?? []).map((a) => ({ id: a.id, number: a.arb_number, title: a.title, status: a.status, value_usd: a.value_usd == null ? null : Number(a.value_usd), source_dispute_id: a.source_dispute_id }))
  const ledger = (lq.data ?? []) as Ledger[]
  const paidMediation = new Set(ledger.filter((l) => l.dispute_id && l.method === 'bank_transfer').map((l) => l.dispute_id))

  const section = (kind: 'dispute' | 'arbitration', title: string, rows: Row[]) => (
    <section className="panel space-y-3">
      <h2 className="text-lg">{title} ({rows.length.toLocaleString('ar-EG')})</h2>
      {rows.length === 0 && <p className="hint">لا ملفات.</p>}
      <ul className="divide-y divide-navy-100">
        {rows.map((r) => {
          const mine = ledger.filter((l) => (kind === 'dispute' ? l.dispute_id : l.arbitration_id) === r.id)
          const q = r.value_usd != null && inBand(r.value_usd) ? quotePath(r.value_usd) : null
          const suggested = !q ? '' : kind === 'dispute' ? q.mediation.due : r.source_dispute_id && paidMediation.has(r.source_dispute_id) ? q.arbitrationAfterMediation.due : q.arbitrationDirect.due
          return (
            <li key={r.id} className="space-y-2 py-3">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <Link className="font-semibold text-gold-700 underline" dir="ltr" href={kind === 'dispute' ? `/disputes/${r.id}` : `/arbitrations/${r.id}`}>{r.number}</Link>
                <span className="text-sm">{r.title}</span>
                <span className="hint">{r.value_usd != null ? `${r.value_usd.toLocaleString('en-US')} USD` : 'قيمة دولارية غير مسجَّلة'}</span>
                <span className={`badge ${mine.length ? 'bg-emerald-100 text-emerald-700' : 'bg-navy-50 text-navy-600'}`}>{mine.length ? `${mine.length.toLocaleString('ar-EG')} تسجيل` : 'غير مسجَّل'}</span>
              </div>
              {mine.length > 0 && (
                <ul className="text-sm text-navy-600">
                  {mine.map((l) => <li key={l.id}>{METHOD[l.method]} — {Number(l.due_usd).toLocaleString('en-US')} USD — {formatDate(l.recorded_at)}</li>)}
                </ul>
              )}
              <details>
                <summary className="cursor-pointer text-sm font-semibold text-navy-700">تسجيل تسوية رسوم</summary>
                <FormAction action={recordFeeSettlement.bind(null, kind, r.id)} submitLabel="تسجيل في السجل" variant="gold" className="mt-3 grid gap-3 sm:grid-cols-2"
                  confirmText="يُلحق هذا التسجيل بالسجل ولا يمكن تعديله أو حذفه. هل أنت متأكد؟">
                  <label className="space-y-1 text-sm">الطريقة
                    <select name="method" className="input" defaultValue="waived_trial">
                      <option value="waived_trial">إعفاء تجريبي</option>
                      <option value="bank_transfer">حوالة مصرفية مستلمة</option>
                    </select>
                  </label>
                  <label className="space-y-1 text-sm">المستحق بالدولار (مقترح من جدول الرسوم)
                    <input name="due_usd" className="input" dir="ltr" inputMode="decimal" defaultValue={suggested} required />
                  </label>
                  <label className="space-y-1 text-sm">المبلغ المسدَّد (للحوالة فقط)
                    <input name="paid_amount" className="input" dir="ltr" inputMode="decimal" />
                  </label>
                  <label className="space-y-1 text-sm">عملة السداد (للحوالة فقط)
                    <select name="paid_currency" className="input" defaultValue="EGP">
                      {CURRENCIES.map((c) => <option key={c} value={c}>{CURRENCY_LABEL[c] ?? c}</option>)}
                    </select>
                  </label>
                  <label className="space-y-1 text-sm">مرجع الحوالة (للحوالة فقط)
                    <input name="reference" className="input" dir="ltr" />
                  </label>
                  <label className="space-y-1 text-sm">سبب الإعفاء أو ملاحظة (يظهر للطرفين)
                    <input name="note" className="input" />
                  </label>
                </FormAction>
              </details>
            </li>
          )
        })}
      </ul>
    </section>
  )

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl">سجل الرسوم</h1>
        <p className="hint">
          لا توجد بوابة دفع إلكتروني في هذا الإصدار، ولا تُحصَّل أي رسوم عبر المنصة. هنا تسجّل إدارة المنصة إما إعفاءً تجريبيًا موثَّقًا بسببه، أو حوالة مصرفية استلمتها خارج المنصة.
          السجل للإلحاق فقط: لا يُعدَّل ما سُجّل ولا يُحذف، ويدخل في سجل التدقيق. المبلغ المقترح من جدول الرسوم الساري ويمكن تعديله قبل التسجيل.
        </p>
      </div>
      {section('dispute', 'ملفات الوساطة', disputes)}
      {section('arbitration', 'ملفات التحكيم', arbs)}
    </div>
  )
}
