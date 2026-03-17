#include maps\mp\zombies\_zm_utility;
#include maps\mp\_utility;
#include common_scripts\utility;

init()
{
    level thread onPlayerConnect();
}

onPlayerConnect()
{
    for (;;)
    {
        level waittill("connected", player);
        player thread refill_lethals_each_round();
        player thread recharge_frags();
        player thread recharge_semtex();
    }
}

refill_lethals_each_round()
{
    self endon("disconnect");

    last_round = -1;

    for (;;)
    {
        wait 0.25;

        if (!isDefined(level.round_number))
            continue;

        if (level.round_number == last_round)
            continue;

        last_round = level.round_number;

        wait 0.2;

        if (!isAlive(self))
            continue;

        if (self hasWeapon("frag_grenade_zm"))
            self setWeaponAmmoStock("frag_grenade_zm", 4);

        if (self hasWeapon("sticky_grenade_zm"))
            self setWeaponAmmoStock("sticky_grenade_zm", 4);
    }
}

recharge_frags()
{
    self endon("disconnect");

    recharge_time = 15;

    for (;;)
    {
        wait 1;

        if (!isAlive(self))
            continue;

        if (!self hasWeapon("frag_grenade_zm"))
            continue;

        stock = self GetWeaponAmmoStock("frag_grenade_zm");

        if (!isDefined(stock))
            continue;

        if (stock >= 4)
            continue;

        wait recharge_time;

        if (!isAlive(self))
            continue;

        if (!self hasWeapon("frag_grenade_zm"))
            continue;

        stock = self GetWeaponAmmoStock("frag_grenade_zm");

        if (isDefined(stock) && stock < 4)
            self setWeaponAmmoStock("frag_grenade_zm", stock + 1);
    }
}

recharge_semtex()
{
    self endon("disconnect");

    recharge_time = 15;

    for (;;)
    {
        wait 1;

        if (!isAlive(self))
            continue;

        if (!self hasWeapon("sticky_grenade_zm"))
            continue;

        stock = self GetWeaponAmmoStock("sticky_grenade_zm");

        if (!isDefined(stock))
            continue;

        if (stock >= 4)
            continue;

        wait recharge_time;

        if (!isAlive(self))
            continue;

        if (!self hasWeapon("sticky_grenade_zm"))
            continue;

        stock = self GetWeaponAmmoStock("sticky_grenade_zm");

        if (isDefined(stock) && stock < 4)
            self setWeaponAmmoStock("sticky_grenade_zm", stock + 1);
    }
}