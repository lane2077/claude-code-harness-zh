请为 ConfigMerger 添加 `mergeWithStrategy(base, override, strategy)` 方法。
`types.ts` 中已有接口定义。
strategy 允许取值 `'replace' | 'append' | 'prefer-base'`，用于控制嵌套对象中数组的合并策略。
