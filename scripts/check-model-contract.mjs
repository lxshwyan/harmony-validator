// Compare exported, handwritten data interfaces with the generator's four public model shapes.
import fs from 'node:fs';
import path from 'node:path';
import runtime from './host-runtime.cjs';

export function checkModelContract(generated, model, file) {
  const { ts } = runtime;
  const directory = path.dirname(path.resolve(file));
  const input = path.join(directory, '__hmkit_contract_input.ts');
  const probe = path.join(directory, '__hmkit_contract_check.ts');
  const declarations = generated.slice(generated.indexOf('export interface '), generated.indexOf('export function '));
  const checks = ['Input', 'Output', 'PatchInput', 'PatchOutput'].map(suffix => {
    const type = model + suffix;
    return `const check${type}: Equal<${type}, Contract.${type}> = true;`;
  });
  const virtual = new Map([
    [input, fs.readFileSync(file, 'utf8')],
    [probe, `import type * as Contract from './__hmkit_contract_input';\n${declarations}
type Equal<A, B> = (<T>() => T extends A ? 1 : 2) extends (<T>() => T extends B ? 1 : 2) ? true : false;
${checks.join('\n')}`]
  ]);
  const options = { strict: true, noEmit: true, skipLibCheck: true, types: [], target: ts.ScriptTarget.ES2021 };
  const host = ts.createCompilerHost(options);
  const exists = host.fileExists.bind(host);
  const read = host.readFile.bind(host);
  host.fileExists = name => virtual.has(name) || exists(name);
  host.readFile = name => virtual.get(name) ?? read(name);
  const program = ts.createProgram([probe, input], options, host);
  const errors = ts.getPreEmitDiagnostics(program);
  if (!errors.length) return;
  throw new Error(errors.map(error => {
    const message = ts.flattenDiagnosticMessageText(error.messageText, '\n');
    if (!error.file || error.start === undefined) return message;
    const line = error.file.getLineAndCharacterOfPosition(error.start).line;
    return `${error.file.fileName === input ? file : 'Generated contract'}:${line + 1} ${error.file.text.split('\n')[line].trim()} — ${message}`;
  }).join('\n'));
}
