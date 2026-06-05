require "CutThatTree/CTT_Core"
require "CutThatTree/CTT_ChopMinigameUI"
require "TimedActions/CTT_OpenChopMinigameAction"

local CONTEXT_ICON = "media/textures/CTT_Context.png"
local contextIconTexture = nil

local function getContextIcon()
    if contextIconTexture == false then return nil end
    if contextIconTexture == nil then
        local ok, texture = pcall(function() return getTexture(CONTEXT_ICON) end)
        contextIconTexture = ok and texture or false
    end
    if contextIconTexture == false then return nil end
    return contextIconTexture
end

local function findTree(worldobjects)
    if worldobjects then
        for _, object in ipairs(worldobjects) do
            if object then
                if instanceof(object, "IsoTree") then
                    return object
                end

                local square = object:getSquare()
                if square and square:HasTree() then
                    return square:getTree()
                end
            end
        end
    end

    if IsoObjectPicker and IsoObjectPicker.Instance then
        return IsoObjectPicker.Instance:PickTree(getMouseX(), getMouseY())
    end

    return nil
end

local function addUnavailableTooltip(option, description)
    option.notAvailable = true
    if ISWorldObjectContextMenu and ISWorldObjectContextMenu.addToolTip then
        option.toolTip = ISWorldObjectContextMenu.addToolTip()
        option.toolTip.description = description
    end
end

local function isVanillaCutTreeOption(option)
    if not option or not option.name then return false end

    local name = string.lower(tostring(option.name))
    local isEnglish = string.find(name, "cut", 1, true) and string.find(name, "tree", 1, true)
    local isRussian = string.find(name, "сруб", 1, true) and string.find(name, "дерев", 1, true)
    return isEnglish or isRussian
end

local function moveOptionAfterCutTree(context, option)
    if not context or not context.options or not option then return end

    local optionIndex = nil
    local cutTreeIndex = nil
    for i = 1, #context.options do
        local candidate = context.options[i]
        if candidate == option then
            optionIndex = i
        elseif isVanillaCutTreeOption(candidate) then
            cutTreeIndex = i
        end
    end

    if not optionIndex or not cutTreeIndex then return end

    local moved = table.remove(context.options, optionIndex)
    if optionIndex < cutTreeIndex then
        cutTreeIndex = cutTreeIndex - 1
    end
    table.insert(context.options, cutTreeIndex + 1, moved)
end

function CutThatTree.onTimedChop(worldobjects, playerObj, tree)
    if not CutThatTree.isValidTree(tree) then return end

    local axe = CutThatTree.getBestAxe(playerObj)
    if not axe then
        CutThatTree.halo(playerObj, "UI_CTT_NeedAxe")
        return
    end

    if not CutThatTree.hasMinigameAccess(playerObj) then
        CutThatTree.halo(playerObj, "UI_CTT_NeedAxeSkill", CutThatTree.getRequiredAxeSkillLevel())
        return
    end

    if luautils.walkAdj(playerObj, tree:getSquare(), true) then
        if playerObj:getPrimaryHandItem() ~= axe then
            local twoHands = not playerObj:getSecondaryHandItem()
            ISWorldObjectContextMenu.equip(playerObj, playerObj:getPrimaryHandItem(), axe, true, twoHands)
        end

        playerObj:setIsFarming(true)
        ISTimedActionQueue.add(CTT_OpenChopMinigameAction:new(playerObj, tree))
    end
end

function CutThatTree.onFillWorldObjectContextMenu(player, context, worldobjects, test)
    local playerObj = getSpecificPlayer(player)
    if not playerObj or playerObj:getVehicle() then return end

    local tree = findTree(worldobjects)
    if not CutThatTree.isValidTree(tree) then return end

    if test and ISWorldObjectContextMenu and ISWorldObjectContextMenu.setTest then
        return ISWorldObjectContextMenu.setTest()
    end

    local option = context:addGetUpOption(CutThatTree.text("ContextMenu_CTT_ChopTimed"), worldobjects, CutThatTree.onTimedChop, playerObj, tree)
    option.iconTexture = getContextIcon()
    moveOptionAfterCutTree(context, option)

    if not CutThatTree.getBestAxe(playerObj) then
        addUnavailableTooltip(option, CutThatTree.text("Tooltip_CTT_NeedAxe"))
        return
    end

    if not CutThatTree.hasMinigameAccess(playerObj) then
        addUnavailableTooltip(option, CutThatTree.text("Tooltip_CTT_NeedAxeSkill", CutThatTree.getRequiredAxeSkillLevel()))
        return
    end

    if CTT_ChopMinigameUI.instance then
        addUnavailableTooltip(option, CutThatTree.text("Tooltip_CTT_AlreadyOpen"))
    end
end

Events.OnFillWorldObjectContextMenu.Add(CutThatTree.onFillWorldObjectContextMenu)
