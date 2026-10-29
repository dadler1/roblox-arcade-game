-- Bagel Tennis and Brick Buddies physics, Brick Buddies level ramp and
-- special bricks.

return function(t)
	local V2 = t.Vector2
	local Volley = t.load("src/shared/Sim/Volley.luau")
	local Bricks = t.load("src/shared/Sim/Bricks.luau")
	local BrickGame = t.load("src/server/Games/BrickBuddies.luau")

	-- Bagel Tennis
	do
		local bounces = {}
		local ball = { pos = V2.new(20, 50), vel = V2.new(-70, 0), speed = 70 }
		local scored = Volley.advance(ball, 0.5, { 50, 50 }, function(kind)
			table.insert(bounces, kind)
		end)
		t.check("ball bounces off the paddle", scored == nil and ball.vel.X > 0)
		t.check("each return speeds the ball up", ball.speed > 70)
		t.equal("bounce reported to the client", bounces[1], "paddle")
		local miss = { pos = V2.new(20, 50), vel = V2.new(-70, 0), speed = 70 }
		t.equal("a miss scores for the other player", Volley.advance(miss, 1, { 90, 50 }), 2)
	end

	-- Brick Buddies level ramp
	do
		local one, five = Bricks.layoutFor(1), Bricks.layoutFor(5)
		t.check("level 1 is a few big bricks", one.cols * one.rows <= 8 and one.brickH > five.brickH)
		t.check("level 5 is the full 10x6 grid", five.cols == 10 and five.rows == 6)
		t.check("later levels reuse the last layout", Bricks.layoutFor(9).cols == 10)
	end

	-- Special bricks on the server
	local function fresh()
		local g = BrickGame.new({ send = function() end, frame = function() end, finish = function() end })
		g:newLevel()
		return g
	end
	do
		local counts = { 0, 0, 0 }
		for _ = 1, 40 do
			local g = fresh()
			local n = 0
			for _, v in g.bricks do
				if v >= 2 then
					n += 1
				end
			end
			counts[math.min(n, 3)] += 1
		end
		t.equal("every level has 1-2 special bricks", counts[3], 0)
	end
	do
		local g = fresh()
		g.bricks[1] = Bricks.MULTI
		g.balls[1].vel = V2.new(0, -75)
		g:onBrickHit(g.balls[1], 1)
		t.equal("Multi-Ball makes 3 balls", #g.balls, 3)
	end
	do
		local g = fresh()
		g.level = 5
		g:newLevel()
		for i = 1, #g.bricks do
			g.bricks[i] = Bricks.NORMAL
		end
		g.remaining = #g.bricks
		g.balls[1].charged = true
		g:onBrickHit(g.balls[1], 35) -- row 4, col 5 of 10x6: all neighbours exist
		t.equal("a charged hit breaks a 3x3 block", #g.bricks - g.remaining, 9)
		t.check("the charge is used up", not g.balls[1].charged)
	end
	do
		local finished = false
		local g = BrickGame.new({
			send = function() end,
			frame = function() end,
			finish = function()
				finished = true
			end,
		})
		g:newLevel()
		g.launchAt = 0
		g.balls = {}
		g:addBall(V2.new(80, 200), V2.new(0, 50))
		g:addBall(V2.new(80, 60), V2.new(0, -50))
		g:simulate(0.05)
		t.check("losing one of two balls keeps playing", #g.balls == 1 and not finished)
		g.balls[1].pos = V2.new(80, 200)
		g.balls[1].vel = V2.new(0, 50)
		g:simulate(0.05)
		t.check("losing the last ball ends the game", finished)
	end
end
