--!strict
-- Balde de fichas: permite rajadas curtas e limita a média.

local RateLimiter = {}

export type RateLimiter = { tokens: number, last: number, rate: number, burst: number }

function RateLimiter.new(rate: number, burst: number, now: number): RateLimiter
	return { tokens = burst, last = now, rate = rate, burst = burst }
end

function RateLimiter.allow(self: RateLimiter, now: number): boolean
	self.tokens = math.min(self.burst, self.tokens + (now - self.last) * self.rate)
	self.last = now
	if self.tokens < 1 then
		return false
	end
	self.tokens -= 1
	return true
end

return RateLimiter
