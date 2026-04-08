export interface RateLimiterOptions {
  maxTokens: number;       // 桶容量
  refillRate: number;      // 每秒补充的 token 数
  refillInterval?: number; // 补充间隔 (ms), default 1000
}

export interface RateLimiter {
  tryConsume(tokens?: number): boolean;
  getAvailableTokens(): number;
  reset(): void;
}
