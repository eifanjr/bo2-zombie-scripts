#include maps\mp\zombies\_zm_utility;
#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\gametypes_zm\_hud_util;
#include maps\mp\gametypes_zm\_hud_message;
#include maps\mp\zombies\_zm_weapons;

init()
{
    level thread onplayerconnect();
}

onplayerconnect()
{
    for (;;)
    {
        level waittill("connected", player);
        player thread onplayerspawned();
    }
}

onplayerspawned()
{
    self endon("disconnect");

    for (;;)
    {
        self waittill("spawned_player");

        if (isdefined(self._apw_mgr_running) && self._apw_mgr_running)
            self notify("apw_mgr_stop");

        self._apw_mgr_running = true;
        self thread apw_manager();
    }
}

apw_manager()
{
    self endon("disconnect");
    self endon("apw_mgr_stop");

    self._apw_prev_set = [];
    self._apw_prev_current = undefined;
    self._apw_third_weapon = undefined;

    hud = apw_get_or_create_hud(self);
    apw_fade_out(hud, 0);

    wait 0.05;

    for (;;)
    {
        if (!is_player_valid(self) || !self hasPerk("specialty_additionalprimaryweapon"))
        {
            apw_fade_out(hud, 0.1);
            self._apw_third_weapon = undefined;
            self._apw_prev_set = [];
            self._apw_prev_current = undefined;
            wait 0.08;
            continue;
        }

        prims = self getWeaponsListPrimaries();
        prims_filtered = [];

        for (i = 0; i < prims.size; i++)
        {
            if (maps\mp\zombies\_zm_weapons::is_weapon_included(prims[i]) || maps\mp\zombies\_zm_weapons::is_weapon_upgraded(prims[i]))
                prims_filtered[prims_filtered.size] = prims[i];
        }

        apw_update_weapon_slots_ordered(self, self._apw_prev_set, prims_filtered, self._apw_prev_current, self getCurrentWeapon());

        if (prims_filtered.size >= 3)
        {
            self._apw_third_weapon = apw_get_last_valid_slot_weapon(self, prims_filtered);

            if (!isdefined(self._apw_third_weapon))
                self._apw_third_weapon = apw_fallback_third(prims_filtered);

            if (!apw_contains(prims_filtered, self._apw_third_weapon))
                self._apw_third_weapon = apw_fallback_third(prims_filtered);

            if (self getCurrentWeapon() == self._apw_third_weapon)
                apw_fade_in(hud, 0.12);
            else
                apw_fade_out(hud, 0.12);
        }
        else
        {
            apw_fade_out(hud, 0.12);
            self._apw_third_weapon = undefined;
        }

        self._apw_prev_set = prims_filtered;
        self._apw_prev_current = self getCurrentWeapon();

        wait 0.05;
    }
}

apw_get_or_create_hud(player)
{
    if (isdefined(player._apw_hud))
        return player._apw_hud;

    hud = newClientHudElem(player);
    hud.alignx = "right";
    hud.aligny = "bottom";
    hud.horzalign = "user_right";
    hud.vertalign = "user_bottom";
    hud.x = -165;
    hud.y = -5;
    hud.alpha = 0;
    hud.color = (1,1,1);
    hud.hidewheninmenu = 1;
    hud setShader("specialty_additionalprimaryweapon_zombies", 24, 24);

    player._apw_hud = hud;
    return hud;
}

apw_contains(arr, item)
{
    for (i = 0; i < arr.size; i++)
        if (arr[i] == item)
            return true;

    return false;
}

apw_fallback_third(curr)
{
    if (!isdefined(curr) || curr.size <= 0)
        return undefined;

    return curr[curr.size - 1];
}

apw_fade_in(hud, t)
{
    if (hud.alpha >= 1)
    {
        hud.alpha = 1;
        return;
    }

    steps = 5;
    dt = t / steps;
    stepval = 1.0 / steps;
    a = hud.alpha;

    for (i = 0; i < steps; i++)
    {
        a += stepval;
        if (a > 1) a = 1;

        hud.alpha = a;
        wait dt;
    }

    hud.alpha = 1;
}

apw_fade_out(hud, t)
{
    if (hud.alpha <= 0)
    {
        hud.alpha = 0;
        return;
    }

    steps = 5;
    dt = t / steps;
    stepval = 1.0 / steps;
    a = hud.alpha;

    for (i = 0; i < steps; i++)
    {
        a -= stepval;
        if (a < 0) a = 0;

        hud.alpha = a;
        wait dt;
    }

    hud.alpha = 0;
}

apw_update_weapon_slots_ordered(player, prev, curr, prev_current, curr_current)
{
    if (!isDefined(player.weapon_slots))
        player.weapon_slots = [];

    removed = [];
    added = [];

    for (i = 0; i < prev.size; i++)
        if (!apw_contains(curr, prev[i]))
            removed[removed.size] = prev[i];

    for (i = 0; i < curr.size; i++)
        if (!apw_contains(prev, curr[i]))
            added[added.size] = curr[i];

    if (prev.size == curr.size && removed.size == 1 && added.size == 1)
    {
        oldwep = removed[0];
        newwep = added[0];

        for (i = 0; i < player.weapon_slots.size; i++)
        {
            if (player.weapon_slots[i] == oldwep)
            {
                player.weapon_slots[i] = newwep;
                break;
            }
        }
    }

    for (i = 0; i < player.weapon_slots.size; i++)
    {
        if (player.weapon_slots[i] != "none" && !apw_contains(curr, player.weapon_slots[i]))
            player.weapon_slots[i] = "none";
    }

    for (i = 0; i < curr.size; i++)
    {
        weapon = curr[i];

        if (!apw_contains(player.weapon_slots, weapon))
        {
            inserted = false;

            for (j = 0; j < player.weapon_slots.size; j++)
            {
                if (player.weapon_slots[j] == "none")
                {
                    player.weapon_slots[j] = weapon;
                    inserted = true;
                    break;
                }
            }

            if (!inserted)
                player.weapon_slots[player.weapon_slots.size] = weapon;
        }
    }

    player.weapon_to_take_by_losing_specialty_additionalprimaryweapon = apw_get_last_valid_slot_weapon(player, curr);
}

apw_get_last_valid_slot_weapon(player, curr)
{
    if (!isDefined(player.weapon_slots))
        return undefined;

    for (i = player.weapon_slots.size - 1; i >= 0; i--)
    {
        if (player.weapon_slots[i] != "none" && apw_contains(curr, player.weapon_slots[i]))
            return player.weapon_slots[i];
    }

    return undefined;
}

additionalprimaryweapon_update_weapon_slots()
{
    primaries_that_can_be_taken = [];
    primaries = self getWeaponsListPrimaries();

    for (i = 0; i < primaries.size; i++)
    {
        if (maps\mp\zombies\_zm_weapons::is_weapon_included(primaries[i]) || maps\mp\zombies\_zm_weapons::is_weapon_upgraded(primaries[i]))
            primaries_that_can_be_taken[primaries_that_can_be_taken.size] = primaries[i];
    }

    if (!isDefined(self.weapon_slots))
        self.weapon_slots = [];

    self.weapon_to_take_by_losing_specialty_additionalprimaryweapon =
        apw_get_last_valid_slot_weapon(self, primaries_that_can_be_taken);
}