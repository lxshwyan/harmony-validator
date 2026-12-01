import { z } from 'zod';
const text = z.string().min(2);
const rows = z.array(z.object({name: text}));
const kind = z.discriminatedUnion('kind', [z.object({kind:z.literal('a'),name:text}), z.object({kind:z.literal('b'),count:z.number()})]);
const length = z.string().min(1).transform(value => value.length);
const schemas = [text, rows, kind];
export function runCase(index, value) {
  if (index === 3) { const r = length.safeParse(value); return r.success ? r.data : -1; }
  return Number(schemas[index].safeParse(value).success);
}
