// scripts/zm/player_perk_buff_and_graphics.gsc
#include maps\mp\zombies\_zm_utility;
#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_perks;
#include maps\mp\_visionset_mgr;

init()
{
    thread set_global_dvars_once();
    level thread on_player_connect();
}

set_global_dvars_once()
{
    setDvar("bg_fixFramerateDependentPhysics", "1");
    setDvar("player_sprintFix", "1");
    setDvar("bg_fallDamageScale", "0");
    setDvar("bg_leanAmount", "15");
    setDvar("player_allowActivateWhileSwitchingWeapons", "1");

    setDvar("player_clipSizeMultiplier", "2");
    setDvar("perk_weapRateMultiplier", "0.60");
    setDvar("perk_weapSpreadMultiplier", "0.25");

    setDvar("com_maxfps", "333");

    setDvar("player_sprintSpreadMultiplier", "0");
    setDvar("player_strafeSpreadMultiplier", "0");
    setDvar("player_moveSpreadMultiplier", "0");
    setDvar("player_inAirSpreadMultiplier", "0");
    setDvar("player_idleSpreadMultiplier", "0");
    setDvar("player_crouchSpreadMultiplier", "0");
    setDvar("player_proneSpreadMultiplier", "0");

    setDvar("player_backSpeedScale", "1");
    setDvar("player_strafeSpeedScale", "1");
    setDvar("player_useMovementRestrict", "0");
}

on_player_connect()
{
    level endon("end_game");

    while (true)
    {
        level waittill("connected", player);

        player._revives_total = 0;
        player._solo_qr_used = 0;
        player._perks_restore_disabled = false;
        player._jug_hp_set = false;

        player thread prime_client_dvars_once();
        player thread onPlayerSpawned_loop();

        // Perk management + restore timing
        player thread reconnect_perk_manager();

        // Solo QR machine/lives logic
        player thread watch_perk_purchases();

        // Optional UI/status handlers you provided
        player thread on_player_revived();
        player thread on_player_fake_revive();
    }
}

prime_client_dvars_once()
{
    self endon("disconnect");

    wait 0.05;

    self setClientDvar("r_dof_enable", 0);
    self setClientDvar("cg_SpreadScale", "0");
    self setClientDvar("cg_viewZSwayMax", "0");
    self setClientDvar("r_lodBiasRigid", -1000);
    self setClientDvar("r_lodBiasSkinned", -1000);
    self setClientDvar("r_lodScaleRigid", 1);
    self setClientDvar("r_lodScaleSkinned", 1);
    self setClientDvar("sm_sunquality", 3);
    self setClientDvar("cg_fovMin", "90");
    self setClientDvar("r_fog", 0);
    self setClientDvar("r_enablePlayerShadow", 1);

    flag_wait("initial_blackscreen_passed");
    self UseServerVisionSet(1);
    self SetVisionSetForPlayer("", 0);

    if (!isDefined(self._did_skyfx))
    {
        self._did_skyfx = 1;
    }
}

onPlayerSpawned_loop()
{
    self endon("disconnect");

    if (!isDefined(self.nice_graphics))
        self.nice_graphics = 1;

    for (;;)
    {
        self waittill("spawned_player");

        self setClientDvar("r_dof_enable", 0);
        self setClientDvar("r_lodBiasRigid", -1000);
        self setClientDvar("r_lodBiasSkinned", -1000);
        self setClientDvar("r_lodScaleRigid", 1);
        self setClientDvar("r_lodScaleSkinned", 1);
        self setClientDvar("sm_sunquality", 3);
        self setClientDvar("cg_fovMin", "90");

        if (self.nice_graphics == 1)
        {
            self.nice_graphics = 0;

            self setClientDvar("r_fog", 0);
            self setClientDvar("r_enablePlayerShadow", 1);

            self UseServerVisionSet(1);
            self SetVisionSetForPlayer("", 0);
        }
    }
}

track_revives_gamewide()
{
    self endon("disconnect");

    while (true)
    {
        self waittill("player_revived");

        if (use_solo_revive())
            continue;

        if (!isDefined(self._revives_total))
            self._revives_total = 0;

        self._revives_total++;

        if (self._revives_total >= 3)
            self._perks_restore_disabled = true;
    }
}

reconnect_perk_manager()
{
    self endon("disconnect");

    for (;;)
    {
        // listen for spawn, normal revive, and WW start
        ev = thread_wait_any("spawned_player", "player_revived", "fake_revive");

        // Count revives BEFORE perk restore so the 3rd solo down blocks QR immediately
        if (ev == "player_revived")
        {
            if (use_solo_revive())
            {
                // Don't count Who's Who as consuming a solo QR use
                if (!is_whoswho_active())
                {
                    if (!isDefined(self._solo_qr_used))
                        self._solo_qr_used = 0;

                    self._solo_qr_used++;

                    // After 3 solo self-revives, never restore QR again
                    if (self._solo_qr_used >= 3)
                    {
                        self._perks_restore_disabled = true;
                        self.lives = 0;
                        flag_set("solo_revive");
                    }
                    else
                    {
                        // Allow next self-revive back before the 3rd use
                        self.lives = 1;
                    }
                }
            }
            else
            {
                if (!isDefined(self._revives_total))
                    self._revives_total = 0;

                self._revives_total++;

                if (self._revives_total >= 3)
                    self._perks_restore_disabled = true;
            }
        }

        wait 0.05;

        // MOTD afterlife intro is longer
        if (level.script == "zm_prison")
            wait 2.5;

        // If this came from WW's fake_revive, wait until the merge finishes
        if (ev == "fake_revive")
        {
            wait_whoswho_merge();
            wait 0.2;
        }

        // ---- Restore core perks ----
        if (!self._perks_restore_disabled)
            self sq_give_player_all_perks();
        else
            self sq_give_player_all_perks_except(array("specialty_quickrevive"));

        // ---- Always-on bonus perks (permanent) ----
        self thread apply_bonus_perks();

        // ---- Jug HP once perks are settled ----
        if (self hasperk("specialty_armorvest"))
        {
            if (!isDefined(self._jug_hp_set) || !self._jug_hp_set)
            {
                if (isDefined(level.zombie_vars["zombie_perk_juggernaut_health"]))
                    self SetMaxHealth(level.zombie_vars["zombie_perk_juggernaut_health"]);
                self._jug_hp_set = true;
            }
        }
    }
}

// helper: wait on any of up to 4 events, return which one fired
thread_wait_any(a, b, c, d)
{
    self endon("disconnect");
    tag = "wt_any_" + randomint(1<<30);

    if (isDefined(a)) self thread __arm_wait_and_notify(a, tag);
    if (isDefined(b)) self thread __arm_wait_and_notify(b, tag);
    if (isDefined(c)) self thread __arm_wait_and_notify(c, tag);
    if (isDefined(d)) self thread __arm_wait_and_notify(d, tag);

    self waittill(tag, which);
    self notify("__disarm_" + tag);
    return which;
}

__arm_wait_and_notify(ev, tag)
{
    self endon("__disarm_" + tag);
    self waittill(ev);
    self notify(tag, ev);
}

watch_perk_purchases()
{
    self endon("disconnect");

    for (;;)
    {
        self waittill("perk_purchased", perk);

        if (perk == "specialty_quickrevive")
            self thread handle_qr_solo_purchase(perk);
    }
}

use_solo_revive()
{
    players = GetPlayers();
    return (isDefined(players) && players.size <= 1);
}

handle_qr_solo_purchase(perk)
{
    if (!use_solo_revive())
        return;

    if (!isDefined(self._solo_qr_used))
        self._solo_qr_used = 0;

    // If all 3 solo self-revives are already used, never allow QR back
    if (self._solo_qr_used >= 3)
    {
        self.lives = 0;
        flag_set("solo_revive");
        return;
    }

    self.lives = 1;

    // Keep stock machine move behavior if something else relies on it
    if (!isDefined(level.solo_lives_given))
        level.solo_lives_given = 0;

    // Don't count the "free" QR if the map/framework sets this
    if (isDefined(level.solo_game_free_player_quickrevive))
    {
        level.solo_game_free_player_quickrevive = undefined;
    }
    else
    {
        level.solo_lives_given++;
    }

    // After 3 solo buys/uses, trigger stock flag that makes machine move/leave
    if (level.solo_lives_given >= 3)
        flag_set("solo_revive");

    self thread maps\mp\zombies\_zm_perks::solo_revive_buy_trigger_move(perk);
}

sq_give_player_all_perks()
{
    if (!isDefined(level.sq_perks_ready))
    {
        flag_wait("initial_blackscreen_passed");
        flag_wait("initial_players_connected");
        level.sq_perks_ready = true;
    }

    while (isDefined(self.afterlife) && self.afterlife)
        wait 0.05;

    if (!isDefined(level._all_perk_list))
    {
        level._all_perk_list = [];

        if (level.script != "zm_tomb")
        {
            machines = GetEntArray("zombie_vending", "targetname");

            for (i = 0; i < machines.size; i++)
            {
                if (machines[i].script_noteworthy == "specialty_weapupgrade")
                    continue;

                level._all_perk_list[level._all_perk_list.size] = machines[i].script_noteworthy;
            }
        }
        else
        {
            level._all_perk_list = level._random_perk_machine_perk_list;
        }
    }

    foreach (perk in level._all_perk_list)
    {
        if (isDefined(self.perk_purchased) && self.perk_purchased == perk)
            continue;

        if (self hasperk(perk) || self has_perk_paused(perk))
            continue;

        self give_perk(perk, 0);
        self notify("perk_acquired", perk);
        wait 0.05;
    }
}

sq_give_player_all_perks_except(exclude)
{
    if (!isDefined(level.sq_perks_ready))
    {
        flag_wait("initial_blackscreen_passed");
        flag_wait("initial_players_connected");
        level.sq_perks_ready = true;
    }

    while (isDefined(self.afterlife) && self.afterlife)
        wait 0.05;

    if (!isDefined(level._all_perk_list))
    {
        level._all_perk_list = [];

        if (level.script != "zm_tomb")
        {
            machines = GetEntArray("zombie_vending", "targetname");

            for (i = 0; i < machines.size; i++)
            {
                if (machines[i].script_noteworthy == "specialty_weapupgrade")
                    continue;

                level._all_perk_list[level._all_perk_list.size] = machines[i].script_noteworthy;
            }
        }
        else
        {
            level._all_perk_list = level._random_perk_machine_perk_list;
        }
    }

    ex = [];
    foreach (e in exclude) ex[e] = true;

    foreach (perk in level._all_perk_list)
    {
        if (isDefined(ex[perk]))
            continue;

        if (isDefined(self.perk_purchased) && self.perk_purchased == perk)
            continue;

        if (self hasperk(perk) || self has_perk_paused(perk))
            continue;

        self give_perk(perk, 0);
        self notify("perk_acquired", perk);
        wait 0.05;
    }
}

apply_bonus_perks()
{
    self notify("stop_bonus_perks");
    self endon("disconnect");
    self endon("stop_bonus_perks");

    bonus_perks = array(
        "specialty_flakjacket",
        "specialty_unlimitedsprint",
        "specialty_fasttoss",
        "specialty_fastads",
        "specialty_fastreload",
        "specialty_fastweaponswitch",
        "specialty_fastequipmentuse",
        "specialty_fastladderclimb",
        "specialty_fastmantle",
        "specialty_stalker",
        "specialty_sprintrecovery",
        "specialty_deadshot",
        "specialty_fallheight",
        "specialty_lightweight",
        "specialty_movefaster",
        "specialty_longersprint",
        "specialty_rof",
        "specialty_bulletaccuracy",
        "specialty_bulletpenetration"
    );

    foreach (perk in bonus_perks)
    {
        if (self hasperk(perk) || self has_perk_paused(perk))
            continue;

        for (i = 0; i < 5; i++)
        {
            if (self hasperk(perk) || self has_perk_paused(perk))
                break;

            self give_perk(perk, 0);
            self notify("perk_acquired", perk);
            wait 0.05;
        }
    }
}

// ===== UI/flag handlers you provided =====
on_player_revived()
{
    level endon("end_game");
    self endon("disconnect");

    while (1)
    {
        self waittill("player_revived", reviver);

        if (isDefined(self.e_chugabud_corpse))
            self.statusicon = "specialty_chugabud_zombies";
        else
            self.statusicon = "";

        objective_setgamemodeflags(self.obj_ind, 1);
    }
}

on_player_fake_revive()
{
    level endon("end_game");
    self endon("disconnect");

    while (1)
    {
        ev = thread_wait_any("fake_revive");

        if (is_true(level.zombiemode_using_chugabud_perk))
        {
            self.statusicon = "specialty_chugabud_zombies";
        }
        else if (is_true(level.zombiemode_using_afterlife))
        {
            self.statusicon = "hud_status_afterlife";
            objective_setgamemodeflags(self.obj_ind, 0);
        }
    }
}

is_whoswho_active()
{
    return isDefined(self.e_chugabud_corpse);
}

wait_whoswho_merge()
{
    if (!is_whoswho_active())
        return;

    for (i = 0; i < 300; i++)
    {
        if (!is_whoswho_active())
            break;
        wait 0.05;
    }
}