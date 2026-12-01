import { hilog } from '@kit.PerformanceAnalysisKit';
import { runCase } from './Adapter';
import { systemDateTime } from '@kit.BasicServicesKit';

function benchmark(): string {
  const values: Object[] = ['valid','x', JSON.parse('[{"name":"valid"},{"name":"valid"}]'),
    JSON.parse('[{"name":"valid"},{"name":"x"}]'), JSON.parse('{"kind":"b","count":2}'),
    JSON.parse('{"kind":"c"}'), 'valid', ''];
  const expected = [1,0,1,0,1,0,5,-1];
  const results: number[][] = [];
  for (let i = 0; i < values.length; i++) {
    const index = Math.floor(i / 2);
    if (runCase(index, values[i]) !== expected[i]) throw new Error('case ' + i);
    for (let j = 0; j < 300; j++) runCase(index, values[i]);
    const samples: number[] = [];
    for (let round = 0; round < 21; round++) {
      const start = systemDateTime.getUptime(systemDateTime.TimeType.STARTUP, true);
      let sum = 0;
      for (let j = 0; j < 300; j++) sum += runCase(index, values[i]);
      const elapsed = systemDateTime.getUptime(systemDateTime.TimeType.STARTUP, true) - start;
      if (sum !== 300 * expected[i]) throw new Error('inconsistent result');
      samples.push(elapsed);
    }
    results.push(samples);
  }
  return JSON.stringify(results);
}

@Entry
@Component
struct Index {
  @State status: string = 'running';
  aboutToAppear(): void {
    setTimeout((): void => {
      try { this.status = benchmark(); }
      catch (error) { this.status = 'FAIL ' + (error as Error).message; }
      hilog.info(0x0000, 'HmkitBench', 'RESULT %{public}s', this.status);
    }, 30);
  }
  build() {
    Column() { Text(this.status).id('benchmark_result') }
  }
}
