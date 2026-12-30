-- N3Z Velo [Release] v1.1.0 | all gameplay features default OFF
return function(Window, ctx)
    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local LocalPlayer = Players.LocalPlayer

    local okVim, VirtualInputManager = pcall(game.GetService, game, "VirtualInputManager")
    if not okVim then VirtualInputManager = nil end

    local env = (type(getgenv) == "function" and getgenv()) or _G
    if type(env.__N3Z_VELO) == "table" and type(env.__N3Z_VELO.Destroy) == "function" then
        pcall(env.__N3Z_VELO.Destroy)
    end

    local veloFolder = ReplicatedStorage:FindFirstChild("Velo")
    local BikeConfig, Dynamics, Course, Rewards = nil, nil, nil, nil
    local ClubRemote = nil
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
        local rwMod = veloFolder:FindFirstChild("Rewards")
        if rwMod and rwMod:IsA("ModuleScript") then
            local ok, res = pcall(require, rwMod)
            if ok and type(res) == "table" then Rewards = res end
        end
        local clubInst = veloFolder:FindFirstChild("Club")
        if clubInst and clubInst:IsA("RemoteEvent") then
            ClubRemote = clubInst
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
        infiniteStamina = false,
        noFalls = false,
        enhancedDraft = false,
        draftMultiplier = 2.0,
        enhancedGrip = false,
        autoGear = false,

        rider3SP = false,
        draftTargetLine = false,
        telemetryHUD = false,
        windRaceHUD = false,

        onFootSpeed = false,
        onFootWalkSpeed = 18,

        autoClaimQuests = false,
        autoClaimDaily = false,
        autoSpin = false,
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

    -- Runtime state & player data table discovery (via getgc)
    local cachedRideState = nil
    local cachedPlayerData = nil
    local lastGcScan = 0

    local function refreshRuntimeTables(force)
        local now = os.clock()
        if not force and now - lastGcScan < 2.0 then
            return
        end
        lastGcScan = now
        if type(getgc) ~= "function" then return end
        local ok, gcList = pcall(getgc, true)
        if not ok or type(gcList) ~= "table" then return end
        for _, obj in ipairs(gcList) do
            if type(obj) == "table" then
                if rawget(obj, "gear") ~= nil and rawget(obj, "rpm") ~= nil and rawget(obj, "speed") ~= nil then
                    cachedRideState = obj
                elseif rawget(obj, "coins") ~= nil and rawget(obj, "spins") ~= nil and rawget(obj, "quests") ~= nil then
                    cachedPlayerData = obj
                end
                if cachedRideState and cachedPlayerData then break end
            end
        end
    end

    -- Resolve race / lobby rider position:
    -- 1) model:FindFirstChild("Name") -> NameAnchor -> Rider.HumanoidRootPart / Rider.Head -> model:GetPivot().Position
    local function extractPosAndPart(inst)
        if not inst then return nil, nil end
        if inst:IsA("BasePart") then
            return inst.Position, inst
        elseif inst:IsA("Attachment") then
            local p = inst.Parent
            return inst.WorldPosition, (p and p:IsA("BasePart")) and p or nil
        elseif inst:IsA("Model") then
            local part = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
            local ok, cf = pcall(inst.GetPivot, inst)
            if ok and cf then
                return cf.Position, part
            end
            if part then return part.Position, part end
        else
            local parentPart = inst:FindFirstAncestorWhichIsA("BasePart")
            if parentPart then
                return parentPart.Position, parentPart
            end
        end
        return nil, nil
    end

    local function resolveModelPosAndPart(model)
        if not model or not model.Parent then return nil, nil end

        local nameInst = model:FindFirstChild("Name")
        if nameInst then
            local pos, part = extractPosAndPart(nameInst)
            if pos then return pos, part end
        end

        local anchorInst = model:FindFirstChild("NameAnchor", true)
        if anchorInst then
            local pos, part = extractPosAndPart(anchorInst)
            if pos then return pos, part end
        end

        local riderFolder = model:FindFirstChild("Rider")
        if riderFolder then
            local rHrp = riderFolder:FindFirstChild("HumanoidRootPart")
            if rHrp and rHrp:IsA("BasePart") then
                return rHrp.Position, rHrp
            end
            local rHead = riderFolder:FindFirstChild("Head")
            if rHead and rHead:IsA("BasePart") then
                return rHead.Position, rHead
            end
        end

        local hrp = model:FindFirstChild("HumanoidRootPart")
        if hrp and hrp:IsA("BasePart") then
            return hrp.Position, hrp
        end

        local head = model:FindFirstChild("Head")
        if head and head:IsA("BasePart") then
            return head.Position, head
        end

        local ok, cf = pcall(model.GetPivot, model)
        if ok and cf then
            local anyPart = model:FindFirstChildWhichIsA("BasePart", true)
            return cf.Position, anyPart
        end
        return nil, nil
    end

    local function findRaceModelForPlayer(plr)
        local plrName = plr.Name
        local plrChar = plr.Character
        for _, child in ipairs(Workspace:GetChildren()) do
            if child:IsA("Model") and child.Name == plrName and child ~= plrChar then
                return child
            end
        end
        for _, folderName in ipairs({ "Others", "Rivals" }) do
            local folder = Workspace:FindFirstChild(folderName)
            if folder then
                local m = folder:FindFirstChild(plrName)
                if m and m:IsA("Model") and m ~= plrChar then
                    return m
                end
            end
        end
        return nil
    end

    local function resolvePlayerVisualTarget(plr)
        local rChar = plr.Character
        if rChar and rChar.Parent then
            local rRoot = rChar:FindFirstChild("HumanoidRootPart")
            if rRoot and rRoot:IsA("BasePart") then
                return rChar, rRoot, rRoot.Position
            end
        end

        local raceModel = findRaceModelForPlayer(plr)
        if raceModel then
            local pos, part = resolveModelPosAndPart(raceModel)
            if pos then
                return raceModel, part, pos
            end
        end
        return nil, nil, nil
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

    -- Auto Claim Quests / Daily / Spin helpers
    local actionCooldowns = {}
    local function canRunAction(key, cooldownSec)
        local now = os.clock()
        local last = actionCooldowns[key]
        if last and (now - last) < cooldownSec then
            return false
        end
        actionCooldowns[key] = now
        return true
    end

    local function collectClaimableQuests(node, out)
        if type(node) ~= "table" then return end
        local qid = rawget(node, "id")
        if type(qid) == "string" and rawget(node, "canClaim") == true and rawget(node, "claimed") ~= true then
            out[#out + 1] = qid
            return
        end
        for _, v in pairs(node) do
            if type(v) == "table" then
                collectClaimableQuests(v, out)
            end
        end
    end

    local function runAutoRewards()
        if not ClubRemote then return 0 end
        refreshRuntimeTables(cachedPlayerData == nil)
        if not cachedPlayerData then return 0 end

        local fired = 0
        if settings.autoClaimQuests and Rewards and type(Rewards.questSummary) == "function" then
            local ok, summary = pcall(Rewards.questSummary, cachedPlayerData)
            if ok and type(summary) == "table" then
                local readyIds = {}
                collectClaimableQuests(summary, readyIds)
                for _, qid in ipairs(readyIds) do
                    if canRunAction("quest:" .. qid, 10) then
                        pcall(function() ClubRemote:FireServer("claimQuest", qid) end)
                        fired = fired + 1
                    end
                end
            end
        end

        if settings.autoClaimDaily and Rewards and type(Rewards.dailyState) == "function" then
            local ok, dState = pcall(Rewards.dailyState, cachedPlayerData)
            if ok and type(dState) == "table" and dState.canClaim == true then
                if canRunAction("claimDaily", 10) then
                    pcall(function() ClubRemote:FireServer("claimDaily") end)
                    fired = fired + 1
                end
            end
        end

        if settings.autoSpin then
            local spins = tonumber(rawget(cachedPlayerData, "spins")) or 0
            if spins > 0 and canRunAction("spin", 3.5) then
                pcall(function() ClubRemote:FireServer("spin") end)
                fired = fired + 1
            end
        end

        return fired
    end

    -- Auto-Gear / Optimal Cadence helper
    local lastGearShift = 0
    local function computeOptimalGear(speed, rpm)
        local gearStep = (BikeConfig and tonumber(BikeConfig.GearStep)) or 2.15
        local cruiseRpm = (BikeConfig and tonumber(BikeConfig.CruiseRPM)) or 90
        local sprintRpm = (BikeConfig and tonumber(BikeConfig.SprintRPM)) or 114
        local gear = math.clamp(math.floor((speed or 0) / math.max(gearStep, 0.1)) + 1, 1, 12)
        if rpm and rpm > 0 then
            if rpm > sprintRpm and gear < 12 then
                gear = gear + 1
            elseif rpm < (cruiseRpm * 0.85) and gear > 1 then
                gear = gear - 1
            end
        end
        return math.clamp(gear, 1, 12)
    end

    local function tapKey(keyCode)
        if not VirtualInputManager then return end
        pcall(function()
            VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
            task.defer(function()
                pcall(function()
                    VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
                end)
            end)
        end)
    end

    local function formatLapTime(sec)
        local n = tonumber(sec)
        if not n or n <= 0 or n == math.huge then
            return "--:--.---"
        end
        return string.format("%d:%06.3f", math.floor(n / 60), n % 60)
    end

    local function formatWindText(stateTbl)
        if not stateTbl then return "--" end
        local w = tonumber(rawget(stateTbl, "wind"))
        local c = tonumber(rawget(stateTbl, "cross"))
        if not w and not c then return "--" end
        local wv = w or 0
        local cv = c or 0
        local magKmh = math.sqrt(wv * wv + cv * cv) * 3.6
        local dir = "HEAD"
        if math.abs(cv) > math.abs(wv) then
            dir = cv >= 0 and "CROSS-R" or "CROSS-L"
        elseif wv > 0 then
            dir = "TAIL"
        end
        return string.format("%s %.1f km/h", dir, magKmh)
    end

    -- Adapter keybind hook (PC only)
    if ctx.platformAdapter and type(ctx.platformAdapter.bindQuickVote) == "function" then
        ctx.platformAdapter.bindQuickVote(triggerPaddockVote)
    end

    -- UI Tabs
    local BikeTab = Window:CreateTab("Bike & Physics", "zap")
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

    BikeTab:CreateSection("Drivetrain & Cadence")
    BikeTab:CreateToggle({
        Name = "Auto-Gear / Optimal Cadence",
        CurrentValue = false,
        Flag = "Velo_AutoGear",
        Callback = function(v)
            settings.autoGear = v == true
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
    VisualTab:CreateToggle({
        Name = "Wind & Race Progress HUD",
        CurrentValue = false,
        Flag = "Velo_WindRaceHUD",
        Callback = function(v)
            settings.windRaceHUD = v == true
        end,
    })
    local telemetryPara = VisualTab:CreateParagraph({
        Title = "Telemetry",
        Content = "Speed: 0.0 | Gear: -- | Zone: -- | Course: 0 m",
    })

    local UtilityTab = Window:CreateTab("Utility", "wrench")
    UtilityTab:CreateSection("Auto Rewards & Spin")
    UtilityTab:CreateToggle({
        Name = "Auto Claim Quests",
        CurrentValue = false,
        Flag = "Velo_AutoClaimQuests",
        Callback = function(v)
            settings.autoClaimQuests = v == true
            if settings.autoClaimQuests then task.spawn(runAutoRewards) end
        end,
    })
    UtilityTab:CreateToggle({
        Name = "Auto Claim Daily",
        CurrentValue = false,
        Flag = "Velo_AutoClaimDaily",
        Callback = function(v)
            settings.autoClaimDaily = v == true
            if settings.autoClaimDaily then task.spawn(runAutoRewards) end
        end,
    })
    UtilityTab:CreateToggle({
        Name = "Auto Spin",
        CurrentValue = false,
        Flag = "Velo_AutoSpin",
        Callback = function(v)
            settings.autoSpin = v == true
            if settings.autoSpin then task.spawn(runAutoRewards) end
        end,
    })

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

    local function readZone(sOrPos)
        if not Course or type(Course.zone) ~= "function" then return "--" end
        local ok, res = pcall(Course.zone, sOrPos)
        if ok and res ~= nil then
            if type(res) == "table" then
                local zLabel = res[3] or res.name or res.zone or res[2] or res[1]
                if zLabel ~= nil then
                    return tostring(zLabel)
                end
                return "--"
            end
            return tostring(res)
        end
        return "--"
    end

    local lastParaUpdate = 0
    local lastRewardTick = 0
    connect(RunService.RenderStepped, function()
        if not running then return end

        local now = os.clock()
        if (settings.autoClaimQuests or settings.autoClaimDaily or settings.autoSpin) and (now - lastRewardTick >= 3.0) then
            lastRewardTick = now
            task.spawn(runAutoRewards)
        end

        refreshRuntimeTables(false)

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

        local cam = Workspace.CurrentCamera
        local localPos = (root and root.Position) or (cam and cam.CFrame.Position)
        local localLook = (root and root.CFrame.LookVector) or (cam and cam.CFrame.LookVector)

        local stateSpeed = cachedRideState and tonumber(rawget(cachedRideState, "speed"))
        local speed = stateSpeed or (root and root.AssemblyLinearVelocity.Magnitude) or 0
        local currentGear = cachedRideState and tonumber(rawget(cachedRideState, "gear"))
        local currentRpm = cachedRideState and tonumber(rawget(cachedRideState, "rpm"))
        local optimalGear = computeOptimalGear(speed, currentRpm)

        -- Auto-Gear / Optimal Cadence
        if settings.autoGear and cachedRideState and currentGear and speed > 1 then
            if currentGear ~= optimalGear and (now - lastGearShift >= 0.25) then
                lastGearShift = now
                if currentGear < optimalGear then
                    tapKey(Enum.KeyCode.E)
                else
                    tapKey(Enum.KeyCode.Q)
                end
            end
        end

        local courseLength = (Course and tonumber(Course.length)) or 0
        local sProgress = cachedRideState and tonumber(rawget(cachedRideState, "s"))
        local zoneName = "--"
        if sProgress ~= nil then
            zoneName = readZone(sProgress)
        elseif localPos then
            zoneName = readZone(localPos)
        end

        local progressPct = (sProgress and courseLength > 0) and math.clamp((sProgress / courseLength) * 100, 0, 100) or 0
        local rankVal = cachedRideState and (rawget(cachedRideState, "place") or rawget(cachedRideState, "rank"))
        local rankText = rankVal and ("#" .. tostring(rankVal)) or "--"
        local windText = formatWindText(cachedRideState)
        local lastLapText = formatLapTime(cachedRideState and rawget(cachedRideState, "lastLap"))
        local bestLapText = formatLapTime(cachedRideState and rawget(cachedRideState, "bestLap"))

        local needVisuals = settings.rider3SP or settings.draftTargetLine or settings.telemetryHUD or settings.windRaceHUD
        if needVisuals and ctx.platformAdapter and type(ctx.platformAdapter.updateVisuals) == "function" then
            local draftReach = (BikeConfig and tonumber(BikeConfig.DraftReach)) or 46
            local riders = {}
            local bestTarget = nil
            local bestDist = draftReach

            if (settings.rider3SP or settings.draftTargetLine) and localPos then
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer then
                        local rModel, rPart, rPos = resolvePlayerVisualTarget(plr)
                        if rPos then
                            local offset = rPos - localPos
                            local dist = offset.Magnitude
                            local isAhead = localLook and dist > 0.1 and (offset.Unit:Dot(localLook) > 0.35) or false
                            local inDraft = isAhead and dist <= draftReach
                            local draftRatio = inDraft and math.clamp(1 - (dist / math.max(draftReach, 1)), 0.05, 1) or 0
                            local info = {
                                player = plr,
                                name = plr.Name,
                                character = rModel,
                                root = rPart,
                                worldPos = rPos,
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
                showWindRaceHUD = settings.windRaceHUD,
                riders = riders,
                bestDraftTarget = bestTarget,
                localOrigin = localPos,
                localRoot = root,
                speed = speed,
                gear = currentGear,
                optimalGear = optimalGear,
                zone = zoneName,
                courseLength = courseLength,
                windText = windText,
                rankText = rankText,
                progressPct = progressPct,
                lastLapText = lastLapText,
                bestLapText = bestLapText,
            })
        elseif ctx.platformAdapter and type(ctx.platformAdapter.updateVisuals) == "function" then
            ctx.platformAdapter.updateVisuals({
                showRider3SP = false,
                showDraftLine = false,
                showTelemetryHUD = false,
                showWindRaceHUD = false,
                riders = {},
            })
        end

        if now - lastParaUpdate >= 0.25 then
            lastParaUpdate = now
            if telemetryPara and type(telemetryPara.SetText) == "function" then
                pcall(function()
                    telemetryPara:SetText(string.format(
                        "Telemetry\nSpeed: %.1f | Gear: %s/%s | Zone: %s | Course: %s m\nWind: %s | Pos: %s | Dist: %.1f%%\nLast: %s | Best: %s",
                        speed,
                        tostring(currentGear or "--"),
                        tostring(optimalGear or "--"),
                        tostring(zoneName),
                        tostring(courseLength),
                        windText,
                        rankText,
                        progressPct,
                        lastLapText,
                        bestLapText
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
        resolveModelPosAndPart = resolveModelPosAndPart,
        resolvePlayerVisualTarget = resolvePlayerVisualTarget,
    }
    env.__N3Z_VELO = api
    if type(ctx.registerCleanup) == "function" then
        ctx.registerCleanup(Destroy)
    end
    return api
end
