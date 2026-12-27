--!strict

local Remotes = require(game:GetService("ReplicatedStorage").Shared.Net.Remotes)

type Bucket = {
	tokens: number,
	updatedAt: number,
}

local RateLimiter = {}
local bucketsByRemote: { [string]: { [Player]: Bucket } } = {}

function RateLimiter.Consume(player: Player, remoteName: string, cost: number?): boolean
	local spec = (Remotes.RateLimits :: any)[remoteName]
	if not spec then
		return false
	end

	local perPlayer = bucketsByRemote[remoteName]
	if not perPlayer then
		perPlayer = {}
		bucketsByRemote[remoteName] = perPlayer
	end

	local now = os.clock()
	local bucket = perPlayer[player]
	if not bucket then
		bucket = { tokens = spec.Capacity, updatedAt = now }
		perPlayer[player] = bucket
	else
		local elapsed = math.max(0, now - bucket.updatedAt)
		bucket.tokens = math.min(spec.Capacity, bucket.tokens + elapsed * spec.RefillPerSec)
		bucket.updatedAt = now
	end

	local needed = cost or 1
	if bucket.tokens < needed then
		return false
	end

	bucket.tokens -= needed
	return true
end

function RateLimiter.ClearPlayer(player: Player)
	for _, perPlayer in bucketsByRemote do
		perPlayer[player] = nil
	end
end

return RateLimiter
