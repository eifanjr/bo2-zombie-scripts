#include maps\mp\zombies\_zm_utility;
#include maps\mp\zombies\_zm_powerups;
#include common_scripts\utility;
#include maps\mp\_utility;

init()
{
    level thread onPlayerConnect();
    level thread fast_round_settings();
    level thread hook_force_sprint_on_spawn();

    level thread disable_carpenter_everywhere();
    level thread disable_nuke_everywhere();

    // centralized removal for Carpenter, Nuke, and Fire Sale
    level thread apply_global_powerup_rules();

    level thread enable_powerup_cycle_bypass();
    level thread boost_powerup_weights();

    level thread round_rules_init();
    level thread sq_insta_maintenance_loop(); // global safety sweep while insta is active
}

onPlayerConnect()
{
    for (;;)
    {
        level waittill("connected", player);
        player thread onPlayerSpawned();
    }
}

onPlayerSpawned()
{
    self endon("disconnect");
}

fast_round_settings()
{
    level endon("end_game");
    wait 1;

    // Force sprinting, immediately
    level.zombie_vars["zombie_force_run"] = 1;
    level.zombie_vars["zombie_force_run_from_round"] = 1;
    level.zombie_vars["zombie_walk_to_run_round"] = 0;

    // Remove delays & throttles
    level.zombie_vars["zombie_between_round_time"]   = 0;
    level.zombie_vars["zombie_initial_spawn_delay"]  = 0;
    level.zombie_vars["zombie_spawn_delay"]          = 0;

    // Power-up frequency
    level.zombie_vars["powerup_drop_delay"]          = 0;
    level.zombie_vars["powerup_drop_max_per_round"]  = 120;
    level.zombie_vars["powerup_drop_min_interval"]   = 0;
    level.zombie_vars["powerup_drop_max_interval"]   = 0;
}

hook_force_sprint_on_spawn()
{
    level endon("end_game");

    // Listen to common spawn notifies
    level thread sprint_on_notify("zombie_spawned");
    level thread sprint_on_notify("ai_spawned");
    level thread sprint_on_notify("zombie_init");

    // Backup poll: tag any missed AI
    for (;;)
    {
        zombies = GetAIArray("axis");
        for (i = 0; i < zombies.size; i++)
        {
            if (!isDefined(zombies[i]) || !isAlive(zombies[i])) continue;

            if (!isDefined(zombies[i].sq_sprint_forced))
            {
                zombies[i].sq_sprint_forced = true;

                if (!is_special_case(zombies[i]))
                {
                    zombies[i] thread force_zombie_sprint_burst();
                    zombies[i] thread force_zombie_sprint_loop();

                    // If insta is active, attach sticky HP loop
                    if (isDefined(level._insta_kill_active) && level._insta_kill_active && !isDefined(zombies[i]._sq_insta_threaded))
                    {
                        zombies[i]._sq_insta_threaded = true;
                        zombies[i] thread force_insta_kill_health();
                    }
                }
            }
        }
        wait 0.1;
    }
}

sprint_on_notify(evName)
{
    level endon("end_game");
    for (;;)
    {
        level waittill(evName, zom);
        if (!isDefined(zom) || !isAlive(zom)) continue;

        if (!isDefined(zom.sq_sprint_forced))
        {
            zom.sq_sprint_forced = true;

            if (!is_special_case(zom))
            {
                zom thread force_zombie_sprint_burst();
                zom thread force_zombie_sprint_loop();

                if (isDefined(level._insta_kill_active) && level._insta_kill_active && !isDefined(zom._sq_insta_threaded))
                {
                    zom._sq_insta_threaded = true;
                    zom thread force_insta_kill_health();
                }
            }
        }
    }
}

// Skip dogs/boss/quest AI; extend per map if needed
is_special_case(ai)
{
    if (!isDefined(ai)) return true;

    if (isDefined(ai.is_dog) && ai.is_dog) return true;
    if (isDefined(ai.script_noteworthy) && (ai.script_noteworthy == "boss" || ai.script_noteworthy == "miniboss")) return true;
    if (isDefined(ai.targetname) && (ai.targetname == "zombie_boss" || ai.targetname == "napalm_zombie" || ai.targetname == "shrieker_zombie")) return true;

    return false;
}

// Short burst to crush walk-ins on entry
force_zombie_sprint_burst()
{
    self endon("death");
    self endon("disconnect");

    endTime = gettime() + 500; // ~0.5s
    while (isDefined(self) && isAlive(self) && gettime() < endTime)
    {
        self.zombie_speed_override = "sprint";
        self.zombie_move_speed     = "sprint";
        self.speedOverride         = true;
        self.maxspeed              = 400;

        if (!isDefined(self.animscripts)) self.animscripts = [];
        self.animscripts["walk"]   = "sprint";
        self.animscripts["run"]    = "sprint";
        self.animscripts["sprint"] = "sprint";

        wait 0.02;
    }
}

// Sustained sprint keeper
force_zombie_sprint_loop()
{
    self endon("death");
    self endon("disconnect");

    self.zombie_speed_override = "sprint";
    self.speedOverride = true;
    self.maxspeed = 400;

    self.zombie_move_speed = "sprint";
    if (!isDefined(self.animscripts)) self.animscripts = [];
    self.animscripts["walk"]   = "sprint";
    self.animscripts["run"]    = "sprint";
    self.animscripts["sprint"] = "sprint";

    while (isDefined(self) && isAlive(self))
    {
        self.zombie_move_speed = "sprint";
        wait 0.2;
    }
}

disable_carpenter_everywhere()
{
    level endon("end_game");

    if (isDefined(level.zombie_powerups) && isDefined(level.zombie_powerups["carpenter"]))
    {
        level.zombie_powerups["carpenter"].func_should_drop_with_regular_powerups = ::carpenter_should_not_drop;

        if (isDefined(level.zombie_powerups["carpenter"].func_should_drop_on_game_event))
            level.zombie_powerups["carpenter"].func_should_drop_on_game_event = ::carpenter_should_not_drop;

        if (isDefined(level.zombie_powerups["carpenter"].weight))
            level.zombie_powerups["carpenter"].weight = 0;
    }
}
carpenter_should_not_drop() { return false; }

disable_nuke_everywhere()
{
    level endon("end_game");

    if (isDefined(level.zombie_powerups) && isDefined(level.zombie_powerups["nuke"]))
    {
        if (isDefined(level.zombie_powerups["nuke"].func_should_drop_with_regular_powerups))
            level.zombie_powerups["nuke"].func_should_drop_with_regular_powerups = ::nuke_should_not_drop;

        if (isDefined(level.zombie_powerups["nuke"].func_should_drop_on_game_event))
            level.zombie_powerups["nuke"].func_should_drop_on_game_event = ::nuke_should_not_drop;

        if (isDefined(level.zombie_powerups["nuke"].weight))
            level.zombie_powerups["nuke"].weight = 0;

        p = level.zombie_powerups["nuke"];
        if (isDefined(p.in_cycle))         p.in_cycle = false;
        if (isDefined(p.only_one_active))  p.only_one_active = false;
        if (isDefined(p.limit_one_active)) p.limit_one_active = false;
        if (isDefined(p.cooldown))         p.cooldown = 0;
        if (isDefined(p.min_interval))     p.min_interval = 0;
        if (isDefined(p.max_interval))     p.max_interval = 0;
    }
}
nuke_should_not_drop() { return false; }

enable_powerup_cycle_bypass()
{
    level endon("end_game");
    level thread sq_cycle_buster_loop();
    level thread sq_cycle_keep_gates_open();
}

sq_cycle_buster_loop()
{
    level endon("end_game");

    for (;;)
    {
        if (isDefined(level.powerup_drop_cycle))      level.powerup_drop_cycle = [];
        if (isDefined(level.powerup_cycle_index))     level.powerup_cycle_index = 0;
        if (isDefined(level.powerup_cycle_enabled))   level.powerup_cycle_enabled = false;

        if (isDefined(level.last_powerup)) level.last_powerup = undefined;
        if (isDefined(level.prev_powerup)) level.prev_powerup = undefined;

        if (isDefined(level.powerup_in_play))
        {
            foreach (k in array("insta_kill","double_points","max_ammo"))
                if (isDefined(level.powerup_in_play[k])) level.powerup_in_play[k] = false;
        }
        if (isDefined(level.active_powerups))
        {
            foreach (k in array("insta_kill","double_points","max_ammo"))
                if (isDefined(level.active_powerups[k])) level.active_powerups[k] = undefined;
        }
        if (isDefined(level.active_powerup_set))
        {
            foreach (k in array("insta_kill","double_points","max_ammo"))
                level.active_powerup_set[k] = undefined;
        }

        if (isDefined(level.zombie_powerups))
        {
            foreach (k, p in level.zombie_powerups)
            {
                if (!isDefined(p)) continue;
                if (isDefined(p.in_cycle))         p.in_cycle = false;
                if (isDefined(p.only_one_active))  p.only_one_active = false;
                if (isDefined(p.limit_one_active)) p.limit_one_active = false;
                if (isDefined(p.cooldown))         p.cooldown = 0;
                if (isDefined(p.min_interval))     p.min_interval = 0;
                if (isDefined(p.max_interval))     p.max_interval = 0;
            }
        }

        wait 0.1;
    }
}

sq_cycle_keep_gates_open()
{
    level endon("end_game");

    for (;;)
    {
        if (isDefined(level.zombie_powerups))
        {
            // keep only Insta/DP/MaxAmmo gates propped open
            foreach (k in array("insta_kill","double_points","max_ammo"))
            {
                if (!isDefined(level.zombie_powerups[k])) continue;
                p = level.zombie_powerups[k];

                if (isDefined(p.func_should_drop_with_regular_powerups))
                    p.func_should_drop_with_regular_powerups = ::sq_always_allow_drop;
                if (isDefined(p.func_should_drop_on_game_event))
                    p.func_should_drop_on_game_event = ::sq_always_allow_drop;
                if (isDefined(p.func_can_spawn))
                    p.func_can_spawn = ::sq_always_allow_drop;
                if (isDefined(p.func_is_available))
                    p.func_is_available = ::sq_always_allow_drop;
            }
        }

        wait 1.0;
    }
}
sq_always_allow_drop() { return true; }

boost_powerup_weights()
{
    level endon("end_game");

    while (!isDefined(level.zombie_powerups)) wait 0.05;

    // Only boost Insta/DP/MaxAmmo; Fire Sale removed entirely
    allowed = array("insta_kill","double_points","max_ammo");

    for (;;)
    {
        foreach (k in allowed)
        {
            if (!isDefined(level.zombie_powerups[k])) continue;
            p = level.zombie_powerups[k];

            if (isDefined(p.func_should_drop_with_regular_powerups))
                p.func_should_drop_with_regular_powerups = ::sq_always_allow_drop;
            if (isDefined(p.func_should_drop_on_game_event))
                p.func_should_drop_on_game_event = ::sq_always_allow_drop;
            if (isDefined(p.func_can_spawn))
                p.func_can_spawn = ::sq_always_allow_drop;
            if (isDefined(p.func_is_available))
                p.func_is_available = ::sq_always_allow_drop;

            if (isDefined(p.weight))
                p.weight = 200;

            if (isDefined(p.in_cycle))          p.in_cycle = false;
            if (isDefined(p.only_one_active))   p.only_one_active = false;
            if (isDefined(p.limit_one_active))  p.limit_one_active = false;
            if (isDefined(p.cooldown))          p.cooldown = 0;
            if (isDefined(p.min_interval))      p.min_interval = 0;
            if (isDefined(p.max_interval))      p.max_interval = 0;
        }

        wait 1.0;
    }
}

// returns engine's round if a map exposes it; otherwise undefined
sq_engine_round()
{
    if (isDefined(level.round_number))        return level.round_number;
    if (isDefined(level.zombie_round_number)) return level.zombie_round_number;
    if (isDefined(level.wave_number))         return level.wave_number;
    return undefined;
}

// Solid round value (we own it)
sq_current_round()
{
    if (isDefined(level._sq_round)) return level._sq_round;
    return 1;
}

// Our round tracker: increments exactly once per round
sq_round_tracker_loop()
{
    level endon("end_game");

    if (!isDefined(level._sq_round)) level._sq_round = 1;

    for (;;)
    {
        level waittill("between_round_over"); // one per round transition
        level._sq_round++;
        level notify("sq_round_changed", level._sq_round);
    }
}

sq_round_tracker_loop_v2()
{
    level endon("end_game");

    // wait until game is actually live (boot scripts can spam notifies)
    if (isDefined(level.initial_blackscreen_passed))
        flag_wait("initial_blackscreen_passed");
    else
        wait 2.0; // safe grace if flag isn't used on this map

    // seed from engine if exposed; otherwise start at 1
    last = sq_engine_round();
    if (!isDefined(last)) last = 1;
    level._sq_round = last;

    last_inc_time = 0; // ms

    for (;;)
    {
        // 1) prefer engine's own round if available
        eng = sq_engine_round();
        if (isDefined(eng) && eng > last)
        {
            // clamp big jumps: advance only +1 per tick
            last = last + 1;
            level._sq_round = last;
            level notify("sq_round_changed", last);
            wait 0.1;
            continue;
        }

        // 2) fallback: accept between_round_over but debounce duplicates
        if (!isDefined(eng))
        {
            level waittill("between_round_over");

            now = gettime(); // milliseconds
            if (now - last_inc_time >= 1000) // 1s debounce window
            {
                last = last + 1;
                level._sq_round = last;
                level notify("sq_round_changed", last);
                last_inc_time = now;
            }
        }

        wait 0.1;
    }
}

is_insta_active_for_round(round)
{
    start = int(getDvarInt("sq_insta_from_round"));
    if (!isDefined(start)) start = 50; // failsafe

    // "past 50" == 50+
    return (round >= start);
}

round_rules_init()
{
    level endon("end_game");

    level.zombie_vars["zombie_round_limit"] = undefined;

    // Configure: start insta from 50 (i.e., every round AFTER 50)
    setDvar("sq_insta_from_round", 50);
    setDvar("sq_insta_target_hp", 1);

    // keep the tracker reliable
    level thread sq_round_tracker_loop_v2();

    // seed from engine if possible; otherwise 1
    r = sq_engine_round();
    if (!isDefined(r)) r = 1;
    level._sq_round = r;

    // evaluate current state and enforce if needed
    level._insta_kill_active = is_insta_active_for_round(r);
    if (level._insta_kill_active)
    {
        enforce_insta_kill_health_on_existing();
    }

    for (;;)
    {
        level waittill("sq_round_changed", r);

        active = is_insta_active_for_round(r);
        if (active && !level._insta_kill_active)
        {
            level._insta_kill_active = true;
            enforce_insta_kill_health_on_existing();
            mark_insta_threads_on_existing();
        }
        else if (!active && level._insta_kill_active)
        {
            level._insta_kill_active = false;
        }
    }
}

// Apply insta HP to all current standard zombies (one-shot pass)
enforce_insta_kill_health_on_existing()
{
    zombies = GetAIArray("axis");
    for (i = 0; i < zombies.size; i++)
    {
        if (!isDefined(zombies[i]) || !isAlive(zombies[i])) continue;
        if (is_special_case(zombies[i])) continue;

        if (!isDefined(zombies[i]._sq_insta_threaded))
        {
            zombies[i]._sq_insta_threaded = true;
            zombies[i] thread force_insta_kill_health();
        }
    }
}

// Per-AI: keep HP locked while insta is active (sticky)
force_insta_kill_health()
{
    self endon("death");
    self endon("disconnect");

    for (;;)
    {
        if (!isDefined(level._insta_kill_active) || !level._insta_kill_active)
            break;

        hp = int(getDvarInt("sq_insta_target_hp"));
        if (hp < 1) hp = 1;

        if (!isDefined(self.maxhealth) || self.maxhealth != hp)
            self SetMaxHealth(hp);

        if (isAlive(self))
            self.health = hp;

        wait 0.25;
    }

    // allow re-attachment cleanly next time insta toggles on
    self._sq_insta_threaded = undefined;
}

sq_insta_maintenance_loop()
{
    level endon("end_game");

    for (;;)
    {
        if (isDefined(level._insta_kill_active) && level._insta_kill_active)
        {
            zombies = GetAIArray("axis");
            for (i = 0; i < zombies.size; i++)
            {
                z = zombies[i];
                if (!isDefined(z) || !isAlive(z)) continue;
                if (is_special_case(z)) continue;

                if (!isDefined(z._sq_insta_threaded))
                {
                    z._sq_insta_threaded = true;
                    z thread force_insta_kill_health();
                }
            }
        }
        wait 0.5; // sweep cadence
    }
}

mark_insta_threads_on_existing()
{
    zombies = GetAIArray("axis");
    for (i = 0; i < zombies.size; i++)
    {
        z = zombies[i];
        if (!isDefined(z) || !isAlive(z)) continue;
        if (is_special_case(z)) continue;

        if (!isDefined(z._sq_insta_threaded))
        {
            z._sq_insta_threaded = true;
            z thread force_insta_kill_health();
        }
    }
}

setDvarIfUninitialized(name, val)
{
    if (!isDefined(getDvar(name)) || getDvar(name) == "")
        setDvar(name, val + ""); // stringify
}

/* ===================== CENTRALIZED REMOVAL ===================== */

apply_global_powerup_rules()
{
    // make sure defs table exists (some maps init late)
    while (!isDefined(level.zombie_powerups)) wait 0.05;
    wait 0.05;

    // Remove from all registries
    disable_powerup_everywhere("carpenter");
    disable_powerup_everywhere("nuke");

    // Handle both naming styles for Fire Sale
    disable_powerup_everywhere("fire_sale");
    disable_powerup_everywhere("firesale");

    // Hard-block if any script tries to re-add later
    block_powerup_eligibility("carpenter");
    block_powerup_eligibility("nuke");
    block_powerup_eligibility("fire_sale");
    block_powerup_eligibility("firesale");
}

// Remove from arrays & clear struct def safely
disable_powerup_everywhere(name)
{
    if (isDefined(level.zombie_include_powerups))
        arrayremovevalue(level.zombie_include_powerups, name);

    if (isDefined(level.zombie_powerup_array))
        arrayremovevalue(level.zombie_powerup_array, name);

    // clear “in play / active” maps if present
    if (isDefined(level.powerup_in_play) && isDefined(level.powerup_in_play[name]))
        level.powerup_in_play[name] = false;

    if (isDefined(level.active_powerups) && isDefined(level.active_powerups[name]))
        level.active_powerups[name] = undefined;

    if (isDefined(level.active_powerup_set))
        level.active_powerup_set[name] = undefined;

    // nuke the main def
    if (isDefined(level.zombie_powerups) && isDefined(level.zombie_powerups[name]))
        level.zombie_powerups[name] = undefined;
}

// Belt & suspenders: force all gating funcs to “no”
block_powerup_eligibility(name)
{
    if (!isDefined(level.zombie_powerups) || !isDefined(level.zombie_powerups[name]))
        return;

    p = level.zombie_powerups[name];

    if (isDefined(p.func_should_drop_with_regular_powerups))
        p.func_should_drop_with_regular_powerups = ::__never_drop_powerup;
    if (isDefined(p.func_should_drop_on_game_event))
        p.func_should_drop_on_game_event = ::__never_drop_powerup;
    if (isDefined(p.func_can_spawn))
        p.func_can_spawn = ::__never_drop_powerup;
    if (isDefined(p.func_is_available))
        p.func_is_available = ::__never_drop_powerup;

    if (isDefined(p.weight))          p.weight = 0;
    if (isDefined(p.weight_in_cycle)) p.weight_in_cycle = 0;
    if (isDefined(p.in_cycle))        p.in_cycle = false;
    if (isDefined(p.cooldown))        p.cooldown = 999999;
}

__never_drop_powerup()
{
    return 0;
}
