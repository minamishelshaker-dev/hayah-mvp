import Link from 'next/link'

export type ModelForm = { kind: string; title: string }

// Links to the published model forms. They are read-only models: the platform does not generate, fill in or sign them.
export default function ModelFormsPanel({ items }: { items: ModelForm[] }) {
  return (
    <section className="panel space-y-2">
      <h2 className="text-lg">نماذج استرشادية</h2>
      <p className="hint">نماذج منشورة للاطلاع فقط. لا تُنشئها المنصة ولا تملؤها ولا توقّعها آليًا بعد؛ تُرفع صورها الموقَّعة ضمن مستندات الملف عند الحاجة.</p>
      <ul className="list-disc space-y-1 ps-5 text-sm">
        {items.map((i) => (
          <li key={i.kind}><Link className="auth-text-link font-semibold" href={`/legal/${i.kind}`}>{i.title}</Link></li>
        ))}
      </ul>
    </section>
  )
}

export const MEDIATION_MODELS: ModelForm[] = [
  { kind: 'neutral_disclosure', title: 'نموذج إفصاح المحايد عن الاستقلال والحياد' },
  { kind: 'mission_acceptance', title: 'نموذج قبول مهمة المحايد' },
  { kind: 'challenge_form', title: 'نموذج طلب رد المحايد والرد عليه' },
  { kind: 'settlement_agreement', title: 'نموذج اتفاق التسوية' },
]
export const ARBITRATION_MODELS: ModelForm[] = [
  { kind: 'neutral_disclosure', title: 'نموذج إفصاح المحايد عن الاستقلال والحياد' },
  { kind: 'mission_acceptance', title: 'نموذج قبول مهمة المحايد' },
  { kind: 'challenge_form', title: 'نموذج طلب رد المحايد والرد عليه' },
  { kind: 'terms_of_reference', title: 'محضر المهمة أو الشروط المرجعية' },
  { kind: 'first_procedural_order', title: 'نموذج الأمر الإجرائي الأول' },
  { kind: 'session_minutes', title: 'نموذج محضر الجلسة الرقمية' },
]
