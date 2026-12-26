<!-- base 指向 solana；master 半年内冻结，不要往那里提。外部贡献者同样适用。 -->

## Why the change

<!-- 一句话：要解决的问题，以及改后的行为。有关联 issue 时写编号。 -->

## Special things to note

<!-- 给 reviewer 的 1–3 条提醒：兼容性、迁移、残余风险、刻意不改的范围。没有就写“无”。 -->

## Change outline

<!--
用最少的文件树 / 调用链说明关键变化，每个图配一句说明，不写逐文件流水账。
重构期间涉及写死的路径、默认值或初始路由时，说明本次是“保持不变”还是“有意调整”。
-->

## Verification

<!--
按 CONTRIBUTING「常用检查」（命令唯一真源）与 docs/architecture.md §10 选最小充分集：提 PR 前只需确保相关 `flutter test` 通过（聚焦回归，再按证据扩大范围）。
`flutter analyze`、全量 `flutter test` 和格式检查由 CI 执行，不需要本地重复跑，也不用写进表格。
只写实际执行的命令与结果；跳过、中止、未运行都要写明原因，不能记成通过。
写“未运行 / 无法运行”时必须附当轮环境检查命令与输出（如 `flutter devices`、`flutter emulators`、`adb devices`）；拿不出输出只能写“未验证（尚未检查环境）”，不能写“无环境/无设备”。
-->

| 检查 | 实际结果 | 环境与未覆盖范围 |
|---|---|---|
|  |  |  |