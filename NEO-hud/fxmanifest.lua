fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'moonjagh-hud'
author 'MOONJAGH'
version '1.0.0'

shared_scripts {
    'shared/config.lua',
    'shared/framework.lua'
}

client_scripts {
    'client/bridge.lua',
    'client/main.lua'
}

server_scripts {
    'server/bridge.lua',
    'server/main.lua'
}

ui_page 'ui/index.html'

files {
    'ui/index.html',
    'ui/css/*.css',
    'ui/js/*.js',
    'ui/fonts/*.woff2',
    'ui/icon/*.*'
}
