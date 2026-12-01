-- The venue's hero claw dips at most once per throttle window (R-0074, slice C: the dip and the gold flash are in clawhall.spec).

return function(t)
	local Rules = t.load("src/shared/VenueWheelRules.luau")
	local Config = t.load("src/shared/Config.luau")
	local min = Config.VenueWheel.MinSeconds

	t.equal("min throttle is 20s", min, 20)
	t.check("the first play dips the claw", Rules.shouldTurn(nil, 100, min))
	t.check("a play 5s later does not", not Rules.shouldTurn(100, 105, min))
	t.check("a play just under the window does not", not Rules.shouldTurn(100, 100 + min - 0.01, min))
	t.check("a play at the window does", Rules.shouldTurn(100, 100 + min, min))

	local turns = 0
	local last = nil
	for _, at in { 0, 5, 10, 19, 21, 26, 41 } do
		if Rules.shouldTurn(last, at, min) then
			turns += 1
			last = at
		end
	end
	t.equal("plays at 0,5,10,19,21,26,41 make 3 dips", turns, 3)
	t.check("the rules no longer carry a wheel angle", Rules.endAngle == nil)
end
