fx_version 'cerulean'
game 'gta5'

author 'BBC Radio'
description 'BBC Radio - Custom Radio Station Player for FiveM'
version '1.0.0'

lua54 'yes'

files {
    'html/index.html',
    'html/style.css',
    'html/js/script.js',
    'html/assets/icons/*.png'
}

ui_page 'html/index.html'

client_scripts {
    'client/client.lua'
}

server_scripts {
    'server/server.lua'
}

shared_scripts {
    'config.lua'
}

dependencies {
    '/server:4657'
}