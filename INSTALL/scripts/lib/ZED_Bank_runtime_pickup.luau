-- ============================================================================
-- GTA VI + VISE mod (NOT GTA V / FiveM). ZED_BankHeist: taking the vault drill from Yasmani's counter.
-- The walk up to the counter and the put-down animation run backwards. Kept out of ZED_Bank.luau because VISE refuses
-- a script over 262144 bytes (vise.log: "Luau script not loaded") and that file is close to it.
-- ============================================================================
return function(COUNTER, c)
	local CFG, N, nat, j32, log_, dist = c.CFG, c.N, c.nat, c.j32, c.log_, c.dist
	local HAND, PICK_SPOT, D_HD2 = c.HAND, c.PICK_SPOT, c.D_HD2
	local ANIM_STATE, anim_params = c.ANIM_STATE, c.anim_params

	-- The put-down (scenario carry_putdown_hammer_counter) run backwards = a pick-up. The game ignores a negative
	-- playback rate, so every frame shows the clip a little earlier (checked in game with Animations menu, test 4).
	COUNTER.reverse_take = function(ped, take: () -> ()): boolean
		local root = "ambient@scenarios@carry@putdown@hammer@counter@male_a@average@"
		local steps = {
			{ dict = root .. "stand_exit", clip = "exit_front" }, -- backwards: the hand goes to the counter
			{ dict = root .. "stand_enter_withprop", clip = "enter_back_rf", lift = true }, -- backwards: lift
		}
		for _, st in ipairs(steps) do nat(N.REQ_ANIM_DICT, j32(st.dict)) end
		local ready = false
		for _ = 1, 240 do
			ready = nat(N.ANIM_DICT_LOADED, j32(steps[1].dict)) == true and nat(N.ANIM_DICT_LOADED, j32(steps[2].dict)) == true
			if ready then break end
			vise.wait(0)
		end
		if not ready then
			log_("pickup: the put-down clips did not load, using the normal pickup clips")
			return false
		end
		local len = math.clamp(tonumber(CFG.kit_pickup_reverse_time) or 1.5, 0.3, 5.0)
		local function show(st, phase: number, blend: number): ()
			local p = anim_params(j32(st.dict), j32(st.clip), { name = "reverse", dur = -1, flags = 2 })
			buffer.writef32(p, 0x10, phase) -- start phase
			buffer.writef32(p, 0x14, 0.001) -- playback rate
			buffer.writef32(p, 0x20, blend)
			buffer.writef32(p, 0x50, blend)
			nat(N.PLAY_SCRIPTED_ANIM, ped, p)
		end
		-- metres between her hand and the drill, nil when either is unknown
		local function reach(): number?
			if not COUNTER.ent or HAND.bone < 1 then return nil end
			local ok, bx, by, bz = pcall(vise.native.call, "ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, HAND.bone)
			local dx, dy, dz = nat(N.GET_ENTITY_COORDS, COUNTER.ent, true)
			if not ok or type(bx) ~= "number" or type(dx) ~= "number" then return nil end
			return dist(bx, by, bz, dx, dy, dz)
		end
		-- Ease from standing straight into the reach: the clip's end is a step away from the counter, so start part-way in.
		-- The blend must be finished before the next frame is shown, else the rest of it is cut off (a visible snap).
		local first = math.clamp(CFG.kit_pickup_reach_start or 0.7, 0.2, 0.99)
		local ease = math.clamp(CFG.kit_pickup_ease or 0.5, 0.1, 2.0)
		show(steps[1], first, ease)
		local e0 = ANIM_STATE.clock or 0
		while (ANIM_STATE.clock or 0) - e0 < ease + 0.08 do vise.wait(0) end
		local taken, best = false, math.huge
		local latest = CFG.kit_pickup_grab_at or 0.9
		local lift_end = math.clamp(CFG.kit_pickup_lift_end or 0.35, 0.0, 0.8)
		for _, st in ipairs(steps) do
			local t0 = ANIM_STATE.clock or 0
			while true do
				local run = (ANIM_STATE.clock or 0) - t0
				-- the reach picks up speed from the held first frame
				if not st.lift then run = run < 0.3 and run * run / 0.6 or run - 0.15 end
				local phase = (st.lift and 1.0 or first) - run / len
				if phase <= 0 then break end
				phase = math.clamp(phase, 0.01, 0.99)
				if st.lift and phase < lift_end then break end -- the rest only walks her backwards
				show(st, phase, 0.0)
				if not taken then
					-- take the drill when her hand was closest and starts to leave it again; "latest" is the safety net
					local d = reach()
					if d and d < best then best = d end
					local leaving = d ~= nil and best < 0.45 and d > best + 0.02
					if leaving or (st.lift and phase <= latest) then
						taken = true
						take()
						log_(string.format("pickup: drill taken in %s at %.2f (%s), hand %.2f m away, closest %.2f m", st.clip, phase,
							leaving and "hand reached it" or "latest moment", d or -1, best))
					end
				end
				vise.wait(0)
			end
			log_(string.format("pickup: %s played backwards", st.clip))
		end
		return true
	end
	-- How the drill sits in her hand (offset from PH_R_Hand in metres, turn in degrees), set by eye in game. That hand
	-- point turns between the two animations, so each has its own.
	COUNTER.hold_take = { x = 0.10, y = 0.08, z = 0.20, rx = -15, ry = -135, rz = 15 }
	COUNTER.hold_put = { x = -0.04, y = 0.12, z = -0.02, rx = 95, ry = -160, rz = -165 }
	-- Halfway through the blend into the put-away, change to its hold (once: moving there in steps makes the drill tumble).
	COUNTER.switch_to_put = function(ped): ()
		local t0, len = ANIM_STATE.clock or 0, math.clamp(CFG.kit_pickup_blend or 0.5, 0.1, 2.0)
		ANIM_STATE.each = function()
			if (ANIM_STATE.clock or 0) - t0 < len / 2 then return end
			ANIM_STATE.each = nil
			HAND.custom = COUNTER.hold_put
			c.hand_attach(ped)
		end
	end
	-- Highest walking pace of the player, 1 = normal walk; nil gives it back to the game. (The move rate override did not
	-- slow her down at all: she still arrived at 1.2-1.6 m/s.)
	COUNTER.pace = function(ped, rate: number?): ()
		if rate then
			pcall(vise.native.call, "PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", ped, rate)
		else
			pcall(vise.native.call, "PED::_CLEAR_PED_MAX_MOVE_BLEND_RATIO", "h->", ped)
		end
	end
	-- Walks the player to the pickup spot and turns them to the desk, no teleport. False when they could not get there.
	COUNTER.walk_up = function(ped): boolean
		local spot = PICK_SPOT
		if not spot then return true end
		local function clock(): number return ANIM_STATE.clock or 0 end
		local function away(): number
			local x, y = nat(N.GET_ENTITY_COORDS, ped, true)
			return type(x) == "number" and math.sqrt((x - spot.x) ^ 2 + (y - spot.y) ^ 2) or math.huge
		end
		local function turn_left(): number -- radians still to turn, -pi to pi
			local d = spot.h - (nat(N.GET_ENTITY_HEADING, ped) or spot.h)
			return math.atan2(math.sin(d), math.cos(d))
		end
		-- around furniture, for the long way; it ignores targets that are only a step away
		local function walk_nav(): ()
			nat(N.GO_TO_COORD, ped, spot.x, spot.y, spot.z, 1.0, string.rep("\0", 16), 0, 786603, 0.0)
		end
		-- TASK::TASK_GO_STRAIGHT_TO_COORD: any distance, and she ends facing h. It takes one packed 80-byte struct
		-- (VISE docs, ped-flags-anims-tasks 5.3), handed over as ten 8-byte cells.
		local function walk_straight(x: number, y: number, h: number, pace: number?): ()
			local s = buffer.create(80)
			buffer.writef32(s, 0x00, x)
			buffer.writef32(s, 0x04, y)
			buffer.writef32(s, 0x08, spot.z)
			buffer.writef32(s, 0x10, pace or 1.0) -- 1 = normal walk
			buffer.writei32(s, 0x14, 8000) -- ms; 0 would cancel it silently
			buffer.writeu8(s, 0x18, 1) -- stop at the end
			buffer.writef32(s, 0x20, h)
			local cells = {}
			for i = 0, 9 do
				cells[i + 1] = string.format("0x%08X%08X", buffer.readu32(s, i * 8 + 4), buffer.readu32(s, i * 8))
			end
			local ok, err = pcall(vise.native.call, "0xB0E190742894A84B", "h,u64,u64,u64,u64,u64,u64,u64,u64,u64,u64->", ped, table.unpack(cells))
			if not ok then log_("pickup: straight walk refused: " .. tostring(err)) end
		end
		-- Waits for a walk order: until done() or until she has stopped moving and turning. She gets time for the first step.
		local walked, speed = 0.0, 0.0
		local slow_from = math.clamp(CFG.kit_pickup_slow_from or 1.6, 0.2, 4.0)
		local slowest = math.clamp(CFG.kit_pickup_slowest or 0.4, 0.2, 1.0)
		local function pace_at(d: number): number return slowest + (1.0 - slowest) * math.clamp(d / slow_from, 0, 1) end
		local speeds, marks = {}, { 1.2, 0.9, 0.6, 0.3 } -- for the log: her real speed at these distances
		-- left(): metres still to walk; given, she gets slower the less is left
		local function wait_walk(done: () -> boolean, left: (() -> number)?): ()
			local t0, active, going = clock(), clock(), false
			local lx, ly = nat(N.GET_ENTITY_COORDS, ped, true)
			local lh = turn_left()
			while clock() - t0 < 10.0 and not done() do
				if left then
					local d = left()
					COUNTER.pace(ped, pace_at(d))
					while marks[1] and d <= marks[1] do
						table.insert(speeds, string.format("%.1f m: %.2f", table.remove(marks, 1) :: number, speed))
					end
				end
				local c = clock()
				vise.wait(0)
				local x, y = nat(N.GET_ENTITY_COORDS, ped, true)
				local h = turn_left()
				if type(x) == "number" and type(lx) == "number" then
					local step = math.sqrt((x - lx) ^ 2 + (y - ly) ^ 2)
					if step > 0.005 or math.abs(h - lh) > 0.01 then
						active, going = clock(), true
						walked += step
					end
					if clock() > c then speed += (step / (clock() - c) - speed) * 0.3 end
				end
				lx, ly, lh = x, y, h
				if clock() - active > (going and 0.35 or 1.5) then break end
			end
		end
		-- At the spot, or just past the closest she gets to it: stop there, never walk on to come back.
		-- The direction does not matter here, step 2 turns her.
		local closest = math.huge
		local function there(): boolean
			local d = away()
			closest = math.min(closest, d)
			return d <= 0.08 or (closest < 0.35 and d > closest + 0.02)
		end
		-- Coming from the side she first heads for a point behind the spot and curves in from there, so she already turns to
		-- the desk while walking. The pace of the order itself drops too, not only the cap.
		local curved = false
		local function walk_up_slowly(): ()
			local fx, fy = -math.sin(spot.h), math.cos(spot.h) -- towards the desk
			local x, y = nat(N.GET_ENTITY_COORDS, ped, true)
			local d = away()
			if type(x) == "number" and d > 0.3 and ((spot.x - x) * fx + (spot.y - y) * fy) / d < 0.87 then -- over 30 degrees off
				curved = true
				local back = math.clamp(d * 0.6, 0.35, 0.8)
				local vx, vy = spot.x - fx * back, spot.y - fy * back
				local function to_via(): number
					local px, py = nat(N.GET_ENTITY_COORDS, ped, true)
					return type(px) == "number" and math.sqrt((px - vx) ^ 2 + (py - vy) ^ 2) or 0
				end
				walk_straight(vx, vy, spot.h, pace_at(to_via() + back))
				wait_walk(function() return to_via() <= 0.25 end, function() return to_via() + back end)
			end
			closest = math.huge
			walk_straight(spot.x, spot.y, spot.h, pace_at(away()))
			if away() > slow_from * 0.5 then
				wait_walk(function() return away() <= slow_from * 0.5 end, away)
				walk_straight(spot.x, spot.y, spot.h, pace_at(away()))
			end
			if away() > slow_from * 0.25 then
				wait_walk(function() return away() <= slow_from * 0.25 end, away)
				walk_straight(spot.x, spot.y, spot.h, slowest)
			end
			wait_walk(there, away)
			nat(N.CLEAR_TASKS_SOFT, ped, false, false)
			COUNTER.pace(ped, nil)
		end
		-- load the clips while she walks, so she does not stand waiting for them at the desk
		for _, d in ipairs({ "stand_exit", "stand_enter_withprop" }) do
			nat(N.REQ_ANIM_DICT, j32("ambient@scenarios@carry@putdown@hammer@counter@male_a@average@" .. d))
		end
		nat(N.REQ_ANIM_DICT, j32(D_HD2))
		-- 1. always walk, however close she is; the last metre is a straight walk that ends facing the desk
		local start, near, how = away(), 0.25, "straight"
		if start > slow_from + 0.5 then
			walk_nav()
			wait_walk(function() return away() <= slow_from + 0.2 end)
		end
		if away() > 0.08 then walk_up_slowly() end
		local arrive = speed
		if away() > near then -- did not get there: once around the furniture
			how = "around"
			closest = math.huge
			walk_nav()
			wait_walk(there, away)
			COUNTER.pace(ped, nil)
		end
		if away() > near and away() <= 1.5 then -- too close for a step: one step back from the desk, then walk up
			how = "step back"
			walk_straight(spot.x + math.sin(spot.h) * 0.8, spot.y - math.cos(spot.h) * 0.8, spot.h)
			wait_walk(function() return false end)
			walk_up_slowly()
		end
		local left = away()
		nat(N.CLEAR_TASKS_SOFT, ped, false, false) -- the walk is over, it must not fight the turn or the animation
		if left > 0.6 then
			log_(string.format("pickup: could not reach the desk, %.2f m short (started %.2f m away, walked %.2f m)", left, start, walked))
			return false
		end
		-- 2. onto the exact spot and direction of the animation, in one eased movement right as she stops. (The game's own
		-- turn, TASK_ACHIEVE_HEADING, never turned her in any log.)
		local gap, off = away(), math.deg(turn_left())
		local function line_up(): ()
			local x0, y0, z0 = nat(N.GET_ENTITY_COORDS, ped, true)
			if type(x0) ~= "number" then return end
			local h0, dh = nat(N.GET_ENTITY_HEADING, ped) or spot.h, turn_left()
			local len, t0 = math.clamp(math.max(away() / 0.3, math.abs(dh) / 1.2), 0.15, 2.0), clock()
			while true do
				local k = math.min(1, (clock() - t0) / len)
				local s = k * k * (3 - 2 * k)
				nat(N.SET_COORDS, ped, x0 + (spot.x - x0) * s, y0 + (spot.y - y0) * s, z0 + (spot.z - z0) * s, false, false, false, 0.0)
				nat(N.SET_ENTITY_HEADING, ped, h0 + dh * s)
				if k >= 1 then break end
				vise.wait(0)
			end
		end
		-- 3. she must then stand there, exactly, for a short pause; if she still drifts off, line up again
		local pause = math.clamp(CFG.kit_pickup_pause or 0.35, 0.0, 3.0)
		local tries = 0
		repeat
			if away() > 0.01 or math.abs(turn_left()) > 0.01 then line_up() end
			tries += 1
			local t0 = clock()
			while clock() - t0 < pause do vise.wait(0) end
			local exact = away() <= 0.02 and math.abs(turn_left()) <= 0.02
		until exact or tries >= 3
		log_(string.format("pickup: at the desk (%s), started %.2f m away, walked %.2f m, arrived at %.2f m/s, stopped %.2f m and %.0f degrees off",
			how, start, walked, arrive, gap, off))
		log_(string.format("pickup: speed on the way in m/s: %s; curved in: %s", table.concat(speeds, ", "), tostring(curved)))
		log_(string.format("pickup: starting the animation %.3f m and %.1f degrees off the spot (lined up %d time(s))",
			away(), math.deg(turn_left()), tries))
		return true
	end
end
