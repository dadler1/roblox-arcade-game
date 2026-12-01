--!nonstrict
-- Cosmetic perks, as pure rules (card cosmetic-perks). Which kinds the worn pet, hat and back item give,
-- where each works, and what the player's situation allows. No Instances, so Lune tests it.
-- Perks never touch a score, a payout, a wheel's odds or a match: nothing under Sim/ or Rules/ reads this.

local Config = require(script.Parent.Config)

local PerkRules = {}

-- The player's situation, worst first: a tournament entrant, a mog, any game, a seat, else the hub.
-- state: { tournament: boolean?, mog: boolean?, inGame: boolean?, seated: boolean?, mode: string? }
-- `mode` ("solo", "versus", "coop", "race") refines a game; without it a game is just "game".
function PerkRules.contextFor(state: any): string
	if state == nil then
		return "off"
	end
	if state.tournament then
		return "tournament"
	elseif state.mog then
		return "mog"
	elseif state.inGame then
		local mode = state.mode
		if mode == "solo" or mode == "versus" or mode == "coop" or mode == "race" then
			return mode
		end
		return "game"
	elseif state.seated then
		return "seated"
	end
	return "hub"
end

local function neverIn(context: string): boolean
	return table.find(Config.Perks.NeverContexts, context) ~= nil
end

-- The kinds an item list gives, each once, in rack order. items: Catalog items (any may be nil). A retired item (R-0070: every
-- non-pet) gives no perk, so only the pets' perks still work.
-- Returns { { kind = string, slot = string, item = string }, ... }.
function PerkRules.worn(items: { any }): { any }
	local found = {}
	for _, item in items do
		local kind = item and item.perk
		local live = item ~= nil and item.retired ~= true and (item.kind == "Pet" or item.kind == "Hat" or item.kind == "Back")
		if kind ~= nil and live and Config.Perks.Kinds[kind] ~= nil then
			if found[kind] == nil then
				found[kind] = { kind = kind, slot = item.kind, item = item.id }
			end
		end
	end
	local out = {}
	for _, kind in Config.Perks.Order do
		if found[kind] then
			table.insert(out, found[kind])
		end
	end
	return out
end

-- Whether a kind works in a context: the kind is on, the context is one it lists, and it is not a never-context.
function PerkRules.allowed(kind: string, context: string): boolean
	local def = Config.Perks.Kinds[kind]
	if def == nil or not def.enabled or neverIn(context) then
		return false
	end
	return table.find(def.contexts, context) ~= nil
end

-- Every worn kind and its value for a context, as { [kind] = value }. Values are capped by Config.
function PerkRules.effective(items: { any }, context: string): { [string]: number }
	local out = {}
	for _, entry in PerkRules.worn(items) do
		if PerkRules.allowed(entry.kind, context) then
			local value = Config.Perks.Kinds[entry.kind].value
			if entry.kind == "walk" then
				value = math.min(value, Config.Perks.WalkCap)
			end
			out[entry.kind] = value
		end
	end
	return out
end

-- Worn kinds that are on right now and the ones paused, with why. Disabled kinds (their card isn't built) are in neither.
function PerkRules.status(items: { any }, context: string): { on: { string }, paused: { { kind: string, reason: string } } }
	local on, paused = {}, {}
	for _, entry in PerkRules.worn(items) do
		local def = Config.Perks.Kinds[entry.kind]
		if def.enabled then
			if PerkRules.allowed(entry.kind, context) then
				table.insert(on, entry.kind)
			else
				table.insert(paused, { kind = entry.kind, reason = Config.Perks.OffReasons[context] or Config.Perks.OffReasons.off })
			end
		end
	end
	return { on = on, paused = paused }
end

-- The walk and sprint speed multiplier for a context (1 when no walk perk is on).
function PerkRules.walkMultiplier(items: { any }, context: string): number
	local value = PerkRules.effective(items, context).walk
	return 1 + (value or 0)
end

-- The share of a prize reveal's length that stays: fastReveal's value in the hub, else 1 (the client applies it
-- to the wheel's spin, Perks.revealFactor).
function PerkRules.revealFactor(items: { any }, context: string): number
	return PerkRules.effective(items, context).fastReveal or 1
end

-- The text a player sees for a kind: "short" (hold label, rack line), "line" (reveal), "toast".
function PerkRules.copy(kind: string): { short: string, line: string, toast: string }?
	local def = Config.Perks.Kinds[kind]
	if def == nil then
		return nil
	end
	return { short = def.short, line = def.line, toast = def.toast }
end

-- Checks Config.Perks, for the spec and for any code that changes it. Returns a list of problems (empty when fine).
function PerkRules.configProblems(): { string }
	local problems = {}
	local P = Config.Perks
	local known = {}
	for _, context in P.Contexts do
		known[context] = true
	end
	for _, context in P.NeverContexts do
		if not known[context] then
			table.insert(problems, "never-context " .. context .. " is not a context")
		end
	end
	local ordered = {}
	for _, kind in P.Order do
		ordered[kind] = true
		if P.Kinds[kind] == nil then
			table.insert(problems, "Order lists " .. kind .. " with no Kinds entry")
		end
	end
	for kind, def in P.Kinds do
		if not ordered[kind] then
			table.insert(problems, kind .. " is missing from Order")
		end
		for _, context in def.contexts do
			if not known[context] then
				table.insert(problems, kind .. " lists unknown context " .. context)
			elseif neverIn(context) then
				table.insert(problems, kind .. " works in never-context " .. context)
			end
		end
		for _, field in { "short", "line", "toast" } do
			local text = def[field]
			if type(text) ~= "string" or text == "" then
				table.insert(problems, kind .. " has no " .. field)
			else
				local lower = " " .. text:lower() .. " "
				for _, word in P.BannedWords do
					if lower:find("[^%a]" .. word .. "[^%a]") then
						table.insert(problems, kind .. " " .. field .. " uses the banned word '" .. word .. "'")
					end
				end
			end
		end
		local words = 0
		for _ in (def.toast or ""):gmatch("%S+") do
			words += 1
		end
		if words > 6 then
			table.insert(problems, kind .. " toast is longer than 6 words")
		end
		if type(def.value) ~= "number" or def.value <= 0 then
			table.insert(problems, kind .. " has no positive value")
		end
	end
	if P.Kinds.walk and P.Kinds.walk.value > P.WalkCap then
		table.insert(problems, "walk is above WalkCap")
	end
	return problems
end

return PerkRules
