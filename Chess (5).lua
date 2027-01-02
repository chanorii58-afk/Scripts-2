--[[
	CHESS
	Chat: /chess  /manual  /mover  /unchess  /rating checker  /off rating checker
	Move by chat: e2 e4
	Needs the game's Build, Paint, Delete and Shape tools.
	Your character flies next to the blocks while building, then returns.
]]

local CONFIG = {
	SPEED = 100, -- build / paint / delete calls per second
	SHAPE_GAP = 0.08, -- seconds between reshapes (raised automatically if the game ignores some)
	PARALLEL = 10, -- blocks being worked on at once
	REACH = 20, -- studs: how close your character gets to each block
	FLY_SPEED = 150, -- studs a second when travelling
	GLIDE_SPEED = 60, -- studs a second while building
	DELETE_RATE = 400, -- delete calls a second (lowered automatically if the game drops some)
	TRIES = 4, -- attempts per block
	GRIEF_PAINTS = 3, -- blocks someone paints before "(name) is griefing" is said
	GRIEF_DELETES = 1, -- the same for blocks they delete
	PAINT_MODE = "both \u{1F91D}",
	LIGHT = Color3.fromRGB(255, 255, 255),
	DARK = Color3.fromRGB(64, 64, 64),
	-- blueprint colour -> black team colour (white team keeps the blueprint colours)
	BLACK = {
		C0C0C0 = Color3.fromRGB(30, 30, 30),
		["808080"] = Color3.fromRGB(12, 12, 12),
		["404040"] = Color3.fromRGB(100, 100, 100),
	},
}

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.ChessCleanup then
	pcall(env.ChessCleanup)
end
local state = env.ChessState or { pieces = {}, turn = 1, rating = false, rules = true, players = {} }
env.ChessState = state
state.players.white = state.players.white or LP.Name
state.players.black = state.players.black or LP.Name

local connections = {}
local busy, cancelled = false, false
local lastWork = -math.huge
local setStatus, refreshUI, giveMover, gui, status, shownName
local ui, Bots, Game = {}, {}, {}
-- the script marks each block before changing or removing it, so that isn't taken for griefing
local Grief = { expected = {} }
function Grief.ours(brick, seconds)
	Grief.expected[brick] = os.clock() + seconds
end

local function connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(connections, c)
	return c
end

local function new(class, props)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		if k ~= "Parent" then
			o[k] = v
		end
	end
	o.Parent = props.Parent
	return o
end

local function round(n)
	return math.floor(n + 0.5)
end

local function waitFor(condition, timeout)
	local start = os.clock()
	while not condition() do
		if os.clock() - start > timeout then
			return false
		end
		task.wait()
	end
	return true
end

---------------------------------------------------------------- blueprints

local function fromHex(h)
	return Color3.fromRGB(tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16))
end

local function box(c, x, y, z, sx, sy, sz, m)
	return { x, y, z, sx, sy, sz, c = c, m = m or "concrete" }
end

local function reshapes(x, y, z)
	-- reshape calls needed from a 1x1x1 ("detailed") or a 4x4x4 ("normal") block, whichever is nearer
	return math.min(x + y + z - 3, math.abs(x - 4) + math.abs(y - 4) + math.abs(z - 4))
end

-- Small, simple pieces: a handful of blocks each, so they build and delete quickly.
-- box(colour, x, y, z, width, height, depth, material), measured from the centre of the
-- piece's base. The front of a piece is -z.
local GREY, LIGHT, DARK, GOLD = "808080", "C0C0C0", "404040", "F5CD30"

local BLUEPRINTS = {
	Pawn = {
		box(GREY, -2, 0, -2, 4, 2, 4),
		box(LIGHT, -1, 2, -1, 2, 2, 2),
	},
	Rook = {
		box(LIGHT, -2, 0, -2, 4, 5, 4),
		box(GREY, -2, 5, -2, 1, 2, 1),
		box(GREY, 1, 5, -2, 1, 2, 1),
		box(GREY, -2, 5, 1, 1, 2, 1),
		box(GREY, 1, 5, 1, 1, 2, 1),
	},
	Knight = {
		box(GREY, -2, 0, -2, 4, 1, 4),
		box(LIGHT, -1, 1, 0, 2, 3, 2), -- neck
		box(LIGHT, -1, 4, -2, 2, 2, 4), -- head
		box(DARK, -1, 6, 1, 2, 1, 1), -- ears
	},
	Bishop = {
		box(GREY, -2, 0, -2, 4, 1, 4),
		box(LIGHT, -1, 1, -1, 2, 3, 2),
		box(LIGHT, -2, 4, -2, 4, 3, 4),
		box(GREY, -1, 7, -1, 2, 1, 2),
	},
	Queen = {
		box(GREY, -2, 0, -2, 4, 1, 4),
		box(LIGHT, -1, 1, -1, 2, 6, 2),
		box(GOLD, -2, 7, -2, 4, 1, 4, "metal"), -- the crown
		box(GOLD, -2, 8, -2, 1, 2, 1, "metal"),
		box(GOLD, 1, 8, -2, 1, 2, 1, "metal"),
		box(GOLD, -2, 8, 1, 1, 2, 1, "metal"),
		box(GOLD, 1, 8, 1, 1, 2, 1, "metal"),
	},
	King = {
		box(GREY, -2, 0, -2, 4, 1, 4),
		box(LIGHT, -2, 1, -2, 4, 6, 4),
		box(GOLD, -1, 7, -1, 2, 5, 2, "metal"), -- the cross
		box(GOLD, -2, 9, -1, 1, 2, 2, "metal"),
		box(GOLD, 1, 9, -1, 1, 2, 2, "metal"),
	},
}

-- colours of older pieces (detailed ones, red trimmed ones), so Unchess can still clear any left
local OLD_COLORS = { "FFFFFF", "316331", "7D1414", "FF0000" }

---------------------------------------------------------------- chess engine (rules + move ratings)
--@@ENGINE_START
local Engine = {}
do
	-- pieces: 1 pawn, 2 knight, 3 bishop, 4 rook, 5 queen, 6 king (negative = black)
	-- squares are 1..64 in here and 0..63 outside
	local VALUE = { 100, 320, 330, 500, 900, 0 }
	local INF, MATE = 1000000, 100000
	local MATE_LINE = MATE - 1000
	local RIGHTS_LOST = { [1] = 2, [5] = 3, [8] = 1, [57] = 8, [61] = 12, [64] = 4 }

	local KNIGHT, KING, RAYS, PAWN = {}, {}, {}, { [1] = {}, [-1] = {} }
	do
		local function targets(f, r, offsets)
			local out = {}
			for _, d in ipairs(offsets) do
				local x, y = f + d[1], r + d[2]
				if x >= 0 and x < 8 and y >= 0 and y < 8 then
					table.insert(out, y * 8 + x + 1)
				end
			end
			return out
		end
		-- 1..4 straight, 5..8 diagonal
		local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
		for sq = 1, 64 do
			local f, r = (sq - 1) % 8, math.floor((sq - 1) / 8)
			KNIGHT[sq] = targets(f, r, { { 1, 2 }, { 2, 1 }, { 2, -1 }, { 1, -2 }, { -1, -2 }, { -2, -1 }, { -2, 1 }, { -1, 2 } })
			KING[sq] = targets(f, r, DIRS)
			PAWN[1][sq] = targets(f, r, { { -1, 1 }, { 1, 1 } })
			PAWN[-1][sq] = targets(f, r, { { -1, -1 }, { 1, -1 } })
			RAYS[sq] = {}
			for i, d in ipairs(DIRS) do
				local ray, x, y = {}, f + d[1], r + d[2]
				while x >= 0 and x < 8 and y >= 0 and y < 8 do
					table.insert(ray, y * 8 + x + 1)
					x, y = x + d[1], y + d[2]
				end
				RAYS[sq][i] = ray
			end
		end
	end

	-------------------------------- rules

	local function attacked(b, sq, by)
		for _, t in ipairs(PAWN[-by][sq]) do
			if b[t] == by then
				return true
			end
		end
		for _, t in ipairs(KNIGHT[sq]) do
			if b[t] == 2 * by then
				return true
			end
		end
		for _, t in ipairs(KING[sq]) do
			if b[t] == 6 * by then
				return true
			end
		end
		local rays = RAYS[sq]
		for d = 1, 8 do
			local slider = (d <= 4 and 4 or 3) * by
			for _, t in ipairs(rays[d]) do
				local q = b[t]
				if q ~= 0 then
					if q == slider or q == 5 * by then
						return true
					end
					break
				end
			end
		end
		return false
	end

	local function inCheck(pos, color)
		local k = pos.king[color]
		return k ~= nil and attacked(pos.b, k, -color)
	end

	-- a move is from + to * 128 + flag * 16384 (1 double step, 2 en passant, 3 castle, 4 promotion)
	local function generate(pos, list, noisy)
		local b, turn, n = pos.b, pos.turn, 0
		for from = 1, 64 do
			local p = b[from] * turn
			if p == 1 then
				local to = from + 8 * turn
				local promo = (to > 56 or to <= 8) and 65536 or 0
				if b[to] == 0 and (promo > 0 or not noisy) then
					n = n + 1
					list[n] = from + to * 128 + promo
					local start = turn == 1 and from > 8 and from <= 16 or turn == -1 and from > 48 and from <= 56
					if start and b[to + 8 * turn] == 0 then
						n = n + 1
						list[n] = from + (to + 8 * turn) * 128 + 16384
					end
				end
				for _, t in ipairs(PAWN[turn][from]) do
					if b[t] * turn < 0 then
						n = n + 1
						list[n] = from + t * 128 + promo
					elseif t == pos.ep and b[t] == 0 then
						n = n + 1
						list[n] = from + t * 128 + 32768
					end
				end
			elseif p == 2 or p == 6 then
				for _, t in ipairs(p == 2 and KNIGHT[from] or KING[from]) do
					local q = b[t] * turn
					if q < 0 or (q == 0 and not noisy) then
						n = n + 1
						list[n] = from + t * 128
					end
				end
				local home = turn == 1 and 5 or 61
				if p == 6 and from == home and not noisy and not attacked(b, home, -turn) then
					local short, long = turn == 1 and 1 or 4, turn == 1 and 2 or 8
					if bit32.band(pos.cr, short) ~= 0 and b[home + 1] == 0 and b[home + 2] == 0 and b[home + 3] == 4 * turn
						and not attacked(b, home + 1, -turn) then
						n = n + 1
						list[n] = from + (home + 2) * 128 + 49152
					end
					if bit32.band(pos.cr, long) ~= 0 and b[home - 1] == 0 and b[home - 2] == 0 and b[home - 3] == 0
						and b[home - 4] == 4 * turn and not attacked(b, home - 1, -turn) then
						n = n + 1
						list[n] = from + (home - 2) * 128 + 49152
					end
				end
			elseif p > 0 then
				local rays = RAYS[from]
				for d = p == 3 and 5 or 1, p == 4 and 4 or 8 do
					for _, t in ipairs(rays[d]) do
						local q = b[t] * turn
						if q > 0 then
							break
						end
						if q < 0 or not noisy then
							n = n + 1
							list[n] = from + t * 128
						end
						if q < 0 then
							break
						end
					end
				end
			end
		end
		return n
	end

	-------------------------------- what a position is worth

	-- piece and square scores: middle game and end game, positive for white
	local MG, EG, PHASE = {}, {}, { 0, 1, 1, 2, 4, 0 }
	do
		for t = 1, 6 do
			MG[t], EG[t], MG[-t], EG[-t] = {}, {}, {}, {}
			for sq = 1, 64 do
				local f, r = (sq - 1) % 8, math.floor((sq - 1) / 8)
				local centre = 7 - math.abs(f - 3.5) - math.abs(r - 3.5) -- 0 in a corner, 6 in the middle
				local mg, eg = 0, 0
				if t == 1 then
					mg = ({ 0, 0, 4, 10, 18, 30, 50, 0 })[r + 1]
					eg = ({ 0, 0, 5, 14, 28, 50, 85, 0 })[r + 1]
					if (f == 3 or f == 4) then
						mg = mg + ({ 0, -10, 8, 24, 24, 10, 0, 0 })[r + 1]
					end
					if (f == 5 or f == 6) and r == 1 then
						mg = mg + 8 -- shelter for the king
					end
				elseif t == 2 then
					mg, eg = (centre - 3) * 11, (centre - 3) * 8
					if r == 0 then
						mg = mg - 12
					end
				elseif t == 3 then
					mg, eg = (centre - 3) * 6, (centre - 3) * 5
					if r == 0 then
						mg = mg - 14
					end
				elseif t == 4 then
					if r == 6 then
						mg, eg = 22, 15
					end
					if r == 0 and (f == 3 or f == 5) then
						mg = 8
					end
				elseif t == 5 then
					mg, eg = (centre - 3) * 2, (centre - 3) * 6
				else
					mg = -r * 18 + ({ 12, 26, 14, -8, 0, -12, 30, 14 })[f + 1]
					eg = (centre - 3) * 14
				end
				local mirror = (7 - r) * 8 + f + 1
				MG[t][sq], EG[t][sq] = VALUE[t] + mg, VALUE[t] + (t == 1 and 20 or 0) + eg
				MG[-t][mirror], EG[-t][mirror] = -MG[t][sq], -EG[t][sq]
			end
		end
	end

	local whitePawns, blackPawns = {}, {}

	-- from the point of view of the side to move
	local function evaluate(pos)
		local b = pos.b
		local mg, eg, phase = 0, 0, 0
		local whiteBishops, blackBishops = 0, 0
		for f = 0, 9 do
			whitePawns[f], blackPawns[f] = 0, 0
		end
		for sq = 1, 64 do
			local p = b[sq]
			if p ~= 0 then
				mg, eg = mg + MG[p][sq], eg + EG[p][sq]
				if p == 1 then
					whitePawns[(sq - 1) % 8 + 1] = whitePawns[(sq - 1) % 8 + 1] + 1
				elseif p == -1 then
					blackPawns[(sq - 1) % 8 + 1] = blackPawns[(sq - 1) % 8 + 1] + 1
				else
					phase = phase + PHASE[math.abs(p)]
					if p == 3 then
						whiteBishops = whiteBishops + 1
					elseif p == -3 then
						blackBishops = blackBishops + 1
					end
				end
			end
		end
		local both = (whiteBishops >= 2 and 35 or 0) - (blackBishops >= 2 and 35 or 0)
		mg, eg = mg + both, eg + both
		for sq = 1, 64 do
			local p = b[sq]
			if p == 1 or p == -1 then
				local f = (sq - 1) % 8 + 1
				local own = p == 1 and whitePawns or blackPawns
				local weak = 0
				if own[f] > 1 then
					weak = weak - 10
				end
				if own[f - 1] == 0 and own[f + 1] == 0 then
					weak = weak - 14
				end
				-- passed: no enemy pawn can ever get in its way
				local passed, enemy = true, -p
				local t = sq + 8 * p
				while t >= 1 and t <= 64 and passed do
					if b[t] == enemy or (f > 1 and b[t - 1] == enemy) or (f < 8 and b[t + 1] == enemy) then
						passed = false
					end
					t = t + 8 * p
				end
				local bonusMg, bonusEg = 0, 0
				if passed then
					local rank = p == 1 and math.floor((sq - 1) / 8) or 7 - math.floor((sq - 1) / 8)
					bonusMg, bonusEg = rank * rank * 1.5, rank * rank * 3.5
				end
				mg, eg = mg + p * (weak + bonusMg), eg + p * (weak + bonusEg)
			elseif p == 4 or p == -4 then
				local f = (sq - 1) % 8 + 1
				local own, other = whitePawns, blackPawns
				if p < 0 then
					own, other = blackPawns, whitePawns
				end
				if own[f] == 0 then
					mg = mg + (p > 0 and 1 or -1) * (other[f] == 0 and 22 or 11)
				end
			elseif p == 6 or p == -6 then
				local side = p > 0 and 1 or -1
				local f = (sq - 1) % 8 + 1
				for df = -1, 1 do
					local t = sq + 8 * side + df
					if f + df >= 1 and f + df <= 8 and b[t] == side then
						mg = mg + side * 9
					end
				end
			end
		end
		phase = math.min(phase, 24)
		return math.floor((mg * phase + eg * (24 - phase)) / 24 * pos.turn) + 8
	end

	-------------------------------- making moves

	local Z, ZSIDE, ZCR, ZEP = {}, 0, {}, {}
	do
		local seed = 20261230
		local function random()
			seed = (seed * 16807) % 2147483647
			return seed
		end
		for p = -6, 6 do
			Z[p] = {}
			for sq = 1, 64 do
				Z[p][sq] = random()
			end
		end
		ZSIDE = random()
		for i = 0, 15 do
			ZCR[i] = random()
		end
		for sq = 0, 64 do
			ZEP[sq] = sq == 0 and 0 or random()
		end
	end

	local function load(s)
		local pos = { b = {}, turn = s.turn, cr = s.cr, ep = 0, king = {}, key = 0, ply = 0, undo = {} }
		if s.ep and s.ep >= 0 then
			pos.ep = s.ep + 1
		end
		for sq = 1, 64 do
			local p = s.b[sq] or 0
			pos.b[sq] = p
			if p == 6 then
				pos.king[1] = sq
			elseif p == -6 then
				pos.king[-1] = sq
			end
			if p ~= 0 then
				pos.key = bit32.bxor(pos.key, Z[p][sq])
			end
		end
		pos.key = bit32.bxor(pos.key, ZCR[pos.cr], ZEP[pos.ep], pos.turn == 1 and 0 or ZSIDE)
		return pos
	end

	local function make(pos, m)
		local from, to, flag = m % 128, math.floor(m / 128) % 128, math.floor(m / 16384)
		local b, turn = pos.b, pos.turn
		local piece = b[from]
		local capSq = flag == 2 and to - 8 * turn or to
		local captured = b[capSq]
		local n = pos.ply + 1
		pos.ply = n
		local u = pos.undo[n]
		if not u then
			u = {}
			pos.undo[n] = u
		end
		u.piece, u.captured, u.capSq, u.ep, u.cr, u.key = piece, captured, capSq, pos.ep, pos.cr, pos.key
		u.king, u.enemy = pos.king[turn], pos.king[-turn]

		local key = pos.key
		if captured ~= 0 then
			b[capSq] = 0
			key = bit32.bxor(key, Z[captured][capSq])
			if captured == -6 * turn then
				pos.king[-turn] = nil
			end
		end
		local placed = flag == 4 and 5 * turn or piece
		b[to], b[from] = placed, 0
		key = bit32.bxor(key, Z[piece][from], Z[placed][to])
		if piece == 6 * turn then
			pos.king[turn] = to
		end
		if flag == 3 then
			local rookFrom = to > from and from + 3 or from - 4
			local rookTo = (from + to) / 2
			b[rookTo], b[rookFrom] = b[rookFrom], 0
			key = bit32.bxor(key, Z[4 * turn][rookFrom], Z[4 * turn][rookTo])
		end
		local ep = flag == 1 and from + 8 * turn or 0
		local cr = bit32.band(pos.cr, bit32.bnot(RIGHTS_LOST[from] or 0), bit32.bnot(RIGHTS_LOST[to] or 0))
		pos.key = bit32.bxor(key, ZEP[pos.ep], ZEP[ep], ZCR[pos.cr], ZCR[cr], ZSIDE)
		pos.ep, pos.cr, pos.turn = ep, cr, -turn
	end

	local function unmake(pos, m)
		local from, to, flag = m % 128, math.floor(m / 128) % 128, math.floor(m / 16384)
		local u = pos.undo[pos.ply]
		pos.ply = pos.ply - 1
		local b, turn = pos.b, -pos.turn
		pos.turn, pos.ep, pos.cr, pos.key = turn, u.ep, u.cr, u.key
		pos.king[turn], pos.king[-turn] = u.king, u.enemy
		b[to] = 0
		b[from] = u.piece
		b[u.capSq] = u.captured
		if flag == 3 then
			local rookFrom = to > from and from + 3 or from - 4
			local rookTo = (from + to) / 2
			b[rookFrom], b[rookTo] = b[rookTo], 0
		end
	end

	local function legalList(pos)
		local list, out, color = {}, {}, pos.turn
		for i = 1, generate(pos, list) do
			local m = list[i]
			make(pos, m)
			if not inCheck(pos, color) then
				table.insert(out, m)
			end
			unmake(pos, m)
		end
		return out
	end

	local function asMove(m)
		local flag = math.floor(m / 16384)
		return {
			from = m % 128 - 1, to = math.floor(m / 128) % 128 - 1,
			double = flag == 1 or nil, ep = flag == 2 or nil, castle = flag == 3 or nil, promo = flag == 4 and 5 or nil,
		}
	end

	function Engine.legalMoves(s)
		local out = {}
		for _, m in ipairs(legalList(load(s))) do
			table.insert(out, asMove(m))
		end
		return out
	end

	function Engine.find(s, from, to)
		for _, m in ipairs(Engine.legalMoves(s)) do
			if m.from == from and m.to == to then
				return m
			end
		end
		return nil
	end

	-- "checkmate", "stalemate", "check" or nil for the side to move
	function Engine.status(s)
		local pos = load(s)
		local check = inCheck(pos, pos.turn)
		if #legalList(pos) == 0 then
			return check and "checkmate" or "stalemate"
		end
		return check and "check" or nil
	end

	-------------------------------- search (one rating at a time)

	local pos, nodes, limit, used, sliced, stopped
	local ttDepth, ttScore, ttFlag, ttMove, killers, history, lists, ranks

	local function breathe()
		nodes = nodes + 1
		if nodes >= limit then
			stopped = true
		end
		if nodes % 200 == 0 then
			local now = os.clock()
			local spent = now - sliced
			if spent > 0.005 then -- let the game draw a frame, so building stays smooth
				used = used + spent
				if task then
					task.wait()
				end
				sliced = os.clock()
				if used > 2.5 then
					stopped = true
				end
			end
		end
	end

	local function order(list, rank, n, first, ply)
		local b, k = pos.b, killers[ply]
		for i = 1, n do
			local m = list[i]
			local to = math.floor(m / 128) % 128
			local victim = math.abs(b[to])
			local value
			if m == first then
				value = 10000000
			elseif victim > 0 then
				value = 1000000 + VALUE[victim] * 10 - VALUE[math.abs(b[m % 128])]
			elseif m >= 65536 then
				value = 900000
			elseif m == k then
				value = 800000
			else
				value = history[m % 16384] or 0
			end
			rank[i] = value
		end
	end

	-- brings the best of what is left to position i
	local function pick(list, rank, i, n)
		local best = i
		for j = i + 1, n do
			if rank[j] > rank[best] then
				best = j
			end
		end
		list[i], list[best] = list[best], list[i]
		rank[i], rank[best] = rank[best], rank[i]
		return list[i]
	end

	local function buffers(ply)
		local list, rank = lists[ply], ranks[ply]
		if not list then
			list, rank = {}, {}
			lists[ply], ranks[ply] = list, rank
		end
		return list, rank
	end

	-- plays out captures until the position is quiet
	local function quiesce(alpha, beta, ply)
		breathe()
		local stand = evaluate(pos)
		if stand >= beta or ply >= 30 or stopped then
			return stand
		end
		if stand > alpha then
			alpha = stand
		end
		local list, rank = buffers(ply)
		local n = generate(pos, list, true)
		order(list, rank, n, nil, ply)
		local color = pos.turn
		for i = 1, n do
			local m = pick(list, rank, i, n)
			local victim = math.abs(pos.b[math.floor(m / 128) % 128])
			if m >= 65536 or stand + (VALUE[victim] or 0) + 200 > alpha then
				make(pos, m)
				if inCheck(pos, color) then
					unmake(pos, m)
				else
					local v = -quiesce(-beta, -alpha, ply + 1)
					unmake(pos, m)
					if v >= beta then
						return v
					end
					if v > alpha then
						alpha = v
					end
				end
			end
		end
		return alpha
	end

	local function search(depth, alpha, beta, ply, mayPass)
		local color = pos.turn
		local check = inCheck(pos, color)
		if check and ply < 20 then
			depth = depth + 1
		end
		if depth <= 0 or ply >= 40 then
			return quiesce(alpha, beta, ply)
		end
		breathe()
		if stopped then
			return alpha
		end
		local key = pos.key
		local first = ttMove[key]
		if (ttDepth[key] or -1) >= depth then
			local score, flag = ttScore[key], ttFlag[key]
			if flag == 0 or (flag == 1 and score >= beta) or (flag == 2 and score <= alpha) then
				return score
			end
		end
		-- if passing would still be too good for us, a real move will be too
		if mayPass and not check and depth >= 3 and beta < MATE_LINE then
			local pieces = false
			for sq = 1, 64 do
				local p = pos.b[sq] * color
				if p > 1 and p < 6 then
					pieces = true
					break
				end
			end
			if pieces and evaluate(pos) >= beta then
				local ep, was = pos.ep, pos.key
				pos.turn, pos.ep, pos.key = -color, 0, bit32.bxor(was, ZEP[ep], ZSIDE)
				local v = -search(depth - 3, -beta, -beta + 1, ply + 1, false)
				pos.turn, pos.ep, pos.key = color, ep, was
				if v >= beta and not stopped then
					return beta
				end
			end
		end

		local list, rank = buffers(ply)
		local n = generate(pos, list)
		order(list, rank, n, first, ply)
		local legal, best, bestMove, start = 0, -INF, nil, alpha
		for i = 1, n do
			local m = pick(list, rank, i, n)
			local quiet = pos.b[math.floor(m / 128) % 128] == 0 and m < 32768
			make(pos, m)
			if inCheck(pos, color) then
				unmake(pos, m)
			else
				legal = legal + 1
				local v
				if legal == 1 then
					v = -search(depth - 1, -beta, -alpha, ply + 1, true)
				else
					-- late quiet moves get a shallower look first
					local less = (depth >= 3 and legal > 4 and quiet and not check and not inCheck(pos, -color)) and 1 or 0
					v = -search(depth - 1 - less, -alpha - 1, -alpha, ply + 1, true)
					if v > alpha and less > 0 then
						v = -search(depth - 1, -alpha - 1, -alpha, ply + 1, true)
					end
					if v > alpha and v < beta then
						v = -search(depth - 1, -beta, -alpha, ply + 1, true)
					end
				end
				unmake(pos, m)
				if stopped then
					return alpha
				end
				if v > best then
					best, bestMove = v, m
				end
				if v > alpha then
					alpha = v
				end
				if alpha >= beta then
					if quiet then
						killers[ply] = m
						history[m % 16384] = (history[m % 16384] or 0) + depth * depth
					end
					break
				end
			end
		end
		if legal == 0 then
			return check and -MATE + ply or 0
		end
		ttDepth[key], ttScore[key], ttMove[key] = depth, best, bestMove
		ttFlag[key] = best >= beta and 1 or best <= start and 2 or 0
		return best
	end

	-------------------------------- rating a move

	-- the cheapest piece of "side" that can take on sq
	local function cheapest(b, sq, side)
		for _, t in ipairs(PAWN[-side][sq]) do
			if b[t] == side then
				return t
			end
		end
		for _, t in ipairs(KNIGHT[sq]) do
			if b[t] == 2 * side then
				return t
			end
		end
		local found, worth = nil, math.huge
		for d = 1, 8 do
			for _, t in ipairs(RAYS[sq][d]) do
				local q = b[t] * side
				if b[t] ~= 0 then
					if (q == (d <= 4 and 4 or 3) or q == 5) and VALUE[q] < worth then
						found, worth = t, VALUE[q]
					end
					break
				end
			end
		end
		if found then
			return found
		end
		for _, t in ipairs(KING[sq]) do
			if b[t] == 6 * side and not attacked(b, sq, -side) then
				return t
			end
		end
		return nil
	end

	-- what "side" wins by trading everything off on sq (it may also choose not to)
	local function exchange(b, sq, side)
		local from = cheapest(b, sq, side)
		if not from then
			return 0
		end
		local piece, target = b[from], b[sq]
		b[sq], b[from] = piece, 0
		local gain = VALUE[math.abs(target)] - exchange(b, sq, -side)
		b[sq], b[from] = target, piece
		return math.max(0, gain)
	end

	local function clamp(v)
		return math.max(-2000, math.min(2000, v))
	end

	-- brilliant / great / miss / blunder / mistake / good, and the numbers behind it
	function Engine.rate(s, move, lastTo)
		pos = load(s)
		nodes, limit, used, sliced, stopped = 0, 120000, 0, os.clock(), false
		ttDepth, ttScore, ttFlag, ttMove, killers, history, lists, ranks = {}, {}, {}, {}, {}, {}, {}, {}
		local moves = legalList(pos)
		local played
		for _, m in ipairs(moves) do
			if m % 128 == move.from + 1 and math.floor(m / 128) % 128 == move.to + 1 then
				played = m
			end
		end
		if not played or #moves < 2 then
			return "good", { forced = true }
		end
		local from, to = move.from + 1, move.to + 1
		local mine, taken = math.abs(pos.b[from]), math.abs(pos.b[to])
		local side = pos.turn
		local before = evaluate(pos)
		local check = inCheck(pos, side)
		local threatened = mine > 1 and mine < 6 and exchange(pos.b, from, -side) >= 200

		-- look deeper and deeper until the time is up
		local best, bestMove, depth = -INF, moves[1], 0
		for d = 1, 10 do
			local alpha, found = -INF, nil
			for i, m in ipairs(moves) do
				make(pos, m)
				local v
				if i == 1 then
					v = -search(d - 1, -INF, INF, 1, true)
				else
					v = -search(d - 1, -alpha - 1, -alpha, 1, true)
					if v > alpha then
						v = -search(d - 1, -INF, -alpha, 1, true)
					end
				end
				unmake(pos, m)
				if stopped then
					break
				end
				if v > alpha then
					alpha, found = v, m
				end
			end
			if stopped then
				break
			end
			best, bestMove, depth = alpha, found or bestMove, d
			table.remove(moves, table.find(moves, bestMove))
			table.insert(moves, 1, bestMove)
			if best > MATE_LINE or nodes > limit * 0.4 or used > 0.8 then
				break
			end
		end
		depth = math.max(depth, 1)

		-- the move that was made, looked at exactly as deeply
		stopped, limit, used = false, nodes + 80000, 0
		local score = best
		if played ~= bestMove then
			make(pos, played)
			score = -search(depth - 1, -INF, INF, 1, true)
			unmake(pos, played)
			if stopped then
				score = math.min(score, best)
			end
			if score > best then
				best = score
			end
		end
		local loss = clamp(best) - clamp(score)
		local info = { best = best, score = score, depth = depth, nodes = nodes }

		-- material given away on the square moved to
		make(pos, played)
		local lost = exchange(pos.b, to, pos.turn)
		unmake(pos, played)
		local net = (taken > 0 and VALUE[taken] or 0) - lost

		if best > MATE_LINE and score <= MATE_LINE then
			return score >= 500 and "miss" or "blunder", info
		end
		if score < -MATE_LINE and best >= -MATE_LINE then
			return "blunder", info
		end
		if loss <= 30 and mine > 1 and mine < 6 and net <= -150 and score >= -50 and (before < 500 or score > MATE_LINE) then
			return "brilliant", info
		end
		-- "great": the one good move, and not one that anybody would see
		local obvious = (taken > 0 and net >= 100) or (taken > 0 and move.to == lastTo) or (check and #moves <= 3)
			or (threatened and taken == 0)
		if loss <= 10 and not obvious and depth >= 3 and best >= -120 then
			stopped, limit, used = false, nodes + 80000, 0
			-- does any other move come close?
			local bar = math.min(best - 180, 250)
			local close = false
			for _, m in ipairs(moves) do
				if m ~= played then
					make(pos, m)
					local v = -search(depth - 1, -bar, -bar + 1, 1, true)
					unmake(pos, m)
					if v >= bar or stopped then
						close = true
						break
					end
				end
			end
			if not close then
				return "great", info
			end
		end
		if clamp(best) - before >= 200 and loss >= 150 and score >= before - 90 then
			return "miss", info
		elseif loss >= 280 and score < 600 then
			return "blunder", info
		elseif loss >= 120 and score < 900 then
			return "mistake", info
		end
		return "good", info
	end

	-------------------------------- for the bots and the ratings

	local searching = false
	-- the search keeps its working tables here, so only one may run at a time
	function Engine.locked(fn)
		while searching do
			task.wait(0.05)
		end
		searching = true
		local ok, result = pcall(fn)
		searching = false
		if not ok then
			error(result, 0)
		end
		return result
	end

	-- the moves in a position, best first, with their scores for the side to move.
	-- "exact" scores every move properly, not only the best one.
	function Engine.think(s, maxDepth, maxNodes, exact)
		pos = load(s)
		nodes, limit, used, sliced, stopped = 0, maxNodes, 0, os.clock(), false
		ttDepth, ttScore, ttFlag, ttMove, killers, history, lists, ranks = {}, {}, {}, {}, {}, {}, {}, {}
		local moves, scores = legalList(pos), {}
		for d = 1, maxDepth do
			local alpha, found, seen = -INF, nil, {}
			for i, m in ipairs(moves) do
				make(pos, m)
				local v
				if exact or i == 1 then
					v = -search(d - 1, -INF, INF, 1, true)
				else
					v = -search(d - 1, -alpha - 1, -alpha, 1, true)
					if v > alpha then
						v = -search(d - 1, -INF, -alpha, 1, true)
					end
				end
				unmake(pos, m)
				if stopped then
					break
				end
				seen[m] = v
				if v > alpha then
					alpha, found = v, m
				end
			end
			if stopped then
				break
			end
			for m, v in pairs(seen) do
				scores[m] = v
			end
			if exact then
				table.sort(moves, function(a, b)
					return scores[a] > scores[b]
				end)
			elseif found then
				table.remove(moves, table.find(moves, found))
				table.insert(moves, 1, found)
			end
			if alpha > MATE_LINE then
				break
			end
		end
		local out = {}
		for _, m in ipairs(moves) do
			local move = asMove(m)
			move.score = scores[m] or 0
			table.insert(out, move)
		end
		return out
	end

	-- does this move give material away: the piece moved, or another one left to be taken?
	function Engine.sacrifice(s, from, to)
		local p = load(s)
		local played
		for _, m in ipairs(legalList(p)) do
			if m % 128 == from + 1 and math.floor(m / 128) % 128 == to + 1 then
				played = m
				break
			end
		end
		if not played then
			return false
		end
		local captured = math.abs(p.b[to + 1])
		local taken = captured > 0 and VALUE[captured] or 0
		make(p, played)
		local worst = 0
		for _, reply in ipairs(legalList(p)) do
			local target = math.floor(reply / 128) % 128
			local kind = math.abs(p.b[target])
			if kind >= 2 and kind <= 5 then
				worst = math.max(worst, exchange(p.b, target, p.turn))
			end
		end
		unmake(p, played)
		return taken - worst <= -150
	end

	-- for testing: counts the positions "depth" moves ahead
	function Engine.perft(s, depth)
		local p = load(s)
		local function count(d)
			local total = 0
			for _, m in ipairs(legalList(p)) do
				if d == 1 then
					total = total + 1
				else
					make(p, m)
					total = total + count(d - 1)
					unmake(p, m)
				end
			end
			return total
		end
		return count(depth)
	end
end
--@@ENGINE_END

---------------------------------------------------------------- builder
-- Builds and deletes the way BuildSaver does: holds the tools together, flies within
-- reach, copies neighbouring blocks, reshapes what is left, then checks every block.

local brickOwner = {} -- brick -> board or piece it belongs to
local Builder = {}

local function addBrick(owner, brick)
	if brickOwner[brick] ~= owner then
		brickOwner[brick] = owner
		table.insert(owner.bricks, brick)
	end
end

do
	local G = 4
	local AXES = { "X", "Y", "Z" }
	local UNIT = { X = Vector3.new(1, 0, 0), Y = Vector3.new(0, 1, 0), Z = Vector3.new(0, 0, 1) }
	local FACE = {
		X = { [1] = Enum.NormalId.Right, [-1] = Enum.NormalId.Left },
		Y = { [1] = Enum.NormalId.Top, [-1] = Enum.NormalId.Bottom },
		Z = { [1] = Enum.NormalId.Back, [-1] = Enum.NormalId.Front },
	}
	local HOLD_TOOLS = { "Build", "Paint", "Shape" }
	local WORDS = {
		concrete = { "concrete", "stone" }, metal = { "metal" }, smooth = { "smooth", "plastic" },
		planks = { "planks", "wood" }, bricks = { "bricks", "brick" },
	}
	local ENUMS = { concrete = "Concrete", metal = "Metal", smooth = "SmoothPlastic", planks = "WoodPlanks", bricks = "Brick" }

	-- what has been found out about the game's tools
	state.learned = state.learned or { invert = false, words = {} }
	local learned = state.learned

	local claimed = setmetatable({}, { __mode = "k" }) -- brick -> block it is
	local pending = {} -- build calls that have not been answered yet
	local reserved = {} -- space those calls will fill
	local nextSend, lastShape, lastSlowdown = 0, 0, 0
	local misses, hits = 0, 0 -- recent reshape calls that were ignored / obeyed
	local peak = nil
	local reach = CONFIG.REACH

	local function bricksRoot()
		return workspace:FindFirstChild("Bricks")
	end

	local function myFolder()
		local root = bricksRoot()
		return root and root:FindFirstChild(LP.Name)
	end

	local function isMine(part)
		local root = bricksRoot()
		if not root or not part:IsDescendantOf(root) then
			return false
		end
		local mine = myFolder()
		return not mine or part:IsDescendantOf(mine)
	end

	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Include

	local function partsAt(center, size)
		local root = bricksRoot()
		if not root then
			return {}
		end
		overlapParams.FilterDescendantsInstances = { root }
		return workspace:GetPartBoundsInBox(CFrame.new(center), size, overlapParams)
	end

	local function getRoot()
		local character = LP.Character
		return character and character:FindFirstChild("HumanoidRootPart"), character
	end

	local function distTo(position)
		local root = getRoot()
		return root and (root.Position - position).Magnitude or 0
	end

	local function lag()
		local ok, ping = pcall(function()
			return LP:GetNetworkPing()
		end)
		return math.clamp((ok and ping or 0.1) * 2 + 0.15, 0.25, 1.2)
	end

	local function patience()
		return math.clamp((peak or lag()) * 1.5 + 0.3, 0.9, 3)
	end

	local function pace()
		local now = os.clock()
		nextSend = math.max(nextSend, now)
		local wait = nextSend - now
		nextSend = nextSend + 1 / CONFIG.SPEED
		if wait > 0.015 then
			task.wait(wait)
		end
	end

	-------------------------------- tools

	local held, hidden, guiConns = {}, {}, {}

	local function findTool(name)
		local character = LP.Character
		local backpack = LP:FindFirstChildOfClass("Backpack")
		local tool = (character and character:FindFirstChild(name)) or (backpack and backpack:FindFirstChild(name))
		return tool, character, backpack
	end

	local function remoteOf(tool)
		local holder = tool and tool:FindFirstChild("Script")
		return holder and holder:FindFirstChild("Event")
	end

	-- puts a tool in your hand without putting the others away
	local function hold(name)
		local tool, character = findTool(name)
		if not tool or not character then
			return false
		end
		if held[tool] == nil then
			held[tool] = tool.ManualActivationOnly == true
		end
		tool.ManualActivationOnly = true -- a stray tap must not use it
		if tool.Parent ~= character then
			tool.Parent = character
			return true
		end
		return false
	end

	local function remote(name)
		if hold(name) then
			task.wait(0.15)
		end
		local event = remoteOf(findTool(name))
		if not event then
			error("Can't find your " .. name .. " tool", 0)
		end
		return event
	end

	local function refresh(name)
		local tool, character, backpack = findTool(name)
		if tool and backpack and tool.Parent == character then
			tool.Parent = backpack
			task.wait(0.05)
		end
		hold(name)
		task.wait(0.15)
	end

	-- hides whatever the game tools put on screen while they are all held
	local function holdAll()
		local playerGui = LP:FindFirstChildOfClass("PlayerGui")
		if playerGui and #guiConns == 0 then
			local function hide(screen)
				if screen:IsA("ScreenGui") and screen ~= state.gui and screen.Enabled then
					hidden[screen] = true
					screen.Enabled = false
				end
			end
			local wasOff = {}
			for _, screen in ipairs(playerGui:GetChildren()) do
				if screen:IsA("ScreenGui") and not screen.Enabled then
					table.insert(wasOff, screen)
				end
			end
			table.insert(guiConns, playerGui.ChildAdded:Connect(function(screen)
				task.defer(hide, screen)
			end))
			task.delay(0.3, function()
				for _, screen in ipairs(wasOff) do
					if #guiConns > 0 then
						hide(screen)
					end
				end
			end)
		end
		for _, name in ipairs(HOLD_TOOLS) do
			hold(name)
		end
		task.wait(0.3)
	end

	local function releaseTools()
		for _, c in ipairs(guiConns) do
			c:Disconnect()
		end
		table.clear(guiConns)
		-- shown again first, so each tool's own script can put its GUI away as usual
		for screen in pairs(hidden) do
			pcall(function()
				screen.Enabled = true
			end)
		end
		table.clear(hidden)
		local backpack = LP:FindFirstChildOfClass("Backpack")
		for tool, manual in pairs(held) do
			pcall(function()
				tool.ManualActivationOnly = manual
				if backpack and tool.Parent == LP.Character then
					tool.Parent = backpack
				end
			end)
		end
		table.clear(held)
	end

	-------------------------------- moving your character

	local mover = {}

	local function letGo()
		if mover.beat then
			mover.beat:Disconnect()
		end
		if mover.noclip then
			mover.noclip:Disconnect()
		end
		for part, value in pairs(mover.saved or {}) do
			if part.Parent then
				part.CanCollide = value
			end
		end
		table.clear(mover)
	end

	local function takeHold()
		local root, character = getRoot()
		if not root then
			return false
		end
		mover.root, mover.origin = root, root.CFrame
		mover.pos, mover.target = root.Position, root.Position
		mover.vel, mover.speed, mover.trail = Vector3.zero, CONFIG.FLY_SPEED, {}
		mover.saved = {}
		for _, p in ipairs(character:GetDescendants()) do
			if p:IsA("BasePart") then
				mover.saved[p] = p.CanCollide
			end
		end
		mover.noclip = RunService.Stepped:Connect(function()
			for p in pairs(mover.saved or {}) do
				p.CanCollide = false
			end
		end)
		mover.beat = RunService.Heartbeat:Connect(function(dt)
			if getRoot() ~= mover.root then
				letGo()
				return
			end
			-- eases in and out, so changes of direction don't jerk
			local delta = mover.target - mover.pos
			local far = delta.Magnitude
			local want = Vector3.zero
			if far > 0.01 then
				-- while building it drifts at a gentle pace; travelling is brisk
				local pace = mover.speed > CONFIG.GLIDE_SPEED and far * 5 + 2 or far * 1.5 + 1
				want = delta.Unit * math.min(mover.speed, pace)
			end
			mover.vel = mover.vel + (want - mover.vel) * math.min(1, dt * 20)
			local step = mover.vel * dt
			if step.Magnitude >= far then
				mover.pos, mover.vel = mover.target, Vector3.zero
			else
				mover.pos = mover.pos + step
			end
			mover.root.CFrame = CFrame.new(mover.pos) * (mover.origin - mover.origin.Position)
			mover.root.AssemblyLinearVelocity = Vector3.zero
			mover.root.AssemblyAngularVelocity = Vector3.zero
			-- where you were a moment ago: the game may still think you are there
			local now = os.clock()
			table.insert(mover.trail, { now, mover.pos })
			while #mover.trail > 1 and mover.trail[2][1] <= now - 0.2 do
				table.remove(mover.trail, 1)
			end
		end)
		return true
	end

	local function rangeTo(position)
		local d = distTo(position)
		local old = mover.trail and mover.trail[1]
		if old then
			d = math.max(d, (old[2] - position).Magnitude)
		end
		return d
	end

	local function flyTo(position, always)
		if not mover.root and not takeHold() then
			return
		end
		mover.target, mover.speed = position, CONFIG.FLY_SPEED
		while mover.root and (mover.target - mover.pos).Magnitude > 0.3 and (always or not cancelled) do
			task.wait()
		end
		task.wait(lag() * 0.5) -- let the game see where you are now
	end

	function Builder.release()
		releaseTools()
		if mover.root then
			flyTo(mover.origin.Position, true)
			letGo()
		end
	end

	function Builder.abort()
		releaseTools()
		if mover.root then
			mover.root.CFrame = mover.origin
			letGo()
		end
	end

	-------------------------------- looking at blocks

	local function boxOverlaps(mn, mx, mn2, mx2)
		return mn.X < mx2.X - 0.05 and mx.X > mn2.X + 0.05
			and mn.Y < mx2.Y - 0.05 and mx.Y > mn2.Y + 0.05
			and mn.Z < mx2.Z - 0.05 and mx.Z > mn2.Z + 0.05
	end

	-- is there room? second value: only something unfinished is in the way, so try again soon
	local function roomFor(mn, mx)
		local found = partsAt((mn + mx) / 2, mx - mn - Vector3.new(0.1, 0.1, 0.1))
		if #found > 0 then
			-- a block still waiting to be reshaped can be bigger than it will end up
			for _, p in ipairs(found) do
				local other = claimed[p]
				if other and not other.done then
					return false, true
				end
			end
			return false, false
		end
		for r in pairs(reserved) do
			if boxOverlaps(mn, mx, r.mn, r.mx) then
				return false, true
			end
		end
		return true, false
	end

	local function reshapesFrom(position, size, job)
		local step, total = learned.step or 1, 0
		for _, a in ipairs(AXES) do
			total = total + math.abs(job.mn[a] - (position[a] - size[a] / 2)) / step
			total = total + math.abs(job.mx[a] - (position[a] + size[a] / 2)) / step
		end
		return total
	end

	local function claim(job, brick)
		job.brick = brick
		job.lastPos = brick.Position
		claimed[brick] = job
		addBrick(job.owner, brick)
	end

	local function free(brick, job)
		local owner = brickOwner[brick]
		return (claimed[brick] == nil or claimed[brick] == job) and (owner == nil or owner == job.owner)
	end

	local function closestPending(position)
		local best, bestD
		for req in pairs(pending) do
			local d = (req.pos - position).Magnitude
			if not bestD or d < bestD then
				best, bestD = req, d
			end
		end
		return best, bestD
	end

	-- the block for this job, even if the game swapped it for a new one
	local function liveBrick(job)
		local b = job.brick
		if b and b.Parent then
			return b
		end
		local spot = job.lastPos
		if not b or not spot then
			return nil
		end
		local best, bestD
		for _, p in ipairs(partsAt(spot, Vector3.new(0.5, 0.5, 0.5))) do
			if isMine(p) and claimed[p] == nil then
				local _, incoming = closestPending(p.Position)
				local d = (p.Position - spot).Magnitude
				if (not incoming or incoming > 1.6) and (not bestD or d < bestD) then
					best, bestD = p, d
				end
			end
		end
		if best then
			claim(job, best)
		end
		return best
	end

	-- a block of yours that is already standing where this one goes
	local function findExisting(job)
		local size = job.mx - job.mn
		for _, p in ipairs(partsAt(job.tpos, size - Vector3.new(0.1, 0.1, 0.1))) do
			if isMine(p) and free(p, job) then
				local _, d = closestPending(p.Position)
				local rel = p.Position - job.tpos
				local inside = math.abs(rel.X) <= size.X / 2 + 0.1 and math.abs(rel.Y) <= size.Y / 2 + 0.1
					and math.abs(rel.Z) <= size.Z / 2 + 0.1
				if inside and (not d or d > 1.6) then
					return p
				end
			end
		end
		return nil
	end

	-------------------------------- colour and material

	local function enumName(material)
		return ENUMS[material] or (material:sub(1, 1):upper() .. material:sub(2))
	end

	local function colorClose(a, b)
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02
	end

	local function colorRight(job, b)
		if colorClose(b.Color, job.color) then
			return true
		end
		local ok, snapped = pcall(function()
			return BrickColor.new(job.color).Color
		end)
		return ok and colorClose(b.Color, snapped)
	end

	local function painted(job, b)
		return colorRight(job, b) and (learned["no" .. job.material] or b.Material.Name == enumName(job.material))
	end

	local function sendPaint(job, b, word)
		pace()
		Grief.ours(b, 6)
		remote("Paint"):FireServer(b, Enum.NormalId.Top, b.Position + Vector3.new(0, b.Size.Y / 2, 0),
			CONFIG.PAINT_MODE, job.color, word, "")
	end

	local probing = false

	-- The first block of a material waits for the answer, to learn which paint word works.
	-- After that paint is sent without waiting and checked at the end.
	local function dress(job)
		local material = job.material
		while probing and not learned.words[material] do
			task.wait()
		end
		local b = liveBrick(job)
		if not b or painted(job, b) then
			return
		end
		if learned.words[material] then
			sendPaint(job, b, learned.words[material])
			return
		end
		probing = true
		local ok, err = pcall(function()
			local words = WORDS[material] or { material }
			local colored = false
			for _, word in ipairs(words) do
				for _ = 1, 2 do
					b = liveBrick(job)
					if not b or cancelled then
						return
					end
					sendPaint(job, b, word)
					local start = os.clock()
					repeat
						task.wait()
						b = liveBrick(job)
					until not b or cancelled or os.clock() - start > patience()
						or (colorRight(job, b) and b.Material.Name == enumName(material))
					if b and colorRight(job, b) then
						colored = true
						if b.Material.Name == enumName(material) then
							learned.words[material] = word
							return
						end
						break -- painted, but this word makes another material
					end
				end
			end
			if colored then
				learned["no" .. material] = true
				learned.words[material] = words[1]
			end
		end)
		probing = false
		if not ok then
			error(err, 0)
		end
	end

	-------------------------------- reshaping

	local function faceCoord(b, axis, sign)
		return b.Position[axis] + sign * b.Size[axis] / 2
	end

	local function wrongSize(job, b)
		return (b.Size - (job.mx - job.mn)).Magnitude > 0.05 or (b.Position - job.tpos).Magnitude > 0.05
	end

	-- can whole reshape steps turn this block into the one wanted?
	local function lineable(job, b)
		local step = learned.step or 1
		for _, a in ipairs(AXES) do
			for _, s in ipairs({ -1, 1 }) do
				local steps = ((s == 1 and job.mx[a] or job.mn[a]) - faceCoord(b, a, s)) / step
				if math.abs(steps - math.floor(steps + 0.5)) > 0.05 then
					return false
				end
			end
		end
		return true
	end

	local function shapeSlot()
		while os.clock() - lastShape < math.max(CONFIG.SHAPE_GAP, learned.gap or 0) do
			task.wait()
		end
		lastShape = os.clock()
	end

	local function resize(job)
		local stuck, flipped, calls = 0, false, 0
		while not cancelled and calls < 200 do
			local b = liveBrick(job)
			if not b then
				return false
			end
			job.lastPos = b.Position

			-- growing faces first, then the biggest difference
			local axis, sign, err
			for _, a in ipairs(AXES) do
				for _, s in ipairs({ -1, 1 }) do
					local goal = s == 1 and job.mx[a] or job.mn[a]
					local e = (goal - faceCoord(b, a, s)) * s
					if math.abs(e) > math.max(0.02, (learned.step or 0) * 0.5) and (not err or e > err) then
						axis, sign, err = a, s, e
					end
				end
			end
			if not axis then
				return true
			end

			-- read once per round: another block may re-measure it while this one waits
			local step = learned.step
			local measuring = not step
			local n = (measuring or learned.oneByOne) and 1 or math.clamp(math.floor(math.abs(err) / step + 0.5), 1, 60)
			local word = ((err > 0) ~= learned.invert) and "increase" or "decrease"
			local before = faceCoord(b, axis, sign)
			local sent = 0
			for _ = 1, n do
				if cancelled then
					return false
				end
				shapeSlot()
				local current = liveBrick(job)
				if not current then
					break -- being swapped for a new block: wait for it below
				end
				b, sent = current, sent + 1
				Grief.ours(b, 6)
				remote("Shape"):FireServer(b, FACE[axis][sign], b.Position + UNIT[axis] * (sign * b.Size[axis] / 2), word)
				job.lastPos = b.Position
			end
			calls = calls + math.max(sent, 1)

			-- wait until the face arrives, or the block stops changing
			local goal = not measuring and (sign == 1 and job.mx[axis] or job.mn[axis])
			local position, size = b.Position, b.Size
			local start, changedAt = os.clock(), nil
			while not cancelled do
				task.wait()
				local now = os.clock()
				local nb = liveBrick(job)
				if nb and (nb ~= b or nb.Position ~= position or nb.Size ~= size) then
					b, position, size = nb, nb.Position, nb.Size
					job.lastPos = position
					changedAt = now
				end
				if changedAt then
					if not goal or math.abs(faceCoord(b, axis, sign) - goal) < 0.02 or now - changedAt > lag() + 0.2 then
						break
					end
				elseif now - start > patience() then
					break
				end
			end
			if cancelled then
				return false
			end

			local moved = (faceCoord(b, axis, sign) - before) * sign
			job.far = not changedAt -- no answer: maybe too far away, so come closer
			if not changedAt then
				stuck = stuck + 1
				if stuck == 1 then
					refresh("Shape")
				elseif stuck == 3 and not flipped then
					flipped = true
					learned.invert = not learned.invert
				elseif stuck >= 5 then
					return false
				end
			else
				stuck = 0
				if measuring then
					if math.abs(moved) > 0.01 and math.abs(moved) <= 4 then
						learned.step = math.abs(moved)
						learned.invert = (word == "increase") ~= (moved > 0)
					end
				elseif moved * err < 0 or math.abs(moved) > sent * step + 0.05 then
					learned.step = nil -- not what was measured before
				elseif math.abs(moved) < sent * step - 0.05 then
					-- Some calls were ignored. One lost call is just lag; several close together
					-- mean the game wants more time between them.
					misses = misses + 1
					if misses >= 2 and os.clock() - lastSlowdown > 2 then
						lastSlowdown, misses, hits = os.clock(), 0, 0
						local gap = math.max(CONFIG.SHAPE_GAP, learned.gap or 0)
						if gap >= 0.3 then
							learned.oneByOne = true
						else
							learned.gap = math.min(0.3, gap * 1.3)
						end
					end
				else
					hits = hits + sent
					if hits >= 30 then -- going well again: speed back up
						misses, hits = 0, 0
						if learned.gap then
							learned.gap = math.max(CONFIG.SHAPE_GAP, learned.gap * 0.85)
						end
					end
				end
			end
		end
		return false
	end

	-------------------------------- placing

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.IgnoreWater = true

	local function paintPenalty(job, source)
		return painted(job, source) and 0 or 0.02
	end

	-- every way of putting a block in this spot, quickest first
	local function methods(job)
		local list, blockedByFlight = {}, false
		local size = job.mx - job.mn
		local function add(mode, inst, face, hit, position, landSize, extra, key)
			local mn, mx = position - landSize / 2, position + landSize / 2
			if mn.Y < job.floor - 0.05 or not boxOverlaps(mn, mx, job.mn, job.mx) then
				return
			end
			local ok, inFlight = roomFor(mn, mx)
			if not ok then
				blockedByFlight = blockedByFlight or inFlight
				return
			end
			table.insert(list, {
				mode = mode, inst = inst, face = face, hit = hit, pos = position, mn = mn, mx = mx, key = key,
				cost = reshapesFrom(position, landSize, job) * CONFIG.SHAPE_GAP + extra + (hit - job.tpos).Magnitude * 0.0001,
			})
		end

		-- copy one of your blocks: the copy lands right beside it, same size and paint
		for _, p in ipairs(partsAt(job.tpos, size + Vector3.new(8, 8, 8))) do
			local other = claimed[p]
			if isMine(p) and brickOwner[p] and not (other and not other.done) then
				for _, a in ipairs(AXES) do
					for _, s in ipairs({ -1, 1 }) do
						add("normal", p, FACE[a][s], p.Position + UNIT[a] * (s * p.Size[a] / 2),
							p.Position + UNIT[a] * (s * p.Size[a]), p.Size, 0.04 + paintPenalty(job, p),
							string.format("%g,%g,%g%s%d", p.Position.X, p.Position.Y, p.Position.Z, a, s))
					end
				end
			end
		end

		-- click a surface that touches the spot
		local skip = { state.holo }
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character then
				table.insert(skip, player.Character)
			end
		end
		rayParams.FilterDescendantsInstances = skip
		local low = job.mn + Vector3.new(0.5, 0.5, 0.5)
		local detail = learned.detail or Vector3.new(1, 1, 1)
		local function probe(a, s)
			local b, c = a == "X" and "Y" or "X", a == "Z" and "Y" or "Z"
			local base = s == 1 and low + UNIT[a] * (size[a] - 1) or low
			for i = 0, math.floor(size[b] + 0.5) - 1 do
				for j = 0, math.floor(size[c] + 0.5) - 1 do
					local result = workspace:Raycast(base + UNIT[b] * i + UNIT[c] * j, UNIT[a] * (s * 1.1), rayParams)
					if result then
						return result
					end
				end
			end
			return nil
		end
		for _, d in ipairs({ { "Y", -1 }, { "X", -1 }, { "X", 1 }, { "Z", -1 }, { "Z", 1 }, { "Y", 1 } }) do
			local a, s = d[1], d[2]
			local result = probe(a, s)
			if result then
				local hit, n = result.Position, result.Normal
				-- on ground of uneven height a small block put on a SIDE face lands off-line
				if a == "Y" or math.abs(job.floor - math.floor(job.floor + 0.5)) < 0.05 then
					add("detailed", result.Instance, FACE[a][-s], hit, hit + n * (detail[a] / 2), detail, 0.06, "d" .. a .. s)
				end
				local root = bricksRoot()
				if not (root and result.Instance:IsDescendantOf(root)) then
					-- on the map a normal click makes a full block in the grid cell in front
					local c = {}
					for _, axis in ipairs(AXES) do
						if axis == a then
							c[axis] = hit[axis] - s * G / 2
						else
							c[axis] = math.floor(hit[axis] / G) * G + G / 2
						end
					end
					add("normal", result.Instance, FACE[a][-s], hit, Vector3.new(c.X, c.Y, c.Z),
						Vector3.new(G, G, G), 0.06, "n" .. a .. s)
				end
			end
		end
		table.sort(list, function(x, y)
			return x.cost < y.cost
		end)
		return list, blockedByFlight
	end

	local function awaitBrick(request, before, seconds)
		local start = os.clock()
		while true do
			local best, bestD
			local late = os.clock() - start > seconds
			local window = late and 8 or 3.2
			for _, p in ipairs(partsAt(request.pos, Vector3.new(window, window, window))) do
				if not before[p] and not claimed[p] and isMine(p) then
					local d = (p.Position - request.pos).Magnitude
					local nearest = closestPending(p.Position)
					if d <= (late and 4 or 1.6) and nearest == request and (not bestD or d < bestD) then
						best, bestD = p, d
					end
				end
			end
			if best or late or cancelled then
				return best
			end
			task.wait()
		end
	end

	-- true = there is a block for this job, "later" = wait for another call first
	local function place(job)
		if liveBrick(job) then
			return true
		end
		local tried = {}
		for attempt = 1, CONFIG.TRIES do
			if cancelled then
				return false
			end
			local existing = findExisting(job)
			if existing then
				claim(job, existing)
				return true
			end
			if attempt == 2 then
				refresh("Build")
			end
			local event = remote("Build")
			pace()
			local list, inFlight = methods(job)
			local m
			for _, option in ipairs(list) do
				if not tried[option.key] then
					m = option
					break
				end
			end
			m = m or list[1]
			if not m then
				return inFlight and "later" or false
			end
			local before = {}
			for _, p in ipairs(partsAt(m.pos, Vector3.new(8, 8, 8))) do
				before[p] = true
			end
			local request = { pos = m.pos }
			local space = { mn = m.mn, mx = m.mx }
			pending[request], reserved[space] = true, true
			local distance, sent = distTo(m.hit), os.clock()
			event:FireServer(m.inst, m.face, m.hit, m.mode)
			local brick = awaitBrick(request, before, patience())
			pending[request], reserved[space] = nil, nil
			if brick then
				peak = math.max(os.clock() - sent, (peak or 0) * 0.95)
				if m.mode == "detailed" and math.max(brick.Size.X, brick.Size.Y, brick.Size.Z) < G then
					learned.detail = brick.Size
				end
				if lineable(job, brick) then
					claim(job, brick)
					return true
				end
				Builder.delete({ brick }) -- it landed off-line: remove it and try another way
			end
			tried[m.key] = true
			if attempt >= 2 and distance > 10 and not cancelled then
				reach = math.max(10, math.min(reach, distance - 1)) -- this game may have a shorter range
			end
		end
		return false
	end

	-------------------------------- order

	-- Works out which block each block is made from: ground first, then spreading out,
	-- preferring copies that need no reshaping.
	local function plan(jobs)
		local cells = {}
		local function key(x, y, z)
			return string.format("%g,%g,%g", x, y, z)
		end
		for _, job in ipairs(jobs) do
			for x = job.mn.X, job.mx.X - 0.5 do
				for y = job.mn.Y, job.mx.Y - 0.5 do
					for z = job.mn.Z, job.mx.Z - 0.5 do
						cells[key(x, y, z)] = job
					end
				end
			end
		end
		local function touching(job)
			local found, list = {}, {}
			local function look(x, y, z)
				local other = cells[key(x, y, z)]
				if other and other ~= job and not found[other] then
					found[other] = true
					table.insert(list, other)
				end
			end
			local mn, mx = job.mn, job.mx
			for x = mn.X, mx.X - 0.5 do
				for z = mn.Z, mx.Z - 0.5 do
					look(x, mn.Y - 1, z)
					look(x, mx.Y, z)
				end
				for y = mn.Y, mx.Y - 0.5 do
					look(x, y, mn.Z - 1)
					look(x, y, mx.Z)
				end
			end
			for y = mn.Y, mx.Y - 0.5 do
				for z = mn.Z, mx.Z - 0.5 do
					look(mn.X - 1, y, z)
					look(mx.X, y, z)
				end
			end
			return list
		end
		local function fresh(job)
			local s = job.mx - job.mn
			return reshapes(s.X, s.Y, s.Z) * CONFIG.SHAPE_GAP + 0.06
		end
		local function from(source, job)
			local best = fresh(job)
			local size = source.mx - source.mn
			for _, a in ipairs(AXES) do
				for _, s in ipairs({ -1, 1 }) do
					local position = source.tpos + UNIT[a] * (s * size[a])
					if boxOverlaps(position - size / 2, position + size / 2, job.mn, job.mx) then
						local same = source.color == job.color and source.material == job.material
						local cost = reshapesFrom(position, size, job) * CONFIG.SHAPE_GAP + 0.04 + (same and 0 or 0.02)
						best = math.min(best, cost)
					end
				end
			end
			return best
		end

		-- Parts that only touch corner to corner (the queen's crown) have no face to build
		-- against. Find the shortest line of spare studs to them; they are deleted afterwards.
		local SIDES = { UNIT.X, -UNIT.X, UNIT.Y, -UNIT.Y, UNIT.Z, -UNIT.Z }
		local function supportsFor(job, isBuilt)
			local queue, from, seen = {}, {}, {}
			local function visit(x, y, z, parent)
				local k = key(x, y, z)
				if seen[k] or cells[k] or y < job.floor - 0.5 then
					return
				end
				seen[k] = true
				local at = Vector3.new(x, y, z)
				from[at] = parent
				table.insert(queue, at)
			end
			for x = job.mn.X, job.mx.X - 0.5 do
				for y = job.mn.Y, job.mx.Y - 0.5 do
					for z = job.mn.Z, job.mx.Z - 0.5 do
						for _, d in ipairs(SIDES) do
							visit(x + d.X, y + d.Y, z + d.Z, nil)
						end
					end
				end
			end
			local head = 1
			while queue[head] and head < 4000 do
				local at = queue[head]
				head = head + 1
				local touches, onto = at.Y <= job.floor + 0.5, nil
				for _, d in ipairs(SIDES) do
					local other = cells[key(at.X + d.X, at.Y + d.Y, at.Z + d.Z)]
					if other and isBuilt(other) then
						touches, onto = true, other
					end
				end
				if touches then
					local chain = {}
					while at do
						local support = {
							mn = at, mx = at + Vector3.new(1, 1, 1), tpos = at + Vector3.new(0.5, 0.5, 0.5),
							color = job.color, material = job.material, owner = job.owner, floor = job.floor,
							temporary = true, parent = onto, done = false, started = false,
						}
						cells[key(at.X, at.Y, at.Z)] = support
						table.insert(chain, support)
						onto = support
						at = from[at]
					end
					return chain
				end
				for _, d in ipairs(SIDES) do
					visit(at.X + d.X, at.Y + d.Y, at.Z + d.Z, at)
				end
			end
			return {}
		end

		local cost, waiting, order = {}, {}, {}
		local function relax(source)
			for _, other in ipairs(touching(source)) do
				if waiting[other] then
					local c = from(source, other)
					if not cost[other] or c < cost[other] then
						cost[other], other.parent = c, source
					end
				end
			end
		end
		for _, job in ipairs(jobs) do
			job.parent = nil
			if liveBrick(job) then
				table.insert(order, job) -- already standing and only needs repainting: no supports
			else
				waiting[job] = true
				if job.mn.Y <= job.floor + 0.5 then
					cost[job] = fresh(job)
				end
			end
		end
		local standing = #order
		for i = 1, standing do
			relax(order[i])
		end
		for _ = 1, #jobs - standing do
			local pick
			for _, job in ipairs(jobs) do
				if waiting[job] and cost[job] and (not pick or cost[job] < cost[pick]) then
					pick = job
				end
			end
			if not pick then
				for _, job in ipairs(jobs) do
					if waiting[job] and (not pick or job.mn.Y < pick.mn.Y) then
						pick = job
					end
				end
				for _, support in ipairs(supportsFor(pick, function(other)
					return not waiting[other]
				end)) do
					table.insert(order, support)
					pick.parent = support
				end
			end
			waiting[pick] = nil
			table.insert(order, pick)
			relax(pick)
		end
		return order
	end

	-------------------------------- building

	local function work(job)
		local result = place(job)
		if result == true then
			resize(job)
			if not job.temporary then
				dress(job)
			end
		end
		return result
	end

	local function isBad(job)
		local b = liveBrick(job)
		if job.temporary then
			return not b
		end
		return not b or wrongSize(job, b) or not painted(job, b)
	end

	-- a block that is still standing but has been repainted or reshaped
	function Builder.spoiled(job)
		local b = liveBrick(job)
		return b ~= nil and (wrongSize(job, b) or not painted(job, b))
	end

	-- may this block be started yet?
	local function ready(job, now)
		if now < (job.after or 0) or (job.parent and not job.parent.done) then
			return false
		end
		if job.needs then
			for _, other in ipairs(job.needs) do
				if not other.done then
					return false
				end
			end
		end
		return true
	end

	-- where to be for the blocks that are coming up: the middle of the next few, so that
	-- your character drifts along as they get done instead of jumping from spot to spot
	local function hover(queue, head)
		local first, sum, n, looked = nil, Vector3.zero, 0, 0
		for i = head, #queue do
			local job = queue[i]
			if not job.started then
				first = first or job
				if (job.tpos - first.tpos).Magnitude < reach then
					sum, n = sum + job.tpos, n + 1
				end
				looked = looked + 1
				if n >= 14 or looked >= 40 then
					break
				end
			end
		end
		if not first then
			return nil
		end
		local spot = sum / n
		local lean = first.middle - spot
		if lean.Magnitude > reach * 0.25 then
			lean = lean.Unit * (reach * 0.25)
		end
		spot = spot + lean + Vector3.new(0, math.min(6, reach * 0.35), 0)
		local away = spot - first.tpos
		if away.Magnitude > reach * 0.6 then
			spot = first.tpos + away.Unit * (reach * 0.6)
		end
		return spot
	end

	-- as far towards "spot" as you can go without leaving a block that is still being worked on
	local function tether(spot, active)
		local from = mover.pos
		local function fine(t)
			local p = from + (spot - from) * t
			for job in pairs(active) do
				if (p - job.tpos).Magnitude > math.max(reach - 2, (from - job.tpos).Magnitude) then
					return false
				end
			end
			return true
		end
		if fine(1) then
			return spot
		end
		local low, high = 0, 1
		for _ = 1, 7 do
			local mid = (low + high) / 2
			if fine(mid) then
				low = mid
			else
				high = mid
			end
		end
		return from + (spot - from) * low
	end

	-- One continuous pass: blocks are started as they come within reach while your character
	-- keeps gliding, and each one is checked shortly after it is done.
	local function run(queue, label, tally)
		local active, count, head, finished = {}, 0, 1, 0
		local checks, nextCheck = {}, 1
		local failure = nil
		for i, job in ipairs(queue) do
			job.index = i
		end
		local function start(job)
			job.started = true
			active[job], count = true, count + 1
			task.spawn(function()
				local ok, result = pcall(work, job)
				active[job], count, job.far = nil, count - 1, nil
				if not ok then
					failure = result
				elseif result == "later" then
					job.started, job.after = false, os.clock() + 0.1
					head = math.min(head, job.index)
				else
					job.done = true
					finished = finished + 1
					if result == true then
						tally.good, tally.bad = tally.good + 1, 0
						if not job.temporary then
							table.insert(checks, { job = job, at = os.clock() + lag() })
						end
					else
						tally.bad = tally.bad + 1
						if tally.good == 0 and tally.bad >= 8 then
							failure = "The game isn't accepting blocks here. Check you have the Build tool and pick open, flat ground"
						end
					end
				end
			end)
		end
		while true do
			local now = os.clock()
			while checks[nextCheck] and checks[nextCheck].at <= now do
				local job = checks[nextCheck].job
				nextCheck = nextCheck + 1
				if not cancelled and job.done and (job.redone or 0) < 2 and isBad(job) then
					job.redone = (job.redone or 0) + 1
					job.done, job.started, job.after = false, false, 0
					finished = finished - 1
					head = math.min(head, job.index)
				end
			end
			if cancelled or failure then
				if count == 0 then
					break
				end
			else
				while queue[head] and queue[head].started do
					head = head + 1
				end
				local looked = 0
				for i = head, #queue do
					if count >= CONFIG.PARALLEL or looked >= 300 then
						break
					end
					local job = queue[i]
					if not job.started then
						looked = looked + 1
						if ready(job, now) and rangeTo(job.tpos) <= reach - 2 then
							start(job)
						end
					end
				end
				local spot = hover(queue, head)
				for job in pairs(active) do
					if job.far then
						spot = job.tpos + Vector3.new(0, math.min(6, reach * 0.35), 0)
						break
					end
				end
				if spot and (mover.root or takeHold()) then
					mover.speed = count > 0 and CONFIG.GLIDE_SPEED or CONFIG.FLY_SPEED
					mover.target = tether(spot, active)
				end
				if finished >= #queue and count == 0 and not checks[nextCheck] then
					break
				end
			end
			setStatus(label .. " " .. finished .. "/" .. #queue)
			task.wait()
		end
		if failure then
			error(failure, 0)
		end
	end

	-- remembers every block of yours that appears while the script is working
	state.made = state.made or {}
	state.zones = state.zones or {}
	connect(workspace.DescendantAdded, function(part)
		if (busy or os.clock() - lastWork < 6) and part:IsA("BasePart") and isMine(part) then
			state.made[part] = true
		end
	end)

	Builder.live, Builder.claim = liveBrick, claim

	-- returns how many blocks are missing or wrong
	function Builder.build(jobs, label)
		if #jobs == 0 then
			return 0
		end
		-- one group per piece or board area, in the order given
		local groups, byKey = {}, {}
		for _, job in ipairs(jobs) do
			local key = job.group or job.owner
			local group = byKey[key]
			if not group then
				group = {}
				byKey[key] = group
				table.insert(groups, group)
			end
			job.tpos = (job.mn + job.mx) / 2
			job.floor = job.floor or job.owner.baseY
			job.done, job.started, job.after, job.redone, job.needs = false, false, 0, 0, nil
			table.insert(group, job)
		end
		local queue, supports, tops = {}, {}, {}
		local function cell(x, y, z)
			return string.format("%.1f,%.1f,%.1f", x, y, z)
		end
		for i, group in ipairs(groups) do
			-- a piece built in the same pass as the board waits for the squares under it
			for _, job in ipairs(group) do
				local seen = {}
				for x = job.mn.X, job.mx.X - 0.5 do
					for z = job.mn.Z, job.mx.Z - 0.5 do
						local under = tops[cell(x, job.mn.Y, z)]
						if under and under.owner ~= job.owner and not seen[under] then
							seen[under] = true
							job.needs = job.needs or {}
							table.insert(job.needs, under)
						end
					end
				end
			end
			local mn, mx = group[1].mn, group[1].mx
			for _, job in ipairs(group) do
				mn = Vector3.new(math.min(mn.X, job.mn.X), math.min(mn.Y, job.mn.Y), math.min(mn.Z, job.mn.Z))
				mx = Vector3.new(math.max(mx.X, job.mx.X), math.max(mx.Y, job.mx.Y), math.max(mx.Z, job.mx.Z))
				if job.group then
					for x = job.mn.X, job.mx.X - 0.5 do
						for z = job.mn.Z, job.mx.Z - 0.5 do
							tops[cell(x, job.mx.Y, z)] = job
						end
					end
				end
			end
			local middle = (mn + mx) / 2
			for _, job in ipairs(plan(group)) do
				if job.temporary then
					table.insert(supports, job)
				end
				job.middle = Vector3.new(middle.X, job.tpos.Y, middle.Z)
				table.insert(queue, job)
			end
			table.insert(state.zones, { mn = mn - Vector3.new(4, 1, 4), mx = mx + Vector3.new(4, 4, 4) })
			while #state.zones > 250 do
				table.remove(state.zones, 1)
			end
			if i % 4 == 0 then
				task.wait()
			end
		end

		holdAll()
		if not remoteOf(findTool("Build")) then
			error("Can't find your Build tool", 0)
		end
		local tally = { good = 0, bad = 0 }
		run(queue, label, tally)

		-- one last look over everything
		for _ = 1, 2 do
			if cancelled then
				break
			end
			task.wait(lag())
			local again = {}
			for _, job in ipairs(queue) do
				if isBad(job) and not (job.temporary and job.done and job.brick) then
					job.done, job.started, job.after, job.redone = false, false, 0, 0
					table.insert(again, job)
				end
			end
			if #again == 0 then
				break
			end
			run(again, "Fixing", tally)
		end

		local bad = 0
		if not cancelled then
			for _, job in ipairs(queue) do
				if not job.temporary and isBad(job) then
					bad = bad + 1
				end
			end
		end
		-- the temporary supports are taken away again
		local spare = {}
		for _, job in ipairs(supports) do
			local b = liveBrick(job)
			if b then
				table.insert(spare, b)
			end
		end
		if #spare > 0 and not cancelled then
			Builder.delete(spare)
			for _, part in ipairs(spare) do
				if not Builder.standing(part) then
					brickOwner[part] = nil
				end
			end
		end
		return bad
	end

	-------------------------------- deleting

	local function deleteRemote()
		for _, name in ipairs({ "delete", "delet", "remov", "eras", "destroy" }) do
			for _, box in ipairs({ LP:FindFirstChildOfClass("Backpack"), LP.Character }) do
				for _, tool in ipairs(box:GetChildren()) do
					if tool:IsA("Tool") and string.find(string.lower(tool.Name), name, 1, true) then
						local event = remoteOf(tool)
						if not event then
							for _, d in ipairs(tool:GetDescendants()) do
								if d:IsA("RemoteEvent") then
									event = d
									break
								end
							end
						end
						if event then
							return event, tool.Name
						end
					end
				end
			end
		end
		return nil
	end

	local function standing(p)
		local root = bricksRoot()
		return p.Parent ~= nil and root ~= nil and p:IsDescendantOf(root)
	end
	Builder.standing = standing

	-- your blocks whose middle is inside this box
	function Builder.blocksIn(mn, mx)
		local out = {}
		local folder = myFolder()
		for _, p in ipairs(partsAt((mn + mx) / 2, mx - mn)) do
			local at = p.Position
			if at.X > mn.X and at.X < mx.X and at.Y > mn.Y and at.Y < mx.Y and at.Z > mn.Z and at.Z < mx.Z
				and isMine(p) and (folder or state.made[p]) then
				table.insert(out, p)
			end
		end
		return out
	end

	local function alive(list)
		local out = {}
		for _, p in ipairs(list) do
			if standing(p) then
				table.insert(out, p)
			end
		end
		return out
	end

	-- fires the delete call at each block, "rate" calls a second
	local function volley(event, list, rate)
		local started, sent, burst = os.clock(), 0, math.max(5, math.floor(rate / 16))
		for i = #list, 1, -1 do
			while not cancelled and sent >= (os.clock() - started) * rate + burst do
				task.wait()
			end
			if cancelled then
				return
			end
			local p = list[i]
			if p.Parent then
				Grief.ours(p, 10)
				event:FireServer(p, p.Position + Vector3.new(0, p.Size.Y / 2, 0))
				sent = sent + 1
			end
		end
	end

	-- wait until everything is gone, or removals stop arriving
	local function settle(list)
		local left = alive(list)
		local quiet = os.clock()
		while #left > 0 and not cancelled and os.clock() - quiet < lag() + 0.3 do
			task.wait()
			local now = alive(left)
			if #now < #left then
				left, quiet = now, os.clock()
			end
		end
	end

	-- Deletes every block in the list, sending again until the game has removed them all.
	-- Deletes from where you stand; only if the game refuses does your character go closer.
	function Builder.delete(list)
		local todo = alive(list)
		if #todo == 0 then
			return 0
		end
		local event, name = deleteRemote()
		if not event then
			error("Can't find your Delete tool", 0)
		end
		-- every delete starts from where you stand, at full speed. Slowing down or walking
		-- closer only lasts for this delete, so one lag spike can't make later ones slow
		local limit, rate = math.huge, CONFIG.DELETE_RATE
		local stalls, rounds = 0, 0
		while #todo > 0 and not cancelled and stalls < 7 and rounds < 300 do
			rounds = rounds + 1
			local near = {}
			for _, p in ipairs(todo) do
				if distTo(p.Position) <= limit then
					table.insert(near, p)
				end
			end
			if #near == 0 then
				-- this game only deletes close by: go to the nearest one that is left
				local best, bestD
				for _, p in ipairs(todo) do
					local d = distTo(p.Position)
					if not bestD or d < bestD then
						best, bestD = p, d
					end
				end
				flyTo(best.Position + Vector3.new(0, math.min(3, limit * 0.4), 0))
				for _, p in ipairs(todo) do
					if distTo(p.Position) <= limit then
						table.insert(near, p)
					end
				end
				if #near == 0 then
					near = { best }
				end
			end
			setStatus("Deleting... " .. #todo .. " left")
			volley(event, near, rate)
			settle(near)
			local removedFar, leftNear, left = 0, math.huge, 0
			for _, p in ipairs(near) do
				local d = distTo(p.Position)
				if standing(p) then
					left, leftNear = left + 1, math.min(leftNear, d)
				else
					removedFar = math.max(removedFar, d)
				end
			end
			-- a game with a short delete range: remember it, unless something farther off goes
			if learned.deleteReach and removedFar > learned.deleteReach + 1 then
				learned.deleteReach = nil
			end
			if left < #near then
				stalls = 0
				if left > 0 then
					if leftNear > removedFar - 0.5 and rounds == 1 then
						limit = math.max(4, removedFar) -- only the far ones stayed
						learned.deleteReach = limit
					else
						rate = math.max(25, rate * 0.6) -- the game drops calls sent this fast
					end
				end
			elseif not cancelled and rounds == 1 and learned.deleteReach and leftNear > learned.deleteReach then
				limit = learned.deleteReach -- all too far away: walk over, as last time
			elseif not cancelled then
				stalls = stalls + 1
				if stalls == 1 then
					hold(name) -- some tools only start working once they have been held
					task.wait(0.3)
				elseif stalls == 2 then
					task.wait(0.8) -- the game may want a breather
				else
					limit = math.max(4, math.min(limit, leftNear) * 0.6)
				end
			end
			todo = alive(todo)
		end
		return #todo
	end
end

---------------------------------------------------------------- board and pieces

local UP = Vector3.new(0, 1, 0)
local DIRS = { Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1) }
local CODE = { Pawn = 1, Knight = 2, Bishop = 3, Rook = 4, Queen = 5, King = 6 }
local KINDS = { "Pawn", "Rook", "Knight", "Bishop", "Queen", "King" }
local BACK_RANK = { "Rook", "Knight", "Bishop", "Queen", "King", "Bishop", "Knight", "Rook" }

local function rightOf(forward)
	return Vector3.new(-forward.Z, 0, forward.X)
end

local function squarePos(sq)
	local board = state.board
	local fw = DIRS[board.dir]
	local f, r = sq % 8, math.floor(sq / 8)
	return board.center + rightOf(fw) * ((f - 3.5) * 12) + fw * ((r - 3.5) * 12) + UP * 4
end

local function squareAt(position)
	local board = state.board
	if not board then
		return nil
	end
	local fw = DIRS[board.dir]
	local rel = position - board.center
	local f = math.floor(rel:Dot(rightOf(fw)) / 12 + 4)
	local r = math.floor(rel:Dot(fw) / 12 + 4)
	if f < 0 or f > 7 or r < 0 or r > 7 then
		return nil
	end
	return r * 8 + f
end

local function homePiece(sq)
	local f, r = sq % 8, math.floor(sq / 8)
	if r == 0 then
		return BACK_RANK[f + 1], "white"
	elseif r == 1 then
		return "Pawn", "white"
	elseif r == 6 then
		return "Pawn", "black"
	elseif r == 7 then
		return BACK_RANK[f + 1], "black"
	end
	return nil
end

local function pieceOn(sq)
	for _, p in ipairs(state.pieces) do
		if p.sq == sq then
			return p
		end
	end
	return nil
end

local function facingFor(color, forward)
	return color == "white" and forward or -forward
end

local function newPiece(kind, color, sq, pos, facing)
	return { kind = kind, color = color, sq = sq, pos = pos, facing = facing, baseY = pos.Y, bricks = {}, moved = false }
end

local function homeSetup(sq)
	local kind, color = homePiece(sq)
	local piece = newPiece(kind, color, sq, squarePos(sq), facingFor(color, DIRS[state.board.dir]))
	return piece
end

-- world-space boxes of a piece (the blueprint's front is -Z)
local function pieceJobs(piece, jobs)
	jobs = jobs or {}
	local fw = piece.facing
	local right = rightOf(fw)
	local boxes = BLUEPRINTS[piece.kind]
	for _, b in ipairs(boxes) do
		local a = piece.pos + right * b[1] + UP * b[2] - fw * b[3]
		local c = piece.pos + right * (b[1] + b[4]) + UP * (b[2] + b[5]) - fw * (b[3] + b[6])
		-- heights are not rounded: the ground is not always on a whole stud
		table.insert(jobs, {
			mn = Vector3.new(round(math.min(a.X, c.X)), math.min(a.Y, c.Y), round(math.min(a.Z, c.Z))),
			mx = Vector3.new(round(math.max(a.X, c.X)), math.max(a.Y, c.Y), round(math.max(a.Z, c.Z))),
			color = piece.color == "black" and CONFIG.BLACK[b.c] or fromHex(b.c),
			material = b.m,
			owner = piece,
			floor = piece.pos.Y,
		})
	end
	piece.count = #boxes
	return jobs
end

local function boardJobs(board)
	local fw = DIRS[board.dir]
	local right = rightOf(fw)
	local jobs = {}
	-- in areas of 2 x 2 squares, snaking, so your character hardly has to move
	for zr = 0, 3 do
		for step = 0, 3 do
			local zf = zr % 2 == 0 and step or 3 - step
			for r = zr * 2, zr * 2 + 1 do
				for f = zf * 2, zf * 2 + 1 do
					for i = 0, 2 do
						for j = 0, 2 do
							local c = board.center + right * ((f - 4) * 12 + 4 * i + 2) + fw * ((r - 4) * 12 + 4 * j + 2)
							table.insert(jobs, {
								mn = Vector3.new(round(c.X - 2), board.center.Y, round(c.Z - 2)),
								mx = Vector3.new(round(c.X + 2), board.center.Y + 4, round(c.Z + 2)),
								color = (f + r) % 2 == 1 and CONFIG.LIGHT or CONFIG.DARK,
								material = "concrete",
								owner = board,
								sq = r * 8 + f,
								group = "area" .. zr .. zf,
							})
						end
					end
				end
			end
		end
	end
	return jobs
end

---------------------------------------------------------------- removing
-- Deleting goes by what is standing in a piece's space, not only by what was tracked,
-- so late, swapped and stray blocks go too.

local function forget(list)
	for _, p in ipairs(list) do
		if not Builder.standing(p) then
			brickOwner[p] = nil
			state.made[p] = nil
		end
	end
end

local function collector()
	local list, seen = {}, {}
	return list, function(p)
		if not seen[p] and Builder.standing(p) then
			seen[p] = true
			table.insert(list, p)
		end
	end
end

-- every block that belongs to this piece
local function blocksOf(piece, add)
	for _, b in ipairs(piece.bricks) do
		add(b)
	end
	local jobs = piece.jobs or pieceJobs(piece)
	local mn, mx = jobs[1].mn, jobs[1].mx
	for _, job in ipairs(jobs) do
		mn = Vector3.new(math.min(mn.X, job.mn.X), math.min(mn.Y, job.mn.Y), math.min(mn.Z, job.mn.Z))
		mx = Vector3.new(math.max(mx.X, job.mx.X), math.max(mx.Y, job.mx.Y), math.max(mx.Z, job.mx.Z))
	end
	-- anything of yours inside its outline that nothing else owns
	for _, p in ipairs(Builder.blocksIn(mn - Vector3.new(0.6, 0.05, 0.6), mx + Vector3.new(0.6, 0.6, 0.6))) do
		if brickOwner[p] == nil or brickOwner[p] == piece then
			add(p)
		end
	end
	-- and anything the script made on its square that ended up off its place
	if state.board and piece.sq then
		local centre = squarePos(piece.sq)
		for _, p in ipairs(Builder.blocksIn(centre - Vector3.new(6, 0.05, 6), centre + Vector3.new(6, 46, 6))) do
			if brickOwner[p] == nil and state.made[p] then
				add(p)
			end
		end
	end
end

-- deletes these pieces down to the last block; returns how many would not go
local function removePieces(pieces)
	local left = 0
	for pass = 1, 3 do
		local list, add = collector()
		for _, piece in ipairs(pieces) do
			blocksOf(piece, add)
		end
		left = #list
		if left == 0 or cancelled then
			break
		end
		left = Builder.delete(list)
		forget(list)
	end
	for _, piece in ipairs(pieces) do
		for i = #piece.bricks, 1, -1 do
			if not Builder.standing(piece.bricks[i]) then
				brickOwner[piece.bricks[i]] = nil
				table.remove(piece.bricks, i)
			end
		end
	end
	if left > 0 and not cancelled then
		setStatus(left .. " bricks would not delete. Move closer and try again")
	end
	return left
end

local function inZone(at)
	for _, z in ipairs(state.zones) do
		if at.X > z.mn.X and at.X < z.mx.X and at.Y > z.mn.Y and at.Y < z.mx.Y and at.Z > z.mn.Z and at.Z < z.mx.Z then
			return true
		end
	end
	return false
end

-- blocks the script made that belong to nothing: late answers, doubles, strays
local function orphans()
	local empty = {}
	local function spot(at)
		return string.format("%.1f,%.1f,%.1f", at.X, at.Y, at.Z)
	end
	local function note(owner)
		for _, job in ipairs(owner.jobs or {}) do
			if job.tpos and not (job.brick and Builder.standing(job.brick)) then
				empty[spot(job.tpos)] = job
			end
		end
	end
	for _, piece in ipairs(state.pieces) do
		note(piece)
	end
	if state.board then
		note(state.board)
	end
	local out = {}
	for p in pairs(state.made) do
		if not Builder.standing(p) then
			state.made[p] = nil
		elseif not brickOwner[p] then
			local job = empty[spot(p.Position)]
			if job and (p.Size - (job.mx - job.mn)).Magnitude < 0.05 then
				Builder.claim(job, p) -- the game swapped a block for a new one: keep it
				empty[spot(p.Position)] = nil
			elseif inZone(p.Position) then
				table.insert(out, p)
			end
		end
	end
	return out
end

local function sweep()
	local list = orphans()
	if #list > 0 then
		Builder.delete(list)
		forget(list)
	end
end

local function report(missing, started)
	if cancelled then
		setStatus("Stopped")
	elseif missing > 0 then
		setStatus(missing .. " blocks failed. Clear the area, then press Reset Board")
	else
		setStatus(string.format("Done in %d seconds", math.floor(os.clock() - started + 0.5)))
	end
end

-- fn may return a message to leave on screen when everything has finished
local function runJob(fn)
	if busy then
		setStatus("Still working... press Stop to cancel")
		return false
	end
	busy, cancelled = true, false
	task.spawn(function()
		local ok, result = pcall(fn)
		if ok and not cancelled then
			local swept, err = pcall(sweep)
			if not swept then
				ok, result = false, err
			end
		end
		pcall(Builder.release)
		busy, lastWork = false, os.clock()
		if not ok then
			setStatus("Error: " .. tostring(result))
			warn(result)
		elseif type(result) == "function" then
			result()
		end
		refreshUI()
		-- a block the game was slow to make can still turn up: look again shortly
		if ok and not cancelled then
			for _, delay in ipairs({ 3, 7 }) do
				task.delay(delay, function()
					if not busy and env.ChessState == state and gui.Parent and #orphans() > 0 then
						local text = status.Text
						runJob(function()
							sweep()
							return function()
								setStatus(text)
							end
						end)
					end
				end)
			end
		end
	end)
	return true
end

local function resetGame()
	state.turn, state.ep, state.lastTo = 1, nil, nil
	Game.new()
end

local function loadBoard(center, dir)
	if state.board then
		setStatus("Board already loaded. Press Unchess first")
		return
	end
	runJob(function()
		local started = os.clock()
		local board = { center = center, dir = dir, baseY = center.Y, bricks = {} }
		board.jobs = boardJobs(board)
		state.board = board
		refreshUI()
		resetGame()
		-- one pass: each area of the board, then the pieces that stand on it
		local jobs, squares, group = {}, {}, nil
		local function addPieces()
			for _, sq in ipairs(squares) do
				if homePiece(sq) then
					local piece = homeSetup(sq)
					piece.jobs = pieceJobs(piece)
					table.insert(state.pieces, piece)
					for _, job in ipairs(piece.jobs) do
						table.insert(jobs, job)
					end
				end
			end
			table.clear(squares)
		end
		for _, job in ipairs(board.jobs) do
			if job.group ~= group then
				addPieces()
				group = job.group
			end
			if not table.find(squares, job.sq) then
				table.insert(squares, job.sq)
			end
			table.insert(jobs, job)
		end
		addPieces()
		local missing = Builder.build(jobs, "Building")
		if not cancelled then
			giveMover()
		end
		return function()
			report(missing, started) -- last, so the result stays on screen
		end
	end)
end

local function intact(piece)
	if #piece.bricks < (piece.count or 1) then
		return false
	end
	local alive = 0
	for _, b in ipairs(piece.bricks) do
		if Builder.standing(b) then
			alive = alive + 1
		end
	end
	return alive >= (piece.count or 1)
end

local function resetBoard()
	if not state.board then
		setStatus("Load the board first")
		return
	end
	runJob(function()
		local keep, missing = {}, {}
		for sq = 0, 63 do
			local kind, color = homePiece(sq)
			if kind then
				local p = pieceOn(sq)
				if p and p.kind == kind and p.color == color and intact(p) then
					keep[p] = true
					p.moved = false
				else
					table.insert(missing, sq)
				end
			end
		end
		local remove = {}
		for _, p in ipairs(state.pieces) do
			if not keep[p] then
				table.insert(remove, p)
			end
		end
		setStatus("Removing moved pieces...")
		removePieces(remove)
		if cancelled then
			return function()
				setStatus("Stopped")
			end
		end
		for _, p in ipairs(remove) do
			table.remove(state.pieces, table.find(state.pieces, p))
		end
		resetGame()
		local started = os.clock()
		local jobs = {}
		for _, job in ipairs(state.board.jobs) do
			if not Builder.live(job) or Builder.spoiled(job) then
				table.insert(jobs, job)
			end
		end
		for piece in pairs(keep) do
			local now = pieceJobs(piece) -- an older copy of the script may have used other colours
			for i, job in ipairs(piece.jobs or {}) do
				if now[i] and (now[i].mn - job.mn).Magnitude < 0.1 then
					job.color = now[i].color
				end
				if Builder.spoiled(job) then
					table.insert(jobs, job)
				end
			end
		end
		for _, sq in ipairs(missing) do
			local piece = homeSetup(sq)
			piece.jobs = pieceJobs(piece)
			table.insert(state.pieces, piece)
			for _, job in ipairs(piece.jobs) do
				table.insert(jobs, job)
			end
		end
		if #jobs == 0 then
			return function()
				setStatus("Board reset")
			end
		end
		local failed = Builder.build(jobs, "Resetting")
		return function()
			report(failed, started)
		end
	end)
end

-- everything /unchess has to remove
local function chessBlocks()
	local list, add = collector()
	for brick in pairs(brickOwner) do
		add(brick)
	end
	for brick in pairs(state.made) do
		if Builder.standing(brick) and inZone(brick.Position) then
			add(brick)
		end
	end
	for _, piece in ipairs(state.pieces) do
		blocksOf(piece, add)
	end
	-- leftovers from earlier: anything in a chess colour inside the board's space
	local board = state.board
	if board then
		local colors = { CONFIG.LIGHT, CONFIG.DARK }
		for _, color in pairs(CONFIG.BLACK) do
			table.insert(colors, color)
		end
		for _, boxes in pairs(BLUEPRINTS) do
			for _, b in ipairs(boxes) do
				table.insert(colors, fromHex(b.c))
			end
		end
		for _, hex in ipairs(OLD_COLORS) do
			table.insert(colors, fromHex(hex))
		end
		local c = board.center
		for _, p in ipairs(Builder.blocksIn(c - Vector3.new(48.5, 0.05, 48.5), c + Vector3.new(48.5, 52, 48.5))) do
			for _, color in ipairs(colors) do
				if math.abs(p.Color.R - color.R) + math.abs(p.Color.G - color.G) + math.abs(p.Color.B - color.B) < 0.02 then
					add(p)
					break
				end
			end
		end
	end
	return list
end

-- the Reset button: with a bot playing there is nearly always a move on the go, so stop it first
local function restartBoard()
	if not (busy and (Bots.of("white") or Bots.of("black"))) then
		resetBoard()
		return
	end
	local match = state.match
	match.hold, cancelled = true, true -- no new bot move while this one is dropped
	task.spawn(function()
		waitFor(function()
			return not busy
		end, 15)
		resetBoard()
		match.hold = false
	end)
end

local function unchess()
	cancelled = true
	task.spawn(function()
		waitFor(function()
			return not busy
		end, 15)
		runJob(function()
			local started = os.clock()
			for _ = 1, 4 do
				local list = chessBlocks()
				if #list == 0 then
					break
				end
				Builder.delete(list)
				forget(list)
				if cancelled then
					return function()
						setStatus("Stopped")
					end
				end
				task.wait(0.3) -- anything still on its way
			end
			local rest = #chessBlocks()
			if rest > 0 then
				return function()
					setStatus(rest .. " bricks would not delete. Move closer and try again")
				end
			end
			table.clear(state.pieces)
			table.clear(brickOwner)
			table.clear(state.made)
			table.clear(state.zones)
			state.board = nil
			resetGame()
			return function()
				setStatus(string.format("Board removed in %d seconds", math.floor(os.clock() - started + 0.5)))
			end
		end)
	end)
end

---------------------------------------------------------------- moves and ratings

local function say(message)
	task.spawn(pcall, function() -- chat can take a moment: nothing waits for it
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			TextChatService.TextChannels.RBXGeneral:SendAsync(message)
		else
			ReplicatedStorage.DefaultChatSystemChatEvents.SayMessageRequest:FireServer(message, "All")
		end
	end)
end

local function engineState()
	local b = table.create(64, 0)
	for _, p in ipairs(state.pieces) do
		if p.sq then
			b[p.sq + 1] = CODE[p.kind] * (p.color == "white" and 1 or -1)
		end
	end
	local function unmoved(sq, kind, color)
		local p = pieceOn(sq)
		return p ~= nil and p.kind == kind and p.color == color and not p.moved
	end
	local cr = 0
	if unmoved(4, "King", "white") then
		cr = cr + (unmoved(7, "Rook", "white") and 1 or 0) + (unmoved(0, "Rook", "white") and 2 or 0)
	end
	if unmoved(60, "King", "black") then
		cr = cr + (unmoved(63, "Rook", "black") and 4 or 0) + (unmoved(56, "Rook", "black") and 8 or 0)
	end
	return { b = b, turn = state.turn, cr = cr, ep = state.ep or -1 }
end

local function colorName(turn)
	return turn == 1 and "white" or "black"
end

---------------------------------------------------------------- saved players and bots

local Store = {}
do
	local HttpService = game:GetService("HttpService")
	local FILE = "ChessData.json"
	local data = env.ChessData
	if not data then
		local ok, saved = pcall(function()
			if isfile and readfile and isfile(FILE) then
				return HttpService:JSONDecode(readfile(FILE))
			end
			return nil
		end)
		if not ok then
			warn("Chess: saved data could not be read: " .. tostring(saved))
		end
		data = ok and type(saved) == "table" and saved or {}
		env.ChessData = data
	end
	data.players = data.players or {}
	data.bots = data.bots or {}
	Store.data = data

	function Store.save()
		Store.dirty = false
		if not writefile then
			return
		end
		local ok, err = pcall(function()
			writefile(FILE, HttpService:JSONEncode(data))
		end)
		if not ok then
			warn("Chess: could not save: " .. tostring(err))
		end
	end

	-- several changes close together are written once
	function Store.later()
		if not Store.dirty then
			Store.dirty = true
			task.delay(5, Store.save)
		end
	end

	function Store.player(id, name)
		local key = tostring(id)
		local p = data.players[key]
		if not p then
			p = { games = 0, wins = 0, losses = 0, draws = 0, moves = {}, kinds = {}, count = 0, captures = 0, positions = 0 }
			data.players[key] = p
		end
		p.name = name or p.name
		return p
	end

	-- one move a person made, for the bot that copies them
	function Store.learn(id, name, position, uci, kind, capture)
		local p = Store.player(id, name)
		local known = p.moves[position]
		if not known and p.positions < 1500 then
			known = {}
			p.moves[position] = known
			p.positions = p.positions + 1
		end
		if known then
			known[uci] = (known[uci] or 0) + 1
		end
		p.count = p.count + 1
		p.kinds[kind] = (p.kinds[kind] or 0) + 1
		if capture then
			p.captures = p.captures + 1
		end
		Store.later()
	end
end

---------------------------------------------------------------- Stockfish

local Analyst = {}
do
	local HttpService = game:GetService("HttpService")
	local LETTERS = { "p", "n", "b", "r", "q", "k" }
	local cache, kept = {}, 0
	local down = {} -- a server that fails twice in a row is left alone for a minute
	local sideToMove -- does stockfish.online score for the side to move, or for White?
	local send = request or http_request or (syn and syn.request)

	function Analyst.square(sq)
		return string.char(97 + sq % 8) .. (math.floor(sq / 8) + 1)
	end

	function Analyst.fen(s)
		local rows = {}
		for r = 7, 0, -1 do
			local row, gap = "", 0
			for f = 0, 7 do
				local p = s.b[r * 8 + f + 1]
				if p == 0 then
					gap = gap + 1
				else
					if gap > 0 then
						row, gap = row .. gap, 0
					end
					local letter = LETTERS[math.abs(p)]
					row = row .. (p > 0 and string.upper(letter) or letter)
				end
			end
			if gap > 0 then
				row = row .. gap
			end
			table.insert(rows, row)
		end
		local castle = ""
		for i, letter in ipairs({ "K", "Q", "k", "q" }) do
			if bit32.band(s.cr, 2 ^ (i - 1)) ~= 0 then
				castle = castle .. letter
			end
		end
		return table.concat(rows, "/") .. " " .. (s.turn == 1 and "w" or "b") .. " " .. (castle == "" and "-" or castle) .. " "
			.. (s.ep and s.ep >= 0 and Analyst.square(s.ep) or "-") .. " 0 1"
	end

	-- the same position again (who is to move and castling count too)
	function Analyst.key(s)
		return (string.match(Analyst.fen(s), "^(%S+ %S+ %S+)"))
	end

	-- a server that doesn't answer must not hold the game up
	local function timed(fn)
		local done, ok, result = false, false, "timed out"
		task.spawn(function()
			local a, b = pcall(fn)
			done, ok, result = true, a, b
		end)
		local started = os.clock()
		while not done and os.clock() - started < 8 do
			task.wait(0.05)
		end
		return ok, result
	end

	local function ask(fen, depth)
		local body = game:HttpGet("https://stockfish.online/api/s/v2.php?fen=" .. HttpService:UrlEncode(fen) .. "&depth=" .. depth)
		local d = HttpService:JSONDecode(body)
		assert(d.success, "no result")
		return {
			cp = tonumber(d.evaluation) and tonumber(d.evaluation) * 100,
			mate = tonumber(d.mate),
			best = type(d.bestmove) == "string" and string.match(d.bestmove, "([a-h][1-8][a-h][1-8])") or nil,
		}
	end

	local function stockfish(fen, depth)
		if sideToMove == nil then
			-- White is a queen down and Black is to move: below zero means it scores for White
			local probe = ask("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNB1KBNR b KQkq - 0 1", 8)
			sideToMove = (probe.cp or 0) > 0
		end
		local r = ask(fen, depth)
		if sideToMove and r.cp and string.find(fen, " b ", 1, true) then
			r.cp = -r.cp
		end
		return r
	end

	local function chessApi(fen, depth)
		local response = send({
			Url = "https://chess-api.com/v1",
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = HttpService:JSONEncode({ fen = fen, depth = math.min(depth, 18), maxThinkingTime = 100 }),
		})
		local d = HttpService:JSONDecode(response.Body)
		local best = type(d.move) == "string" and string.match(d.move, "^[a-h][1-8][a-h][1-8]")
		assert(best, "no result")
		return { cp = tonumber(d.eval) and tonumber(d.eval) * 100, mate = tonumber(d.mate), best = best }
	end

	-- the script's own engine, for when no server can be reached
	local function builtIn(s)
		local list = Engine.locked(function()
			return Engine.think(s, 6, 40000)
		end)
		local top = list[1]
		if not top then
			return {}
		end
		local r = { best = Analyst.square(top.from) .. Analyst.square(top.to) }
		if math.abs(top.score) > 99000 then
			r.mate = (top.score > 0 and 1 or -1) * s.turn * math.max(1, math.ceil((100000 - math.abs(top.score)) / 2))
		else
			r.cp = top.score * s.turn
		end
		return r
	end

	-- score (White's point of view), forced mate and best move of a position
	function Analyst.look(s, depth)
		local fen = Analyst.fen(s)
		local known = cache[fen]
		if known and known.depth >= depth then
			return known
		end
		local servers = { { "stockfish", stockfish } }
		if send then
			table.insert(servers, { "chess-api", chessApi })
		end
		for _, server in ipairs(servers) do
			local name, fn = server[1], server[2]
			local d = down[name]
			if not (d and d.count >= 2 and os.clock() - d.at < 60) then
				local ok, result = timed(function()
					return fn(fen, depth)
				end)
				if ok and (result.cp or result.mate) then
					down[name] = nil
					Analyst.offline = false
					result.depth = depth
					if kept > 600 then
						table.clear(cache)
						kept = 0
					end
					cache[fen], kept = result, kept + 1
					return result
				end
				down[name] = { count = (d and d.count or 0) + 1, at = os.clock() }
			end
		end
		Analyst.offline = true
		return builtIn(s)
	end

	-- the chance of winning that a score means, for "side" (1 white, -1 black)
	function Analyst.chance(r, side)
		if r.mate and r.mate ~= 0 then
			return r.mate * side > 0 and 1 or 0
		end
		return 1 / (1 + math.exp(-0.00368208 * (r.cp or 0) * side))
	end

	-- the same score in centipawns, with a forced mate counting as a lot
	function Analyst.points(r, side)
		if r.mate and r.mate ~= 0 then
			return r.mate * side > 0 and 1500 or -1500
		end
		return math.max(-1500, math.min(1500, (r.cp or 0) * side))
	end

	-- the bands chess.com uses: how much of the winning chance the move gave away
	function Analyst.judge(m)
		local before, after = Analyst.chance(m.before, m.side), Analyst.chance(m.after, m.side)
		local isBest = m.before.best == m.uci
		local loss = isBest and 0 or math.max(0, before - after)
		if loss < 0.02 and m.sacrifice and after >= 0.5 and before <= 0.97 then
			return "brilliant"
		end
		if isBest then
			-- the one move that works, or a quiet one that makes them pay for a blunder
			local punish = m.given >= 0.2 and not m.capture and after >= 0.65
			return (m.only or punish) and "great" or "best"
		end
		local hadMate = (m.before.mate or 0) * m.side > 0
		local hasMate = (m.after.mate or 0) * m.side > 0
		if hadMate and not hasMate and after >= 0.6 then
			return "miss"
		end
		-- the opponent had just slipped, and the chance was let go
		if loss >= 0.1 and m.given >= 0.1 and before >= 0.55 and after >= 0.4 then
			return "miss"
		end
		if loss < 0.05 then
			return "good"
		elseif loss < 0.1 then
			return "bad"
		elseif loss < 0.2 then
			return "mistake"
		end
		return "blunder"
	end
end

---------------------------------------------------------------- opening book

local Book = {}
do
	-- the main lines of the common openings; a move between two of these positions is a book move
	local LINES = {
		-- 1.e4 e5
		"e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 c2c3 g8f6 d2d3 d7d6 e1g1 e8g8",
		"e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 d2d3 g8f6 c2c3 a7a6 a2a4",
		"e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 c2c3 g8f6 d2d4 e5d4 c3d4 c5b4 b1c3 f6e4 e1g1",
		"e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 b2b4 c5b4 c2c3 b4a5 d2d4",
		"e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 d7d5 e4d5 c6a5 c4b5 c7c6 d5c6 b7c6",
		"e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 d2d3 f8e7 e1g1 e8g8",
		"e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 f1e1 b7b5 a4b3 d7d6 c2c3 e8g8 h2h3",
		"e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 f1e1 b7b5 a4b3 e8g8 c2c3 d7d5",
		"e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f6e4 d2d4 b7b5 a4b3 d7d5 d4e5 c8e6",
		"e2e4 e7e5 g1f3 b8c6 f1b5 g8f6 e1g1 f6e4 d2d4 e4d6 b5c6 d7c6 d4e5 d6f5 d1d8 e8d8",
		"e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5c6 d7c6 e1g1 f7f6 d2d4",
		"e2e4 e7e5 g1f3 b8c6 f1b5 f8c5 c2c3 g8f6",
		"e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 f3d4 g8f6 d4c6 b7c6 e4e5",
		"e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 f3d4 f8c5 c1e3 d8f6 c2c3",
		"e2e4 e7e5 g1f3 b8c6 b1c3 g8f6 f1b5 f8b4 e1g1 e8g8 d2d3 d7d6",
		"e2e4 e7e5 g1f3 g8f6 f3e5 d7d6 e5f3 f6e4 d2d4 d6d5 f1d3",
		"e2e4 e7e5 g1f3 g8f6 d2d4 f6e4 f1d3 d7d5 f3e5",
		"e2e4 e7e5 g1f3 d7d6 d2d4 e5d4 f3d4 g8f6 b1c3 f8e7",
		"e2e4 e7e5 b1c3 g8f6 f2f4 d7d5 f4e5 f6e4 g1f3",
		"e2e4 e7e5 b1c3 g8f6 f1c4 b8c6 d2d3",
		"e2e4 e7e5 f1c4 g8f6 d2d3 b8c6 g1f3",
		"e2e4 e7e5 f2f4 e5f4 g1f3 g7g5",
		-- Sicilian
		"e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6 c1g5 e7e6 f2f4 f8e7",
		"e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6 c1e3 e7e5 d4b3 c8e6 f2f3",
		"e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6 f1e2 e7e5 d4b3 f8e7 e1g1 e8g8",
		"e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 g7g6 c1e3 f8g7 f2f3 e8g8 d1d2 b8c6",
		"e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 b8c6 c1g5 e7e6 d1d2",
		"e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 g8f6 b1c3 e7e5 d4b5 d7d6 c1g5 a7a6 b5a3 b7b5",
		"e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 g7g6 c2c4 f8g7 c1e3 g8f6 b1c3",
		"e2e4 c7c5 g1f3 e7e6 d2d4 c5d4 f3d4 b8c6 b1c3 d8c7",
		"e2e4 c7c5 g1f3 e7e6 d2d4 c5d4 f3d4 a7a6 f1d3",
		"e2e4 c7c5 g1f3 b8c6 f1b5 g7g6 e1g1 f8g7",
		"e2e4 c7c5 g1f3 d7d6 f1b5 c8d7 b5d7 d8d7",
		"e2e4 c7c5 c2c3 d7d5 e4d5 d8d5 d2d4 g8f6 g1f3",
		"e2e4 c7c5 c2c3 g8f6 e4e5 f6d5 d2d4 c5d4 g1f3",
		"e2e4 c7c5 b1c3 b8c6 g2g3 g7g6 f1g2 f8g7 d2d3 d7d6",
		"e2e4 c7c5 d2d4 c5d4 c2c3 d4c3 b1c3",
		-- French, Caro-Kann and the rest of 1.e4
		"e2e4 e7e6 d2d4 d7d5 b1c3 f8b4 e4e5 c7c5 a2a3 b4c3 b2c3 g8e7",
		"e2e4 e7e6 d2d4 d7d5 b1c3 g8f6 c1g5 f8e7 e4e5 f6d7 g5e7 d8e7 f2f4",
		"e2e4 e7e6 d2d4 d7d5 b1d2 g8f6 e4e5 f6d7 f1d3 c7c5 c2c3 b8c6",
		"e2e4 e7e6 d2d4 d7d5 e4e5 c7c5 c2c3 b8c6 g1f3 d8b6",
		"e2e4 e7e6 d2d4 d7d5 e4d5 e6d5 g1f3 g8f6 f1d3",
		"e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5 e4g3 f5g6 h2h4 h7h6 g1f3 b8d7",
		"e2e4 c7c6 d2d4 d7d5 e4e5 c8f5 g1f3 e7e6 f1e2",
		"e2e4 c7c6 d2d4 d7d5 e4d5 c6d5 c2c4 g8f6 b1c3 e7e6 g1f3",
		"e2e4 c7c6 b1c3 d7d5 g1f3 c8g4 h2h3 g4f3 d1f3",
		"e2e4 d7d6 d2d4 g8f6 b1c3 g7g6 g1f3 f8g7 f1e2 e8g8 e1g1",
		"e2e4 g7g6 d2d4 f8g7 b1c3 d7d6",
		"e2e4 d7d5 e4d5 d8d5 b1c3 d5a5 d2d4 g8f6 g1f3 c7c6",
		"e2e4 d7d5 e4d5 g8f6 d2d4 f6d5 g1f3",
		"e2e4 g8f6 e4e5 f6d5 d2d4 d7d6 g1f3",
		-- 1.d4
		"d2d4 d7d5 c2c4 e7e6 b1c3 g8f6 c1g5 f8e7 e2e3 e8g8 g1f3 b8d7",
		"d2d4 d7d5 c2c4 e7e6 b1c3 g8f6 c4d5 e6d5 c1g5",
		"d2d4 d7d5 c2c4 d5c4 g1f3 g8f6 e2e3 e7e6 f1c4 c7c5 e1g1 a7a6",
		"d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 b1c3 d5c4 a2a4 c8f5",
		"d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 b1c3 e7e6 e2e3 b8d7 f1d3 d5c4 d3c4 b7b5",
		"d2d4 d7d5 c2c4 e7e6 b1c3 c7c5 c4d5 e6d5 g1f3 b8c6 g2g3",
		"d2d4 d7d5 c1f4 g8f6 e2e3 c7c5 c2c3 b8c6 b1d2 e7e6 g1f3",
		"d2d4 d7d5 g1f3 g8f6 c1f4 e7e6 e2e3 f8d6",
		"d2d4 d7d5 g1f3 g8f6 e2e3 e7e6 f1d3 c7c5",
		"d2d4 g8f6 g1f3 e7e6 c1f4 c7c5 e2e3",
		"d2d4 g8f6 c1g5 f6e4 g5f4",
		"d2d4 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 d7d6 g1f3 e8g8 f1e2 e7e5 e1g1 b8c6 d4d5 c6e7",
		"d2d4 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 d7d6 f2f3 e8g8 c1e3",
		"d2d4 g8f6 c2c4 g7g6 b1c3 d7d5 c4d5 f6d5 e2e4 d5c3 b2c3 f8g7",
		"d2d4 g8f6 c2c4 e7e6 b1c3 f8b4 e2e3 e8g8 f1d3 d7d5 g1f3 c7c5",
		"d2d4 g8f6 c2c4 e7e6 b1c3 f8b4 d1c2 e8g8 a2a3 b4c3 c2c3",
		"d2d4 g8f6 c2c4 e7e6 g1f3 b7b6 g2g3 c8a6 b2b3 f8b4 c1d2 b4e7",
		"d2d4 g8f6 c2c4 e7e6 g1f3 f8b4 c1d2",
		"d2d4 g8f6 c2c4 e7e6 g2g3 d7d5 f1g2 f8e7 g1f3 e8g8 e1g1 d5c4 d1c2",
		"d2d4 g8f6 c2c4 c7c5 d4d5 e7e6 b1c3 e6d5 c4d5 d7d6 e2e4 g7g6",
		"d2d4 g8f6 c2c4 c7c5 d4d5 b7b5 c4b5 a7a6",
		"d2d4 f7f5 g2g3 g8f6 f1g2 e7e6 g1f3",
		-- flank openings
		"c2c4 e7e5 b1c3 g8f6 g1f3 b8c6 g2g3 d7d5 c4d5 f6d5 f1g2",
		"c2c4 c7c5 g1f3 g8f6 b1c3 b8c6 g2g3 g7g6 f1g2 f8g7 e1g1 e8g8",
		"c2c4 g8f6 b1c3 e7e6 e2e4 d7d5 e4e5",
		"c2c4 c7c6 g1f3 d7d5 e2e3 g8f6",
		"g1f3 d7d5 c2c4 e7e6 g2g3 g8f6 f1g2 f8e7 e1g1",
		"g1f3 d7d5 c2c4 d5d4 e2e3",
		"g1f3 d7d5 g2g3 g8f6 f1g2 e7e6 e1g1 f8e7 d2d3 e8g8 b1d2",
		"g1f3 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 d7d6 d2d4",
		"f2f4 d7d5 g1f3 g8f6 e2e3 g7g6",
		"b2b3 e7e5 c1b2 b8c6 e2e3",
		"g2g3 d7d5 f1g2 g8f6 g1f3",
	}
	Book.lines = LINES
	local RIGHTS = { [0] = 2, [4] = 3, [7] = 1, [56] = 8, [60] = 12, [63] = 4 } -- castling lost when these squares change
	local known

	local function build()
		known = {}
		for _, line in ipairs(LINES) do
			local s = { b = {}, turn = 1, cr = 15, ep = -1 }
			for i = 1, 64 do
				s.b[i] = 0
			end
			for f, code in ipairs({ 4, 2, 3, 5, 6, 3, 2, 4 }) do
				s.b[f], s.b[f + 8], s.b[f + 48], s.b[f + 56] = code, 1, -1, -code
			end
			known[Analyst.key(s)] = true
			for uci in string.gmatch(line, "%S+") do
				local from = (tonumber(string.sub(uci, 2, 2)) - 1) * 8 + string.byte(uci, 1) - 97
				local to = (tonumber(string.sub(uci, 4, 4)) - 1) * 8 + string.byte(uci, 3) - 97
				local piece = s.b[from + 1]
				if math.abs(piece) == 6 and math.abs(to - from) == 2 then -- castling brings the rook over
					local rook = to > from and from + 3 or from - 4
					s.b[math.floor((from + to) / 2) + 1], s.b[rook + 1] = s.b[rook + 1], 0
				elseif math.abs(piece) == 1 and (to - from) % 8 ~= 0 and s.b[to + 1] == 0 then -- en passant
					s.b[to - 8 * s.turn + 1] = 0
				end
				s.b[to + 1], s.b[from + 1] = piece, 0
				for _, sq in ipairs({ from, to }) do
					local lost = RIGHTS[sq]
					if lost then
						s.cr = s.cr - bit32.band(s.cr, lost)
					end
				end
				s.turn = -s.turn
				known[Analyst.key(s)] = true
			end
		end
	end

	function Book.move(before, after)
		if not known then
			build()
		end
		return known[Analyst.key(before)] == true and known[Analyst.key(after)] == true
	end
end

---------------------------------------------------------------- ELO

local Rating = {}
do
	local Q = math.log(10) / 400

	-- Glicko, the system chess.com uses. score: 1 win, 0.5 draw, 0 loss
	function Rating.update(rating, rd, other, otherRd, score)
		rd = math.max(rd, 60)
		local g = 1 / math.sqrt(1 + 3 * Q * Q * otherRd * otherRd / (math.pi * math.pi))
		local expected = 1 / (1 + 10 ^ (-g * (rating - other) / 400))
		local d2 = 1 / (Q * Q * g * g * expected * (1 - expected))
		local total = 1 / (rd * rd) + 1 / d2
		local new = rating + Q / total * g * (score - expected)
		return math.floor(math.max(100, math.min(3200, new)) + 0.5), math.max(60, math.sqrt(1 / total))
	end

	-- what the accuracy of a game is worth: cpLoss = average centipawns given away a move
	function Rating.skill(cpLoss)
		return math.max(100, math.min(2900, 2900 * math.exp(-cpLoss / 95)))
	end

	-- a few moves say little: they count in full from about 20
	function Rating.guess(cpLoss, moves)
		local weight = math.min(1, moves / 20)
		return weight * Rating.skill(cpLoss) + (1 - weight) * 800
	end

	-- the first rating: mostly how well they moved, partly who they beat or lost to
	function Rating.first(skill, score, other)
		other = math.max(skill - 400, math.min(skill + 400, other))
		local result = other + 400 * (2 * score - 1)
		return math.floor(math.max(100, math.min(3000, 0.75 * skill + 0.25 * result)) + 0.5)
	end
end

---------------------------------------------------------------- bots

do
	local BUILT_IN = {
		{ id = "stockfish", name = "Stockfish", elo = 3200, kind = "engine", icon = "Queen", about = "Full strength" },
		{ id = "mittens", name = "Mittens", elo = 3000, kind = "mittens", icon = "Knight", about = "Strong and chatty" },
	}
	local NAMES = { "Pawn", "Knight", "Bishop", "Rook", "Queen", "King" }
	local LINES = {
		start = { "Mrrp. Sit down. This won't take long.", "I warmed the board for you. You're welcome.", "Nine lives, all afternoon. Ready?" },
		take = { "Mine now.", "I knocked it off the table. Oops.", "That one looked lonely." },
		check = { "Boop. Your king is it.", "Your king has a visitor." },
		quiet = { "*purrs*", "Take your time. I'm very comfortable.", "Small steps. Soft paws.", "I can wait. Can your pawns?" },
		win = { "Nap time. Thank you for the game." },
		lose = { "...I meant to do that." },
		draw = { "A draw. I shall pretend I wanted one." },
	}

	function Bots.all()
		local out = table.clone(BUILT_IN)
		for _, bot in ipairs(Store.data.bots) do
			table.insert(out, bot)
		end
		return out
	end

	-- a side taken by a bot is written "bot:<id>"
	function Bots.get(ref)
		if type(ref) ~= "string" or string.sub(ref, 1, 4) ~= "bot:" then
			return nil
		end
		for _, bot in ipairs(Bots.all()) do
			if "bot:" .. bot.id == ref then
				return bot
			end
		end
		return nil
	end

	function Bots.of(color)
		return Bots.get(state.players[color])
	end

	function Bots.create(kind, name, elo, source)
		local n = (Store.data.nextBot or 0) + 1
		Store.data.nextBot = n
		local bot = { id = "c" .. n, kind = kind, name = name, elo = elo, source = source }
		table.insert(Store.data.bots, bot)
		Store.save()
		return bot
	end

	function Bots.remove(bot)
		local i = table.find(Store.data.bots, bot)
		if i then
			table.remove(Store.data.bots, i)
		end
		for _, color in ipairs({ "white", "black" }) do
			if state.players[color] == "bot:" .. bot.id then
				state.players[color] = LP.Name
			end
		end
		Store.save()
	end

	function Bots.say(bot, what)
		if bot and bot.kind == "mittens" then
			local lines = LINES[what]
			say(bot.name .. ": " .. lines[math.random(#lines)])
		end
	end

	-- "e2e4" as a legal move in this position
	local function legal(s, uci)
		if not uci then
			return nil
		end
		local from = (tonumber(string.sub(uci, 2, 2)) - 1) * 8 + string.byte(uci, 1) - 97
		local to = (tonumber(string.sub(uci, 4, 4)) - 1) * 8 + string.byte(uci, 3) - 97
		return Engine.find(s, from, to)
	end

	-- plays like a person of this strength: a short look ahead, then some luck
	local function human(s, elo, taste)
		local depth = elo < 700 and 1 or elo < 1300 and 2 or elo < 1650 and 3 or 4
		local list = Engine.locked(function()
			return Engine.think(s, depth, 40000, true)
		end)
		if #list == 0 then
			return nil
		end
		if elo >= 600 and list[1].score > 99000 then
			return list[1]
		end
		if math.random() < (1000 - elo) / 2200 then
			return list[math.random(#list)]
		end
		local heat = math.max(8, (2100 - elo) / 6)
		local weights, total = {}, 0
		for i, move in ipairs(list) do
			local gap = move.score + (taste and taste(move) or 0) - list[1].score
			weights[i] = math.exp(math.max(-30, math.min(30, gap / heat)))
			total = total + weights[i]
		end
		local roll = math.random() * total
		for i, move in ipairs(list) do
			roll = roll - weights[i]
			if roll <= 0 then
				return move
			end
		end
		return list[1]
	end

	local function engine(s, depth)
		return legal(s, Analyst.look(s, depth).best)
	end

	local function atStrength(s, elo, taste)
		if elo >= 2000 then
			return engine(s, math.max(3, math.min(15, math.floor((elo - 1700) / 100))))
		end
		return human(s, elo, taste)
	end

	-- copies a player: their own move where they've been here before, their habits elsewhere
	local function mimic(s, bot)
		local p = Store.data.players[bot.source]
		if not p then
			return atStrength(s, bot.elo)
		end
		local known = p.moves[Analyst.key(s)]
		if known then
			local choices, total = {}, 0
			for uci, times in pairs(known) do
				local move = legal(s, uci)
				if move then
					table.insert(choices, { move, times })
					total = total + times
				end
			end
			if total > 0 then
				local roll = math.random() * total
				for _, c in ipairs(choices) do
					roll = roll - c[2]
					if roll <= 0 then
						return c[1]
					end
				end
				return choices[1][1]
			end
		end
		local count = math.max(1, p.count)
		return atStrength(s, p.rating or bot.elo, function(move)
			local bonus = 0
			if s.b[move.to + 1] ~= 0 then
				bonus = (p.captures / count - 0.2) * 200 -- do they like to take?
			end
			local kind = NAMES[math.abs(s.b[move.from + 1])]
			return bonus + ((p.kinds[kind] or 0) / count - 1 / 6) * 120 -- favourite pieces
		end)
	end

	function Bots.choose(bot, s)
		local move
		if bot.kind == "engine" then
			move = engine(s, 15)
		elseif bot.kind == "mittens" then
			move = engine(s, 13)
		elseif bot.kind == "mimic" then
			move = mimic(s, bot)
		else
			move = atStrength(s, bot.elo)
		end
		return move or human(s, 1500)
	end
end

---------------------------------------------------------------- the game: clock, results, ratings

do
	local NAMES = { white = "White", black = "Black" }
	local OTHER = { white = "black", black = "white" }
	local LABELS = {
		brilliant = "Brilliant Move!!",
		book = "Book Move",
		great = "Great Move!",
		best = "Best Move!",
		good = "Good Move!",
		forced = "Forced Move",
		bad = "Bad Move?!",
		miss = "Miss!",
		mistake = "Mistake?",
		blunder = "Blunder??",
		checkmate = "Checkmate!!",
	}
	local DEPTH = 12
	state.timer = state.timer or 10
	if state.messages == nil then
		state.messages = true
	end
	if state.griefAlerts == nil then
		state.griefAlerts = true
	end

	function Game.new()
		state.match = {
			started = false, rated = true, half = 0, seen = {}, given = 0,
			moves = { white = 0, black = 0 },
			loss = { white = { sum = 0, n = 0 }, black = { sum = 0, n = 0 } },
		}
		state.paused = false
	end
	if not state.match then
		Game.new()
		state.match.rated = state.board == nil -- a board left by an older copy may be mid-game
	end
	state.match.thinking, state.match.hold = false, false

	-- who sits on a side right now
	function Game.who(color)
		local ref = state.players[color]
		local bot = Bots.get(ref)
		if bot then
			return { ref = ref, bot = bot, name = bot.name, id = ref }
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Name == ref then
				return { ref = ref, name = p.DisplayName, id = tostring(p.UserId) }
			end
		end
		return { ref = ref, name = ref }
	end

	function Game.elo(color)
		local who = Game.who(color)
		if who.bot then
			return who.bot.elo
		end
		local p = who.id and Store.data.players[who.id]
		return p and p.rating
	end

	function Game.time(color)
		local m = state.match
		local left = m.left and m.left[color] or state.timer * 60
		left = math.max(0, math.ceil(left))
		return string.format("%d:%02d", math.floor(left / 60), left % 60)
	end

	-- the clock is in use for this game
	function Game.timed()
		local m = state.match
		if m.started then
			return m.left ~= nil
		end
		return state.timer > 0
	end

	-------------------------------- ratings, one at a time and in order

	local waiting, working = {}, false

	local function rate(job)
		local m, color = job.match, job.color
		local sides = m.sides
		local need = job.rate
		-- someone without a rating yet: every move of theirs is measured
		if not need and sides.white.id ~= sides.black.id then
			local who = sides[color]
			need = not who.bot and who.id ~= nil and Store.player(who.id, who.name).rating == nil
		end
		if not need then
			return
		end
		local sum = m.loss[color]
		local label
		if job.status == "checkmate" then
			label = "checkmate"
			sum.n, m.given = sum.n + 1, 0
		elseif Book.move(job.before, job.after) then
			label = "book" -- known theory: nothing to work out, and it says nothing about skill
			m.given = 0
		else
			local before = Analyst.look(job.before, DEPTH)
			local after = job.status == "stalemate" and { cp = 0 } or Analyst.look(job.after, DEPTH)
			local only = false
			if job.rate and not job.forced and before.best == job.uci then
				only = Engine.locked(function()
					return (Engine.rate(job.before, job.move, job.lastTo))
				end) == "great"
			end
			label = job.forced and "forced" or Analyst.judge({
				before = before, after = after, uci = job.uci, side = job.side, only = only, given = m.given,
				capture = job.capture,
				sacrifice = Engine.sacrifice(job.before, job.move.from, job.move.to),
			})
			local best = before.best == job.uci
			if not job.forced then
				local lost = best and 0 or Analyst.points(before, job.side) - Analyst.points(after, job.side)
				sum.sum, sum.n = sum.sum + math.max(0, math.min(1000, lost)), sum.n + 1
			end
			m.given = best and 0 or math.max(0, Analyst.chance(before, job.side) - Analyst.chance(after, job.side))
		end
		if job.rate then
			local words = LABELS[label]
			if job.status == "check" then
				words = "Check! " .. words
			end
			job.said = true
			if state.messages then
				say(job.text .. " - " .. words)
			else
				say(NAMES[color] .. " " .. job.kind .. ": " .. words .. " By: " .. job.name)
			end
		end
	end

	local function settle(job)
		local m = job.match
		say("Game over: " .. job.text)
		local sides = m.sides
		if not m.rated or not sides or sides.white.id == sides.black.id or m.moves.white == 0 or m.moves.black == 0 then
			return
		end
		local old = {}
		for _, color in ipairs({ "white", "black" }) do
			local who = sides[color]
			if who.bot then
				old[color] = { rating = who.bot.elo, rd = 60 }
			elseif who.id then
				local p = Store.player(who.id, who.name)
				local sum = m.loss[color]
				old[color] = { p = p, rating = p.rating, rd = p.rd or 200, skill = Rating.guess(sum.n > 0 and sum.sum / sum.n or 80, sum.n) }
			else
				return
			end
		end
		local lines = {}
		for _, color in ipairs({ "white", "black" }) do
			local me, them = old[color], old[OTHER[color]]
			local p = me.p
			if p then
				local score = job.winner == nil and 0.5 or job.winner == color and 1 or 0
				local other = them.rating or them.skill
				if not me.rating then
					p.rating, p.rd = Rating.first(me.skill, score, other), 200
					table.insert(lines, sides[color].name .. " starts at " .. p.rating)
				else
					local new, rd = Rating.update(me.rating, me.rd, other, them.rating and them.rd or 200, score)
					p.rating, p.rd = new, rd
					table.insert(lines, string.format("%s %d (%+d)", sides[color].name, new, new - me.rating))
				end
				p.games = p.games + 1
				local field = score == 1 and "wins" or score == 0 and "losses" or "draws"
				p[field] = p[field] + 1
			end
		end
		Store.save()
		if #lines > 0 then
			say("ELO: " .. table.concat(lines, ", "))
		end
		if ui.refreshAll then
			ui.refreshAll()
		end
	end

	local function push(job)
		table.insert(waiting, job)
		if working then
			return
		end
		working = true
		task.spawn(function()
			while #waiting > 0 do
				local item = table.remove(waiting, 1)
				local ok, err = pcall(item.result and settle or rate, item)
				if not ok then
					warn(err)
					if not item.result and item.rate and not item.said then
						say(item.text)
					end
				end
			end
			working = false
		end)
	end

	-------------------------------- the game itself

	function Game.finish(winner, reason, note)
		local m = state.match
		if m.over then
			return
		end
		local text
		if winner then
			local name = m.sides and m.sides[winner].name or NAMES[winner]
			local how = reason == "checkmate" and "by checkmate" or reason == "time" and "on time" or "by resignation"
			text = name .. " (" .. NAMES[winner] .. ") wins " .. how .. (note and (" (" .. note .. ")") or "")
		else
			text = "Draw: " .. reason
		end
		m.over = { winner = winner, reason = reason, text = text }
		setStatus(text)
		push({ match = m, result = true, winner = winner, text = text })
		for _, color in ipairs({ "white", "black" }) do
			local bot = m.sides and m.sides[color].bot
			if bot then
				Bots.say(bot, not winner and "draw" or winner == color and "win" or "lose")
			end
		end
		refreshUI()
	end

	function Game.resign(color)
		local m = state.match
		if not m.started or m.over then
			setStatus("There is no game to resign")
			return
		end
		Game.finish(OTHER[color], "resign")
	end

	-- someone left the game: if they were playing, that is a resignation
	function Game.left(player)
		if player == LP then
			return
		end
		local m = state.match
		local white, black = state.players.white == player.Name, state.players.black == player.Name
		if not white and not black then
			return
		end
		if m.started and not m.over and not (white and black) then
			local color = white and "white" or "black"
			if m.sides[color].ref ~= player.Name then
				m.rated = false -- they had only just taken the side over
			end
			Game.finish(OTHER[color], "resign", player.DisplayName .. " left the game")
		end
		for _, color in ipairs({ "white", "black" }) do
			if state.players[color] == player.Name then
				state.players[color] = LP.Name
			end
		end
	end

	-- neither side has enough left to mate
	local function bare(s)
		local minors = 0
		for i = 1, 64 do
			local p = math.abs(s.b[i])
			if p == 1 or p == 4 or p == 5 then
				return false
			elseif p == 2 or p == 3 then
				minors = minors + 1
			end
		end
		return minors <= 1
	end

	-- a legal move was just made. info: before, after, move, color, kind, victim, lastTo
	function Game.moved(info)
		local m, color = state.match, info.color
		if not m.started then
			m.started = true
			m.sides = { white = Game.who("white"), black = Game.who("black") }
			if state.timer > 0 then
				m.left = { white = state.timer * 60, black = state.timer * 60 }
			end
			m.seen[Analyst.key(info.before)] = 1
		end
		if m.sides[color].ref ~= state.players[color] then
			m.rated = false -- someone else took over
		end
		local who = Game.who(color)
		local uci = Analyst.square(info.move.from) .. Analyst.square(info.move.to)
		local status = Engine.status(info.after)
		m.moves[color] = m.moves[color] + 1
		m.half = (info.kind == "Pawn" or info.victim) and 0 or m.half + 1
		local key = Analyst.key(info.after)
		m.seen[key] = (m.seen[key] or 0) + 1
		if not who.bot and who.id then
			Store.learn(who.id, who.name, Analyst.key(info.before), uci, info.kind, info.victim ~= nil)
		end

		local job = {
			match = m, before = info.before, after = info.after, move = info.move, lastTo = info.lastTo,
			uci = uci, status = status, color = color, side = color == "white" and 1 or -1,
			kind = info.kind, name = who.name, rate = state.rating, capture = info.victim ~= nil,
			forced = #Engine.legalMoves(info.before) == 1,
			text = who.name .. " moved " .. NAMES[color] .. " " .. info.kind .. " " .. uci
				.. (info.victim and (" (took " .. info.victim .. ")") or ""),
		}
		if not job.rate and state.messages then
			say(job.text .. (status == "checkmate" and " - Checkmate!!" or status == "check" and " - Check!" or ""))
		end
		push(job)

		if who.bot and status ~= "checkmate" then
			if m.moves[color] == 1 then
				Bots.say(who.bot, "start")
			elseif status == "check" then
				Bots.say(who.bot, "check")
			elseif info.victim then
				Bots.say(who.bot, "take")
			elseif m.moves[color] % 6 == 0 then
				Bots.say(who.bot, "quiet")
			end
		end

		if status == "checkmate" then
			Game.finish(color, "checkmate")
		elseif status == "stalemate" then
			Game.finish(nil, "stalemate")
		elseif bare(info.after) then
			Game.finish(nil, "not enough pieces to mate")
		elseif m.half >= 100 then
			Game.finish(nil, "50 moves without a capture or pawn move")
		elseif m.seen[key] >= 3 then
			Game.finish(nil, "same position three times")
		end
	end

	-- runs the clock of the side to move; it waits while pieces are being built
	function Game.tick(dt)
		local m = state.match
		if not m.started or m.over or not m.left or busy or state.paused or not state.board or not state.rules then
			return
		end
		local color = state.turn == 1 and "white" or "black"
		m.left[color] = m.left[color] - dt
		if m.left[color] <= 0 then
			m.left[color] = 0
			-- a side with only its king left cannot win on time
			local alone = true
			for _, piece in ipairs(state.pieces) do
				if piece.color ~= color and piece.kind ~= "King" then
					alone = false
				end
			end
			if alone then
				Game.finish(nil, "time ran out, but there is nothing to mate with")
			else
				Game.finish(OTHER[color], "time")
			end
		end
	end
end

-- to = square number, or nil with pos = a free spot (rules off)
local function doMove(piece, to, pos, moverName, byBot)
	if busy then
		setStatus("Still working...")
		return false
	end
	local move, before
	if state.rules and state.board and piece.sq then
		if not to then
			setStatus("Pick a square on the board")
			return false
		end
		if state.match.over then
			setStatus("Game over. Press Reset board to play again")
			return false
		end
		if piece.color ~= colorName(state.turn) then
			setStatus("It's " .. colorName(state.turn) .. "'s turn")
			return false
		end
		local bot = Bots.of(piece.color)
		if bot and not byBot then
			setStatus(bot.name .. " plays " .. piece.color)
			return false
		end
		before = engineState()
		move = Engine.find(before, piece.sq, to)
		if not move then
			setStatus("Not a legal move")
			return false
		end
	end
	return runJob(function()
		local victim
		if to then
			victim = pieceOn(move and move.ep and to - 8 * state.turn or to)
		end
		local rook, rookTo
		if move and move.castle then
			rook = pieceOn(to > piece.sq and piece.sq + 3 or piece.sq - 4)
			rookTo = (piece.sq + to) / 2
		end
		setStatus("Moving...")
		if victim == piece then
			victim = nil
		end
		local leaving = { piece }
		if victim then
			table.insert(leaving, victim)
		end
		if rook then
			table.insert(leaving, rook)
		end
		removePieces(leaving) -- all of them in one go
		if cancelled then
			return
		end
		if victim then
			table.remove(state.pieces, table.find(state.pieces, victim))
		end

		local kind, lastTo = piece.kind, state.lastTo
		if not move then
			state.match.rated = false
		end
		if move then
			state.ep = move.double and piece.sq + 8 * state.turn or nil
			state.turn = -state.turn
			state.lastTo = to
			if move.promo then
				piece.kind = "Queen"
			end
		end
		piece.sq = to
		piece.pos = to and squarePos(to) or pos
		piece.baseY = piece.pos.Y
		piece.moved = true
		piece.jobs = pieceJobs(piece)
		local jobs = table.clone(piece.jobs)
		if rook then
			rook.sq, rook.pos, rook.moved = rookTo, squarePos(rookTo), true
			rook.jobs = pieceJobs(rook)
			for _, job in ipairs(rook.jobs) do
				table.insert(jobs, job)
			end
		end
		if move then
			Game.moved({
				before = before, after = engineState(), move = move, lastTo = lastTo,
				color = piece.color, kind = kind, victim = victim and victim.kind,
			})
		end
		local missing = Builder.build(jobs, "Moving")
		local message = missing > 0 and (missing .. " blocks failed. Press Reset board to repair")
		if move and not message then
			local result = Engine.status(engineState())
			if state.match.over then
				message = state.match.over.text
			elseif result == "check" then
				message = "Check!"
			else
				message = colorName(state.turn) .. " to move"
			end
		end
		return function()
			if cancelled then
				setStatus("Stopped")
			elseif message then
				setStatus(message)
			end
		end
	end)
end

-- called a few times a second: if it is a bot's turn, let it think and play
function Game.botTurn()
	local m = state.match
	if m.thinking or m.hold or busy or state.paused or m.over or not state.board or not state.rules or os.clock() < (m.retry or 0) then
		return
	end
	local color = colorName(state.turn)
	local bot = Bots.of(color)
	if not bot or #state.pieces < 2 then
		return
	end
	m.thinking = true
	task.spawn(function()
		setStatus(bot.name .. " is thinking...")
		local position = engineState()
		local ok, move = pcall(Bots.choose, bot, position)
		if not ok then
			warn(move)
		end
		task.wait(0.3 + math.random() * 0.6) -- not faster than a person can follow
		while busy and state.match == m do
			task.wait(0.2)
		end
		m.thinking = false
		if not gui.Parent or state.match ~= m or m.hold or m.over or state.paused or not state.board or Bots.of(color) ~= bot or state.turn ~= position.turn then
			return
		end
		local piece = ok and move and pieceOn(move.from)
		if not (piece and doMove(piece, move.to, nil, bot.name, true)) then
			m.retry = os.clock() + 5
		end
	end)
end

---------------------------------------------------------------- holograms

local holo = new("Folder", { Name = "ChessHologram", Parent = workspace })
state.holo = holo

local function holoPart(folder, size, color, transparency, position)
	return new("Part", {
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
		Size = size,
		Color = color,
		Transparency = transparency,
		Position = position,
		Parent = folder,
	})
end

local function sub(name)
	return new("Folder", { Name = name, Parent = holo })
end

local boardHolo, ghostHolo, marks = sub("Board"), sub("Piece"), sub("Marks")
local preview = { dir = 1 }

local function axisOf(v)
	if math.abs(v.X) > math.abs(v.Z) then
		return v.X > 0 and 1 or 3
	end
	return v.Z > 0 and 2 or 4
end

local function snap4(n)
	return round(n / 4) * 4
end

local function rayFilter(includeOnly)
	local params = RaycastParams.new()
	if includeOnly then
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { includeOnly }
	else
		local skip = { holo }
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character then
				table.insert(skip, player.Character)
			end
		end
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = skip
		params.RespectCanCollide = true -- look through invisible zones
	end
	return params
end

local function setPreview(position)
	-- the height is the real ground height, so the board never sinks into it or floats
	preview.center = Vector3.new(snap4(position.X), math.floor(position.Y * 100 + 0.5) / 100, snap4(position.Z))
end

local function drawBoard()
	boardHolo:ClearAllChildren()
	if state.board or not preview.center then
		return
	end
	local fw = DIRS[preview.dir]
	local right = rightOf(fw)
	for sq = 0, 63 do
		local f, r = sq % 8, math.floor(sq / 8)
		local position = preview.center + right * ((f - 3.5) * 12) + fw * ((r - 3.5) * 12) + UP * 2
		holoPart(boardHolo, Vector3.new(12, 4, 12), (f + r) % 2 == 1 and CONFIG.LIGHT or CONFIG.DARK, 0.45, position)
	end
	for _, side in ipairs({ { -54, "WHITE" }, { 54, "BLACK" } }) do
		local anchor = holoPart(boardHolo, Vector3.new(1, 1, 1), CONFIG.LIGHT, 1, preview.center + fw * side[1] + UP * 8)
		local tag = new("BillboardGui", { Size = UDim2.new(0, 90, 0, 26), AlwaysOnTop = true, Parent = anchor })
		local text = new("TextLabel", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = Color3.fromRGB(32, 33, 36),
			BackgroundTransparency = 0.1,
			TextColor3 = Color3.fromRGB(232, 234, 237),
			Font = Enum.Font.GothamBold,
			Text = side[2],
			TextSize = 14,
			Parent = tag,
		})
		new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = text })
	end
end

local function startPreview()
	local character = LP.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	preview.dir = axisOf(workspace.CurrentCamera.CFrame.LookVector)
	local spot = root.Position + DIRS[preview.dir] * 60
	local hit = workspace:Raycast(spot + UP * 60, UP * -500, rayFilter())
	setPreview(hit and hit.Position or (spot - UP * 3))
end

local function drawGhost(piece)
	ghostHolo:ClearAllChildren()
	if not piece then
		return
	end
	for _, job in ipairs(pieceJobs(piece)) do
		holoPart(ghostHolo, job.mx - job.mn, job.color, 0.45, (job.mn + job.mx) / 2)
	end
end

local function marker(sq, color)
	holoPart(marks, Vector3.new(11.6, 0.2, 11.6), color, 0.55, squarePos(sq) + UP * 0.15)
end

---------------------------------------------------------------- icons

-- Chess pieces and symbols drawn from thin frames: no emoji and no uploaded images.
local drawIcon
do
	-- shapes on a 100 x 100 canvas, painted in order:
	--   c = circle x, y, r        r = box x, y, width, height, corner     p = polygon x1, y1, x2, y2, ...
	--   l = line x1, y1, x2, y2, half width        a = ring x, y, radius, half width, from degrees, to degrees
	-- "cut" makes a hole instead
	local STEP, FOOT = { "r", 26, 73, 48, 11, 4 }, { "r", 17, 82, 66, 14, 5 }
	local ART = {
		Pawn = { { "c", 50, 28, 17 }, { "r", 32, 42, 36, 10, 5 }, { "p", 41, 50, 59, 50, 69, 75, 31, 75 }, STEP, FOOT },
		Rook = {
			{ "r", 24, 9, 13, 22, 2 }, { "r", 43.5, 9, 13, 22, 2 }, { "r", 63, 9, 13, 22, 2 }, { "r", 24, 24, 52, 16, 3 },
			{ "p", 33, 39, 67, 39, 70, 75, 30, 75 }, STEP, FOOT,
		},
		Knight = {
			{ "p", 31, 75, 34, 63, 44, 54, 49, 45, 40, 47, 31, 55, 21, 53, 16, 44, 24, 36, 33, 27, 37, 17, 45, 12, 49, 3, 56, 13,
				67, 17, 76, 28, 80, 42, 78, 58, 72, 75 },
			{ "c", 41, 29, 4, cut = true }, STEP, FOOT,
		},
		Bishop = {
			{ "c", 50, 9, 7 }, { "p", 50, 14, 62, 23, 69, 35, 68, 45, 60, 55, 40, 55, 32, 45, 31, 35, 38, 23 },
			{ "l", 57, 25, 46, 42, 3.2, cut = true }, { "r", 34, 54, 32, 9, 4 }, { "p", 43, 62, 57, 62, 66, 75, 34, 75 }, STEP, FOOT,
		},
		Queen = {
			{ "p", 29, 60, 16, 27, 35, 43, 32, 16, 45, 39, 50, 12, 55, 39, 68, 16, 65, 43, 84, 27, 71, 60 },
			{ "c", 15, 25, 6.5 }, { "c", 32, 14, 6.5 }, { "c", 50, 9, 6.5 }, { "c", 68, 14, 6.5 }, { "c", 85, 25, 6.5 },
			{ "r", 29, 58, 42, 9, 3 }, { "p", 36, 66, 64, 66, 69, 75, 31, 75 }, STEP, FOOT,
		},
		King = {
			{ "r", 45, 2, 10, 28, 2 }, { "r", 36, 8, 28, 10, 2 }, { "c", 33, 41, 15 }, { "c", 67, 41, 15 }, { "c", 50, 37, 13 },
			{ "p", 19, 45, 81, 45, 68, 61, 32, 61 }, { "r", 30, 60, 40, 9, 3 }, { "p", 37, 68, 63, 68, 68, 75, 32, 75 }, STEP, FOOT,
		},
		Close = { { "l", 22, 22, 78, 78, 8 }, { "l", 78, 22, 22, 78, 8 } },
		Check = { { "l", 14, 52, 40, 77, 9 }, { "l", 40, 77, 87, 25, 9 } },
		Up = { { "l", 18, 66, 50, 34, 9 }, { "l", 50, 34, 82, 66, 9 } },
		Down = { { "l", 18, 34, 50, 66, 9 }, { "l", 50, 66, 82, 34, 9 } },
		Left = { { "l", 66, 18, 34, 50, 9 }, { "l", 34, 50, 66, 82, 9 } },
		Right = { { "l", 34, 18, 66, 50, 9 }, { "l", 66, 50, 34, 82, 9 } },
		Rotate = { { "a", 50, 52, 33, 8, -20, 270 }, { "p", 46, 2, 76, 19, 46, 38 } },
		Stop = { { "r", 22, 22, 56, 56, 10 } },
		Clock = { { "a", 50, 52, 37, 6, 0, 360 }, { "l", 50, 52, 50, 29, 6 }, { "l", 50, 52, 67, 62, 6 } },
		Flag = { { "l", 22, 10, 22, 90, 7 }, { "p", 24, 12, 84, 14, 70, 33, 84, 53, 24, 55 } },
		Chat = { { "r", 8, 12, 84, 58, 18 }, { "p", 22, 66, 46, 66, 22, 92 } },
		Search = { { "a", 42, 42, 27, 7, 0, 360 }, { "l", 62, 62, 86, 86, 8 } },
		Trash = {
			{ "r", 36, 6, 28, 14, 4 }, { "r", 16, 16, 68, 12, 3 }, { "p", 24, 33, 76, 33, 70, 94, 30, 94 },
			{ "l", 42, 45, 43, 80, 3.5, cut = true }, { "l", 58, 45, 57, 80, 3.5, cut = true },
		},
		Board = {
			{ "r", 8, 8, 84, 84, 8 }, { "r", 30, 17, 20, 20, 0, cut = true }, { "r", 63, 17, 20, 20, 0, cut = true },
			{ "r", 17, 40, 20, 20, 0, cut = true }, { "r", 50, 40, 20, 20, 0, cut = true },
			{ "r", 30, 63, 20, 20, 0, cut = true }, { "r", 63, 63, 20, 20, 0, cut = true },
		},
	}

	local function hits(s, x, y)
		local kind = s[1]
		if kind == "c" then
			return (x - s[2]) ^ 2 + (y - s[3]) ^ 2 <= s[4] ^ 2
		elseif kind == "r" then
			local r = s[6]
			local dx = math.max(s[2] + r - x, 0, x - (s[2] + s[4] - r))
			local dy = math.max(s[3] + r - y, 0, y - (s[3] + s[5] - r))
			return x >= s[2] and x <= s[2] + s[4] and y >= s[3] and y <= s[3] + s[5] and dx * dx + dy * dy <= r * r
		elseif kind == "p" then
			local inside, n = false, #s
			local ax, ay = s[n - 1], s[n]
			for i = 2, n - 1, 2 do
				local bx, by = s[i], s[i + 1]
				if (by > y) ~= (ay > y) and x < (ax - bx) * (y - by) / (ay - by) + bx then
					inside = not inside
				end
				ax, ay = bx, by
			end
			return inside
		elseif kind == "l" then
			local vx, vy = s[4] - s[2], s[5] - s[3]
			local t = math.clamp(((x - s[2]) * vx + (y - s[3]) * vy) / (vx * vx + vy * vy), 0, 1)
			return (x - s[2] - vx * t) ^ 2 + (y - s[3] - vy * t) ^ 2 <= s[6] ^ 2
		end
		local dx, dy = x - s[2], y - s[3]
		if math.abs(math.sqrt(dx * dx + dy * dy) - s[4]) > s[5] then
			return false
		end
		local from, to = s[6], s[7]
		return (math.deg(math.atan2(dy, dx)) - from) % 360 <= to - from
	end

	local function inside(art, x, y)
		local result = false
		for _, s in ipairs(art) do
			if hits(s, x, y) then
				result = not s.cut
			end
		end
		return result
	end

	local AROUND = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 0.7, 0.7 }, { -0.7, 0.7 }, { 0.7, -0.7 }, { -0.7, -0.7 } }
	local cache = {}

	-- the icon as rectangles {x, y, width, height, strength 1-4, shade 0-2 (outline to fill)}
	local function rects(name, size, outlined)
		local key = name .. size .. (outlined and "o" or "")
		if cache[key] then
			return cache[key]
		end
		local art, out, above = ART[name], {}, {}
		local unit, edge = 100 / size, 100 / size * 1.1
		for py = 0, size - 1 do
			local runs, run = {}, nil
			for px = 0, size do
				local fill, all = 0, 0
				if px < size then
					for i = 0, 2 do
						for j = 0, 2 do
							local x, y = (px + (i + 0.5) / 3) * unit, (py + (j + 0.5) / 3) * unit
							if inside(art, x, y) then
								fill, all = fill + 1, all + 1
							elseif outlined then
								for _, d in ipairs(AROUND) do
									if inside(art, x + d[1] * edge, y + d[2] * edge) then
										all = all + 1
										break
									end
								end
							end
						end
					end
				end
				local strength = math.floor(all / 9 * 4 + 0.5)
				local shade = all > 0 and math.floor(fill / all * 2 + 0.5) or 0
				if run and (run[4] ~= strength or run[5] ~= shade) then
					runs[#runs + 1] = run
					run = nil
				end
				if strength > 0 then
					if run then
						run[2] = run[2] + 1
					else
						run = { px, 1, 0, strength, shade }
					end
				end
			end
			local row = {}
			for _, r in ipairs(runs) do
				local id = r[1] * 100000 + r[2] * 100 + r[4] * 10 + r[5]
				local rect = above[id] -- the same run as the row above: make that one taller
				if rect then
					rect[4] = rect[4] + 1
				else
					rect = { r[1], py, r[2], 1, r[4], r[5] }
					out[#out + 1] = rect
				end
				row[id] = rect
			end
			above = row
		end
		cache[key] = out
		return out
	end

	local function mix(a, b, t)
		return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
	end

	-- draws icon "name", "size" pixels wide, centred on "position" inside "parent"
	function drawIcon(parent, name, size, color, position, outline)
		local holder = new("Frame", {
			Name = "Icon" .. name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = position or UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, size, 0, size),
			BackgroundTransparency = 1,
			Parent = parent,
		})
		for _, r in ipairs(rects(name, size, outline ~= nil)) do
			new("Frame", {
				Position = UDim2.new(0, r[1], 0, r[2]),
				Size = UDim2.new(0, r[3], 0, r[4]),
				BackgroundColor3 = outline and mix(outline, color, r[6] / 2) or color,
				BackgroundTransparency = 1 - r[5] / 4,
				BorderSizePixel = 0,
				Parent = holder,
			})
		end
		return holder
	end
end

---------------------------------------------------------------- UI

gui = Instance.new("ScreenGui")
gui.Name = "ChessGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
state.gui = gui
if not pcall(function()
	gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end) then
	gui.Parent = LP:WaitForChild("PlayerGui")
end

-- the colours of a browser in dark mode
local THEME = {
	frame = Color3.fromRGB(32, 33, 36),
	bar = Color3.fromRGB(53, 54, 58),
	card = Color3.fromRGB(41, 42, 45),
	hover = Color3.fromRGB(60, 64, 67),
	line = Color3.fromRGB(95, 99, 104),
	text = Color3.fromRGB(232, 234, 237),
	dim = Color3.fromRGB(154, 160, 166),
	blue = Color3.fromRGB(138, 180, 248),
	pick = Color3.fromRGB(57, 68, 87),
	trackOn = Color3.fromRGB(73, 98, 140),
	knob = Color3.fromRGB(189, 193, 198),
	red = Color3.fromRGB(242, 139, 130),
}


local function offset(x, y)
	return UDim2.new(0, x, 0, y)
end

-- a gui object with plain defaults: no border, see-through unless it is given a colour
local function element(class, parent, props)
	props.BorderSizePixel = 0
	if props.BackgroundColor3 == nil then
		props.BackgroundTransparency = 1
	end
	if string.sub(class, 1, 4) == "Text" then
		props.Font = props.Font or Enum.Font.Gotham
		props.TextSize = props.TextSize or 12
		props.TextColor3 = props.TextColor3 or THEME.text
		props.Text = props.Text or ""
	end
	props.Parent = parent
	return new(class, props)
end

local function corner(object, radius)
	new("UICorner", { CornerRadius = UDim.new(0, radius or 8), Parent = object })
end

local function pill(object)
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = object })
end

local function stroke(object, color, transparency)
	return new("UIStroke", {
		Color = color,
		Thickness = 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, -- around the box, not around the letters
		Parent = object,
	})
end

local function onClick(b, callback)
	b.Activated:Connect(function()
		callback(b)
		refreshUI()
	end)
end

-- a chess piece icon in a team's colours
function ui.piece(parent, kind, team, size, position)
	if team == "black" then
		return drawIcon(parent, kind, size, Color3.fromRGB(26, 26, 28), position, Color3.fromRGB(189, 193, 198))
	end
	return drawIcon(parent, kind, size, Color3.fromRGB(241, 243, 244), position)
end

-- drag "handle" to move "target"; a press that doesn't move counts as a tap
function ui.draggable(handle, target, tapped)
	local press, pressAt, from, moved
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			press, pressAt, from, moved = input, input.Position, target.Position, false
		end
	end)
	connect(UIS.InputChanged, function(input)
		if press and (input == press or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local delta = input.Position - pressAt
			if delta.Magnitude > 8 then
				moved = true
			end
			if moved then
				target.Position = UDim2.new(from.X.Scale, from.X.Offset + delta.X, from.Y.Scale, from.Y.Offset + delta.Y)
			end
		end
	end)
	connect(UIS.InputEnded, function(input)
		if press and (input == press or input.UserInputType == Enum.UserInputType.MouseButton1) then
			press = nil
			if not moved and tapped then
				tapped()
			end
		end
	end)
end

-- the floating message, shown while the window is closed
status = element("TextLabel", gui, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 4),
	Size = offset(360, 28),
	BackgroundColor3 = THEME.hover,
	Font = Enum.Font.GothamMedium,
	TextWrapped = true,
	Visible = false,
})
corner(status)

local statusId = 0
setStatus = function(text)
	statusId = statusId + 1
	local id = statusId
	status.Text = text
	ui.message = text
	ui.showStatus()
	task.delay(8, function()
		if id == statusId then
			ui.message = nil
			ui.showStatus()
		end
	end)
end

---------------------------------------------------------------- the window

do
	local window = element("Frame", gui, {
		Name = "Window",
		Position = offset(68, 6),
		Size = offset(390, 300),
		BackgroundColor3 = THEME.frame,
		Active = true,
		Visible = false,
		ClipsDescendants = true,
	})
	corner(window, 12)
	stroke(window, THEME.line, 0.4)
	ui.window = window

	local camera = workspace.CurrentCamera
	local view = camera and camera.ViewportSize
	if view and view.Y > 0 then -- small screens get a smaller window
		local scale = math.min(1, (view.Y - 50) / 310, (view.X - 90) / 394)
		if scale < 1 then
			new("UIScale", { Scale = math.max(0.6, scale), Parent = window })
		end
	end

	-- tab strip
	local strip = element("Frame", window, { Name = "TabStrip", Size = offset(390, 36), Active = true })
	ui.draggable(strip, window)
	local tabs = {}
	for i, info in ipairs({ { "Game", "King" }, { "Players", "Pawn" }, { "Bots", "Knight" }, { "Custom", "Queen" }, { "Help", "Bishop" } }) do
		local tab = element("TextButton", strip, { Name = info[1] .. "Tab", Position = offset(9 + (i - 1) * 70, 6), Size = offset(70, 30) })
		-- a browser tab: round on top, flaring out into the bar below
		local shape = element("Frame", tab, { Name = "Shape", Size = UDim2.new(1, 0, 1, 0) })
		corner(element("Frame", shape, { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = THEME.bar }), 10)
		element("Frame", shape, { Position = UDim2.new(0, 0, 1, -10), Size = UDim2.new(1, 0, 0, 10), BackgroundColor3 = THEME.bar })
		for side = 0, 1 do
			local flare = element("Frame", shape, {
				Position = UDim2.new(side, side == 0 and -8 or 0, 1, -8),
				Size = offset(8, 8),
				BackgroundColor3 = THEME.bar,
				ClipsDescendants = true,
			})
			pill(element("Frame", flare, { Position = offset(side == 0 and -8 or 0, -8), Size = offset(16, 16), BackgroundColor3 = THEME.frame }))
		end
		drawIcon(tab, info[2], 14, THEME.text, offset(13, 15))
		element("TextLabel", tab, {
			Name = "Title",
			Position = offset(22, 0),
			Size = UDim2.new(1, -22, 1, 0),
			Text = info[1],
			TextSize = 11,
			Font = Enum.Font.GothamMedium,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		tabs[info[1]] = tab
		onClick(tab, function()
			ui.open(info[1])
		end)
	end
	local close = element("TextButton", strip, { Name = "CloseWindow", Position = offset(361, 8), Size = offset(24, 24), BackgroundColor3 = THEME.frame })
	pill(close)
	drawIcon(close, "Close", 10, THEME.dim)
	onClick(close, function()
		window.Visible = false
		ui.showStatus()
	end)

	-- address bar: whose turn it is, or what is happening
	local bar = element("Frame", window, { Name = "Toolbar", Position = offset(0, 36), Size = offset(390, 38), BackgroundColor3 = THEME.bar })
	local address = element("Frame", bar, { Position = offset(10, 5), Size = offset(370, 28), BackgroundColor3 = THEME.frame })
	pill(address)
	ui.turnHolder = element("Frame", address, { Position = offset(6, 4), Size = offset(20, 20) })
	ui.address = element("TextLabel", address, {
		Name = "Address",
		Position = offset(32, 0),
		Size = offset(330, 28),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	-- pages
	ui.pages = {}
	for _, name in ipairs({ "Game", "Players", "Bots", "Custom", "Help" }) do
		local props = { Name = name .. "Page", Position = offset(0, 74), Size = offset(390, 226), Visible = false }
		local scrolls = name ~= "Players" -- the player list scrolls by itself
		if scrolls then
			props.ScrollBarThickness = 4
			props.ScrollBarImageColor3 = THEME.line
			props.CanvasSize = offset(0, 0)
			props.AutomaticCanvasSize = Enum.AutomaticSize.Y
			props.ScrollingDirection = Enum.ScrollingDirection.Y
		end
		ui.pages[name] = element(scrolls and "ScrollingFrame" or "Frame", window, props)
	end

	ui.tab = "Game"
	-- lists are drawn again when their page is looked at
	function ui.fill(name)
		local fill = name == "Players" and ui.fillPlayers or name == "Bots" and ui.fillBots or name == "Custom" and ui.fillCustom
		if fill then
			fill()
		end
	end
	function ui.refreshAll()
		if ui.window.Visible then
			ui.fill(ui.tab)
		end
		refreshUI()
	end
	function ui.open(name)
		ui.tab = name
		for other, page in pairs(ui.pages) do
			page.Visible = other == name
		end
		for other, tab in pairs(tabs) do
			local on = other == name
			tab.Shape.Visible = on
			tab.ZIndex = on and 2 or 1
			tab.Title.TextColor3 = on and THEME.text or THEME.dim
		end
		ui.fill(name)
	end
	ui.open("Game")

	function ui.showStatus()
		status.Visible = ui.message ~= nil and not window.Visible
		local idle = "chess://new-game"
		if state.board then
			local over = state.match.over
			idle = state.rules and ("chess://game  -  " .. (over and over.text or colorName(state.turn) .. " to move")) or "chess://game"
		end
		ui.address.Text = ui.message or idle
	end
end

---------------------------------------------------------------- tool buttons

local context = element("Frame", gui, {
	Name = "Tools",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -82),
	Size = offset(0, 56),
	BackgroundColor3 = THEME.card,
	Active = true,
	Visible = false,
})
corner(context, 16)
stroke(context, THEME.line, 0.4)

local active -- "chess", "pieces" or "mover" while that tool is held
local selection = { kindIndex = 1, color = "white", deleteMode = false, turns = 0 }

local function clearSelection()
	selection.piece, selection.ghost, selection.ghostSq = nil, nil, nil
	drawGhost(nil)
	marks:ClearAllChildren()
end

local function rebuildContext()
	local items = {}
	local function add(text, icon, callback, team, color)
		table.insert(items, { text = text, icon = icon, callback = callback, team = team, color = color })
	end
	if active == "chess" then
		if not state.board then
			local function nudge(forward, side)
				local look = DIRS[axisOf(workspace.CurrentCamera.CFrame.LookVector)]
				if preview.center then
					setPreview(preview.center + look * (4 * forward) + rightOf(look) * (4 * side))
					drawBoard()
				end
			end
			add("Load", "Board", function()
				if preview.center then
					loadBoard(preview.center, preview.dir)
					drawBoard()
				end
			end, nil, THEME.blue)
			add("Rotate", "Rotate", function()
				preview.dir = preview.dir % 4 + 1
				drawBoard()
			end)
			add("Forward", "Up", function()
				nudge(1, 0)
			end)
			add("Back", "Down", function()
				nudge(-1, 0)
			end)
			add("Left", "Left", function()
				nudge(0, -1)
			end)
			add("Right", "Right", function()
				nudge(0, 1)
			end)
		else
			add("Reset Board", "King", restartBoard)
		end
		add("Unchess", "Trash", unchess, nil, THEME.red)
	elseif active == "pieces" then
		local kind = KINDS[selection.kindIndex]
		add(kind, kind, function()
			selection.kindIndex = selection.kindIndex % #KINDS + 1
			clearSelection()
		end, selection.color)
		add(selection.color == "white" and "White" or "Black", "King", function()
			selection.color = selection.color == "white" and "black" or "white"
			clearSelection()
		end, selection.color)
		add("Rotate", "Rotate", function()
			selection.turns = (selection.turns + 1) % 4
			local g = selection.ghost
			if g then
				g.facing = rightOf(g.facing)
				drawGhost(g)
			end
		end)
		add(selection.deleteMode and "Delete: ON" or "Delete: OFF", "Trash", function()
			selection.deleteMode = not selection.deleteMode
			clearSelection()
		end, nil, selection.deleteMode and THEME.red or nil)
		add("Place", "Check", function()
			local g = selection.ghost
			if not g then
				setStatus("Tap where you want the piece first")
				return
			end
			if g.sq and pieceOn(g.sq) then
				setStatus("That square is taken")
				return
			end
			runJob(function()
				local started = os.clock()
				local piece = newPiece(g.kind, g.color, g.sq, g.pos, g.facing)
				local homeKind, homeColor = nil, nil
				if g.sq then
					homeKind, homeColor = homePiece(g.sq)
				end
				piece.moved = not (homeKind == g.kind and homeColor == g.color)
				piece.jobs = pieceJobs(piece)
				table.insert(state.pieces, piece)
				state.match.rated = false
				clearSelection()
				local missing = Builder.build(table.clone(piece.jobs), "Placing")
				return function()
					report(missing, started)
				end
			end)
		end, nil, THEME.blue)
	elseif active == "mover" then
		add("Place", "Check", function()
			if selection.piece and selection.ghost then
				if doMove(selection.piece, selection.ghostSq, selection.ghost.pos, LP.DisplayName) then
					clearSelection()
				end
			else
				setStatus("Tap a piece, then tap where it goes")
			end
		end, nil, THEME.blue)
		add("Cancel", "Close", clearSelection)
	end

	-- only draw again when the buttons are different
	local shown = tostring(active)
	for _, item in ipairs(items) do
		shown = shown .. "|" .. item.text .. item.icon .. tostring(item.team)
	end
	context.Visible = #items > 0 and not ui.window.Visible
	if shown == ui.shownTools then
		return
	end
	ui.shownTools = shown
	for _, child in ipairs(context:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	local width = #items > 5 and 54 or 68
	context.Size = offset(#items * width + 8, 56)
	for i, item in ipairs(items) do
		local b = element("TextButton", context, {
			Position = offset(5 + (i - 1) * width, 4),
			Size = offset(width - 2, 48),
			BackgroundColor3 = THEME.card,
			Font = Enum.Font.GothamMedium,
			TextSize = 10,
			TextColor3 = item.color or THEME.text,
			TextYAlignment = Enum.TextYAlignment.Bottom,
			Text = item.text,
		})
		corner(b, 10)
		new("UIPadding", { PaddingBottom = UDim.new(0, 5), Parent = b })
		if item.team then
			ui.piece(b, item.icon, item.team, 26, UDim2.new(0.5, 0, 0, 16))
		else
			drawIcon(b, item.icon, item.icon == "Close" and 14 or 22, item.color or THEME.text, UDim2.new(0.5, 0, 0, 17))
		end
		onClick(b, item.callback)
	end
end

-- name, calls per second, seconds between reshapes, deletes per second
local SPEEDS = { { "Safe", 50, 0.12, 150 }, { "Fast", 100, 0.08, 400 }, { "Turbo", 200, 0.05, 800 } }
state.speed = state.speed or 2
local function applySpeed()
	CONFIG.SPEED, CONFIG.SHAPE_GAP, CONFIG.DELETE_RATE = SPEEDS[state.speed][2], SPEEDS[state.speed][3], SPEEDS[state.speed][4]
	if state.learned then
		state.learned.gap = nil
	end
end
applySpeed()

refreshUI = function()
	if ui.sync then
		ui.sync()
	end
	if state.board then
		boardHolo:ClearAllChildren()
	elseif active == "chess" and #boardHolo:GetChildren() == 0 then
		drawBoard()
	end
	rebuildContext()
end

---------------------------------------------------------------- tools

local myTools = {}
local mouse = LP:GetMouse()

local function part(props)
	props.CanCollide = false
	props.Massless = true
	props.Anchored = false
	return new("Part", props)
end

local function weld(handle, size, color, offset, shape)
	local p = part({ Size = size, Color = color, Material = Enum.Material.SmoothPlastic })
	if shape then
		p.Shape = shape
	end
	new("Weld", { Part0 = handle, Part1 = p, C0 = offset, Parent = p })
	p.Parent = handle
end

local function giveTool(name, kind, model, onTap)
	local existing = myTools[kind]
	if existing and existing.Parent then
		setStatus(name .. " is already in your inventory")
		return
	end
	local tool = new("Tool", { Name = name, CanBeDropped = false })
	local handle = model()
	handle.Name = "Handle"
	handle.Parent = tool
	tool.Equipped:Connect(function()
		active = kind
		ui.window.Visible = false -- out of the way while you use the tool
		mouse.TargetFilter = holo
		clearSelection()
		if kind == "chess" and not state.board then
			if not preview.center then
				startPreview()
			end
			drawBoard()
		end
		refreshUI()
	end)
	tool.Unequipped:Connect(function()
		if active == kind then
			active = nil
			boardHolo:ClearAllChildren()
			clearSelection()
			refreshUI()
		end
	end)
	if onTap then
		tool.Activated:Connect(onTap)
	end
	tool.Parent = LP:FindFirstChildOfClass("Backpack")
	myTools[kind] = tool
	setStatus(name .. " added to your inventory")
end

local function caseModel()
	local handle = part({ Size = Vector3.new(2.2, 0.35, 2.2), Color = Color3.fromRGB(110, 70, 40), Material = Enum.Material.Wood })
	for x = 0, 3 do
		for z = 0, 3 do
			weld(handle, Vector3.new(0.45, 0.08, 0.45), (x + z) % 2 == 1 and CONFIG.LIGHT or CONFIG.DARK,
				CFrame.new((x - 1.5) * 0.45, 0.21, (z - 1.5) * 0.45))
		end
	end
	return handle
end

local function pawnModel()
	local handle = part({ Size = Vector3.new(1, 0.3, 1), Color = Color3.fromRGB(128, 128, 128) })
	weld(handle, Vector3.new(0.45, 1, 0.45), Color3.fromRGB(192, 192, 192), CFrame.new(0, 0.6, 0))
	weld(handle, Vector3.new(0.75, 0.75, 0.75), Color3.fromRGB(192, 192, 192), CFrame.new(0, 1.35, 0), Enum.PartType.Ball)
	return handle
end

local function moverModel()
	local handle = part({ Size = Vector3.new(0.25, 2, 0.25), Color = Color3.fromRGB(60, 60, 70) })
	weld(handle, Vector3.new(0.6, 0.6, 0.6), Color3.fromRGB(0, 200, 255), CFrame.new(0, 1.2, 0), Enum.PartType.Ball)
	return handle
end

local function tappedPiece()
	local owner = mouse.Target and brickOwner[mouse.Target]
	if owner and owner.kind then
		return owner
	end
	return nil
end

local function tapPieces()
	if not mouse.Target then
		return
	end
	if selection.deleteMode then
		local piece = tappedPiece()
		if piece then
			runJob(function()
				setStatus("Removing " .. piece.color .. " " .. piece.kind)
				local left = removePieces({ piece })
				local i = table.find(state.pieces, piece)
				if left == 0 and i and not cancelled then
					state.match.rated = false -- the board was edited by hand
					table.remove(state.pieces, i)
					return function()
						setStatus("Removed " .. piece.color .. " " .. piece.kind)
					end
				end
			end)
		else
			setStatus("Tap a chess piece to delete it")
		end
		return
	end
	local hit = mouse.Hit.Position
	local sq = squareAt(hit)
	local pos, forward
	if sq then
		pos, forward = squarePos(sq), DIRS[state.board.dir]
	else
		pos = Vector3.new(math.floor(hit.X / 4) * 4 + 2, math.floor(hit.Y * 100 + 0.5) / 100, math.floor(hit.Z / 4) * 4 + 2)
		forward = state.board and DIRS[state.board.dir] or DIRS[axisOf(workspace.CurrentCamera.CFrame.LookVector)]
	end
	local facing = facingFor(selection.color, forward)
	for _ = 1, selection.turns do
		facing = rightOf(facing)
	end
	selection.ghost = { kind = KINDS[selection.kindIndex], color = selection.color, sq = sq, pos = pos, facing = facing }
	drawGhost(selection.ghost)
end

local function choose(piece)
	clearSelection()
	selection.piece = piece
	if state.board and piece.sq then
		marker(piece.sq, Color3.fromRGB(255, 220, 0))
		if state.rules then
			if piece.color ~= colorName(state.turn) then
				setStatus("It's " .. colorName(state.turn) .. "'s turn")
				return
			end
			for _, m in ipairs(Engine.legalMoves(engineState())) do
				if m.from == piece.sq then
					marker(m.to, pieceOn(m.to) and Color3.fromRGB(255, 60, 60) or Color3.fromRGB(60, 255, 90))
				end
			end
		end
	end
	setStatus("Selected " .. piece.color .. " " .. piece.kind)
end

local function tapMover()
	if busy or not mouse.Target then
		return
	end
	local tapped = tappedPiece()
	local hit = mouse.Hit.Position
	local sq = tapped and tapped.sq
	if not tapped then
		sq = squareAt(hit)
	end
	local chosen = selection.piece
	if not chosen then
		local piece = tapped or (sq and pieceOn(sq))
		if piece then
			choose(piece)
		end
		return
	end
	local occupant = tapped or (sq and pieceOn(sq))
	if occupant and occupant.color == chosen.color then
		choose(occupant)
		return
	end
	if selection.ghost and sq and sq == selection.ghostSq then
		if doMove(chosen, sq, nil, LP.DisplayName) then -- second tap confirms
			clearSelection()
		end
		return
	end
	local pos
	if sq then
		pos = squarePos(sq)
		if state.rules and chosen.sq and not Engine.find(engineState(), chosen.sq, sq) then
			setStatus("Not a legal move")
			return
		end
	elseif not state.rules or not chosen.sq then
		pos = Vector3.new(math.floor(hit.X / 4) * 4 + 2, math.floor(hit.Y * 100 + 0.5) / 100, math.floor(hit.Z / 4) * 4 + 2)
	else
		return
	end
	selection.ghostSq = sq
	selection.ghost = { kind = chosen.kind, color = chosen.color, pos = pos, facing = chosen.facing }
	drawGhost(selection.ghost)
	setStatus("Press Place (or tap again) to move")
end

local function giveChess()
	giveTool("Chess", "chess", caseModel)
end
local function givePieces()
	giveTool("pieces", "pieces", pawnModel, tapPieces)
end
giveMover = function()
	giveTool("mover", "mover", moverModel, tapMover)
end

---------------------------------------------------------------- dragging the hologram

local drag, cameraType

local function screenRay(input, params)
	local ray = workspace.CurrentCamera:ScreenPointToRay(input.Position.X, input.Position.Y)
	return workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
end

local function endDrag()
	if drag then
		drag = nil
		workspace.CurrentCamera.CameraType = cameraType
	end
end

connect(UIS.InputBegan, function(input, processed)
	local press = input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
	if press and not processed and not drag and active == "chess" and not state.board and screenRay(input, rayFilter(boardHolo)) then
		drag = input
		cameraType = workspace.CurrentCamera.CameraType
		workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	end
end)

connect(UIS.InputChanged, function(input)
	if drag and (input == drag or input.UserInputType == Enum.UserInputType.MouseMovement) then
		local hit = screenRay(input, rayFilter())
		if hit then
			local before = preview.center
			setPreview(hit.Position)
			if preview.center ~= before then
				drawBoard()
			end
		end
	end
end)

connect(UIS.InputEnded, function(input)
	if drag and (input == drag or input.UserInputType == Enum.UserInputType.MouseButton1) then
		endDrag()
	end
end)

---------------------------------------------------------------- commands

local function command(text)
	local t = string.lower(text):gsub("%s+", " "):match("^%s*(.-)%s*$")
	if t == "/chess" then
		giveChess()
	elseif t == "/manual" then
		givePieces()
	elseif t == "/mover" then
		giveMover()
	elseif t == "/unchess" then
		unchess()
	elseif t == "/rating checker" then
		state.rating = true
		setStatus("Rating checker ON")
	elseif t == "/off rating checker" then
		state.rating = false
		setStatus("Rating checker OFF")
	else
		return false
	end
	refreshUI()
	return true
end

local seen = {}
local function onChat(player, text)
	if not player or type(text) ~= "string" then
		return
	end
	local key = player.Name .. "|" .. text
	if seen[key] and os.clock() - seen[key] < 1.5 then
		return
	end
	seen[key] = os.clock()
	if player == LP and command(text) then
		return
	end
	if string.lower(text):match("^%s*/?resign%s*$") then
		local white, black = state.players.white == player.Name, state.players.black == player.Name
		if white or black then
			Game.resign(white and black and colorName(state.turn) or white and "white" or "black")
		end
		return
	end
	local f1, r1, f2, r2 = string.lower(text):match("^%s*([a-h])([1-8])[%s%-]*([a-h])([1-8])%s*$")
	if f1 and state.board and state.rules and state.players[colorName(state.turn)] == player.Name then
		local from = (tonumber(r1) - 1) * 8 + string.byte(f1) - 97
		local to = (tonumber(r2) - 1) * 8 + string.byte(f2) - 97
		local piece = pieceOn(from)
		if piece and doMove(piece, to, nil, player.DisplayName) then
			clearSelection()
		end
	end
end

local function watch(player)
	connect(player.Chatted, function(text)
		onChat(player, text)
	end)
end
for _, player in ipairs(Players:GetPlayers()) do
	watch(player)
end
connect(Players.PlayerAdded, watch)

pcall(function()
	connect(TextChatService.MessageReceived, function(message)
		local source = message.TextSource
		if source then
			onChat(Players:GetPlayerByUserId(source.UserId), message.Text)
		end
	end)
	connect(TextChatService.SendingMessage, function(message)
		onChat(LP, message.Text)
	end)
end)

local chatCommands = {}
pcall(function()
	if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
		return
	end
	for _, alias in ipairs({ "/chess", "/manual", "/mover", "/unchess", "/rating", "/off", "/resign" }) do
		local c = new("TextChatCommand", { Name = "Chess" .. alias:sub(2), PrimaryAlias = alias, Parent = TextChatService })
		table.insert(chatCommands, c)
		connect(c.Triggered, function(_, text)
			onChat(LP, text)
		end)
	end
end)

---------------------------------------------------------------- players tab

shownName = function(name)
	local bot = Bots.get(name)
	if bot then
		return bot.name
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Name == name then
			return p.DisplayName
		end
	end
	return name
end

-- "1240 ELO, 3 won 1 lost" for the player lists
function ui.record(userId)
	local p = Store.data.players[tostring(userId)]
	if not p or not p.rating then
		return "no ELO yet"
	end
	return string.format("%d ELO  |  %dW %dL %dD", p.rating, p.wins, p.losses, p.draws)
end

do
	local page = ui.pages.Players
	local search = element("Frame", page, { Position = offset(12, 8), Size = offset(366, 28), BackgroundColor3 = THEME.card })
	pill(search)
	stroke(search, THEME.line, 0.5)
	drawIcon(search, "Search", 14, THEME.dim, offset(17, 14))
	local query = element("TextBox", search, {
		Name = "Search",
		Position = offset(32, 0),
		Size = offset(322, 28),
		PlaceholderText = "Search players",
		PlaceholderColor3 = THEME.dim,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	element("TextLabel", page, {
		Name = "Hint",
		Position = offset(14, 41),
		Size = offset(362, 14),
		Text = "Tap a king to give that player white or black",
		TextSize = 11,
		TextColor3 = THEME.dim,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local playerList = element("ScrollingFrame", page, {
		Name = "List",
		Position = offset(12, 60),
		Size = offset(374, 160),
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = THEME.line,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = offset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	})
	new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = playerList })

	local teamButtons = {} -- { button, player name, team, ring }

	local function markTeams()
		for _, t in ipairs(teamButtons) do
			local on = state.players[t[3]] == t[2]
			t[1].BackgroundColor3 = on and THEME.pick or THEME.hover
			t[4].Transparency = on and 0 or 1
		end
	end

	local function filter()
		local wanted = string.lower(query.Text or "")
		for _, row in ipairs(playerList:GetChildren()) do
			if row:IsA("Frame") then
				row.Visible = wanted == "" or string.find(string.lower(row.Name), wanted, 1, true) ~= nil
			end
		end
	end
	query:GetPropertyChangedSignal("Text"):Connect(filter)

	function ui.fillPlayers()
		for _, child in ipairs(playerList:GetChildren()) do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		table.clear(teamButtons)
		local everyone = Players:GetPlayers()
		-- you first, then everyone else by name
		table.sort(everyone, function(a, b)
			if (a == LP) ~= (b == LP) then
				return a == LP
			end
			return string.lower(a.DisplayName) < string.lower(b.DisplayName)
		end)
		for i, p in ipairs(everyone) do
			local name = p.Name
			local row = element("Frame", playerList, {
				Name = p.DisplayName .. " " .. name, -- what the search looks at
				Size = offset(364, 40),
				BackgroundColor3 = THEME.card,
				LayoutOrder = i,
			})
			corner(row, 10)
			local initial = element("TextLabel", row, {
				Name = "Initial",
				Position = offset(6, 6),
				Size = offset(28, 28),
				BackgroundColor3 = THEME.hover,
				Font = Enum.Font.GothamBold,
				Text = string.upper(string.match(p.DisplayName, utf8.charpattern) or "?"),
			})
			pill(initial)
			pill(element("ImageLabel", initial, { -- their avatar's face, over the initial
				Size = offset(28, 28),
				Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=48&h=48",
			}))
			element("TextLabel", row, {
				Name = "Display",
				Position = offset(42, 5),
				Size = offset(238, 16),
				Font = Enum.Font.GothamMedium,
				Text = p.DisplayName,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			element("TextLabel", row, {
				Name = "User",
				Position = offset(42, 21),
				Size = offset(238, 14),
				Text = "@" .. name .. "  |  " .. ui.record(p.UserId),
				TextSize = 10,
				TextColor3 = THEME.dim,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			for j, team in ipairs({ "white", "black" }) do
				local b = element("TextButton", row, {
					Name = j == 1 and "White" or "Black",
					Position = offset(286 + (j - 1) * 38, 4),
					Size = offset(32, 32),
					BackgroundColor3 = THEME.hover,
				})
				pill(b)
				local ring = stroke(b, THEME.blue)
				ui.piece(b, "King", team, 22)
				onClick(b, function()
					state.players[team] = name
					state.paused = false
					markTeams()
				end)
				table.insert(teamButtons, { b, name, team, ring })
			end
		end
		markTeams()
		filter()
	end
end

local function playersChanged()
	task.delay(0.2, function()
		if not gui.Parent then
			return
		end
		if ui.window.Visible and ui.tab == "Players" then
			ui.fill(ui.tab)
		end
		refreshUI()
	end)
end
connect(Players.PlayerAdded, playersChanged)
connect(Players.PlayerRemoving, function(player)
	Game.left(player)
	playersChanged()
end)

---------------------------------------------------------------- game and help tabs

do
	local page = ui.pages.Game
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), Parent = page })
	new("UIListLayout", { Padding = UDim.new(0, 5), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
	local order = 0
	local function card(class, name, height, color)
		order = order + 1
		local c = element(class, page, { Name = name, Size = offset(366, height), BackgroundColor3 = color, LayoutOrder = order })
		corner(c, 10)
		return c
	end
	local function words(parent, x, y, width, text, size, color, font)
		return element("TextLabel", parent, {
			Position = offset(x, y),
			Size = offset(width, size + 4),
			Text = text,
			TextSize = size,
			TextColor3 = color,
			Font = font,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
	end

	-- who plays, their ELO and time
	local match = card("Frame", "Match", 40, THEME.card)
	local sides, tags = {}, {}
	for i, team in ipairs({ "white", "black" }) do
		local side = element("TextButton", match, { Name = team, Position = offset((i - 1) * 196, 0), Size = offset(170, 40) })
		ui.piece(side, "King", team, 28, offset(22, 20))
		tags[team] = words(side, 42, 5, 124, "", 10, THEME.dim)
		tags[team].Name = "Info"
		sides[team] = words(side, 42, 19, 124, "", 12, THEME.text, Enum.Font.GothamMedium)
		sides[team].Name = "Player"
		onClick(side, function()
			ui.open("Players")
		end)
	end
	element("TextLabel", match, { Position = offset(171, 0), Size = offset(24, 40), Text = "vs", TextColor3 = THEME.dim })

	-- main buttons
	order = order + 1
	local actions = element("Frame", page, { Name = "Actions", Size = offset(366, 34), LayoutOrder = order })
	local function action(name, x, width, text, icon, fill, color, callback)
		local b = element("TextButton", actions, {
			Name = name,
			Position = offset(x, 0),
			Size = offset(width, 34),
			BackgroundColor3 = fill,
			Font = Enum.Font.GothamBold,
			Text = text,
			TextColor3 = color,
		})
		pill(b)
		new("UIPadding", { PaddingLeft = UDim.new(0, 20), Parent = b })
		drawIcon(b, icon, icon == "Stop" and 14 or 20, color, UDim2.new(0, 2, 0.5, 0))
		onClick(b, callback)
		return b
	end
	action("reset", 0, 134, "Reset board", "King", THEME.blue, THEME.frame, restartBoard)
	local stop = action("stop", 140, 110, "Stop", "Stop", THEME.card, THEME.red, function()
		if state.paused then
			state.paused = false
			return
		end
		cancelled = true
		if Bots.of("white") or Bots.of("black") then
			state.paused = true
			setStatus("Bots paused. Press Resume to go on")
		end
	end)
	stroke(stop, THEME.line)
	stroke(action("resign", 256, 110, "Resign", "Flag", THEME.card, THEME.text, function()
		local white, black = state.players.white == LP.Name, state.players.black == LP.Name
		Game.resign(white ~= black and (white and "white" or "black") or colorName(state.turn))
	end), THEME.line)

	-- settings with a switch
	local function switchRow(name, title, hint, icon, callback)
		local row = card("TextButton", name, 38, THEME.card)
		drawIcon(row, icon, 24, THEME.text, offset(22, 19))
		words(row, 42, 4, 260, title, 12, THEME.text, Enum.Font.GothamMedium)
		local about = words(row, 42, 20, 260, hint, 10, THEME.dim)
		local track = element("Frame", row, { Name = "Switch", Position = offset(320, 12), Size = offset(34, 14), BackgroundColor3 = THEME.line })
		pill(track)
		local knob = element("Frame", track, { Position = offset(-2, -3), Size = offset(20, 20), BackgroundColor3 = THEME.knob })
		pill(knob)
		onClick(row, callback)
		return function(on)
			track.BackgroundColor3 = on and THEME.trackOn or THEME.line
			knob.BackgroundColor3 = on and THEME.blue or THEME.knob
			knob.Position = offset(on and 16 or -2, -3)
		end, about
	end
	local rulesSwitch = switchRow("rules", "Chess rules", "Turns and legal moves only", "Rook", function()
		state.rules = not state.rules
		if state.match.started then
			state.match.rated = false
		end
		clearSelection()
	end)
	local ratingSwitch, ratingHint = switchRow("rating", "Rating checker", "Stockfish ratings in chat", "Queen", function()
		command(state.rating and "/off rating checker" or "/rating checker")
	end)
	local messageSwitch = switchRow("messages", "Move messages", "Says each move in chat", "Chat", function()
		state.messages = not state.messages
	end)
	local griefSwitch = switchRow("grief", "Grief alerts", "Says who paints or deletes your board", "Flag", function()
		state.griefAlerts = not state.griefAlerts
	end)

	-- a card with a row of choices
	local function choices(name, icon, title, x, step, width, list, pick)
		local row = card("Frame", name, 38, THEME.card)
		drawIcon(row, icon, 22, THEME.text, offset(22, 19))
		words(row, 42, 11, 70, title, 12, THEME.text, Enum.Font.GothamMedium)
		local chips = {}
		for i, info in ipairs(list) do
			local chip = element("TextButton", row, {
				Name = info[1],
				Position = offset(x + (i - 1) * step, 7),
				Size = offset(width, 24),
				BackgroundColor3 = THEME.card,
				Font = Enum.Font.GothamMedium,
				TextSize = 11,
				Text = info[2],
			})
			pill(chip)
			chips[i] = { chip, stroke(chip, THEME.line) }
			onClick(chip, function()
				pick(i)
			end)
		end
		return function(chosen)
			for i, chip in ipairs(chips) do
				local on = chosen == i
				chip[1].BackgroundColor3 = on and THEME.pick or THEME.card
				chip[1].TextColor3 = on and THEME.blue or THEME.dim
				chip[2].Color = on and THEME.blue or THEME.line
			end
		end
	end

	local TIMES = { 0, 1, 3, 5, 10 }
	local showTimer = choices("Timer", "Clock", "Timer", 124, 47, 42,
		{ { "TimeOff", "Off" }, { "Time1", "1 min" }, { "Time3", "3 min" }, { "Time5", "5 min" }, { "Time10", "10 min" } }, function(i)
			state.timer = TIMES[i]
			local m = state.match
			if m.started and not m.over then
				setStatus("The new timer starts with the next game")
			end
		end)
	local speeds = {}
	for i, info in ipairs(SPEEDS) do
		speeds[i] = { info[1], info[1] }
	end
	local showSpeed = choices("Speed", "Knight", "Speed", 182, 60, 54, speeds, function(i)
		state.speed = i
		applySpeed()
	end)

	-- the parts that change while playing
	function ui.clocks()
		ratingHint.Text = Analyst.offline and "Stockfish not reachable: built-in engine" or "Stockfish ratings in chat"
		local timed = Game.timed()
		for team, tag in pairs(tags) do
			local elo = Game.elo(team)
			local text = (team == "white" and "White" or "Black") .. "  |  " .. (elo and (elo .. " ELO") or "new")
			if timed then
				text = text .. "  |  " .. Game.time(team)
			end
			if tag.Text ~= text then
				tag.Text = text
			end
		end
		if ui.drawHud then
			ui.drawHud()
		end
	end

	function ui.sync()
		for team, label in pairs(sides) do
			label.Text = shownName(state.players[team])
		end
		rulesSwitch(state.rules)
		ratingSwitch(state.rating)
		messageSwitch(state.messages)
		griefSwitch(state.griefAlerts)
		stop.Text = state.paused and "Resume" or "Stop"
		showTimer(table.find(TIMES, state.timer))
		showSpeed(state.speed)
		local turn = state.board and colorName(state.turn) or "white"
		if ui.turn ~= turn then
			ui.turn = turn
			ui.turnHolder:ClearAllChildren()
			ui.piece(ui.turnHolder, "Pawn", turn, 20)
		end
		ui.clocks()
		ui.showStatus()
	end
end

-- a list that scrolls, with its rows one under another
function ui.column(page)
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), Parent = page })
	new("UIListLayout", { Padding = UDim.new(0, 5), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
end

function ui.line(parent, x, y, width, height, text, size, color, font)
	return element("TextLabel", parent, {
		Position = offset(x, y),
		Size = offset(width, height),
		Text = text,
		TextSize = size,
		TextColor3 = color,
		Font = font,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
end

function ui.badge(parent, icon, x, y)
	local badge = element("Frame", parent, { Position = offset(x, y), Size = offset(30, 30), BackgroundColor3 = THEME.hover })
	pill(badge)
	drawIcon(badge, icon, 20, THEME.blue)
end

function ui.iconOf(bot)
	return bot.icon or (bot.kind == "mimic" and "Pawn" or "Rook")
end

function ui.about(bot)
	if bot.kind == "mimic" then
		local p = Store.data.players[bot.source]
		return "Copies " .. (p and p.name or "a player") .. "  |  " .. (p and p.count or 0) .. " moves studied"
	end
	return bot.elo .. " ELO  |  " .. (bot.about or "your bot")
end

do
	local page = ui.pages.Bots
	ui.column(page)

	function ui.fillBots()
		for _, child in ipairs(page:GetChildren()) do
			if child:IsA("Frame") or child:IsA("TextLabel") then
				child:Destroy()
			end
		end
		for i, bot in ipairs(Bots.all()) do
			local ref = "bot:" .. bot.id
			local row = element("Frame", page, { Name = bot.id, Size = offset(366, 42), BackgroundColor3 = THEME.card, LayoutOrder = i })
			corner(row, 10)
			ui.badge(row, ui.iconOf(bot), 6, 6)
			ui.line(row, 44, 5, 234, 16, bot.name, 12, THEME.text, Enum.Font.GothamMedium)
			ui.line(row, 44, 22, 234, 14, ui.about(bot), 10, THEME.dim)
			for j, team in ipairs({ "white", "black" }) do
				local on = state.players[team] == ref
				local b = element("TextButton", row, {
					Name = j == 1 and "White" or "Black",
					Position = offset(286 + (j - 1) * 38, 5),
					Size = offset(32, 32),
					BackgroundColor3 = on and THEME.pick or THEME.hover,
				})
				pill(b)
				if on then
					stroke(b, THEME.blue)
				end
				ui.piece(b, "King", team, 22)
				onClick(b, function()
					if state.players[team] == ref then
						state.players[team] = LP.Name -- tap again to take the side back
					else
						state.players[team] = ref
						setStatus(bot.name .. " plays " .. team)
					end
					state.paused = false
					ui.fillBots()
				end)
			end
		end
		element("TextLabel", page, {
			Size = offset(360, 30),
			Text = "Tap a king to seat a bot. Tap it again to take the side back. Make your own in the Custom tab.",
			TextSize = 11,
			TextColor3 = THEME.dim,
			TextWrapped = true,
			LayoutOrder = 1000,
		})
	end
end

do
	local page = ui.pages.Custom
	ui.column(page)
	local mode, chosen = "elo", nil

	local function clean(text)
		text = (text or ""):match("^%s*(.-)%s*$")
		local cut = utf8.len(text) and utf8.offset(text, 21)
		if cut then
			text = text:sub(1, cut - 1)
		end
		return text ~= "" and text or nil
	end

	local function box(parent, name, x, y, width, hint)
		local holder = element("Frame", parent, { Position = offset(x, y), Size = offset(width, 30), BackgroundColor3 = THEME.frame })
		corner(holder)
		stroke(holder, THEME.line, 0.3)
		return element("TextBox", holder, {
			Name = name,
			Position = offset(10, 0),
			Size = offset(width - 20, 30),
			PlaceholderText = hint,
			PlaceholderColor3 = THEME.dim,
			ClearTextOnFocus = false,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
	end

	local function create(parent, name, x, y, width, callback)
		local b = element("TextButton", parent, {
			Name = name,
			Position = offset(x, y),
			Size = offset(width, 30),
			BackgroundColor3 = THEME.blue,
			Font = Enum.Font.GothamBold,
			TextColor3 = THEME.frame,
			Text = "Create bot",
		})
		pill(b)
		onClick(b, callback)
	end

	local modes = element("Frame", page, { Name = "Modes", Size = offset(366, 30), LayoutOrder = 1 })
	local tabs = {}
	for i, info in ipairs({ { "elo", "ByElo", "By ELO" }, { "mimic", "Mimic", "Mimic player" } }) do
		local b = element("TextButton", modes, {
			Name = info[2],
			Position = offset((i - 1) * 186, 0),
			Size = offset(180, 30),
			BackgroundColor3 = THEME.card,
			Font = Enum.Font.GothamMedium,
			Text = info[3],
		})
		pill(b)
		tabs[info[1]] = { b, stroke(b, THEME.line) }
		onClick(b, function()
			mode = info[1]
			ui.fillCustom()
		end)
	end

	-- by ELO
	local byElo = element("Frame", page, { Name = "EloForm", Size = offset(366, 72), BackgroundColor3 = THEME.card, LayoutOrder = 2 })
	corner(byElo, 10)
	local eloBox = box(byElo, "Elo", 6, 6, 134, "ELO 100-3200")
	local eloName = box(byElo, "EloName", 146, 6, 214, "Bot name")
	create(byElo, "CreateElo", 6, 38, 354, function()
		local elo = tonumber(clean(eloBox.Text) or "")
		if not elo then
			setStatus("Type an ELO number, like 1200")
			return
		end
		elo = math.floor(math.max(100, math.min(3200, elo)))
		local name = clean(eloName.Text) or ("Bot " .. elo)
		Bots.create("elo", name, elo)
		eloBox.Text, eloName.Text = "", ""
		setStatus(name .. " created. Seat it in the Bots tab")
		ui.fillCustom()
	end)

	-- mimic a player
	local mimicForm = element("Frame", page, { Name = "MimicForm", Size = offset(366, 42), BackgroundColor3 = THEME.card, LayoutOrder = 90 })
	corner(mimicForm, 10)
	local mimicName = box(mimicForm, "MimicName", 6, 6, 214, "Bot name")
	create(mimicForm, "CreateMimic", 226, 6, 134, function()
		local p = chosen and Store.data.players[chosen]
		if not p or p.count == 0 then
			setStatus("Pick a player who has made some moves")
			return
		end
		local name = clean(mimicName.Text) or (p.name .. " bot")
		Bots.create("mimic", name, p.rating or 1200, chosen)
		mimicName.Text = ""
		setStatus(name .. " created. Seat it in the Bots tab")
		ui.fillCustom()
	end)

	-- everyone whose moves were seen, and everyone here now
	local function students()
		local list, seen = {}, {}
		for id, p in pairs(Store.data.players) do
			table.insert(list, { id = id, name = p.name or "?", count = p.count or 0 })
			seen[id] = true
		end
		for _, player in ipairs(Players:GetPlayers()) do
			local id = tostring(player.UserId)
			if not seen[id] then
				table.insert(list, { id = id, name = player.DisplayName, count = 0 })
			end
		end
		table.sort(list, function(a, b)
			if a.count ~= b.count then
				return a.count > b.count
			end
			return a.name:lower() < b.name:lower()
		end)
		return list
	end

	function ui.fillCustom()
		for _, child in ipairs(page:GetChildren()) do
			if child:GetAttribute("row") then
				child:Destroy()
			end
		end
		for key, tab in pairs(tabs) do
			local on = key == mode
			tab[1].BackgroundColor3 = on and THEME.pick or THEME.card
			tab[1].TextColor3 = on and THEME.blue or THEME.dim
			tab[2].Color = on and THEME.blue or THEME.line
		end
		byElo.Visible = mode == "elo"
		mimicForm.Visible = mode == "mimic"

		local function row(class, name, height, order, color)
			local r = element(class, page, { Name = name, Size = offset(366, height), BackgroundColor3 = color, LayoutOrder = order })
			r:SetAttribute("row", true)
			if color then
				corner(r, 10)
			end
			return r
		end
		local function note(text, order)
			local n = row("TextLabel", "Note", 18, order)
			n.Text, n.TextSize, n.TextColor3 = text, 11, THEME.dim
		end

		if mode == "mimic" then
			note("Choose who to copy. More games make a better copy.", 3)
			for i, s in ipairs(students()) do
				if i > 30 then
					break
				end
				local on = chosen == s.id
				local r = row("TextButton", "Study" .. s.id, 30, 3 + i, on and THEME.pick or THEME.card)
				ui.line(r, 12, 0, 220, 30, s.name, 12, on and THEME.blue or THEME.text, Enum.Font.GothamMedium)
				ui.line(r, 250, 0, 110, 30, s.count == 0 and "no moves yet" or (s.count .. " moves"), 11, THEME.dim)
				onClick(r, function()
					chosen = s.id
					ui.fillCustom()
				end)
			end
		end

		note(#Store.data.bots == 0 and "Your bots will be listed here." or "Your bots (tap a name to change it)", 100)
		for i, bot in ipairs(Store.data.bots) do
			local r = row("Frame", bot.id, 42, 100 + i, THEME.card)
			ui.badge(r, ui.iconOf(bot), 6, 6)
			local title = element("TextBox", r, {
				Name = "Rename",
				Position = offset(44, 4),
				Size = offset(270, 18),
				Font = Enum.Font.GothamMedium,
				Text = bot.name,
				ClearTextOnFocus = false,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			ui.line(r, 44, 22, 270, 14, ui.about(bot), 10, THEME.dim)
			title.FocusLost:Connect(function()
				bot.name = clean(title.Text) or bot.name
				title.Text = bot.name
				Store.save()
				refreshUI()
			end)
			local del = element("TextButton", r, { Name = "Delete", Position = offset(326, 5), Size = offset(32, 32), BackgroundColor3 = THEME.hover })
			pill(del)
			drawIcon(del, "Trash", 18, THEME.red)
			onClick(del, function()
				Bots.remove(bot)
				ui.fillCustom()
			end)
		end
		if not Store.canSave then
			note("This executor cannot save files: ELO and bots last until you leave.", 200)
		end
	end
end

do
	local page = ui.pages.Help
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 4), Parent = page })
	new("UIListLayout", { Padding = UDim.new(0, 3), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
	for i, info in ipairs({
		{ "/chess", "Get the board tool" },
		{ "/manual", "Place or remove one piece" },
		{ "/mover", "Move pieces by tapping" },
		{ "/unchess", "Clear the whole board" },
		{ "/rating checker", "Rate every move" },
		{ "/off rating checker", "Stop rating moves" },
		{ "e2 e4", "Move by chat on your turn" },
		{ "resign", "Give up the game (chat)" },
	}) do
		local row = element("Frame", page, { Size = offset(366, 24), BackgroundColor3 = THEME.card, LayoutOrder = i })
		corner(row)
		local chip = element("TextLabel", row, {
			Position = offset(4, 3),
			Size = offset(132, 18),
			BackgroundColor3 = THEME.frame,
			Font = Enum.Font.Code,
			TextColor3 = THEME.blue,
			Text = info[1],
		})
		pill(chip)
		element("TextLabel", row, {
			Position = offset(143, 0),
			Size = offset(218, 24),
			Text = info[2],
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
	end
	for i, text in ipairs({
		"ELO counts when White and Black are different people, or one is a bot.",
		"A new player's first game sets their ELO. Editing the board by hand or turning rules off makes a game unrated.",
		"Drag the tab bar to move this window.",
	}) do
		element("TextLabel", page, {
			Size = offset(360, i == 3 and 18 or 30),
			Text = text,
			TextSize = 11,
			TextColor3 = THEME.dim,
			TextWrapped = true,
			LayoutOrder = 100 + i,
		})
	end
end

-- draggable open/close button
do
	local toggle = element("TextButton", gui, { Name = "Toggle", Position = offset(12, 120), Size = offset(48, 48), BackgroundColor3 = THEME.card })
	pill(toggle)
	stroke(toggle, THEME.line, 0.2)
	ui.piece(toggle, "Knight", "white", 32)
	ui.draggable(toggle, toggle, function()
		ui.window.Visible = not ui.window.Visible
		if ui.window.Visible then
			ui.open(ui.tab)
		end
		refreshUI()
	end)
end

-- the two clocks, while the window is closed
do
	local hud = element("Frame", gui, {
		Name = "Clock",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 4),
		Size = offset(180, 30),
		BackgroundColor3 = THEME.frame,
		Active = true,
		Visible = false,
	})
	pill(hud)
	stroke(hud, THEME.line, 0.3)
	local faces = {}
	for i, team in ipairs({ "white", "black" }) do
		local face = element("Frame", hud, { Name = team, Position = offset(3 + (i - 1) * 88, 3), Size = offset(86, 24), BackgroundColor3 = THEME.card })
		pill(face)
		ui.piece(face, "King", team, 18, offset(14, 12))
		faces[team] = { face, element("TextLabel", face, { Name = "Time", Position = offset(26, 0), Size = offset(54, 24), Font = Enum.Font.GothamBold, TextSize = 13 }) }
	end
	ui.draggable(hud, hud)

	function ui.drawHud()
		local m = state.match
		local show = state.board ~= nil and state.rules and Game.timed() and not ui.window.Visible
		hud.Visible = show
		status.Position = UDim2.new(0.5, 0, 0, show and 38 or 4)
		if not show then
			return
		end
		for team, face in pairs(faces) do
			face[1].BackgroundColor3 = not m.over and colorName(state.turn) == team and THEME.pick or THEME.card
			face[2].Text = Game.time(team)
			face[2].TextColor3 = m.left and m.left[team] < 30 and THEME.red or THEME.text
		end
	end
end

---------------------------------------------------------------- grief alerts

-- Roblox doesn't say who changed a block, so it is put down to the nearest player who has
-- the Paint or Delete tool out. If nobody has, nobody is named.
do
	local REACH, REPEAT = 45, 60 -- studs from the block; seconds before saying it again
	local expected = Grief.expected
	local known = {} -- your board and piece blocks as they last looked
	local holding = {} -- player -> when they were last seen with each tool out
	local tally = {} -- user id -> how much they have painted and deleted

	local function has(player, kind)
		local character = player.Character
		for _, tool in ipairs(character and character:GetChildren() or {}) do
			if tool:IsA("Tool") and string.find(string.lower(tool.Name), kind, 1, true) then
				return true
			end
		end
		return false
	end

	local function suspect(kind, at, now)
		if not busy and has(LP, kind) then
			return nil -- you, doing it by hand
		end
		local best, nearest = nil, REACH
		for player, seen in pairs(holding) do
			local character = player.Character
			local root = character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Head"))
			if root and now - (seen[kind] or -math.huge) < 3 then
				local far = (root.Position - at).Magnitude
				if far <= nearest then
					best, nearest = player, far
				end
			end
		end
		return best
	end

	local function blame(kind, at, now)
		local player = suspect(kind, at, now)
		if not player and kind == "delete" then
			kind = "paint" -- some games swap a painted block for a new one
			player = suspect(kind, at, now)
		end
		if not player then
			return
		end
		local t = tally[player.UserId] or { paint = 0, delete = 0, said = -math.huge }
		tally[player.UserId] = t
		t[kind] = t[kind] + 1
		local limit = kind == "paint" and CONFIG.GRIEF_PAINTS or CONFIG.GRIEF_DELETES
		if t[kind] >= limit and now - t.said >= REPEAT then
			t.said, t.paint, t.delete = now, 0, 0
			say(player.DisplayName .. " is griefing")
			setStatus(player.DisplayName .. " is griefing. Reset board repairs it")
		end
	end

	function Grief.watch()
		local now = os.clock()
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LP then
				for _, kind in ipairs({ "paint", "delete" }) do
					if has(player, kind) then
						holding[player] = holding[player] or {}
						holding[player][kind] = now
					end
				end
			end
		end
		local hits = {}
		for brick, was in pairs(known) do
			-- a block that has only just appeared may still be getting its colour
			local ours = (expected[brick] or 0) > now or now - was.since < 2
			if not Builder.standing(brick) then
				known[brick], expected[brick] = nil, nil
				if not ours then
					table.insert(hits, { "delete", was.at })
				end
			else
				local color, old = brick.Color, was.color
				if brick.Material ~= was.material
					or math.abs(color.R - old.R) + math.abs(color.G - old.G) + math.abs(color.B - old.B) > 0.02 then
					was.color, was.material = color, brick.Material
					if not ours then
						table.insert(hits, { "paint", was.at })
					end
				end
				was.at = brick.Position
			end
		end
		for brick in pairs(brickOwner) do
			if not known[brick] and Builder.standing(brick) then
				known[brick] = { color = brick.Color, material = brick.Material, at = brick.Position, since = now }
			end
		end
		if state.griefAlerts then
			for _, hit in ipairs(hits) do
				blame(hit[1], hit[2], now)
			end
		end
	end
end

-- the clock, the bots' turns and the grief watch
do
	local since = 0
	connect(RunService.Heartbeat, function(dt)
		since = since + (dt or 0)
		if since < 0.25 then
			return
		end
		local step = since
		since = 0
		Game.tick(step)
		Game.botTurn()
		ui.clocks()
		Grief.watch()
	end)
end

-- if the script is run again, keep tracking the board that is already built
local owners = table.clone(state.pieces)
if state.board then
	table.insert(owners, state.board)
end
for _, owner in ipairs(owners) do
	for _, b in ipairs(owner.bricks) do
		if b.Parent then
			brickOwner[b] = owner
		end
	end
end

env.ChessCleanup = function()
	cancelled = true
	Builder.abort()
	endDrag()
	for _, c in ipairs(connections) do
		c:Disconnect()
	end
	for _, c in ipairs(chatCommands) do
		c:Destroy()
	end
	for _, tool in pairs(myTools) do
		tool:Destroy()
	end
	gui:Destroy()
	holo:Destroy()
end

refreshUI()
setStatus("Chess loaded! Type /chess or tap the knight button")

