# Changelog

## 1.5.1 (2026-12-01)

- Ship a phone validation example and usage instructions in the HAR root `example/` directory. Verify the packaged source in the independent consumer.

## 1.5.0 (2026-12-01)

- Import JSON type arrays and structural const/enum values in strict mode.
- Add native Map/Set parsing and opt-in immutable chains. Preserve mutable builder defaults.
- Generate nullable array elements and check handwritten input/output/patch contracts in the repository tools.

## 1.4.0 (2026-10-25)

- Add the optional `@hmkit/validator/reuse` entry with lazy `SchemaFactory.create/derive`; builders must allocate fresh mutable children. Existing APIs remain compatible.
- Accept nullable outputs in object shapes, including asynchronous parsing.
- Add repository-only model/Schema generation with drift checks, a JS/TS Standard Schema v1 bridge, and an RCP cancellation example; these tools are outside the HAR.
- Verify 299 Hypium cases, API12/API23 consumers, and emulator HTTP cancellation with server-side disconnect evidence. Physical devices remain unverified.
- Add GitHub and Gitee source links to bilingual package documentation.

## 1.3.1 (2026-10-17)

- Upgrade the test dependency to `@ohos/hypium` 1.0.29 while retaining all 293 regression tests and existing coverage thresholds.
- Verify packaged-HAR consumers with both API 12 and API 23 target semantics on the current SDK.
- Add a repository-root MIT license so GitHub and source consumers can detect the package license.
- Keep the 1.3 public API unchanged; generated declaration annotations remain owned by the DevEco toolchain.

## 1.3.0 (2026-09-16)

- FormValidator connects field cancellation/deadlines to asynchronous rules; changes, resets and disposal settle obsolete callers, and superseded events cannot dispatch stale dependencies.
- Concurrent submissions preserve the latest busy state; cancelled validation does not invoke business submit handlers, and failed whole-form validation cancels its outstanding peers.
- Optional `safety`: iterative `inspectInput` and `guarded` preflight with depth/node budgets and ancestor-cycle detection.
- Optional `collections`: `uniqueBy` checks parsed array keys and returns indexed errors, with custom messages and path suffixes.
- JSON Schema import: decimal `multipleOf`, numeric exclusive bounds, structural `uniqueItems`, `contains`/count bounds, and `if`/`then`/`else`, including strict diagnostics.
- New bilingual error codes; existing main exports remain compatible. No claim of full JSON Schema compliance or arbitrary-precision numeric input.

## 1.2.0

- Lazy deepPartial 使用单次转换缓存支持递归/相互递归；判别联合局部更新保留判别字段检查
- JSON Schema 新增 inspectJSONSchema、strict 导入、路径诊断、布尔 Schema；拒绝不前进的引用循环并修复数字/布尔空字符串误判
- 取消令牌新增 onCancel 订阅/退订；customAsync 可读取本次 ValidationOptions，取消和超时通知独立请求令牌
- 新增 composition/form 按需入口和递归、动态表单、模拟远程校验消费示例

- 补齐 Union/Intersection/When 的 deepPartial；修复 When 条件函数未收到调用上下文的问题

- 修复 JSON Schema oneOf 重叠分支误判、组合与引用遗漏同级约束；字符串关键词处理空值与 Unicode 码点
- 修复内置容器/效果包装的上下文丢失，校验与解析使用独立调用参数
- 修复 extend/merge 覆盖字段时残留旧可选状态
- deepPartial 支持数组、字典、元组、nullable/default/transform；增加第三方 DeepPartialSchema 扩展接口
- 批量异步校验新增 concurrency 与 timeoutMs，保持输入顺序，取消/超时/异常后停止新任务派发
- 新增 interop/execution 子路径与独立 HAR 消费工程，比较主入口和按需入口 HAP
- 保留既有 API，扩展功能后 HAR 内部预算调整为 160 KiB；按需入口不承诺自动缩小整个 HAR
- 修复表单销毁后防抖事件继续派发依赖校验的问题；263 项回归测试通过

## 1.1.0

- 新增 `v.any()`、`v.unknown()`、`v.never()`、`v.null()`、`v.lazy()` 与 `v.intersection()`
- 新增 `v.when()` 以及 ObjectSchema `.extend()` / `.merge()` / `.deepPartial()`
- 新增 `v.codec()` 双向编解码和 `v.context()` 业务上下文规则
- 新增结构化错误、错误上限、批量校验与协作式取消
- 新增 `SchemaRegistry`、Schema 文档恢复与 JSON Schema 导入
- 新增 UUID、IPv6、Base64、hostname 四个按需规则模块
- 自动化测试增至 232 项；覆盖率 lines 91.18%、functions 81.01%、branches 81.60%

## 1.0.0

- 新增 `v.record()`、`v.tuple()` 与 `v.discriminatedUnion()`，覆盖动态字典、固定位置数组和高效判别联合
- ObjectSchema 新增 `.strict()` / `.passthrough()` / `.strip()` 未知字段策略；默认继续 passthrough，兼容 0.x
- ObjectSchema 新增 `.partial()` / `.pick()` / `.omit()`，返回独立 Schema，不修改原对象或子 Schema
- 新增 `v.preprocess()` 与 `v.coerceString()` / `coerceNumber()` / `coerceBoolean()` / `coerceDate()`；转换使用明确白名单并安全映射异常
- 新增版本化 `SchemaDocument`、`schemaToDocument()` 与 `serializeSchemaDocument()`；原 `serializeSchema()` 保持兼容
- JSON Schema 支持 tuple `prefixItems`、record `additionalProperties`、discriminated union、对象 strict、具名 `$defs/$ref` 和循环引用检测
- JSON Schema 的判别联合分支会显式约束判别字段；重复 `metadata.id` 对应不同结构时立即报错，避免静默生成错误 `$ref`
- 新增公开 API 合约门禁和 128 KiB HAR 体积预算；补充确定性性质测试、重复组合测试与 2,000 次常用校验性能基线
- 仓库示例移出 HAR 模块目录，保留示例源码的同时避免将非运行时代码打入发布包
- 自动化测试增至 194 项；当前覆盖率 lines 94.05%、functions 87.98%、branches 84.51%

## 0.8.0

- 所有内置 Schema 新增 `.meta()`、`.describe()` 和 `.describeSchema()`，可记录 id、标题、说明、示例、废弃状态、label、必填状态与规则结构
- 新增 `schemaToDescriptor()` 与 `serializeSchema()`，支持对象、数组、枚举、字面量、union、nullable、default、transform 的稳定结构描述
- 新增 `toJSONSchema()`，输出 JSON Schema Draft 2020-12 风格对象，支持嵌套 properties/required、items、anyOf、enum、const、default 和常用边界规则
- 自定义同步/异步 predicate、对象 refine、运行时 transform、中国规则插件和第三方 Schema 不会被伪装为标准规则；默认写入 `x-hmkit-unrepresentable`
- `toJSONSchema()` 支持 `extension`（默认）、`throw`、`ignore` 三种不可表达能力策略
- 元数据在绑定时复制，避免调用方后续修改原对象导致 Schema 描述漂移
- JSON Schema 会合并重复 min/max 约束、用 allOf 保留多个 pattern，并将无法标准表达的正则 flags 纳入策略处理
- 修复 `.required().requiredWhen()` 未遵循“后调用条件必填覆盖前调用必填”的链式状态问题
- 自动化测试增至 158 项；当前覆盖率 lines 94.46%、functions 86.29%、branches 88.31%

## 0.7.0

- 新增 `@hmkit/validator/lite` 轻量入口，不自动加载全部中国规则
- 手机号、身份证、银行卡、车牌、信用代码、VIN 等 14 组规则提供 `@hmkit/validator/rules/*` 独立子路径
- 新增 `StringRulePlugin`、`BasicStringRulePlugin` 与 `.use(plugin)`，支持稳定错误码、字段 label 和运行时国际化
- 插件可选提供 `validateAsync`，同步校验忽略远程部分，异步校验安全处理 false 与 Promise rejection
- 新增命名插件 `registerStringRule()` / `useRegistered()` / `unregisterStringRule()`，同名后注册者覆盖前者
- 兼容主入口仍自动注册全部内置规则，`v.string().phone()` 等 0.6.x 调用无需迁移
- `cn.ets` 改为兼容聚合导出，具体规则之间不再互相静态依赖
- 发布门禁新增轻量入口、14 个规则子路径、HAR 声明和依赖隔离检查
- 自动化测试增至 146 项；覆盖率达到 lines 94.04%、functions 85.37%、branches 89.95%

## 0.6.0

- `FormValidator` 新增 `change` / `blur` / `submit` / `manual` 触发策略，支持全局默认与字段级覆盖
- 新增全局或字段级 `debounceMs`，连续输入只执行最新一次异步校验，被替换的 Promise 也会安全结束
- 新增字段级异步版本保护，较慢的旧请求不会覆盖最新输入的错误与 validating 状态
- 新增 `touched` / `dirty` / `validating` 字段状态，以及 `submitting` / `errors` 整表状态快照
- 新增字段 `dependencies`，源字段变化时自动重校验直接依赖字段，并对重复依赖去重
- 新增 `onChange()` / `onBlur()` / `validateOn()` / `submit()` / `reset()` / `dispose()`，适配 ArkUI 事件与页面生命周期
- 保留 0.5.x 的六项显式校验 API 与返回结构，无需迁移已有代码
- 自动化测试增至 136 项；覆盖率达到 lines 94.21%、functions 86.39%、branches 90.68%

## 0.5.0

- `ValidateError` 新增稳定错误码 `code`，内置规则均可供业务层埋点、翻译或映射 UI
- 新增运行时国际化：内置 `zh-CN` / `en-US`，支持 `v.setLocale()` 与 `v.addLocale()` 自定义语言包
- 所有内置 Schema 新增 `.label()`，可在不改变错误 path 的情况下显示业务字段名；显式自定义消息继续优先
- 新增 `.nullable()`、`.default()`、`.transform()`，并通过 `.parse()` / `.parseAsync()` 返回默认值或转换结果
- 新增 `v.literal()` 与 `v.union()`；union 任一候选通过即通过，全部失败时返回单一稳定错误
- 对象与数组解析支持嵌套 default/transform，第三方旧 `AnySchema` 没有 parse 时安全回退为原值
- 修复 Object/Array `parse` 与 `parseAsync` 重复执行子规则/转换的问题，并保持嵌套错误路径和稳定顺序
- 修复自定义语言模板使用 `{label}` 时字段标签被重复添加的问题
- 自动化测试增至 119 项；覆盖率达到 lines 93.87%、functions 86.11%、branches 90.11%

## 0.4.0

- 为 `AnySchema<T>`、数组和枚举增加 ArkTS 泛型类型保留；`v.object<Model>()` 支持显式业务模型和类型安全的 refine 回调
- `FormValidator` 新增 `validateAllAsync()` / `isValidAsync()`，ObjectSchema 与整表异步字段并发执行并保持稳定错误顺序
- DateSchema 新增 `.strict()`，严格校验真实 ISO 日期和带时区日期时间
- StringSchema 新增 `.vinChecksum()`，按 ISO 3779 校验 VIN 第 9 位；原 `.vin()` 格式校验保持兼容

- 修复 `.optional().required()` / `.optional().requiredWhen()` 的链式状态覆盖，使后调用的方法生效
- `ObjectSchema` 对数组、日期和非对象输入返回明确类型错误
- 修复带 `g` / `y` 标记正则重复校验时 `lastIndex` 导致的结果漂移
- 自定义同步/异步规则与 `requiredWhen` predicate 抛异常时安全返回配置的校验错误
- Number/Date 拒绝无穷值，身份证出生日期拒绝未来日期
- 新增 74 项 Hypium 自动化测试；覆盖率达到 lines 93.11%、functions 84.15%、branches 88.24%
- CI 增加 90% 行 / 80% 函数 / 80% 分支覆盖率门禁，拒绝陈旧报告和覆盖率退化
- GitHub Actions 增加持续验证；OHPM 发布前强制测试并构建 release HAR

## 0.3.0

- **跨字段校验** `v.object({...}).refine(fn, message, path?)`：拿到整个对象判断，支持「确认密码==密码」「结束日期>开始日期」等
- **条件/可选校验** `.optional()` 显式可选；`.requiredWhen(field, predicate, message?)` 当兄弟字段满足条件时才必填
- **新类型**：`v.boolean()`(含 `isTrue`/`isFalse`，如同意协议)、`v.enumOf([...])`(值在集合内)、`v.date()`(接受 Date/时间戳/字符串，含 `min`/`max` 先后)
- **新增中国本地化规则**：固定电话 `landline`、车架号 `vin`、`ipv4`、中文姓名 `chineseName`、`qq`、`wechat`、`url`
- 校验接口新增可选 `siblings` 上下文参数（支撑 `requiredWhen`），同步/异步 API 向后兼容
- **健壮性 & 一致性**：
  - 数字字段空串 `''` 视为空值（修 ArkUI 表单空数字输入误报「类型错误」）
  - `v.date().min/max` 传入非法日期时跳过该规则（修「静默全量拒绝」）
  - 身份证增加出生日期合法性校验；统一社会信用代码增加 GB32100 校验位
  - `.refine()` 内部异常被捕获并按「未通过」处理，不会让整个校验崩溃
  - `.optional()` / `.requiredWhen()` 补齐到 Boolean/Enum/Date/Array；`v.object()` 支持 `.optional()`（可空嵌套对象）
  - `FormValidator.validateField` 增加可选整组值参数，使实时校验也能触发 `requiredWhen`
  - 同步规则未通过时短路异步规则（省一次远程查重请求）；固话、中文姓名规则收紧

## 0.2.0

- **数组校验** `v.array(element)`：支持 `min` / `max` / `nonEmpty` 元素个数约束，逐元素套用校验器，错误路径带下标(如 `0`、`items.0.name`)
- **异步校验** `validateAsync()`：所有校验器新增异步入口；字符串/数字新增 `customAsync(fn, message)`，用于远程查重(用户名/手机号是否已注册)等场景
- **深层嵌套**：对象/数组任意层级互相嵌套,错误路径自动拼接(`a.b.0.c`)
- **ArkUI 表单联动** `FormValidator`：把「字段名->校验器」包成控制器,提供 `validateField`(输入实时校验)/ `validateFieldAsync` / `validateAll`(提交整体校验),与 TextInput 等组件联动
- 同步 API 完全向后兼容,`validate()` 行为不变

## 0.1.1

- 新增 `example/` 使用示例目录（单值校验 / 中国本地化规则 / 对象整体校验）
- 补全 `oh-package.json5` 的 `homepage` 与 `repository` 信息
- 开源仓库地址：https://github.com/lxshwyan/harmony-validator

## 0.1.0

首个版本（MVP）。

- 链式声明式校验 API：`v.string()` / `v.number()` / `v.object()`
- 字符串规则：required / min / max / pattern / custom / email
- 中国本地化规则：手机号、身份证（含校验位）、银行卡（Luhn）、车牌（含新能源）、统一社会信用代码、邮政编码
- 数字规则：required / min / max / integer / positive / custom
- 对象逐字段校验，错误带字段路径（支持 `父.子` 形式）
- 中文默认错误提示，且每条均可自定义
