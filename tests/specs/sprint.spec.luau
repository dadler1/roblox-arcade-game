-- Sprint (client/Sprint): the Sprint action is bound while you walk and taken away for a mog's cutscene.
-- ContextActionService prints "could not find the function passed in, doing nothing." whenever GetButton, SetTitle
-- or SetPosition name an action that is not bound; the rehearsal's console audit caught it twice per mog start
-- (the character events kept calling apply() while the action was unbound). The fake service below counts those
-- calls, so this spec fails the moment Sprint touches an unbound action again.

local function signal()
	local handlers = {}
	return {
		Connect = function(_, fn)
			table.insert(handlers, fn)
			return { Disconnect = function() end }
		end,
		fire = function(...)
			for _, fn in handlers do
				fn(...)
			end
		end,
	}
end

return function(t)
	local bound: { [string]: boolean } = {}
	local counts = { binds = 0, unbinds = 0, unboundCalls = 0 }
	local fakeCas = {
		BindAction = function(_, name)
			bound[name] = true
			counts.binds += 1
		end,
		UnbindAction = function(_, name)
			bound[name] = nil
			counts.unbinds += 1
		end,
		GetButton = function(_, name)
			if not bound[name] then
				counts.unboundCalls += 1
			end
			return nil
		end,
		SetTitle = function(_, name)
			if not bound[name] then
				counts.unboundCalls += 1
			end
		end,
		SetPosition = function(_, name)
			if not bound[name] then
				counts.unboundCalls += 1
			end
		end,
	}

	local humanoid = { Sit = false, WalkSpeed = 0 }
	local sitChanged, inGameChanged, perkChanged, characterAdded = signal(), signal(), signal(), signal()
	humanoid.GetPropertyChangedSignal = function()
		return sitChanged
	end
	local character = {
		FindFirstChildOfClass = function()
			return humanoid
		end,
		WaitForChild = function()
			return humanoid
		end,
	}
	local attributes = { InGame = false }
	local player
	player = {
		Character = character,
		CharacterAdded = characterAdded,
		GetAttribute = function(_, name)
			return attributes[name]
		end,
		GetAttributeChangedSignal = function(_, name)
			return if name == "InGame" then inGameChanged else perkChanged
		end,
		WaitForChild = function()
			return {}
		end,
	}

	t.loader.install({
		services = {
			ContextActionService = fakeCas,
			Players = { LocalPlayer = player },
			UserInputService = { TouchEnabled = false },
		},
		game = {},
		env = {
			task = {
				spawn = function(fn, ...)
					fn(...)
				end,
				wait = function()
					return 0
				end,
				cancel = function() end,
			},
		},
	})
	local Sprint = t.load("src/client/Sprint.luau")
	local Config = t.load("src/shared/Config.luau")

	Sprint.start()
	t.check("start binds the Sprint action once", bound.Sprint == true and counts.binds == 1)
	t.equal("walking speed is the normal one", humanoid.WalkSpeed, Config.Movement.WalkSpeed)
	t.equal("no call named an unbound action while it was bound", counts.unboundCalls, 0)

	-- A mog's cutscene takes the action away; the character keeps changing underneath it.
	Sprint.setSuspended(true)
	t.check("suspending unbinds it", bound.Sprint == nil and counts.unbinds == 1)
	inGameChanged.fire()
	sitChanged.fire()
	perkChanged.fire()
	characterAdded.fire(character)
	Sprint.setSuspended(true)
	t.equal("nothing touched the unbound action (no engine warning)", counts.unboundCalls, 0)
	t.equal("suspending twice unbinds once", counts.unbinds, 1)

	-- The cutscene ends.
	Sprint.setSuspended(false)
	t.check("resuming binds it again", bound.Sprint == true and counts.binds == 2)
	Sprint.setSuspended(false)
	t.equal("resuming twice binds once", counts.binds, 2)
	inGameChanged.fire()
	t.equal("and no call named an unbound action at any point", counts.unboundCalls, 0)

	t.loader.uninstall()
end
