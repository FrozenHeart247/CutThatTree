require "CutThatTree/CTT_Core"
require "CutThatTree/CTT_ChopMinigameUI"
require "TimedActions/CTT_OpenChopMinigameAction"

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

function CutThatTree.onTimedChop(worldobjects, playerObj, tree)
    if not CutThatTree.isValidTree(tree) then return end

    local axe = CutThatTree.getBestAxe(playerObj)
    if not axe then
        CutThatTree.halo(playerObj, "UI_CTT_NeedAxe")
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

    if not CutThatTree.getBestAxe(playerObj) then
        addUnavailableTooltip(option, CutThatTree.text("Tooltip_CTT_NeedAxe"))
        return
    end

    if CTT_ChopMinigameUI.instance then
        addUnavailableTooltip(option, CutThatTree.text("Tooltip_CTT_AlreadyOpen"))
    end
end

Events.OnFillWorldObjectContextMenu.Add(CutThatTree.onFillWorldObjectContextMenu)
