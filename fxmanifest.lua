fx_version 'cerulean'
game 'gta5'
name 'rsg-voice'
author 'RexShack'
version '1.4.2'
repository 'https://github.com/Rexshack-FiveM/rsg-voice'
description 'RSG voice for FiveM for GTA V Enhanced: proximity, radio and calls'
shared_scripts { '@rsg-core/shared/locale.lua', 'shared/config.lua' }
client_script 'client/main.lua'
server_script 'server/main.lua'
ui_page 'html/index.html'
files { 'html/*', 'locales/*.json' }
dependencies { 'rsg-core', '/onesync' }
