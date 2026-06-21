--[[
    Grow a Garden 2 - Прямой инжект 100 семян в инвентарь
    Ищет локальное хранилище инвентаря и перезаписывает его
]]

local Players = game:GetService("Players")
local Player = Players.LocalPlayer

local function findInventory()
    -- Способ 1: Ищем в Player через различные пути
    local paths = {
        {"Inventory"},
        {"Data", "Inventory"},
        {"PlayerData", "Inventory"},
        {"Backpack"},
        {"Seeds"},
        {"InventoryFolder"},
        {"leaderstats", "Seeds"},
        {"leaderstats", "Inventory"}
    }
    
    for _, path in ipairs(paths) do
        local obj = Player
        for _, name in ipairs(path) do
            if obj then
                obj = obj:FindFirstChild(name)
            end
        end
        if obj then
            return obj
        end
    end
    
    -- Способ 2: Ищем любые ModuleScript с упоминанием инвентаря
    for _, obj in ipairs(game:GetDescendants()) do
        if obj:IsA("ModuleScript") and (obj.Name:lower():find("inv") or obj.Name:lower():find("data") or obj.Name:lower():find("save")) then
            local success, module = pcall(require, obj)
            if success and type(module) == "table" then
                -- Ищем внутри таблицы поля, связанные с инвентарём или семенами
                for key, value in pairs(module) do
                    if type(value) == "table" and (key:lower():find("inv") or key:lower():find("seed") or key:lower():find("item")) then
                        return value
                    end
                end
                -- Пробуем прямые поля
                if module.Inventory then return module.Inventory end
                if module.Seeds then return module.Seeds end
                if module.Items then return module.Items end
            end
        end
    end
    
    -- Способ 3: Через getgc() — сборщик мусора (Delta эксклюзив)
    if getgc then
        for _, v in ipairs(getgc(true)) do
            if type(v) == "table" then
                local success, result = pcall(function()
                    if rawget(v, "Inventory") then return v.Inventory end
                    if rawget(v, "Seeds") and type(v.Seeds) == "table" then return v.Seeds end
                    -- Ищем таблицы, где ключи — строки, а значения — числа (как в инвентаре: seed_name -> count)
                    local strCount, numCount = 0, 0
                    for k, val in pairs(v) do
                        if type(k) == "string" and k:lower():find("seed") then strCount = strCount + 1 end
                        if type(val) == "number" then numCount = numCount + 1 end
                    end
                    if strCount > 0 and numCount > 2 then return v end
                end)
                if success and result then
                    return result
                end
            end
        end
    end
    
    return nil
end

local function addSeeds(inventory, amount)
    amount = amount or 100
    
    -- Вариант 1: Если инвентарь — таблица с числовыми значениями
    if type(inventory) == "table" then
        local added = false
        
        -- Ищем ключи, похожие на семена
        for key, value in pairs(inventory) do
            if type(key) == "string" and (key:lower():find("seed") or key:lower():find("сем") or key:lower():find("plant")) then
                -- Если значение — число, добавляем
                if type(value) == "number" then
                    inventory[key] = value + amount
                    added = true
                -- Если значение — таблица с полем Amount или Count
                elseif type(value) == "table" and (value.Amount or value.Count) then
                    local countField = value.Amount or value.Count
                    value[value.Amount and "Amount" or "Count"] = countField + amount
                    added = true
                end
            end
        end
        
        -- Если не нашли по ключам — просто добавляем ко всем числам
        if not added then
            for key, value in pairs(inventory) do
                if type(value) == "number" then
                    inventory[key] = value + amount
                    added = true
                end
            end
        end
        
        return added
    end
    
    -- Вариант 2: Если инвентарь — IntValue/Folder с Value
    if inventory:IsA("Folder") or inventory:IsA("Configuration") then
        for _, child in ipairs(inventory:GetChildren()) do
            if child:IsA("IntValue") or child:IsA("NumberValue") then
                if child.Name:lower():find("seed") then
                    child.Value = child.Value + amount
                    return true
                end
            end
        end
        -- Если нет конкретного Seed — берём первый NumberValue
        for _, child in ipairs(inventory:GetChildren()) do
            if child:IsA("IntValue") then
                child.Value = child.Value + amount
                return true
            end
        end
    end
    
    return false
end

-- Основной код
local inventory = findInventory()

if inventory then
    local success = addSeeds(inventory, 100)
    
    if success then
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "Готово!",
            Text = "100 семян добавлено в инвентарь! Проверь.",
            Duration = 5
        })
        print("Инвентарь найден, семена добавлены!")
        print("Тип инвентаря:", type(inventory))
        print("Содержимое:", inventory)
    else
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "Ошибка",
            Text = "Инвентарь найден, но не удалось добавить семена. Проверь консоль.",
            Duration = 5
        })
        print("Инвентарь найден:", inventory)
        print("Тип:", type(inventory))
    end
else
    -- Последняя попытка: ищем GUI инвентаря и дёргаем его
    game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "Поиск...",
        Text = "Инвентарь не найден автоматически, запускаю глубокое сканирование.",
        Duration = 5
    })
    
    -- Выводим всё, что может быть связано с данными игрока
    print("=== ПОИСК ИНВЕНТАРЯ ===")
    print("Player children:", Player:GetChildren())
    
    if getgc then
        print("GC scan starting...")
        local candidates = {}
        for _, v in ipairs(getgc(true)) do
            if type(v) == "table" then
                for k, val in pairs(v) do
                    if type(k) == "string" and k:lower():find("seed") then
                        table.insert(candidates, {table = v, key = k, value = val})
                    end
                end
            end
        end
        print("Candidates found:", #candidates)
        for _, c in ipairs(candidates) do
            print(" ->", c.key, "=", c.value, "in table:", c.table)
        end
    end
    
    print("Player.Data:", Player:FindFirstChild("Data"))
    print("Player.PlayerData:", Player:FindFirstChild("PlayerData"))
    print("Player.leaderstats:", Player:FindFirstChild("leaderstats"))
end
