-- Wheel drawing geometry: wedges tile the circle with no overlap and no gap.

return function(t)
	local WheelArt = t.load("src/shared/WheelArt.luau")

	for _, n in { 4, 8, 12 } do
		local wedges = WheelArt.wedges(n)
		t.equal(("%d wedges"):format(n), #wedges, n)
		local total = 0
		local contiguous = true
		for i, w in wedges do
			total += w.to - w.from
			if i > 1 and math.abs(w.from - wedges[i - 1].to) > 1e-9 then
				contiguous = false
			end
		end
		t.check(("%d wedges sum to 360"):format(n), math.abs(total - 360) < 1e-9)
		t.check(("%d wedges touch edge to edge"):format(n), contiguous)
		t.check(("%d wedges are under 180 degrees"):format(n), wedges[1].to - wedges[1].from <= 180)
	end

	do
		local wedge = WheelArt.wedges(8)[2]
		local angles = WheelArt.slivers(wedge, 12)
		t.equal("12 slivers", #angles, 12)
		t.check("slivers stay inside the wedge", angles[1] > wedge.from and angles[12] < wedge.to)
		t.check("slivers are evenly spaced", math.abs((angles[2] - angles[1]) - (wedge.to - wedge.from) / 12) < 1e-9)
	end

	t.equal("wedge 1 is centred on the pointer", WheelArt.wedges(8)[1].center, 0)
	t.equal("landing on wedge 3 after 5 turns", WheelArt.landing(8, 3, 5), 1800 - 90)
end
