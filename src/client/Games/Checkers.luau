--!nonstrict
-- Checkers board (card games-ui-overhaul, GS2). Each player sees their own pieces at the bottom. Tap one of your pieces, then a
-- highlighted square; mid-jump-chain "Done" lets you stop jumping. The board and its pieces are image art (GameArt, sheet boards):
-- wood tiles, red and dark pieces with a gold crown on kings. Only squares you can act on respond, each with a 44 px hit area.

local Shared = game.ReplicatedStorage.Shared
local Rules = require(Shared.Rules.Checkers)
local GameCopy = require(Shared.GameCopy)
local GameLayout = require(Shared.GameLayout)
local TableLayout = require(Shared.TableLayout)
local Config = require(Shared.Config)

local GameArt = require(script.Parent.Parent.GameArt)
local GameFx = require(script.Parent.Parent.GameFx)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local COLORS = {
	Selected = UI.Colors.Accent,
	Target = UI.Colors.Good,
	Last = UI.Colors.Accent,
	Capture = UI.Colors.Primary,
}
local MIN_HIT = Config.UIKit.MinTap -- the smallest tap target

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		-- in design px, grown so a target is still MinTap px on the glass when the stage is scaled down (TableLayout.hitSize)
		MIN_HIT = math.max(Config.UIKit.MinTap, if shell.tableLayout then shell.tableLayout.hitSize else 0)
		-- The board fills the shell's Play rectangle (the table's board, TableLayout: whole-pixel cells), and it does not clip: a 44 px hit
		-- area on a cell smaller than 44 px reaches past the board's edge onto the felt, and the bottom row's hit and ring stay fully visible.
		local board = UI.make("Frame", {
			Name = "Board",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Parent = shell.body,
		})
		board:SetAttribute("IntendedOverlap", GameLayout.Reasons.board)
		UI.make("UIAspectRatioConstraint", { AspectRatio = 1, Parent = board })

		-- Done: the table's glossy green pad, lit only while a jump can end (a dim pad takes no taps)
		local doneButton = shell:doneKey(function()
			ctx.send({ endTurn = true })
		end)

		local tiles: { [number]: ImageLabel } = {}
		local hits: { [number]: TextButton } = {}
		local pieces: { [number]: ImageLabel } = {}
		local rings: { [number]: ImageLabel } = {}
		local marks: { [number]: ImageLabel } = {}
		local view: any = nil
		local turn = 1
		local selected: number? = nil

		local function screenPos(i: number): (number, number)
			local r, c = Rules.rc(i)
			if you == 2 then
				r, c = 9 - r, 9 - c
			end
			return r, c
		end

		local function currentState(): any
			return { board = view.board, turn = turn, lock = view.lock, quiet = 0, turnHadEvent = false, drawMoves = 40 }
		end

		local refresh: () -> ()

		-- A tap on a dead square: Denied, and the selection clears.
		local catcher =
			UI.make("TextButton", { Name = "Catcher", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 1, Parent = board })
		catcher.Activated:Connect(function()
			if view and turn == you then
				Sfx.play("Denied", 0.3)
				if selected and not view.lock then
					selected = nil
					refresh()
				end
			end
		end)

		local function pieceSprite(v: number): string
			local mine = Rules.owner(v)
			local base = if mine == 1 then "Red" else "Dark"
			return (if v >= 3 then "king" else "man") .. base
		end

		refresh = function()
			if not view then
				return
			end
			local targets: { [number]: boolean } = {}
			local movable: { [number]: boolean } = {}
			if turn == you then
				for _, m in Rules.legal(currentState()) do
					movable[m.from] = true
					if m.from == selected then
						targets[m.to] = true
					end
				end
			end
			for i = 1, 64 do
				local tile = tiles[i]
				tile.ImageColor3 = UI.Colors.White
				if view.last and (view.last.from == i or view.last.to == i) then
					tile.ImageColor3 = UI.Colors.White:Lerp(COLORS.Last, 0.35)
				end
				local v = view.board[i]
				local piece = pieces[i]
				piece.Visible = v ~= 0
				if v ~= 0 then
					GameArt.setSprite(piece, "boards", pieceSprite(v))
				end
				-- the ring shows which piece is selected, and which ones can move (a dimmer ring)
				local ring = rings[i]
				ring.Visible = v ~= 0 and (i == selected or movable[i] == true)
				ring.ImageColor3 = if i == selected then COLORS.Selected else UI.Colors.White
				ring.ImageTransparency = if i == selected then 0 else 0.45
				-- a green ring marks where the selected piece can go
				marks[i].Visible = targets[i] == true
				hits[i].Visible = movable[i] == true or targets[i] == true or (view.lock ~= nil and i == view.lock)
			end
		end

		for i = 1, 64 do
			local r, c = screenPos(i)
			local rr, cc = Rules.rc(i)
			local dark = (rr + cc) % 2 == 1
			local cell = Vector2.new(1 / 8, 1 / 8)
			local tile = GameArt.sprite(board, "boards", if dark then "tileDark" else "tileLight", {
				Name = "Tile" .. i,
				Size = UDim2.fromScale(cell.X, cell.Y),
				Position = UDim2.fromScale((c - 1) / 8, (r - 1) / 8),
				ZIndex = 1,
			})
			tiles[i] = tile
			local mark = GameArt.sprite(tile, "boards", "hintRing", {
				Name = "Target",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.66, 0.66),
				ImageColor3 = COLORS.Target,
				Visible = false,
				ZIndex = 2,
			})
			marks[i] = mark
			local ring = GameArt.sprite(tile, "common", "ringGlow", {
				Name = "Ring",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1.02, 1.02),
				Visible = false,
				ZIndex = 4,
			})
			ring:SetAttribute("IntendedOverlap", "selection ring round a piece")
			rings[i] = ring
			local piece = GameArt.sprite(tile, "boards", "manRed", {
				Name = "Piece",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.52),
				Size = UDim2.fromScale(0.92, 0.92),
				Visible = false,
				ZIndex = 3,
			})
			pieces[i] = piece
			-- the hit area: at least 44 px, centred on the square, only while the square can be tapped
			local hit = UI.make("TextButton", {
				Name = "Hit",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = "",
				Visible = false,
				ZIndex = 5,
				Parent = tile,
			}, { UI.make("UISizeConstraint", { MinSize = Vector2.new(MIN_HIT, MIN_HIT) }) })
			hit:SetAttribute("IntendedOverlap", "44 px tap area on a diagonal neighbour")
			hits[i] = hit
			hit.Activated:Connect(function()
				if not view or turn ~= you then
					return
				end
				local legal = Rules.legal(currentState())
				if selected then
					for _, m in legal do
						if m.from == selected and m.to == i then
							ctx.send({ from = selected, to = i })
							selected = nil
							return
						end
					end
				end
				selected = nil
				if view.lock then
					selected = view.lock
				else
					for _, m in legal do
						if m.from == i then
							selected = i
							break
						end
					end
				end
				Sfx.play("BrickPop", 0.3, 1.2)
				refresh()
			end)
		end

		-- Slides the piece that just moved from its old square, and bursts at the captured piece's square.
		local lastShown: string? = nil
		local seenState = false -- the first state (joining) is drawn without animation
		local function animateLast()
			local last = view and view.last
			if not last then
				return
			end
			local key = last.from .. ">" .. last.to
			if key == lastShown then
				return
			end
			lastShown = key
			if not seenState then
				return
			end
			local target = pieces[last.to]
			local function centre(i: number): UDim2
				return tiles[i].Position + UDim2.fromScale(1 / 16, 1 / 16)
			end
			local ghost = target:Clone()
			for _, child in ghost:GetChildren() do
				child:Destroy()
			end
			ghost.Parent = board
			ghost.ZIndex = 6
			ghost.AnchorPoint = Vector2.new(0.5, 0.5)
			ghost.Size = UDim2.fromScale(0.92 / 8, 0.92 / 8)
			ghost.Position = centre(last.from)
			ghost:SetAttribute("IntendedOverlap", "the moving piece")
			target.Visible = false
			local slide = GameFx.tween(ghost, 0.2, { Position = centre(last.to) })
			local function land()
				ghost:Destroy()
				target.Visible = view.board[last.to] ~= 0
			end
			if slide then
				slide.Completed:Once(land)
			else
				land()
			end
			Sfx.play("BrickPop", 0.4, 0.9)
			if last.cap then
				local sq = tiles[last.cap]
				local x = sq.AbsolutePosition.X - board.AbsolutePosition.X + sq.AbsoluteSize.X / 2
				local y = sq.AbsolutePosition.Y - board.AbsolutePosition.Y + sq.AbsoluteSize.Y / 2
				GameArt.burst(board, x, y, { "shardCoral", "shardWhite", "spark" }, 8, 14)
				Sfx.play("Collect", 0.5)
			end
		end

		return {
			onState = function(data: any)
				view = data.view
				turn = data.turn
				selected = if turn == you and view.lock then view.lock else nil
				local chain = TableLayout.doneLit(turn, you, view.lock)
				if doneButton then
					doneButton.set(chain)
				end
				shell:setTurn(turn, data.deadline)
				if shell.setTaken then
					shell:setTaken(TableLayout.taken(view.board, 3 - you), TableLayout.taken(view.board, you))
				end
				shell:setFooter(if chain then GameCopy.checkers.chain else GameCopy.checkers.hint)
				refresh()
				animateLast()
				seenState = true
			end,
			destroy = function() end,
		}
	end,
}
