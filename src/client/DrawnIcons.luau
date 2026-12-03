--!nonstrict
-- Icons drawn in code from rounded bars and discs in a button's own colour (card games-ui-overhaul, decision D10: drawn in code
-- now, replaced by uploaded art when it exists). A button carries a real icon and not a text character: some glyphs do not
-- render in the game's fonts. Every icon is one Frame (`size` px square) built on a 20 unit grid; `DrawnIcons.draw` returns it.
-- No emoji, no text, nothing that animates by itself.

-- (its own tiny constructor, like UI.make: this module is required by UIArcade, so it must not require UI)
local function make(className: string, props: { [string]: any }, children: { Instance }?): any
	local instance = Instance.new(className)
	local parent = props.Parent
	for key, value in props do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	if children then
		for _, child in children do
			child.Parent = instance
		end
	end
	instance.Parent = parent
	return instance
end

local DrawnIcons = {}

-- The kinds `draw` knows (a spec lists them, and the screens use only these names).
DrawnIcons.Kinds = {
	"back",
	"list",
	"flag",
	"left",
	"right",
	"up",
	"down",
	"cross",
	"tick",
	"timer",
	"bolt",
	"star",
	"ticket",
	"shield",
	"eyeOff",
	"crown",
	"gauge",
	"aura",
	"play",
	"trophy",
	"fries",
	"corn",
	"pizza",
	"pretzel",
	"cup",
	"swap",
	"lock",
	"stop",
	"diamond",
	"disc",
	"leave",
	"exit",
	"car",
	"stick",
	"gift",
	"flame",
	"spinner",
	"bagel",
	"slush",
	"cola",
	"footprints",
	"pin",
	"emote",
	"hanger",
	"frame",
	"note",
	"heart",
	"claw",
	"skip",
	"gear",
	"speaker",
	"wave",
	"camera",
	"cameraAuto",
	"cameraFull",
	"cameraOff",
	"minus",
	"plus",
	"phone",
	"invite",
	"paw",
}

-- Draws `kind` into `parent`. `color` is the stroke colour (the button's text colour). Unknown kinds draw nothing. `style` is for
-- "tick" only: { outline = Color3 } puts a chunky dark outline round the check (a cartoon sticker, not two bare lines) and
-- { sparkle = true } adds a small four-point sparkle beside it; the outline reaches 1.4 units past the 20 unit square. The snack kinds
-- (fries, corn, pizza, pretzel, cup) take a second colour, `style.accent` (the filling, the sauce, the stripe), and use `color` for the
-- body; with no accent they draw in `color` alone.
function DrawnIcons.draw(parent: Instance?, kind: string, size: number, color: Color3, style: { outline: Color3?, sparkle: boolean?, accent: Color3? }?): Frame
	local icon = make("Frame", { Name = "Icon_" .. kind, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Active = false, Parent = parent })
	-- the bars, rings and discs of one drawn shape lie over each other on purpose; the mark covers only the parts inside the icon, so
	-- something laid over the icon is still found by the overlap audit (card e5454e, verifier V6)
	icon:SetAttribute("IntendedOverlap", "drawn icon: the bars and rings of one shape")
	icon:SetAttribute("IntendedScope", "inside")
	local u = size / 20
	local function bar(name: string, cx: number, cy: number, w: number, h: number, rotation: number?, round: boolean?, tint: Color3?)
		make("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(cx * u, cy * u),
			Size = UDim2.fromOffset(w * u, math.max(2, h * u)),
			Rotation = rotation or 0,
			BackgroundColor3 = tint or color,
			BorderSizePixel = 0,
			Active = false,
			Parent = icon,
		}, { make("UICorner", { CornerRadius = UDim.new(if round == false then 0 else 0.5, 0) }) })
	end
	local function ring(name: string, cx: number, cy: number, diameter: number, thickness: number)
		make("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(cx * u, cy * u),
			Size = UDim2.fromOffset(diameter * u, diameter * u),
			BackgroundTransparency = 1,
			Active = false,
			Parent = icon,
		}, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), make("UIStroke", { Color = color, Thickness = math.max(2, thickness * u) }) })
	end
	if kind == "back" then
		bar("Shaft", 11.5, 10, 14, 3)
		bar("HeadUp", 6.6, 6.6, 9, 3, -45)
		bar("HeadDown", 6.6, 13.4, 9, 3, 45)
	elseif kind == "list" then
		for i, y in { 4.5, 10, 15.5 } do
			bar("Dot" .. i, 3, y, 3, 3)
			bar("Line" .. i, 12.5, y, 11, 3)
		end
	elseif kind == "flag" then
		-- a pole and a pennant (the leave flag)
		bar("Pole", 5, 10, 3, 17)
		bar("Cloth", 12, 6, 11, 7, 0, false)
	elseif kind == "left" or kind == "right" or kind == "up" or kind == "down" then
		-- a chevron: two bars meeting at a point, turned to the direction
		icon.Rotation = ({ right = 0, down = 90, left = 180, up = 270 })[kind]
		bar("ArmUp", 8, 6.6, 9, 3.4, 45)
		bar("ArmDown", 8, 13.4, 9, 3.4, -45)
	elseif kind == "cross" then
		bar("A", 10, 10, 15, 3, 45)
		bar("B", 10, 10, 15, 3, -45)
	elseif kind == "tick" then
		-- a bold check (4.4 units thick, 90% of the square wide) centred on the square: a short arm and a long arm with round ends
		local line = style and style.outline
		if line then
			bar("OutlineShort", 5.6, 12.4, 13.4, 7.2, 45, true, line)
			bar("OutlineLong", 12.3, 9.9, 20.2, 7.2, -46, true, line)
		end
		bar("Short", 5.6, 12.4, 10.6, 4.4, 45)
		bar("Long", 12.3, 9.9, 17.4, 4.4, -46)
		if style and style.sparkle then
			-- a small four-point sparkle up and left of the check's foot
			bar("SparkleTall", 3.4, 3.6, 1.8, 6, 0)
			bar("SparkleWide", 3.4, 3.6, 6, 1.8, 0)
		end
	elseif kind == "timer" then
		ring("Face", 10, 11, 14, 2)
		bar("Hand", 10, 8.6, 2.4, 5, 0)
		bar("Top", 10, 2.4, 6, 2.6)
	elseif kind == "bolt" then
		bar("Upper", 11.5, 5.6, 9, 3.2, -62)
		bar("Lower", 8.5, 14.2, 9, 3.2, -62)
		bar("Bar", 10, 10, 8, 3, 0)
	elseif kind == "ticket" then
		-- a ticket stub turned a little, drawn about the exact centre of its square so it sits in the middle of whatever holds it:
		-- an outlined rounded body, a perforation of three dashes a third of the way in, and two notches punched out of the edges
		local body = make("Frame", {
			Name = "Body",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(17 * u, 11 * u),
			Rotation = -18,
			BackgroundTransparency = 1,
			Active = false,
			Parent = icon,
		}, {
			make("UICorner", { CornerRadius = UDim.new(0, math.max(2, 2.4 * u)) }),
			make("UIStroke", { Color = color, Thickness = math.max(2, 1.9 * u) }),
		})
		for i, y in { 3.2, 5.5, 7.8 } do
			make("Frame", {
				Name = "Dash" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(5.6 * u, y * u),
				Size = UDim2.fromOffset(math.max(2, 1.5 * u), math.max(2, 1.3 * u)),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				Active = false,
				Parent = body,
			})
		end
		for i, x in { 0, 17 } do
			make("Frame", {
				Name = "Notch" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(x * u, 5.5 * u),
				Size = UDim2.fromOffset(3.4 * u, 3.4 * u),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				Active = false,
				Parent = body,
			}, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
		end
	elseif kind == "star" then
		-- a pentagram: five chords, each from one point of a regular pentagon to the point two along
		local points = {}
		for i = 0, 4 do
			local angle = math.rad(-90 + i * 72)
			points[i] = { 10 + math.cos(angle) * 8.6, 10.8 + math.sin(angle) * 8.6 }
		end
		for i = 0, 4 do
			local a, b = points[i], points[(i + 2) % 5]
			local dx, dy = b[1] - a[1], b[2] - a[2]
			bar("Chord" .. i, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, math.sqrt(dx * dx + dy * dy) + 1.5, 2.6, math.deg(math.atan2(dy, dx)))
		end
	elseif kind == "shield" then
		-- a solid heater shield: a square top and a diamond point
		bar("Top", 10, 8, 12, 9, 0, false)
		bar("Point", 10, 12.2, 8.6, 8.6, 45, false)
	elseif kind == "eyeOff" then
		-- an eye (ring and pupil) crossed by a slash
		make("Frame", {
			Name = "Eye",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(10 * u, 10 * u),
			Size = UDim2.fromOffset(17 * u, 9.5 * u),
			BackgroundTransparency = 1,
			Active = false,
			Parent = icon,
		}, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), make("UIStroke", { Color = color, Thickness = math.max(2, 1.9 * u) }) })
		bar("Pupil", 10, 10, 4.2, 4.2)
		bar("Slash", 10, 10, 19, 2.6, -45)
	elseif kind == "crown" then
		-- three pointed peaks on a band: diamonds (squares turned 45 degrees) sitting on the base
		bar("Base", 10, 15, 16, 4.2, 0, false)
		bar("PeakL", 4.6, 9.2, 5.6, 5.6, 45, false)
		bar("PeakM", 10, 8, 7.6, 7.6, 45, false)
		bar("PeakR", 15.4, 9.2, 5.6, 5.6, 45, false)
	elseif kind == "aura" then
		-- a bright four-point sparkle: a tall and a wide bar crossing, two short diagonals, a hub, and a small second sparkle
		bar("Tall", 9, 10, 3.2, 18)
		bar("Wide", 9, 10, 18, 3.2)
		bar("DiagA", 9, 10, 11, 2.4, 45)
		bar("DiagB", 9, 10, 11, 2.4, -45)
		bar("Mini", 16.5, 3.8, 3.4, 3.4, 45, false)
	elseif kind == "play" then
		-- a solid pointer: a block with a diamond for the tip (a right-pointing triangle with a flat back)
		bar("Back", 6.75, 10, 6.5, 13, 0, false)
		bar("Tip", 10, 10, 9.2, 9.2, 45, false)
	elseif kind == "trophy" then
		-- a cup on a stem and a base, with a handle ring at each side
		ring("HandleL", 3.8, 7, 5, 2)
		ring("HandleR", 16.2, 7, 5, 2)
		bar("Cup", 10, 7.5, 10, 9, 0, true)
		bar("Stem", 10, 13.8, 3, 3.6, 0, false)
		bar("Base", 10, 17, 9, 3)
	elseif kind == "fries" then
		-- a carton with sticks standing out of it
		local accent = style and style.accent or color
		for i, x in { 5.5, 8.2, 10.9, 13.6 } do
			bar("Stick" .. i, x, 6.2, 2.4, 9, (i - 2.5) * 6, true, accent)
		end
		bar("Carton", 10, 14.4, 13, 6.8, 0, true)
	elseif kind == "corn" then
		-- a cob: a tall ellipse of kernels with rows between them and a leaf each side (nachos stand in as a corn chip heap)
		local accent = style and style.accent or color
		bar("Cob", 10, 9.2, 7.4, 16, 0, true)
		for i, y in { 5, 8.4, 11.8 } do
			bar("Row" .. i, 10, y, 7.4, 1.6, 0, true, accent)
		end
		bar("LeafL", 6, 15.6, 2.8, 8, -35, true, accent)
		bar("LeafR", 14, 15.6, 2.8, 8, 35, true, accent)
	elseif kind == "pizza" then
		-- a whole pie seen from above: the crust disc, the cheese disc and three pepperoni
		local accent = style and style.accent or color
		bar("Crust", 10, 10, 18, 18, 0, true)
		bar("Cheese", 10, 10, 13.6, 13.6, 0, true, accent)
		for i, at in { { 8, 7.6 }, { 12.4, 9.4 }, { 8.8, 12.8 } } do
			bar("Pepperoni" .. i, at[1], at[2], 3.4, 3.4, 0, true)
		end
	elseif kind == "pretzel" then
		-- a knot: a big ring with two bars crossing it
		ring("Loop", 10, 11, 14, 3)
		bar("CrossA", 10, 10, 15, 2.8, 35)
		bar("CrossB", 10, 10, 15, 2.8, -35)
	elseif kind == "cup" then
		-- a cup with a lid, a stripe and a straw
		local accent = style and style.accent or color
		bar("Straw", 12.8, 3.4, 2, 8, 14, true, accent)
		bar("Lid", 10, 6.4, 13, 2.8, 0, true)
		bar("Cup", 10, 13, 10.4, 11, 0, false)
		bar("Stripe", 10, 13.4, 10.4, 2.8, 0, false, accent)
	elseif kind == "swap" then
		-- two arrows head to tail: one pointing right above, one pointing left below (swap a goal)
		bar("TopShaft", 9.5, 6, 14, 2.8)
		bar("TopHeadA", 14.9, 3.9, 6, 2.8, 45)
		bar("TopHeadB", 14.9, 8.1, 6, 2.8, -45)
		bar("BottomShaft", 10.5, 14, 14, 2.8)
		bar("BottomHeadA", 5.1, 11.9, 6, 2.8, -45)
		bar("BottomHeadB", 5.1, 16.1, 6, 2.8, 45)
	elseif kind == "lock" then
		-- a padlock: a shackle ring over a solid body with a keyhole in the accent colour
		local accent = style and style.accent or color
		ring("Shackle", 10, 7.4, 8.6, 2.6)
		bar("Body", 10, 13.6, 13, 9.6, 0, true)
		bar("Keyhole", 10, 13.6, 2.4, 4, 0, true, accent)
	elseif kind == "stop" then
		-- a stop sign: a regular octagon (four bars through the middle, turned 0, 45, 90 and 135 degrees) with a bar across it
		local accent = style and style.accent or color
		for i, angle in { 0, 45, 90, 135 } do
			bar("Side" .. i, 10, 10, 18, 6.6, angle, false)
		end
		bar("Bar", 10, 10, 11, 4.2, 0, true, accent)
	elseif kind == "diamond" then
		-- a diamond (a square turned 45 degrees): the "you" marker of the clash plates
		bar("Diamond", 10, 10, 12.7, 12.7, 45, false)
	elseif kind == "disc" then
		-- a solid disc: the "them" marker of the clash plates
		bar("Disc", 10, 10, 17, 17, 0, true)
	elseif kind == "leave" then
		-- a door with an arrow going out of it
		bar("Door", 6, 10, 8, 15, 0, false)
		bar("Shaft", 13.6, 10, 9, 2.8)
		bar("HeadUp", 16.4, 7.7, 5, 2.8, 45)
		bar("HeadDown", 16.4, 12.3, 5, 2.8, -45)
	elseif kind == "exit" then
		-- the bumper cars' Exit: an outlined door with a knob and a bold arrow leaving it (the filled "leave" door is the battle's)
		make("Frame", {
			Name = "Door",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(6.4 * u, 10 * u),
			Size = UDim2.fromOffset(8.4 * u, 15 * u),
			BackgroundTransparency = 1,
			Active = false,
			Parent = icon,
		}, { make("UICorner", { CornerRadius = UDim.new(0, math.max(1, 1.2 * u)) }), make("UIStroke", { Color = color, Thickness = math.max(2, 1.9 * u) }) })
		bar("Knob", 8.2, 10, 2.2, 2.2)
		bar("Shaft", 14.6, 10, 8, 2.8)
		bar("HeadUp", 17, 7.6, 5, 2.8, 45)
		bar("HeadDown", 17, 12.4, 5, 2.8, -45)
	elseif kind == "car" then
		-- a bumper car from above: a rounded bumper ring in `color`, the body in `style.accent`, a windscreen and the rear pole
		local accent = style and style.accent or color
		make("Frame", {
			Name = "Bumper",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(10 * u, 10.4 * u),
			Size = UDim2.fromOffset(18 * u, 16 * u),
			BackgroundTransparency = 1,
			Active = false,
			Parent = icon,
		}, { make("UICorner", { CornerRadius = UDim.new(0.45, 0) }), make("UIStroke", { Color = color, Thickness = math.max(2, 3 * u) }) })
		bar("Body", 10, 10.4, 12.6, 10.6, 0, true, accent)
		bar("Screen", 10, 7.6, 6.4, 2.6, 0, true, color)
		bar("Pole", 10, 16.6, 1.8, 4.6, 0, true)
	elseif kind == "stick" then
		-- a thumbstick: a ring with the knob (`style.accent`) in it and four arrow heads round it (each two bars meeting at a point)
		local accent = style and style.accent or color
		ring("Base", 10, 10, 10, 2)
		bar("Knob", 10, 10, 5.4, 5.4, 0, true, accent)
		-- (centre x, centre y, the two arms as { dx, dy, rotation }): up "^", down "v", left "<", right ">"
		local heads = {
			Up = { 10, 2.4, { -1.4, 1, -45 }, { 1.4, 1, 45 } },
			Down = { 10, 17.6, { -1.4, -1, 45 }, { 1.4, -1, -45 } },
			Left = { 2.4, 10, { 1, -1.4, -45 }, { 1, 1.4, 45 } },
			Right = { 17.6, 10, { -1, -1.4, 45 }, { -1, 1.4, -45 } },
		}
		for name, head in heads do
			for i = 3, 4 do
				local arm = head[i]
				bar("Arrow" .. name .. (i - 2), head[1] + arm[1], head[2] + arm[2], 4, 1.9, arm[3])
			end
		end
	elseif kind == "gift" then
		-- a wrapped box: a lid over a body, a ribbon down the middle and a bow of two loops (the ribbon and bow take `style.accent`)
		local accent = style and style.accent or color
		bar("Body", 10, 13.6, 14, 8.6, 0, true)
		bar("Lid", 10, 9, 17, 4.4, 0, true)
		bar("Ribbon", 10, 12.4, 3, 13, 0, false, accent)
		bar("BowL", 7.4, 4.6, 5.4, 2.8, -30, true, accent)
		bar("BowR", 12.6, 4.6, 5.4, 2.8, 30, true, accent)
	elseif kind == "flame" then
		-- a flame: a round belly under a pointed tip, with a smaller core in `style.accent`
		local accent = style and style.accent or color
		bar("Belly", 10, 12.4, 12.8, 12.8, 0, true)
		bar("Tip", 10, 6.4, 8.4, 8.4, 45, false)
		bar("Core", 10, 14.2, 6.4, 6.4, 0, true, accent)
		bar("CoreTip", 10, 11, 3.8, 3.8, 45, false, accent)
	elseif kind == "bagel" then
		-- a pizza bagel bite: a thick ring of dough with a hole, a patch of cheese in `style.accent` and two pepperoni on it
		local accent = style and style.accent or color
		ring("Dough", 10, 10, 15.4, 5.4)
		bar("Cheese", 6.4, 6.2, 4.6, 3.2, -40, true, accent)
		bar("CheeseR", 14.2, 12.8, 4.6, 3.2, -40, true, accent)
		bar("Pepperoni", 13.8, 6.4, 2.8, 2.8, 0, true, accent)
		bar("PepperoniL", 6.2, 13.8, 2.8, 2.8, 0, true, accent)
	elseif kind == "slush" then
		-- a slush cup: a cup under a swirled dome of slush in `style.accent`, with a long bent straw
		local accent = style and style.accent or color
		bar("Straw", 13.4, 3.6, 2, 9, 18, true, accent)
		bar("Dome", 10, 8, 12.4, 8.4, 0, true, accent)
		bar("Cup", 10, 14.2, 10, 8, 0, false)
		bar("Rim", 10, 10.6, 12.4, 2.4, 0, true)
	elseif kind == "cola" then
		-- a can: a body between a top and a bottom rim, a band of `style.accent` round the middle and a ring-pull
		local accent = style and style.accent or color
		bar("Can", 10, 11, 9, 14, 0, false)
		bar("Top", 10, 4.2, 10.4, 2.6, 0, true)
		bar("Bottom", 10, 17.8, 10.4, 2.6, 0, true)
		bar("Band", 10, 11, 9, 5.2, 0, false, accent)
		bar("Pull", 11.8, 2.6, 3.2, 1.8, 0, true)
	elseif kind == "footprints" then
		-- two prints, one up and right of the other: each a sole and three toes
		for i, at in { { 6.4, 12.4 }, { 13.6, 6.4 } } do
			bar("Sole" .. i, at[1], at[2] + 1.4, 5.6, 7.4, 0, true)
			for j, dx in { -1.9, 0, 1.9 } do
				bar("Toe" .. i .. j, at[1] + dx, at[2] - 3.6 + math.abs(dx) * 0.4, 2, 2.2, 0, true)
			end
		end
	elseif kind == "pin" then
		-- a map pin: a round head over a pointed tip, with a hole in `style.accent`
		local accent = style and style.accent or color
		bar("Head", 10, 7.4, 12.4, 12.4, 0, true)
		bar("Tip", 10, 13.4, 8, 8, 45, false)
		bar("Hole", 10, 7.4, 4.6, 4.6, 0, true, accent)
	elseif kind == "emote" then
		-- a smiling face: a disc with two eyes and a mouth in `style.accent`
		local accent = style and style.accent or color
		bar("Face", 10, 10, 17.6, 17.6, 0, true)
		bar("EyeL", 7, 8, 2.6, 3.6, 0, true, accent)
		bar("EyeR", 13, 8, 2.6, 3.6, 0, true, accent)
		bar("Mouth", 10, 13.4, 7.4, 2.6, 0, true, accent)
	elseif kind == "hanger" then
		-- a clothes hanger: a hook on a short neck over two sloping arms and a bar
		ring("Hook", 10, 4.2, 4.6, 2)
		bar("Neck", 10, 7.2, 2.6, 3)
		bar("ArmL", 6.3, 11.4, 11, 2.6, -47)
		bar("ArmR", 13.7, 11.4, 11, 2.6, 47)
		bar("Rail", 10, 16.6, 16.4, 2.8)
	elseif kind == "frame" then
		-- a picture frame: four bars round a picture of a hill and a sun in `style.accent`
		local accent = style and style.accent or color
		bar("Top", 10, 3.4, 17.6, 2.8)
		bar("Bottom", 10, 16.6, 17.6, 2.8)
		bar("Left", 2.7, 10, 2.8, 15.4)
		bar("Right", 17.3, 10, 2.8, 15.4)
		bar("Hill", 8, 14, 5.6, 5.6, 45, false, accent)
		bar("Sun", 13.6, 7.6, 3.4, 3.4, 0, true, accent)
	elseif kind == "note" then
		-- a music note: a round head, a tall stem and a flag
		bar("Head", 7, 15, 6.6, 5.2, -20, true)
		bar("Stem", 9.8, 8.6, 2.4, 12.4, 0, false)
		bar("Flag", 13.2, 5, 6.6, 2.8, 35, true)
	elseif kind == "heart" then
		-- two round lobes over a point (a square turned 45 degrees)
		bar("LobeL", 6.6, 7.2, 8.4, 8.4, 0, true)
		bar("LobeR", 13.4, 7.2, 8.4, 8.4, 0, true)
		bar("Point", 10, 11.4, 11.6, 11.6, 45, false)
	elseif kind == "spinner" then
		-- eight dots round a circle, each a little smaller than the one before it (a loading mark; it does not turn by itself)
		for i = 0, 7 do
			local angle = math.rad(i * 45 - 90)
			local d = 4 - i * 0.25
			bar("Dot" .. i, 10 + math.cos(angle) * 7, 10 + math.sin(angle) * 7, d, d, 0, true)
		end
	elseif kind == "paw" then
		-- a paw (a Pet; card 503, AC26): a wide pad and four toes, the outer two lower and turned out
		bar("Pad", 10, 13.8, 10.8, 8.8, 0, true)
		bar("ToeL", 3.6, 9, 4.4, 5.4, -20, true)
		bar("ToeML", 7.4, 4.6, 4.6, 5.8, -8, true)
		bar("ToeMR", 12.6, 4.6, 4.6, 5.8, 8, true)
		bar("ToeR", 16.4, 9, 4.4, 5.4, 20, true)
	elseif kind == "claw" then
		-- a prize claw (R-0074): a cable, a hub, a centre prong and, each side, an arm, a bow and a hook; the capsule it grips (`style.accent`)
		-- sits between the prongs
		local accent = style and style.accent or color
		bar("Cable", 10, 2.6, 2.2, 5.2)
		bar("Hub", 10, 6, 8, 3.2)
		bar("Capsule", 10, 14.6, 5.8, 5.8, 0, true, accent)
		for _, side in { -1, 1 } do
			local name = if side < 0 then "L" else "R"
			bar("Arm" .. name, 10 + side * 5, 9.6, 6.4, 2.2, side * -112)
			bar("Bow" .. name, 10 + side * 5.6, 13.8, 4, 2.2, side * -70)
			bar("Hook" .. name, 10 + side * 3.6, 17, 3.6, 2.2, side * 20)
		end
		bar("Prong", 10, 10, 2.2, 3.4)
	elseif kind == "skip" then
		-- two chevrons pointing right (jump to the card)
		for i, x in { 6, 12 } do
			bar("ArmUp" .. i, x, 6.8, 7, 3.2, 52)
			bar("ArmDown" .. i, x, 13.2, 7, 3.2, -52)
		end
	elseif kind == "gauge" then
		-- a dial with a needle (a daily maximum)
		ring("Dial", 10, 11, 16, 2.2)
		bar("Needle", 11.6, 9, 2.4, 7, 40)
		bar("Hub", 10, 11, 3.4, 3.4)
	elseif kind == "gear" then
		-- a cog (the settings panel, R-0083): eight square teeth round a thick ring with an open centre
		for i = 0, 7 do
			local angle = i * 45
			local r = math.rad(angle)
			bar("Tooth" .. i, 10 + math.cos(r) * 7.4, 10 + math.sin(r) * 7.4, 4.2, 4.2, angle, false)
		end
		ring("Ring", 10, 10, 12.4, 3.6)
	elseif kind == "speaker" then
		-- a loudspeaker (the Effects volume): a box, a cone and two sound bars
		bar("Box", 4.6, 10, 4.6, 7, 0, false)
		bar("ConeTop", 8.6, 6.6, 6.6, 3.2, -50)
		bar("ConeBottom", 8.6, 13.4, 6.6, 3.2, 50)
		bar("Cone", 9.6, 10, 3.2, 10, 0, false)
		bar("WaveNear", 14.2, 10, 2.6, 7.4)
		bar("WaveFar", 17.6, 10, 2.6, 12)
	elseif kind == "wave" then
		-- three rolling waves, one over the other (the Ambience volume)
		for i, y in { 5, 10, 15 } do
			bar("RiseA" .. i, 4.4, y, 6.4, 3, -30)
			bar("FallA" .. i, 10, y, 6.4, 3, 30)
			bar("RiseB" .. i, 15.6, y, 6.4, 3, -30)
		end
	elseif kind == "camera" or kind == "cameraAuto" or kind == "cameraFull" or kind == "cameraOff" then
		-- a camera: a solid body with a top bump and a lens in the accent colour. Auto adds a small ring (it chooses by itself), Full adds
		-- two motion lines (it swoops), Off adds a slash (no camera moves). "camera" alone is the still camera (Calm).
		local accent = style and style.accent or color
		local motion = kind == "cameraFull"
		local cx = if motion then 11.6 else 10
		bar("Body", cx, 11.6, 15, 11, 0, true)
		bar("Bump", cx - 2.4, 5.6, 6, 3.4, 0, false)
		bar("OutlineLens", cx, 11.4, 5.6, 5.6, 0, true, accent) -- "Outline" keeps the accent when UI.tintIcon recolours the icon
		if motion then
			bar("LineTop", 1.8, 8.4, 3.4, 2.4)
			bar("LineBottom", 1.8, 14.4, 3.4, 2.4)
		elseif kind == "cameraAuto" then
			ring("Auto", 16.4, 4.2, 6, 2)
		elseif kind == "cameraOff" then
			bar("Slash", 10, 10, 22, 3, 45)
		end
	elseif kind == "minus" then
		bar("Bar", 10, 10, 15, 4.4)
	elseif kind == "plus" then
		bar("Across", 10, 10, 15, 4.4)
		bar("Down", 10, 10, 4.4, 15)
	elseif kind == "phone" then
		-- a phone that buzzes (Vibration): an outlined body with a screen dot, and a short buzz line each side
		make("Frame", {
			Name = "Body",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(10 * u, 10 * u),
			Size = UDim2.fromOffset(8 * u, 15 * u),
			BackgroundTransparency = 1,
			Active = false,
			Parent = icon,
		}, {
			make("UICorner", { CornerRadius = UDim.new(0, math.max(2, 2 * u)) }),
			make("UIStroke", { Color = color, Thickness = math.max(2, 2.2 * u) }),
		})
		bar("Button", 10, 15, 2.4, 2.4, 0, true)
		bar("BuzzL", 2.6, 10, 2.4, 7)
		bar("BuzzR", 17.4, 10, 2.4, 7)
	elseif kind == "invite" then
		-- Invite (R-0082): a head and shoulders with a bold plus at the upper right (add someone)
		bar("Head", 7.6, 6.4, 7.4, 7.4, 0, true)
		bar("Shoulders", 7.6, 15.2, 13.4, 7, 0, true)
		bar("Across", 15.8, 6.8, 7.6, 3.6)
		bar("Down", 15.8, 6.8, 3.6, 7.6)
	end
	return icon
end

return DrawnIcons
