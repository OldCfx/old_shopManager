local textUi = false
local shops = {}
local points = {}
local shopBlips = {}
local activePoint = nil
local actions = { "Modifier", "Supprimer" }
local indexAction = 1
local firstspawn = true

RegisterNetEvent('ox_shops:openMenu', function()
    OpenShopManager()
end)

RegisterNetEvent('ox_shops:sync', function(all)
    shops = all
    RefreshPoints()
end)

function RefreshPoints()
    for _, p in pairs(points) do p:remove() end
    for _, b in pairs(shopBlips) do RemoveBlip(b) end
    points = {}
    shopBlips = {}

    for _, s in ipairs(shops) do
        local p = lib.points.new({
            coords = vec3(s.coords.x, s.coords.y, s.coords.z),
            distance = Config.MarkerDistance,
            nearby = function(self)
                DrawMarker(25, self.coords.x, self.coords.y, self.coords.z - 1.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.0, 0.3,
                    0.3, 0.3,
                    0, 255, 0, 100, false, false, 2, false, nil, nil, false)
                if self.currentDistance < Config.InteractionDistance then
                    if activePoint ~= self then
                        activePoint = self
                        if not textUi then
                            textUi = true
                            lib.showTextUI('[E] - Acceder au shop', { icon = 'fa-store' })
                        end
                    end
                    if IsControlJustReleased(0, 38) then
                        exports.ox_inventory:openInventory('shop', { type = s.internal })
                    end
                else
                    if activePoint == self then
                        activePoint = nil
                        if textUi then
                            textUi = false
                            lib.hideTextUI()
                        end
                    end
                end
            end
        })
        table.insert(points, p)

        if s.blip then
            local blip = AddBlipForCoord(s.coords.x, s.coords.y, s.coords.z)
            SetBlipSprite(blip, 52)
            SetBlipDisplay(blip, 4)
            SetBlipScale(blip, 0.8)
            SetBlipAsShortRange(blip, true)
            SetBlipColour(blip, 2)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentString("Shop")
            EndTextCommandSetBlipName(blip)
            table.insert(shopBlips, blip)
        end
    end
end

function OpenShopManager()
    local menu = RageUI.CreateMenu('Shop Manager', 'Gérer vos shops')
    local createMenu = RageUI.CreateSubMenu(menu, 'Nouveau Shop', 'Paramètres du shop')
    local itemsMenu = RageUI.CreateSubMenu(createMenu, 'Items', 'Articles du nouveau shop')
    local editMenu = RageUI.CreateSubMenu(menu, 'Modifier Shop', 'Modifier les paramètres')
    local editItemsMenu = RageUI.CreateSubMenu(editMenu, 'Modifier Items', 'Articles du shop')
    local creating = { name = nil, label = nil, items = {} }
    local editing = nil

    RageUI.Visible(menu, not RageUI.Visible(menu))

    while menu do
        Wait(0)


        RageUI.IsVisible(menu, function()
            RageUI.Button('Créer un shop', nil, { RightLabel = '→' }, true, {}, createMenu)


            if not searchText then searchText = '' end

            RageUI.Button('Recherche: ' .. (searchText == '' and '~c~(vide)' or searchText),
                'Filtrer par nom ou item',
                { RightLabel = '🔍' },
                true, {
                    onSelected = function()
                        local input = lib.inputDialog('Recherche de shop', {
                            { type = 'input', label = 'Nom ou item à rechercher', required = false }
                        })
                        if input and input[1] then
                            searchText = input[1]:lower()
                        else
                            searchText = ''
                        end
                    end
                })

            RageUI.Separator('--- Shops existants ---')


            local filteredShops = {}
            if searchText ~= '' then
                for _, s in ipairs(shops) do
                    local match = false


                    if s.label and s.label:lower():find(searchText, 1, true) then
                        match = true
                    end


                    if not match and s.items then
                        for _, itm in ipairs(s.items) do
                            if itm.name:lower():find(searchText, 1, true) then
                                match = true
                                break
                            end
                        end
                    end

                    if match then table.insert(filteredShops, s) end
                end
            else
                filteredShops = shops
            end


            if #filteredShops == 0 then
                RageUI.Separator('~c~Aucun shop trouvé' .. (searchText ~= '' and ' pour "' .. searchText .. '"' or ''))
            else
                for _, s in ipairs(filteredShops) do
                    RageUI.Button(s.label, nil, { RightLabel = 'Modifier →' }, true, {
                        onSelected = function()
                            editing = table.clone(s)
                        end
                    }, editMenu)
                end
            end
        end)


        RageUI.IsVisible(createMenu, function()
            RageUI.Button('Nom du shop', nil, { RightLabel = creating.label or 'Non défini' }, true, {
                onSelected = function()
                    local input = lib.inputDialog('Nom du Shop', {
                        { type = 'input', label = 'Nom visible du shop', required = true }
                    })
                    if input then creating.label = input[1] end
                end
            })

            RageUI.Button('Position', 'Définit la position du shop ici même.', {}, true, {
                onSelected = function()
                    local coords = GetEntityCoords(PlayerPedId())
                    creating.coords = {
                        x = coords.x,
                        y = coords.y,
                        z = coords.z
                    }
                    lib.notify({
                        title = 'Shop Manager',
                        description = 'Position enregistrée pour le nouveau shop.',
                        type = 'inform'
                    })
                end,
                onActive = function()
                    local coords = GetEntityCoords(PlayerPedId())
                    DrawMarker(25, coords.x, coords.y, coords.z - 1.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.0, 0.3,
                        0.3, 0.3,
                        0, 255, 0, 100, false, false, 2, false, nil, nil, false)
                end
            })


            RageUI.Checkbox('Afficher un blip sur la carte', nil, creating.blip or false, {}, {
                onChecked = function() creating.blip = true end,
                onUnChecked = function() creating.blip = false end
            })

            RageUI.Button('Configurer les items', nil, { RightLabel = '→' }, true, {}, itemsMenu)


            RageUI.Button('~g~Valider la création', 'Crée le shop sur ta position', {},
                creating.label and #creating.items > 0 and creating.coords, {
                    onSelected = function()
                        RageUI.GoBack()
                        TriggerServerEvent('ox_shops:createShop', {
                            label  = creating.label,
                            coords = creating.coords,
                            items  = creating.items,
                            blip   = creating.blip
                        })
                        creating = { label = nil, items = {} }
                    end
                })
        end)


        RageUI.IsVisible(itemsMenu, function()
            RageUI.Button('Ajouter un item', nil, { RightLabel = '+' }, true, {
                onSelected = function()
                    local all = exports.ox_inventory:Items()
                    local itemOptions = {}

                    for name, data in pairs(all) do
                        local label = data.label or name
                        table.insert(itemOptions, { value = name, label = ('%s (%s)'):format(label, name) })
                    end
                    table.sort(itemOptions, function(a, b) return a.label:lower() < b.label:lower() end)

                    local currencyOptions = table.clone(itemOptions)

                    local input = lib.inputDialog('Nouvel article', {
                        {
                            type       = 'select',
                            label      = 'Item vendu',
                            options    = itemOptions,
                            required   = true,
                            searchable = true
                        },
                        {
                            type = 'number',
                            label = 'Prix',
                            min = 1,
                            required = true
                        },
                        {
                            type       = 'select',
                            label      = 'Devise (item utilisé comme monnaie)',
                            options    = currencyOptions,
                            required   = true,
                            default    = 'money',
                            searchable = true
                        },
                        {
                            type = 'number',
                            label = 'Stock (-1 = illimité)',
                            default = -1,
                            required = true
                        }
                    })

                    if input and input[1] and input[2] and input[3] and input[4] then
                        local newItem = {
                            name     = input[1],
                            price    = input[2],
                            currency = input[3],
                            stock    = input[4]
                        }

                        if creating then
                            table.insert(creating.items, newItem)
                        elseif editing then
                            table.insert(editing.items, newItem)
                        end

                        lib.notify({
                            title       = 'Shop Manager',
                            description = ('%s ajouté (%d u, paye avec %s).'):format(newItem.name, newItem.stock,
                                newItem.currency),
                            type        = 'success'
                        })
                    end
                end
            })

            if #creating.items > 0 then
                RageUI.Separator('Liste des items :')
                for i, v in ipairs(creating.items) do
                    RageUI.List(v.name .. ("  ~g~[%d$]~s~"):format(v.price), actions, indexAction, nil, {}, true, {
                        onListChange = function(index)
                            indexAction = index
                        end,
                        onSelected = function()
                            if indexAction == 1 then
                                local all = exports.ox_inventory:Items()
                                local itemOptions = {}
                                for name, data in pairs(all) do
                                    local label = data.label or name
                                    table.insert(itemOptions, { value = name, label = ('%s (%s)'):format(label, name) })
                                end
                                table.sort(itemOptions, function(a, b) return a.label:lower() < b.label:lower() end)
                                local currencyOptions = table.clone(itemOptions)


                                local input = lib.inputDialog('Modifier item', {
                                    { type = 'select', label = 'Item vendu',            options = itemOptions,     default = v.name,     required = true, searchable = true },
                                    { type = 'number', label = 'Prix',                  default = v.price,         required = true },
                                    { type = 'select', label = 'Devise (item monnaie)', options = currencyOptions, default = v.currency, required = true, searchable = true, default = 'money' },
                                    { type = 'number', label = 'Stock (-1 = illimité)', default = v.stock or -1,   required = true }
                                })

                                if input and input[1] and input[2] and input[3] and input[4] then
                                    creating.items[i] = {
                                        name     = input[1],
                                        price    = input[2],
                                        currency = input[3],
                                        stock    = input[4]
                                    }
                                    lib.notify({
                                        title       = 'Shop Manager',
                                        description = ('%s modifié.'):format(v.name),
                                        type        = 'success'
                                    })
                                end
                            elseif indexAction == 2 then
                                table.remove(creating.items, i)
                                lib.notify({
                                    title = 'Shop Manager',
                                    description = ('%s supprimé du shop.'):format(v.name),
                                    type = 'error'
                                })
                            end
                        end
                    })
                end
            else
                RageUI.Separator('~c~Aucun item ajouté')
            end
        end)


        RageUI.IsVisible(editMenu, function()
            if not editing then
                RageUI.Separator('~r~Aucun shop sélectionné')
                return
            end

            RageUI.Separator('Modification de ' .. editing.label)

            RageUI.Button('Nom affiché', nil, { RightLabel = editing.label or 'Non défini' }, true, {
                onSelected = function()
                    local input = lib.inputDialog('Nom affiché', {
                        { type = 'input', label = 'Nouveau nom visible', required = true }
                    })
                    if input then editing.label = input[1] end
                end
            })

            RageUI.Button('Position', 'Met à jour la coordonnée du shop sur ta position actuelle.', {},
                true, {
                    onSelected = function()
                        if not editing then return end
                        local newCoords = GetEntityCoords(PlayerPedId())
                        editing.coords = {
                            x = newCoords.x,
                            y = newCoords.y,
                            z = newCoords.z
                        }
                        lib.notify({
                            title = 'Shop Manager',
                            description = ('Nouvelle position enregistrée pour "%s".'):format(editing.label),
                            type = 'inform'
                        })
                    end,
                    onActive = function()
                        local coords = GetEntityCoords(PlayerPedId())
                        DrawMarker(25, coords.x, coords.y, coords.z - 1.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.0, 0.3,
                            0.3, 0.3,
                            0, 255, 0, 100, false, false, 2, false, nil, nil, false)
                    end
                })

            RageUI.Checkbox('Afficher un blip sur la carte', nil, editing.blip or false, {}, {
                onChecked = function() editing.blip = true end,
                onUnChecked = function() editing.blip = false end
            })

            RageUI.Button('Modifier les items', nil, { RightLabel = '→' }, true, {}, editItemsMenu)
            RageUI.Separator('~c~Actions')
            RageUI.Button('Sauvegarder les modifications', nil, { RightLabel = "💾" }, true, {
                onSelected = function()
                    TriggerServerEvent('shopManager:updateShop', editing)
                    editing = nil
                    RageUI.GoBack()
                    lib.notify({ title = 'Shop Manager', description = 'Modifications enregistrées.', type = 'success' })
                end
            })

            RageUI.Button('Se tp au shop', nil, { RightLabel = "📍" }, true, {
                onSelected = function()
                    local coords = editing.coords
                    SetEntityCoords(PlayerPedId(), coords.x, coords.y, coords.z)
                end
            })

            RageUI.Button('Dupliquer le shop', 'Crée une copie du shop à ta position', { RightLabel = "♻️" }, true, {
                onSelected = function()
                    if editing and editing.id then
                        local coords = GetEntityCoords(PlayerPedId())
                        TriggerServerEvent('shopManager:duplicateShop', editing.id, coords)
                        lib.notify({
                            title = 'Shop Manager',
                            description = ('Copie de "%s" créée à ta position.'):format(editing.label),
                            type = 'success'
                        })
                    end
                    RageUI.GoBack()
                end
            })

            RageUI.Button('~r~Supprimer le shpo', nil, { RightLabel = "🗑️" }, true, {
                onSelected = function()
                    TriggerServerEvent('shopManager:deleteShop', editing.internal)
                    editing = nil
                    RageUI.GoBack()
                end
            })
        end)


        RageUI.IsVisible(editItemsMenu, function()
            if not editing then return end

            RageUI.Button('Ajouter un item', nil, { RightLabel = '+' }, true, {
                onSelected = function()
                    local all = exports.ox_inventory:Items()
                    local itemOptions = {}

                    for name, data in pairs(all) do
                        local label = data.label or name
                        table.insert(itemOptions, { value = name, label = ('%s (%s)'):format(label, name) })
                    end

                    table.sort(itemOptions, function(a, b)
                        return a.label:lower() < b.label:lower()
                    end)

                    local currencyOptions = table.clone(itemOptions)

                    local input = lib.inputDialog('Nouvel article', {
                        {
                            type       = 'select',
                            label      = 'Item vendu',
                            options    = itemOptions,
                            required   = true,
                            searchable = true
                        },
                        {
                            type = 'number',
                            label = 'Prix',
                            min = 1,
                            required = true
                        },
                        {
                            type       = 'select',
                            label      = 'Devise (item utilisé comme monnaie)',
                            options    = currencyOptions,
                            required   = true,
                            default    = 'money',
                            searchable = true
                        },
                        {
                            type = 'number',
                            label = 'Stock (-1 = illimité)',
                            default = -1,
                            required = true
                        }
                    })

                    if input and input[1] and input[2] and input[3] and input[4] then
                        local newItem = {
                            name     = input[1],
                            price    = input[2],
                            currency = input[3],
                            stock    = input[4]
                        }

                        table.insert(editing.items, newItem)

                        lib.notify({
                            title       = 'Shop Manager',
                            description = ('%s ajouté (%d u, payé avec %s).'):format(newItem.name, newItem.stock,
                                newItem.currency),
                            type        = 'success'
                        })
                    end
                end
            })

            if #editing.items > 0 then
                RageUI.Separator('items actuels :')
                for i, v in ipairs(editing.items) do
                    RageUI.List(v.name .. ("  ~g~[%d$]~s~"):format(v.price), actions, indexAction, nil, {}, true, {
                        onListChange = function(index)
                            indexAction = index
                        end,
                        onSelected = function()
                            if indexAction == 1 then
                                local all = exports.ox_inventory:Items()
                                local itemOptions = {}
                                for name, data in pairs(all) do
                                    local label = data.label or name
                                    table.insert(itemOptions, { value = name, label = ('%s (%s)'):format(label, name) })
                                end
                                table.sort(itemOptions, function(a, b) return a.label:lower() < b.label:lower() end)
                                local currencyOptions = table.clone(itemOptions)

                                local input = lib.inputDialog('Modifier item', {
                                    { type = 'select', label = 'Item vendu',            options = itemOptions,     default = v.name,     required = true, searchable = true },
                                    { type = 'number', label = 'Prix',                  default = v.price,         required = true },
                                    { type = 'select', label = 'Devise (item monnaie)', options = currencyOptions, default = v.currency, required = true, searchable = true, default = 'money' },
                                    { type = 'number', label = 'Stock (-1 = illimité)', default = v.stock or -1,   required = true }
                                })

                                if input and input[1] and input[2] and input[3] and input[4] then
                                    editing.items[i] = {
                                        name     = input[1],
                                        price    = input[2],
                                        currency = input[3],
                                        stock    = input[4]
                                    }
                                    lib.notify({
                                        title       = 'Shop Manager',
                                        description = ('%s modifié.'):format(v.name),
                                        type        = 'success'
                                    })
                                end
                            elseif indexAction == 2 then
                                table.remove(editing.items, i)
                                lib.notify({
                                    title = 'Shop Manager',
                                    description = ('%s supprimé du shop.'):format(v.name),
                                    type = 'error'
                                })
                            end
                        end
                    })
                end
            else
                RageUI.Separator('~c~Aucun items existant')
            end
        end)


        if not RageUI.Visible(menu)
            and not RageUI.Visible(createMenu)
            and not RageUI.Visible(itemsMenu)
            and not RageUI.Visible(editMenu)
            and not RageUI.Visible(editItemsMenu)
        then
            menu = RMenu:DeleteType('menu', true)
            createMenu = RMenu:DeleteType('createMenu', true)
            itemsMenu = RMenu:DeleteType('itemsMenu', true)
            editMenu = RMenu:DeleteType('editMenu', true)
            editItemsMenu = RMenu:DeleteType('editItemsMenu', true)
            break
        end
    end
end

AddEventHandler('playerSpawned', function(spawn)
    if firstspawn then
        firstspawn = false
        lib.callback('ox_shops:getAll', false, function(all)
            shops = all
            RefreshPoints()
        end)
    end
end)
