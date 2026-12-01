import { ParsableSchema, ParseResult, SchemaDescriptor, SchemaMetadata, ValidateError, ValidateResult } from '../core/types';
import { SchemaDocs } from '../core/schema';
import { ValidationOptions, applyValidationOptions } from '../core/errors';
import { RequiredState } from '../core/required';
import { ErrorCode, issue, RuleIssue, validationError } from '../core/i18n';
import { DefaultSchema, NullableSchema, TransformSchema } from './EffectSchemas';
import {
  applyStringRule, applyStringRuleAsync, getStringRule, prepareStringRule, StringRulePlugin
} from '../plugins/StringRulePlugin';

/** 单条字符串校验规则：返回 null 表示通过，返回字符串表示错误提示。 */
type StringRule = (value: string) => RuleIssue | null;
/** 单条异步字符串校验规则：返回 null 表示通过，返回字符串表示错误提示。 */
type StringAsyncRule = (value: string, options?: ValidationOptions) => Promise<RuleIssue | null>;

/** 字符串校验器，支持链式调用。 */
export class StringSchema implements ParsableSchema<string> {
  readonly __schemaType: string | null = null;
  private rules: StringRule[] = [];
  private asyncRules: StringAsyncRule[] = [];
  private req: RequiredState = new RequiredState();
  private fieldLabel: string = '';
  private docs: SchemaDocs = new SchemaDocs();

  private persistent: boolean = false;

  /** Take a snapshot. Each subsequent rule on the snapshot returns an independent schema. */
  immutable(): StringSchema {
    const result = new StringSchema();
    result.persistent = true;
    result.rules = this.rules.slice();
    result.asyncRules = this.asyncRules.slice();
    result.req = this.req.copy();
    result.docs = this.docs.copy();
    result.fieldLabel = this.fieldLabel;
    return result;
  }

  private editable(): StringSchema {
    return this.persistent ? this.immutable() : this;
  }

  meta(value: SchemaMetadata): StringSchema {
    const target = this.editable();
    target.docs.meta(value);
    return target;
  }

  describe(description: string): StringSchema {
    const target = this.editable();
    target.docs.describe(description);
    return target;
  }

  describeSchema(): SchemaDescriptor {
    return this.docs.build('string', this.req.requiredForDescription(),
      this.req.conditionallyRequiredForDescription());
  }

  /** 设置显示字段名；仅影响默认/自定义错误文案，不改变错误 path。 */
  label(name: string): StringSchema {
    const target = this.editable();
    target.fieldLabel = name;
    target.docs.label(name);
    return target;
  }

  nullable(): NullableSchema<string> {
    return new NullableSchema<string>(this);
  }

  default(value: string): DefaultSchema<string> {
    return new DefaultSchema<string>(this, value);
  }

  transform<U>(fn: (value: string) => U, message?: string): TransformSchema<string, U> {
    return new TransformSchema<string, U>(this, fn, message);
  }

  /** 标记为必填。空串/未填会报错。 */
  required(message?: string): StringSchema {
    const target = this.editable();
    target.req.markRequired(message);
    return target;
  }

  /** 显式标记为可选（默认即可选）。空值跳过所有规则、直接通过。 */
  optional(): StringSchema {
    const target = this.editable();
    target.req.markOptional();
    return target;
  }

  /**
   * 条件必填：当同级(兄弟)字段 `field` 的值满足 `predicate` 时，本字段必填。
   * 例：`v.string().requiredWhen('type', t => t === 'company', '企业必须填写')`
   * 仅在对象校验(v.object)中生效——需要兄弟字段上下文。
   */
  requiredWhen(field: string, predicate: (other: Object | null | undefined) => boolean,
    message?: string): StringSchema {
    const target = this.editable();
    target.req.addWhen(field, predicate, message);
    return target;
  }

  /** 最小长度。 */
  min(len: number, message?: string): StringSchema {
    const target = this.editable();
    target.docs.rule('minLength', len);
    target.rules.push((value: string): RuleIssue | null =>
      value.length >= len ? null : issue(ErrorCode.STRING_MIN, message, { 'min': `${len}` }));
    return target;
  }

  /** 最大长度。 */
  max(len: number, message?: string): StringSchema {
    const target = this.editable();
    target.docs.rule('maxLength', len);
    target.rules.push((value: string): RuleIssue | null =>
      value.length <= len ? null : issue(ErrorCode.STRING_MAX, message, { 'max': `${len}` }));
    return target;
  }

  /** 自定义正则。 */
  pattern(re: RegExp, message?: string): StringSchema {
    const target = this.editable();
    target.docs.rule('pattern', re.source, re.flags);
    target.rules.push((value: string): RuleIssue | null => {
      // 带 g/y 标记的 RegExp.test 会推进 lastIndex；每次校验前后复位，保证结果可重复。
      re.lastIndex = 0;
      const passed = re.test(value);
      re.lastIndex = 0;
      return passed ? null : issue(ErrorCode.PATTERN, message);
    });
    return target;
  }

  /** 自定义规则。返回 true 通过。 */
  custom(fn: (value: string) => boolean, message: string): StringSchema {
    const target = this.editable();
    target.docs.rule('custom', undefined, 'synchronous predicate', false, false);
    target.rules.push((value: string): RuleIssue | null => {
      try {
        return fn(value) ? null : issue(ErrorCode.CUSTOM, message);
      } catch (e) {
        return issue(ErrorCode.CUSTOM, message);
      }
    });
    return target;
  }

  /**
   * 自定义异步规则。返回 Promise<true> 通过。
   * 典型场景：远程查重（如用户名/手机号是否已注册）。
   * 仅在调用 validateAsync 时生效；同步 validate 会忽略异步规则。
   */
  customAsync(fn: (value: string, options?: ValidationOptions) => Promise<boolean>, message: string): StringSchema {
    const target = this.editable();
    target.docs.rule('custom', undefined, 'asynchronous predicate', true, false);
    target.asyncRules.push(async (value: string, options?: ValidationOptions): Promise<RuleIssue | null> => {
      try {
        return (await fn(value, options)) ? null : issue(ErrorCode.CUSTOM, message);
      } catch (e) {
        return issue(ErrorCode.CUSTOM, message);
      }
    });
    return target;
  }

  /** 应用一个可按需导入的字符串规则插件。 */
  use(plugin: StringRulePlugin, message?: string): StringSchema {
    const target = this.editable();
    prepareStringRule(plugin);
    if (plugin.name === 'email') {
      target.docs.rule('format', 'email');
    } else if (plugin.name === 'url') {
      target.docs.rule('format', 'uri');
    } else if (plugin.name === 'ipv4' || plugin.name === 'ipv6' || plugin.name === 'uuid' ||
      plugin.name === 'hostname') {
      target.docs.rule('format', plugin.name);
    } else {
      target.docs.rule('plugin', plugin.code, plugin.name, plugin.hasAsync, false);
    }
    target.rules.push((value: string): RuleIssue | null => applyStringRule(plugin, value, message));
    if (plugin.hasAsync === true && plugin.validateAsync !== undefined) {
      target.asyncRules.push((value: string): Promise<RuleIssue | null> =>
        applyStringRuleAsync(plugin, value, message));
    }
    return target;
  }

  /** 应用已通过 registerStringRule 注册的命名插件。 */
  useRegistered(name: string, message?: string): StringSchema {
    const plugin = getStringRule(name);
    if (plugin === undefined) {
      const target = this.editable();
      target.docs.rule('missing-plugin', name, name, false, false);
      target.rules.push((_value: string): RuleIssue | null =>
        issue(ErrorCode.PLUGIN_MISSING, message, { 'name': name }));
      return target;
    }
    return this.use(plugin, message);
  }

  email(message?: string): StringSchema {
    return this.useRegistered('email', message);
  }

  phone(message?: string): StringSchema {
    return this.useRegistered('phone', message);
  }

  idCard(message?: string): StringSchema {
    return this.useRegistered('idCard', message);
  }

  bankCard(message?: string): StringSchema {
    return this.useRegistered('bankCard', message);
  }

  plateNumber(message?: string): StringSchema {
    return this.useRegistered('plateNumber', message);
  }

  creditCode(message?: string): StringSchema {
    return this.useRegistered('creditCode', message);
  }

  postalCode(message?: string): StringSchema {
    return this.useRegistered('postalCode', message);
  }

  /** 固定电话/座机。 */
  landline(message?: string): StringSchema {
    return this.useRegistered('landline', message);
  }

  /** 车架号 VIN（17 位）。 */
  vin(message?: string): StringSchema {
    return this.useRegistered('vin', message);
  }

  /** 车架号 VIN：17 位格式 + ISO 3779 第 9 位校验位。 */
  vinChecksum(message?: string): StringSchema {
    return this.useRegistered('vinChecksum', message);
  }

  /** IPv4 地址。 */
  ipv4(message?: string): StringSchema {
    return this.useRegistered('ipv4', message);
  }

  /** 中文姓名。 */
  chineseName(message?: string): StringSchema {
    return this.useRegistered('chineseName', message);
  }

  /** QQ 号。 */
  qq(message?: string): StringSchema {
    return this.useRegistered('qq', message);
  }

  /** 微信号。 */
  wechat(message?: string): StringSchema {
    return this.useRegistered('wechat', message);
  }

  /** http(s) URL。 */
  url(message?: string): StringSchema {
    return this.useRegistered('url', message);
  }

  uuid(message?: string): StringSchema { return this.useRegistered('uuid', message); }
  ipv6(message?: string): StringSchema { return this.useRegistered('ipv6', message); }
  base64(message?: string): StringSchema { return this.useRegistered('base64', message); }
  hostname(message?: string): StringSchema { return this.useRegistered('hostname', message); }

  validate(value: Object | null | undefined, siblings?: Record<string, Object>): ValidateResult {
    const errors: ValidateError[] = [];
    const isEmpty = value === null || value === undefined || value === '';
    if (isEmpty) {
      const reqError = this.req.error(siblings, this.fieldLabel);
      if (reqError !== null) {
        errors.push(reqError);
      }
      return { valid: errors.length === 0, errors };
    }
    if (typeof value !== 'string') {
      return { valid: false, errors: [validationError(issue(ErrorCode.TYPE_STRING), this.fieldLabel)] };
    }
    const str = value as string;
    for (const rule of this.rules) {
      const currentIssue = rule(str);
      if (currentIssue !== null) {
        errors.push(validationError(currentIssue, this.fieldLabel));
      }
    }
    return { valid: errors.length === 0, errors };
  }

  /** 异步校验：先跑同步规则，再跑异步规则（如远程查重）。 */
  async validateAsync(value: Object | null | undefined, siblings?: Record<string, Object>, options?: ValidationOptions): Promise<ValidateResult> {
    const base = this.validate(value, siblings);
    // 同步规则未通过则短路，不浪费异步规则（如一次远程查重请求）
    if (!base.valid) {
      return base;
    }
    const errors: ValidateError[] = base.errors.slice();
    const isEmpty = value === null || value === undefined || value === '';
    // 仅在值存在、类型正确、且有异步规则时才跑异步校验
    if (!isEmpty && typeof value === 'string' && this.asyncRules.length > 0) {
      const str = value as string;
      for (const rule of this.asyncRules) {
        if (options?.cancellation?.isCancelled() === true) return applyValidationOptions(base, options);
        const currentIssue = await rule(str, options);
        if (currentIssue !== null) {
          errors.push(validationError(currentIssue, this.fieldLabel));
        }
      }
    }
    return applyValidationOptions({ valid: errors.length === 0, errors }, options);
  }

  parse(value: Object | null | undefined, siblings?: Record<string, Object>): ParseResult<string> {
    const result = this.validate(value, siblings);
    return result.valid ? { success: true, value: value as string, errors: [] }
      : { success: false, errors: result.errors };
  }

  async parseAsync(value: Object | null | undefined,
    siblings?: Record<string, Object>, options?: ValidationOptions): Promise<ParseResult<string>> {
    const result = await this.validateAsync(value, siblings, options);
    return result.valid ? { success: true, value: value as string, errors: [] }
      : { success: false, errors: result.errors };
  }
}
