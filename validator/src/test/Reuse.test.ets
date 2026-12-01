import { ImmutableSchema } from '../../reuse';
import { setOf, mapOf } from '../../collections';
import { describe, expect, it } from '@ohos/hypium';
import { liteV } from '../main/ets/lite';
import { StringSchema } from '../main/ets/schemas/StringSchema';
import { ObjectSchema } from '../main/ets/schemas/ObjectSchema';
import { SchemaFactory } from '../main/ets/core/SchemaFactory';
import { LazySchema } from '../main/ets/schemas/CompositionSchemas';
import { AnySchema } from '../main/ets/core/types';
import { TransformSchema, NullableSchema } from '../main/ets/schemas/EffectSchemas';

interface NullableValue { value: string | null; }

export default function reuseTest(): void {
  describe('Schema factory construction isolation', (): void => {
    it('derives immutable collection and nullable output branches without repeating transforms', 0, async (): Promise<void> => {
      const base = new ImmutableSchema<string[]>(() => liteV.array(liteV.string().required()).required());
      let calls = 0;
      const length = base.transform((items: string[]): number => { calls++; return items.length; });
      const nonEmpty = length.refine((n: number): boolean => n > 0, 'empty');
      expect((await nonEmpty.parseAsync([])).success).assertFalse();
      expect(calls).assertEqual(1);
      expect(length.parse([]).value).assertEqual(0);
      expect(base.parse([]).success).assertTrue();
      expect(nonEmpty.nullable().validate(null).valid).assertTrue();
      expect(nonEmpty.default(2).parse(undefined).value).assertEqual(2);
    });
    it('isolates immutable string and number chains including custom rules and metadata', 0, async (): Promise<void> => {
      const original = liteV.string().required();
      const base = original.immutable();
      original.max(1);
      const short = base.max(2).label('short');
      const long = base.min(3).customAsync(async (value: string): Promise<boolean> => value !== 'taken', 'in use');
      expect(short.validate('abc').valid).assertFalse();
      expect((await base.validateAsync('taken')).valid).assertTrue();
      expect((await long.validateAsync('taken')).valid).assertFalse();
      expect(base.describeSchema().rules.length).assertEqual(0);
      const num = liteV.number().immutable();
      expect(num.integer().validate(1.5).valid).assertFalse();
      expect(num.positive().validate(1.5).valid).assertTrue();
    });
    it('parses map and set values and detects key collisions after transforms', 0, async (): Promise<void> => {
      const lower = liteV.string().required().transform((s: string): string => s.toLowerCase());
      const map = mapOf(lower, liteV.number().required().integer());
      const data = new Map<string, number>();
      data.set('A', 1);
      expect((await map.parseAsync(data)).value?.get('a')).assertEqual(1);
      data.set('a', 2);
      expect(map.parse(data).success).assertFalse();
      data.set('a', 1.5);
      expect(map.parse(data).errors[0].path).assertEqual('1.1');
      const set = setOf(lower);
      expect(set.parse(new Set<string>(['A','a'])).success).assertFalse();
      expect((await set.parseAsync(new Set<string>(['A']))).value?.has('a')).assertTrue();
      expect(set.validate([]).errors[0].code).assertEqual('type_set');
      expect(map.validate(null).errors[0].code).assertEqual('type_map');
    });
    it('accepts nullable schemas inside typed object shapes', 0, async (): Promise<void> => {
      const schema = liteV.object<NullableValue>({ 'value': liteV.string().required().nullable() });
      const input: NullableValue = { value: null };
      expect(schema.parse(input).value?.value).assertEqual(null);
      expect((await schema.parseAsync(input)).value?.value).assertEqual(null);
    });
    it('replays independent scalar variants without mutating the base', 0, (): void => {
      const base = new SchemaFactory<StringSchema>((): StringSchema => liteV.string().required());
      const short = base.derive((s: StringSchema): StringSchema => s.max(2));
      const long = base.derive((s: StringSchema): StringSchema => s.max(20));
      expect(short.create().validate('long').valid).assertFalse();
      expect(long.create().validate('long').valid).assertTrue();
      expect(base.create().validate('long').valid).assertTrue();
      expect(base.derive((s: StringSchema): StringSchema => s.optional()).create().validate('').valid).assertTrue();
      expect(base.create().validate('').valid).assertFalse();
    });
    it('creates fresh nested children, arrays and union branches', 0, (): void => {
      const children: StringSchema[] = [];
      const base = new SchemaFactory<ObjectSchema<Record<string, Object>>>((): ObjectSchema<Record<string, Object>> => {
        const branch = liteV.string().min(2); children.push(branch);
        return liteV.object({ 'rows': liteV.array(liteV.object({ 'value': liteV.union([branch, liteV.string().min(3)]) })) });
      });
      const a = base.create(); const b = base.create();
      const row: Record<string, Object> = { 'value': 'ab' };
      const value: Record<string, Object> = { 'rows': [row] };
      expect(a === b).assertFalse();
      expect(a.validate(value).valid).assertTrue();
      expect(b.validate(value).valid).assertTrue();
      children[0].max(1);
      expect(a.validate(value).valid).assertFalse();
      expect(b.validate(value).valid).assertTrue();
    });
    it('preserves recursive graphs, callbacks and metadata by replaying construction', 0, (): void => {
      let calls = 0;
      const factory = new SchemaFactory<LazySchema<Record<string, Object>>>((): LazySchema<Record<string, Object>> => {
        const tree: LazySchema<Record<string, Object>> = new LazySchema<Record<string, Object>>(
          (): AnySchema<Record<string, Object>> => liteV.object({
            'name': liteV.string().required().custom((text: string): boolean => { calls++; return text !== 'bad'; }, 'bad name'),
            'children': liteV.array(tree)
          }).meta({ title: 'Tree' }));
        return tree;
      });
      const leaf: Record<string, Object> = { 'name': 'leaf' };
      const data: Record<string, Object> = { 'name': 'root', 'children': [leaf] };
      expect(factory.create().validate(data).valid).assertTrue();
      const bad: Record<string, Object> = { 'name': 'bad' };
      expect(factory.create().validate(bad).valid).assertFalse();
      expect(calls > 0).assertTrue();
    });
    it('keeps configuration lazy and propagates constructor failures', 0, (): void => {
      let builds = 0;
      const factory = new SchemaFactory<StringSchema>((): StringSchema => { builds++; return liteV.string(); });
      const child = factory.derive((s: StringSchema): StringSchema => s.min(2));
      expect(builds).assertEqual(0);
      child.create(); child.create();
      expect(builds).assertEqual(2);
      let thrown = false;
      try { new SchemaFactory<StringSchema>((): StringSchema => { throw new Error('build'); }).create(); }
      catch (_error) { thrown = true; }
      expect(thrown).assertTrue();
    });
    it('preserves changed output types and nullable factory variants', 0, (): void => {
      const base = new SchemaFactory<StringSchema>((): StringSchema => liteV.string().required());
      const lengths = base.derive((s: StringSchema): TransformSchema<string, number> => s.transform((value: string): number => value.length));
      expect(lengths.create().parse('four').value).assertEqual(4);
      expect(base.create().parse('four').value).assertEqual('four');
      const nullable = base.derive((s: StringSchema): NullableSchema<string> => s.nullable());
      expect(nullable.create().parse(null).value).assertEqual(null);
    });
  });
}
