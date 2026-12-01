import { AnySchema, ParsableSchema, ParseResult, ValidateResult } from './types';
import { ValidationOptions } from './errors';
import { DefaultSchema, NullableSchema, parseSchema, parseSchemaAsync, TransformSchema } from '../schemas/EffectSchemas';
import { CheckedSchema } from './CheckedSchema';
import { issue, validationError } from './i18n';

/** A persistent chain over any privately constructed graph, including custom or recursive schemas. */
export class ImmutableSchema<T> implements ParsableSchema<T> {
  readonly __schemaType: T | null = null;
  private readonly inner: AnySchema<T>;
  constructor(create: () => AnySchema<T>) {
    this.inner = create();
  }

  /** Inspect the parsed value, including previous defaults and transformations. */
  refine(predicate: (value: T) => boolean, message: string): ImmutableSchema<T> {
    return new ImmutableSchema<T>(() => new CheckedSchema<T>(this.inner, (value: Object | null | undefined): ValidateResult => {
      let valid = false;
      try { valid = predicate(value as T); } catch (_error) { valid = false; }
      return { valid, errors: valid ? [] : [validationError(issue('refine', message))] };
    }, 'refine', true));
  }

  transform<U>(fn: (value: T) => U, message?: string): ImmutableSchema<U> {
    return new ImmutableSchema<U>(() => new TransformSchema<T, U>(this.inner, fn, message));
  }

  nullable(): ImmutableSchema<T | null> {
    return new ImmutableSchema<T | null>(() => new NullableSchema<T>(this.inner));
  }

  default(value: T): ImmutableSchema<T> {
    return new ImmutableSchema<T>(() => new DefaultSchema<T>(this.inner, value));
  }

  validate(value: Object | null | undefined, siblings?: Record<string, Object>, options?: ValidationOptions): ValidateResult {
    return this.inner.validate(value, siblings, options);
  }
  validateAsync(value: Object | null | undefined, siblings?: Record<string, Object>, options?: ValidationOptions): Promise<ValidateResult> {
    return this.inner.validateAsync(value, siblings, options);
  }
  parse(value: Object | null | undefined, siblings?: Record<string, Object>, options?: ValidationOptions): ParseResult<T> {
    return parseSchema<T>(this.inner, value, siblings, options);
  }
  parseAsync(value: Object | null | undefined, siblings?: Record<string, Object>, options?: ValidationOptions): Promise<ParseResult<T>> {
    return parseSchemaAsync<T>(this.inner, value, siblings, options);
  }
}
