--!nonstrict
-- Session lock rules: one server holds a player's save at a time. The lock
-- is the `session` field of the stored profile, refreshed by every autosave.
-- Pure, so Lune can test it. DataService applies it inside UpdateAsync.

local Config = require(game.ReplicatedStorage.Shared.Config)

local SessionLock = {}

export type Session = { id: string, job: string, t: number }
export type Decision = "free" | "mine" | "stale" | "held"

local function sessionOf(stored: any): any?
	if type(stored) ~= "table" or type(stored.session) ~= "table" or type(stored.session.id) ~= "string" then
		return nil
	end
	return stored.session
end

-- What a server with session id `myId` may do with a stored value:
--   free   nobody holds it
--   mine   this session already holds it
--   stale  another server's lock is older than LockStaleSeconds (or that
--          far in the future), so it can be taken over
--   held   another server holds it
function SessionLock.decide(stored: any, myId: string, now: number): Decision
	local session = sessionOf(stored)
	if not session then
		return "free"
	end
	if session.id == myId then
		return "mine"
	end
	local t = session.t
	if type(t) ~= "number" or math.abs(now - t) >= Config.Data.LockStaleSeconds then
		return "stale"
	end
	return "held"
end

function SessionLock.claim(myId: string, jobId: string, now: number): Session
	return { id = myId, job = jobId, t = now }
end

-- A save may only be written while the stored value is still locked by us.
function SessionLock.canSave(stored: any, myId: string): boolean
	local session = sessionOf(stored)
	return session ~= nil and session.id == myId
end

function SessionLock.release(data: { [string]: any })
	data.session = nil
end

return SessionLock
