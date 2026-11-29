--!strict
--[[
  Fluent2 Icons — vector icons drawn from Roblox GUI primitives.
  No external image assets: every icon is a Frame composition (lines/arcs),
  so it renders identically in light/dark themes and at any size.

  Usage:
    local icon = Icons.get("chevron-down", 20, color3)  -- returns Frame
    icon.Parent = someFrame
]]

local Icons = {}

export type IconName = string

-- Helper: a line segment from (x1,y1) to (x2,y2) in a 24x24 design grid,
-- rendered into a container of `size` px.
local function line(container: Frame, x1: number, y1: number, x2: number, y2: number, thickness: number, color: Color3, scale: number)
	local dx = x2 - x1
	local dy = y2 - y1
	local len = math.sqrt(dx * dx + dy * dy)
	local seg = Instance.new("Frame")
	seg.BackgroundColor3 = color
	seg.BorderSizePixel = 0
	seg.AnchorPoint = Vector2.new(0.5, 0.5)
	seg.Size = UDim2.fromOffset(math.max(len * scale, 1), thickness * scale)
	seg.Position = UDim2.fromOffset((x1 + x2) / 2 * scale, (y1 + y2) / 2 * scale)
	seg.Rotation = math.deg(math.atan2(dy, dx))
	seg.Name = "seg"
	seg.Parent = container
	return seg
end

-- Helper: circle (ring or filled) centered at cx,cy with radius r (24-grid)
local function circle(container: Frame, cx: number, cy: number, r: number, thickness: number, color: Color3, scale: number, filled: boolean?)
	local c = Instance.new("Frame")
	c.BackgroundColor3 = color
	c.BorderSizePixel = 0
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	local d = r * 2 * scale
	c.Size = UDim2.fromOffset(d, d)
	c.Position = UDim2.fromOffset(cx * scale, cy * scale)
	c.Name = "circle"
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = c
	if not filled then
		c.BackgroundTransparency = 1
		local stroke = Instance.new("UIStroke")
		stroke.Color = color
		stroke.Thickness = math.max(thickness * scale, 1)
		stroke.Parent = c
	end
	c.Parent = container
	return c
end

-- Helper: filled dot
local function dot(container: Frame, cx: number, cy: number, r: number, color: Color3, scale: number)
	return circle(container, cx, cy, r, 0, color, scale, true)
end

type Builder = (container: Frame, color: Color3, scale: number) -> ()

local builders: { [IconName]: Builder } = {}

local function def(name: IconName, fn: Builder)
	builders[name] = fn
end

-- chevrons: 8x8 chevron centered in grid, opening per direction
def("chevron-down", function(c, col, s)
	line(c, 7, 10, 12, 15, 2, col, s)
	line(c, 12, 15, 17, 10, 2, col, s)
end)
def("chevron-up", function(c, col, s)
	line(c, 7, 14, 12, 9, 2, col, s)
	line(c, 12, 9, 17, 14, 2, col, s)
end)
def("chevron-left", function(c, col, s)
	line(c, 14, 7, 9, 12, 2, col, s)
	line(c, 9, 12, 14, 17, 2, col, s)
end)
def("chevron-right", function(c, col, s)
	line(c, 10, 7, 15, 12, 2, col, s)
	line(c, 15, 12, 10, 17, 2, col, s)
end)

def("check", function(c, col, s)
	line(c, 5, 12.5, 10, 17.5, 2.2, col, s)
	line(c, 10, 17.5, 19, 7, 2.2, col, s)
end)

def("close", function(c, col, s)
	line(c, 6, 6, 18, 18, 2.2, col, s)
	line(c, 18, 6, 6, 18, 2.2, col, s)
end)

def("plus", function(c, col, s)
	line(c, 12, 5, 12, 19, 2.2, col, s)
	line(c, 5, 12, 19, 12, 2.2, col, s)
end)

def("minus", function(c, col, s)
	line(c, 5, 12, 19, 12, 2.2, col, s)
end)

def("arrow-right", function(c, col, s)
	line(c, 4, 12, 20, 12, 2, col, s)
	line(c, 14, 6, 20, 12, 2, col, s)
	line(c, 20, 12, 14, 18, 2, col, s)
end)
def("arrow-left", function(c, col, s)
	line(c, 20, 12, 4, 12, 2, col, s)
	line(c, 10, 6, 4, 12, 2, col, s)
	line(c, 4, 12, 10, 18, 2, col, s)
end)
def("arrow-up", function(c, col, s)
	line(c, 12, 20, 12, 4, 2, col, s)
	line(c, 6, 10, 12, 4, 2, col, s)
	line(c, 12, 4, 18, 10, 2, col, s)
end)
def("arrow-down", function(c, col, s)
	line(c, 12, 4, 12, 20, 2, col, s)
	line(c, 6, 14, 12, 20, 2, col, s)
	line(c, 12, 20, 18, 14, 2, col, s)
end)

def("search", function(c, col, s)
	circle(c, 10.5, 10.5, 6, 2, col, s, false)
	line(c, 15, 15, 20, 20, 2.4, col, s)
end)

def("dismiss", function(c, col, s)
	line(c, 6, 6, 18, 18, 2.2, col, s)
	line(c, 18, 6, 6, 18, 2.2, col, s)
end)

def("more-horizontal", function(c, col, s)
	dot(c, 6, 12, 1.7, col, s)
	dot(c, 12, 12, 1.7, col, s)
	dot(c, 18, 12, 1.7, col, s)
end)
def("more-vertical", function(c, col, s)
	dot(c, 12, 6, 1.7, col, s)
	dot(c, 12, 12, 1.7, col, s)
	dot(c, 12, 18, 1.7, col, s)
end)

def("add-circle", function(c, col, s)
	circle(c, 12, 12, 8, 2, col, s, false)
	line(c, 12, 8.5, 12, 15.5, 2, col, s)
	line(c, 8.5, 12, 15.5, 12, 2, col, s)
end)
def("remove-circle", function(c, col, s)
	circle(c, 12, 12, 8, 2, col, s, false)
	line(c, 8.5, 12, 15.5, 12, 2, col, s)
end)

def("checkbox-checked", function(c, col, s)
	-- rounded square + check
	local box = Instance.new("Frame")
	box.BackgroundColor3 = col
	box.BorderSizePixel = 0
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Size = UDim2.fromOffset(16 * s, 16 * s)
	box.Position = UDim2.fromOffset(12 * s, 12 * s)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 2 * s)
	corner.Parent = box
	box.Parent = c
	-- check drawn in white on top
	local white = Color3.new(1, 1, 1)
	line(box, 4, 8.5, 7, 11.5, 2, white, s * (16 / 16))
	line(box, 7, 11.5, 12.5, 5.5, 2, white, s * (16 / 16))
end)

def("person", function(c, col, s)
	dot(c, 12, 8, 3.6, col, s)
	-- shoulders arc approximated with a wide rounded frame
	local body = Instance.new("Frame")
	body.BackgroundColor3 = col
	body.BorderSizePixel = 0
	body.AnchorPoint = Vector2.new(0.5, 0)
	body.Size = UDim2.fromOffset(13 * s, 9 * s)
	body.Position = UDim2.fromOffset(12 * s, 14 * s)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = body
	-- clip bottom half: cover with transparent? we keep as full pill top; acceptable silhouette
	body.Parent = c
end)

def("settings", function(c, col, s)
	circle(c, 12, 12, 3.2, 2, col, s, false)
	for i = 0, 3 do
		local ang = math.rad(45 + i * 90)
		local x1 = 12 + math.cos(ang) * 6.5
		local y1 = 12 + math.sin(ang) * 6.5
		local x2 = 12 + math.cos(ang) * 9.5
		local y2 = 12 + math.sin(ang) * 9.5
		line(c, x1, y1, x2, y2, 2.4, col, s)
	end
end)

def("warning", function(c, col, s)
	-- triangle outline + exclamation
	line(c, 12, 4.5, 4, 19, 2, col, s)
	line(c, 4, 19, 20, 19, 2, col, s)
	line(c, 20, 19, 12, 4.5, 2, col, s)
	line(c, 12, 10, 12, 14.5, 2, col, s)
	dot(c, 12, 17, 1.2, col, s)
end)

def("error-circle", function(c, col, s)
	circle(c, 12, 12, 8, 2, col, s, false)
	line(c, 9, 9, 15, 15, 2, col, s)
	line(c, 15, 9, 9, 15, 2, col, s)
end)

def("success-circle", function(c, col, s)
	circle(c, 12, 12, 8, 2, col, s, false)
	line(c, 8, 12.5, 11, 15.5, 2, col, s)
	line(c, 11, 15.5, 16.5, 9, 2, col, s)
end)

def("info-circle", function(c, col, s)
	circle(c, 12, 12, 8, 2, col, s, false)
	dot(c, 12, 7.5, 1.3, col, s)
	line(c, 12, 11, 12, 16.5, 2.2, col, s)
end)

def("calendar", function(c, col, s)
	local box = Instance.new("Frame")
	box.BackgroundColor3 = Color3.new(1, 1, 1)
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Size = UDim2.fromOffset(16 * s, 15 * s)
	box.Position = UDim2.fromOffset(12 * s, 13 * s)
	local stroke = Instance.new("UIStroke")
	stroke.Color = col
	stroke.Thickness = math.max(2 * s, 1)
	stroke.Parent = box
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 2 * s)
	corner.Parent = box
	box.Parent = c
	line(c, 7, 4.5, 7, 9, 2, col, s)
	line(c, 17, 4.5, 17, 9, 2, col, s)
	line(c, 4.5, 10.5, 19.5, 10.5, 2, col, s)
end)

def("clock", function(c, col, s)
	circle(c, 12, 12, 8, 2, col, s, false)
	line(c, 12, 12, 12, 7.5, 2, col, s)
	line(c, 12, 12, 15.5, 14, 2, col, s)
end)

def("drag", function(c, col, s)
	for _, y in ipairs({ 8, 12, 16 }) do
		dot(c, 9, y, 1.3, col, s)
		dot(c, 15, y, 1.3, col, s)
	end
end)

def("filter", function(c, col, s)
	line(c, 4.5, 6.5, 19.5, 6.5, 2, col, s)
	line(c, 7, 12, 17, 12, 2, col, s)
	line(c, 9.5, 17.5, 14.5, 17.5, 2, col, s)
end)

def("mail", function(c, col, s)
	local box = Instance.new("Frame")
	box.BackgroundColor3 = Color3.new(1, 1, 1)
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Size = UDim2.fromOffset(18 * s, 13 * s)
	box.Position = UDim2.fromOffset(12 * s, 12 * s)
	local stroke = Instance.new("UIStroke")
	stroke.Color = col
	stroke.Thickness = math.max(2 * s, 1)
	stroke.Parent = box
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 2 * s)
	corner.Parent = box
	box.Parent = c
	line(c, 5.5, 7, 12, 12.5, 2, col, s)
	line(c, 18.5, 7, 12, 12.5, 2, col, s)
end)

def("star", function(c, col, s)
	-- 5-point star as two overlapping triangles (approx)
	line(c, 12, 4, 6.5, 19, 2, col, s)
	line(c, 6.5, 19, 19, 10.5, 2, col, s)
	line(c, 19, 10.5, 5, 10.5, 2, col, s)
	line(c, 5, 10.5, 15, 19.5, 2, col, s)
	line(c, 15, 19.5, 12, 4, 2, col, s)
end)

def("star-filled", function(c, col, s)
	-- simple diamond-ish filled star: rotated square + corners
	local mid = Instance.new("Frame")
	mid.BackgroundColor3 = col
	mid.BorderSizePixel = 0
	mid.AnchorPoint = Vector2.new(0.5, 0.5)
	mid.Size = UDim2.fromOffset(9 * s, 9 * s)
	mid.Position = UDim2.fromOffset(12 * s, 12 * s)
	mid.Rotation = 45
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 1.5 * s)
	corner.Parent = mid
	mid.Parent = c
	local top = Instance.new("Frame")
	top.BackgroundColor3 = col
	top.BorderSizePixel = 0
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Size = UDim2.fromOffset(5 * s, 6 * s)
	top.Position = UDim2.fromOffset(12 * s, 4 * s)
	top.Parent = c
end)

def("refresh", function(c, col, s)
	circle(c, 12, 12, 7, 2, col, s, false)
	-- arrow head at top
	line(c, 8.5, 7, 12, 4.5, 2, col, s)
	line(c, 12, 4.5, 15.5, 7, 2, col, s)
end)

def("external-link", function(c, col, s)
	line(c, 5, 19, 19, 19, 2, col, s)
	line(c, 5, 19, 5, 8, 2, col, s)
	line(c, 5, 8, 14, 8, 2, col, s)
	line(c, 14, 8, 14, 4, 2, col, s)
	line(c, 14, 4, 20, 4, 2, col, s)
	line(c, 20, 4, 20, 10, 2, col, s)
	line(c, 20, 10, 14, 10, 2, col, s)
end)

def("home", function(c, col, s)
	line(c, 4.5, 12, 12, 4.5, 2, col, s)
	line(c, 12, 4.5, 19.5, 12, 2, col, s)
	line(c, 6.5, 11, 6.5, 19.5, 2, col, s)
	line(c, 17.5, 11, 17.5, 19.5, 2, col, s)
	line(c, 6.5, 19.5, 17.5, 19.5, 2, col, s)
end)

def("folder", function(c, col, s)
	local tab = Instance.new("Frame")
	tab.BackgroundColor3 = col
	tab.BorderSizePixel = 0
	tab.AnchorPoint = Vector2.new(0, 0.5)
	tab.Size = UDim2.fromOffset(8 * s, 4 * s)
	tab.Position = UDim2.fromOffset(4 * s, 7 * s)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 1.5 * s)
	corner.Parent = tab
	tab.Parent = c
	local body = Instance.new("Frame")
	body.BackgroundColor3 = Color3.new(1, 1, 1)
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.AnchorPoint = Vector2.new(0.5, 0)
	body.Size = UDim2.fromOffset(16 * s, 11 * s)
	body.Position = UDim2.fromOffset(12 * s, 9 * s)
	local stroke = Instance.new("UIStroke")
	stroke.Color = col
	stroke.Thickness = math.max(2 * s, 1)
	stroke.Parent = body
	local corner2 = Instance.new("UICorner")
	corner2.CornerRadius = UDim.new(0, 2 * s)
	corner2.Parent = body
	body.Parent = c
end)

def("document", function(c, col, s)
	local body = Instance.new("Frame")
	body.BackgroundColor3 = Color3.new(1, 1, 1)
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Size = UDim2.fromOffset(14 * s, 17 * s)
	body.Position = UDim2.fromOffset(12 * s, 12 * s)
	local stroke = Instance.new("UIStroke")
	stroke.Color = col
	stroke.Thickness = math.max(2 * s, 1)
	stroke.Parent = body
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 2 * s)
	corner.Parent = body
	body.Parent = c
	for i = 0, 2 do
		line(c, 9, 9 + i * 3, 15, 9 + i * 3, 1.6, col, s)
	end
end)

def("image", function(c, col, s)
	local body = Instance.new("Frame")
	body.BackgroundColor3 = Color3.new(1, 1, 1)
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Size = UDim2.fromOffset(18 * s, 15 * s)
	body.Position = UDim2.fromOffset(12 * s, 12 * s)
	local stroke = Instance.new("UIStroke")
	stroke.Color = col
	stroke.Thickness = math.max(2 * s, 1)
	stroke.Parent = body
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 2 * s)
	corner.Parent = body
	body.Parent = c
	dot(c, 9, 9.5, 1.8, col, s)
	-- mountain
	line(c, 6, 16, 11, 11, 2, col, s)
	line(c, 11, 11, 15, 15, 2, col, s)
	line(c, 15, 15, 17, 13.5, 2, col, s)
	line(c, 17, 13.5, 19, 16, 2, col, s)
end)

def("send", function(c, col, s)
	line(c, 20, 4, 4, 11.5, 2, col, s)
	line(c, 20, 4, 11, 20, 2, col, s)
	line(c, 20, 4, 11.5, 13.5, 2, col, s)
	line(c, 4, 11.5, 11.5, 13.5, 2, col, s)
end)

def("eye", function(c, col, s)
	-- lens as two arcs approximated by rotated ellipses: use diamond outline
	line(c, 3.5, 12, 8, 7, 2, col, s)
	line(c, 8, 7, 16, 7, 2, col, s)
	line(c, 16, 7, 20.5, 12, 2, col, s)
	line(c, 20.5, 12, 16, 17, 2, col, s)
	line(c, 16, 17, 8, 17, 2, col, s)
	line(c, 8, 17, 3.5, 12, 2, col, s)
	dot(c, 12, 12, 2.4, col, s)
end)

def("lock", function(c, col, s)
	local body = Instance.new("Frame")
	body.BackgroundColor3 = col
	body.BorderSizePixel = 0
	body.AnchorPoint = Vector2.new(0.5, 0)
	body.Size = UDim2.fromOffset(13 * s, 9 * s)
	body.Position = UDim2.fromOffset(12 * s, 12 * s)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 2 * s)
	corner.Parent = body
	body.Parent = c
	-- shackle
	line(c, 8.5, 12, 8.5, 8.5, 2.2, col, s)
	line(c, 8.5, 8.5, 15.5, 8.5, 2.2, col, s)
	line(c, 15.5, 8.5, 15.5, 12, 2.2, col, s)
end)

def("play", function(c, col, s)
	line(c, 8, 5.5, 19, 12, 2.6, col, s)
	line(c, 19, 12, 8, 18.5, 2.6, col, s)
	line(c, 8, 18.5, 8, 5.5, 2.6, col, s)
end)

def("pause", function(c, col, s)
	line(c, 9, 5.5, 9, 18.5, 3, col, s)
	line(c, 15, 5.5, 15, 18.5, 3, col, s)
end)

def("copy", function(c, col, s)
	local b1 = Instance.new("Frame")
	b1.BackgroundColor3 = Color3.new(1, 1, 1)
	b1.BackgroundTransparency = 1
	b1.BorderSizePixel = 0
	b1.AnchorPoint = Vector2.new(0.5, 0.5)
	b1.Size = UDim2.fromOffset(11 * s, 11 * s)
	b1.Position = UDim2.fromOffset(10 * s, 10 * s)
	local st1 = Instance.new("UIStroke")
	st1.Color = col
	st1.Thickness = math.max(2 * s, 1)
	st1.Parent = b1
	local c1 = Instance.new("UICorner")
	c1.CornerRadius = UDim.new(0, 2 * s)
	c1.Parent = b1
	b1.Parent = c
	local b2 = Instance.new("Frame")
	b2.BackgroundColor3 = Color3.new(1, 1, 1)
	b2.BackgroundTransparency = 1
	b2.BorderSizePixel = 0
	b2.AnchorPoint = Vector2.new(0.5, 0.5)
	b2.Size = UDim2.fromOffset(11 * s, 11 * s)
	b2.Position = UDim2.fromOffset(14 * s, 14 * s)
	local st2 = Instance.new("UIStroke")
	st2.Color = col
	st2.Thickness = math.max(2 * s, 1)
	st2.Transparency = 0.3
	st2.Parent = b2
	local c2 = Instance.new("UICorner")
	c2.CornerRadius = UDim.new(0, 2 * s)
	c2.Parent = b2
	b2.ZIndex = 0
	b2.Parent = c
end)

def("trash", function(c, col, s)
	line(c, 5, 7, 19, 7, 2, col, s)
	line(c, 9.5, 7, 9.5, 5, 2, col, s)
	line(c, 14.5, 7, 14.5, 5, 2, col, s)
	line(c, 6.5, 7, 7.5, 19.5, 2, col, s)
	line(c, 7.5, 19.5, 16.5, 19.5, 2, col, s)
	line(c, 16.5, 19.5, 17.5, 7, 2, col, s)
	line(c, 10, 10, 10, 16.5, 1.8, col, s)
	line(c, 14, 10, 14, 16.5, 1.8, col, s)
end)

-- Known icon names (for autocomplete / validation)
Icons.names = {}
for name in pairs(builders) do
	table.insert(Icons.names, name)
end
table.sort(Icons.names)

-- Build an icon Frame of `size` px with the given color.
-- Falls back to a small filled square if the name is unknown.
function Icons.get(name: IconName, size: number, color: Color3): Frame
	local container = Instance.new("Frame")
	container.Name = "Icon_" .. name
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.Size = UDim2.fromOffset(size, size)
	container.ClipsDescendants = true

	local builder = builders[name]
	local scale = size / 24
	if builder then
		builder(container, color, scale)
	else
		-- fallback: dot
		dot(container, 12, 12, 6, color, scale)
	end
	return container
end

-- Convenience: set the color of an existing icon frame (re-tints all segments).
function Icons.setColor(icon: Frame, color: Color3)
	for _, desc in ipairs(icon:GetDescendants()) do
		if desc:IsA("Frame") then
			desc.BackgroundColor3 = color
		elseif desc:IsA("UIStroke") then
			desc.Color = color
		end
	end
end

function Icons.has(name: IconName): boolean
	return builders[name] ~= nil
end

return Icons
