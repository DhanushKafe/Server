fx_version 'cerulean'
game 'gta5'
lua54 'yes'


author 'Antigravity'
description 'Airport Newbie Welcome Center'
version '1.0.0'

client_scripts {
    'client.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}

ui_page 'ui/index.html'

files {
    'ui/index.html',
    'ui/style.css',
    'ui/script.js'
}
