--!nonstrict
-- Pure rules for a mog: a best-of-3 rock-paper-scissors read (see
-- docs/arcade-plan.md section 3d). Free of players, remotes and the clock so
-- Lune can test it; the caller supplies the ids, the time and the tie-break
-- input, and sends the reveal.
--
-- Fairness, in the rules rather than in the art:
--  * Picks are committed first and hidden; `view` never shows an opponent's
--    pick until `resolve` reveals both together.
--  * A pick outside the pick window is rejected. A move is one of the ids in
--    MogMoves and the signature flag a boolean, so there is no free text.
--  * Cosmetics add no score: nothing here takes an emote, rarity or item, and
--    the result carries no score except reads won.
--  * Each player may play their signature move once per match. When both
--    players pick the same move (a clash), the lone signature wins the read;
--    that is the same rule for everyone and never depends on which emote it
--    is (every player has a free default signature, see MogMoves).
--  * Any other clash goes to the timing-flourish tie-break, a function the
--    caller supplies from a deterministic input (see lowerErrorWins). If it
--    can't decide, the read is a wash: no point, and it is replayed, up to
--    Config.Mog.MaxReads reads; then whoever leads wins, and level is a draw.
--  * The signature is spent when it is picked, whether or not the read was a
--    clash, so playing it is a gamble. A rejected or late pick spends nothing.
--  * The tie-break input must not depend on ping (never server receive time):
--    use a seeded draw or a clamped offset from a beat the server sent.

local Config = require(game.ReplicatedStorage.Shared.Config)
local MogMoves = require(game.ReplicatedStorage.Shared.MogMoves)

local MogRules = {}

export type Pick = { move: string, signature: boolean }

export type ReadResult = {
	read: number, -- 1-based index of this read, washes included
	winner: any?, -- player id, nil for a wash
	loser: any?,
	reason: string, -- "cycle" | "signature" | "flourish" | "forfeit" | "wash"
	picks: { [any]: Pick? }, -- nil entry: that player never picked
	wins: { [any]: number },
	matchOver: boolean,
	matchWinner: any?,
	drawn: boolean,
}

local Match = {}
Match.__index = Match

local function validTime(now: any): boolean
	return type(now) == "number" and now == now and now ~= math.huge and now ~= -math.huge
end

function MogRules.new(playerA: any, playerB: any)
	assert(playerA ~= nil and playerB ~= nil and playerA ~= playerB, "a mog needs two different players")
	return setmetatable({
		players = { playerA, playerB },
		wins = { [playerA] = 0, [playerB] = 0 },
		signatureUsed = { [playerA] = false, [playerB] = false },
		phase = "idle", -- "idle" (between reads) | "picking" | "over"
		readsPlayed = 0,
		opensAt = 0,
		picks = {} :: { [any]: Pick },
		history = {} :: { ReadResult },
		matchWinner = nil,
		drawn = false,
	}, Match)
end

function Match:_has(id: any): boolean
	return id ~= nil and self.wins[id] ~= nil
end

function Match:_other(id: any): any
	return if self.players[1] == id then self.players[2] else self.players[1]
end

-- Opens the pick window for the next read.
function Match:openRead(now: number): boolean
	if self.phase ~= "idle" or not validTime(now) then
		return false
	end
	self.phase = "picking"
	self.opensAt = now
	self.picks = {}
	return true
end

-- When the window shuts for good: the pick window plus the network allowance.
function Match:closesAt(): number
	return self.opensAt + Config.Mog.PickSeconds + Config.Mog.PickGraceSeconds
end

-- A player's secret pick. Returns true, or false and a reason:
-- "NotInMatch" | "NoRead" | "TooEarly" | "TooLate" | "Already" | "BadMove" |
-- "BadSignature" | "SignatureUsed" | "BadTime".
function Match:commit(id: any, move: any, signature: any, now: number): (boolean, string?)
	if not self:_has(id) then
		return false, "NotInMatch"
	end
	if self.phase ~= "picking" then
		return false, "NoRead"
	end
	if not validTime(now) then
		return false, "BadTime"
	end
	if now < self.opensAt then
		return false, "TooEarly"
	end
	if now > self:closesAt() then
		return false, "TooLate"
	end
	if self.picks[id] then
		return false, "Already"
	end
	if not MogMoves.isMove(move) then
		return false, "BadMove"
	end
	if signature ~= nil and type(signature) ~= "boolean" then
		return false, "BadSignature"
	end
	local useSignature = signature == true
	if useSignature and self.signatureUsed[id] then
		return false, "SignatureUsed"
	end
	if useSignature then
		self.signatureUsed[id] = true
	end
	self.picks[id] = { move = move, signature = useSignature }
	return true
end

-- True when both picks are in or the window has shut, so `resolve` may run.
function Match:ready(now: number): boolean
	if self.phase ~= "picking" or not validTime(now) then
		return false
	end
	local a, b = self.players[1], self.players[2]
	return (self.picks[a] ~= nil and self.picks[b] ~= nil) or now > self:closesAt()
end

-- Decides the read and reveals both picks. `tieBreak(info)` is the timing
-- flourish hook, called only on a clash that the signature rule left open:
-- `info` = { players = {a, b}, move = <clashing move id>, read = n }; it
-- returns the winning player id, or nil for no decision.
function Match:resolve(now: number, tieBreak: ((any) -> any?)?): ReadResult?
	if not self:ready(now) then
		return nil
	end
	local a, b = self.players[1], self.players[2]
	local pa, pb = self.picks[a], self.picks[b]
	local winner, reason = nil, "wash"

	if pa and pb then
		if pa.move ~= pb.move then
			if MogMoves.beats(pa.move, pb.move) then
				winner = a
			else
				winner = b
			end
			reason = "cycle"
		elseif pa.signature ~= pb.signature then
			winner = if pa.signature then a else b
			reason = "signature"
		elseif tieBreak then
			local picked = tieBreak({ players = { a, b }, move = pa.move, read = self.readsPlayed + 1 })
			if picked == a or picked == b then
				winner = picked
				reason = "flourish"
			end
		end
	elseif pa or pb then
		winner = if pa then a else b
		reason = "forfeit"
	end

	self.readsPlayed += 1
	if winner ~= nil then
		self.wins[winner] += 1
	end

	local matchWinner = nil
	for _, id in self.players do
		if self.wins[id] >= Config.Mog.ReadsToWin then
			matchWinner = id
		end
	end
	local drawn = false
	if matchWinner == nil and self.readsPlayed >= Config.Mog.MaxReads then
		-- Out of reads: the leader wins, level is a draw.
		if self.wins[a] ~= self.wins[b] then
			matchWinner = if self.wins[a] > self.wins[b] then a else b
		else
			drawn = true
		end
	end
	local over = matchWinner ~= nil or drawn
	self.matchWinner = matchWinner
	self.drawn = drawn
	self.phase = if over then "over" else "idle"
	self.picks = {}

	local result: ReadResult = {
		read = self.readsPlayed,
		winner = winner,
		loser = if winner ~= nil then self:_other(winner) else nil,
		reason = reason,
		picks = { [a] = pa, [b] = pb },
		wins = { [a] = self.wins[a], [b] = self.wins[b] },
		matchOver = over,
		matchWinner = matchWinner,
		drawn = drawn,
	}
	table.insert(self.history, result)
	return result
end

-- A player leaves mid-mog: the other wins the mog at once (no cannon is
-- owed for a leaver; the caller decides what to show). Returns the winner, or
-- nil if the mog was already over or `id` is not in it.
function Match:forfeit(id: any): any?
	if not self:_has(id) or self.phase == "over" then
		return nil
	end
	self.phase = "over"
	self.picks = {}
	self.matchWinner = self:_other(id)
	return self.matchWinner
end

-- What `forId` may see mid-read: their own pick and whether the opponent has
-- committed, never the opponent's move. Revealed picks live in the result
-- `resolve` returned.
function Match:view(forId: any)
	assert(self:_has(forId), "not a player in this mog")
	local other = self:_other(forId)
	return {
		phase = self.phase,
		read = self.readsPlayed + 1,
		wins = { [forId] = self.wins[forId], [other] = self.wins[other] },
		mine = if self.picks[forId] then table.clone(self.picks[forId]) else nil,
		opponentCommitted = self.picks[other] ~= nil,
		signatureAvailable = not self.signatureUsed[forId],
		over = self.phase == "over",
		matchWinner = self.matchWinner,
		drawn = self.drawn,
	}
end

-- Hook helper: lower flourish error wins. `errors` maps player id to the
-- deterministic input the caller measured (for example milliseconds off the
-- beat, from a server-side timestamp). Equal or missing values decide nothing.
function MogRules.lowerErrorWins(errors: { [any]: number }): (any) -> any?
	return function(info)
		local a, b = info.players[1], info.players[2]
		local ea, eb = errors[a], errors[b]
		if type(ea) ~= "number" or type(eb) ~= "number" or ea == eb then
			return nil
		end
		return if ea < eb then a else b
	end
end

-- Stunt doubles alive across the server are capped; the launch is skipped
-- (the confetti pop shows instead) when the cap is reached.
function MogRules.canSpawnClone(activeClones: number): boolean
	return activeClones < Config.Mog.MaxClones
end

return MogRules
