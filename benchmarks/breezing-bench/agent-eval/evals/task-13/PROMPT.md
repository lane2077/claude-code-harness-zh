请在 HTTP 头解析器中添加 `parseSetCookie(header: string)` 函数。
`types.ts` 中已有类型定义。
这个函数需要解析 Set-Cookie 头字符串，并返回 name、value 以及各项属性（expires、max-age、path、domain、secure、httponly、samesite）。
