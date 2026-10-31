--!nonstrict
-- Turns a seed number into a well-mixed Random, so neighbouring seeds and
-- indexes (seed * 1000 + chunk) don't give neighbouring results. Every product
-- stays under 2^53, so the result is exact and the same on every machine.

local SeedMix = {}

local M32 = 4294967296

-- (a * b) mod 2^32 for 32-bit a and b, in two 16-bit steps.
local function mul32(a: number, b: number): number
	local hi = bit32.rshift(b, 16)
	local lo = bit32.band(b, 0xFFFF)
	return ((a * hi) % M32 * 65536 + a * lo) % M32
end

function SeedMix.random(n: number): Random
	local h = mul32(n % M32, 2654435761)
	h = bit32.bxor(h, bit32.rshift(h, 15))
	h = mul32(h, 2246822519)
	h = bit32.bxor(h, bit32.rshift(h, 13))
	return Random.new(h % 2147483646 + 1)
end

return SeedMix
