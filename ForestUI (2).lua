--[[
╔════════════════════════════════════════════════════════════════════╗
║  🌲 ForestUI v1.0 — مكتبة واجهة "الغابة" لـ Roblox Luau (Executor)  ║
╚════════════════════════════════════════════════════════════════════╝

الاستخدام السريع:
	local ForestUI = loadstring(readfile("ForestUI.lua"))()
	local Window = ForestUI:CreateWindow({ Title = "Forest Hub", SubTitle = "v1.0", Icon = "tree-pine" })
	local Tab = Window:CreateTab({ Name = "Main", Icon = "house", Badge = "New" })
	Tab:CreateButton({ Title = "Hello", Callback = function() print("hi") end })

فهرس الأنظمة الثلاثين (البحث عن [رقم]):
 [1] CreateWindow        [2] Tabs + Lucide        [3] Sections         [4] Button        [5] Toggle
 [6] Slider              [7] Label                [8] Notifications    [9] TextBox       [10] Dropdown
 [11] MultiDropdown      [12] ColorPicker         [13] Keybind         [14] Paragraph    [15] Divider
 [16] StatsCard          [17] ProgressBar         [18] ButtonRow       [19] SearchBar    [20] Config Save/Load
 [21] Reset Config       [22] Badge/Tag           [23] Dialog          [24] Tooltip      [25] Theme Switcher
 [26] Maid (Connections) [27] Anti-Duplicate      [28] Smooth Drag     [29] Responsive   [30] Clean API
 [31] Intro (CreateIntro / CreateWindow{Intro = {...}})

التأثيرات (Effects) E1..E25   |   الأنيميشن (Animations) A1..A25
]]

local ForestUI = {}
ForestUI.__index = ForestUI
ForestUI.Version = "1.0.0"

------------------------------------------------------------------------
-- الخدمات والأدوات المساعدة
------------------------------------------------------------------------
local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService      = game:GetService("HttpService")
local TextService      = game:GetService("TextService")
local RunService       = game:GetService("RunService")

local ENV = (function()
	local ok, e = pcall(function() return getgenv() end)
	return (ok and type(e) == "table") and e or _G
end)()

local EASE = Enum.EasingStyle
local DIR_IN, DIR_OUT, DIR_INOUT = Enum.EasingDirection.In, Enum.EasingDirection.Out, Enum.EasingDirection.InOut
local F = { Regular = Enum.Font.Gotham, Medium = Enum.Font.GothamMedium, Bold = Enum.Font.GothamBold }
local LEFT, RIGHT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

local function create(class, props, children)
	local inst = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v else inst[k] = v end
	end
	for _, c in ipairs(children or {}) do c.Parent = inst end
	if parent then inst.Parent = parent end
	return inst
end

local function corner(inst, r)
	return create("UICorner", { CornerRadius = UDim.new(0, r or 8), Parent = inst })
end

local function tween(obj, props, t, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t or .25, style or EASE.Quint, dir or DIR_OUT), props)
	tw:Play()
	return tw
end

local function safe(cb, ...)
	if type(cb) == "function" then
		local ok, err = pcall(cb, ...)
		if not ok then warn("[ForestUI] " .. tostring(err)) end
	end
end

local function copy(v)
	if type(v) ~= "table" then return v end
	local o = {}
	for k, x in pairs(v) do o[k] = copy(x) end
	return o
end

local function round(n, inc)
	inc = (inc and inc > 0) and inc or 1
	local r = math.floor(n / inc + 0.5) * inc
	local dec = #(tostring(inc):match("%.(%d+)") or "")
	return tonumber(string.format("%." .. dec .. "f", r))
end

local function alive(o) return o ~= nil and o.Parent ~= nil end

local function getScale(obj)
	local p = obj
	while p and p ~= game do
		local s = p:FindFirstChildOfClass("UIScale")
		if s then return s.Scale end
		p = p.Parent
	end
	return 1
end

-- موضع المؤشر (ماوس / لمس) بإحداثيات الشاشة الخام (يتوافق مع IgnoreGuiInset = true)
local function pointer(input)
	if input.UserInputType == Enum.UserInputType.Touch then
		return Vector2.new(input.Position.X, input.Position.Y)
	end
	return UserInputService:GetMouseLocation()
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
end

-- حلقة تتوقف تلقائياً عند تدمير العنصر. يجب أن تحتوي fn على task.wait
local function loopWhile(obj, fn)
	local state = { on = true }
	task.spawn(function()
		while state.on and obj.Parent do
			if not pcall(fn) then break end
		end
	end)
	return function() state.on = false end
end

local function viewport(gui)
	local s = gui.AbsoluteSize
	if s.X < 50 then
		local cam = workspace.CurrentCamera
		if cam then s = cam.ViewportSize end
	end
	return s
end

------------------------------------------------------------------------
-- تحميل الأيقونات IconsV2 (Lucide) مع حماية pcall
------------------------------------------------------------------------
local IconsV2
local IconCache = {}

function ForestUI:LoadIcons()
	if IconsV2 ~= nil then return IconsV2 or nil end
	IconsV2 = false
	pcall(function()
		local src
		local ok = pcall(function()
			src = game:HttpGetAsync("https://raw.githubusercontent.com/Footagesus/Icons/main/Main-v2.lua")
		end)
		if not ok or not src then pcall(function() src = game:HttpGet("https://raw.githubusercontent.com/Footagesus/Icons/main/Main-v2.lua") end) end
		local lib = loadstring(src)()
		if lib and lib.SetIconsType then pcall(lib.SetIconsType, "lucide") end
		IconsV2 = lib or false
	end)
	return IconsV2 or nil
end

local function resolveIcon(name)
	if name == nil or name == "" then return nil end
	if typeof(name) == "number" then return { Image = "rbxassetid://" .. name } end
	if typeof(name) ~= "string" then return nil end
	if name:match("^rbxasset") or name:match("^http") then return { Image = name } end
	if IconCache[name] ~= nil then return IconCache[name] or nil end
	local res
	if IconsV2 then
		local ok, r = pcall(function() return IconsV2.GetIcon(name) end)
		if ok and r then
			if typeof(r) == "string" then
				res = { Image = r }
			elseif typeof(r) == "table" then
				local img = r.Image or r[1]
				if typeof(img) == "string" then
					res = { Image = img, RectSize = r.ImageRectSize or r.RectSize, RectOffset = r.ImageRectPosition or r.ImageRectOffset or r.RectOffset }
				end
			end
		end
	end
	IconCache[name] = res or false
	return res
end

-- يضبط الأيقونة؛ عند الفشل يعرض حرفاً بديلاً بدل الانهيار
local function applyIcon(img, name, fallback)
	local data = resolveIcon(name)
	local fb = img:FindFirstChild("Fallback")
	if data then
		img.Image = data.Image
		if typeof(data.RectSize) == "Vector2" then img.ImageRectSize = data.RectSize end
		if typeof(data.RectOffset) == "Vector2" then img.ImageRectOffset = data.RectOffset end
		if fb then fb.Visible = false end
		return true
	end
	img.Image = ""
	if not fb then
		fb = create("TextLabel", { Name = "Fallback", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = F.Bold, TextScaled = true, Parent = img })
		img:GetPropertyChangedSignal("ImageColor3"):Connect(function() fb.TextColor3 = img.ImageColor3 end)
	end
	fb.Text = fallback or "•"
	fb.TextColor3 = img.ImageColor3
	fb.Visible = true
	return false
end

------------------------------------------------------------------------
-- [26] Maid: إدارة الاتصالات لمنع تسريب الذاكرة
-- مثال: local m = Maid.new(); m:Add(signal:Connect(fn)); m:Clean()
------------------------------------------------------------------------
local Maid = {}
Maid.__index = Maid
function Maid.new() return setmetatable({ _t = {} }, Maid) end
function Maid:Add(x) self._t[#self._t + 1] = x return x end
function Maid:Clean()
	local list = self._t
	self._t = {}
	for _, t in ipairs(list) do
		local ty = typeof(t)
		if ty == "RBXScriptConnection" then t:Disconnect()
		elseif ty == "Instance" then t:Destroy()
		elseif ty == "function" then pcall(t)
		elseif ty == "table" and t.Clean then t:Clean() end
	end
end
ForestUI.Maid = Maid

------------------------------------------------------------------------
-- [25] الثيمات: Dark Forest / Emerald Night / Moss Wood
------------------------------------------------------------------------
ForestUI.Themes = {
	["Dark Forest"] = {
		Background = Color3.fromRGB(13, 24, 17), Surface = Color3.fromRGB(20, 37, 26), Surface2 = Color3.fromRGB(28, 50, 36),
		Accent = Color3.fromRGB(80, 184, 116), AccentDark = Color3.fromRGB(42, 112, 72),
		Text = Color3.fromRGB(228, 242, 230), SubText = Color3.fromRGB(150, 178, 158), Stroke = Color3.fromRGB(58, 94, 69),
		Sun = Color3.fromRGB(255, 214, 120), Wood = Color3.fromRGB(70, 50, 34),
		Success = Color3.fromRGB(90, 200, 120), Warning = Color3.fromRGB(240, 190, 80), Danger = Color3.fromRGB(214, 86, 76),
	},
	["Emerald Night"] = {
		Background = Color3.fromRGB(6, 20, 22), Surface = Color3.fromRGB(10, 33, 35), Surface2 = Color3.fromRGB(16, 52, 52),
		Accent = Color3.fromRGB(46, 224, 150), AccentDark = Color3.fromRGB(20, 140, 95),
		Text = Color3.fromRGB(220, 255, 240), SubText = Color3.fromRGB(130, 184, 168), Stroke = Color3.fromRGB(30, 92, 82),
		Sun = Color3.fromRGB(200, 255, 190), Wood = Color3.fromRGB(26, 56, 50),
		Success = Color3.fromRGB(80, 230, 150), Warning = Color3.fromRGB(235, 200, 90), Danger = Color3.fromRGB(230, 90, 100),
	},
	["Moss Wood"] = {
		Background = Color3.fromRGB(26, 23, 15), Surface = Color3.fromRGB(41, 37, 25), Surface2 = Color3.fromRGB(58, 52, 35),
		Accent = Color3.fromRGB(154, 192, 84), AccentDark = Color3.fromRGB(98, 132, 52),
		Text = Color3.fromRGB(242, 234, 208), SubText = Color3.fromRGB(178, 168, 132), Stroke = Color3.fromRGB(104, 88, 58),
		Sun = Color3.fromRGB(255, 200, 110), Wood = Color3.fromRGB(96, 66, 40),
		Success = Color3.fromRGB(130, 200, 90), Warning = Color3.fromRGB(240, 180, 70), Danger = Color3.fromRGB(210, 90, 70),
	},
}
ForestUI.ThemeOrder = { "Dark Forest", "Emerald Night", "Moss Wood" }

-- مثال: ForestUI:CreateTheme("My Theme", { Accent = Color3.fromRGB(255,0,0) })  -- المفاتيح الناقصة تؤخذ من Dark Forest
function ForestUI:CreateTheme(name, tbl)
	for k, v in pairs(ForestUI.Themes["Dark Forest"]) do if tbl[k] == nil then tbl[k] = v end end
	if not ForestUI.Themes[name] then table.insert(ForestUI.ThemeOrder, name) end
	ForestUI.Themes[name] = tbl
end

------------------------------------------------------------------------
-- 25 أنيميشن (Animations) — ForestUI.Animations
-- مثال: ForestUI.Animations.SlideInRight(frame, 40)
------------------------------------------------------------------------
local Animations = {}
ForestUI.Animations = Animations

local TRANS = {
	Frame = { "BackgroundTransparency" }, TextLabel = { "BackgroundTransparency", "TextTransparency" },
	TextButton = { "BackgroundTransparency", "TextTransparency" }, TextBox = { "BackgroundTransparency", "TextTransparency" },
	ImageLabel = { "BackgroundTransparency", "ImageTransparency" }, ImageButton = { "BackgroundTransparency", "ImageTransparency" },
	ScrollingFrame = { "BackgroundTransparency" }, UIStroke = { "Transparency" }, CanvasGroup = { "GroupTransparency", "BackgroundTransparency" },
}
local ORIG = setmetatable({}, { __mode = "k" })

local function fadeTree(obj, to, t)
	local list = { obj }
	for _, d in ipairs(obj:GetDescendants()) do list[#list + 1] = d end
	for _, o in ipairs(list) do
		local props = TRANS[o.ClassName]
		if props then
			local goal = {}
			if to == nil then
				local saved = ORIG[o]
				if saved then for p, v in pairs(saved) do goal[p] = v end ORIG[o] = nil end
			else
				ORIG[o] = ORIG[o] or {}
				for _, p in ipairs(props) do
					if ORIG[o][p] == nil then ORIG[o][p] = o[p] end
					goal[p] = to
				end
			end
			if next(goal) then tween(o, goal, t, EASE.Quad) end
		end
	end
end

function Animations.FadeIn(obj, t) fadeTree(obj, nil, t or .3) end                       -- A1
function Animations.FadeOut(obj, t) fadeTree(obj, 1, t or .3) end                        -- A2
function Animations.SlideInRight(obj, d, t)                                              -- A3
	local p = obj.Position
	obj.Position = p + UDim2.fromOffset(d or 40, 0)
	return tween(obj, { Position = p }, t or .35)
end
function Animations.SlideOutRight(obj, d, t)                                             -- A4
	return tween(obj, { Position = obj.Position + UDim2.fromOffset(d or 40, 0) }, t or .3, EASE.Quint, DIR_IN)
end
function Animations.SlideInLeft(obj, d, t)                                               -- A5
	local p = obj.Position
	obj.Position = p - UDim2.fromOffset(d or 40, 0)
	return tween(obj, { Position = p }, t or .35)
end
function Animations.SlideInUp(obj, d, t)                                                 -- A6
	local p = obj.Position
	obj.Position = p + UDim2.fromOffset(0, d or 30)
	return tween(obj, { Position = p }, t or .35)
end
function Animations.SlideInDown(obj, d, t)                                               -- A7
	local p = obj.Position
	obj.Position = p - UDim2.fromOffset(0, d or 30)
	return tween(obj, { Position = p }, t or .35)
end
function Animations.Bounce(obj, h)                                                       -- A8
	local p = obj.Position
	obj.Position = p - UDim2.fromOffset(0, h or 10)
	return tween(obj, { Position = p }, .6, EASE.Bounce)
end
function Animations.Expand(obj, t)                                                       -- A9
	local s = obj.Size
	obj.Size = UDim2.new(s.X.Scale, 0, s.Y.Scale, 0)
	return tween(obj, { Size = s }, t or .4, EASE.Back)
end
function Animations.Shrink(obj, t)                                                       -- A10
	return tween(obj, { Size = UDim2.new(obj.Size.X.Scale, 0, obj.Size.Y.Scale, 0) }, t or .3, EASE.Quint, DIR_IN)
end
function Animations.PopIn(obj, t)                                                        -- A11
	local sc = obj:FindFirstChildOfClass("UIScale") or create("UIScale", { Parent = obj })
	local base = obj:GetAttribute("BaseScale") or 1
	sc.Scale = base * .85
	obj.Visible = true
	return tween(sc, { Scale = base }, t or .3, EASE.Back)
end
function Animations.PopOut(obj, t, keepVisible)                                          -- A12
	local sc = obj:FindFirstChildOfClass("UIScale") or create("UIScale", { Parent = obj })
	local base = obj:GetAttribute("BaseScale") or 1
	local tw = tween(sc, { Scale = base * .85 }, t or .2, EASE.Quint, DIR_IN)
	tw.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed then
			if not keepVisible then obj.Visible = false end
			sc.Scale = base
		end
	end)
	return tw
end
function Animations.Spin(obj, t)                                                         -- A13 (tw:Cancel() للإيقاف)
	local tw = TweenService:Create(obj, TweenInfo.new(t or 2, EASE.Linear, DIR_INOUT, -1), { Rotation = obj.Rotation + 360 })
	tw:Play()
	return tw
end
function Animations.Pulse(obj, amount)                                                   -- A14
	local s, a = obj.Size, amount or 4
	tween(obj, { Size = s + UDim2.fromOffset(a, a) }, .12, EASE.Quad)
	task.delay(.12, function() if alive(obj) then tween(obj, { Size = s }, .25, EASE.Back) end end)
end
function Animations.Shake(obj, mag)                                                      -- A15
	local p, m = obj.Position, mag or 6
	task.spawn(function()
		for i = 1, 6 do
			if not alive(obj) then return end
			tween(obj, { Position = p + UDim2.fromOffset((i % 2 == 0 and 1 or -1) * m * (1 - i / 7), 0) }, .04)
			task.wait(.04)
		end
		if alive(obj) then tween(obj, { Position = p }, .05) end
	end)
end
function Animations.Wiggle(obj, deg)                                                     -- A16
	local d = deg or 6
	task.spawn(function()
		for i = 1, 4 do
			if not alive(obj) then return end
			tween(obj, { Rotation = (i % 2 == 0 and 1 or -1) * d }, .07)
			task.wait(.07)
		end
		if alive(obj) then tween(obj, { Rotation = 0 }, .1) end
	end)
end
function Animations.Float(obj, amp, t)                                                   -- A17 (يرجع دالة إيقاف)
	local p, a, d = obj.Position, amp or 4, t or 1.2
	return loopWhile(obj, function()
		tween(obj, { Position = p - UDim2.fromOffset(0, a) }, d, EASE.Sine, DIR_INOUT) task.wait(d)
		tween(obj, { Position = p + UDim2.fromOffset(0, a) }, d, EASE.Sine, DIR_INOUT) task.wait(d)
	end)
end
function Animations.Breathe(obj, prop, a, b, t)                                          -- A18 (يرجع دالة إيقاف)
	prop = prop or "BackgroundTransparency"
	local d = t or 1.5
	return loopWhile(obj, function()
		tween(obj, { [prop] = a or .2 }, d, EASE.Sine, DIR_INOUT) task.wait(d)
		tween(obj, { [prop] = b or .6 }, d, EASE.Sine, DIR_INOUT) task.wait(d)
	end)
end
function Animations.ColorFade(obj, prop, color, t)                                       -- A19
	return tween(obj, { [prop or "BackgroundColor3"] = color }, t or .3, EASE.Quad)
end
function Animations.SizeTo(obj, size, t) return tween(obj, { Size = size }, t or .3) end -- A20
function Animations.MoveTo(obj, pos, t) return tween(obj, { Position = pos }, t or .3) end -- A21
function Animations.TabSwitch(holder)                                                    -- A22
	holder.GroupTransparency = 1
	holder.Position = UDim2.fromOffset(0, 14)
	holder.Visible = true
	tween(holder, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }, .3)
end
function Animations.NotifyIn(card, dist)                                                 -- A23
	card.Position = UDim2.fromOffset(dist or 340, 0)
	return tween(card, { Position = UDim2.fromOffset(0, 0) }, .45, EASE.Back)
end
function Animations.NotifyOut(card, dist, cb)                                            -- A24
	local tw = tween(card, { Position = UDim2.fromOffset(dist or 340, 0) }, .3, EASE.Quint, DIR_IN)
	tw.Completed:Connect(function() if cb then cb() end end)
	return tw
end
function Animations.ProgressFill(fill, alpha, t)                                         -- A25
	return tween(fill, { Size = UDim2.new(math.clamp(alpha, 0, 1), 0, 1, 0) }, t or .4)
end

------------------------------------------------------------------------
-- 25 تأثير (Effects) — ForestUI.Effects
-- مثال: ForestUI.Effects.SoftGlow(frame, Color3.fromRGB(255,214,120))
------------------------------------------------------------------------
local Effects = {}
ForestUI.Effects = Effects

local WHITE = Color3.new(1, 1, 1)

function Effects.SoftGlow(obj, color, speed)                                             -- E1
	local s = create("UIStroke", { Name = "Glow", Color = color or Color3.fromRGB(255, 214, 120), Thickness = 2, Transparency = .6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = obj })
	local d = speed or 1.4
	local stop = loopWhile(s, function()
		tween(s, { Transparency = .2 }, d, EASE.Sine, DIR_INOUT) task.wait(d)
		tween(s, { Transparency = .75 }, d, EASE.Sine, DIR_INOUT) task.wait(d)
	end)
	return function() stop() s:Destroy() end
end

function Effects.SunRay(obj, color, period)                                              -- E2
	obj.ClipsDescendants = true
	local ray = create("Frame", { Name = "SunRay", BackgroundColor3 = color or Color3.fromRGB(255, 230, 160), BackgroundTransparency = .75, BorderSizePixel = 0, Size = UDim2.new(0, 46, 1.8, 0), Rotation = 20, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.new(-.2, 0, .5, 0), Parent = obj })
	create("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(.5, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = ray })
	local d = period or 3.5
	return loopWhile(ray, function()
		ray.Position = UDim2.new(-.2, 0, .5, 0)
		tween(ray, { Position = UDim2.new(1.2, 0, .5, 0) }, d, EASE.Sine, DIR_INOUT)
		task.wait(d + math.random(3, 7))
	end)
end

function Effects.LivingGradient(obj, colors, t)                                          -- E3
	local g = create("UIGradient", { Color = colors or ColorSequence.new(Color3.fromRGB(60, 140, 90), Color3.fromRGB(255, 214, 120)), Parent = obj })
	local tw = TweenService:Create(g, TweenInfo.new(t or 6, EASE.Linear, DIR_INOUT, -1), { Rotation = 360 })
	tw:Play()
	return function() tw:Cancel() g:Destroy() end
end

function Effects.Ripple(obj, pos, color)                                                 -- E4
	local sc = getScale(obj)
	local rel = (pos - obj.AbsolutePosition) / sc
	local r = create("Frame", { BackgroundColor3 = color or WHITE, BackgroundTransparency = .78, BorderSizePixel = 0, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromOffset(rel.X, rel.Y), Size = UDim2.fromOffset(0, 0), Parent = obj })
	corner(r, 999)
	local big = math.max(obj.AbsoluteSize.X, obj.AbsoluteSize.Y) / sc * 2.2
	tween(r, { Size = UDim2.fromOffset(big, big), BackgroundTransparency = 1 }, .6)
	task.delay(.65, function() r:Destroy() end)
end

function Effects.HoverBrighten(obj, amount)                                              -- E5
	local base
	obj.MouseEnter:Connect(function()
		base = obj.BackgroundColor3
		tween(obj, { BackgroundColor3 = base:Lerp(WHITE, amount or .06) }, .15)
	end)
	obj.MouseLeave:Connect(function()
		if base then tween(obj, { BackgroundColor3 = base }, .15) base = nil end
	end)
end

function Effects.HoverLift(obj, px)                                                      -- E6 (لعناصر خارج UIListLayout)
	local p = obj.Position
	obj.MouseEnter:Connect(function() tween(obj, { Position = p - UDim2.fromOffset(0, px or 2) }, .15) end)
	obj.MouseLeave:Connect(function() tween(obj, { Position = p }, .15) end)
end

function Effects.PressDarken(obj, amount)                                                -- E7
	local base
	obj.MouseButton1Down:Connect(function() base = obj.BackgroundColor3 tween(obj, { BackgroundColor3 = base:Lerp(Color3.new(0, 0, 0), amount or .2) }, .08) end)
	obj.MouseButton1Up:Connect(function() if base then tween(obj, { BackgroundColor3 = base }, .15) base = nil end end)
end

function Effects.DropShadow(obj, size, transp)                                           -- E8
	return create("ImageLabel", { Name = "Shadow", BackgroundTransparency = 1, Image = "rbxassetid://6014261993", ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = transp or .5, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(49, 49, 450, 450), AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.new(1, size or 40, 1, size or 40), ZIndex = 0, Parent = obj })
end

function Effects.BorderPulse(stroke, from, to, t)                                        -- E9
	local d = t or 1.2
	return loopWhile(stroke, function()
		tween(stroke, { Thickness = to or 2 }, d, EASE.Sine, DIR_INOUT) task.wait(d)
		tween(stroke, { Thickness = from or 1 }, d, EASE.Sine, DIR_INOUT) task.wait(d)
	end)
end

function Effects.ShineSweep(obj, color)                                                  -- E10
	obj.ClipsDescendants = true
	local s = create("Frame", { BackgroundColor3 = color or WHITE, BackgroundTransparency = .8, BorderSizePixel = 0, Size = UDim2.new(0, 30, 1.8, 0), Rotation = 15, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.new(-.15, 0, .5, 0), Parent = obj })
	create("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(.5, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = s })
	tween(s, { Position = UDim2.new(1.15, 0, .5, 0) }, .6, EASE.Sine, DIR_INOUT)
	task.delay(.7, function() s:Destroy() end)
end

function Effects.Fireflies(parent, count, color)                                         -- E11
	local stops = {}
	for _ = 1, (count or 6) do
		local f = create("Frame", { BackgroundColor3 = color or Color3.fromRGB(255, 214, 120), BackgroundTransparency = 1, Size = UDim2.fromOffset(3, 3), Position = UDim2.fromScale(math.random(), math.random()), BorderSizePixel = 0, Parent = parent })
		corner(f, 2)
		stops[#stops + 1] = loopWhile(f, function()
			local d = math.random(30, 60) / 10
			tween(f, { Position = UDim2.fromScale(math.random(), math.random()), BackgroundTransparency = math.random(35, 85) / 100 }, d, EASE.Sine, DIR_INOUT)
			task.wait(d)
		end)
	end
	return function() for _, s in ipairs(stops) do s() end end
end

function Effects.FallingLeaves(parent, count, color)                                     -- E12
	local stops = {}
	for _ = 1, (count or 3) do
		local leaf = create("Frame", { BackgroundColor3 = color or Color3.fromRGB(110, 170, 80), BackgroundTransparency = .65, Size = UDim2.fromOffset(7, 4), Rotation = math.random(0, 180), BorderSizePixel = 0, Position = UDim2.fromScale(math.random(), -.1), Parent = parent })
		corner(leaf, 3)
		stops[#stops + 1] = loopWhile(leaf, function()
			local d = math.random(70, 120) / 10
			leaf.Position = UDim2.fromScale(math.random(), -.08)
			tween(leaf, { Position = UDim2.fromScale(math.random(), 1.08), Rotation = leaf.Rotation + math.random(120, 360) }, d, EASE.Sine, DIR_INOUT)
			task.wait(d + math.random() * 3)
		end)
	end
	return function() for _, s in ipairs(stops) do s() end end
end

function Effects.Vignette(parent, color)                                                 -- E13
	local function edge(rot, pos, anchor)
		local f = create("Frame", { BackgroundColor3 = color or Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 40), Position = pos, AnchorPoint = anchor, ZIndex = 2, Parent = parent })
		create("UIGradient", { Rotation = rot, Transparency = NumberSequence.new(.55, 1), Parent = f })
		return f
	end
	return edge(90, UDim2.fromScale(0, 0), Vector2.new(0, 0)), edge(270, UDim2.fromScale(0, 1), Vector2.new(0, 1))
end

function Effects.GlassTint(obj, transp, tint)                                            -- E14
	obj.BackgroundTransparency = transp or .25
	return create("UIGradient", { Color = ColorSequence.new(WHITE, tint or Color3.fromRGB(190, 220, 195)), Transparency = NumberSequence.new(.9, .75), Rotation = 90, Parent = obj })
end

function Effects.TextGlow(label, color, thick)                                           -- E15
	return create("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Color = color or Color3.fromRGB(255, 214, 120), Thickness = thick or 1, Transparency = .65, Parent = label })
end

function Effects.InnerLight(obj, color, height)                                          -- E16
	local f = create("Frame", { BackgroundColor3 = color or Color3.fromRGB(255, 230, 160), BackgroundTransparency = .9, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, height or 90), ZIndex = 1, Parent = obj })
	create("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 1), Parent = f })
	corner(f, 12)
	return f
end

function Effects.EdgeFade(parent, color, size)                                           -- E17
	local out = {}
	for i = 1, 2 do
		local f = create("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, size or 14), Position = UDim2.fromScale(0, i == 1 and 0 or 1), AnchorPoint = Vector2.new(0, i == 1 and 0 or 1), ZIndex = 5, Parent = parent })
		create("UIGradient", { Rotation = i == 1 and 90 or 270, Transparency = NumberSequence.new(0, 1), Parent = f })
		out[i] = f
	end
	return out
end

function Effects.FocusRing(box, stroke, focusColor, idleColor)                           -- E18
	box.Focused:Connect(function() tween(stroke, { Color = focusColor, Thickness = 1.6, Transparency = 0 }, .15) end)
	box.FocusLost:Connect(function() tween(stroke, { Color = idleColor, Thickness = 1, Transparency = .5 }, .2) end)
end

function Effects.SelectionHighlight(obj, color)                                          -- E19
	local bar = create("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.new(0, 3, 0, 0), AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 2, .5, 0), Parent = obj })
	corner(bar, 2)
	return function(on) tween(bar, { Size = UDim2.new(0, 3, 0, on and 18 or 0) }, .25, EASE.Back) end, bar
end

function Effects.BadgeGlow(badge, color)                                                 -- E20
	return Effects.SoftGlow(badge, color or Color3.fromRGB(255, 214, 120), .9)
end

function Effects.Aurora(obj, colors, t)                                                  -- E21
	local g = create("UIGradient", { Color = colors or ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 160, 90)), ColorSequenceKeypoint.new(.5, Color3.fromRGB(255, 214, 120)), ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 160, 90)) }), Offset = Vector2.new(-1, 0), Parent = obj })
	local d = t or 3
	return loopWhile(g, function()
		g.Offset = Vector2.new(-1, 0)
		tween(g, { Offset = Vector2.new(1, 0) }, d, EASE.Linear) task.wait(d)
	end)
end

function Effects.DewDrops(parent, count, color)                                          -- E22
	local stops = {}
	for _ = 1, (count or 5) do
		local d = create("Frame", { BackgroundColor3 = color or WHITE, BackgroundTransparency = 1, Size = UDim2.fromOffset(2, 2), BorderSizePixel = 0, Parent = parent })
		corner(d, 2)
		stops[#stops + 1] = loopWhile(d, function()
			d.Position = UDim2.fromScale(math.random(), math.random())
			tween(d, { BackgroundTransparency = .3 }, .8, EASE.Sine) task.wait(.9)
			tween(d, { BackgroundTransparency = 1 }, .8, EASE.Sine) task.wait(.8 + math.random() * 3)
		end)
	end
	return function() for _, s in ipairs(stops) do s() end end
end

function Effects.WoodGrain(obj, color)                                                   -- E23
	local holder = create("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, Parent = obj })
	for i = 1, 6 do
		create("Frame", { BackgroundColor3 = color or Color3.fromRGB(120, 85, 55), BackgroundTransparency = .85, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, i / 7, 0), Parent = holder })
	end
	return holder
end

function Effects.StrokeGradient(stroke, colors, t)                                       -- E24
	local g = create("UIGradient", { Color = colors or ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 184, 116)), ColorSequenceKeypoint.new(.5, Color3.fromRGB(255, 214, 120)), ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 184, 116)) }), Parent = stroke })
	local tw = TweenService:Create(g, TweenInfo.new(t or 6, EASE.Linear, DIR_INOUT, -1), { Rotation = 360 })
	tw:Play()
	return function() tw:Cancel() g:Destroy() end
end

function Effects.Spotlight(obj, color)                                                   -- E25
	obj.ClipsDescendants = true
	local s = create("Frame", { BackgroundColor3 = color or Color3.fromRGB(255, 230, 160), BackgroundTransparency = 1, AnchorPoint = Vector2.new(.5, .5), Size = UDim2.fromOffset(90, 90), BorderSizePixel = 0, Parent = obj })
	corner(s, 999)
	obj.MouseMoved:Connect(function()
		local rel = (UserInputService:GetMouseLocation() - obj.AbsolutePosition) / getScale(obj)
		s.Position = UDim2.fromOffset(rel.X, rel.Y)
		s.BackgroundTransparency = .93
	end)
	obj.MouseLeave:Connect(function() tween(s, { BackgroundTransparency = 1 }, .2) end)
	return s
end

------------------------------------------------------------------------
-- أدوات سحب مشتركة
------------------------------------------------------------------------
-- يتتبع السحب داخل عنصر (Slider / ColorPicker / إشعار). onMove(pointerVector)
local function trackDrag(maid, frame, onMove, onEnd, onStart)
	local dragging = false
	maid:Add(frame.InputBegan:Connect(function(input)
		if isPress(input) then
			dragging = true
			safe(onStart or onMove, pointer(input))
			local c
			c = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					c:Disconnect()
					if onEnd then safe(onEnd) end
				end
			end)
		end
	end))
	maid:Add(UserInputService.InputChanged:Connect(function(input)
		if dragging and isMove(input) then safe(onMove, pointer(input)) end
	end))
end

-- [28] سحب دقيق 100%: يتتبع إصبعاً واحداً فقط ويستخدم إحداثيات حقيقية (Offset) بدون قفزات
-- opts: { Threshold = 6 (للنقر فقط), Clamp = true }
local function setPos(target, gui, center)
	local o = gui.AbsolutePosition
	target.Position = UDim2.fromOffset(math.floor(center.X - o.X + .5), math.floor(center.Y - o.Y + .5))
end

local function makeDraggable(maid, handle, target, gui, onClick, dopts)
	dopts = dopts or {}
	local threshold = onClick and (dopts.Threshold or 6) or 0
	local dragging, moved, dragInput = false, false, nil
	local startPtr, startCenter = Vector2.zero, Vector2.zero
	maid:Add(handle.InputBegan:Connect(function(input)
		if dragging or not isPress(input) then return end
		dragging, moved, dragInput = true, false, input
		startPtr = pointer(input)
		startCenter = target.AbsolutePosition + target.AbsoluteSize / 2
		local c
		c = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				c:Disconnect()
				if dragInput == input then
					dragging, dragInput = false, nil
					if not moved and onClick then safe(onClick) end
				end
			end
		end)
	end))
	maid:Add(UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		-- الإصبع نفسه فقط؛ الماوس يُقبل كحركة عامة
		local okInput = (input == dragInput) or (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)
		if not okInput then return end
		local d = pointer(input) - startPtr
		if not moved and d.Magnitude > threshold then moved = true end
		if moved then
			local vp, half = viewport(gui), target.AbsoluteSize / 2
			local c = startCenter + d
			c = Vector2.new(math.clamp(c.X, half.X, math.max(half.X, vp.X - half.X)), math.clamp(c.Y, half.Y, math.max(half.Y, vp.Y - half.Y)))
			setPos(target, gui, c)
		end
	end))
end

local function getGuiParent()
	local ok, ui = pcall(function() return gethui and gethui() end)
	if ok and ui then return ui end
	local ok2, cg = pcall(function()
		local c = game:GetService("CoreGui")
		local t = Instance.new("Folder")
		t.Parent = c
		t:Destroy()
		return c
	end)
	if ok2 and cg then return cg end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

------------------------------------------------------------------------
-- [20] تشفير/فك تشفير القيم للحفظ
------------------------------------------------------------------------
local function encodeValue(v)
	local t = typeof(v)
	if t == "Color3" then return { __t = "Color3", r = v.R, g = v.G, b = v.B }
	elseif t == "EnumItem" then return { __t = "Enum", e = (tostring(v.EnumType):gsub("^Enum%.", "")), n = v.Name }
	elseif t == "table" then
		local o = {}
		for k, x in pairs(v) do o[k] = encodeValue(x) end
		return o
	end
	return v
end

local function decodeValue(v)
	if type(v) == "table" then
		if v.__t == "Color3" then return Color3.new(v.r, v.g, v.b) end
		if v.__t == "Enum" then
			local ok, res = pcall(function() return Enum[v.e][v.n] end)
			return ok and res or nil
		end
		local o = {}
		for k, x in pairs(v) do o[k] = decodeValue(x) end
		return o
	end
	return v
end

local HAS_FS = function()
	return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
end

------------------------------------------------------------------------
-- العناصر (Elements): مشتركة بين Tab و Section
------------------------------------------------------------------------
local Elements = {}
Elements.__index = Elements

local Window = {}
Window.__index = Window

local Tab = setmetatable({}, { __index = Elements })
Tab.__index = Tab
local Section = setmetatable({}, { __index = Elements })
Section.__index = Section

local BADGE_KEYS = { New = "Success", Beta = "Warning", Magic = "Sun", Hot = "Danger", Soon = "Wood" }

local function nextOrder(self)
	self._order = (self._order or 0) + 1
	return self._order
end

-- صف أساسي لأي عنصر
function Elements:_row(opts, height, class)
	local win = self._window
	if opts.Description and opts.Description ~= "" and height < 50 then height = 50 end
	local row = create(class or "Frame", { Name = tostring(opts.Title or opts.Name or "Element"), Size = UDim2.new(1, 0, 0, height), BorderSizePixel = 0, LayoutOrder = nextOrder(self), ClipsDescendants = true, Parent = self._parent })
	if class == "TextButton" then row.Text = "" row.AutoButtonColor = false end
	win:Themed(row, "BackgroundColor3", "Surface2")
	corner(row, 8)
	local st = create("UIStroke", { Thickness = 1, Transparency = .55, Parent = row })
	win:Themed(st, "Color", "Stroke")
	local m = Maid.new()
	win.Maid:Add(m)
	return row, m, st
end

function Elements:_title(row, opts, rightPad, headerH)
	local win = self._window
	local hasDesc = opts.Description ~= nil and opts.Description ~= ""
	local title = create("TextLabel", { Name = "Title", BackgroundTransparency = 1, Font = F.Medium, TextSize = 13, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Text = tostring(opts.Title or opts.Name or ""), Position = UDim2.new(0, 12, 0, hasDesc and 8 or 0), Size = UDim2.new(1, -(12 + rightPad), 0, hasDesc and 18 or headerH), Parent = row })
	win:Themed(title, "TextColor3", "Text")
	if hasDesc then
		local d = create("TextLabel", { Name = "Desc", BackgroundTransparency = 1, Font = F.Regular, TextSize = 11, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Text = tostring(opts.Description), Position = UDim2.new(0, 12, 0, 26), Size = UDim2.new(1, -(12 + rightPad), 0, 16), Parent = row })
		win:Themed(d, "TextColor3", "SubText")
	end
	return title
end

-- [30] إنهاء العنصر: واجهة موحدة + Tooltip + Badge + Flag
function Elements:_finish(ctl, row, titleLabel, opts, m)
	local win, tab = self._window, self._tab
	ctl.Frame = row
	ctl._maid = m
	ctl._searchTitle = string.lower(tostring(opts.Title or opts.Name or ""))
	ctl._userHidden, ctl._filtered = false, false

	function ctl:_applyVis() row.Visible = (not ctl._userHidden) and (not ctl._filtered) end
	function ctl:SetVisible(v) ctl._userHidden = not v ctl:_applyVis() end
	function ctl:GetVisible() return not ctl._userHidden end
	function ctl:SetTooltip(text)
		if ctl._tip then ctl._tip.SetText(text) else ctl._tip = win:CreateTooltip(row, text, m) end
	end
	function ctl:SetBadge(text)
		if ctl._badge then ctl._badge:Set(text) elseif titleLabel then ctl._badge = win:_attachBadge(row, titleLabel, text) end
	end
	function ctl:Destroy()
		m:Clean()
		if opts.Flag and win.Flags[opts.Flag] == ctl then win.Flags[opts.Flag] = nil end
		for i, it in ipairs(tab._items) do if it.Ctl == ctl then table.remove(tab._items, i) break end end
		row:Destroy()
	end
	if not ctl.SetValue and ctl.Set then ctl.SetValue = ctl.Set end
	if not ctl.GetValue and ctl.Get then ctl.GetValue = ctl.Get end

	if opts.Tooltip then ctl:SetTooltip(opts.Tooltip) end
	if opts.Badge then ctl:SetBadge(opts.Badge) end
	if titleLabel then
		titleLabel:GetPropertyChangedSignal("Text"):Connect(function() ctl._searchTitle = string.lower(titleLabel.Text) end)
	end
	if opts.Flag and ctl.Get then
		win.Flags[opts.Flag] = ctl
		ctl._default = copy(ctl:Get())
	end
	table.insert(tab._items, { Ctl = ctl })
	return ctl
end

-- [3] Section: مجموعة عناصر قابلة للطي
-- مثال: local S = Tab:CreateSection("Combat"); S:CreateToggle({ Title = "Auto" })
function Elements:CreateSection(opts)
	if type(opts) == "string" then opts = { Title = opts } end
	local win = self._window
	local frame = create("Frame", { Name = "Section", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder(self), Parent = self._parent })
	create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = frame })
	local header = create("TextButton", { Name = "Header", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 0, Parent = frame })
	local lbl = create("TextLabel", { BackgroundTransparency = 1, Font = F.Bold, TextSize = 11, TextXAlignment = LEFT, Text = string.upper(tostring(opts.Title or opts.Name or "Section")), Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(4, 0), Parent = header })
	win:Themed(lbl, "TextColor3", "Accent")
	local chev = create("TextLabel", { BackgroundTransparency = 1, Font = F.Bold, TextSize = 12, Text = "▾", AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -6, .5, 0), Size = UDim2.fromOffset(16, 16), Parent = header })
	win:Themed(chev, "TextColor3", "SubText")
	local line = create("Frame", { BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Parent = header })
	win:Themed(line, "BackgroundColor3", "Stroke")
	create("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = line })
	local content = create("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = frame })
	create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = content })
	local sec = setmetatable({ _window = win, _tab = self._tab, _parent = content, Frame = frame, Collapsed = false }, Section)
	function sec:SetCollapsed(c)
		sec.Collapsed = c
		content.Visible = not c
		tween(chev, { Rotation = c and -90 or 0 }, .2)
	end
	function sec:SetTitle(t) lbl.Text = string.upper(t) end
	function sec:Destroy() frame:Destroy() end
	header.MouseButton1Click:Connect(function() sec:SetCollapsed(not sec.Collapsed) end)
	if opts.Collapsed then sec:SetCollapsed(true) end
	return sec
end

-- [4] Button
-- مثال: Tab:CreateButton({ Title = "Teleport", Description = "Go to spawn", Callback = function() end })
function Elements:CreateButton(opts)
	if type(opts) == "string" then opts = { Title = opts } end
	local win = self._window
	local row, m = self:_row(opts, 36, "TextButton")
	local title = self:_title(row, opts, 36, row.Size.Y.Offset)
	local arrow = create("TextLabel", { BackgroundTransparency = 1, Font = F.Bold, TextSize = 18, Text = "›", AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -12, .5, 0), Size = UDim2.fromOffset(16, 20), Parent = row })
	win:Themed(arrow, "TextColor3", "Accent")
	Effects.HoverBrighten(row, .07)
	m:Add(row.InputBegan:Connect(function(input)
		if isPress(input) then
			Effects.Ripple(row, pointer(input), win.Theme.Accent)
			Effects.ShineSweep(row)
			tween(title, { TextSize = 12 }, .08)
			task.delay(.1, function() if alive(title) then tween(title, { TextSize = 13 }, .2, EASE.Back) end end)
			tween(arrow, { Position = UDim2.new(1, -6, .5, 0) }, .1)
			task.delay(.12, function() if alive(arrow) then tween(arrow, { Position = UDim2.new(1, -12, .5, 0) }, .25, EASE.Back) end end)
		end
	end))
	local ctl = { Type = "Button", Callback = opts.Callback }
	m:Add(row.MouseButton1Click:Connect(function() safe(ctl.Callback) end))
	function ctl:SetText(t) title.Text = t end
	function ctl:SetCallback(cb) ctl.Callback = cb end
	function ctl:Fire() safe(ctl.Callback) end
	return self:_finish(ctl, row, title, opts, m)
end

-- [5] Toggle
-- مثال: Tab:CreateToggle({ Title = "ESP", Default = false, Flag = "esp", Callback = function(on) end })
function Elements:CreateToggle(opts)
	local win = self._window
	local row, m = self:_row(opts, 38, "TextButton")
	local title = self:_title(row, opts, 62, row.Size.Y.Offset)
	local track = create("Frame", { AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -12, .5, 0), Size = UDim2.fromOffset(40, 20), BorderSizePixel = 0, Parent = row })
	corner(track, 10)
	local ts = create("UIStroke", { Thickness = 1, Transparency = .4, Parent = track })
	win:Themed(ts, "Color", "Stroke")
	local knob = create("Frame", { AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 3, .5, 0), Size = UDim2.fromOffset(14, 14), BorderSizePixel = 0, Parent = track })
	corner(knob, 7)
	local state = opts.Default == true
	local function paint(animate)
		local t = win.Theme
		local d = animate and .25 or 0
		tween(track, { BackgroundColor3 = state and t.Accent or t.Background }, d)
		tween(knob, { Position = state and UDim2.new(1, -17, .5, 0) or UDim2.new(0, 3, .5, 0), BackgroundColor3 = state and t.Text or t.SubText }, d, EASE.Back)
	end
	win:ThemedFn(function() paint(true) end)
	paint(false)
	Effects.HoverBrighten(row, .05)
	local ctl = { Type = "Toggle" }
	local function set(v, silent)
		state = v and true or false
		paint(true)
		if not silent then safe(opts.Callback, state) end
	end
	m:Add(row.InputBegan:Connect(function(input) if isPress(input) then Effects.Ripple(row, pointer(input), win.Theme.Accent) end end))
	m:Add(row.MouseButton1Click:Connect(function() set(not state) end))
	function ctl:Set(v, silent) set(v, silent) end
	function ctl:Get() return state end
	function ctl:Toggle() set(not state) end
	function ctl:SetText(t) title.Text = t end
	return self:_finish(ctl, row, title, opts, m)
end

-- [6] Slider
-- مثال: Tab:CreateSlider({ Title = "Speed", Min = 0, Max = 100, Default = 16, Increment = 1, Suffix = " st", Callback = function(v) end })
function Elements:CreateSlider(opts)
	local win = self._window
	local min, max = opts.Min or 0, opts.Max or 100
	if max <= min then max = min + 1 end
	local inc = opts.Increment or opts.Precision or 1
	local suffix = opts.Suffix or ""
	local H = (opts.Description and 68) or 54
	local row, m = self:_row(opts, H)
	local title = self:_title(row, opts, 90, 32)
	local valLbl = create("TextLabel", { BackgroundTransparency = 1, Font = F.Bold, TextSize = 12, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(80, 32), Parent = row })
	win:Themed(valLbl, "TextColor3", "Accent")
	local hit = create("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, H - 28), Size = UDim2.new(1, -24, 0, 20), Active = true, Parent = row })
	local bar = create("Frame", { AnchorPoint = Vector2.new(0, .5), Position = UDim2.fromScale(0, .5), Size = UDim2.new(1, 0, 0, 6), BorderSizePixel = 0, Parent = hit })
	corner(bar, 3)
	win:Themed(bar, "BackgroundColor3", "Background")
	local fill = create("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, Parent = bar })
	corner(fill, 3)
	win:Themed(fill, "BackgroundColor3", "Accent")
	local knob = create("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(0, .5), Size = UDim2.fromOffset(14, 14), BorderSizePixel = 0, ZIndex = 3, Parent = bar })
	corner(knob, 7)
	win:Themed(knob, "BackgroundColor3", "Sun")
	local value = math.clamp(opts.Default or min, min, max)
	local function visual(animate)
		local a = (value - min) / (max - min)
		local d = animate and .1 or 0
		tween(fill, { Size = UDim2.fromScale(a, 1) }, d, EASE.Sine)
		tween(knob, { Position = UDim2.fromScale(a, .5) }, d, EASE.Sine)
		valLbl.Text = tostring(value) .. suffix
	end
	visual(false)
	local ctl = { Type = "Slider" }
	local function set(v, silent)
		v = round(math.clamp(v, min, max), inc)
		local changed = v ~= value
		value = v
		visual(true)
		if changed and not silent then safe(opts.Callback, value) end
	end
	trackDrag(m, hit, function(p)
		local a = math.clamp((p.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
		set(min + (max - min) * a)
	end, function() tween(knob, { Size = UDim2.fromOffset(14, 14) }, .15, EASE.Back) end, function(p)
		tween(knob, { Size = UDim2.fromOffset(18, 18) }, .15, EASE.Back)
		local a = math.clamp((p.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
		set(min + (max - min) * a)
	end)
	function ctl:Set(v, silent) set(v, silent) end
	function ctl:Get() return value end
	function ctl:SetText(t) title.Text = t end
	function ctl:SetRange(a, b) min, max = a, (b > a) and b or a + 1 set(value, true) end
	return self:_finish(ctl, row, title, opts, m)
end

-- [7] Label
-- مثال: local L = Tab:CreateLabel("Status: idle"); L:SetText("Status: running")
function Elements:CreateLabel(opts)
	if type(opts) == "string" then opts = { Title = opts } end
	local win = self._window
	local m = Maid.new()
	win.Maid:Add(m)
	local lbl = create("TextLabel", { Name = "Label", BackgroundTransparency = 1, Font = F.Medium, TextSize = 12, TextWrapped = true, TextXAlignment = LEFT, Text = tostring(opts.Title or opts.Text or ""), Size = UDim2.new(1, 0, 0, 22), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(self), Parent = self._parent })
	create("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), Parent = lbl })
	if opts.Color then lbl.TextColor3 = opts.Color else win:Themed(lbl, "TextColor3", "SubText") end
	local ctl = { Type = "Label" }
	function ctl:SetText(t) lbl.Text = tostring(t) end
	function ctl:GetText() return lbl.Text end
	function ctl:SetColor(c) lbl.TextColor3 = c end
	ctl.Get, ctl.Set = ctl.GetText, function(_, t) lbl.Text = tostring(t) end
	return self:_finish(ctl, lbl, lbl, opts, m)
end

-- [9] TextBox
-- مثال: Tab:CreateInput({ Title = "Name", Placeholder = "Type...", OnEnterOnly = false, Callback = function(txt) end })
function Elements:CreateInput(opts)
	local win = self._window
	local row, m = self:_row(opts, 38)
	local W = opts.Width or 160
	local title = self:_title(row, opts, W + 24, row.Size.Y.Offset)
	local box = create("TextBox", { AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -12, .5, 0), Size = UDim2.fromOffset(W, 24), Text = tostring(opts.Default or ""), PlaceholderText = opts.Placeholder or "Type here...", ClearTextOnFocus = opts.ClearOnFocus == true, Font = F.Regular, TextSize = 12, TextXAlignment = LEFT, BorderSizePixel = 0, Parent = row })
	create("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = box })
	corner(box, 6)
	win:Themed(box, "BackgroundColor3", "Background")
	win:Themed(box, "TextColor3", "Text")
	win:Themed(box, "PlaceholderColor3", "SubText")
	local st = create("UIStroke", { Thickness = 1, Transparency = .5, Parent = box })
	win:Themed(st, "Color", "Stroke")
	Effects.FocusRing(box, st, win.Theme.Accent, win.Theme.Stroke)
	if opts.Numeric then
		m:Add(box:GetPropertyChangedSignal("Text"):Connect(function()
			local clean = box.Text:gsub("[^%d%.%-]", "")
			if clean ~= box.Text then box.Text = clean end
		end))
	end
	m:Add(box.FocusLost:Connect(function(enter)
		if opts.OnEnterOnly and not enter then return end
		safe(opts.Callback, box.Text)
	end))
	local ctl = { Type = "Input" }
	function ctl:Get() return box.Text end
	function ctl:Set(v, silent) box.Text = tostring(v) if not silent then safe(opts.Callback, box.Text) end end
	function ctl:SetPlaceholder(t) box.PlaceholderText = t end
	function ctl:SetText(t) title.Text = t end
	return self:_finish(ctl, row, title, opts, m)
end

-- [10]+[11] Dropdown / Multi-Dropdown (قابلة للبحث والتمرير)
function Elements:_dropdown(opts, multi)
	local win = self._window
	local values = opts.Values or opts.Options or {}
	local HEADER = (opts.Description and 50) or 38
	local row, m = self:_row(opts, HEADER)
	local title = self:_title(row, opts, 190, HEADER)
	local valueLbl = create("TextLabel", { BackgroundTransparency = 1, Font = F.Medium, TextSize = 12, TextXAlignment = RIGHT, TextTruncate = Enum.TextTruncate.AtEnd, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -34, 0, 0), Size = UDim2.fromOffset(150, HEADER), Parent = row })
	win:Themed(valueLbl, "TextColor3", "Accent")
	local arrow = create("TextLabel", { BackgroundTransparency = 1, Font = F.Bold, TextSize = 14, Text = "▾", AnchorPoint = Vector2.new(.5, .5), Position = UDim2.new(1, -18, 0, HEADER / 2), Size = UDim2.fromOffset(16, 16), Parent = row })
	win:Themed(arrow, "TextColor3", "SubText")
	local hit = create("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, HEADER), Parent = row })
	local hasSearch = opts.Search == true or (opts.Search ~= false and #values > 6)
	local top = HEADER + (hasSearch and 34 or 6)
	local searchBox, st
	if hasSearch then
		searchBox = create("TextBox", { PlaceholderText = "Search...", Text = "", ClearTextOnFocus = false, Font = F.Regular, TextSize = 12, TextXAlignment = LEFT, BorderSizePixel = 0, Position = UDim2.new(0, 8, 0, HEADER + 4), Size = UDim2.new(1, -16, 0, 24), Parent = row })
		create("UIPadding", { PaddingLeft = UDim.new(0, 8), Parent = searchBox })
		corner(searchBox, 6)
		win:Themed(searchBox, "BackgroundColor3", "Background")
		win:Themed(searchBox, "TextColor3", "Text")
		win:Themed(searchBox, "PlaceholderColor3", "SubText")
		st = create("UIStroke", { Thickness = 1, Transparency = .5, Parent = searchBox })
		win:Themed(st, "Color", "Stroke")
		Effects.FocusRing(searchBox, st, win.Theme.Accent, win.Theme.Stroke)
	end
	local list = create("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Position = UDim2.new(0, 8, 0, top), Size = UDim2.new(1, -16, 0, 0), Parent = row })
	win:Themed(list, "ScrollBarImageColor3", "Accent")
	create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

	local selected = multi and {} or nil
	local open, filter, shown = false, "", 0
	local ctl = { Type = multi and "MultiDropdown" or "Dropdown" }

	local function display()
		if multi then
			local t = {}
			for _, v in ipairs(values) do if selected[v] then t[#t + 1] = tostring(v) end end
			valueLbl.Text = #t > 0 and table.concat(t, ", ") or "None"
		else
			valueLbl.Text = selected ~= nil and tostring(selected) or "Select..."
		end
	end
	local function resize()
		if not open then return end
		local h = math.min(math.max(shown, 1), 5) * 28
		tween(list, { Size = UDim2.new(1, -16, 0, h) }, .2)
		tween(row, { Size = UDim2.new(1, 0, 0, top + h + 8) }, .25)
	end
	local function render()
		for _, c in ipairs(list:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		shown = 0
		local t = win.Theme
		for i, v in ipairs(values) do
			local name = tostring(v)
			if filter == "" or string.find(string.lower(name), filter, 1, true) then
				shown = shown + 1
				local sel = multi and selected[v] or (selected == v)
				local b = create("TextButton", { Text = "  " .. name, AutoButtonColor = false, Font = F.Medium, TextSize = 12, TextXAlignment = LEFT, TextColor3 = sel and t.Accent or t.Text, BackgroundColor3 = t.Surface, BackgroundTransparency = sel and .3 or 1, BorderSizePixel = 0, Size = UDim2.new(1, -4, 0, 26), LayoutOrder = i, Parent = list })
				corner(b, 6)
				if sel then create("TextLabel", { BackgroundTransparency = 1, Text = "✓", Font = F.Bold, TextSize = 12, TextColor3 = t.Accent, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -8, .5, 0), Size = UDim2.fromOffset(14, 14), Parent = b }) end
				b.MouseEnter:Connect(function() tween(b, { BackgroundTransparency = sel and .1 or .6 }, .1) end)
				b.MouseLeave:Connect(function() tween(b, { BackgroundTransparency = sel and .3 or 1 }, .1) end)
				b.MouseButton1Click:Connect(function()
					if multi then
						selected[v] = not selected[v] or nil
						display() render()
					else
						selected = v
						display()
						ctl:_close()
					end
					safe(opts.Callback, ctl:Get())
				end)
			end
		end
		resize()
	end
	function ctl:_close()
		open = false
		tween(arrow, { Rotation = 0 }, .2)
		tween(list, { Size = UDim2.new(1, -16, 0, 0) }, .2)
		tween(row, { Size = UDim2.new(1, 0, 0, HEADER) }, .25)
	end
	function ctl:Open()
		open = true
		tween(arrow, { Rotation = 180 }, .2)
		render()
	end
	if searchBox then
		m:Add(searchBox:GetPropertyChangedSignal("Text"):Connect(function() filter = string.lower(searchBox.Text) render() end))
	end
	m:Add(hit.MouseButton1Click:Connect(function() if open then ctl:_close() else ctl:Open() end end))
	function ctl:Get()
		if multi then
			local t = {}
			for _, v in ipairs(values) do if selected[v] then t[#t + 1] = v end end
			return t
		end
		return selected
	end
	function ctl:Set(v, silent)
		if multi then
			selected = {}
			for _, x in ipairs(type(v) == "table" and v or {}) do selected[x] = true end
		else
			selected = v
		end
		display()
		if open then render() end
		if not silent then safe(opts.Callback, ctl:Get()) end
	end
	function ctl:Refresh(newValues, keep)
		values = newValues or {}
		if not keep then selected = multi and {} or nil end
		display()
		if open then render() end
	end
	function ctl:SetText(t) title.Text = t end
	if opts.Default ~= nil then ctl:Set(opts.Default, true) end
	display()
	return self:_finish(ctl, row, title, opts, m)
end

-- مثال: Tab:CreateDropdown({ Title = "Mode", Values = {"A","B","C"}, Default = "A", Callback = function(v) end })
function Elements:CreateDropdown(opts) return self:_dropdown(opts, false) end
-- مثال: Tab:CreateMultiDropdown({ Title = "Parts", Values = {"Head","Torso"}, Default = {"Head"}, Callback = function(list) end })
function Elements:CreateMultiDropdown(opts) return self:_dropdown(opts, true) end

-- [12] ColorPicker
-- مثال: Tab:CreateColorPicker({ Title = "ESP Color", Default = Color3.fromRGB(80,200,120), Callback = function(c) end })
function Elements:CreateColorPicker(opts)
	local win = self._window
	local HEADER = (opts.Description and 50) or 38
	local row, m = self:_row(opts, HEADER)
	local title = self:_title(row, opts, 66, HEADER)
	local start = opts.Default or Color3.fromRGB(80, 200, 120)
	local h, s, v = start:ToHSV()
	local preview = create("Frame", { AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -12, 0, HEADER / 2), Size = UDim2.fromOffset(40, 20), BackgroundColor3 = start, BorderSizePixel = 0, Parent = row })
	corner(preview, 6)
	create("UIStroke", { Color = WHITE, Thickness = 1, Transparency = .7, Parent = preview })
	local hit = create("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, HEADER), Parent = row })

	local sv = create("Frame", { Position = UDim2.new(0, 12, 0, HEADER + 4), Size = UDim2.new(1, -56, 0, 100), BorderSizePixel = 0, Active = true, Parent = row })
	corner(sv, 6)
	local white = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = sv })
	corner(white, 6)
	create("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = white })
	local black = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = sv })
	corner(black, 6)
	create("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0), Parent = black })
	local marker = create("Frame", { AnchorPoint = Vector2.new(.5, .5), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 5, Parent = sv })
	corner(marker, 5)
	create("UIStroke", { Color = WHITE, Thickness = 2, Parent = marker })

	local hue = create("Frame", { Position = UDim2.new(1, -36, 0, HEADER + 4), Size = UDim2.fromOffset(24, 100), BackgroundColor3 = WHITE, BorderSizePixel = 0, Active = true, Parent = row })
	corner(hue, 6)
	local keys = {}
	for i = 0, 6 do keys[#keys + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i == 6 and 0 or i / 6, 1, 1)) end
	create("UIGradient", { Rotation = 90, Color = ColorSequence.new(keys), Parent = hue })
	local hmark = create("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, 0), Size = UDim2.new(1, 4, 0, 4), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 5, Parent = hue })
	corner(hmark, 2)
	create("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = .5, Parent = hmark })

	local function apply(silent)
		local c = Color3.fromHSV(h, s, v)
		preview.BackgroundColor3 = c
		sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		marker.Position = UDim2.fromScale(s, 1 - v)
		hmark.Position = UDim2.fromScale(.5, h)
		if not silent then safe(opts.Callback, c) end
	end
	apply(true)
	trackDrag(m, sv, function(p)
		s = math.clamp((p.X - sv.AbsolutePosition.X) / math.max(sv.AbsoluteSize.X, 1), 0, 1)
		v = 1 - math.clamp((p.Y - sv.AbsolutePosition.Y) / math.max(sv.AbsoluteSize.Y, 1), 0, 1)
		apply()
	end)
	trackDrag(m, hue, function(p)
		h = math.clamp((p.Y - hue.AbsolutePosition.Y) / math.max(hue.AbsoluteSize.Y, 1), 0, .999)
		apply()
	end)
	local open = false
	m:Add(hit.MouseButton1Click:Connect(function()
		open = not open
		tween(row, { Size = UDim2.new(1, 0, 0, open and (HEADER + 114) or HEADER) }, .25)
	end))
	local ctl = { Type = "ColorPicker" }
	function ctl:Get() return Color3.fromHSV(h, s, v) end
	function ctl:Set(c, silent) h, s, v = c:ToHSV() apply(silent) end
	function ctl:SetText(t) title.Text = t end
	return self:_finish(ctl, row, title, opts, m)
end

-- [13] Keybind
-- مثال: Tab:CreateKeybind({ Title = "Toggle UI", Default = Enum.KeyCode.RightShift, BindsUI = true })
-- Mode: "Press" (افتراضي) | "Toggle" | "Hold"
function Elements:CreateKeybind(opts)
	local win = self._window
	local row, m = self:_row(opts, 38)
	local title = self:_title(row, opts, 110, row.Size.Y.Offset)
	local btn = create("TextButton", { AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -12, .5, 0), Size = UDim2.fromOffset(92, 24), AutoButtonColor = false, Font = F.Bold, TextSize = 11, BorderSizePixel = 0, Parent = row })
	corner(btn, 6)
	win:Themed(btn, "BackgroundColor3", "Background")
	win:Themed(btn, "TextColor3", "Accent")
	local st = create("UIStroke", { Thickness = 1, Transparency = .5, Parent = btn })
	win:Themed(st, "Color", "Stroke")
	local key = typeof(opts.Default) == "EnumItem" and opts.Default or nil
	local mode = opts.Mode or "Press"
	local listening, active = false, false
	local ctl = { Type = "Keybind" }
	local function label() btn.Text = listening and "..." or (key and key.Name or "None") end
	local function bind() if opts.BindsUI then win.ToggleKey = key end end
	label() bind()
	m:Add(btn.MouseButton1Click:Connect(function()
		listening = true
		win._listening = true
		label()
	end))
	m:Add(UserInputService.InputBegan:Connect(function(input, gp)
		if listening then
			if input.UserInputType == Enum.UserInputType.Keyboard then
				listening = false
				task.defer(function() win._listening = false end)
				if input.KeyCode == Enum.KeyCode.Backspace then key = nil
				elseif input.KeyCode ~= Enum.KeyCode.Escape then key = input.KeyCode end
				label() bind()
				safe(opts.OnChanged, key)
			end
			return
		end
		if gp or not key or UserInputService:GetFocusedTextBox() then return end
		if input.KeyCode == key then
			if mode == "Toggle" then active = not active safe(opts.Callback, active)
			elseif mode == "Hold" then active = true safe(opts.Callback, true)
			else safe(opts.Callback, key) end
		end
	end))
	m:Add(UserInputService.InputEnded:Connect(function(input)
		if mode == "Hold" and key and input.KeyCode == key and active then active = false safe(opts.Callback, false) end
	end))
	function ctl:Get() return key end
	function ctl:Set(k, silent)
		if type(k) == "string" then k = Enum.KeyCode[k] end
		key = k label() bind()
		if not silent then safe(opts.OnChanged, key) end
	end
	function ctl:SetText(t) title.Text = t end
	return self:_finish(ctl, row, title, opts, m)
end

-- [14] Paragraph
-- مثال: Tab:CreateParagraph({ Title = "About", Content = "Long text..." })
function Elements:CreateParagraph(opts)
	local win = self._window
	local row, m = self:_row(opts, 40)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.Size = UDim2.new(1, 0, 0, 0)
	create("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = row })
	create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	local title = create("TextLabel", { BackgroundTransparency = 1, Font = F.Bold, TextSize = 13, TextWrapped = true, TextXAlignment = LEFT, Text = tostring(opts.Title or ""), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = row })
	win:Themed(title, "TextColor3", "Text")
	local body = create("TextLabel", { BackgroundTransparency = 1, Font = F.Regular, TextSize = 12, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, Text = tostring(opts.Content or ""), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = row })
	win:Themed(body, "TextColor3", "SubText")
	local ctl = { Type = "Paragraph" }
	function ctl:SetTitle(t) title.Text = t end
	function ctl:SetContent(t) body.Text = t end
	function ctl:SetText(t) body.Text = t end
	return self:_finish(ctl, row, nil, opts, m)
end

-- [15] Divider
-- مثال: Tab:CreateDivider("Advanced")  أو  Tab:CreateDivider()
function Elements:CreateDivider(opts)
	if type(opts) == "string" then opts = { Title = opts } end
	opts = opts or {}
	local win = self._window
	local m = Maid.new()
	win.Maid:Add(m)
	local f = create("Frame", { Name = "Divider", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = nextOrder(self), Parent = self._parent })
	local function line(pos, size)
		local l = create("Frame", { BorderSizePixel = 0, AnchorPoint = Vector2.new(0, .5), Position = pos, Size = size, Parent = f })
		win:Themed(l, "BackgroundColor3", "Stroke")
		create("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(.15, 0), NumberSequenceKeypoint.new(.85, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = l })
	end
	if opts.Title and opts.Title ~= "" then
		local ok, sz = pcall(function() return TextService:GetTextSize(opts.Title, 11, F.Bold, Vector2.new(400, 20)) end)
		local w = ok and sz.X or 60
		line(UDim2.new(0, 8, .5, 0), UDim2.fromOffset(18, 1))
		local t = create("TextLabel", { BackgroundTransparency = 1, Font = F.Bold, TextSize = 11, Text = opts.Title, Position = UDim2.fromOffset(32, 0), Size = UDim2.fromOffset(w, 18), Parent = f })
		win:Themed(t, "TextColor3", "SubText")
		line(UDim2.new(0, 40 + w, .5, 0), UDim2.new(1, -(48 + w), 0, 1))
	else
		line(UDim2.new(0, 8, .5, 0), UDim2.new(1, -16, 0, 1))
	end
	local ctl = { Type = "Divider" }
	opts._div = true
	return self:_finish(ctl, f, nil, opts, m)
end

-- [16] Stats Card
-- مثال: local C = Tab:CreateStatsCard({ Title = "FPS", Value = "60", Icon = "activity" }); C:SetValue("75")
function Elements:CreateStatsCard(opts)
	local win = self._window
	local row, m = self:_row(opts, 66)
	local title = create("TextLabel", { BackgroundTransparency = 1, Font = F.Medium, TextSize = 11, TextXAlignment = LEFT, Text = tostring(opts.Title or ""), Position = UDim2.fromOffset(14, 9), Size = UDim2.new(1, -70, 0, 14), Parent = row })
	win:Themed(title, "TextColor3", "SubText")
	local value = create("TextLabel", { BackgroundTransparency = 1, Font = F.Bold, TextSize = 22, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Text = tostring(opts.Value or "0"), Position = UDim2.fromOffset(14, 24), Size = UDim2.new(1, -70, 0, 28), Parent = row })
	win:Themed(value, "TextColor3", "Accent")
	if opts.Icon then
		local ic = create("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -14, .5, 0), Size = UDim2.fromOffset(28, 28), Parent = row })
		win:Themed(ic, "ImageColor3", "Sun")
		applyIcon(ic, opts.Icon, "•")
	end
	Effects.SunRay(row, nil, 4)
	local ctl = { Type = "StatsCard" }
	function ctl:SetValue(v)
		value.Text = tostring(v)
		tween(value, { TextSize = 25 }, .1)
		task.delay(.12, function() if alive(value) then tween(value, { TextSize = 22 }, .25, EASE.Back) end end)
	end
	function ctl:Get() return value.Text end
	ctl.Set = function(_, v) ctl:SetValue(v) end
	function ctl:SetTitle(t) title.Text = t end
	function ctl:SetColor(c) value.TextColor3 = c end
	return self:_finish(ctl, row, title, opts, m)
end

-- [17] Progress Bar
-- مثال: local P = Tab:CreateProgressBar({ Title = "Loading", Min = 0, Max = 100, Default = 20 }); P:Set(60)
function Elements:CreateProgressBar(opts)
	local win = self._window
	local min, max = opts.Min or 0, opts.Max or 100
	if max <= min then max = min + 1 end
	local row, m = self:_row(opts, 50)
	local title = self:_title(row, opts, 80, 30)
	local pct = create("TextLabel", { BackgroundTransparency = 1, Font = F.Bold, TextSize = 12, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(70, 30), Parent = row })
	win:Themed(pct, "TextColor3", "Accent")
	local bar = create("Frame", { Position = UDim2.new(0, 12, 1, -16), Size = UDim2.new(1, -24, 0, 6), BorderSizePixel = 0, Parent = row })
	corner(bar, 3)
	win:Themed(bar, "BackgroundColor3", "Background")
	local fill = create("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, Parent = bar })
	corner(fill, 3)
	win:Themed(fill, "BackgroundColor3", "Accent")
	create("UIGradient", { Color = ColorSequence.new(WHITE, Color3.fromRGB(200, 200, 200)), Parent = fill })
	local value = math.clamp(opts.Default or min, min, max)
	local function paint()
		local a = (value - min) / (max - min)
		Animations.ProgressFill(fill, a, .4)
		pct.Text = string.format("%d%%", math.floor(a * 100 + .5))
	end
	paint()
	local ctl = { Type = "ProgressBar" }
	function ctl:Set(v, silent) value = math.clamp(v, min, max) paint() if not silent then safe(opts.Callback, value) end end
	function ctl:Get() return value end
	function ctl:SetText(t) title.Text = t end
	return self:_finish(ctl, row, title, opts, m)
end

-- [18] Button Row (صف أزرار / زر مزدوج)
-- مثال: Tab:CreateButtonRow({ Buttons = { { Name = "Save", Callback = f1 }, { Name = "Load", Callback = f2 } } })
function Elements:CreateButtonRow(opts)
	local win = self._window
	local list = opts.Buttons or opts
	local n = math.max(#list, 1)
	local gap = 6
	local m = Maid.new()
	win.Maid:Add(m)
	local row = create("Frame", { Name = "ButtonRow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = nextOrder(self), Parent = self._parent })
	create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	local ctl = { Type = "ButtonRow", Buttons = {} }
	for i, def in ipairs(list) do
		local b = create("TextButton", { Text = tostring(def.Name or def.Title or "Button"), AutoButtonColor = false, Font = F.Medium, TextSize = 13, BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = i, Size = UDim2.new(1 / n, -gap * (n - 1) / n, 1, 0), Parent = row })
		corner(b, 8)
		win:Themed(b, "BackgroundColor3", "Surface2")
		win:Themed(b, "TextColor3", "Text")
		local st = create("UIStroke", { Thickness = 1, Transparency = .45, Parent = b })
		win:Themed(st, "Color", "Accent")
		Effects.HoverBrighten(b, .07)
		local sub = { Callback = def.Callback }
		m:Add(b.InputBegan:Connect(function(input)
			if isPress(input) then Effects.Ripple(b, pointer(input), win.Theme.Accent) Effects.ShineSweep(b) end
		end))
		m:Add(b.MouseButton1Click:Connect(function() safe(sub.Callback) end))
		function sub:SetText(t) b.Text = t end
		function sub:SetCallback(cb) sub.Callback = cb end
		ctl.Buttons[i] = sub
	end
	opts._row = true
	return self:_finish(ctl, row, nil, type(opts.Buttons) == "table" and opts or { Title = "buttonrow" }, m)
end
function Elements:CreateDoubleButton(opts)
	return self:CreateButtonRow({ Buttons = { opts.Left or opts[1], opts.Right or opts[2] } })
end

-- [19] Search Bar لفلترة عناصر التبويب
-- مثال: Tab:CreateSearchBar("Search features...")
function Elements:CreateSearchBar(opts)
	if type(opts) == "string" then opts = { Placeholder = opts } end
	opts = opts or {}
	local win, tab = self._window, self._tab
	local row, m = self:_row({ Title = "SearchBar" }, 36)
	local ic = create("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 12, .5, 0), AnchorPoint = Vector2.new(0, .5), Size = UDim2.fromOffset(16, 16), Parent = row })
	win:Themed(ic, "ImageColor3", "SubText")
	applyIcon(ic, "search", "?")
	local box = create("TextBox", { BackgroundTransparency = 1, Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -46, 1, 0), Text = "", PlaceholderText = opts.Placeholder or "Search...", ClearTextOnFocus = false, Font = F.Regular, TextSize = 12, TextXAlignment = LEFT, Parent = row })
	win:Themed(box, "TextColor3", "Text")
	win:Themed(box, "PlaceholderColor3", "SubText")
	m:Add(box:GetPropertyChangedSignal("Text"):Connect(function() tab:_filter(box.Text) end))
	local ctl = { Type = "SearchBar", _noFilter = true, _saveable = false }
	function ctl:Get() return box.Text end
	function ctl:Set(t) box.Text = t end
	function ctl:Clear() box.Text = "" end
	return self:_finish(ctl, row, nil, { Title = "searchbar" }, m)
end

-- [25] اختيار الثيم
-- مثال: Tab:CreateThemeSwitcher()
function Elements:CreateThemeSwitcher(opts)
	opts = opts or {}
	local win = self._window
	return self:CreateDropdown({
		Title = opts.Title or "Theme", Description = opts.Description or "Dark Forest · Emerald Night · Moss Wood",
		Values = ForestUI.ThemeOrder, Default = win.ThemeName, Search = false,
		Callback = function(name) win:SetTheme(name) end,
	})
end

-- [20][21] واجهة جاهزة لحفظ/تحميل/إعادة ضبط الإعدادات
-- مثال: Tab:CreateConfigSection()
function Elements:CreateConfigSection(opts)
	opts = opts or {}
	local win = self._window
	local sec = self:CreateSection({ Title = opts.Title or "Configuration" })
	local nameIn = win.ConfigName
	local dd
	sec:CreateInput({ Title = "Config name", Default = nameIn, Placeholder = "default", Callback = function(t) if t ~= "" then nameIn = t end end })
	dd = sec:CreateDropdown({ Title = "Saved configs", Values = win:ListConfigs(), Search = false, Callback = function(v) if v then nameIn = v end end })
	sec:CreateButtonRow({ Buttons = {
		{ Name = "Save", Callback = function() win:SaveConfig(nameIn) dd:Refresh(win:ListConfigs(), true) win:Notify({ Title = "Config", Content = "Saved: " .. nameIn, Type = "Success" }) end },
		{ Name = "Load", Callback = function() local ok = win:LoadConfig(nameIn) win:Notify({ Title = "Config", Content = ok and ("Loaded: " .. nameIn) or "Config not found", Type = ok and "Success" or "Error" }) end },
		{ Name = "Reset", Callback = function()
			win:Dialog({ Title = "Reset settings?", Content = "All values return to their defaults.", Buttons = { { Name = "Cancel" }, { Name = "Reset", Primary = true, Callback = function() win:ResetConfig() win:Notify({ Title = "Config", Content = "Settings reset", Type = "Warning" }) end } } })
		end },
	} })
	return sec
end

------------------------------------------------------------------------
-- Tab
------------------------------------------------------------------------
function Tab:_filter(text)
	local q = string.lower(text or "")
	for _, it in ipairs(self._items) do
		local c = it.Ctl
		if not c._noFilter then
			c._filtered = not (q == "" or string.find(c._searchTitle or "", q, 1, true))
			c:_applyVis()
		end
	end
end
function Tab:Select() self._window:SelectTab(self) end
function Tab:SetBadge(t) if self._badge then self._badge:Set(t) end end
function Tab:SetName(t) self.Name = t self._label.Text = t end

------------------------------------------------------------------------
-- Window: الثيم / التلميحات / الشارات
------------------------------------------------------------------------
function Window:Themed(obj, prop, key)
	obj[prop] = self.Theme[key]
	table.insert(self._themed, { Obj = obj, Prop = prop, Key = key })
	return obj
end

function Window:ThemedFn(fn)
	pcall(fn, self.Theme)
	table.insert(self._themedFns, fn)
end

-- [25] مثال: Window:SetTheme("Emerald Night")
function Window:SetTheme(t)
	local theme = type(t) == "string" and ForestUI.Themes[t] or t
	if type(theme) ~= "table" then return end
	for k, v in pairs(ForestUI.Themes["Dark Forest"]) do if theme[k] == nil then theme[k] = v end end
	self.Theme = theme
	if type(t) == "string" then self.ThemeName = t end
	for i = #self._themed, 1, -1 do
		local e = self._themed[i]
		if e.Obj.Parent == nil then table.remove(self._themed, i)
		else tween(e.Obj, { [e.Prop] = theme[e.Key] }, .3, EASE.Quad) end
	end
	for _, fn in ipairs(self._themedFns) do pcall(fn, theme) end
end

-- [24] Tooltip: مثال: Window:CreateTooltip(button, "يشرح الوظيفة")
function Window:CreateTooltip(obj, text, maid)
	local win = self
	local tip = { Text = text or "" }
	local hovering = false
	local conns = {
		obj.MouseEnter:Connect(function()
			hovering = true
			task.delay(.4, function()
				if hovering and tip.Text ~= "" and not win._destroyed then win:_showTip(tip.Text) end
			end)
		end),
		obj.MouseLeave:Connect(function() hovering = false win:_hideTip() end),
		obj.MouseMoved:Connect(function() if hovering then win:_moveTip() end end),
	}
	if maid then for _, c in ipairs(conns) do maid:Add(c) end end
	function tip.SetText(t) tip.Text = t or "" end
	return tip
end

function Window:_showTip(text)
	local tf = self._tip
	self._tipLabel.Text = text
	tf.Visible = true
	self:_moveTip()
end
function Window:_hideTip() self._tip.Visible = false end
function Window:_moveTip()
	local tf = self._tip
	if not tf.Visible then return end
	local m, vp, sz = UserInputService:GetMouseLocation(), viewport(self.Gui), tf.AbsoluteSize
	tf.Position = UDim2.fromOffset(math.clamp(m.X + 14, 4, math.max(4, vp.X - sz.X - 4)), math.clamp(m.Y + 18, 4, math.max(4, vp.Y - sz.Y - 4)))
end

-- [22] Badge/Tag
function Window:_badge(parent, text)
	local win = self
	local f = create("Frame", { Name = "Badge", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 16), BorderSizePixel = 0, Parent = parent })
	corner(f, 8)
	local l = create("TextLabel", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), Font = F.Bold, TextSize = 10, Parent = f })
	create("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7), Parent = l })
	local api = { Frame = f, Text = "" }
	local function paint()
		f.BackgroundColor3 = win.Theme[BADGE_KEYS[api.Text] or "Accent"]
		l.TextColor3 = win.Theme.Background
	end
	function api:Set(t) api.Text = t or "" l.Text = api.Text f.Visible = api.Text ~= "" paint() end
	win:ThemedFn(paint)
	api:Set(text)
	return api
end

-- يضع الشارة بجانب عنوان العنصر
function Window:_attachBadge(row, titleLabel, text)
	local api = self:_badge(row, text)
	local f = api.Frame
	f.AnchorPoint = Vector2.new(0, .5)
	local function place()
		local cy = titleLabel.Position.Y.Offset + titleLabel.Size.Y.Offset / 2
		f.Position = UDim2.fromOffset(titleLabel.Position.X.Offset + math.min(titleLabel.TextBounds.X, titleLabel.AbsoluteSize.X / math.max(getScale(row), .01)) + 8, cy)
	end
	titleLabel:GetPropertyChangedSignal("TextBounds"):Connect(place)
	place()
	return api
end

------------------------------------------------------------------------
-- [8] الإشعارات (أسفل اليمين) + [28] سحب الإشعارات
-- مثال: Window:Notify({ Title = "Hi", Content = "Loaded!", Duration = 4, Type = "Success" })
------------------------------------------------------------------------
local NOTIFY = {
	Info    = { Icon = "info",           Key = "Accent",  Name = "Info" },
	Success = { Icon = "circle-check",   Key = "Success", Name = "Success" },
	Warning = { Icon = "triangle-alert", Key = "Warning", Name = "Warning" },
	Error   = { Icon = "circle-x",       Key = "Danger",  Name = "Error" },
}
local NOTIFY_W, NOTIFY_MAX = 320, 5

-- خيارات: Title, Content, Type (Info|Success|Warning|Error), Duration (0 = لا يختفي تلقائياً),
-- Icon, OnClick, OnClose(reason)   — الضغط على الإشعار يغلقه، والسحب لليمين يغلقه، والتكرار يُدمج (×2)
function Window:Notify(opts)
	if type(opts) == "string" then opts = { Content = opts } end
	opts = opts or {}
	if self._destroyed then return end
	local t = self.Theme
	local typeName = NOTIFY[opts.Type] and opts.Type or "Info"
	local style = NOTIFY[typeName]
	local color = t[style.Key]
	local dur = tonumber(opts.Duration)
	if dur == nil then dur = 4 end
	local persistent = dur <= 0 or dur == math.huge
	local title = tostring(opts.Title or style.Name)
	local content = tostring(opts.Content or opts.Message or "")
	local W = NOTIFY_W
	local holder = self._notifyHolder

	self._notifyActive = self._notifyActive or {}
	self._notifyList = self._notifyList or {}
	local key = typeName .. "|" .. title .. "|" .. content
	local dup = self._notifyActive[key]
	if dup then dup.bump() return dup.api end
	if #self._notifyList >= NOTIFY_MAX then self._notifyList[1].dismiss("overflow") end

	local textW = W - 58 - 40
	local ok, sz = pcall(function() return TextService:GetTextSize(content, 12, F.Regular, Vector2.new(textW, 2000)) end)
	local textH = (content ~= "") and (ok and sz.Y or 16) or 0
	local H = math.max(60, 13 + 18 + (textH > 0 and (4 + textH) or 0) + 17)

	self._notifyN = (self._notifyN or 0) + 1
	local wrap = create("Frame", { Name = "Notif", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, H), LayoutOrder = self._notifyN, Parent = holder })
	local card = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = t.Surface, BorderSizePixel = 0, ClipsDescendants = true, Parent = wrap })
	corner(card, 10)
	create("UIStroke", { Color = t.Stroke, Thickness = 1, Transparency = .2, Parent = card })
	create("UIGradient", { Color = ColorSequence.new(t.Surface:Lerp(color, .14), t.Surface), Parent = card })
	local bar = create("Frame", { Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = color, BorderSizePixel = 0, Parent = card })
	local icBg = create("Frame", { Position = UDim2.fromOffset(15, 14), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = color, BackgroundTransparency = .8, BorderSizePixel = 0, Parent = card })
	corner(icBg, 16)
	local ic = create("ImageLabel", { BackgroundTransparency = 1, ImageColor3 = color, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(18, 18), Parent = icBg })
	applyIcon(ic, opts.Icon or style.Icon, "!")
	create("TextLabel", { BackgroundTransparency = 1, Font = F.Bold, TextSize = 13, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = t.Text, Text = title, Position = UDim2.fromOffset(58, 12), Size = UDim2.new(1, -58 - 56, 0, 18), Parent = card })
	if textH > 0 then
		create("TextLabel", { BackgroundTransparency = 1, Font = F.Regular, TextSize = 12, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = t.SubText, Text = content, Position = UDim2.fromOffset(58, 33), Size = UDim2.new(1, -58 - 40, 0, textH), Parent = card })
	end
	local closeX = create("TextLabel", { BackgroundTransparency = 1, Font = F.Bold, TextSize = 16, Text = "×", TextColor3 = t.SubText, TextTransparency = .35, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 9), Size = UDim2.fromOffset(18, 18), Parent = card })
	local badge = create("TextLabel", { Visible = false, Font = F.Bold, TextSize = 10, Text = "×2", TextColor3 = t.Background, BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -32, 0, 13), Size = UDim2.fromOffset(26, 16), Parent = card })
	corner(badge, 8)
	local prog = create("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = color, BackgroundTransparency = .15, BorderSizePixel = 0, Visible = not persistent, Parent = card })
	local hit = create("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = card })

	local m = Maid.new()
	self.Maid:Add(m)
	local closed, paused, dragging, moved = false, false, false, false
	local remaining, count = dur, 1
	local entry = { api = nil }
	local function dismiss(reason)
		if closed then return end
		closed = true
		self._notifyActive[key] = nil
		for i, e in ipairs(self._notifyList) do if e == entry then table.remove(self._notifyList, i) break end end
		safe(opts.OnClose, reason or "api")
		Animations.NotifyOut(card, W + 40, function()
			if not alive(wrap) then return end
			tween(wrap, { Size = UDim2.new(1, 0, 0, 0) }, .22)
			task.delay(.24, function() m:Clean() if wrap.Parent then wrap:Destroy() end end)
		end)
	end
	entry.dismiss = dismiss
	entry.alive = function() return not closed end
	entry.bump = function()
		count += 1
		remaining = dur
		badge.Text = "×" .. count
		badge.Visible = true
		tween(icBg, { BackgroundTransparency = .45 }, .1)
		task.delay(.12, function() if alive(icBg) then tween(icBg, { BackgroundTransparency = .8 }, .3) end end)
	end
	entry.api = { Dismiss = function() dismiss("api") end, Frame = wrap }
	self._notifyActive[key] = entry
	table.insert(self._notifyList, entry)

	Animations.NotifyIn(card, W + 40)

	if not persistent then
		task.spawn(function()
			local last = os.clock()
			while not closed and alive(wrap) do
				task.wait()
				local now = os.clock()
				if not paused and not dragging then remaining -= now - last end
				last = now
				prog.Size = UDim2.new(math.clamp(remaining / dur, 0, 1), 0, 0, 3)
				if remaining <= 0 then dismiss("timeout") break end
			end
		end)
	end

	-- تفاعل: hover يوقف المؤقت، والضغط يغلق
	m:Add(hit.MouseEnter:Connect(function()
		paused = true
		tween(card, { BackgroundColor3 = t.Surface2 }, .15)
		tween(closeX, { TextTransparency = 0 }, .15)
	end))
	m:Add(hit.MouseLeave:Connect(function()
		paused = false
		tween(card, { BackgroundColor3 = t.Surface }, .2)
		tween(closeX, { TextTransparency = .35 }, .2)
	end))
	m:Add(hit.MouseButton1Click:Connect(function()
		if moved or closed then return end
		safe(opts.OnClick or opts.Callback)
		dismiss("click")
	end))

	-- سحب الإشعار لليمين لإغلاقه
	local startX = 0
	trackDrag(m, hit, function(p)
		if closed then return end
		local dx = (p.X - startX) / getScale(card)
		if math.abs(dx) > 6 then moved = true end
		if moved then card.Position = UDim2.fromOffset(math.clamp(dx, -12, W + 40), 0) end
	end, function()
		dragging = false
		if closed then return end
		if card.Position.X.Offset > 80 then dismiss("swipe") else tween(card, { Position = UDim2.fromOffset(0, 0) }, .3, EASE.Back) end
		task.delay(.05, function() moved = false end)
	end, function(p) startX = p.X dragging = true moved = false end)

	return entry.api
end

------------------------------------------------------------------------
-- [23] Dialog
-- مثال: Window:Dialog({ Title = "Sure?", Content = "...", Buttons = { { Name = "No" }, { Name = "Yes", Primary = true, Callback = fn } } })
------------------------------------------------------------------------
function Window:Dialog(opts)
	local t = self.Theme
	local overlay = create("TextButton", { Name = "Overlay", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = 50, Parent = self.Main })
	corner(overlay, 12)
	tween(overlay, { BackgroundTransparency = .45 }, .2)
	local card = create("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(300, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = t.Surface, BorderSizePixel = 0, Parent = overlay })
	corner(card, 10)
	create("UIStroke", { Color = t.Accent, Thickness = 1, Transparency = .3, Parent = card })
	create("UIPadding", { PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), Parent = card })
	create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })
	local sc = create("UIScale", { Scale = .85, Parent = card })
	tween(sc, { Scale = 1 }, .3, EASE.Back)
	create("TextLabel", { BackgroundTransparency = 1, Font = F.Bold, TextSize = 15, TextXAlignment = LEFT, TextWrapped = true, TextColor3 = t.Text, Text = tostring(opts.Title or "Confirm"), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = card })
	create("TextLabel", { BackgroundTransparency = 1, Font = F.Regular, TextSize = 12, TextXAlignment = LEFT, TextWrapped = true, TextColor3 = t.SubText, Text = tostring(opts.Content or ""), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = card })
	local btns = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 3, Parent = card })
	create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = btns })
	local function close()
		tween(overlay, { BackgroundTransparency = 1 }, .15)
		tween(sc, { Scale = .85 }, .15, EASE.Quint, DIR_IN)
		task.delay(.17, function() overlay:Destroy() end)
	end
	for i, def in ipairs(opts.Buttons or { { Name = "OK" } }) do
		local b = create("TextButton", { Text = tostring(def.Name), AutoButtonColor = false, Font = F.Bold, TextSize = 12, TextColor3 = def.Primary and t.Background or t.Text, BackgroundColor3 = def.Primary and t.Accent or t.Surface2, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = i, ClipsDescendants = true, Parent = btns })
		create("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), Parent = b })
		corner(b, 8)
		Effects.HoverBrighten(b, .08)
		b.InputBegan:Connect(function(input) if isPress(input) then Effects.Ripple(b, pointer(input)) end end)
		b.MouseButton1Click:Connect(function() close() safe(def.Callback) end)
	end
	return close
end

------------------------------------------------------------------------
-- [20][21] حفظ / تحميل / إعادة ضبط الإعدادات
------------------------------------------------------------------------
function Window:_cfgPath(name) return self.ConfigFolder .. "/" .. name .. ".json" end

function Window:SaveConfig(name)
	name = name or self.ConfigName
	local data = {}
	for flag, ctl in pairs(self.Flags) do
		if ctl._saveable ~= false then
			local ok, v = pcall(function() return ctl:Get() end)
			if ok and v ~= nil then data[flag] = encodeValue(v) end
		end
	end
	local json = HttpService:JSONEncode(data)
	if HAS_FS() then
		pcall(function()
			if type(isfolder) == "function" and not isfolder(self.ConfigFolder) then makefolder(self.ConfigFolder) end
			writefile(self:_cfgPath(name), json)
		end)
	end
	ENV.__ForestUI_Configs = ENV.__ForestUI_Configs or {}
	ENV.__ForestUI_Configs[name] = json -- نسخة داخل الذاكرة (احتياط إذا لم تتوفر ملفات)
	return true
end

function Window:LoadConfig(name)
	name = name or self.ConfigName
	local json
	if HAS_FS() then
		pcall(function() if isfile(self:_cfgPath(name)) then json = readfile(self:_cfgPath(name)) end end)
	end
	json = json or (ENV.__ForestUI_Configs and ENV.__ForestUI_Configs[name])
	if not json then return false end
	local ok, data = pcall(function() return HttpService:JSONDecode(json) end)
	if not ok or type(data) ~= "table" then return false end
	for flag, v in pairs(data) do
		local ctl = self.Flags[flag]
		if ctl and ctl.Set then pcall(function() ctl:Set(decodeValue(v)) end) end
	end
	return true
end

function Window:ListConfigs()
	local out, seen = {}, {}
	if HAS_FS() and type(listfiles) == "function" then
		pcall(function()
			if isfolder(self.ConfigFolder) then
				for _, f in ipairs(listfiles(self.ConfigFolder)) do
					local n = f:match("([^/\\]+)%.json$")
					if n and not seen[n] then seen[n] = true out[#out + 1] = n end
				end
			end
		end)
	end
	for n in pairs(ENV.__ForestUI_Configs or {}) do if not seen[n] then seen[n] = true out[#out + 1] = n end end
	table.sort(out)
	return out
end

function Window:DeleteConfig(name)
	if HAS_FS() and type(delfile) == "function" then pcall(function() delfile(self:_cfgPath(name)) end) end
	if ENV.__ForestUI_Configs then ENV.__ForestUI_Configs[name] = nil end
end

-- [21] مثال: Window:ResetConfig()
function Window:ResetConfig()
	for _, ctl in pairs(self.Flags) do
		if ctl._default ~= nil and ctl.Set then pcall(function() ctl:Set(copy(ctl._default)) end) end
	end
end

function Window:GetFlag(name) local c = self.Flags[name] return c and c:Get() end
function Window:SetFlag(name, v) local c = self.Flags[name] if c then c:Set(v) end end

------------------------------------------------------------------------
-- التحكم بالنافذة
------------------------------------------------------------------------
function Window:_updateScale()
	local vp = viewport(self.Gui)
	local fit = math.max(math.min(1, (vp.X - 16) / self.BaseW, (vp.Y - 16) / self.BaseH), .4)
	local s = math.min(fit * self.UserScale, (vp.X - 8) / self.BaseW, (vp.Y - 8) / self.BaseH)
	self.Scale = s
	self.UIScale.Scale = s
	self.Main:SetAttribute("BaseScale", s)
	local ns = math.clamp((vp.X - 16) / 350, .55, 1)
	self._notifyScale.Scale = ns
	self._notifyHolder.Size = UDim2.new(0, 320, 1 / ns, 0)
	self:_syncShadow()
end

function Window:_syncShadow()
	local sh, m = self._shadow, self.Main
	if not sh then return end
	sh.Position = m.Position
	sh.Size = UDim2.new(m.Size.X.Scale, m.Size.X.Offset + 44, m.Size.Y.Scale, m.Size.Y.Offset + 44)
	sh.Visible = m.Visible
	self._shadowScale.Scale = self.UIScale.Scale
end

function Window:_clamp()
	local vp, half = viewport(self.Gui), self.Main.AbsoluteSize / 2
	local c = self.Main.AbsolutePosition + half
	setPos(self.Main, self.Gui, Vector2.new(math.clamp(c.X, half.X, math.max(half.X, vp.X - half.X)), math.clamp(c.Y, half.Y, math.max(half.Y, vp.Y - half.Y))))
end

-- [29] مثال: Window:SetScale(1.2)
function Window:SetScale(n) self.UserScale = math.clamp(n, .5, 2) self:_updateScale() self:_clamp() end
function Window:SetToggleKey(k) self.ToggleKey = k end
function Window:SetTitle(t) self._titleLabel.Text = t end
function Window:SetSubTitle(t) self._subLabel.Text = t end

function Window:Show()
	self.Visible = true
	Animations.PopIn(self.Main, .3)
	self:_syncShadow()
end
function Window:Hide()
	self.Visible = false
	Animations.PopOut(self.Main, .2)
	task.delay(.22, function() if not self._destroyed then self:_syncShadow() end end)
end
function Window:Toggle() if self.Visible then self:Hide() else self:Show() end end

function Window:Minimize(state)
	if state == nil then state = not self.Minimized end
	if state == self.Minimized then return end
	self.Minimized = state
	if state then
		self._expanded = self.Main.Size
		self.Body.Visible = false
		tween(self.Main, { Size = UDim2.fromOffset(self.BaseW, 44) }, .3)
	else
		tween(self.Main, { Size = self._expanded }, .3)
		task.delay(.15, function() if not self.Minimized and alive(self.Body) then self.Body.Visible = true end end)
	end
end

function Window:Close()
	if self.Minimized then self:Minimize(false) end
	if self.ConfirmClose then
		self:Dialog({ Title = "Close " .. tostring(self._titleLabel.Text) .. "?", Content = "The interface will be destroyed.", Buttons = { { Name = "Cancel" }, { Name = "Close", Primary = true, Callback = function() self:Destroy() end } } })
	else
		self:Destroy()
	end
end

function Window:SelectTab(tab)
	if self.CurrentTab == tab then return end
	local prev = self.CurrentTab
	self.CurrentTab = tab
	if prev then
		prev._active = false
		prev:_style()
		prev._holder.Visible = false
	end
	tab._active = true
	tab:_style()
	Animations.TabSwitch(tab._holder)
end

function Window:GetTab(name)
	for _, t in ipairs(self.Tabs) do if t.Name == name then return t end end
end

-- [2] Tabs مع أيقونات Lucide
-- مثال: local Tab = Window:CreateTab({ Name = "Combat", Icon = "swords", Badge = "Beta" })
function Window:CreateTab(opts)
	if type(opts) == "string" then opts = { Name = opts } end
	local win = self
	local tab = setmetatable({ _window = win, _items = {}, Name = opts.Name or "Tab", _active = false }, Tab)
	tab._tab = tab
	local btn = create("TextButton", { Name = tab.Name, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = #self.Tabs + 1, Parent = self._tabList })
	corner(btn, 8)
	win:Themed(btn, "BackgroundColor3", "Surface2")
	local setBar = Effects.SelectionHighlight(btn, win.Theme.Accent)
	local icon = create("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 12, .5, 0), Size = UDim2.fromOffset(18, 18), Parent = btn })
	applyIcon(icon, opts.Icon, string.upper(string.sub(tab.Name, 1, 1)))
	local label = create("TextLabel", { BackgroundTransparency = 1, Font = F.Medium, TextSize = 13, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Text = tab.Name, Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -44, 1, 0), Parent = btn })
	tab._button, tab._label = btn, label
	tab._badge = win:_badge(btn, opts.Badge)
	tab._badge.Frame.AnchorPoint = Vector2.new(1, .5)
	tab._badge.Frame.Position = UDim2.new(1, -6, .5, 0)

	function tab:_style()
		local t = win.Theme
		local a = tab._active
		tween(icon, { ImageColor3 = a and t.Accent or t.SubText }, .25)
		tween(label, { TextColor3 = a and t.Text or t.SubText }, .25)
		tween(btn, { BackgroundTransparency = a and .2 or 1 }, .25)
		setBar(a)
	end
	win:ThemedFn(function() tab:_style() end)

	local holder = create("CanvasGroup", { Name = tab.Name, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = self._pages })
	local scroll = create("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ScrollBarThickness = 3, ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = holder })
	win:Themed(scroll, "ScrollBarImageColor3", "Accent")
	create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
	create("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 10), Parent = scroll })
	tab._holder, tab._parent = holder, scroll

	Effects.HoverBrighten(btn, .04)
	win.Maid:Add(btn.MouseButton1Click:Connect(function() win:SelectTab(tab) end))
	table.insert(self.Tabs, tab)
	if not self.CurrentTab then win:SelectTab(tab) end
	return tab
end

-- زر الفتح: شكل / صورة / شفافية / لون / حجم / حواف
-- مثال:
-- Window:SetOpenButton({
--   Shape = "Circle",            -- "Circle" | "Square" | "Rounded"
--   Size = 48,                   -- بالبكسل
--   Image = "tree-pine",         -- اسم Lucide أو رقم أو "rbxassetid://123" (صورة الزر)
--   ImageColor = Color3.new(1,1,1), ImageScale = .55, -- ImageColor=nil يعني لون الثيم
--   FullImage = false,           -- true: الصورة تملأ الزر كله (مناسب للصور الشخصية)
--   Color = Color3.fromRGB(30,60,40), Transparency = 0, -- لون الخلفية وشفافيتها
--   BorderColor = Color3.fromRGB(80,200,120), BorderThickness = 2, BorderTransparency = 0,
--   CornerRadius = 12,           -- لشكل Rounded فقط
--   Position = UDim2.fromScale(.06,.5), Draggable = true, Visible = true,
-- })
function Window:SetOpenButton(o)
	o = o or {}
	local cfg = self._openOpts or {}
	self._openOpts = cfg
	for k, v in pairs(o) do cfg[k] = v end
	cfg.Enabled = true
	local win = self
	local fb = self._openBtn
	if not fb then
		fb = create("ImageButton", { Name = "MobileToggle", AnchorPoint = Vector2.new(.5, .5), AutoButtonColor = false, BorderSizePixel = 0, Image = "", ZIndex = 80, Parent = self.Gui })
		self._openBtn = fb
		self._openCorner = create("UICorner", { Parent = fb })
		self._openStroke = create("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = fb })
		self._openIcon = create("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), ZIndex = 81, Parent = fb })
		self._openIconCorner = create("UICorner", { Parent = self._openIcon })
		fb.Position = cfg.Position or UDim2.fromScale(.06, .5)
		self._openDragMaid = Maid.new()
		self.Maid:Add(self._openDragMaid)
		self.Maid:Add(fb)
	end
	-- الحجم
	local size = math.max(16, tonumber(cfg.Size) or 44)
	fb.Size = UDim2.fromOffset(size, size)
	-- الشكل
	local shape = string.lower(tostring(cfg.Shape or "Circle"))
	local rad = shape == "square" and 0 or (shape == "rounded" and (cfg.CornerRadius or 12) or size / 2)
	self._openCorner.CornerRadius = UDim.new(0, rad)
	self._openIconCorner.CornerRadius = UDim.new(0, rad)
	-- اللون والشفافية
	if cfg.Color then
		for i = #self._themed, 1, -1 do if self._themed[i].Obj == fb then table.remove(self._themed, i) end end
		fb.BackgroundColor3 = cfg.Color
	else
		self:Themed(fb, "BackgroundColor3", "Wood")
	end
	fb.BackgroundTransparency = math.clamp(tonumber(cfg.Transparency) or 0, 0, 1)
	-- الحواف
	local st = self._openStroke
	for i = #self._themed, 1, -1 do if self._themed[i].Obj == st then table.remove(self._themed, i) end end
	if cfg.BorderColor then st.Color = cfg.BorderColor else self:Themed(st, "Color", "Accent") end
	st.Thickness = tonumber(cfg.BorderThickness) or 1.5
	st.Transparency = math.clamp(tonumber(cfg.BorderTransparency) or 0, 0, 1)
	st.Enabled = st.Thickness > 0
	-- الصورة
	local ic = self._openIcon
	for i = #self._themed, 1, -1 do if self._themed[i].Obj == ic then table.remove(self._themed, i) end end
	local full = cfg.FullImage == true
	ic.Size = full and UDim2.fromScale(1, 1) or UDim2.fromScale(cfg.ImageScale or .55, cfg.ImageScale or .55)
	ic.ImageTransparency = math.clamp(tonumber(cfg.ImageTransparency) or 0, 0, 1)
	ic.ScaleType = full and Enum.ScaleType.Crop or Enum.ScaleType.Fit
	ic.ImageRectSize, ic.ImageRectOffset = Vector2.zero, Vector2.zero
	if cfg.ImageColor then ic.ImageColor3 = cfg.ImageColor
	elseif full then ic.ImageColor3 = Color3.new(1, 1, 1)
	else self:Themed(ic, "ImageColor3", "Sun") end
	ic.Visible = cfg.Image ~= false
	if cfg.Image ~= false then applyIcon(ic, cfg.Image or self._iconName or "tree-pine", "F") end
	fb.Visible = cfg.Visible ~= false
	-- السحب (مرة واحدة)
	local drag = cfg.Draggable ~= false
	if drag and not self._openDragOn then
		self._openDragOn = true
		makeDraggable(self._openDragMaid, fb, fb, self.Gui, function() win:Toggle() end)
	elseif not drag and not self._openClickOn then
		self._openClickOn = true
		self._openDragMaid:Add(fb.MouseButton1Click:Connect(function() if win._openOpts.Draggable == false then win:Toggle() end end))
	end
	return fb
end

function Window:ShowOpenButton(v) if self._openBtn then self._openBtn.Visible = v ~= false else self:SetOpenButton({ Visible = v ~= false }) end end

-- [26] تدمير كامل بدون تسريب
function Window:Destroy(instant)
	if self._destroyed then return end
	self._destroyed = true
	for _, s in ipairs(self._stops) do pcall(s) end
	self.Maid:Clean()
	if ENV.__ForestUI_Instance == self then ENV.__ForestUI_Instance = nil end
	local gui = self.Gui
	if gui then
		if instant then gui:Destroy()
		else
			Animations.PopOut(self.Main, .2)
			task.delay(.25, function() gui:Destroy() end)
		end
	end
end

------------------------------------------------------------------------
-- [31] Intro: اسم يظهر في منتصف الشاشة بتدرج أسود (من آخر كلمة إلى أول كلمة)، ثم يكبر ويكبر
-- وهو يختفي تدريجياً حتى يملأ الشاشة ويختفي بالكامل، وبعدها يكمل السكربت.
-- مثال:
-- ForestUI:CreateIntro({ Name = "Forest Hub", Welcome = "Welcome, {player}", Time = 4 })
-- أو داخل النافذة: ForestUI:CreateWindow({ Title = "Forest Hub", Intro = { Welcome = "Welcome", Time = 4 } })
-- الخيارات: Name | Welcome (false = بدون) | Time (ثواني) | Theme | BackgroundColor | TextColor
--          GradientColor (افتراضي أسود) | Font | TextSize | Skippable | Async | OnFinish
-- الدالة توقف السكربت حتى ينتهي الانترو (إلا مع Async = true) وتُرجع { Skip = function }
------------------------------------------------------------------------
local function hasArabic(str)
	local ok, res = pcall(function()
		for _, cp in utf8.codes(str, true) do
			if (cp >= 0x0600 and cp <= 0x06FF) or (cp >= 0x0750 and cp <= 0x077F) or (cp >= 0xFB50 and cp <= 0xFEFF) then return true end
		end
		return false
	end)
	return ok and res == true
end

function ForestUI:CreateIntro(opts)
	if type(opts) == "string" then opts = { Name = opts } end
	if type(opts) ~= "table" then opts = {} end
	self:LoadIcons()

	local theme = type(opts.Theme) == "table" and opts.Theme or ForestUI.Themes[opts.Theme or "Dark Forest"] or ForestUI.Themes["Dark Forest"]
	local name = tostring(opts.Name or "Forest Hub")
	local welcome = opts.Welcome
	if welcome == nil then welcome = "Welcome, {player}" end
	if welcome then
		local lp = Players.LocalPlayer
		welcome = tostring(welcome):gsub("{player}", lp and lp.DisplayName or "Player")
	end
	local total = math.clamp(tonumber(opts.Time) or 4, 1.5, 20)
	local textColor = opts.TextColor or theme.Text
	local blackColor = opts.GradientColor or Color3.new(0, 0, 0)
	local bgColor = opts.BackgroundColor or theme.Background
	local font = opts.Font or Enum.Font.GothamBlack
	local textSize = tonumber(opts.TextSize) or 64
	local rtl = hasArabic(name)

	local old = getGuiParent():FindFirstChild("ForestUIIntro")
	if old then old:Destroy() end
	local gui = create("ScreenGui", { Name = "ForestUIIntro", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true, DisplayOrder = 10000 })
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
	gui.Parent = getGuiParent()

	local backdrop = create("TextButton", { Name = "Backdrop", Text = "", AutoButtonColor = false, BorderSizePixel = 0, BackgroundColor3 = bgColor, Size = UDim2.fromScale(1, 1), Parent = gui })
	create("UIGradient", { Rotation = 90, Color = ColorSequence.new(bgColor:Lerp(Color3.new(0, 0, 0), .35), bgColor), Parent = backdrop })

	local label = create("TextLabel", { Name = "Name", BackgroundTransparency = 1, Font = font, TextSize = textSize, Text = name, TextColor3 = WHITE, TextTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Parent = backdrop })
	local uiscale = create("UIScale", { Scale = .85, Parent = label })
	local grad = create("UIGradient", { Rotation = rtl and 180 or 0, Parent = label })

	local okB, bounds = pcall(function() return TextService:GetTextSize(name, textSize, font, Vector2.new(10000, 10000)) end)
	bounds = okB and bounds or Vector2.new(300, textSize)
	local vp = viewport(gui)
	-- أقصى تكبير: حتى يغطي النص كامل الشاشة
	local factor = math.max(vp.X / math.max(bounds.X, 1), vp.Y / math.max(bounds.Y, 1)) * 1.15

	local welcomeLbl, line
	if welcome and welcome ~= "" then
		welcomeLbl = create("TextLabel", { Name = "Welcome", BackgroundTransparency = 1, Font = F.Medium, TextSize = 18, Text = welcome, TextColor3 = theme.SubText, TextTransparency = 1, AnchorPoint = Vector2.new(.5, 0), Position = UDim2.new(.5, 0, .5, bounds.Y / 2 + 22), Size = UDim2.fromOffset(math.min(vp.X - 40, 600), 24), Parent = backdrop })
		line = create("Frame", { Name = "Line", BorderSizePixel = 0, BackgroundColor3 = theme.Accent, BackgroundTransparency = 1, AnchorPoint = Vector2.new(.5, 0), Position = UDim2.new(.5, 0, .5, bounds.Y / 2 + 12), Size = UDim2.fromOffset(0, 2), Parent = backdrop })
		corner(line, 1)
	end

	-- التدرج الأسود: s = النسبة المظلمة من النص ابتداءً من آخر كلمة نحو أول كلمة
	local BAND = .35
	local function setGradient(s)
		local edge = 1 - s
		local a = math.clamp(edge - BAND, .0001, .9997)
		local b = math.clamp(edge, a + .0001, .9999)
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, textColor), ColorSequenceKeypoint.new(a, textColor),
			ColorSequenceKeypoint.new(b, blackColor), ColorSequenceKeypoint.new(1, blackColor),
		})
	end
	setGradient(.2)

	local skipped, finished = false, false
	if opts.Skippable then backdrop.MouseButton1Click:Connect(function() skipped = true end) end
	local function easeOut(x) return 1 - (1 - x) ^ 3 end
	local function lerp(a, b, x) return a + (b - a) * x end

	local function run()
		local appearT, holdT = total * .28, total * .14
		local growT = total - appearT - holdT
		local t0 = os.clock()
		local logF = math.log(factor)
		while not skipped and alive(gui) do
			local e = os.clock() - t0
			if e >= total then break end
			if e < appearT then
				-- 1) ظهور الاسم في المنتصف
				local x = easeOut(e / appearT)
				label.TextTransparency = 1 - x
				uiscale.Scale = lerp(.85, 1, x)
				setGradient(lerp(0, .22, x))
				if welcomeLbl then
					local w = math.clamp((x - .35) / .65, 0, 1)
					welcomeLbl.TextTransparency = 1 - w
					line.BackgroundTransparency = 1 - w * .9
					line.Size = UDim2.fromOffset(w * math.min(bounds.X * .6, 260), 2)
				end
			elseif e < appearT + holdT then
				-- 2) ثبات خفيف
				local x = (e - appearT) / holdT
				uiscale.Scale = 1 + .03 * x
				label.TextTransparency = 0
			else
				-- 3) يكبر ويكبر ويختفي تدريجياً
				local p = (e - appearT - holdT) / growT
				uiscale.Scale = 1.03 * math.exp(logF * (p ^ 1.5))
				label.TextTransparency = math.clamp(p ^ 1.15, 0, 1)
				setGradient(lerp(.22, 1 + BAND + .05, p ^ .9))
				backdrop.BackgroundTransparency = math.clamp((p - .25) / .75, 0, 1) ^ 1.2
				if welcomeLbl then
					local w = math.clamp(p / .25, 0, 1)
					welcomeLbl.TextTransparency = w
					line.BackgroundTransparency = 1 - (1 - w) * .9
				end
			end
			RunService.Heartbeat:Wait()
		end
		finished = true
		if alive(gui) then gui:Destroy() end
		safe(opts.OnFinish)
	end

	local ctl = { Skip = function() skipped = true end, IsFinished = function() return finished end }
	if opts.Async then
		task.spawn(run)
	else
		run()
	end
	return ctl
end

------------------------------------------------------------------------
-- [1] CreateWindow
-- مثال: local Window = ForestUI:CreateWindow({ Title = "Forest Hub", SubTitle = "by me", Icon = "tree-pine",
--          Theme = "Dark Forest", Size = Vector2.new(580, 400), ToggleKey = Enum.KeyCode.RightShift, Scale = 1 })
------------------------------------------------------------------------
function ForestUI:CreateWindow(opts)
	opts = opts or {}
	self:LoadIcons()

	-- [27] منع التكرار: تدمير النسخة السابقة قبل البناء
	local old = ENV.__ForestUI_Instance
	if old and old.Destroy then pcall(function() old:Destroy(true) end) end
	local parent = getGuiParent()
	local stale = parent:FindFirstChild("ForestUI")
	if stale then stale:Destroy() end

	local themeName = type(opts.Theme) == "string" and ForestUI.Themes[opts.Theme] and opts.Theme or "Dark Forest"
	local theme = ForestUI.Themes[themeName]
	if type(opts.Theme) == "table" then
		theme = opts.Theme
		for k, v in pairs(ForestUI.Themes["Dark Forest"]) do if theme[k] == nil then theme[k] = v end end
		themeName = "Custom"
	end
	-- [31] Intro قبل بناء النافذة (يوقف السكربت حتى ينتهي)
	if opts.Intro then
		local io = type(opts.Intro) == "table" and opts.Intro or {}
		if io.Enabled ~= false then
			local iopts = {}
			for k, v in pairs(io) do iopts[k] = v end
			iopts.Name = iopts.Name or opts.IntroName or opts.Title or "Forest Hub"
			if iopts.Welcome == nil then iopts.Welcome = opts.IntroWelcome end
			iopts.Time = iopts.Time or opts.IntroTime
			iopts.Theme = iopts.Theme or theme
			iopts.Async = false
			self:CreateIntro(iopts)
		end
	end
	local size = opts.Size
	if typeof(size) == "UDim2" then size = Vector2.new(size.X.Offset, size.Y.Offset) end
	size = size or Vector2.new(580, 400)

	local win = setmetatable({
		_iconName = opts.Icon, Maid = Maid.new(), Flags = {}, Tabs = {}, Theme = theme, ThemeName = themeName, _themed = {}, _themedFns = {}, _stops = {},
		ConfigFolder = opts.ConfigFolder or "ForestUI", ConfigName = opts.ConfigName or "default",
		UserScale = opts.Scale or 1, ToggleKey = opts.ToggleKey or Enum.KeyCode.RightShift,
		Visible = true, Minimized = false, ConfirmClose = opts.ConfirmClose ~= false,
		BaseW = size.X, BaseH = size.Y,
	}, Window)
	ENV.__ForestUI_Instance = win

	local gui = create("ScreenGui", { Name = "ForestUI", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true, DisplayOrder = 9999 })
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
	gui.Parent = parent
	win.Gui = gui
	local TOP = 44

	-- ظل متزامن مع النافذة
	local shadow = Effects.DropShadow(gui, 0, .45)
	shadow.Name = "Shadow"
	shadow.Size = UDim2.fromOffset(size.X + 44, size.Y + 44)
	win._shadow = shadow
	win._shadowScale = create("UIScale", { Parent = shadow })

	local main = create("Frame", { Name = "Main", AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(size.X, size.Y), BorderSizePixel = 0, Parent = gui })
	win.Main = main
	corner(main, 12)
	win:Themed(main, "BackgroundColor3", "Background")
	local mstroke = create("UIStroke", { Color = WHITE, Thickness = 1.5, Transparency = .1, Parent = main })
	local mgrad = create("UIGradient", { Parent = mstroke })
	win:ThemedFn(function(t) mgrad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, t.Stroke), ColorSequenceKeypoint.new(.5, t.Sun), ColorSequenceKeypoint.new(1, t.Stroke) }) end)
	win.UIScale = create("UIScale", { Parent = main })
	local bg = create("UIGradient", { Rotation = 90, Parent = main })
	win:ThemedFn(function(t) bg.Color = ColorSequence.new(t.Background, t.Surface:Lerp(t.Background, .4)) end)

	-- طبقة المؤثرات (اليراعات، الأوراق، ندى)
	local fx = create("Frame", { Name = "FX", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 1, Parent = main })
	if opts.Effects ~= false then
		local function add(s) table.insert(win._stops, s) end
		local spin = TweenService:Create(mgrad, TweenInfo.new(8, EASE.Linear, DIR_INOUT, -1), { Rotation = 360 })
		spin:Play()
		add(function() spin:Cancel() end)
		add(Effects.Fireflies(fx, 6, theme.Sun))
		add(Effects.FallingLeaves(fx, 3, theme.Accent))
		add(Effects.DewDrops(fx, 4))
		Effects.InnerLight(fx, theme.Sun, 110)
	end

	-- الشريط العلوي
	local top = create("Frame", { Name = "Topbar", Size = UDim2.new(1, 0, 0, TOP), BorderSizePixel = 0, ZIndex = 3, ClipsDescendants = true, Parent = main })
	corner(top, 12)
	local topFill = create("Frame", { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, -14), BorderSizePixel = 0, BackgroundColor3 = WHITE, Parent = top })
	local topGrad = create("UIGradient", { Parent = top })
	local fillGrad = create("UIGradient", { Parent = topFill })
	win:ThemedFn(function(t)
		top.BackgroundColor3 = WHITE
		topFill.BackgroundColor3 = WHITE
		topGrad.Color = ColorSequence.new(t.Wood, t.Surface)
		fillGrad.Color = ColorSequence.new(t.Wood, t.Surface)
	end)
	local aurora = create("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0, BackgroundColor3 = WHITE, ZIndex = 4, Parent = top })
	if opts.Effects ~= false then
		table.insert(win._stops, Effects.Aurora(aurora, ColorSequence.new({ ColorSequenceKeypoint.new(0, theme.AccentDark), ColorSequenceKeypoint.new(.5, theme.Sun), ColorSequenceKeypoint.new(1, theme.AccentDark) }), 3.5))
		table.insert(win._stops, Effects.SunRay(top, theme.Sun, 4))
	end
	local logo = create("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 14, .5, 0), Size = UDim2.fromOffset(22, 22), ZIndex = 5, Parent = top })
	win:Themed(logo, "ImageColor3", "Sun")
	applyIcon(logo, opts.Icon or "tree-pine", "F")
	win._titleLabel = create("TextLabel", { BackgroundTransparency = 1, Font = F.Bold, TextSize = 15, TextXAlignment = LEFT, Text = tostring(opts.Title or "ForestUI"), Position = UDim2.fromOffset(46, 6), Size = UDim2.new(1, -150, 0, 18), ZIndex = 5, Parent = top })
	win:Themed(win._titleLabel, "TextColor3", "Text")
	win._subLabel = create("TextLabel", { BackgroundTransparency = 1, Font = F.Regular, TextSize = 11, TextXAlignment = LEFT, Text = tostring(opts.SubTitle or ""), Position = UDim2.fromOffset(46, 24), Size = UDim2.new(1, -150, 0, 14), ZIndex = 5, Parent = top })
	win:Themed(win._subLabel, "TextColor3", "SubText")

	local function topBtn(text, offset, onClick, hoverKey)
		local b = create("TextButton", { Text = text, AutoButtonColor = false, Font = F.Bold, TextSize = 14, BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, offset, .5, 0), Size = UDim2.fromOffset(28, 28), ZIndex = 6, Parent = top })
		corner(b, 8)
		win:Themed(b, "TextColor3", "Text")
		b.MouseEnter:Connect(function() b.BackgroundColor3 = win.Theme[hoverKey] tween(b, { BackgroundTransparency = .55 }, .15) end)
		b.MouseLeave:Connect(function() tween(b, { BackgroundTransparency = 1 }, .15) end)
		win.Maid:Add(b.MouseButton1Click:Connect(onClick))
		return b
	end
	topBtn("✕", -10, function() win:Close() end, "Danger")
	topBtn("–", -42, function() win:Minimize() end, "Accent")

	-- الجسم: الشريط الجانبي + المحتوى
	local body = create("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, TOP), Size = UDim2.new(1, 0, 1, -TOP), ClipsDescendants = true, ZIndex = 2, Parent = main })
	win.Body = body
	local side = create("Frame", { Name = "Sidebar", BackgroundTransparency = .25, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 4), Size = UDim2.new(0, 152, 1, -12), Parent = body })
	corner(side, 10)
	win:Themed(side, "BackgroundColor3", "Surface")
	local sst = create("UIStroke", { Thickness = 1, Transparency = .6, Parent = side })
	win:Themed(sst, "Color", "Stroke")
	local listTop = 8
	if opts.Search ~= false then
		local sb = create("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 28), BorderSizePixel = 0, Parent = side })
		corner(sb, 8)
		win:Themed(sb, "BackgroundColor3", "Background")
		local sbi = create("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 8, .5, 0), Size = UDim2.fromOffset(14, 14), Parent = sb })
		win:Themed(sbi, "ImageColor3", "SubText")
		applyIcon(sbi, "search", "?")
		local box = create("TextBox", { BackgroundTransparency = 1, Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -34, 1, 0), Text = "", PlaceholderText = "Search tabs...", ClearTextOnFocus = false, Font = F.Regular, TextSize = 12, TextXAlignment = LEFT, Parent = sb })
		win:Themed(box, "TextColor3", "Text")
		win:Themed(box, "PlaceholderColor3", "SubText")
		win.Maid:Add(box:GetPropertyChangedSignal("Text"):Connect(function()
			local q = string.lower(box.Text)
			for _, t in ipairs(win.Tabs) do t._button.Visible = q == "" or string.find(string.lower(t.Name), q, 1, true) ~= nil end
		end))
		listTop = 44
	end
	local tabList = create("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, listTop), Size = UDim2.new(1, 0, 1, -listTop - 4), ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = side })
	create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabList })
	create("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 2), Parent = tabList })
	win._tabList = tabList

	local pages = create("Frame", { Name = "Content", BackgroundTransparency = .35, BorderSizePixel = 0, Position = UDim2.fromOffset(168, 4), Size = UDim2.new(1, -176, 1, -12), ClipsDescendants = true, Parent = body })
	corner(pages, 10)
	win:Themed(pages, "BackgroundColor3", "Surface")
	local pst = create("UIStroke", { Thickness = 1, Transparency = .6, Parent = pages })
	win:Themed(pst, "Color", "Stroke")
	win._pages = pages

	-- التلميحات
	local tip = create("Frame", { Name = "Tooltip", Visible = false, AutomaticSize = Enum.AutomaticSize.XY, BorderSizePixel = 0, ZIndex = 100, Parent = gui })
	corner(tip, 6)
	win:Themed(tip, "BackgroundColor3", "Surface2")
	local tstr = create("UIStroke", { Thickness = 1, Transparency = .3, Parent = tip })
	win:Themed(tstr, "Color", "Accent")
	create("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9), Parent = tip })
	local tl = create("TextLabel", { BackgroundTransparency = 1, Font = F.Medium, TextSize = 12, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(0, 0, 0, 0), TextXAlignment = LEFT, ZIndex = 101, Parent = tip })
	create("UISizeConstraint", { MaxSize = Vector2.new(240, 300), Parent = tl })
	win:Themed(tl, "TextColor3", "Text")
	win._tip, win._tipLabel = tip, tl

	-- حاوية الإشعارات (أسفل اليمين)
	local nh = create("Frame", { Name = "Notifications", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.new(0, 320, 1, 0), ZIndex = 90, Parent = gui })
	create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom, Parent = nh })
	win._notifyHolder = nh
	win._notifyScale = create("UIScale", { Parent = nh })

	-- [28] سحب النافذة
	makeDraggable(win.Maid, top, main, gui)

	-- [29] التجاوب
	win:_updateScale()
	win.Maid:Add(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() win:_updateScale() win:_clamp() end))
	win.Maid:Add(main:GetPropertyChangedSignal("Position"):Connect(function() win:_syncShadow() end))
	win.Maid:Add(main:GetPropertyChangedSignal("Size"):Connect(function() win:_syncShadow() end))
	win.Maid:Add(main:GetPropertyChangedSignal("Visible"):Connect(function() win:_syncShadow() end))

	-- مفتاح إظهار/إخفاء الواجهة
	win.Maid:Add(UserInputService.InputBegan:Connect(function(input, gp)
		if gp or win._listening or not win.ToggleKey then return end
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == win.ToggleKey then win:Toggle() end
	end))

	-- زر الفتح العائم (قابل للتخصيص بالكامل) — راجع Window:SetOpenButton
	local mb = opts.MobileButton
	if type(mb) ~= "table" then mb = { Enabled = mb } end
	if mb.Enabled == nil then mb.Enabled = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled end
	win._openOpts = mb
	if mb.Enabled then win:SetOpenButton({}) end

	Animations.PopIn(main, .45)
	return win
end

-- اختصار: إشعار على آخر نافذة منشأة
-- مثال: ForestUI:Notify({ Title = "Hi", Content = "..." })
function ForestUI:Notify(opts)
	local w = ENV.__ForestUI_Instance
	if w then return w:Notify(opts) end
end

return ForestUI
