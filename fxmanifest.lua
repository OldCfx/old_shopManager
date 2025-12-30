fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'oldMoney'
description 'Shop manager'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/config.lua'
}

client_scripts {
    "rageUI/RMenu.lua",
    "rageUI/menu/RageUI.lua",
    "rageUI/menu/Menu.lua",
    "rageUI/menu/MenuController.lua",
    "rageUI/components/*.lua",
    "rageUI/menu/elements/*.lua",
    "rageUI/menu/items/*.lua",
    "rageUI/menu/panels/*.lua",
    "rageUI/menu/panels/*.lua",
    "rageUI/menu/windows/*.lua",
    'client/*.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/*.lua'
}
