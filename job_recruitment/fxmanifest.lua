fx_version 'adamant'
game 'gta5'
description 'Shared Job Recruitment Portal — T&C Signature UI for all departments'
version '1.0.0'
lua54 'yes'

shared_scripts {
	'@es_extended/imports.lua'
}

client_scripts {
	'client/main.lua'
}

server_scripts {
	'@oxmysql/lib/MySQL.lua',
	'server/main.lua'
}

ui_page 'ui/index.html'

files {
	'ui/index.html',
	'ui/style.css',
	'ui/script.js'
}

dependencies {
	'es_extended'
}
