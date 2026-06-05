CutThatTree = CutThatTree or {}

CutThatTree.VERSION = "0.1.0"

CutThatTree.Settings = {
    greenBase = 0.12,
    yellowBase = 0.28,
    minGreen = 0.06,
    maxGreen = 0.18,
    minYellow = 0.20,
    maxYellow = 0.36,
    markerBaseSpeed = 0.74,
    markerMaxSpeed = 1.42,
    yellowImpact = 0.55,
    redImpactPenalty = 0.20,
    maxTreeDistance = 3.2,
}

CutThatTree.Text = {
    EN = {
        ContextMenu_CTT_ChopTimed = "Chop with timing",
        Tooltip_CTT_NeedAxe = "Requires an axe or another tool tagged for chopping trees.",
        Tooltip_CTT_AlreadyOpen = "A chopping minigame is already open.",
        UI_CTT_Title = "Cut That Tree",
        UI_CTT_Damage = "Tree damage: %1%%",
        UI_CTT_HP = "Tree HP: %1/%2",
        UI_CTT_HPNoMax = "Tree HP: %1",
        UI_CTT_ImpactBank = "Impact rhythm: %1%%",
        UI_CTT_Hint = "SPACE",
        UI_CTT_Cancel = "Cancel",
        UI_CTT_NeedAxe = "Need an axe",
        UI_CTT_TooFar = "Too far from the tree",
        UI_CTT_Result_Green = "Clean hit",
        UI_CTT_Result_Yellow = "Glancing hit",
        UI_CTT_Result_Red = "Bad swing",
    },
    RU = {
        ContextMenu_CTT_ChopTimed = "Рубить с таймингом",
        Tooltip_CTT_NeedAxe = "Нужен топор или другой инструмент с тегом рубки деревьев.",
        Tooltip_CTT_AlreadyOpen = "Миниигра рубки уже открыта.",
        UI_CTT_Title = "Cut That Tree",
        UI_CTT_Damage = "Урон дереву: %1%%",
        UI_CTT_HP = "HP дерева: %1/%2",
        UI_CTT_HPNoMax = "HP дерева: %1",
        UI_CTT_ImpactBank = "Ритм удара: %1%%",
        UI_CTT_Hint = "SPACE",
        UI_CTT_Cancel = "Отмена",
        UI_CTT_NeedAxe = "Нужен топор",
        UI_CTT_TooFar = "Слишком далеко от дерева",
        UI_CTT_Result_Green = "Чистый удар",
        UI_CTT_Result_Yellow = "Скользящий удар",
        UI_CTT_Result_Red = "Плохой замах",
    },
}

local function clamp(value, minValue, maxValue)
    if value < minValue then return minValue end
    if value > maxValue then return maxValue end
    return value
end

function CutThatTree.clamp(value, minValue, maxValue)
    return clamp(value, minValue, maxValue)
end

function CutThatTree.isValidTree(tree)
    return tree ~= nil and tree:getObjectIndex() >= 0
end

function CutThatTree.isChopTool(item)
    return item ~= nil and not item:isBroken() and item:hasTag(ItemTag.CHOP_TREE)
end

function CutThatTree.getTreeDamage(item)
    if not item then return 0 end
    local ok, value = pcall(function() return item:getTreeDamage() end)
    if ok and value then return value end
    return 1
end

function CutThatTree.getBestAxe(playerObj)
    if not playerObj then return nil end

    local handItem = playerObj:getPrimaryHandItem()
    if CutThatTree.isChopTool(handItem) then
        return handItem
    end

    local axes = playerObj:getInventory():getAllEvalRecurse(CutThatTree.isChopTool)
    local best = nil
    for i = 0, axes:size() - 1 do
        local axe = axes:get(i)
        if not best or CutThatTree.getTreeDamage(best) < CutThatTree.getTreeDamage(axe) then
            best = axe
        end
    end
    return best
end

function CutThatTree.getAxeLevel(playerObj)
    if not playerObj then return 0 end
    if Perks and Perks.Axe then
        return playerObj:getPerkLevel(Perks.Axe)
    end
    return 0
end

function CutThatTree.getEndurance(playerObj)
    if not playerObj or not CharacterStat or not CharacterStat.ENDURANCE then return 1.0 end
    local ok, value = pcall(function() return playerObj:getStats():get(CharacterStat.ENDURANCE) end)
    if ok and value then
        return clamp(value, 0.0, 1.0)
    end
    return 1.0
end

function CutThatTree.getTreeHealth(tree)
    if not tree then return nil end
    local ok, value = pcall(function() return tree:getHealth() end)
    if ok then return value end
    return nil
end

function CutThatTree.getTreeMaxHealth(tree)
    if not tree then return nil end
    local ok, value = pcall(function() return tree:getMaxHealth() end)
    if ok then return value end
    return nil
end

function CutThatTree.getTreeHealthFraction(tree)
    local health = CutThatTree.getTreeHealth(tree)
    local maxHealth = CutThatTree.getTreeMaxHealth(tree)
    if not health or not maxHealth or maxHealth <= 0 then return nil end
    return clamp(health / maxHealth, 0.0, 1.0)
end

function CutThatTree.getLanguageCode()
    if Translator and Translator.getLanguage then
        local ok, lang = pcall(function() return Translator.getLanguage():name() end)
        if ok and lang then
            lang = tostring(lang):upper()
            if string.find(lang, "RU", 1, true) or string.find(lang, "RUSSIAN", 1, true) then return "RU" end
        end
    end
    return "EN"
end

function CutThatTree.formatText(text, ...)
    local args = { ... }
    for i = 1, #args do
        text = string.gsub(text, "%%" .. tostring(i), tostring(args[i]))
    end
    text = string.gsub(text, "%%%%", "%%")
    return text
end

function CutThatTree.text(key, ...)
    local translated = getText(key, ...)
    if translated and translated ~= key then
        return translated
    end

    local lang = CutThatTree.getLanguageCode()
    local fallback = (CutThatTree.Text[lang] and CutThatTree.Text[lang][key]) or CutThatTree.Text.EN[key] or key
    return CutThatTree.formatText(fallback, ...)
end

function CutThatTree.getTreeDistance(playerObj, tree)
    if not playerObj or not tree then return 999 end

    local square = tree:getSquare()
    if not square then return 999 end

    local dx = playerObj:getX() - (square:getX() + 0.5)
    local dy = playerObj:getY() - (square:getY() + 0.5)
    return math.sqrt((dx * dx) + (dy * dy))
end

function CutThatTree.getDamageStage(tree)
    local fraction = CutThatTree.getTreeHealthFraction(tree)
    if not fraction then return 0 end
    local damage = 1.0 - fraction
    if damage >= 0.95 then return 5 end
    if damage >= 0.75 then return 4 end
    if damage >= 0.50 then return 3 end
    if damage >= 0.25 then return 2 end
    if damage > 0.02 then return 1 end
    return 0
end

function CutThatTree.getStrikeProfile(quality)
    if quality == "green" then
        return {
            impact = 1.0,
            enduranceMultiplier = 1.0,
            extraWearRoll = 0,
            noiseRadius = 8,
            text = "UI_CTT_Result_Green",
        }
    end
    if quality == "yellow" then
        return {
            impact = CutThatTree.Settings.yellowImpact,
            enduranceMultiplier = 1.16,
            extraWearRoll = 18,
            noiseRadius = 11,
            text = "UI_CTT_Result_Yellow",
        }
    end
    return {
        impact = -CutThatTree.Settings.redImpactPenalty,
        enduranceMultiplier = 1.45,
        extraWearRoll = 7,
        noiseRadius = 18,
        text = "UI_CTT_Result_Red",
    }
end

function CutThatTree.removeEndurance(playerObj, amount)
    if not playerObj or amount <= 0 then return end
    if CharacterStat and CharacterStat.ENDURANCE then
        playerObj:getStats():remove(CharacterStat.ENDURANCE, amount)
    end
end

function CutThatTree.damageTool(playerObj, tool, roll)
    if not tool or roll <= 0 then return end
    if ZombRand(roll) ~= 0 then return end
    if tool:getCondition() <= 0 then return end

    tool:setCondition(tool:getCondition() - 1)
    if ISWorldObjectContextMenu and ISWorldObjectContextMenu.checkWeapon and playerObj then
        ISWorldObjectContextMenu.checkWeapon(playerObj)
    end
end

function CutThatTree.addNoise(playerObj, radius)
    if not playerObj or not radius or radius <= 0 then return end
    addSound(playerObj, playerObj:getX(), playerObj:getY(), playerObj:getZ(), radius, radius)
end

function CutThatTree.halo(playerObj, textKey)
    if not playerObj or not textKey then return end
    playerObj:setHaloNote(CutThatTree.text(textKey))
end
