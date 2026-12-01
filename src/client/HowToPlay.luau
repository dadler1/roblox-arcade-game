--!nonstrict
-- Short guides for each game, shown from the How to Play menu. Ticket lines
-- are built from Config so they stay right when payouts are tuned.

local Config = require(game.ReplicatedStorage.Shared.Config)

local P = Config.Payouts
local POOL = P.ArcadePool -- Snake, Snack Drop, Basket Toss, Run and Escape and Racers practice share POOL.Daily tickets a day

local function boardPay(gameType: string): string
	local pay = (P :: any)[gameType]
	return ("Win: %d tickets. Win by forfeit: %d. Draw: %d each. Up to %d tickets a day from matches with other players."):format(
		pay.win,
		pay.forfeitWin,
		pay.draw,
		P.VersusDailyCap
	)
end

export type Guide = {
	gameType: string,
	art: { sheet: string, sprite: string }, -- the cabinet's own sprite (GameAssets), on the How to Play tile's plate (ticket ui-art-and-content)
	icon: string, -- a DrawnIcons kind, drawn instead when the sheet is not uploaded: a tile never has a blank plate
	players: string, -- the tile's second line: "2 players"
	where: string,
	goal: string,
	steps: { string },
	win: string,
	controls: string,
	tickets: string,
}

local guides: { Guide } = {
	{
		gameType = "Checkers",
		art = { sheet = "boards", sprite = "manRed" },
		icon = "crown",
		players = "2 players",
		where = "Café · 2 players",
		goal = "Capture all of your opponent's pieces, or leave them with no moves.",
		steps = {
			"Pieces move one square diagonally forward.",
			"Jump over an enemy piece to capture it. Capturing is optional.",
			"After a capture, you can keep jumping with the same piece, or press End turn.",
			"Reach the far row to become a king, which moves forwards and backwards.",
		},
		win = "Your opponent has no pieces or no legal moves. 40 turns with no capture or crowning is a draw.",
		controls = "Tap one of your glowing pieces, then a green square.",
		tickets = boardPay("Checkers"),
	},
	{
		gameType = "Mancala",
		art = { sheet = "boards", sprite = "stoneCoral" },
		icon = "star",
		players = "2 players",
		where = "Café · 2 players",
		goal = "Collect more stones in your store (the big pit on your right) than your opponent.",
		steps = {
			"Pick one of your pits on the bottom row. Its stones are dropped one by one to the right.",
			"Stones go into your store too, then continue along your opponent's row.",
			"Last stone lands in your store? Take another turn.",
			"Last stone lands in an empty pit on your side? Capture it and the stones opposite.",
		},
		win = "When it's your turn and your row is empty, the game ends and your opponent keeps what's left on their side. Most stones in the store wins.",
		controls = "Tap a highlighted pit on your row.",
		tickets = boardPay("Mancala"),
	},
	{
		gameType = "FourInRow",
		art = { sheet = "boards", sprite = "discBlue" },
		icon = "shield",
		players = "2 players",
		where = "Café · 2 players",
		goal = "Line up four of your discs.",
		steps = {
			"Take turns dropping a disc into one of the 7 columns.",
			"Discs fall to the lowest open slot.",
			"Block your opponent when they have three in a line.",
		},
		win = "Four in a row across, up and down, or diagonally. A full board is a draw.",
		controls = "Tap a column.",
		tickets = boardPay("FourInRow"),
	},
	{
		gameType = "Snake",
		art = { sheet = "snake", sprite = "head" },
		icon = "bolt",
		players = "1 player",
		where = "Arcade · 1 player",
		goal = "Eat as much fruit as you can.",
		steps = {
			"The snake keeps moving; you choose which way it turns.",
			"Each fruit makes the snake longer.",
			"Every few fruit, it speeds up.",
		},
		win = "There's no winning, just a high score. The game ends if you hit a wall or your own tail.",
		controls = "Arrow keys or WASD. On touch screens, swipe.",
		tickets = ("1 ticket per %d fruit. Full rate for the first %d tickets a day, then half."):format(P.Snake.fruitPerTicket, POOL.Share.Snake),
	},
	{
		gameType = "SpellVolley",
		art = { sheet = "balls", sprite = "bagel" },
		icon = "timer",
		players = "2 players",
		where = "Arcade air hockey tables · sit at both ends · 2 players",
		goal = "Get the bagel past your opponent's paddle.",
		steps = {
			"Move your paddle up and down to hit the bagel back.",
			"Where it hits your paddle changes the angle it flies off.",
			"The bagel speeds up with every return.",
		},
		win = ("First to %d points wins."):format(Config.SpellVolley.PointsToWin),
		controls = "W/S or arrow keys, or drag on the court.",
		tickets = ("Win: %d tickets. Win by forfeit: %d."):format(P.SpellVolley.win, P.SpellVolley.forfeitWin),
	},
	{
		gameType = "BrickBuddies",
		art = { sheet = "balls", sprite = "brickCoral" },
		icon = "list",
		players = "2 players",
		where = "Arcade · 2 players, team up",
		goal = "Work together to break every brick.",
		steps = {
			"Each player moves a paddle along their half of the bottom.",
			"You share one ball and one life: if the last ball falls, it's over for both.",
			"Special bricks: Multi-Ball adds 2 balls, Wide Paddle widens both paddles for 10s, Boom Ball makes the next hit explode.",
			"Each level is a new pattern, and the ball gets faster.",
		},
		win = "Clear as many levels as you can.",
		controls = "A/D or arrow keys, or drag on the screen.",
		tickets = ("%d tickets per level cleared, for both players."):format(P.BrickBuddies.perLevel),
	},
	{
		gameType = "SnackDrop",
		art = { sheet = "snacks", sprite = "donut" },
		icon = "fries",
		players = "1 player",
		where = "Arcade · 1 player",
		goal = "Catch as many falling snacks as you can in 55 seconds.",
		steps = {
			"Run around the floor with your basket under the falling snacks. Shadows show where they'll land.",
			"Snacks are worth 10 points; shiny golden ones are worth 50.",
			"Bowling balls drop fast where the red rings flash. Getting hit stuns you for a moment.",
			"Runaway mowers zoom across the floor. Bumping one stuns you too.",
		},
		win = "Score as many points as you can before the timer runs out. It gets faster as the round goes on.",
		controls = "WASD or arrow keys, a gamepad thumbstick, or the on-screen joystick.",
		tickets = ("1 ticket per %d points. Full rate for the first %d tickets a day, then half."):format(P.SnackDrop.pointsPerTicket, POOL.Share.SnackDrop),
	},
	{
		gameType = "BasketToss",
		art = { sheet = "balls", sprite = "hoop" },
		icon = "trophy",
		players = "1 player",
		where = "Arcade hoop machines · 1 player",
		goal = ("Sink as many baskets as you can in %d seconds."):format(Config.BasketToss.RoundSeconds),
		steps = {
			"Aim with the arrow, then hold to charge. The power meter rises and falls, so let go at the right moment.",
			"Too soft falls short; too hard bounces off the backboard.",
			"After every basket you throw from a new spot. Far spots are worth 3 points, the rest 2.",
			"Sink 3 in a row to catch fire: baskets count double until you miss.",
			"Halfway through the hoop starts sliding, and near the end it speeds up and the wind blows.",
		},
		win = "Score as many points as you can before the timer runs out.",
		controls = "Mouse or finger to aim, hold and release to shoot. Space charges too; W/S or arrows nudge the aim.",
		tickets = ("1 ticket per %d points. Full rate for the first %d tickets a day, then half."):format(P.BasketToss.pointsPerTicket, POOL.Share.BasketToss),
	},
	{
		gameType = "RunEscape",
		art = { sheet = "runner", sprite = "stand" },
		icon = "flag",
		players = "1 player",
		where = "Arcade · 1 player",
		goal = ("It's closing time! Run to the exit doors before they lock in %d seconds."):format(Config.RunEscape.RoundSeconds),
		steps = {
			"You run right on your own. Jump over gaps; hold jump to jump higher.",
			"Blast Vac-Bots and Cam-Drones with your ticket blaster. They drop tokens; touching one stuns you.",
			"Crushers shake before they slam. Wait for them to rise, then dash under.",
			"Tokens: bronze 1, silver 2, gold 3, rainbow 4. The best ones are on the risky routes.",
			"Fall into a pit and you go back to the last checkpoint.",
		},
		win = "Points from tokens, plus 1 point for every second left when you reach the doors.",
		controls = "Space/W/Up to jump, F/Ctrl/click to blast, A/D or arrows to slow down or speed up. On touch: Jump and Blast buttons.",
		tickets = ("1 ticket per %d points. Full rate for the first %d tickets a day, then half."):format(P.RunEscape.pointsPerTicket, POOL.Share.RunEscape),
	},
	{
		gameType = "MountainRacers",
		art = { sheet = "racers", sprite = "carCoral" },
		icon = "gauge",
		players = "1-4 players",
		where = ("Arcade racing rigs · 1-4 players · joins for %ds after the first player sits"):format(Config.LobbySeconds.MountainRacers),
		goal = "Race your car down the mountain and cross the finish line first.",
		steps = {
			"Your car drives itself and speeds up as you go. You only steer.",
			"Rocks and fallen logs crash you for a moment. Look for the gaps.",
			"Boost strips give you a burst of speed. Bumps slow you a little.",
			"Hit the ramp to jump the log across the road near the end.",
			"Play alone for a practice run against the clock.",
		},
		win = "First across the finish line wins. Everyone who finishes gets tickets by place.",
		controls = "A/D or arrow keys, a gamepad stick, or the on-screen arrows.",
		tickets = ("1st %d, 2nd %d, 3rd %d, 4th %d tickets. Practice: %d per finish, full rate for the first %d tickets a day."):format(
			P.MountainRacers.places[1],
			P.MountainRacers.places[2],
			P.MountainRacers.places[3],
			P.MountainRacers.places[4],
			P.MountainRacers.practice,
			POOL.Share.MountainRacersPractice
		),
	},
	{
		gameType = "FizzFloat",
		art = { sheet = "common", sprite = "bulbOn" }, -- until the game's own rfizz sheet is cut and uploaded
		icon = "star",
		players = "1 player",
		where = "Arcade · 1 player",
		goal = "Float in a bubble onto snack plates.",
		steps = {
			"Tap SHAKE to charge the can. The dots show where it will fly. Stop tapping and it pops.",
			"Hold to open the bubble and float. Let go and it pops, and you drop.",
			"Steer left and right to line up with a plate.",
			"A jelly pad bounces you up with a small bubble.",
			"Higher plates are worth more. A plate pays once a run.",
			"Landing on the counter just fizzles. Try again with the next can.",
		},
		win = "Three launches. Each plate pays once. Land all three: +10.",
		controls = "Space or the SHAKE key to shake and hold; A/D or arrows to steer. On a phone, the two keys beside the screen.",
		tickets = ("1 ticket per %d points. Full rate for the first %d tickets a day, then half."):format(P.FizzFloat.pointsPerTicket, POOL.Share.FizzFloat),
	},
	{
		gameType = "MoleMallet",
		art = { sheet = "common", sprite = "coin" }, -- until the game's own rmole sheet is cut and uploaded
		icon = "star",
		players = "1 player",
		where = "Arcade · 1 player",
		goal = ("Boop the moles before they duck. The round is %d seconds."):format(Config.MoleMallet.RoundSeconds),
		steps = {
			"Moles in hard hats pop up from nine holes. Tap a hole to boop the mole.",
			"A gold mole is worth 3 boops.",
			"A sleepy cat ends your combo. Tap it by mistake and nothing else is lost.",
			"Moles come faster and stay up less as the round goes on.",
		},
		win = "Boop as many moles as you can before time is up.",
		controls = "Tap a hole. On a keyboard: Q W E, A S D and Z X C.",
		tickets = ("1 ticket per %d boops. Full rate for the first %d tickets a day, then half."):format(P.MoleMallet.boopsPerTicket, POOL.Share.MoleMallet),
	},
	{
		gameType = "BottleSplash",
		art = { sheet = "common", sprite = "star" }, -- until the game's own rbottle sheet is cut and uploaded
		icon = "star",
		players = "2 players",
		where = "Sports Court · 2 players, team up",
		goal = "Splash the bottles together. Eight splashes make a wave.",
		steps = {
			"Tap the bottles that match your colour. Your pal taps the other colour.",
			"A gold bottle needs you both. Tap it within half a second of each other for a double.",
			"A double counts as 2 splashes. A bottle that floats past costs nothing.",
			"Alone, you can practise: a gold bottle needs just one tap.",
		},
		win = ("Fill %d waves before the water tank runs dry."):format(Config.BottleSplash.Waves),
		controls = "Tap a bottle.",
		tickets = ("%d ticket per wave, up to %d, for both players. Practice pays half."):format(P.BottleSplash.perWave, P.BottleSplash.maxTickets),
	},
	{
		gameType = "SnackTray",
		art = { sheet = "common", sprite = "heart" }, -- until the game's own pictures are cut and uploaded
		icon = "star",
		players = "2 players",
		where = "Party Room · 2 players, team up",
		goal = "Tilt the tray together. Roll each snack into its own hole.",
		steps = {
			"One of you tilts the tray left and right. The other tilts it toward and away.",
			"Roll the snacks slowly over their holes. A snack that goes too fast rolls on.",
			"A snack that rolls off the edge costs one of your 3 shared lives. Fill all 3 holes to serve a tray.",
			"Alone, you can practise: a friendly helper tilts the other way.",
		},
		win = "Serve as many trays together as you can.",
		controls = "Hold a pad. On a keyboard: A and D, or W and S.",
		tickets = ("%d ticket per tray, for both players. Practice pays half."):format(P.SnackTray.perTray),
	},
	{
		gameType = "TowerStack",
		art = { sheet = "common", sprite = "crown" }, -- until the game's own rtower sheet is cut and uploaded
		icon = "star",
		players = "2 players",
		where = "Retro Corner · 2 players, take turns",
		goal = "Build one tall tower together. Drop the swinging block in the middle.",
		steps = {
			"The block swings. On your turn, tap DROP. Your pal drops the next one.",
			"A drop in the middle is perfect. It calms the wobble gauge.",
			"A rough drop shakes the tower. If the gauge fills, the tower tips.",
			"Alone, you can practise: every turn is yours.",
		},
		win = ("Every %d floors you build together is a ticket, up to %d."):format(10, P.TowerStack.maxTickets),
		controls = "Tap the field or the DROP pad. On a keyboard: Z or E.",
		tickets = ("%d ticket per 10 floors, up to %d, for both players. Practice pays half."):format(P.TowerStack.perTenFloors, P.TowerStack.maxTickets),
	},
}

return guides
