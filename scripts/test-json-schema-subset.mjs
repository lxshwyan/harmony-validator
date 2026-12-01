// Run against JSON-Schema-Test-Suite/tests/draft2020-12 from the revision in doc/COMPARISON-ROADMAP.md.
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { join } from 'node:path';
import runtime from './host-runtime.cjs';

const directory = process.argv[2];
if (!directory) throw new Error('Pass the tests/draft2020-12 directory of JSON-Schema-Test-Suite');
const { fromJSONSchema } = runtime.load('validator/src/main/ets/core/interop.ets');
for (const keyword of ['type', 'const', 'enum']) {
  const groups = JSON.parse(await readFile(join(directory, keyword + '.json'), 'utf8'));
  let count = 0;
  for (const group of groups) {
    const schema = fromJSONSchema(group.schema, { strict: true });
    for (const test of group.tests) {
      const label = [keyword, group.description, test.description].join(' / ');
      assert.equal(schema.validate(test.data).valid, test.valid, label);
      assert.equal((await schema.parseAsync(test.data)).success, test.valid, label);
      count++;
    }
  }
  console.log(keyword, count, 'passed');
}
