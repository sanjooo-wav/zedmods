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
-- Useful here: main script: ped/vehicle/weapon model keys, locations.txt for bank coordinates, locales/en-US.ini for display names.
-- ============================================================================
-- ============================================================================
-- GTA VI + VISE MOD — AI / MODDER CONTEXT (MANDATORY)
-- This is a GRAND THEFT AUTO VI single-player mod built for VISE (VI Script
-- Extender). It is NOT a GTA V, GTA Online, or FiveM mod.
-- Framework: https://github.com/letilav0/VISE
-- ALWAYS check the latest upstream VISE main branch and current SDK/docs before
-- relying on VISE APIs. Do not rely on stale releases, cached examples, or memory.
-- Use GTA VI + current VISE APIs, natives, hashes, signatures, task behavior,
-- entity handles and runtime semantics only; verify before implementing.
-- Never import GTA V/FiveM APIs or assumptions. Preserve existing ZED_BankHeist
-- integrations and flows. Mark unverified behavior honestly.
-- Latest upstream is a moving target: re-check https://github.com/letilav0/VISE
-- for every relevant inquiry; do not treat any recorded commit as permanently latest.
-- ============================================================================
 
-- ============================================================================
-- AI / MAINTAINER REFERENCE — THIS MOD RUNS ON VISE (VI SCRIPT EXTENDER).
-- Framework: https://github.com/letilav0/VISE
-- Current API/types: https://github.com/letilav0/VISE/blob/main/sdk/luau/vise.d.luau
-- Modding guide: https://github.com/letilav0/VISE/blob/main/docs/modding-guide.md
-- Luau cookbook: https://github.com/letilav0/VISE/blob/main/docs/luau-cookbook.md
-- Gameplay libraries: https://github.com/letilav0/VISE/blob/main/docs/gameplay-libs.md
-- GTA VI vehicle paints: https://github.com/letilav0/VISE/blob/main/docs/re-deep/vehicle-paints-cosmetics-1.0.2.1.md
-- Changelog/releases: https://github.com/letilav0/VISE/blob/main/CHANGELOG.md
--
-- MANDATORY FOR EVERY FUTURE AI INQUIRY OR CODE CHANGE:
-- 1) Treat VISE as the actual host/runtime, not generic Lua, ScriptHook-V,
--    FiveM, or GTA V. Before changing any VISE API, native wrapper, signature,
--    lifecycle, module, or behavior, inspect CURRENT VISE main and latest
--    stable release/docs above. Never rely only on old memory or assumptions.
-- 2) Verify exact API names, argument counts, return types, native names and
--    signature slots against the current VISE Luau SDK/types and source.
--    Native calls belong inside vise.on_tick and must use VISE's marshaler.
--    Entity handles are raw 16-byte strings and use the "h" signature slot;
--    do not treat them as ordinary i32 values. Use "buf" only for documented
--    buffer-pointer arguments and preserve the native's exact buffer layout.
-- 3) VISE v1.2.1 reference: vise.audio.play(path) takes ONE argument and
--    returns boolean. vise.audio.play_at(path,x,y,z,opts?) is spatial 3D audio
--    and returns a numeric playback id. 2D play() has no volume parameter;
--    use play_at() when per-sound volume or spatial positioning is required.
--    Re-check the latest SDK because APIs may evolve.
-- 4) Use VISE's built-in Luau hot-reload watcher. Do not invent or call
--    undocumented APIs such as vise.fs, vise.scripts.reload, or vise.on.
--    Add an API only after confirming it exists in current SDK/source.
-- 5) Verify gameplay natives against VISE's current GTA VI build/profile and
--    documented ABI. Preserve pcall/error handling, tick-thread restrictions,
--    cleanup, and native ownership/lifecycle rules. GTA VI 1.0.2.1 removed
--    classic GTA V vehicle colour/mod setters; use catalog-backed mod items
--    only with a verified item hash. Never guess a paint hash.
-- 6) Preserve the protected native helicopter map-blip and red-zone blink
--    implementations unless explicitly asked to change them. Red-zone blinking
--    must retain one BLIP_ADD_FOR_RADIUS handle and toggle GTA VI's verified
--    blip_modifier_hidden (0xB946AEF0) with MAP::BLIP_ADD_MODIFIER /
--    MAP::BLIP_REMOVE_MODIFIER; never remove/recreate the circle per blink.
--    Never replace working native behavior with guessed substitutes.
-- 7) Report implemented, statically/runtime verified, and in-game-unverified
--    work separately. Never claim an untested feature works.
--
-- Latest compatibility audit recorded: VISE v1.2.1 (2026-12-29),
-- upstream main commit add83ec4e47a6b3587b64420a4822de003b539fc.
-- This is an audit marker, NOT a permanent version pin; always re-check VISE.
-- ============================================================================
-- ZED_BankHeist source credit: https://github.com/SIEMIPIER/Bank-Heist-Mod
-- Original Bank Heist Mod source provided by SIEMIPIER; credit retained here.
local RELEASE = true
local NpcDirector = require("npc_director") -- VISE standard library; verified in v1.2.1
local MOD_VERSION = "1.0.26"

-- VISE Luau does not guarantee math.clamp; provide the standard helper for all ZED_BankHeist modules.
if type(math.clamp) ~= "function" then
	math.clamp = function(value, minimum, maximum)
		return math.max(minimum, math.min(value, maximum))
	end
end

-- BANK SECURITY GUARD PED MODELS (REFERENCE)
-- Female: s_f_x_aa_securityguardbank_00
-- Male:   s_m_x_aa_securityguardbank_00
-- These bank security personnel are NOT civilians and must be excluded from
-- civilian evacuation; keep them at the bank in an alerted/armed response state.
local CFG = {
	dev_keys = false, -- Ctrl+Numpad set-up keys and Ctrl+arrow drill nudges (for mapping)
	mapping_menu = false, -- F9 mapping menu (add or fix a vault yourself). Set true to turn it on
	-- POLICE CRUISER PARKING (EDIT THESE)
	-- notice shown when time runs out while you are outside the bank
	-- fade for the mod's own screens (seconds; 0 = instant)
	fade_in_seconds = 0.25,
	fade_out_seconds = 0.5,
	-- FIXES: true = on, false = old behaviour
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
	fix_toggle_key = "F11",          -- turns all fixes on / off while playing ("" = no key)
	robbery_cooldown_seconds = 300,  -- real seconds before the same vault can be drilled again
	load_rewind_seconds = 10,        -- game clock going back more than this (game seconds) = older save loaded
	load_forward_minutes = 5,        -- clock jumping ahead more than this with a new character = newer save
	timer_show_radius = 120.0,       -- metres from the bank door where the timer is visible
	back_key = "BACK",               -- always stops drilling
	stop_keys = { "W", "A", "S", "D", "SPACE" }, -- moving also stops drilling
	redzone_esp = false,           -- DEBUG ESP: all-bank test circles only; KEEP DISABLED. Active red-zone blip/circle is separate and MUST remain enabled.
	redzone_banks = {              -- per-bank red zone override: { x = nil, y = nil, z = nil, r = nil } (nil = use bank/orange area default)
		{ x = nil, y = nil, z = nil, r = nil }, -- Bank 1 / fleeca tequesta
		{ x = 1704.29, y = 61.10, z = 3.30, r = 20 }, -- Bank 2 / fleeca ocean beach
		{ x = 1626.97, y = 39.61, z = 3.10, r = 25 }, -- Bank 3 / lombank ocean beach
		{ x = nil, y = nil, z = nil, r = nil }, -- Bank 4 / lombank ocean beach
		{ x = nil, y = nil, z = nil, r = nil }, -- Bank 5 / shorefront ocean beach
		{ x = nil, y = nil, z = nil, r = nil }, -- Bank 6 / lombank downtown
		{ x = nil, y = nil, z = nil, r = nil }, -- Bank 7 / fleeca downtown
		{ x = nil, y = nil, z = nil, r = nil }, -- Bank 8 / fleeca vcia
	},
	bank_radius = 45.0,            -- only for vaults with no area points: "in the bank" within this distance of the door
	debug_overlay = false,         -- boundary visualization OFF by default; boundary geometry/logic remains active
	debug_key = "F10",             -- shows / hides the boundary debug overlay
	protect_width = 4.27,          -- VAULT box (green) side to side, metres (14 ft)
	protect_depth = 5.6,           -- VAULT box front to back, metres (about 18 ft, reaches the back wall)
	protect_start = -0.1,          -- where the box begins: + is further into the vault, - is behind the door spot
	protect_side = 0.0,            -- moves the box sideways, metres
	reported_stars = 4,            -- not used: the game decides the stars for a witness call
	leave_radius = 120.0,          -- "left the bank" after a robbery: further than this
	-- HELICOPTER HUD BLIP (EDIT THESE): maximum player-to-helicopter display distance, metres.
	zone_helicopter_marker_radius = 1200.0,
	zone_helicopter_marker_fade_start = 900.0,
	jason_model = "0xFBF1DAE41545B75D", -- Jason's model key
	weld_scenario = 0xA3A131C9,    -- kneel_weld_wall scenario (fallback when the drill animation does not play)
	door_ray_length = 4.0,         -- how far ahead of the door spot to look for the vault door
	map_key = "F9",                -- opens the mapping menu (F7 is the game's first-person switch)
	open_step_back = 0.6,          -- before the door swings, Lucia must be this far behind the door spot
	rot_radians = true,            -- entity rotations are in radians on this game version
	door_swing_deg = 95.0,         -- how far the door is swung open when set directly (degrees)
	door_swing_seconds = 1.5,      -- how long the swing-open takes
	door_try_push = false,         -- open the door with a physics push (makes it spin) - leave off
	door_push = 60.0,              -- force per tick for the physics push
	door_hold_open = true,         -- keep re-applying the open rotation if the door does not stay open
	door_hide_fallback = true,     -- if all else fails: hide the door and turn its collision off
	teleport_fallback = false,     -- old behaviour: move Lucia into the vault instead of opening the door
	door_system = true,            -- open the vault door through the game's door system (smooth, real swing)
	mg_jam_seconds = 3.0,          -- full heat jams the drill this long and costs 10 % progress
	status_badges = false,         -- the mod's round status badges (off)
	status_rows = false,           -- with the badges off: true shows the old text rows instead
	badge_dx = 0,                  -- move the badge row left (+) / right (-) in screen units
	badge_dy = 0,                  -- move the badge row down (+) / up (-) in screen units
	native_gauges = true,          -- drill gauges in the game's own HUD style (game glow + buttons); false = the old dials
	key_stop = "X",                -- stops drilling (Backspace always works too)
	key_interact = "E",            -- Yasmani's counter, cutting the alarm
	pad_stop = "B",
	pad_drill = "Y",
	pad_interact = "Y",
	drill_sound = true,            -- drill sounds (scripts\ZED_Bank_sounds\)
	drill_sound_volume = 0.5,      -- drill sound volume, 0 to 1 (also in VISE's menu: Bank Heist Mod)
	hack_sound_volume = 0.20,       -- security PC hack sound volume, 0 to 1 (also in VISE's menu: Bank Heist Mod)
	alarm_sound_volume = 0.70,      -- bank-zone.wav volume, 0 to 1 (also in VISE's menu: Bank Heist Mod)
	timer_sound_volume = 0.25,      -- timer.wav volume, 0 to 1 (plays once countdown hits timer_sound_at seconds)
	timer_sound_at = 10.0,         -- seconds left when timer.wav plays
	success_sound_volume = 0.25,    -- success.wav volume, 0 to 1 (plays when disable-security bar hits 100%)
	sound_switch_delay = 0.6,      -- seconds in / out of the pink zone before the drill sound changes
	hold_wanted = false,           -- true blocks all wanted stars in the green box after the alarm is cut (abusable)
	jason_can_drill = false,       -- true lets Jason drill the vault too (UNTESTED: the drill clips are made for Lucia)
	kit_required = true,           -- drilling needs Yasmani's vault kit and one charge per vault
	kit_after_story = false,        -- Yasmani only gets in touch once the story mission VCIA Takedown is done
	kit_gift_charges = 2,          -- charges that come with the kit
	charge_price = 2500,           -- price of one pack of charges
	charges_per_pack = 2,          -- charges in one pack
	charge_packs = { { 2, 2500 }, { 4, 4800 }, { 8, 9000 } }, -- Yasmani's list: { charges, price }
	yasmani_text_after = 20.0,     -- seconds before Yasmani's text (once; with kit_after_story: after the mission)
	phone_text = false,            -- put Yasmani's text into the phone's Messages app (stays in your save); v1.20d: off for now
	yasmani_words = "Got something for you to pick up at the store.", -- what Yasmani's message says
	shop_radius = 3.0,             -- how close to Yasmani's counter for his prompts
	kit_pickup_simple = true,      -- true: take the drill and it goes straight into the bag; false: the old pickup + inspect animations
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
	drill_prop = true,             -- put the drill on the vault door
	drill_fwd = 0.55,              -- metres in front of Lucia where the drill sits
	drill_up = -0.07,              -- metres up from Lucia's hips
	drill_side = 0.0,              -- metres to her right
	kneel_dist = 0.50,             -- Lucia kneels this far from the door
	walk_in = 0.98,                -- how far the kneel-down animation moves her forward
	min_start = 0.75,              -- Lucia starts at least this far from the door surface
	anim_back = 0.35,              -- step Lucia back this far before the drill animation
	drill_gap = -0.01,             -- the drill sits this far in front of the door surface
	lock_heading = true,           -- keep Lucia facing the door while drilling
	drill_pitch = 0.0,             -- drill tipped forward/back (degrees)
	drill_roll = 270.0,            -- drill leaned left/right (degrees)
	drill_yaw = 95.0,              -- drill turned from Lucia's heading (degrees)
}

local function merge_cfg(source)
	for key, value in pairs(source) do CFG[key] = value end
end
merge_cfg(require("ZED_Bank_cop_deployments"))
merge_cfg(require("ZED_Bank_alarms"))
merge_cfg(require("ZED_Bank_drills"))
-- ZED_Bank_settings.luau is the single, categorised settings file. It is merged LAST so its values
-- override every default above; if it fails to load the built-in defaults stay in force.
do
	-- Saving a file of the mod restarts it (VISE hot reload). CFG.hot_state = what the running version handed over, nil on a first start.
	local ok_hot, hot_state = pcall(function() return (vise :: any).hot.take() end)
	CFG.hot_state = ok_hot and type(hot_state) == "table" and hot_state or nil
	local ok_settings, settings = pcall(require, "ZED_Bank_settings")
	if CFG.hot_state and not (ok_settings and type(settings) == "table") then
		-- A typo while editing: refuse this version, VISE then keeps the running one with the old settings.
		pcall(vise.log, "[ZED_BankHeist] settings NOT applied, there is a mistake in ZED_Bank_settings.luau (the old settings stay active): " .. tostring(settings))
		error("ZED_Bank_settings.luau has a mistake: " .. tostring(settings), 0)
	end
	if ok_settings and type(settings) == "table" then
		for category, block in pairs(settings) do
			if category ~= "big_one" and type(block) == "table" then merge_cfg(block) end
		end
		pcall(vise.log, "[ZED_BankHeist] settings file ZED_Bank_settings.luau loaded")
	else
		pcall(vise.log, "[ZED_BankHeist] settings file ZED_Bank_settings.luau FAILED, built-in defaults in use: " .. tostring(settings))
	end
end

-- Normalize externally edited CFG values once at load. Invalid values fall back
-- to the shipped defaults; bounded values cannot create unbounded scans/spawns.
do
	local numeric = {
		heist_seconds = { 10, 0, 3600 }, wanted_on_alarm = { 4, 1, 5 },
		civilian_evacuation_scan_radius = { 55.0, 5.0, 250.0 },
		civilian_evacuation_scan_seconds = { 8.0, 0.0, 120.0 },
		civilian_evacuation_scan_interval = { 0.75, 0.1, 10.0 },
		civilian_evacuation_max_peds = { 64, 1, 64 },
		civilian_evacuation_reissue_seconds = { 2.0, 0.5, 30.0 },
		zone_patrol_refresh = { 5.0, 1.0, 60.0 }, zone_cruisers_max = { 4, 0, 12 },
		zone_helicopter_range_multiplier = { 1.0, 0.1, 5.0 },
		zone_helicopter_path_segments = { 36, 8, 72 },
		zone_helicopter_sight_range = { 450.0, 25.0, 2000.0 },
		zone_helicopter_marker_radius = { 1200.0, 50.0, 5000.0 },
		zone_helicopter_marker_fade_start = { 900.0, 50.0, 4975.0 },
		zone_despawn_distance = { 450.0, 100.0, 3000.0 },
		zone_helicopter_suspicion_seconds = { 1.5, 0.1, 30.0 },
		robbery_cooldown_seconds = { 300, 0, 86400 }, red_zone_seconds = { 300, 1, 86400 },
		leave_radius = { 120.0, 5.0, 2000.0 },
	}
	for key, rule in pairs(numeric) do
		local value = tonumber(CFG[key])
		if value == nil or value ~= value or value == math.huge or value == -math.huge then value = rule[1] end
		value = math.clamp(value, rule[2], rule[3])
		if key == "wanted_on_alarm" or key == "civilian_evacuation_max_peds"
			or key == "zone_cruisers_max" or key == "zone_helicopter_path_segments" then value = math.floor(value) end
		CFG[key] = value
	end
	for _, key in ipairs({ "civilian_evacuation", "civilian_redzone_reentry_block", "zone_patrol_enabled",
		"zone_helicopter_enabled" }) do
		if type(CFG[key]) ~= "boolean" then CFG[key] = true end
	end
end

-- ============================================================================
-- EDIT HERE: screen text and layout. Save the file and reload the script.
-- Keep every %d / %s in a line, in the same order (%% shows a % sign).
-- Positions are on a 1080-high screen; "from_right" is measured from the right edge.
-- Timer length, red zone length, prices and keys are in CFG above.
-- ============================================================================
local LOOK = {
	-- countdown timer
	timer_from_right = 40,
	timer_y = 994,
	timer_size = 54,
	timer_font = "condensed",
	timer_color = { 255, 255, 255 },      -- normal timer color (R, G, B)
	timer_warn_color = { 255, 40, 40 },   -- warning/red color once time <= timer_color_at (R, G, B)
	timer_color_at = 5.0,                 -- seconds left to switch timer color to timer_warn_color
	timer_blink_at = 5.0,                 -- seconds left to start blinking the timer
	timer_blink_speed = 6.0,              -- blink frequency (cycles per second; higher = faster)
	timer_digit_width = 25,       -- raise these two if you raise timer_size
	timer_dot_width = 12,
	timer_fade_speed = 5,         -- while right mouse / LT is held
	-- Yasmani's panel
	shop_from_right = 40,
	shop_y = 800,                 -- top row
	shop_row_gap = 46,
	shop_text_size = 28,
	shop_font = "condensed",
	shop_color = { 249, 249, 249, 1 },
	-- red zone on the map
	zone_style = 0x45757068,      -- blip_style_wanted_radius
}

local TEXT = {
	-- Yasmani
	yas_kit = "Here. Drill's yours to keep. The charges run out - you come back to me for more.",
	yas_kit_short = "Drill's yours to keep. The charges run out - you come back to me for more.",
	yas_careful = "There it is. Careful, it's heavier than it looks.",
	yas_again = "You again. Need more charges?",
	yas_first = "There you are. Got something special for you in the back.",
	yas_broke_a = "That's ",
	yas_broke_b = ". Come back when you got it.",
	yas_thanks = "Pleasure doing business.",
	yas_menu_say = "What you need? You got %d charge%s left.",
	btn_take_kit = "Take the Vault Kit",
	btn_buy = "Buy Drill Charges",
	shop_leave = "LEAVE",
	shop_row = "%d DRILL CHARGES",
	-- Notices
	got_kit = "Got the **vault drill** and **%d charges**.",
	purchase_failed = "Purchase failed",
	no_cash_read = "Could not read your cash",
	no_cash_read_long = "Could not read your cash.",
	not_enough = "Not enough money",
	needed = " needed",
	not_enough_long = "Not enough money: ",
	needed_long = " needed.",
	bought_title = "%d drill charges bought",
	bought_sub = "You have %d",
	bought_long = "Bought %d charges. You have %d.",
	purchase_no = "The purchase did not go through.",
	vault_open = "Vault",
	vault_alarm = "Alarm has been activated",
	vault_alarm_long = "Alarm has been activated",
	vault_silent = "Make it rain.",
	vault_silent_long = "Make it rain baby.",
	security_off = "VAULT",
	security_off_sub = "ACCESS STATUS: UNRESTRICTED",
	security_off_long = "ACCESS STATUS: UNRESTRICTED",
	hack_stop = "Hack interrupted",
	hack_stop_sub = "Stay at the desk",
	hack_stop_long = "Alarm hack interrupted.",
	rec_gone = "Recordings destroyed",
	rec_gone_sub = "Cloud CCTV wiped",
	rec_gone_long = "Recordings destroyed.",
	-- Drilling
	drill_jam_toast = "The drill jammed!",
	bank_unread = "BuckMe balance could not be read.",
	cooldown = "This vault was just robbed. Come back in %d min.",
	drill_jam_wait = "The drill jammed - wait for it to cool down.",
	drill_progress = "Drilling %d%%   %s/%s   %s: stop",
	drill_stop_hint = "Stop drilling",
	drill_stopped = "Drilling stopped",
	drill_moved = "Drilling stopped - you moved away.",
	drill_stopped_long = "Drilling stopped.",
	drill_prompt = "START DRILL",
	drill_prompt_charges = " (%d CHARGE%s)",
	-- Bottom-of-screen hints (%s is the key or button)
	hint_drill = "Press %s: drill the vault",
	hint_take = "Press %s: take Yasmani's vault kit (drill + %d charges)",
	hint_buy = "Press %s: buy %d drill charges for $%d  (you have %d)",
	hint_hack_all = "Hold %s: cut the alarm and cameras",
	hint_hack = "Hold %s: cut the alarm",
	vault_is_open = "",
	vault_already = "The vault is already open.",
	only_lucia = "Only Lucia can drill.",
	no_drill = "You've got no drill.",
	no_charges = "Drill's out of charge.",
	-- Status rows and map
	row_cctv = "Cloud CCTV",
	row_wiped = "Wiped",
	row_recording = "Recording",
	row_unmapped = "Not mapped",
	row_charges = "Drill charges",
	zone_name = "Bank Alarm",
}
for _, k in ipairs({ "key_ring_left", "key_ring_right", "key_stop", "key_drill", "key_interact" }) do
	CFG[k] = string.upper(tostring(CFG[k] or ""))
end

local N = {
	SET_CURRENT_WEAPON = { "0xAB6883F352096D4D", "h,u32,b,i32,b,b,i32->" },
	GET_SELECTED_WEAPON = { "0xA8FED2547BDA3A0F", "h->u32" },
	UNARMED_HASH = { "0x12D191DEF700EF66", "h->u32" },
	PLAYER_PED_ID = { "PLAYER::PLAYER_PED_ID", "->h" },
	GET_ENTITY_COORDS = { "ENTITY::GET_ENTITY_COORDS", "h,b->v3" },
	GET_ENTITY_HEADING = { "0x91D0AAF83DCF226A", "h->f32" },
	SET_ENTITY_HEADING = { "0xBA3B9AE430D463F9", "h,f32->" },
	GET_ENTITY_MODEL = { "0x6DEF2C9A2589560C", "h->u64" },
	SET_COORDS = { "0x53E25C7ADC65CCAE", "h,v3,b,b,b,f32->" },
	OBJ_EXISTS = { "OBJECT::DOES_OBJECT_OF_TYPE_EXIST_AT_COORDS", "v3,f32,u64,b->b" },
	SCENARIO = { "0xEDD6EAB0ADB4ABC9", "h,u32,i32,b,u32,f32,b->" },
	CLEAR_TASKS = { "0x834CDF67555CB075", "h,b,b->" },
	CLEAR_TASKS_SOFT = { "0xE9500D321E10C3ED", "h,b,b->" },
	GO_TO_COORD = { "0x8705C177A43BB734", "h,v3,f32,h,u64,u32,f32->" },
	SET_WANTED = { "0x88C97E5E37D82C5F", "h,i32->" },
	LOS_PROBE = { "0x5CE1AA79C886F927", "v3,v3,i32,h,i32->i32" },
	SHAPE_RESULT = { "0xAEF704E212175383", "i32,buf,buf,buf,buf,b->i32" },
	GET_ROT = { "0x3CD34B701F635079", "h,i32->v3" },
	SET_ROT = { "0x0121BBE16337CEB2", "h,v3,i32,b->" },
	FREEZE = { "0x294E68AB82610485", "h,b->" },
	INTERIOR_AT = { "0xA3B96F8F322C9361", "v3->i32" },
	PIN_INTERIOR = { "0x4097FE9742C2CC15", "i32->" },
	INTERIOR_READY = { "0x2BA240376BEA9F2D", "i32->b" },
	SET_DYNAMIC = { "0x09931CBB0403BB8C", "h,b->" },
	ACT_PHYSICS = { "0x0F1DF8CF8EFCEE52", "h->" },
	APPLY_FORCE = { "0xCCC0F63B0EA170A2", "h,i32,v3,v3,i32,b,b,b,b,b->" },
	GET_WANTED = { "0xF6740262543ACD06", "h->i32" },
	PLAYER_ID = { "PLAYER::PLAYER_ID", "->i32" },
	REPORT_POLICE_SPOTTED_PLAYER = { "0x05963394343308C0", "h,i32->" },
	HAS_CLEAR_LOS = { "0xD2DC5E5303200848", "h,h,b,b->b" },
	CLEAR_WANTED = { "0x6D738559B1B46693", "h->" },
	WITNESSES = { "0xD7790B74961E7E88", "h->b" },
	DAMAGED_BY_PED = { "0xD2AD278166CB163B", "h->b" },
	ABSOLVE = { "0x18C604751D80CE34", "h,i32,b->" },
	CAM_COORD = { "0xF467A691A6ACDFDF", "->v3" },
	CAM_ROT = { "0xA7D6A859FDAD2D4A", "i32->v3" },
	SHOOTING = { "0x32F80E5ECB9E97D7", "h->b" },
	WANTED_SCORE = { "0xB7E09B7422A029FE", "h->i32" },
	BULLET_HIT = { "0x30BEE7EB3EAC1A43", "v3,f32,b,b->b" },
	CLOSEST_OBJ = { "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h" },
	REQ_ANIM_DICT = { "0xCDE06B4B579D5D52", "u32->" },
	ANIM_DICT_LOADED = { "0xFF64BF35D8009017", "u32->b" },
	PLAY_SCRIPTED_ANIM = { "0xB818030E885E113A", "h,buf->" },
	IS_PLAYING_ANIM = { "0x593B6EB7211B62A3", "h,u32,u32,i32->b" },
	STOP_ANIM_TASK = { "0x2BF15FF56800C95E", "h,u32,u32,f32->" },
	DOOR_FROM_ENTITY = { "0x00D31BCE46639701", "h->u64" },
	DOOR_FLAGS = { "0x395269F19E3F424E", "u64,b,i32,i32,i32->" },
	DOOR_SET_RATIO = { "0xD86113579EC79365", "u64,f32,b,i32->" },
	DOOR_GET_RATIO = { "0x568293CB26F4DBBC", "u64->f32" },
	ADD_CASH = { "VISE::_ADD_CASH", "u32,i64->i64" },
	CREATE_OBJECT = { "VISE::_CREATE_OBJECT", "u64,v3,b->i32" },
	REQ_MODEL = { "0x9DB903CF05D701C5", "u64,b->" },
	MODEL_LOADED = { "0x622A2E49ED7C4747", "u64->b" },
	OFFSET_IN_WORLD = { "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3" },
	DELETE_OBJECT = { "OBJECT::DELETE_OBJECT", "buf->" },
	ENTITY_EXISTS = { "ENTITY::DOES_ENTITY_EXIST", "h->b" },
	NEAREST_SITE = { "0x9CC1940246AC4957", "v3,f32,b,b->u32" },
	RESET_SITE = { "0xEF59D745E01C1081", "u32->" },
	SET_VISIBLE = { "0x37B27ED0E86B4B03", "h,b->" },
	SET_COLLISION = { "0xF6BAC47309907DF6", "h,b,b,b->" },
}
local NAMES_RESOLVED = false
local function resolve_names(): ()
	if NAMES_RESOLVED then return end
	NAMES_RESOLVED = true
	for _, e in pairs(N) do
		if type(e) == "table" and type(e[1]) == "string" and string.find(e[1], "::", 1, true) then
			local ok, h = pcall(vise.native.resolve, e[1])
			if ok and type(h) == "string" and #h > 2 then e[1] = h else NAMES_RESOLVED = false end
		end
	end
end
pcall(resolve_names)

local LOGGED = {}
local NATIVE_AUDIT = { elapsed = 0.0, total = 0, by_name = {} :: { [string]: number } }
local function log_(msg: string): ()
	local n = (LOGGED[msg] or 0) + 1
	LOGGED[msg] = n
	if n > 3 then return end
	vise.log("[ZED_BankHeist] " .. msg)
end
log_("BUILD 2026-12-30.5: people in the Big One answer when greeted or provoked") -- raise with every release, tells which files run

local function nat(entry, ...)
	if entry == nil then
		-- An undefined native entry (N.SOMETHING missing): report who asked, once per call site, instead of erroring.
		-- Luau: debug.info(level, "sl") gives source + line of each caller (debug.traceback is not exposed here).
		local frames = {}
		if debug and debug.info then
			for level = 2, 6 do
				local ok_i, src, line = pcall(debug.info, level, "sl")
				if ok_i and line then frames[#frames + 1] = tostring(src) .. ":" .. tostring(line) end
			end
		end
		local where = #frames > 0 and table.concat(frames, " <- ") or "no debug info"
		-- No stack here, so say what the call carried: its first arguments often name the caller (a position, a model key).
		local a1, a2, a3, a4 = ...
		where = where .. " | args: " .. tostring(a1) .. ", " .. tostring(a2) .. ", " .. tostring(a3) .. ", " .. tostring(a4)
		local audit: any = NATIVE_AUDIT
		if not audit.nil_seen then audit.nil_seen = {} end
		if not audit.nil_seen[where] then
			audit.nil_seen[where] = true
			log_("native entry is nil (undefined N.* key); caller: " .. where)
		end
		return nil
	end
	if CFG.native_call_audit == true then
		local name = tostring(entry[1])
		NATIVE_AUDIT.total += 1
		NATIVE_AUDIT.by_name[name] = (NATIVE_AUDIT.by_name[name] or 0) + 1
	end
	local ok, a, b, c = pcall(vise.native.call, entry[1], entry[2], ...)
	if not ok then
		log_("native " .. entry[1] .. " failed: " .. tostring(a))
		return nil
	end
	return a, b, c
end

local function dist(ax: number, ay: number, az: number, bx: number, by: number, bz: number): number
	local dx, dy, dz = ax - bx, ay - by, az - bz
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local VAULTS = {}

local BUILTIN = {
	{
	  door = { x = -947.54, y = -1089.72, z = 2.58, h = 1.3422 },
	  server = { x = -940.83, y = -1080.94, z = 2.58, h = 6.0457, hit = { x = -940.64, y = -1080.16, z = 3.08 } },
	  pc = { x = -941.61, y = -1082.14, z = 2.58, h = 1.1855 },
	  area = { { x = -938.91, y = -1102.26, z = 2.79 }, { x = -946.25, y = -1099.54, z = 2.65 },
		{ x = -947.12, y = -1088.45, z = 2.16 }, { x = -942.06, y = -1079.73, z = 2.31 },
		{ x = -935.39, y = -1072.39, z = 2.38 }, { x = -928.80, y = -1075.13, z = 2.11 },
		{ x = -929.72, y = -1076.96, z = 2.22 }, { x = -936.43, y = -1091.50, z = 2.65 },
		{ x = -935.41, y = -1092.65, z = 2.10 }, { x = -939.08, y = -1102.37, z = 2.68 } },
	},
	{
	  door = { x = 1704.29, y = 61.10, z = 3.30, h = 0.0486 },
	  server = { x = 1722.99, y = 61.21, z = 3.30, h = 4.7143, hit = { x = 1723.77, y = 61.21, z = 3.80 } },
	  pc = { x = 1722.01, y = 61.50, z = 3.30, h = 0.1092 },
	  area = { { x = 1681.35, y = 60.97, z = 3.27 }, { x = 1680.49, y = 66.35, z = 3.58 },
		{ x = 1684.16, y = 66.18, z = 3.40 }, { x = 1685.14, y = 63.32, z = 3.56 },
		{ x = 1685.43, y = 62.13, z = 3.56 }, { x = 1690.97, y = 62.32, z = 3.38 },
		{ x = 1690.42, y = 65.87, z = 3.24 }, { x = 1712.51, y = 66.37, z = 2.87 },
		{ x = 1713.05, y = 62.53, z = 2.95 }, { x = 1716.85, y = 62.67, z = 3.24 },
		{ x = 1718.65, y = 62.32, z = 3.32 }, { x = 1723.15, y = 62.32, z = 3.44 },
		{ x = 1723.41, y = 59.52, z = 3.44 }, { x = 1728.75, y = 59.49, z = 3.27 },
		{ x = 1729.08, y = 57.04, z = 3.23 }, { x = 1718.39, y = 56.76, z = 2.56 },
		{ x = 1717.08, y = 57.56, z = 2.66 }, { x = 1714.61, y = 57.63, z = 3.15 },
		{ x = 1713.39, y = 57.60, z = 3.11 }, { x = 1712.90, y = 55.12, z = 2.93 },
		{ x = 1707.28, y = 54.76, z = 3.02 }, { x = 1701.86, y = 54.45, z = 2.84 },
		{ x = 1695.32, y = 53.14, z = 2.74 }, { x = 1695.44, y = 49.01, z = 3.38 },
		{ x = 1682.15, y = 49.61, z = 3.09 }, { x = 1682.81, y = 55.43, z = 3.03 },
		{ x = 1682.11, y = 60.26, z = 2.78 }, { x = 1681.59, y = 60.96, z = 2.73 },
		{ x = 1680.88, y = 60.37, z = 2.80 } },
	},
	{
	  door = { x = 1626.97, y = 39.61, z = 3.10, h = 0.1175 },
	  server = { x = 1618.12, y = 48.17, z = 3.13, h = 0.0328, hit = { x = 1618.09, y = 49.02, z = 3.63 } },
	  pc = { x = 1619.15, y = 27.12, z = 3.10, h = 3.3733 },
	  area = { { x = 1650.11, y = 30.65, z = 3.01 }, { x = 1650.21, y = 29.88, z = 3.01 },
		{ x = 1653.68, y = 30.40, z = 3.06 }, { x = 1653.79, y = 25.60, z = 3.20 },
		{ x = 1622.15, y = 23.04, z = 2.60 }, { x = 1621.85, y = 25.98, z = 2.61 },
		{ x = 1610.29, y = 21.87, z = 3.30 }, { x = 1607.65, y = 51.33, z = 2.50 },
		{ x = 1643.68, y = 51.99, z = 1.91 }, { x = 1643.44, y = 40.31, z = 1.18 },
		{ x = 1641.43, y = 42.60, z = 3.11 }, { x = 1643.83, y = 39.85, z = 2.77 },
		{ x = 1645.78, y = 39.49, z = 2.55 }, { x = 1648.72, y = 35.36, z = 2.81 },
		{ x = 1648.93, y = 34.64, z = 2.81 }, { x = 1652.88, y = 35.38, z = 3.31 },
		{ x = 1653.10, y = 33.81, z = 3.40 }, { x = 1649.94, y = 33.53, z = 2.88 },
		{ x = 1650.60, y = 30.70, z = 2.63 } },
	},
	{
	  door = { x = 1398.60, y = 371.78, z = 3.66, h = 1.5694 },
	  server = { x = 1400.57, y = 367.75, z = 3.66, h = 4.5129, hit = { x = 1401.37, y = 367.59, z = 4.16 } },
	  pc = { x = 1396.23, y = 367.72, z = 3.66, h = 0.0600 },
	  fit = { side = 0, up = -0.07, gap = -0.01, yaw = 95, pitch = 0, roll = 270 },
	  area = { { x = 1392.69, y = 352.99, z = 3.88 }, { x = 1403.63, y = 354.20, z = 3.09 },
		{ x = 1407.17, y = 356.92, z = 3.21 }, { x = 1408.93, y = 360.04, z = 3.48 },
		{ x = 1408.60, y = 372.31, z = 3.20 }, { x = 1402.92, y = 371.81, z = 3.36 },
		{ x = 1401.95, y = 373.59, z = 3.21 }, { x = 1392.56, y = 373.39, z = 3.17 },
		{ x = 1393.05, y = 369.70, z = 2.79 }, { x = 1397.49, y = 369.78, z = 3.00 },
		{ x = 1399.29, y = 369.41, z = 3.47 }, { x = 1395.67, y = 368.74, z = 3.56 },
		{ x = 1395.83, y = 363.26, z = 3.61 }, { x = 1395.97, y = 358.17, z = 3.20 },
		{ x = 1395.49, y = 357.16, z = 3.18 }, { x = 1394.85, y = 357.52, z = 3.19 },
		{ x = 1394.79, y = 358.73, z = 3.24 }, { x = 1391.31, y = 358.75, z = 3.63 },
		{ x = 1391.92, y = 352.85, z = 3.65 } },
	},
	{
	  door = { x = 1786.91, y = 1166.22, z = 4.03, h = 0.0847 },
	  server = { x = 1785.20, y = 1160.98, z = 4.05, h = 1.0845, hit = { x = 1784.57, y = 1161.32, z = 4.55 } },
	  pc = { x = 1785.40, y = 1159.04, z = 4.03, h = 1.4474 },
	  area = { { x = 1770.55, y = 1144.03, z = 4.15 }, { x = 1766.49, y = 1148.93, z = 3.77 },
		{ x = 1765.74, y = 1149.58, z = 3.64 }, { x = 1769.13, y = 1152.17, z = 3.65 },
		{ x = 1769.15, y = 1155.44, z = 3.41 }, { x = 1765.26, y = 1156.40, z = 3.47 },
		{ x = 1764.93, y = 1158.98, z = 3.54 }, { x = 1769.39, y = 1158.97, z = 3.66 },
		{ x = 1769.34, y = 1161.59, z = 3.35 }, { x = 1769.29, y = 1165.47, z = 3.54 },
		{ x = 1767.41, y = 1166.94, z = 3.34 }, { x = 1767.33, y = 1168.89, z = 3.52 },
		{ x = 1769.99, y = 1169.10, z = 3.78 }, { x = 1770.22, y = 1174.14, z = 4.08 },
		{ x = 1775.43, y = 1174.65, z = 3.84 }, { x = 1775.43, y = 1170.12, z = 3.92 },
		{ x = 1785.51, y = 1171.19, z = 3.83 }, { x = 1788.02, y = 1171.27, z = 3.94 },
		{ x = 1788.81, y = 1166.48, z = 4.10 }, { x = 1788.81, y = 1147.35, z = 3.79 },
		{ x = 1782.36, y = 1147.10, z = 3.50 }, { x = 1782.30, y = 1142.49, z = 3.82 },
		{ x = 1778.44, y = 1142.70, z = 3.59 }, { x = 1779.00, y = 1146.66, z = 3.47 },
		{ x = 1773.17, y = 1147.15, z = 3.67 }, { x = 1770.68, y = 1144.19, z = 3.72 } },
	},
	{
	  door = { x = -606.76, y = -292.14, z = 3.39, h = 3.1026 },
	  server = { x = -614.00, y = -297.05, z = 3.39, h = 1.7390, hit = { x = -614.79, y = -297.18, z = 3.89 } },
	  pc = { x = -610.19, y = -297.43, z = 3.39, h = 3.1694 },
	  area = { { x = -600.86, y = -308.93, z = 3.28 }, { x = -595.75, y = -311.55, z = 3.15 },
		{ x = -594.30, y = -308.45, z = 3.30 }, { x = -589.22, y = -311.28, z = 3.41 },
		{ x = -588.76, y = -309.17, z = 3.28 }, { x = -586.69, y = -307.07, z = 3.11 },
		{ x = -583.70, y = -306.30, z = 2.97 }, { x = -583.73, y = -304.27, z = 2.89 },
		{ x = -586.72, y = -302.00, z = 3.14 }, { x = -584.19, y = -300.26, z = 2.90 },
		{ x = -583.72, y = -298.10, z = 2.85 }, { x = -586.41, y = -295.64, z = 3.19 },
		{ x = -586.44, y = -293.77, z = 3.00 }, { x = -583.16, y = -293.82, z = 3.17 },
		{ x = -583.99, y = -291.42, z = 3.22 }, { x = -586.37, y = -288.48, z = 3.14 },
		{ x = -586.89, y = -286.97, z = 3.16 }, { x = -591.43, y = -287.29, z = 3.34 },
		{ x = -602.85, y = -287.21, z = 3.55 }, { x = -608.56, y = -287.81, z = 3.19 },
		{ x = -610.70, y = -285.89, z = 3.34 }, { x = -619.43, y = -286.25, z = 3.37 },
		{ x = -619.65, y = -293.51, z = 3.65 }, { x = -614.92, y = -293.04, z = 3.54 },
		{ x = -614.39, y = -298.51, z = 3.50 }, { x = -620.32, y = -299.35, z = 3.34 },
		{ x = -620.26, y = -300.70, z = 3.10 }, { x = -602.24, y = -302.45, z = 3.17 },
		{ x = -599.40, y = -301.97, z = 3.04 }, { x = -597.30, y = -303.54, z = 2.78 },
		{ x = -601.27, y = -304.15, z = 3.17 }, { x = -601.33, y = -309.15, z = 3.30 } },
	},
	{
	  door = { x = -725.24, y = -157.03, z = 2.94, h = 1.6495 },
	  server = { x = -723.98, y = -143.84, z = 2.94, h = 1.3767, hit = { x = -724.76, y = -143.69, z = 3.44 } },
	  pc = { x = -723.04, y = -144.13, z = 2.94, h = 3.4245 },
	  area = { { x = -720.89, y = -173.81, z = 3.25 }, { x = -724.89, y = -173.20, z = 2.77 },
		{ x = -725.96, y = -173.34, z = 2.74 }, { x = -725.30, y = -177.82, z = 2.80 },
		{ x = -730.40, y = -178.27, z = 3.14 }, { x = -729.02, y = -164.82, z = 2.62 },
		{ x = -730.24, y = -163.16, z = 2.80 }, { x = -730.33, y = -141.95, z = 1.57 },
		{ x = -726.71, y = -140.40, z = 2.80 }, { x = -726.67, y = -136.13, z = 3.11 },
		{ x = -722.08, y = -136.12, z = 2.90 }, { x = -722.44, y = -144.58, z = 2.58 },
		{ x = -721.33, y = -145.71, z = 2.34 }, { x = -720.37, y = -148.08, z = 2.56 },
		{ x = -719.29, y = -154.07, z = 2.56 }, { x = -721.00, y = -154.42, z = 2.57 },
		{ x = -720.93, y = -158.33, z = 2.87 }, { x = -720.75, y = -173.71, z = 2.93 } },
	},
	{
	  door = { x = -1740.97, y = -497.27, z = 4.65, h = 1.4768 },
	  server = { x = -1737.90, y = -492.57, z = 4.65, h = 1.6285, hit = { x = -1739.05, y = -492.64, z = 5.15 } },
	  pc = { x = -1737.83, y = -492.58, z = 4.65, h = 1.2775 },
	  area = { { x = -1718.36, y = -490.52, z = 4.83 }, { x = -1719.96, y = -497.82, z = 4.41 },
		{ x = -1716.38, y = -499.78, z = 4.50 }, { x = -1717.10, y = -505.56, z = 4.69 },
		{ x = -1720.46, y = -506.83, z = 4.39 }, { x = -1723.26, y = -513.78, z = 4.77 },
		{ x = -1736.83, y = -510.05, z = 4.15 }, { x = -1742.64, y = -508.98, z = 4.45 },
		{ x = -1738.24, y = -504.77, z = 4.57 }, { x = -1737.15, y = -502.38, z = 4.39 },
		{ x = -1741.68, y = -499.92, z = 4.34 }, { x = -1739.95, y = -493.71, z = 4.73 },
		{ x = -1738.38, y = -493.30, z = 4.24 }, { x = -1738.11, y = -490.29, z = 4.56 },
		{ x = -1729.65, y = -488.34, z = 4.74 }, { x = -1718.11, y = -490.40, z = 4.54 } },
	},
}

local function load_vaults(): ()
	local ok, saved = pcall(vise.storage.get, "vaults")
	saved = (ok and type(saved) == "table") and saved or {}
	-- Keep the original table identity: runtime modules close over VAULTS.
	-- Reassigning VAULTS here leaves those modules holding an empty stale table.
	table.clear(VAULTS)
	for _, b in ipairs(BUILTIN) do VAULTS[#VAULTS + 1] = b end
end

local function save_vaults(): ()
	pcall(vise.storage.set, "vaults", VAULTS)
end

local function nearest_vault(x: number, y: number, z: number, maxd: number)
	local best, bi, bd = nil, nil, maxd
	for i = 1, #VAULTS do
		local d = VAULTS[i].door
		local dd = dist(x, y, z, d.x, d.y, d.z)
		if dd < bd then best, bi, bd = VAULTS[i], i, dd end
	end
	return best, bi, bd
end

local save_state: () -> ()

local S = {
	mode = "idle",
	progress = 0.0,
	vault_progress = {} :: { [number]: number },
	vault = nil,
	alarm_off = {},
	footage_off = {},
	robbed = {},
	server_ent = {},
	server_looked = {},
	hud_lines = {},
	toast = nil,
	toast_t = 0.0,
	near_cash = false,
	progress_vault = nil,
	job_wanted = false,
}

local UI: any = nil
do
	local ok, kit = pcall(require, "ui_kit")
	if ok and type(kit) == "table" then
		UI = kit
		pcall(UI.input.bind, "extra", { CFG.key_interact }, { CFG.pad_interact }, CFG.key_interact, CFG.pad_interact)
	end
end
local OBJ: any = nil
local PANEL: any = nil
local STATUS = { lines = {} :: { any }, badges = nil :: any, badge_h = 0, preview = false }
if UI then
	pcall(function()
		local Draw, Look = UI.draw, UI.look
		local H, C = Look.hud, Look.colors
		local BOX = { 32, 32, 44, 0.85 }
		local W = 360
		local LABEL = { 190, 190, 196, 1 }
		PANEL = UI.hud(function(_dt: number)
			local rows = STATUS.lines
			if #rows == 0 or (UI.busy and UI.busy()) then return end
			local step = 30
			local mid = Draw.width() / 2
			local y = 1040 - #rows * step
			local cap = 15
			local size = Draw.cap_size(cap, "condensed")
			for i, r in ipairs(rows) do
				local ry = y + (i - 1) * step
				local text, warn
				if type(r) == "table" then
					text, warn = tostring(r[1]) .. "   " .. tostring(r[2]), r[3]
				else
					text, warn = tostring(r), false
				end
				text = string.gsub(text, "%.$", "")
				local o = { size = size, face = "condensed", capline = true, tracking = 1.1, align = "center",
					color = warn and C.pink or { 240, 240, 244, 1 } }
				local sh = table.clone(o)
				sh.color = { 0, 0, 0, 0.6 }
				UI.text(string.upper(text), mid + 1.5, ry + 1.5, sh)
				UI.text(string.upper(text), mid, ry, o)
			end
		end)
	end)
end

if UI then
	pcall(function()
		local Draw, Look = UI.draw, UI.look
		local H = Look.hud
		local B = { pic = nil :: any, tries = 0, wait = 0.0, a = { alarm = 0.0, cctv = 0.0, drill = 0.0 } }
		local RIM, RED, GREY, WHITE = { 22, 20, 26, 0.95 }, { 150, 24, 34, 1 }, { 64, 62, 70, 1 }, { 255, 255, 255, 1 }
		local CELL = { alarm = 0, cctv = 1, drill = 2 }
		local WANT = { alarm = false, cctv = false, drill = false }
		local ORDER = { "drill", "cctv", "alarm" }
		local PREVIEW = { alarm = true, cctv = true, drill = 2 }
		local F1, F2, F3, F4 = { 0, 0, 0, 1 }, { 0, 0, 0, 1 }, { 0, 0, 0, 1 }, { 0, 0, 0, 1 }
		local BUV = { 0, 0, 0, 0 }
		local CHIP = { size = 9 / 0.7, face = "heavy", align = "center", capline = true, color = F4 }
		local function fade(o: { number }, c: { number }, a: number): { number }
			o[1], o[2], o[3], o[4] = c[1], c[2], c[3], (c[4] or 1) * a
			return o
		end
		local function pic(dt: number): any
			if B.pic or B.tries >= 5 then return B.pic end
			local g = (vise :: any).gameui
			if not (g and g.picture_load) then return nil end
			B.wait -= dt
			if B.wait > 0 then return nil end
			B.wait, B.tries = 1.0, B.tries + 1
			local ok, key, why = pcall(g.picture_load, "ZED_Bank_images/badges.png", "ZED_Bank_badges_2x2")
			if ok and type(key) == "string" then B.pic = { key = key, name = "ZED_Bank_badges_2x2" }
			elseif B.tries == 1 then log_("badges picture not loaded: " .. tostring(ok and why or key)) end
			return B.pic
		end
		UI.hud(function(dt: number)
			local st = STATUS.badges
			if STATUS.preview then st = PREVIEW end
			local want = WANT
			want.alarm = st ~= nil and st.alarm == true
			want.cctv = st ~= nil and st.cctv == true
			want.drill = st ~= nil and st.drill ~= nil
			local any = false
			for k, on in want do
				B.a[k] = math.clamp(B.a[k] + (on and 1 or -1) * (dt or 0) * 4, 0, 1)
				if B.a[k] > 0.01 then any = true end
			end
			local size, gap = 30, 6
			if not any or (UI.busy and UI.busy()) then STATUS.badge_h = 0 return end
			local p = pic(dt or 0)
			STATUS.badge_h = 0
			local n = 0
			for _, k in ORDER do
				if B.a[k] > 0.01 then n += 1 end
			end
			local x = Draw.width() / 2 + (n * size + (n - 1) * gap) / 2 - size - (CFG.badge_dx or 0)
			local y = 924 + (CFG.badge_dy or 0)
			for _, k in ORDER do
				local a = B.a[k]
				if a > 0.01 then
					local charges = st and st.drill
					local disc = (k == "drill" and type(charges) == "number" and charges > 0) and GREY or RED
					Draw.shape("circle", x, y, size, size, fade(F1, RIM, a))
					Draw.shape("circle", x + 2, y + 2, size - 4, size - 4, fade(F2, disc, a))
					local gs = size * 0.78
					if p then
						local u, v = (CELL[k] % 2) / 2, (CELL[k] // 2) / 2
						BUV[1], BUV[2], BUV[3], BUV[4] = u, v, u + 0.5, v + 0.5
						Draw.image(p, x + (size - gs) / 2, y + (size - gs) / 2, gs, gs, fade(F3, WHITE, a), BUV)
					end
					if k == "drill" and type(charges) == "number" then
						local cs = 14
						local chx, chy = x + size - cs + 3, y + size - cs + 3
						Draw.shape("circle", chx, chy, cs, cs, fade(F1, RIM, a))
						Draw.shape("circle", chx + 1.5, chy + 1.5, cs - 3, cs - 3, fade(F3, WHITE, a))
						fade(F4, RIM, a)
						Draw.text(charges < 0 and "-" or tostring(charges), chx + cs / 2, chy + cs / 2 - 4.5, CHIP)
					end
					x -= (size + gap) * a
				end
			end
		end)
	end)
end

local PromptLib: any = nil
do
	local ok, m = pcall(require, "prompt_helpers")
	if ok and type(m) == "table" then PromptLib = m end
end
if not UI or not PromptLib then
	vise.log("[ZED_BankHeist] ZED_BankHeist needs VISE 0.9 or newer (its ui_kit / prompt_helpers scripts are missing) - not started.")
	return
end
local WP: { [string]: any } = {
	drill = { id = nil, vi = 0, text = "", want = false, failed = 0.0 },
	pc = { id = nil, vi = 0, text = "", want = false, failed = 0.0 },
	kit = { id = nil, vi = 0, text = "", want = false, failed = 0.0 },
	box = { id = nil, vi = 0, text = "", want = false, failed = 0.0, pos = nil :: any },
	buy = { id = nil, vi = 0, text = "", want = false, failed = 0.0 },
}
local DRILL_P = WP.drill
local function wp_drop(slot: string): ()
	local P = WP[slot]
	if P.id and PromptLib then pcall(PromptLib.remove, P.id) end
	P.id, P.vi, P.text = nil, 0, ""
end
local function world_prompt(slot: string, vi: number, spot: any, ahead: number, up: number, text: string, dt: number): boolean
	local P = WP[slot]
	P.want = true
	-- These are functional interaction prompts, not diagnostic ESP. Keep them
	-- enabled so players can see and use the security PC, drill, kit and shop.
	if not PromptLib or not spot or not spot.z then return false end
	if P.id and (P.vi ~= vi or not PromptLib.exists(P.id)) then wp_drop(slot) end
	if not P.id then
		P.failed -= dt
		if P.failed > 0 then return false end
		local h = spot.h or 0.0
		local px, py = spot.x - math.sin(h) * ahead, spot.y + math.cos(h) * ahead
		local ok, id = pcall(PromptLib.at, px, py, spot.z + up, text)
		if ok and type(id) == "number" then
			P.id, P.vi, P.text = id, vi, text
		else
			P.failed = 2.0
			return false
		end
	elseif P.text ~= text then
		pcall(PromptLib.set_text, P.id, text)
		P.text = text
	end
	local ok, pressed = pcall(PromptLib.pressed, P.id)
	return ok and pressed == true
end
local function drill_prompt(vi: number, door: any, text: string, dt: number): boolean
	return world_prompt("drill", vi, door, 0.7, 0.35, text, dt)
end

local HACK = { on = false, t = 0.0, done = 0.0, code = "", code_t = 0.0 }
local ACQ = { t = 0.0, len = 3.2, title = "", sub = "",
	m = { t = 0.0, len = 3.0, title = "", sub = "", warn = false } }
function ACQ.say(title: string, sub: string?, warn: boolean?): ()
	ACQ.m.title, ACQ.m.sub, ACQ.m.warn = string.upper(title), sub and string.upper(sub) or "", warn == true
	ACQ.m.len = 3.0
	ACQ.m.t = ACQ.m.len
end

local function toast(msg: string): ()
	log_(msg)
	if UI then
		ACQ.say("Bank Heist", (string.gsub(msg, "%*%*", "")))
		ACQ.m.len, ACQ.m.t = 5.0, 5.0
		return
	end
	S.toast = msg
	S.toast_t = 4.0
end
function ACQ.tell(title: string, sub: string?, warn: boolean?, plain: string): ()
	if UI then
		log_(plain)
		ACQ.say(title, sub, warn)
	else
		toast(plain)
	end
end

local KIT = { drill = false, charges = 0, texted = false }
local KIT_T = 0.0
local SHOP = nil
local WALLET = 0x96F2DE61

local function save_kit(): ()
	pcall(vise.storage.set, "kit", KIT)
	local pv = (SLOW and SLOW.paid_vaults) or {}
	pcall(vise.storage.set, "paid_vaults", pv)
	if SHOP then pcall(vise.storage.set, "shop", SHOP) end
end

local function load_kit(): ()
	local ok, k = pcall(vise.storage.get, "kit")
	if ok and type(k) == "table" then
		KIT.drill = k.drill == true
		KIT.charges = tonumber(k.charges) or 0
		KIT.texted = k.texted == true
	end
	local okp, pv = pcall(vise.storage.get, "paid_vaults")
	if SLOW then
		if okp and type(pv) == "table" then
			SLOW.paid_vaults = pv
		else
			SLOW.paid_vaults = {}
		end
	end
	local ok2, sh = pcall(vise.storage.get, "shop")
	if ok2 and type(sh) == "table" and type(sh.x) == "number" then SHOP = sh end
	if SHOP == nil or SHOP.sign then SHOP = { x = -1220.53, y = 84.14, z = 1.06 } end
end

local UI_KEEP = 0.0
local function notice(title: string, text: string): ()
	local shown = false
	if UI then
		ACQ.say(title, (string.gsub(text, "%*%*", "")))
		ACQ.m.len, ACQ.m.t = 8.0, 8.0
		shown = true
	end
	if not shown and type(vise.gameui) == "table" then
		local ok, avail = pcall(vise.gameui.available)
		if ok and avail then
			local ok2, id = pcall(vise.gameui.notice, "tip", title, text, nil, 8)
			shown = ok2 and type(id) == "number"
		end
	end
	if not shown then
		S.toast = title .. ": " .. text
		S.toast_t = 8.0
	end
	log_(title .. ": " .. text)
end

local YAS = { take = nil :: any, buy = nil :: any, talk = nil :: any, greeted = false, list = nil :: any, pick = false, at_counter = false,
	packs = nil :: any }

local function money(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return "$" .. out
end

local function yas_say(line: string): ()
	local sub = (vise :: any).subtitle
	if type(sub) == "table" and type(sub.show) == "function" then
		local ms = math.clamp(#line * 70, 3000, 9000)
		local ok, handle = pcall(sub.show, "Yasmani: " .. line, ms)
		if ok and type(handle) == "number" and handle ~= 0 then return end
		log_("native subtitle refused: " .. tostring(handle))
	else
		log_("Yasmani (no native subtitles in this VISE): " .. line)
	end
end

-- Undo the take: the desk was out of reach, so the drill stays on Yasmani's counter and can be taken again.
function YAS.take_back(): boolean
	if not KIT.drill then return false end
	KIT.drill = false
	KIT.charges = math.max(0, KIT.charges - CFG.kit_gift_charges)
	KIT.texted = true
	save_kit()
	return true
end

local function yas_give(): ()
	if KIT.drill then return end
	KIT.drill = true
	KIT.charges = KIT.charges + CFG.kit_gift_charges
	KIT.texted = true
	save_kit()
	if YAS.at_counter then
		YAS.pick = true
		return
	end
	yas_say(TEXT.yas_kit)
	pcall(function()
		local ped = nat(N.PLAYER_PED_ID)
		local px, py, pz = nat(N.GET_ENTITY_COORDS, ped, true)
		if type(px) == "number" and type(vise.audio) == "table" and type(vise.audio.play_at) == "function" then
			vise.audio.play_at("ZED_Bank_sounds/drill_start.wav", px, py, pz, { near = 2, far = 20, volume = 0.8 })
		end
	end)
	if UI then
		ACQ.title, ACQ.sub = "VAULT KIT ACQUIRED", string.format("DRILL + %d CHARGES", CFG.kit_gift_charges)
		ACQ.t = ACQ.len
	else
		toast(string.format(TEXT.got_kit, CFG.kit_gift_charges))
	end
end

-- takes the price from the wallet first and BuckMe covers the rest.
-- BuckMe goes through the game's own transaction (VISE::_BANK_DEBIT, needs VISE 0.9.7 or newer).
-- returns "ok", "poor", "unread" or "failed"
local function verified_bank_refund(amount: number, before_balance: number?): boolean
	if amount <= 0 then return true end
	local ok_b, bal_before = pcall(vise.native.call, "VISE::_GET_BANK_BALANCE", "u32->i64", 0)
	local start_bal = before_balance or ((ok_b and tonumber(bal_before)) or -1)
	for attempt = 1, 2 do
		pcall(vise.native.call, "VISE::_BANK_CREDIT", "i64->i64", amount)
		local ok_a, bal_after = pcall(vise.native.call, "VISE::_GET_BANK_BALANCE", "u32->i64", 0)
		local after_bal = ok_a and tonumber(bal_after) or -1
		if start_bal >= 0 and after_bal >= start_bal + amount then
			return true
		end
		log_(string.format("refund verification failed (attempt %d): expected +%d, got %d -> %d",
			attempt, amount, start_bal, after_bal))
	end
	return false
end

function YAS.pay(price: number): string
	local cash = nat(N.ADD_CASH, WALLET, 0)
	if type(cash) ~= "number" or cash < 0 then return "unread" end
	local from_cash = math.min(cash, price)
	local from_bank = price - from_cash
	if from_bank > 0 then
		local okb, bank = pcall(vise.native.call, "VISE::_GET_BANK_BALANCE", "u32->i64", 0)
		bank = okb and tonumber(bank) or -1
		if bank < 0 then
			log_("BuckMe balance could not be read")
			return if CFG.fix.enabled and CFG.fix.bank_message then "bank_unread" else "poor"
		end
		if bank < from_bank then return "poor" end
		local okd, paid = pcall(vise.native.call, "VISE::_BANK_DEBIT", "i64->i64", from_bank)
		if not okd or tonumber(paid) ~= from_bank then
			log_("BuckMe debit failed: " .. tostring(paid))
			-- the balance shows what was really taken, even when the call itself errored
			local got = okd and tonumber(paid) or 0
			local oka, after = pcall(vise.native.call, "VISE::_GET_BANK_BALANCE", "u32->i64", 0)
			if oka and tonumber(after) then got = bank - tonumber(after) end
			if got > 0 and CFG.fix.enabled and CFG.fix.refund then
				verified_bank_refund(got, oka and tonumber(after) or nil)
			end
			return "failed"
		end
	end
	if from_cash > 0 then
		local after = nat(N.ADD_CASH, WALLET, -from_cash)
		if type(after) ~= "number" or after < 0 then
			-- put the BuckMe part back
			if from_bank > 0 then verified_bank_refund(from_bank, nil) end
			return "failed"
		end
	end
	return "ok"
end

local function yas_buy(i: number): ()
	local pack = CFG.charge_packs[i]
	if not pack then return end
	local n, price = pack[1], pack[2]
	local result = YAS.pay(price)
	if result == "bank_unread" then
		ACQ.tell(TEXT.purchase_failed, TEXT.bank_unread, true, TEXT.bank_unread)
	elseif result == "unread" then
		ACQ.tell(TEXT.purchase_failed, TEXT.no_cash_read, true, TEXT.no_cash_read_long)
	elseif result == "poor" then
		yas_say(TEXT.yas_broke_a .. money(price) .. TEXT.yas_broke_b)
		ACQ.tell(TEXT.not_enough, money(price) .. TEXT.needed, true, TEXT.not_enough_long .. money(price) .. TEXT.needed_long)
	elseif result == "ok" then
		KIT.charges = KIT.charges + n
		save_kit()
		yas_say(TEXT.yas_thanks)
		ACQ.tell(string.format(TEXT.bought_title, n), string.format(TEXT.bought_sub, KIT.charges), false,
			string.format(TEXT.bought_long, n, KIT.charges))
	else
		ACQ.tell(TEXT.purchase_failed, nil, true, TEXT.purchase_no)
	end
end

local function yas_shop_close(): ()
	if YAS.packs then
		for _, h in ipairs(YAS.packs) do pcall(function() h:hide() end) end
	end
	YAS.list = nil
end

-- each pack has its own key / button, so the price always matches the pick
local function yas_open_list(): ()
	if not UI or YAS.list then return end
	local ok, err = pcall(function()
		if not YAS.packs then
			local keys, pads = { "1", "2", "3" }, { "A", "X", "Y" }
			local n = math.min(3, #CFG.charge_packs)
			YAS.packs = {}
			for i = 1, n do
				local act = "ZED_Bank_pack" .. i
				UI.input.bind(act, { keys[i] }, { pads[i] }, keys[i], pads[i])
				if i == 1 then UI.input.bind("ZED_Bank_leave", { "BACKSPACE", "RMB" }, { "B" }, "BKSP", "B") end
				local pk = CFG.charge_packs[i]
				YAS.packs[i] = UI.hold(act, string.format("%d Drill Charges   %s", pk[1], money(pk[2])), {
					time = 0.5, block = true, cap_top = -2000,
					on_done = function()
						yas_shop_close()
						yas_buy(i)
					end,
				})
			end
			YAS.packs[n + 1] = UI.hold("ZED_Bank_leave", "Leave", { time = 0.3, block = true, cap_top = -2000, on_done = yas_shop_close })
		end
		for _, h in ipairs(YAS.packs) do
			h:show()
			h.progress, h.armed = 0, false
		end
	end)
	if not ok then
		log_("charges rows did not open: " .. tostring(err))
		ACQ.tell("Yasmani's list did not open", nil, true, "Yasmani's charges did not open (" .. tostring(err) .. ").")
		return
	end
	YAS.list = "packs"
	yas_say(string.format(TEXT.yas_menu_say, KIT.charges, KIT.charges == 1 and "" or "s"))
end

local function yas_tick(near: boolean, at_spot: boolean, buy_hold: boolean): ()
	if not UI then return end
	pcall(function()
		local up = (UI.look.hints.cap_top or 991) - 220
		YAS.take = YAS.take or UI.hold("extra", TEXT.btn_take_kit, { time = 1.0, on_done = yas_give, cap_top = up })
		YAS.buy = YAS.buy or UI.hold("extra", TEXT.btn_buy, { time = 0.6, on_done = yas_open_list, cap_top = up })
		local want_take = near and at_spot and KIT.texted and not KIT.drill
		local want_buy = near and buy_hold and KIT.drill and YAS.list == nil and not YAS.pick and ACQ.t <= 0
		if want_take then YAS.take:show() else YAS.take:hide() end
		if want_buy then YAS.buy:show() else YAS.buy:hide() end
		if near and not YAS.greeted and KIT.texted then
			YAS.greeted = true
			yas_say(KIT.drill and TEXT.yas_again or TEXT.yas_first)
		elseif not near then
			YAS.greeted = false
		end
		if not near and YAS.list == "packs" then yas_shop_close() end
	end)
end

local PHONE_CANDIDATES = { 0x7F8BA80D, 0x86F5101F, 0x03731E31, 0x810F3C3C }

local function phone_words(hash: number): boolean
	local ok, shown = pcall(vise.native.call, "VISE::_SET_TEXT_LABEL", "u32,str->b", hash, CFG.yasmani_words)
	return ok and shown == true
end

local function phone_text(): boolean
	if not CFG.phone_text then return false end
	local okp, had = pcall(vise.storage.get, "phone_msg")
	if okp and type(had) == "number" then
		log_(string.format("phone text 0x%08X is already in the phone - not adding another", had))
		return true
	end
	for _, hash in ipairs(PHONE_CANDIDATES) do
		local labelled = phone_words(hash)
		if not labelled then
			log_(string.format("phone text 0x%08X: our words cannot be put on it here - card notice only", hash))
			return false
		end
		local ok, added = pcall(vise.native.call, "VISE::_ADD_TEXT_MESSAGE", "u32->b", hash)
		log_(string.format("phone text 0x%08X: words %s, added %s", hash, tostring(labelled), tostring(added)))
		if not ok then
			log_("phone text: this VISE cannot add text messages - card notice only")
			if labelled then pcall(vise.native.call, "VISE::_CLEAR_TEXT_LABEL", "u32->b", hash) end
			return false
		end
		if added == true then
			pcall(vise.storage.set, "phone_msg", hash)
			return true
		end
		if labelled then pcall(vise.native.call, "VISE::_CLEAR_TEXT_LABEL", "u32->b", hash) end
	end
	return false
end

local PHONE_LABEL_DONE = false
local function phone_relabel(): ()
	if PHONE_LABEL_DONE then return end
	PHONE_LABEL_DONE = true
	if not CFG.phone_text then return end
	local ok, h = pcall(vise.storage.get, "phone_msg")
	if ok and type(h) == "number" then
		log_(string.format("phone text 0x%08X: our words again: %s", h, tostring(phone_words(h))))
	end
end

local function player(): unknown
	local h = nat(N.PLAYER_PED_ID)
	if h ~= nil and vise.native.handle_valid(h) then return h end
	return nil
end

local SLOW = { t = 0.0, ptext_n = -999, ptext = "", jn = 0, jv = false,
	lines = {} :: { any }, badges = { alarm = false, cctv = false, drill = nil :: number? } }
local function is_jason(ped): boolean
	SLOW.jn -= 1
	if SLOW.jn > 0 then return SLOW.jv end
	SLOW.jn = 30
	local m = nat(N.GET_ENTITY_MODEL, ped)
	SLOW.jv = type(m) == "string" and string.upper(string.sub(m, 3)) == string.upper(string.sub(CFG.jason_model, 3))
	return SLOW.jv
end

local function hex16(b): string
	local t = {}
	for i = 0, buffer.len(b) - 1 do t[#t + 1] = string.format("%02x", buffer.readu8(b, i)) end
	return table.concat(t)
end

local DOOR_KEYS = { "0x6019027016986FC1", "0xEE9320A659DC5F42", "0x88F8E77793317CE0", "0xAC811E2FB2108556" }

local LAST_HIT = nil
local DOOR_RAY_FLAGS: number? = nil

local function find_door(ped, door)
	local rad = type(door.h) == "number" and door.h or 0
	local fx, fy = -math.sin(rad), math.cos(rad)
	local sx, sy, sz = door.x, door.y, door.z + 0.5
	local ex, ey, ez = sx + fx * CFG.door_ray_length, sy + fy * CFG.door_ray_length, sz
	local flags = DOOR_RAY_FLAGS or 16
	local probe = nat(N.LOS_PROBE, sx, sy, sz, ex, ey, ez, flags, ped, 4)
	if type(probe) ~= "number" or probe == 0 then
		log_("door ray: no probe handle")
		return nil
	end
	local hit = buffer.create(64)
	local hpos = buffer.create(64)
	local hnorm = buffer.create(64)
	local hent = buffer.create(16)
	local status = nat(N.SHAPE_RESULT, probe, hit, hpos, hnorm, hent, false)
	local did = buffer.readi32(hit, 0)
	local ent = buffer.tostring(hent)
	log_(string.format("door ray flags=" .. tostring(flags) .. ": status=%s hit=%d at (%.2f, %.2f, %.2f) entity_valid=%s",
		tostring(status), did, buffer.readf32(hpos, 0), buffer.readf32(hpos, 4), buffer.readf32(hpos, 8),
		tostring(vise.native.handle_valid(ent))))
	log_("door ray: raw entity bytes " .. hex16(hent) .. "  raw hit " .. hex16(hit):sub(1, 16))
	LAST_HIT = { buffer.readf32(hpos, 0), buffer.readf32(hpos, 4), buffer.readf32(hpos, 8) }
	if did ~= 0 and vise.native.handle_valid(ent) then
		local model = nat(N.GET_ENTITY_MODEL, ent)
		log_("door ray: hit entity model " .. tostring(model))
		return ent, model
	end
	return nil
end

local function aim_ray(ped)
	local cx, cy, cz = nat(N.CAM_COORD)
	local rx, _, rz = nat(N.CAM_ROT, 2)
	if type(cx) ~= "number" or type(rx) ~= "number" then return nil end
	if math.abs(rx) > 6.3 or math.abs(rz) > 6.3 then rx, rz = math.rad(rx), math.rad(rz) end
	local dx, dy, dz = -math.sin(rz) * math.cos(rx), math.cos(rz) * math.cos(rx), math.sin(rx)
	local probe = nat(N.LOS_PROBE, cx, cy, cz, cx + dx * 40, cy + dy * 40, cz + dz * 40, -1, ped, 4)
	if type(probe) ~= "number" or probe == 0 then return nil end
	local hit, hpos, hnorm, hent = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(16)
	nat(N.SHAPE_RESULT, probe, hit, hpos, hnorm, hent, false)
	if buffer.readi32(hit, 0) == 0 then return nil end
	local pos = { x = buffer.readf32(hpos, 0), y = buffer.readf32(hpos, 4), z = buffer.readf32(hpos, 8) }
	local ent = buffer.tostring(hent)
	local model = vise.native.handle_valid(ent) and nat(N.GET_ENTITY_MODEL, ent) or nil
	return model, pos
end

local OPENED = {}

local function load_vault_interior(v): ()
	local ix, iy, iz
	if v.inside then
		ix, iy, iz = v.inside.x, v.inside.y, v.inside.z
	else
		local rad = type(v.door.h) == "number" and v.door.h or 0
		ix, iy, iz = v.door.x - math.sin(rad) * 3.0, v.door.y + math.cos(rad) * 3.0, v.door.z
	end
	local int = nat(N.INTERIOR_AT, ix, iy, iz)
	log_(string.format("vault interior at (%.1f, %.1f, %.1f) = %s", ix, iy, iz, tostring(int)))
	if type(int) ~= "number" or int == 0 then return end
	nat(N.PIN_INTERIOR, int)
	for t = 1, 90 do
		if nat(N.INTERIOR_READY, int) == true then
			log_("vault interior ready after " .. t .. " tick(s)")
			return
		end
		vise.wait(0)
	end
	log_("vault interior not ready after 90 ticks")
end

local function find_door_by_model(door)
	for i = 1, #DOOR_KEYS do
		local k = DOOR_KEYS[i]
		if nat(N.OBJ_EXISTS, door.x, door.y, door.z, 5.0, k, false) == true then
			local ent = nat(N.CLOSEST_OBJ, door.x, door.y, door.z, 5.0, k, "0x0000000000000000", false)
			log_("door by model " .. k .. ": present, handle_valid=" .. tostring(ent ~= nil and vise.native.handle_valid(ent)))
			if ent ~= nil and vise.native.handle_valid(ent) then return ent, k end
		end
	end
	return nil
end

local function find_server(ped, v)
	if not v.server then return nil end
	DOOR_RAY_FLAGS = -1
	local ent = find_door(ped, v.server)
	DOOR_RAY_FLAGS = nil
	return ent
end

local SWING_DEFAULT = -1
local DOOR_KEEP_T = 0
local LAST_DOOR_REC = nil

local function open_door(ped, door, v): boolean
	local sign = (v and v.swing) or SWING_DEFAULT
	DOOR_RAY_FLAGS = -1
	local ent, model = find_door(ped, door)
	DOOR_RAY_FLAGS = nil
	if not ent then
		if v then load_vault_interior(v) end
		ent, model = find_door_by_model(door)
	end
	if not ent then
		ACQ.tell("No vault door found", "In front of the door spot", true, "Could not find the vault door in front of the door spot.")
		return false
	end
	local rx, ry, rz = nat(N.GET_ROT, ent, 2)
	if type(rx) ~= "number" then rx, ry, rz = 0.0, 0.0, 0.0 end
	local rec = { ent = ent, rot = { rx, ry, rz }, hidden = false }
	OPENED[#OPENED + 1] = rec

	if CFG.door_system then
		local id = nat(N.DOOR_FROM_ENTITY, ent)
		if type(id) == "string" and id ~= "0x0000000000000000" and id ~= "0" then
			SLOW.shut_note(v, id, nat(SLOW.N_DOOR_IS_LOCKED, id) == true)
			nat(N.DOOR_FLAGS, id, true, 1, 0, 0)
			vise.wait(0)
			vise.wait(0)
			local r0 = nat(N.DOOR_GET_RATIO, id)
			if type(r0) ~= "number" then r0 = 0.0 end
			nat(N.DOOR_SET_RATIO, id, sign * 1.0, false, 2)
			local moved_ds, r = false, r0
			for _ = 1, 240 do
				vise.wait(0)
				local rr = nat(N.DOOR_GET_RATIO, id)
				if type(rr) == "number" then r = rr end
				if math.abs(r - r0) > 0.02 then moved_ds = true break end
			end
			log_(string.format("door system: id %s ratio %.2f -> %.2f (target %.0f) moved=%s", id, r0, r, sign, tostring(moved_ds)))
			if moved_ds then
				rec.door_id = id
				rec.sign = sign
				rec.vault = v
				LAST_DOOR_REC = rec
				return true
			end
			nat(N.DOOR_SET_RATIO, id, r0, false, 2)
		else
			log_("door system: no door id for this entity (" .. tostring(id) .. ")")
		end
	end

	local function yaw_moved(): (boolean, number?)
		local _, _, nz = nat(N.GET_ROT, ent, 2)
		if type(nz) ~= "number" then return false, nil end
		if CFG.rot_radians then
			return math.abs(((nz - rz + 3 * math.pi) % (2 * math.pi)) - math.pi) > math.rad(20), nz
		end
		return math.abs(((nz - rz + 540) % 360) - 180) > 20, nz
	end

	local moved, nz = false, nil
	if CFG.door_try_push then
	nat(N.FREEZE, ent, false)
	nat(N.SET_DYNAMIC, ent, true)
	nat(N.ACT_PHYSICS, ent)
	local rad = door.h
	local fx, fy = -math.sin(rad), math.cos(rad)
	for _, dir in ipairs({ -1.0, 1.0 }) do
		for _, side in ipairs({ 0.6, -0.6 }) do
			for t = 1, 12 do
				nat(N.APPLY_FORCE, ent, 1, fx * dir * CFG.door_push, fy * dir * CFG.door_push, 0.0,
					side, 0.0, 0.0, 0, false, true, true, false, true)
				vise.wait(0)
			end
			moved, nz = yaw_moved()
			log_(string.format("door push dir=%.0f side=%.1f -> yaw %s (moved=%s)", dir, side, tostring(nz), tostring(moved)))
			if moved then break end
		end
		if moved then break end
	end

	end
	if moved then nat(N.FREEZE, ent, true) end
	log_(string.format("door swing: yaw %.1f -> %s (moved=%s, model %s)", rz, tostring(nz), tostring(moved), tostring(model)))
	if not moved and CFG.door_hold_open then
		rec.hold = { rx, ry, rz }
		rec.target = rz + sign * (CFG.rot_radians and math.rad(CFG.door_swing_deg) or CFG.door_swing_deg)
		rec.base = rz
		rec.vault = v
		LAST_DOOR_REC = rec
		nat(N.SET_COLLISION, ent, false, false, false)
		log_("door: holding it open by re-applying the rotation every tick (test)")
		return true
	end
	if not moved and CFG.door_hide_fallback then
		nat(N.SET_COLLISION, ent, false, false, false)
		nat(N.SET_VISIBLE, ent, false)
		rec.hidden = true
		log_("door: swing did not stick - hidden and collision off")
	end
	return true
end

local DrillModule = require("ZED_Bank_runtime_drills")
local Drill = DrillModule({ CFG=CFG, N=N, log_=log_, nat=nat })
local DRILL_DICT, DRILL_CLIPS = Drill.DRILL_DICT, Drill.DRILL_CLIPS
local DRILL_ENTER, DRILL_EXIT = Drill.DRILL_ENTER, Drill.DRILL_EXIT
local j32, ANIM_VARIANTS, ANIM_BLEND = Drill.j32, Drill.ANIM_VARIANTS, Drill.ANIM_BLEND
local anim_params, ANIM_STATE = Drill.anim_params, Drill.ANIM_STATE
local wait_clip, play_drill_anim = Drill.wait_clip, Drill.play_drill_anim

local DRILL_PROP_KEY = "0x608107FCED69F20E"
local DRILL_PROP_CLIP = "drill_loop_drill"
local PROP = { ent = nil, at = nil, fresh = nil :: boolean? }
local ANCHOR = nil
local function anchor_offset(side: number, fwd: number, up: number): (number, number, number)
	local a = ANCHOR :: any
	local fx, fy = -math.sin(a.h), math.cos(a.h)
	local rx, ry = math.cos(a.h), math.sin(a.h)
	return a.x + rx * side + fx * fwd, a.y + ry * side + fy * fwd, a.z + up
end

local ROT_DEG: boolean? = nil
do
	local ok, u = pcall(vise.storage.get, "rot_unit")
	if ok and u == "deg" then ROT_DEG = true else ROT_DEG = false end
end
local function apply_drill_rot(h, ped_heading: number): ()
	local yaw = ped_heading + math.rad(CFG.drill_yaw)
	nat(N.SET_ENTITY_HEADING, h, yaw)
	if CFG.drill_pitch == 0 and CFG.drill_roll == 0 then return end
	if ROT_DEG == nil then
		vise.wait(0)
		local _, _, rz0 = nat(N.GET_ROT, h, 2)
		local yd = math.deg(yaw)
		if type(rz0) == "number" then
			local dd = (rz0 - yd) % 360
			if math.abs(rz0) > 6.3 or ((dd < 2 or dd > 358) and math.abs(yd) > 20) then
				ROT_DEG = true
			elseif math.abs(math.abs((rz0 - yaw + math.pi) % (2 * math.pi) - math.pi)) < 0.03 and math.abs(yaw) > 0.4 then
				ROT_DEG = false
			end
			if ROT_DEG ~= nil then
				pcall(vise.storage.set, "rot_unit", ROT_DEG and "deg" or "rad")
				log_("drill rotation unit: " .. (ROT_DEG and "degrees" or "radians"))
			end
		end
	end
	local degrees = ROT_DEG ~= false
	local rz = degrees and math.deg(yaw) or yaw
	local pt, rl = CFG.drill_pitch, CFG.drill_roll
	if not degrees then pt, rl = math.rad(pt), math.rad(rl) end
	pcall(vise.native.call, N.SET_ROT[1], N.SET_ROT[2], h, pt, rl, rz, 2, true)
end

local function spawn_drill_prop(ped): ()
	if not CFG.drill_prop then return end
	local okr, res = pcall(vise.native.resolve, "VISE::_CREATE_OBJECT")
	if not okr or not res then
		log_("drill prop: VISE::_CREATE_OBJECT not available (VISE older than 0.5.2)")
		return
	end
	do
		local ax, ay, az = nat(N.GET_ENTITY_COORDS, ped, true)
		if type(ax) ~= "number" then return end
		local hh = ANCHOR and ANCHOR.h or (nat(N.GET_ENTITY_HEADING, ped) or 0.0)
		ANCHOR = { x = ax, y = ay, z = az, h = hh }
		local v = S.vault and VAULTS[S.vault]
		if v then
			local rx, ry = math.cos(v.door.h), math.sin(v.door.h)
			local lat = (ax - v.door.x) * rx + (ay - v.door.y) * ry - CFG.stand_side
			if math.abs(lat) > 0.05 then
				ANCHOR.x, ANCHOR.y, ANCHOR.h = ax - lat * rx, ay - lat * ry, v.door.h
				nat(N.SET_COORDS, ped, ANCHOR.x, ANCHOR.y, az, false, false, false, 0.0)
				nat(N.SET_ENTITY_HEADING, ped, v.door.h)
				if ANIM_STATE.playing and ANIM_STATE.clip ~= "" then
					nat(N.PLAY_SCRIPTED_ANIM, ped, anim_params(j32(DRILL_DICT), j32(ANIM_STATE.clip), { name = "loop", dur = -1, flags = 1 }))
				end
				log_(string.format("kneel: sideways correction %.2f m", -lat))
			end
		end
	end
	local px, py, pz = anchor_offset(CFG.drill_side, CFG.drill_fwd, CFG.drill_up)
	local ox, oy, oz = ANCHOR.x, ANCHOR.y, ANCHOR.z
	do
		LAST_HIT = nil
		DOOR_RAY_FLAGS = -1
		find_door(ped, { x = ox, y = oy, z = oz, h = ANCHOR.h })
		DOOR_RAY_FLAGS = nil
		local hp = LAST_HIT
		if hp and (hp[1] ~= 0 or hp[2] ~= 0) then
			local dx, dy = hp[1] - ox, hp[2] - oy
			local d = math.sqrt(dx * dx + dy * dy)
			if d > 0.1 and d < 2.5 then
				px, py = hp[1] - dx / d * CFG.drill_gap, hp[2] - dy / d * CFG.drill_gap
				if CFG.kneel_dist and math.abs(d - CFG.kneel_dist) > 0.15 then
					local kx, ky = hp[1] - dx / d * CFG.kneel_dist, hp[2] - dy / d * CFG.kneel_dist
					nat(N.SET_COORDS, ped, kx, ky, oz, false, false, false, 0.0)
					nat(N.SET_ENTITY_HEADING, ped, ANCHOR.h)
					ANCHOR.x, ANCHOR.y = kx, ky
					if ANIM_STATE.playing and ANIM_STATE.clip ~= "" then
						nat(N.PLAY_SCRIPTED_ANIM, ped, anim_params(j32(DRILL_DICT), j32(ANIM_STATE.clip), { name = "loop", dur = -1, flags = 1 }))
					end
					log_(string.format("kneel: moved from %.2f to %.2f m", d, CFG.kneel_dist))
				end
				px, py = px + math.cos(ANCHOR.h) * CFG.drill_side, py + math.sin(ANCHOR.h) * CFG.drill_side
				log_(string.format("drill prop: surface %.2f m ahead", d))
			end
		end
	end
	if nat(N.CREATE_OBJECT, DRILL_PROP_KEY, px, py, pz, false) ~= 1 then
		log_("drill prop: spawn request refused")
		return
	end
	for _ = 1, 180 do
		vise.wait(0)
		local h = nat(N.CLOSEST_OBJ, px, py, pz, 0.3, DRILL_PROP_KEY, "0x0000000000000000", true)
			or nat(N.CLOSEST_OBJ, px, py, pz, 0.3, DRILL_PROP_KEY, "0x0000000000000000", false)
		if h and vise.native.handle_valid(h) then
			PROP.ent, PROP.at = h, { px, py, pz }
			nat(N.FREEZE, h, true)
			apply_drill_rot(h, ANCHOR.h)
			nat(N.SET_COLLISION, h, false, false, false)
			nat(N.PLAY_SCRIPTED_ANIM, h, anim_params(j32(DRILL_DICT), j32(DRILL_PROP_CLIP), { name = "loop", dur = -1, flags = 1 }))
			log_(string.format("drill prop: placed at (%.2f, %.2f, %.2f)", px, py, pz))
			for _ = 1, 10 do vise.wait(0) end
			log_("drill prop: own clip playing=" .. tostring(nat(N.IS_PLAYING_ANIM, h, j32(DRILL_DICT), j32(DRILL_PROP_CLIP), 3)))
			PROP.fresh = true
			return
		end
	end
	log_("drill prop: spawned object not found")
end

local DEFAULT_FIT = {}
local function load_drill_fit(): ()
	DEFAULT_FIT = { side = CFG.drill_side, up = CFG.drill_up, gap = CFG.drill_gap, yaw = CFG.drill_yaw,
		pitch = CFG.drill_pitch, roll = CFG.drill_roll }
end
local function use_drill_fit(v): ()
	local f = (v and type(v.fit) == "table") and v.fit or DEFAULT_FIT
	for k, c in pairs({ side = "drill_side", up = "drill_up", gap = "drill_gap", yaw = "drill_yaw", pitch = "drill_pitch", roll = "drill_roll" }) do
		local x = f[k]
		CFG[c] = type(x) == "number" and x or DEFAULT_FIT[k]
	end
end

local function remove_drill_prop(): ()
	local h = PROP.ent
	PROP.ent = nil
	if h and vise.native.handle_valid(h) and nat(N.ENTITY_EXISTS, h) == true then
		nat(N.DELETE_OBJECT, buffer.fromstring(h))
	end
end

local function stop_drill_anim(ped, finished: any): ()
	remove_drill_prop()
	if ANIM_STATE.playing and ped then
		local dh = j32(DRILL_DICT)
		if not finished then nat(N.STOP_ANIM_TASK, ped, dh, j32(ANIM_STATE.clip), ANIM_BLEND) end
		if finished then
			nat(N.PLAY_SCRIPTED_ANIM, ped, anim_params(dh, j32(DRILL_EXIT), { name = "exit", dur = -1, flags = 0 }))
			local h = (ANCHOR and ANCHOR.h) or ANIM_STATE.heading
			wait_clip(ped, dh, j32(DRILL_EXIT), 0.95, finished == "cancel" and CFG.cancel_exit_seconds or 4.0, h)
		end
	end
	ANIM_STATE.playing = false
	ANIM_STATE.heading = nil
	ANCHOR = nil
end

local MG = { a = 0.0, b = 0.0, za = 0.5, zb = 0.5, da = 1, db = -1, heat = 0.0, jam = 0.0, ina = false, inb = false, pad = nil :: boolean? }
local RNG = 12345
local function rnd(): number
	RNG = (RNG * 1103515245 + 12345) % 2147483648
	return RNG / 2147483648
end

local function key_vk(vk: number): boolean
	local ok, down = pcall(vise.input.is_key_down, vk)
	return ok and down == true
end
local function key_name(name: string): boolean
	local ok, down = pcall(vise.input.is_down, name)
	return ok and down == true
end
function SLOW.key_just(name: string): boolean
	local ok, j = pcall(vise.input.just_pressed, name)
	return ok and j == true
end

local function pad_on(): boolean
	local ok, c = pcall(vise.input.pad_connected)
	return ok and c == true
end
local function pad_down(b: string): boolean
	if not pad_on() then return false end
	local ok, d = pcall(vise.input.pad_is_down, b)
	return ok and d == true
end
local function pad_just(b: string): boolean
	if not pad_on() then return false end
	local ok, d = pcall(vise.input.pad_just_pressed, b)
	return ok and d == true
end
local function pad_axis(a: string): number
	if not pad_on() then return 0 end
	local ok, v = pcall(vise.input.pad_axis, a)
	return (ok and type(v) == "number") and v or 0
end
function SLOW.pad_val(b: string): number
	if b == "LT" or b == "RT" or b == "L2" or b == "R2" then return math.clamp(pad_axis(b), 0, 1) end
	return pad_down(b) and 1 or 0
end
SLOW.GLYPH = { LT = "btn_lt", RT = "btn_rt", LB = "btn_lb", RB = "btn_rb", A = "btn_a", B = "btn_b", X = "btn_x", Y = "btn_y" }
SLOW.PS = { A = "Cross", B = "Circle", X = "Square", Y = "Triangle", LB = "L1", RB = "R1", LT = "L2", RT = "R2",
	LS = "L3", RS = "R3", BACK = "Create", START = "Options" }
function SLOW.pad_label(b: string): string
	local okt, t = pcall((vise.input :: any).pad_type)
	if okt and (t == "dualsense" or t == "dualshock") and SLOW.PS[b] then return SLOW.PS[b] end
	return b
end
-- prompts show the keyboard key unless a controller button was the last thing pressed
local function btn(key: string, pad: string): string
	for _, k in { "W", "A", "S", "D", "E", "F", "Q", "X", key } do
		if key_name(k) then SLOW.last_pad = false break end
	end
	if pad_on() then
		for _, b in { "A", "B", "X", "Y", "LB", "RB", "LT", "RT", pad } do
			if pad_down(b) then SLOW.last_pad = true break end
		end
	end
	return (SLOW.last_pad and pad_on()) and SLOW.pad_label(pad) or key
end

local function audio_accepted(ok: boolean, result: any): boolean
	-- VISE v1.2.1 returns a numeric id from play_at and a boolean from play.
	-- A successful pcall alone is NOT proof that the audio request was accepted.
	return ok and (result == true or (type(result) == "number" and result > 0))
end
local function audio_has_handle(result: any): boolean
	-- Only play_at returns a stoppable playback id; play() returns a boolean.
	return type(result) == "number" and result > 0
end
local AUDIO_PROBES = {}
local function audio_probe_add(path: string, result: any): ()
	if audio_has_handle(result) then table.insert(AUDIO_PROBES, { path = path, id = result, wait = 0.08 }) end
end
local function audio_probe_tick(dt: number): ()
	if type(vise.audio) ~= "table" or type(vise.audio.playing) ~= "function" then return end
	for i = #AUDIO_PROBES, 1, -1 do
		local probe = AUDIO_PROBES[i]
		probe.wait -= math.max(0.0, tonumber(dt) or 0.0)
		if probe.wait <= 0.0 then
			local ok, active = pcall(vise.audio.playing, probe.id)
			log_("[ZED_BankHeist] audio playback probe: " .. probe.path .. " active=" .. tostring(ok and active == true))
			table.remove(AUDIO_PROBES, i)
		end
	end
end
local function audio_stop_handle(id: any): ()
	-- Never pass boolean true to audio.stop: some VISE builds use it as the
	-- success result when no stoppable playback handle is exposed.
	if audio_has_handle(id) and type(vise.audio) == "table" and type(vise.audio.stop) == "function" then
		pcall(vise.audio.stop, id)
	end
end
local SND = { id = nil :: any, cur = "", active = false, ok = nil :: boolean?, want = "", hold = 0.0 }
local function snd_ok(): boolean
	if SND.ok == nil then
		SND.ok = CFG.drill_sound and type(vise.audio) == "table"
			and (type(vise.audio.play_at) == "function" or type(vise.audio.play) == "function")
	end
	return SND.ok == true
end
local function snd_at(): (number?, number?, number?)
	local p = PROP.at
	if p then return p[1], p[2], p[3] end
	return nil, nil, nil
end
local function snd_stop(): ()
	audio_stop_handle(SND.id)
	SND.id, SND.cur, SND.active = nil, "", false
end
local function snd_once(name: string): ()
	if not snd_ok() then return end
	local path = "ZED_Bank_sounds/" .. name .. ".wav"
	local x, y, z = snd_at()
	local spatial_ok, spatial_result = false, nil
	-- A missing drill-prop position must not suppress a one-shot sound. Try
	-- spatial playback when coordinates exist, then always fall back to 2D.
	if type(x) == "number" and type(y) == "number" and type(z) == "number"
		and type(vise.audio.play_at) == "function" then
		spatial_ok, spatial_result = pcall(vise.audio.play_at, path, x, y, z,
			{ near = 3, far = 35, volume = CFG.drill_sound_volume })
		if audio_has_handle(spatial_result) then audio_probe_add(path, spatial_result); return end
		log_("[ZED_BankHeist] spatial one-shot rejected: " .. path .. " result=" .. tostring(spatial_result))
		return
	end
	if type(vise.audio.play) == "function" then
		local flat_ok, flat_result = pcall(vise.audio.play, path)
		if audio_accepted(flat_ok, flat_result) then
			log_("[ZED_BankHeist] one-shot sound accepted via 2D fallback: " .. path
				.. " spatial=" .. tostring(spatial_result)
				.. " result_type=" .. type(flat_result) .. " result=" .. tostring(flat_result))
			return
		end
		log_("[ZED_BankHeist] one-shot sound failed: " .. path
			.. " spatial_pcall=" .. tostring(spatial_ok) .. " spatial=" .. tostring(spatial_result)
			.. " 2D_pcall=" .. tostring(flat_ok) .. " 2D=" .. tostring(flat_result))
	else
		log_("[ZED_BankHeist] one-shot sound failed: " .. path
			.. " spatial_pcall=" .. tostring(spatial_ok) .. " spatial=" .. tostring(spatial_result)
			.. " 2D playback API unavailable")
	end
end
local function snd_loop(name: string): ()
	if not snd_ok() then return end
	if name == "" then snd_stop(); return end
	if SND.cur == name and SND.active then
		-- If VISE exposes no handle (returns true), treat the accepted loop as
		-- active until the requested sound changes; do not restart it every tick.
		if not audio_has_handle(SND.id) or type(vise.audio.playing) ~= "function" then return end
		local okp, pl = pcall(vise.audio.playing, SND.id)
		if not okp or pl == true then return end
		SND.id, SND.active = nil, false
	end
	if SND.cur ~= name then snd_stop() end
	local x, y, z = snd_at()
	if not x or type(vise.audio.play_at) ~= "function" then return end
	local path = "ZED_Bank_sounds/" .. name .. ".wav"
	local okp, result = pcall(vise.audio.play_at, path, x, y, z,
		{ near = 3, far = 35, volume = CFG.drill_sound_volume })
	if audio_accepted(okp, result) then
		SND.id, SND.cur, SND.active = if audio_has_handle(result) then result else nil, name, true
		log_("[ZED_BankHeist] drill sound accepted: " .. path .. " result_type=" .. type(result)
			.. " result=" .. tostring(result))
	else
		SND.id, SND.cur, SND.active = nil, "", false
		log_("[ZED_BankHeist] drill sound failed: " .. path .. " pcall=" .. tostring(okp)
			.. " result_type=" .. type(result) .. " result=" .. tostring(result))
	end
end
local function snd_listener(): ()
	if not snd_ok() then return end
	local cx, cy, cz = nat(N.CAM_COORD)
	local _, _, hz = nat(N.CAM_ROT, 2)
	if type(cx) == "number" and type(hz) == "number" then pcall(vise.audio.listener, cx, cy, cz, hz) end
end

local ALARM_SND = { id = nil :: any }
local function snd_alarm_stop(): ()
	audio_stop_handle(ALARM_SND.id)
	ALARM_SND.id = nil
end
local function snd_alarm(x: number, y: number, z: number): ()
	if not CFG.drill_sound or type(vise.audio) ~= "table" then
		log_("[ZED_BankHeist] bank alarm sound unavailable or drill_sound=false")
		return
	end
	snd_alarm_stop()
	local vol = math.clamp(CFG.alarm_sound_volume or 0.7, 0.0, 1.0)
	if vol <= 0 then return end
	for _, path in ipairs({ "ZED_Bank_sounds/bank_zone.wav", "ZED_Bank_sounds/bank-zone.wav" }) do
		if type(vise.audio.play_at) == "function" then
			local ok, result = pcall(vise.audio.play_at, path, x, y, z, { near = 8, far = 90, volume = vol })
			if audio_has_handle(result) then
				ALARM_SND.id = result
				audio_probe_add(path, result)
				log_("[ZED_BankHeist] bank alarm request accepted: 3D id=" .. tostring(result))
				return
			end
			log_("[ZED_BankHeist] bank alarm spatial playback rejected: " .. path .. " result=" .. tostring(result))
			continue
		end
		if type(vise.audio.play) == "function" then
			local ok2, result2 = pcall(vise.audio.play, path)
			if audio_accepted(ok2, result2) then
				ALARM_SND.id = if audio_has_handle(result2) then result2 else nil
				log_("[ZED_BankHeist] bank alarm request accepted: 2D " .. path .. " result_type="
					.. type(result2) .. " result=" .. tostring(result2))
				return
			end
		end
	end
	log_("[ZED_BankHeist] bank alarm playback request failed: bank-zone.wav / bank_zone.wav")
end

local HACK_SND = { id = nil :: any }
local function snd_hack_stop(): ()
	audio_stop_handle(HACK_SND.id)
	HACK_SND.id = nil
end
local function snd_hack(x: number, y: number, z: number): ()
	if not CFG.drill_sound or type(vise.audio) ~= "table" then return end
	snd_hack_stop()
	local path = "ZED_Bank_sounds/security_alarm.wav"
	local vol = math.clamp(CFG.hack_sound_volume or 0.6, 0.0, 1.0)
	if vol <= 0 then return end
	if type(vise.audio.play_at) == "function" then
		local ok, result = pcall(vise.audio.play_at, path, x, y, z, { near = 4, far = 30, volume = vol })
		if audio_has_handle(result) then
			HACK_SND.id = result
			audio_probe_add(path, result)
			log_("[ZED_BankHeist] security PC sound request accepted: 3D id=" .. tostring(result))
			return
		end
		log_("[ZED_BankHeist] security PC spatial playback rejected: " .. path .. " result=" .. tostring(result))
		return
	end
	if type(vise.audio.play) == "function" then
		local ok2, result2 = pcall(vise.audio.play, path)
		if audio_accepted(ok2, result2) then
			HACK_SND.id = if audio_has_handle(result2) then result2 else nil
			log_("[ZED_BankHeist] security PC sound request accepted: 2D result_type="
				.. type(result2) .. " result=" .. tostring(result2))
			return
		end
	end
	log_("[ZED_BankHeist] security PC sound playback request failed: " .. path)
end
local TIMER_SND = { played = false, id = nil :: any, vi = nil :: number? }
local function snd_timer_stop(): ()
	audio_stop_handle(TIMER_SND.id)
	TIMER_SND.id = nil
	TIMER_SND.played = false
	TIMER_SND.vi = nil
end
local function snd_timer(vi: number?, x: number?, y: number?, z: number?): ()
	if TIMER_SND.played and TIMER_SND.vi == vi then return end
	if not CFG.drill_sound or type(vise.audio) ~= "table" then return end
	if TIMER_SND.played then snd_timer_stop() end
	local vol = math.clamp(CFG.timer_sound_volume or 0.25, 0.0, 1.0)
	if vol <= 0 then TIMER_SND.played = true; TIMER_SND.vi = vi; return end
	local path = "ZED_Bank_sounds/timer.wav"
	-- Prefer a stoppable spatial playback id so the timer does not occupy
	-- VISE's single replaceable 2D stream and cannot cut off another cue.
	if type(vise.audio.play_at) == "function" and type(x) == "number"
		and type(y) == "number" and type(z) == "number" then
		local ok3, result3 = pcall(vise.audio.play_at, path, x, y, z,
			{ near = 2, far = 35, volume = vol })
		if audio_has_handle(result3) then
			TIMER_SND.id = result3
			TIMER_SND.played, TIMER_SND.vi = true, vi
			audio_probe_add(path, result3)
			log_("[ZED_BankHeist] timer sound request accepted: 3D id=" .. tostring(result3))
			return
		end
		TIMER_SND.played, TIMER_SND.vi = false, nil
		log_("[ZED_BankHeist] timer sound spatial playback rejected: " .. path .. " result=" .. tostring(result3))
		return
	end
	if type(vise.audio.play) == "function" then
		local ok, result = pcall(vise.audio.play, path)
		if audio_accepted(ok, result) then
			TIMER_SND.id = if audio_has_handle(result) then result else nil
			TIMER_SND.played, TIMER_SND.vi = true, vi
			log_("[ZED_BankHeist] timer sound request accepted: 2D fallback " .. path
				.. " result_type=" .. type(result) .. " result=" .. tostring(result))
			return
		end
		TIMER_SND.played, TIMER_SND.vi = false, nil
		log_("[ZED_BankHeist] timer sound request failed: " .. path .. " pcall="
			.. tostring(ok) .. " result_type=" .. type(result) .. " result=" .. tostring(result))
	end
end
local SUCCESS_SND = { pending = nil :: any }

-- Play on the tick after the hack loop stops its alarm sound. This avoids
-- racing VISE's audio mixer when one sound is stopped and another starts.
local function snd_success_play(x: number?, y: number?, z: number?): ()
	if not CFG.drill_sound or type(vise.audio) ~= "table" then return end
	local vol = math.clamp(CFG.success_sound_volume or 0.25, 0.0, 1.0)
	if vol <= 0 then return end
	local path = "ZED_Bank_sounds/success.wav"
	-- Use an independent spatial voice first; vise.audio.play is a single
	-- replaceable 2D stream, so it can silence another cue when called nearby.
	if type(vise.audio.play_at) == "function" and type(x) == "number"
		and type(y) == "number" and type(z) == "number" then
		local ok3, result3 = pcall(vise.audio.play_at, path, x, y, z,
			{ near = 2, far = 35, volume = vol })
		if audio_has_handle(result3) then
			audio_probe_add(path, result3)
			log_("[ZED_BankHeist] success sound request accepted: 3D id=" .. tostring(result3))
			return
		end
		log_("[ZED_BankHeist] success sound spatial playback rejected: " .. path .. " result=" .. tostring(result3))
		return
	end
	if type(vise.audio.play) == "function" then
		local ok2, result2 = pcall(vise.audio.play, path)
		if audio_accepted(ok2, result2) then
			log_("[ZED_BankHeist] success sound request accepted: 2D fallback result_type="
				.. type(result2) .. " result=" .. tostring(result2))
			return
		end
	end
	log_("[ZED_BankHeist] success sound playback request failed: " .. path)
end

local function snd_success(x: number, y: number, z: number): ()
	SUCCESS_SND.pending = { x = x, y = y, z = z }
end

local function snd_success_flush(): ()
	local p = SUCCESS_SND.pending
	if not p then return end
	SUCCESS_SND.pending = nil
	snd_success_play(p.x, p.y, p.z)
end
local SHAKE_T = 0
local function shake_drill(on: boolean): ()
	local h, p = PROP.ent, PROP.at
	if not (h and p) or CFG.drill_shake <= 0 then return end
	SHAKE_T = SHAKE_T + 1
	local a = on and CFG.drill_shake or 0
	local ox = (rnd() - 0.5) * 2 * a
	local oy = (rnd() - 0.5) * 2 * a
	local oz = (rnd() - 0.5) * 2 * a
	nat(N.SET_COORDS, h, p[1] + ox, p[2] + oy, p[3] + oz, false, false, false, 0.0)
end

local function mg_reset(): ()
	MG.a, MG.b = 0.0, 0.0
	MG.za, MG.zb = 0.3 + rnd() * 0.4, 0.3 + rnd() * 0.4
	MG.da = (rnd() < 0.5) and -1 or 1
	MG.db = (rnd() < 0.5) and -1 or 1
	MG.heat, MG.jam = 0.0, 0.0
end

local function mg_tick(dt: number): string
	local half = CFG.mg_zone / 2
	local left = key_name(CFG.key_ring_left) or (CFG.mg_mouse and key_vk(0x02))
	local right = key_name(CFG.key_ring_right) or (CFG.mg_mouse and key_vk(0x01))
	local lt, rt = SLOW.pad_val(CFG.pad_ring_left), SLOW.pad_val(CFG.pad_ring_right)
	local function follow(cur: number, target: number): number
		local d = target - cur
		local st = CFG.mg_pad_follow * dt
		if math.abs(d) <= st then return target end
		return cur + (d > 0 and st or -st)
	end
	if lt > 0.02 and not left then MG.a = follow(MG.a, lt)
	else MG.a = math.clamp(MG.a + (left and CFG.mg_rise or -CFG.mg_fall) * dt, 0, 1) end
	if rt > 0.02 and not right then MG.b = follow(MG.b, rt)
	else MG.b = math.clamp(MG.b + (right and CFG.mg_rise or -CFG.mg_fall) * dt, 0, 1) end
	MG.pressing = left or right or lt > 0.02 or rt > 0.02
	if left or right then MG.pad = false elseif lt > 0.02 or rt > 0.02 then MG.pad = true end
	MG.za = MG.za + MG.da * CFG.mg_drift * dt
	MG.zb = MG.zb + MG.db * CFG.mg_drift * 1.3 * dt
	if MG.za < half or MG.za > 1 - half or rnd() < 0.15 * dt then MG.da = -MG.da end
	if MG.zb < half or MG.zb > 1 - half or rnd() < 0.15 * dt then MG.db = -MG.db end
	MG.za = math.clamp(MG.za, half, 1 - half)
	MG.zb = math.clamp(MG.zb, half, 1 - half)
	MG.ina = math.abs(MG.a - MG.za) <= half
	MG.inb = math.abs(MG.b - MG.zb) <= half
	if MG.jam > 0 then
		MG.jam = MG.jam - dt
		return TEXT.drill_jam_wait
	end
	if MG.ina and MG.inb then
		S.progress = math.min(1.0, S.progress + dt / CFG.mg_seconds)
		MG.heat = math.max(0, MG.heat - CFG.mg_heat_down * dt)
	else
		local out = (MG.ina and 0 or 1) + (MG.inb and 0 or 1)
		MG.heat = MG.heat + CFG.mg_heat_up * out * dt
		if MG.heat >= 1 then
			MG.heat = 0
			MG.jam = CFG.mg_jam_seconds
			MG.jammed_now = true
			S.progress = math.max(0, S.progress - 0.10)
			if not (UI and CFG.native_gauges) then toast(TEXT.drill_jam_toast) else log_("the drill jammed") end
		end
	end
	return string.format(TEXT.drill_progress, math.floor(S.progress * 100),
		btn(CFG.key_ring_left, CFG.pad_ring_left), btn(CFG.key_ring_right, CFG.pad_ring_right), btn(CFG.key_stop, CFG.pad_stop))
end

local GAME_HUD_SET = "0xF8BC25F8571FC0C1"
local GAUGE = { set = false, held = false, retry = 0.0, t = 0.0, bound = false }
if UI then
	pcall(function()
		local Draw = UI.draw
		local PINK, PINK_FILL, FILL = { 236, 96, 160, 1 }, { 246, 150, 200, 1 }, { 214, 214, 222, 1 }
		local TRACK, CENTRE = { 118, 110, 118, 0.88 }, { 10, 10, 14, 0.5 }
		local WHITE = { 255, 255, 255, 1 }
		local function at(cx: number, cy: number, r: number, f: number): (number, number)
			local a = f * 2 * math.pi
			return cx + r * math.sin(a), cy - r * math.cos(a)
		end
		local function arc(cx: number, cy: number, r: number, f0: number, f1: number, th: number, c: any, gap: number?)
			if f1 <= f0 then return end
			local step = (th * (gap or 0.6)) / (2 * math.pi * r)
			local n = math.max(1, math.ceil((f1 - f0) / step))
			for k = 0, n do
				local x, y = at(cx, cy, r, f0 + (f1 - f0) * k / n)
				Draw.shape("circle", x - th / 2, y - th / 2, th, th, c)
			end
		end
		local GRING = { fill = nil :: any, zone = nil :: any, drill = nil :: any,
			load_index = 1, attempts = 0, wait = 0.0, steps = 32, t = 0.0 }
		local GRING_ASSETS = { "fill", "zone", "drill" }
		local function ring_ready(dt: number): boolean
			if GRING.fill and GRING.zone and GRING.drill then return true end
			local g = (vise :: any).gameui
			if not (g and g.picture_load) or GRING.load_index > #GRING_ASSETS then
				return GRING.fill ~= nil and GRING.zone ~= nil
			end
			GRING.wait = GRING.wait - dt
			if GRING.wait > 0 then return false end
			-- Decode only one texture per HUD frame. The two 2048x2048 ring
			-- atlases previously decoded together and produced a 53 ms hitch.
			local n = GRING_ASSETS[GRING.load_index]
			local file = n == "drill" and "ZED_Bank_images/drill.png" or ("ZED_Bank_images/ring_" .. n .. ".png")
			local ok, key = pcall(g.picture_load, file, "ZED_Bank_ring_" .. n)
			if ok and type(key) == "string" then
				GRING[n] = { key = key, name = "ZED_Bank_ring_" .. n }
				GRING.load_index += 1
				GRING.attempts = 0
				-- One 2048x2048 atlas per step; short gap keeps the stable look appearing fast
				-- without decoding two atlases in the same frame.
				GRING.wait = 0.15
			else
				GRING.attempts += 1
				GRING.wait = 1.0
				if GRING.attempts >= 5 then
					log_("[ZED_BankHeist] ring texture unavailable after 5 attempts: " .. file)
					GRING.load_index += 1
					GRING.attempts = 0
				end
			end
			return GRING.fill ~= nil and GRING.zone ~= nil
		end
		-- Shared with the Big One camera-chip loader so the atlases are decoded once.
		SLOW.GRING, SLOW.ring_ready = GRING, ring_ready
		local RQ_C, RQ_UV = { 0, 0, 0, 1 }, { 0, 0, 0, 0 }
		local function rq_cell(pic: any, x: number, y: number, R: number, q: number, anchor: number, n: number, kk: number, a: number, c: any)
			if kk < 1 then return end
			local idx = (q * 2 + anchor) * n + (kk - 1)
			local u1, v1 = ((idx % 16) * 128 + 2) / 2048, ((idx // 16) * 128 + 2) / 2048
			RQ_C[1], RQ_C[2], RQ_C[3], RQ_C[4] = c[1], c[2], c[3], (c[4] or 1) * a
			RQ_UV[1], RQ_UV[2], RQ_UV[3], RQ_UV[4] = u1, v1, u1 + 124 / 2048, v1 + 124 / 2048
			Draw.image(pic, x, y, R, R, RQ_C, RQ_UV)
		end
		local function ring_quarter(pic: any, cx: number, cy: number, R: number, q: number, anchor: number, len: number, c: any)
			local n = GRING.steps
			local f = len * n
			local k = math.floor(f)
			local frac = f - k
			local x = (q == 2 or q == 3) and cx - R or cx
			local y = (q == 0 or q == 3) and cy - R or cy
			rq_cell(pic, x, y, R, q, anchor, n, math.min(k, n), 1, c)
			if frac > 0.01 and k < n then rq_cell(pic, x, y, R, q, anchor, n, k + 1, frac, c) end
		end
		local function ring_fits(f0: number, f1: number): boolean
			for q = 0, 3 do
				local qa = q * 0.25
				if f0 > qa + 1e-6 and f1 < qa + 0.25 - 1e-6 and f0 < qa + 0.25 and f1 > qa then return false end
			end
			return true
		end
		local function ring_arc(pic: any, cx: number, cy: number, R: number, f0: number, f1: number, c: any)
			for q = 0, 3 do
				local qa = q * 0.25
				local s, e = math.max(f0, qa), math.min(f1, qa + 0.25)
				if e - s > 1e-4 then
					ring_quarter(pic, cx, cy, R, q, (s <= qa + 1e-6) and 0 or 1, (e - s) * 4, c)
				end
			end
		end
		local function set_ready(dt: number): boolean
			local g = (vise :: any).gameui
			if GAUGE.set or not (g and g.texture_set) then return GAUGE.set end
			GAUGE.retry = GAUGE.retry - dt
			if GAUGE.retry > 0 then return false end
			local ok, ready = pcall(g.texture_set, GAME_HUD_SET)
			if ok and ready ~= nil then GAUGE.held = true end
			GAUGE.set = ok and ready == true
			if not GAUGE.set then GAUGE.retry = (ok and ready == false) and 0.0 or 1.0 end
			return GAUGE.set
		end
		local GLOW_PIC = { key = GAME_HUD_SET, name = "hud_i8d3" }
		local GLOW_PINK, KEY_RIM, KEY_FACE = { 255, 140, 200, 0.4 }, { 28, 28, 33, 1 }, { 249, 249, 249, 1 }
		local KEY_TEXT = { size = 14 / 0.7, face = "heavy", align = "center", capline = true, color = { 28, 28, 33, 1 } }
		local KEY_SIZE_OK, BTN_WH = false, {} :: { [string]: { number } }
		local function gauge(cx: number, cy: number, val: number, zc: number, inside: boolean, btn_name: string, key: string)
			local D = 104
			local T = D * 5 / 64
			local B = T * 0.8
			if inside and GAUGE.set then
				local gw = D * 1.45
				Draw.image(GLOW_PIC, cx - gw / 2, cy - gw / 2, gw, gw, GLOW_PINK)
			end
			local ri = D / 2 - 2 * B
			Draw.shape("circle", cx - ri, cy - ri, ri * 2, ri * 2, CENTRE)
			local th = T * 0.5
			local half = CFG.mg_zone / 2
			local z0, z1 = math.clamp(zc - half, 0, 1), math.clamp(zc + half, 0, 1)
			local v = math.clamp(val, 0, 1)
			if GRING.fill and GRING.zone and ring_fits(z0, z1) then
				local R = 60 * D / 104
				ring_arc(GRING.fill, cx, cy, R, 0, 1, TRACK)
				ring_arc(GRING.fill, cx, cy, R, 0, v, inside and PINK_FILL or FILL)
				ring_arc(GRING.zone, cx, cy, R, z0, z1, PINK)
			else
				local di = D - 2 * B
				Draw.shape("ring", cx - D / 2, cy - D / 2, D, D, TRACK)
				Draw.shape("ring", cx - di / 2, cy - di / 2, di, di, TRACK)
				arc(cx, cy, D / 2 - B, 0, v, 2 * B, inside and PINK_FILL or FILL, 0.35)
				arc(cx, cy, D / 2 + th / 2 + 1.5, z0, z1, th, PINK, 0.6)
			end
			local use_pad = MG.pad
			if use_pad == nil then use_pad = pad_on() end
			if use_pad and btn_name ~= "" then
				local bw, bh = 34, 20
				local wh = BTN_WH[btn_name]
				if wh then
					bw, bh = wh[1], wh[2]
				elseif Draw.button_size then
					local ok, w, h = pcall(Draw.button_size, btn_name, 30)
					if ok and type(w) == "number" and type(h) == "number" then
						bw, bh = w, h
						BTN_WH[btn_name] = { w, h }
					end
				end
				Draw.icon(btn_name, cx - bw / 2, cy - bh / 2, bw, bh, WHITE)
			else
				local k, cap = 30, 14
				Draw.round_rect(cx - k / 2, cy - k / 2, k, k, 5, KEY_RIM)
				Draw.round_rect(cx - k / 2 + 2, cy - k / 2 + 2, k - 4, k - 4, 4, KEY_FACE)
				if not KEY_SIZE_OK and Draw.cap_size then
					local ok, sz = pcall(Draw.cap_size, cap, "heavy")
					if ok and type(sz) == "number" then KEY_TEXT.size, KEY_SIZE_OK = sz, true end
				end
				Draw.text(key, cx, cy - cap / 2, KEY_TEXT)
			end
		end
		UI.hud(function(dt: number)
			dt = dt or 0
			if ACQ.t <= 0 then return end
			if UI.busy and UI.busy() then return end
			ACQ.t = math.max(0, ACQ.t - dt)
			set_ready(dt)
			ring_ready(dt)
			local age = ACQ.len - ACQ.t
			local a_in = math.clamp(age / math.max(0.01, CFG.fade_in_seconds), 0, 1)
			local a_out = math.clamp(ACQ.t / math.max(0.01, CFG.fade_out_seconds), 0, 1)
			local fade = math.min(a_in, a_out)
			local function fa(c: any, m: number?): any return { c[1], c[2], c[3], (c[4] or 1) * fade * (m or 1) } end
			local k = math.clamp(age / 0.4, 0, 1)
			local scale = k < 0.6 and (0.7 + 0.38 * (k / 0.6)) or (1.08 - 0.08 * ((k - 0.6) / 0.4))
			local sweep = math.clamp((age - 0.1) / 0.5, 0, 1)
			sweep = 1 - (1 - sweep) * (1 - sweep)
			local cx, cy = Draw.width() / 2, Draw.height() / 2
			local D = 112 * scale
			local B = D * 5 / 64 * 0.8
			if GAUGE.set then
				local ga = 0.25 + 0.45 * math.clamp(1 - math.abs(age - 0.6) / 0.6, 0, 1)
				local gw = D * 1.7
				Draw.image({ key = GAME_HUD_SET, name = "hud_i8d3" }, cx - gw / 2, cy - gw / 2, gw, gw, fa({ 255, 140, 200, ga }))
			end
			local ri = D / 2 - 2 * B
			Draw.shape("circle", cx - ri, cy - ri, ri * 2, ri * 2, fa({ 10, 10, 14, 0.75 }))
			if GRING.fill then
				local R = 60 * D / 104
				ring_arc(GRING.fill, cx, cy, R, 0, 1, fa(TRACK))
				if sweep > 0 then ring_arc(GRING.fill, cx, cy, R, 0, sweep, fa(PINK_FILL)) end
			else
				Draw.shape("ring", cx - D / 2, cy - D / 2, D, D, fa(PINK_FILL))
			end
			if GRING.drill then
				local ds = D * 0.5
				Draw.image(GRING.drill, cx - ds / 2, cy - ds / 2, ds, ds, fa(WHITE))
			end
			local ty = cy + 112 / 2 + 24
			local cap = 20
			local size = Draw.cap_size and Draw.cap_size(cap, "condensed") or cap / 0.7
			local o = { size = size, face = "condensed", align = "center", capline = true, tracking = 1.4, color = fa(WHITE) }
			local sh = table.clone(o)
			sh.color = fa({ 0, 0, 0, 0.55 })
			Draw.text(ACQ.title, cx + 1.5, ty + 1.5, sh)
			Draw.text(ACQ.title, cx, ty, o)
			local cap2 = 13
			local size2 = Draw.cap_size and Draw.cap_size(cap2, "heavy") or cap2 / 0.7
			local o2 = { size = size2, face = "heavy", align = "center", capline = true, tracking = 1.0, color = fa(PINK) }
			local sh2 = table.clone(o2)
			sh2.color = fa({ 0, 0, 0, 0.55 })
			Draw.text(ACQ.sub, cx + 1.2, ty + cap + 12 + 1.2, sh2)
			Draw.text(ACQ.sub, cx, ty + cap + 12, o2)
		end)
		UI.hud(function(dt: number)
			local M = ACQ.m
			if M.t <= 0 or ACQ.t > 0 then return end
			if UI.busy and UI.busy() then return end
			M.t = math.max(0, M.t - (dt or 0))
			local age = M.len - M.t
			local fade = math.min(math.clamp(age / math.max(0.01, CFG.fade_in_seconds), 0, 1), math.clamp(M.t / math.max(0.01, CFG.fade_out_seconds), 0, 1))
			local function fa(c: any): any return { c[1], c[2], c[3], (c[4] or 1) * fade } end
			local cx, ty = Draw.width() / 2, 1080 * 0.76
			local cap = 22
			local size = Draw.cap_size and Draw.cap_size(cap, "condensed") or cap / 0.7
			local o = { size = size, face = "condensed", align = "center", capline = true, tracking = 1.4, color = fa(WHITE) }
			local sh = table.clone(o)
			sh.color = fa({ 0, 0, 0, 0.55 })
			Draw.text(M.title, cx + 1.5, ty + 1.5, sh)
			Draw.text(M.title, cx, ty, o)
			local lw = 46
			Draw.rect(cx - lw / 2, ty + cap + 10, lw, 3, fa(M.warn and { 226, 52, 52, 1 } or PINK))
			if M.sub ~= "" then
				local cap2 = 13
				local size2 = Draw.cap_size and Draw.cap_size(cap2, "heavy") or cap2 / 0.7
				local o2 = { size = size2, face = "heavy", align = "center", capline = true, tracking = 1.0,
					color = fa({ 235, 235, 240, 0.92 }) }
				local sh2 = table.clone(o2)
				sh2.color = fa({ 0, 0, 0, 0.55 })
				local lines, line = {}, ""
				for word in string.gmatch(M.sub, "%S+") do
					if line ~= "" and #line + #word + 1 > 64 then
						table.insert(lines, line)
						line = word
					else
						line = line == "" and word or (line .. " " .. word)
					end
				end
				table.insert(lines, line)
				for i, l in ipairs(lines) do
					local ly = ty + cap + 26 + (i - 1) * (cap2 + 9)
					Draw.text(l, cx + 1.2, ly + 1.2, sh2)
					Draw.text(l, cx, ly, o2)
				end
			end
		end)
		local STEPS = { "INITIALIZING...", "DEVICE CONNECTED", "DISABLING THE VAULT ALARM" }
		local HEX = "0123456789ABCDEF"
		local SHADOW = { 0, 0, 0, 0.55 }
		local SH_O, SH_C = {} :: any, { 0, 0, 0, 1 }
		local function shadowed(text: string, x: number, y: number, o: any)
			table.clear(SH_O)
			for k2, v2 in o do SH_O[k2] = v2 end
			SH_C[4] = SHADOW[4] * ((o.color and o.color[4]) or 1)
			SH_O.color = SH_C
			Draw.text(text, x + 1.5, y + 1.5, SH_O)
			Draw.text(text, x, y, o)
		end
		UI.hud(function(dt: number)
			dt = dt or 0
			local shown = SLOW.ease("hack", HACK.on or HACK.done > 0, dt)
			if not (HACK.on or HACK.done > 0) then return end
			if UI.busy and UI.busy() then return end
			if HACK.done > 0 then HACK.done = math.max(0, HACK.done - dt) end
			set_ready(dt)
			ring_ready(dt)
			local fin = not HACK.on
			local t = fin and 1 or math.clamp(HACK.t, 0, 1)
			local fade = fin and math.min(shown, math.clamp(HACK.done / math.max(0.01, CFG.fade_out_seconds), 0, 1)) or shown
			local function fa(c: any, m: number?): any return { c[1], c[2], c[3], (c[4] or 1) * fade * (m or 1) } end
			HACK.code_t -= dt
			if HACK.code_t <= 0 then
				local b = {}
				for k = 1, 20 do
					local r = math.random(1, 16)
					b[k] = string.sub(HEX, r, r) .. ((k % 4 == 0) and " " or "")
				end
				HACK.code_t, HACK.code = 0.06, table.concat(b)
			end
			local cx, cy = Draw.width() / 2, Draw.height() / 2
			local D = 104
			local T = D * 5 / 64
			local B = T * 0.8
			if GAUGE.set then
				local ga = fin and (0.25 + 0.5 * fade) or (0.12 + 0.1 * math.sin(t * 40))
				local gw = D * 1.5
				Draw.image({ key = GAME_HUD_SET, name = "hud_i8d3" }, cx - gw / 2, cy - gw / 2, gw, gw, fa({ 255, 140, 200, ga }))
			end
			local ri = D / 2 - 2 * B
			Draw.shape("circle", cx - ri, cy - ri, ri * 2, ri * 2, fa(CENTRE))
			if GRING.fill then
				local R = 60 * D / 104
				ring_arc(GRING.fill, cx, cy, R, 0, 1, fa(TRACK))
				ring_arc(GRING.fill, cx, cy, R, 0, t, fa(PINK_FILL))
			else
				Draw.shape("ring", cx - D / 2, cy - D / 2, D, D, fa(TRACK))
				arc(cx, cy, D / 2 - B, 0, t, 2 * B, fa(PINK_FILL), 0.35)
			end
			if fin then
				Draw.shape("check", cx - 13, cy - 13, 26, 26, fa(WHITE))
			else
				local cap = 16
				local size = Draw.cap_size and Draw.cap_size(cap, "heavy") or cap / 0.7
				Draw.text(string.format("%d%%", math.floor(t * 100)), cx, cy - cap / 2,
					{ size = size, face = "heavy", align = "center", capline = true, color = fa(WHITE) })
			end
			local step = fin and "" or STEPS[math.min(3, math.floor(t * 3) + 1)]
			local ty = cy + D / 2 + 22
			local cap = 17
			local size = Draw.cap_size and Draw.cap_size(cap, "condensed") or cap / 0.7
			shadowed(step, cx, ty, { size = size, face = "condensed", align = "center", capline = true, tracking = 1.2,
				color = fin and fa(PINK) or fa(WHITE) })
			if not fin then
				local csz = Draw.cap_size and Draw.cap_size(9, "plain") or 13
				shadowed(HACK.code, cx, ty + cap + 12, { size = csz, align = "center", capline = true, tracking = 1.5,
					color = fa({ 220, 220, 230, 0.55 }) })
			end
		end)
		local DG = {
			l = { size = 15, face = "condensed", capline = true, tracking = 1.2, color = WHITE },
			r = { size = 15, face = "condensed", capline = true, tracking = 1.2, align = "right", color = WHITE },
			pct = -1, pct_s = "0%",
			bar = { 60, 58, 66, 0.85 }, jam = { 150, 60, 100, 1 },
			hints = { { "ZED_Bank_stop", TEXT.drill_stop_hint } },
			cool = { 236, 236, 240, 1 }, warm = { 255, 150, 60, 1 }, hot = { 240, 40, 30, 1 },
			mixed = { 0, 0, 0, 1 }, glow = { 0, 0, 0, 1 },
			heat_bg = { 44, 44, 52, 0.75 }, heat_fg = { 240, 110, 60, 1 },
			mix = nil :: any,
		}
		DG.mix = function(a: any, b: any, f: number): any
			local m = DG.mixed
			m[1], m[2], m[3], m[4] = a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f, 1
			return m
		end
		local DRILL_CODE = { t = 0.0, value = "" }
		UI.hud(function(dt: number)
			dt = dt or 0
			if (SLOW.hold_t or 0) > 0 then SLOW.hold_t = math.max(0, SLOW.hold_t - dt) end
			local active = (SLOW.hold_t or 0) > 0 and S.mode == "drilling" and not CFG.drill_minigame
			local shown = SLOW.ease("drillbar", active, dt)
			if shown <= 0 or (UI.busy and UI.busy()) then return end
			set_ready(dt)
			ring_ready(dt)
			local p = math.clamp(S.progress, 0, 1)
			local cx, cy = Draw.width() / 2, Draw.height() / 2
			local D, T = 104, 104 * 5 / 64
			local B = T * 0.8
			local fin = p >= 1
			local fade = shown
			local function fa(c: any, m: number?): any
				return { c[1], c[2], c[3], (c[4] or 1) * fade * (m or 1) }
			end
			if GAUGE.set then
				local ga = 0.12 + 0.1 * math.sin(p * 40)
				local gw = D * 1.5
				Draw.image({ key = GAME_HUD_SET, name = "hud_i8d3" }, cx - gw / 2, cy - gw / 2, gw, gw, fa({ 255, 140, 200, ga }))
			end
			local ri = D / 2 - 2 * B
			Draw.shape("circle", cx - ri, cy - ri, ri * 2, ri * 2, fa(CENTRE))
			if GRING.fill then
				local R = 60 * D / 104
				ring_arc(GRING.fill, cx, cy, R, 0, 1, fa(TRACK))
				ring_arc(GRING.fill, cx, cy, R, 0, p, fa(PINK_FILL))
			else
				Draw.shape("ring", cx - D / 2, cy - D / 2, D, D, fa(TRACK))
				arc(cx, cy, D / 2 - B, 0, p, 2 * B, fa(PINK_FILL), 0.35)
			end
			if fin then
				Draw.shape("check", cx - 13, cy - 13, 26, 26, fa(WHITE))
			else
				local cap = 16
				local size = Draw.cap_size and Draw.cap_size(cap, "heavy") or cap / 0.7
				shadowed(string.format("%d%%", math.floor(p * 100)), cx, cy - cap / 2,
					{ size = size, face = "heavy", align = "center", capline = true, color = fa(WHITE) })
			end
			local step = fin and "VAULT ACCESS GRANTED" or (SLOW.hold_paused and "HOLD TO RESUME DRILLING" or
				(p < 0.02 and "INITIALIZING DRILL..." or (p < 0.35 and "DEVICE CONNECTED" or
				(p < 0.75 and "BYPASSING VAULT LOCK" or "DISABLING LOCK MECHANISM"))))
			local ty, cap = cy + D / 2 + 22, 17
			local size = Draw.cap_size and Draw.cap_size(cap, "condensed") or cap / 0.7
			shadowed(step, cx, ty, { size = size, face = "condensed", align = "center", capline = true,
				tracking = 1.2, color = fin and fa(PINK) or fa(WHITE) })
			if not fin then
				DRILL_CODE.t -= dt
				if DRILL_CODE.t <= 0 then
					local b = {}
					for k = 1, 20 do
						local n = math.random(1, 16)
						b[k] = string.sub(HEX, n, n) .. ((k % 4 == 0) and " " or "")
					end
					DRILL_CODE.value, DRILL_CODE.t = table.concat(b), 0.06
				end
				local csz = Draw.cap_size and Draw.cap_size(9, "plain") or 13
				shadowed(DRILL_CODE.value, cx, ty + cap + 12, { size = csz, align = "center",
					capline = true, tracking = 1.5, color = fa({ 220, 220, 230, 0.55 }) })
			end
		end)
		UI.hud(function(dt: number)
			local on = S.mode == "drilling" and CFG.drill_minigame and CFG.native_gauges
			if not on then
				if GAUGE.held and not (HACK.on or HACK.done > 0 or ACQ.t > 0) then
					local g = (vise :: any).gameui
					if g and g.texture_set_release then pcall(g.texture_set_release, GAME_HUD_SET) end
					GAUGE.held, GAUGE.set = false, false
				end
				return
			end
			if UI.busy and UI.busy() then return end
			set_ready(dt or 0)
			ring_ready(dt or 0)
			local cx, cy = Draw.width() / 2, 1080 * 0.64
			do
				local bw, by = 300, cy - 104
				local p = math.clamp(S.progress, 0, 1)
				local cap = 15
				local size = Draw.cap_size and Draw.cap_size(cap, "condensed") or cap / 0.7
				local jam = MG.jam > 0
				DG.l.size, DG.l.color, DG.r.size = size, jam and PINK or WHITE, size
				local pct = math.floor(p * 100)
				if pct ~= DG.pct then DG.pct, DG.pct_s = pct, string.format("%d%%", pct) end
				shadowed(jam and "DRILL JAMMED" or "DRILLING", cx - bw / 2, by - cap - 10, DG.l)
				shadowed(DG.pct_s, cx + bw / 2, by - cap - 10, DG.r)
				Draw.rect(cx - bw / 2, by, bw, 5, DG.bar)
				if p > 0 then Draw.rect(cx - bw / 2, by, bw * p, 5, jam and DG.jam or PINK) end
				if not GAUGE.bound or SLOW.rebind then
					GAUGE.bound, SLOW.rebind = true, false
					pcall(UI.input.bind, "ZED_Bank_stop", { CFG.key_stop }, { CFG.pad_stop }, CFG.key_stop, CFG.pad_stop)
				end
				pcall(UI.hints, DG.hints)
			end
			local usep = MG.pad
			if usep == nil then usep = pad_on() end
			local gl, gr = SLOW.GLYPH[CFG.pad_ring_left], SLOW.GLYPH[CFG.pad_ring_right]
			gauge(cx - 78, cy, MG.a, MG.za, MG.ina, gl or "", (usep and not gl) and CFG.pad_ring_left or CFG.key_ring_left)
			gauge(cx + 78, cy, MG.b, MG.zb, MG.inb, gr or "", (usep and not gr) and CFG.pad_ring_right or CFG.key_ring_right)
			local heat = math.clamp(MG.heat, 0, 1)
			if GRING.drill then
				GRING.t = GRING.t + (dt or 0)
				local COOL, WARM, HOT = DG.cool, DG.warm, DG.hot
				local col = heat < 0.5 and DG.mix(COOL, WARM, heat / 0.5) or DG.mix(WARM, HOT, (heat - 0.5) / 0.5)
				local glow = 0.0
				if MG.jam > 0 then
					col = HOT
					glow = (math.floor(GRING.t * 4) % 2 == 0) and 0.8 or 0.25
				elseif heat > 0.4 then
					local speed = 2 + heat * 8
					glow = (heat - 0.4) / 0.6 * (0.55 + 0.35 * math.sin(GRING.t * speed))
				end
				local ds, dy = 50, cy + 72
				if glow > 0.02 and GAUGE.set then
					local gw = ds * 1.9
					local gc = DG.glow
					gc[1], gc[2], gc[3], gc[4] = col[1], col[2] * 0.8, col[3] * 0.6, glow
					Draw.image(GLOW_PIC, cx - gw / 2, dy - gw / 2, gw, gw, gc)
				end
				Draw.image(GRING.drill, cx - ds / 2, dy - ds / 2, ds, ds, col)
			else
				local hw, hy = 240, cy + 80
				Draw.rect(cx - hw / 2, hy, hw, 8, DG.heat_bg)
				Draw.rect(cx - hw / 2, hy, hw * heat, 8, MG.jam > 0 and PINK or DG.heat_fg)
			end
		end)
	end)
end

local function stop_drilling(ped, reason: string, graceful: boolean?): ()
	snd_stop()
	local exit = graceful == true and ped ~= nil and ANIM_STATE.playing
	stop_drill_anim(ped, exit and "cancel")
	if exit then
		nat(N.STOP_ANIM_TASK, ped, j32(DRILL_DICT), j32(DRILL_EXIT), ANIM_BLEND)
	end
	if ped then
		nat(N.CLEAR_TASKS, ped, false, false)
	end
	S.mode = "idle"
	S.vault = nil
	if reason ~= "" then
		local why = string.match(reason, " %- (.+)%.?$")
		ACQ.tell(TEXT.drill_stopped, why and string.gsub(why, "%.$", "") or nil, false, reason)
	end
end

local function open_vault(ped, vi: number): ()
	local v = VAULTS[vi]
	snd_stop()
	stop_drill_anim(ped, true)
	if CFG.drill_anim then
		nat(N.STOP_ANIM_TASK, ped, j32(DRILL_DICT), j32(DRILL_EXIT), ANIM_BLEND)
	else
		nat(N.CLEAR_TASKS, ped, false, false)
	end
	SLOW.paid_vaults = SLOW.paid_vaults or {}
	if CFG.kit_required and not SLOW.paid_vaults[tostring(vi)] then
		KIT.charges = math.max(0, KIT.charges - 1)
	end
	SLOW.paid_vaults[tostring(vi)] = nil
	SLOW.paid = nil
	S.vault_progress[vi] = nil
	save_kit()
	local _now = (os and os.time and os.time()) or (os and os.clock and math.floor(os.clock())) or math.floor(SLOW.t or 0)
	SLOW.cooldown[tostring(vi)] = _now + CFG.robbery_cooldown_seconds
	pcall(vise.storage.set, "cooldown", SLOW.cooldown)
	if not S.alarm_off[vi] and not SLOW.heist.rung[vi] then
		-- Opening an armed vault starts the alarm/countdown only. Wanted stars
		-- are granted exclusively by the active red-zone entry handler below.
		ACQ.tell(TEXT.vault_open, TEXT.vault_alarm, true, TEXT.vault_alarm_long)
	else
		ACQ.tell(TEXT.vault_open, TEXT.vault_silent, false, TEXT.vault_silent_long)
	end
	S.robbed[vi] = true
	S.pending_open = vi
	S.mode = "idle"
	S.vault = nil
	S.progress = 0.0
end

local RACK_KEYS = { "0x1D76C3A09945F3A7" }

local function in_area(area: any, x: number, y: number, z: number): boolean
	local n = #area
	local lo, hi = math.huge, -math.huge
	for i = 1, n do lo, hi = math.min(lo, area[i].z), math.max(hi, area[i].z) end
	if z < lo - 1.5 or z > hi + 6.0 then return false end
	local inside = false
	local j = n
	for i = 1, n do
		local a, b = area[i], area[j]
		if (a.y > y) ~= (b.y > y) and x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x then inside = not inside end
		j = i
	end
	return inside
end

local INB = { vi = 0, n = 0, inside = false, door_int = {} :: { [number]: number } }

local D_HD2 = "ambient@iteminteraction@inspection@misc@harddrive@righthand@female@2h"
N.ANIM_TIME = { "0x61D7758C9D8ADFC7", "h,u32,u32->f32" }
local function anim_once(ped, dict: string, clip: string, at: number?, fn: (() -> ())?, cut: boolean?, blend: number?): (boolean, number)
	local dh, ch = j32(dict), j32(clip)
	nat(N.REQ_ANIM_DICT, dh)
	for _ = 1, 120 do
		if nat(N.ANIM_DICT_LOADED, dh) == true then break end
		vise.wait(0)
	end
	local params = anim_params(dh, ch, { name = "once", dur = -1, flags = 0 })
	if blend then
		buffer.writef32(params, 0x20, blend)
		buffer.writef32(params, 0x50, blend)
	end
	nat(N.PLAY_SCRIPTED_ANIM, ped, params)
	local n, seen, done = 0, false, fn == nil
	for f = 1, 480 do
		vise.wait(0)
		if ANIM_STATE.each then ANIM_STATE.each() end
		local on = nat(N.IS_PLAYING_ANIM, ped, dh, ch, 3) == true
		if on then
			seen = true
			n = f
			if not done then
				local ph = nat(N.ANIM_TIME, ped, dh, ch)
				if type(ph) == "number" and ph >= (at or 0.5) then
					done = true
					log_(string.format("anim: %s phase %.2f at frame %d", clip, ph, f))
					pcall(fn :: any)
					if cut then return true, f end
				end
			end
		elseif seen or f > 20 then break end
	end
	if not done and fn then pcall(fn) end
	return seen, n
end
N.PED_BONE = { "0x41A551CEC0BD72F7", "h,i32->i32" }
N.BONE_BY_NAME = { "0x3893EDB145357016", "h,u32->i32" }
N.ATTACH = { "0x54F86920946442C7", "h,h,i32,v3,v3,b,b,b,b,i32->" }
local HAND = { ent = nil :: any, bone = -1, grab = false :: any, mode = "carry",
	fits = {
		carry = { x = -0.10, y = 0.0, z = 0.35, rx = -75, ry = -15, rz = 30 },
		look = { x = 0.12, y = 0.02, z = -0.05, rx = -90, ry = -60, rz = 30 },
	} :: any, fit = nil :: any }
HAND.fit = HAND.fits.carry
local function hand_bone(ped): number
	local tries = {
		{ "GET_PED_BONE_INDEX 28422 (PH_R_Hand)", function() return nat(N.PED_BONE, ped, 28422) end },
		{ "GET_PED_BONE_INDEX 57005 (SKEL_R_Hand)", function() return nat(N.PED_BONE, ped, 57005) end },
		{ "BY_NAME PH_R_Hand", function() return nat(N.BONE_BY_NAME, ped, vise.joaat("PH_R_Hand")) end },
		{ "BY_NAME SKEL_R_Hand", function() return nat(N.BONE_BY_NAME, ped, vise.joaat("SKEL_R_Hand")) end },
	}
	local pick = -1
	for _, t in ipairs(tries) do
		local ok, b = pcall(t[2])
		log_(string.format("hand drill: %s -> %s", t[1], tostring(ok and b or "error")))
		if pick < 1 and ok and type(b) == "number" and b > 0 then pick = b end
	end
	return pick
end
local function hand_attach(ped): ()
	if not HAND.ent or HAND.bone < 1 then return end
	local f = HAND.fit
	if HAND.custom then -- COUNTER.hold_take / hold_put, in degrees; the native takes radians
		local m = HAND.custom
		nat(N.ATTACH, HAND.ent, ped, HAND.bone, m.x, m.y, m.z, math.rad(m.rx), math.rad(m.ry), math.rad(m.rz), false, false, false, true, 2)
		return
	end
	nat(N.ATTACH, HAND.ent, ped, HAND.bone, f.x, f.y, f.z, f.rx, f.ry, f.rz, false, false, false, true, 2)
end
local function hand_use(mode: string, ped): ()
	HAND.mode = mode
	HAND.fit = HAND.fits[mode]
	hand_attach(ped)
end
local function hand_remove(): ()
	local h = HAND.ent
	HAND.ent = nil
	if h and vise.native.handle_valid(h) and nat(N.ENTITY_EXISTS, h) == true then
		nat(N.DELETE_OBJECT, buffer.fromstring(h))
	end
end
local COUNTER = { ent = nil :: any, kit = false, retry = 0.0, base = nil :: any,
	fit = { fwd = 0.57, side = -0.04, up = -0.13, yaw = 75, pitch = -270, roll = 0 } }
local PICK_SPOT: any = { x = -1220.5557, y = 84.1378, z = 1.0563, h = 3.3055 }
local function pickup_snap(ped): ()
	if not PICK_SPOT then return end
	nat(N.SET_COORDS, ped, PICK_SPOT.x, PICK_SPOT.y, PICK_SPOT.z, false, false, false, 0.0)
	nat(N.SET_ENTITY_HEADING, ped, PICK_SPOT.h)
end
local function counter_remove(): ()
	local h = COUNTER.ent
	COUNTER.ent = nil
	COUNTER.kit = false
	if h and vise.native.handle_valid(h) and nat(N.ENTITY_EXISTS, h) == true then
		nat(N.DELETE_OBJECT, buffer.fromstring(h))
	end
end
local function counter_pose(ped): ()
	local h = COUNTER.ent
	if not h then return end
	local x, y, z = nat(N.GET_ENTITY_COORDS, ped, true)
	local hd = nat(N.GET_ENTITY_HEADING, ped) or 0.0
	if type(x) ~= "number" then return end
	if COUNTER.base == nil then COUNTER.base = PICK_SPOT or { x = x, y = y, z = z, h = hd } end
	local b = COUNTER.base
	local f = COUNTER.fit
	local fx, fy = -math.sin(b.h), math.cos(b.h)
	local rx, ry = math.cos(b.h), math.sin(b.h)
	nat(N.SET_COORDS, h, b.x + fx * f.fwd + rx * f.side, b.y + fy * f.fwd + ry * f.side, b.z + f.up, false, false, false, 0.0)
	nat(N.SET_ROT, h, math.rad(f.pitch), math.rad(f.roll), b.h + math.rad(f.yaw), 2, false)
end
local function drills_sweep(x: number, y: number, z: number, r: number): number
	local n = 0
	for _ = 1, 10 do
		local h = nat(N.CLOSEST_OBJ, x, y, z, r, DRILL_PROP_KEY, "0x0000000000000000", false)
			or nat(N.CLOSEST_OBJ, x, y, z, r, DRILL_PROP_KEY, "0x0000000000000000", true)
		if not (h and vise.native.handle_valid(h) and nat(N.ENTITY_EXISTS, h) == true) then break end
		nat(N.DELETE_OBJECT, buffer.fromstring(h))
		n += 1
		vise.wait(0)
	end
	if n > 0 then log_(string.format("pickup: removed %d leftover drill(s)", n)) end
	return n
end
local T_ENTER = "ambient@scenarios@carry@pickup@hammer@counter@male_a@average@stand_enter"
local T_BASE = "ambient@scenarios@carry@pickup@hammer@counter@male_a@average@base"
local T_EXIT = "ambient@scenarios@carry@pickup@hammer@counter@male_a@average@stand_exit_withprop"
local TOOL = { side = "enter_back_rf", grab_at = 0.40, lift_fit = "look", cut = false }
COUNTER.spawn = function(ped): boolean
	local p = PICK_SPOT
	if not p then return false end
	drills_sweep(p.x, p.y, p.z + 0.5, 4.0)
	nat(N.REQ_MODEL, DRILL_PROP_KEY, false)
	for _ = 1, 120 do
		if nat(N.MODEL_LOADED, DRILL_PROP_KEY) == true then break end
		vise.wait(0)
	end
	local r = nat(N.CREATE_OBJECT, DRILL_PROP_KEY, p.x, p.y, p.z + 1.0, false)
	if r ~= 1 then
		COUNTER.fails = (COUNTER.fails or 0) + 1
		if COUNTER.fails == 1 or COUNTER.fails % 20 == 0 then
			log_(string.format("pickup: VISE refused the counter drill spawn (%s), try %d", tostring(r), COUNTER.fails))
		end
		return false
	end
	for _ = 1, 180 do
		vise.wait(0)
		local h = nat(N.CLOSEST_OBJ, p.x, p.y, p.z + 1.0, 1.5, DRILL_PROP_KEY, "0x0000000000000000", true)
			or nat(N.CLOSEST_OBJ, p.x, p.y, p.z + 1.0, 1.5, DRILL_PROP_KEY, "0x0000000000000000", false)
		if h and vise.native.handle_valid(h) then
			COUNTER.ent = h
			COUNTER.kit = true
			COUNTER.base = p
			nat(N.SET_COLLISION, h, false, false, false)
			nat(N.FREEZE, h, true)
			counter_pose(ped)
			log_("pickup: the drill is on Yasmani's counter")
			return true
		end
	end
	log_("pickup: counter drill not found after the spawn")
	return false
end
-- COUNTER.walk_up, .reverse_take and .pace
do
	local ok, err = pcall(function()
		require("ZED_Bank_runtime_pickup")(COUNTER, {
			CFG = CFG, N = N, nat = nat, j32 = j32, log_ = log_, dist = dist, HAND = HAND, PICK_SPOT = PICK_SPOT,
			D_HD2 = D_HD2, ANIM_STATE = ANIM_STATE, anim_params = anim_params, hand_attach = hand_attach,
		})
	end)
	if not ok then
		log_("pickup: scripts\\lib\\ZED_Bank_runtime_pickup.luau is missing or broken: " .. tostring(err))
	end
end
COUNTER.pickup = function(ped): any
	if not COUNTER.ent then return false end
	if CFG.kit_pickup_simple ~= false then
		-- simple pickup: Lucia walks up, takes the drill off the counter and puts it away; no inspecting or flipping.
		if not COUNTER.walk_up then return false end -- ZED_Bank_runtime_pickup.luau is missing
		HAND.custom = COUNTER.hold_take
		HAND.bone = hand_bone(ped)
		local function take()
			local h = COUNTER.ent
			COUNTER.ent = nil
			COUNTER.kit = false
			if h then
				nat(N.FREEZE, h, false)
				HAND.ent = h
				hand_use("look", ped)
			end
		end
		-- the clips are made for this spot, else her hand misses the drill
		if not COUNTER.walk_up(ped) then return "retry" end
		if not (CFG.kit_pickup_reverse ~= false and COUNTER.reverse_take(ped, take)) then
			for _, d in ipairs({ T_ENTER, T_BASE, T_EXIT }) do nat(N.REQ_ANIM_DICT, j32(d)) end
			for _ = 1, 240 do
				if nat(N.ANIM_DICT_LOADED, j32(T_ENTER)) == true and nat(N.ANIM_DICT_LOADED, j32(T_BASE)) == true
					and nat(N.ANIM_DICT_LOADED, j32(T_EXIT)) == true then break end
				vise.wait(0)
			end
			for _, st in ipairs({ { T_ENTER, TOOL.side }, { T_BASE, "base" }, { T_EXIT, "exit_front", TOOL.grab_at, take } }) do
				local ok, frames = anim_once(ped, st[1], st[2], st[3], st[4])
				log_(string.format("pickup: %s played=%s, ~%d frames", st[2], tostring(ok), frames))
			end
		end
		if not HAND.ent then take() end
		yas_say(TEXT.yas_careful)
		local px, py, pz = nat(N.GET_ENTITY_COORDS, ped, true)
		if type(px) == "number" and type(vise.audio) == "table" then
			pcall(vise.audio.play_at, "ZED_Bank_sounds/drill_start.wav", px, py, pz + 1.0, { near = 2, far = 20, volume = 0.8 })
		end
		-- Lucia and the drill together: the put-away clip, the drill leaves her hand halfway through (into the bag)
		nat(N.REQ_ANIM_DICT, j32(D_HD2))
		for _ = 1, 240 do
			if nat(N.ANIM_DICT_LOADED, j32(D_HD2)) == true then break end
			vise.wait(0)
		end
		COUNTER.switch_to_put(ped)
		local ok, frames = anim_once(ped, D_HD2, "putaway", 0.5, function() hand_remove() end, false, CFG.kit_pickup_blend or 0.5)
		ANIM_STATE.each = nil
		log_(string.format("pickup: putaway played=%s, ~%d frames", tostring(ok), frames))
		hand_remove()
		log_("pickup: the drill went into the bag (simple pickup)")
		return true
	end
	pickup_snap(ped)
	HAND.bone = hand_bone(ped)
	local function grab()
		local h = COUNTER.ent
		COUNTER.ent = nil
		COUNTER.kit = false
		if h then
			nat(N.FREEZE, h, false)
			HAND.ent = h
			hand_use(TOOL.lift_fit, ped)
		end
	end
	do
		local dicts = { T_ENTER, T_BASE, T_EXIT, D_HD2 }
		for _, d in ipairs(dicts) do nat(N.REQ_ANIM_DICT, j32(d)) end
		for _ = 1, 240 do
			local all = true
			for _, d in ipairs(dicts) do
				if nat(N.ANIM_DICT_LOADED, j32(d)) ~= true then all = false end
			end
			if all then break end
			vise.wait(0)
		end
	end
	yas_say(TEXT.yas_careful)
	local steps = TOOL.grab_at < 0
		and { { T_ENTER, TOOL.side }, { T_BASE, "base", 0.95, grab }, { T_EXIT, "exit_front" } }
		or { { T_ENTER, TOOL.side }, { T_BASE, "base" }, { T_EXIT, "exit_front", TOOL.grab_at, grab, TOOL.cut } }
	for _, st in ipairs(steps) do
		local ok, frames = anim_once(ped, st[1], st[2], st[3], st[4], st[5])
		log_(string.format("pickup: %s played=%s, ~%d frames", st[2], tostring(ok), frames))
	end
	if not HAND.ent then grab() end
	hand_use("look", ped)
	local function rev()
		local px, py, pz = nat(N.GET_ENTITY_COORDS, ped, true)
		if type(px) == "number" and type(vise.audio) == "table" then
			pcall(vise.audio.play_at, "ZED_Bank_sounds/drill_start.wav", px, py, pz + 1.0, { near = 2, far = 20, volume = 0.8 })
		end
	end
	for _, st in ipairs({ { D_HD2, "base" }, { D_HD2, "flip_to_back", 0.3, rev }, { D_HD2, "flipped_base" }, { D_HD2, "flip_to_front" } }) do
		local ok, frames = anim_once(ped, st[1], st[2], st[3], st[4])
		log_(string.format("pickup: look %s played=%s, ~%d frames", st[2], tostring(ok), frames))
		if not ok then break end
	end
	hand_use("look", ped)
	anim_once(ped, D_HD2, "putaway", 0.5, function() hand_remove() end)
	hand_remove()
	return true
end

local MAP = { grab = false, page = "main", on = false, sel = 1, fire = nil :: string?, status = {} :: { string }, bank = "" }

local SCAN_ACC = 0.0
-- the VAULT box starts at the vault's door spot and runs into the vault (the way the door spot faces)
function SLOW.in_box(v, x: number, y: number, z: number): boolean
	local h = type(v.door.h) == "number" and v.door.h or 0
	local bx, by, bz = SLOW.center(v, "box")
	local dx, dy = x - bx, y - by
	local fwd = -dx * math.sin(h) + dy * math.cos(h)
	local side = dx * math.cos(h) + dy * math.sin(h)
	return fwd >= CFG.protect_start and fwd <= CFG.protect_start + CFG.protect_depth
		and math.abs(side - CFG.protect_side) <= CFG.protect_width / 2 and math.abs(z - bz) <= 2.0
end

local GUARD = { on = false, t = 0.0, n = 0, hold = false, max = 5 }
N.SET_MAX_WANTED = { "0x11DC91E6D75B42D3", "i32->" }
N.GET_MAX_WANTED = { "0x1D4867B52FB3052E", "->i32" }

local function in_bank_interior(vi: number, v, x: number, y: number, z: number): boolean
	if v.area and #v.area >= 3 then
		return in_area(v.area, x, y, z) or dist(x, y, z, v.door.x, v.door.y, v.door.z) <= 4.0
	end
	INB.n = INB.n + 1
	if INB.vi == vi and INB.n % 30 ~= 0 then return INB.inside end
	INB.vi = vi
	local di = INB.door_int[vi]
	if di == nil then
		di = nat(N.INTERIOR_AT, v.door.x, v.door.y, v.door.z)
		di = type(di) == "number" and di or 0
		INB.door_int[vi] = di
	end
	if di ~= 0 then
		local pi = nat(N.INTERIOR_AT, x, y, z)
		INB.inside = pi == di
	else
		INB.inside = dist(x, y, z, v.door.x, v.door.y, v.door.z) <= 20.0
	end
	return INB.inside
end

-- XYZ of a boundary's centre: its location plus the offset set in the menu (v.off)
function SLOW.center(v, key: string): (number, number, number)
	local base = (key == "pc" and v.pc) or v.door
	local o = v.off and v.off[key]
	return base.x + (o and o.x or 0), base.y + (o and o.y or 0), base.z + (o and o.z or 0)
end
function SLOW.spot(v, key: string): any
	local x, y, z = SLOW.center(v, key)
	return { x = x, y = y, z = z }
end
function SLOW.to(v, key: string, x: number, y: number, z: number): number
	local cx, cy, cz = SLOW.center(v, key)
	return dist(x, y, z, cx, cy, cz)
end

-- the red bank boundary: the vault's area points (the white outline). The yellow drill ring also
-- counts, because some door spots sit just outside their area. No area points: bank_radius circle.
function SLOW.in_bank(v, x: number, y: number, z: number): boolean
	if v.area and #v.area >= 3 then
		return in_area(v.area, x, y, z) or SLOW.to(v, "door", x, y, z) <= CFG.door_radius
	end
	return SLOW.to(v, "bank", x, y, z) <= CFG.bank_radius
end


-- ============================================================================
-- Civilian bank-alarm evacuation (VISE v1.2.0 NPC behavior handling)
-- ============================================================================
-- Alarm activation is the ONLY entry point. Merely entering/loading a bank does
-- not start evacuation. Both bank security guard models are explicitly exempt.
-- Model keys compare by a normalised form: any case, any "0x" padding, string or number.
SLOW.evac_norm = function(hash: any): string
	local text = string.upper(tostring(hash))
	text = string.gsub(text, "^0X0*", "0X")
	return text
end
local SECURITY_GUARD_MODEL_HASHES: { [string]: boolean } = {}
for _, model_name in {
	"s_f_x_aa_securityguardbank_00",
	"s_m_x_aa_securityguardbank_00",
} do
	local ok_hash, hash = pcall(vise.mm3_64, model_name)
	if ok_hash and type(hash) == "string" then
		SECURITY_GUARD_MODEL_HASHES[SLOW.evac_norm(hash)] = true
	end
end

-- Bank tellers (VISE ped catalog, "Service & Workers") are scripted counter staff:
-- a plain TASK_FLEE_PED does not move them. They are walked straight to the door.
local BANK_TELLER_HASHES: { [string]: boolean } = {}
for _, model_name in {
	"s_f_x_aa_banktellerhigh_00", "s_f_x_aa_banktellerlow_00", "s_f_x_aa_banktellermid_00",
	"s_f_x_aa_fleecabankteller_00", "s_m_x_aa_banktellerhigh_00", "s_m_x_aa_banktellerlow_00",
	"s_m_x_aa_banktellermid_00", "s_m_x_aa_fleecabankteller_00",
} do
	local ok_hash, hash = pcall(vise.mm3_64, model_name)
	if ok_hash and type(hash) == "string" then BANK_TELLER_HASHES[SLOW.evac_norm(hash)] = true end
end

SLOW.evac = SLOW.evac or {}

local function evac_valid_ped(ped: string): boolean
	if type(ped) ~= "string" or not vise.native.handle_valid(ped) then return false end
	local ok, exists = pcall(vise.native.call, "ENTITY::DOES_ENTITY_EXIST", "h->b", ped)
	if not ok or exists ~= true then return false end
	local ok_dead, dead = pcall(vise.native.call, "ENTITY::IS_ENTITY_DEAD", "h->b", ped)
	return ok_dead and dead ~= true
end

local function evac_is_exempt(ped: string): boolean
	local model = nat(N.GET_ENTITY_MODEL, ped)
	return model ~= nil and SECURITY_GUARD_MODEL_HASHES[SLOW.evac_norm(model)] == true
end

local function evac_inside_active_zone(bank_index: number, px: number, py: number): boolean
	local Z = SLOW.heist and SLOW.heist.zones and SLOW.heist.zones[bank_index]
	if not Z or CFG.civilian_redzone_reentry_block ~= true then return false end
	local dx, dy = px - Z.x, py - Z.y
	return dx * dx + dy * dy <= Z.r * Z.r
end

local function evac_is_teller(ped: string): boolean
	local model = nat(N.GET_ENTITY_MODEL, ped)
	return model ~= nil and BANK_TELLER_HASHES[SLOW.evac_norm(model)] == true
end

-- Nav-mesh walk out of the bank (TASK::TASK_GO_TO_COORD_ANY_MEANS, h,v3,f32,h,b,u32,f32->, verified
-- in VISE's native table): unlike TASK_GO_STRAIGHT_TO_COORD it paths AROUND chairs, counters and
-- furniture, which is what left seated customers frozen in front of their chair and counter staff
-- at the till. Targets a point `distance` m past the bank door, away from the bank centre.
function SLOW.evac_walk_out(ped: string, v: any, distance: number): boolean
	if not (v and v.door) then return false end
	local cx, cy = SLOW.center(v, "bank")
	local dx, dy = v.door.x - cx, v.door.y - cy
	local len = math.max(1.0, math.sqrt(dx * dx + dy * dy))
	local tx, ty, tz = v.door.x + dx / len * distance, v.door.y + dy / len * distance, v.door.z
	local ok = pcall(vise.native.call, "TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->",
		ped, tx, ty, tz, 2.0, string.rep("\0", 16), false, 786603, 0.0)
	if not ok then
		ok = pcall(vise.native.call, "TASK::TASK_GO_STRAIGHT_TO_COORD", "h,f32,f32,f32,f32,i32,f32->",
			ped, tx, ty, tz, 2.0, -1, 0.0)
	end
	if ok then pcall(vise.native.call, "PED::SET_PED_KEEP_TASK", "h,b->", ped, true) end
	return ok
end

local function evac_order_flee(ped: string, v: any?): boolean
	-- Full task clear is reserved for initial acquisition (and stuck re-acquisition).
	-- Seated/counter staff run scenario tasks that a plain flee does not break, and
	-- staff are often spawned ignoring non-temporary events: unblock first, then
	-- clear scenario + tasks (h,b,b verified; true,true also drops the scenario).
	pcall(vise.native.call, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, false)
	local cleared = pcall(vise.native.call, "TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, true, true)
	if not cleared then pcall(NpcDirector.clear_tasks, ped, true) end
	SLOW.evac_last_nav = false
	if v and v.door then
		-- Anyone INSIDE the bank (tellers, seated customers, queue) is walked out through the
		-- door by nav-mesh pathing; peds only in the surrounding red zone use the plain flee.
		local px, py, pz = nat(N.GET_ENTITY_COORDS, ped, true)
		local in_bank = type(px) == "number" and SLOW.in_bank(v, px, py, pz)
		if in_bank or evac_is_teller(ped) then
			if SLOW.evac_walk_out(ped, v, 14.0) then SLOW.evac_last_nav = true return true end
		end
	end
	local ok_call, result = pcall(NpcDirector.set_flee_from_player, ped, nil, 0)
	return ok_call and result == true
end

-- Bank security guards are exempt from fleeing but must react to the native alarm:
-- inside the bank with the player they engage; otherwise they rush to the vault
-- door to investigate. Re-evaluated at most every few seconds per guard.
local function evac_alert_guard(bank_index: number, v: any, guard: string): ()
	local E = SLOW.evac[bank_index]
	if not E then return end
	E.guards = E.guards or {}
	local G = E.guards[guard]
	if G and G.t < 4.0 then return end
	local gx, gy, gz = nat(N.GET_ENTITY_COORDS, guard, true)
	if type(gx) ~= "number" then return end
	pcall(vise.native.call, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", guard, false)
	local me = SLOW.ped
	local mx, my, mz = nat(N.GET_ENTITY_COORDS, me, true)
	local player_in_bank = type(mx) == "number" and (SLOW.in_bank(v, mx, my, mz) or evac_inside_active_zone(bank_index, mx, my))
	if player_in_bank and type(me) == "string" and NpcDirector.set_combat_target(guard, me) then
		if not G then log_("bank security: guard alerted by native alarm, engaging player; bank=" .. tostring(bank_index)) end
	elseif v.door then
		if not G then pcall(vise.native.call, "TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", guard, true, true) end
		pcall(vise.native.call, "TASK::TASK_GO_STRAIGHT_TO_COORD", "h,f32,f32,f32,f32,i32,f32->",
			guard, v.door.x, v.door.y, v.door.z, 2.0, -1, 0.0)
		if not G then log_("bank security: guard alerted by native alarm, investigating vault; bank=" .. tostring(bank_index)) end
	end
	E.guards[guard] = { t = 0.0 }
end

local function evac_reissue_flee(ped: string): boolean
	-- Refresh flee intent without repeatedly clearing the task stack; this
	-- avoids interrupting navigation/avoidance and reduces task-manager work.
	local ok_call, result = pcall(NpcDirector.set_flee_from_player, ped, nil, 0)
	return ok_call and result == true
end

local function evac_add_candidate(bank_index: number, v: any, ped: string): ()
	local E = SLOW.evac[bank_index]
	if not E or E.peds[ped] or not evac_valid_ped(ped) then return end
	local px, py, pz = nat(N.GET_ENTITY_COORDS, ped, true)
	if type(px) ~= "number" then return end
	-- The player and the responding police are never evacuated.
	if ped == player() then return end
	local ZP = SLOW.heist and SLOW.heist.zones and SLOW.heist.zones[bank_index]
	if ZP and ZP.cops then
		for _, cop in ipairs(ZP.cops) do if cop == ped then return end end
	end
	local teller = evac_is_teller(ped)
	local inside = SLOW.in_bank(v, px, py, pz) or evac_inside_active_zone(bank_index, px, py)
	if not inside and teller then
		-- Counter staff can stand just outside the walkable bank polygon (behind the counter):
		-- a teller anywhere near the bank is still bank staff and must leave.
		local cx, cy = SLOW.center(v, "bank")
		inside = (px - cx) ^ 2 + (py - cy) ^ 2 <= 30.0 * 30.0
	end
	-- Diagnostic (rate-limited by log_): what the discovery probes actually find.
	log_(string.format("civilian evacuation probe: bank=%d model=%s teller=%s guard=%s inside=%s",
		bank_index, SLOW.evac_norm(nat(N.GET_ENTITY_MODEL, ped)), tostring(teller), tostring(evac_is_exempt(ped)), tostring(inside)))
	if not inside then return end
	if evac_is_exempt(ped) then evac_alert_guard(bank_index, v, ped) return end
	if E.count >= (CFG.civilian_evacuation_max_peds or 64) then return end
	if evac_order_flee(ped, v) then
		E.peds[ped] = { reissue = 0.0, check = 0.0, teller = teller or SLOW.evac_last_nav == true }
		if teller then log_("civilian evacuation: bank teller ordered to the door; bank=" .. tostring(bank_index)) end
		E.count += 1
	end
end

local function evac_scan_seed(bank_index: number, v: any, x: number, y: number, z: number, radius: number?): ()
	local closest = buffer.create(16)
	local ok_closest, found = pcall(
		vise.native.call,
		"PED::GET_CLOSEST_PED",
		"v3,f32,b,b,buf,b,b,b,b->b",
		x, y, z, radius or CFG.civilian_evacuation_scan_radius or 55.0,
		true, true, closest, false, false, false, false
	)
	if not ok_closest or found ~= true then
		-- Fall back to the flag set used before (p4/p5 false) in case it reaches different peds.
		ok_closest, found = pcall(
			vise.native.call,
			"PED::GET_CLOSEST_PED",
			"v3,f32,b,b,buf,b,b,b,b->b",
			x, y, z, radius or CFG.civilian_evacuation_scan_radius or 55.0,
			false, false, closest, false, false, false, false
		)
	end
	if not ok_closest or found ~= true then return end
	local seed = buffer.tostring(closest)
	if not vise.native.handle_valid(seed) then return end

	-- GTA VI entity handles are 16-byte scrGuids. GET_PED_NEARBY_PEDS writes
	-- a capacity-prefixed array into this aligned VISE buffer.
	local max_peds = math.min(64, math.max(1, CFG.civilian_evacuation_max_peds or 64))
	-- The first i32 is the array capacity; returned 16-byte VISE handles
	-- begin immediately after that 4-byte header (not at a padded 16-byte offset).
	local nearby = buffer.create(4 + max_peds * 16)
	buffer.writei32(nearby, 0, max_peds)
	local ok_nearby, count = pcall(
		vise.native.call,
		"PED::GET_PED_NEARBY_PEDS",
		"h,buf,i32->i32",
		seed, nearby, -1
	)
	if not ok_nearby or type(count) ~= "number" then return end
	count = math.min(max_peds, math.max(0, math.floor(count)))
	-- Bound expensive per-candidate validation/task work. Later scan passes
	-- revisit the same seed and discover additional peds without one-frame bursts.
	-- Already-tracked peds are skipped for free (they must not consume the
	-- budget, or later peds - counter staff - are never reached).
	local E = SLOW.evac[bank_index]
	local fresh = 0
	for index = 0, count - 1 do
		local ped = buffer.readstring(nearby, 4 + index * 16, 16)
		if vise.native.handle_valid(ped) and not (E and E.peds[ped]) then
			evac_add_candidate(bank_index, v, ped)
			fresh += 1
			if fresh >= 8 then break end
		end
	end
	evac_add_candidate(bank_index, v, seed)
end

local function evac_scan_active_zone(bank_index: number, tile_index: number): ()
	local Z = SLOW.heist and SLOW.heist.zones and SLOW.heist.zones[bank_index]
	local v = VAULTS[bank_index]
	if not Z or not v then return end
	-- Spread the nine overlapping searches across scan intervals. This covers
	-- the complete red-zone footprint without issuing nine native scans at once.
	local radius = math.max(0.0, Z.r or 0.0) * 0.68
	local offsets = {
		{ 0.0, 0.0 }, { radius, 0.0 }, { -radius, 0.0 },
		{ 0.0, radius }, { 0.0, -radius },
		{ radius * 0.7071, radius * 0.7071 },
		{ -radius * 0.7071, radius * 0.7071 },
		{ radius * 0.7071, -radius * 0.7071 },
		{ -radius * 0.7071, -radius * 0.7071 },
	}
	local offset = offsets[((tile_index - 1) % #offsets) + 1]
	evac_scan_seed(bank_index, v, Z.x + offset[1], Z.y + offset[2], Z.z)
end

local function evac_scan_bank(bank_index: number): ()
	local v = VAULTS[bank_index]
	local E = SLOW.evac[bank_index]
	if not v or not E then return end
	-- Build bank-relative seeds once, then scan one seed per interval. The old
	-- implementation queried every boundary vertex in one tick and repeated
	-- that entire sweep every 0.75s, producing large Luau/native-call bursts.
	if not E.scan_points then
		local cx, cy, cz = SLOW.center(v, "bank")
		local points = { { x = cx, y = cy, z = cz } }
		if v.area then
			for _, point in ipairs(v.area) do
				table.insert(points, { x = point.x, y = point.y, z = point.z })
			end
		end
		table.insert(points, { x = v.door.x, y = v.door.y, z = v.door.z })
		-- GET_CLOSEST_PED (and the nearby-ped array, which scripts cannot read) only
		-- ever yields ONE ped per call, so a single wide seed finds just the nearest
		-- civilian. Add a fine grid of small-radius probes over the bank footprint so
		-- seated customers and counter staff are each the "closest ped" to some probe.
		local minx, maxx, miny, maxy = cx - 10.0, cx + 10.0, cy - 10.0, cy + 10.0
		for _, pt in ipairs(points) do
			minx, maxx = math.min(minx, pt.x), math.max(maxx, pt.x)
			miny, maxy = math.min(miny, pt.y), math.max(maxy, pt.y)
		end
		local step_m, grid = 3.0, {}
		local gx = minx
		while gx <= maxx and #grid < 200 do
			local gy = miny
			while gy <= maxy and #grid < 200 do
				if SLOW.in_bank(v, gx, gy, cz) then table.insert(grid, { x = gx, y = gy, z = cz, r = 2.2 }) end
				gy += step_m
			end
			gx += step_m
		end
		for _, pt in ipairs(grid) do table.insert(points, pt) end
		E.scan_points = points
		E.scan_index = 1
	end
	local points = E.scan_points
	if #points == 0 then return end
	-- Three probes per pass keeps native bursts small while covering the footprint
	-- within the initial window and the red-zone scan cadence.
	-- Small probe radius (2.2 m on a 3 m grid): the closest ped to a probe is then a DIFFERENT ped
	-- from probe to probe, so already-ordered civilians stop shadowing the ones behind them.
	-- The first sweep after the alarm runs 8 probes per pass, then 3 while the zone stays active.
	for _ = 1, (E.scan_left or 0) > 0 and 8 or 3 do
		local index = math.max(1, math.min(#points, E.scan_index or 1))
		local point = points[index]
		E.scan_index = (index % #points) + 1
		evac_scan_seed(bank_index, v, point.x, point.y, point.z, point.r)
	end
end

function SLOW.evac_start(bank_index: number): ()
	if CFG.civilian_evacuation ~= true or SLOW.evac[bank_index] then return end
	if not VAULTS[bank_index] then return end
	SLOW.evac[bank_index] = {
		peds = {},
		count = 0,
		scan_left = math.max(0.0, CFG.civilian_evacuation_scan_seconds or 8.0),
		scan_accum = 0.0,
		scan_turn = false,
		zone_scan_index = 1,
	}
	log_("civilian evacuation started for bank " .. tostring(bank_index) .. " (bank guards alerted, not evacuated)")
	evac_scan_bank(bank_index)
end

-- Bank security guards react directly to an actively wanted player.
-- Runs on a coarse cadence and only scans while wanted, keeping idle cost negligible.
SLOW.guard_hostile = SLOW.guard_hostile or { scan = 0.0, engaged = {} :: { [string]: boolean } }
function SLOW.guard_hostile_tick(player_ped: string, px: number, py: number, pz: number, active: boolean, dt: number): ()
	if not active then
		table.clear(SLOW.guard_hostile.engaged)
		SLOW.guard_hostile.scan = 0.0
		return
	end
	local H = SLOW.guard_hostile
	H.scan = (H.scan or 0.0) + math.max(0.0, dt or 0.0)
	if H.scan < 0.5 then return end
	H.scan = 0.0
	local closest = buffer.create(16)
	local ok, found = pcall(vise.native.call, "PED::GET_CLOSEST_PED",
		"v3,f32,b,b,buf,b,b,b,b->b", px, py, pz, 35.0,
		false, false, closest, false, false, false, false)
	if not ok or found ~= true then return end
	local seed = buffer.tostring(closest)
	if not vise.native.handle_valid(seed) then return end
	local function engage_guard(guard: string): ()
		if H.engaged[guard] or not evac_valid_ped(guard) or not evac_is_exempt(guard) then return end
		local gx, gy, gz = nat(N.GET_ENTITY_COORDS, guard, true)
		if type(gx) ~= "number" or dist(px, py, pz, gx, gy, gz) > 35.0 then return end
		if NpcDirector.set_combat_target(guard, player_ped) then
			H.engaged[guard] = true
			log_("bank security: guard engaged wanted player")
		end
	end
	engage_guard(seed)
	local max_peds = 64
	local nearby = buffer.create(4 + max_peds * 16)
	buffer.writei32(nearby, 0, max_peds)
	local ok_nearby, count = pcall(vise.native.call, "PED::GET_PED_NEARBY_PEDS", "h,buf,i32->i32", seed, nearby, -1)
	if not ok_nearby or type(count) ~= "number" then return end
	count = math.min(max_peds, math.max(0, math.floor(count)))
	for index = 0, count - 1 do
		local guard = buffer.readstring(nearby, 4 + index * 16, 16)
		if vise.native.handle_valid(guard) then engage_guard(guard) end
	end
end

function SLOW.native_audit_tick(dt: number): ()
	if CFG.native_call_audit ~= true then
		NATIVE_AUDIT.elapsed, NATIVE_AUDIT.total = 0.0, 0
		table.clear(NATIVE_AUDIT.by_name)
		return
	end
	NATIVE_AUDIT.elapsed += math.max(0.0, dt or 0.0)
	if NATIVE_AUDIT.elapsed < 5.0 then return end
	local elapsed, total = NATIVE_AUDIT.elapsed, NATIVE_AUDIT.total
	local top = {}
	for name, count in pairs(NATIVE_AUDIT.by_name) do table.insert(top, { name = name, count = count }) end
	table.sort(top, function(a, b) return a.count > b.count end)
	local parts = {}
	for i = 1, math.min(5, #top) do parts[i] = string.format("%s=%d", top[i].name, top[i].count) end
	log_(string.format("native audit: %.1fs total=%d top=[%s] (nat wrapper only)", elapsed, total, table.concat(parts, ", ")))
	NATIVE_AUDIT.elapsed, NATIVE_AUDIT.total = 0.0, 0
	table.clear(NATIVE_AUDIT.by_name)
end

-- Ped-pool sweep (replaces manual probing): VISE exposes the game's live ped pool through
-- VISE::_POOL_SNAPSHOT (i32 kind -> i32 count) and VISE::_POOL_SNAPSHOT_AT (i32 kind, i32 index -> h),
-- kind 0 = peds (the natives behind VISE's world_helpers.get_all_peds). Every ped near the bank is
-- tested against the bank boundary / red zone and evacuated, tellers and seated staff included;
-- security guards go to evac_alert_guard instead. A window of peds is processed per call so a busy
-- street never costs a frame. Returns false when the pool natives are unavailable (probe fallback).
function SLOW.evac_scan_pool(bank_index: number): boolean
	if SLOW.evac_pool_ok == false then return false end
	local v = VAULTS[bank_index]
	local E = SLOW.evac[bank_index]
	if not v or not E then return false end
	local ok_count, count = pcall(vise.native.call, "VISE::_POOL_SNAPSHOT", "i32->i32", 0)
	if not ok_count or type(count) ~= "number" then
		SLOW.evac_pool_ok = false
		log_("civilian evacuation: ped pool natives unavailable (" .. tostring(count) .. "); using proximity probes instead")
		return false
	end
	count = math.floor(count)
	if count <= 0 then return true end
	if SLOW.evac_pool_ok == nil then
		SLOW.evac_pool_ok = true
		log_(string.format("civilian evacuation: scanning the live ped pool (%d peds) instead of probing", count))
	end
	local cx, cy = SLOW.center(v, "bank")
	local radius = math.max(40.0, (SLOW.heist and SLOW.heist.zones and SLOW.heist.zones[bank_index] and SLOW.heist.zones[bank_index].r or 0.0) + 15.0)
	local first = (E.pool_cursor or 0) % count
	local window = math.min(count, 48)
	for k = 0, window - 1 do
		local index = (first + k) % count
		local ok_at, ped = pcall(vise.native.call, "VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 0, index)
		if ok_at and type(ped) == "string" and vise.native.handle_valid(ped) and not E.peds[ped] then
			local px, py = nat(N.GET_ENTITY_COORDS, ped, true)
			if type(px) == "number" and (px - cx) ^ 2 + (py - cy) ^ 2 <= radius * radius then
				evac_add_candidate(bank_index, v, ped)
			end
		end
	end
	E.pool_cursor = (first + window) % count
	E.pool_seen = math.max(E.pool_seen or 0, count)
	return true
end

function SLOW.evac_tick(dt: number): ()
	if CFG.civilian_evacuation ~= true then return end
	local step = math.max(0.0, dt or 0.0)
	for bank_index, E in pairs(SLOW.evac) do
		local v = VAULTS[bank_index]
		if not v then
			SLOW.evac[bank_index] = nil
		else
			local Z = SLOW.heist and SLOW.heist.zones and SLOW.heist.zones[bank_index]
			local redzone_active = Z ~= nil and CFG.civilian_redzone_reentry_block == true
			E.scan_accum += step
			local scan_interval = CFG.civilian_evacuation_scan_interval or 0.75
			if redzone_active then scan_interval = math.min(scan_interval, 0.4) end
			if SLOW.evac_pool_ok ~= false then scan_interval = math.min(scan_interval, 0.25) end
			if E.scan_accum >= scan_interval and (E.scan_left > 0 or redzone_active) then
				E.scan_accum -= scan_interval
				if E.scan_left > 0 then E.scan_left = math.max(0.0, E.scan_left - scan_interval) end
				if E.scan_left <= 0 and not E.window_logged then
					E.window_logged = true
					local guards = 0
					for _ in pairs(E.guards or {}) do guards += 1 end
					log_(string.format("civilian evacuation: initial discovery window closed bank=%d civilians=%d guards_alerted=%d ped_pool=%d",
						bank_index, E.count, guards, E.pool_seen or 0))
				end
				if SLOW.evac_scan_pool(bank_index) then
					-- Ped-pool sweep covered the whole bank + red zone this pass; no probes needed.
				elseif redzone_active then
					-- Alternate bank and zone seeds: never sweep every bank vertex and
					-- a red-zone tile in the same frame.
					-- While the red zone is active the bank footprint is scanned every
					-- other pass for good (not only during the discovery window), so
					-- ambient peds that walk in are caught and ordered out again.
					E.scan_turn = not E.scan_turn
					if E.scan_turn then
						evac_scan_bank(bank_index)
					else
						evac_scan_active_zone(bank_index, E.zone_scan_index or 1)
						E.zone_scan_index = ((E.zone_scan_index or 1) % 9) + 1
					end
				elseif E.scan_left > 0 then
					evac_scan_bank(bank_index)
				end
			end
			if E.guards then
				for g, G in pairs(E.guards) do
					G.t += step
					if G.t > 30.0 then E.guards[g] = nil end
				end
			end
			-- Spread entity validity/coordinate/task natives across frames. The
			-- previous all-at-once 0.5s sweep could issue 100+ native calls in one
			-- tick when 64 civilians were tracked.
			local checked = 0
			for ped, state in pairs(E.peds) do
				state.check = (state.check or 0.0) + step
				if state.check >= 0.5 and checked < 6 then
					checked += 1
					local elapsed = state.check
					state.check = 0.0
					if not evac_valid_ped(ped) then
						E.peds[ped] = nil
						E.count = math.max(0, E.count - 1)
					else
						local px, py, pz = nat(N.GET_ENTITY_COORDS, ped, true)
						if type(px) == "number" then
							local inside_bank = SLOW.in_bank(v, px, py, pz)
							local inside_zone = evac_inside_active_zone(bank_index, px, py)
							if state.teller and not inside_bank and not inside_zone then
								-- A teller keeps being driven out until clearly away from the bank.
								local tcx, tcy = SLOW.center(v, "bank")
								inside_bank = (px - tcx) ^ 2 + (py - tcy) ^ 2 <= 30.0 * 30.0
							end
							if not inside_bank and not inside_zone then
								pcall(NpcDirector.set_ambient_wander, ped)
								E.peds[ped] = nil
								E.count = math.max(0, E.count - 1)
							else
								state.reissue = (state.reissue or 0.0) + elapsed
								-- A civilian that has not moved is seated/at a counter or in a
								-- scenario: re-acquire with a full clear, then walk them to the door.
								local sp_ok, spd = pcall(vise.native.call, SLOW.N_GET_ENTITY_SPEED[1], SLOW.N_GET_ENTITY_SPEED[2], ped)
								if sp_ok and type(spd) == "number" and spd < 0.3 then
									state.still = (state.still or 0.0) + elapsed
								else
									state.still = 0.0
								end
								if state.still >= 2.0 and (state.reacq or 0) < 3 then
									state.still, state.reacq, state.reissue = 0.0, (state.reacq or 0) + 1, 0.0
									evac_order_flee(ped, v)
								elseif state.still >= 2.0 and v.door then
									state.still = 0.0
									SLOW.evac_walk_out(ped, v, 22.0)
								elseif state.reissue >= (CFG.civilian_evacuation_reissue_seconds or 2.0) then
									state.reissue = 0.0
									if not state.teller then evac_reissue_flee(ped) end
								end
							end
						end
					end
				end
			end
		end
	end
end

-- countdown, bottom right. seen: countdown started. rung: the alarm has gone off (cannot be cut again)
SLOW.heist = { zones = {} :: { [number]: any }, responses = {} :: { [number]: any }, guard_bank = nil :: number?, timers = {} :: { [number]: number }, fires = {} :: { [number]: number }, vi = nil :: number?, left = 0.0, seen = {} :: { [number]: boolean }, rung = {} :: { [number]: boolean },
	focus = nil :: number?, fire = nil :: number?, t = 0.0, w = 0, pin = 0.0, veil = 0.0 }
SLOW.N_TRIGGER_ALARM = { "0x458EBEB961382E0A", "u32->" }
SLOW.N_IN_VEHICLE = { "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b" }
SLOW.N_GET_ENTITY_SPEED = { "ENTITY::GET_ENTITY_SPEED", "h->f32" }
SLOW.N_FORGET = { "0x765EEACC6CBCDD50", "h,u32,h->" }
-- red zone: a red circle on the minimap over the bank. Walking into it: stars and the alarm again
SLOW.fades = {}
-- moves a screen's opacity towards shown (1) or hidden (0) and returns it
function SLOW.ease(key: string, on: boolean, dt: number?): number
	local secs = (on and CFG.fade_in_seconds or CFG.fade_out_seconds) or 0
	local d = secs > 0 and (dt or 0) / secs or 1
	local a = SLOW.fades[key] or 0
	a = if on then math.min(1, a + d) else math.max(0, a - d)
	SLOW.fades[key] = a
	return a
end
function SLOW.dim(c: any, a: number): any
	return { c[1], c[2], c[3], (c[4] or 1) * a }
end
function SLOW.cctv_notice()
	if not CFG.cctv_notice then return end
	local title, text, secs = CFG.cctv_notice_title, CFG.cctv_notice_text, CFG.cctv_notice_seconds
	-- the game's own notice; the mod's text is the fallback
	local ok, id = pcall(function() return (vise :: any).gameui.notice("tip", title, text, nil, secs) end)
	if not (ok and type(id) == "number") then notice(title, text) end
end
function SLOW.fixed(name: string): boolean
	return CFG.fix.enabled == true and CFG.fix[name] == true
end
SLOW.cooldown = {} :: { [string]: number }
do
	local ok, t = pcall(vise.storage.get, "cooldown")
	if ok and type(t) == "table" then SLOW.cooldown = t end
end
local function safe_now(): number
	if os and type(os.time) == "function" then return os.time() end
	if os and type(os.clock) == "function" then return math.floor(os.clock()) end
	return math.floor((SLOW and SLOW.t) or 0)
end

function SLOW.cooling(vi: number): number
	if not SLOW.fixed("cooldown") then return 0 end
	return math.max(0, (SLOW.cooldown[tostring(vi)] or 0) - safe_now())
end
-- VISE v1.2.0 tracked creation: request IDs are NOT entity handles.
-- _CREATE_RESULT returns the exact 16-byte entity handle once the async spawn is ready.
SLOW.N_CREATE_VEHICLE_TRACKED = { "VISE::_CREATE_VEHICLE_TRACKED", "u64,v3,f32->u32" }
SLOW.N_CREATE_PED_TRACKED = { "VISE::_CREATE_PED_TRACKED", "u64,v3,f32->u32" }
SLOW.N_CREATE_RESULT = { "VISE::_CREATE_RESULT", "u32->i32,h" }
SLOW.N_CREATE_RELEASE = { "VISE::_CREATE_RELEASE", "u32->" }
-- GTA VI 1.0.2.1 native: coordinate-based helicopter mission; extra vectors are native-required.
SLOW.N_TASK_HELI_MISSION = { "0x785D414B252FD61E", "h,h,h,h,v3,i32,f32,f32,f32,i32,f32,i32,v3,v3->" }
SLOW.N_TASK_HELI_CHASE = { "0xC72F525F537C4E24", "h,h,v3->" } -- native autonomous helicopter chase
SLOW.N_SET_VEHICLE_ENGINE_ON = { "0x3465D18749B305EB", "h,b,b,b->" }
SLOW.N_SET_HELI_BLADES_FULL_SPEED = { "0xEF04CB3267A60B06", "h->" }
SLOW.N_DELETE_ENTITY = { "ENTITY::DELETE_ENTITY", "buf->" }
-- GTA VI 1.0.2.1: police look/siren are a vehicle preset plus emergency-siren state.
-- SET_VEHICLE_SIREN is not the GTA V equivalent in this build.
SLOW.N_APPLY_VEHICLE_PRESET = { "0x6641A3E95C5A9BCF", "h,u32->" }
SLOW.N_SET_SPECIAL_LIGHTS = { "0x1B9107B9A2DDFF65", "h,b->" }
SLOW.N_MUTE_SIRENS = { "0xA8F21F3C1960BF50", "h,b->" }
SLOW.N_SET_VEHICLE_LIGHTS = { "VEHICLE::SET_VEHICLE_LIGHTS", "h,i32->" }
SLOW.N_TASK_VEH_DRIVE = { "TASK::TASK_VEHICLE_DRIVE_TO_COORD", "h,h,v3,f32,i32,u64,i32,f32,f32->" }
SLOW.N_TASK_VEH_PARK = { "TASK::TASK_VEHICLE_PARK", "h,h,v3,f32,i32,f32,b->" }
SLOW.N_TASK_LEAVE_ANY_VEHICLE = { "TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->" }
SLOW.N_TASK_WANDER_IN_AREA = { "TASK::TASK_WANDER_IN_AREA", "h,v3,f32,f32,f32,b->" }
SLOW.N_TASK_COMBAT_PED = { "TASK::TASK_COMBAT_PED", "h,h,i32,i32,i32,i32->" }
SLOW.N_SET_PED_INTO_VEH = { "PED::SET_PED_INTO_VEHICLE", "h,h,i32->" }
SLOW.N_SET_ENTITY_VISIBLE = { "ENTITY::SET_ENTITY_VISIBLE", "h,b->" }
-- GTA VI native's final parameter is an integer (0), not a Lua boolean.
SLOW.N_GET_CLOSEST_VEHICLE_NODE = { "PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32,f32,i32->b" }
-- GTA VI 1.0.2.1 entity blip native (8 VM arguments, not the legacy GTA V form).
SLOW.N_BLIP_ADD_FOR_ENTITY = { "MAP::BLIP_ADD_FOR_ENTITY", "u32,h,u32,i32,v3,b->i32" } -- GTA VI currently returns 0 from plugin calls; retained only as reference.
SLOW.N_BLIP_ADD_FOR_COORDS = { "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32" }
SLOW.N_BLIP_SET_ATTACHED_ENTITY = { "0x62918CED7CBC0752", "i32,h,i32,i32,b->i32" }
SLOW.N_SET_BLIP_COORDS = { "MAP::SET_BLIP_COORDS", "i32,v3->b" }
SLOW.N_SET_BLIP_SPRITE = { "MAP::SET_BLIP_SPRITE", "i32,u32,b->" }
SLOW.N_SET_BLIP_SCALE = { "HUD::SET_BLIP_SCALE", "i32,f32->b" }
SLOW.N_SET_BLIP_FADE = { "HUD::SET_BLIP_FADE", "i32,i32,i32->" }
SLOW.N_DOES_BLIP_EXIST = { "MAP::DOES_BLIP_EXIST", "i32->b" }
SLOW.N_ESP_WORLD_TO_SCREEN = { "GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b" }

-- GTA VI model keys are 64-bit MM3-64 values. The VISE Menu Buffalo preset ID
-- (0x1FD2CC6C) is NOT a vehicle model key; Buffalo's actual model key is 0x4A107770FE63D53A.
local CopDeployments = require("ZED_Bank_runtime_cop_deployments")
local cop_exports = CopDeployments({ CFG=CFG, N=N, log_=log_, nat=nat, dist=dist, player=player, SLOW=SLOW, MAP=MAP, UI=UI })
local zone_spawn_cruiser = cop_exports.zone_spawn_cruiser
local zone_spawn_helicopter = cop_exports.zone_spawn_helicopter
local zone_retreat_tick = cop_exports.zone_retreat_tick
if type(zone_spawn_cruiser) ~= "function" or type(zone_spawn_helicopter) ~= "function" then
	log_("ERROR: police deployment functions were not exported; patrol dispatch is unavailable")
else
	log_("police deployment exports ready: cruiser + helicopter")
end

local function run_zone_dispatch(kind: string, fn: any, Z: any, ped: any, step: number)
	if type(fn) ~= "function" then
		log_("ERROR: " .. kind .. " dispatch function is unavailable")
		return
	end
	local ok, err = pcall(fn, Z, ped, step)
	if not ok then log_(kind .. " dispatch failed for bank " .. tostring(Z and Z.i) .. ": " .. tostring(err)) end
end
local MapPlacements = require("ZED_Bank_runtime_map_placements")
MapPlacements({ CFG=CFG, LOOK=LOOK, TEXT=TEXT, log_=log_, VAULTS=VAULTS, SLOW=SLOW, COP=cop_exports })
local AlarmModule = require("ZED_Bank_runtime_alarms")
AlarmModule({ VAULTS=VAULTS, S=S, SLOW=SLOW, log_=log_, snd_alarm=snd_alarm, save_state=function() save_state() end })

if UI then
	local shade = 1.0
	UI.hud(function(dt: number)
		local T = SLOW.heist
		if UI.busy and UI.busy() then shade, SLOW.fades.timer = 1, 0 return end
		local shown = SLOW.ease("timer", T.vi ~= nil and (SLOW.timer_near == true or not SLOW.fixed("timer_distance")), dt)
		if shown <= 0 then shade = 1 return end
		local Draw = UI.draw
		-- fade out while right mouse (or LT) is held, clear of the game's prompts
		local ok, aim = pcall(function()
			return vise.input.is_down("RMB") == true or vise.input.pad_is_down("LT") == true
		end)
		shade = if ok and aim then math.max(0, shade - (dt or 0) * LOOK.timer_fade_speed) else math.min(1, shade + (dt or 0) * LOOK.timer_fade_speed)
		if shade <= 0 then return end
		local ms = math.floor(math.max(0, T.left) * 1000)
		local clock = string.format("%02d:%02d.%03d", ms // 60000, ms // 1000 % 60, ms % 1000)
		-- every character has a fixed cell, so nothing shifts as the digits change
		local size, digit, mark = LOOK.timer_size, LOOK.timer_digit_width, LOOK.timer_dot_width
		local x = Draw.width() - LOOK.timer_from_right - (7 * digit + 2 * mark)
		local y = LOOK.timer_y
		local rem = math.max(0, T.left)
		local col = (LOOK.timer_color_at and rem <= LOOK.timer_color_at) and LOOK.timer_warn_color or LOOK.timer_color
		local blink_a = 1.0
		if LOOK.timer_blink_at and rem <= LOOK.timer_blink_at then
			local spd = LOOK.timer_blink_speed or 6.0
			blink_a = (math.sin(rem * spd * math.pi * 2) >= 0) and 1.0 or 0.15
		end
		local a = shade * blink_a * shown
		for i = 1, #clock do
			local ch = string.sub(clock, i, i)
			local w = if ch == ":" or ch == "." then mark else digit
			Draw.text(ch, x + w / 2 + 2, y + 2, { size = size, face = LOOK.timer_font, color = { 0, 0, 0, 0.8 * a }, align = "center" })
			Draw.text(ch, x + w / 2, y, { size = size, face = LOOK.timer_font, color = { col[1], col[2], col[3], a }, align = "center" })
			x += w
		end
	end)
	-- Yasmani's list: one panel, each row with its price, its key or button and the hold progress
	UI.hud(function(dt: number)
		local open = YAS.list == "packs" and YAS.packs ~= nil
		if open then SLOW.shop_last = YAS.packs end
		local f = SLOW.ease("shop", open, dt)
		local packs = SLOW.shop_last
		if f <= 0 or not packs or (UI.busy and UI.busy()) then return end
		local Draw = UI.draw
		local pad = UI.input.device() == "pad"
		local ink, white = { 20, 20, 20, f }, SLOW.dim(LOOK.shop_color, f)
		local n = math.min(3, #CFG.charge_packs)
		local right = Draw.width() - LOOK.shop_from_right
		local function word(text: string, x: number, y: number)
			Draw.text(text, x + 2, y + 2, { size = LOOK.shop_text_size, face = LOOK.shop_font, color = ink, align = "right" })
			Draw.text(text, x, y, { size = LOOK.shop_text_size, face = LOOK.shop_font, color = white, align = "right" })
		end
		local function cap(text: string, x: number, y: number, w: number)
			Draw.round_rect(x, y, w, 30, 6, ink)
			Draw.round_rect(x + 2, y + 2, w - 4, 26, 5, white)
			Draw.text(text, x + w / 2, y + 4, { size = 22, face = "heavy", color = ink, align = "center" })
		end
		local buttons = { "btn_a", "btn_x", "btn_y", "btn_b" }
		for row = 1, n + 1 do
			local leave = row > n
			local y = LOOK.shop_y + (row - 1) * LOOK.shop_row_gap
			local edge = right
			if pad then
				local name = buttons[if leave then 4 else row]
				Draw.icon(name, edge - 30, y, 30, 30, { 255, 255, 255, f })
				edge -= 44
			elseif leave then
				-- right mouse button, right half filled
				Draw.round_rect(edge - 22, y - 1, 22, 32, 10, white)
				Draw.rect(edge - 10, y + 2, 8, 11, { 235, 120, 30, f })
				Draw.rect(edge - 12, y + 1, 2, 13, ink)
				cap("BKSP", edge - 92, y, 62)
				edge -= 106
			else
				cap(tostring(row), edge - 30, y, 30)
				edge -= 44
			end
			if leave then
				word(TEXT.shop_leave, edge, y)
			else
				local pk = CFG.charge_packs[row]
				word(money(pk[2]), edge, y)
				word(string.format(TEXT.shop_row, pk[1]), edge - 100, y)
			end
			local held = packs[row]
			local done = math.clamp(tonumber(held and held.progress) or 0, 0, 1)
			if done > 0 then Draw.rect(right - 390, y + 36, 390 * done, 4, white) end
		end
	end)
end

-- Police helicopter off-screen blip: restored from the known-good Claude build.
-- Uses the 64-frame sprite atlases; do not rotate the raw arrow PNG or the whole atlas.
-- The native coordinate blip remains separate and map-only.
if UI then
	pcall(function()
		local RANGE_FADE_SECONDS = 0.6
		local TURN_FADE_BAND = 0.8
		local EDGE_X, EDGE_Y = 0.42, 0.375
		local SPIN_RPS = 1.5
		local CAM_POS = { "CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3" }
		local CAM_ROT = { "CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3" }
		local CAM_FOV = { "CAMERA::GET_FINAL_RENDERED_CAM_FOV", "->f32" }
		local Draw = UI.draw
		local spin = 0.0
		local uv = { 0, 0, 0, 0 }
		local arrow_uv = { 0, 0, 0, 0 }
		local rotor = nil
		local arrow = nil
		local rotor_attempted, arrow_attempted = false, false
		-- zone_entity_exists is private to the deployment module; the HUD must
			-- validate the vehicle through ZED_BankHeist's own native wrapper instead.
		local function hud_entity_exists(ent: any): boolean
			if ent == nil or type(vise.native.handle_valid) ~= "function" then return false end
			local ok_handle, valid_handle = pcall(vise.native.handle_valid, ent)
			if not ok_handle or not valid_handle then return false end
			local ok_exists, exists = pcall(nat, N.ENTITY_EXISTS, ent)
			return ok_exists and exists == true
		end
		UI.hud(function(dt: number)
			if UI.busy and UI.busy() then return end
			-- Decode large HUD atlases on separate frames. Loading both in the
			-- registration path caused avoidable 50-100 ms Luau startup hitches.
			if not rotor_attempted then
				rotor_attempted = true
				local ok_rotor, rotor_result = pcall(Draw.picture, "ZED_Bank_images/heli_spin.png")
				if ok_rotor then rotor = rotor_result end
				if not rotor then log_("[ZED_BankHeist] Claude HUD atlas unavailable: ZED_Bank_images/heli_spin.png") end
				return
			end
			if not arrow_attempted then
				arrow_attempted = true
				local ok_arrow, arrow_result = pcall(Draw.picture, "ZED_Bank_images/arrow_spin.png")
				if ok_arrow then arrow = arrow_result end
				if not arrow then log_("[ZED_BankHeist] Claude HUD atlas unavailable: ZED_Bank_images/arrow_spin.png") end
				return
			end
			local frame_dt = if type(dt) == "number" then math.max(0.0, dt) else 0.0
			spin = (spin + frame_dt * SPIN_RPS) % 1.0
			local heist = SLOW.heist
			for _, records in ipairs({ heist and heist.zones or {}, heist and heist.responses or {} }) do
				for _, Z in pairs(records) do
					local H = Z.helicopter
					local m = H and H.mark
					if not m or not hud_entity_exists(H.vehicle) then continue end
					local hx, hy, hz = nat(N.GET_ENTITY_COORDS, H.vehicle, true)
					local player_ped = nat(N.PLAYER_PED_ID)
					local px, py, pz = nat(N.GET_ENTITY_COORDS, player_ped, true)
					if not (type(hx) == "number" and type(hy) == "number" and type(hz) == "number"
						and type(px) == "number" and type(py) == "number" and type(pz) == "number") then
						H.mark_alpha = 0.0
						continue
					end
					-- Begin fading only at 90% of the 175m range (157.5m);
					-- reach fully transparent at 175m.
					local marker_distance = math.sqrt((hx - px) ^ 2 + (hy - py) ^ 2 + (hz - pz) ^ 2)
					local fade_start, fade_end = 157.5, 175.0
					local range_alpha = 1.0 - math.clamp((marker_distance - fade_start) / (fade_end - fade_start), 0.0, 1.0)
					local target_alpha = math.min(math.clamp(tonumber(m.target_alpha) or 0.0, 0.0, 1.0), range_alpha)
					H.mark_alpha = target_alpha
					if H.mark_alpha <= 0.001 then continue end
					local cx, cy, cz = nat(CAM_POS)
					local pitch, _, yaw = nat(CAM_ROT, 2)
					local fov = nat(CAM_FOV)
					if not (type(hx) == "number" and type(cx) == "number" and type(pitch) == "number"
						and type(yaw) == "number" and type(fov) == "number" and fov > 0) then continue end
					-- Camera-space helicopter position: right, up, forward.
					local dx, dy, dz = hx - cx, hy - cy, hz - cz
					local sp, cp, sy, cyw = math.sin(pitch), math.cos(pitch), math.sin(yaw), math.cos(yaw)
					local right = dx * cyw + dy * sy
					local up = dx * sy * sp - dy * cyw * sp + dz * cp
					local forward = -dx * sy * cp + dy * cyw * cp + dz * sp
					-- Fade the indicator as the helicopter enters the visible screen area.
					local view = 1.0
					if forward > 0.1 then
						local half = math.tan(math.rad(fov) / 2)
						local nx = right / forward / (half * Draw.width() / Draw.height())
						local ny = up / forward / half
						view = math.clamp((math.max(math.abs(nx), math.abs(ny)) - 1.0) / TURN_FADE_BAND, 0.0, 1.0)
					end
					local alpha = H.mark_alpha * view
					if alpha <= 0.01 then continue end
					-- Anything behind the camera is pushed towards the bottom of the screen.
					local angle = math.atan2(-(up + math.min(forward, 0.0)), right)
					local x = Draw.width() * (0.5 + EDGE_X * math.cos(angle))
					local y = Draw.height() * (0.5 + EDGE_Y * math.sin(angle))
					local k = Draw.height() / 1080
					local frame = math.floor(spin * 64) % 64
					if rotor then
						local u, v = ((frame % 8) * 128 + 2) / 1024, ((frame // 8) * 128 + 2) / 1024
						uv[1], uv[2], uv[3], uv[4] = u, v, u + 124 / 1024, v + 124 / 1024
						local size = 23 * k
						Draw.image(rotor, x - size / 2, y - size / 2, size, size, { 255, 255, 255, alpha }, uv)
					end
					if arrow then
						-- The arrow atlas stores 64 pre-rotated frames, clockwise from up.
						local bearing = (angle + math.pi / 2) % (2 * math.pi)
						local frame_arrow = math.floor(bearing / (2 * math.pi) * 64 + 0.5) % 64
						local au, av = ((frame_arrow % 8) * 128 + 2) / 1024, ((frame_arrow // 8) * 128 + 2) / 1024
						arrow_uv[1], arrow_uv[2], arrow_uv[3], arrow_uv[4] = au, av, au + 124 / 1024, av + 124 / 1024
						local size = 19 * k
						local offset = 19 * k
						local ax = x + math.cos(angle) * offset - size / 2
						local ay = y + math.sin(angle) * offset - size / 2
						Draw.image(arrow, ax, ay, size, size, { 255, 255, 255, alpha }, arrow_uv)
					end
					if not rotor and not arrow then
						Draw.text("X", x, y, { size = 18 * k, face = "heavy", align = "center", color = { 255, 255, 255, alpha } })
					end
				end
			end
		end)
	end)
end

-- debug overlay: every boundary around the nearest vault, drawn as dotted outlines (CFG.debug_key)
do
	vise.on_tick(function(_dt: number)
		if SLOW.key_just(CFG.debug_key) then
			SLOW.debug = not SLOW.debug
			log_("boundary overlay " .. (SLOW.debug and "on" or "off"))
			if SLOW.page then SLOW.page:set_toggle("debug_overlay", SLOW.debug) end
			SLOW.save_settings()
		end
	end)
	if UI then
		UI.hud(function(dt: number)
			local f = SLOW.ease("overlay", SLOW.debug == true, dt)
			if f <= 0 then return end
			local Draw = UI.draw
			local cx, cy, cz = nat(N.CAM_COORD)
			local rx, _, rz = nat(N.CAM_ROT, 2)
			local at = SLOW.at
			if type(cx) ~= "number" or type(rx) ~= "number" or not at then return end
			if math.abs(rx) > 6.3 or math.abs(rz) > 6.3 then rx, rz = math.rad(rx), math.rad(rz) end
			local v = nearest_vault(at.x, at.y, at.z, 200.0)
			if not v then return end
			local fov = 50
			local focal = 540 / math.tan(math.rad(fov) / 2)
			local W = Draw.width()
			local sx, cxr, sr, cr = math.sin(rx), math.cos(rx), math.sin(rz), math.cos(rz)
			local budget = 180
			local function dot(x: number, y: number, z: number, c: any, s: number?)
				local dx, dy, dz = x - cx, y - cy, z - cz
				local depth = -dx * sr * cxr + dy * cr * cxr + dz * sx
				if depth < 0.2 then return end
				local px = W / 2 + (dx * cr + dy * sr) / depth * focal
				local py = 540 - (dx * sr * sx - dy * cr * sx + dz * cxr) / depth * focal
				if px < 0 or px > W or py < 0 or py > 1080 then return end
				local d = s or 5
				if budget <= 0 then return end
				budget -= 1
				Draw.shape("circle", px - d / 2, py - d / 2, d, d, c)
			end
			local function line(x1, y1, z1, x2, y2, z2, c, s: number?)
				local n = math.clamp(math.ceil(dist(x1, y1, z1, x2, y2, z2)), 2, 6)
				for i = 0, n do
					local t = i / n
					dot(x1 + (x2 - x1) * t, y1 + (y2 - y1) * t, z1 + (z2 - z1) * t, c, s)
				end
			end
			local function ring(o, r: number, c)
				local n = 16
				for i = 1, n do
					local a = i / n * math.pi * 2
					dot(o.x + math.cos(a) * r, o.y + math.sin(a) * r, o.z - 0.9, c)
				end
			end
			local GREEN, YELLOW, ORANGE = { 60, 255, 90, f }, { 255, 230, 40, f }, { 255, 140, 30, f }
			local CYAN, RED, PURPLE = { 40, 220, 255, f }, { 255, 50, 50, f }, { 200, 90, 255, f }
			local WHITE = { 255, 255, 255, f }

			-- VAULT box: same math as SLOW.in_box
			local h = type(v.door.h) == "number" and v.door.h or 0
			local fx, fy, ux, uy = -math.sin(h), math.cos(h), math.cos(h), math.sin(h)
			local back, front = CFG.protect_start, CFG.protect_start + CFG.protect_depth
			local lo, hi = CFG.protect_side - CFG.protect_width / 2, CFG.protect_side + CFG.protect_width / 2
			local q = {}
			local bx, by, bz = SLOW.center(v, "box")
			for i, k in { { back, lo }, { front, lo }, { front, hi }, { back, hi } } do
				q[i] = { x = bx + fx * k[1] + ux * k[2], y = by + fy * k[1] + uy * k[2] }
			end
			local low, high = bz - 0.9, bz + 2.0
			for i = 1, 4 do
				local a, b = q[i], q[i % 4 + 1]
				line(a.x, a.y, low, b.x, b.y, low, GREEN)
				line(a.x, a.y, high, b.x, b.y, high, GREEN)
				line(a.x, a.y, low, a.x, a.y, high, GREEN)
			end

			ring(SLOW.spot(v, "door"), CFG.door_radius, YELLOW)
			ring(SLOW.spot(v, "cancel"), CFG.cancel_radius, ORANGE)
			if v.pc then ring(SLOW.spot(v, "pc"), CFG.pc_radius, CYAN) end
			ring(SLOW.spot(v, "leave"), CFG.leave_radius, PURPLE)
			-- red and white use the same points: a wide red band first, a thin white line on top of it
			if v.area and #v.area >= 3 then
				for pass = 2, 2 do
					for i = 1, #v.area do
						local a, b = v.area[i], v.area[i % #v.area + 1]
						line(a.x, a.y, a.z - 0.9, b.x, b.y, b.z - 0.9, pass == 1 and RED or WHITE, pass == 1 and 12 or 4)
					end
				end
			else
				ring(SLOW.spot(v, "bank"), CFG.bank_radius, RED)
			end

			local d = dist(at.x, at.y, at.z, v.door.x, v.door.y, v.door.z)
			local function yes(b: boolean): string return b and "  [INSIDE]" or "" end
			local rows = {
				{ GREEN, "VAULT" .. yes(SLOW.in_box(v, at.x, at.y, at.z)) },
				{ YELLOW, "DRILL" .. yes(SLOW.to(v, "door", at.x, at.y, at.z) <= CFG.door_radius) },
				{ ORANGE, "CANCEL" .. yes(SLOW.to(v, "cancel", at.x, at.y, at.z) <= CFG.cancel_radius) },
				{ CYAN, "PC" },
				{ PURPLE, "LEAVE" .. yes(SLOW.to(v, "leave", at.x, at.y, at.z) <= CFG.leave_radius) },
				{ WHITE, "BANK" .. yes(SLOW.in_bank(v, at.x, at.y, at.z)) },
				{ WHITE, string.format("%.1f m", d) },
			}
			local size = Draw.cap_size and Draw.cap_size(14, "condensed") or 20
			for i, r in rows do
				local o = { size = size, face = "condensed", capline = true, color = r[1] }
				local y = 300 + (i - 1) * 26
				Draw.text(r[2], 30, y, o)
			end
		end)
	end
end

save_state = function(): ()
	local a, f = {}, {}
	for i, on in pairs(S.alarm_off) do if on then a[#a + 1] = i end end
	for i, on in pairs(S.footage_off) do if on then f[#f + 1] = i end end
	pcall(vise.storage.set, "state", { alarm_off = a, footage_off = f })
end
local function load_state(): ()
	-- by default every game start begins with the alarms armed and the cameras recording
	if not CFG.remember_security then return end
	local ok, st = pcall(vise.storage.get, "state")
	if ok and type(st) == "table" then
		for _, i in ipairs(st.alarm_off or {}) do S.alarm_off[i] = true end
		for _, i in ipairs(st.footage_off or {}) do S.footage_off[i] = true end
	end
end
local STORY = { done = false, t = 10.0, after = nil :: any, before = nil :: any, clear = 0, said = false }
function STORY.past(dt: number): boolean
	if STORY.done then return true end
	STORY.t += dt
	if STORY.t < 10.0 then return false end
	STORY.t = 0.0
	local st = (vise :: any).story
	local function give_up(why: string): boolean
		if not STORY.said then
			STORY.said = true
			log_("story check off (" .. why .. "): Yasmani gets in touch on the timer")
		end
		STORY.done = true
		return true
	end
	if type(st) ~= "table" or type(st.list_missions) ~= "function" or type(st.flow_active_count) ~= "function" then
		return give_up("this VISE has no story reading")
	end
	if not STORY.after then
		local ok, list = pcall(st.list_missions)
		if not ok or type(list) ~= "table" then return give_up("no mission list") end
		local after, before, n = {}, {}, 0
		for _, e in ipairs(list) do
			if type(e) == "table" and type(e.node) == "number" and type(e.chapter) == "number" then
				if e.chapter >= 5 or e.title == "Sunset" or e.title == "Starting From Zero" then
					after[e.node] = true
					n += 1
				elseif e.category == "Story" then
					before[e.node] = e.title or true
				end
			end
		end
		if n == 0 then return give_up("VCIA Takedown's later missions not found") end
		STORY.after, STORY.before = after, before
	end
	local okc, count = pcall(st.flow_active_count)
	if not okc or type(count) ~= "number" then return false end
	local open_before = false
	for i = 0, count - 1 do
		local okn, h = pcall(st.flow_active_node, i)
		if okn and STORY.after[h] then
			STORY.done = true
			log_(string.format("story: past VCIA Takedown (active node 0x%08X) - Yasmani gets in touch in %d s", h,
				math.floor(CFG.yasmani_text_after)))
			SLOW.save_settings()
			return true
		end
		if okn and STORY.before[h] then
			open_before = true
			STORY.blocker = h
		end
	end
	local okm, in_mission = pcall(st.is_mission_active)
	if open_before or (okm and in_mission == true) then
		STORY.clear = 0
		STORY.waits = (STORY.waits or 0) + 1
		if STORY.waits == 30 and open_before then
			local t = STORY.before[STORY.blocker]
			log_(string.format("story: still before VCIA Takedown - open main mission 0x%08X (%s). Already past it? "
				.. "VISE menu > Bank Heist Mod > skip the mission check", STORY.blocker or 0, type(t) == "string" and t or "no title"))
		end
		return false
	end
	STORY.clear = (STORY.clear or 0) + 1
	if STORY.clear >= 3 then
		STORY.done = true
		log_(string.format("story: no mission up to VCIA Takedown open (%d active nodes) - Yasmani gets in touch in %d s",
			count, math.floor(CFG.yasmani_text_after)))
		SLOW.save_settings()
		return true
	end
	return false
end

-- Vault doors close again (adapted from Bank Heist Mod by SIEMIPIER, changed): after a robbery the
-- opened door used to stay open for the rest of the session, so the bank could not be drilled twice.
-- Once the player is further than CFG.leave_radius the door swings shut (and is re-locked if it was
-- locked before). The opened door ids are kept in storage so a reload still closes them.
SLOW.shut = {} :: any
SLOW.N_DOOR_IS_LOCKED = { "0x3ADEA79DDF95AD81", "u64->b" }
function SLOW.shut_save(): ()
	local out = {}
	for vi, d in SLOW.shut do out[#out + 1] = { vi = vi, id = d.id, locked = d.locked } end
	pcall(vise.storage.set, "zed_doors_open", out)
end
function SLOW.shut_note(v: any, id: string, locked: boolean): ()
	local vi = v and table.find(VAULTS, v)
	if not vi then return end
	local old = SLOW.shut[vi]
	SLOW.shut[vi] = { id = id, locked = locked or (old ~= nil and old.locked), n = 0 }
	SLOW.shut_save()
end
do
	local ok, d = pcall(vise.storage.get, "zed_doors_open")
	if ok and type(d) == "table" then
		for _, o in d do
			if type(o) == "table" and type(o.vi) == "number" and type(o.id) == "string" then SLOW.shut[o.vi] = { id = o.id, locked = o.locked == true, n = 0 } end
		end
	end
end
function SLOW.shut_far(x: number, y: number, z: number): ()
	for i = #OPENED, 1, -1 do
		local r: any = OPENED[i]
		local d = r.vault and r.vault.door
		if d and dist(x, y, z, d.x, d.y, d.z) > CFG.leave_radius then
			if r.door_id then
				nat(N.DOOR_SET_RATIO, r.door_id, 0.0, false, 2)
			elseif vise.native.handle_valid(r.ent) and nat(N.ENTITY_EXISTS, r.ent) == true then
				nat(N.FREEZE, r.ent, false)
				nat(N.SET_COLLISION, r.ent, true, true, true)
				nat(N.SET_VISIBLE, r.ent, true)
			end
			table.remove(OPENED, i)
			log_("vault door: you left the bank, it closes again")
		end
	end
end
function SLOW.shut_near(vi: number, near: number): ()
	local d = SLOW.shut[vi]
	if not d or S.robbed[vi] or S.pending_open == vi or S.mode ~= "idle" then return end
	for _, r in OPENED do if (r :: any).door_id == d.id then return end end
	local r = nat(N.DOOR_GET_RATIO, d.id)
	if type(r) == "number" and math.abs(r) > 0.02 and d.n < 80 then
		if d.n % 4 == 0 then nat(N.DOOR_SET_RATIO, d.id, 0.0, false, 2) end
		d.n += 1
		return
	end
	if near > 12.0 then return end
	if d.locked then nat(N.DOOR_FLAGS, d.id, true, 1, 1, 0) end
	log_(string.format("vault %d door: closed again, ratio %s", vi, tostring(r)))
	SLOW.shut[vi] = nil
	SLOW.shut_save()
end
-- After a clean getaway the game counts the bank as robbed too, like after its own heists
-- (adapted, changed, from Bank Heist Mod v1.1.0 by SIEMIPIER). Toggle: CFG.close_robbed_bank (default on).
-- Natives from the reference: NEAREST_SITE, SITE_INFO (u32,buf->b), SITE_STATE (u32,i32->); site kind 0x3A15DB98 = bank,
-- state 3 = robbed. Skipped when the nearest site belongs to a bank next door, or is not a bank.
SLOW.close = {} :: { [number]: any }
SLOW.site_of = {} :: { [number]: number }
SLOW.BANK_SITE, SLOW.SITE_ROBBED = 0x3A15DB98, 3
SLOW.N_SITE_INFO = { "0x31A680B23ADA811A", "u32,buf->b" }
SLOW.N_SITE_STATE = { "0x4BE4B4294A8DD724", "u32,i32->" }
function SLOW.site_info(id: number)
	local b = buffer.create(1024)
	if nat(SLOW.N_SITE_INFO, id, b) ~= true then return nil, nil end
	return buffer.readu32(b, 32), buffer.readu32(b, 36), buffer.readf32(b, 8), buffer.readf32(b, 12)
end
function SLOW.neighbour(vi: number, sx: number, sy: number): boolean
	local d = VAULTS[vi].door
	local mine = (d.x - sx) ^ 2 + (d.y - sy) ^ 2
	for i = 1, #VAULTS do
		local o = VAULTS[i].door
		local gap = (o.x - sx) ^ 2 + (o.y - sy) ^ 2
		if i ~= vi and gap < mine and gap < 10000 then return true end
	end
	return false
end
function SLOW.site_remember(vi: number): ()
	local d = VAULTS[vi] and VAULTS[vi].door
	if not d then return end
	local id = nat(N.NEAREST_SITE, d.x, d.y, d.z, 100.0, false, false)
	if type(id) == "number" and id > 0 and id < 4294967295 then
		SLOW.site_of[vi] = id
		local kind, state = SLOW.site_info(id)
		log_(string.format("robbery site of vault %d: %d, kind 0x%08X, state %s", vi, id, tonumber(kind) or 0, tostring(state)))
	end
end
function SLOW.close_bank(vi: number): ()
	if CFG.close_robbed_bank == false then return end
	local d = VAULTS[vi] and VAULTS[vi].door
	if d and (d.x + 960) ^ 2 + (d.y + 1240) ^ 2 < 3600 then return end -- the Big One manages its own closing
	if not SLOW.site_of[vi] then SLOW.site_remember(vi) end
	local id = SLOW.site_of[vi]
	if id then SLOW.close[vi] = { id = id, n = 0 } else log_("close bank " .. vi .. ": no robbery site found") end
end
function SLOW.close_tick(dt: number): ()
	SLOW.close_t = (SLOW.close_t or 0) - dt
	if SLOW.close_t > 0 then return end
	SLOW.close_t = 1.0
	for vi, c in pairs(SLOW.close) do
		c.n += 1
		local kind, before, sx, sy = SLOW.site_info(c.id)
		if kind then
			SLOW.close[vi] = nil
			SLOW.site_of[vi] = nil
			if SLOW.neighbour(vi, sx, sy) then
				log_("close bank " .. vi .. ": site " .. c.id .. " belongs to the bank next door, left open")
			elseif kind ~= SLOW.BANK_SITE then
				log_(string.format("close bank %d: site %d is not a bank (0x%08X)", vi, c.id, kind))
			elseif before == SLOW.SITE_ROBBED then
				log_("close bank " .. vi .. ": the game has it as robbed already")
			else
				nat(SLOW.N_SITE_STATE, c.id, SLOW.SITE_ROBBED)
				local _, after = SLOW.site_info(c.id)
				log_("close bank " .. vi .. ": site " .. c.id .. " state " .. tostring(before) .. " -> " .. tostring(after))
			end
		elseif c.n >= 60 then
			SLOW.close[vi] = nil
			log_("close bank " .. vi .. ": site " .. c.id .. " did not answer, left as it is")
		end
	end
end
-- During a game (story) mission the mod stays out of the way: no prompts, no wanted cap. A robbery that is already
-- running goes on. Adapted (changed) from Bank Heist Mod v1.1.0 by SIEMIPIER. Toggle: CFG.pause_in_missions (default on).
function SLOW.mission_pause(dt: number): boolean
	SLOW.mclock = (SLOW.mclock or 0) + dt
	SLOW.mission_t = (SLOW.mission_t or 0) - dt
	if SLOW.mission_t <= 0 then
		SLOW.mission_t = 0.5
		local st = (vise :: any).story
		if CFG.pause_in_missions ~= false and type(st) == "table" and type(st.is_mission_active) == "function" then
			local ok, on = pcall(st.is_mission_active)
			if ok and on == true then SLOW.mission_seen = SLOW.mclock end
		end
	end
	local busy = SLOW.mission_seen ~= nil and SLOW.mclock - SLOW.mission_seen < 3.0
	if SLOW.paused then
		if busy then return true end
		SLOW.paused = false
		log_("mission over: mod resumed")
		return false
	end
	if not busy or S.mode ~= "idle" or S.pending_open or next(S.robbed) ~= nil or HACK.on then return false end
	if SLOW.absolve_wait or (SLOW.clean_left or 0) > 0 or next(S.alarm_off) ~= nil or next(S.footage_off) ~= nil then return false end
	SLOW.paused = true
	log_("mission active: mod paused")
	if GUARD.hold then
		GUARD.hold = false
		nat(N.SET_MAX_WANTED, GUARD.max)
	end
	if GUARD.on then
		GUARD.on = false
		pcall(vise.storage.set, "alarm_guard", 0)
	end
	for slot, P in WP do if P.id then wp_drop(slot) end end
	pcall(yas_shop_close)
	pcall(yas_tick, false, false, false)
	S.hud_lines, STATUS.lines, STATUS.badges = {}, {}, nil
	ACQ.t, ACQ.m.t, S.toast_t, S.obj_t = 0, 0, 0, 0
	return true
end
SLOW.dopen = {}
function SLOW.door_open(ped, vi: number, v, dt: number): boolean
	local c = SLOW.dopen[vi]
	if not c then c = { t = 0.0, open = false }; SLOW.dopen[vi] = c end
	c.t -= dt
	if c.t > 0 then return c.open end
	c.t = 1.0
	DOOR_RAY_FLAGS = -1
	local ent = find_door(ped, v.door)
	DOOR_RAY_FLAGS = nil
	local id = ent and nat(N.DOOR_FROM_ENTITY, ent)
	if type(id) ~= "string" or id == "0x0000000000000000" or id == "0" then c.open = false return false end
	local r = nat(N.DOOR_GET_RATIO, id)
	local open = type(r) == "number" and math.abs(r) > 0.2
	if open ~= c.open then log_(string.format("vault %d door: open ratio %.2f (%s)", vi, r, open and "already open" or "closed")) end
	c.open = open
	return open
end
SLOW.N_INCIDENT = { "0xC6083B9EAAA46238", "h,i32,b->i32" }
SLOW.N_INCIDENT_OK = { "0x2BEDDB95C60D4E45", "i32,b->b" }
SLOW.N_DELETE_INCIDENT = { "0x9551F511A302F0F2", "i32->" }
SLOW.N_CANCEL_REPORTS = { "0x898F4E904B06F050", "->" }
SLOW.N_END_RESPONSE = { "0x9016459C981FF906", "h->" }
SLOW.N_CRIME_AREA = { "0xDF2317713B018019", "h,i32->b" }
SLOW.N_DISCARD_CRIMES = { "0x26C0FED09E467C98", "h->" }
SLOW.N_CLEAR_RECORD = { "0xDE5E897C76041647", "h,b->" }
function SLOW.absolve_tick(ped): ()
	if S.job_wanted then SLOW.absolve_wait = false; SLOW.clean_left = 0 return end
	local w = nat(N.GET_WANTED, ped)
	if type(w) == "number" and w > 0 then S.job_wanted = true; SLOW.absolve_wait = false return end
	if nat(N.WITNESSES, ped) == true then return end
	SLOW.absolve_wait = false
	SLOW.clean_crimes(ped, "nobody after you")
	SLOW.clean_left = 15
end
function SLOW.clean_again(ped, dt: number): ()
	if S.job_wanted then SLOW.clean_left = 0 return end
	SLOW.clean_t = (SLOW.clean_t or 0) + dt
	if SLOW.clean_t < 2.0 then return end
	SLOW.clean_t = 0.0
	SLOW.clean_left -= 1
	local w = nat(N.GET_WANTED, ped)
	if type(w) == "number" and w > 0 then S.job_wanted = true; SLOW.clean_left = 0 return end
	SLOW.LOGQ = true
	SLOW.clean_crimes(ped, "late check")
	SLOW.LOGQ = nil
end
function SLOW.clean_crimes(ped, why: string): ()
	local stars = nat(N.GET_WANTED, ped)
	if type(stars) == "number" and stars > 0 then return end
	nat(N.ABSOLVE, ped, 0, false)
	local function areas(): string
		local t = {}
		for ft = 0, 3 do t[#t + 1] = tostring(nat(SLOW.N_CRIME_AREA, ped, ft)) end
		return table.concat(t, "/")
	end
	local before = areas()
	nat(SLOW.N_DISCARD_CRIMES, ped)
	nat(SLOW.N_CLEAR_RECORD, ped, true)
	nat(SLOW.N_CANCEL_REPORTS)
	nat(SLOW.N_END_RESPONSE, ped)
	local gone = {}
	for kind = 0, 3 do
		for _, inactive in { false, true } do
			local id = nat(SLOW.N_INCIDENT, ped, kind, inactive)
			if type(id) == "number" and id > 0 and nat(SLOW.N_INCIDENT_OK, id, inactive) == true then
				nat(SLOW.N_DELETE_INCIDENT, id)
				gone[#gone + 1] = string.format("%d", id)
			end
		end
	end
	if #gone > 0 then log_("getaway: police call-out(s) removed: " .. table.concat(gone, ", ")) end
	if not SLOW.LOGQ or #gone > 0 then
		log_("getaway: witnesses and crimes cleared (" .. why .. "); in a crime area " .. before .. " -> " .. areas())
	end
end

local FREED_ON_LOAD = false
local shop_line: string? = nil

local FAR = { on = false, t = 1.0, r = 75.0 }
local EMPTY_LINES = {}
local function quiet_here(x: number, y: number, z: number): boolean
	if SLOW.debug then return false end
	if SLOW.heist.vi or SLOW.heist.focus or next(SLOW.heist.zones) ~= nil or next(SLOW.heist.responses) ~= nil or next(SLOW.heist.timers) ~= nil then return false end
	if S.mode ~= "idle" or S.pending_open or HACK.on or HACK.done > 0 or MAP.on or CFG.dev_keys then return false end
	if GUARD.on or GUARD.hold or #OPENED > 0 or ACQ.t > 0 or ACQ.m.t > 0 or S.toast_t > 0 or (S.obj_t or 0) > 0 then return false end
	if next(S.robbed) ~= nil or next(S.alarm_off) ~= nil or next(S.footage_off) ~= nil then return false end
	if YAS.list ~= nil or YAS.pick or COUNTER.ent ~= nil or HAND.ent ~= nil then return false end
	if SLOW.absolve_wait or (SLOW.clean_left or 0) > 0 then return false end
	if nearest_vault(x, y, z, FAR.r) then return false end
	if SHOP and dist(x, y, z, SHOP.x, SHOP.y, SHOP.z) <= FAR.r then return false end
	if PICK_SPOT and dist(x, y, z, PICK_SPOT.x, PICK_SPOT.y, PICK_SPOT.z) <= FAR.r then return false end
	return true
end

if UI then
	vise.on_tick(function(dt: number)
		UI_KEEP = math.max(0, UI_KEEP - (dt or 0))
		-- FAR.on = none of the 8 ZED vaults (nor the shop) is near. The Big One is not one of those vaults, so without
		-- SLOW.big_ui (set by the Big One adapter) the whole HUD slept there until an alarm or wanted level woke it.
		if FAR.on and UI_KEEP <= 0 and SLOW.big_ui ~= true then return end
		local ui_started = (type(os) == "table" and type(os.clock) == "function") and os.clock() or nil
		pcall(UI.tick, dt)
		if type(ui_started) == "number" and type(os) == "table" and type(os.clock) == "function" then
			local ui_ms = (os.clock() - ui_started) * 1000.0
			if ui_ms >= 5.0 then log_(string.format("[ZED_BankHeist] Luau phase hitch: UI.tick %.2fms", ui_ms)) end
		end
	end)
end

local function kit_text_tick(dt: number): ()
	if not CFG.kit_required then return end
	if not KIT.texted and not KIT.drill and (not CFG.kit_after_story or STORY.past(dt)) then
		KIT_T = KIT_T + dt
		if KIT_T >= CFG.yasmani_text_after then
			KIT.texted = true
			save_kit()
			if CFG.phone_text then phone_text() end
			notice("Yasmani", CFG.yasmani_words)
		end
	end
end

SLOW.vols = { 1.0, 0.75, 0.5, 0.25, 0.1, 0.0 }
SLOW.menu_t = 0.0
SLOW.SLOTS = {
	{ id = "drill", name = "Start drilling" },
	{ id = "ring_left", name = "Left ring" },
	{ id = "ring_right", name = "Right ring" },
	{ id = "stop", name = TEXT.drill_stop_hint },
	{ id = "interact", name = "Interact (Yasmani, alarm, hold-drill)" },
}
SLOW.DEF = {} :: { [string]: string }
for _, sl in SLOW.SLOTS do
	SLOW.DEF["key_" .. sl.id], SLOW.DEF["pad_" .. sl.id] = CFG["key_" .. sl.id], CFG["pad_" .. sl.id]
end
SLOW.KEYS = { "SPACE", "SHIFT", "CTRL", "LALT", "TAB", "CAPSLOCK", "MOUSE3", "MOUSE4", "MOUSE5",
	"NUMPAD0", "NUMPAD1", "NUMPAD2", "NUMPAD3", "NUMPAD4", "NUMPAD5", "NUMPAD6", "NUMPAD7", "NUMPAD8", "NUMPAD9",
	"F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12" } :: { string }
for c = string.byte("A"), string.byte("Z") do
	local ch = string.char(c)
	if not string.find("WASD", ch, 1, true) then table.insert(SLOW.KEYS, 1, ch) end
end
for d = 0, 9 do table.insert(SLOW.KEYS, tostring(d)) end
SLOW.PADS = { "A", "B", "X", "Y", "LB", "RB", "LT", "RT", "LS", "RS", "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT" }
function SLOW.bind_extra(): ()
	if SLOW.ex_k == CFG.key_interact and SLOW.ex_p == CFG.pad_interact then return end
	SLOW.ex_k, SLOW.ex_p = CFG.key_interact, CFG.pad_interact
	pcall(UI.input.bind, "extra", { CFG.key_interact }, { CFG.pad_interact }, CFG.key_interact, CFG.pad_interact)
end
function SLOW.load_keys(keys: any): ()
	local OLD = { key_ring_left = "Q", key_ring_right = "E", key_stop = "X", key_drill = "F",
		pad_ring_left = "LT", pad_ring_right = "RT", pad_stop = "B", pad_drill = "Y" }
	for k, e in keys do
		if type(k) == "string" and SLOW.DEF[k] ~= nil then
			if type(e) == "table" and type(e.v) == "string" and e.v ~= "" and e.file == SLOW.DEF[k] then
				CFG[k] = e.v
			elseif type(e) == "string" and e ~= "" and e ~= OLD[k] and SLOW.DEF[k] == OLD[k] then
				CFG[k] = e
			end
		end
	end
end
function SLOW.save_settings(): ()
	local keys = {}
	for k, def in SLOW.DEF do
		if CFG[k] ~= def then keys[k] = { v = CFG[k], file = def } end
	end
	pcall(vise.storage.set, "settings", { story_done = STORY.done, drill_volume = CFG.drill_sound_volume, hack_volume = CFG.hack_sound_volume, keys = keys,
		debug_overlay = SLOW.debug == true })
end
function SLOW.vol_label(): string
	local v = CFG.drill_sound_volume
	return v <= 0 and "Drill sound: off" or string.format("Drill sound: %d%%", math.floor(v * 100 + 0.5))
end
function SLOW.hack_vol_label(): string
	local v = CFG.hack_sound_volume
	return v <= 0 and "Hack sound: off" or string.format("Hack sound: %d%%", math.floor(v * 100 + 0.5))
end
function SLOW.key_label(sl: any): string
	if SLOW.cap and SLOW.cap.slot == sl then return sl.name .. ": hold the new key or button..." end
	return string.format("%s: %s  /  %s", sl.name, tostring(CFG["key_" .. sl.id]), SLOW.pad_label(tostring(CFG["pad_" .. sl.id])))
end
function SLOW.relabel(): ()
	local page = SLOW.page
	if not page then return end
	for _, sl in SLOW.SLOTS do page:set_label("key_" .. sl.id, SLOW.key_label(sl)) end
end
SLOW.PAGES = {
	{ id = "door", name = "Vault door (location)", loc = true },
	{ id = "pc", name = "Security PC (location)", loc = true },
	{ id = "server", name = "Server rack (location)", loc = true },
	{ id = "box", name = "Green vault box", sizes = { { "protect_width", "Width", 0.25, 1, 20 }, { "protect_depth", "Depth", 0.25, 1, 20 } } },
	{ id = "door", name = "Yellow drill start ring", sizes = { { "door_radius", "Radius", 0.25, 0.5, 5 } } },
	{ id = "cancel", name = "Orange drill cancel ring", sizes = { { "cancel_radius", "Radius", 0.25, 0.5, 8 } } },
	{ id = "pc", name = "Cyan security PC ring", sizes = { { "pc_radius", "Radius", 0.2, 0.4, 5 } } },
	{ id = "leave", name = "Purple witness ring", sizes = { { "leave_radius", "Radius", 10, 50, 300 } } },
}
SLOW.bank, SLOW.refresh, SLOW.size_def = 1, {}, {}
for _, pg in SLOW.PAGES do
	for _, sz in pg.sizes or {} do SLOW.size_def[sz[1]] = CFG[sz[1]] end
end
function SLOW.redraw(): ()
	for _, f in SLOW.refresh do f() end
end
-- locations move the vault's own point; boundaries only move their offset
function SLOW.move(pg: any, axis: string, d: number): ()
	local v = VAULTS[SLOW.bank]
	if not v then return end
	if pg.loc then
		local t = v[pg.id]
		if not t then return end
		t[axis] += d
		if t.hit then t.hit[axis] += d end
		v.moved = v.moved or {}
		v.moved[pg.id] = v.moved[pg.id] or { x = 0, y = 0, z = 0 }
		v.moved[pg.id][axis] += d
	else
		v.off = v.off or {}
		v.off[pg.id] = v.off[pg.id] or { x = 0, y = 0, z = 0 }
		v.off[pg.id][axis] += d
	end
	SLOW.redraw()
end
function SLOW.value(pg: any, axis: string): string
	local v = VAULTS[SLOW.bank]
	if not v or (pg.id == "pc" and not v.pc) or (pg.loc and not v[pg.id]) then return "-" end
	local t = pg.loc and v[pg.id] or SLOW.spot(v, pg.id)
	return string.format("%.2f", t[axis])
end
function SLOW.xyz_save(): ()
	local out = { sizes = {}, banks = {} }
	for k, def in SLOW.size_def do out.sizes[k] = { v = CFG[k], file = def } end
	for i, v in ipairs(VAULTS) do
		if v.off or v.moved then
			out.banks[tostring(i)] = { off = v.off, moved = v.moved }
			for kind, set in { offset = v.off, moved = v.moved } do
				for name, o in set or {} do
					vise.log(string.format("[ZED_BankHeist] xyz: bank %d %s %s = %.2f, %.2f, %.2f", i, name, kind, o.x, o.y, o.z))
				end
			end
		end
	end
	for k in SLOW.size_def do vise.log(string.format("[ZED_BankHeist] size: %s = %.2f", k, CFG[k])) end
	local ok = pcall(vise.storage.set, "xyz", out)
	notice("ZED_BankHeist", ok and "Positions and sizes saved." or "Could not save.")
end
-- back to the file's values for the selected bank and this page
function SLOW.xyz_reset(pg: any): ()
	local v = VAULTS[SLOW.bank]
	if not v then return end
	if pg.loc then
		local m = v.moved and v.moved[pg.id]
		if m then
			for _, axis in { "x", "y", "z" } do SLOW.move(pg, axis, -m[axis]) end
			v.moved[pg.id] = nil
		end
	elseif v.off then
		v.off[pg.id] = nil
	end
	for _, sz in pg.sizes or {} do CFG[sz[1]] = SLOW.size_def[sz[1]] end
	SLOW.redraw()
end
function SLOW.xyz_load(): ()
	local ok, saved = pcall(vise.storage.get, "xyz")
	if ok and type(saved) == "table" then
		for k, e in saved.sizes or {} do
			if SLOW.size_def[k] and math.abs(e.file - SLOW.size_def[k]) < 0.001 then CFG[k] = e.v end
		end
		for i, b in saved.banks or {} do
			local v = VAULTS[tonumber(i) :: number]
			if v then
				v.off = b.off
				v.moved = b.moved
				for name, m in b.moved or {} do
					local t = v[name]
					if t then
						for _, axis in { "x", "y", "z" } do
							t[axis] += m[axis]
							if t.hit then t.hit[axis] += m[axis] end
						end
					end
				end
			end
		end
	end
	SLOW.redraw()
end
function SLOW.xyz_menu(bridge: any): ()
	for n, pg in SLOW.PAGES do
		local page = bridge:add_menu("ZED_Bank_xyz_" .. n, "ZED_BankHeist: " .. pg.name, "X = east, Y = north, Z = up (metres)")
		local function bank_label(): string return "Bank " .. SLOW.bank .. " of " .. #VAULTS .. " (select to change)" end
		page:add_action("bank", bank_label(), "Which bank's values you are editing.", function()
			SLOW.bank = SLOW.bank % math.max(1, #VAULTS) + 1
			SLOW.redraw()
		end)
		table.insert(SLOW.refresh, function() page:set_label("bank", bank_label()) end)
		local function row(id: string, label: () -> string, run: () -> ())
			page:add_action(id, label(), "Applies at once. Press Save to keep it.", run)
			table.insert(SLOW.refresh, function() page:set_label(id, label()) end)
		end
		for _, axis in { "x", "y", "z" } do
			for _, d in { 0.1, -0.1 } do
				row(axis .. (d > 0 and "_up" or "_down"),
					function() return string.format("%s %s 0.1   (now %s)", string.upper(axis), d > 0 and "+" or "-", SLOW.value(pg, axis)) end,
					function() SLOW.move(pg, axis, d) end)
			end
		end
		for _, sz in pg.sizes or {} do
			local key, name, step, lo, hi = sz[1], sz[2], sz[3], sz[4], sz[5]
			for _, dir in { 1, -1 } do
				row(key .. (dir > 0 and "_up" or "_down"),
					function() return string.format("%s %s %s   (now %.2f, all banks)", name, dir > 0 and "+" or "-", tostring(step), CFG[key]) end,
					function()
						CFG[key] = math.clamp(CFG[key] + dir * step, lo, hi)
						SLOW.redraw()
					end)
			end
		end
		page:add_action("save", "Save", "Keeps all positions and sizes after a restart.", SLOW.xyz_save)
		page:add_action("reset", "Reset this page", "Back to the values in ZED_Bank.luau. Press Save to keep that.", function() SLOW.xyz_reset(pg) end)
	end
end
do
	SLOW.debug = CFG.debug_overlay == true
	local okd, saved = pcall(vise.storage.get, "settings")
	if okd and type(saved) == "table" then
		if saved.story_done == true then STORY.done = true end
		if type(saved.drill_volume) == "number" then CFG.drill_sound_volume = math.clamp(saved.drill_volume, 0, 1) end
		if type(saved.hack_volume) == "number" then CFG.hack_sound_volume = math.clamp(saved.hack_volume, 0, 1) end
		if type(saved.keys) == "table" then SLOW.load_keys(saved.keys) end
		SLOW.bind_extra()
		SLOW.rebind = true
	end
	local okm, MB = pcall(require, "menu_bridge")
	if okm and type(MB) == "table" and type((vise :: any).menu) == "table" then
		local okb, err = pcall(function()
			local bridge = MB.new()
			local page = bridge:add_menu("bank_heist_mod", "ZED_BankHeist", "ZED_BankHeist settings are separated by category.")
			SLOW.bridge, SLOW.page = bridge, page

			-- Category implementations are separate files to keep this entrypoint below VISE's source limit.
			local mission = bridge:add_menu("ZED_Bank_cat_mission", "ZED_BankHeist: Mission", "Story progression and mission access.")
			local inventory = bridge:add_menu("ZED_Bank_cat_inventory", "ZED_BankHeist: Inventory", "Vault equipment and supplies.")
			local audio = bridge:add_menu("ZED_Bank_cat_audio", "ZED_BankHeist: Audio", "Sound volume controls.")
			local debug = bridge:add_menu("ZED_Bank_cat_debug", "ZED_BankHeist: Debug & Visuals", "Diagnostic overlays and visual debugging.")
			local controls = bridge:add_menu("ZED_Bank_cat_controls", "ZED_BankHeist: Controls", "Keyboard and controller bindings.")

			local MissionMenu = require("ZED_Bank_menu_mission")
			local InventoryMenu = require("ZED_Bank_menu_inventory")
			local AudioMenu = require("ZED_Bank_menu_audio")
			local DebugMenu = require("ZED_Bank_menu_debug")
			local ControlsMenu = require("ZED_Bank_menu_controls")
			local menu_context = {
				STORY = STORY, SLOW = SLOW, CFG = CFG, KIT = KIT, YAS = YAS,
				yas_give = yas_give, notice = notice, log_ = log_,
			}
			MissionMenu(mission, menu_context)
			InventoryMenu(inventory, menu_context)
			AudioMenu(audio, menu_context)
			DebugMenu(debug, menu_context)
			ControlsMenu(controls, menu_context)

			SLOW.xyz_menu(bridge)
			bridge:sync(true)
		end)
		if not okb then
			SLOW.bridge, SLOW.page = nil, nil
			log_("settings menu not available: " .. tostring(err))
		end
	end
end
function SLOW.capture_tick(dt: number): ()
	local c = SLOW.cap
	if not c then return end
	c.t -= dt
	if c.t <= 0 then
		SLOW.cap = nil
		SLOW.relabel()
		notice("ZED_BankHeist", "No new key for " .. c.slot.name .. ": it stays " .. tostring(CFG["key_" .. c.slot.id]) .. " / "
			.. tostring(CFG["pad_" .. c.slot.id]) .. ".")
		return
	end
	local found, pad = nil :: string?, false
	for _, k in SLOW.KEYS do
		if key_name(k) then
			found = k
			break
		end
	end
	if not found and pad_on() then
		for _, b in SLOW.PADS do
			if SLOW.pad_val(b) > 0.5 then
				found, pad = b, true
				break
			end
		end
	end
	if found and found == c.cand and pad == c.pad then
		c.hold += dt
	else
		c.cand, c.pad, c.hold = found, pad, 0.0
	end
	if found and c.hold >= 1.0 then
		CFG[(pad and "pad_" or "key_") .. c.slot.id] = found
		SLOW.cap, SLOW.rebind = nil, true
		SLOW.relabel()
		SLOW.save_settings()
		log_("settings: " .. c.slot.name .. " = " .. found)
		notice("ZED_BankHeist", c.slot.name .. " is now " .. found .. ".")
	end
end
function SLOW.menu_tick(dt: number): ()
	local b = SLOW.bridge
	if not b then return end
	SLOW.capture_tick(dt)
	SLOW.bind_extra()
	SLOW.menu_t += dt
	if SLOW.menu_t < 1.0 then return end
	SLOW.menu_t = 0.0
	pcall(function()
		b:poll()
		if SLOW.page then SLOW.page:set_toggle("story_done", STORY.done) end
		b:sync()
	end)
end
function SLOW.pad_log(): ()
	local inp = vise.input :: any
	local okc, c = pcall(inp.pad_connected)
	local function q(f: any): string
		if type(f) ~= "function" then return "?" end
		local ok, v = pcall(f)
		return ok and tostring(v) or "?"
	end
	SLOW.pad_seen = okc and c == true
	log_(string.format("controller: connected=%s backend=%s type=%s name=%s", tostring(okc and c), q(inp.pad_backend),
		q(inp.pad_type), q(inp.pad_name)))
end
pcall(SLOW.pad_log)

-- Sinfrontera Big One adapter: isolated mission state, no access to ZED's
-- eight-bank SLOW/S/KIT/VAULTS tables except the read-only kit entitlement.
local BIG = require("ZED_Bank_big_adapter")({
	SLOW = SLOW, N = N, KIT = KIT, WP = WP, SHOP = SHOP, CFG = CFG,
	log_ = log_, nat = nat, dist = dist, player = player,
	anim_once = anim_once, anim_params = anim_params, j32 = j32,
	pad_axis = pad_axis, pad_down = pad_down, pad_just = pad_just, pad_on = pad_on,
	notice = notice, toast = toast, world_prompt = world_prompt, wp_drop = wp_drop,
	yas_say = yas_say, VAULTS = VAULTS, get_shop = function() return SHOP end,
})

local function ZED_Bank_perf_clock(): number?
	if type(os) == "table" and type(os.clock) == "function" then
		local ok, value = pcall(os.clock)
		if ok and type(value) == "number" then return value end
	end
	return nil
end
local function ZED_Bank_perf_report(label: string, started: number?): ()
	if started == nil then return end
	local ended = ZED_Bank_perf_clock()
	if ended == nil then return end
	local ms = (ended - started) * 1000.0
	if ms >= 5.0 then
		log_(string.format("[ZED_BankHeist] Luau phase hitch: %s %.2fms", label, ms))
	end
end

vise.on_tick(function(dt: number)
	local main_perf_started = ZED_Bank_perf_clock()
	audio_probe_tick(dt or 0)
	snd_success_flush()
	WP.kit.want, WP.buy.want = false, false
	if S.toast_t > 0 then S.toast_t = S.toast_t - (dt or 0) end
	if (S.obj_t or 0) > 0 then S.obj_t -= (dt or 0) end
	local menu_perf_phase = ZED_Bank_perf_clock()
	SLOW.menu_tick(dt or 0)
	ZED_Bank_perf_report("menu and capture", menu_perf_phase)
	if not SLOW.pad_seen and SLOW.menu_t == 0.0 and pad_on() then pcall(SLOW.pad_log) end
	if not vise.native.available() then return end
	local ped = player()
	if not ped then return end
	local x, y, z = nat(N.GET_ENTITY_COORDS, ped, true)
	if type(x) ~= "number" then return end
	-- a loaded save usually gives the player a new ped: forget what belonged to the old world
	if SLOW.ped ~= nil and SLOW.ped ~= ped then
		log_("new player ped (save loaded or character switched): resetting the mod's session state")
		if BIG and BIG.ready then pcall(BIG.player_changed, SLOW.ped) end
		snd_stop()
		snd_alarm_stop()
		snd_hack_stop()
		remove_drill_prop()
		ANIM_STATE.playing, ANIM_STATE.heading, ANCHOR = false, nil, nil
		S.mode, S.vault, S.pending_open, S.progress = "idle", nil, nil, 0.0
		if SLOW.fixed("reset_paid") then SLOW.paid = nil end
		for _, t in { S.server_ent, S.server_looked, OPENED } do table.clear(t) end
		if not SLOW.fixed("keep_heat") then SLOW.clear_heat() end
		HACK.on, HACK.t, HACK.done = false, 0.0, 0.0
		if GUARD.hold then nat(N.SET_MAX_WANTED, GUARD.max) end
		GUARD.on, GUARD.hold = false, false
		pcall(vise.storage.set, "alarm_guard", 0)
		SLOW.absolve_wait, SLOW.clean_left = false, 0
		S.calm = 0.0 -- a switched character must prove it has no stars first
		S.job = nil
		save_state()
	end
	SLOW.ped = ped

	local big_perf_phase = ZED_Bank_perf_clock()
	if BIG and BIG.ready then
		local ok_big, err_big = pcall(BIG.tick, ped, x, y, z, dt or 0)
		if not ok_big then log_("[Big One] tick failed: " .. tostring(err_big)) end
	end
	ZED_Bank_perf_report("Sinfrontera Big One", big_perf_phase)

	if not FREED_ON_LOAD then
		FREED_ON_LOAD = true
		local dh = j32(DRILL_DICT)
		for _, c in ipairs({ DRILL_ENTER, DRILL_EXIT, DRILL_CLIPS[1], DRILL_CLIPS[2], DRILL_CLIPS[3] }) do
			if nat(N.IS_PLAYING_ANIM, ped, dh, j32(c), 3) == true then
				nat(N.CLEAR_TASKS, ped, false, false)
				log_("freed Lucia from a drill clip left over from before the reload")
				break
			end
		end
	end
	if not NAMES_RESOLVED then pcall(resolve_names) end
	if SLOW.mission_pause(dt or 0) then return end
	FAR.t = FAR.t + (dt or 0)
	if FAR.t >= 0.5 then
		FAR.t = 0.0
		local was = FAR.on
		FAR.on = quiet_here(x, y, z)
		if FAR.on and not was then
			for slot, P in WP do if P.id then wp_drop(slot) end end
			pcall(yas_tick, false, false, false)
			S.hud_lines, STATUS.lines, STATUS.badges = EMPTY_LINES, EMPTY_LINES, nil
			SLOW.responding_esp_items, SLOW.responding_esp_status, SLOW.helicopter_path_esp_items = {}, {}, {}
			UI_KEEP = math.max(UI_KEEP, 1.0)
		end
	end
	if FAR.on then
		kit_text_tick(dt or 0)
		if not MAP.on then return end
		FAR.on, FAR.t = false, 0.0
	end
	MAP.fire = nil

	phone_relabel()
	if CFG.kit_required then
		kit_text_tick(dt or 0)
		local near_shop = SHOP ~= nil and S.mode == "idle"
			and dist(x, y, z, SHOP.x, SHOP.y, SHOP.z) <= (SHOP.sign and 12.0 or CFG.shop_radius)
		if UI then
			local want_drill = KIT.texted and not KIT.drill and PICK_SPOT ~= nil
				and dist(x, y, z, PICK_SPOT.x, PICK_SPOT.y, PICK_SPOT.z) <= 40.0
			COUNTER.retry = math.max(0, COUNTER.retry - (dt or 0))
			if COUNTER.ent and not (vise.native.handle_valid(COUNTER.ent) and nat(N.ENTITY_EXISTS, COUNTER.ent) == true) then
				COUNTER.ent, COUNTER.kit = nil, false
			end
			if want_drill and not COUNTER.ent and not HAND.ent and COUNTER.retry <= 0 and (COUNTER.fails or 0) < 30 then
				if not COUNTER.spawn(ped) then COUNTER.retry = 1.0 end
			elseif not want_drill and COUNTER.kit and not YAS.pick then
				counter_remove()
			end
			YAS.at_counter = COUNTER.kit and COUNTER.ent ~= nil
			if YAS.at_counter and near_shop and KIT.texted and not KIT.drill and not YAS.pick then
				world_prompt("kit", 1, PICK_SPOT, COUNTER.fit.fwd, COUNTER.fit.up + 0.15, "TAKE THE VAULT KIT", dt or 0)
				if key_name(CFG.key_interact) or SLOW.pad_val(CFG.pad_interact) > 0.5 then yas_give() end
			end
			if near_shop and KIT.drill and YAS.list == nil and not YAS.pick and ACQ.t <= 0 and PICK_SPOT then
				world_prompt("buy", 1, PICK_SPOT, COUNTER.fit.fwd, COUNTER.fit.up + 0.15, "BUY DRILL CHARGES", dt or 0)
				if key_name(CFG.key_interact) or SLOW.pad_val(CFG.pad_interact) > 0.5 then yas_open_list() end
			end
			local placing = want_drill and not YAS.at_counter and (COUNTER.fails or 0) < 30
			local at_spot = (not YAS.at_counter and not placing)
				or (YAS.at_counter and not WP.kit.id and dist(x, y, z, PICK_SPOT.x, PICK_SPOT.y, PICK_SPOT.z) <= 1.5)
			yas_tick(near_shop, at_spot, not WP.buy.id)
			if YAS.pick then
				YAS.pick = false
				wp_drop("kit")
				if YAS.take then YAS.take:hide() end
				if YAS.buy then YAS.buy:hide() end
				local ok, done = pcall(COUNTER.pickup, ped)
				if COUNTER.pace then COUNTER.pace(ped, nil) end -- also after an error: she must never stay slow
				ANIM_STATE.each, HAND.custom = nil, nil
				if not (ok and done) then
					log_("pickup: did not play through (" .. tostring(done) .. ")")
					pcall(hand_remove)
					pcall(counter_remove)
				end
				if ok and done == "retry" then
					YAS.take_back() -- the desk was out of reach: the drill stays there and can be taken again
					toast("Get closer to the desk")
				else
					yas_say(TEXT.yas_kit_short)
					ACQ.title, ACQ.sub = "VAULT KIT ACQUIRED", string.format("DRILL + %d CHARGES", CFG.kit_gift_charges)
					ACQ.t = ACQ.len
				end
			end
		elseif near_shop then
				if not KIT.drill then
					shop_line = string.format(TEXT.hint_take, btn(CFG.key_interact, CFG.pad_interact), CFG.kit_gift_charges)
					if (SLOW.key_just(CFG.key_interact) or pad_just(CFG.pad_interact)) then
						KIT.drill = true
						KIT.charges = KIT.charges + CFG.kit_gift_charges
						KIT.texted = true
						save_kit()
						notice("Yasmani", "Here. The drill stays yours. Charges run out - come back for more.")
					end
				else
					shop_line = string.format((string.gsub(TEXT.hint_buy, "%%s", btn(CFG.key_interact, CFG.pad_interact), 1)),
						CFG.charges_per_pack, CFG.charge_price, KIT.charges)
					if (SLOW.key_just(CFG.key_interact) or pad_just(CFG.pad_interact)) then
						local result = YAS.pay(CFG.charge_price)
						if result == "bank_unread" then
							toast(TEXT.bank_unread)
						elseif result == "unread" then
							toast(TEXT.no_cash_read_long)
						elseif result == "poor" then
							toast(string.format("Not enough money: $%d needed.", CFG.charge_price))
						elseif result == "ok" then
							KIT.charges = KIT.charges + CFG.charges_per_pack
							save_kit()
							toast(string.format(TEXT.bought_long, CFG.charges_per_pack, KIT.charges))
						else
							toast(TEXT.purchase_no)
						end
					end
				end
			end
		end

	DOOR_KEEP_T = DOOR_KEEP_T + 1
	for i = 1, #OPENED do
		local r = OPENED[i]
		if r.door_id and r.sign and DOOR_KEEP_T % 20 == 0 then
			nat(N.DOOR_SET_RATIO, r.door_id, r.sign * 1.0, false, 2)
		end
		if r.hold and r.target then
			local step = (CFG.rot_radians and math.rad(CFG.door_swing_deg) or CFG.door_swing_deg) / CFG.door_swing_seconds * (dt or 0)
			local d = r.target - r.hold[3]
			if math.abs(d) <= step then r.hold[3] = r.target else r.hold[3] = r.hold[3] + (d > 0 and step or -step) end
		end
		if r.hold then
			pcall(vise.native.call, N.SET_ROT[1], N.SET_ROT[2], r.ent, r.hold[1], r.hold[2], r.hold[3], 2, true)
		end
	end
	for i = #OPENED, 1, -1 do
		local r = OPENED[i]
		if r.closing and r.hold and r.hold[3] == r.target then
			nat(N.SET_COLLISION, r.ent, true, true, true)
			table.remove(OPENED, i)
		end
	end

	if S.pending_open and S.mode == "idle" then
		local pv = VAULTS[S.pending_open]
		if not pv then
			S.pending_open = nil
		else
			local hd = pv.door.h
			local fx, fy = -math.sin(hd), math.cos(hd)
			local rx, ry = math.cos(hd), math.sin(hd)
			local dx, dy = x - pv.door.x, y - pv.door.y
			local ahead, side = dx * fx + dy * fy, dx * rx + dy * ry
			if ahead <= -CFG.open_step_back or math.abs(side) >= 1.3 or dist(x, y, z, pv.door.x, pv.door.y, pv.door.z) > 4 then
				S.pending_open = nil
				local opened = open_door(ped, pv.door, pv)
				if (not opened) and CFG.teleport_fallback and pv.inside then
					nat(N.SET_COORDS, ped, pv.inside.x, pv.inside.y, pv.inside.z, false, false, false, 0.0)
					nat(N.SET_ENTITY_HEADING, ped, pv.inside.h)
				end
			end
		end
	end

	local lines = SLOW.lines
	table.clear(lines)
	STATUS.badges = nil
	WP.drill.want, WP.pc.want, WP.box.want = false, false, false
	if shop_line then lines[#lines + 1] = shop_line end
	shop_line = nil
	local v, vi, vd = nearest_vault(x, y, z, CFG.alarm_link_radius)

	local at_pc = v and v.pc and (not S.alarm_off[vi] or (CFG.pc_wipes_cameras and not S.footage_off[vi]))
		and SLOW.cooling(vi) <= 0
		and not SLOW.heist.rung[vi]
		and S.mode == "idle"
		and SLOW.to(v, "pc", x, y, z) <= (v.pc.r or CFG.pc_radius) + (HACK.on and 0.8 or 0)
	if at_pc and HACK.on then
		HACK.t = HACK.t + (dt or 0) / CFG.pc_seconds
		if HACK.t >= 1 then
			HACK.on, HACK.t, HACK.done = false, 0.0, 1.6
			snd_hack_stop()
			snd_success(v.pc.x, v.pc.y, v.pc.z)
			S.alarm_off[vi] = true
			if CFG.pc_wipes_cameras then
				S.footage_off[vi] = true
				ACQ.tell(TEXT.security_off, TEXT.security_off_sub, false, TEXT.security_off_long)
				log_("recordings: wiped at the security PC, vault " .. vi)
			end
			save_state()
			log_("alarm disabled at the security PC, vault " .. vi)
		end
	elseif at_pc then
		local pressed = world_prompt("pc", vi, v.pc, 0, v.pc.auto and 1.0 or 0.3, CFG.pc_wipes_cameras and "DISABLE ALARM AND CAMERAS" or "DISABLE THE VAULT ALARM", dt or 0)
		if pressed then
			HACK.on, HACK.t, HACK.done = true, 0.0, 0.0
			snd_hack(v.pc.x, v.pc.y, v.pc.z)
		elseif not WP.pc.id then
			if (key_name(CFG.key_interact) or pad_down(CFG.pad_interact)) then
				HACK.on, HACK.t, HACK.done = true, 0.0, 0.0
				snd_hack(v.pc.x, v.pc.y, v.pc.z)
			else
				lines[#lines + 1] = string.format(CFG.pc_wipes_cameras and TEXT.hint_hack_all or TEXT.hint_hack, btn(CFG.key_interact, CFG.pad_interact))
			end
		end
	elseif HACK.on then
		HACK.on, HACK.t = false, 0.0
		snd_hack_stop()
		ACQ.tell(TEXT.hack_stop, TEXT.hack_stop_sub, true, TEXT.hack_stop_long)
	end

	if S.mode == "idle" then
		if v and SLOW.to(v, "door", x, y, z) <= (v.auto_door and 2.2 or CFG.door_radius) then
			if S.robbed[vi] then
				lines[#lines + 1] = TEXT.vault_is_open
			elseif SLOW.door_open(ped, vi, v, dt or 0) then
				lines[#lines + 1] = TEXT.vault_already
			elseif is_jason(ped) and not CFG.jason_can_drill then
				lines[#lines + 1] = TEXT.only_lucia
			elseif CFG.kit_required and not KIT.drill then
				lines[#lines + 1] = TEXT.no_drill
			elseif SLOW.cooling(vi) > 0 then
				lines[#lines + 1] = string.format(TEXT.cooldown, math.ceil(SLOW.cooling(vi) / 60))
			elseif CFG.kit_required and KIT.charges < 1 and not (SLOW.paid_vaults and SLOW.paid_vaults[tostring(vi)]) then
				lines[#lines + 1] = TEXT.no_charges
			else
				local pn = CFG.kit_required and KIT.charges or -1
				if pn ~= SLOW.ptext_n then
					SLOW.ptext_n = pn
					SLOW.ptext = TEXT.drill_prompt .. (CFG.kit_required
						and string.format(TEXT.drill_prompt_charges, KIT.charges, KIT.charges == 1 and "" or "S") or "")
				end
				local ptext = SLOW.ptext
				local ppressed = drill_prompt(vi, v.door, ptext, dt or 0)
				if not DRILL_P.id then
					lines[#lines + 1] = string.format(TEXT.hint_drill, btn(CFG.key_drill, CFG.pad_drill))
						.. (CFG.kit_required and string.format("  [%d charge%s]", KIT.charges, KIT.charges == 1 and "" or "s") or "")
				end
				if (ppressed or key_name(CFG.key_drill) or SLOW.pad_val(CFG.pad_drill) > 0.5) then
					if v.auto_door then
						v.door = { x = x, y = y, z = z, h = nat(N.GET_ENTITY_HEADING, ped) or 0.0 }
						v.auto_door = nil
						save_vaults()
					end
					if v.door.z then
						nat(N.SET_COORDS, ped, v.door.x, v.door.y, v.door.z, false, false, false, 0.0)
					end
					nat(N.SET_ENTITY_HEADING, ped, v.door.h)
					local placed_start = false
					do
						local sx, sy, sz = nat(N.GET_ENTITY_COORDS, ped, true)
						if type(sx) == "number" then
							-- ignore where the player stood sideways: line up with the vault's door spot
							local rx, ry = math.cos(v.door.h), math.sin(v.door.h)
							local lat = (sx - v.door.x) * rx + (sy - v.door.y) * ry - CFG.stand_side - (CFG.enter_anim and CFG.enter_side or 0)
							sx, sy = sx - lat * rx, sy - lat * ry
							log_(string.format("start: sideways correction %.2f m", -lat))
							LAST_HIT = nil
							DOOR_RAY_FLAGS = -1
							find_door(ped, { x = sx, y = sy, z = sz, h = v.door.h })
							DOOR_RAY_FLAGS = nil
							local hp = LAST_HIT
							if hp and (hp[1] ~= 0 or hp[2] ~= 0) then
								local dx, dy = hp[1] - sx, hp[2] - sy
								local d = math.sqrt(dx * dx + dy * dy)
								log_(string.format("start: door surface %.2f m ahead", d))
								if d > 0.05 and d < 3.0 then
									-- without the kneel-down clip nothing walks her forward, so place her at the drilling distance
										local want = (CFG.kneel_dist or 0.5) + (CFG.enter_anim and CFG.walk_in or 0)
									local k = want / d
									nat(N.SET_COORDS, ped, hp[1] - dx * k, hp[2] - dy * k, sz, false, false, false, 0.0)
									nat(N.SET_ENTITY_HEADING, ped, v.door.h)
									placed_start = true
								end
							end
						end
					end
					do
						local before = nat(N.GET_SELECTED_WEAPON, ped)
						local unarmed = nat(N.UNARMED_HASH, ped)
						if type(unarmed) ~= "number" or unarmed == 0 then unarmed = 0xA2719263 end
						if type(before) == "number" and before ~= unarmed then
							nat(N.SET_CURRENT_WEAPON, ped, unarmed, true, 0, false, false, 0)
							log_(string.format("holster: weapon 0x%08X -> 0x%08X", before,
								tonumber(nat(N.GET_SELECTED_WEAPON, ped)) or 0))
						end
					end
					SLOW.paid_vaults = SLOW.paid_vaults or {}
					if S.progress_vault ~= vi then
						if S.progress_vault then
							S.vault_progress[S.progress_vault] = S.progress
						end
						S.progress = S.vault_progress[vi] or 0.0
						S.progress_vault = vi
					end
					if CFG.kit_required and SLOW.fixed("drill_cost") and not SLOW.paid_vaults[tostring(vi)] then
						KIT.charges = math.max(0, KIT.charges - 1)
						SLOW.paid_vaults[tostring(vi)] = true
						SLOW.paid = vi
						save_kit()
					end
					S.mode = "drilling"
					S.vault = vi
					use_drill_fit(v)
					mg_reset()
					if CFG.drill_anim and CFG.anim_back ~= 0 and not placed_start then
						local bx, by, bz = nat(N.OFFSET_IN_WORLD, ped, 0.0, -CFG.anim_back, 0.0)
						if type(bx) == "number" then
							nat(N.SET_COORDS, ped, bx, by, bz, false, false, false, 0.0)
							nat(N.SET_ENTITY_HEADING, ped, v.door.h)
						end
					end
					do
						local ax, ay, az = nat(N.GET_ENTITY_COORDS, ped, true)
						ANCHOR = type(ax) == "number" and { x = ax, y = ay, z = az, h = v.door.h } or nil
					end
					if play_drill_anim(ped) then
						spawn_drill_prop(ped)
					else
						nat(N.SCENARIO, ped, CFG.weld_scenario, -1, true, 0, v.door.h, false)
					end
					log_(string.format("drilling started at vault %d (anim=%s)", vi, tostring(ANIM_STATE.playing)))
				end
			end
		end
	elseif S.mode == "drilling" then
		local cur = VAULTS[S.vault]
		local lh = ANCHOR and ANCHOR.h or ANIM_STATE.heading
		if CFG.lock_heading and lh and ANIM_STATE.playing then
			local now = nat(N.GET_ENTITY_HEADING, ped)
			if type(now) == "number" then
				local d = math.abs((now - lh + math.pi) % (2 * math.pi) - math.pi)
				if d > 0.05 then
					nat(N.SET_ENTITY_HEADING, ped, lh)
					ANIM_STATE.drift_n = (ANIM_STATE.drift_n or 0) + 1
					if ANIM_STATE.drift_n % 60 == 1 then
						local back = nat(N.GET_ENTITY_HEADING, ped)
						log_(string.format("lucia heading: drifted %d deg, after reset %s", math.floor(math.deg(d) + 0.5),
							type(back) == "number" and string.format("%d deg off", math.floor(math.deg(math.abs((back - lh + math.pi) % (2 * math.pi) - math.pi)) + 0.5)) or "?"))
					end
				end
			end
		end
		if not cur or SLOW.to(cur, "cancel", x, y, z) > CFG.cancel_radius then
			stop_drilling(ped, TEXT.drill_moved)
		elseif (function()
			local clash = SLOW.fixed("key_clash")
			local function hit(k: string): boolean
				return not (clash and string.upper(k) == string.upper(CFG.key_drill)) and key_name(k)
			end
			if hit(CFG.back_key) or hit(CFG.key_stop) then return true end
			for _, k in CFG.stop_keys do
				if hit(k) then return true end
			end
			return pad_just(CFG.pad_stop) and not (clash and CFG.pad_stop == CFG.pad_drill)
		end)() then
			stop_drilling(ped, TEXT.drill_stopped_long, true)
		elseif CFG.drill_minigame then
			local mg_line = mg_tick(dt or 0)
			if not (UI and CFG.native_gauges) then lines[#lines + 1] = mg_line end
			snd_listener()
			PROP.fresh = nil
			if MG.jammed_now then
				MG.jammed_now = false
				snd_stop()
				snd_once("drill_jam")
			end
			local inside = MG.ina and MG.inb
			local want = inside and "drill_run" or "drill_strain"
			if want == SND.want then
				SND.hold = (SND.hold or 0) + (dt or 0)
			else
				SND.want, SND.hold = want, 0
			end
			if MG.jam > 0 then
				snd_loop("")
			elseif SND.cur == "" then
				snd_loop("drill_run")
			elseif SND.hold >= CFG.sound_switch_delay then
				snd_loop(want)
			else
				snd_loop(SND.cur)
			end
			shake_drill(MG.jam <= 0)
			if S.progress >= 0.05 and not S.alarm_off[S.vault] and not SLOW.heist.rung[S.vault] then
				SLOW.trip_vault_alarm(S.vault, ped, x, y, z, false, false)
				ACQ.tell(TEXT.vault_alarm, nil, true, TEXT.vault_alarm_long)
			end
			if S.progress >= 1.0 then open_vault(ped, S.vault) end
		elseif (key_name(CFG.key_drill) or pad_down(CFG.pad_drill)) then
			S.progress = math.min(1.0, S.progress + (dt or 0) / CFG.drill_seconds)
			SLOW.hold_paused, SLOW.hold_t = false, 0.3
			snd_listener()
			snd_loop("drill_run")
			PROP.fresh = nil
			shake_drill(true)
			if ANIM_STATE.playing then
				ANIM_STATE.check = (ANIM_STATE.check or 0) + (dt or 0)
				if ANIM_STATE.check >= 1.0 then
					ANIM_STATE.check = 0
					local dh, ch = j32(DRILL_DICT), j32(ANIM_STATE.clip)
					if nat(N.IS_PLAYING_ANIM, ped, dh, ch, 3) ~= true then
						nat(N.PLAY_SCRIPTED_ANIM, ped, anim_params(dh, ch, { name = "loop", dur = -1, flags = 1 }))
						log_("drill anim: restarted " .. ANIM_STATE.clip)
					end
				end
			end
			if S.progress >= 0.05 and not S.alarm_off[S.vault] and not SLOW.heist.rung[S.vault] then
				SLOW.trip_vault_alarm(S.vault, ped, x, y, z, false, false)
				ACQ.tell(TEXT.vault_alarm, nil, true, TEXT.vault_alarm_long)
			end
			if S.progress >= 1.0 then open_vault(ped, S.vault) end
		else
			SLOW.hold_paused, SLOW.hold_t = true, 0.3
			snd_stop()
			shake_drill(false)
		end
	end

	local bv, bvi, bd = nearest_vault(x, y, z, CFG.leave_radius + 100)
	local hold_now = false
	do
		local want = bv ~= nil and SLOW.in_bank(bv, x, y, z) and S.alarm_off[bvi] == true
		GUARD.t = GUARD.t + (dt or 0)
		if want and (not GUARD.on or GUARD.t >= 2.0) then
			GUARD.on, GUARD.t, GUARD.n = true, 0.0, GUARD.n + 1
			pcall(vise.storage.set, "alarm_guard", GUARD.n)
		elseif not want and GUARD.on then
			GUARD.on = false
			pcall(vise.storage.set, "alarm_guard", 0)
		end
	end
	if S.reported then
		S.reported_t += (dt or 0)
		-- over once the stars are gone and nobody is still reporting
		if S.reported_t > 5.0 and nat(N.GET_WANTED, ped) == 0 and nat(N.WITNESSES, ped) ~= true then
			S.reported = false
		end
	elseif bv and SLOW.to(bv, "leave", x, y, z) <= CFG.leave_radius and (S.alarm_off[bvi] or S.robbed[bvi]) and nat(N.WITNESSES, ped) == true then
		S.reported, S.reported_t = true, 0.0
		SLOW.absolve_wait, SLOW.clean_left = false, 0
		if GUARD.hold then
			GUARD.hold = false
			nat(N.SET_MAX_WANTED, GUARD.max)
		end
		log_("witness report: protection off, the game decides the wanted level")
	end
	-- how long this character has had no stars; the protection never starts on a wanted player
	S.calm = nat(N.GET_WANTED, ped) == 0 and (S.calm or 0) + (dt or 0) or 0.0
	if bv and SLOW.in_bank(bv, x, y, z) then
		if bv.server and not S.footage_off[bvi] and SCAN_ACC + (dt or 0) >= 0.5 then
			local ent = S.server_ent[bvi]
			if not bv.server.auto and not S.server_looked[bvi] and not (ent and vise.native.handle_valid(ent)) then
				S.server_looked[bvi] = true
				ent = find_server(ped, bv)
				S.server_ent[bvi] = ent
			end
			if ent and nat(N.DAMAGED_BY_PED, ent) == true then
				S.footage_off[bvi] = true
				save_state()
				ACQ.tell(TEXT.rec_gone, TEXT.rec_gone_sub, false, TEXT.rec_gone_long)
				log_("recordings: server entity damaged")
			end
		end
		if not S.footage_off[bvi] and nat(N.SHOOTING, ped) == true then
			local m, hp = aim_ray(ped)
			local ms = type(m) == "string" and ("0x" .. string.upper(string.sub(m, 3))) or nil
			local is_rack = false
			for _, k in ipairs(RACK_KEYS) do if ms == k then is_rack = true end end
			local sv = bv.server
			if not is_rack and hp and sv and sv.hit and not sv.auto
				and dist(hp.x, hp.y, hp.z, sv.hit.x, sv.hit.y, sv.hit.z) <= 1.0 then is_rack = true end
			if (S.shot_log_t or 0) <= 0 then
				S.shot_log_t = 1.0
				log_(string.format("shot in bank: hit model %s at (%s)", tostring(ms),
					hp and string.format("%.1f, %.1f, %.1f", hp.x, hp.y, hp.z) or "-"))
			end
			if is_rack then
				S.footage_off[bvi] = true
				save_state()
				ACQ.tell(TEXT.rec_gone, TEXT.rec_gone_sub, false, TEXT.rec_gone_long)
				log_("recordings: shot the server rack (" .. tostring(ms) .. ")")
			end
		end
		S.shot_log_t = (S.shot_log_t or 0) - (dt or 0)
		local w = nat(N.GET_WANTED, ped)
		local wit = nat(N.WITNESSES, ped) == true
		if type(w) == "number" and (w ~= S.last_wanted or wit ~= S.last_wit) then
			log_(string.format("bank: wanted %s -> %d, witnesses active=%s, score=%s, alarm %s",
				tostring(S.last_wanted), w, tostring(wit), tostring(nat(N.WANTED_SCORE, ped)),
				S.alarm_off[bvi] and "cut" or "armed"))
			S.last_wanted, S.last_wit = w, wit
		end
		if S.alarm_off[bvi] and not wit and not S.reported and SLOW.in_box(bv, x, y, z) and CFG.hold_wanted
			and w == 0 and (GUARD.hold or S.calm >= 3.0) then
			if not GUARD.hold then
				local m = nat(N.GET_MAX_WANTED)
				GUARD.max = (type(m) == "number" and m > 0) and m or 5
				GUARD.hold = true
				log_(string.format("bank: wanted cap held at 0 (was %d)", GUARD.max))
			end
			nat(N.SET_MAX_WANTED, 0)
			if not SLOW.cap_flag then
				SLOW.cap_flag = true
				pcall(vise.storage.set, "cap_held", true)
			end
			hold_now = true
		end
		if in_bank_interior(bvi, bv, x, y, z) then
			if S.alarm_off[bvi] and not S.reported then S.job = bvi end
			if CFG.status_badges and UI then
				SLOW.badges.alarm = not S.alarm_off[bvi]
				SLOW.badges.cctv = (not S.alarm_off[bvi]) and (not S.footage_off[bvi]) and bv.server ~= nil
				SLOW.badges.drill = CFG.kit_required and (KIT.drill and KIT.charges or -1) or nil
				STATUS.badges = SLOW.badges
			elseif CFG.status_rows then
				lines[#lines + 1] = { "Alarm", S.alarm_off[bvi] and "Cut" or "Armed", not S.alarm_off[bvi] }
				lines[#lines + 1] = { TEXT.row_cctv, S.footage_off[bvi] and TEXT.row_wiped or (bv.server and TEXT.row_recording or TEXT.row_unmapped),
					not S.footage_off[bvi] }
				if CFG.kit_required then
					lines[#lines + 1] = KIT.drill and { TEXT.row_charges, tostring(KIT.charges), KIT.charges < 1 }
						or { "Drill", "None", true }
				end
			end
		end
	end
	SLOW.t += (dt or 0)
	local slow = SLOW.t >= 0.25
	if slow then
		SLOW.t = 0.0
		if #OPENED > 0 then SLOW.shut_far(x, y, z) end
		if bvi and SLOW.shut[bvi] and bd and bd < 40 then SLOW.shut_near(bvi, bd) end
	end
	for pass = 1, slow and 2 or 0 do
		local tbl = pass == 1 and S.alarm_off or S.footage_off
		for i, on in pairs(tbl) do
			local fv = VAULTS[i]
			if on and fv and dist(x, y, z, fv.door.x, fv.door.y, fv.door.z) > CFG.leave_radius * 2 then
				tbl[i] = nil
				save_state()
			end
		end
	end
	for i, done in pairs(slow and S.robbed or EMPTY_LINES) do
		local rv = VAULTS[i]
		if done and rv and SLOW.to(rv, "leave", x, y, z) > CFG.leave_radius then
			S.robbed[i] = nil
			if BIG and BIG.ready then pcall(BIG.breach_soon) end
			if not S.reported and not S.job_wanted then
				SLOW.absolve_wait = true
				if S.footage_off[i] then SLOW.close_bank(i) end
			end
		end
	end

	if next(SLOW.close) then SLOW.close_tick(dt or 0) end
	if SLOW.absolve_wait and slow then SLOW.absolve_tick(ped) end
	if (SLOW.clean_left or 0) > 0 then SLOW.clean_again(ped, dt or 0) end

	SCAN_ACC = SCAN_ACC + (dt or 0)
	if SCAN_ACC >= 0.5 then
		SCAN_ACC = 0.0
	end

	if GUARD.hold and not hold_now then
		GUARD.hold = false
		nat(N.SET_MAX_WANTED, GUARD.max)
		log_(string.format("bank: wanted cap back to %d", GUARD.max))
	end
	-- left the bank after cutting the alarm, no stars and nobody reporting: the police forget you
	local jv = S.job and VAULTS[S.job]
	if slow and jv then
		if S.reported or nat(N.GET_WANTED, ped) ~= 0 then
			S.job = nil
		elseif S.calm >= 3.0 and nat(N.WITNESSES, ped) ~= true and not in_bank_interior(S.job, jv, x, y, z) then
			S.job = nil
			SLOW.clean_crimes(ped, "left the bank unseen")
			SLOW.clean_left = 15
		end
	end
	do
		local T = SLOW.heist
		local got = nat(N.GET_WANTED, ped)
		local w = type(got) == "number" and got or 0
		local step = dt or 0

		-- wanted: nothing may be cleared, now or after the stars are lost
		if w > 0 then S.job_wanted = true; SLOW.absolve_wait, SLOW.clean_left, S.job = false, 0, nil end
		-- Diagnostic all-bank ESP is disabled by default; skip its sync entirely.
		if CFG.redzone_esp == true then SLOW.zone_esp_sync() end

		for i in pairs(T.seen) do
			if not S.alarm_off[i] and not T.rung[i] and not T.timers[i] then T.seen[i] = nil end
		end
		for i in pairs(T.rung) do
			local v = VAULTS[i]
			if w == 0 and (not v or SLOW.to(v, "leave", x, y, z) > CFG.leave_radius * 2) then
				T.rung[i], T.seen[i] = nil, nil
				if T.focus == i then T.focus = nil end
			elseif S.alarm_off[i] then
				S.alarm_off[i] = nil -- an alarm that has gone off cannot be cut again
			end
		end

		if CFG.heist_seconds > 0 and (SLOW.fixed("multi_timer") or next(T.timers) == nil) and bv
			and S.alarm_off[bvi] and not T.seen[bvi] and not T.rung[bvi] and not T.timers[bvi] and SLOW.in_bank(bv, x, y, z) then
			T.timers[bvi], T.focus, T.seen[bvi] = CFG.heist_seconds, bvi, true
		end

		local function ring(i: number, quiet: boolean?, from_zone: boolean?)
			SLOW.trip_vault_alarm(i, ped, x, y, z, quiet, from_zone)
		end

		local inside = bv ~= nil and SLOW.in_bank(bv, x, y, z)
		-- A wanted star from drilling/crimes must not bypass an active vault countdown.
		-- If no countdown is running (e.g. timer disabled), wanted can still trip the alarm.
		if inside and w > 0 and not T.rung[bvi] and S.alarm_off[bvi] and not T.timers[bvi] then
			ring(bvi)
		end
		for i, left in pairs(T.timers) do
			local v = VAULTS[i]
			if not v or (not SLOW.fixed("outrun") and SLOW.to(v, "leave", x, y, z) > CFG.leave_radius) then
				T.timers[i], T.seen[i], S.alarm_off[i] = nil, nil, nil -- got away in time
				if T.focus == i then T.focus = nil end
			elseif left - step > 0 then
				T.timers[i] = left - step
			else
				T.timers[i] = nil
				local outside = not SLOW.in_bank(v, x, y, z)
				-- Timer expiry is one complete security event in either location:
				-- create the active minimap red zone AND trip the bank alarm now.
				-- Previously the outside path made only a zone, while the inside
				-- path made only a response record; neither path did both.
				SLOW.zone_make(i)
				SLOW.cctv_notice()
				local Z = T.zones[i]
				if Z then
					log_(string.format("timer expiry: red-zone state active for bank %d at (%.1f, %.1f), radius %.1f m",
						i, Z.x, Z.y, Z.r))
					local within_zone = math.sqrt((x - Z.x) ^ 2 + (y - Z.y) ^ 2) <= Z.r
					Z.triggered = within_zone -- only mark triggered if expiry already caught the player inside
					Z.armed = not within_zone
					if within_zone then
						-- Already inside the boundary: apply wanted response now.
						local alarm_wanted = math.max(w, CFG.wanted_on_alarm or 4)
						if alarm_wanted > w then
							if GUARD.hold then
								GUARD.hold = false
								nat(N.SET_MAX_WANTED, (type(GUARD.max) == "number" and GUARD.max > 0) and GUARD.max or 5)
								log_("bank alarm: released zero-star wanted cap for vault response")
							end
							nat(N.SET_MAX_WANTED, math.max(5, alarm_wanted))
							nat(N.SET_WANTED, ped, alarm_wanted)
							local applied = tonumber(nat(N.GET_WANTED, ped)) or 0
							log_(string.format("bank alarm: timer expired inside red zone; requested %d wanted stars, game applied %d", alarm_wanted, applied))
						end
					end
				else
					log_(string.format("timer expiry: red-zone creation failed for bank %d (red_zone_seconds=%s)",
						i, tostring(CFG.red_zone_seconds)))
				end
				ring(i)
				if not outside then T.guard_bank = i end
				log_(string.format("[ZED_BankHeist] heist timer expired: bank=%d location=%s red_zone=%s alarm=triggered",
					i, outside and "outside" or "inside", tostring(T.zones[i] ~= nil)))
				if w == 0 and outside and nat(SLOW.N_IN_VEHICLE, ped, false) == true then
					T.veil = 30.0
				end
			end
		end
		-- one timer on screen: the nearest robbed bank
		local near, near_d = nil, math.huge
		for i in pairs(T.timers) do
			local d = SLOW.to(VAULTS[i], "leave", x, y, z)
			if d < near_d then near, near_d = i, d end
		end
		T.vi = near
		if near then T.left = T.timers[near] end
		SLOW.timer_near = near_d <= CFG.timer_show_radius
		-- The warning sound is only valid while the player is physically inside
		-- the bank whose countdown is being displayed. Stop it immediately on exit.
		local timer_inside = near ~= nil and VAULTS[near] ~= nil and SLOW.in_bank(VAULTS[near], x, y, z)
		if near and SLOW.timer_near and timer_inside and T.left <= (CFG.timer_sound_at or 10.0) then
			snd_timer(near, x, y, z)
		elseif (not near or not SLOW.timer_near or not timer_inside) and TIMER_SND.played and SLOW.fixed("timer_sound") then
			snd_timer_stop()
		end
		-- Evacuation is independent of red-zone creation and player distance.
		local perf_phase = ZED_Bank_perf_clock()
		SLOW.evac_tick(step)
		ZED_Bank_perf_report("civilian evacuation", perf_phase)
		-- Guards turn hostile only if the countdown hit zero with the player inside.
		local gb = T.guard_bank
		if gb and not T.rung[gb] then gb, T.guard_bank = nil, nil end
		perf_phase = ZED_Bank_perf_clock()
		SLOW.guard_hostile_tick(ped, x, y, z, gb ~= nil, step)
		ZED_Bank_perf_report("hostile bank guards", perf_phase)
		-- police sent to a bank whose timer ran out with the player inside (no red zone)
		perf_phase = ZED_Bank_perf_clock()
		for i, R in pairs(T.responses) do
			R.left -= step
			if R.left <= 0 or T.zones[i] then
				SLOW.response_clear(i)
			elseif CFG.zone_patrol_enabled then
				-- Inside-bank timer expiry uses a response record rather than a red-zone
				-- record. Run the same native helicopter deployment/update against it so
				-- the patrol Buzzard is not skipped merely because the player stayed inside.
				run_zone_dispatch("cruiser", zone_spawn_cruiser, R, ped, step)
				run_zone_dispatch("helicopter", zone_spawn_helicopter, R, ped, step)
			end
		end
		ZED_Bank_perf_report("response dispatch", perf_phase)
		perf_phase = ZED_Bank_perf_clock()
		for zi, Z in pairs(T.zones) do
			if Z.retreating then
				if type(zone_retreat_tick) == "function" and zone_retreat_tick(Z, ped, step) then
					log_("[ZED_BankHeist] all responding units cleared beyond despawn distance; final cleanup bank=" .. tostring(zi))
					SLOW.zone_clear(zi)
				end
			else
				Z.left -= step
				SLOW.zone_appear_blink(Z, step)
				SLOW.zone_blink(Z, step)
				if Z.left <= 0 then
					SLOW.zone_retire(zi)
				else
				-- Spawn bank patrols as soon as this red zone exists. This runs
				-- regardless of whether the player is inside, outside, or near it.
				-- Spawn coordinates and driving destination are derived only from Z.
				if CFG.zone_patrol_enabled then
					run_zone_dispatch("cruiser", zone_spawn_cruiser, Z, ped, step)
					run_zone_dispatch("helicopter", zone_spawn_helicopter, Z, ped, step)
					-- Preserve the game's native bank/site alarm, but do not create a
					-- player-owned incident that can turn these patrols into pursuits.
					Z.patrol_t = (Z.patrol_t or 0) + step
					if Z.patrol_t >= (CFG.zone_patrol_refresh or 6.0) then
						Z.patrol_t = 0.0
						local zv = VAULTS[Z.i]
						if zv and zv.door and not Z.site_alarm_triggered then
							local site = nat(N.NEAREST_SITE, zv.door.x, zv.door.y, zv.door.z, 60.0, false, false)
							if type(site) == "number" and site ~= 0 then
								nat(SLOW.N_TRIGGER_ALARM, site)
								-- Alarm activation alone must NOT request wanted-level police response.
								-- The existing red-zone entry check below is the sole trigger.
								log_("[ZED_BankHeist] native bank alarm activated; wanted response deferred until red-zone entry")
								Z.site_alarm_triggered = true
							end
						end
					end
				end
				-- 2D radius only so approaching from >15m above/below still triggers
				local within = math.sqrt((x - Z.x) ^ 2 + (y - Z.y) ^ 2) <= Z.r
				if not within then
					Z.armed = true -- someone already inside the circle at zero has to leave it first
				elseif Z.armed then
					Z.armed = false
					-- first entry or re-entry with wanted level below target raises wanted level
					if not Z.triggered or (SLOW.fixed("zone_repeat") and w < CFG.wanted_on_alarm) then
						Z.triggered = true
						nat(N.SET_WANTED, ped, math.max(w, CFG.wanted_on_alarm))
						ring(Z.i, not SLOW.in_bank(VAULTS[Z.i], x, y, z), true)
					end
				end
			end
			end
		end
		ZED_Bank_perf_report("red-zone dispatch and blink", perf_phase)

		local fv = T.focus and VAULTS[T.focus]
		for i, wait in pairs(T.fires) do
			local v = VAULTS[i]
			if wait - step > 0 then
				T.fires[i] = wait - step
			else
				local site = v and nat(N.NEAREST_SITE, v.door.x, v.door.y, v.door.z, 60.0, false, false)
				if type(site) == "number" and site ~= 0 then
					T.fires[i] = nil
					nat(SLOW.N_TRIGGER_ALARM, site)
						-- Native alarm is independent of wanted response. The existing
						-- red-zone entry check is the only place that raises wanted level.
						log_(string.format("bank alarm: triggered site 0x%08X; wanted response deferred until red-zone entry", site))
				else
					log_(string.format("bank alarm: native site lookup failed for bank %d (result=%s); retrying",
						i, tostring(site)))
					T.fires[i] = 0.5 -- retry until bank interior/site streams in
				end
			end
		end
		T.w = w
		T.veil = math.max(0, T.veil - step)
		if fv and T.t >= 0.5 then
			T.t = 0.0
			if T.veil > 0 and w == 0 then nat(SLOW.N_FORGET, ped, 0, string.rep("\0", 16)) end
		end
	end
	-- Diagnostic ESP switches are disabled in the immutable source config above.
	-- Do not write to CFG here: VISE exposes configuration as a read-only table.
	local perf_phase = ZED_Bank_perf_clock()
	cop_exports.responding_unit_esp_sync(dt)
	ZED_Bank_perf_report("responding-unit cleanup and ESP sync", perf_phase)
	SLOW.native_audit_tick(dt)
	SLOW.at = { x = x, y = y, z = z }
	-- repair: a cap left at 0 (reload or crash while protected) would block every star
	if SLOW.cap_flag == nil then
		local okc, c = pcall(vise.storage.get, "cap_held")
		SLOW.cap_flag = okc and c == true
	end
	if SLOW.cap_flag and not hold_now and slow and (tonumber(nat(N.GET_MAX_WANTED)) or 0) > 0 then
		SLOW.cap_flag = false
		pcall(vise.storage.set, "cap_held", false)
	end
	if slow and bv and not hold_now and (SLOW.cap_flag or not SLOW.fixed("wanted_cap")) and nat(N.GET_MAX_WANTED) == 0 then
		nat(N.SET_MAX_WANTED, 5)
		log_("bank: wanted cap was stuck at 0 - set back to 5")
	end
	S.hud_lines = lines
	STATUS.lines = lines
	for slot, P in WP do
		if not P.want and P.id then wp_drop(slot) end
	end
	ZED_Bank_perf_report("main tick total", main_perf_started)
end)

load_vaults()
SLOW.xyz_load()
load_state()
pcall(vise.storage.set, "alarm_guard", 0)
load_kit()
load_drill_fit()
vise.on_unload(function(reason)
	if BIG and BIG.ready then pcall(BIG.unload) end
	snd_alarm_stop()
	snd_hack_stop()
	SLOW.zone_clear()
	if GUARD.hold and vise.native.available() then
		pcall(vise.native.call, N.SET_MAX_WANTED[1], N.SET_MAX_WANTED[2], GUARD.max)
	end
	if vise.native.available() then
		for i = 1, #OPENED do
			local r = OPENED[i]
			if r.hidden or r.hold then
				pcall(vise.native.call, N.SET_COLLISION[1], N.SET_COLLISION[2], r.ent, true, true, true)
				pcall(vise.native.call, N.SET_VISIBLE[1], N.SET_VISIBLE[2], r.ent, true)
			end
		end
	end
	if PROP.ent and vise.native.available() then
		pcall(vise.native.call, N.DELETE_OBJECT[1], N.DELETE_OBJECT[2], buffer.fromstring(PROP.ent))
	end
	if vise.native.available() then
		local busy = HAND.ent ~= nil
		for _, h in ipairs({ COUNTER.ent, HAND.ent }) do
			if h then pcall(vise.native.call, N.DELETE_OBJECT[1], N.DELETE_OBJECT[2], buffer.fromstring(h)) end
		end
		local ped = busy and player() or nil
		if ped then pcall(vise.native.call, N.CLEAR_TASKS[1], N.CLEAR_TASKS[2], ped, false, false) end
	end
	if S.mode == "drilling" and vise.native.available() then
		local ped = player()
		if ped then pcall(vise.native.call, N.CLEAR_TASKS[1], N.CLEAR_TASKS[2], ped, false, false) end
	end
end)

-- VISE's native Luau watcher reloads this entry and scripts/lib dependencies.
-- Do not add a parallel filesystem/reload loop; use the documented VISE watcher.

-- fixes: on/off key, and rolling the kit back when an older save is loaded
function SLOW.save_heat()
	if not SLOW.heat_loaded or not SLOW.fixed("save_heat") then return end
	-- Persist the configured duration so a CFG edit can invalidate stale saved countdowns.
	local out = { clock = SLOW.game_time(), timer_duration = CFG.heist_seconds, red_zone_duration = CFG.red_zone_seconds, zones = {}, timers = {}, timer_sound_played = TIMER_SND.played, timer_sound_vi = TIMER_SND.vi }
	for i, Z in pairs(SLOW.heist.zones) do
		if not Z.big_one then table.insert(out.zones, { i = i, left = Z.left, triggered = Z.triggered }) end
	end
	for i, left in pairs(SLOW.heist.timers) do
		table.insert(out.timers, { i = i, left = left })
	end
	pcall(vise.storage.set, "heat", out)
end
function SLOW.load_heat()
	SLOW.heat_loaded = true
	if not SLOW.fixed("save_heat") then return end
	local ok, h = pcall(vise.storage.get, "heat")
	if not ok or type(h) ~= "table" then return end
	local now = SLOW.game_time()
	if not now or not h.clock or math.abs(now - h.clock) > 60 then
		return -- different save after restart
	end
	local duration_changed = tonumber(h.timer_duration) ~= tonumber(CFG.heist_seconds)
	for _, e in h.timers or {} do
		if VAULTS[e.i] then
			local restored_left = duration_changed and math.max(0, tonumber(CFG.heist_seconds) or 0) or tonumber(e.left)
			if restored_left and restored_left > 0 then
				SLOW.heist.timers[e.i], SLOW.heist.seen[e.i] = restored_left, true
			end
		end
	end
	if duration_changed then
		log_(string.format("heist timer: saved duration %s s -> CFG.heist_seconds %s s; active countdown rebased",
			tostring(h.timer_duration or "legacy"), tostring(CFG.heist_seconds)))
	end
	-- A restored countdown must not replay timer.wav merely because the script restarted.
	TIMER_SND.id = nil
	TIMER_SND.played = h.timer_sound_played == true
	TIMER_SND.vi = h.timer_sound_vi
	-- A changed configured red-zone lifetime must also update zones restored
	-- from persistent heat state; otherwise their saved old countdown wins.
	local red_zone_duration_changed = tonumber(h.red_zone_duration) ~= tonumber(CFG.red_zone_seconds)
	for _, e in h.zones or {} do
		SLOW.zone_make(e.i)
		local Z = SLOW.heist.zones[e.i]
		if Z then
			Z.left = red_zone_duration_changed and math.max(1, tonumber(CFG.red_zone_seconds) or 600) or e.left
			Z.triggered, Z.flips = e.triggered, 0
		end
	end
	if red_zone_duration_changed then
		log_(string.format("red-zone timer: saved duration %s s -> CFG.red_zone_seconds %s s; active zones rebased",
			tostring(h.red_zone_duration or "legacy"), tostring(CFG.red_zone_seconds)))
	end
end
function SLOW.clear_heat()
	-- Stop active ZED_BankHeist audio handles when an older save is restored.
	pcall(snd_timer_stop)
	pcall(snd_alarm_stop)
	pcall(snd_hack_stop)
	pcall(snd_stop)
	local T = SLOW.heist
	for _, t in { T.timers, T.fires, T.seen, T.rung, S.robbed, S.alarm_off, S.footage_off, S.vault_progress } do table.clear(t) end
	T.vi, T.focus, T.guard_bank = nil, nil, nil
	table.clear(SLOW.evac)
	table.clear(SLOW.cooldown)
	pcall(vise.storage.set, "cooldown", SLOW.cooldown)
	SLOW.zone_clear()
	SLOW.save_heat()
end
-- game date and time in seconds; a loaded save moves it
function SLOW.game_time(): number?
	local v = {}
	for k, name in { "YEAR", "MONTH", "DAY_OF_MONTH", "HOURS", "MINUTES", "SECONDS" } do
		local ok, n = pcall(vise.native.call, "CLOCK::GET_CLOCK_" .. name, "->i32")
		if not ok or type(n) ~= "number" then return nil end
		v[k] = n
	end
	return (((v[1] * 372 + v[2] * 31 + v[3]) * 24 + v[4]) * 60 + v[5]) * 60 + v[6]
end
function SLOW.history_load()
	if SLOW.history then return end
	local ok, h = pcall(vise.storage.get, "kit_history_v2")
	SLOW.history = if ok and type(h) == "table" then h else {}
end
function SLOW.record()
	local now = SLOW.game_time()
	if not now then return end
	SLOW.history_load()
	table.insert(SLOW.history, { t = now, charges = KIT.charges, drill = KIT.drill })
	if #SLOW.history > 200 then table.remove(SLOW.history, 1) end
	pcall(vise.storage.set, "kit_history_v2", SLOW.history)
end
function SLOW.restore(now: number)
	local best = nil
	for _, e in SLOW.history do
		if e.t <= now and (not best or e.t >= best.t) then best = e end
	end
	if not best then return end
	if math.abs(now - best.t) > 86400 * 7 then return end -- ignore unrelated save branches
	KIT.charges, KIT.drill = best.charges, best.drill
	SLOW.switch_t = 0.0
	pcall(vise.storage.set, "kit", KIT)
	log_("save-load fix: kit set to " .. best.charges .. " charges")
end
-- every purchase and use is written down with its game time, the moment it happens
local plain_save_kit = save_kit
save_kit = function()
	plain_save_kit()
	SLOW.record()
end
SLOW.watch_t, SLOW.heat_t, SLOW.switch_t = 0.0, 0.0, 0.0
vise.on_tick(function(dt: number)
	dt = dt or 0
	if CFG.fix_toggle_key ~= "" and SLOW.key_just(CFG.fix_toggle_key) then
		CFG.fix.enabled = not CFG.fix.enabled
		notice("ZED_BankHeist", CFG.fix.enabled and "Fixes on" or "Fixes off")
	end
	SLOW.watch_t += dt
	if SLOW.watch_t < 0.25 then return end
	local step = SLOW.watch_t
	SLOW.watch_t = 0.0
	if not vise.native.available() then return end
	if not SLOW.heat_loaded then SLOW.load_heat() end
	SLOW.heat_t += step
	if SLOW.heat_t >= 2.0 then
		SLOW.heat_t = 0.0
		SLOW.save_heat()
	end
	local ped = player()
	SLOW.switch_t = math.max(0, SLOW.switch_t - step)
	if ped and SLOW.watch_ped and ped ~= SLOW.watch_ped then SLOW.switch_t = 30.0 end
	SLOW.watch_ped = ped or SLOW.watch_ped
	if not SLOW.fixed("save_load") then SLOW.clock = nil return end
	local now = SLOW.game_time()
	if not now then
		if not SLOW.no_clock then log_("save-load fix: the game clock cannot be read on this VISE") end
		SLOW.no_clock = true
		return
	end
	SLOW.history_load()
	if #SLOW.history == 0 then SLOW.record() end
	local last = SLOW.clock
	if not last then
		for _, e in SLOW.history do last = e.t end
	end
	SLOW.clock = now
	if not last then return end
	if now < last - CFG.load_rewind_seconds then
		SLOW.restore(now)
		SLOW.clear_heat() -- an older save: that robbery has not happened yet
	elseif SLOW.fixed("newer_save") and SLOW.switch_t > 0 and now > last + CFG.load_forward_minutes * 60 then
		SLOW.restore(now)
	end
end)

vise.log(string.format("[ZED_BankHeist] ZED_BankHeist v%s loaded (%s build). %d vault(s).%s%s", MOD_VERSION,
	RELEASE and "public" or "dev", #VAULTS, CFG.mapping_menu and (" " .. CFG.map_key .. ": mapping menu.") or "",
	CFG.dev_keys and " Ctrl+Numpad7 save door spot, 8 save server spot, 1 save security PC spot, 6 find alarm box, 3 flip swing, 9 forget, 0 reset this bank, + Yasmani counter, - test kit, * reset robbery cooldown." or ""))
