import { validatePhone } from './PhoneExample';
import { licenseJSON } from './LicenseFixture';
import { urlRule } from '@hmkit/validator/rules/url';
import { liteV, AnySchema, registerStringRule } from '@hmkit/validator/lite';
import { LazySchema, DiscriminatedUnionSchema, WhenSchema } from '@hmkit/validator/composition';
import { FormValidator, FormTrigger } from '@hmkit/validator/form';
import { ValidationOptions, ValidationCancellationToken, validateValueAsync } from '@hmkit/validator/execution';
import { fromJSONSchema, inspectJSONSchema } from '@hmkit/validator/interop';
import { guarded, inspectInput } from '@hmkit/validator/safety';
import { uniqueBy, setOf, mapOf } from '@hmkit/validator/collections';
import { SchemaFactory } from '@hmkit/validator/reuse';
import { StringSchema } from '@hmkit/validator/lite';
import { createOrderSchema, createOrderPatchSchema, OrderInput } from './Order.generated';
import { createHttpRule, HttpValidationStats } from './HttpValidation';

/** Deterministic remote-request mock. Real adapters should abort their request in onCancel. */
export function remoteCheck(value: string, options?: ValidationOptions): Promise<boolean> {
  return new Promise<boolean>((resolve): void => {
    let unsubscribe: (() => void) | undefined;
    const timer = setTimeout((): void => { unsubscribe?.(); resolve(value !== 'taken'); }, 30);
    unsubscribe = options?.cancellation?.onCancel((): void => { clearTimeout(timer); resolve(false); });
  });
}

/** Compiled against the packaged HAR, not project source files. */
export async function runFeatureScenarios(pageToken: ValidationCancellationToken): Promise<boolean> {
  const factory = new SchemaFactory<StringSchema>((): StringSchema => liteV.string().required());
  if (factory.derive((s: StringSchema): StringSchema => s.max(2)).create().validate('long').valid) return false;
  if (!factory.derive((s: StringSchema): StringSchema => s.max(20)).create().validate('long').valid) return false;
  if (!validatePhone('13800138000').valid || validatePhone('123').valid) return false;
  registerStringRule(urlRule);
  const license = fromJSONSchema(JSON.parse(licenseJSON) as Record<string, Object>, { strict: true });
  const mit = JSON.parse('{"key":"mit","name":"MIT License","spdx_id":"MIT","url":null,"node_id":"MDc6TGljZW5zZTEz"}') as Record<string, Object>;
  if (!license.validate(mit).valid) return false;
  mit['url'] = 'invalid';
  if ((await license.validateAsync(mit)).errors[0]?.path !== 'url') return false;
  const common = liteV.string().required().immutable();
  if (common.max(2).validate('long').valid || !common.min(2).validate('long').valid) return false;
  const numbers = setOf(liteV.number().required().integer());
  if (numbers.validate([1]).valid || !(await numbers.parseAsync(new Set<number>([1, 2]))).success) return false;
  const labels = mapOf(liteV.string().required(), liteV.string().required().transform((s: string): number => s.length));
  const example = new Map<string, string>();
  example.set('first', 'abc');
  if (labels.parse(example).value?.get('first') !== 3) return false;
  const row: Record<string, Object> = { 'sku': 'A', 'price': 1 };
  const order: OrderInput = { customer: ' Alice ', note: null, quantity: 2,
    referenceLength: 'abc', aliases: [null, 'A'], items: [{ sku: 'A', price: 1 }] };
  const parsedOrder = createOrderSchema().parse(order);
  if (!parsedOrder.success || parsedOrder.value?.referenceLength !== 3 || parsedOrder.value?.currency !== 'CNY') return false;
  const patch: Record<string, Object> = { 'quantity': 3 };
  const parsedPatch = createOrderPatchSchema().parse(patch);
  if (!parsedPatch.success || parsedPatch.value?.currency !== undefined) return false;
  // Compile the real NetworkKit adapter; ordinary acceptance does not contact a server.
  const stats = new HttpValidationStats();
  const httpRule = createHttpRule('http://10.0.2.2:18743', stats);
  if (httpRule === undefined || stats.active !== 0) return false;
  const safe = guarded(liteV.array(liteV.number()), { maxDepth: 2, maxNodes: 5 });
  if (!safe.parse([1, 2]).success || safe.validate([1, 2, 3, 4, 5]).valid) return false;
  const circular: Record<string, Object> = {}; circular['self'] = circular;
  if (inspectInput(circular).errors[0]?.code !== 'input_cycle') return false;
  const distinct = uniqueBy(liteV.array(liteV.string()), (value: string): string => value.toLowerCase());
  if ((await distinct.parseAsync(['A', 'a'])).success || !distinct.validate(['a', 'b']).valid) return false;
  const extended = fromJSONSchema(JSON.parse('{"type":"array","uniqueItems":true,"contains":{"multipleOf":0.01,"exclusiveMinimum":0},"minContains":1,"maxContains":2}') as Record<string, Object>, { strict: true });
  if (!extended.validate([4.02]).valid || extended.validate([4.021]).valid || extended.validate([1, 1]).valid) return false;
  const pickup = fromJSONSchema(JSON.parse('{"type":["object","null"],"properties":{"mode":{"const":{"kind":"pickup"}},"window":{"enum":[[9,12],[14,18]]}},"required":["mode","window"]}') as Record<string, Object>, { strict: true });
  if (!pickup.validate(null).valid || !(await pickup.validateAsync(JSON.parse('{"mode":{"kind":"pickup"},"window":[9,12]}'))).valid ||
    pickup.validate(JSON.parse('{"mode":{"kind":"pickup"},"window":[12,9]}')).errors[0]?.path !== 'window') return false;
  const conditional = fromJSONSchema(JSON.parse('{"if":{"type":"number"},"then":{"multipleOf":2},"else":false}') as Record<string, Object>, { strict: true });
  if (!(await conditional.validateAsync(4)).valid || conditional.validate(3).valid) return false;
  let cancelledField = false;
  const fieldSchema = liteV.string().customAsync((_value: string, options?: ValidationOptions): Promise<boolean> =>
    new Promise<boolean>((_resolve): void => { options?.cancellation?.onCancel((): void => { cancelledField = true; }); }), 'pending');
  const pendingForm = new FormValidator({ 'field': fieldSchema });
  const pendingTask = pendingForm.validateFieldAsync('field', 'value');
  pendingForm.dispose();
  await pendingTask;
  if (!cancelledField) return false;
  const tree: LazySchema<Record<string, Object>> = new LazySchema<Record<string, Object>>(
    (): AnySchema<Record<string, Object>> => liteV.object({
      'name': liteV.string().required(), 'children': liteV.array(tree)
    }));
  const leaf: Record<string, Object> = {};
  const update: Record<string, Object> = { 'children': [leaf] };
  if (!tree.deepPartial().validate(update).valid || tree.validate(update).valid) return false;

  const variants = new DiscriminatedUnionSchema<Record<string, Object>>('kind', {
    'person': liteV.object({ 'kind': liteV.literal('person'), 'name': liteV.string().required() })
  }).deepPartial();
  const person: Record<string, Object> = { 'kind': 'person' };
  if (!variants.validate(person).valid || variants.validate(leaf).valid) return false;

  const unsupported = JSON.parse('{"type":"number","unsupportedKeyword":2}') as Record<string, Object>;
  if (inspectJSONSchema(unsupported).length !== 1) return false;
  let rejected = false;
  try { fromJSONSchema(unsupported, { strict: true }); } catch (_error) { rejected = true; }
  if (!rejected) return false;

  const remote = liteV.string().customAsync(remoteCheck, 'Already registered');
  if (!(await validateValueAsync(remote, 'available', { cancellation: pageToken, timeoutMs: 1000 })).valid) return false;
  const timeout = await validateValueAsync(remote, 'available', { timeoutMs: 1 });
  if (timeout.errors[0]?.code !== 'timeout') return false;
  const cancelled = new ValidationCancellationToken();
  const task = validateValueAsync(remote, 'available', { cancellation: cancelled });
  cancelled.cancel();
  if ((await task).errors[0]?.code !== 'cancelled') return false;

  const form = new FormValidator({
    'mode': liteV.string(),
    'company': new WhenSchema<string>('mode', (value: Object | null | undefined): boolean => value === 'business',
      liteV.string().required(), liteV.string())
  }, { triggers: [FormTrigger.CHANGE], debounceMs: 2,
    fields: { 'company': { dependencies: ['mode'] } } });
  try {
    const business: Record<string, Object> = { 'mode': 'business', 'company': '' };
    await form.onChange('mode', 'business', business);
    if (form.getState().errors['company'] === undefined) return false;
    const personal: Record<string, Object> = { 'mode': 'personal', 'company': '' };
    await form.onChange('mode', 'personal', personal);
    if (form.getState().errors['company'] !== undefined) return false;
    return Object.keys(await form.submit(personal)).length === 0;
  } finally { form.dispose(); }
}
