-- N3Z Velo [Release] - PC Adapter (Drawing API + Visual Occlusion + Keybind)
return function(ctx)
    local Workspace = game:GetService("Workspace")
    local UserInputService = game:GetService("UserInputService")

    local destroyed = false
    local connections = {}

    local drawingProvider = nil
    local occlusionCleanup = nil
    local hasDrawing = false

    local function initDrawing()
        if type(Drawing) ~= "table" or type(Drawing.new) ~= "function" then
            return false
        end
        local okProbe, probe = pcall(Drawing.new, "Text")
        if not okProbe or not probe then
            return false
        end
        pcall(function()
            probe.Visible = false
            if type(probe.Remove) == "function" then probe:Remove() else probe:Destroy() end
        end)

        local okOcc, occFactory = pcall(function()
            return ctx.loadModuleFile("modules/_shared/visual_occlusion.lua")
        end)
        if okOcc and type(occFactory) == "function" then
            local okWrap, wrapped = pcall(occFactory, Drawing, ctx)
            if okWrap and type(wrapped) == "table" and type(wrapped.new) == "function" then
                drawingProvider = wrapped
                occlusionCleanup = wrapped.destroy
                return true
            end
        end

        drawingProvider = Drawing
        return true
    end

    hasDrawing = initDrawing()

    local function newDrawing(kind)
        if not hasDrawing or not drawingProvider then return nil end
        local ok, obj = pcall(drawingProvider.new, kind)
        if not ok or not obj then return nil end
        pcall(function()
            obj.Visible = false
            obj.ZIndex = 0
        end)
        return obj
    end

    local function removeDrawing(obj)
        if not obj then return end
        pcall(function()
            obj.Visible = false
            if type(obj.Remove) == "function" then
                obj:Remove()
            elseif type(obj.Destroy) == "function" then
                obj:Destroy()
            end
        end)
    end

    -- Rider 3SP pool keyed by Player
    local riderSlots = {}
    local function getOrCreateRiderSlot(plr)
        local slot = riderSlots[plr]
        if slot then return slot end
        local nameText = newDrawing("Text")
        local infoText = newDrawing("Text")
        local barBg = newDrawing("Square")
        local barFill = newDrawing("Square")
        if nameText then
            nameText.Size = 13
            nameText.Center = true
            nameText.Outline = true
            nameText.Color = Color3.fromRGB(240, 244, 255)
            nameText.Transparency = 1
        end
        if infoText then
            infoText.Size = 12
            infoText.Center = true
            infoText.Outline = true
            infoText.Color = Color3.fromRGB(160, 220, 255)
            infoText.Transparency = 1
        end
        if barBg then
            barBg.Filled = true
            barBg.Thickness = 1
            barBg.Color = Color3.fromRGB(18, 22, 30)
            barBg.Transparency = 0.75
        end
        if barFill then
            barFill.Filled = true
            barFill.Thickness = 1
            barFill.Color = Color3.fromRGB(56, 225, 160)
            barFill.Transparency = 0.95
        end
        slot = {
            nameText = nameText,
            infoText = infoText,
            barBg = barBg,
            barFill = barFill,
        }
        riderSlots[plr] = slot
        return slot
    end

    local function hideRiderSlot(slot)
        if not slot then return end
        if slot.nameText then slot.nameText.Visible = false end
        if slot.infoText then slot.infoText.Visible = false end
        if slot.barBg then slot.barBg.Visible = false end
        if slot.barFill then slot.barFill.Visible = false end
    end

    local function destroyRiderSlot(plr)
        local slot = riderSlots[plr]
        if not slot then return end
        removeDrawing(slot.nameText)
        removeDrawing(slot.infoText)
        removeDrawing(slot.barBg)
        removeDrawing(slot.barFill)
        riderSlots[plr] = nil
    end

    -- Draft Target Line
    local draftLine = newDrawing("Line")
    if draftLine then
        draftLine.Thickness = 2
        draftLine.Color = Color3.fromRGB(56, 235, 155)
        draftLine.Transparency = 0.9
    end

    -- Live Telemetry HUD
    local hudBg = newDrawing("Square")
    local hudBorder = newDrawing("Square")
    local hudTitle = newDrawing("Text")
    local hudBody = newDrawing("Text")
    if hudBg then
        hudBg.Filled = true
        hudBg.Color = Color3.fromRGB(12, 16, 24)
        hudBg.Transparency = 0.82
        hudBg.Position = Vector2.new(18, 120)
        hudBg.Size = Vector2.new(236, 68)
    end
    if hudBorder then
        hudBorder.Filled = false
        hudBorder.Thickness = 1
        hudBorder.Color = Color3.fromRGB(236, 29, 77)
        hudBorder.Transparency = 0.9
        hudBorder.Position = Vector2.new(18, 120)
        hudBorder.Size = Vector2.new(236, 68)
    end
    if hudTitle then
        hudTitle.Size = 14
        hudTitle.Center = false
        hudTitle.Outline = true
        hudTitle.Color = Color3.fromRGB(255, 80, 120)
        hudTitle.Transparency = 1
        hudTitle.Position = Vector2.new(28, 128)
        hudTitle.Text = "VELO TELEMETRY"
    end
    if hudBody then
        hudBody.Size = 13
        hudBody.Center = false
        hudBody.Outline = true
        hudBody.Color = Color3.fromRGB(235, 240, 250)
        hudBody.Transparency = 1
        hudBody.Position = Vector2.new(28, 148)
        hudBody.Text = "Speed: 0.0 | Zone: --"
    end

    -- Wind & Race Progress HUD
    local windBg = newDrawing("Square")
    local windBorder = newDrawing("Square")
    local windTitle = newDrawing("Text")
    local windBody = newDrawing("Text")
    if windBg then
        windBg.Filled = true
        windBg.Color = Color3.fromRGB(12, 16, 24)
        windBg.Transparency = 0.82
        windBg.Position = Vector2.new(18, 196)
        windBg.Size = Vector2.new(252, 82)
    end
    if windBorder then
        windBorder.Filled = false
        windBorder.Thickness = 1
        windBorder.Color = Color3.fromRGB(56, 189, 248)
        windBorder.Transparency = 0.9
        windBorder.Position = Vector2.new(18, 196)
        windBorder.Size = Vector2.new(252, 82)
    end
    if windTitle then
        windTitle.Size = 14
        windTitle.Center = false
        windTitle.Outline = true
        windTitle.Color = Color3.fromRGB(100, 210, 255)
        windTitle.Transparency = 1
        windTitle.Position = Vector2.new(28, 204)
        windTitle.Text = "WIND & RACE PROGRESS"
    end
    if windBody then
        windBody.Size = 13
        windBody.Center = false
        windBody.Outline = true
        windBody.Color = Color3.fromRGB(235, 240, 250)
        windBody.Transparency = 1
        windBody.Position = Vector2.new(28, 224)
        windBody.Text = "Wind: -- | Zone: --"
    end

    local function bindQuickVote(onVote)
        local conn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
            if destroyed or gameProcessed then return end
            if input.KeyCode == Enum.KeyCode.V and UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
                if type(onVote) == "function" then
                    pcall(onVote)
                end
            end
        end)
        connections[#connections + 1] = conn
    end

    local function updateVisuals(state)
        if destroyed or not hasDrawing then return end
        local cam = Workspace.CurrentCamera
        if not cam then
            for _, slot in pairs(riderSlots) do hideRiderSlot(slot) end
            if draftLine then draftLine.Visible = false end
            if hudBg then hudBg.Visible = false end
            if hudBorder then hudBorder.Visible = false end
            if hudTitle then hudTitle.Visible = false end
            if hudBody then hudBody.Visible = false end
            if windBg then windBg.Visible = false end
            if windBorder then windBorder.Visible = false end
            if windTitle then windTitle.Visible = false end
            if windBody then windBody.Visible = false end
            return
        end

        -- 1) Rider 3SP
        local activeMap = {}
        if state.showRider3SP then
            for _, r in ipairs(state.riders) do
                activeMap[r.player] = true
                local slot = getOrCreateRiderSlot(r.player)
                local sp, onScreen = cam:WorldToViewportPoint(r.worldPos + Vector3.new(0, 3.2, 0))
                if onScreen and sp.Z > 0 then
                    local x, y = sp.X, sp.Y
                    if slot.nameText then
                        slot.nameText.Position = Vector2.new(x, y - 22)
                        slot.nameText.Text = r.name
                        slot.nameText.Color = r.inDraft and Color3.fromRGB(70, 255, 165) or Color3.fromRGB(240, 244, 255)
                        slot.nameText.Visible = true
                    end
                    if slot.infoText then
                        local draftLabel = r.inDraft and string.format(" [DRAFT %d%%]", math.floor(r.draftRatio * 100)) or ""
                        slot.infoText.Position = Vector2.new(x, y - 8)
                        slot.infoText.Text = string.format("%.1fm%s", r.distance, draftLabel)
                        slot.infoText.Color = r.inDraft and Color3.fromRGB(110, 255, 190) or Color3.fromRGB(170, 205, 245)
                        slot.infoText.Visible = true
                    end
                    local barW = 52
                    local barH = 4
                    if slot.barBg and slot.barFill then
                        slot.barBg.Position = Vector2.new(x - barW * 0.5, y + 7)
                        slot.barBg.Size = Vector2.new(barW, barH)
                        slot.barBg.Visible = true

                        slot.barFill.Position = Vector2.new(x - barW * 0.5, y + 7)
                        slot.barFill.Size = Vector2.new(math.max(2, barW * math.clamp(r.draftRatio, 0, 1)), barH)
                        slot.barFill.Color = r.inDraft and Color3.fromRGB(60, 245, 155) or Color3.fromRGB(110, 130, 165)
                        slot.barFill.Visible = r.draftRatio > 0
                    end
                else
                    hideRiderSlot(slot)
                end
            end
        end

        for plr, slot in pairs(riderSlots) do
            if not activeMap[plr] then
                if plr.Parent == nil then
                    destroyRiderSlot(plr)
                else
                    hideRiderSlot(slot)
                end
            end
        end

        -- 2) Draft Target Line
        if draftLine then
            local target = state.showDraftLine and state.bestDraftTarget or nil
            if target then
                local toPos, toVis = cam:WorldToViewportPoint(target.worldPos + Vector3.new(0, 2.0, 0))
                local fromPos = state.localOrigin and cam:WorldToViewportPoint(state.localOrigin) or nil
                local vp = cam.ViewportSize
                local startVec = Vector2.new(vp.X * 0.5, vp.Y * 0.85)
                if fromPos and fromPos.Z > 0 then
                    startVec = Vector2.new(fromPos.X, fromPos.Y)
                end
                if toVis and toPos.Z > 0 then
                    draftLine.From = startVec
                    draftLine.To = Vector2.new(toPos.X, toPos.Y)
                    draftLine.Visible = true
                else
                    draftLine.Visible = false
                end
            else
                draftLine.Visible = false
            end
        end

        -- 3) Live Telemetry HUD
        local showHud = state.showTelemetryHUD == true
        if hudBg then hudBg.Visible = showHud end
        if hudBorder then hudBorder.Visible = showHud end
        if hudTitle then hudTitle.Visible = showHud end
        if hudBody then
            if showHud then
                hudBody.Text = string.format(
                    "Speed: %.1f | Gear: %s/%s | Zone: %s\nCourse: %s m",
                    state.speed or 0,
                    tostring(state.gear or "--"),
                    tostring(state.optimalGear or "--"),
                    tostring(state.zone or "--"),
                    tostring(state.courseLength or 0)
                )
            end
            hudBody.Visible = showHud
        end

        -- 4) Wind & Race Progress HUD
        local showWindHud = state.showWindRaceHUD == true
        if windBg then windBg.Visible = showWindHud end
        if windBorder then windBorder.Visible = showWindHud end
        if windTitle then windTitle.Visible = showWindHud end
        if windBody then
            if showWindHud then
                windBody.Text = string.format(
                    "Wind: %s | Zone: %s\nPos: %s | Dist: %.1f%%\nLast: %s | Best: %s",
                    tostring(state.windText or "--"),
                    tostring(state.zone or "--"),
                    tostring(state.rankText or "--"),
                    tonumber(state.progressPct) or 0,
                    tostring(state.lastLapText or "--:--.---"),
                    tostring(state.bestLapText or "--:--.---")
                )
            end
            windBody.Visible = showWindHud
        end
    end

    local function destroy()
        if destroyed then return end
        destroyed = true
        for _, c in ipairs(connections) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(connections)
        for plr in pairs(riderSlots) do
            destroyRiderSlot(plr)
        end
        removeDrawing(draftLine)
        removeDrawing(hudBg)
        removeDrawing(hudBorder)
        removeDrawing(hudTitle)
        removeDrawing(hudBody)
        removeDrawing(windBg)
        removeDrawing(windBorder)
        removeDrawing(windTitle)
        removeDrawing(windBody)
        draftLine, hudBg, hudBorder, hudTitle, hudBody = nil, nil, nil, nil, nil
        windBg, windBorder, windTitle, windBody = nil, nil, nil, nil
        if type(occlusionCleanup) == "function" then
            pcall(occlusionCleanup)
            occlusionCleanup = nil
        end
    end

    return {
        id = "pc",
        bindQuickVote = bindQuickVote,
        updateVisuals = updateVisuals,
        destroy = destroy,
    }
end
