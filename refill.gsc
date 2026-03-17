#include common_scripts\utility;
#include maps\mp\_utility;
#include maps\mp\zombies\_zm_utility;
#include maps\mp\zombies\_zm_weapons;

init()
{
    // Hook weapon ammo giver
    replacefunc( maps\mp\zombies\_zm_weapons::ammo_give, ::new_ammo_give );

    // Player lifecycle
    level thread OnPlayerConnect();
}

OnPlayerConnect()
{
    level endon("end_game");

    for (;;)
    {
        level waittill("connected", player);
        player thread OnPlayerSpawned();
    }
}

OnPlayerSpawned()
{
    self endon("disconnect");

    for (;;)
    {
        self waittill("spawned_player");
        waittillframeend;

        // (Re)start the Max Ammo listener per life
        self notify("ammo_listener_stop"); // stop any old one
        self thread MaxAmmoClipRefillLoop();
    }
}

MaxAmmoClipRefillLoop()
{
    self endon("disconnect");
    self endon("death");
    self endon("ammo_listener_stop");

    for (;;)
    {
        self waittill_any("zmb_max_ammo", "max_ammo");

        weapons = self getweaponslist(1);
        if (!isdefined(weapons))
            continue;

        for (i = 0; i < weapons.size; i++)
        {
            w = weapons[i];
            if (!isdefined(w))
                continue;

            // Skip grenades/equipment/offhands entirely
            if (is_offhand_weapon(w))
                continue;

            base = get_weapon_with_attachments(w);
            if (!isdefined(base))
                base = w;

            clipmax = weaponclipsize(base);
            if (clipmax > 0)
            {
                self setweaponammoclip(base, clipmax);
            }
        }
    }
}

new_ammo_give( weapon )
{
    give_reserve = 0;
    fill_clip    = 0;

    // If it's an offhand (grenades/equipment), do nothing avoid scaling weirdness
    if (is_offhand_weapon(weapon))
        return 0;

    weapon = get_weapon_with_attachments( weapon );
    if (!isdefined(weapon))
        return 0;

    stock_max = weaponstartammo( weapon );
    clip_max  = weaponclipsize( weapon );
    clip_now  = self getweaponammoclip( weapon );
    stock_now = self getammocount( weapon );

    stock_left = stock_now - clip_now;

    if (stock_left < stock_max)
        give_reserve = 1;

    if (clip_now < clip_max)
        fill_clip = 1;

    if (give_reserve || fill_clip)
    {
        self play_sound_on_ent("purchase");

        if (give_reserve)
        {
            self givemaxammo( weapon );

            alt = weaponaltweaponname( weapon );
            if (isdefined(alt) && alt != "none")
            {
                self givemaxammo( alt );
            }
        }

        if (fill_clip)
        {
            clip_max2 = weaponclipsize( weapon );
            if (clip_max2 > 0)
                self setweaponammoclip( weapon, clip_max2 );
        }

        return 1;
    }

    return 0;
}
