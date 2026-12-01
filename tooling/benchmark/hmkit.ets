import { liteV } from '@hmkit/validator/lite';
import { DiscriminatedUnionSchema } from '@hmkit/validator/composition';

const text = liteV.string().required().min(2);
const row = liteV.object({ 'name': text });
const rows = liteV.array(row).required();
const kind = new DiscriminatedUnionSchema<Record<string,Object>>('kind', {
  'a': liteV.object({ 'kind': liteV.literal('a'), 'name': text }),
  'b': liteV.object({ 'kind': liteV.literal('b'), 'count': liteV.number().required() })
});
const length = liteV.string().required().transform((value: string): number => value.length);

export function runCase(index: number, value: Object): number {
  if (index === 0) return Number(text.parse(value).success);
  if (index === 1) return Number(rows.parse(value).success);
  if (index === 2) return Number(kind.parse(value).success);
  return length.parse(value).value ?? -1;
}
