local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Terrain = workspace:FindFirstChildOfClass("Terrain")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local CREDIT_URL = "https://youtube.com/@djhkekfgkjdvjsjmvg3592?si=MKPOohmsu1KOl4UW"
local CREDIT_SHORT = "youtube.com/@djhkekfgkjdvjsjmvg3592"
local DEMON_LOGO_ASSET = "rbxassetid://137986450111383"

local okLib, Library = pcall(function()
	return loadstring(game:HttpGetAsync("https://pastefy.app/PcHrq47J/raw"))()
end)
if not okLib or type(Library) ~= "table" then
	warn("[Demon Ui] โหลด Library ไม่สำเร็จ:", Library)
	return
end

local S = {
	SpdOn = false, Spd = 16, JmpOn = false, Jmp = 50,
	FlyOn = false, FlySpd = 60, FlyV = 0,
	AimOn = false, AimPart = "หัว", TpTarget = nil, InvisDie = false,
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
		g.Parent = LocalPlayer:WaitForChild("PlayerGui")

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
-- Aim R6/R15
-- ==================================================
local AimMap = {
	["หัว"] = { "Head" },
	["คอ"] = { "Neck", "UpperTorso", "Head", "Torso", "HumanoidRootPart" },
	["ตัว"] = { "UpperTorso", "Torso", "LowerTorso", "HumanoidRootPart" },
	["ขา"] = { "LeftLowerLeg", "Left Leg", "LeftFoot", "RightLowerLeg", "Right Leg", "HumanoidRootPart" },
}

local function getAimPos()
	Camera = workspace.CurrentCamera or Camera
	if not Camera then return nil end

	local best, distMin, origin = nil, math.huge, Camera.CFrame.Position
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p ~= LocalPlayer and p.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 then
			local part
			for _, n in ipairs(AimMap[S.AimPart] or { "Head" }) do
				local f = c:FindFirstChild(n)
				if f and f:IsA("BasePart") then part = f break end
			end
			part = part or c:FindFirstChild("HumanoidRootPart")
			if part then
				local offset = (S.AimPart == "คอ" and (part.Name == "Torso" or part.Name == "HumanoidRootPart"))
					and Vector3.new(0, 1.15, 0) or Vector3.zero
				local pos = part.Position + offset
				local d = (pos - origin).Magnitude
				if d < distMin then distMin, best = d, pos end
			end
		end
	end
	return best
end

-- ==================================================
-- Invisible & Die
-- ==================================================
local function setInvis(char, on)
	if not char then return end
	local a = on and 1 or 0
	for _, o in ipairs(char:GetDescendants()) do
		if (o:IsA("BasePart") and o.Name ~= "HumanoidRootPart") or o:IsA("Decal") then
			o.Transparency = a
		end
	end
end

LocalPlayer.CharacterAdded:Connect(function(c)
	if S.InvisDie then task.defer(setInvis, c, true) end
end)

-- ==================================================
-- ESP (Drawing)
-- ==================================================
local ESP = {}
local drawingOk = pcall(function() return type(Drawing) == "table" and type(Drawing.new) == "function" end)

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

	if S.AimOn and Camera then
		local pos = getAimPos()
		if pos then Camera.CFrame = CFrame.lookAt(Camera.CFrame.Position, pos) end
	end

	if not drawingOk or not Camera then return end

	if AntiLag.Enabled then
		local now = os.clock()
		if now - lastEspStep < 0.033 then return end
		lastEspStep = now
	end

	for p, o in pairs(ESP) do
		local c = p.Character
		local ph = c and c:FindFirstChildOfClass("Humanoid")
		local pr = c and c:FindFirstChild("HumanoidRootPart")
		local sameTeam = S.ESP.Team and LocalPlayer.Team ~= nil and p.Team == LocalPlayer.Team

		if not S.ESP.On or sameTeam or not ph or ph.Health <= 0 or not pr then
			setESPVis(o, false)
		else
			local rp, onScr = Camera:WorldToViewportPoint(pr.Position)
			if not onScr then
				setESPVis(o, false)
			else
				local hd = c:FindFirstChild("Head")
				local topY = hd and Camera:WorldToViewportPoint(hd.Position + Vector3.new(0, 0.6, 0)).Y or (rp.Y - 40)
				local botY = Camera:WorldToViewportPoint(pr.Position - Vector3.new(0, 3.2, 0)).Y
				local hei = math.max(12, math.abs(botY - topY))
				local wid = hei * 0.55
				local l, rX, t, b = rp.X - wid / 2, rp.X + wid / 2, math.min(topY, botY), math.max(topY, botY)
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
					local ratio, bx = math.clamp(ph.Health / ph.MaxHealth, 0, 1), l - 6
					o[5].From, o[5].To = Vector2.new(bx, t), Vector2.new(bx, b)
					o[6].From, o[6].To = Vector2.new(bx, b - (hei * ratio)), Vector2.new(bx, b)
					o[6].Color = Color3.fromRGB(255 * (1 - ratio), 255 * ratio, 60)
				end

				if o[7] then
					o[7].Visible = S.ESP.Name
					if S.ESP.Name then
						o[7].Text = p.DisplayName ~= "" and p.DisplayName or p.Name
						o[7].Position = Vector2.new(rp.X, t - 16)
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
	Title = "Demon Ui", Subtitle = "Compact", SubtitleColor = Color3.fromRGB(190, 145, 255),
	Logo = DEMON_LOGO_ASSET, LogoSize = 34, SphereText = true, SphereWords = "D",
	SphereImage = DEMON_LOGO_ASSET, SphereIconSize = 40,
	UITheme = "Default", PanelTheme = "Default", PanelSync = true, FpsPosition = "TopRight",
})
pcall(function()
	Win:AddCredit("Demon Ui", CREDIT_URL)
end)

local function sec(tab, act, pg, sc)
	return Win:CreateTab(tab, act, false):CreatePage(pg):CreateSection(sc)
end

local Move = sec("Main", true, "Move", "Movement")
Move:AddToggle("Spd", false, function(v)
	S.SpdOn = v
	local h = getHum()
	if h and not v then h.WalkSpeed = 16 end
end, { Title = "Speed" })
Move:AddSlider("SpdV", 1, 500, 16, function(v) S.Spd = v end, { Title = "Speed (1-500)" })

Move:AddToggle("Jmp", false, function(v)
	S.JmpOn = v
	local h = getHum()
	if h and not v then h.JumpPower = 50 end
end, { Title = "Jump" })
Move:AddSlider("JmpV", 1, 500, 50, function(v) S.Jmp = v end, { Title = "Jump (1-500)" })

Move:AddToggle("Fly", false, function(v)
	S.FlyOn = v
	setFlyGui(v)
end, { Title = "Fly" })
Move:AddSlider("FlyV", 1, 500, 60, function(v) S.FlySpd = v end, { Title = "Fly Speed" })

Move:AddToggle("InvisDie", false, function(v)
	S.InvisDie = v
	local c = LocalPlayer.Character
	setInvis(c, v)
	if v then
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h then h.Health = 0 end
	end
end, { Title = "Invisible & Die" })

local Combat = sec("Combat", false, "Actions", "Lock & TP")
local function playerNames()
	local t = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then table.insert(t, p.Name) end
	end
	table.sort(t)
	return t
end

local TpDrop = Combat:AddDropdown("Tp", playerNames(), false, function(n) S.TpTarget = n end, { Title = "Select Player" })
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
end, { Title = "Teleport" })

Combat:AddToggle("Aim", false, function(v) S.AimOn = v end, { Title = "Lock" })
Combat:AddDropdown("Part", { "หัว", "คอ", "ตัว", "ขา" }, false, function(v) S.AimPart = v end, {
	Title = "Lock Part", DefaultEnabled = true, DefaultOptions = { "หัว" },
})

local Vis = sec("Visuals", false, "ESP", "Settings")
Vis:AddToggle("ESP", false, function(v) S.ESP.On = v end, { Title = "Enable ESP" })
Vis:AddToggle("Team", true, function(v) S.ESP.Team = v end, { Title = "Team Check" })
Vis:AddToggle("Box", true, function(v) S.ESP.Box = v end, { Title = "Box" })
Vis:AddToggle("Hp", true, function(v) S.ESP.Hp = v end, { Title = "Health" })
Vis:AddToggle("Name", true, function(v) S.ESP.Name = v end, { Title = "Name" })
Vis:AddToggle("AntiLag", false, function(v)
	setAntiLag(v)
	notify("Anti-Lag", v and "เปิดโหมดลดแลคแล้ว" or "คืนค่ากราฟิกเดิมแล้ว")
end, { Title = "FPS Boost (Anti-Lag)" })

-- ==================================================
-- เปิด/ปิดเมนู, ลากขยับ, ปรับขนาด, ขยายกรอบ, แก้เครดิต & ชื่อ
-- ==================================================
local function setupWindowControls(win, toggleKey)
	local CoreGui = game:GetService("CoreGui")
	local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

	local labelMap = {
		Spd = "Speed",
		SpdV = "Speed (1-500)",
		Jmp = "Jump",
		JmpV = "Jump (1-500)",
		Fly = "Fly",
		FlyV = "Fly Speed",
		InvisDie = "Invisible & Die",
		Tp = "Select Player",
		Aim = "Aim Lock",
		Part = "Lock Part",
		ESP = "Enable ESP",
		Team = "Team Check",
		Box = "Box ESP",
		Hp = "Health Bar",
		Name = "Player Name",
		AntiLag = "FPS Boost (Anti-Lag)",
	}

	local function findMainFrame()
		for _, root in ipairs({ (gethui and gethui()) or nil, CoreGui, PlayerGui }) do
			if root then
				for _, gui in ipairs(root:GetChildren()) do
					if gui:IsA("ScreenGui") and gui.Name ~= "DemonFly" and gui.Name ~= "DemonToggleGui" then
						for _, d in ipairs(gui:GetDescendants()) do
							if d:IsA("TextLabel") then
								local u = string.upper(d.Text)
								if string.find(u, "KITTY UI") or string.find(u, "DEMON UI") then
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
	local function patchCreditsAndLabels(rootFrame, tBtn)
		if tBtn then
			tBtn.Text = "DEMON UI"
			tBtn.Size = UDim2.fromOffset(88, 32)
		end

		for _, obj in ipairs(rootFrame:GetDescendants()) do
			if obj:IsA("TextLabel") or obj:IsA("TextButton") then
				local txt = obj.Text or ""
				local lower = string.lower(txt)

				if string.find(lower, "kitty ui", 1, true) then
					obj.Text = string.gsub(txt, "[Kk][Ii][Tt][Tt][Yy] [Uu][Ii]", "Demon Ui")
				end
				if string.find(lower, "youtube.com/@hypol", 1, true) or string.find(lower, "@hypol", 1, true) then
					obj.Text = CREDIT_SHORT
				end
				if labelMap[txt] then
					obj.Text = labelMap[txt]
				end
				if obj.Name ~= "ResizeHandle" and obj.TextTruncate ~= nil then
					obj.TextTruncate = Enum.TextTruncate.None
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
					pcall(function()
						obj.Image = DEMON_LOGO_ASSET
					end)
				end
			end
		end
	end

	local function expandContentArea(rootFrame, tBtn)
		if rootFrame.AbsoluteSize.X < 620 then
			rootFrame.Size = UDim2.fromOffset(660, math.max(rootFrame.AbsoluteSize.Y, 400))
		end

		for _, obj in ipairs(rootFrame:GetDescendants()) do
			if obj.Name == "ResizeHandle" then
				continue
			end

			if obj:IsA("UIFlexItem") then
				pcall(function()
					obj.FlexMode = Enum.UIFlexMode.Fill
					obj.GrowRatio = 1
				end)
			end

			if obj:IsA("ScrollingFrame") or obj:IsA("Frame") then
				local abs = obj.AbsoluteSize
				local parentAbs = obj.Parent and obj.Parent:IsA("GuiObject") and obj.Parent.AbsoluteSize or nil
				local isSidebar = abs.X > 0 and abs.X <= 185 and abs.Y >= 180
				local hasList = obj:FindFirstChildOfClass("UIListLayout") ~= nil

				if not isSidebar and parentAbs and parentAbs.X > 260 then
					if obj:IsA("ScrollingFrame") then
						obj.Size = UDim2.new(1, -12, obj.Size.Y.Scale, obj.Size.Y.Offset)
						obj.AutomaticCanvasSize = Enum.AutomaticSize.Y
					elseif hasList and abs.X < parentAbs.X * 0.85 then
						obj.Size = UDim2.new(1, -12, obj.Size.Y.Scale, obj.Size.Y.Offset)
					end
				end
			end
		end

		patchCreditsAndLabels(rootFrame, tBtn)
	end

	task.wait(0.3)
	local targetGui, mainFrame = findMainFrame()
	if not mainFrame then return end

	local isOpen = true
	local function toggleMenu()
		isOpen = not isOpen
		if type(win.Toggle) == "function" then
			pcall(function() win:Toggle(isOpen) end)
		elseif targetGui then
			targetGui.Enabled = isOpen
		else
			mainFrame.Visible = isOpen
		end
	end

	UIS.InputBegan:Connect(function(inp, gp)
		if not gp and inp.KeyCode == (toggleKey or Enum.KeyCode.RightShift) then toggleMenu() end
	end)

	local tGui = Instance.new("ScreenGui")
	tGui.Name = "DemonToggleGui"
	tGui.ResetOnSpawn = false
	tGui.Parent = getGuiParent()

	local tBtn = Instance.new("TextButton")
	tBtn.Size = UDim2.fromOffset(88, 32)
	tBtn.Position = UDim2.new(0, 16, 0.5, -16)
	tBtn.Text = "DEMON UI"
	tBtn.TextSize = 12
	tBtn.Font = Enum.Font.GothamBold
	tBtn.BackgroundColor3 = Color3.fromRGB(35, 30, 50)
	tBtn.TextColor3 = Color3.fromRGB(190, 145, 255)
	tBtn.Parent = tGui
	Instance.new("UICorner", tBtn).CornerRadius = UDim.new(0, 8)
	tBtn.MouseButton1Click:Connect(toggleMenu)

	expandContentArea(mainFrame, tBtn)
	mainFrame.DescendantAdded:Connect(function(desc)
		if desc:IsA("GuiObject") then
			task.defer(function()
				if mainFrame and mainFrame.Parent then
					expandContentArea(mainFrame, tBtn)
				end
			end)
		end
	end)

	local function makeDraggable(obj, target)
		local dragging, dragInput, dragStart, startPos
		obj.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				dragging, dragStart, startPos = true, inp.Position, target.Position
				inp.Changed:Connect(function()
					if inp.UserInputState == Enum.UserInputState.End then dragging = false end
				end)
			end
		end)
		obj.InputChanged:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
				dragInput = inp
			end
		end)
		UIS.InputChanged:Connect(function(inp)
			if inp == dragInput and dragging then
				local d = inp.Position - dragStart
				target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end)
	end
	makeDraggable(mainFrame, mainFrame)
	makeDraggable(tBtn, tBtn)

	local rh = Instance.new("TextButton")
	rh.Name = "ResizeHandle"
	rh.Size = UDim2.fromOffset(18, 18)
	rh.Position = UDim2.new(1, -18, 1, -18)
	rh.Text = "◢"
	rh.TextSize = 12
	rh.BackgroundTransparency = 1
	rh.TextColor3 = Color3.fromRGB(190, 145, 255)
	rh.ZIndex = mainFrame.ZIndex + 10
	rh.Parent = mainFrame

	local resizing, resizeStart, startSize
	rh.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			resizing, resizeStart, startSize = true, inp.Position, mainFrame.AbsoluteSize
			inp.Changed:Connect(function()
				if inp.UserInputState == Enum.UserInputState.End then resizing = false end
			end)
		end
	end)
	UIS.InputChanged:Connect(function(inp)
		if resizing and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
			local d = inp.Position - resizeStart
			mainFrame.Size = UDim2.fromOffset(
				math.clamp(startSize.X + d.X, 340, 900),
				math.clamp(startSize.Y + d.Y, 240, 680)
			)
		end
	end)
end

setupWindowControls(Win, Enum.KeyCode.RightShift)
notify("Demon Ui", "Ready")
