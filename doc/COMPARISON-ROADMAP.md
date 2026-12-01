# 选型差异补齐状态

更新：2026-10-25。对比文章已发表；本轮按用户追加要求实施非真机部分，以 1.3.1 为基线形成 1.4.0。OHPM 提交与公开可安装状态见 [1.4.0 验证报告](VALIDATION-1.4.0.md)。

| 方向 | 当前状态 | 实际交付与边界 |
| --- | --- | --- |
| 文档与示例 | 开发分支已完成 | 行为表、兼容性说明、共享 Schema 边界、生成模型与 HTTP 消费示例 |
| 请求取消与页面生命周期 | 模拟器及真实 HTTP 已完成 | 两种入口、12 个在途取消服务端断连；真机按用户条件保持未验收 |
| Schema 安全复用 | 已完成兼容方案 | SchemaFactory 每次重新构造及派生，不改变旧可变 API；任意深拷贝/全面不可变仍未提供 |
| 模型与规则一致性 | 已完成生成工具子集 | 单一定义生成输入/输出/Patch/Schema，检查漂移；不自动分析任意手写 Model 或回调 |
| Standard Schema 接入 | 已完成 JS/TS 桥接 | 官方接口类型检查与运行测试通过；位于工具层，不宣称纯 ArkTS HAR 的原生标准接口已交付 |
| 更多类型及规则 | 按需求继续 | 已有 18 规则入口保留，未无目标添加 Map/Set 等 API |
| 跨库性能与最终包体对比 | 后续专项 | 当前仅自身同工程主/按需产物；截图未说明的 OHPM Zod 包仍未识别 |
| JSON Schema 完整性 | 保持明确子集 | 原有能力和严格诊断保留；完整标准语料与更多关键词是后续专项 |

详见[行为与兼容性](BEHAVIOR-COMPATIBILITY.md)、[本轮验证报告](VALIDATION-STABILITY.md)。未来完整不可变 API、任意类型推导与跨生态集成仍需单独设计；不因本轮基础方案通过就标记全部长期目标完成。

## 1.4.0 之后的本地开发进度

JSON Schema 导入已支持非空且成员唯一的类型数组，以及按结构比较的对象、数组常量与枚举。类型数组与同级约束共同生效，例如 nullable 对象命中对象分支时仍检查必填字段。严格导入会报告无效类型名称、重复类型和空类型数组的关键词路径。

使用 [JSON-Schema-Test-Suite 固定版本](https://github.com/json-schema-org/JSON-Schema-Test-Suite/tree/64793fe67e1139a975f0ee09f2c942927c889f8a/tests/draft2020-12) 的 `type.json`、`const.json`、`enum.json` 验证了 80、50、33 个用例。宿主侧重跑命令为 `node scripts/test-json-schema-subset.mjs <测试套件目录>/tests/draft2020-12`。ArkTS 回归与独立 HAR 消费工程另覆盖多类型嵌套、同级约束及错误路径。完整 Draft 2020-12 语料仍待验证。

## 1.5.0-rc.1 开发验收（2026-12-01）

| 原计划 | 本地候选版交付与验收 |
| --- | --- |
| 真实接口样本 | 原样导入 GitHub REST OpenAPI 3.1 的 license-simple。2026-12-01 获取的 10 条许可协议通过校验，替换后的非法 URL 和错误字段类型能定位到字段。原始组件和响应在 example/models。 |
| 模型一致性 | 单一定义生成 Input、Output、浅层 Patch 和校验器，新增可空数组元素。构建可用 --check --contract 对照团队手写的数据接口，覆盖嵌套字段、可选性、转换输出、Patch 额外字段。 |
| 集合与独立派生 | Map 和 Set 按成员规则生成新集合。字符串和数字支持 immutable() 快照，任意私有构造的图可用 ImmutableSchema 串联独立约束和转换。 |
| 生态接入 | React Hook Form 的 standardSchemaResolver 实际调用仓库 JS/TS 桥接，获取转换后的值和异步字段错误。 |
| 设备与包 | DevEco 6.1.0.850 / SDK 6.1.0.105。304 项 Hypium 通过，API 12 与 API 23 主/按需 HAR 消费工程编译通过。API 23 Pura 90 模拟器上主/按需入口各通过三次独立冷启动；真实 HTTP 服务确认 12 个在途请求提前断开，包含页面退出。真机未验收。 |

样本来源为 [GitHub REST API description](https://github.com/github/rest-api-description/blob/66d1db00bc82dd9b5af7f4d8c5fd56f7c3f56913/descriptions-next/api.github.com/api.github.com.json) 和 [GitHub 公开许可证接口](https://api.github.com/licenses?per_page=10)。工具命令与 API 示例见[兼容性说明](BEHAVIOR-COMPATIBILITY.md)。

### 三库同环境实测

对照对象是 npm 锁定的 Zod 4.6.7、Valibot 1.5.0，用 esbuild 0.28.2 打包为本地 JS，随 ArkUI 应用编译并在模拟器执行。OHPM 以 zod 为关键词检索只返回独立项目 arkts-validator 1.3.0，以 valibot 检索返回 0 条。原选型图中的移植包仍缺少准确包名。该结果仅对应上述接入方式。

设备系统为 OpenHarmony-6.1.0.115，同一 API 23 release 工程对比空壳、hmkit 主入口、hmkit 按需、Zod 和 Valibot。库的 HAP 大小来自最终未签名 HAP，差值使用相同的空壳工程。候选 HAR 为 162900 B，SHA-256 为 `b2e4c39d585ad5d052dd08f5f608aefd89549271e6c2545c2f57065387d48712`。

对每种实现运行三次独立进程，核对系统报告的 Cold 和进程号。每个输入先检查输出真值或转换结果，再预热 300 次，采 21 批，每批 300 次。时间取系统单调时钟；PSS 在整个用例组执行结束后采集，单位 KiB。时延分位数取各批平均单次耗时，进程 PSS 含 ArkUI 与系统运行时。模拟器调度和固定运行顺序会影响结果。

在仓库根目录执行以下命令可复测。结果目录包含每次冷启动、各批次耗时、内存原始输出和构建日志。

```bash
source scripts/env.sh
bash scripts/build-release.sh
npm --prefix tooling/benchmark ci --ignore-scripts
python3 tooling/benchmark/run.py 127.0.0.1:5555 /tmp/hmkit-benchmark
python3 tooling/benchmark/summarize.py /tmp/hmkit-benchmark/results.json
```

| 实现 | 最终 HAP (B) | 比空工程增加 (B) | 冷启动中位数 (ms) | 执行后进程 PSS 中位数 (KiB) |
| --- | ---: | ---: | ---: | ---: |
| hmkit-main | 256783 | 245320 | 141 | 115766 |
| hmkit-lite | 150807 | 139344 | 152 | 114970 |
| zod | 827731 | 816268 | 129 | 128032 |
| valibot | 26187 | 14724 | 152 | 127632 |

每格为预热后每次解析的 p50 / p95 微秒数，由批次耗时除以 300 得到。

| 输入 | hmkit-main | hmkit-lite | zod | valibot |
| --- | ---: | ---: | ---: | ---: |
| 字符串通过 | 0.42 / 0.92 | 0.41 / 1.62 | 1.03 / 2.29 | 0.59 / 2.87 |
| 字符串失败 | 2.10 / 3.83 | 2.21 / 3.55 | 2.00 / 2.74 | 1.40 / 5.66 |
| 嵌套数组通过 | 2.83 / 4.69 | 2.91 / 4.06 | 4.55 / 5.82 | 1.90 / 2.99 |
| 嵌套数组失败 | 5.10 / 7.14 | 5.76 / 10.82 | 7.45 / 9.91 | 3.50 / 4.94 |
| 判别联合通过 | 1.87 / 3.23 | 2.29 / 3.94 | 1.88 / 3.59 | 4.83 / 6.70 |
| 判别联合失败 | 1.95 / 3.15 | 2.40 / 3.80 | 1.77 / 2.98 | 8.58 / 13.48 |
| 字符串转换通过 | 0.46 / 0.67 | 0.58 / 1.32 | 1.48 / 2.81 | 0.63 / 0.93 |
| 字符串转换失败 | 0.94 / 1.84 | 1.24 / 2.07 | 2.18 / 3.90 | 1.52 / 2.45 |

[三次独立启动与各批原始数据](../tooling/benchmark/results-1.5.0-rc.1.json)
