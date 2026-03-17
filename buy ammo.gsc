#include common_scripts\utility;
#include maps\mp\_utility;
#include maps\mp\zombies\_zm_powerups;
#include maps\mp\zombies\_zm_utility;

init()
{
    level thread onPlayerConnect();
    thread ammo_purchase();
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

ammo_purchase() // X,Y,Z
{
    if (getDvar("mapname") == "zm_prison") // Mob of the Dead
    {
        create_ammo_box((3404, 10022, 1745)); // Roft
        create_ammo_box((3280, 10020, 1390)); // Cafe
        create_ammo_box((-93, 8845, 1172)); // Double Tap
        create_ammo_box((728, 6558, 250)); //Jugg
        create_ammo_box((-1062, -3234, -8415)); // Bridge 
    }
    else if (getDvar("mapname") == "zm_highrise") // Die Rise
    {
        create_ammo_box((3665, 1971, 2198)); //Shaft
        create_ammo_box((1916, 1151, 3255)); //Escalator
        create_ammo_box((2994, 1140, 1475)); //Buddha
        create_ammo_box((1830, 1462, 3080)); // Mainroom
        create_ammo_box((2214, 2407, 3080)); // Bar
        create_ammo_box((1045, 1352, 1490)); // Elevator
    }
    else if (getDvar("mapname") == "zm_buried") // Buried
    {
        create_ammo_box((-3074, -202, 1390));  // Spawn
        create_ammo_box((-2954, -676, 1260));  // Spawn Below
        create_ammo_box((-703, 931, 40));  // Jugg
        create_ammo_box((6476, 625, -97)); // Pap
        create_ammo_box((740, -1948, 220)); // Saloon
    }
    else if (getDvar("mapname") == "zm_nuked") // Nuketown
    {
        create_ammo_box((-990, 474, -20));  // Green House
        create_ammo_box((-1426, 1105, -30));  // Backyard
        create_ammo_box((719, 647, -20));  // Yellow House  
    }
    else if (getDvar("mapname") == "zm_transit") // Transit
    {
        create_ammo_box((993, 257, -1)); // Town
        create_ammo_box((504, -1341, 158)); // Town Stairs
        create_ammo_box((8332, -4693, 300));  // Farm
        create_ammo_box((6828, -6161, -39));  // Farm Fence
        create_ammo_box((7198, -5805, -10));  // Farm Main
        create_ammo_box((-7406, 4177, -20));  // Bus Depot
    }
    else if (getDvar("mapname") == "zm_tomb") // Origins
    {
        create_ammo_box((-203, 2, -715)); // Bottom Pap
        create_ammo_box((2486, 5489, -335)); // Spawn
        create_ammo_box((110, 4880, -260)); // Tank Stop 2
        create_ammo_box((580, 2560, -92)); // Gen 3
        create_ammo_box((9910, -7877, -425)); //Crazy place
        create_ammo_box((-2525, 463, 275));  //Gen 5
    }
}

create_ammo_box(origin)
{
    trigger = spawn("script_model", origin);
    trigger setmodel("zombie_ammocan");
    playfxontag(level._effect["powerup_on"], trigger, "tag_origin");
    trigger makeusable();
    trigger setcursorhint("HINT_NOICON");
    trigger sethintstring("Hold ^3&&1^7 to buy Ammo [Cost: 5000]");

    trigger thread animate_model();
    trigger thread handle_ammo_purchase(trigger);
}

handle_ammo_purchase(trigger)
{
    for (;;)
    {
        trigger waittill("trigger", player);
        player thread update_hintstring(trigger);

        if (player usebuttonpressed())
        {
            cost = 5000; // Fixed ammo cost

            if (player.score >= cost)
            {
                player.last_ammo_purchase_time = gettime();
                player thread ammo_give(player);
                player.score -= cost;
                player play_sound_on_ent("purchase");
            }
        }
    }
}


animate_model()
{
    self endon("disconnect");
    self endon("end_game");

    while (1)
    {
        self rotateyaw(360, 3); 
        wait (1);
    }
}

update_hintstring(trigger)
{
    self endon("disconnect");
    self endon("end_game");
    while (1)
    {
        cost = 5000; // Fixed ammo cost
        trigger sethintstring("Hold ^3&&1^7 to buy Ammo [Cost: " + cost + "]");
        wait(0.5); 
    }
}

ammo_give(player)
{
    // Max Ammo effect
    level thread full_ammo_powerup(self, player);
    player thread powerup_vo("full_ammo");
}