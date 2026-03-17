#include common_scripts\utility;
#include maps\mp\_utility;
#include maps\mp\zombies\_zm_powerups;
#include maps\mp\zombies\_zm_utility;

#define TP_COST 5000         // cost per teleport
#define TP_COOLDOWN_MS 600     // 0.6s per-node cooldown
#define ARRIVAL_LOCK_MS 600    // anti-bounce after arrival

init()
{
    precachemodel("tag_origin"); // invisible anchor for FX
    level thread onPlayerConnect();
    thread teleporter_setup();
}

onPlayerConnect()
{
    level endon("end_game");
    self endon("disconnect");
    self thread onPlayerSpawned();
}

onPlayerSpawned()
{
    level endon("end_game");
    self endon("disconnect");
    for(;;)
    {
        self waittill("spawned_player");
    }
}

/*
===================== PUT YOUR COORDS HERE =====================
Use exactly ONE line per map. Replace BOTH (0,0,0) tuples:

create_teleporter_pair( (Ax,Ay,Az), (Bx,By,Bz) ); // A <-> B
===============================================================
*/
teleporter_setup()
{
    if (getDvar("mapname") == "zm_prison") // Mob of the Dead
    {
        create_teleporter_pair( (1968,10325,1371), (-462,-3335,-8415) ); // A <-> B  <<< PUT COORDS HERE
    }
    else if (getDvar("mapname") == "zm_highrise") // Die Rise
    {
        create_teleporter_pair( (1541,1227,3430), (2958,95,1328) ); // A <-> B  <<< PUT COORDS HERE
    }
    else if (getDvar("mapname") == "zm_buried") // Buried
    {
        create_teleporter_pair( (930,-1054,95), (6558,743,-97) ); // A <-> B  <<< PUT COORDS HERE
    }
    else if (getDvar("mapname") == "zm_nuked") // Nuketown
    {
        create_teleporter_pair( (-1245,663,-20), (1402,505,-20) ); // A <-> B  <<< PUT COORDS HERE
    }
    else if (getDvar("mapname") == "zm_transit") // Tranzit
    {
        create_teleporter_pair( (-11545,-2615,232), (1058,-211,-265) ); // A <-> B  <<< PUT COORDS HERE
    }
    else if (getDvar("mapname") == "zm_tomb") // Origins
    {
        create_teleporter_pair( (2163,5080,-265), (65,98,357) ); // A <-> B  <<< PUT COORDS HERE
            create_teleporter_pair( (113,-42,-713), (10784,-7876,-425) ); // A <-> B  <<< PUT COORDS HERE
    }
}

/* ===================== CORE TWO-WAY PADS ===================== */

create_teleporter_pair(orgA, orgB)
{
    nodeA = _spawn_tp_node(orgA);
    nodeB = _spawn_tp_node(orgB);

    nodeA.partner = nodeB;
    nodeB.partner = nodeA;

    nodeA thread _tp_use_think();
    nodeB thread _tp_use_think();
}

// Spawns an invisible node and (if available) attaches power-up glow FX
_spawn_tp_node(origin)
{
    node = spawn("script_model", origin);
    node setmodel("tag_origin"); // invisible anchor

    // Safe FX: only play if the effect key exists for this map
    if (isdefined(level._effect) && isdefined(level._effect["powerup_on"]))
        playfxontag(level._effect["powerup_on"], node, "tag_origin");

    node makeusable();
    node setcursorhint("HINT_NOICON");

    node.cost = TP_COST;
    node.cooldown_ms = TP_COOLDOWN_MS;
    node.next_ready = 0;

    node sethintstring("Hold ^3&&1^7 to Teleport [Cost: " + node.cost + "]");

    return node;
}

_tp_use_think()
{
    self endon("death");
    for (;;)
    {
        self waittill("trigger", player);

        if (!player usebuttonpressed())
            continue;

        if (!isdefined(self.partner))
            continue;

        now = gettime();

        // anti-bounce after arrival
        if (isdefined(player._tp_lock_until) && now < player._tp_lock_until)
            continue;

        // per-node cooldown
        if (now < self.next_ready)
            continue;

        // funds check (silent)
        if (!isdefined(player.score)) player.score = 0;
        if (player.score < self.cost)
            continue;

        // charge + cooldown
        player.score -= self.cost;
        self.next_ready = now + self.cooldown_ms;

        // purchase sound like your ammo buy
        player play_sound_on_ent("purchase");

        // --- teleport with ground snap (no bounce) ---
        dest = _tp_find_ground(self.partner.origin);
        player setvelocity((0,0,0));
        player setorigin(dest);
        player thread _tp_arrival_soft_landing();
        // ---------------------------------------------

        // brief lock so you can step off before it re-triggers
        player._tp_lock_until = now + ARRIVAL_LOCK_MS;
    }
}

/* ===================== HELPERS: ground snap + soft landing ===================== */

_tp_find_ground(pos)
{
    // trace down to the floor from slightly above the target
    start = pos + (0,0,48);
    end   = pos + (0,0,-192);
    tr = bullettrace(start, end, false, undefined);

    if (tr["fraction"] < 1)
        return tr["position"] + (0,0,4); // tiny lift so you don't clip

    // fallback if nothing hit (rare)
    return pos + (0,0,6);
}

_tp_arrival_soft_landing()
{
    self setvelocity((0,0,0));
    self freezecontrols(true);
    wait(0.20); // quick settle
    self freezecontrols(false);
}
