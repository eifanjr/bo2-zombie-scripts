init()
{
    
    level thread onplayerconnect();
}

onplayerconnect()
{
    
    for (;;)
    {
        level waittill("connecting", player);
        player.clientid = level.clientid;
        level.clientid++;
        player thread onplayerspawned();
    }
}

onplayerspawned()
{
    
    self waittill("spawned_player");

    {
        self.score = 50000;
    }
}