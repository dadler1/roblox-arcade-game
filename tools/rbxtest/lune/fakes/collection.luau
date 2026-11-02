--!nonstrict
-- FakeCollectionService: tags with the add/remove signals.
--
--   AddTag / RemoveTag / HasTag / GetTags / GetTagged(tag)
--   GetInstanceAddedSignal(tag) fires for every instance given the tag afterwards
--   GetInstanceRemovedSignal(tag) fires when the tag is removed or the instance is destroyed
--
-- Known differences from the engine:
--  * Only AddTag raises "instance added". The engine also reports a tagged instance when it is
--    parented into the data model, and GetTagged only lists instances inside it. Here GetTagged
--    lists every tagged, non-destroyed instance wherever it is (a tagged instance with no parent
--    still counts), and a tag added before parenting fires the signal at AddTag time.
--  * Tags are not copied by Clone unless the instance factory has this service attached (the
--    scenario does that).

local Signal = require("./signal")

local FakeCollection = {}
FakeCollection.__index = FakeCollection

function FakeCollection.new(scheduler, instances)
	return setmetatable({
		_scheduler = scheduler,
		_instances = instances,
		_tags = setmetatable({}, { __mode = "k" }), -- instance -> { tag = true }
		_byTag = {}, -- tag -> ordered list of instances
		_added = {},
		_removed = {},
	}, FakeCollection)
end

local function signalFor(self, map, tag: string)
	local sig = map[tag]
	if not sig then
		sig = Signal.new(self._scheduler, tag)
		map[tag] = sig
	end
	return sig
end

function FakeCollection:AddTag(instance, tag: string)
	local set = self._tags[instance]
	if not set then
		set = {}
		self._tags[instance] = set
	end
	if set[tag] then
		return
	end
	set[tag] = true
	local list = self._byTag[tag]
	if not list then
		list = {}
		self._byTag[tag] = list
	end
	table.insert(list, instance)
	if self._added[tag] then
		self._added[tag]:Fire(instance)
	end
	-- Destroying an instance removes its tags.
	if self._instances and not set.__watching then
		set.__watching = true
		self._instances.signalOf(instance, "Destroying"):Connect(function()
			for t in table.clone(set) do
				if t ~= "__watching" then
					self:RemoveTag(instance, t)
				end
			end
		end)
	end
end

function FakeCollection:RemoveTag(instance, tag: string)
	local set = self._tags[instance]
	if not set or not set[tag] then
		return
	end
	set[tag] = nil
	local list = self._byTag[tag]
	local at = list and table.find(list, instance)
	if at then
		table.remove(list, at)
	end
	if self._removed[tag] then
		self._removed[tag]:Fire(instance)
	end
end

function FakeCollection:HasTag(instance, tag: string): boolean
	local set = self._tags[instance]
	return set ~= nil and set[tag] == true
end

function FakeCollection:GetTags(instance)
	local out = {}
	for tag in self._tags[instance] or {} do
		if tag ~= "__watching" then
			table.insert(out, tag)
		end
	end
	table.sort(out)
	return out
end

function FakeCollection:GetTagged(tag: string)
	return table.clone(self._byTag[tag] or {})
end

function FakeCollection:GetInstanceAddedSignal(tag: string)
	return signalFor(self, self._added, tag)
end

function FakeCollection:GetInstanceRemovedSignal(tag: string)
	return signalFor(self, self._removed, tag)
end

return FakeCollection
