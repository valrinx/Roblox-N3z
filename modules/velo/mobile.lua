-- N3Z Velo [Release] - Mobile Adapter (BillboardGui + Highlight + ScreenGui HUD)
return function(ctx)
    local Players = game:GetService("Players")
    local Workspace = game:GetService("Workspace")
    local LocalPlayer = Players.LocalPlayer

    local destroyed = false
    local riderObjects = {}
    local beamAttachmentA = nil
    local beamAttachmentB = nil
    local draftBeam = nil

    local function resolveGuiParent()
        if type(gethui) == "function" then
            local ok, p = pcall(gethui)
            if ok and p then return p end
        end
        local okCore, coreGui = pcall(game.GetService, game, "CoreGui")
        if okCore and coreGui then return coreGui end
        local pg = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
        return pg
    end

    -- ScreenGui with DisplayOrder 950 (strictly below N3Z Dock 999)
    local hudGui = Instance.new("ScreenGui")
    hudGui.Name = "N3Z_Velo_MobileHUD"
    hudGui.ResetOnSpawn = false
    hudGui.IgnoreGuiInset = true
    hudGui.DisplayOrder = 950
    hudGui.Enabled = false
    hudGui.Parent = resolveGuiParent()

    local hudCard = Instance.new("Frame")
    hudCard.Name = "TelemetryCard"
    hudCard.Size = UDim2.fromOffset(210, 56)
    hudCard.Position = UDim2.new(0, 14, 0, 72)
    hudCard.BackgroundColor3 = Color3.fromRGB(12, 16, 24)
    hudCard.BackgroundTransparency = 0.18
    hudCard.BorderSizePixel = 0
    hudCard.Parent = hudGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = hudCard

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(236, 29, 77)
    stroke.Thickness = 1
    stroke.Parent = hudCard

    local titleLabel = Instance.new("TextLabel")
    titleLabel.Size = UDim2.new(1, -16, 0, 18)
    titleLabel.Position = UDim2.fromOffset(8, 4)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextSize = 11
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.TextColor3 = Color3.fromRGB(255, 90, 130)
    titleLabel.Text = "VELO TELEMETRY"
    titleLabel.Parent = hudCard

    local bodyLabel = Instance.new("TextLabel")
    bodyLabel.Size = UDim2.new(1, -16, 0, 28)
    bodyLabel.Position = UDim2.fromOffset(8, 22)
    bodyLabel.BackgroundTransparency = 1
    bodyLabel.Font = Enum.Font.Gotham
    bodyLabel.TextSize = 11
    bodyLabel.TextXAlignment = Enum.TextXAlignment.Left
    bodyLabel.TextYAlignment = Enum.TextYAlignment.Top
    bodyLabel.TextColor3 = Color3.fromRGB(235, 240, 250)
    bodyLabel.Text = "Speed: 0.0 | Zone: --"
    bodyLabel.Parent = hudCard

    local windCard = Instance.new("Frame")
    windCard.Name = "WindRaceCard"
    windCard.Size = UDim2.fromOffset(224, 68)
    windCard.Position = UDim2.new(0, 14, 0, 134)
    windCard.BackgroundColor3 = Color3.fromRGB(12, 16, 24)
    windCard.BackgroundTransparency = 0.18
    windCard.BorderSizePixel = 0
    windCard.Visible = false
    windCard.Parent = hudGui

    local windCorner = Instance.new("UICorner")
    windCorner.CornerRadius = UDim.new(0, 8)
    windCorner.Parent = windCard

    local windStroke = Instance.new("UIStroke")
    windStroke.Color = Color3.fromRGB(56, 189, 248)
    windStroke.Thickness = 1
    windStroke.Parent = windCard

    local windTitle = Instance.new("TextLabel")
    windTitle.Size = UDim2.new(1, -16, 0, 16)
    windTitle.Position = UDim2.fromOffset(8, 4)
    windTitle.BackgroundTransparency = 1
    windTitle.Font = Enum.Font.GothamBold
    windTitle.TextSize = 11
    windTitle.TextXAlignment = Enum.TextXAlignment.Left
    windTitle.TextColor3 = Color3.fromRGB(100, 210, 255)
    windTitle.Text = "WIND & RACE PROGRESS"
    windTitle.Parent = windCard

    local windBody = Instance.new("TextLabel")
    windBody.Size = UDim2.new(1, -16, 0, 44)
    windBody.Position = UDim2.fromOffset(8, 20)
    windBody.BackgroundTransparency = 1
    windBody.Font = Enum.Font.Gotham
    windBody.TextSize = 10
    windBody.TextXAlignment = Enum.TextXAlignment.Left
    windBody.TextYAlignment = Enum.TextYAlignment.Top
    windBody.TextColor3 = Color3.fromRGB(235, 240, 250)
    windBody.Text = "Wind: -- | Zone: --"
    windBody.Parent = windCard

    local function ensureRiderVisual(plr, char, root)
        local entry = riderObjects[plr]
        if entry and entry.char == char and entry.billboard and entry.billboard.Parent then
            return entry
        end

        if entry then
            if entry.billboard then pcall(function() entry.billboard:Destroy() end) end
            if entry.highlight then pcall(function() entry.highlight:Destroy() end) end
        end

        local bb = Instance.new("BillboardGui")
        bb.Name = "N3Z_Velo_Rider3SP"
        bb.Adornee = root
        bb.AlwaysOnTop = true
        bb.Size = UDim2.fromOffset(150, 44)
        bb.StudsOffset = Vector3.new(0, 3.6, 0)
        bb.Parent = hudGui

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, 0, 0, 28)
        label.BackgroundTransparency = 1
        label.Font = Enum.Font.GothamBold
        label.TextSize = 12
        label.TextStrokeTransparency = 0.25
        label.TextColor3 = Color3.fromRGB(240, 244, 255)
        label.Text = plr.Name
        label.Parent = bb

        local barBg = Instance.new("Frame")
        barBg.Size = UDim2.new(0.6, 0, 0, 4)
        barBg.Position = UDim2.new(0.2, 0, 0, 30)
        barBg.BackgroundColor3 = Color3.fromRGB(18, 22, 30)
        barBg.BorderSizePixel = 0
        barBg.Parent = bb

        local barFill = Instance.new("Frame")
        barFill.Size = UDim2.new(0, 0, 1, 0)
        barFill.BackgroundColor3 = Color3.fromRGB(56, 235, 155)
        barFill.BorderSizePixel = 0
        barFill.Parent = barBg

        local hl = Instance.new("Highlight")
        hl.Name = "N3Z_Velo_Highlight"
        hl.Adornee = char
        hl.FillTransparency = 0.78
        hl.OutlineTransparency = 0.2
        hl.FillColor = Color3.fromRGB(90, 160, 255)
        hl.OutlineColor = Color3.fromRGB(220, 235, 255)
        hl.Parent = hudGui

        entry = {
            char = char,
            billboard = bb,
            label = label,
            barBg = barBg,
            barFill = barFill,
            highlight = hl,
        }
        riderObjects[plr] = entry
        return entry
    end

    local function removeRiderVisual(plr)
        local entry = riderObjects[plr]
        if not entry then return end
        if entry.billboard then pcall(function() entry.billboard:Destroy() end) end
        if entry.highlight then pcall(function() entry.highlight:Destroy() end) end
        riderObjects[plr] = nil
    end

    local function clearBeam()
        if draftBeam then pcall(function() draftBeam:Destroy() end) draftBeam = nil end
        if beamAttachmentA then pcall(function() beamAttachmentA:Destroy() end) beamAttachmentA = nil end
        if beamAttachmentB then pcall(function() beamAttachmentB:Destroy() end) beamAttachmentB = nil end
    end

    local function isCardOccluded(card)
        local dock = ctx and ctx.dock
        if not dock or type(dock.GetOcclusionRects) ~= "function" then return false end
        local ok, rects = pcall(function() return dock:GetOcclusionRects() end)
        if not ok or type(rects) ~= "table" then return false end
        local pos = card.AbsolutePosition
        local size = card.AbsoluteSize
        for _, r in ipairs(rects) do
            if pos.X < r.x + r.w and pos.X + size.X > r.x and pos.Y < r.y + r.h and pos.Y + size.Y > r.y then
                return true
            end
        end
        return false
    end

    local function updateVisuals(state)
        if destroyed then return end

        local anyNeeded = state.showRider3SP or state.showTelemetryHUD or state.showWindRaceHUD
        hudGui.Enabled = anyNeeded

        -- 1) Rider 3SP
        local activeMap = {}
        if state.showRider3SP then
            for _, r in ipairs(state.riders) do
                if r.character and r.root then
                    activeMap[r.player] = true
                    local entry = ensureRiderVisual(r.player, r.character, r.root)
                    local draftTag = r.inDraft and string.format(" | DRAFT %d%%", math.floor(r.draftRatio * 100)) or ""
                    entry.label.Text = string.format("%s\n%.1fm%s", r.name, r.distance, draftTag)
                    entry.label.TextColor3 = r.inDraft and Color3.fromRGB(70, 255, 165) or Color3.fromRGB(240, 244, 255)
                    entry.barFill.Size = UDim2.new(math.clamp(r.draftRatio, 0, 1), 0, 1, 0)
                    entry.barBg.Visible = r.draftRatio > 0
                    entry.highlight.FillColor = r.inDraft and Color3.fromRGB(60, 245, 155) or Color3.fromRGB(90, 160, 255)
                    entry.billboard.Enabled = true
                    entry.highlight.Enabled = true
                end
            end
        end
        for plr in pairs(riderObjects) do
            if not activeMap[plr] then
                removeRiderVisual(plr)
            end
        end

        -- 2) Draft Target Line (3D Beam)
        local target = state.showDraftLine and state.bestDraftTarget or nil
        local localRoot = state.localRoot
        if target and target.root and localRoot and localRoot.Parent and target.root.Parent then
            if not beamAttachmentA or beamAttachmentA.Parent ~= localRoot then
                clearBeam()
                beamAttachmentA = Instance.new("Attachment")
                beamAttachmentA.Name = "N3Z_DraftA"
                beamAttachmentA.Parent = localRoot
                beamAttachmentB = Instance.new("Attachment")
                beamAttachmentB.Name = "N3Z_DraftB"
                beamAttachmentB.Parent = target.root
                draftBeam = Instance.new("Beam")
                draftBeam.Name = "N3Z_DraftBeam"
                draftBeam.Attachment0 = beamAttachmentA
                draftBeam.Attachment1 = beamAttachmentB
                draftBeam.Width0 = 0.25
                draftBeam.Width1 = 0.25
                draftBeam.FaceCamera = true
                draftBeam.Color = ColorSequence.new(Color3.fromRGB(56, 235, 155))
                draftBeam.Parent = Workspace
            elseif beamAttachmentB and beamAttachmentB.Parent ~= target.root then
                beamAttachmentB.Parent = target.root
            end
        else
            clearBeam()
        end

        -- 3) Live Telemetry HUD (respects Dock occlusion)
        if state.showTelemetryHUD and not isCardOccluded(hudCard) then
            hudCard.Visible = true
            bodyLabel.Text = string.format(
                "Speed: %.1f | Gear: %s/%s | Zone: %s\nCourse: %s m",
                state.speed or 0,
                tostring(state.gear or "--"),
                tostring(state.optimalGear or "--"),
                tostring(state.zone or "--"),
                tostring(state.courseLength or 0)
            )
        else
            hudCard.Visible = false
        end

        -- 4) Wind & Race Progress HUD (respects Dock occlusion)
        if state.showWindRaceHUD and not isCardOccluded(windCard) then
            windCard.Visible = true
            windBody.Text = string.format(
                "Wind: %s | Zone: %s\nPos: %s | Dist: %.1f%%\nLast: %s | Best: %s",
                tostring(state.windText or "--"),
                tostring(state.zone or "--"),
                tostring(state.rankText or "--"),
                tonumber(state.progressPct) or 0,
                tostring(state.lastLapText or "--:--.---"),
                tostring(state.bestLapText or "--:--.---")
            )
        else
            windCard.Visible = false
        end
    end

    local function destroy()
        if destroyed then return end
        destroyed = true
        for plr in pairs(riderObjects) do
            removeRiderVisual(plr)
        end
        clearBeam()
        if hudGui then
            pcall(function() hudGui:Destroy() end)
            hudGui = nil
        end
    end

    return {
        id = "mobile",
        updateVisuals = updateVisuals,
        destroy = destroy,
    }
end
