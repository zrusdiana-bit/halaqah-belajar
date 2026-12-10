import { Field, Input } from "@/components/ui";
import { isoKeWIBLokal } from "@/lib/waktu";

export function FieldWaktu({ dibuka, ditutup }: { dibuka?: string; ditutup?: string }) {
  const sekarang = new Date();
  const bawaanBuka = dibuka ?? sekarang.toISOString();
  const bawaanTutup = ditutup ?? new Date(sekarang.getTime() + 7 * 86400_000).toISOString();
  return (
    <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
      <Field label="Dibuka (WIB)">
        <Input name="dibuka_pada" type="datetime-local" defaultValue={isoKeWIBLokal(bawaanBuka)} required />
      </Field>
      <Field label="Ditutup (WIB)">
        <Input name="ditutup_pada" type="datetime-local" defaultValue={isoKeWIBLokal(bawaanTutup)} required />
      </Field>
    </div>
  );
}
