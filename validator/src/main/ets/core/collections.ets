import { PreprocessSchema } from '../schemas/PreprocessSchema';
import { ArraySchema } from '../schemas/ArraySchema';
import { TupleSchema } from '../schemas/TupleSchema';
import { AnySchema, ParsableSchema, ValidateError, ValidateResult } from './types';
import { CheckedSchema } from './CheckedSchema';
import { issue, validationError } from './i18n';

export type UniqueKey = string | number | boolean | null | undefined;
export interface UniqueByOptions {
  /** Optional suffix for indexed errors, e.g. sku -> 2.sku. */
  path?: string;
  message?: string;
}

/** Check parsed array keys (including transforms). Missing keys compare equal. */
export function uniqueBy<T>(schema: AnySchema<Array<T>>, selector: (value: T) => UniqueKey,
  options?: UniqueByOptions): ParsableSchema<Array<T>> {
  const path = options?.path ?? '';
  const message = options?.message;
  return new CheckedSchema<Array<T>>(schema, (value: Object | null | undefined): ValidateResult => {
    const errors: ValidateError[] = [];
    if (!Array.isArray(value)) return { valid: true, errors };
    const keys: Map<UniqueKey, number> = new Map<UniqueKey, number>();
    const items = value as Array<T>;
    for (let i = 0; i < items.length; i++) {
      const key = selector(items[i]);
      if (key !== null && key !== undefined && typeof key !== 'string' && typeof key !== 'number' && typeof key !== 'boolean') {
        throw new TypeError('uniqueBy selector must return a primitive key');
      }
      if (keys.has(key)) {
        const error = validationError(issue('unique_by', message));
        error.path = path === '' ? `${i}` : `${i}.${path}`;
        errors.push(error);
      } else keys.set(key, i);
    }
    return { valid: errors.length === 0, errors };
  }, 'uniqueBy', true);
}

/** Native collections are decoded into fresh collections; input insertion order determines error indexes. */
export function setOf<T extends Object>(element: AnySchema<T>): PreprocessSchema<Set<T>> {
  const elements = new ArraySchema<T>(element).required().transform((items: T[]): Set<T> => {
    const result = new Set<T>(items);
    if (result.size !== items.length) throw new Error('Duplicate transformed set element');
    return result;
  });
  return new PreprocessSchema<Set<T>>((value: Object | null | undefined): Object => {
    if (!(value instanceof Set)) throw new Error('Expected Set');
    return Array.from((value as Set<Object>).values());
  }, elements, undefined, 'type_set', 'set');
}

export function mapOf<K extends Object, V extends Object>(key: AnySchema<K>,
  valueSchema: AnySchema<V>): PreprocessSchema<Map<K, V>> {
  const entry = new TupleSchema([key, valueSchema]);
  const entries = new ArraySchema<Object[]>(entry).required().transform((rows: Object[][]): Map<K, V> => {
    const result = new Map<K, V>();
    for (const row of rows) {
      const parsedKey = row[0] as K;
      if (result.has(parsedKey)) throw new Error('Duplicate transformed map key');
      result.set(parsedKey, row[1] as V);
    }
    return result;
  });
  return new PreprocessSchema<Map<K, V>>((value: Object | null | undefined): Object => {
    if (!(value instanceof Map)) throw new Error('Expected Map');
    const rows: Object[][] = [];
    (value as Map<Object, Object>).forEach((entryValue: Object, entryKey: Object): void => {
      rows.push([entryKey, entryValue]);
    });
    return rows;
  }, entries, undefined, 'type_map', 'map');
}
