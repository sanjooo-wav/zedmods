-- ============================================================================
-- REFERENCE-ONLY WARNING (for AIs and modders): "reference/BANK HEIST MOD (ORIGINAL)/" is an untouched copy of
-- Bank Heist Mod v1.1.0 by SIEMIPIER, kept ONLY to compare against. This repository builds a CUSTOM version
-- (ZED_BankHeist). Never edit, load or "restore to match" that folder; differences from it are intentional.
-- Read "reference/BANK HEIST MOD (ORIGINAL)/README.md" and AI_MODDING_CONTEXT.md first.
-- ============================================================================
-- ============================================================================
-- KEROSENE DATABASE REFERENCE (for AIs and modders)
-- Kerosene (https://github.com/ACDevkit/Kerosene, v0.15.0-alpha, GTA VI build 1.0.2.1) ships plain-text game
-- databases that can be READ as reference data. Kerosene is NOT a runtime
-- dependency of this mod; only look values up, then paste them in as constants
-- and verify them in game (the game, not the list, is the final authority).
--   https://raw.githubusercontent.com/ACDevkit/Kerosene/main/data/
--   peds.txt              category|model name            (ped models; key = mm3_64 of the lower-case name)
--   vehicles.txt          category|model name            (all 327 vehicle models)
--   weapons.txt           0xHASH|name|category|maker|class|caliber (+ variant rows)
--   items.txt             0xHASH|name|category|group     (inventory/loot items)
--   objects.txt           category|prop model name       (props seen in game; not exhaustive)
--   vehicle_parts.txt     S|slot hash|group|name, P|item hash|name, K|model|kit|name|presets
--   vehicle_model_parts.txt  model|item hashes           (parts each model's kits use)
--   locations.txt         id|x|y|z|region|district|category|flags|name|area  (map places)
--   locations_surveyed.txt  id|x|y|z|heading             (hotel/door positions)
--   locales/en-US.ini     every English display name and key (other locales alongside)
--   research/*.md         reverse-engineering notes (wanted, heat, vehicles, weapons, bodyguards/POLICE.md ...)
-- Useful here: ped model keys -> peds.txt, weapon hash (zone_cop_weapon_hash) -> weapons.txt, helicopter/cruiser models -> vehicles.txt, bank coordinates -> locations.txt.
-- ============================================================================
-- ============================================================================
-- ZED_BankHeist  -  SETTINGS  (the one file to edit)
-- ============================================================================
-- Every switch and adjustable value of the mod, grouped by scene / purpose.
-- Save this file while the game runs: VISE reloads the mod by itself within a moment (enable_luau_watch = true in vise.ini).
-- Doors change at once and the game shows "Doors updated"; doors you already opened, cards you hold and a running alarm stay.
-- With a typo in here nothing changes: the old settings stay active and vise.log says "settings NOT applied" and why.
--
--   * true / false  = on / off
--   * numbers       = metres, seconds, m/s, 0-1 chances ... see each comment
--   * Values here OVERRIDE the defaults in ZED_Bank.luau and the other lib files.
--     Delete a line to fall back to the built-in default.
--   * A value of the wrong type is ignored by the built-in sanitiser.
--
-- Section index:
--   1. GENERAL / DEVELOPER
--   2. CONTROLS (keyboard + controller)
--   3. COMPATIBILITY FIXES & PERSISTENCE
--   4. VAULT DOOR & DRILL PLACEMENT
--   5. DRILLING & MINIGAME
--   6. YASMANI'S SHOP & THE KIT
--   7. AUDIO
--   8. HUD, NOTICES & SCREEN FADES
--   9. SECURITY ALARM, PC HACK & COUNTDOWN
--   10. RED ZONE
--   11. CIVILIANS & BANK STAFF
--   12. POLICE RESPONSE (GENERAL)
--   13. POLICE CRUISERS
--   14. POLICE OFFICERS
--   15. POLICE HELICOPTER
--   16. RED-ZONE POSITIONS PER BANK   17. THE BIG ONE (Sinfrontera)
-- ============================================================================

return {

	-- ========================================================================
	-- 1. GENERAL / DEVELOPER
	-- Developer tools and global behaviour. Leave off for normal play.
	-- ========================================================================
	general = {
		dev_keys = false, -- Ctrl+Numpad set-up keys and Ctrl+arrow drill nudges (for mapping)
		mapping_menu = false, -- F9 mapping menu (add or fix a vault yourself). Set true to turn it on
		map_key = "F9", -- opens the mapping menu (F7 is the game's first-person switch)
		pause_in_missions = true, -- during a game (story) mission the mod stays out of the way; a robbery already running goes on
		close_robbed_bank = true, -- after a clean getaway the game counts the bank as robbed too (closed like after its own heists)
		native_call_audit = false, -- true logs wrapper-routed native call counts every 5 seconds
		debug_overlay = false, -- boundary visualization OFF by default; boundary geometry/logic remains active
		debug_key = "F10", -- shows / hides the boundary debug overlay
		redzone_esp = false, -- DEBUG ESP: all-bank test circles only; KEEP DISABLED. Active red-zone blip/circle is separate and MUST remain enabled.
		rot_radians = true, -- entity rotations are in radians on this game version
		jason_model = "0xFBF1DAE41545B75D", -- Jason's model key
		jason_can_drill = false, -- true lets Jason drill the vault too (UNTESTED: the drill clips are made for Lucia)
	},

	-- ========================================================================
	-- 2. CONTROLS (keyboard + controller)
	-- Every key / pad binding. Key names are VISE input names.
	-- ========================================================================
	controls = {
		key_stop = "X", -- stops drilling (Backspace always works too)
		back_key = "BACK", -- always stops drilling
		stop_keys = { "W", "A", "S", "D", "SPACE" }, -- moving also stops drilling
		key_interact = "E", -- Yasmani's counter, cutting the alarm
		key_drill = "F", -- starts the drill at the door (the game's prompt works as well)
		key_ring_left = "Q", -- presses the left drill ring
		key_ring_right = "E", -- presses the right drill ring
		pad_stop = "B",
		pad_drill = "Y",
		pad_interact = "Y",
		pad_ring_left = "LT",
		pad_ring_right = "RT",
		mg_mouse = false, -- also use the mouse buttons (off: the left button would fire a weapon in hand)
		mg_pad_follow = 3.0, -- how fast a needle follows its controller trigger
		fix_toggle_key = "F11", -- turns all fixes on / off while playing ("" = no key)
	},

	-- ========================================================================
	-- 3. COMPATIBILITY FIXES & PERSISTENCE
	-- Behaviour fixes (fix.* table), save/load handling and cooldowns.
	-- ========================================================================
	fixes = {
		robbery_cooldown_seconds = 300, -- real seconds before the same vault can be drilled again
		load_rewind_seconds = 10, -- game clock going back more than this (game seconds) = older save loaded
		load_forward_minutes = 5, -- clock jumping ahead more than this with a new character = newer save
		remember_security = false, -- true keeps cut alarms and wiped cameras after a restart
		hold_wanted = false, -- true blocks all wanted stars in the green box after the alarm is cut (abusable)

		-- fix.* : each can be switched off on its own; fix.enabled is the master switch.
		fix = {
			enabled = true,          -- master switch for every fix below
			outrun = true,           -- leaving the area no longer cancels the countdown
			save_load = true,        -- loading an older save rolls the kit and charges back
			drill_cost = true,       -- the charge is taken when drilling starts
			cooldown = true,         -- a robbed vault cannot be drilled again for a while
			multi_zone = true,       -- every bank keeps its own red zone
			zone_repeat = true,      -- going back into a red zone with no stars trips the alarm again
			keep_heat = true,        -- switching character keeps countdowns and red zones
			save_heat = false,       -- countdowns and red zones are dropped on a script reload
			multi_timer = true,      -- every robbed bank counts down; only the nearest is shown
			timer_distance = true,   -- timer fades out away from the bank but keeps counting
			no_interference = true,  -- an old red zone leaves police focus on the active robbery
			reset_paid = true,       -- a character change clears the "already paid" drill
			newer_save = true,       -- loading a newer save brings its charges back
			timer_sound = true,      -- timer.wav stops when the alarm goes off
			wanted_cap = true,       -- only restores a wanted limit this mod changed
			bank_message = true,     -- correct message when BuckMe cannot be read
			refund = true,           -- gives BuckMe money back if the wrong amount was taken
			key_clash = true,        -- the drill key never counts as a stop key
		},
	},

	-- ========================================================================
	-- 4. VAULT DOOR & DRILL PLACEMENT
	-- Where Lucia stands, how the vault door opens, where the drill prop sits. Edit only when re-mapping a vault.
	-- ========================================================================
	vault_setup = {
		door_radius = 1.5, -- how close to the vault's door spot Lucia must stand to start drilling
		cancel_radius = 2.0, -- walking further than this from the door stops the drill
		vault_scan_radius = 15.0, -- cash piles within this distance mark a vault
		door_ray_length = 4.0, -- how far ahead of the door spot to look for the vault door
		open_step_back = 0.6, -- before the door swings, Lucia must be this far behind the door spot
		door_swing_deg = 95.0, -- how far the door is swung open when set directly (degrees)
		door_swing_seconds = 1.5, -- how long the swing-open takes
		door_try_push = false, -- open the door with a physics push (makes it spin) - leave off
		door_push = 60.0, -- force per tick for the physics push
		door_hold_open = true, -- keep re-applying the open rotation if the door does not stay open
		door_hide_fallback = true, -- if all else fails: hide the door and turn its collision off
		teleport_fallback = false, -- old behaviour: move Lucia into the vault instead of opening the door
		door_system = true, -- open the vault door through the game's door system (smooth, real swing)
		drill_prop = true, -- put the drill on the vault door
		drill_fwd = 0.55, -- metres in front of Lucia where the drill sits
		drill_up = -0.07, -- metres up from Lucia's hips
		drill_side = 0.0, -- metres to her right
		kneel_dist = 0.50, -- Lucia kneels this far from the door
		walk_in = 0.98, -- how far the kneel-down animation moves her forward
		min_start = 0.75, -- Lucia starts at least this far from the door surface
		anim_back = 0.35, -- step Lucia back this far before the drill animation
		drill_gap = -0.01, -- the drill sits this far in front of the door surface
		lock_heading = true, -- keep Lucia facing the door while drilling
		drill_pitch = 0.0, -- drill tipped forward/back (degrees)
		drill_roll = 270.0, -- drill leaned left/right (degrees)
		drill_yaw = 95.0, -- drill turned from Lucia's heading (degrees)
		weld_scenario = 0xA3A131C9, -- kneel_weld_wall scenario (fallback when the drill animation does not play)
		stand_side = 0.0, -- shift Lucia and the drill sideways at the door, metres (+ = her right)
		enter_anim = true, -- play the kneel-down clip before drilling
		enter_side = -0.55, -- where the kneel-down starts, metres from the drill spot (- = her left); cancels its drift
		enter_cut = 0.35, -- how much of the kneel-down clip plays before drilling (0-1)
		enter_max_seconds = 3.0, -- never wait longer than this for the kneel-down
		cancel_exit_seconds = 4, -- stand-up time on cancel before you get control back
		drill_anim = true, -- play the heist drilling animation on Lucia; falls back to the weld pose
		drill_shake = 0.004, -- how much the drill vibrates while it runs, in metres (0 = off)
		protect_width = 4.27, -- VAULT box (green) side to side, metres (14 ft)
		protect_depth = 5.6, -- VAULT box front to back, metres (about 18 ft, reaches the back wall)
		protect_start = -0.1, -- where the box begins: + is further into the vault, - is behind the door spot
		protect_side = 0.0, -- moves the box sideways, metres
	},

	-- ========================================================================
	-- 5. DRILLING & MINIGAME
	-- How long drilling takes and how the two-needle minigame behaves.
	-- ========================================================================
	drilling = {
		drill_seconds = 15.0, -- time to hold F until the vault opens (only without the minigame)
		drill_minigame = false, -- the drill minigame; false = just hold the drill key (key_drill)
		mg_seconds = 40.0 / 3, -- drilling time with both needles in their zones the whole time
		mg_zone = 0.34, -- size of the pink zones (part of the gauge)
		mg_drift = 0.05, -- how fast the zones wander
		mg_rise = 0.40, -- needle speed up while its button is held
		mg_fall = 0.28, -- needle speed down while it is not
		mg_heat_up = 0.15, -- heat per second for each needle outside its zone
		mg_heat_down = 0.20, -- cooling per second while both needles are inside
		mg_jam_seconds = 3.0, -- full heat jams the drill this long and costs 10 % progress
		kit_required = true, -- drilling needs Yasmani's vault kit and one charge per vault
	},

	-- ========================================================================
	-- 6. YASMANI'S SHOP & THE KIT
	-- Kit unlock, charge packs, prices and Yasmani's text message.
	-- ========================================================================
	shop = {
		kit_after_story = false, -- Yasmani only gets in touch once the story mission VCIA Takedown is done
		kit_gift_charges = 2, -- charges that come with the kit
		charge_price = 2500, -- price of one pack of charges
		charges_per_pack = 2, -- charges in one pack
		charge_packs = { { 2, 2500 }, { 4, 4800 }, { 8, 9000 } }, -- Yasmani's list: { charges, price }
		yasmani_text_after = 20.0, -- seconds before Yasmani's text (once; with kit_after_story: after the mission)
		phone_text = false, -- put Yasmani's text into the phone's Messages app (stays in your save); v1.20d: off for now
		yasmani_words = "Got something for you to pick up at the store.", -- what Yasmani's message says
		shop_radius = 3.0, -- how close to Yasmani's counter for his prompts
		kit_pickup_simple = true, -- true: take the drill and it goes straight into the bag; false: the old pickup + inspect animations
		kit_pickup_reverse = true, -- true: that grab is the put-down hammer animation run backwards; false: the hammer pickup clips
		kit_pickup_reverse_time = 1.5, -- seconds for each of its two halves (reach, lift)
		kit_pickup_slow_from = 1.6, -- metres before the drill spot where she starts to slow down
		kit_pickup_slowest = 0.4, -- her walking speed when she arrives (1 = normal walk)
		kit_pickup_reach_start = 0.7, -- where in the reach she starts: 0.99 = the whole motion, lower = her hand is already on its way
		kit_pickup_pause = 0.35, -- seconds she stands still on the exact spot before the animation starts
		kit_pickup_ease = 0.7, -- seconds from standing still into the reach (higher = softer)
		kit_pickup_grab_at = 0.9, -- the drill moves when her hand reaches it; this is the latest moment of the lift for it (1 = at once, 0.3 = late)
		kit_pickup_lift_end = 0.35, -- where the lift stops and the put-away starts (higher = sooner)
		kit_pickup_blend = 0.5, -- seconds the lift melts into the put-away
	},

	-- ========================================================================
	-- 7. AUDIO
	-- Sound switches and volumes (files live in scripts\ZED_Bank_sounds\).
	-- ========================================================================
	audio = {
		drill_sound = true, -- drill sounds (scripts\ZED_Bank_sounds\)
		drill_sound_volume = 0.5, -- drill sound volume, 0 to 1 (also in VISE's menu: Bank Heist Mod)
		hack_sound_volume = 0.20, -- security PC hack sound volume, 0 to 1 (also in VISE's menu: Bank Heist Mod)
		alarm_sound_volume = 0.70, -- bank-zone.wav volume, 0 to 1 (also in VISE's menu: Bank Heist Mod)
		timer_sound_volume = 0.25, -- timer.wav volume, 0 to 1 (plays once countdown hits timer_sound_at seconds)
		timer_sound_at = 10.0, -- seconds left when timer.wav plays
		success_sound_volume = 0.25, -- success.wav volume, 0 to 1 (plays when disable-security bar hits 100%)
		sound_switch_delay = 0.6, -- seconds in / out of the pink zone before the drill sound changes
	},

	-- ========================================================================
	-- 8. HUD, NOTICES & SCREEN FADES
	-- On-screen badges, gauges, timer visibility and the CCTV notice.
	-- ========================================================================
	hud = {
		fade_in_seconds = 0.25,
		fade_out_seconds = 0.5,
		status_badges = false, -- the mod's round status badges (off)
		status_rows = false, -- with the badges off: true shows the old text rows instead
		badge_dx = 0, -- move the badge row left (+) / right (-) in screen units
		badge_dy = 0, -- move the badge row down (+) / up (-) in screen units
		native_gauges = true, -- drill gauges in the game's own HUD style (game glow + buttons); false = the old dials
		timer_show_radius = 120.0, -- metres from the bank door where the timer is visible
		cctv_notice = true, -- false = no notice
		cctv_notice_title = "Security",
		cctv_notice_text = "The police are on their way.",
		cctv_notice_seconds = 5,
		zone_helicopter_marker_radius = 1200.0,
		zone_helicopter_marker_fade_start = 250.0, -- begin shrinking the helicopter HUD marker beyond this distance (metres)
		zone_helicopter_marker_fade_end = 450.0, -- remove the helicopter HUD marker at or beyond this distance (metres)
	},

	-- ========================================================================
	-- 9. SECURITY ALARM, PC HACK & COUNTDOWN
	-- Cutting the alarm, the security-PC hack and the heist countdown that ends in a wanted level.
	-- ========================================================================
	security = {
		alarm_radius = 1.6, -- how close to the alarm box you must be to cut the alarm
		alarm_link_radius = 60.0, -- an alarm box belongs to a vault door within this distance
		pc_wipes_cameras = true, -- the security PC hack also wipes the cloud CCTV (no need to shoot the rack)
		pc_radius = 1.2, -- how close to the security PC you must be to cut the alarm there
		pc_seconds = 4, -- hold E this long at the security PC to cut the vault alarm
		heist_seconds = 90, -- countdown after the alarm is cut (0 = off); at zero the bank alarm goes off
		wanted_on_alarm = 4, -- wanted level when the vault opens with the alarm still armed
		reported_stars = 4, -- not used: the game decides the stars for a witness call
		leave_radius = 120.0, -- "left the bank" after a robbery: further than this
		bank_radius = 45.0, -- only for vaults with no area points: "in the bank" within this distance of the door
	},

	-- ========================================================================
	-- 10. RED ZONE
	-- Lifetime, warning blink and the bank-by-bank zone geometry.
	-- ========================================================================
	red_zone = {
		red_zone_seconds = 30, -- AUTHORITATIVE RED-ZONE LIFETIME (seconds); edit this value, then reload ZED_BankHeist
		zone_blink_start = 4.0, -- begin blinking with four seconds remaining
		zone_blink_speed = 0.35, -- normal warning blink cadence during the final 4-2 seconds
		zone_blink_urgent_speed = 0.12, -- faster blink cadence during the final 2 seconds
		zone_appear_blink_count = 2, -- number of complete hide/show blinks immediately when the red zone appears
		zone_appear_blink_speed = 0.20, -- seconds between each hide/show transition; lower = faster arrival blink

		-- Per-bank red-zone override { x, y, z, r }; nil = the bank's own default area.
		redzone_banks = {
			{ x = nil, y = nil, z = nil, r = nil }, -- Bank 1 / fleeca tequesta
			{ x = 1704.29, y = 61.10, z = 3.30, r = 20 }, -- Bank 2 / fleeca ocean beach
			{ x = 1626.97, y = 39.61, z = 3.10, r = 25 }, -- Bank 3 / lombank ocean beach
			{ x = nil, y = nil, z = nil, r = nil }, -- Bank 4 / lombank ocean beach
			{ x = nil, y = nil, z = nil, r = nil }, -- Bank 5 / shorefront ocean beach
			{ x = nil, y = nil, z = nil, r = nil }, -- Bank 6 / lombank downtown
			{ x = nil, y = nil, z = nil, r = nil }, -- Bank 7 / fleeca downtown
			{ x = nil, y = nil, z = nil, r = nil }, -- Bank 8 / fleeca vcia
		},
	},

	-- ========================================================================
	-- 11. CIVILIANS & BANK STAFF
	-- Alarm evacuation of civilians and tellers, and the red-zone re-entry block.
	-- ========================================================================
	civilians = {
		civilian_evacuation = true, -- evacuate civilians only after the bank alarm actually trips
		civilian_evacuation_scan_radius = 55.0, -- radius used to locate nearby ambient peds around each bank
		civilian_evacuation_scan_seconds = 8.0, -- keep discovering civilians briefly after alarm activation
		civilian_evacuation_scan_interval = 0.75, -- seconds between discovery passes
		civilian_evacuation_max_peds = 64, -- per-bank tracking cap
		civilian_redzone_reentry_block = true, -- repeatedly drive civilians back out while the bank red zone is active
		civilian_evacuation_reissue_seconds = 2.0, -- reassert flee task if an ambient scenario interrupts it
	},

	-- ========================================================================
	-- 12. POLICE RESPONSE (GENERAL)
	-- Master switches, dispatch cadence, pursuit rules and diagnostics for responding units.
	-- ========================================================================
	police_general = {
		zone_patrol_enabled = true, -- dispatch native cops toward the bank when the alarm trips
		zone_patrol_refresh = 5.0, -- seconds between police patrol/response dispatches in an active red zone
		zone_player_engage = true, -- engage wanted players inside this active red zone
		responding_unit_esp = true, -- ESP TOGGLE (true/false, this file only): labels + map blips on police officers, cruisers and the helicopter. Set false to turn off.
		zone_despawn_distance = 450.0, -- helicopter cleanup distance from the player
		zone_pursuit_los_range = 150.0, -- officers closer than this (m) test line of sight to a wanted player
		zone_pursuit_lost_seconds = 12.0, -- seconds without sight before a pursuing officer resumes withdrawal
		zone_pursuit_stars_clear_seconds = 8.0, -- seconds after the stars clear before pursuit ends
		zone_los_cache_frames = 12, -- line-of-sight result reuse, in frames (performance; 1 = every frame)
		zone_esp_max_labels = 12, -- maximum ESP labels drawn on screen at once
	},

	-- ========================================================================
	-- 13. POLICE CRUISERS
	-- Spawn, driving, parking and the pursuit-grade upgrades.
	-- ========================================================================
	cruisers = {
		zone_cruisers_max = 4, -- max active cruiser responses per red zone
		zone_partner_chance = 0.5, -- chance (0-1) that a cruiser carries a second officer (backup) in the passenger seat
		zone_partner_board_wait = 12.0, -- seconds the lead waits for the backup officer to re-board before driving off
		zone_cruiser_spawn_dist = 45.0, -- distance outside the red zone to spawn responding cruisers
		zone_cruiser_speed = 60.0, -- emergency response speed in m/s (216 km/h); aggressive bank response
		zone_cruiser_driving_style = 786740, -- aggressive emergency response: ignore traffic lights (256), do not stop for vehicles/peds (1/2 cleared), swerve around vehicles (4), steer around peds (16) and objects (32), use shortcuts (262144), change lanes around obstructions (524288)
		zone_cruiser_stop_range = 2.0, -- stop close to the assigned bank-side node instead of braking several metres early
		zone_cruiser_despawn_distance = 175.0, -- despawn each withdrawing cruiser and its driver at this distance
		zone_parking_radius = 7.0, -- PARKING RADIUS: preferred road-node distance in metres from bank centre
		zone_parking_offset = 4.0, -- move final parking target toward the red-zone centre to pull the cruiser off the road edge
		zone_parking_separation = 15.0, -- minimum metres between cruiser parking nodes so units do not share an endpoint
		zone_arrival_radius = 10.0, -- dismount only when cruiser is within this many metres of its assigned parking node
		zone_cruiser_upgrade = true, -- pursuit-grade cruisers: tougher body, bulletproof run-flat tyres, more power
		zone_cruiser_power_pct = 60.0, -- MODIFY_VEHICLE_TOP_SPEED percent: extra engine torque / shorter gearing (0-100)
		zone_cruiser_strong_body = true, -- SET_VEHICLE_STRONG + strong axles on responding cruisers
		zone_cruiser_bulletproof_tyres = true, -- run-flat + bulletproof tyres on responding cruisers
		zone_cruiser_fuel_protection = true, -- fuel tank takes no damage and cannot catch fire
		zone_cruiser_armour_parts = true, -- try the game's armour mod parts (glass/tyre/body); the log reports on|refused
	},

	-- ========================================================================
	-- 14. POLICE OFFICERS
	-- On-foot patrol and officer weapon.
	-- ========================================================================
	officers = {
		zone_foot_patrol_refresh = 24.0, -- seconds between foot patrol task refreshes
		zone_foot_patrol_move_rate = 1.15, -- jog pace for officers patrolling an active alarm scene
		zone_cop_weapon = true, -- officers carry the Fairview Kalinga .50 instead of the stock pistol
		zone_cop_weapon_hash = 0x29EB8AE0, -- weapon item hash (Klose K17 would be 0x5875B5DC)
	},

	-- ========================================================================
	-- 15. POLICE HELICOPTER
	-- Model, spawn, orbit and pursuit flight, and sight/recognition.
	-- ========================================================================
	helicopter = {
		zone_helicopter_enabled = true, -- spawn one native police helicopter to patrol each active bank red zone
		zone_helicopter_model = "0x964E35F77D2E6F77", -- buzzard (MM3-64 model key; VISE Menu vehicle model name: buzzard)
		zone_helicopter_range_multiplier = 1.0, -- HELICOPTER FLIGHT RANGE: scales horizontal spawn distance and patrol-orbit radius (1.0 = default, 2.0 = 2x, 0.5 = half)
		zone_helicopter_spawn_radius = 90.0, -- base distance outside the red-zone centre; scaled by zone_helicopter_range_multiplier
		zone_helicopter_spawn_altitude = 30.0, -- initial airborne spawn height above the bank centre
		zone_helicopter_min_clearance = 55, -- legacy setting; use zone_helicopter_max_height/min_height below
		zone_helicopter_patrol_radius = 48.0, -- legacy radius; use zone_helicopter_orbit_radius for the exact flight path
		zone_helicopter_speed = 20.0, -- patrol cruise speed (m/s)
		zone_helicopter_orbit_radius = 48.0, -- exact horizontal radius around the bank centre (metres)
		zone_helicopter_altitude = 25.0, -- orbit height above the bank centre (metres); ESP uses this exact value
		zone_helicopter_max_height = 60, -- native maximum flight height above terrain/obstructions
		zone_helicopter_min_height = 35, -- native minimum clearance above terrain
		zone_helicopter_path_esp = false, -- DEBUG ESP: projected helicopter route/altitude dots; KEEP DISABLED for performance
		zone_helicopter_path_segments = 36, -- number of dots around the projected orbit (8-72)
		zone_helicopter_pursuit_speed = 42.0, -- cruise speed while following a wanted player
		zone_helicopter_pursuit_radius = 32.0, -- preferred distance from the wanted player
		zone_helicopter_pursuit_height = 35.0, -- TASK_HELI_CHASE vertical offset above the followed player (metres)
		zone_helicopter_pursuit_max_height = 85, -- maximum pursuit flight height
		zone_helicopter_pursuit_min_height = 35, -- minimum pursuit clearance
		zone_helicopter_sight_range = 450.0, -- maximum distance at which the pilot can visually identify the wanted player
		zone_helicopter_suspicion_seconds = 1.5, -- continuous clear sight required before the pilot reports the player to native police AI
	},

	-- ========================================================================
	-- 17. THE BIG ONE (Sinfrontera) - separate config used by the Big One adapter
	-- ========================================================================
	big_one = {
		door_esp = true, -- labels on EVERY Big One door: D1-D25 = heist doors, X1-X77 = the rest of the building (both in the list below), V1 = vault. true/false
		door_esp_same_floor = false, -- true = only the doors on the floor you are standing on
		door_scan_key = "", -- DOOR SCAN, off ("" = no key; "F8" turns it on again): writes every door in a sphere around you to vise.log, new ones as a line ready to paste below
		door_scan_radius = 25.0, -- metres: size of that sphere
		door_scan_auto = false, -- off; true = also look for new doors by itself every few seconds inside the Big One, so the ESP shows all of them
		ped_voices = true, -- guards and staff say their warning lines with the ped's own game voice (plus the subtitle)
		door_esp_label_range = 12.0, -- metres: the 2 nearest doors within this distance also show what opens them, their location and offset (up to 15 m: name + state, farther: name only)
		guard_sight_range = 45.0, -- metres: after the alarm a guard attacks when he sees you within this distance
		guard_lost_seconds = 12.0, -- out of sight this long = the guard gives up the fight and checks where you were last seen (same as the police elsewhere)
		guard_calm_seconds = 8.0, -- stars gone this long = guards walk back to their posts (same as the police elsewhere)
		door_esp_range = 80.0, -- metres: doors closer than this get a short label (name, state, distance)
		-- ----------------------------------------------------------------------------------------------------------
		-- DOORS of the Big One. One line per door; the name (D1, X1 ...) is what the ESP and the log show.
		-- ORDER: D = heist doors, X = the other doors; both floor by floor from the basement up, neighbours next to each other.
		--   locked    true  = the door is kept locked and opens only the ways switched on below
		--             false = the door is always open, the three switches below do nothing
		--   keycard   true  = the keycard opens it         false = the card does not work here
		--   card      1     = security card                2     = server card
		--   snap_gun  true  = a Snap Gun opens it          false = the snap gun does not work here
		--   kick      true  = it can be kicked in (alarm!) false = a kicked door shuts and locks again, no alarm
		-- Examples:  keycard only          -> keycard = true,  snap_gun = false, kick = false
		--            snap gun only         -> keycard = false, snap_gun = true,  kick = false
		--            card, snap gun, kick  -> all three true
		-- id = the game's own number for that one door: do not change it. x, y, z, h = the spot and direction in front of the door,
		-- for reference only. For doors you add from the scan (X1, X2 ...) x, y, z = the middle of the door, and they are used. D18 and D19 share one spot.
		--   use       false = the mod leaves the door exactly as the game has it, the ESP only shows it (all X doors start like this)
		--             true  = the mod controls the door with the switches on its line. Works on D and X doors; a D door with false drops out of the heist
		-- PROMPTS: doors the game lets you break open have the game's own USE SNAP GUN (with its mini-game) and BREAK OPEN; the mod adds only the
		-- card at the reader there. All other locked doors: the original prompt of the mod (TAP / USE card, USE SNAP GUN, "... NEEDED").
		-- ANCHOR POINTS (x, y, z):
		--   handle    the door handle. The GAME's own prompts (USE SNAP GUN, BREAK OPEN, open) always sit here; moving this does not move them
		--   reader    the card reader next to the door; reader2 = the one on its other side. A door without these has no reader
		--   prompt_at where the MOD's own prompt (TAP / USE card, USE SNAP GUN on sealed doors, "... NEEDED") goes:
		--             "auto" = on the reader, else on the door | "reader" = the reader point | "handle" = the handle point | "door" = middle of the door
		--             Changing the reader / handle numbers moves the mod's prompt. handle was measured for some doors and worked out for the rest;
		--             where the game finds it somewhere else, vise.log says "doors: handle of ..." with the right numbers.
		-- D doors belong to the heist, X doors are the rest of the building (found by the door scan on 2026-12-30).
		-- On an X line locked / kick tell how the game has the door: locked = true with kick = false is SEALED (cannot be opened).
		-- To take over an X door: use = true, then set locked, keycard, card, snap_gun, kick as you like.
		-- The vault door (V1, id 0x2CBB0CADF6E3B17B) is not in this list: only the breaching charge opens it.
		-- ----------------------------------------------------------------------------------------------------------
		doors = {
			{ id = "0x297343510066462D", name = "D1",  use = true,  locked = true,  keycard = true,  card = 1, snap_gun = false, kick = false, x = -965.636, y = -1237.003, z = -0.176, h = 5.9328, prompt_at = "auto", handle = { -965.68, -1236.22, -0.12 }, reader = { -964.54, -1236.45, 0.15 } },
			{ id = "0xDCF99067DB82602A", name = "D2",  use = true,  locked = true,  keycard = true,  card = 1, snap_gun = false, kick = false, x = -965.861, y = -1236.486, z = -0.176, h = 0.2536, prompt_at = "auto", handle = { -965.86, -1236.15, -0.12 }, reader = { -966.98, -1235.93, 0.15 } },
			{ id = "0xD642DE00A0013BD6", name = "D3",  use = true,  locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -968.258, y = -1229.881, z = -0.158, h = 3.2663, prompt_at = "auto", handle = { -968.76, -1229.97, -0.12 }, reader = { -969.00, -1229.73, -0.06 }, reader2 = { -969.06, -1229.98, 0.15 } },
			{ id = "0x67EF44D47631B019", name = "D4",  use = true,  locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -972.672, y = -1233.879, z = -0.176, h = 0.1465, prompt_at = "auto", handle = { -972.28, -1233.49, -0.12 }, reader = { -972.10, -1233.72, 0.15 }, reader2 = { -971.96, -1233.50, 0.15 } },
			{ id = "0x5B4A4FB0F2B71D41", name = "D5",  use = true,  locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -976.646, y = -1242.485, z = -0.176, h = 5.9329, prompt_at = "auto", handle = { -975.89, -1241.75, -0.12 }, reader = { -976.98, -1241.51, 0.15 } },
			{ id = "0x71EA9FE67FC66AB3", name = "D6",  use = true,  locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -975.928, y = -1242.369, z = -0.176, h = 5.5626, prompt_at = "auto", handle = { -975.71, -1241.82, -0.12 }, reader = { -974.62, -1242.03, 0.15 } },
			{ id = "0x1834F2DFE7389791", name = "D7",  use = true,  locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -969.018, y = -1243.612, z = -0.176, h = 6.1453, prompt_at = "auto", handle = { -968.54, -1243.48, -0.12 }, reader = { -969.65, -1243.24, 0.15 }, reader2 = { -969.53, -1242.96, 0.15 } },
			{ id = "0xC74907AC49F4933E", name = "D8",  use = true,  locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -967.604, y = -1242.784, z = -0.176, h = 2.7913, prompt_at = "auto", handle = { -968.34, -1243.54, -0.12 } },
			{ id = "0xE40F84F197C16C80", name = "D9",  use = true,  locked = true,  keycard = true,  card = 2, snap_gun = true,  kick = false, x = -973.687, y = -1251.886, z = -0.176, h = 1.2205, prompt_at = "auto", handle = { -974.73, -1251.97, -0.12 }, reader = { -974.99, -1253.16, 0.09 } },
			{ id = "0x0F8A961FBD25E117", name = "D10", use = true,  locked = true,  keycard = true,  card = 2, snap_gun = true,  kick = false, x = -974.132, y = -1252.38,  z = -0.176, h = 1.3445, prompt_at = "auto", handle = { -974.80, -1252.17, -0.12 } },
			{ id = "0x48A9767753BFA9F2", name = "D11", use = true,  locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -983.446, y = -1238.361, z = -0.175, h = 3.1198, prompt_at = "auto", handle = { -983.53, -1238.95, -0.12 }, reader = { -982.50, -1239.25, 0.09 } },
			{ id = "0xE12AD4A2DF65331D", name = "D12", use = true,  locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -940.628, y = -1245.991, z = 4.919,  h = 1.2218, prompt_at = "auto", handle = { -941.27, -1245.66, 4.96 } },
			{ id = "0x3CD636624D9C8DF9", name = "D13", use = true,  locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -941.178, y = -1246.11,  z = 4.919,  h = 1.4938, prompt_at = "auto", handle = { -941.33, -1245.84, 4.96 } },
			{ id = "0xE51D3E2AC63E1A06", name = "D14", use = true,  locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -941.765, y = -1248.122, z = 4.919,  h = 0.9761, prompt_at = "auto", handle = { -942.08, -1247.92, 4.96 } },
			{ id = "0x4F87F04A02F6797F", name = "D15", use = true,  locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -942.388, y = -1249.427, z = 4.919,  h = 1.2577, prompt_at = "auto", handle = { -942.78, -1249.82, 4.96 } },
			{ id = "0xAFCA04AAA63095FE", name = "D16", use = true,  locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -942.061, y = -1250.122, z = 4.919,  h = 1.3729, prompt_at = "auto", handle = { -942.85, -1250.01, 4.96 } },
			{ id = "0x998B059845224740", name = "D17", use = true,  locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -943.141, y = -1251.517, z = 4.919,  h = 0.8163, prompt_at = "auto", handle = { -943.54, -1251.91, 4.96 } },
			{ id = "0xF3F618B969EFC704", name = "D18", use = true,  locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -943.048, y = -1252.179, z = 4.919,  h = 1.533, prompt_at = "auto", handle = { -947.50, -1251.36, 5.46 } },
			{ id = "0x9DD21EB3DF735384", name = "D19", use = true,  locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -943.048, y = -1252.179, z = 4.919,  h = 1.8227, prompt_at = "auto", handle = { -943.60, -1252.09, 4.96 } },
			{ id = "0x78BC048F40BFE264", name = "D20", use = true,  locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -950.152, y = -1255.865, z = 4.904,  h = 2.7913, prompt_at = "auto", handle = { -950.86, -1256.37, 4.96 } },
			{ id = "0x3795C6E77E92B97F", name = "D21", use = true,  locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -967.719, y = -1262.072, z = 5.623,  h = 5.933, prompt_at = "auto", handle = { -966.96, -1261.62, 5.68 }, reader = { -968.24, -1261.32, 5.95 }, reader2 = { -968.10, -1261.13, 5.88 } },
			{ id = "0xEC5AB3AA45A75C61", name = "D22", use = true,  locked = true,  keycard = true,  card = 1, snap_gun = false, kick = true,  x = -984.383, y = -1239.571, z = 5.623,  h = 5.9328, prompt_at = "auto", handle = { -983.53, -1238.95, 5.68 }, reader = { -983.01, -1239.18, 5.73 } },
			{ id = "0x97D4948F31F54438", name = "D23", use = true,  locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -956.516, y = -1217.939, z = 4.894,  h = 2.1193, prompt_at = "auto", handle = { -957.02, -1218.00, 4.96 } },
			{ id = "0xFF6A138D1BA5A908", name = "D24", use = true,  locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -956.879, y = -1217.215, z = 4.89,   h = 2.7925, prompt_at = "auto", handle = { -957.22, -1217.94, 4.96 } },
			{ id = "0xB878EF67EC6782A1", name = "D25", use = true,  locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -978.556, y = -1242.84,  z = 45.538, h = 2.89, prompt_at = "auto", handle = { -979.25, -1243.08, 45.59 }, reader = { -979.88, -1242.69, 45.73 } },
			{ id = "0x2FD07CC475C1D79D", name = "X1",  use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -954.734, y = -1235.0,   z = -0.019, h = 5.9329, prompt_at = "auto", handle = { -954.36, -1235.14, -0.12 } },
			{ id = "0x1E595BE4F4838117", name = "X2",  use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -959.341, y = -1215.424, z = 0.166,  h = 5.9341, prompt_at = "auto", handle = { -958.97, -1215.56, 0.07 } },
			{ id = "0xA8922091492D71AA", name = "X3",  use = true,  locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -961.6,   y = -1230.677, z = -0.023, h = 4.3621, prompt_at = "auto", handle = { -961.74, -1231.05, -0.12 } },
			{ id = "0xE5C97112ADB02A14", name = "X4",  use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -963.383, y = -1235.775, z = -0.023, h = 4.3621, prompt_at = "auto", handle = { -963.52, -1236.15, -0.12 } },
			{ id = "0x7F46F70C393E0286", name = "X5",  use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -961.151, y = -1235.585, z = 0.002,  h = 4.3621, prompt_at = "auto", handle = { -961.29, -1235.96, -0.10 } },
			{ id = "0x6DD10A277D171D44", name = "X6",  use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -961.626, y = -1236.886, z = 0.002,  h = 4.3621, prompt_at = "auto", handle = { -961.76, -1237.26, -0.10 } },
			{ id = "0x7C662022A6CF1167", name = "X7",  use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -956.436, y = -1248.219, z = -0.023, h = 5.9329, prompt_at = "auto", handle = { -956.06, -1248.36, -0.12 } },
			{ id = "0xC54ADDCB47FDB3CC", name = "X8",  use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -958.979, y = -1249.947, z = -0.023, h = 4.3621, prompt_at = "auto", handle = { -959.12, -1250.32, -0.12 } },
			{ id = "0xCE79C902588A98FE", name = "X9",  use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -959.325, y = -1250.894, z = -0.023, h = 1.2205, prompt_at = "auto", handle = { -959.19, -1250.52, -0.12 } },
			{ id = "0xF1013F3B170F10B8", name = "X10", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -957.914, y = -1253.747, z = -0.023, h = 2.7913, prompt_at = "auto", handle = { -958.29, -1253.61, -0.12 } },
			{ id = "0xB684B4FAD7D36C92", name = "X11", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -958.861, y = -1253.401, z = -0.023, h = 5.9329, prompt_at = "auto", handle = { -958.49, -1253.54, -0.12 } },
			{ id = "0x39A26AEEBE2099E3", name = "X12", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -965.396, y = -1255.271, z = -0.023, h = 4.3621, prompt_at = "auto", handle = { -965.53, -1255.65, -0.12 } },
			{ id = "0x7A81B139A37EA222", name = "X13", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -965.741, y = -1256.217, z = -0.022, h = 1.2205, prompt_at = "auto", handle = { -965.60, -1255.84, -0.12 } },
			{ id = "0xCE0BA2CCDEFFD4A2", name = "X14", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -970.021, y = -1252.194, z = -0.023, h = 4.3621, prompt_at = "auto", handle = { -970.16, -1252.57, -0.12 } },
			{ id = "0xBB72AC4717A353F4", name = "X15", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -970.919, y = -1250.268, z = -0.022, h = 5.9329, prompt_at = "auto", handle = { -970.54, -1250.41, -0.12 } },
			{ id = "0x72E38CFA5A971317", name = "X16", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -979.689, y = -1242.815, z = -0.023, h = 1.2205, prompt_at = "auto", handle = { -979.55, -1242.44, -0.12 } },
			{ id = "0xF1160DF5DD2A1BB3", name = "X17", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -979.343, y = -1241.869, z = -0.023, h = 1.2205, prompt_at = "auto", handle = { -979.48, -1242.24, -0.12 } },
			{ id = "0x22C1D312BFD66B2C", name = "X18", use = true,  locked = false, keycard = true,  card = 1, snap_gun = true,  kick = false, x = -941.881, y = -1247.36,  z = 5.057,  h = 1.221, prompt_at = "auto", handle = { -942.02, -1247.74, 4.96 } },
			{ id = "0xE76A412253DF3E19", name = "X19", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -944.577, y = -1240.398, z = 5.057,  h = 2.7913, prompt_at = "auto", handle = { -944.95, -1240.26, 4.96 } },
			{ id = "0x057C20D0B907DE92", name = "X20", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -943.689, y = -1237.822, z = 5.055,  h = 2.7925, prompt_at = "auto", handle = { -944.06, -1237.69, 4.96 } },
			{ id = "0xEC9AA724F2DDD0F0", name = "X21", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -951.377, y = -1233.947, z = 5.777,  h = 4.3621, prompt_at = "auto", handle = { -951.51, -1234.32, 5.68 } },
			{ id = "0x66026E4343D755F8", name = "X22", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -951.723, y = -1234.896, z = 5.777,  h = 1.2205, prompt_at = "auto", handle = { -951.59, -1234.52, 5.68 } },
			{ id = "0x8527C8C78278B35A", name = "X23", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -949.542, y = -1253.989, z = 5.057,  h = 2.7913, prompt_at = "auto", handle = { -949.92, -1253.85, 4.96 } },
			{ id = "0xAFDA6BC3E7B852C3", name = "X24", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -958.553, y = -1253.588, z = 5.777,  h = 4.3621, prompt_at = "auto", handle = { -958.69, -1253.96, 5.68 } },
			{ id = "0xDA6F0ED885F4893F", name = "X25", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -958.899, y = -1254.537, z = 5.777,  h = 1.2205, prompt_at = "auto", handle = { -958.76, -1254.16, 5.68 } },
			{ id = "0xAD5FF74D7CB3E37E", name = "X26", use = true,  locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -963.192, y = -1258.845, z = 5.776,  h = 5.9329, prompt_at = "auto", handle = { -962.82, -1258.98, 5.68 } },
			{ id = "0xC0D8FC4835068463", name = "X27", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -963.611, y = -1262.846, z = 5.776,  h = 5.9329, prompt_at = "auto", handle = { -963.24, -1262.98, 5.68 } },
			{ id = "0x46D359934F023F6D", name = "X28", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -968.721, y = -1256.505, z = 5.777,  h = 5.9329, prompt_at = "auto", handle = { -968.35, -1256.64, 5.68 } },
			{ id = "0xA79C5AEEB358755F", name = "X29", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -970.433, y = -1258.151, z = 5.787,  h = 1.2205, prompt_at = "auto", handle = { -970.30, -1257.78, 5.69 } },
			{ id = "0xBE2E9257124EB29A", name = "X30", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -975.621, y = -1262.288, z = 5.777,  h = 2.7913, prompt_at = "auto", handle = { -976.00, -1262.15, 5.68 } },
			{ id = "0xC374D041E301573B", name = "X31", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -979.108, y = -1257.184, z = 5.776,  h = 5.9329, prompt_at = "auto", handle = { -978.73, -1257.32, 5.68 } },
			{ id = "0x3D655B1CF557BABE", name = "X32", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -978.69,  y = -1253.183, z = 5.776,  h = 5.9329, prompt_at = "auto", handle = { -978.31, -1253.32, 5.68 } },
			{ id = "0xD842E29DEACC56A8", name = "X33", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -974.209, y = -1251.97,  z = 5.777,  h = 1.2205, prompt_at = "auto", handle = { -974.07, -1251.59, 5.68 } },
			{ id = "0xDADDEC27CF656E62", name = "X34", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -980.346, y = -1243.737, z = 5.776,  h = 4.3621, prompt_at = "auto", handle = { -980.48, -1244.11, 5.68 } },
			{ id = "0x39A98313C755013D", name = "X35", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -980.691, y = -1244.685, z = 5.776,  h = 1.2205, prompt_at = "auto", handle = { -980.55, -1244.31, 5.68 } },
			{ id = "0x4241932175483D5A", name = "X36", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -985.441, y = -1247.199, z = 5.776,  h = 4.3621, prompt_at = "auto", handle = { -985.58, -1247.57, 5.68 } },
			{ id = "0x05BEACCD3C4500EF", name = "X37", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -987.206, y = -1246.104, z = 5.687,  h = 1.2205, prompt_at = "auto", handle = { -987.07, -1245.73, 5.59 } },
			{ id = "0x7EE6BC1FD72E7368", name = "X38", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -987.682, y = -1247.408, z = 5.687,  h = 1.2205, prompt_at = "auto", handle = { -987.54, -1247.03, 5.59 } },
			{ id = "0xCAA558A5C1114A97", name = "X39", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -986.99,  y = -1251.432, z = 5.776,  h = 1.2205, prompt_at = "auto", handle = { -986.85, -1251.06, 5.68 } },
			{ id = "0xF6BBE2FF6710D33D", name = "X40", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -983.274, y = -1257.873, z = 5.776,  h = 1.2205, prompt_at = "auto", handle = { -983.14, -1257.50, 5.68 } },
			{ id = "0x697322BD6341CAAA", name = "X41", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -985.832, y = -1263.667, z = 4.995,  h = 5.9256, prompt_at = "auto", handle = { -985.46, -1263.81, 4.90 } },
			{ id = "0x050370E2CA679132", name = "X42", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -944.334, y = -1240.396, z = 9.668,  h = 5.9329, prompt_at = "auto", handle = { -943.96, -1240.53, 9.57 } },
			{ id = "0x0B839891E25FA8C9", name = "X43", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -948.476, y = -1241.186, z = 9.777,  h = 1.2205, prompt_at = "auto", handle = { -948.34, -1240.81, 9.68 } },
			{ id = "0x608221259106F83C", name = "X44", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -953.405, y = -1239.499, z = 9.777,  h = 1.2205, prompt_at = "auto", handle = { -953.27, -1239.12, 9.68 } },
			{ id = "0x08C0F15F0164D0B4", name = "X45", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -951.397, y = -1234.004, z = 9.777,  h = 4.3621, prompt_at = "auto", handle = { -951.53, -1234.38, 9.68 } },
			{ id = "0xF332104E1846838D", name = "X46", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -954.577, y = -1227.777, z = 9.777,  h = 5.9329, prompt_at = "auto", handle = { -954.20, -1227.91, 9.68 } },
			{ id = "0xE6C4EA129C9676CC", name = "X47", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -955.156, y = -1224.931, z = 9.777,  h = 4.3621, prompt_at = "auto", handle = { -955.29, -1225.31, 9.68 } },
			{ id = "0xF0D3DB827CE266A7", name = "X48", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -951.805, y = -1219.689, z = 9.666,  h = 4.3633, prompt_at = "auto", handle = { -951.94, -1220.06, 9.57 } },
			{ id = "0xE7ECC65807A143AA", name = "X49", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -962.421, y = -1215.826, z = 9.666,  h = 4.3633, prompt_at = "auto", handle = { -962.56, -1216.20, 9.57 } },
			{ id = "0x09A762CEF4C56858", name = "X50", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -967.727, y = -1215.724, z = 9.778,  h = 2.7925, prompt_at = "auto", handle = { -968.10, -1215.59, 9.68 } },
			{ id = "0x06CF03D981B15E18", name = "X51", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -968.671, y = -1215.384, z = 9.778,  h = 2.7925, prompt_at = "auto", handle = { -968.30, -1215.52, 9.68 } },
			{ id = "0x913714905C4E4739", name = "X52", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -963.244, y = -1221.985, z = 9.778,  h = 1.2205, prompt_at = "auto", handle = { -963.11, -1221.61, 9.68 } },
			{ id = "0xC14EF3FB4D603643", name = "X53", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -966.047, y = -1223.586, z = 9.777,  h = 5.9329, prompt_at = "auto", handle = { -965.67, -1223.72, 9.68 } },
			{ id = "0x47531AEDB62A9D28", name = "X54", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -972.152, y = -1226.41,  z = 9.777,  h = 4.3621, prompt_at = "auto", handle = { -972.29, -1226.79, 9.68 } },
			{ id = "0x18530084942D6684", name = "X55", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -983.693, y = -1238.899, z = 9.776,  h = 5.9329, prompt_at = "auto", handle = { -983.32, -1239.04, 9.68 } },
			{ id = "0x18D0CE86B681D0F0", name = "X56", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -980.436, y = -1241.362, z = 9.776,  h = 4.3621, prompt_at = "auto", handle = { -980.57, -1241.74, 9.68 } },
			{ id = "0x480517B61A6F84CA", name = "X57", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -976.269, y = -1253.19,  z = 9.777,  h = 2.7913, prompt_at = "auto", handle = { -976.64, -1253.05, 9.68 } },
			{ id = "0x0480B62C72E813C0", name = "X58", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -975.688, y = -1256.037, z = 9.777,  h = 1.2205, prompt_at = "auto", handle = { -975.55, -1255.66, 9.68 } },
			{ id = "0x794423FFC3B83156", name = "X59", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -984.048, y = -1257.632, z = 9.778,  h = 5.9341, prompt_at = "auto", handle = { -983.67, -1257.77, 9.68 } },
			{ id = "0x700B30B9582A4BF3", name = "X60", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -983.108, y = -1257.982, z = 9.779,  h = 5.9341, prompt_at = "auto", handle = { -983.48, -1257.85, 9.68 } },
			{ id = "0x0C93BD5581AA5979", name = "X61", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -979.006, y = -1261.378, z = 9.666,  h = 4.3633, prompt_at = "auto", handle = { -979.14, -1261.75, 9.57 } },
			{ id = "0x4F42949C2BB560F2", name = "X62", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -968.385, y = -1265.244, z = 9.666,  h = 4.3633, prompt_at = "auto", handle = { -968.52, -1265.62, 9.57 } },
			{ id = "0x5038C573AF6D59AA", name = "X63", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -967.6,   y = -1258.993, z = 9.777,  h = 1.2205, prompt_at = "auto", handle = { -967.46, -1258.62, 9.68 } },
			{ id = "0x4E62D33101D65589", name = "X64", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -964.8,   y = -1257.38,  z = 9.777,  h = 2.7913, prompt_at = "auto", handle = { -965.18, -1257.24, 9.68 } },
			{ id = "0x9686992F943EF287", name = "X65", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -956.874, y = -1248.995, z = 9.777,  h = 4.3621, prompt_at = "auto", handle = { -957.01, -1249.37, 9.68 } },
			{ id = "0xB56F27E2160CC2B8", name = "X66", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -952.012, y = -1250.87,  z = 9.777,  h = 4.3621, prompt_at = "auto", handle = { -952.15, -1251.25, 9.68 } },
			{ id = "0xB24007B2EFD72085", name = "X67", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -949.339, y = -1254.147, z = 9.665,  h = 5.9329, prompt_at = "auto", handle = { -948.96, -1254.28, 9.56 } },
			{ id = "0x75D4305C42F3FB00", name = "X68", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -951.394, y = -1233.995, z = 13.777, h = 4.3621, prompt_at = "auto", handle = { -951.53, -1234.37, 13.68 } },
			{ id = "0xC75CF62ACA997F45", name = "X69", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -964.324, y = -1228.267, z = 13.777, h = 5.9329, prompt_at = "auto", handle = { -963.95, -1228.40, 13.68 } },
			{ id = "0x29829B76B95C2F6F", name = "X70", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -966.047, y = -1223.586, z = 13.777, h = 5.9329, prompt_at = "auto", handle = { -965.67, -1223.72, 13.68 } },
			{ id = "0xCAD354A2D15FFECB", name = "X71", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -972.152, y = -1226.41,  z = 13.777, h = 4.3621, prompt_at = "auto", handle = { -972.29, -1226.79, 13.68 } },
			{ id = "0x54747377715751ED", name = "X72", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -983.691, y = -1238.9,   z = 13.776, h = 5.9329, prompt_at = "auto", handle = { -983.32, -1239.04, 13.68 } },
			{ id = "0xAD30948EBE650E71", name = "X73", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -986.074, y = -1239.31,  z = 13.777, h = 1.2205, prompt_at = "auto", handle = { -985.94, -1238.93, 13.68 } },
			{ id = "0x74DE7C94A38105D0", name = "X74", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -980.436, y = -1241.362, z = 13.776, h = 4.3621, prompt_at = "auto", handle = { -980.57, -1241.74, 13.68 } },
			{ id = "0xEA7E3A1688A71F09", name = "X75", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -966.513, y = -1252.703, z = 13.777, h = 2.7913, prompt_at = "auto", handle = { -966.89, -1252.57, 13.68 } },
			{ id = "0xA0B66FB6F33D02AF", name = "X76", use = false, locked = true,  keycard = true,  card = 1, snap_gun = true,  kick = false, x = -964.8,   y = -1257.381, z = 13.777, h = 2.7913, prompt_at = "auto", handle = { -965.18, -1257.24, 13.68 } },
			{ id = "0x6610FF22A7F49F63", name = "X77", use = false, locked = false, keycard = true,  card = 1, snap_gun = true,  kick = true,  x = -958.882, y = -1254.489, z = 13.777, h = 1.2205, prompt_at = "auto", handle = { -958.74, -1254.11, 13.68 } },
		},
		wander_customers = true, -- customers walk between lobby spots instead of standing still (tellers always keep their posts)
		kit_required = true,
		leave_radius = 120.0,
		status_badges = false,
		wanted_on_alarm = 4,
		vault_music = false,          -- vault background music on/off
		vault_music_volume = 0.6,
		vault_music_path = "ZED_Bank_sounds/vault_song.wav", -- replace with your own supported audio file
		yasmani_words = "Got something for you to pick up at the store.",
		locker_fill = 0.5,            -- chance a locker holds loot
		locker_max = 10,              -- max loot items per vault
		locker_gems = 0.8,            -- chance loot is gems
		pro_points_big = 10,          -- pro points for a clean getaway
		big_closed_days = 3,          -- in-game days the bank stays closed after a robbery
		language_key = "F10",
		music_key = "F11",
		music_select_key = "F12",
	},
}
