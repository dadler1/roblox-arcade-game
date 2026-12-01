--!nonstrict
-- Brings the hair a HumanoidDescription put on a rig down to a head-width limit (card npc-real-looks, R-0072, AC 7: the hat rule, at most
-- 1.15 head widths). Roblox scales a worn accessory by the humanoid's scales, but a hair mesh made for a normal head can still be much
-- wider than a small head. Smaller hair is left alone. Instances only, no game state, so RegularService and the Studio check share it.

local HairFit = {}

-- The widest footprint of `item` in the head's own axes (a rig turned in the world is not measured wider than it is), or nil without parts.
function HairFit.footprint(item: Instance, head: BasePart): number?
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = -lo
	for _, d in item:GetDescendants() do
		if d:IsA("BasePart") then
			local half = d.Size / 2
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local p = head.CFrame:PointToObjectSpace(d.CFrame * Vector3.new(sx * half.X, 0, sz * half.Z))
					lo = lo:Min(p)
					hi = hi:Max(p)
				end
			end
		end
	end
	if lo.X == math.huge then
		return nil
	end
	return math.max(hi.X - lo.X, hi.Z - lo.Z)
end

-- The hair accessory of a rig, or nil.
function HairFit.find(model: Model): Accessory?
	for _, child in model:GetChildren() do
		if child:IsA("Accessory") and child.AccessoryType == Enum.AccessoryType.Hair then
			return child
		end
	end
	return nil
end

-- The hair's footprint divided by the head's width, or nil when the rig has no hair.
function HairFit.ratio(model: Model): number?
	local head = model:FindFirstChild("Head")
	local hair = HairFit.find(model)
	if not hair or not head or not head:IsA("BasePart") then
		return nil
	end
	local width = HairFit.footprint(hair, head)
	return if width then width / math.max(head.Size.X, head.Size.Z) else nil
end

-- Scales the hair down to `maxRatio` head widths (a Model:ScaleTo on a holder, as CosmeticService does for a hat) and fits it to the head
-- again (seated on its head attachment). Returns the ratio after fitting, or nil when the rig has no hair.
function HairFit.fit(model: Model, maxRatio: number): number?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local hair = HairFit.find(model)
	local ratio = HairFit.ratio(model)
	if not humanoid or not hair or not ratio then
		return nil
	end
	if ratio <= maxRatio then
		return ratio
	end
	hair.Parent = nil
	local handle = hair:FindFirstChild("Handle")
	local weld = handle and handle:FindFirstChild("AccessoryWeld")
	if weld then
		weld:Destroy()
	end
	local holder = Instance.new("Model")
	hair.Parent = holder
	holder:ScaleTo(maxRatio / ratio)
	hair.Parent = nil
	holder:Destroy()
	humanoid:AddAccessory(hair)
	-- The hair sits on its head attachment through a RigidConstraint (or a weld); both only act once physics runs, so seat the handle now.
	local head = model:FindFirstChild("Head")
	if head and handle then
		for _, att in handle:GetChildren() do
			local headAtt = att:IsA("Attachment") and head:FindFirstChild(att.Name)
			if headAtt and headAtt:IsA("Attachment") then
				handle.CFrame = head.CFrame * headAtt.CFrame * att.CFrame:Inverse()
				break
			end
		end
	end
	return maxRatio
end

return HairFit
