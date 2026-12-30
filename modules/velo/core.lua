-- N3Z Velo [Release] | all gameplay features default OFF
return function(Window, ctx)
    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local LocalPlayer = Players.LocalPlayer

    local env = (type(getgenv) == "function" and getgenv()) or _G
    if type(env.__N3Z_VELO) == "table" and type(env.__N3Z_VELO.Destroy) == "function" then
        pcall(env.__N3Z_VELO.Destroy)
    end

    local veloFolder = ReplicatedStorage:FindFirstChild("Velo")
    local BikeConfig, Dynamics, Course = nil, nil, nil
    if veloFolder then
        local bcMod = veloFolder:FindFirstChild("BikeConfig")
        if bcMod and bcMod:IsA("ModuleScript") then
            local ok, res = pcall(require, bcMod)
            if ok and type(res) == "table" then BikeConfig = res end
        end
        local dynMod = veloFolder:FindFirstChild("Dynamics")
        if dynMod and dynMod:IsA("ModuleScript") then
            local ok, res = pcall(require, dynMod)
            if ok and type(res) == "table" then Dynamics = res end
        end
        local crsMod = veloFolder:FindFirstChild("Course")
        if crsMod and crsMod:IsA("ModuleScript") then
            local ok, res = pcall(require, crsMod)
            if ok and type(res) == "table" then Course = res end
        end
    end

    -- Snapshot original BikeConfig & Dynamics for deterministic restore
    local origBikeConfig = {}
    if BikeConfig then
        for k, v in pairs(BikeConfig) do
            if type(v) ~= "table" then
                origBikeConfig[k] = v
            end
        end
    end

    local origDynamics = {}
    if Dynamics then
        origDynamics.crash = Dynamics.crash
        origDynamics.fall = Dynamics.fall
        origDynamics.wobble = Dynamics.wobble
    end

    local running = true
    local connections = {}
    local function connect(sig, fn)
        local c = sig:Connect(fn)
        connections[#connections + 1] = c
        return c
    end

    local settings = {
        maxSpeedOverride = false,
        maxSpeedValue = 34,
        aeroZeroDrag = false,
        infiniteStamina = false,
        noFalls = false,
        enhancedDraft = false,
        draftMultiplier = 2.0,
        enhancedGrip = false,

        rider3SP = false,
        draftTargetLine = false,
        telemetryHUD = false,

        onFootSpeed = false,
        onFootWalkSpeed = 18,
    }

    local savedWalkSpeed = nil

    local function restoreKeys(keys)
        if not BikeConfig then return end
        for _, k in ipairs(keys) do
            if origBikeConfig[k] ~= nil then
                BikeConfig[k] = origBikeConfig[k]
            end
        end
    end

    local function applyMaxSpeed()
        if not BikeConfig then return end
        if settings.maxSpeedOverride then
            local safeMax = math.clamp(tonumber(settings.maxSpeedValue) or 34, 32, 36)
            local baseMax = origBikeConfig.MaxSpeed or 32
            local ratio = math.clamp(safeMax / math.max(baseMax, 1), 1, 1.125)
            BikeConfig.MaxSpeed = safeMax
            if origBikeConfig.CruiseForce then
                BikeConfig.CruiseForce = origBikeConfig.CruiseForce * ratio
            end
            if origBikeConfig.CruisePower then
                BikeConfig.CruisePower = origBikeConfig.CruisePower * ratio
            end
            if origBikeConfig.SuperDrive then
                BikeConfig.SuperDrive = origBikeConfig.SuperDrive * ratio
            end
        else
            restoreKeys({ "MaxSpeed", "CruiseForce", "CruisePower", "SuperDrive" })
        end
    end

    local function applyAero()
        if not BikeConfig then return end
        if settings.aeroZeroDrag then
            local tuckVal = origBikeConfig.TuckDrag or 0.0024
            BikeConfig.Drag = tuckVal
            BikeConfig.TuckDrag = tuckVal
        else
            restoreKeys({ "Drag", "TuckDrag", "WindCost" })
        end
    end

    local function applyStamina()
        if not BikeConfig then return end
        if settings.infiniteStamina then
            BikeConfig.Drain = 0
            BikeConfig.ClimbDrain = 0
            BikeConfig.JumpCost = 0
            BikeConfig.FatiguePower = 1
            BikeConfig.EasyRecover = 20
            BikeConfig.TempoRecover = 20
        else
            restoreKeys({ "Drain", "ClimbDrain", "JumpCost", "FatiguePower", "EasyRecover", "TempoRecover" })
        end
    end

    local function applyNoFalls()
        if BikeConfig then
            if settings.noFalls then
                BikeConfig.NoFalls = true
            else
                restoreKeys({ "NoFalls" })
            end
        end
        if Dynamics then
            if settings.noFalls then
                Dynamics.crash = function() return end
                Dynamics.fall = function() return end
                Dynamics.wobble = function() return end
            else
                if origDynamics.crash then Dynamics.crash = origDynamics.crash end
                if origDynamics.fall then Dynamics.fall = origDynamics.fall end
                if origDynamics.wobble then Dynamics.wobble = origDynamics.wobble end
            end
        end
    end

    local function applyDraft()
        if not BikeConfig then return end
        if settings.enhancedDraft then
            local mult = settings.draftMultiplier
            if origBikeConfig.DraftMax then
                BikeConfig.DraftMax = origBikeConfig.DraftMax * mult
            end
            if origBikeConfig.DraftReach then
                BikeConfig.DraftReach = origBikeConfig.DraftReach * mult
            end
            if origBikeConfig.DraftSave then
                BikeConfig.DraftSave = math.min(0.95, origBikeConfig.DraftSave * mult)
            end
            if origBikeConfig.DraftShelter then
                BikeConfig.DraftShelter = origBikeConfig.DraftShelter * mult
            end
        else
            restoreKeys({ "DraftMax", "DraftReach", "DraftSave", "DraftShelter" })
        end
    end

    local function applyGrip()
        if not BikeConfig then return end
        if settings.enhancedGrip then
            BikeConfig.CurveAssist = 1
            BikeConfig.EdgeAssist = 1
            if origBikeConfig.Centering then
                BikeConfig.Centering = math.max(origBikeConfig.Centering * 2, 3)
            end
            if origBikeConfig.ContactGrip then
                BikeConfig.ContactGrip = math.max(origBikeConfig.ContactGrip * 2, 5)
            end
            if origBikeConfig.LateralAccel then
                BikeConfig.LateralAccel = math.max(origBikeConfig.LateralAccel * 1.8, 24)
            end
            BikeConfig.JumpsEnabled = true
        else
            restoreKeys({ "CurveAssist", "EdgeAssist", "Centering", "ContactGrip", "LateralAccel", "JumpsEnabled" })
        end
    end

    local function resetAllConfigs()
        if BikeConfig then
            for k, v in pairs(origBikeConfig) do
                BikeConfig[k] = v
            end
        end
        if Dynamics then
            if origDynamics.crash then Dynamics.crash = origDynamics.crash end
            if origDynamics.fall then Dynamics.fall = origDynamics.fall end
            if origDynamics.wobble then Dynamics.wobble = origDynamics.wobble end
        end
    end

    local function getInteractWorldPos(inst)
        local p = inst.Parent
        if not p then return nil end
        if p:IsA("Attachment") then
            return p.WorldPosition
        elseif p:IsA("BasePart") then
            return p.Position
        elseif p:IsA("Model") then
            return p:GetPivot().Position
        end
        return nil
    end

    local function triggerPaddockVote()
        local ch = LocalPlayer and LocalPlayer.Character
        local root = ch and ch:FindFirstChild("HumanoidRootPart")
        local charPos = root and root.Position or (ch and ch:GetPivot().Position)
        if not charPos then
            if type(Window.Notify) == "function" then
                Window:Notify({ Title = "Velo", Content = "Character position unavailable" })
            end
            return 0
        end

        local bestTarget = nil
        local bestDist = math.huge
        local rootContainer = Workspace:FindFirstChild("Sky Paddock") or Workspace
        for _, desc in ipairs(rootContainer:GetDescendants()) do
            local nameLower = string.lower(desc.Name)
            local parentName = desc.Parent and string.lower(desc.Parent.Name) or ""
            local isVote = nameLower:find("vote") or parentName:find("vote")
            if isVote then
                if desc:IsA("ProximityPrompt") and desc.Enabled == true and type(fireproximityprompt) == "function" then
                    local pos = getInteractWorldPos(desc)
                    local maxDist = desc.MaxActivationDistance or 10
                    if pos then
                        local dist = (pos - charPos).Magnitude
                        if dist <= maxDist and dist < bestDist then
                            bestDist = dist
                            bestTarget = { kind = "prompt", inst = desc }
                        end
                    end
                elseif desc:IsA("ClickDetector") and type(fireclickdetector) == "function" then
                    local pos = getInteractWorldPos(desc)
                    local maxDist = desc.MaxActivationDistance or 32
                    if pos then
                        local dist = (pos - charPos).Magnitude
                        if dist <= maxDist and dist < bestDist then
                            bestDist = dist
                            bestTarget = { kind = "click", inst = desc }
                        end
                    end
                end
            end
        end

        local fired = 0
        if bestTarget then
            if bestTarget.kind == "prompt" then
                local ok = pcall(fireproximityprompt, bestTarget.inst)
                if ok then fired = 1 end
            elseif bestTarget.kind == "click" then
                local ok = pcall(fireclickdetector, bestTarget.inst)
                if ok then fired = 1 end
            end
        end
        if type(Window.Notify) == "function" then
            Window:Notify({
                Title = "Velo",
                Content = fired > 0 and "Triggered nearest paddock vote" or "No paddock vote in range",
            })
        end
        return fired
    end

    -- Adapter keybind hook (PC only)
    if ctx.platformAdapter and type(ctx.platformAdapter.bindQuickVote) == "function" then
        ctx.platformAdapter.bindQuickVote(triggerPaddockVote)
    end

    -- UI Tabs
    local BikeTab = Window:CreateTab("Bike & Physics", "zap")
    BikeTab:CreateSection("Speed & Aerodynamics")
    BikeTab:CreateToggle({
        Name = "Max Speed Override",
        CurrentValue = false,
        Flag = "Velo_MaxSpeedToggle",
        Callback = function(v)
            settings.maxSpeedOverride = v == true
            applyMaxSpeed()
        end,
    })
    BikeTab:CreateSlider({
        Name = "Max Speed",
        Range = { 32, 36 },
        Increment = 0.5,
        CurrentValue = 34,
        Flag = "Velo_MaxSpeedValue",
        Callback = function(v)
            settings.maxSpeedValue = math.clamp(tonumber(v) or 34, 32, 36)
            if settings.maxSpeedOverride then applyMaxSpeed() end
        end,
    })
    BikeTab:CreateToggle({
        Name = "Aero / Tuck Drag",
        CurrentValue = false,
        Flag = "Velo_AeroZeroDrag",
        Callback = function(v)
            settings.aeroZeroDrag = v == true
            applyAero()
        end,
    })

    BikeTab:CreateSection("Endurance & Stability")
    BikeTab:CreateToggle({
        Name = "Infinite Stamina / No Bonk",
        CurrentValue = false,
        Flag = "Velo_InfStamina",
        Callback = function(v)
            settings.infiniteStamina = v == true
            applyStamina()
        end,
    })
    BikeTab:CreateToggle({
        Name = "No Falls / Anti-Wipeout",
        CurrentValue = false,
        Flag = "Velo_NoFalls",
        Callback = function(v)
            settings.noFalls = v == true
            applyNoFalls()
        end,
    })

    BikeTab:CreateSection("Drafting & Cornering")
    BikeTab:CreateToggle({
        Name = "Enhanced Draft / Slipstream",
        CurrentValue = false,
        Flag = "Velo_EnhancedDraft",
        Callback = function(v)
            settings.enhancedDraft = v == true
            applyDraft()
        end,
    })
    BikeTab:CreateSlider({
        Name = "Draft Multiplier",
        Range = { 1, 5 },
        Increment = 0.25,
        CurrentValue = 2,
        Suffix = "x",
        Flag = "Velo_DraftMult",
        Callback = function(v)
            settings.draftMultiplier = tonumber(v) or 2
            if settings.enhancedDraft then applyDraft() end
        end,
    })
    BikeTab:CreateToggle({
        Name = "Enhanced Grip & Cornering",
        CurrentValue = false,
        Flag = "Velo_EnhancedGrip",
        Callback = function(v)
            settings.enhancedGrip = v == true
            applyGrip()
        end,
    })

    local VisualTab = Window:CreateTab("3SP & Telemetry", "eye")
    VisualTab:CreateSection("3SP & Drafting")
    VisualTab:CreateToggle({
        Name = "Rider 3SP",
        CurrentValue = false,
        Flag = "Velo_Rider3SP",
        Callback = function(v)
            settings.rider3SP = v == true
        end,
    })
    VisualTab:CreateToggle({
        Name = "Draft Target Line",
        CurrentValue = false,
        Flag = "Velo_DraftLine",
        Callback = function(v)
            settings.draftTargetLine = v == true
        end,
    })
    VisualTab:CreateToggle({
        Name = "Live Telemetry HUD",
        CurrentValue = false,
        Flag = "Velo_TelemetryHUD",
        Callback = function(v)
            settings.telemetryHUD = v == true
        end,
    })
    local telemetryPara = VisualTab:CreateParagraph({
        Title = "Telemetry",
        Content = "Speed: 0.0 | Zone: -- | Course: 0 m",
    })

    local UtilityTab = Window:CreateTab("Utility", "wrench")
    UtilityTab:CreateSection("On-Foot & Paddock")
    UtilityTab:CreateToggle({
        Name = "On-Foot Speed Boost",
        CurrentValue = false,
        Flag = "Velo_OnFootBoost",
        Callback = function(v)
            settings.onFootSpeed = v == true
            if not settings.onFootSpeed and savedWalkSpeed then
                local ch = LocalPlayer and LocalPlayer.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                if hum then hum.WalkSpeed = savedWalkSpeed end
                savedWalkSpeed = nil
            end
        end,
    })
    UtilityTab:CreateSlider({
        Name = "On-Foot WalkSpeed",
        Range = { 16, 22 },
        Increment = 1,
        CurrentValue = 18,
        Flag = "Velo_OnFootWalkSpeed",
        Callback = function(v)
            settings.onFootWalkSpeed = math.clamp(tonumber(v) or 18, 16, 22)
        end,
    })
    UtilityTab:CreateButton({
        Name = "Trigger Paddock Vote",
        Callback = triggerPaddockVote,
    })
    UtilityTab:CreateButton({
        Name = "Reset All Bike Configs",
        Callback = function()
            resetAllConfigs()
            if type(Window.Notify) == "function" then
                Window:Notify({ Title = "Velo", Content = "All BikeConfig & Dynamics values restored." })
            end
        end,
    })

    local function readZone(pos)
        if not Course or type(Course.zone) ~= "function" then return "--" end
        local ok, res = pcall(Course.zone, pos)
        if ok and res ~= nil then
            return tostring(res)
        end
        return "--"
    end

    local lastParaUpdate = 0
    connect(RunService.RenderStepped, function()
        if not running then return end

        local ch = LocalPlayer and LocalPlayer.Character
        local root = ch and ch:FindFirstChild("HumanoidRootPart")
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")

        -- On-Foot Speed Boost
        if hum then
            local isOnFoot = ch:GetAttribute("OnFoot") == true
            if settings.onFootSpeed and isOnFoot then
                if savedWalkSpeed == nil then
                    savedWalkSpeed = hum.WalkSpeed
                end
                hum.WalkSpeed = settings.onFootWalkSpeed
            elseif savedWalkSpeed ~= nil then
                hum.WalkSpeed = savedWalkSpeed
                savedWalkSpeed = nil
            end
        end

        local speed = root and root.AssemblyLinearVelocity.Magnitude or 0
        local courseLength = (Course and tonumber(Course.length)) or 0
        local zoneName = root and readZone(root.Position) or "--"

        local needVisuals = settings.rider3SP or settings.draftTargetLine or settings.telemetryHUD
        if needVisuals and ctx.platformAdapter and type(ctx.platformAdapter.updateVisuals) == "function" then
            local draftReach = (BikeConfig and tonumber(BikeConfig.DraftReach)) or 46
            local localPos = root and root.Position
            local localLook = root and root.CFrame.LookVector
            local riders = {}
            local bestTarget = nil
            local bestDist = draftReach

            if (settings.rider3SP or settings.draftTargetLine) and localPos then
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer then
                        local rChar = plr.Character
                        local rRoot = rChar and rChar:FindFirstChild("HumanoidRootPart")
                        if rRoot then
                            local offset = rRoot.Position - localPos
                            local dist = offset.Magnitude
                            local isAhead = localLook and dist > 0.1 and (offset.Unit:Dot(localLook) > 0.35) or false
                            local inDraft = isAhead and dist <= draftReach
                            local draftRatio = inDraft and math.clamp(1 - (dist / math.max(draftReach, 1)), 0.05, 1) or 0
                            local info = {
                                player = plr,
                                name = plr.Name,
                                character = rChar,
                                root = rRoot,
                                worldPos = rRoot.Position,
                                distance = dist,
                                inDraft = inDraft,
                                draftRatio = draftRatio,
                            }
                            riders[#riders + 1] = info
                            if inDraft and dist < bestDist then
                                bestDist = dist
                                bestTarget = info
                            end
                        end
                    end
                end
            end

            ctx.platformAdapter.updateVisuals({
                showRider3SP = settings.rider3SP,
                showDraftLine = settings.draftTargetLine,
                showTelemetryHUD = settings.telemetryHUD,
                riders = riders,
                bestDraftTarget = bestTarget,
                localOrigin = localPos,
                localRoot = root,
                speed = speed,
                zone = zoneName,
                courseLength = courseLength,
            })
        elseif ctx.platformAdapter and type(ctx.platformAdapter.updateVisuals) == "function" then
            ctx.platformAdapter.updateVisuals({
                showRider3SP = false,
                showDraftLine = false,
                showTelemetryHUD = false,
                riders = {},
            })
        end

        local now = os.clock()
        if now - lastParaUpdate >= 0.25 then
            lastParaUpdate = now
            if telemetryPara and type(telemetryPara.SetText) == "function" then
                pcall(function()
                    telemetryPara:SetText(string.format(
                        "Telemetry\nSpeed: %.1f | Zone: %s | Course: %s m",
                        speed,
                        tostring(zoneName),
                        tostring(courseLength)
                    ))
                end)
            end
        end
    end)

    local destroyed = false
    local api = nil
    local function Destroy()
        if destroyed then return end
        destroyed = true
        running = false
        for _, c in ipairs(connections) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(connections)
        resetAllConfigs()
        if savedWalkSpeed ~= nil then
            local ch = LocalPlayer and LocalPlayer.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if hum then pcall(function() hum.WalkSpeed = savedWalkSpeed end) end
            savedWalkSpeed = nil
        end
        if ctx.platformAdapter and type(ctx.platformAdapter.destroy) == "function" then
            pcall(ctx.platformAdapter.destroy)
        end
        if env.__N3Z_VELO == api then
            env.__N3Z_VELO = nil
        end
    end

    api = {
        Destroy = Destroy,
        destroy = Destroy,
        resetAllConfigs = resetAllConfigs,
        origBikeConfig = origBikeConfig,
    }
    env.__N3Z_VELO = api
    if type(ctx.registerCleanup) == "function" then
        ctx.registerCleanup(Destroy)
    end
    return api
end
