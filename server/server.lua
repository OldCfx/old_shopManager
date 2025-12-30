local shops = {}
local jsonFile <const> = 'data/shops.json'




CreateThread(function()
    Wait(500)
    local file = LoadResourceFile(GetCurrentResourceName(), jsonFile)
    if file then
        local loaded = json.decode(file)
        if loaded then
            shops = loaded
            for _, s in pairs(shops) do
                exports.ox_inventory:RegisterShop(s.internal, {
                    name = s.label,
                    inventory = s.items
                })
            end
            TriggerClientEvent('ox_shops:sync', -1, shops)
        end
    else
        shops = {}
        SaveResourceFile(GetCurrentResourceName(), jsonFile, json.encode(shops, { indent = true }), -1)
    end
end)




local function saveShops()
    SaveResourceFile(GetCurrentResourceName(), jsonFile, json.encode(shops, { indent = true }), -1)
end




lib.addCommand('shopmanager', {
    help = 'Ouvre le menu de gestion des shops',
    restricted = Config.AdminGroups,
}, function(source)
    TriggerClientEvent('ox_shops:openMenu', source)
end)



RegisterNetEvent('ox_shops:createShop', function(data)
    local src    = source
    local label  = data.label
    local coords = data.coords
    local items  = data.items
    local blip   = data.blip or false

    if not label or not coords or not items or #items == 0 then
        lib.notify(src, { title = 'Shop Manager', description = 'Création invalide !', type = 'error' })
        return
    end

    local newId = (#shops > 0) and (shops[#shops].id + 1) or 1
    local internal = 'shop_' .. tostring(newId)

    exports.ox_inventory:RegisterShop(internal, {
        name      = label,
        inventory = items
    })

    shops[#shops + 1] = {
        id       = newId,
        internal = internal,
        label    = label,
        coords   = coords,
        items    = items,
        blip     = blip
    }

    saveShops()

    lib.notify(src, { title = 'Shop Manager', description = 'Shop créé avec succès !', type = 'success' })
    TriggerClientEvent('ox_shops:sync', -1, shops)
end)

RegisterNetEvent('shopManager:updateShop', function(data)
    local src = source
    for _, s in ipairs(shops) do
        if s.id == data.id then
            s.label  = data.label
            s.coords = data.coords
            s.items  = data.items
            s.blip   = data.blip or false

            exports.ox_inventory:RegisterShop(s.internal, {
                name      = s.label,
                inventory = s.items
            })
            saveShops()
            lib.notify(src, { title = 'Shop Manager', description = 'Shop mis à jour !', type = 'success' })
            TriggerClientEvent('ox_shops:sync', -1, shops)
            return
        end
    end
end)


RegisterNetEvent('shopManager:duplicateShop', function(id, coords)
    local src = source
    for _, s in ipairs(shops) do
        if s.id == id then
            local newId = (#shops > 0) and (shops[#shops].id + 1) or 1
            local internal = 'shop_' .. tostring(newId)
            local newLabel = s.label .. ' (copie)'

            exports.ox_inventory:RegisterShop(internal, {
                name      = newLabel,
                inventory = s.items,
            })

            shops[#shops + 1] = {
                id       = newId,
                internal = internal,
                label    = newLabel,
                coords   = coords,
                items    = s.items
            }

            SaveResourceFile(GetCurrentResourceName(), jsonFile, json.encode(shops, { indent = true }), -1)
            TriggerClientEvent('ox_shops:sync', -1, shops)
            return
        end
    end
    lib.notify(src, { title = 'Shop Manager', description = 'Shop introuvable.', type = 'error' })
end)

RegisterNetEvent('shopManager:deleteShop', function(internal)
    for i, s in ipairs(shops) do
        if s.internal == internal then
            table.remove(shops, i)
            break
        end
    end
    saveShops()
    TriggerClientEvent('ox_shops:sync', -1, shops)
end)




lib.callback.register('ox_shops:getAll', function(source)
    return shops
end)
