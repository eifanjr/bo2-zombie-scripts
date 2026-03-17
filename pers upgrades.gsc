#include common_scripts\utility;
#include maps\mp\_utility;
#include maps\mp\zombies\_zm_utility;
#include maps\mp\zombies\_zm_stats;

init()
{
    level thread onPlayerConnect();
}

onPlayerConnect()
{
    for (;;)
    {
        level waittill("connected", player);

        player thread pers_upgrades_player_init();
    }
}

pers_upgrades_player_init()
{
    self endon("disconnect");

    if (!isDefined(self._pers_upgrades_init))
    {
        self._pers_upgrades_init = true;
        self thread pers_upgrades_maintenance();
    }

    for (;;)
    {
        self waittill("spawned_player");

        flag_wait("initial_blackscreen_passed");

        self pers_apply_upgrades();
    }
}

pers_upgrades_maintenance()
{
    self endon("disconnect");

    flag_wait("initial_blackscreen_passed");

    for (;;)
    {
        self pers_apply_upgrades();
        wait 30;
    }
}

pers_apply_upgrades()
{
    self maps\mp\zombies\_zm_stats::set_client_stat("pers_boarding",               74);
    self maps\mp\zombies\_zm_stats::set_client_stat("pers_revivenoperk",           17);
    self maps\mp\zombies\_zm_stats::set_client_stat("pers_multikill_headshots",     5);
    self maps\mp\zombies\_zm_stats::set_client_stat("pers_cash_back_bought",       50);
    self maps\mp\zombies\_zm_stats::set_client_stat("pers_cash_back_prone",        15);
    self maps\mp\zombies\_zm_stats::set_client_stat("pers_insta_kill",              2);
    self maps\mp\zombies\_zm_stats::set_client_stat("pers_jugg",                    3);
    self maps\mp\zombies\_zm_stats::set_client_stat("pers_flopper_counter",         1);
    self maps\mp\zombies\_zm_stats::set_client_stat("pers_pistol_points_counter",   1);
    self maps\mp\zombies\_zm_stats::set_client_stat("pers_double_points_counter",   1);
    self maps\mp\zombies\_zm_stats::set_client_stat("pers_perk_lose_counter",       3);
    self maps\mp\zombies\_zm_stats::set_client_stat("pers_sniper_counter",          1);
    self maps\mp\zombies\_zm_stats::set_client_stat("pers_box_weapon_counter",      5);
    self maps\mp\zombies\_zm_stats::set_client_stat("pers_nube_counter",            1);
}