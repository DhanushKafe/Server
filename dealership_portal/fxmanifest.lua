fx_version "cerulean"
game "gta5"
author "Antigravity"
description "Dealership Portal with premium Customer & Dealer UIs"
version "1.0.0"

shared_scripts {
    "config.lua",
    "@es_extended/imports.lua"
}

client_scripts {
    "client.lua"
}

server_scripts {
    "@oxmysql/lib/MySQL.lua",
    "server.lua"
}

ui_page "ui/index.html"

files {
    "ui/index.html",
    "ui/style.css",
    "ui/script.js"
}
