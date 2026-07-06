Config = {}

Config.Command = "bbcradio"
Config.UseXsound = true
Config.XsoundResourceName = "xsound"

-- GTA V Radio Stations
Config.Stations = {
    {
        name = "BBC Bassline",
        url = "https://youtu.be/DgLEoCaDi-M?list=RDDgLEoCaDi-M", -- Replace with actual stream URL
        icon = "assets/icons/bbclogo1.png",
        isCustom = false
    },
    {
        name = "Blonded",
        url = "https://youtu.be/-tVumJBaTWY?si=ri-uq3dizTx0buIs", -- Replace with actual stream URL
        icon = "assets/icons/blonded.png",
        isCustom = false
    },
    {
        name = "Channel X",
        url = "https://youtu.be/HHG44PJ0oyo?si=AL9MEZgbVtjNkZqk", -- Replace with actual stream URL
        icon = "assets/icons/channelx.png",
        isCustom = false
    },
    {
        name = "East Los FM",
        url = "https://youtu.be/xTpsoTmhdNc?si=2Nhv0D5PXZxXsl-Z", -- Replace with actual stream URL
        icon = "assets/icons/eastlos.png",
        isCustom = false
    },
    {
        name = "Flylo FM",
        url = "https://youtu.be/3P-ux63rHkU?si=_kM7Uane9kkbY2g1", -- Replace with actual stream URL
        icon = "assets/icons/flylo.png",
        isCustom = false
    },
    {
        name = "iFruit Radio",
        url = "https://youtu.be/fpvJaphZ2_g?si=W5pHn69aH-Ib1rpb", -- Replace with actual stream URL
        icon = "assets/icons/ifruit.png",
        isCustom = false
    },
    {
        name = "Lowdown Radio",
        url = "https://youtu.be/RT9h-C24idQ?si=0oRKY5xNtvy6ziL6", -- Replace with actual stream URL
        icon = "assets/icons/lowdown.png",
        isCustom = false
    },
    {
        name = "The Lab",
        url = "https://youtu.be/Xy75nA56vcc?si=FPWJQBGPHvKiR-_d", -- Replace with actual stream URL
        icon = "assets/icons/thelab.png",
        isCustom = false
    },
    {
        name = "Non Stop Pop",
        url = "https://youtu.be/Fjp0wu3lEHk?si=EPKTkccRVNOYxC0Y", -- Replace with actual stream URL
        icon = "assets/icons/nonstoppop.png",
        isCustom = false
    },
    {
        name = "Radio Los Santos",
        url = "https://youtu.be/C3_FSXZtRe8?si=x-xuT8ALM0b1JIf9", -- Replace with actual stream URL
        icon = "assets/icons/radiolossantos.png",
        isCustom = false
    }
    ,
    {
        name = "Test MP3 Stream",
        url = "https://files.freemusicarchive.org/storage-freemusicarchive-org/music/no_curator/Kevin_MacLeod/Ensuing_Data/Kevin_MacLeod_-_Ensuing_Data.mp3",
        icon = "assets/icons/default.png",
        isCustom = true
    }
}

-- Radio Settings
Config.Volume = 0.3
Config.Distance = 15.0  -- Distance at which radio can be heard
Config.FadeSpeed = 0.05  -- Volume fade speed
Config.UseServerFallback = false -- Set to true only if you specifically need server-side playback
Config.PositionUpdateInterval = 120  -- Delay between position updates while moving normally (ms)
Config.PositionUpdateFastInterval = 60  -- Delay between position updates while moving quickly (ms)
Config.PositionUpdateDistance = 0.8  -- Minimum movement before sending a new position update (meters)
Config.PositionUpdateFastDistance = 1.2  -- Minimum movement before sending a new position update at high speed (meters)
