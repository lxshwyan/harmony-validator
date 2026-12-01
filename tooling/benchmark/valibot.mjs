import * as v from 'valibot';
const text = v.pipe(v.string(),v.minLength(2));
const rows = v.array(v.object({name:text}));
const kind = v.variant('kind', [v.object({kind:v.literal('a'),name:text}), v.object({kind:v.literal('b'),count:v.number()})]);
const length = v.pipe(v.string(),v.minLength(1),v.transform(value => value.length));
const schemas = [text, rows, kind];
export function runCase(index, value) {
  if (index === 3) { const r = v.safeParse(length,value); return r.success ? r.output : -1; }
  return Number(v.safeParse(schemas[index],value).success);
}
