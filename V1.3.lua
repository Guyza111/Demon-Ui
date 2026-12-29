local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Terrain = workspace:FindFirstChildOfClass("Terrain")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local CREDIT_TITLE = "Demon UI"
local CREDIT_AUTHOR = "Made by Thailand"
local CREDIT_URL = "https://youtube.com/@djhkekfgkjdvjsjmvg3592?si=MKPOohmsu1KOl4UW"
local CREDIT_SHORT = "youtube.com/@djhkekfgkjdvjsjmvg3592"
local DEMON_LOGO_ASSET = "rbxassetid://137986450111383"

local okLib, Library = pcall(function()
	return loadstring(game:HttpGetAsync("https://pastefy.app/PcHrq47J/raw"))()
end)
if not okLib or type(Library) ~= "table" then
	warn("[Demon UI] โหลด Library ไม่สำเร็จ:", Library)
	return
end

local S = {
	SpdOn = false, Spd = 16, JmpOn = false, Jmp = 50,
	FlyOn = false, FlySpd = 60, FlyV = 0,
	Noclip = false, InfJump = false,
	AimOn = false, SilentOn = false, AimPart = "หัว",
	FovOn = true, FovRadius = 120,
	TeamCheck = true, WallCheck = true,
	TpTarget = nil, SavedSpot = nil,
	RapidSlash = false, SlashDelay = 0.08,
	NewRapidFire = false, NewRapidDelay = 0.06,
	AutoKillBot = false,
	Invis = false,
	HiddenPlayers = {},
	ESP = { On = false, Team = true, Box = true, Hp = true, Name = true, Color = Color3.fromRGB(255, 80, 80) },
}

local AntiLag = {
	Enabled = false,
	Saved = { Shadows = nil, PostEffects = {}, Materials = {}, Emitters = {}, Water = nil },
}

local function notify(t, d)
	pcall(function()
		if Library and Library.Notify then
			Library:Notify({ Title = t, Desc = d, Be = "Success" })
		end
	end)
end

local function copyToClipboard(text)
	local fn = setclipboard or toclipboard or to_clipboard or (Clipboard and Clipboard.set)
	if type(fn) == "function" then
		pcall(fn, text)
		notify("Credits", "คัดลอกลิงก์แล้ว")
		return true
	end
	return false
end

local function getHum()
	local c = LocalPlayer.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
	local c = LocalPlayer.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function isFiniteVec3(v)
	return typeof(v) == "Vector3"
		and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e7 and math.abs(v.Y) < 1e7 and math.abs(v.Z) < 1e7
end

local function getGuiParent()
	local ok, hui = pcall(function() return gethui and gethui() end)
	if ok and hui then return hui end
	local okCore, core = pcall(function() return game:GetService("CoreGui") end)
	if okCore and core then
		local testOk = pcall(function()
			local f = Instance.new("Folder")
			f.Parent = core
			f:Destroy()
		end)
		if testOk then return core end
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

-- ==================================================
-- Anti-Lag (กู้คืนค่าเดิมได้)
-- ==================================================
local function setAntiLag(on)
	AntiLag.Enabled = on
	local sv = AntiLag.Saved
	if on then
		if sv.Shadows == nil then
			sv.Shadows = Lighting.GlobalShadows
			Lighting.GlobalShadows = false
		end
		if Terrain and sv.Water == nil then
			sv.Water = {
				WaveSize = Terrain.WaterWaveSize,
				Reflectance = Terrain.WaterReflectance,
				Transparency = Terrain.WaterTransparency,
			}
			Terrain.WaterWaveSize, Terrain.WaterReflectance, Terrain.WaterTransparency = 0, 0, 1
		end
		for _, inst in ipairs(Lighting:GetChildren()) do
			if inst:IsA("PostEffect") and sv.PostEffects[inst] == nil then
				sv.PostEffects[inst] = inst.Enabled
				inst.Enabled = false
			end
		end
		for _, d in ipairs(workspace:GetDescendants()) do
			if (d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam")) and sv.Emitters[d] == nil then
				sv.Emitters[d] = d.Enabled
				d.Enabled = false
			elseif d:IsA("BasePart") and d.Material == Enum.Material.Glass and sv.Materials[d] == nil then
				sv.Materials[d] = d.Material
				d.Material = Enum.Material.SmoothPlastic
			end
		end
		pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level03 end)
	else
		if sv.Shadows ~= nil then
			Lighting.GlobalShadows = sv.Shadows
			sv.Shadows = nil
		end
		if Terrain and sv.Water then
			Terrain.WaterWaveSize = sv.Water.WaveSize
			Terrain.WaterReflectance = sv.Water.Reflectance
			Terrain.WaterTransparency = sv.Water.Transparency
			sv.Water = nil
		end
		for inst, prev in pairs(sv.PostEffects) do
			if inst and inst.Parent then inst.Enabled = prev end
		end
		for d, prev in pairs(sv.Emitters) do
			if d and d.Parent then d.Enabled = prev end
		end
		for d, prev in pairs(sv.Materials) do
			if d and d.Parent then d.Material = prev end
		end
		table.clear(sv.PostEffects)
		table.clear(sv.Emitters)
		table.clear(sv.Materials)
		pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic end)
	end
end

-- ==================================================
-- Fly UP/DOWN GUI
-- ==================================================
local flyGui
local function setFlyGui(show)
	if not show then
		S.FlyV = 0
		if flyGui then flyGui.Enabled = false end
		return
	end
	if not flyGui then
		local g = Instance.new("ScreenGui")
		g.Name = "DemonFly"
		g.ResetOnSpawn = false
		g.Parent = getGuiParent()

		local function btn(txt, y, dir)
			local b = Instance.new("TextButton")
			b.Size = UDim2.fromOffset(72, 44)
			b.Position = UDim2.new(1, -92, 0.5, y)
			b.Text = txt
			b.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
			b.TextColor3 = Color3.new(1, 1, 1)
			b.Parent = g
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)

			local function release()
				if S.FlyV == dir then S.FlyV = 0 end
			end
			b.MouseButton1Down:Connect(function() S.FlyV = dir end)
			b.MouseButton1Up:Connect(release)
			b.MouseLeave:Connect(release)
			b.InputEnded:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
					release()
				end
			end)
		end

		btn("UP", -54, 1)
		btn("DOWN", 6, -1)
		flyGui = g
	end
	flyGui.Enabled = true
end

-- ==================================================
-- Noclip & โดดกลางอากาศ (Inf Jump)
-- ==================================================
local noclipSaved = {}
local noclipActive = false

local function setNoclip(char, on)
	if not char then return end
	if on then
		noclipActive = true
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") then
				if noclipSaved[d] == nil then
					noclipSaved[d] = d.CanCollide
				end
				d.CanCollide = false
			end
		end
	else
		noclipActive = false
		for part, prev in pairs(noclipSaved) do
			if part and part.Parent then
				pcall(function() part.CanCollide = prev end)
			end
		end
		table.clear(noclipSaved)
	end
end

RunService.Stepped:Connect(function()
	if S.Noclip then
		local char = LocalPlayer.Character
		if char then
			if not noclipActive then setNoclip(char, true) end
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("BasePart") and d.CanCollide then
					d.CanCollide = false
				end
			end
		end
	elseif noclipActive then
		setNoclip(LocalPlayer.Character, false)
	end
end)

UIS.JumpRequest:Connect(function()
	if not S.InfJump then return end
	local h = getHum()
	if h and h.Health > 0 then
		pcall(function()
			h:ChangeState(Enum.HumanoidStateType.Jumping)
		end)
	end
end)

-- ==================================================
-- Aim / FOV / Team Check / Wall Check / Silent Aim
-- ==================================================
local AimMap = {
	["หัว"] = { "Head" },
	["คอ"] = { "Neck", "UpperTorso", "Head", "Torso", "HumanoidRootPart" },
	["ตัว"] = { "UpperTorso", "Torso", "LowerTorso", "HumanoidRootPart" },
	["ขา"] = { "LeftLowerLeg", "Left Leg", "LeftFoot", "RightLowerLeg", "Right Leg", "HumanoidRootPart" },
}

local drawingOk = pcall(function() return type(Drawing) == "table" and type(Drawing.new) == "function" end)
local fovCircle
if drawingOk then
	pcall(function()
		fovCircle = Drawing.new("Circle")
		fovCircle.Thickness = 1.5
		fovCircle.NumSides = 64
		fovCircle.Filled = false
		fovCircle.Color = Color3.fromRGB(190, 145, 255)
		fovCircle.Visible = false
	end)
end

local function isSameTeam(player)
	if not S.TeamCheck then return false end
	return LocalPlayer.Team ~= nil and player.Team == LocalPlayer.Team
end

local function isVisibleWall(origin, targetPart, ignoreModel)
	if not S.WallCheck then return true end
	if not isFiniteVec3(origin) or not targetPart or not targetPart.Parent then return false end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local filters = {}
	if LocalPlayer.Character then table.insert(filters, LocalPlayer.Character) end
	if ignoreModel then table.insert(filters, ignoreModel) end
	params.FilterDescendantsInstances = filters

	local dir = targetPart.Position - origin
	if not isFiniteVec3(dir) or dir.Magnitude < 0.01 then return false end
	local ok, res = pcall(function()
		return workspace:Raycast(origin, dir, params)
	end)
	if not ok then return false end
	if not res then return true end
	return res.Instance:IsDescendantOf(targetPart.Parent)
end

local function getAimTarget()
	Camera = workspace.CurrentCamera or Camera
	if not Camera then return nil end

	local vp = Camera.ViewportSize
	local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
	local bestPart, bestDist = nil, math.huge

	for _, p in ipairs(Players:GetPlayers()) do
		if p == LocalPlayer or S.HiddenPlayers[p.Name] or isSameTeam(p) then continue end
		local c = p.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 then
			local part
			for _, n in ipairs(AimMap[S.AimPart] or { "Head" }) do
				local f = c:FindFirstChild(n)
				if f and f:IsA("BasePart") then part = f break end
			end
			part = part or c:FindFirstChild("HumanoidRootPart")
			if part and isFiniteVec3(part.Position) then
				local offset = (S.AimPart == "คอ" and (part.Name == "Torso" or part.Name == "HumanoidRootPart"))
					and Vector3.new(0, 1.15, 0) or Vector3.zero
				local worldPos = part.Position + offset
				local scr, onScr = Camera:WorldToViewportPoint(worldPos)
				if onScr and scr.Z > 0 then
					local screenDist = (Vector2.new(scr.X, scr.Y) - center).Magnitude
					if (not S.FovOn or screenDist <= S.FovRadius) and screenDist < bestDist then
						if isVisibleWall(Camera.CFrame.Position, part, c) then
							bestDist = screenDist
							bestPart = part
						end
					end
				end
			end
		end
	end
	return bestPart
end

local cachedAimPart = nil
task.spawn(function()
	while true do
		task.wait(0.08)
		if S.AimOn or S.SilentOn then
			local ok, res = pcall(getAimTarget)
			cachedAimPart = (ok and res and res.Parent) and res or nil
		else
			cachedAimPart = nil
		end
	end
end)

pcall(function()
	local canHook = type(hookmetamethod) == "function"
		and type(getnamecallmethod) == "function"
		and type(checkcaller) == "function"
	if not canHook then return end

	local inSilentHook = false
	local oldNamecall
	oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
		if S.SilentOn and not inSilentHook then
			local okCaller, isCaller = pcall(checkcaller)
			if okCaller and not isCaller then
				local targetPart = cachedAimPart
				if targetPart and targetPart.Parent and isFiniteVec3(targetPart.Position) then
					local method = getnamecallmethod()
					if method == "Raycast" and self == workspace then
						local args = { ... }
						if isFiniteVec3(args[1]) then
							local delta = targetPart.Position - args[1]
							if isFiniteVec3(delta) and delta.Magnitude > 0.001 then
								inSilentHook = true
								args[2] = delta.Unit * 500
								local ret = { oldNamecall(self, table.unpack(args)) }
								inSilentHook = false
								return table.unpack(ret)
							end
						end
					elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" then
						local args = { ... }
						if typeof(args[1]) == "Ray" and isFiniteVec3(args[1].Origin) then
							local orig = args[1].Origin
							local delta = targetPart.Position - orig
							if isFiniteVec3(delta) and delta.Magnitude > 0.001 then
								inSilentHook = true
								args[1] = Ray.new(orig, delta.Unit * 500)
								local ret = { oldNamecall(self, table.unpack(args)) }
								inSilentHook = false
								return table.unpack(ret)
							end
						end
					end
				end
			end
		end
		return oldNamecall(self, ...)
	end)
end)

-- ==================================================
-- ฟันรัว (Rapid Slash), ยิงรัวใหม่ (New Rapid Fire) & Auto Kill Boss/Bot
-- ==================================================
local function isMeleeTool(tool)
	if not tool or not tool:IsA("Tool") then return false end
	local n = string.lower(tool.Name)
	if n:find("sword") or n:find("blade") or n:find("katana") or n:find("knife") or n:find("axe") or n:find("melee") or n:find("slash") then
		return true
	end
	return tool:FindFirstChild("Handle") ~= nil and not n:find("gun") and not n:find("rifle") and not n:find("pistol")
end

task.spawn(function()
	while true do
		task.wait(math.max(0.03, S.SlashDelay))
		if S.RapidSlash then
			local char = LocalPlayer.Character
			local tool = char and char:FindFirstChildOfClass("Tool")
			if tool and isMeleeTool(tool) then
				pcall(function() tool:Activate() end)
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(math.max(0.02, S.NewRapidDelay))
		if S.NewRapidFire then
			local char = LocalPlayer.Character
			local tool = char and char:FindFirstChildOfClass("Tool")
			if tool and not isMeleeTool(tool) then
				pcall(function() tool:Activate() end)
				if type(mouse1click) == "function" then
					pcall(mouse1click)
				end
			end
		end
	end
end)

local function findBotOrBoss()
	local root = getRoot()
	if not root then return nil end
	local best, bestDist = nil, math.huge

	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("Model") and obj ~= LocalPlayer.Character then
			local hum = obj:FindFirstChildOfClass("Humanoid")
			local hrp = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Torso") or obj:FindFirstChild("UpperTorso")
			if hum and hrp and hum.Health > 0 and Players:GetPlayerFromCharacter(obj) == nil then
				local n = string.lower(obj.Name)
				local isCandidate = n:find("boss") or n:find("bot") or n:find("npc") or n:find("enemy") or n:find("dummy") or hum.MaxHealth >= 150
				if isCandidate then
					local d = (hrp.Position - root.Position).Magnitude
					if d < bestDist then
						bestDist = d
						best = { model = obj, hum = hum, hrp = hrp }
					end
				end
			end
		end
	end
	return best
end

local autoBotBusy = false
task.spawn(function()
	while true do
		task.wait(S.AutoKillBot and 0.35 or 0.6)
		if S.AutoKillBot and not autoBotBusy then
			local hum = getHum()
			local root = getRoot()
			if hum and hum.Health > 0 and root then
				local target = findBotOrBoss()
				if target and target.hrp and target.hum and target.hum.Health > 0 then
					autoBotBusy = true
					pcall(function()
						local safePos = target.hrp.Position + Vector3.new(0, 6, 0)
						root.AssemblyLinearVelocity = Vector3.zero
						root.CFrame = CFrame.lookAt(safePos, target.hrp.Position)
						target.hum.Health = 0
					end)
					task.wait(0.15)
					autoBotBusy = false
				end
			end
		end
	end
end)

-- ==================================================
-- Client Hide Player & Invisible (ไม่ฆ่าตัวละครตัวเอง)
-- ==================================================
local function setPlayerHidden(player, hide)
	if not player or player == LocalPlayer then return end
	S.HiddenPlayers[player.Name] = hide or nil
	local c = player.Character
	if c then
		for _, d in ipairs(c:GetDescendants()) do
			if d:IsA("BasePart") or d:IsA("Decal") then
				pcall(function()
					d.LocalTransparencyModifier = hide and 1 or 0
					if d:IsA("BasePart") then
						d.CanCollide = not hide
					end
				end)
			end
		end
	end
end

local function setInvis(char, on)
	if not char then return end
	local a = on and 1 or 0
	for _, o in ipairs(char:GetDescendants()) do
		if (o:IsA("BasePart") and o.Name ~= "HumanoidRootPart") or o:IsA("Decal") then
			pcall(function()
				o.LocalTransparencyModifier = a
				o.Transparency = a
			end)
		end
	end
end

LocalPlayer.CharacterAdded:Connect(function(c)
	table.clear(noclipSaved)
	noclipActive = false
	if S.Noclip then task.defer(setNoclip, c, true) end
	if S.Invis then task.defer(setInvis, c, true) end
end)

-- ==================================================
-- ESP (Drawing)
-- ==================================================
local ESP = {}
local function newLine(t, c)
	if not drawingOk then return nil end
	local l = Drawing.new("Line")
	l.Thickness, l.Color, l.Visible = t, c, false
	return l
end

local function addESP(p)
	if not drawingOk or p == LocalPlayer or ESP[p] then return end
	local txt = Drawing.new("Text")
	txt.Size, txt.Center, txt.Outline, txt.Color, txt.Visible = 14, true, true, Color3.new(1, 1, 1), false
	ESP[p] = {
		newLine(1.5, S.ESP.Color),
		newLine(1.5, S.ESP.Color),
		newLine(1.5, S.ESP.Color),
		newLine(1.5, S.ESP.Color),
		newLine(3, Color3.fromRGB(25, 25, 25)),
		newLine(3, Color3.fromRGB(80, 255, 120)),
		txt,
	}
end

local function setESPVis(o, v)
	if not o then return end
	for _, d in ipairs(o) do
		if d then d.Visible = v end
	end
end

local function delESP(p)
	local o = ESP[p]
	if not o then return end
	for _, d in ipairs(o) do
		if d and d.Remove then pcall(function() d:Remove() end) end
	end
	ESP[p] = nil
end

for _, p in ipairs(Players:GetPlayers()) do addESP(p) end
Players.PlayerAdded:Connect(addESP)
Players.PlayerRemoving:Connect(delESP)

-- ==================================================
-- Main Loop
-- ==================================================
local lastEspStep = 0
RunService.RenderStepped:Connect(function()
	Camera = workspace.CurrentCamera or Camera
	local h, r = getHum(), getRoot()

	if h then
		if S.SpdOn then h.WalkSpeed = S.Spd end
		if S.JmpOn then h.UseJumpPower, h.JumpPower = true, S.Jmp end
	end

	if S.FlyOn and r then
		local v = S.FlyV
			+ (UIS:IsKeyDown(Enum.KeyCode.Space) and 1 or 0)
			- (UIS:IsKeyDown(Enum.KeyCode.LeftControl) and 1 or 0)
		r.AssemblyLinearVelocity = ((h and h.MoveDirection or Vector3.zero) * S.FlySpd) + Vector3.new(0, v * S.FlySpd, 0)
		if h then h.PlatformStand = true end
	elseif h and h.PlatformStand then
		h.PlatformStand = false
	end

	if fovCircle and Camera then
		local vp = Camera.ViewportSize
		fovCircle.Position = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
		fovCircle.Radius = S.FovRadius
		fovCircle.Visible = S.FovOn and (S.AimOn or S.SilentOn)
	end

	if S.AimOn and Camera then
		local targetPart = cachedAimPart
		if targetPart and targetPart.Parent and isFiniteVec3(targetPart.Position) then
			local offset = (S.AimPart == "คอ" and (targetPart.Name == "Torso" or targetPart.Name == "HumanoidRootPart"))
				and Vector3.new(0, 1.15, 0) or Vector3.zero
			local aimPos = targetPart.Position + offset
			local camPos = Camera.CFrame.Position
			if (aimPos - camPos).Magnitude > 0.05 then
				Camera.CFrame = CFrame.lookAt(camPos, aimPos)
			end
		end
	end

	if not drawingOk or not Camera then return end

	if AntiLag.Enabled then
		local now = os.clock()
		if now - lastEspStep < 0.033 then return end
		lastEspStep = now
	end

	local vp = Camera.ViewportSize
	for p, o in pairs(ESP) do
		local c = p.Character
		local ph = c and c:FindFirstChildOfClass("Humanoid")
		local pr = c and c:FindFirstChild("HumanoidRootPart")
		local sameTeam = S.ESP.Team and LocalPlayer.Team ~= nil and p.Team == LocalPlayer.Team

		if not S.ESP.On or S.HiddenPlayers[p.Name] or sameTeam or not ph or ph.Health <= 0 or not pr then
			setESPVis(o, false)
		else
			local rp, onScr = Camera:WorldToViewportPoint(pr.Position)
			if not onScr or rp.Z <= 0 then
				setESPVis(o, false)
			else
				local hd = c:FindFirstChild("Head")
				local headPos = hd and (hd.Position + Vector3.new(0, hd.Size.Y * 0.65, 0)) or (pr.Position + Vector3.new(0, 2.4, 0))
				local footOffset = (ph.HipHeight > 0 and ph.HipHeight or 2.2) + 0.8
				local footPos = pr.Position - Vector3.new(0, footOffset, 0)

				local topScr, topOk = Camera:WorldToViewportPoint(headPos)
				local botScr, botOk = Camera:WorldToViewportPoint(footPos)
				if not topOk and not botOk then
					setESPVis(o, false)
					continue
				end

				local t = math.clamp(topScr.Y, 0, vp.Y)
				local b = math.clamp(botScr.Y, 0, vp.Y)
				local hei = math.max(14, b - t)
				local wid = math.clamp(hei * 0.55, 8, 260)
				local cx = rp.X
				local l, rX = cx - wid * 0.5, cx + wid * 0.5
				local col = (p.Team and p.Team.TeamColor.Color) or S.ESP.Color

				for i = 1, 4 do
					if o[i] then o[i].Visible, o[i].Color = S.ESP.Box, col end
				end
				if S.ESP.Box and o[1] then
					o[1].From, o[1].To = Vector2.new(l, t), Vector2.new(rX, t)
					o[2].From, o[2].To = Vector2.new(l, b), Vector2.new(rX, b)
					o[3].From, o[3].To = Vector2.new(l, t), Vector2.new(l, b)
					o[4].From, o[4].To = Vector2.new(rX, t), Vector2.new(rX, b)
				end

				local showHp = S.ESP.Hp and ph.MaxHealth > 0
				if o[5] then o[5].Visible = showHp end
				if o[6] then o[6].Visible = showHp end
				if showHp and o[5] and o[6] then
					local ratio = math.clamp(ph.Health / ph.MaxHealth, 0, 1)
					local bx = l - 7
					o[5].From, o[5].To = Vector2.new(bx, t), Vector2.new(bx, b)
					o[6].From, o[6].To = Vector2.new(bx, b - (hei * ratio)), Vector2.new(bx, b)
					o[6].Color = Color3.fromRGB(255 * (1 - ratio), 255 * ratio, 60)
				end

				if o[7] then
					o[7].Visible = S.ESP.Name
					if S.ESP.Name then
						o[7].Text = p.DisplayName ~= "" and p.DisplayName or p.Name
						o[7].Position = Vector2.new(cx, math.max(12, t - 16))
						o[7].Color = col
					end
				end
			end
		end
	end
end)

-- ==================================================
-- DEMON UI
-- ==================================================
local Win = Library:CreateWindow({
	Title = CREDIT_TITLE, Subtitle = CREDIT_AUTHOR, SubtitleColor = Color3.fromRGB(190, 145, 255),
	Logo = DEMON_LOGO_ASSET, LogoSize = 34, SphereText = true, SphereWords = "D",
	SphereImage = DEMON_LOGO_ASSET, SphereIconSize = 40,
	UITheme = "Default", PanelTheme = "Default", PanelSync = true, FpsPosition = "TopRight",
})
pcall(function()
	Win:AddCredit(CREDIT_TITLE, CREDIT_AUTHOR .. " | " .. CREDIT_URL)
end)

local function sec(tab, act, pg, sc)
	return Win:CreateTab(tab, act, false):CreatePage(pg):CreateSection(sc)
end

local Move = sec("Main", true, "Move", "Movement")
Move:AddToggle("Spd", false, function(v)
	S.SpdOn = v
	local h = getHum()
	if h and not v then h.WalkSpeed = 16 end
end, { Title = "Speed", Desc = "เปิด/ปิดการวิ่งเร็ว" })
Move:AddSlider("SpdV", 1, 500, 16, function(v) S.Spd = v end, { Title = "Speed (1-500)", Desc = "สไลด์เพื่อเพิ่มความเร็ว" })

Move:AddToggle("Jmp", false, function(v)
	S.JmpOn = v
	local h = getHum()
	if h and not v then h.JumpPower = 50 end
end, { Title = "Jump", Desc = "เปิด/ปิดการกระโดดสูง" })
Move:AddSlider("JmpV", 1, 500, 50, function(v) S.Jmp = v end, { Title = "Jump (1-500)", Desc = "สไลด์เพื่อเพิ่มความสูง" })

Move:AddToggle("InfJump", false, function(v)
	S.InfJump = v
	notify("Jump", v and "เปิดโดดกลางอากาศแล้ว" or "ปิดโดดกลางอากาศแล้ว")
end, { Title = "Mid-Air Jump", Desc = "กดกระโดดซ้ำกลางอากาศได้ไม่จำกัด" })

Move:AddToggle("Noclip", false, function(v)
	S.Noclip = v
	setNoclip(LocalPlayer.Character, v)
	notify("Noclip", v and "เปิดโหมดเดินทะลุกำแพงแล้ว" or "ปิดโหมดเดินทะลุกำแพงแล้ว")
end, { Title = "Noclip", Desc = "เดินทะลุกำแพงและสิ่งกีดขวาง" })

Move:AddToggle("Fly", false, function(v)
	S.FlyOn = v
	setFlyGui(v)
end, { Title = "Fly", Desc = "เปิดโหมดบินพร้อมปุ่ม UP/DOWN" })
Move:AddSlider("FlyV", 1, 500, 60, function(v) S.FlySpd = v end, { Title = "Fly Speed", Desc = "สไลด์เพื่อปรับความเร็วบิน" })

Move:AddButton("SaveSpot", function()
	local r = getRoot()
	if r then
		S.SavedSpot = r.CFrame
		notify("Checkpoint", "บันทึกจุดวาร์ปแล้ว")
	end
end, { Title = "Save TP Spot", Desc = "บันทึกตำแหน่งปัจจุบันไว้เป็นจุดวาร์ป" })

Move:AddButton("TpSpot", function()
	local r = getRoot()
	if r and S.SavedSpot then
		r.CFrame = S.SavedSpot
		notify("Checkpoint", "วาร์ปไปจุดที่บันทึกไว้แล้ว")
	else
		notify("Checkpoint", "ยังไม่ได้บันทึกจุดวาร์ป")
	end
end, { Title = "TP Saved Spot", Desc = "วาร์ปกลับไปยังจุดที่บันทึกไว้" })

Move:AddToggle("Invis", false, function(v)
	S.Invis = v
	setInvis(LocalPlayer.Character, v)
	notify("Invisible", v and "เปิดโหมดหายตัวแล้ว" or "ปิดโหมดหายตัวแล้ว")
end, { Title = "Invisible", Desc = "ทำให้ตัวละครโปร่งใสโดยไม่รีเซ็ตตัวละคร" })

local Combat = sec("Combat", false, "Actions", "Aim, Slash & TP")
local function playerNames()
	local t = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then table.insert(t, p.Name) end
	end
	table.sort(t)
	return t
end

local TpDrop = Combat:AddDropdown("Tp", playerNames(), false, function(n) S.TpTarget = n end, { Title = "Select Player", Desc = "เลือกผู้เล่นที่ต้องการวาร์ปหรือซ่อน" })
local function refreshTp(gone)
	local t = playerNames()
	if (gone and S.TpTarget == gone) or (S.TpTarget and not table.find(t, S.TpTarget)) then S.TpTarget = nil end
	if TpDrop then
		pcall(function()
			if TpDrop.Refresh then TpDrop:Refresh(t, true)
			elseif TpDrop.SetOptions then TpDrop:SetOptions(t)
			elseif TpDrop.Update then TpDrop:Update(t) end
		end)
	end
end
Players.PlayerAdded:Connect(function() task.defer(refreshTp) end)
Players.PlayerRemoving:Connect(function(p) refreshTp(p.Name) end)

Combat:AddButton("TP", function()
	local r = getRoot()
	local targetPlayer = S.TpTarget and Players:FindFirstChild(S.TpTarget)
	local tr = targetPlayer and targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
	if r and tr then
		r.CFrame = tr.CFrame * CFrame.new(0, 0, -3)
	else
		notify("TP", "ไม่พบผู้เล่น")
	end
end, { Title = "Teleport", Desc = "วาร์ปไปด้านหลังผู้เล่นที่เลือก" })

Combat:AddButton("HidePlayer", function()
	local targetPlayer = S.TpTarget and Players:FindFirstChild(S.TpTarget)
	if targetPlayer then
		local nowHidden = not S.HiddenPlayers[targetPlayer.Name]
		setPlayerHidden(targetPlayer, nowHidden)
		notify("Kick/Hide", nowHidden and ("ซ่อน " .. targetPlayer.Name .. " ในเครื่องแล้ว") or ("คืนค่า " .. targetPlayer.Name .. " แล้ว"))
	else
		notify("Kick/Hide", "เตะคนอื่นจากเซิฟจริงไม่ได้ เลือกผู้เล่นเพื่อซ่อนในเครื่องแทน")
	end
end, { Title = "Hide Selected (Client)", Desc = "เตะคนอื่นจริงไม่ได้ จึงซ่อนผู้เล่นที่เลือกในเครื่องแทน" })

Combat:AddButton("LeaveServer", function()
	pcall(function() LocalPlayer:Kick("ออกจากเซิร์ฟเวอร์โดย Demon UI") end)
end, { Title = "Leave Server", Desc = "ออกจากเซิร์ฟเวอร์ของตัวเองทันที" })

Combat:AddToggle("Aim", false, function(v) S.AimOn = v end, { Title = "Aim Lock", Desc = "ล็อกกล้องหันหาเป้าหมายในวง FOV" })
Combat:AddToggle("Silent", false, function(v) S.SilentOn = v end, { Title = "Silent Aim", Desc = "เบี่ยงทิศทางกระสุน/เรย์หาเป้าหมายโดยไม่ขยับกล้อง" })
Combat:AddToggle("FovOn", true, function(v) S.FovOn = v end, { Title = "FOV Circle", Desc = "เปิด/ปิดวงล็อค FOV บนหน้าจอ" })
Combat:AddSlider("FovR", 30, 400, 120, function(v) S.FovRadius = v end, { Title = "FOV Size", Desc = "สไลด์เพื่อปรับขนาดวงล็อค FOV" })
Combat:AddDropdown("Part", { "หัว", "คอ", "ตัว", "ขา" }, false, function(v) S.AimPart = v end, {
	Title = "Lock Part", Desc = "เลือกตำแหน่งที่จะล็อก (หัว/คอ/ตัว/ขา)", DefaultEnabled = true, DefaultOptions = { "หัว" },
})
Combat:AddToggle("TeamChk", true, function(v) S.TeamCheck = v end, { Title = "Team Check", Desc = "ไม่ล็อกผู้เล่นทีมเดียวกัน" })
Combat:AddToggle("WallChk", true, function(v) S.WallCheck = v end, { Title = "Wall Check", Desc = "ไม่ล็อกเป้าหมายที่อยู่หลังกำแพง" })
Combat:AddToggle("RapidSlash", false, function(v) S.RapidSlash = v end, { Title = "Rapid Slash", Desc = "ฟันรัวอัตโนมัติเมื่อถืออาวุธระยะประชิด" })
Combat:AddToggle("NewRapid", false, function(v) S.NewRapidFire = v end, { Title = "New Rapid Fire", Desc = "ยิงรัวแบบใหม่เมื่อถือปืนหรืออาวุธยิง" })
Combat:AddToggle("AutoBot", false, function(v) S.AutoKillBot = v end, { Title = "Auto Kill Boss/Bot", Desc = "วาร์ปและจัดการบอส/บอทในแมพอัตโนมัติ" })

local Vis = sec("Visuals", false, "ESP", "Settings")
Vis:AddToggle("ESP", false, function(v) S.ESP.On = v end, { Title = "Enable ESP", Desc = "เปิด/ปิดการมองเห็นผู้เล่นผ่านกำแพง" })
Vis:AddToggle("Team", true, function(v) S.ESP.Team = v end, { Title = "Team Check", Desc = "ไม่แสดง ESP ของผู้เล่นทีมเดียวกัน" })
Vis:AddToggle("Box", true, function(v) S.ESP.Box = v end, { Title = "Box", Desc = "แสดงกรอบสี่เหลี่ยมรอบตัวผู้เล่น" })
Vis:AddToggle("Hp", true, function(v) S.ESP.Hp = v end, { Title = "Health", Desc = "แสดงแถบเลือดด้านข้างผู้เล่น" })
Vis:AddToggle("Name", true, function(v) S.ESP.Name = v end, { Title = "Name", Desc = "แสดงชื่อผู้เล่นเหนือกรอบ" })
Vis:AddToggle("AntiLag", false, function(v)
	setAntiLag(v)
	notify("Anti-Lag", v and "เปิดโหมดลดแลคแล้ว" or "คืนค่ากราฟิกเดิมแล้ว")
end, { Title = "FPS Boost (Anti-Lag)", Desc = "ลดเงา เอฟเฟกต์ และคุณภาพกราฟิกเพื่อเพิ่ม FPS" })

-- ==================================================
-- เปิด/ปิดเมนูทันที, ลากขยับ, ปรับขนาดได้จริง, ปุ่มคำอธิบาย & เครดิต
-- ==================================================
local function setupWindowControls(win, toggleKey)
	local CoreGui = game:GetService("CoreGui")
	local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
	local UI_SCALE = 0.8

	local labelMap = {
		Spd = "Speed", SpdV = "Speed (1-500)", Jmp = "Jump", JmpV = "Jump (1-500)",
		InfJump = "Mid-Air Jump", Noclip = "Noclip",
		Fly = "Fly", FlyV = "Fly Speed", SaveSpot = "Save TP Spot", TpSpot = "TP Saved Spot",
		Invis = "Invisible", Tp = "Select Player", HidePlayer = "Hide Selected (Client)",
		LeaveServer = "Leave Server", Aim = "Aim Lock", Silent = "Silent Aim",
		FovOn = "FOV Circle", FovR = "FOV Size", Part = "Lock Part",
		TeamChk = "Team Check", WallChk = "Wall Check", RapidSlash = "Rapid Slash",
		NewRapid = "New Rapid Fire", AutoBot = "Auto Kill Boss/Bot",
		ESP = "Enable ESP", Team = "Team Check", Box = "Box ESP",
		Hp = "Health Bar", Name = "Player Name", AntiLag = "FPS Boost (Anti-Lag)",
	}

	local descMap = {
		["Speed"] = "เปิด/ปิดการวิ่งเร็ว",
		["Speed (1-500)"] = "สไลด์เพื่อเพิ่มความเร็ว",
		["Jump"] = "เปิด/ปิดการกระโดดสูง",
		["Jump (1-500)"] = "สไลด์เพื่อเพิ่มความสูง",
		["Mid-Air Jump"] = "กดกระโดดซ้ำกลางอากาศได้ไม่จำกัด",
		["Noclip"] = "เดินทะลุกำแพงและสิ่งกีดขวาง",
		["Fly"] = "เปิดโหมดบินพร้อมปุ่ม UP/DOWN",
		["Fly Speed"] = "สไลด์เพื่อปรับความเร็วบิน",
		["Save TP Spot"] = "บันทึกตำแหน่งปัจจุบันไว้เป็นจุดวาร์ป",
		["TP Saved Spot"] = "วาร์ปกลับไปยังจุดที่บันทึกไว้",
		["Invisible"] = "ทำให้ตัวละครโปร่งใสโดยไม่รีเซ็ตตัวละคร",
		["Select Player"] = "เลือกผู้เล่นที่ต้องการวาร์ปหรือซ่อน",
		["Teleport"] = "วาร์ปไปด้านหลังผู้เล่นที่เลือก",
		["Hide Selected (Client)"] = "เตะคนอื่นจริงไม่ได้ จึงซ่อนผู้เล่นที่เลือกในเครื่องแทน",
		["Leave Server"] = "ออกจากเซิร์ฟเวอร์ของตัวเองทันที",
		["Aim Lock"] = "ล็อกกล้องหันหาเป้าหมายในวง FOV",
		["Silent Aim"] = "เบี่ยงทิศทางกระสุน/เรย์หาเป้าหมายโดยไม่ขยับกล้อง",
		["FOV Circle"] = "เปิด/ปิดวงล็อค FOV บนหน้าจอ",
		["FOV Size"] = "สไลด์เพื่อปรับขนาดวงล็อค FOV",
		["Lock Part"] = "เลือกตำแหน่งที่จะล็อก (หัว/คอ/ตัว/ขา)",
		["Team Check"] = "ไม่ล็อกผู้เล่นทีมเดียวกัน",
		["Wall Check"] = "ไม่ล็อกเป้าหมายที่อยู่หลังกำแพง",
		["Rapid Slash"] = "ฟันรัวอัตโนมัติเมื่อถืออาวุธระยะประชิด",
		["New Rapid Fire"] = "ยิงรัวแบบใหม่เมื่อถือปืนหรืออาวุธยิง",
		["Auto Kill Boss/Bot"] = "วาร์ปและจัดการบอส/บอทในแมพอัตโนมัติ",
		["Enable ESP"] = "เปิด/ปิดการมองเห็นผู้เล่นผ่านกำแพง",
		["Box"] = "แสดงกรอบสี่เหลี่ยมรอบตัวผู้เล่น",
		["Health"] = "แสดงแถบเลือดด้านข้างผู้เล่น",
		["Name"] = "แสดงชื่อผู้เล่นเหนือกรอบ",
		["FPS Boost (Anti-Lag)"] = "ลดเงา เอฟเฟกต์ และคุณภาพกราฟิกเพื่อเพิ่ม FPS",
	}

	local infoPopupGui = Instance.new("ScreenGui")
	infoPopupGui.Name = "DemonInfoPopup"
	infoPopupGui.ResetOnSpawn = false
	infoPopupGui.DisplayOrder = 999
	infoPopupGui.Parent = getGuiParent()

	local infoCard = Instance.new("Frame")
	infoCard.Size = UDim2.fromOffset(300, 88)
	infoCard.Position = UDim2.new(0.5, -150, 0.14, 0)
	infoCard.BackgroundColor3 = Color3.fromRGB(28, 24, 42)
	infoCard.BorderSizePixel = 0
	infoCard.Visible = false
	infoCard.Parent = infoPopupGui
	Instance.new("UICorner", infoCard).CornerRadius = UDim.new(0, 10)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(190, 145, 255)
	stroke.Thickness = 1.2
	stroke.Parent = infoCard

	local infoTitle = Instance.new("TextLabel")
	infoTitle.Size = UDim2.new(1, -44, 0, 24)
	infoTitle.Position = UDim2.fromOffset(12, 6)
	infoTitle.BackgroundTransparency = 1
	infoTitle.Font = Enum.Font.GothamBold
	infoTitle.TextSize = 13
	infoTitle.TextXAlignment = Enum.TextXAlignment.Left
	infoTitle.TextColor3 = Color3.fromRGB(190, 145, 255)
	infoTitle.Parent = infoCard

	local infoBody = Instance.new("TextLabel")
	infoBody.Size = UDim2.new(1, -24, 0, 46)
	infoBody.Position = UDim2.fromOffset(12, 32)
	infoBody.BackgroundTransparency = 1
	infoBody.Font = Enum.Font.Gotham
	infoBody.TextSize = 12
	infoBody.TextWrapped = true
	infoBody.TextXAlignment = Enum.TextXAlignment.Left
	infoBody.TextYAlignment = Enum.TextYAlignment.Top
	infoBody.TextColor3 = Color3.new(1, 1, 1)
	infoBody.Parent = infoCard

	local closeInfo = Instance.new("TextButton")
	closeInfo.Size = UDim2.fromOffset(24, 24)
	closeInfo.Position = UDim2.new(1, -30, 0, 6)
	closeInfo.BackgroundColor3 = Color3.fromRGB(48, 40, 72)
	closeInfo.Font = Enum.Font.GothamBold
	closeInfo.TextSize = 12
	closeInfo.Text = "X"
	closeInfo.TextColor3 = Color3.new(1, 1, 1)
	closeInfo.Parent = infoCard
	Instance.new("UICorner", closeInfo).CornerRadius = UDim.new(0, 6)
	closeInfo.MouseButton1Click:Connect(function() infoCard.Visible = false end)

	local activeInfoKey
	local function showInfo(title, desc)
		local key = title .. "|" .. desc
		if infoCard.Visible and activeInfoKey == key then
			infoCard.Visible = false
			activeInfoKey = nil
			return
		end
		activeInfoKey = key
		infoTitle.Text = "คำอธิบาย: " .. title
		infoBody.Text = desc
		infoCard.Visible = true
	end

	local function findMainFrame()
		for _, root in ipairs({ (gethui and gethui()) or nil, CoreGui, PlayerGui }) do
			if root then
				for _, gui in ipairs(root:GetChildren()) do
					if gui:IsA("ScreenGui")
						and gui.Name ~= "DemonFly"
						and gui.Name ~= "DemonToggleGui"
						and gui.Name ~= "DemonInfoPopup" then
						for _, d in ipairs(gui:GetDescendants()) do
							if d:IsA("TextLabel") then
								local u = string.upper(d.Text)
								if string.find(u, "KITTY UI") or string.find(u, "DEMON UI") or string.find(u, "DEMON-X UI") or string.find(u, "ZYRON") then
									local f = d:FindFirstAncestorOfClass("Frame")
									while f and f.Parent and f.Parent:IsA("Frame") do f = f.Parent end
									if f then return gui, f end
								end
							end
						end
					end
				end
			end
		end
	end

	local hookedButtons = setmetatable({}, { __mode = "k" })
	local hookedInfoRows = setmetatable({}, { __mode = "k" })
	local hookedWinControls = setmetatable({}, { __mode = "k" })
	local manualResizing = false

	local function attachHelpButtons(rootFrame)
		for _, obj in ipairs(rootFrame:GetDescendants()) do
			if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and obj.Name ~= "DemonInfoBtn" then
				local txt = obj.Text or ""
				local desc = descMap[txt]
				if desc then
					local row = obj.Parent
					if row and row:IsA("GuiObject") and not hookedInfoRows[row] and not row:FindFirstChild("DemonInfoBtn") then
						hookedInfoRows[row] = true
						local hasLayout = row:FindFirstChildOfClass("UIListLayout") ~= nil
						local helpBtn = Instance.new("TextButton")
						helpBtn.Name = "DemonInfoBtn"
						helpBtn.AutomaticSize = Enum.AutomaticSize.X
						helpBtn.Size = UDim2.fromOffset(0, 20)
						helpBtn.BackgroundColor3 = Color3.fromRGB(58, 44, 92)
						helpBtn.Font = Enum.Font.GothamBold
						helpBtn.TextSize = 10
						helpBtn.Text = "คำอธิบาย"
						helpBtn.TextColor3 = Color3.fromRGB(220, 195, 255)
						helpBtn.ZIndex = (obj.ZIndex or 1) + 5
						helpBtn.Parent = row

						local pad = Instance.new("UIPadding")
						pad.PaddingLeft = UDim.new(0, 6)
						pad.PaddingRight = UDim.new(0, 6)
						pad.Parent = helpBtn
						Instance.new("UICorner", helpBtn).CornerRadius = UDim.new(0, 6)

						if hasLayout then
							helpBtn.LayoutOrder = (obj.LayoutOrder or 1) + 1
						else
							pcall(function()
								obj.TextTruncate = Enum.TextTruncate.AtEnd
								if obj.Size.X.Scale >= 0.95 then
									obj.Size = UDim2.new(obj.Size.X.Scale, -72, obj.Size.Y.Scale, obj.Size.Y.Offset)
								end
							end)
							helpBtn.AnchorPoint = Vector2.new(1, 0.5)
							helpBtn.Position = UDim2.new(1, -6, 0.5, 0)
						end

						helpBtn.MouseButton1Click:Connect(function()
							showInfo(txt, desc)
						end)
					end
				end
			end
		end
	end

	local function patchCreditsAndLabels(rootFrame, tBtn)
		if tBtn then
			tBtn.Text = "DEMON UI"
			tBtn.Size = UDim2.fromOffset(92, 32)
		end

		for _, obj in ipairs(rootFrame:GetDescendants()) do
			if obj:IsA("TextLabel") or obj:IsA("TextButton") then
				local txt = obj.Text or ""
				local lower = string.lower(txt)

				if string.find(lower, "zyron%-x") or string.find(lower, "zyronx") or string.find(lower, "zyron") then
					txt = string.gsub(txt, "[Zz][Yy][Rr][Oo][Nn]%-[Xx]", "Demon")
					txt = string.gsub(txt, "[Zz][Yy][Rr][Oo][Nn][Xx]", "Demon")
					txt = string.gsub(txt, "[Zz][Yy][Rr][Oo][Nn]", "Demon")
				end
				if string.find(lower, "made by hypol%-x") or string.find(lower, "hypol%-x") then
					txt = string.gsub(txt, "[Mm][Aa][Dd][Ee]%s+[Bb][Yy]%s+[Hh][Yy][Pp][Oo][Ll]%-[Xx]", CREDIT_AUTHOR)
					txt = string.gsub(txt, "[Hh][Yy][Pp][Oo][Ll]%-[Xx]", "Thailand")
				end
				if string.find(lower, "made by hyron%-x") or string.find(lower, "hyron%-x") then
					txt = string.gsub(txt, "[Mm][Aa][Dd][Ee]%s+[Bb][Yy]%s+[Hh][Yy][Rr][Oo][Nn]%-[Xx]", CREDIT_AUTHOR)
					txt = string.gsub(txt, "[Hh][Yy][Rr][Oo][Nn]%-[Xx]", "Thailand")
				end
				if string.find(lower, "kitty ui", 1, true) then
					txt = string.gsub(txt, "[Kk][Ii][Tt][Tt][Yy] [Uu][Ii]", CREDIT_TITLE)
				end
				if string.find(lower, "youtube.com/@hypol", 1, true) or string.find(lower, "@hypol", 1, true) then
					txt = CREDIT_SHORT
				end
				if labelMap[txt] then
					txt = labelMap[txt]
				end
				obj.Text = txt

				if obj.Name ~= "ResizeHandle" and obj.Name ~= "DemonInfoBtn" then
					pcall(function() obj.TextTruncate = Enum.TextTruncate.None end)
				end

				if obj:IsA("TextButton") and string.upper(txt) == "COPY" and not hookedButtons[obj] then
					hookedButtons[obj] = true
					obj.Activated:Connect(function()
						task.defer(function()
							copyToClipboard(CREDIT_URL)
						end)
					end)
				end
			elseif obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
				local abs = obj.AbsoluteSize
				if abs.X > 0 and abs.X <= 64 and abs.Y > 0 and abs.Y <= 64 then
					pcall(function() obj.Image = DEMON_LOGO_ASSET end)
				end
			end
		end

		attachHelpButtons(rootFrame)
	end

	local function expandContentArea(rootFrame, tBtn)
		if not manualResizing then
			for _, obj in ipairs(rootFrame:GetDescendants()) do
				if obj.Name == "ResizeHandle" or obj.Name == "DemonInfoBtn" then continue end
				if obj:IsA("UIFlexItem") then
					pcall(function()
						obj.FlexMode = Enum.UIFlexMode.Fill
						obj.GrowRatio = 1
					end)
				end
				if obj:IsA("ScrollingFrame") then
					obj.AutomaticCanvasSize = Enum.AutomaticSize.Y
				end
			end
		end
		patchCreditsAndLabels(rootFrame, tBtn)
	end

	task.wait(0.3)
	local targetGui, mainFrame = findMainFrame()
	if not mainFrame then return end

	for _, c in ipairs(mainFrame:GetDescendants()) do
		if c:IsA("UIAspectRatioConstraint") or c:IsA("UISizeConstraint") then
			pcall(function() c:Destroy() end)
		end
	end

	local mainScale = mainFrame:FindFirstChildOfClass("UIScale")
	if not mainScale then
		mainScale = Instance.new("UIScale")
		mainScale.Name = "DemonUiScale"
		mainScale.Parent = mainFrame
	end
	mainScale.Scale = UI_SCALE

	local function stopUiTweens(root)
		if not root then return end
		for _, obj in ipairs(root:GetDescendants()) do
			if obj:IsA("UIScale") and obj ~= mainScale then
				pcall(function() obj.Scale = 1 end)
			end
		end
		if mainScale then pcall(function() mainScale.Scale = UI_SCALE end) end
	end

	local isOpen = true
	local function setMenuState(open)
		isOpen = open
		stopUiTweens(mainFrame)
		if targetGui then pcall(function() targetGui.Enabled = isOpen end) end
		if mainFrame then pcall(function() mainFrame.Visible = isOpen end) end
	end

	local function toggleMenu()
		setMenuState(not isOpen)
	end

	UIS.InputBegan:Connect(function(inp, gp)
		if not gp and inp.KeyCode == (toggleKey or Enum.KeyCode.RightShift) then toggleMenu() end
	end)

	local tGui = Instance.new("ScreenGui")
	tGui.Name = "DemonToggleGui"
	tGui.ResetOnSpawn = false
	tGui.Parent = getGuiParent()

	local tBtn = Instance.new("TextButton")
	tBtn.Size = UDim2.fromOffset(92, 32)
	tBtn.Position = UDim2.new(0, 16, 0.5, -16)
	tBtn.Text = "DEMON UI"
	tBtn.TextSize = 12
	tBtn.Font = Enum.Font.GothamBold
	tBtn.BackgroundColor3 = Color3.fromRGB(35, 30, 50)
	tBtn.TextColor3 = Color3.fromRGB(190, 145, 255)
	tBtn.Active = true
	tBtn.Parent = tGui
	Instance.new("UICorner", tBtn).CornerRadius = UDim.new(0, 8)

	local function makeDraggable(obj, target, onTap)
		local activeInput, dragStart, startPos, moved
		obj.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				activeInput = inp
				dragStart = inp.Position
				startPos = target.Position
				moved = false
			end
		end)
		UIS.InputChanged:Connect(function(inp)
			if activeInput and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
				local delta = inp.Position - dragStart
				if delta.Magnitude > 6 then moved = true end
				if moved then
					target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
				end
			end
		end)
		UIS.InputEnded:Connect(function(inp)
			if inp == activeInput then
				local wasTap = not moved
				activeInput = nil
				if wasTap and onTap then onTap() end
			end
		end)
	end

	makeDraggable(tBtn, tBtn, toggleMenu)
	makeDraggable(mainFrame, mainFrame, nil)

	local function hookCloseMinButtons(root)
		for _, obj in ipairs(root:GetDescendants()) do
			if (obj:IsA("TextButton") or obj:IsA("ImageButton")) and not hookedWinControls[obj] then
				local n = string.lower(obj.Name)
				local t = string.lower(obj.Text or "")
				if n:find("min") or n:find("close") or t == "-" or t == "—" or t == "x" then
					hookedWinControls[obj] = true
					obj.Activated:Connect(function() setMenuState(false) end)
				end
			end
		end
	end

	hookCloseMinButtons(mainFrame)
	expandContentArea(mainFrame, tBtn)
	mainFrame.DescendantAdded:Connect(function(desc)
		if desc:IsA("GuiObject") and desc.Name ~= "DemonInfoBtn" then
			task.defer(function()
				if mainFrame and mainFrame.Parent and not manualResizing then
					hookCloseMinButtons(mainFrame)
					expandContentArea(mainFrame, tBtn)
				end
			end)
		end
	end)

	local rh = Instance.new("TextButton")
	rh.Name = "ResizeHandle"
	rh.Size = UDim2.fromOffset(26, 26)
	rh.Position = UDim2.new(1, -26, 1, -26)
	rh.Text = "◢"
	rh.TextSize = 14
	rh.BackgroundColor3 = Color3.fromRGB(45, 35, 70)
	rh.BackgroundTransparency = 0.25
	rh.TextColor3 = Color3.fromRGB(190, 145, 255)
	rh.ZIndex = (mainFrame.ZIndex or 1) + 20
	rh.Active = true
	rh.Parent = mainFrame
	Instance.new("UICorner", rh).CornerRadius = UDim.new(0, 6)

	local resizeInput, resizeStart, startSize
	rh.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			manualResizing = true
			resizeInput = inp
			resizeStart = inp.Position
			startSize = mainFrame.Size
		end
	end)
	UIS.InputChanged:Connect(function(inp)
		if manualResizing and resizeInput and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
			local delta = inp.Position - resizeStart
			local w = math.clamp(startSize.X.Offset + delta.X, 320, 920)
			local h = math.clamp(startSize.Y.Offset + delta.Y, 220, 700)
			mainFrame.Size = UDim2.fromOffset(w, h)
		end
	end)
	UIS.InputEnded:Connect(function(inp)
		if inp == resizeInput then
			resizeInput = nil
			task.delay(0.15, function() manualResizing = false end)
		end
	end)
end

setupWindowControls(Win, Enum.KeyCode.RightShift)
notify(CREDIT_TITLE, "Ready")
