#include maps\mp\zombies\_zm_utility;

init()
{
    // Only run on (MOTD = zm_prison)
    if ( !is_motd() )
        return;

    f = getfunction("maps\\mp\\zombies\\_zm_afterlife", "afterlife_doors_close");
    if (isdefined(f))
    {
        replaceFunc(f, ::sq_afterlife_doors_close);
    }

    waittillframeend;
    level.afterlife_give_loadout2 = level.afterlife_give_loadout;
    level.afterlife_give_loadout = ::afterlifegive;

    level thread onplayerconnect();
}

is_motd()
{
    map = getDvar("mapname");
    return isDefined(map) && toLower(map) == "zm_prison";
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

        // Added weapon give
        self giveweapon("lightning_hands_zm");
    }
}

sq_afterlife_doors_close()
{
    n_network_sent = 0;

    a_show = getentarray("afterlife_show", "targetname");
    a_show = arraycombine(a_show, getentarray("afterlife_prop", "script_noteworthy"), 0, 0);

    foreach (ent in a_show)
    {
        n_network_sent++;
        if (n_network_sent > 10)
        {
            n_network_sent = 0;
            wait_network_frame();
        }
        if (isdefined(ent))
            ent setvisibletoplayer(self);
    }

    a_show = getentarray("zombie_door", "targetname");
    a_show = arraycombine(a_show, getentarray("zombie_door", "targetname"), 0, 0);
    a_show = arraycombine(a_show, getentarray("quest_trigger", "script_noteworthy"), 0, 0);
    a_show = arraycombine(a_show, getentarray("trap_trigger", "script_noteworthy"), 0, 0);
    a_show = arraycombine(a_show, getentarray("travel_trigger", "script_noteworthy"), 0, 0);

    foreach (ent in a_show)
    {
        n_network_sent++;
        if (n_network_sent > 10)
        {
            n_network_sent = 0;
            wait_network_frame();
        }
        if (isdefined(ent))
            ent setvisibletoplayer(self);
    }

    if (isdefined(self.claymores))
    {
        foreach (claymore in self.claymores)
        {
            if (isdefined(claymore.pickuptrigger))
                claymore.pickuptrigger setvisibletoplayer(self);
        }
    }
}

afterlifegive()
{
    self [[level.afterlife_give_loadout2]]();
    self setviewmodel("c_zom_ghost_viewhands");
}
