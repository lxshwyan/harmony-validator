import { ParsableSchema, ParseResult, SchemaDescriptor, SchemaMetadata, ValidateError, ValidateResult } from '../core/types';
import { SchemaDocs } from '../core/schema';
import { ValidationOptions, applyValidationOptions } from '../core/errors';
import { RequiredState } from '../core/required';
import { ErrorCode, issue, RuleIssue, validationError } from '../core/i18n';
import { DefaultSchema, NullableSchema, TransformSchema } from './EffectSchemas';

type NumberRule = (value: number) => RuleIssue | null;
type NumberAsyncRule = (value: number, options?: ValidationOptions) => Promise<RuleIssue | null>;

/** 数字校验器，支持链式调用。 */
export class NumberSchema implements ParsableSchema<number> {
  readonly __schemaType: number | null = null;
  private rules: NumberRule[] = [];
  private asyncRules: NumberAsyncRule[] = [];
  private req: RequiredState = new RequiredState();
  private fieldLabel: string = '';
  private docs: SchemaDocs = new SchemaDocs();

  private persistent: boolean = false;

  /** Take a snapshot. Each subsequent rule on the snapshot returns an independent schema. */
  immutable(): NumberSchema {
    const result = new NumberSchema();
    result.persistent = true;
    result.rules = this.rules.slice();
    result.asyncRules = this.asyncRules.slice();
    result.req = this.req.copy();
    result.docs = this.docs.copy();
    result.fieldLabel = this.fieldLabel;
    return result;
  }

  private editable(): NumberSchema {
    return this.persistent ? this.immutable() : this;
  }

  meta(value: SchemaMetadata): NumberSchema {
    const target = this.editable();
    target.docs.meta(value);
    return target;
  }
  describe(description: string): NumberSchema {
    const target = this.editable();
    target.docs.describe(description);
    return target;
  }
  describeSchema(): SchemaDescriptor {
    return this.docs.build('number', this.req.requiredForDescription(),
      this.req.conditionallyRequiredForDescription());
  }

  label(name: string): NumberSchema {
    const target = this.editable();
    target.fieldLabel = name;
    target.docs.label(name);
    return target;
  }

  nullable(): NullableSchema<number> {
    return new NullableSchema<number>(this);
  }

  default(value: number): DefaultSchema<number> {
    return new DefaultSchema<number>(this, value);
  }

  transform<U>(fn: (value: number) => U, message?: string): TransformSchema<number, U> {
    return new TransformSchema<number, U>(this, fn, message);
  }

  required(message?: string): NumberSchema {
    const target = this.editable();
    target.req.markRequired(message);
    return target;
  }

  /** 显式标记为可选（默认即可选）。 */
  optional(): NumberSchema {
    const target = this.editable();
    target.req.markOptional();
    return target;
  }

  /** 条件必填：当同级字段 `field` 满足 `predicate` 时本字段必填（仅 v.object 中生效）。 */
  requiredWhen(field: string, predicate: (other: Object | null | undefined) => boolean,
    message?: string): NumberSchema {
    const target = this.editable();
    target.req.addWhen(field, predicate, message);
    return target;
  }

  /** 最小值（含）。 */
  min(value: number, message?: string): NumberSchema {
    const target = this.editable();
    target.docs.rule('minimum', value);
    target.rules.push((v: number): RuleIssue | null =>
      v >= value ? null : issue(ErrorCode.NUMBER_MIN, message, { 'min': `${value}` }));
    return target;
  }

  /** 最大值（含）。 */
  max(value: number, message?: string): NumberSchema {
    const target = this.editable();
    target.docs.rule('maximum', value);
    target.rules.push((v: number): RuleIssue | null =>
      v <= value ? null : issue(ErrorCode.NUMBER_MAX, message, { 'max': `${value}` }));
    return target;
  }

  /** 必须为整数。 */
  integer(message?: string): NumberSchema {
    const target = this.editable();
    target.docs.rule('integer');
    target.rules.push((v: number): RuleIssue | null =>
      Number.isInteger(v) ? null : issue(ErrorCode.INTEGER, message));
    return target;
  }

  /** 必须为正数。 */
  positive(message?: string): NumberSchema {
    const target = this.editable();
    target.docs.rule('exclusiveMinimum', 0);
    target.rules.push((v: number): RuleIssue | null =>
      v > 0 ? null : issue(ErrorCode.POSITIVE, message));
    return target;
  }

  custom(fn: (value: number) => boolean, message: string): NumberSchema {
    const target = this.editable();
    target.docs.rule('custom', undefined, 'synchronous predicate', false, false);
    target.rules.push((v: number): RuleIssue | null => {
      try {
        return fn(v) ? null : issue(ErrorCode.CUSTOM, message);
      } catch (e) {
        return issue(ErrorCode.CUSTOM, message);
      }
    });
    return target;
  }

  /** 自定义异步规则。返回 Promise<true> 通过。仅 validateAsync 时生效。 */
  customAsync(fn: (value: number, options?: ValidationOptions) => Promise<boolean>, message: string): NumberSchema {
    const target = this.editable();
    target.docs.rule('custom', undefined, 'asynchronous predicate', true, false);
    target.asyncRules.push(async (v: number, options?: ValidationOptions): Promise<RuleIssue | null> => {
      try {
        return (await fn(v, options)) ? null : issue(ErrorCode.CUSTOM, message);
      } catch (e) {
        return issue(ErrorCode.CUSTOM, message);
      }
    });
    return target;
  }

  validate(value: Object | null | undefined, siblings?: Record<string, Object>): ValidateResult {
    const errors: ValidateError[] = [];
    // 空串也视为「空值」(ArkUI 表单未填的数字输入常是 '')，与字符串保持一致
    if (value === null || value === undefined || value === '') {
      const reqError = this.req.error(siblings, this.fieldLabel);
      if (reqError !== null) {
        errors.push(reqError);
      }
      return { valid: errors.length === 0, errors };
    }
    if (typeof value !== 'number') {
      return { valid: false, errors: [validationError(issue(ErrorCode.TYPE_NUMBER), this.fieldLabel)] };
    }
    const num = value as number;
    if (!Number.isFinite(num)) {
      return { valid: false, errors: [validationError(issue(ErrorCode.INVALID_NUMBER), this.fieldLabel)] };
    }
    for (const rule of this.rules) {
      const currentIssue = rule(num);
      if (currentIssue !== null) {
        errors.push(validationError(currentIssue, this.fieldLabel));
      }
    }
    return { valid: errors.length === 0, errors };
  }

  /** 异步校验：先跑同步规则，再跑异步规则。 */
  async validateAsync(value: Object | null | undefined, siblings?: Record<string, Object>, options?: ValidationOptions): Promise<ValidateResult> {
    const base = this.validate(value, siblings);
    // 同步规则未通过则短路
    if (!base.valid) {
      return base;
    }
    const errors: ValidateError[] = base.errors.slice();
    if (value !== null && value !== undefined && typeof value === 'number'
      && Number.isFinite(value as number) && this.asyncRules.length > 0) {
      const num = value as number;
      for (const rule of this.asyncRules) {
        if (options?.cancellation?.isCancelled() === true) return applyValidationOptions(base, options);
        const currentIssue = await rule(num, options);
        if (currentIssue !== null) {
          errors.push(validationError(currentIssue, this.fieldLabel));
        }
      }
    }
    return applyValidationOptions({ valid: errors.length === 0, errors }, options);
  }

  parse(value: Object | null | undefined, siblings?: Record<string, Object>): ParseResult<number> {
    const result = this.validate(value, siblings);
    return result.valid ? { success: true, value: value as number, errors: [] }
      : { success: false, errors: result.errors };
  }

  async parseAsync(value: Object | null | undefined,
    siblings?: Record<string, Object>, options?: ValidationOptions): Promise<ParseResult<number>> {
    const result = await this.validateAsync(value, siblings, options);
    return result.valid ? { success: true, value: value as number, errors: [] }
      : { success: false, errors: result.errors };
  }
}
