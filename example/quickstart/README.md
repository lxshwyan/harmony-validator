# 手机号校验示例

安装 `ohpm install @hmkit/validator@1.5.1`，把同目录的 `PhoneExample.ets` 复制到页面目录，在页面事件中调用：

```typescript
import { validatePhone } from './PhoneExample';

console.info(String(validatePhone('13800138000').valid)); // true
console.info(validatePhone('123').errors[0].message);      // 请输入正确的手机号
```
