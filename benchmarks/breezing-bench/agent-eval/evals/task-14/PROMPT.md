请为 TTLCache 添加 `getOrSet(key, factory, ttl?)` 方法。
`types.ts` 中已有接口定义。
如果 key 已存在，则直接返回对应值；否则调用 factory 函数，将结果写入缓存后再返回。
factory 需要同时支持异步函数。
