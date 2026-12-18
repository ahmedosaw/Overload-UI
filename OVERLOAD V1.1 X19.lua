-- Unobfuscated source provided for review and readability.

local Players              = game:GetService("Players")
local UserInputService     = game:GetService("UserInputService")
local RunService           = game:GetService("RunService")
local Workspace            = game:GetService("Workspace")
local VirtualInputManager  = game:GetService("VirtualInputManager")
local TweenService         = game:GetService("TweenService")
local HttpService          = game:GetService("HttpService")

local TrainAPI
local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera    = Workspace.CurrentCamera

local existingGui = playerGui:FindFirstChild("OVERLOAD UI V1.1")
if existingGui then
	existingGui:Destroy()
end

local TARGET_PLACE_ID = 10660791703 

if game.PlaceId ~= TARGET_PLACE_ID then
	local CoreGui = game:GetService("CoreGui")
	local Players = game:GetService("Players")
	local parentGui = (gethui and gethui()) or CoreGui or Players.LocalPlayer:WaitForChild("PlayerGui")

	local warnGui = Instance.new("ScreenGui")
	warnGui.Name = "OverloadMapWarning"
	warnGui.ResetOnSpawn = false
	warnGui.Parent = parentGui

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 360, 0, 195)
	frame.Position = UDim2.new(0.5, -180, 0.5, -97)
	frame.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
	frame.BorderSizePixel = 0
	frame.Parent = warnGui

	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 170, 0)
	stroke.Thickness = 1.5
	stroke.Parent = frame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -20, 0, 32)
	title.Position = UDim2.new(0, 10, 0, 10)
	title.BackgroundTransparency = 1
	title.Text = "⚠️ WARNING"
	title.TextColor3 = Color3.fromRGB(255, 185, 50)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 17
	title.Parent = frame

	local desc = Instance.new("TextLabel")
	desc.Size = UDim2.new(1, -30, 0, 80)
	desc.Position = UDim2.new(0, 15, 0, 44)
	desc.BackgroundTransparency = 1
	desc.Text = "Warning: You are not in the correct map. Please keep in mind that some features will not work as expected. If you want the script to work properly, please join the correct map (Cart Ride Around Nothing)."
	desc.TextColor3 = Color3.fromRGB(220, 225, 235)
	desc.Font = Enum.Font.Gotham
	desc.TextSize = 13
	desc.TextWrapped = true
	desc.Parent = frame

	local continueBtn = Instance.new("TextButton")
	continueBtn.Size = UDim2.new(0.44, 0, 0, 36)
	continueBtn.Position = UDim2.new(0.04, 0, 1, -48)
	continueBtn.BackgroundColor3 = Color3.fromRGB(115, 75, 245)
	continueBtn.Text = "Load Anyway"
	continueBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	continueBtn.Font = Enum.Font.GothamBold
	continueBtn.TextSize = 13
	continueBtn.Parent = frame
	Instance.new("UICorner", continueBtn).CornerRadius = UDim.new(0, 8)

	local cancelBtn = Instance.new("TextButton")
	cancelBtn.Size = UDim2.new(0.44, 0, 0, 36)
	cancelBtn.Position = UDim2.new(0.52, 0, 1, -48)
	cancelBtn.BackgroundColor3 = Color3.fromRGB(225, 65, 65)
	cancelBtn.Text = "Close"
	cancelBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	cancelBtn.Font = Enum.Font.GothamBold
	cancelBtn.TextSize = 13
	cancelBtn.Parent = frame
	Instance.new("UICorner", cancelBtn).CornerRadius = UDim.new(0, 8)

	local proceed = false
	continueBtn.MouseButton1Click:Connect(function()
		proceed = true
		warnGui:Destroy()
	end)

	cancelBtn.MouseButton1Click:Connect(function()
		warnGui:Destroy()
	end)

	while warnGui.Parent do
		task.wait(0.1)
	end

	if not proceed then
		return
	end
end

-- Returns the player currently targeted in the players list (state.lockedTarget)
-- Assigned after the state table is defined
local getMinimapTargetPlayer = nil

local TopDownMiniMap = (function()
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UserInputService = game:GetService("UserInputService")

	local Map = {}
	Map.__index = Map

	local function computeMapBounds()
		local minX, maxX = math.huge, -math.huge
		local minZ, maxZ = math.huge, -math.huge
		local maxY = 50

		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("BasePart") and not obj:IsA("Terrain") then
				if obj.Transparency < 0.95 and (obj.Size.X > 4 or obj.Size.Z > 4) then
					local pos = obj.Position
					local sx = obj.Size.X * 0.5
					local sz = obj.Size.Z * 0.5
					local sy = obj.Size.Y * 0.5
					minX = math.min(minX, pos.X - sx)
					maxX = math.max(maxX, pos.X + sx)
					minZ = math.min(minZ, pos.Z - sz)
					maxZ = math.max(maxZ, pos.Z + sz)
					maxY = math.max(maxY, pos.Y + sy)
				end
			end
		end

		if minX == math.huge then
			return Vector3.new(0, 0, 0), 300, 120
		end

		local centerX = (minX + maxX) * 0.5
		local centerZ = (minZ + maxZ) * 0.5
		local span = math.max(maxX - minX, maxZ - minZ, 120)
		return Vector3.new(centerX, maxY, centerZ), span, maxY
	end

	local function isInAnyCharacter(obj)
		for _, plr in ipairs(Players:GetPlayers()) do
			local char = plr.Character
			if char and obj:IsDescendantOf(char) then
				return true
			end
		end
		return false
	end

	-- دالة التعرف على العربات
	local function isCartPart(obj)
		local name = string.lower(obj.Name)
		if string.find(name, "cart") or string.find(name, "train") or string.find(name, "vehicle") or string.find(name, "trolley") then 
			return true 
		end
		
		local ancestor = obj:FindFirstAncestorWhichIsA("Model")
		if ancestor then
			local mName = string.lower(ancestor.Name)
			if string.find(mName, "cart") or string.find(mName, "train") or string.find(mName, "vehicle") or string.find(mName, "trolley") then
				return true
			end
			
			if ancestor:FindFirstChildWhichIsA("VehicleSeat") or ancestor:FindFirstChildWhichIsA("Seat") then
				return true
			end
		end
		return false
	end

	local function cloneMapIntoViewport(viewportFrame, ignoreCarts)
		for _, child in ipairs(viewportFrame:GetChildren()) do
			if child:IsA("BasePart") or child:IsA("Model") or child:IsA("Folder") then
				child:Destroy()
			end
		end

		local holder = Instance.new("Folder")
		holder.Name = "TopDownMapClone"
		holder.Parent = viewportFrame

		local mapEntries = {}
		local cartEntries = {}

		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("BasePart") and not obj:IsA("Terrain") and obj.Transparency < 0.95
				and not isInAnyCharacter(obj) then
				
				local isCart = isCartPart(obj)
				
				if ignoreCarts and isCart then
					-- تخطي
				else
					local ok, cloned = pcall(function()
						local p = Instance.new("Part")
						p.Name = obj.Name
						p.Size = obj.Size
						p.CFrame = obj.CFrame
						p.Color = obj.Color
						p.Material = obj.Material
						p.Transparency = obj.Transparency
						p.Anchored = true
						p.CanCollide = false
						p.CastShadow = false
						p.TopSurface = Enum.SurfaceType.Smooth
						p.BottomSurface = Enum.SurfaceType.Smooth
						p.Parent = holder
						return p
					end)
					
					if ok and cloned then
						local entry = { clone = cloned, source = obj, isCart = isCart }
						table.insert(mapEntries, entry)
						if isCart then
							table.insert(cartEntries, entry)
						end
					elseif cloned then
						cloned:Destroy()
					end
				end
			end
		end
		
		return mapEntries, cartEntries
	end

	-- 🆕 دالة التحقق وتحديث العربات (تتأكد من وجودها في الـ workspace)
	local function updateCartsOnly(cartEntries, mapEntries)
		for i = #cartEntries, 1, -1 do
			local entry = cartEntries[i]
			local source = entry.source
			local clone = entry.clone

			-- 🆕 التحقق الصارم: هل الجزء موجود ولم يتم تدميره أو نقله خارج العالم؟
			if not source or not source.Parent or not source:IsDescendantOf(workspace) then
				clone:Destroy()
				table.remove(cartEntries, i)
				
				-- إزالة من جدول الخريطة الرئيسي أيضاً
				for j = #mapEntries, 1, -1 do
					if mapEntries[j] == entry then
						table.remove(mapEntries, j)
						break
					end
				end
			else
				-- تحديث الخصائص إذا كانت العربة موجودة
				if clone.CFrame ~= source.CFrame then clone.CFrame = source.CFrame end
				if clone.Size ~= source.Size then clone.Size = source.Size end
				if clone.Color ~= source.Color then clone.Color = source.Color end
				if clone.Material ~= source.Material then clone.Material = source.Material end
				if clone.Transparency ~= source.Transparency then clone.Transparency = source.Transparency end
			end
		end
	end

	function Map.new(options)
		options = options or {}
		local player = Players.LocalPlayer
		local parentGui = options.Parent or player:WaitForChild("PlayerGui")
		local size = options.Size or 240
		local rotateWithCamera = options.RotateWithCamera ~= false
		local realtime = options.Realtime == true
		local realtimeInterval = math.max(0.02, options.RealtimeInterval or 0.05)
		local realtimeSpeed = math.clamp(options.RealtimeSpeed or 1, 0.1, 10)
		local followPlayer = options.FollowPlayer ~= false
		local showOtherPlayers = options.ShowOtherPlayers ~= false
		local showNames = options.ShowNames ~= false

		local self = setmetatable({
			_enabled = true,
			_destroyed = false,
			_rotateWithCamera = rotateWithCamera,
			_realtime = realtime,
			_realtimeInterval = realtimeInterval,
			_realtimeSpeed = realtimeSpeed,
			_realtimeAccumulator = 0,
			_followPlayer = followPlayer,
			_followedPlayer = player,
			_showOtherPlayers = showOtherPlayers,
			_showNames = showNames,
			_rotateWithPlayer = false,
			_dynamicZoom = false,
			_connections = {},
		}, Map)

		local frame = Instance.new("Frame")
		frame.Name = "TopDownSnapshotMiniMap"
		frame.Size = UDim2.fromOffset(size, size)
		frame.Position = options.Position or UDim2.new(1, -size - 24, 1, -size - 24)
		frame.BackgroundColor3 = Color3.fromRGB(12, 18, 25)
		frame.BorderSizePixel = 0
		frame.ClipsDescendants = true
		frame.ZIndex = 60
		frame.Parent = parentGui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 16)
		corner.Parent = frame

		local frameGradient = Instance.new("UIGradient")
		frameGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 32, 46)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(14, 20, 30)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 12, 18)),
		})
		frameGradient.Rotation = 90
		frameGradient.Parent = frame

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(90, 200, 255)
		stroke.Thickness = 2
		stroke.Transparency = 0.05
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = frame

		local strokeGradient = Instance.new("UIGradient")
		strokeGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 180, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(150, 120, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 180, 255)),
		})
		strokeGradient.Rotation = 45
		strokeGradient.Parent = stroke

		local innerStroke = Instance.new("UIStroke")
		innerStroke.Color = Color3.fromRGB(200, 230, 255)
		innerStroke.Thickness = 1
		innerStroke.Transparency = 0.85
		innerStroke.Parent = frame

		local viewport = Instance.new("ViewportFrame")
		viewport.Name = "TopDownBackground"
		viewport.Size = UDim2.new(1, -6, 1, -6)
		viewport.Position = UDim2.new(0, 3, 0, 3)
		viewport.BackgroundColor3 = Color3.fromRGB(18, 26, 36)
		viewport.BorderSizePixel = 0
		viewport.Ambient = Color3.fromRGB(230, 230, 230)
		viewport.LightColor = Color3.fromRGB(255, 255, 255)
		viewport.LightDirection = Vector3.new(0, -1, 0)
		viewport.ZIndex = 61
		viewport.Active = true
		viewport.Parent = frame

		local vpCorner = Instance.new("UICorner")
		vpCorner.CornerRadius = UDim.new(0, 13)
		vpCorner.Parent = viewport

		local mapCenter, mapSpan, maxY = computeMapBounds()
		
		local mapEntries, cartEntries = cloneMapIntoViewport(viewport, true)

		-- زر عدد العربات
		local cartCountBtn = Instance.new("TextButton")
		cartCountBtn.Name = "CartCountButton"
		cartCountBtn.Size = UDim2.fromOffset(60, 22)
		cartCountBtn.Position = UDim2.new(0, 8, 1, -30)
		cartCountBtn.BackgroundColor3 = Color3.fromRGB(20, 30, 42)
		cartCountBtn.BackgroundTransparency = 0.2
		cartCountBtn.BorderSizePixel = 0
		cartCountBtn.Font = Enum.Font.GothamBold
		cartCountBtn.TextSize = 11
		cartCountBtn.Text = "Carts: 0"
		cartCountBtn.TextColor3 = Color3.fromRGB(220, 240, 255)
		cartCountBtn.ZIndex = 70
		cartCountBtn.Parent = frame

		local cartCountCorner = Instance.new("UICorner")
		cartCountCorner.CornerRadius = UDim.new(0, 6)
		cartCountCorner.Parent = cartCountBtn

		local cartCountStroke = Instance.new("UIStroke")
		cartCountStroke.Thickness = 1
		cartCountStroke.Color = Color3.fromRGB(100, 150, 200)
		cartCountStroke.Parent = cartCountBtn

		local function updateCartCounter()
			cartCountBtn.Text = "Carts: " .. #cartEntries
		end
		updateCartCounter()

		task.delay(3, function()
			if self and not self._destroyed and not self._realtime then
				mapEntries, cartEntries = cloneMapIntoViewport(viewport, false)
				updateCartCounter()
			end
		end)

		table.insert(self._connections, workspace.DescendantAdded:Connect(function(obj)
			if not self or not self._realtime then return end
			if obj:IsA("BasePart") and not obj:IsA("Terrain") and obj.Transparency < 0.95 and not isInAnyCharacter(obj) then
				if isCartPart(obj) then
					local holder = viewport:FindFirstChild("TopDownMapClone")
					if not holder then return end

					local ok, cloned = pcall(function()
						local p = Instance.new("Part")
						p.Name = obj.Name
						p.Size = obj.Size
						p.CFrame = obj.CFrame
						p.Color = obj.Color
						p.Material = obj.Material
						p.Transparency = obj.Transparency
						p.Anchored = true
						p.CanCollide = false
						p.CastShadow = false
						p.TopSurface = Enum.SurfaceType.Smooth
						p.BottomSurface = Enum.SurfaceType.Smooth
						p.Parent = holder
						return p
					end)
					
					if ok and cloned then
						local entry = { clone = cloned, source = obj, isCart = true }
						table.insert(cartEntries, entry)
						table.insert(mapEntries, entry)
						updateCartCounter()
					end
				end
			end
		end))

		local vpCamera = Instance.new("Camera")
		vpCamera.Name = "TopDownCamera"
		vpCamera.CameraType = Enum.CameraType.Scriptable
		vpCamera.FieldOfView = 15
		vpCamera.Parent = viewport
		viewport.CurrentCamera = vpCamera

		local minHeight = math.max(maxY + 0, 0)
		local maxHeight = math.max(maxY + 4000, mapSpan * 1.15)

		local targetHeight = minHeight + (maxHeight - minHeight) * 0.35
		local currentHeight = targetHeight
		local zoomSpeed = 14

		local function zoomIn() 
			if self._dynamicZoom and self._followPlayer then return end
			targetHeight = math.clamp(targetHeight / 1.25, minHeight, maxHeight) 
		end

		local function zoomOut() 
			if self._dynamicZoom and self._followPlayer then return end
			targetHeight = math.clamp(targetHeight * 1.25, minHeight, maxHeight) 
		end

		local lastFocusPos = Vector3.new(mapCenter.X, 0, mapCenter.Z)

		local function makeTopBtn(txt, width, xOff)
			local b = Instance.new("TextButton")
			b.Size = UDim2.fromOffset(width, 22)
			b.Position = UDim2.new(1, xOff, 0, 205)
			b.BackgroundColor3 = Color3.fromRGB(20, 30, 42)
			b.BackgroundTransparency = 0.2
			b.BorderSizePixel = 0
			b.Font = Enum.Font.GothamBold
			b.Text = txt
			b.TextColor3 = Color3.fromRGB(220, 240, 255)
			b.TextSize = 13
			b.ZIndex = 68
			b.Parent = frame
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 6)
			c.Parent = b
			return b
		end

		local zoomInBtn = makeTopBtn("+", 26, -64)
		local zoomOutBtn = makeTopBtn("-", 26, -34)

		table.insert(self._connections, zoomInBtn.Activated:Connect(zoomIn))
		table.insert(self._connections, zoomOutBtn.Activated:Connect(zoomOut))

		local isHovered = false
		table.insert(self._connections, frame.MouseEnter:Connect(function() isHovered = true end))
		table.insert(self._connections, frame.MouseLeave:Connect(function() isHovered = false end))
		table.insert(self._connections, UserInputService.InputChanged:Connect(function(input)
			if isHovered and input.UserInputType == Enum.UserInputType.MouseWheel then
				if input.Position.Z > 0 then zoomIn()
				elseif input.Position.Z < 0 then zoomOut() end
			end
		end))

		-- زر Follow
		local followBtn = Instance.new("TextButton")
		followBtn.Name = "FollowButton"
		followBtn.Size = UDim2.fromOffset(36, 22)
		followBtn.Position = UDim2.new(0.02, 32, 0, 8)
		followBtn.BorderSizePixel = 0
		followBtn.Font = Enum.Font.GothamBold
		followBtn.TextSize = 11
		followBtn.Text = "Fol"
		followBtn.ZIndex = 70
		followBtn.Parent = frame

		local followCorner = Instance.new("UICorner")
		followCorner.CornerRadius = UDim.new(0, 6)
		followCorner.Parent = followBtn

		local followStroke = Instance.new("UIStroke")
		followStroke.Thickness = 1
		followStroke.Parent = followBtn

		local function updateFollowVisual()
			if self._followPlayer then
				followBtn.BackgroundColor3 = Color3.fromRGB(20, 60, 40)
				followBtn.BackgroundTransparency = 0.15
				followBtn.TextColor3 = Color3.fromRGB(120, 255, 180)
				followStroke.Color = Color3.fromRGB(80, 255, 150)
				followStroke.Transparency = 0.4
			else
				followBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
				followBtn.BackgroundTransparency = 0.3
				followBtn.TextColor3 = Color3.fromRGB(150, 150, 150)
				followStroke.Color = Color3.fromRGB(100, 100, 100)
				followStroke.Transparency = 0.6
			end
		end
		updateFollowVisual()

		table.insert(self._connections, followBtn.MouseEnter:Connect(function() followBtn.BackgroundTransparency = 0.0 end))
		table.insert(self._connections, followBtn.MouseLeave:Connect(function() updateFollowVisual() end))
		table.insert(self._connections, followBtn.Activated:Connect(function() 
			self:SetFollowPlayer(not self._followPlayer) 
		end))

		-- زر Realtime
		local realtimeBtn = Instance.new("TextButton")
		realtimeBtn.Name = "RealtimeButton"
		realtimeBtn.Size = UDim2.fromOffset(26, 22)
		realtimeBtn.Position = UDim2.new(0.02, 72, 0, 8)
		realtimeBtn.BorderSizePixel = 0
		realtimeBtn.Font = Enum.Font.GothamBold
		realtimeBtn.TextSize = 11
		realtimeBtn.Text = "Live"
		realtimeBtn.ZIndex = 70
		realtimeBtn.Parent = frame

		local realtimeCorner = Instance.new("UICorner")
		realtimeCorner.CornerRadius = UDim.new(0, 6)
		realtimeCorner.Parent = realtimeBtn

		local realtimeStroke = Instance.new("UIStroke")
		realtimeStroke.Thickness = 1
		realtimeStroke.Parent = realtimeBtn

		local function updateRealtimeVisual()
			if self._realtime then
				realtimeBtn.BackgroundColor3 = Color3.fromRGB(20, 60, 40)
				realtimeBtn.BackgroundTransparency = 0.15
				realtimeBtn.TextColor3 = Color3.fromRGB(120, 255, 180)
				realtimeStroke.Color = Color3.fromRGB(80, 255, 150)
				realtimeStroke.Transparency = 0.4
			else
				realtimeBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
				realtimeBtn.BackgroundTransparency = 0.3
				realtimeBtn.TextColor3 = Color3.fromRGB(150, 150, 150)
				realtimeStroke.Color = Color3.fromRGB(100, 100, 100)
				realtimeStroke.Transparency = 0.6
			end
		end
		updateRealtimeVisual()

		table.insert(self._connections, realtimeBtn.MouseEnter:Connect(function() realtimeBtn.BackgroundTransparency = 0.0 end))
		table.insert(self._connections, realtimeBtn.MouseLeave:Connect(function() updateRealtimeVisual() end))
		table.insert(self._connections, realtimeBtn.Activated:Connect(function() self:SetRealtime(not self._realtime) end))

		-- زر Names
		local namesBtn = Instance.new("TextButton")
		namesBtn.Name = "NamesButton"
		namesBtn.Size = UDim2.fromOffset(32, 22)
		namesBtn.Position = UDim2.new(0.02, 102, 0, 8)
		namesBtn.BorderSizePixel = 0
		namesBtn.Font = Enum.Font.GothamBold
		namesBtn.TextSize = 11
		namesBtn.Text = "Nam"
		namesBtn.ZIndex = 70
		namesBtn.Parent = frame

		local namesCorner = Instance.new("UICorner")
		namesCorner.CornerRadius = UDim.new(0, 6)
		namesCorner.Parent = namesBtn

		local namesStroke = Instance.new("UIStroke")
		namesStroke.Thickness = 1
		namesStroke.Parent = namesBtn

		local function updateNamesVisual()
			if self._showNames then
				namesBtn.BackgroundColor3 = Color3.fromRGB(20, 60, 40)
				namesBtn.BackgroundTransparency = 0.15
				namesBtn.TextColor3 = Color3.fromRGB(120, 255, 180)
				namesStroke.Color = Color3.fromRGB(80, 255, 150)
				namesStroke.Transparency = 0.4
			else
				namesBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
				namesBtn.BackgroundTransparency = 0.3
				namesBtn.TextColor3 = Color3.fromRGB(150, 150, 150)
				namesStroke.Color = Color3.fromRGB(100, 100, 100)
				namesStroke.Transparency = 0.6
			end
		end
		updateNamesVisual()

		table.insert(self._connections, namesBtn.MouseEnter:Connect(function() namesBtn.BackgroundTransparency = 0.0 end))
		table.insert(self._connections, namesBtn.MouseLeave:Connect(function() updateNamesVisual() end))
		table.insert(self._connections, namesBtn.Activated:Connect(function() self:SetNamesVisible(not self._showNames) end))

		-- زر Rotate
		local rotateBtn = Instance.new("TextButton")
		rotateBtn.Name = "RotateButton"
		rotateBtn.Size = UDim2.fromOffset(26, 22)
		rotateBtn.Position = UDim2.new(0.02, 138, 0, 8)
		rotateBtn.BorderSizePixel = 0
		rotateBtn.Font = Enum.Font.GothamBold
		rotateBtn.TextSize = 11
		rotateBtn.Text = "Rot"
		rotateBtn.ZIndex = 70
		rotateBtn.Parent = frame

		local rotateCorner = Instance.new("UICorner")
		rotateCorner.CornerRadius = UDim.new(0, 6)
		rotateCorner.Parent = rotateBtn

		local rotateStroke = Instance.new("UIStroke")
		rotateStroke.Thickness = 1
		rotateStroke.Parent = rotateBtn

		local function updateRotateVisual()
			if self._rotateWithPlayer then
				rotateBtn.BackgroundColor3 = Color3.fromRGB(20, 60, 40)
				rotateBtn.BackgroundTransparency = 0.15
				rotateBtn.TextColor3 = Color3.fromRGB(120, 255, 180)
				rotateStroke.Color = Color3.fromRGB(80, 255, 150)
				rotateStroke.Transparency = 0.4
			else
				rotateBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
				rotateBtn.BackgroundTransparency = 0.3
				rotateBtn.TextColor3 = Color3.fromRGB(150, 150, 150)
				rotateStroke.Color = Color3.fromRGB(100, 100, 100)
				rotateStroke.Transparency = 0.6
			end
		end
		updateRotateVisual()

		table.insert(self._connections, rotateBtn.MouseEnter:Connect(function() rotateBtn.BackgroundTransparency = 0.0 end))
		table.insert(self._connections, rotateBtn.MouseLeave:Connect(function() updateRotateVisual() end))
		table.insert(self._connections, rotateBtn.Activated:Connect(function() 
			self._rotateWithPlayer = not self._rotateWithPlayer
			updateRotateVisual()
		end))

		-- زر Auto
		local autoBtn = Instance.new("TextButton")
		autoBtn.Name = "AutoButton"
		autoBtn.Size = UDim2.fromOffset(30, 22)
		autoBtn.Position = UDim2.new(0.02, 168, 0, 8)
		autoBtn.BorderSizePixel = 0
		autoBtn.Font = Enum.Font.GothamBold
		autoBtn.TextSize = 11
		autoBtn.Text = "Auto"
		autoBtn.ZIndex = 70
		autoBtn.Parent = frame

		local autoCorner = Instance.new("UICorner")
		autoCorner.CornerRadius = UDim.new(0, 6)
		autoCorner.Parent = autoBtn

		local autoStroke = Instance.new("UIStroke")
		autoStroke.Thickness = 1
		autoStroke.Parent = autoBtn

		local function updateAutoVisual()
			if self._dynamicZoom then
				autoBtn.BackgroundColor3 = Color3.fromRGB(20, 60, 40)
				autoBtn.BackgroundTransparency = 0.15
				autoBtn.TextColor3 = Color3.fromRGB(120, 255, 180)
				autoStroke.Color = Color3.fromRGB(80, 255, 150)
				autoStroke.Transparency = 0.4
			else
				autoBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
				autoBtn.BackgroundTransparency = 0.3
				autoBtn.TextColor3 = Color3.fromRGB(150, 150, 150)
				autoStroke.Color = Color3.fromRGB(100, 100, 100)
				autoStroke.Transparency = 0.6
			end
		end
		updateAutoVisual()

		table.insert(self._connections, autoBtn.MouseEnter:Connect(function() autoBtn.BackgroundTransparency = 0.0 end))
		table.insert(self._connections, autoBtn.MouseLeave:Connect(function() updateAutoVisual() end))
		table.insert(self._connections, autoBtn.Activated:Connect(function() 
			self._dynamicZoom = not self._dynamicZoom
			updateAutoVisual()
		end))

		-- سهم اللاعب المحلي
		local playerArrow = Instance.new("TextButton")
		playerArrow.Name = "PlayerMarker"
		playerArrow.AnchorPoint = Vector2.new(0.5, 0.5)
		playerArrow.Position = UDim2.fromScale(0.5, 0.5)
		playerArrow.Size = UDim2.fromOffset(18, 18)
		playerArrow.BackgroundTransparency = 1
		playerArrow.BorderSizePixel = 0
		playerArrow.Text = "▲"
		playerArrow.TextColor3 = Color3.fromRGB(255, 255, 255)
		playerArrow.Font = Enum.Font.GothamBold
		playerArrow.TextSize = 22
		playerArrow.TextXAlignment = Enum.TextXAlignment.Center
		playerArrow.TextYAlignment = Enum.TextYAlignment.Center
		playerArrow.AutoButtonColor = false
		playerArrow.Rotation = 0
		playerArrow.ZIndex = 65
		playerArrow.Parent = frame

		local arrowStroke = Instance.new("UIStroke")
		arrowStroke.Color = Color3.fromRGB(0, 120, 180)
		arrowStroke.Thickness = 1.5
		arrowStroke.Parent = playerArrow

		table.insert(self._connections, playerArrow.Activated:Connect(function()
			self:FollowTarget(player)
		end))

		local playerNameLabel = Instance.new("TextLabel")
		playerNameLabel.Name = "PlayerName"
		playerNameLabel.AnchorPoint = Vector2.new(0.5, 1)
		playerNameLabel.Size = UDim2.fromOffset(100, 28)
		playerNameLabel.BackgroundTransparency = 1
		playerNameLabel.Text = player.Name
		playerNameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		playerNameLabel.Font = Enum.Font.GothamBold
		playerNameLabel.TextSize = 9
		playerNameLabel.TextStrokeTransparency = 0.5
		playerNameLabel.TextYAlignment = Enum.TextYAlignment.Bottom
		playerNameLabel.Visible = self._showNames
		playerNameLabel.ZIndex = 66
		playerNameLabel.Parent = frame

		-- أسهم اللاعبين الآخرين
		local otherMarkers = {}
		local function createOtherMarker(plr)
			local a = Instance.new("TextButton")
			a.Name = "PlayerMarker_" .. plr.Name
			a.AnchorPoint = Vector2.new(0.5, 0.5)
			a.Position = UDim2.fromScale(0.5, 0.5)
			a.Size = UDim2.fromOffset(14, 14)
			a.BackgroundTransparency = 1
			a.BorderSizePixel = 0
			a.Text = "▲"
			a.TextColor3 = Color3.fromRGB(255, 200, 80)
			a.Font = Enum.Font.GothamBold
			a.TextSize = 18
			a.TextXAlignment = Enum.TextXAlignment.Center
			a.TextYAlignment = Enum.TextYAlignment.Center
			a.AutoButtonColor = false
			a.Rotation = 0
			a.Visible = false
			a.ZIndex = 64
			a.Parent = frame

			local s = Instance.new("UIStroke")
			s.Color = Color3.fromRGB(160, 100, 0)
			s.Thickness = 1.2
			s.Parent = a

			table.insert(self._connections, a.Activated:Connect(function()
				self:FollowTarget(plr)
			end))

			local n = Instance.new("TextLabel")
			n.Name = "PlayerName_" .. plr.Name
			n.AnchorPoint = Vector2.new(0.5, 1)
			n.Size = UDim2.fromOffset(100, 28)
			n.BackgroundTransparency = 1
			n.Text = plr.Name
			n.TextColor3 = Color3.fromRGB(255, 200, 80)
			n.Font = Enum.Font.GothamBold
			n.TextSize = 9
			n.TextStrokeTransparency = 0.5
			n.TextYAlignment = Enum.TextYAlignment.Bottom
			n.Visible = false
			n.ZIndex = 65
			n.Parent = frame

			return { arrow = a, stroke = s, name = n }
		end

		local function removeOtherMarker(plr)
			local data = otherMarkers[plr]
			if data then
				if data.arrow then data.arrow:Destroy() end
				if data.name then data.name:Destroy() end
			end
			otherMarkers[plr] = nil
		end

		local function addOtherPlayer(plr)
			if plr == player or otherMarkers[plr] then return end
			otherMarkers[plr] = createOtherMarker(plr)
		end

		if self._showOtherPlayers then
			for _, plr in ipairs(Players:GetPlayers()) do addOtherPlayer(plr) end
			table.insert(self._connections, Players.PlayerAdded:Connect(function(plr)
				if self._showOtherPlayers then addOtherPlayer(plr) end
			end))
			table.insert(self._connections, Players.PlayerRemoving:Connect(function(plr)
				removeOtherMarker(plr)
				if self._followedPlayer == plr then
					self:FollowTarget(player)
				end
			end))
		end

		-- السحب لتحريك الخريطة
		local dragging = false
		local dragStartPos = Vector2.zero
		local dragStartFocus = Vector3.zero
		local dragType = nil

		table.insert(self._connections, viewport.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				if self._followPlayer then return end
				dragging = true
				dragStartPos = Vector2.new(input.Position.X, input.Position.Y)
				dragStartFocus = lastFocusPos
				dragType = input.UserInputType
			end
		end))

		table.insert(self._connections, UserInputService.InputChanged:Connect(function(input)
			if not dragging or self._followPlayer then
				dragging = false
				dragType = nil
				return
			end
			local isMove = (dragType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) or (dragType == Enum.UserInputType.Touch and input.UserInputType == Enum.UserInputType.Touch)
			if not isMove then return end

			local currentPos = Vector2.new(input.Position.X, input.Position.Y)
			local delta = currentPos - dragStartPos
			local viewSize = 2 * currentHeight * math.tan(math.rad(vpCamera.FieldOfView) * 0.5)
			local worldPerPixel = viewSize / size

			local worldDelta = vpCamera.CFrame.RightVector * (-delta.X * worldPerPixel) + vpCamera.CFrame.UpVector * (delta.Y * worldPerPixel)
			lastFocusPos = Vector3.new(dragStartFocus.X + worldDelta.X, 0, dragStartFocus.Z + worldDelta.Z)
		end))

		table.insert(self._connections, UserInputService.InputEnded:Connect(function(input)
			if dragging and input.UserInputType == dragType then
				dragging = false
				dragType = nil
			end
		end))

		local cleanupAccumulator = 0

		-- الحلقة الرئيسية
		table.insert(self._connections, RunService.RenderStepped:Connect(function(dt)
			if self._destroyed or not self._enabled then return end

			-- التكبير السلس
			if math.abs(currentHeight - targetHeight) > 0.05 then
				currentHeight = currentHeight + (targetHeight - currentHeight) * math.min(dt * zoomSpeed, 1)
			else
				currentHeight = targetHeight
			end

			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local cam = workspace.CurrentCamera
			if not root or not cam then return end

			local camYaw = math.atan2(-cam.CFrame.LookVector.X, -cam.CFrame.LookVector.Z)
			local charYaw = math.atan2(-root.CFrame.LookVector.X, -root.CFrame.LookVector.Z)

			local focusRoot = root
			local viewYaw = camYaw

			if self._followPlayer then
				local targetChar = self._followedPlayer and self._followedPlayer.Character
				local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")

				if targetRoot then
					focusRoot = targetRoot
				else
					self:FollowTarget(player)
				end

				if self._rotateWithPlayer then
					viewYaw = math.atan2(-focusRoot.CFrame.LookVector.X, -focusRoot.CFrame.LookVector.Z)
				end

				lastFocusPos = Vector3.new(focusRoot.Position.X, 0, focusRoot.Position.Z)

				if self._dynamicZoom then
					local speed = (focusRoot.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
					local speedRatio = math.clamp(speed / 50, 0, 0.01) 
					targetHeight = minHeight + (maxHeight - minHeight) * speedRatio
				end
			end

			-- حلقة التنظيف للخريطة بالكامل (جدران + عربات)
			cleanupAccumulator = cleanupAccumulator + dt
			if cleanupAccumulator >= 1 then
				cleanupAccumulator = 0
				local counterChanged = false
				for i = #mapEntries, 1, -1 do
					local entry = mapEntries[i]
					-- 🆕 التحقق من الـ workspace
					if not entry.source or not entry.source.Parent or not entry.source:IsDescendantOf(workspace) then
						entry.clone:Destroy()
						table.remove(mapEntries, i)
						if entry.isCart then
							for j = #cartEntries, 1, -1 do
								if cartEntries[j] == entry then
									table.remove(cartEntries, j)
									counterChanged = true
									break
								end
							end
						end
					end
				end
				if counterChanged then updateCartCounter() end
			end

			-- تحديث العربات فقط عند تفعيل Live
			if self._realtime then
				self._realtimeAccumulator = self._realtimeAccumulator + dt
				if self._realtimeAccumulator >= self._realtimeInterval then
					self._realtimeAccumulator = 0
					local oldCount = #cartEntries
					updateCartsOnly(cartEntries, mapEntries) 
					if #cartEntries ~= oldCount then
						updateCartCounter()
					end
				end
			end

			-- تحديث الكاميرا
			local focusPos = Vector3.new(lastFocusPos.X, currentHeight, lastFocusPos.Z)
			vpCamera.CFrame = CFrame.new(focusPos)
				* CFrame.Angles(0, self._rotateWithCamera and viewYaw or 0, 0)
				* CFrame.Angles(-math.pi * 0.5, 0, 0)

			local viewSize = 2 * currentHeight * math.tan(math.rad(vpCamera.FieldOfView) * 0.5)
			local camRight, camUp = vpCamera.CFrame.RightVector, vpCamera.CFrame.UpVector

			-- سهم اللاعب المحلي
			playerArrow.Rotation = -math.deg(charYaw - (self._rotateWithCamera and viewYaw or 0))

			local isLocalFocused = self._followPlayer and (self._followedPlayer == player)

			if isLocalFocused then
				playerArrow.Position = UDim2.fromScale(0.5, 0.5)
				playerArrow.TextColor3 = Color3.fromRGB(255, 255, 255)
				arrowStroke.Color = Color3.fromRGB(0, 120, 180)
			else
				local relPos = root.Position - focusPos
				local rawX = 0.5 + relPos:Dot(camRight) / viewSize
				local rawY = 0.5 - relPos:Dot(camUp) / viewSize
				local nx = math.clamp(rawX, 0.04, 0.96)
				local ny = math.clamp(rawY, 0.04, 0.96)
				local offScreen = (nx ~= rawX) or (ny ~= rawY)

				playerArrow.Position = UDim2.new(nx, 0, ny, 0)
				playerArrow.TextColor3 = offScreen and Color3.fromRGB(255, 180, 60) or Color3.fromRGB(255, 255, 255)
				arrowStroke.Color = offScreen and Color3.fromRGB(180, 100, 0) or Color3.fromRGB(0, 120, 180)
			end

			-- تحديث النص للاعب المحلي
			if self._showNames then
				local speed = math.floor((root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude)
				local height = math.floor(root.Position.Y)
				playerNameLabel.Text = string.format("%s\n⚡ %d | 📍 %d", player.Name, speed, height)
				playerNameLabel.Position = UDim2.new(playerArrow.Position.X.Scale, 0, playerArrow.Position.Y.Scale, -12)
				playerNameLabel.Visible = true
			else
				playerNameLabel.Visible = false
			end

			-- أسهم وأسماء اللاعبين الآخرين
			local listTarget = (getMinimapTargetPlayer and getMinimapTargetPlayer()) or nil
			for plr, data in pairs(otherMarkers) do
				local c = plr.Character
				local r = c and c:FindFirstChild("HumanoidRootPart")
				local hum = c and c:FindFirstChildOfClass("Humanoid")

				if r and hum and hum.Health > 0 then
					local rel = r.Position - focusPos
					local px = 0.5 + rel:Dot(camRight) / viewSize
					local py = 0.5 - rel:Dot(camUp) / viewSize

					if px < 0.02 or px > 0.98 or py < 0.02 or py > 0.98 then
						data.arrow.Visible = false
						if data.name then data.name.Visible = false end
					else
						data.arrow.Visible = true
						data.arrow.Position = UDim2.new(px, 0, py, 0)
						data.arrow.Rotation = -math.deg(math.atan2(-r.CFrame.LookVector.X, -r.CFrame.LookVector.Z) - (self._rotateWithCamera and viewYaw or 0))

						if listTarget == plr then
							data.arrow.TextColor3 = Color3.fromRGB(255, 60, 60)
							data.stroke.Color = Color3.fromRGB(180, 0, 0)
						elseif self._followPlayer and self._followedPlayer == plr then
							data.arrow.TextColor3 = Color3.fromRGB(120, 255, 180)
							data.stroke.Color = Color3.fromRGB(80, 255, 150)
						else
							data.arrow.TextColor3 = Color3.fromRGB(255, 200, 80)
							data.stroke.Color = Color3.fromRGB(160, 100, 0)
						end

						if self._showNames and data.name then
							local speed = math.floor((r.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude)
							local height = math.floor(r.Position.Y)
							data.name.Text = string.format("%s\n⚡ %d | 📍 %d", plr.Name, speed, height)
							data.name.Position = UDim2.new(px, 0, py, -10)
							data.name.Visible = true
						elseif data.name then
							data.name.Visible = false
						end
					end
				else
					data.arrow.Visible = false
					if data.name then data.name.Visible = false end
				end
			end
		end))

		function self:SetEnabled(v) self._enabled = (v == true) frame.Visible = self._enabled end
		
		function self:SetRealtime(v) 
			self._realtime = (v == true) 
			if self._realtime then 
				mapEntries, cartEntries = cloneMapIntoViewport(viewport, false) 
				self._realtimeAccumulator = 0 
			else
				for _, entry in ipairs(cartEntries) do
					if entry.clone then
						entry.clone:Destroy()
					end
				end
				table.clear(cartEntries)
				
				for i = #mapEntries, 1, -1 do
					if mapEntries[i].isCart then
						table.remove(mapEntries, i)
					end
				end
			end 
			updateCartCounter()
			updateRealtimeVisual() 
		end

		function self:FollowTarget(targetPlr)
			if not targetPlr then return end
			self._followPlayer = true
			self._followedPlayer = targetPlr
			updateFollowVisual()
			dragging = false
		end

		function self:SetFollowPlayer(v) 
			self._followPlayer = (v == true) 
			if self._followPlayer then
				self._followedPlayer = player
			end
			updateFollowVisual() 
			dragging = false 
			if self._followPlayer then 
				local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") 
				if r then lastFocusPos = Vector3.new(r.Position.X, 0, r.Position.Z) end 
			end 
		end

		function self:ToggleFollowPlayer() self:SetFollowPlayer(not self._followPlayer) end
		function self:SetShowOtherPlayers(v) self._showOtherPlayers = (v == true) if self._showOtherPlayers then for _, plr in ipairs(Players:GetPlayers()) do addOtherPlayer(plr) end else for plr, _ in pairs(otherMarkers) do removeOtherMarker(plr) end end end
		function self:GetShowOtherPlayers() return self._showOtherPlayers end
		function self:GetRealtime() return self._realtime end
		function self:SetRealtimeSpeed(speed) self._realtimeSpeed = math.clamp(speed or 1, 0.1, 10) end
		function self:GetRealtimeSpeed() return self._realtimeSpeed end
		
		function self:Refresh() 
			mapEntries, cartEntries = cloneMapIntoViewport(viewport, not self._realtime) 
			updateCartCounter()
		end

		function self:SetNamesVisible(v)
			self._showNames = (v == true)
			updateNamesVisual()
			if not self._showNames then
				playerNameLabel.Visible = false
				for plr, data in pairs(otherMarkers) do
					if data.name then data.name.Visible = false end
				end
			end
		end
		function self:GetNamesVisible() return self._showNames end
		function self:TogglerNames() self:SetNamesVisible(not self._showNames) end

		function self:Destroy()
			if self._destroyed then return end
			self._destroyed = true
			for _, conn in ipairs(self._connections) do if conn.Connected then conn:Disconnect() end end
			table.clear(self._connections)
			for plr, data in pairs(otherMarkers) do 
				if data.arrow then data.arrow:Destroy() end
				if data.name then data.name:Destroy() end
			end
			table.clear(otherMarkers)
			if frame and frame.Parent then frame:Destroy() end
		end

		return self
	end
	return Map
end)()

-- ========= MINI-MAP MOUNT =========
local miniMapInstance = nil
local miniMapGui = nil

local function mountMiniMap()
	if miniMapInstance and not miniMapInstance._destroyed then return end
	miniMapGui = Instance.new("ScreenGui")
	miniMapGui.Name = "OVERLOAD MiniMap"
	miniMapGui.ResetOnSpawn = false
	miniMapGui.IgnoreGuiInset = true
	miniMapGui.DisplayOrder = 998
	miniMapGui.Parent = playerGui
	miniMapInstance = TopDownMiniMap.new({ Parent = miniMapGui })
end

local function unmountMiniMap()
	if miniMapInstance then
		pcall(function() miniMapInstance:Destroy() end)
		miniMapInstance = nil
	end
	if miniMapGui then
		if miniMapGui.Parent then miniMapGui:Destroy() end
		miniMapGui = nil
	end
end

-- ========= STATE =========
local state = {
	fov         = 85, targetLock = false, autoPlay = false,
	attackRange = 10, flyHeight = 99, speed = 500,
	chaseMode = "behind",  -- الافتراضي BEHIND
	behindHeight = 25, behindDistance = 35,
	orbitRadius = 40, orbitHeight = 25, orbitSpeed = 90,
	orbitAngle = 0, lastOrbitTick = 0,
	safeDistance = 5, minSeatDistance = 25,
	maxSeatFromVehicle = 40,
	lookAt3D = true, offX = 0, offY = -90, offZ = 0,
	cameraToTarget = false, cameraToTargetVehicleSeatOnly = true,
	raycastD = false,
	straightOnlyD = true, straightMinSpeed = 5, straightMaxTurn = 0.5,
	lockedTarget = nil, lockedSeat = nil, ignoreWalkers = true, ignorePassengers = false,
	autoZRoll = false, autoZDivisor = 22, autoZDistWeight = 0,
	autoZBallistic = false, autoZPredict = true, projectileSpeed = 20,
	autoLock = true, closestTarget = false, manualFly = false,
	useFov = false, autoTargetPSeat = false, destroyed = false,
	autoGetSeat = false, getSeatStage = 0, getSeatTarget = nil,
	getSeatSearchStart = 0, getSeatEWaitStart = 0, playerList = false,
	listPosition = "left",
	stuckTeleport = false, stuckTimeout = 5, teleportHeight = 150,
	stuckTimer = 0, lastStuckPos = nil, lastStuckCheck = nil,
	shootTeleport = false, shootCooldown = 0, shootFollowing = false,
	shootInterval = 0.03,
	shootSeqFrontDist = 15, shootSeqAboveDist = 15, shootSeqBehindDist = 15,
	shootSeqDelay = 0.3,
	noCollision = true,
	noCollisionAutoOnly = true,
	noCollisionDriverOnly = true,
	smoothChase = true, springResponsiveness = 30,
	highlightEnabled = true,
	highlightDefaultColor = Color3.fromRGB(255, 255, 255),
	highlightLockedColor = Color3.fromRGB(255, 65, 65),
	highlightLockedDistinct = true,
	rgbBorderEnabled = true,
	hideUIKey = "K", autoKey = "F", playerListKey = "R",
	camKey = "C", flyKey = "V", flyUpKey = "Q", flyDownKey = "E",
	cruiseKey = "Z",
	cruiseIncKey = "Two",
	cruiseDecKey = "One",
	cruiseTargetSpeed = 10,
	cruiseAutoCancelWS = true,
	cruiseSpeedStep = 5,
	cruiseLoadComp  = 5,
	cruiseKp        = 0.25,
	cruiseSmoothing = 0.15,
	cruiseHz        = 60,
}
getMinimapTargetPlayer = function()
	return state.lockedTarget
end
local isCapturingKeybind = false
local cancelActiveKeybindCapture

local CONFIG_FILE = "Overload_Config.json"
local CONFIG_RUNTIME_KEYS = {
	autoPlay = true, destroyed = true, manualFly = true,
	orbitAngle = true, lastOrbitTick = true, offZ = true,
	lockedTarget = true, lockedSeat = true,
	getSeatStage = true, getSeatTarget = true,
	getSeatSearchStart = true, getSeatEWaitStart = true,
	stuckTimer = true, lastStuckPos = true, lastStuckCheck = true,
	shootCooldown = true, shootFollowing = true, shootInterval = true,
}
local STATE_CONFIG_DEFAULTS = {}
for key, value in pairs(state) do
	if not CONFIG_RUNTIME_KEYS[key] then
		STATE_CONFIG_DEFAULTS[key] = value
	end
end

local function getResetConfigValue(key)
	if type(key) == "function" then return key() end
	if key == "stabilizerEnabled" then return true end
	if STATE_CONFIG_DEFAULTS[key] ~= nil then return STATE_CONFIG_DEFAULTS[key] end
	if state[key] ~= nil then return state[key] end
	if TrainAPI and TrainAPI.DEFAULTS then return TrainAPI.DEFAULTS[key] end
	return nil
end

local CONFIG_SLIDER_RANGES = {
	fov = {30, 360}, flyHeight = {2, 99}, behindDistance = {5, 99},
	behindHeight = {5, 99}, orbitRadius = {5, 100}, orbitHeight = {5, 100},
	orbitSpeed = {10, 360}, speed = {5, 500}, stuckTimeout = {1, 15},
	teleportHeight = {50, 500}, shootSeqFrontDist = {1, 100},
	shootSeqAboveDist = {1, 100}, shootSeqBehindDist = {1, 100},
	shootSeqDelay = {0.1, 3}, offX = {-180, 180}, offY = {-180, 180},
	autoZDivisor = {1, 30}, autoZDistWeight = {0, 20},
	cruiseTargetSpeed = {0, 60},
	cruiseSpeedStep = {1, 20},
}
local TRAIN_CONFIG_RANGES = {
	MAGNET_FORCE = {0, 6000}, MAGNET_FORCE_DOWN = {0, 6000},
	VELY_THRESHOLD = {0, 100}, OFFSET_MIN_Y = {-10, 10},
	OFFSET_MAX_Y = {-10, 10}, MAX_SPEED = {1, 500},
	SPEED_CURVE = {0.2, 5}, OFFSET_LERP = {0.5, 30},
	SIT_DELAY = {0.05, 5}, FLY_SPEED = {0.1, 20}, VFLY_SPEED = {0.1, 20},
}
local CONFIG_STRING_VALUES = {
	chaseMode = {above = true, behind = true, orbit = true},
	listPosition = {top = true, bottom = true, left = true, right = true},
}
local CONFIG_KEYBIND_KEYS = {
	hideUIKey = true, autoKey = true, playerListKey = true,
	camKey = true, flyKey = true, flyUpKey = true, flyDownKey = true,
	cruiseKey = true, cruiseIncKey = true, cruiseDecKey = true,
}
local VALID_KEYBIND_NAMES = {}
for _, keyCode in ipairs(Enum.KeyCode:GetEnumItems()) do
	if keyCode ~= Enum.KeyCode.Unknown and keyCode ~= Enum.KeyCode.Escape then
		VALID_KEYBIND_NAMES[keyCode.Name] = true
	end
end
local loadedConfig
local configSaveGeneration = 0

local function decodeConfigValue(key, default, value)
	if typeof(default) == "Color3" then
		if type(value) ~= "table" or type(value.r) ~= "number"
			or type(value.g) ~= "number" or type(value.b) ~= "number"
			or value.r ~= value.r or value.g ~= value.g or value.b ~= value.b
			or value.r < 0 or value.r > 1
			or value.g < 0 or value.g > 1
			or value.b < 0 or value.b > 1 then
			return nil
		end
		return Color3.new(value.r, value.g, value.b)
	end
	if type(value) ~= type(default) then return nil end
	if type(value) == "number" then
		if value ~= value or value == math.huge or value == -math.huge then
			return nil
		end
		local range = CONFIG_SLIDER_RANGES[key]
		if range and (value < range[1] or value > range[2]) then
			return nil
		end
	elseif type(value) == "string" then
		local allowed = CONFIG_STRING_VALUES[key]
		if allowed and not allowed[value] then
			return nil
		end
		if CONFIG_KEYBIND_KEYS[key] and not VALID_KEYBIND_NAMES[value] then
			return nil
		end
	end
	return value
end

local function readConfig()
	if type(isfile) ~= "function" or type(readfile) ~= "function" then return nil end
	local existsOk, exists = pcall(isfile, CONFIG_FILE)
	if not existsOk or not exists then return nil end
	local readOk, contents = pcall(readfile, CONFIG_FILE)
	if not readOk or type(contents) ~= "string" then return nil end
	local decodeOk, config = pcall(function()
		return HttpService:JSONDecode(contents)
	end)
	if decodeOk and type(config) == "table" then return config end
	return nil
end

local function saveConfig()
	if type(writefile) ~= "function" then return end
	local config = {state = {}, train = {}}
	for key, default in pairs(STATE_CONFIG_DEFAULTS) do
		local value = state[key]
		if typeof(default) == "Color3" and typeof(value) == "Color3" then
			config.state[key] = {r = value.R, g = value.G, b = value.B}
		elseif type(value) == type(default) then
			config.state[key] = value
		end
	end
	if TrainAPI and TrainAPI.CFG then
		for key, value in pairs(TrainAPI.CFG) do
			if type(value) == "boolean" or type(value) == "number" then
				config.train[key] = value
			end
		end
		config.train.stabilizerEnabled = TrainAPI.isStabEnabled()
	end

	local encodeOk, contents = pcall(function()
		return HttpService:JSONEncode(config)
	end)
	if not encodeOk then return end
	pcall(writefile, CONFIG_FILE, contents)
end

local function scheduleConfigSave()
	if type(writefile) ~= "function" then return end
	configSaveGeneration = configSaveGeneration + 1
	local generation = configSaveGeneration
	task.delay(0.35, function()
		if generation == configSaveGeneration then saveConfig() end
	end)
end

loadedConfig = readConfig()
if loadedConfig and type(loadedConfig.state) == "table" then
	for key, default in pairs(STATE_CONFIG_DEFAULTS) do
		local value = decodeConfigValue(key, default, loadedConfig.state[key])
		if value ~= nil then state[key] = value end
	end
end

local highlightManager = {}

function highlightManager.getColor(isLocked)
	if isLocked and state.highlightLockedDistinct then
		return state.highlightLockedColor
	end
	return state.highlightDefaultColor
end

function highlightManager.apply(model, isLocked)
	if not model or not model:IsA("Model") then return end
	local highlight = model:FindFirstChild("OverloadHighlight")
	if not state.highlightEnabled or not state.playerList then
		if highlight and highlight:IsA("Highlight") then highlight:Destroy() end
		return
	end
	if highlight and not highlight:IsA("Highlight") then
		highlight:Destroy()
		highlight = nil
	end
	if not highlight then
		highlight = Instance.new("Highlight")
		highlight.Name = "OverloadHighlight"
		highlight.Parent = model
	end
	local color = highlightManager.getColor(isLocked)
	highlight.FillColor = color
	highlight.OutlineColor = color
	highlight.FillTransparency = 0.5
	highlight.OutlineTransparency = 0
end

function highlightManager.clearAll()
	for _, instance in ipairs(game:GetDescendants()) do
		if instance:IsA("Highlight") and instance.Name == "OverloadHighlight" then
			instance:Destroy()
		end
	end
end

local _connections = {}
local function track(conn) table.insert(_connections, conn) return conn end

local COLORS = {
	bg = Color3.fromRGB(13, 13, 20), panel = Color3.fromRGB(20, 20, 32),
	card = Color3.fromRGB(28, 28, 44), cardHover = Color3.fromRGB(38, 38, 58),
	accent = Color3.fromRGB(139, 92, 246), accent2 = Color3.fromRGB(6, 182, 212),
	success = Color3.fromRGB(34, 197, 94), warning = Color3.fromRGB(245, 158, 11),
	danger = Color3.fromRGB(239, 68, 68), text = Color3.fromRGB(248, 250, 252),
	textMuted = Color3.fromRGB(148, 163, 184), border = Color3.fromRGB(42, 42, 62),
}

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "OVERLOAD UI V1.1"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 999
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- ========= NOTIFICATIONS =========
local notifyContainer = Instance.new("Frame")
notifyContainer.Size = UDim2.new(0, 300, 1, -20)
notifyContainer.Position = UDim2.new(1, -310, 0, 10)
notifyContainer.BackgroundTransparency = 1
notifyContainer.ZIndex = 999
notifyContainer.Parent = screenGui
local notifyLayout = Instance.new("UIListLayout")
notifyLayout.Padding = UDim.new(0, 6)
notifyLayout.VerticalAlignment = Enum.VerticalAlignment.Top
notifyLayout.Parent = notifyContainer

local function notify(text, type)
	local color = COLORS.accent
	if type == "success" then color = COLORS.success
	elseif type == "warning" then color = COLORS.warning
	elseif type == "danger" then color = COLORS.danger end

	local toast = Instance.new("Frame")
	toast.Size = UDim2.new(1, 0, 0, 38)
	toast.BackgroundColor3 = COLORS.card
	toast.BackgroundTransparency = 0.1
	toast.ZIndex = 1000
	toast.Parent = notifyContainer
	Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = color; stroke.Thickness = 1.5; stroke.Parent = toast

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(0, 3, 1, -8)
	bar.Position = UDim2.new(0, 4, 0, 4)
	bar.BackgroundColor3 = color; bar.BorderSizePixel = 0
	bar.ZIndex = 1001; bar.Parent = toast
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -20, 1, 0)
	label.Position = UDim2.new(0, 14, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = COLORS.text
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 11
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 1001; label.Parent = toast

	local uiScale = Instance.new("UIScale")
	uiScale.Scale = 0; uiScale.Parent = toast
	TweenService:Create(uiScale, TweenInfo.new(0.28, Enum.EasingStyle.Back), {Scale = 1}):Play()

	task.delay(2.5, function()
		if not toast or not toast.Parent then return end
		TweenService:Create(uiScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0}):Play()
		task.wait(0.25)
		if toast.Parent then toast:Destroy() end
	end)
end

-- ========= MAIN FRAME =========
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 360, 0, 740)
mainFrame.Position = UDim2.new(0.5, -180, 0.5, -370)
mainFrame.BackgroundColor3 = COLORS.panel
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.ZIndex = 1
mainFrame.Parent = screenGui
mainFrame.Visible = false
local menuScale = Instance.new("UIScale")
menuScale.Scale = 0.9
menuScale.Parent = mainFrame
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)
local edgeColors = ColorSequence.new{
	ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 211, 238)),
	ColorSequenceKeypoint.new(0.17, Color3.fromRGB(59, 130, 246)),
	ColorSequenceKeypoint.new(0.34, Color3.fromRGB(139, 92, 246)),
	ColorSequenceKeypoint.new(0.51, Color3.fromRGB(236, 72, 153)),
	ColorSequenceKeypoint.new(0.68, Color3.fromRGB(249, 115, 22)),
	ColorSequenceKeypoint.new(0.85, Color3.fromRGB(163, 230, 53)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(34, 211, 238)),
}
local edgeGlow = Instance.new("UIStroke")
edgeGlow.Color = Color3.new(1, 1, 1)
edgeGlow.Thickness = 5
edgeGlow.Transparency = 0.82
edgeGlow.Parent = mainFrame
local edgeGlowGradient = Instance.new("UIGradient")
edgeGlowGradient.Color = edgeColors
edgeGlowGradient.Parent = edgeGlow

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.new(1, 1, 1)
mainStroke.Thickness = 1.5
mainStroke.Transparency = 0.08
mainStroke.Parent = mainFrame
local mainStrokeGradient = Instance.new("UIGradient")
mainStrokeGradient.Color = edgeColors
mainStrokeGradient.Parent = mainStroke

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 62)
header.BackgroundColor3 = COLORS.bg
header.BorderSizePixel = 0
header.ZIndex = 2
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 14)

local headerGrad = Instance.new("UIGradient")
headerGrad.Color = ColorSequence.new{
	ColorSequenceKeypoint.new(0, COLORS.accent),
	ColorSequenceKeypoint.new(0.5, COLORS.accent2),
	ColorSequenceKeypoint.new(1, COLORS.accent),
}
headerGrad.Transparency = NumberSequence.new{
	NumberSequenceKeypoint.new(0, 0.85),
	NumberSequenceKeypoint.new(0.5, 0.7),
	NumberSequenceKeypoint.new(1, 0.85),
}
headerGrad.Parent = header

local statusDot = Instance.new("Frame")
statusDot.Size = UDim2.new(0, 8, 0, 8)
statusDot.Position = UDim2.new(0, 18, 0.5, -4)
statusDot.BackgroundColor3 = COLORS.textMuted
statusDot.BorderSizePixel = 0
statusDot.ZIndex = 3; statusDot.Parent = header
Instance.new("UICorner", statusDot).CornerRadius = UDim.new(1, 0)
local statusGlow = Instance.new("UIStroke")
statusGlow.Color = COLORS.textMuted
statusGlow.Thickness = 2
statusGlow.Transparency = 0.6
statusGlow.Parent = statusDot

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -160, 1, 0)
title.Position = UDim2.new(0, 32, 0, 0)
title.BackgroundTransparency = 1
title.Text = "⚡ OVERLOAD UI V1.1"
title.TextColor3 = COLORS.text
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 3; title.Parent = header

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(1, -160, 0, 14)
subtitle.Position = UDim2.new(0, 32, 0, 34)
subtitle.BackgroundTransparency = 1
local function updateKeybindSubtitle()
	subtitle.Text = string.format(
		"%s=Hide · %s=Auto · %s=List · %s=Cam · %s=Fly · Drag",
		state.hideUIKey, state.autoKey, state.playerListKey,
		state.camKey, state.flyKey
	)
end
updateKeybindSubtitle()
subtitle.TextColor3 = COLORS.textMuted
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 10
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.ZIndex = 3; subtitle.Parent = header

local statsLabel = Instance.new("TextLabel")
statsLabel.Size = UDim2.new(0, -120, 0, 16)
statsLabel.Position = UDim2.new(1, -268, 0, 8)
statsLabel.BackgroundTransparency = 1
statsLabel.Text = "FPS: 60 | P: 0"
statsLabel.TextColor3 = COLORS.accent2
statsLabel.Font = Enum.Font.GothamBold
statsLabel.TextSize = 10
statsLabel.TextXAlignment = Enum.TextXAlignment.Right
statsLabel.ZIndex = 3; statsLabel.Parent = header

local clockLabel = Instance.new("TextLabel")
clockLabel.Name = "ClockLabel"
clockLabel.Size = UDim2.new(0, 90, 0, 16)
clockLabel.Position = UDim2.new(1, -263, 0, 8) -- بجانب statsLabel مباشرة نحو اليمين
clockLabel.BackgroundTransparency = 1
clockLabel.Text = "00:00:00"
clockLabel.TextColor3 = COLORS.accent2 -- أبيض/فاتح لتمييزه عن لون FPS
clockLabel.Font = Enum.Font.GothamBold
clockLabel.TextSize = 10
clockLabel.TextXAlignment = Enum.TextXAlignment.Left
clockLabel.ZIndex = 3
clockLabel.Parent = header

-- تحديث الساعة كل ثانية بتوقيت جهاز اللاعب (12 ساعة AM/PM)
task.spawn(function()
	while clockLabel and clockLabel.Parent do
		if state and state.destroyed then break end
		clockLabel.Text = "TIME: " .. os.date("%I:%M:%S %p")
		task.wait(1)
	end
end)

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 26, 0, 26)
minBtn.Position = UDim2.new(1, -62, 0.5, -13)
minBtn.BackgroundColor3 = COLORS.card
minBtn.Text = "-"
minBtn.TextColor3 = COLORS.text
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 15
minBtn.ZIndex = 3; minBtn.Parent = header
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 26, 0, 26)
closeBtn.Position = UDim2.new(1, -32, 0.5, -13)
closeBtn.BackgroundColor3 = COLORS.danger
closeBtn.Text = "X"
closeBtn.TextColor3 = COLORS.text
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 18
closeBtn.ZIndex = 3; closeBtn.Parent = header
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

task.spawn(function()
	local frames, last = 0, tick()
	while not state.destroyed do
		RunService.RenderStepped:Wait()
		frames = frames + 1
		local now = tick()
		if state.rgbBorderEnabled and mainStroke.Parent and edgeGlow.Parent then
			local rotation = (now * 16) % 360
			mainStrokeGradient.Rotation = rotation
			edgeGlowGradient.Rotation = rotation
		end
		if now - last >= 1 then
			local fps = math.floor(frames / (now - last))
			frames, last = 0, now
			pcall(function()
				statsLabel.Text = string.format("FPS: %d | P: %d", fps, #Players:GetPlayers())
			end)
		end
	end
end)

-- ========= TABS =========
local searchInput
local sectionCategories = {}
local sectionCollapsed  = {}
local sectionOwner      = {}
local tabButtons        = {}
local activeTab         = "combat"
local uiLayoutOrder     = 0
local body, bodyScale, bodyTween

local function switchTab(tabName)
	local changedTab = activeTab ~= tabName
	activeTab = tabName
	for name, btn in pairs(tabButtons) do
		TweenService:Create(btn, TweenInfo.new(0.2), {
			BackgroundColor3 = (name == tabName) and COLORS.accent or COLORS.card
		}):Play()
	end
	local q = ""
	if searchInput then q = searchInput.Text:lower() end
	for cat, objs in pairs(sectionCategories) do
		for _, obj in ipairs(objs) do
			if obj and obj.Parent then
				local owner = sectionOwner[obj]
				local collapsed = owner and sectionCollapsed[owner]
				if q ~= "" then
					local lbl = obj:FindFirstChildWhichIsA("TextLabel")
					local text = lbl and lbl.Text:lower() or ""
					local searchMatch = text:find(q, 1, true) ~= nil
					if owner then
						local pLbl = owner:FindFirstChildWhichIsA("TextLabel")
						local pMatch = pLbl and pLbl.Text:lower():find(q, 1, true) ~= nil
						obj.Visible = searchMatch or pMatch
					else
						local anyChild = false
						for _, child in ipairs(sectionCategories[cat]) do
							if sectionOwner[child] == obj then
								local cLbl = child:FindFirstChildWhichIsA("TextLabel")
								if cLbl and cLbl.Text:lower():find(q, 1, true) then anyChild = true; break end
							end
						end
						obj.Visible = searchMatch or anyChild
					end
				else
					obj.Visible = (cat == tabName) and not collapsed
				end
			end
		end
	end
	if changedTab and bodyScale then
		if bodyTween then bodyTween:Cancel() end
		bodyScale.Scale = 0.97
		bodyTween = TweenService:Create(
			bodyScale,
			TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{Scale = 1}
		)
		local tween = bodyTween
		tween.Completed:Connect(function()
			if bodyTween == tween then bodyTween = nil end
		end)
		tween:Play()
	end
end

local tabsBar = Instance.new("Frame")
tabsBar.Size = UDim2.new(1, -20, 0, 32)
tabsBar.Position = UDim2.new(0, 10, 0, 55) -- ملاصق للشريط العلوي مباشرة (header ينتهي عند Y = 62)
tabsBar.BackgroundColor3 = COLORS.bg
tabsBar.BorderSizePixel = 0
tabsBar.ZIndex = 3; tabsBar.Parent = mainFrame
Instance.new("UICorner", tabsBar).CornerRadius = UDim.new(0, 8)

local tabsLayout = Instance.new("UIListLayout")
tabsLayout.FillDirection = Enum.FillDirection.Horizontal
tabsLayout.Padding = UDim.new(0, 4)
tabsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
tabsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
tabsLayout.Parent = tabsBar

local tabs = {
	{name = "combat",   label = "Combat"},
	{name = "vehicle",  label = "Vehicle"},
	{name = "target",   label = "Target"},
	{name = "settings", label = "Settings"},
}
for _, t in ipairs(tabs) do
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 78, 0, 26)
	btn.BackgroundColor3 = COLORS.card
	btn.Text = t.label
	btn.TextColor3 = COLORS.text
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 10
	btn.AutoButtonColor = false
	btn.ZIndex = 4; btn.Parent = tabsBar
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
	local tabName, tabLabel = t.name, t.label
	btn.MouseEnter:Connect(function()
		if activeTab ~= tabName then
			TweenService:Create(btn, TweenInfo.new(0.14), {BackgroundColor3 = COLORS.cardHover}):Play()
		end
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.14), {
			BackgroundColor3 = activeTab == tabName and COLORS.accent or COLORS.card
		}):Play()
	end)
	btn.Activated:Connect(function()
		switchTab(tabName)
		notify("Switched to " .. tabLabel, "success")
	end)
	tabButtons[t.name] = btn
end

local searchBox = Instance.new("Frame")
searchBox.Size = UDim2.new(1, -20, 0, 30)
searchBox.Position = UDim2.new(0, 10, 0, 92) -- مرفوع ليتناسق مع tabsBar مباشرة
searchBox.BackgroundColor3 = COLORS.card
searchBox.BorderSizePixel = 0
searchBox.ZIndex = 3; searchBox.Parent = mainFrame
Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 8)

local searchIcon = Instance.new("TextLabel")
searchIcon.Size = UDim2.new(0, 24, 1, 0)
searchIcon.Position = UDim2.new(0, 6, 0, 0)
searchIcon.BackgroundTransparency = 1
searchIcon.Text = ""
searchIcon.TextSize = 12
searchIcon.ZIndex = 4; searchIcon.Parent = searchBox

searchInput = Instance.new("TextBox")
searchInput.Size = UDim2.new(1, -60, 1, 0)
searchInput.Position = UDim2.new(0, 30, 0, 0)
searchInput.BackgroundTransparency = 1
searchInput.PlaceholderText = "Search settings..."
searchInput.PlaceholderColor3 = COLORS.textMuted
searchInput.Text = ""
searchInput.TextColor3 = COLORS.text
searchInput.Font = Enum.Font.Gotham
searchInput.TextSize = 11
searchInput.TextXAlignment = Enum.TextXAlignment.Left
searchInput.ClearTextOnFocus = false
searchInput.ZIndex = 4; searchInput.Parent = searchBox

local clearSearchBtn = Instance.new("TextButton")
clearSearchBtn.Size = UDim2.new(0, 24, 0, 24)
clearSearchBtn.Position = UDim2.new(1, -28, 0.5, -12)
clearSearchBtn.BackgroundColor3 = COLORS.cardHover
clearSearchBtn.Text = "X"
clearSearchBtn.TextColor3 = COLORS.text
clearSearchBtn.Font = Enum.Font.GothamBold
clearSearchBtn.TextSize = 14
clearSearchBtn.AutoButtonColor = false
clearSearchBtn.ZIndex = 4; clearSearchBtn.Parent = searchBox
Instance.new("UICorner", clearSearchBtn).CornerRadius = UDim.new(1, 0)
clearSearchBtn.Activated:Connect(function() searchInput.Text = "" end)

body = Instance.new("ScrollingFrame")
body.Size = UDim2.new(1, 0, 1, -146)
body.Position = UDim2.new(0, 0, 0, 125)
body.BackgroundTransparency = 1
body.BorderSizePixel = 0
body.CanvasSize = UDim2.new(0, 0, 0, 0)
body.AutomaticCanvasSize = Enum.AutomaticSize.Y
body.ScrollBarThickness = 5
body.ScrollBarImageColor3 = COLORS.accent
body.ScrollBarImageTransparency = 0.3
body.ScrollingDirection = Enum.ScrollingDirection.Y
body.ZIndex = 1; body.Parent = mainFrame
bodyScale = Instance.new("UIScale")
bodyScale.Parent = body

local bodyLayout = Instance.new("UIListLayout")
bodyLayout.Padding = UDim.new(0, 6)
bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
bodyLayout.Parent = body

local bodyPadding = Instance.new("UIPadding")
bodyPadding.PaddingTop = UDim.new(0, 10)
bodyPadding.PaddingBottom = UDim.new(0, 20)
bodyPadding.PaddingLeft = UDim.new(0, 10)
bodyPadding.PaddingRight = UDim.new(0, 10)
bodyPadding.Parent = body

local currentSectionContent = {}
local currentSectionWrapper = nil

local function makeSection(name, category)
	category = category or "settings"
	if not sectionCategories[category] then sectionCategories[category] = {} end
	uiLayoutOrder = uiLayoutOrder + 1
	local wrapper = Instance.new("Frame")
	wrapper.Size = UDim2.new(1, 0, 0, 30)
	wrapper.LayoutOrder = uiLayoutOrder
	wrapper.BackgroundColor3 = COLORS.bg
	wrapper.BorderSizePixel = 0
	wrapper.ZIndex = 2; wrapper.Parent = body
	Instance.new("UICorner", wrapper).CornerRadius = UDim.new(0, 8)
	local wStroke = Instance.new("UIStroke")
	wStroke.Color = COLORS.border
	wStroke.Thickness = 1
	wStroke.Transparency = 0.4
	wStroke.Parent = wrapper

	local accent = Instance.new("Frame")
	accent.Size = UDim2.new(0, 3, 1, -8)
	accent.Position = UDim2.new(0, 5, 0, 4)
	accent.BackgroundColor3 = COLORS.accent
	accent.BorderSizePixel = 0
	accent.ZIndex = 3; accent.Parent = wrapper
	Instance.new("UICorner", accent).CornerRadius = UDim.new(1, 0)

	local arrow = Instance.new("TextLabel")
	arrow.Size = UDim2.new(0, 20, 1, 0)
	arrow.Position = UDim2.new(1, -24, 0, 0)
	arrow.BackgroundTransparency = 1
	arrow.Text = "▼"
	arrow.TextColor3 = COLORS.accent
	arrow.Font = Enum.Font.GothamBold
	arrow.TextSize = 12
	arrow.ZIndex = 3; arrow.Parent = wrapper

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -50, 1, 0)
	label.Position = UDim2.new(0, 14, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = name
	label.TextColor3 = COLORS.text
	label.Font = Enum.Font.GothamBold
	label.TextSize = 11
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 3; label.Parent = wrapper

	local clickArea = Instance.new("TextButton")
	clickArea.Size = UDim2.new(1, 0, 1, 0)
	clickArea.BackgroundTransparency = 1
	clickArea.Text = ""
	clickArea.ZIndex = 4; clickArea.Parent = wrapper

	local content = {}
	table.insert(sectionCategories[category], wrapper)
	sectionCollapsed[wrapper] = false

	clickArea.Activated:Connect(function()
		local willShow = sectionCollapsed[wrapper]
		sectionCollapsed[wrapper] = not willShow
		TweenService:Create(
			arrow,
			TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{Rotation = willShow and 0 or -90}
		):Play()
		if searchInput and searchInput.Text ~= "" then
		else
			for _, obj in ipairs(content) do
				if obj and obj.Parent then obj.Visible = willShow end
			end
		end
	end)
	clickArea.MouseEnter:Connect(function()
		TweenService:Create(wrapper, TweenInfo.new(0.14), {BackgroundColor3 = COLORS.card}):Play()
	end)
	clickArea.MouseLeave:Connect(function()
		TweenService:Create(wrapper, TweenInfo.new(0.14), {BackgroundColor3 = COLORS.bg}):Play()
	end)

	currentSectionContent = content
	currentSectionWrapper = wrapper
end

local sliderRefreshers = {}

local function makeSlider(labelText, min, max, default, onChange, category, resetKey, resetScale)
	category = category or "settings"
	if not sectionCategories[category] then sectionCategories[category] = {} end
	uiLayoutOrder = uiLayoutOrder + 1
	local container = Instance.new("Frame")
	container.Size = UDim2.new(1, 0, 0, 46)
	container.LayoutOrder = uiLayoutOrder
	container.BackgroundColor3 = COLORS.card
	container.BorderSizePixel = 0
	container.ZIndex = 2; container.Parent = body
	Instance.new("UICorner", container).CornerRadius = UDim.new(0, 9)
	local cStroke = Instance.new("UIStroke")
	cStroke.Color = COLORS.border
	cStroke.Thickness = 1
	cStroke.Transparency = 0.3
	cStroke.Parent = container
	container.MouseEnter:Connect(function()
		TweenService:Create(container, TweenInfo.new(0.14), {BackgroundColor3 = COLORS.cardHover}):Play()
		TweenService:Create(cStroke, TweenInfo.new(0.14), {Color = COLORS.accent}):Play()
	end)
	container.MouseLeave:Connect(function()
		TweenService:Create(container, TweenInfo.new(0.14), {BackgroundColor3 = COLORS.card}):Play()
		TweenService:Create(cStroke, TweenInfo.new(0.14), {Color = COLORS.border}):Play()
	end)
	table.insert(sectionCategories[category], container)
	table.insert(currentSectionContent, container)
	sectionOwner[container] = currentSectionWrapper

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -70, 0, 18)
	label.Position = UDim2.new(0, 12, 0, 4)
	label.BackgroundTransparency = 1
	label.Text = labelText .. ": " .. tostring(default)
	label.TextColor3 = COLORS.text
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 12
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 3; label.Parent = container

	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 48, 0, 18)
	badge.Position = UDim2.new(1, -58, 0, 4)
	badge.BackgroundColor3 = COLORS.accent
	badge.BackgroundTransparency = 0.6
	badge.BorderSizePixel = 0
	badge.ZIndex = 3; badge.Parent = container
	Instance.new("UICorner", badge).CornerRadius = UDim.new(1, 0)

	local badgeLabel = Instance.new("TextLabel")
	badgeLabel.Size = UDim2.new(1, 0, 1, 0)
	badgeLabel.BackgroundTransparency = 1
	badgeLabel.Text = tostring(default)
	badgeLabel.TextColor3 = COLORS.text
	badgeLabel.Font = Enum.Font.GothamBold
	badgeLabel.TextSize = 11
	badgeLabel.ZIndex = 4; badgeLabel.Parent = badge

	local trackFrame = Instance.new("Frame")
	trackFrame.Size = UDim2.new(1, -24, 0, 6)
	trackFrame.Position = UDim2.new(0, 12, 0, 30)
	trackFrame.BackgroundColor3 = COLORS.cardHover
	trackFrame.BorderSizePixel = 0
	trackFrame.ZIndex = 2; trackFrame.Parent = container
	Instance.new("UICorner", trackFrame).CornerRadius = UDim.new(1, 0)

	local fill = Instance.new("Frame")
	local startPct = (default - min) / (max - min)
	fill.Size = UDim2.new(startPct, 0, 1, 0)
	fill.BackgroundColor3 = COLORS.accent
	fill.BorderSizePixel = 0
	fill.ZIndex = 3; fill.Parent = trackFrame
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

	local fillGrad = Instance.new("UIGradient")
	fillGrad.Color = ColorSequence.new{
		ColorSequenceKeypoint.new(0, COLORS.accent),
		ColorSequenceKeypoint.new(1, COLORS.accent2),
	}
	fillGrad.Parent = fill

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 14, 0, 14)
	knob.Position = UDim2.new(startPct, -7, 0.5, -7)
	knob.BackgroundColor3 = COLORS.text
	knob.BorderSizePixel = 0
	knob.ZIndex = 4; knob.Parent = trackFrame
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
	local knobStroke = Instance.new("UIStroke")
	knobStroke.Color = COLORS.accent
	knobStroke.Thickness = 2
	knobStroke.Parent = knob

	local hit = Instance.new("TextButton")
	hit.Size = UDim2.new(1, 0, 0, 24)
	hit.Position = UDim2.new(0, 0, 0, 22)
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.ZIndex = 5; hit.Parent = container

	local dragging = false
	local function setSliderValue(value)
		local pct = math.clamp((value - min) / (max - min), 0, 1)
		fill.Size = UDim2.new(pct, 0, 1, 0)
		knob.Position = UDim2.new(pct, -7, 0.5, -7)
		label.Text = labelText .. ": " .. tostring(value)
		badgeLabel.Text = tostring(value)
	end
	if resetKey ~= nil then
		table.insert(sliderRefreshers, function()
			local value = getResetConfigValue(resetKey)
			if type(value) == "number" then
				setSliderValue(value * (resetScale or 1))
			end
		end)
	end
	local function update(input)
		if trackFrame.AbsoluteSize.X <= 0 then return end
		local x = input.Position.X - trackFrame.AbsolutePosition.X
		local pct = math.clamp(x / trackFrame.AbsoluteSize.X, 0, 1)
		local value = math.floor(min + (max - min) * pct + 0.5)
		setSliderValue(value)
		if onChange then onChange(value) end
		scheduleConfigSave()
	end

	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true; update(input)
		end
	end)
	track(UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			update(input)
		end
	end))
	track(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	return label, fill
end

local toggleRefreshers = {}

local function makeToggle(name, defaultState, onChange, category, disabled, resetKey)
	category = category or "settings"
	if not sectionCategories[category] then sectionCategories[category] = {} end
	uiLayoutOrder = uiLayoutOrder + 1
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 38)
	row.LayoutOrder = uiLayoutOrder
	row.BackgroundColor3 = COLORS.card
	row.BorderSizePixel = 0
	row.ZIndex = 2; row.Parent = body
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 9)
	local rStroke = Instance.new("UIStroke")
	rStroke.Color = COLORS.border
	rStroke.Thickness = 1
	rStroke.Transparency = 0.3
	rStroke.Parent = row
	table.insert(sectionCategories[category], row)
	table.insert(currentSectionContent, row)
	sectionOwner[row] = currentSectionWrapper

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -76, 1, 0)
	label.Position = UDim2.new(0, 12, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = name
	label.TextColor3 = COLORS.text
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 12
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 3; label.Parent = row

	local pillBg = Instance.new("Frame")
	pillBg.Size = UDim2.new(0, 46, 0, 24)
	pillBg.Position = UDim2.new(1, -58, 0.5, -12)
	pillBg.BackgroundColor3 = defaultState and COLORS.success or COLORS.cardHover
	pillBg.BorderSizePixel = 0
	pillBg.ZIndex = 3; pillBg.Parent = row
	Instance.new("UICorner", pillBg).CornerRadius = UDim.new(1, 0)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 18, 0, 18)
	knob.Position = defaultState and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
	knob.BackgroundColor3 = COLORS.text
	knob.BorderSizePixel = 0
	knob.ZIndex = 4; knob.Parent = pillBg
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local hit = Instance.new("TextButton")
	hit.Size = UDim2.new(1, 0, 1, 0)
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.ZIndex = 5; hit.Parent = row

	if disabled then
		label.TextColor3 = COLORS.textMuted
		pillBg.BackgroundColor3 = COLORS.cardHover
		row.BackgroundTransparency = 0.45
		hit.Activated:Connect(function()
			notify(name .. " - Coming Soon", "warning")
		end)
		return row, function() end
	end

	hit.MouseEnter:Connect(function()
		TweenService:Create(row, TweenInfo.new(0.14), {BackgroundColor3 = COLORS.cardHover}):Play()
		TweenService:Create(rStroke, TweenInfo.new(0.14), {Color = COLORS.accent}):Play()
	end)
	hit.MouseLeave:Connect(function()
		TweenService:Create(row, TweenInfo.new(0.14), {BackgroundColor3 = COLORS.card}):Play()
		TweenService:Create(rStroke, TweenInfo.new(0.14), {Color = COLORS.border}):Play()
	end)

	local on = defaultState or false
	local suppressNextNotify = false
	local function setVisualState(newState, silent, noNotify)
		on = newState
		if noNotify then
			suppressNextNotify = true
		end
		TweenService:Create(pillBg, TweenInfo.new(0.2), {BackgroundColor3 = on and COLORS.success or COLORS.cardHover}):Play()
		local targetPos = on and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
		TweenService:Create(knob, TweenInfo.new(0.2, Enum.EasingStyle.Back), {Position = targetPos}):Play()
		local callbackSuppressed = false
		if not silent and onChange then
			callbackSuppressed = onChange(on) == true
			scheduleConfigSave()
		end
		return callbackSuppressed
	end
	if resetKey ~= nil then
		table.insert(toggleRefreshers, function()
			local value = getResetConfigValue(resetKey)
			if value ~= nil then setVisualState(value, true) end
		end)
	end

	hit.Activated:Connect(function()
		local shouldSkip = setVisualState(not on)
		if suppressNextNotify then
			suppressNextNotify = false
			return
		end
		if not shouldSkip then
			notify(name .. (on and "  ON" or "  OFF"), on and "success" or "warning")
		end
	end)
	return row, setVisualState
end

local function makeButton(text, color, onClick, category)
	category = category or "settings"
	if not sectionCategories[category] then sectionCategories[category] = {} end
	uiLayoutOrder = uiLayoutOrder + 1
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 38)
	btn.LayoutOrder = uiLayoutOrder
	btn.BackgroundColor3 = color
	btn.Text = text
	btn.TextColor3 = COLORS.text
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.AutoButtonColor = false
	btn.ZIndex = 2; btn.Parent = body
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 9)
	table.insert(sectionCategories[category], btn)
	table.insert(currentSectionContent, btn)
	sectionOwner[btn] = currentSectionWrapper

	local bStroke = Instance.new("UIStroke")
	bStroke.Color = COLORS.text
	bStroke.Thickness = 1
	bStroke.Transparency = 0.85
	bStroke.Parent = btn
	local buttonScale = Instance.new("UIScale")
	buttonScale.Parent = btn

	local hoverBase = color
	btn.MouseEnter:Connect(function()
		hoverBase = btn.BackgroundColor3
		local bright = Color3.new(
			math.min(1, hoverBase.R * 1.3),
			math.min(1, hoverBase.G * 1.3),
			math.min(1, hoverBase.B * 1.3)
		)
		TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundColor3 = bright}):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundColor3 = hoverBase}):Play()
		TweenService:Create(buttonScale, TweenInfo.new(0.12), {Scale = 1}):Play()
	end)
	btn.MouseButton1Down:Connect(function()
		TweenService:Create(buttonScale, TweenInfo.new(0.1), {Scale = 0.97}):Play()
	end)
	btn.MouseButton1Up:Connect(function()
		TweenService:Create(buttonScale, TweenInfo.new(0.12, Enum.EasingStyle.Back), {Scale = 1}):Play()
	end)
	btn.Activated:Connect(onClick)
	return btn
end

local activeKeybindCapture
local keybindRefreshers = {}
cancelActiveKeybindCapture = function()
	local capture = activeKeybindCapture
	if not capture then
		isCapturingKeybind = false
		return
	end
	activeKeybindCapture = nil
	isCapturingKeybind = false
	if capture.connection then capture.connection:Disconnect() end
	if capture.button.Parent then
		capture.button.Text = capture.label .. ": " .. state[capture.stateKey]
	end
end

local function makeKeybindPicker(label, stateKey, onChanged, category)
	local button
	button = makeButton(label .. ": " .. state[stateKey], COLORS.card, function()
		if cancelActiveKeybindCapture then cancelActiveKeybindCapture() end
		button.Text = "Press a key..."
		local capture = {
			button = button,
			label = label,
			stateKey = stateKey,
		}
		activeKeybindCapture = capture
		isCapturingKeybind = true
		capture.connection = UserInputService.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
			if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Unknown then return end

			state[stateKey] = input.KeyCode.Name
			button.Text = label .. ": " .. state[stateKey]
			activeKeybindCapture = nil
			isCapturingKeybind = false
			capture.connection:Disconnect()
			scheduleConfigSave()
			if onChanged then onChanged() end
		end)
	end, category)
	table.insert(keybindRefreshers, function()
		if button.Parent then button.Text = label .. ": " .. state[stateKey] end
	end)
	return button
end

-- ========= TARGET HELPERS =========
local lockBtn, autoPlayBtn, chaseModeBtn
local labelZSlider, fillZSlider
local setPlayerListVis     
local setCameraToTargetVis 
local setTrainFlyVis       -- Forward declaration

local function isPassengerSeat(obj)
	if not obj or not obj.Parent then return false end
	local ok, isClass = pcall(function() return obj:IsA("PassengerSeat") end)
	if ok and isClass then return true end
	local isSeatType = obj:IsA("Seat") or obj:IsA("VehicleSeat")
	if not isSeatType then return false end
	local n = obj.Name:lower()
	if n:find("passenger") or n:find("pseat") then return true end
	return false
end

local function isInVehicleSeat()
	local char = player.Character
	local hum  = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or not hum.SeatPart then return false end
	local seat = hum.SeatPart
	return seat:IsA("VehicleSeat") or isPassengerSeat(seat)
end

local function isOnDriverVehicleSeat()
	local char = player.Character
	local hum  = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or not hum.SeatPart then return false end
	local seat = hum.SeatPart
	return seat:IsA("VehicleSeat") and not isPassengerSeat(seat)
end

local function isAlivePlayer(p)
	if p == player or not p.Character then return false end
	local hum  = p.Character:FindFirstChildOfClass("Humanoid")
	local head = p.Character:FindFirstChild("Head")
	return hum and hum.Health > 0 and head ~= nil
end

local function isValidVehicleSeat(seat, maxDist)
	maxDist = maxDist or 40
	if not seat or not seat.Parent then return false, nil end
	if not isPassengerSeat(seat) then return false, nil end
	local model = seat:FindFirstAncestorOfClass("Model")
	if not model then return false, nil end
	if player.Character and model == player.Character then return false, nil end
	if player.Character and model:IsDescendantOf(player.Character) then return false, nil end
	local hasVehicleSeat = false
	local refPart = model.PrimaryPart
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("VehicleSeat") then hasVehicleSeat = true end
		if not refPart and d:IsA("BasePart") and d ~= seat then refPart = d end
	end
	if not hasVehicleSeat then return false, nil end
	if refPart then
		local dist = (seat.Position - refPart.Position).Magnitude
		if dist > maxDist then return false, nil end
	end
	return true, model
end

local function isValidTarget(p)
	if p == player or not p.Character then return false end
	local hum  = p.Character:FindFirstChildOfClass("Humanoid")
	local head = p.Character:FindFirstChild("Head")
	if not (hum and hum.Health > 0 and head ~= nil) then return false end
	if state.ignorePassengers and hum.SeatPart and isPassengerSeat(hum.SeatPart) then
		return false
	end
	if state.ignoreWalkers then
		local seat = hum.SeatPart
		if not seat then return false end
		if not (seat:IsA("VehicleSeat") or isPassengerSeat(seat)) then return false end
	end
	return true
end

local function getClosestTarget()
	if state.lockedTarget then
		if isValidTarget(state.lockedTarget) then return state.lockedTarget
		else
			state.lockedTarget = nil
			if lockBtn and not state.autoTargetPSeat then
				lockBtn.Text = "Lock Target: OFF"
				lockBtn.BackgroundColor3 = COLORS.card
			end
		end
	end
	local camPos = camera.CFrame.Position
	if state.useFov then
		local fovRad = math.rad(state.fov)
		local look   = camera.CFrame.LookVector
		local closest, bestAngle = nil, math.huge
		for _, p in ipairs(Players:GetPlayers()) do
			if isValidTarget(p) then
				local head = p.Character.Head
				local dir  = head.Position - camPos
				if dir.Magnitude > 0.01 then
					local angle = math.acos(math.clamp(look:Dot(dir.Unit), -1, 1))
					if angle <= fovRad and angle < bestAngle then closest, bestAngle = p, angle end
				end
			end
		end
		return closest
	end
	local closest, bestDist = nil, math.huge
	for _, p in ipairs(Players:GetPlayers()) do
		if isValidTarget(p) then
			local head = p.Character.Head
			local dist = (head.Position - camPos).Magnitude
			if dist < bestDist then closest, bestDist = p, dist end
		end
	end
	return closest
end

local function getClosestByDistance()
	local myChar = player.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local origin = myRoot and myRoot.Position or camera.CFrame.Position
	local closest, minDist = nil, math.huge
	for _, p in ipairs(Players:GetPlayers()) do
		if isValidTarget(p) then
			local head = p.Character.Head
			local dist = (head.Position - origin).Magnitude
			if dist < minDist then closest, minDist = p, dist end
		end
	end
	return closest, minDist
end

local function getClosestSeat()
	local myChar = player.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local origin = myRoot and myRoot.Position or camera.CFrame.Position
	local closest, minDist, occupant, foundModel = nil, math.huge, nil, nil
	for _, obj in ipairs(Workspace:GetDescendants()) do
		local valid, model = isValidVehicleSeat(obj, state.maxSeatFromVehicle)
		if valid then
			local dist = (obj.Position - origin).Magnitude
			if dist >= state.minSeatDistance and dist < minDist then
				local pFound = nil
				for _, p in ipairs(Players:GetPlayers()) do
					if p ~= player and p.Character then
						local hum = p.Character:FindFirstChildOfClass("Humanoid")
						if hum and hum.Health > 0 and hum.SeatPart == obj then pFound = p; break end
					end
				end
				closest, minDist, occupant, foundModel = obj, dist, pFound, model
			end
		end
	end
	return closest, occupant, minDist, foundModel
end

local function findNearestSpawnButton(maxDist)
	local myChar = player.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	if not myRoot then return nil, math.huge end
	local closest, minDist = nil, math.huge
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("BasePart") and obj.Name == "SpawnButton" then
			local dist = (obj.Position - myRoot.Position).Magnitude
			if dist <= maxDist and dist < minDist then closest, minDist = obj, dist end
		end
	end
	return closest, minDist
end

local function findNearestEmptyVehicleSeat(maxDist)
	local myChar = player.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	if not myRoot then return nil, math.huge end
	local closest, minDist = nil, math.huge
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("VehicleSeat") then
			local occupied = false
			for _, p in ipairs(Players:GetPlayers()) do
				if p.Character then
					local h = p.Character:FindFirstChildOfClass("Humanoid")
					if h and h.Health > 0 and h.SeatPart == obj then occupied = true; break end
				end
			end
			if not occupied then
				local dx = obj.Position.X - myRoot.Position.X
				local dz = obj.Position.Z - myRoot.Position.Z
				local dist = math.sqrt(dx*dx + dz*dz)
				if dist <= maxDist and dist < minDist then closest, minDist = obj, dist end
			end
		end
	end
	return closest, minDist
end

-- ========= FOV CIRCLE =========
local fovCircle = Instance.new("Frame")
fovCircle.BackgroundTransparency = 1
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
fovCircle.ZIndex = 50; fovCircle.Parent = screenGui
local fovStroke = Instance.new("UIStroke")
fovStroke.Color = COLORS.accent2
fovStroke.Thickness = 1
fovStroke.Transparency = 0.4
fovStroke.Parent = fovCircle
Instance.new("UICorner", fovCircle).CornerRadius = UDim.new(1, 0)

local function updateFovCircle()
	local screenH = camera.ViewportSize.Y
	if screenH <= 0 then return end
	local fovRad  = math.rad(state.fov)
	local camFov  = math.rad(camera.FieldOfView)
	local radiusPx = math.tan(fovRad / 2) / math.tan(camFov / 2) * (screenH / 2)
	fovCircle.Size = UDim2.fromOffset(radiusPx * 2, radiusPx * 2)
	fovCircle.Visible = state.useFov and mainFrame.Visible
end

local menuOpen = false
local menuTween
local function setMenuVisible(visible)
	if state.destroyed or menuOpen == visible then return end
	menuOpen = visible
	if menuTween then menuTween:Cancel() end

	if visible then
		mainFrame.Visible = true
		menuScale.Scale = 0.9
		menuTween = TweenService:Create(
			menuScale,
			TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{Scale = 1}
		)
		local tween = menuTween
		tween.Completed:Connect(function()
			if menuTween == tween then menuTween = nil end
		end)
	else
		menuTween = TweenService:Create(
			menuScale,
			TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{Scale = 0.9}
		)
		local tween = menuTween
		tween.Completed:Connect(function(playbackState)
			if playbackState == Enum.PlaybackState.Completed and not menuOpen and not state.destroyed then
				mainFrame.Visible = false
				menuScale.Scale = 1
			end
			if menuTween == tween then menuTween = nil end
		end)
	end
	menuTween:Play()
	fovCircle.Visible = visible and state.useFov
end

-- ========= PREDICTION =========
local targetHistory = {}
local HISTORY_MAX = 10
local HISTORY_TTL = 1.0

local function updateTargetPrediction(key, pos, vel)
	if not key then return end
	local now = tick()
	local h = targetHistory[key]
	if not h then h = { samples = {}, lastVel = vel }; targetHistory[key] = h end
	local velFlat = Vector3.new(vel.X, 0, vel.Z)
	local speed = velFlat.Magnitude
	local heading = nil
	if speed > 1 then heading = math.atan2(velFlat.Z, velFlat.X) end
	table.insert(h.samples, {time = now, pos = pos, vel = vel, heading = heading, speed = speed})
	if #h.samples > HISTORY_MAX then table.remove(h.samples, 1) end
	h.lastVel, h.lastPos, h.lastTime = vel, pos, now
	return h
end

local function predictTargetVelocity(key, impactTime, cframeHint)
	if not key then return nil end
	local h = targetHistory[key]
	if not h or #h.samples < 2 then return h and h.lastVel or nil end
	local now, newest, oldest = tick(), h.samples[#h.samples], h.samples[1]
	local sumVel, totalW = Vector3.zero, 0
	for _, s in ipairs(h.samples) do
		local age = now - s.time
		if age <= HISTORY_TTL then
			local w = math.exp(-age * 4)
			sumVel = sumVel + s.vel * w
			totalW = totalW + w
		end
	end
	local smoothVel = totalW > 0 and (sumVel / totalW) or newest.vel
	local span = newest.time - oldest.time
	local accel = span > 0.01 and (newest.vel - oldest.vel) / span or Vector3.zero
	local turnRate, turnCount = 0, 0
	for i = 2, #h.samples do
		local a, b = h.samples[i-1], h.samples[i]
		if a.heading and b.heading then
			local dt = b.time - a.time
			if dt > 0.001 then
				local diff = b.heading - a.heading
				while diff >  math.pi do diff = diff - 2*math.pi end
				while diff < -math.pi do diff = diff + 2*math.pi end
				if math.abs(diff / dt) < math.pi * 4 then
					turnRate = turnRate + diff / dt; turnCount = turnCount + 1
				end
			end
		end
	end
	if turnCount > 0 then turnRate = turnRate / turnCount end
	local speedNow = math.sqrt(smoothVel.X^2 + smoothVel.Z^2)
	local headingNow = math.atan2(smoothVel.Z, smoothVel.X)
	local headingPred = headingNow + turnRate * impactTime
	local predFlat = Vector3.new(math.cos(headingPred)*speedNow, 0, math.sin(headingPred)*speedNow)
	local predVel = Vector3.new(predFlat.X, smoothVel.Y, predFlat.Z)
	predVel = predVel:Lerp(smoothVel + accel * impactTime, 0.3)
	if cframeHint and speedNow > 2 then
		local hint = Vector3.new(cframeHint.LookVector.X, 0, cframeHint.LookVector.Z)
		if hint.Magnitude > 0.1 then
			hint = hint.Unit * speedNow
			predVel = predVel:Lerp(Vector3.new(hint.X, predVel.Y, hint.Z), 0.15)
		end
	end
	return predVel
end

local function isMovingStraight(key, minSpeed, maxTurnRate)
	if not key then return false end
	local h = targetHistory[key]
	if not h or #h.samples < 3 then return false end
	local newest = h.samples[#h.samples]
	if not newest.heading or newest.speed < (minSpeed or 5) then return false end
	local totalTurn, count = 0, 0
	for i = 2, #h.samples do
		local a, b = h.samples[i-1], h.samples[i]
		if a.heading and b.heading then
			local dt = b.time - a.time
			if dt > 0.001 then
				local diff = b.heading - a.heading
				while diff >  math.pi do diff = diff - 2*math.pi end
				while diff < -math.pi do diff = diff + 2*math.pi end
				totalTurn = totalTurn + math.abs(diff / dt); count = count + 1
			end
		end
	end
	if count == 0 then return false end
	return (totalTurn / count) <= (maxTurnRate or 0.5)
end

task.spawn(function()
	while not state.destroyed do
		task.wait(5)
		if state.destroyed then break end
		local now = tick()
		for key, h in pairs(targetHistory) do
			if not h.lastTime or now - h.lastTime > 10 then targetHistory[key] = nil end
		end
	end
end)

-- ========= CAMERA =========
track(RunService.RenderStepped:Connect(function(dt)
	if state.destroyed then return end
	local myHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local inVehicle = isInVehicleSeat()

	local cameraAllowed = inVehicle
	if state.cameraToTargetVehicleSeatOnly then
		cameraAllowed = isOnDriverVehicleSeat()
	end

	if state.cameraToTarget and cameraAllowed then
		if state.lockedSeat and state.lockedSeat.Parent then
			local occupantHum = nil
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= player and p.Character then
					local hum = p.Character:FindFirstChildOfClass("Humanoid")
					if hum and hum.Health > 0 and hum.SeatPart == state.lockedSeat then occupantHum = hum; break end
				end
			end
			camera.CameraSubject = occupantHum or state.lockedSeat
			camera.CameraType = Enum.CameraType.Custom
		else
			local target = getClosestTarget()
			if target and target.Character then
				local targetHum = target.Character:FindFirstChildOfClass("Humanoid")
				if targetHum and camera.CameraSubject ~= targetHum then
					camera.CameraSubject = targetHum
					camera.CameraType = Enum.CameraType.Custom
				end
			else
				if myHum and camera.CameraSubject ~= myHum then
					camera.CameraSubject = myHum
					camera.CameraType = Enum.CameraType.Custom
				end
			end
		end
	else
		if myHum and camera.CameraSubject ~= myHum then
			camera.CameraSubject = myHum
			camera.CameraType = Enum.CameraType.Custom
		end
	end
	if not state.targetLock then return end
	local target = getClosestTarget()
	if not target then return end
	camera.CFrame = CFrame.new(camera.CFrame.Position, target.Character.Head.Position)
end))

local function attackTarget(target) end

-- ========= DIST 100M =========
local distCooldown = 0
task.spawn(function()
	while not state.destroyed do
		local dt = task.wait(0.05)
		if not state.raycastD then continue end
		if not isInVehicleSeat() then continue end
		distCooldown -= dt
		if distCooldown > 0 then continue end
		local char = player.Character
		local myRoot = char and char:FindFirstChild("HumanoidRootPart")
		if not myRoot then continue end
		local target = getClosestTarget()
		local targetFound = false
		if target and target.Character then
			local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
			local tHum  = target.Character:FindFirstChildOfClass("Humanoid")
			local tHead = target.Character:FindFirstChild("Head")
			if tRoot and tHum and tHead then
				updateTargetPrediction(target, tHead.Position, tRoot.AssemblyLinearVelocity)
				if tHum.SeatPart then
					local dist = (tRoot.Position - myRoot.Position).Magnitude
					local straightOK = true
					if state.straightOnlyD then
						straightOK = isMovingStraight(target, state.straightMinSpeed, state.straightMaxTurn)
					end
					if dist <= 100 and straightOK then targetFound = true end
				end
			end
		end
		if targetFound then
			if VirtualInputManager then
				VirtualInputManager:SendKeyEvent(true, "D", false, game)
				task.wait(0.03)
				VirtualInputManager:SendKeyEvent(false, "D", false, game)
			end
			distCooldown = 0.2
		end
	end
end)

-- ========= AUTO Z ROLL =========
local function computeAutoZRoll(targetKey, targetPos, targetVel, myPos, targetCFrame)
	if not targetPos or not targetVel or not myPos then return 0, "Offset Z: 0" end
	local delta = targetPos - myPos
	local distance = delta.Magnitude
	if distance < 0.1 then return 0, "Offset Z: 0" end
	local dirToTarget = delta / distance
	local projSpeed = math.max(state.projectileSpeed, 0.1)
	local leadTime = distance / projSpeed
	for _ = 1, 3 do
		local predPos = targetPos + targetVel * leadTime
		leadTime = (predPos - myPos).Magnitude / projSpeed
	end
	local velForLead, predUsed = targetVel, false
	if state.autoZPredict and targetKey then
		local pred = predictTargetVelocity(targetKey, leadTime, targetCFrame)
		if pred then velForLead = pred; predUsed = true end
	end
	local totalSpeed = velForLead.Magnitude
	local alongSpeed = velForLead:Dot(dirToTarget)
	local perpVec = velForLead - dirToTarget * alongSpeed
	local perpSpeed = perpVec.Magnitude
	local divisor = math.max(state.autoZDivisor, 1)
	local distWeight = state.autoZDistWeight / 10
	local calculatedRoll, labelText
	local tag = ""
	if state.autoZBallistic then
		calculatedRoll = -((perpSpeed * leadTime) / divisor)
		labelText = string.format("Offset Z: %.1f [BALLISTIC | Perp:%.1f T:%.3fs%s]",
			math.clamp(calculatedRoll, -40, 0), perpSpeed, leadTime, tag)
	else
		calculatedRoll = -((perpSpeed + distance * distWeight) / divisor)
		labelText = string.format("Offset Z: %.1f [Perp:%.0f D:%.0f S:%.0f%s]",
			math.clamp(calculatedRoll, -40, 0), perpSpeed, distance, totalSpeed, tag)
	end
	return math.clamp(calculatedRoll, -40, 0), labelText
end

-- ========= FLYING =========
local flyAlign, flyAttach = nil, nil
local function startFlying()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum  = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then return end
	if hum.SeatPart and hum.SeatPart:IsA("VehicleSeat") then return end
	if flyAlign and flyAlign.Parent == root then return end
	if flyAlign then flyAlign:Destroy() end
	if flyAttach then flyAttach:Destroy() end
	flyAttach = Instance.new("Attachment"); flyAttach.Name = "FlyAttach"; flyAttach.Parent = root
	flyAlign = Instance.new("AlignPosition")
	flyAlign.Mode = Enum.PositionAlignmentMode.OneAttachment
	flyAlign.Attachment0 = flyAttach
	flyAlign.MaxForce = 1e6; flyAlign.Responsiveness = 50
	flyAlign.MaxVelocity = state.speed; flyAlign.Position = root.Position; flyAlign.Parent = root
	hum.PlatformStand = true; hum.AutoRotate = false
end
local function stopFlying()
	if flyAlign then flyAlign:Destroy() flyAlign = nil end
	if flyAttach then flyAttach:Destroy() flyAttach = nil end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.PlatformStand = false; hum.AutoRotate = true end
end

local function safeLookAt(dir)
	if dir.Magnitude < 0.001 then return CFrame.new() end
	local d = dir.Unit
	local up = Vector3.new(0, 1, 0)
	if math.abs(d.Y) > 0.99 then up = Vector3.new(0, 0, -1) end
	return CFrame.lookAt(Vector3.zero, d, up)
end

local function getSafePoint(desiredTarget)
	if not carPart or state.safeDistance <= 0 then return desiredTarget end
	local delta = desiredTarget - carPart.Position
	local dist = delta.Magnitude
	if dist < 0.01 then return desiredTarget end
	local dir = delta.Unit
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local excludeList = {player.Character}
	if carPart.Parent then table.insert(excludeList, carPart.Parent) end
	rp.FilterDescendantsInstances = excludeList
	local result = Workspace:Raycast(carPart.Position, dir * (dist + state.safeDistance), rp)
	if result then
		local allowed = math.max(0, result.Distance - state.safeDistance)
		if allowed < dist then return carPart.Position + dir * allowed end
	end
	return desiredTarget
end

-- ========= CAR LOCK =========
local carAlign, carAttach, carOrient, carOrientAttach, carPart = nil, nil, nil, nil, nil
local carFrozen, frozenPos, frozenCF = false, nil, nil

local function getVehicleModel(seat)
	local model = seat:FindFirstAncestorOfClass("Model")
	while model and player.Character and model == player.Character do
		model = model:FindFirstAncestorOfClass("Model")
	end
	if not model then return nil end
	if not model.PrimaryPart then
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				local n = d.Name:lower()
				if n:find("chassis") or n:find("body") or n:find("base") or n:find("hull") or n:find("frame") then
					model.PrimaryPart = d; break
				end
			end
		end
	end
	return model
end

local function applyStability()
	if carFrozen then return end
	local rigid, resp
	if state.smoothChase then
		rigid = false; resp = math.clamp(state.springResponsiveness, 5, 100)
	else
		rigid = state.lookAt3D; resp = 200
	end
	if carAlign then
		carAlign.RigidityEnabled = rigid
		carAlign.MaxForce = rigid and 1e12 or 1e9
		carAlign.Responsiveness = resp
		carAlign.MaxVelocity = state.speed
	end
	if carOrient then
		carOrient.RigidityEnabled = rigid
		carOrient.MaxTorque = rigid and 1e12 or 1e9
		carOrient.Responsiveness = resp
	end
end

local function startCarLock(model)
	if not model or not model.PrimaryPart then return false end
	if carAlign and carAlign.Parent == model.PrimaryPart then applyStability(); return true end
	if carAlign then carAlign:Destroy() carAlign = nil end
	if carAttach then carAttach:Destroy() carAttach = nil end
	if carOrient then carOrient:Destroy() carOrient = nil end
	if carOrientAttach then carOrientAttach:Destroy() carOrientAttach = nil end
	carPart = model.PrimaryPart
	carAttach = Instance.new("Attachment"); carAttach.Name = "CarPosAttach"; carAttach.Parent = carPart
	carAlign = Instance.new("AlignPosition")
	carAlign.Mode = Enum.PositionAlignmentMode.OneAttachment
	carAlign.Attachment0 = carAttach
	carAlign.MaxForce = 1e9; carAlign.Responsiveness = math.clamp(state.springResponsiveness, 5, 100)
	carAlign.RigidityEnabled = false; carAlign.MaxVelocity = state.speed
	carAlign.Position = carPart.Position; carAlign.Parent = carPart
	carOrientAttach = Instance.new("Attachment"); carOrientAttach.Name = "CarRotAttach"; carOrientAttach.Parent = carPart
	carOrient = Instance.new("AlignOrientation")
	carOrient.Mode = Enum.OrientationAlignmentMode.OneAttachment
	carOrient.Attachment0 = carOrientAttach
	carOrient.MaxTorque = 1e9; carOrient.Responsiveness = math.clamp(state.springResponsiveness, 5, 100)
	carOrient.RigidityEnabled = false
	carOrient.CFrame = carPart.CFrame; carOrient.Parent = carPart
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("VehicleSeat") then d.Throttle = 0; d.Steer = 0 end
	end
	applyStability()
	return true
end

local function setCarPosition(pos) if carAlign then carAlign.Position = pos end end

local function computeChasePosition(targetPos, targetPart, distance)
	if state.chaseMode == "orbit" and targetPart and targetPart.Parent then
		local radius = state.orbitRadius
		local angle = state.orbitAngle or 0
		local offsetX = math.cos(angle) * radius
		local offsetZ = math.sin(angle) * radius
		return Vector3.new(
			targetPos.X + offsetX,
			targetPos.Y + state.orbitHeight,
			targetPos.Z + offsetZ
		)
	elseif state.chaseMode == "behind" and targetPart and targetPart.Parent then
		local look = targetPart.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude < 0.01 then
			local vel = targetPart.AssemblyLinearVelocity
			flat = Vector3.new(vel.X, 0, vel.Z)
		end
		if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
		flat = flat.Unit
		local behindDist = state.behindDistance or distance
		local behindPos = targetPos - flat * behindDist
		local height = math.max(state.behindHeight, 10)
		return Vector3.new(behindPos.X, targetPos.Y + height, behindPos.Z)
	end
	return targetPos + Vector3.new(0, distance, 0)
end

local function updateOrbitAngle()
	if state.chaseMode ~= "orbit" then return end
	local now = tick()
	local dt = now - (state.lastOrbitTick or now)
	state.lastOrbitTick = now
	if dt > 0 and dt < 1 then
		state.orbitAngle = ((state.orbitAngle or 0) + math.rad(state.orbitSpeed) * dt) % (math.pi * 2)
	end
end

local function setCarFacing(targetPos, fromPos)
	if not carOrient then return end
	local from = fromPos
	if not from then from = carPart and carPart.Position end
	if not from then return end
	local offCF = CFrame.Angles(math.rad(state.offX), math.rad(state.offY), math.rad(state.offZ))
	local toT = targetPos - from
	if toT.Magnitude < 0.01 then return end
	carOrient.CFrame = safeLookAt(toT) * offCF
end

local function stopCarLock()
	carFrozen = false; frozenPos = nil; frozenCF = nil
	if carAlign then carAlign:Destroy() carAlign = nil end
	if carAttach then carAttach:Destroy() carAttach = nil end
	if carOrient then carOrient:Destroy() carOrient = nil end
	if carOrientAttach then carOrientAttach:Destroy() carOrientAttach = nil end
	carPart = nil
end

local function applyCarFreeze()
	if not carPart then return end
	if carAlign then
		carAlign.Position = frozenPos; carAlign.RigidityEnabled = true
		carAlign.MaxForce = 1e12; carAlign.MaxVelocity = 0
	end
	if carOrient then
		carOrient.CFrame = frozenCF; carOrient.RigidityEnabled = true
		carOrient.MaxTorque = 1e12
	end
	local model = carPart.Parent
	if model then
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				d.AssemblyLinearVelocity = Vector3.zero
				d.AssemblyAngularVelocity = Vector3.zero
			end
		end
	end
end

local function startCarFreeze()
	if not carPart or carFrozen then return end
	frozenPos = carPart.Position; frozenCF = carPart.CFrame; carFrozen = true
	applyCarFreeze()
end

local function endCarFreeze()
	if not carFrozen then return end
	carFrozen = false; frozenPos = nil; frozenCF = nil
	if carAlign then carAlign.RigidityEnabled = false end
	if carOrient then carOrient.RigidityEnabled = false end
	applyStability()
end

track(RunService.Heartbeat:Connect(function()
	if state.destroyed or not carFrozen then return end
	if not carPart or not carPart.Parent then
		carFrozen = false; frozenPos = nil; frozenCF = nil; return
	end
	applyCarFreeze()
end))

-- ========= STUCK TELEPORT =========
local function checkStuckTeleport(targetPos, targetPart)
	if not state.stuckTeleport or not targetPos or not carPart or not carPart.Parent then
		state.stuckTimer = 0; state.lastStuckPos = nil; return
	end
	local desiredPos = computeChasePosition(targetPos, targetPart, state.flyHeight)
	local distanceToDesired = (carPart.Position - desiredPos).Magnitude
	local carVel = carPart.AssemblyLinearVelocity.Magnitude
	local toDesired = desiredPos - carPart.Position
	local velTowardDesired = 0
	if toDesired.Magnitude > 0.1 then
		velTowardDesired = carPart.AssemblyLinearVelocity:Dot(toDesired.Unit)
	end
	local now = tick()
	local dt = now - (state.lastStuckCheck or now)
	if dt <= 0 or dt > 1 then dt = 0.05 end
	state.lastStuckCheck = now
	if distanceToDesired > 20 and (carVel < 3 or velTowardDesired < -2) then
		state.stuckTimer = state.stuckTimer + dt
	else
		state.stuckTimer = 0
	end
	if state.stuckTimer >= state.stuckTimeout then
		local teleportPos
		if state.chaseMode == "orbit" and targetPart and targetPart.Parent then
			teleportPos = computeChasePosition(targetPos, targetPart, state.flyHeight) + Vector3.new(0, 20, 0)
		elseif state.chaseMode == "behind" and targetPart and targetPart.Parent then
			local look = targetPart.CFrame.LookVector
			local flat = Vector3.new(look.X, 0, look.Z)
			if flat.Magnitude < 0.01 then
				local vel = targetPart.AssemblyLinearVelocity
				flat = Vector3.new(vel.X, 0, vel.Z)
			end
			if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
			flat = flat.Unit
			local behindDist = (state.behindDistance or state.flyHeight) + 10
			local height = math.max(state.behindHeight, state.teleportHeight)
			teleportPos = targetPos - flat * behindDist + Vector3.new(0, height, 0)
		else
			teleportPos = targetPos + Vector3.new(0, state.teleportHeight, 0)
		end
		if carAlign then carAlign.Position = teleportPos end
		if carOrient then
			local toT = targetPos - teleportPos
			if toT.Magnitude > 0.01 then carOrient.CFrame = safeLookAt(toT) end
		end
		local rotOnly = carPart.CFrame - carPart.CFrame.Position
		carPart.CFrame = CFrame.new(teleportPos) * rotOnly
		local vehModel = carPart.Parent
		if vehModel then
			for _, d in ipairs(vehModel:GetDescendants()) do
				if d:IsA("BasePart") then
					d.AssemblyLinearVelocity = Vector3.zero
					d.AssemblyAngularVelocity = Vector3.zero
				end
			end
		end
		state.stuckTimer = 0; state.lastStuckPos = nil
	end
end

-- ========= SHOOTPART =========
local function findShootPart()
	local char = player.Character
	if not char then return nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum and hum.SeatPart then
		local seat = hum.SeatPart
		if seat:IsA("VehicleSeat") or isPassengerSeat(seat) then
			local vehModel = getVehicleModel(seat)
			if vehModel then
				for _, d in ipairs(vehModel:GetDescendants()) do
					if d:IsA("BasePart") and d.Name == "ShootPart" then return d end
				end
			end
		end
	end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "ShootPart" then return d end
	end
	return nil
end

-- ========= NO COLLISION =========
local modifiedParts = {}
local lastModelForCollision = nil
local lastCharForCollision = nil

local function restoreAllModifiedParts()
	for part, original in pairs(modifiedParts) do
		if part and part.Parent then
			pcall(function()
				part.CanCollide = original.canCollide
				part.CanTouch = original.canTouch
			end)
		end
	end
	modifiedParts = {}
end

local function applyNoCollision()
	if state.destroyed or not state.noCollision then return end
	local char = player.Character
	local hum  = char and char:FindFirstChildOfClass("Humanoid")
	local currentModel = nil
	if hum and hum.SeatPart then
		local seat = hum.SeatPart
		if seat:IsA("VehicleSeat") or isPassengerSeat(seat) then
			currentModel = getVehicleModel(seat)
		end
	end

	if lastModelForCollision ~= currentModel or lastCharForCollision ~= char then
		restoreAllModifiedParts()
		lastModelForCollision = currentModel
		lastCharForCollision = char
	end

	if char and hum and hum.SeatPart then
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") then
				if not modifiedParts[d] then
					modifiedParts[d] = {canCollide = d.CanCollide, canTouch = d.CanTouch}
				end
				pcall(function()
					d.CanCollide = false
					d.CanTouch = false
				end)
			end
		end
	end

	if currentModel then
		for _, d in ipairs(currentModel:GetDescendants()) do
			if d:IsA("BasePart") then
				if not modifiedParts[d] then
					modifiedParts[d] = {canCollide = d.CanCollide, canTouch = d.CanTouch}
				end
				pcall(function()
					d.CanCollide = false
					d.CanTouch = false
				end)
			end
		end
	end

	local sp = findShootPart()
	if sp and not modifiedParts[sp] then
		modifiedParts[sp] = {canCollide = sp.CanCollide, canTouch = sp.CanTouch}
		pcall(function()
			sp.CanCollide = false
			sp.CanTouch = false
		end)
	end
end

local function removeNoCollision()
	restoreAllModifiedParts()
	lastModelForCollision = nil
	lastCharForCollision = nil
end

task.spawn(function()
	local wasActive = false
	while not state.destroyed do
		task.wait(0.25)

		local shouldApply = state.noCollision

		if state.noCollisionAutoOnly then
			shouldApply = shouldApply and state.autoPlay
		end

		if state.noCollisionDriverOnly then
			shouldApply = shouldApply and isOnDriverVehicleSeat()
		end

		if shouldApply then
			pcall(applyNoCollision)
			wasActive = true
		elseif wasActive then
			pcall(removeNoCollision)
			wasActive = false
		end
	end
end)

-- ========= SHOOTPART TARGET =========
local function getShootPartTargetInfo()
	if state.lockedSeat and state.lockedSeat.Parent then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player and p.Character then
				local hum = p.Character:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 and hum.SeatPart == state.lockedSeat then
					local root = p.Character:FindFirstChild("HumanoidRootPart")
					local head = p.Character:FindFirstChild("Head")
					if head then return head.Position, (root and root.CFrame or state.lockedSeat.CFrame) end
				end
			end
		end
		return state.lockedSeat.Position, state.lockedSeat.CFrame
	end
	local target = getClosestTarget()
	if target and target.Character then
		local root = target.Character:FindFirstChild("HumanoidRootPart")
		local head = target.Character:FindFirstChild("Head")
		if head then return head.Position, (root and root.CFrame or head.CFrame) end
	end
	return nil, nil
end

local function teleportShootPartTo(targetPos)
	local sp = findShootPart()
	if not sp then return false end
	pcall(function() sp:SetNetworkOwner(player) end)
	local rotOnly = sp.CFrame - sp.CFrame.Position
	pcall(function()
		sp.CFrame = CFrame.new(targetPos) * rotOnly
		sp.AssemblyLinearVelocity = Vector3.zero
		sp.AssemblyAngularVelocity = Vector3.zero
	end)
	return true
end

local function getFlatLook(cf)
	if not cf then return Vector3.new(0, 0, -1) end
	local look = cf.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then return Vector3.new(0, 0, -1) end
	return flat.Unit
end

local function runShootPartSequence()
	if not state.shootTeleport or not state.shootFollowing then return end
	local pos1, cf1 = getShootPartTargetInfo()
	if not pos1 or not cf1 then state.shootFollowing = false; return end
	teleportShootPartTo(pos1 + getFlatLook(cf1) * state.shootSeqFrontDist)
	task.wait(state.shootSeqDelay)
	if not state.shootFollowing then return end
	local pos2 = getShootPartTargetInfo()
	if not pos2 then state.shootFollowing = false; return end
	teleportShootPartTo(pos2 + Vector3.new(0, state.shootSeqAboveDist, 0))
	task.wait(state.shootSeqDelay)
	if not state.shootFollowing then return end
	local pos3, cf3 = getShootPartTargetInfo()
	if not pos3 or not cf3 then state.shootFollowing = false; return end
	teleportShootPartTo(pos3 - getFlatLook(cf3) * state.shootSeqBehindDist)
	state.shootFollowing = false
end

-- ========= MANUAL FLY =========
local manualKeys, capsLockMouse, lmbHeld = {}, false, false

local function toggleAutoPlay()
	state.autoPlay = not state.autoPlay
	if autoPlayBtn then
		autoPlayBtn.Text = (state.autoPlay and "STOP AUTO PLAY" or "▶  START AUTO PLAY")
		autoPlayBtn.BackgroundColor3 = state.autoPlay and COLORS.success or COLORS.accent
	end
	if not state.autoPlay then
		if not state.manualFly then stopFlying(); stopCarLock() end
		state.offZ = 0; state.stuckTimer = 0; state.lastStuckPos = nil; state.lastStuckCheck = nil
		if labelZSlider and fillZSlider then
			labelZSlider.Text = "Offset Z (Auto): 0"
			fillZSlider.Size = UDim2.new(0.5, 0, 1, 0)
		end
		if state.noCollisionAutoOnly and state.noCollision then
			pcall(removeNoCollision)
		end
	end
	statusDot.BackgroundColor3 = state.autoPlay and COLORS.success or COLORS.textMuted
	statusGlow.Color = statusDot.BackgroundColor3
	notify(state.autoPlay and "Auto Play started" or "Auto Play stopped", state.autoPlay and "success" or "warning")
end

track(UserInputService.InputBegan:Connect(function(input, gpe)
	if state.destroyed or isCapturingKeybind or gpe then return end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		manualKeys[input.KeyCode] = true
		if input.KeyCode.Name == state.hideUIKey then
			setMenuVisible(not menuOpen)
		end
		if input.KeyCode.Name == state.autoKey then toggleAutoPlay() end
		if input.KeyCode == Enum.KeyCode.CapsLock then capsLockMouse = not capsLockMouse end

		-- R key toggles Player List
		if input.KeyCode.Name == state.playerListKey and setPlayerListVis and not state.manualFly then
			setPlayerListVis(not state.playerList)
			notify(state.playerList and "Player List ON" or "Player List OFF",
				state.playerList and "success" or "warning")
		end

		-- C key toggles Camera To Target
		if input.KeyCode.Name == state.camKey and setCameraToTargetVis then
			setCameraToTargetVis(not state.cameraToTarget)
			notify(state.cameraToTarget and "Camera To Target ON" or "Camera To Target OFF",
				state.cameraToTarget and "success" or "warning")
		end

		-- V key toggles Train Fly
		if input.KeyCode.Name == state.flyKey and TrainAPI and setTrainFlyVis then
			TrainAPI.toggleFly()
			local isFlyingNow = TrainAPI.isFlying()
			setTrainFlyVis(isFlyingNow, true)
			notify(isFlyingNow and "Cart Fly ON" or "Cart Fly OFF",
				isFlyingNow and "success" or "warning")
		end

		if input.KeyCode == Enum.KeyCode.D and state.shootTeleport then
			if state.shootFollowing then state.shootFollowing = false
			else state.shootFollowing = true; task.spawn(runShootPartSequence) end
		end
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		lmbHeld = true
	end
end))

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local function onDeathResetCartFly()
    -- 1. إيقاف الطيران الفعلي إذا كان لا يزال مفعلاً
    if TrainAPI and TrainAPI.isFlying and TrainAPI.isFlying() then
        TrainAPI.toggleFly()
    end
    -- 2. إعادة شكل وحالة الزر في الواجهة إلى OFF بنفس طريقة مفتاح V
    if setTrainFlyVis then
        setTrainFlyVis(false, true)
    end
end

local function bindCharacterDeath(char)
    onDeathResetCartFly()
    local hum = char:WaitForChild("Humanoid", 10)
    if hum then
        hum.Died:Connect(onDeathResetCartFly)
    end
end

if LocalPlayer.Character then
    bindCharacterDeath(LocalPlayer.Character)
end
LocalPlayer.CharacterAdded:Connect(bindCharacterDeath)

track(UserInputService.InputEnded:Connect(function(input)
	if state.destroyed then return end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		manualKeys[input.KeyCode] = false
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		lmbHeld = false
	end
end))

track(RunService.Heartbeat:Connect(function(dt)
	if state.destroyed or not state.manualFly then return end
	if not isInVehicleSeat() then
		if not state.autoPlay then stopCarLock() end
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if not seat then return end
	if not (seat:IsA("VehicleSeat") or isPassengerSeat(seat)) then return end
	local model = getVehicleModel(seat)
	if not model or not model.PrimaryPart then return end
	if not carAlign or carAlign.Parent ~= model.PrimaryPart then
		if not startCarLock(model) then return end
	end
	if not carPart or not carOrient then return end
	endCarFreeze()
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("VehicleSeat") then d.Throttle = 0; d.Steer = 0 end
	end
	local stepSize = math.max(5, state.speed * 0.15)
	local offCF = CFrame.Angles(math.rad(state.offX), math.rad(state.offY), math.rad(state.offZ))
	if capsLockMouse or lmbHeld then
		local mouseLoc = UserInputService:GetMouseLocation()
		local ray = camera:ViewportPointToRay(mouseLoc.X, mouseLoc.Y)
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.FilterDescendantsInstances = {player.Character, model}
		local result = Workspace:Raycast(ray.Origin, ray.Direction * 1000, rayParams)
		local targetPoint = result and result.Position or (ray.Origin + ray.Direction * 200)
		local delta = targetPoint - carPart.Position
		if delta.Magnitude > 1 then
			local moveStep = math.min(stepSize, delta.Magnitude)
			local safePoint = getSafePoint(carPart.Position + delta.Unit * moveStep)
			setCarPosition(safePoint)
			local actualMove = safePoint - carPart.Position
			if actualMove.Magnitude > 0.1 then carOrient.CFrame = safeLookAt(actualMove) * offCF end
		else setCarPosition(carPart.Position) end
		return
	end
	local camLook = camera.CFrame.LookVector
	local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
	if flatLook.Magnitude < 0.01 then flatLook = Vector3.new(0, 0, -1) end
	flatLook = flatLook.Unit
	local camRight = camera.CFrame.RightVector
	local flatRight = Vector3.new(camRight.X, 0, camRight.Z)
	if flatRight.Magnitude < 0.01 then flatRight = Vector3.new(1, 0, 0) end
	flatRight = flatRight.Unit
	local moveDir = Vector3.zero
	if manualKeys[Enum.KeyCode.W] or manualKeys[Enum.KeyCode.Up] then moveDir = moveDir + flatLook end
	if manualKeys[Enum.KeyCode.S] or manualKeys[Enum.KeyCode.Down] then moveDir = moveDir - flatLook end
	if manualKeys[Enum.KeyCode.D] or manualKeys[Enum.KeyCode.Right] then moveDir = moveDir + flatRight end
	if manualKeys[Enum.KeyCode.A] or manualKeys[Enum.KeyCode.Left] then moveDir = moveDir - flatRight end
	local flyUpKeyCode = Enum.KeyCode[state.flyUpKey]
	local flyDownKeyCode = Enum.KeyCode[state.flyDownKey]
	if flyUpKeyCode and manualKeys[flyUpKeyCode] then moveDir = moveDir + Vector3.new(0, 1, 0) end
	if flyDownKeyCode and manualKeys[flyDownKeyCode] then moveDir = moveDir - Vector3.new(0, 1, 0) end
	if moveDir.Magnitude > 0.01 then
		local safePoint = getSafePoint(carPart.Position + moveDir.Unit * stepSize)
		setCarPosition(safePoint)
		local actualMove = safePoint - carPart.Position
		if actualMove.Magnitude > 0.1 then carOrient.CFrame = safeLookAt(actualMove) * offCF end
	else setCarPosition(carPart.Position) end
end))

-- ========= AUTO LOCK =========
task.spawn(function()
	while not state.destroyed do
		task.wait(0.1)
		if not state.autoLock then continue end
		if state.lockedTarget and isValidTarget(state.lockedTarget) then continue end
		local newTarget = getClosestTarget()
		if newTarget and newTarget ~= state.lockedTarget then
			state.lockedTarget = newTarget
			if lockBtn then
				lockBtn.Text = "Locked: " .. newTarget.Name
				lockBtn.BackgroundColor3 = COLORS.success
			end
		end
	end
end)

-- ========= CLOSEST TARGET =========
task.spawn(function()
	while not state.destroyed do
		task.wait(0.1)
		if not state.closestTarget then continue end
		local newTarget, dist = getClosestByDistance()
		if newTarget then
			if state.lockedTarget ~= newTarget then
				state.lockedTarget = newTarget; state.lockedSeat = nil
			end
			if lockBtn then
				lockBtn.Text = string.format("Closest: %s (%.0fm)", newTarget.Name, dist)
				lockBtn.BackgroundColor3 = COLORS.accent
			end
		else
			if state.lockedTarget ~= nil then
				state.lockedTarget = nil
				if lockBtn then
					lockBtn.Text = "Lock Target: OFF"
					lockBtn.BackgroundColor3 = COLORS.card
				end
			end
		end
	end
end)

-- ========= AUTO PSEAT =========
task.spawn(function()
	while not state.destroyed do
		task.wait(0.1)
		if not state.autoTargetPSeat then continue end
		if not isInVehicleSeat() then
			if state.lockedSeat then
				state.lockedSeat = nil; state.lockedTarget = nil
				if lockBtn then
					lockBtn.Text = "AUTO PSeat: OFF (Not in car)"
					lockBtn.BackgroundColor3 = COLORS.warning
				end
			end
			continue
		end
		if state.lockedSeat and state.lockedSeat.Parent then
			local valid = isValidVehicleSeat(state.lockedSeat, state.maxSeatFromVehicle)
			if valid then
				local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				local origin = myRoot and myRoot.Position or camera.CFrame.Position
				local currentDist = (state.lockedSeat.Position - origin).Magnitude
				if currentDist <= 1000 then
					local occupant = nil
					for _, p in ipairs(Players:GetPlayers()) do
						if p ~= player and p.Character then
							local hum = p.Character:FindFirstChildOfClass("Humanoid")
							if hum and hum.Health > 0 and hum.SeatPart == state.lockedSeat then occupant = p; break end
						end
					end
					local modelName = "Vehicle"
					local mdl = state.lockedSeat:FindFirstAncestorOfClass("Model")
					if mdl then modelName = mdl.Name end
					if occupant then
						state.lockedTarget = occupant
						if lockBtn then
							lockBtn.Text = string.format("AUTO PSeat: %s (%s %.0fm)", modelName, occupant.Name, currentDist)
							lockBtn.BackgroundColor3 = COLORS.success
						end
					else
						state.lockedTarget = nil
						if lockBtn then
							lockBtn.Text = string.format("AUTO PSeat: %s (Empty %.0fm)", modelName, currentDist)
							lockBtn.BackgroundColor3 = COLORS.warning
						end
					end
					continue
				end
			else
				state.lockedSeat = nil; state.lockedTarget = nil
			end
		elseif state.lockedSeat and not state.lockedSeat.Parent then
			state.lockedSeat = nil; state.lockedTarget = nil
		end
		local seat, occupant, dist = getClosestSeat()
		if seat then
			state.lockedSeat = seat
			local modelName = "Vehicle"
			local mdl = seat:FindFirstAncestorOfClass("Model")
			if mdl then modelName = mdl.Name end
			if occupant then
				state.lockedTarget = occupant
				if lockBtn then
					lockBtn.Text = string.format("AUTO PSeat: %s (%s %.0fm)", modelName, occupant.Name, dist)
					lockBtn.BackgroundColor3 = COLORS.success
				end
			else
				state.lockedTarget = nil
				if lockBtn then
					lockBtn.Text = string.format("AUTO PSeat: %s (Empty %.0fm)", modelName, dist)
					lockBtn.BackgroundColor3 = COLORS.warning
				end
			end
		else
			state.lockedSeat = nil; state.lockedTarget = nil
			if lockBtn then
				lockBtn.Text = string.format("AUTO PSeat: None >= %.0fm", state.minSeatDistance)
				lockBtn.BackgroundColor3 = COLORS.warning
			end
		end
	end
end)

-- ========= AUTO PLAY LOOP =========
task.spawn(function()
	while not state.destroyed do
		task.wait(0.05)
		if not state.autoPlay or state.manualFly then
			if not state.manualFly then stopFlying(); stopCarLock() end
			state.stuckTimer = 0; state.lastStuckPos = nil
			continue
		end
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not (hum and root and hum.Health > 0) then stopFlying(); stopCarLock(); continue end
		if not hum.SeatPart then stopFlying(); stopCarLock(); continue end
		local mySeat = hum.SeatPart

		if not mySeat:IsA("VehicleSeat") or isPassengerSeat(mySeat) then
			stopFlying(); stopCarLock(); continue
		end

		local model = getVehicleModel(mySeat)

		updateOrbitAngle()

		if state.lockedSeat and state.lockedSeat.Parent ~= nil then
			local occupant = nil
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= player and p.Character then
					local tHum = p.Character:FindFirstChildOfClass("Humanoid")
					if tHum and tHum.Health > 0 and tHum.SeatPart == state.lockedSeat then occupant = p; break end
				end
			end
			if model and startCarLock(model) and carPart then
				endCarFreeze()
				for _, d in ipairs(model:GetDescendants()) do
					if d:IsA("VehicleSeat") then d.Throttle = 0; d.Steer = 0 end
				end
				updateTargetPrediction(state.lockedSeat, state.lockedSeat.Position, state.lockedSeat.AssemblyLinearVelocity)
				if state.autoZRoll then
					local roll, txt = computeAutoZRoll(state.lockedSeat, state.lockedSeat.Position,
						state.lockedSeat.AssemblyLinearVelocity, carPart.Position, state.lockedSeat.CFrame)
					state.offZ = roll
					if labelZSlider and fillZSlider then
						labelZSlider.Text = txt
						fillZSlider.Size = UDim2.new(math.clamp((state.offZ + 180)/360, 0, 1), 0, 1, 0)
					end
				else state.offZ = 0 end
				local seatPos = state.lockedSeat.Position
				local desiredPos = computeChasePosition(seatPos, state.lockedSeat, state.flyHeight)
				setCarPosition(desiredPos)
				setCarFacing(seatPos, desiredPos)
				if occupant then
					local oRoot = occupant.Character:FindFirstChild("HumanoidRootPart")
					if oRoot then
						local dx, dz = oRoot.Position.X - carPart.Position.X, oRoot.Position.Z - carPart.Position.Z
						if math.sqrt(dx*dx + dz*dz) <= state.attackRange then attackTarget(occupant) end
					end
				end
				checkStuckTeleport(seatPos, state.lockedSeat)
			else
				state.stuckTimer = 0; state.lastStuckPos = nil
			end
			continue
		end

		local target = getClosestTarget()
		local targetValid = false
		if target and target.Character then
			local tHum = target.Character:FindFirstChildOfClass("Humanoid")
			if tHum and tHum.Health > 0 then
				if state.ignoreWalkers then targetValid = tHum.SeatPart ~= nil
				else targetValid = true end
			end
		end
		if not targetValid then
			state.stuckTimer = 0; state.lastStuckPos = nil
			if model and startCarLock(model) and carPart then startCarFreeze()
			else stopFlying(); stopCarLock() end
			continue
		end
		endCarFreeze()
		if model and startCarLock(model) and carPart then
			for _, d in ipairs(model:GetDescendants()) do
				if d:IsA("VehicleSeat") then d.Throttle = 0; d.Steer = 0 end
			end
			local tHead = target.Character:FindFirstChild("Head")
			local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
			if tHead and tRoot then
				updateTargetPrediction(target, tHead.Position, tRoot.AssemblyLinearVelocity)
				if state.autoZRoll then
					local roll, txt = computeAutoZRoll(target, tHead.Position,
						tRoot.AssemblyLinearVelocity, carPart.Position, tHead.CFrame)
					state.offZ = roll
					if labelZSlider and fillZSlider then
						labelZSlider.Text = txt
						fillZSlider.Size = UDim2.new(math.clamp((state.offZ + 180)/360, 0, 1), 0, 1, 0)
					end
				else state.offZ = 0 end
				local desiredPos = computeChasePosition(tHead.Position, tRoot, state.flyHeight)
				setCarPosition(desiredPos)
				setCarFacing(tHead.Position, desiredPos)
				local dx, dz = tRoot.Position.X - carPart.Position.X, tRoot.Position.Z - carPart.Position.Z
				if math.sqrt(dx*dx + dz*dz) <= state.attackRange then attackTarget(target) end
				checkStuckTeleport(tHead.Position, tRoot)
			end
		end
	end
end)

-- ========= AUTO GET SEAT =========
task.spawn(function()
	while not state.destroyed do
		task.wait(0.1)
		if not state.autoGetSeat then
			state.getSeatStage = 0; state.getSeatTarget = nil; continue
		end
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not (hum and root and hum.Health > 0) then state.getSeatStage = 0; continue end
		if hum.SeatPart and hum.SeatPart:IsA("VehicleSeat") then
			state.getSeatStage = 0; state.getSeatTarget = nil; continue
		end
		if hum.SeatPart and isPassengerSeat(hum.SeatPart) then
			if VirtualInputManager then
				VirtualInputManager:SendKeyEvent(true, "Space", false, game)
				task.wait(0.05)
				VirtualInputManager:SendKeyEvent(false, "Space", false, game)
			end
			task.wait(0.4)
			local emptySeat = findNearestEmptyVehicleSeat(7)
			if emptySeat then
				hum:MoveTo(emptySeat.Position)
				state.getSeatStage = 4; state.getSeatTarget = emptySeat
			end
			continue
		end
		if state.getSeatStage == 0 then state.getSeatStage = 1; state.getSeatSearchStart = tick() end
		if state.getSeatStage == 1 then
			local button = findNearestSpawnButton(150)
			if button then state.getSeatTarget = button; state.getSeatStage = 2
			elseif tick() - state.getSeatSearchStart >= 5 then
				pcall(function() hum.Health = 0 end); state.getSeatStage = 0
			end
			continue
		end
		if state.getSeatStage == 2 then
			local button = state.getSeatTarget
			if not button or not button.Parent then state.getSeatStage = 0; state.getSeatTarget = nil; continue end
			local dx, dz = button.Position.X - root.Position.X, button.Position.Z - root.Position.Z
			local flatDist = math.sqrt(dx*dx + dz*dz)
			if flatDist > 2 then hum:MoveTo(button.Position)
			else
				hum:MoveTo(root.Position)
				if flatDist > 0.01 then
					local flatDir = Vector3.new(dx, 0, dz).Unit
					root.CFrame = CFrame.lookAt(root.Position, root.Position + flatDir)
				end
				camera.CFrame = CFrame.lookAt(camera.CFrame.Position, button.Position)
				task.wait(0.2)
				local prompt = button:FindFirstChildOfClass("ProximityPrompt")
				if prompt then
					pcall(function() prompt:InputHoldBegin() end)
					task.wait(math.max(prompt.HoldDuration, 0.05) + 0.1)
					pcall(function() prompt:InputHoldEnd() end)
				elseif VirtualInputManager then
					VirtualInputManager:SendKeyEvent(true, "E", false, game)
					task.wait(0.05)
					VirtualInputManager:SendKeyEvent(false, "E", false, game)
				end
				state.getSeatStage = 3; state.getSeatEWaitStart = tick()
			end
			continue
		end
		if state.getSeatStage == 3 then
			if tick() - state.getSeatEWaitStart >= 2 then state.getSeatStage = 4 end
			continue
		end
		if state.getSeatStage == 4 then
			if hum.SeatPart and isPassengerSeat(hum.SeatPart) then
				if VirtualInputManager then
					VirtualInputManager:SendKeyEvent(true, "Space", false, game)
					task.wait(0.05)
					VirtualInputManager:SendKeyEvent(false, "Space", false, game)
				end
				task.wait(0.4); continue
			end
			local seat = findNearestEmptyVehicleSeat(7)
			if seat then hum:MoveTo(seat.Position)
			else state.getSeatStage = 0; state.getSeatTarget = nil end
		end
	end
end)

-- ========= PLAYER LIST =========
local playerListGui, playerListTitle, playerListScroll
local playerEntries = {}
local posBtns = {}

local function setListPosition(pos)
	local changed = state.listPosition ~= pos
	state.listPosition = pos
	if changed then scheduleConfigSave() end
	if not playerListGui then return end
	if pos == "top" then playerListGui.Position = UDim2.new(0.5, -110, 0, 80)
	elseif pos == "bottom" then playerListGui.Position = UDim2.new(0.5, -110, 1, -360)
	elseif pos == "left" then playerListGui.Position = UDim2.new(0, 10, 0.5, -170)
	elseif pos == "right" then playerListGui.Position = UDim2.new(1, -230, 0.5, -170) end
	for p, btn in pairs(posBtns) do
		if btn and btn.Parent then
			btn.BackgroundColor3 = (p == pos) and COLORS.accent or COLORS.card
		end
	end
end

local function buildPlayerListGui()
	playerListGui = Instance.new("Frame")
	playerListGui.Size = UDim2.new(0, 220, 0, 340)
	playerListGui.Position = UDim2.new(0, 10, 0.5, -170)
	playerListGui.BackgroundColor3 = COLORS.panel
	playerListGui.BorderSizePixel = 0
	playerListGui.Active = true
	playerListGui.Draggable = true
	playerListGui.Visible = false
	playerListGui.ZIndex = 100
	playerListGui.Parent = screenGui
	Instance.new("UICorner", playerListGui).CornerRadius = UDim.new(0, 12)
	local plStroke = Instance.new("UIStroke")
	plStroke.Color = COLORS.border
	plStroke.Thickness = 1
	plStroke.Transparency = 0.2
	plStroke.Parent = playerListGui

	local plHeader = Instance.new("Frame")
	plHeader.Size = UDim2.new(1, 0, 0, 32)
	plHeader.BackgroundColor3 = COLORS.bg
	plHeader.BorderSizePixel = 0
	plHeader.ZIndex = 101
	plHeader.Parent = playerListGui
	Instance.new("UICorner", plHeader).CornerRadius = UDim.new(0, 12)
	local plClip = Instance.new("Frame")
	plClip.Size = UDim2.new(1, 0, 0, 10)
	plClip.Position = UDim2.new(0, 0, 1, -10)
	plClip.BackgroundColor3 = COLORS.bg
	plClip.BorderSizePixel = 0
	plClip.ZIndex = 101
	plClip.Parent = plHeader

	playerListTitle = Instance.new("TextLabel")
	playerListTitle.Size = UDim2.new(1, -116, 1, 0)
	playerListTitle.Position = UDim2.new(0, 10, 0, 0)
	playerListTitle.BackgroundTransparency = 1
	playerListTitle.Text = "PLAYERS (0)"
	playerListTitle.TextColor3 = COLORS.text
	playerListTitle.Font = Enum.Font.GothamBold
	playerListTitle.TextSize = 11
	playerListTitle.TextXAlignment = Enum.TextXAlignment.Left
	playerListTitle.ZIndex = 102
	playerListTitle.Parent = plHeader

	local posFrame = Instance.new("Frame")
	posFrame.Size = UDim2.new(0, 100, 0, 20)
	posFrame.Position = UDim2.new(1, -106, 0.5, -10)
	posFrame.BackgroundTransparency = 1
	posFrame.ZIndex = 103
	posFrame.Parent = plHeader

	local posList = {
		{symbol = "▲", pos = "top", x = 0},
		{symbol = "▼", pos = "bottom", x = 26},
		{symbol = "◀", pos = "left", x = 52},
		{symbol = "▶", pos = "right", x = 78},
	}
	for _, data in ipairs(posList) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0, 22, 0, 20)
		btn.Position = UDim2.new(0, data.x, 0, 0)
		btn.BackgroundColor3 = (state.listPosition == data.pos) and COLORS.accent or COLORS.card
		btn.Text = data.symbol
		btn.TextColor3 = COLORS.text
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 11
		btn.AutoButtonColor = false
		btn.ZIndex = 104
		btn.Parent = posFrame
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
		local bStroke = Instance.new("UIStroke")
		bStroke.Color = COLORS.border
		bStroke.Thickness = 1
		bStroke.Transparency = 0.5
		bStroke.Parent = btn
		btn.Activated:Connect(function() setListPosition(data.pos) end)
		posBtns[data.pos] = btn
	end

	playerListScroll = Instance.new("ScrollingFrame")
	playerListScroll.Size = UDim2.new(1, -12, 1, -40)
	playerListScroll.Position = UDim2.new(0, 6, 0, 36)
	playerListScroll.BackgroundTransparency = 1
	playerListScroll.BorderSizePixel = 0
	playerListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	playerListScroll.ScrollBarThickness = 4
	playerListScroll.ScrollBarImageColor3 = COLORS.accent
	playerListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	playerListScroll.ZIndex = 101
	playerListScroll.Parent = playerListGui

	local plLayout = Instance.new("UIListLayout")
	plLayout.Padding = UDim.new(0, 4)
	plLayout.SortOrder = Enum.SortOrder.LayoutOrder
	plLayout.Parent = playerListScroll
end

buildPlayerListGui()
setListPosition(state.listPosition)

local function updatePlayerList()
	if state.destroyed or not playerListGui then return end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p.Character then
			highlightManager.apply(p.Character, p == state.lockedTarget)
		end
	end
	if not state.playerList then playerListGui.Visible = false; return end
	playerListGui.Visible = true

	local items = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if isAlivePlayer(p) then
			local head = p.Character:FindFirstChild("Head")
			local hum = p.Character:FindFirstChildOfClass("Humanoid")
			if head and hum then
				local dist = (head.Position - camera.CFrame.Position).Magnitude
				local status, isWalker = "Walking", true
				if hum.SeatPart then
					if hum.SeatPart:IsA("VehicleSeat") then status = "Driver"; isWalker = false
					elseif isPassengerSeat(hum.SeatPart) then status = "Passenger"; isWalker = false
					else status = "Seated"; isWalker = false end
				end
				local isValid = not (state.ignoreWalkers and isWalker)
				if state.ignorePassengers and hum.SeatPart and isPassengerSeat(hum.SeatPart) then
					isValid = false
				end
				table.insert(items, {player = p, dist = dist, status = status, isValid = isValid, isWalker = isWalker})
			end
		end
	end
	table.sort(items, function(a, b) return a.dist < b.dist end)
	if playerListTitle then
		playerListTitle.Text = string.format("PLAYERS (%d)", #items)
	end

	local i = 1
	for _, item in ipairs(items) do
		local p = item.player
		local entry = playerEntries[p]
		if not entry or not entry.Parent then
			entry = Instance.new("TextButton")
			entry.Name = "Entry_" .. p.Name
			entry.Size = UDim2.new(1, 0, 0, 34)
			entry.BorderSizePixel = 0
			entry.Text = ""
			entry.AutoButtonColor = false
			entry.ZIndex = 102
			entry.Parent = playerListScroll
			Instance.new("UICorner", entry).CornerRadius = UDim.new(0, 6)
			local nameLabel = Instance.new("TextLabel")
			nameLabel.Name = "NameLabel"
			nameLabel.Size = UDim2.new(1, -60, 1, 0)
			nameLabel.Position = UDim2.new(0, 8, 0, 0)
			nameLabel.BackgroundTransparency = 1
			nameLabel.TextColor3 = COLORS.text
			nameLabel.Font = Enum.Font.GothamMedium
			nameLabel.TextSize = 11
			nameLabel.TextXAlignment = Enum.TextXAlignment.Left
			nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
			nameLabel.ZIndex = 103
			nameLabel.Parent = entry
			local distLabel = Instance.new("TextLabel")
			distLabel.Name = "DistLabel"
			distLabel.Size = UDim2.new(0, 50, 1, 0)
			distLabel.Position = UDim2.new(1, -52, 0, 0)
			distLabel.BackgroundTransparency = 1
			distLabel.TextColor3 = COLORS.textMuted
			distLabel.Font = Enum.Font.GothamBold
			distLabel.TextSize = 10
			distLabel.ZIndex = 103
			distLabel.Parent = entry
			entry.Activated:Connect(function()
				local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				local isWalker = hum and not hum.SeatPart
				if state.ignoreWalkers and isWalker then
					notify("Walker blocked by 'Ignore Walkers' toggle", "warning")
					return
				end
				if state.ignorePassengers and hum and hum.SeatPart and isPassengerSeat(hum.SeatPart) then
					notify("Passenger blocked by 'Ignore Passenger' toggle", "warning")
					return
				end
				state.lockedTarget = p; state.lockedSeat = nil
				if lockBtn then
					lockBtn.Text = "Locked: " .. p.Name
					lockBtn.BackgroundColor3 = COLORS.success
				end
				notify("Locked: " .. p.Name, "success")
			end)
			playerEntries[p] = entry
		end
		entry.LayoutOrder = i
		if state.lockedTarget == p then entry.BackgroundColor3 = COLORS.success
		elseif not item.isValid then entry.BackgroundColor3 = COLORS.cardHover
		else entry.BackgroundColor3 = COLORS.card end
		entry.NameLabel.Text = item.status .. " " .. p.Name
		entry.NameLabel.TextColor3 = item.isValid and COLORS.text or COLORS.textMuted
		entry.DistLabel.Text = string.format("%.0fm", item.dist)
		i = i + 1
	end
	for p, entry in pairs(playerEntries) do
		local found = false
		for _, item in ipairs(items) do
			if item.player == p then found = true; break end
		end
		if not found then entry:Destroy(); playerEntries[p] = nil end
	end
end

task.spawn(function()
	while not state.destroyed do
		task.wait(0.3)
		pcall(updatePlayerList)
	end
end)

-- ========= DESTROY =========
local function destroyMenu()
	if state.destroyed then return end
	if cancelActiveKeybindCapture then cancelActiveKeybindCapture() end
	if menuTween then menuTween:Cancel(); menuTween = nil end
	if bodyTween then bodyTween:Cancel(); bodyTween = nil end
	highlightManager.clearAll()
	state.autoPlay = false; state.manualFly = false; state.targetLock = false
	state.cameraToTarget = false; state.cameraToTargetVehicleSeatOnly = false
	state.raycastD = false; state.autoLock = false
	state.closestTarget = false; state.autoTargetPSeat = false
	state.autoGetSeat = false; state.autoZPredict = false; state.straightOnlyD = false
	state.getSeatStage = 0; state.getSeatTarget = nil
	state.stuckTimer = 0; state.lastStuckPos = nil; state.lastStuckCheck = nil
	state.shootTeleport = false; state.shootCooldown = 0; state.shootFollowing = false
	state.noCollision = false
	pcall(removeNoCollision)
	targetHistory = {}
	state.playerList = false
	for p, entry in pairs(playerEntries) do
		if entry and entry.Parent then entry:Destroy() end
		playerEntries[p] = nil
	end
	for p, btn in pairs(posBtns) do
		if btn and btn.Parent then btn:Destroy() end
		posBtns[p] = nil
	end
	pcall(stopFlying); pcall(stopCarLock)
	TrainAPI.stopScript()
	pcall(unmountMiniMap)
	local myHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if myHum then camera.CameraSubject = myHum; camera.CameraType = Enum.CameraType.Custom end
	state.destroyed = true
	for _, conn in ipairs(_connections) do pcall(function() conn:Disconnect() end) end
	_connections = {}
	if screenGui and screenGui.Parent then screenGui:Destroy() end
end

-- ============================================================
-- TRAIN API SYSTEM
-- ============================================================
TrainAPI = (function() -- Removed 'local' to assign to forward-declared variable
	local TS_Players = Players
	local TS_Workspace = Workspace
	local TS_RunService = RunService
	local TS_UIS = UserInputService
	local TS_player = player
	local TS_camera = camera

	local CFG = {
		CLONE_AXLE = false, MAGNET_FORCE = 2500, MAGNET_FORCE_DOWN = 2500,
		VELY_THRESHOLD = 5, OFFSET_MIN_Y = -2.0, OFFSET_MAX_Y = -1.5,
		MAX_SPEED = 60, SPEED_CURVE = 1, OFFSET_LERP = 6, SIT_DELAY = 0.5,
		FLY_SPEED = 1, VFLY_SPEED = 1, QE_FLY = false, FLY_VEHICLE_MODE = true,
		DIVIDE_BY_WHEEL_COUNT = false, APPLY_AT_CENTER_OF_MASS = false,
		HORIZONTAL_ONLY = true, AUTO_RESET_ON_STAND = false, PAUSE_STABILIZER = false,
	}
	local DEFAULTS = table.clone(CFG)

	local RAILS_FOLDER_NAME = "Rails"
	local IGNORE_COLLISION_NAMES = { ["Base"] = true, ["Decoration"] = true }
	local AXLE_NAME = "Axle"
	local CLONE_SUFFIX = "_Cloned"
	local CART_BASE = "CartBase"
	local BASEPLATES_FOLDER_NAME = "Baseplates"
	local SEAT_NAME_FILTER = nil
	local SPEED_ATTRIBUTE = nil
	local WHEEL_KEYWORDS = {"wheel","roue","tire","axle","roda","tyre","pneu"}
	local STAB_ATT_NAME = "_StabVFAtt"
	local STAB_ENABLED = true

	local running, busy = true, false
	local FLYING = false
	local connections = {}
	local watchedSeats = {}
	local processedAxles = setmetatable({}, {__mode = "k"})
	local originalProps = setmetatable({}, {__mode = "k"})
	local createdClones = {}
	local axleRigs = {}
	local sittingSeat = nil
	local currentHumanoid = nil
	local humanoidConn = nil

	local stabilizerState = {
		enabled = STAB_ENABLED, currentCart = nil, refPart = nil,
		allVF = {}, createdAtts = {}, heartbeatConn = nil,
	}

	local function connect(signal, fn)
		local c = signal:Connect(fn)
		table.insert(connections, c)
		return c
	end

	local function getCharacter()
		return TS_player.Character or TS_player.CharacterAdded:Wait()
	end
	local function getRoot(char)
		return char:FindFirstChild("HumanoidRootPart") or char:WaitForChild("HumanoidRootPart", 5)
	end
	local function getHumanoid(char)
		return char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
	end

	local function setProp(part, prop, value)
		local saved = originalProps[part]
		if not saved then saved = {}; originalProps[part] = saved end
		if saved[prop] == nil then saved[prop] = part[prop] end
		part[prop] = value
	end

	local function restoreProps()
		for part, props in pairs(originalProps) do
			if part.Parent then
				for prop, value in pairs(props) do part[prop] = value end
			end
		end
		table.clear(originalProps)
	end

	local function isBaseplate(name)
		return string.find(string.lower(name), "baseplate") ~= nil
	end

	local function collectParts(root)
		local parts = {}
		if root:IsA("BasePart") then table.insert(parts, root) end
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("BasePart") then table.insert(parts, d) end
		end
		return parts
	end

	local function isTargetSeat(seat)
		if not seat or not seat.Parent then return false end
		if not (seat:IsA("Seat") or seat:IsA("VehicleSeat")) then return false end
		if SEAT_NAME_FILTER and not SEAT_NAME_FILTER[seat.Name] then return false end
		return true
	end

	local function speedToOffsetY(speed)
		local t = math.clamp(speed / math.max(CFG.MAX_SPEED, 0.001), 0, 1)
		if CFG.SPEED_CURVE ~= 1 then t = t ^ CFG.SPEED_CURVE end
		return CFG.OFFSET_MIN_Y + (CFG.OFFSET_MAX_Y - CFG.OFFSET_MIN_Y) * t
	end

	-- Rails
	local railsFolder = TS_Workspace:FindFirstChild(RAILS_FOLDER_NAME, true)

	local function applyRailFilter(obj)
		if obj:IsA("BasePart") and IGNORE_COLLISION_NAMES[obj.Name] then
			setProp(obj, "CanCollide", false)
		end
	end

	local function filterRailsIn(container)
		applyRailFilter(container)
		for _, obj in ipairs(container:GetDescendants()) do applyRailFilter(obj) end
	end

	local function applyRailsFilter()
		if railsFolder and railsFolder.Parent then filterRailsIn(railsFolder) end
	end

	if railsFolder then
		filterRailsIn(railsFolder)
		connect(railsFolder.DescendantAdded, applyRailFilter)
	end

		-- Baseplates (Enhanced & Reliable Collision Restoration)
	local baseplatesFolders, baseplateSnapshot, folderConns = {}, {}, {}
	local seatDestroyConn = nil
	local baseplatesOff = false

	local function recordOriginalCollision(obj)
		if not obj:IsA("BasePart") then return end
		if baseplateSnapshot[obj] == nil then
			baseplateSnapshot[obj] = obj.CanCollide
		end
		if baseplatesOff then
			obj.CanCollide = false
		end
	end

	local function registerBaseplatesFolder(folder)
		if baseplatesFolders[folder] then return end
		baseplatesFolders[folder] = true

		recordOriginalCollision(folder)
		for _, d in ipairs(folder:GetDescendants()) do
			recordOriginalCollision(d)
		end

		if not folderConns[folder] then
			folderConns[folder] = folder.DescendantAdded:Connect(recordOriginalCollision)
		end
	end

	local function isInsideBaseplates(obj)
		for folder in pairs(baseplatesFolders) do
			if folder.Parent and obj:IsDescendantOf(folder) then return true end
		end
		return false
	end

	local function restoreBaseplates()
		if not baseplatesOff then return end
		baseplatesOff = false

		if seatDestroyConn then
			seatDestroyConn:Disconnect()
			seatDestroyConn = nil
		end

		for part, origValue in pairs(baseplateSnapshot) do
			if part and part.Parent then
				part.CanCollide = origValue
			else
				baseplateSnapshot[part] = nil
			end
		end

		task.delay(0.1, function()
			if not baseplatesOff and running then
				for part, origValue in pairs(baseplateSnapshot) do
					if part and part.Parent then
						part.CanCollide = origValue
					end
				end
			end
		end)
	end

	local function disableBaseplates()
		if not next(baseplatesFolders) then return end
		baseplatesOff = true

		for folder in pairs(baseplatesFolders) do
			if folder.Parent then
				recordOriginalCollision(folder)
				for _, d in ipairs(folder:GetDescendants()) do
					recordOriginalCollision(d)
				end
			end
		end

		if seatDestroyConn then seatDestroyConn:Disconnect(); seatDestroyConn = nil end
		local currentSeat = (currentHumanoid and currentHumanoid.Parent) and currentHumanoid.SeatPart or nil
		if currentSeat then
			seatDestroyConn = currentSeat.AncestryChanged:Connect(function(_, parent)
				if not parent then
					restoreBaseplates()
				end
			end)
		end
	end

	-- Stabilizer
	local function cleanupStabilizer()
		local st = stabilizerState
		if st.heartbeatConn then st.heartbeatConn:Disconnect(); st.heartbeatConn = nil end
		for _, vf in ipairs(st.allVF) do if vf and vf.Parent then vf:Destroy() end end
		for _, att in ipairs(st.createdAtts) do if att and att.Parent then att:Destroy() end end
		st.allVF, st.createdAtts = {}, {}
		st.currentCart, st.refPart = nil, nil
	end

	local function getWheels(cart)
		local wheels, seen = {}, {}
		for _, part in ipairs(cart:GetDescendants()) do
			if part:IsA("BasePart") and not part.Anchored and not isInsideBaseplates(part) then
				local name = string.lower(part.Name)
				for _, kw in ipairs(WHEEL_KEYWORDS) do
					if string.find(name, kw, 1, true) then
						if not seen[part] then seen[part] = true; table.insert(wheels, part) end
						break
					end
				end
			end
		end
		if #wheels == 0 then
			local allParts = {}
			for _, part in ipairs(cart:GetDescendants()) do
				if part:IsA("BasePart") and not part.Anchored
					and not seen[part] and not isInsideBaseplates(part) then
					seen[part] = true; table.insert(allParts, part)
				end
			end
			local pp = cart.PrimaryPart
			if pp and not pp.Anchored and not seen[pp] then
				seen[pp] = true; table.insert(allParts, pp)
			end
			table.sort(allParts, function(a, b) return a.Position.Y < b.Position.Y end)
			local count = math.max(1, math.floor(#allParts / 3))
			for i = 1, math.min(count, #allParts) do table.insert(wheels, allParts[i]) end
		end
		return wheels
	end

	local function applyStabilizer(cart)
		if not cart or not cart.Parent then return end
		cleanupStabilizer()
		local wheels = getWheels(cart)
		if #wheels == 0 then return end
		stabilizerState.currentCart = cart
		for _, part in ipairs(wheels) do
			if part and part.Parent then
				local att = part:FindFirstChild(STAB_ATT_NAME)
				if not att then
					att = Instance.new("Attachment")
					att.Name = STAB_ATT_NAME
					att.Parent = part
					table.insert(stabilizerState.createdAtts, att)
				end
				local vf = Instance.new("VectorForce")
				vf.Name = "_StabVF"
				vf.Attachment0 = att
				vf.RelativeTo = Enum.ActuatorRelativeTo.World
				vf.ApplyAtCenterOfMass = CFG.APPLY_AT_CENTER_OF_MASS
				vf.Force = Vector3.zero
				vf.Parent = part
				table.insert(stabilizerState.allVF, vf)
			end
		end
		local refPart = cart:FindFirstChild(CART_BASE, true)
		if refPart and not refPart:IsA("BasePart") then
			refPart = refPart:FindFirstChildWhichIsA("BasePart", true)
		end
		refPart = refPart or cart.PrimaryPart or wheels[1]
		if not refPart then return end
		stabilizerState.refPart = refPart

		stabilizerState.heartbeatConn = TS_RunService.Heartbeat:Connect(function()
			local st = stabilizerState
			if not running or not refPart.Parent then cleanupStabilizer(); return end
			if FLYING or CFG.PAUSE_STABILIZER or refPart.Anchored then
				for _, vf in ipairs(st.allVF) do
					if vf.Parent then vf.Force = Vector3.zero end
				end
				return
			end
			local forceMag = 0
			if st.enabled then
				local velY = refPart.AssemblyLinearVelocity.Y
				forceMag = (math.abs(velY) > CFG.VELY_THRESHOLD)
					and CFG.MAGNET_FORCE_DOWN or CFG.MAGNET_FORCE
			end
			local count = math.max(1, #st.allVF)
			for i = #st.allVF, 1, -1 do
				local vf = st.allVF[i]
				if vf.Parent and vf.Attachment0 and vf.Attachment0.Parent then
					local f = forceMag * vf.Parent.AssemblyMass
					if CFG.DIVIDE_BY_WHEEL_COUNT then f = f / count end
					vf.Force = Vector3.new(0, -f, 0)
				else
					vf:Destroy(); table.remove(st.allVF, i)
				end
			end
		end)
	end

	local function refreshStabilizer()
		local cart = stabilizerState.currentCart
		if stabilizerState.enabled and cart and cart.Parent then applyStabilizer(cart) end
	end

	local function findCartFromSeat(seat)
		return seat and seat:FindFirstAncestorWhichIsA("Model") or nil
	end

	local function onSeatChanged(seat)
		cleanupStabilizer()
		if not seat then return end
		local cart = findCartFromSeat(seat)
		if not cart then return end
		stabilizerState.currentCart = cart
		if stabilizerState.enabled then applyStabilizer(cart) end
	end

	local function setStabilizerEnabled(on)
		stabilizerState.enabled = on
		local seat = (currentHumanoid and currentHumanoid.Parent) and currentHumanoid.SeatPart or nil
		onSeatChanged(isTargetSeat(seat) and seat or nil)
	end

	-- Clone + weld
	local function cloneAndAttachAxle(originalAxle)
		if not CFG.CLONE_AXLE then return end
		if processedAxles[originalAxle] then return end
		local parentFolder = originalAxle.Parent
		if not parentFolder then return end
		local cartBase = parentFolder:FindFirstChild(CART_BASE)
		if not cartBase then
			local trainModel = originalAxle:FindFirstAncestorWhichIsA("Model")
			if trainModel then cartBase = trainModel:FindFirstChild(CART_BASE, true) end
		end
		if not cartBase then return end
		local basePart = cartBase:IsA("BasePart") and cartBase
			or cartBase:FindFirstChildWhichIsA("BasePart", true)
		if not basePart then return end
		local startY = CFG.OFFSET_MIN_Y
		local clone = originalAxle:Clone()
		clone.Name = originalAxle.Name .. CLONE_SUFFIX
		clone:PivotTo(originalAxle:GetPivot() * CFrame.new(0, startY, 0))
		clone.Parent = parentFolder
		local rig = {
			root = clone, base = basePart, welds = {},
			baseY = startY, y = startY, lastDy = 0, speed = 0, lastPos = basePart.Position,
		}
		for _, part in ipairs(collectParts(clone)) do
			setProp(part, "CanCollide", not isBaseplate(part.Name))
			setProp(part, "Anchored", false)
			setProp(part, "Massless", true)
			local weld = Instance.new("Weld")
			weld.Name = "AxleWeld"
			weld.Part0 = basePart
			weld.Part1 = part
			local rel0 = basePart.CFrame:ToObjectSpace(part.CFrame)
			weld.C0, weld.C1 = rel0, CFrame.new()
			weld.Parent = part
			table.insert(rig.welds, { weld = weld, rel0 = rel0 })
		end
		processedAxles[originalAxle] = true
		table.insert(createdClones, clone)
		table.insert(axleRigs, rig)
	end

	local function processTrain(trainModel)
		for _, desc in ipairs(trainModel:GetDescendants()) do
			if desc:IsA("BasePart") and isBaseplate(desc.Name) and not isInsideBaseplates(desc) then
				setProp(desc, "CanCollide", false)
			end
		end
		if CFG.CLONE_AXLE then
			for _, desc in ipairs(trainModel:GetDescendants()) do
				if desc.Name == AXLE_NAME and desc:IsA("PVInstance") then
					cloneAndAttachAxle(desc)
				end
			end
		end
		refreshStabilizer()
	end

	local function removeClones()
		local count = 0
		for i = #createdClones, 1, -1 do
			local clone = createdClones[i]
			createdClones[i] = nil
			if clone and clone.Parent then clone:Destroy(); count += 1 end
		end
		for _, obj in ipairs(TS_Workspace:GetDescendants()) do
			if obj.Parent and obj.Name == AXLE_NAME .. CLONE_SUFFIX then
				obj:Destroy(); count += 1
			end
		end
		table.clear(processedAxles)
		table.clear(axleRigs)
		return count
	end

	local function setCloneEnabled(on)
		CFG.CLONE_AXLE = on
		if on then
			local seat = (currentHumanoid and currentHumanoid.Parent) and currentHumanoid.SeatPart or nil
			if isTargetSeat(seat) then
				local trainModel = findCartFromSeat(seat)
				if trainModel then processTrain(trainModel) end
			end
		else
			removeClones()
			refreshStabilizer()
		end
	end

	-- Wheel height by speed
	local function measureSpeed(rig, dt)
		if SPEED_ATTRIBUTE then
			local v = rig.base:GetAttribute(SPEED_ATTRIBUTE)
			if typeof(v) == "number" then return math.abs(v) end
		end
		local vel = rig.base.AssemblyLinearVelocity
		local pos = rig.base.Position
		local delta = pos - rig.lastPos
		rig.lastPos = pos
		if CFG.HORIZONTAL_ONLY then
			vel = Vector3.new(vel.X, 0, vel.Z)
			delta = Vector3.new(delta.X, 0, delta.Z)
		end
		local deltaSpeed = (dt > 0) and (delta.Magnitude / dt) or 0
		if rig.base.Anchored then return deltaSpeed end
		return math.max(vel.Magnitude, deltaSpeed)
	end

	connect(TS_RunService.Heartbeat, function(dt)
		if not running or #axleRigs == 0 then return end
		local alpha = 1 - math.exp(-CFG.OFFSET_LERP * math.max(dt, 0.0001))
		for i = #axleRigs, 1, -1 do
			local rig = axleRigs[i]
			if not rig.root.Parent or not rig.base.Parent then
				table.remove(axleRigs, i)
			else
				local speed = measureSpeed(rig, dt)
				rig.speed = speed
				rig.y += (speedToOffsetY(speed) - rig.y) * alpha
				local dy = rig.y - rig.baseY
				if math.abs(dy - rig.lastDy) > 0.0005 then
					rig.lastDy = dy
					local shift = CFrame.new(0, dy, 0)
					for _, e in ipairs(rig.welds) do
						if e.weld.Parent then e.weld.C0 = shift * e.rel0 end
					end
				end
			end
		end
	end)

	-- Fly
	local flyKeyDown, flyKeyUp

	local function NOFLY()
		FLYING = false
		if flyKeyDown then flyKeyDown:Disconnect() flyKeyDown = nil end
		if flyKeyUp then flyKeyUp:Disconnect() flyKeyUp = nil end
		local char = getCharacter()
		local humanoid = getHumanoid(char)
		if humanoid then humanoid.PlatformStand = false end
		pcall(function()
			TS_camera.CameraType = Enum.CameraType.Custom
		end)
	end

	local function sFLY(vfly)
		local char = getCharacter()
		local root = getRoot(char)
		local humanoid = getHumanoid(char)
		if not root or not humanoid then return end
		if flyKeyDown then flyKeyDown:Disconnect() flyKeyDown = nil end
		if flyKeyUp then flyKeyUp:Disconnect() flyKeyUp = nil end
		local T = root
		local CONTROL = {F=0,B=0,L=0,R=0,Q=0,E=0}
		local lCONTROL = {F=0,B=0,L=0,R=0,Q=0,E=0}
		local SPEED = 0
		local function FLY()
			FLYING = true
			local BG = Instance.new("BodyGyro")
			local BV = Instance.new("BodyVelocity")
			BG.P = 9e4; BG.Parent = T; BV.Parent = T
			BG.maxTorque = Vector3.new(9e9, 9e9, 9e9)
			BG.cframe = T.CFrame
			BV.velocity = Vector3.new(0, 0, 0)
			BV.maxForce = Vector3.new(9e9, 9e9, 9e9)
			task.spawn(function()
				repeat
					task.wait()
					if not root or not root.Parent then break end
					if not humanoid or not humanoid.Parent then break end
					if not vfly and humanoid then humanoid.PlatformStand = true end
					if CONTROL.L + CONTROL.R ~= 0 or CONTROL.F + CONTROL.B ~= 0 or CONTROL.Q + CONTROL.E ~= 0 then
						SPEED = 50
					elseif SPEED ~= 0 then SPEED = 0 end
					if (CONTROL.L+CONTROL.R) ~= 0 or (CONTROL.F+CONTROL.B) ~= 0 or (CONTROL.Q+CONTROL.E) ~= 0 then
						BV.velocity = ((TS_camera.CFrame.LookVector * (CONTROL.F+CONTROL.B)) + ((TS_camera.CFrame * CFrame.new(CONTROL.L+CONTROL.R, (CONTROL.F+CONTROL.B+CONTROL.Q+CONTROL.E)*0.2, 0).Position) - TS_camera.CFrame.Position)) * SPEED
						lCONTROL = {F=CONTROL.F,B=CONTROL.B,L=CONTROL.L,R=CONTROL.R,Q=CONTROL.Q,E=CONTROL.E}
					elseif SPEED ~= 0 then
						BV.velocity = ((TS_camera.CFrame.LookVector * (lCONTROL.F+lCONTROL.B)) + ((TS_camera.CFrame * CFrame.new(lCONTROL.L+lCONTROL.R, (lCONTROL.F+lCONTROL.B+lCONTROL.Q+lCONTROL.E)*0.2, 0).Position) - TS_camera.CFrame.Position)) * SPEED
					else
						BV.velocity = Vector3.new(0, 0, 0)
					end
					BG.cframe = TS_camera.CFrame
				until not FLYING
				CONTROL = {F=0,B=0,L=0,R=0,Q=0,E=0}
				lCONTROL = {F=0,B=0,L=0,R=0,Q=0,E=0}
				SPEED = 0
				if BG then BG:Destroy() end
				if BV then BV:Destroy() end
				if humanoid then humanoid.PlatformStand = false end
			end)
		end

		flyKeyDown = TS_UIS.InputBegan:Connect(function(input, gpe)
			if gpe or not FLYING or isCapturingKeybind then return end
			if input.UserInputType == Enum.UserInputType.Keyboard then
				local KEY = input.KeyCode.Name:lower()
				local sp = vfly and CFG.VFLY_SPEED or CFG.FLY_SPEED
				if KEY == "w" then CONTROL.F = sp
				elseif KEY == "s" then CONTROL.B = -sp
				elseif KEY == "a" then CONTROL.L = -sp
				elseif KEY == "d" then CONTROL.R = sp
				elseif CFG.QE_FLY and KEY == state.flyUpKey:lower() then CONTROL.Q = sp * 2
				elseif CFG.QE_FLY and KEY == state.flyDownKey:lower() then CONTROL.E = -sp * 2
				end
				pcall(function() TS_camera.CameraType = Enum.CameraType.Track end)
			end
		end)

		flyKeyUp = TS_UIS.InputEnded:Connect(function(input)
			if not FLYING or isCapturingKeybind then return end
			if input.UserInputType == Enum.UserInputType.Keyboard then
				local KEY = input.KeyCode.Name:lower()
				if KEY == "w" then CONTROL.F = 0
				elseif KEY == "s" then CONTROL.B = 0
				elseif KEY == "a" then CONTROL.L = 0
				elseif KEY == "d" then CONTROL.R = 0
				elseif KEY == state.flyUpKey:lower() then CONTROL.Q = 0
				elseif KEY == state.flyDownKey:lower() then CONTROL.E = 0
				end
			end
		end)

		FLY()
	end

	local function toggleFly()
		if FLYING then NOFLY() else sFLY(CFG.FLY_VEHICLE_MODE) end
	end

	-- Reset / Stop
	local function resetTrain(reapplyRails)
		if busy then return end
		busy = true
		local stabCart = stabilizerState.currentCart
		removeClones()
		restoreProps()
		if reapplyRails then applyRailsFilter() end
		local seated = currentHumanoid and currentHumanoid.Parent
			and isTargetSeat(currentHumanoid.SeatPart)
		if not seated then restoreBaseplates() end
		if running and stabilizerState.enabled and stabCart and stabCart.Parent then
			applyStabilizer(stabCart)
		else
			cleanupStabilizer()
		end
		busy = false
	end

	local function stopScript()
		if not running then return end
		running = false
		if FLYING then NOFLY() end
		restoreBaseplates()
		cleanupStabilizer()
		if humanoidConn then humanoidConn:Disconnect(); humanoidConn = nil end
		resetTrain(false)
		for _, c in ipairs(connections) do c:Disconnect() end
		table.clear(connections); table.clear(watchedSeats)
		table.clear(processedAxles); table.clear(axleRigs)
		restoreProps()
	end

	-- Seat watch / char bind
	local function watchSeat(obj)
		if watchedSeats[obj] or not isTargetSeat(obj) then return end
		watchedSeats[obj] = true
		connect(obj:GetPropertyChangedSignal("Occupant"), function()
			if not running then return end
			local hum, char = obj.Occupant, TS_player.Character
			if hum and char and hum.Parent == char then
				sittingSeat = obj
				local trainModel = obj:FindFirstAncestorWhichIsA("Model")
				if not trainModel then return end
				task.delay(CFG.SIT_DELAY, function()
					if running and obj.Occupant == hum then processTrain(trainModel) end
				end)
			elseif sittingSeat == obj then
				sittingSeat = nil
				if CFG.AUTO_RESET_ON_STAND then resetTrain(true) end
			end
		end)
	end

	local function syncSeatState(humanoid)
		if not running then return end
		local seat = humanoid.SeatPart
		if isTargetSeat(seat) then
			disableBaseplates(); onSeatChanged(seat)
		else
			restoreBaseplates(); onSeatChanged(nil)
		end
	end

	local function bindCharacter(char)
		if FLYING then NOFLY() end
		if humanoidConn then humanoidConn:Disconnect(); humanoidConn = nil end
		restoreBaseplates(); cleanupStabilizer()
		local hum = getHumanoid(char)
		if not hum or not running then return end
		currentHumanoid = hum
		humanoidConn = hum:GetPropertyChangedSignal("SeatPart"):Connect(function()
			syncSeatState(hum)
		end)
		syncSeatState(hum)
	end

	connect(TS_player.CharacterAdded, bindCharacter)
	connect(TS_player.CharacterRemoving, function()
		if FLYING then NOFLY() end
		restoreBaseplates(); cleanupStabilizer()
	end)
	if TS_player.Character then task.spawn(bindCharacter, TS_player.Character) end

	connect(TS_Workspace.DescendantAdded, function(obj)
		if not running then return end
		watchSeat(obj)
		if obj.Name == BASEPLATES_FOLDER_NAME and (obj:IsA("Folder") or obj:IsA("Model")) then
			registerBaseplatesFolder(obj)
		end
		if not railsFolder and obj.Name == RAILS_FOLDER_NAME then
			railsFolder = obj
			filterRailsIn(obj)
			connect(obj.DescendantAdded, applyRailFilter)
		end
	end)

	for _, obj in ipairs(TS_Workspace:GetDescendants()) do
		watchSeat(obj)
		if obj.Name == BASEPLATES_FOLDER_NAME and (obj:IsA("Folder") or obj:IsA("Model")) then
			registerBaseplatesFolder(obj)
		end
	end

	return {
		CFG = CFG, DEFAULTS = DEFAULTS,
		setCloneEnabled = setCloneEnabled,
		setStabilizerEnabled = setStabilizerEnabled,
		toggleFly = toggleFly,
		resetTrain = resetTrain,
		stopScript = stopScript,
		refreshStabilizer = refreshStabilizer,
		isFlying = function() return FLYING end,
		isStabEnabled = function() return stabilizerState.enabled end,
		isCloneEnabled = function() return CFG.CLONE_AXLE end,
		isBaseplatesOff = function() return baseplatesOff end,
	}
end)()

if loadedConfig and type(loadedConfig.train) == "table" then
	for key, default in pairs(TrainAPI.DEFAULTS) do
		local value = loadedConfig.train[key]
		if type(value) == type(default) then
			if type(value) ~= "number"
				or (value == value and value ~= math.huge and value ~= -math.huge) then
				local range = TRAIN_CONFIG_RANGES[key]
				if not range or (value >= range[1] and value <= range[2]) then
					TrainAPI.CFG[key] = value
				end
			end
		end
	end
end
TrainAPI.setCloneEnabled(TrainAPI.CFG.CLONE_AXLE)
if loadedConfig and type(loadedConfig.train) == "table"
	and type(loadedConfig.train.stabilizerEnabled) == "boolean" then
	TrainAPI.setStabilizerEnabled(loadedConfig.train.stabilizerEnabled)
end

-- ============================================================
-- UI WIRING
-- ============================================================

makeSection("COMBAT", "combat")
autoPlayBtn = makeButton("▶  START AUTO PLAY", COLORS.accent, function()
	toggleAutoPlay()
end, "combat")

local chaseModesList = {
	{ id = "above",  label = "Above" },
	{ id = "behind", label = "Behind" },
	{ id = "orbit",  label = "Orbit" },
}

local isListOpen = false
local optionButtons = {}
local optionsHolder
local listHeaderBtn
local updateModeSlidersVisibility -- تعريف مسبق للدالة

-- 1. إنشاء الزر الرئيسي للقائمة
listHeaderBtn = makeButton("Chase Mode: ABOVE  ▼", COLORS.card, function()
	isListOpen = not isListOpen
	if optionsHolder then
		optionsHolder.Visible = isListOpen
	end
	local currentLabel = string.upper(state.chaseMode or "above")
	listHeaderBtn.Text = "Chase Mode: " .. currentLabel .. (isListOpen and "  ▲" or "  ▼")
end, "combat")

-- 2. إنشاء حاوية الخيارات
uiLayoutOrder = uiLayoutOrder + 1
optionsHolder = Instance.new("Frame")
optionsHolder.Name = "ChaseModeOptionsHolder"
optionsHolder.Size = UDim2.new(1, 0, 0, 106)
optionsHolder.LayoutOrder = uiLayoutOrder
optionsHolder.BackgroundColor3 = Color3.fromRGB(18, 20, 30)
optionsHolder.BorderSizePixel = 0
optionsHolder.Visible = false
optionsHolder.ZIndex = 2
optionsHolder.Parent = body
Instance.new("UICorner", optionsHolder).CornerRadius = UDim.new(0, 9)

if not sectionCategories["combat"] then sectionCategories["combat"] = {} end
table.insert(sectionCategories["combat"], optionsHolder)
table.insert(currentSectionContent, optionsHolder)
sectionOwner[optionsHolder] = currentSectionWrapper

local holderStroke = Instance.new("UIStroke")
holderStroke.Color = COLORS.accent
holderStroke.Thickness = 1
holderStroke.Transparency = 0.6
holderStroke.Parent = optionsHolder

local holderLayout = Instance.new("UIListLayout")
holderLayout.Padding = UDim.new(0, 4)
holderLayout.SortOrder = Enum.SortOrder.LayoutOrder
holderLayout.Parent = optionsHolder

local holderPad = Instance.new("UIPadding")
holderPad.PaddingTop = UDim.new(0, 5)
holderPad.PaddingBottom = UDim.new(0, 5)
holderPad.PaddingLeft = UDim.new(0, 5)
holderPad.PaddingRight = UDim.new(0, 5)
holderPad.Parent = optionsHolder

local function updateDropdownVisuals()
	local currentLabel = string.upper(state.chaseMode or "above")
	listHeaderBtn.Text = "Chase Mode: " .. currentLabel .. (isListOpen and "  ▲" or "  ▼")
	optionsHolder.Visible = isListOpen

	for _, item in ipairs(optionButtons) do
		local isSelected = (state.chaseMode == item.id)
		item.btn.BackgroundColor3 = isSelected and COLORS.accent or COLORS.card
		item.btn.Text = (isSelected and "▶  " or "") .. item.label
	end

	if updateModeSlidersVisibility then
		updateModeSlidersVisibility()
	end
end

-- 3. إضافة خيارات القائمة الثلاثة
for idx, modeData in ipairs(chaseModesList) do
	local optBtn = Instance.new("TextButton")
	optBtn.Name = "ChaseOpt_" .. modeData.id
	optBtn.Size = UDim2.new(1, 0, 0, 29)
	optBtn.LayoutOrder = idx
	optBtn.Font = Enum.Font.GothamBold
	optBtn.TextSize = 12
	optBtn.TextColor3 = COLORS.text
	optBtn.AutoButtonColor = false
	optBtn.BorderSizePixel = 0
	optBtn.ZIndex = 3
	optBtn.Parent = optionsHolder
	Instance.new("UICorner", optBtn).CornerRadius = UDim.new(0, 7)

	optBtn.Activated:Connect(function()
		state.chaseMode = modeData.id
		if modeData.id == "orbit" then
			state.orbitAngle = 0
			state.lastOrbitTick = tick()
			if not state.smoothChase then
				notify("Mode: ORBIT - Enable Smooth Chase for best results", "warning")
			else
				notify("Mode: ORBIT", "success")
			end
		else
			notify("Mode: " .. string.upper(modeData.id), "success")
		end

		isListOpen = false
		updateDropdownVisuals()
		scheduleConfigSave()
	end)

	table.insert(optionButtons, { id = modeData.id, label = modeData.label, btn = optBtn })
end

-- 4. إنشاء أشرطة التمرير الستة وحفظ كل شريط في متغير
makeSlider("Fly Height / Distance (Above)", 2, 99, state.flyHeight, function(v) state.flyHeight = v end, "combat", "flyHeight")
local aboveHeightSlider = sectionCategories["combat"][#sectionCategories["combat"]]

makeSlider("Behind Distance (stud)", 5, 99, state.behindDistance, function(v) state.behindDistance = v end, "combat", "behindDistance")
local behindDistSlider = sectionCategories["combat"][#sectionCategories["combat"]]

makeSlider("Behind Height (stud)", 5, 99, state.behindHeight, function(v) state.behindHeight = v end, "combat", "behindHeight")
local behindHeightSlider = sectionCategories["combat"][#sectionCategories["combat"]]

makeSlider("Orbit Radius (stud)", 5, 100, state.orbitRadius, function(v) state.orbitRadius = v end, "combat", "orbitRadius")
local orbitRadiusSlider = sectionCategories["combat"][#sectionCategories["combat"]]

makeSlider("Orbit Height (stud)", 5, 100, state.orbitHeight, function(v) state.orbitHeight = v end, "combat", "orbitHeight")
local orbitHeightSlider = sectionCategories["combat"][#sectionCategories["combat"]]

makeSlider("Orbit Speed (deg/s)", 10, 360, state.orbitSpeed, function(v) state.orbitSpeed = v end, "combat", "orbitSpeed")
local orbitSpeedSlider = sectionCategories["combat"][#sectionCategories["combat"]]

-- 5. دالة إظهار الأشرطة الخاصة بالوضع المختار فقط
updateModeSlidersVisibility = function()
	local mode = state.chaseMode or "above"
	local isCombatVisible = listHeaderBtn and listHeaderBtn.Visible

	if aboveHeightSlider then
		aboveHeightSlider.Visible = isCombatVisible and (mode == "above")
	end
	if behindDistSlider then
		behindDistSlider.Visible = isCombatVisible and (mode == "behind")
	end
	if behindHeightSlider then
		behindHeightSlider.Visible = isCombatVisible and (mode == "behind")
	end
	if orbitRadiusSlider then
		orbitRadiusSlider.Visible = isCombatVisible and (mode == "orbit")
	end
	if orbitHeightSlider then
		orbitHeightSlider.Visible = isCombatVisible and (mode == "orbit")
	end
	if orbitSpeedSlider then
		orbitSpeedSlider.Visible = isCombatVisible and (mode == "orbit")
	end
end

-- 6. ربط التحديث بتبديل التبويبات وحماية القائمة من الفتح التلقائي
listHeaderBtn:GetPropertyChangedSignal("Visible"):Connect(function()
	if not listHeaderBtn.Visible then
		isListOpen = false
		optionsHolder.Visible = false
	end
	task.defer(updateModeSlidersVisibility)
end)

optionsHolder:GetPropertyChangedSignal("Visible"):Connect(function()
	if optionsHolder.Visible and not isListOpen then
		optionsHolder.Visible = false
	end
end)

updateDropdownVisuals()
task.defer(function()
	isListOpen = false
	optionsHolder.Visible = false
	updateDropdownVisuals()
end)

makeSlider("FOV", 30, 360, state.fov, function(v) state.fov = v; updateFovCircle() end, "combat", "fov")
makeSlider("Speed", 5, 500, state.speed, function(v)
	state.speed = v
	if flyAlign then flyAlign.MaxVelocity = v end
	if carAlign then carAlign.MaxVelocity = v end
end, "combat", "speed")
makeToggle("Dist 100m (Press D)", state.raycastD, function(s) state.raycastD = s end, "combat", nil, "raycastD")
makeToggle("ShootPart Sequence on D", state.shootTeleport, function(s)
	state.shootTeleport = s
	if not s then state.shootFollowing = false end
end, "combat", nil, "shootTeleport")
makeToggle("D: Require Straight Line", state.straightOnlyD, function(s) state.straightOnlyD = s end, "combat", nil, "straightOnlyD")

makeSection("SEQUENCE SETTINGS", "combat")
makeSlider("Front Distance", 1, 100, state.shootSeqFrontDist, function(v) state.shootSeqFrontDist = v end, "combat", "shootSeqFrontDist")
makeSlider("Above Distance", 1, 100, state.shootSeqAboveDist, function(v) state.shootSeqAboveDist = v end, "combat", "shootSeqAboveDist")
makeSlider("Behind Distance", 1, 100, state.shootSeqBehindDist, function(v) state.shootSeqBehindDist = v end, "combat", "shootSeqBehindDist")
makeSlider("Step Delay (x0.1s)", 1, 30, math.floor(state.shootSeqDelay * 10), function(v) state.shootSeqDelay = v / 10 end, "combat", "shootSeqDelay", 10)

makeSection("OFFSETS", "combat")
makeSlider("Offset X (Pitch)", -180, 180, state.offX, function(v) state.offX = v end, "combat", "offX")
makeSlider("Offset Y (Yaw)", -180, 180, state.offY, function(v) state.offY = v end, "combat", "offY")
labelZSlider, fillZSlider = makeSlider("Offset Z (Auto)", -180, 180, state.offZ, function(v) end, "combat", "offZ")

makeSection("AUTO Z ROLL", "combat")
makeToggle("Auto Z Roll", state.autoZRoll, function(s)
	state.autoZRoll = s
	if not s then
		state.offZ = 0
		if labelZSlider and fillZSlider then
			labelZSlider.Text = "Offset Z (Auto): 0"
			fillZSlider.Size = UDim2.new(0.5, 0, 1, 0)
		end
	end
end, "combat", nil, "autoZRoll")
makeSlider("Auto Z Divisor", 1, 30, state.autoZDivisor, function(v) state.autoZDivisor = v end, "combat", "autoZDivisor")
makeSlider("Auto Z Dist Weight", 0, 20, state.autoZDistWeight, function(v) state.autoZDistWeight = v end, "combat", "autoZDistWeight")
makeToggle("Auto Z Ballistic", state.autoZBallistic, function(s) state.autoZBallistic = s end, "combat", nil, "autoZBallistic")
makeToggle("Auto Z Predict Direction", state.autoZPredict, function(s)
	state.autoZPredict = s
	if not s then targetHistory = {} end
end, "combat", nil, "autoZPredict")

makeSection("TARGETING", "target")
lockBtn = makeButton("Lock Target: OFF", COLORS.card, function()
	if state.lockedTarget or state.lockedSeat then
		state.lockedTarget = nil; state.lockedSeat = nil
		lockBtn.Text = "Lock Target: OFF"
		lockBtn.BackgroundColor3 = COLORS.card
		notify("Target unlocked", "warning")
	else
		local closest, minDist, camPos = nil, math.huge, camera.CFrame.Position
		for _, p in ipairs(Players:GetPlayers()) do
			if isValidTarget(p) then
				local dist = (p.Character.Head.Position - camPos).Magnitude
				if dist < minDist then closest = p; minDist = dist end
			end
		end
		if closest then
			state.lockedTarget = closest
			lockBtn.Text = "Locked: " .. closest.Name
			lockBtn.BackgroundColor3 = COLORS.success
			notify("Locked: " .. closest.Name, "success")
		else
			notify("No valid target nearby", "danger")
		end
	end
end, "target")

local _, setMiniMapVis = makeToggle("Mini-Map", false, function(s)
	if s then
		if not (miniMapInstance and not miniMapInstance._destroyed) then
			mountMiniMap()
		end
	else
		if miniMapInstance and not miniMapInstance._destroyed then
			unmountMiniMap()
		end
	end
end, "target")

makeToggle("Auto Get Seat (Leave Car)", state.autoGetSeat, function(s)
	state.autoGetSeat = s
	state.getSeatStage = 0; state.getSeatTarget = nil
	if not s then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if hum and r then hum:MoveTo(r.Position) end
	end
end, "target", nil, "autoGetSeat")

makeToggle("Target Lock (Camera)", state.targetLock, function(s) state.targetLock = s end, "target", nil, "targetLock")
makeToggle("Highlight Targets", state.highlightEnabled, function(s) state.highlightEnabled = s end, "target", nil, "highlightEnabled")
makeToggle("Use FOV (Target Filter)", state.useFov, function(s)
	state.useFov = s
	if state.lockedTarget then
		state.lockedTarget = nil
		if lockBtn and not state.autoTargetPSeat then
			lockBtn.Text = "Lock Target: OFF"
			lockBtn.BackgroundColor3 = COLORS.card
		end
	end
	updateFovCircle()
end, "target", nil, "useFov")
makeToggle("Look At Target 3D (Legacy)", state.lookAt3D, function(s) state.lookAt3D = s; applyStability() end, "target", nil, "lookAt3D")

local _, sCTT = makeToggle("Camera To Target", state.cameraToTarget, function(s)
	state.cameraToTarget = s
	if not s then
		local myHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if myHum then camera.CameraSubject = myHum; camera.CameraType = Enum.CameraType.Custom end
	end
end, "target", nil, "cameraToTarget")
setCameraToTargetVis = sCTT

makeToggle("Camera To Target: VehicleSeat Only", state.cameraToTargetVehicleSeatOnly, function(s)
	state.cameraToTargetVehicleSeatOnly = s
	if s then
		if state.cameraToTarget and not isOnDriverVehicleSeat() then
			local myHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if myHum then
				camera.CameraSubject = myHum
				camera.CameraType = Enum.CameraType.Custom
			end
			notify("VehicleSeat Only ON - Camera reverted (you're not on VehicleSeat)", "warning")
		else
			notify("VehicleSeat Only ON - Camera works on VehicleSeat only", "success")
		end
	else
		notify("VehicleSeat Only OFF - Camera works on any seat", "warning")
	end
end, "target", nil, "cameraToTargetVehicleSeatOnly")

makeToggle("Ignore Walkers", state.ignoreWalkers, function(s)
	state.ignoreWalkers = s
	if s and state.lockedTarget and state.lockedTarget.Character then
		local hum = state.lockedTarget.Character:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		if not (seat and (seat:IsA("VehicleSeat") or isPassengerSeat(seat))) then
			state.lockedTarget = nil
			if lockBtn and not state.autoTargetPSeat then
				lockBtn.Text = "Lock Target: OFF"
				lockBtn.BackgroundColor3 = COLORS.card
			end
		end
	end
end, "target", nil, "ignoreWalkers")

makeToggle("Ignore Passenger", state.ignorePassengers, function(s)
	state.ignorePassengers = s
	if s and state.lockedTarget and state.lockedTarget.Character then
		local hum = state.lockedTarget.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.SeatPart and isPassengerSeat(hum.SeatPart) then
			state.lockedTarget = nil
			state.lockedSeat = nil
			if lockBtn then
				lockBtn.Text = "Lock Target: OFF"
				lockBtn.BackgroundColor3 = COLORS.card
			end
		end
	end
end, "target", nil, "ignorePassengers")

local setAutoLockVis, setClosestVis, setAutoTargetPSeatVis
local _, sAL = makeToggle("Auto Lock Target", state.autoLock, function(s)
	state.autoLock = s
	if s then
		state.closestTarget = false; state.autoTargetPSeat = false
		if setClosestVis then setClosestVis(false, true) end
		if setAutoTargetPSeatVis then setAutoTargetPSeatVis(false, true) end
	end
end, "target", nil, "autoLock")
setAutoLockVis = sAL

local _, sCL = makeToggle("Closest Target (Dynamic)", state.closestTarget, function(s)
	state.closestTarget = s
	if s then
		state.autoLock = false; state.autoTargetPSeat = false
		if setAutoLockVis then setAutoLockVis(false, true) end
		if setAutoTargetPSeatVis then setAutoTargetPSeatVis(false, true) end
	end
end, "target", nil, "closestTarget")
setClosestVis = sCL

makeButton("Target PassengerSeat", COLORS.warning, function()
	local seat, occupant, dist = getClosestSeat()
	if not seat then
		if lockBtn then
			lockBtn.Text = string.format("No valid PSeat >= %.0fm", state.minSeatDistance)
			lockBtn.BackgroundColor3 = COLORS.danger
		end
		notify("No valid PassengerSeat found", "danger"); return
	end
	state.lockedSeat = seat
	local modelName = "Vehicle"
	local mdl = seat:FindFirstAncestorOfClass("Model")
	if mdl then modelName = mdl.Name end
	if occupant then
		state.lockedTarget = occupant
		if lockBtn then
			lockBtn.Text = string.format("PSeat: %s (%s %.0fm)", modelName, occupant.Name, dist)
			lockBtn.BackgroundColor3 = COLORS.success
		end
		notify("Locked PSeat: " .. modelName, "success")
	else
		state.lockedTarget = nil
		if lockBtn then
			lockBtn.Text = string.format("PSeat: %s (Empty %.0fm)", modelName, dist)
			lockBtn.BackgroundColor3 = COLORS.warning
		end
		notify("Locked PSeat: " .. modelName .. " (Empty)", "warning")
	end
end, "target")

local _, sPSeat = makeToggle("AUTO Target PSeat", state.autoTargetPSeat, function(s)
	if s and not state.autoPlay then
		state.autoTargetPSeat = false
		if setAutoTargetPSeatVis then setAutoTargetPSeatVis(false, false, true) end
		notify("Auto Play must be enabled first", "warning")
		return
	end

	state.autoTargetPSeat = s
	if s then
		local notInCar = not isInVehicleSeat()
		if notInCar then
			notify("You must be seated in a car first", "warning")
		end
		state.autoLock = false; state.closestTarget = false
		if setAutoLockVis then setAutoLockVis(false, true) end
		if setClosestVis then setClosestVis(false, true) end
		if notInCar then
			return true
		end
	else
		state.lockedSeat = nil
	end
end, "target", nil, "autoTargetPSeat")
setAutoTargetPSeatVis = sPSeat

local _, sPL = makeToggle("Show Players List (ESP)", state.playerList, function(s)
	state.playerList = s
	if playerListGui then
		playerListGui.Visible = s
		if s then updatePlayerList() end
	end
end, "target", nil, "playerList")
setPlayerListVis = sPL

-- ============================================================
-- VEHICLE TAB (Train System + No Collision + Cruise Control)
-- ============================================================
makeSection("Cart System", "vehicle")

local _, sTF = makeToggle("Cart Fly (WASD+Camera)", false, function(s)
	local cur = TrainAPI.isFlying()
	if s ~= cur then TrainAPI.toggleFly() end
end, "vehicle", nil, function() return false end)
setTrainFlyVis = sTF

makeToggle("Magnetic Stabilizer", TrainAPI.isStabEnabled(), function(s)
	TrainAPI.setStabilizerEnabled(s)
end, "vehicle", nil, "stabilizerEnabled")

makeToggle("Clone Axle (+ Weld to CartBase)", TrainAPI.CFG.CLONE_AXLE, function(s)
	TrainAPI.setCloneEnabled(s)
end, "vehicle", nil, "CLONE_AXLE")

local flyUpDownToggleRow = makeToggle("Q/E Fly Up-Down", TrainAPI.CFG.QE_FLY, function(s)
	TrainAPI.CFG.QE_FLY = s
end, "vehicle", nil, "QE_FLY")
local flyUpDownToggleLabel = flyUpDownToggleRow:FindFirstChildOfClass("TextLabel")
local function updateFlyUpDownToggleLabel()
	if flyUpDownToggleLabel then
		flyUpDownToggleLabel.Text = state.flyUpKey .. "/" .. state.flyDownKey .. " Fly Up-Down"
	end
end
updateFlyUpDownToggleLabel()

makeToggle("Divide Force by Wheel Count", TrainAPI.CFG.DIVIDE_BY_WHEEL_COUNT, function(s)
	TrainAPI.CFG.DIVIDE_BY_WHEEL_COUNT = s
end, "vehicle", nil, "DIVIDE_BY_WHEEL_COUNT")

makeToggle("Apply At Center Of Mass", TrainAPI.CFG.APPLY_AT_CENTER_OF_MASS, function(s)
	TrainAPI.CFG.APPLY_AT_CENTER_OF_MASS = s
	TrainAPI.refreshStabilizer()
end, "vehicle", nil, "APPLY_AT_CENTER_OF_MASS")

makeToggle("Horizontal Only (measure)", TrainAPI.CFG.HORIZONTAL_ONLY, function(s)
	TrainAPI.CFG.HORIZONTAL_ONLY = s
end, "vehicle", nil, "HORIZONTAL_ONLY")

makeToggle("Pause Stabilizer", TrainAPI.CFG.PAUSE_STABILIZER, function(s)
	TrainAPI.CFG.PAUSE_STABILIZER = s
end, "vehicle", nil, "PAUSE_STABILIZER")

makeToggle("Auto Reset On Stand", TrainAPI.CFG.AUTO_RESET_ON_STAND, function(s)
	TrainAPI.CFG.AUTO_RESET_ON_STAND = s
end, "vehicle", nil, "AUTO_RESET_ON_STAND")

makeSlider("Cart Fly Speed (x10)", 1, 200, math.floor(TrainAPI.CFG.VFLY_SPEED * 10), function(v)
	TrainAPI.CFG.VFLY_SPEED = v / 10
end, "vehicle", "VFLY_SPEED", 10)

makeSlider("Magnet Force", 0, 6000, TrainAPI.CFG.MAGNET_FORCE, function(v)
	TrainAPI.CFG.MAGNET_FORCE = v
end, "vehicle", "MAGNET_FORCE")

makeSlider("Magnet Down Force", 0, 6000, TrainAPI.CFG.MAGNET_FORCE_DOWN, function(v)
	TrainAPI.CFG.MAGNET_FORCE_DOWN = v
end, "vehicle", "MAGNET_FORCE_DOWN")

makeSlider("VelY Threshold", 0, 100, TrainAPI.CFG.VELY_THRESHOLD, function(v)
	TrainAPI.CFG.VELY_THRESHOLD = v
end, "vehicle", "VELY_THRESHOLD")

makeSlider("Offset Min Y (x10)", -100, 100, math.floor(TrainAPI.CFG.OFFSET_MIN_Y * 10), function(v)
	TrainAPI.CFG.OFFSET_MIN_Y = v / 10
end, "vehicle", "OFFSET_MIN_Y", 10)

makeSlider("Offset Max Y (x10)", -100, 100, math.floor(TrainAPI.CFG.OFFSET_MAX_Y * 10), function(v)
	TrainAPI.CFG.OFFSET_MAX_Y = v / 10
end, "vehicle", "OFFSET_MAX_Y", 10)

makeSlider("Max Speed (for Y curve)", 1, 500, TrainAPI.CFG.MAX_SPEED, function(v)
	TrainAPI.CFG.MAX_SPEED = v
end, "vehicle", "MAX_SPEED")

makeSlider("Speed Curve (x10)", 2, 50, math.floor(TrainAPI.CFG.SPEED_CURVE * 10), function(v)
	TrainAPI.CFG.SPEED_CURVE = v / 10
end, "vehicle", "SPEED_CURVE", 10)

makeSlider("Smoothing (x10)", 5, 300, math.floor(TrainAPI.CFG.OFFSET_LERP * 10), function(v)
	TrainAPI.CFG.OFFSET_LERP = v / 10
end, "vehicle", "OFFSET_LERP", 10)

makeButton("Stop Cart System (Full Cleanup)", COLORS.danger, function()
	TrainAPI.stopScript()
	notify("Cart system stopped", "warning")
end, "vehicle")

-- ============================================================
-- CRUISE CONTROL SECTION (ISOLATED SCOPE + HELP POPUPS + FIXES)
-- ============================================================
local resetCruiseVisuals = (function()
	makeSection("Cruise Control", "vehicle")

	local UserInputService = game:GetService("UserInputService")
	local RunService = game:GetService("RunService")
	local TweenService = game:GetService("TweenService")

	-- ========= HELP / INFO POPUP (SELF-CONTAINED) =========
	local ccDescriptions = {
		["Load Comp"] = "Manual load compensation multiplier. Scales throttle output to handle heavier carts or extra players. Higher = stronger push.",
		["Kp"] = "Proportional gain for the PID controller. Higher values give faster response to speed errors, but too high may cause oscillation.",
		["Smoothing"] = "Time constant (in seconds) for throttle smoothing. Lower values react faster; higher values smooth out jitter.",
		["Hz"] = "Update frequency of the PID loop. 60Hz syncs with Roblox physics; up to 240Hz calculates more often without changing physics rate.",
		["W/S Cancel"] = "When ON, pressing W or S manually automatically turns off Cruise Control.",
		["ThrottleFloat"] = "Displays the live ThrottleFloat value currently written to the VehicleSeat. Click the button to hide/show it.",
		["Cruise ON/OFF"] = "Turns Cruise Control ON or OFF. You must sit in a VehicleSeat to activate it.",
		["Custom Speed"] = "Enter a custom target speed between 0 and 60.",
	}

	local ccPopupHideToken = 0
	local lastHelpClick = 0

	local ccPopupFrame = Instance.new("Frame")
	ccPopupFrame.Name = "CruiseInfoPopupFrame"
	ccPopupFrame.Size = UDim2.new(0, 320, 0, 140)
	ccPopupFrame.Position = UDim2.new(0.5, -160, 0.5, -70)
	ccPopupFrame.BackgroundColor3 = COLORS.panel
	ccPopupFrame.BorderSizePixel = 0
	ccPopupFrame.Visible = false
	ccPopupFrame.Active = true
	ccPopupFrame.ZIndex = 2000
	ccPopupFrame.Parent = screenGui
	Instance.new("UICorner", ccPopupFrame).CornerRadius = UDim.new(0, 10)

	local ccPopupStroke = Instance.new("UIStroke")
	ccPopupStroke.Color = COLORS.accent2
	ccPopupStroke.Thickness = 1.5
	ccPopupStroke.Transparency = 0.1
	ccPopupStroke.Parent = ccPopupFrame

	local ccPopupTitle = Instance.new("TextLabel")
	ccPopupTitle.Name = "Title"
	ccPopupTitle.Size = UDim2.new(1, -44, 0, 26)
	ccPopupTitle.Position = UDim2.new(0, 12, 0, 8)
	ccPopupTitle.BackgroundTransparency = 1
	ccPopupTitle.TextColor3 = COLORS.accent2
	ccPopupTitle.Font = Enum.Font.GothamBold
	ccPopupTitle.TextSize = 13
	ccPopupTitle.TextXAlignment = Enum.TextXAlignment.Left
	ccPopupTitle.ZIndex = 2001
	ccPopupTitle.Parent = ccPopupFrame

	local ccPopupClose = Instance.new("TextButton")
	ccPopupClose.Size = UDim2.new(0, 24, 0, 24)
	ccPopupClose.Position = UDim2.new(1, -32, 0, 8)
	ccPopupClose.BackgroundColor3 = COLORS.card
	ccPopupClose.Text = "X"
	ccPopupClose.TextColor3 = COLORS.text
	ccPopupClose.Font = Enum.Font.GothamBold
	ccPopupClose.TextSize = 12
	ccPopupClose.AutoButtonColor = false
	ccPopupClose.ZIndex = 2002
	ccPopupClose.Parent = ccPopupFrame
	Instance.new("UICorner", ccPopupClose).CornerRadius = UDim.new(0, 5)
	ccPopupClose.Activated:Connect(function()
		ccPopupFrame.Visible = false
		ccPopupHideToken = ccPopupHideToken + 1
	end)

	local ccPopupDesc = Instance.new("TextLabel")
	ccPopupDesc.Name = "Desc"
	ccPopupDesc.Size = UDim2.new(1, -24, 1, -68)
	ccPopupDesc.Position = UDim2.new(0, 12, 0, 38)
	ccPopupDesc.BackgroundTransparency = 1
	ccPopupDesc.TextColor3 = COLORS.text
	ccPopupDesc.Font = Enum.Font.Gotham
	ccPopupDesc.TextSize = 11
	ccPopupDesc.TextWrapped = true
	ccPopupDesc.TextXAlignment = Enum.TextXAlignment.Left
	ccPopupDesc.TextYAlignment = Enum.TextYAlignment.Top
	ccPopupDesc.ZIndex = 2001
	ccPopupDesc.Parent = ccPopupFrame

	local ccPopupFooter = Instance.new("TextLabel")
	ccPopupFooter.Size = UDim2.new(1, -24, 0, 16)
	ccPopupFooter.Position = UDim2.new(0, 12, 1, -22)
	ccPopupFooter.BackgroundTransparency = 1
	ccPopupFooter.Text = "Click X to close"
	ccPopupFooter.TextColor3 = COLORS.textMuted
	ccPopupFooter.Font = Enum.Font.Gotham
	ccPopupFooter.TextSize = 9
	ccPopupFooter.TextXAlignment = Enum.TextXAlignment.Left
	ccPopupFooter.ZIndex = 2001
	ccPopupFooter.Parent = ccPopupFrame

	local function showCCInfo(title)
		local desc = ccDescriptions[title] or ("Adjusts the '" .. tostring(title) .. "' setting.")
		ccPopupHideToken = ccPopupHideToken + 1
		local token = ccPopupHideToken

		ccPopupTitle.Text = title
		ccPopupDesc.Text = desc
		ccPopupFrame.Visible = true
		ccPopupFrame.Size = UDim2.new(0, 320, 0, 140)
		local scale = ccPopupFrame:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", ccPopupFrame)
		scale.Scale = 0.85
		TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back), {Scale = 1}):Play()

		task.delay(8, function()
			if token == ccPopupHideToken and ccPopupFrame and ccPopupFrame.Visible then
				ccPopupFrame.Visible = false
			end
		end)
	end

	local function createHelpIcon(parent, title, pos, size)
		local btn = Instance.new("TextButton")
		btn.Name = "HelpIcon"
		btn.Size = size or UDim2.new(0, 16, 0, 16)
		btn.Position = pos
		btn.BackgroundColor3 = COLORS.cardHover
		btn.BorderSizePixel = 0
		btn.Text = "?"
		btn.TextColor3 = COLORS.accent2
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 10
		btn.AutoButtonColor = false
		btn.ZIndex = 20
		btn.Active = true
		btn.Parent = parent
		Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
		local st = Instance.new("UIStroke")
		st.Color = COLORS.accent2
		st.Thickness = 1
		st.Transparency = 0.5
		st.Parent = btn

		btn.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				lastHelpClick = os.clock()
			end
		end)

		btn.MouseEnter:Connect(function()
			btn.BackgroundColor3 = COLORS.accent
			btn.TextColor3 = COLORS.text
		end)
		btn.MouseLeave:Connect(function()
			btn.BackgroundColor3 = COLORS.cardHover
			btn.TextColor3 = COLORS.accent2
		end)
		btn.Activated:Connect(function()
			lastHelpClick = os.clock()
			showCCInfo(title)
		end)
		return btn
	end
	-- ========= END HELP SYSTEM =========

	local MAX_CRUISE_SPEED = 60
	local PANEL_WIDTH = 275
	local PANEL_HEIGHT = 236
	local BOTTOM_LEFT_MARGIN = 16
	local LOAD_MIN, LOAD_MAX = 5, 25
	local KP_MIN, KP_MAX = 10, 100
	local SMOOTH_MIN, SMOOTH_MAX = 2, 50
	local HZ_MIN, HZ_MAX = 10, 240

	local cc = {
		active = false,
		autoCancelOnWS = (state.cruiseAutoCancelWS ~= false),
		targetSpeed = math.clamp(tonumber(state.cruiseTargetSpeed) or 10, 0, MAX_CRUISE_SPEED),
		speedStep = math.clamp(tonumber(state.cruiseSpeedStep) or 5, 1, 20),

		heartbeat = nil,
		postSimConn = nil,
		applyConn = nil,
		destroyWatcher = nil,

		detached = false,
		panel = nil,
		detachedGui = nil,
		dockBtn = nil,
		toggleBtn = nil,
		autoCancelBtn = nil,
		statusLabel = nil,
		customBox = nil,
		speedButtons = {},
		dragConns = {},
		hotkeyConn = nil,
		cleanedUp = false,

		activeSeat = nil,
		activeHumanoid = nil,

		measuredSpeed = 0,
		filteredSpeed = 0,
		measuredDerivative = 0,
		filteredDerivative = 0,
		prevSpeed = 0,
		lastPostSimTime = 0,
		speedFilterTau = 0.05,
		derivFilterTau = 0.12,

		smoothedThrottle = 0,
		displayedThrottle = 0,
		lastWrittenThrottle = nil,
		lastDispSpeed = nil,
		lastDispTarget = nil,
		lastDispMass = nil,

		Kp = math.clamp(tonumber(state.cruiseKp) or 0.25, KP_MIN / 100, KP_MAX / 100),
		Ki = 0.12,
		Kd = 0.025,
		LOAD_COMP = math.clamp(tonumber(state.cruiseLoadComp) or 1.0, LOAD_MIN / 10, LOAD_MAX / 10),
		SMOOTH_TAU = math.clamp(tonumber(state.cruiseSmoothing) or 0.08, SMOOTH_MIN / 100, SMOOTH_MAX / 100),
		HZ = math.clamp(tonumber(state.cruiseHz) or 60, HZ_MIN, HZ_MAX),
		hzAccumulator = 0,

		autoMassComp = true,
		BASE_MASS = 100,
		learnedBaseMass = nil,
		integral = 0,
		integralLimit = 0.35,
		trim = 0,
		massMultiplier = 1,
		lastMassCheck = 0,
		cachedMass = 0,
		cachedCartMass = 0,
		cachedPlayerMass = 0,
		cachedAssemblyCount = 0,
		cachedPartCount = 0,
		MAX_THROTTLE = 1.0,
		MIN_THROTTLE = -1.0,
		DEADBAND = 0.02,
		D_CLAMP = 0.25,

		sliders = {},
		activeSlider = nil,
		sliderDragChanged = nil,
		sliderDragEnded = nil,
		sliderLockFrame = nil,
		sliderLockedPos = nil,
		sliderLockBody = nil,
		sliderLockedCanvas = nil,
		sliderLockRenderConn = nil,
		settingsPanel = nil,
		slidersContainer = nil,
		settingsArrowBtn = nil,
		settingsExpanded = true,

		throttleBtn = nil,
		throttleReadoutSeat = nil,
		throttleReadoutConn = nil,
		throttleReadoutConn2 = nil,
		seatedReadoutConn = nil,
		lastThrottleText = "",
		showThrottleValue = true,

		logEnabled = false,
		logInterval = 0.25,
		lastLogTime = 0,
		logCount = 0,
		logLines = {},
		maxLogLines = 40,

		lastPreSimWrite = nil,
		lastPreSimTime = 0,
		lastPostSimAct = 0,
		extWrites = 0,
		seatMaxSpeed = 0,
		seatTorque = 0,
		seatSpeedProp = 0,
		seatThrottleProp = 0,
	}

	_G.CruiseSetLoadComp = function(v)
		cc.LOAD_COMP = math.clamp(tonumber(v) or 1.0, LOAD_MIN / 10, LOAD_MAX / 10)
		for _, updater in ipairs(cc.sliders) do updater() end
	end

	_G.CruiseSetLog = function(enabled)
		cc.logEnabled = (enabled == true)
		if not cc.logEnabled then
			table.clear(cc.logLines)
			cc.logCount = 0
		end
		notify("Cruise Log: " .. (cc.logEnabled and "ON" or "OFF"), "info")
	end

	local function getExactCartMass(seat)
		local result = {
			cartMass = 0, playerMass = 0, liveMass = 0,
			effectiveMass = 0, assemblyCount = 0, partCount = 0,
		}
		if not seat or not seat.Parent then return result end

		local cartModel = seat:FindFirstAncestorOfClass("Model") or seat.Parent
		local playerChar = seat.Occupant and seat.Occupant.Parent
		local parts, seenParts = {}, {}

		local function addPart(p)
			if not p or seenParts[p] then return end
			seenParts[p] = true
			table.insert(parts, p)
		end

		pcall(function()
			for _, d in ipairs(cartModel:GetDescendants()) do
				if d:IsA("BasePart") and (not playerChar or not d:IsDescendantOf(playerChar)) then
					addPart(d)
				end
			end
		end)
		pcall(function()
			local connected = seat:GetConnectedParts(true)
			for _, p in ipairs(connected) do
				if p:IsA("BasePart") and (not playerChar or not p:IsDescendantOf(playerChar)) then
					addPart(p)
				end
			end
		end)

		local seenAssemblies = {}
		local totalCart, totalEffective, partCount, assemblyCount = 0, 0, 0, 0
		for _, p in ipairs(parts) do
			partCount += 1
			local root = p.AssemblyRootPart or p
			if not seenAssemblies[root] then
				seenAssemblies[root] = true
				assemblyCount += 1
				local rootMass = root.AssemblyMass or 0
				totalCart += rootMass
				if not root.Anchored then totalEffective += rootMass end
			end
		end

		local playerMass = 0
		if playerChar then
			local playerSeen = {}
			for _, d in ipairs(playerChar:GetDescendants()) do
				if d:IsA("BasePart") then
					local root = d.AssemblyRootPart or d
					if not playerSeen[root] and not root.Anchored then
						playerSeen[root] = true
						playerMass += root.AssemblyMass or 0
					end
				end
			end
		end

		result.cartMass = totalCart
		result.effectiveMass = totalEffective
		result.playerMass = playerMass
		result.liveMass = totalCart + playerMass
		result.partCount = partCount
		result.assemblyCount = assemblyCount
		return result
	end

	local function refreshMassData(seat, forceLearn)
		local info = getExactCartMass(seat)
		cc.cachedCartMass = info.cartMass
		cc.cachedPlayerMass = info.playerMass
		cc.cachedMass = info.liveMass
		cc.cachedAssemblyCount = info.assemblyCount
		cc.cachedPartCount = info.partCount
		if forceLearn and info.cartMass > 1 then
			cc.learnedBaseMass = info.cartMass
			cc.BASE_MASS = info.cartMass
		end
		local base = cc.learnedBaseMass or cc.BASE_MASS
		cc.massMultiplier = math.clamp(info.liveMass / math.max(base, 1), 0.5, 3.0)
		return info
	end

	local function updateThrottleReadout(rawValue)
		if not cc.throttleBtn then return end
		if not cc.showThrottleValue then
			if cc.lastThrottleText ~= "Throttle: [HIDDEN]" then
				cc.lastThrottleText = "Throttle: [HIDDEN]"
				cc.throttleBtn.Text = cc.lastThrottleText
			end
			return
		end
		local val = tonumber(rawValue) or 0
		if math.abs(val) < 0.000005 then val = 0 end
		cc.displayedThrottle = val
		local newText = string.format("ThrottleFloat: %.5f", val)
		if newText ~= cc.lastThrottleText then
			cc.lastThrottleText = newText
			cc.throttleBtn.Text = newText
			if val > 0.005 then
				cc.throttleBtn.TextColor3 = Color3.fromRGB(80, 220, 120)
			elseif val < -0.005 then
				cc.throttleBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
			else
				cc.throttleBtn.TextColor3 = COLORS.accent2 or Color3.fromRGB(130, 200, 255)
			end
		end
	end

	local function hookThrottleReadoutSeat(seat)
		if cc.throttleReadoutConn then cc.throttleReadoutConn:Disconnect(); cc.throttleReadoutConn = nil end
		if cc.throttleReadoutConn2 then cc.throttleReadoutConn2:Disconnect(); cc.throttleReadoutConn2 = nil end
		cc.throttleReadoutSeat = seat
		if seat and seat:IsA("VehicleSeat") then
			updateThrottleReadout(cc.active and cc.smoothedThrottle or seat.ThrottleFloat)
			cc.throttleReadoutConn = seat:GetPropertyChangedSignal("ThrottleFloat"):Connect(function()
				if cc.cleanedUp then return end
				updateThrottleReadout(cc.active and cc.smoothedThrottle or seat.ThrottleFloat)
			end)
			cc.throttleReadoutConn2 = seat:GetPropertyChangedSignal("Throttle"):Connect(function()
				if cc.cleanedUp then return end
				if not cc.active and seat.ThrottleFloat == 0 and seat.Throttle ~= 0 then
					updateThrottleReadout(seat.Throttle)
				end
			end)
		else
			updateThrottleReadout(0)
		end
	end

	local function hookHumanoidForReadout(hum)
		if cc.seatedReadoutConn then cc.seatedReadoutConn:Disconnect(); cc.seatedReadoutConn = nil end
		if not hum then return end
		cc.seatedReadoutConn = hum.Seated:Connect(function(active, seat)
			if active and seat and seat:IsA("VehicleSeat") then
				hookThrottleReadoutSeat(seat)
			else
				hookThrottleReadoutSeat(nil)
			end
		end)
		if hum.SeatPart and hum.SeatPart:IsA("VehicleSeat") then
			hookThrottleReadoutSeat(hum.SeatPart)
		else
			hookThrottleReadoutSeat(nil)
		end
	end

	local function enforceSliderLock()
		if not cc.activeSlider then return end
		if cc.sliderLockFrame and cc.sliderLockedPos and cc.sliderLockFrame.Position ~= cc.sliderLockedPos then
			cc.sliderLockFrame.Position = cc.sliderLockedPos
		end
		if cc.sliderLockBody and cc.sliderLockedCanvas and cc.sliderLockBody.CanvasPosition ~= cc.sliderLockedCanvas then
			cc.sliderLockBody.CanvasPosition = cc.sliderLockedCanvas
		end
	end

	local function clearSliderLock()
		cc.activeSlider = nil
		cc.sliderLockFrame = nil
		cc.sliderLockedPos = nil
		cc.sliderLockBody = nil
		cc.sliderLockedCanvas = nil
	end

	local function captureSliderLock()
		clearSliderLock()
		if cc.detached then
			if cc.panel then
				cc.sliderLockFrame = cc.panel
				cc.sliderLockedPos = cc.panel.Position
			end
		else
			local mainFrame = body:FindFirstAncestorOfClass("Frame") or body
			cc.sliderLockFrame = mainFrame
			cc.sliderLockedPos = mainFrame and mainFrame.Position or nil
			if body:IsA("ScrollingFrame") then
				cc.sliderLockBody = body
				cc.sliderLockedCanvas = body.CanvasPosition
			end
		end
	end

	local function resetThrottle()
		if cc.activeSeat and cc.activeSeat.Parent then
			pcall(function() cc.activeSeat.ThrottleFloat = 0 end)
		end
		cc.smoothedThrottle = 0
		cc.lastWrittenThrottle = nil
		cc.integral = 0
		cc.trim = 0
		cc.prevSpeed = 0
		cc.hzAccumulator = 0
		cc.measuredSpeed = 0
		cc.filteredSpeed = 0
		cc.measuredDerivative = 0
		cc.filteredDerivative = 0
		cc.lastPostSimTime = 0
		cc.lastPreSimWrite = nil
		cc.lastPreSimTime = 0
		cc.lastPostSimAct = 0
	end

	local function canUseCruiseControl()
		local isFlyingNow = (TrainAPI and TrainAPI.isFlying and TrainAPI.isFlying()) or state.fly
		local isAutoPlayNow = state.autoPlay or state.autoplay or state.autoDrive or state.shootFollowing
		if isFlyingNow then return false, "Disable Cart Fly first!" end
		if isAutoPlayNow then return false, "Disable AutoPlay first!" end
		return true, nil
	end

	local function updateCruiseToggleVisual()
		if not cc.toggleBtn then return end
		if cc.active then
			cc.toggleBtn.Text = "ON"
			cc.toggleBtn.BackgroundColor3 = Color3.fromRGB(46, 160, 92)
		else
			cc.toggleBtn.Text = "OFF"
			cc.toggleBtn.BackgroundColor3 = Color3.fromRGB(45, 49, 66)
		end
	end

	local function updateAutoCancelVisual()
		if not cc.autoCancelBtn then return end
		if cc.autoCancelOnWS then
			cc.autoCancelBtn.Text = "W/S Cancel: ON"
			cc.autoCancelBtn.BackgroundColor3 = COLORS.accent or Color3.fromRGB(60, 120, 220)
		else
			cc.autoCancelBtn.Text = "W/S Cancel: OFF"
			cc.autoCancelBtn.BackgroundColor3 = Color3.fromRGB(36, 40, 56)
		end
	end

	local function updateCruisePresetsVisual()
		for spd, btn in pairs(cc.speedButtons) do
			btn.BackgroundColor3 = (spd == cc.targetSpeed) and COLORS.accent or Color3.fromRGB(28, 31, 44)
		end
		if cc.statusLabel and not cc.active then
			cc.statusLabel.Text = string.format("T:%d | C:0.00 | M:%d", cc.targetSpeed, math.floor(cc.cachedMass or 0))
			cc.lastDispSpeed = 0
			cc.lastDispTarget = cc.targetSpeed
			cc.lastDispMass = math.floor(cc.cachedMass or 0)
		end
	end

	local function setTargetSpeed(newSpeed, silentSave)
		if cc.cleanedUp or (state and state.destroyed) then return end
		local clamped = math.clamp(math.floor(newSpeed), 0, MAX_CRUISE_SPEED)
		if clamped == cc.targetSpeed then
			if cc.customBox and cc.customBox.Text ~= tostring(clamped) then
				cc.customBox.Text = tostring(clamped)
			end
			return
		end
		cc.targetSpeed = clamped
		state.cruiseTargetSpeed = clamped
		if cc.customBox then cc.customBox.Text = tostring(clamped) end
		updateCruisePresetsVisual()
		if not silentSave and scheduleConfigSave then scheduleConfigSave() end
		notify("Cruise Target: " .. clamped, "info")
	end

	local function adjustTargetSpeed(delta)
		setTargetSpeed(cc.targetSpeed + delta, false)
	end

	local function clearDragConnections()
		for _, conn in ipairs(cc.dragConns) do
			if conn.Connected then conn:Disconnect() end
		end
		table.clear(cc.dragConns)
	end

	local function stopCruiseControl(silent, customMessage)
		local wasActive = cc.active
		cc.active = false
		if cc.heartbeat then cc.heartbeat:Disconnect(); cc.heartbeat = nil end
		if cc.postSimConn then cc.postSimConn:Disconnect(); cc.postSimConn = nil end
		if cc.applyConn then cc.applyConn:Disconnect(); cc.applyConn = nil end
		resetThrottle()
		cc.activeSeat = nil
		cc.activeHumanoid = nil
		updateCruiseToggleVisual()
		updateThrottleReadout(0)
		if cc.statusLabel and not cc.cleanedUp then
			cc.statusLabel.Text = string.format("T:%d | C:0.00 | M:%d", cc.targetSpeed, math.floor(cc.cachedMass or 0))
			cc.lastDispSpeed = 0
			cc.lastDispTarget = cc.targetSpeed
			cc.lastDispMass = math.floor(cc.cachedMass or 0)
		end
		if wasActive and not silent and not cc.cleanedUp then
			notify(customMessage or "Cruise Control OFF", "warning")
		end
	end

	local function cleanupCruiseControl()
		if cc.cleanedUp then return end
		cc.cleanedUp = true
		cc.active = false

		if cc.heartbeat then cc.heartbeat:Disconnect(); cc.heartbeat = nil end
		if cc.postSimConn then cc.postSimConn:Disconnect(); cc.postSimConn = nil end
		if cc.applyConn then cc.applyConn:Disconnect(); cc.applyConn = nil end
		if cc.hotkeyConn then cc.hotkeyConn:Disconnect(); cc.hotkeyConn = nil end
		if cc.destroyWatcher then cc.destroyWatcher:Disconnect(); cc.destroyWatcher = nil end
		if cc.sliderDragChanged then cc.sliderDragChanged:Disconnect(); cc.sliderDragChanged = nil end
		if cc.sliderDragEnded then cc.sliderDragEnded:Disconnect(); cc.sliderDragEnded = nil end
		if cc.sliderLockRenderConn then cc.sliderLockRenderConn:Disconnect(); cc.sliderLockRenderConn = nil end
		if cc.throttleReadoutConn then cc.throttleReadoutConn:Disconnect(); cc.throttleReadoutConn = nil end
		if cc.throttleReadoutConn2 then cc.throttleReadoutConn2:Disconnect(); cc.throttleReadoutConn2 = nil end
		if cc.seatedReadoutConn then cc.seatedReadoutConn:Disconnect(); cc.seatedReadoutConn = nil end

		clearSliderLock()
		clearDragConnections()
		resetThrottle()
		cc.activeSeat = nil
		cc.activeHumanoid = nil

		if cc.detachedGui then pcall(function() cc.detachedGui:Destroy() end); cc.detachedGui = nil end
		if cc.panel then pcall(function() cc.panel:Destroy() end); cc.panel = nil end
		if cc.settingsPanel then pcall(function() cc.settingsPanel:Destroy() end); cc.settingsPanel = nil end
		if ccPopupFrame then pcall(function() ccPopupFrame:Destroy() end); ccPopupFrame = nil end
	end

	local function makeDraggable(frame, handle)
		clearDragConnections()
		local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
		table.insert(cc.dragConns, handle.InputBegan:Connect(function(input)
			if not cc.detached then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = frame.Position
				local changedConn
				changedConn = input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then
						dragging = false
						if changedConn and changedConn.Connected then changedConn:Disconnect() end
					end
				end)
				table.insert(cc.dragConns, changedConn)
			end
		end))
		table.insert(cc.dragConns, handle.InputChanged:Connect(function(input)
			if not cc.detached then return end
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				dragInput = input
			end
		end))
		table.insert(cc.dragConns, UserInputService.InputChanged:Connect(function(input)
			if not cc.detached or not dragging or input ~= dragInput then return end
			if cc.activeSlider then return end
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end))
	end

	local function setDetachedState(detached)
		if not cc.panel or cc.cleanedUp then return end
		cc.detached = detached
		if cc.detached then
			if not cc.detachedGui then
				local gui = Instance.new("ScreenGui")
				gui.Name = "CruiseControlFloatingGui"
				gui.ResetOnSpawn = false
				gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
				local ok = pcall(function() gui.Parent = game:GetService("CoreGui") end)
				if not ok then gui.Parent = player:WaitForChild("PlayerGui") end
				gui.Destroying:Connect(function()
					if not cc.cleanedUp then cleanupCruiseControl() end
				end)
				cc.detachedGui = gui
			end
			cc.panel.Parent = cc.detachedGui
			cc.panel.Size = UDim2.new(0, PANEL_WIDTH, 0, PANEL_HEIGHT)
			cc.panel.Position = UDim2.new(0, BOTTOM_LEFT_MARGIN, 1, -(PANEL_HEIGHT + BOTTOM_LEFT_MARGIN))
			cc.panel.ZIndex = 50
			if cc.dockBtn then
				cc.dockBtn.Text = "Dock"
				cc.dockBtn.BackgroundColor3 = COLORS.accent or Color3.fromRGB(60, 120, 220)
			end
			makeDraggable(cc.panel, cc.statusLabel)
		else
			clearDragConnections()
			cc.panel.Parent = body
			cc.panel.Size = UDim2.new(1, 0, 0, PANEL_HEIGHT)
			cc.panel.Position = UDim2.new(0, 0, 0, 0)
			cc.panel.ZIndex = 2
			if cc.dockBtn then
				cc.dockBtn.Text = "Detach"
				cc.dockBtn.BackgroundColor3 = Color3.fromRGB(36, 40, 56)
			end
		end
	end

	local function startCruiseControl()
		if cc.cleanedUp or (state and state.destroyed) then return end
		local allowed, reason = canUseCruiseControl()
		if not allowed then
			stopCruiseControl(true)
			notify(reason, "warning")
			return
		end
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		if not seat or not seat:IsA("VehicleSeat") then
			stopCruiseControl(true)
			notify("Sit in a VehicleSeat first!", "warning")
			return
		end

		stopCruiseControl(true)
		cc.active = true
		cc.activeSeat = seat
		cc.activeHumanoid = hum
		cc.smoothedThrottle = 0
		cc.lastWrittenThrottle = nil
		cc.integral = 0
		cc.trim = 0
		cc.prevSpeed = 0
		cc.hzAccumulator = 0
		cc.lastPostSimTime = os.clock()
		cc.extWrites = 0
		cc.logCount = 0
		cc.lastLogTime = 0
		table.clear(cc.logLines)

		hookThrottleReadoutSeat(seat)
		refreshMassData(seat, true)
		updateCruiseToggleVisual()
		notify(string.format("Cruise ON (%d) | Mass: %.0f", cc.targetSpeed, cc.cachedMass), "success")

		cc.postSimConn = RunService.PostSimulation:Connect(function(dt)
			if cc.cleanedUp or not cc.active then return end
			local curHum = cc.activeHumanoid
			local curSeat = curHum and curHum.SeatPart
			if not curSeat or not curSeat:IsA("VehicleSeat") or not curSeat.Parent then return end
			cc.activeSeat = curSeat
			dt = math.clamp(dt, 1 / 500, 0.1)
			cc.lastPostSimTime = os.clock()
			cc.lastPostSimAct = curSeat.ThrottleFloat or 0

			if cc.lastPreSimWrite ~= nil then
				local diff = cc.lastPostSimAct - cc.lastPreSimWrite
				if math.abs(diff) > 0.05 then cc.extWrites += 1 end
			end

			cc.seatMaxSpeed = curSeat.MaxSpeed or 0
			cc.seatTorque = curSeat.Torque or 0
			cc.seatSpeedProp = curSeat.AssemblyLinearVelocity.Magnitude
			cc.seatThrottleProp = curSeat.Throttle or 0

			local rawSpeed = curSeat.AssemblyLinearVelocity.Magnitude
			cc.measuredSpeed = rawSpeed
			local alphaSpeed = 1 - math.exp(-dt / math.max(cc.speedFilterTau, 0.001))
			cc.filteredSpeed += (rawSpeed - cc.filteredSpeed) * alphaSpeed
			local rawDeriv = (cc.filteredSpeed - cc.prevSpeed) / dt
			cc.prevSpeed = cc.filteredSpeed
			local alphaDeriv = 1 - math.exp(-dt / math.max(cc.derivFilterTau, 0.001))
			cc.filteredDerivative += (rawDeriv - cc.filteredDerivative) * alphaDeriv
			cc.measuredDerivative = cc.filteredDerivative
		end)

		cc.applyConn = RunService.PreSimulation:Connect(function(dt)
			if cc.cleanedUp or not cc.active then return end
			local stillAllowed, blockReason = canUseCruiseControl()
			if not stillAllowed then
				stopCruiseControl(true)
				notify("Cruise stopped: " .. blockReason, "warning")
				return
			end
			local curHum = cc.activeHumanoid
			if not curHum or curHum.Health <= 0 then stopCruiseControl(true); return end
			local curSeat = curHum.SeatPart
			if not curSeat or not curSeat:IsA("VehicleSeat") or not curSeat.Parent then stopCruiseControl(true); return end

			cc.activeSeat = curSeat
			dt = math.clamp(dt, 1 / 500, 0.1)

			cc.hzAccumulator += dt
			local stepInterval = 1 / math.clamp(cc.HZ or 60, 1, 60)
			if cc.hzAccumulator < stepInterval then
				curSeat.ThrottleFloat = cc.smoothedThrottle
				return
			end
			local pidDt = math.clamp(cc.hzAccumulator, 1 / 500, 0.1)
			cc.hzAccumulator = 0

			local nowT = os.clock()
			if cc.autoMassComp and (nowT - cc.lastMassCheck) >= 0.5 then
				cc.lastMassCheck = nowT
				refreshMassData(curSeat, false)
			end

			local elapsedSincePost = math.clamp(nowT - cc.lastPostSimTime, 0, 1 / 30)
			local predictedSpeed = cc.filteredSpeed + cc.filteredDerivative * elapsedSincePost
			local predictedDeriv = cc.filteredDerivative

			local dispSpeed = math.floor(math.abs(predictedSpeed) * 100 + 0.5) / 100
			local dispMass = math.floor(cc.cachedMass or 0)
			if cc.statusLabel and (dispSpeed ~= cc.lastDispSpeed or cc.targetSpeed ~= cc.lastDispTarget or dispMass ~= cc.lastDispMass) then
				cc.lastDispSpeed = dispSpeed
				cc.lastDispTarget = cc.targetSpeed
				cc.lastDispMass = dispMass
				cc.statusLabel.Text = string.format("T:%d | C:%.2f | M:%d", cc.targetSpeed, dispSpeed, dispMass)
			end

			local rawError = cc.targetSpeed - predictedSpeed
			local errorValue = rawError
			if math.abs(errorValue) < cc.DEADBAND then errorValue = 0 end

			local massFactor = (cc.LOAD_COMP or 1) * (cc.autoMassComp and cc.massMultiplier or 1)
			local pTerm = errorValue * cc.Kp
			local dRaw = -predictedDeriv * cc.Kd
			local dTerm = math.clamp(dRaw, -cc.D_CLAMP, cc.D_CLAMP)
			local iTermBefore = cc.integral
			local rawUnclamped = (pTerm + iTermBefore + dTerm) * massFactor

			local iGain = cc.Ki
			if rawError * iTermBefore < 0 and math.abs(rawError) > 0.05 then
				iGain = cc.Ki * 3.0
			end
			local iDelta = errorValue * iGain * pidDt
			local newIntegral = math.clamp(iTermBefore + iDelta, -cc.integralLimit, cc.integralLimit)

			local pushingHigh = (rawUnclamped >= cc.MAX_THROTTLE) and (iDelta > 0)
			local pushingLow  = (rawUnclamped <= cc.MIN_THROTTLE) and (iDelta < 0)
			local isUnwinding = (iTermBefore ~= 0) and (iDelta * iTermBefore < 0)

			if (not pushingHigh and not pushingLow) or isUnwinding then
				cc.integral = newIntegral
			end

			local rawThrottle = (pTerm + cc.integral + dTerm) * massFactor
			if math.abs(predictedSpeed) < 0.3 and cc.targetSpeed > 0 then
				rawThrottle = math.max(rawThrottle, 0.20 * massFactor)
			end
			rawThrottle = math.clamp(rawThrottle, cc.MIN_THROTTLE, cc.MAX_THROTTLE)

			local tau = math.clamp(cc.SMOOTH_TAU, 0.005, 1)
			if math.abs(rawError) > 0.6 then tau = 0.01 end
			local alpha = 1 - math.exp(-pidDt / tau)
			cc.smoothedThrottle += (rawThrottle - cc.smoothedThrottle) * alpha
			cc.smoothedThrottle = math.clamp(cc.smoothedThrottle, cc.MIN_THROTTLE, cc.MAX_THROTTLE)

			curSeat.ThrottleFloat = cc.smoothedThrottle
			cc.lastWrittenThrottle = cc.smoothedThrottle
			cc.lastPreSimWrite = cc.smoothedThrottle
			cc.lastPreSimTime = nowT
			updateThrottleReadout(cc.smoothedThrottle)

			if cc.logEnabled and (nowT - cc.lastLogTime) >= cc.logInterval then
				cc.lastLogTime = nowT
				cc.logCount += 1
				local line = string.format(
					"[CC LOG #%d] T:%.2f C:%.2f (M:%.2f F:%.2f D:%+.2f) Err:%.2f | P:%.3f I:%.3f D:%.3f(cut) MF:%.2f(Base:%.0f LC:%.2f) | Raw:%.4f Out:%.4f PostAct:%.4f(ExtN:%d) | dt:%.4f Hz:%d",
					cc.logCount, cc.targetSpeed, predictedSpeed,
					cc.measuredSpeed, cc.filteredSpeed, predictedDeriv,
					rawError, pTerm, cc.integral, dTerm,
					massFactor, cc.learnedBaseMass or cc.BASE_MASS, cc.LOAD_COMP,
					rawThrottle, cc.smoothedThrottle, cc.lastPostSimAct, cc.extWrites,
					pidDt, math.floor(cc.HZ + 0.5)
				)
				print(line)
				table.insert(cc.logLines, line)
				if #cc.logLines > cc.maxLogLines then table.remove(cc.logLines, 1) end
			end
		end)
	end

	task.spawn(function()
		while not cc.cleanedUp do
			if state and state.destroyed then cleanupCruiseControl(); break end
			task.wait(0.5)
		end
	end)

	if cc.hotkeyConn then cc.hotkeyConn:Disconnect() end
	cc.hotkeyConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if isCapturingKeybind or cc.cleanedUp or (state and state.destroyed) then return end
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

		-- ✅ إغلاق نافذة المعلومات بضغط زر X في الكيبورد
		if input.KeyCode == Enum.KeyCode.X then
			if ccPopupFrame and ccPopupFrame.Visible then
				if not (cc.customBox and cc.customBox:IsFocused()) then
					ccPopupFrame.Visible = false
					ccPopupHideToken = ccPopupHideToken + 1
					return
				end
			end
		end

		if gameProcessed then return end

		local keyName = input.KeyCode.Name
		if input.KeyCode == Enum.KeyCode.L then
			local text = table.concat(cc.logLines, "\n")
			if text == "" then text = "[CC LOG] لا توجد سجلات بعد." end
			local ok = pcall(function() setclipboard(text) end)
			if ok then
				notify("📋 تم نسخ Cruise Log (" .. #cc.logLines .. " سطر)", "success")
			else
				print("=== COPIED LOG ===\n" .. text)
			end
			return
		end
		if keyName == (state.cruiseKey or "Z") then
			if cc.active then stopCruiseControl(false) else startCruiseControl() end
			return
		end
		local incKeyName = state.cruiseIncKey or "Two"
		local decKeyName = state.cruiseDecKey or "One"
		if keyName == incKeyName or input.KeyCode == Enum.KeyCode.KeypadPlus then
			adjustTargetSpeed(cc.speedStep)
			return
		end
		if keyName == decKeyName or input.KeyCode == Enum.KeyCode.KeypadMinus then
			adjustTargetSpeed(-cc.speedStep)
			return
		end
		if cc.active and cc.autoCancelOnWS then
			if input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.S then
				stopCruiseControl(false, "Cruise stopped: Manual W/S input")
			end
		end
	end)

	-- ============================================================
	-- لوحة Cruise Control الرئيسية
	-- ============================================================
	uiLayoutOrder = uiLayoutOrder + 1
	local panel = Instance.new("Frame")
	panel.Name = "CruiseControlPanel"
	panel.Size = UDim2.new(1, 0, 0, PANEL_HEIGHT)
	panel.LayoutOrder = uiLayoutOrder
	panel.BackgroundColor3 = COLORS.card
	panel.BorderSizePixel = 0
	panel.ZIndex = 2
	panel.Active = true
	panel.Parent = body
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 9)
	cc.panel = panel

	panel.Destroying:Connect(function()
		if not cc.cleanedUp then cleanupCruiseControl() end
	end)

	if not sectionCategories["vehicle"] then sectionCategories["vehicle"] = {} end
	table.insert(sectionCategories["vehicle"], panel)
	table.insert(currentSectionContent, panel)
	sectionOwner[panel] = currentSectionWrapper

	local stroke = Instance.new("UIStroke")
	stroke.Color = COLORS.text
	stroke.Thickness = 1
	stroke.Transparency = 0.85
	stroke.Parent = panel

	local statusLabel = Instance.new("TextLabel")
	statusLabel.Size = UDim2.new(1, -156, 0, 20)
	statusLabel.Position = UDim2.new(0, 10, 0, 6)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Text = string.format("T:%d | C:0.00 | M:%d", cc.targetSpeed, math.floor(cc.cachedMass or 0))
	statusLabel.TextColor3 = COLORS.accent2 or COLORS.text
	statusLabel.Font = Enum.Font.GothamBold
	statusLabel.TextSize = 11
	statusLabel.TextXAlignment = Enum.TextXAlignment.Left
	statusLabel.ZIndex = 3
	statusLabel.Parent = panel
	cc.statusLabel = statusLabel

	createHelpIcon(panel, "Cruise ON/OFF", UDim2.new(1, -144, 0, 8), UDim2.new(0, 16, 0, 16))

	local tBtn = Instance.new("TextButton")
	tBtn.Name = "CruiseToggleButton"
	tBtn.Size = UDim2.new(0, 56, 0, 18)
	tBtn.Position = UDim2.new(1, -124, 0, 7)
	tBtn.BackgroundColor3 = Color3.fromRGB(45, 49, 66)
	tBtn.Text = "OFF"
	tBtn.TextColor3 = COLORS.text
	tBtn.Font = Enum.Font.GothamBold
	tBtn.TextSize = 10
	tBtn.AutoButtonColor = false
	tBtn.ZIndex = 4
	tBtn.Parent = panel
	Instance.new("UICorner", tBtn).CornerRadius = UDim.new(0, 5)
	cc.toggleBtn = tBtn

	tBtn.Activated:Connect(function()
		if cc.active then stopCruiseControl(false) else startCruiseControl() end
	end)

	local dBtn = Instance.new("TextButton")
	dBtn.Name = "DetachDockButton"
	dBtn.Size = UDim2.new(0, 54, 0, 18)
	dBtn.Position = UDim2.new(1, -64, 0, 7)
	dBtn.BackgroundColor3 = Color3.fromRGB(36, 40, 56)
	dBtn.Text = "Detach"
	dBtn.TextColor3 = COLORS.text
	dBtn.Font = Enum.Font.GothamBold
	dBtn.TextSize = 10
	dBtn.AutoButtonColor = false
	dBtn.ZIndex = 4
	dBtn.Parent = panel
	Instance.new("UICorner", dBtn).CornerRadius = UDim.new(0, 5)
	cc.dockBtn = dBtn

	dBtn.Activated:Connect(function()
		setDetachedState(not cc.detached)
	end)

	local gridHolder = Instance.new("Frame")
	gridHolder.Size = UDim2.new(1, -20, 0, 106)
	gridHolder.Position = UDim2.new(0, 10, 0, 28)
	gridHolder.BackgroundTransparency = 1
	gridHolder.ZIndex = 3
	gridHolder.Active = true
	gridHolder.Parent = panel

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.235, 0, 0, 31)
	grid.CellPadding = UDim2.new(0.02, 0, 0, 5)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = gridHolder

	-- ✅ customBox بعرض كامل + علامة ? بالداخل
	local customBox = Instance.new("TextBox")
	customBox.Size = UDim2.new(1, -20, 0, 26)
	customBox.Position = UDim2.new(0, 10, 0, 138)
	customBox.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
	customBox.PlaceholderText = "Custom speed (0 - 60)..."
	customBox.PlaceholderColor3 = Color3.fromRGB(130, 138, 165)
	customBox.Text = tostring(cc.targetSpeed)
	customBox.TextColor3 = COLORS.text
	customBox.Font = Enum.Font.GothamSemibold
	customBox.TextSize = 11
	customBox.ClearTextOnFocus = false
	customBox.ZIndex = 3
	customBox.Active = true
	customBox.Parent = panel
	Instance.new("UICorner", customBox).CornerRadius = UDim.new(0, 6)
	cc.customBox = customBox

	createHelpIcon(customBox, "Custom Speed", UDim2.new(1, -22, 0.5, -8), UDim2.new(0, 16, 0, 16))

	-- ✅ throttleBtn بعرض كامل + علامة ? بالداخل
	local throttleBtn = Instance.new("TextButton")
	throttleBtn.Name = "ThrottleReadoutButton"
	throttleBtn.Size = UDim2.new(1, -20, 0, 26)
	throttleBtn.Position = UDim2.new(0, 10, 0, 170)
	throttleBtn.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
	throttleBtn.Text = "ThrottleFloat: 0.00000"
	throttleBtn.TextColor3 = COLORS.accent2 or Color3.fromRGB(130, 200, 255)
	throttleBtn.Font = Enum.Font.Code
	throttleBtn.TextSize = 12
	throttleBtn.AutoButtonColor = false
	throttleBtn.ZIndex = 4
	throttleBtn.Parent = panel
	Instance.new("UICorner", throttleBtn).CornerRadius = UDim.new(0, 6)
	cc.throttleBtn = throttleBtn

	createHelpIcon(throttleBtn, "ThrottleFloat", UDim2.new(1, -22, 0.5, -8), UDim2.new(0, 16, 0, 16))

	throttleBtn.Activated:Connect(function()
		if os.clock() - lastHelpClick < 0.15 then return end
		cc.showThrottleValue = not cc.showThrottleValue
		updateThrottleReadout(cc.active and cc.smoothedThrottle or ((cc.throttleReadoutSeat and cc.throttleReadoutSeat.Parent) and cc.throttleReadoutSeat.ThrottleFloat or 0))
	end)

	local currentChar = player.Character
	if currentChar then
		local hum = currentChar:FindFirstChildOfClass("Humanoid")
		if hum then hookHumanoidForReadout(hum) end
	end
	player.CharacterAdded:Connect(function(char)
		if cc.cleanedUp then return end
		local hum = char:WaitForChild("Humanoid", 5)
		if hum then hookHumanoidForReadout(hum) end
	end)

	-- ✅ wsBtn بعرض كامل + علامة ? بالداخل
	local wsBtn = Instance.new("TextButton")
	wsBtn.Name = "AutoCancelWSButton"
	wsBtn.Size = UDim2.new(1, -20, 0, 26)
	wsBtn.Position = UDim2.new(0, 10, 0, 202)
	wsBtn.BackgroundColor3 = COLORS.accent or Color3.fromRGB(60, 120, 220)
	wsBtn.Text = "W/S Cancel: ON"
	wsBtn.TextColor3 = COLORS.text
	wsBtn.Font = Enum.Font.GothamBold
	wsBtn.TextSize = 11
	wsBtn.AutoButtonColor = false
	wsBtn.ZIndex = 4
	wsBtn.Parent = panel
	Instance.new("UICorner", wsBtn).CornerRadius = UDim.new(0, 6)
	cc.autoCancelBtn = wsBtn

	createHelpIcon(wsBtn, "W/S Cancel", UDim2.new(1, -22, 0.5, -8), UDim2.new(0, 16, 0, 16))

	wsBtn.Activated:Connect(function()
		if os.clock() - lastHelpClick < 0.15 then return end
		cc.autoCancelOnWS = not cc.autoCancelOnWS
		state.cruiseAutoCancelWS = cc.autoCancelOnWS
		updateAutoCancelVisual()
		if scheduleConfigSave then scheduleConfigSave() end
		notify(cc.autoCancelOnWS and "W/S Auto-Cancel Enabled" or "W/S Auto-Cancel Disabled", "info")
	end)

	for idx, spd in ipairs({5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60}) do
		local sBtn = Instance.new("TextButton")
		sBtn.Name = "Speed_" .. spd
		sBtn.LayoutOrder = idx
		sBtn.BackgroundColor3 = Color3.fromRGB(28, 31, 44)
		sBtn.Text = tostring(spd)
		sBtn.TextColor3 = COLORS.text
		sBtn.Font = Enum.Font.GothamBold
		sBtn.TextSize = 12
		sBtn.AutoButtonColor = false
		sBtn.ZIndex = 3
		sBtn.Active = true
		sBtn.Parent = gridHolder
		Instance.new("UICorner", sBtn).CornerRadius = UDim.new(0, 6)
		sBtn.Activated:Connect(function()
			setTargetSpeed(spd, false)
		end)
		cc.speedButtons[spd] = sBtn
	end

	customBox.FocusLost:Connect(function()
		if os.clock() - lastHelpClick < 0.15 then return end
		local num = tonumber(customBox.Text)
		if num and num >= 0 then
			setTargetSpeed(num, false)
		else
			customBox.Text = tostring(cc.targetSpeed)
		end
	end)

	-- ============================================================
	-- قسم Cruise Settings (الأشرطة)
	-- ============================================================
	makeSection("Cruise Settings", "vehicle")

	uiLayoutOrder = uiLayoutOrder + 1
	local settingsPanel = Instance.new("Frame")
	settingsPanel.Name = "CruiseSettingsPanel"
	settingsPanel.Size = UDim2.new(1, 0, 0, 182)
	settingsPanel.LayoutOrder = uiLayoutOrder
	settingsPanel.BackgroundColor3 = COLORS.card
	settingsPanel.BorderSizePixel = 0
	settingsPanel.ZIndex = 2
	settingsPanel.Active = true
	settingsPanel.Parent = body
	Instance.new("UICorner", settingsPanel).CornerRadius = UDim.new(0, 9)
	cc.settingsPanel = settingsPanel

	settingsPanel.Destroying:Connect(function()
		if not cc.cleanedUp then cleanupCruiseControl() end
	end)

	table.insert(sectionCategories["vehicle"], settingsPanel)
	table.insert(currentSectionContent, settingsPanel)
	sectionOwner[settingsPanel] = currentSectionWrapper

	local settingsStroke = Instance.new("UIStroke")
	settingsStroke.Color = COLORS.text
	settingsStroke.Thickness = 1
	settingsStroke.Transparency = 0.85
	settingsStroke.Parent = settingsPanel

	local function createCruiseSlider(parent, posY, title, minRaw, maxRaw, scale, valueFloat, suffix, onChange)
		local row = Instance.new("Frame")
		row.Name = title .. "Row"
		row.Size = UDim2.new(1, -20, 0, 36)
		row.Position = UDim2.new(0, 10, 0, posY)
		row.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
		row.BorderSizePixel = 0
		row.ZIndex = 3
		row.Active = true
		row.Parent = parent
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, -78, 0, 14)
		nameLabel.Position = UDim2.new(0, 8, 0, 2)
		nameLabel.BackgroundTransparency = 1
		nameLabel.TextColor3 = COLORS.text
		nameLabel.Font = Enum.Font.GothamSemibold
		nameLabel.TextSize = 10
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.ZIndex = 4
		nameLabel.Parent = row

		createHelpIcon(row, title, UDim2.new(1, -54, 0, 2), UDim2.new(0, 16, 0, 14))

		local valBadge = Instance.new("TextLabel")
		valBadge.Size = UDim2.new(0, 32, 0, 14)
		valBadge.Position = UDim2.new(1, -36, 0, 2)
		valBadge.BackgroundColor3 = COLORS.accent or Color3.fromRGB(100, 80, 220)
		valBadge.BorderSizePixel = 0
		valBadge.TextColor3 = COLORS.text
		valBadge.Font = Enum.Font.GothamBold
		valBadge.TextSize = 9
		valBadge.ZIndex = 4
		valBadge.Parent = row
		Instance.new("UICorner", valBadge).CornerRadius = UDim.new(0, 4)

		local track = Instance.new("Frame")
		track.Name = "Track"
		track.Size = UDim2.new(1, -16, 0, 6)
		track.Position = UDim2.new(0, 8, 0, 22)
		track.BackgroundColor3 = Color3.fromRGB(40, 44, 60)
		track.BorderSizePixel = 0
		track.ZIndex = 4
		track.Active = true
		track.Parent = row
		Instance.new("UICorner", track).CornerRadius = UDim.new(0, 3)

		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.BackgroundColor3 = COLORS.accent or Color3.fromRGB(80, 110, 230)
		fill.BorderSizePixel = 0
		fill.ZIndex = 5
		fill.Parent = track
		Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 3)

		local knob = Instance.new("Frame")
		knob.Name = "Knob"
		knob.Size = UDim2.new(0, 12, 0, 12)
		knob.Position = UDim2.new(0, -6, 0.5, -6)
		knob.BackgroundColor3 = Color3.fromRGB(240, 240, 255)
		knob.BorderSizePixel = 0
		knob.ZIndex = 6
		knob.Active = true
		knob.Parent = track
		Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

		local function updateVisuals(commitToState)
			local raw = math.clamp(math.floor(valueFloat * scale + 0.5), minRaw, maxRaw)
			local ratio = (raw - minRaw) / (maxRaw - minRaw)
			local actualFloat = raw / scale
			fill.Size = UDim2.new(ratio, 0, 1, 0)
			knob.Position = UDim2.new(ratio, -6, 0.5, -6)
			valBadge.Text = tostring(raw)
			if scale == 1 then
				nameLabel.Text = string.format("%s: %d%s", title, raw, suffix or "")
			else
				nameLabel.Text = string.format("%s: %.2f%s", title, actualFloat, suffix or "")
			end
			if commitToState then onChange(actualFloat) end
		end

		local function applyFromX(inputX)
			local trackX = track.AbsolutePosition.X
			local trackW = track.AbsoluteSize.X
			if trackW <= 0 then return end
			local ratio = math.clamp((inputX - trackX) / trackW, 0, 1)
			local raw = math.clamp(math.floor(minRaw + (maxRaw - minRaw) * ratio + 0.5), minRaw, maxRaw)
			local actualFloat = raw / scale
			if math.abs(actualFloat - valueFloat) >= (1 / scale) * 0.5 then
				valueFloat = actualFloat
				updateVisuals(true)
				if scheduleConfigSave then scheduleConfigSave() end
			else
				updateVisuals(false)
			end
			enforceSliderLock()
		end

		local function startDrag(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				captureSliderLock()
				cc.activeSlider = applyFromX
				applyFromX(input.Position.X)
			end
		end

		track.InputBegan:Connect(startDrag)
		knob.InputBegan:Connect(startDrag)
		updateVisuals(false)

		table.insert(cc.sliders, function()
			valueFloat = cc[title == "Load Comp" and "LOAD_COMP" or (title == "Kp" and "Kp" or (title == "Smoothing" and "SMOOTH_TAU" or "HZ"))]
			updateVisuals(false)
		end)
	end

	cc.sliderDragChanged = UserInputService.InputChanged:Connect(function(input)
		if not cc.activeSlider then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			cc.activeSlider(input.Position.X)
			enforceSliderLock()
		end
	end)

	cc.sliderDragEnded = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			clearSliderLock()
		end
	end)

	cc.sliderLockRenderConn = RunService.RenderStepped:Connect(function()
		enforceSliderLock()
	end)

	createCruiseSlider(settingsPanel, 8, "Load Comp", LOAD_MIN, LOAD_MAX, 10, cc.LOAD_COMP, "x", function(v)
		cc.LOAD_COMP = v
		state.cruiseLoadComp = v
		if scheduleConfigSave then scheduleConfigSave() end
	end)

	createCruiseSlider(settingsPanel, 50, "Kp", KP_MIN, KP_MAX, 100, cc.Kp, "", function(v)
		cc.Kp = v
		state.cruiseKp = v
		if scheduleConfigSave then scheduleConfigSave() end
	end)

	createCruiseSlider(settingsPanel, 92, "Smoothing", SMOOTH_MIN, SMOOTH_MAX, 100, cc.SMOOTH_TAU, "", function(v)
		cc.SMOOTH_TAU = v
		state.cruiseSmoothing = v
		if scheduleConfigSave then scheduleConfigSave() end
	end)

	createCruiseSlider(settingsPanel, 134, "Hz", HZ_MIN, HZ_MAX, 1, cc.HZ, "", function(v)
		cc.HZ = math.clamp(math.floor(v + 0.5), HZ_MIN, HZ_MAX)
		state.cruiseHz = cc.HZ
		if scheduleConfigSave then scheduleConfigSave() end
	end)

	updateCruiseToggleVisual()
	updateAutoCancelVisual()
	updateCruisePresetsVisual()

	return function()
		if cc.cleanedUp then return end
		stopCruiseControl(true)
		cc.targetSpeed = math.clamp(tonumber(state.cruiseTargetSpeed) or 10, 0, MAX_CRUISE_SPEED)
		cc.autoCancelOnWS = (state.cruiseAutoCancelWS ~= false)
		cc.speedStep = math.clamp(tonumber(state.cruiseSpeedStep) or 5, 1, 20)
		cc.LOAD_COMP = math.clamp(tonumber(state.cruiseLoadComp) or 1.0, LOAD_MIN / 10, LOAD_MAX / 10)
		cc.Kp = math.clamp(tonumber(state.cruiseKp) or 0.25, KP_MIN / 100, KP_MAX / 100)
		cc.SMOOTH_TAU = math.clamp(tonumber(state.cruiseSmoothing) or 0.08, SMOOTH_MIN / 100, SMOOTH_MAX / 100)
		cc.HZ = math.clamp(tonumber(state.cruiseHz) or 60, HZ_MIN, HZ_MAX)
		cc.learnedBaseMass = nil
		cc.BASE_MASS = 100
		cc.massMultiplier = 1
		if cc.customBox then cc.customBox.Text = tostring(cc.targetSpeed) end
		for _, updater in ipairs(cc.sliders) do updater() end
		updateCruiseToggleVisual()
		updateAutoCancelVisual()
		updateCruisePresetsVisual()
		updateThrottleReadout(0)
	end
end)()
-- ========= NO COLLISION =========
makeSection("NO COLLISION", "vehicle")
makeToggle("Disable World Collision", state.noCollision, function(s)
	state.noCollision = s
	if s then
		applyNoCollision()
		local count = 0
		for _ in pairs(modifiedParts) do count = count + 1 end
		notify(string.format("No Collision ON (%d parts)", count), "success")
	else
		removeNoCollision()
		notify("No Collision OFF - parts restored", "warning")
	end
end, "vehicle", nil, "noCollision")

makeToggle("NoCollision Only In AutoPlay", state.noCollisionAutoOnly, function(s)
	state.noCollisionAutoOnly = s
	if s then
		notify("NoCollision -> Active only with AutoPlay", "success")
		if not state.autoPlay and state.noCollision then
			pcall(removeNoCollision)
		end
	else
		notify("NoCollision -> Always active (requires main toggle)", "warning")
	end
end, "vehicle", nil, "noCollisionAutoOnly")

makeToggle("NoCollision Only On VehicleSeat", state.noCollisionDriverOnly, function(s)
	state.noCollisionDriverOnly = s
	if s then
		notify("NoCollision -> Active only when seated in VehicleSeat (Driver)", "success")
		if state.noCollision and not isOnDriverVehicleSeat() then
			pcall(removeNoCollision)
		end
	else
		notify("NoCollision -> Active in any state (requires main toggle)", "warning")
	end
end, "vehicle", nil, "noCollisionDriverOnly")

-- ========= CONTROLS =========
makeSection("KEYBINDS", "settings")
makeKeybindPicker("Hide UI", "hideUIKey", updateKeybindSubtitle, "settings")
makeKeybindPicker("Auto", "autoKey", updateKeybindSubtitle, "settings")
makeKeybindPicker("Player List", "playerListKey", updateKeybindSubtitle, "settings")
makeKeybindPicker("Cam", "camKey", updateKeybindSubtitle, "settings")
makeKeybindPicker("Fly", "flyKey", updateKeybindSubtitle, "settings")
makeKeybindPicker("Fly Up", "flyUpKey", updateFlyUpDownToggleLabel, "settings")
makeKeybindPicker("Fly Down", "flyDownKey", updateFlyUpDownToggleLabel, "settings")
makeKeybindPicker("Cruise Control", "cruiseKey", nil, "settings")
makeKeybindPicker("Cruise Speed +", "cruiseIncKey", nil, "settings")
makeKeybindPicker("Cruise Speed -", "cruiseDecKey", nil, "settings")

makeSection("CONTROLS", "settings")
local rgbBorderButton
rgbBorderButton = makeButton("RGB Borders: ON", COLORS.accent, function()
	state.rgbBorderEnabled = not state.rgbBorderEnabled
	mainStroke.Transparency = state.rgbBorderEnabled and 0.08 or 1
	edgeGlow.Transparency = state.rgbBorderEnabled and 0.82 or 1
	rgbBorderButton.Text = state.rgbBorderEnabled and "RGB Borders: ON" or "RGB Borders: OFF"
	rgbBorderButton.BackgroundColor3 = state.rgbBorderEnabled and COLORS.accent or COLORS.card
	scheduleConfigSave()
	notify("RGB Borders " .. (state.rgbBorderEnabled and "ON" or "OFF"),
		state.rgbBorderEnabled and "success" or "warning")
end, "settings")
rgbBorderButton.Text = state.rgbBorderEnabled and "RGB Borders: ON" or "RGB Borders: OFF"
rgbBorderButton.BackgroundColor3 = state.rgbBorderEnabled and COLORS.accent or COLORS.card
mainStroke.Transparency = state.rgbBorderEnabled and 0.08 or 1
edgeGlow.Transparency = state.rgbBorderEnabled and 0.82 or 1

makeButton("DESTROY MENU", COLORS.danger, function()
	setMenuVisible(false)
	local rateFn = getgenv().ShowOverloadRating
	if rateFn then
		rateFn(nil, function() destroyMenu() end)
	else
		destroyMenu()
	end
end, "settings")

local resetConfigButton
local resetFeedbackGeneration = 0
resetConfigButton = makeButton("Reset Config", COLORS.card, function()
	if cancelActiveKeybindCapture then cancelActiveKeybindCapture() end

	configSaveGeneration = configSaveGeneration + 1
	if type(isfile) == "function" and type(delfile) == "function" then
		local existsOk, exists = pcall(isfile, CONFIG_FILE)
		if existsOk and exists then pcall(delfile, CONFIG_FILE) end
	end

	for key, value in pairs(STATE_CONFIG_DEFAULTS) do
		state[key] = value
	end
	for key, value in pairs(TrainAPI.DEFAULTS) do
		TrainAPI.CFG[key] = value
	end
	TrainAPI.setCloneEnabled(TrainAPI.DEFAULTS.CLONE_AXLE)
	TrainAPI.setStabilizerEnabled(true)

	for _, refresh in ipairs(toggleRefreshers) do refresh() end
	for _, refresh in ipairs(sliderRefreshers) do refresh() end
	for _, refresh in ipairs(keybindRefreshers) do refresh() end
	if resetCruiseVisuals then
		resetCruiseVisuals()
	end
	updateKeybindSubtitle()
	updateFlyUpDownToggleLabel()
	updateFovCircle()

	if setPlayerListVis then setPlayerListVis(state.playerList, true) end
	if playerListGui then
		playerListGui.Visible = state.playerList
		if state.playerList then updatePlayerList() end
	end
	if setCameraToTargetVis then setCameraToTargetVis(state.cameraToTarget, true) end
	if setTrainFlyVis then setTrainFlyVis(false, true) end
	if not state.cameraToTarget then
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then camera.CameraSubject = humanoid; camera.CameraType = Enum.CameraType.Custom end
	end
	local shouldApplyNoCollision = state.noCollision
	if state.noCollisionAutoOnly then
		shouldApplyNoCollision = shouldApplyNoCollision and state.autoPlay
	end
	if state.noCollisionDriverOnly then
		shouldApplyNoCollision = shouldApplyNoCollision and isOnDriverVehicleSeat()
	end
	if shouldApplyNoCollision then
		applyNoCollision()
	else
		removeNoCollision()
	end
	if rgbBorderButton then
		rgbBorderButton.Text = state.rgbBorderEnabled and "RGB Borders: ON" or "RGB Borders: OFF"
		rgbBorderButton.BackgroundColor3 = state.rgbBorderEnabled and COLORS.accent or COLORS.card
		mainStroke.Transparency = state.rgbBorderEnabled and 0.08 or 1
		edgeGlow.Transparency = state.rgbBorderEnabled and 0.82 or 1
	end
	TrainAPI.refreshStabilizer()
	saveConfig()

	resetFeedbackGeneration = resetFeedbackGeneration + 1
	local generation = resetFeedbackGeneration
	resetConfigButton.Text = "Config Reset!"
	task.delay(2, function()
		if generation == resetFeedbackGeneration and resetConfigButton.Parent then
			resetConfigButton.Text = "Reset Config"
		end
	end)
end, "settings")

searchInput:GetPropertyChangedSignal("Text"):Connect(function() switchTab(activeTab) end)
minBtn.Activated:Connect(function() setMenuVisible(false) end)
closeBtn.Activated:Connect(function()
	setMenuVisible(false)
	local tween = menuTween
	if tween then tween.Completed:Wait() end
	if not menuOpen then
		local rateFn = getgenv().ShowOverloadRating
		if rateFn then
			rateFn(nil, function() destroyMenu() end)
		else
			destroyMenu()
		end
	end
end)

updateFovCircle()
track(camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateFovCircle))
track(camera:GetPropertyChangedSignal("FieldOfView"):Connect(updateFovCircle))

switchTab("combat")
setMenuVisible(true)
-- Silent mode - no print output
