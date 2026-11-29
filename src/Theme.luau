--!strict
--[[
  Fluent2 Theme — resolves design tokens for light/dark mode.
  All color/typography/spacing lookups go through the theme; components never
  hardcode hex values or px.
]]

local Tokens = require(script.Parent.Tokens)

local Theme = {}
Theme.__index = Theme

local cache: { [string]: Theme } = {}
local defaultMode = "light"

-- "#rrggbb" | "rgba(r, g, b, a)" | "rgb(r, g, b)" | "transparent" -> Color3, alpha(0..1)
local function parseColorString(str: string): (Color3, number)
	if str == "transparent" then
		return Color3.new(0, 0, 0), 0
	end
	local r, g, b = str:match("^#(%x%x)(%x%x)(%x%x)$")
	if r then
		return Color3.fromRGB(tonumber(r, 16) :: number, tonumber(g, 16) :: number, tonumber(b, 16) :: number), 1
	end
	local rr, gg, bb, aa = str:match("^rgba?%((%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*,?%s*([%d%.]*)%)$")
	if rr then
		local alpha = tonumber(aa)
		return Color3.fromRGB(tonumber(rr) :: number, tonumber(gg) :: number, tonumber(bb) :: number), alpha or 1
	end
	warn("[Fluent2] unparseable color: " .. str)
	return Color3.fromRGB(255, 0, 255), 1
end

Theme.parseColor = parseColorString

local WEIGHT_CANDIDATES: { [number]: { string } } = {
	[400] = { "Gotham", "SourceSans" },
	[500] = { "GothamMedium", "Gotham", "SourceSans" },
	[600] = { "GothamSemibold", "GothamMedium", "GothamBold", "Gotham" },
	[700] = { "GothamBold", "GothamBlack", "Gotham" },
}

local fontCache: { [number]: Enum.Font } = {}

function Theme.fontForWeight(weight: number): Enum.Font
	local cached = fontCache[weight]
	if cached then
		return cached
	end
	local candidates = WEIGHT_CANDIDATES[weight] or WEIGHT_CANDIDATES[400] :: { string }
	local resolved: Enum.Font? = nil
	for _, name in ipairs(candidates) do
		local ok, enumItem = pcall(function()
			return Enum.Font[name]
		end)
		if ok and enumItem then
			resolved = enumItem
			break
		end
	end
	if not resolved then
		resolved = Enum.Font.SourceSans
	end
	fontCache[weight] = resolved
	return resolved
end

function Theme.get(mode: any): Theme
	if typeof(mode) == "table" and getmetatable(mode) == Theme then
		return mode :: Theme
	end
	local key = if mode == "dark" then "dark" else "light"
	local found = cache[key]
	if not found then
		found = setmetatable({}, Theme) :: any
		found.Mode = key
		found.Colors = Tokens.colors[key]
		found.Shadows = Tokens.shadows[key]
		found._colorCache = {}
		cache[key] = found
	end
	return found
end

function Theme.setDefault(mode: string)
	defaultMode = if mode == "dark" then "dark" else "light"
end

function Theme.getDefault(): Theme
	return Theme.get(defaultMode)
end

-- Color token -> Color3, alpha
function Theme.color(self: Theme, name: string): (Color3, number)
	local entry = self._colorCache[name]
	if entry then
		return entry[1], entry[2]
	end
	local str = self.Colors[name]
	if not str then
		warn("[Fluent2] unknown color token: " .. tostring(name))
		str = "#ff00ff"
	end
	local col, alpha = parseColorString(str)
	self._colorCache[name] = { col, alpha }
	return col, alpha
end

-- transparency (1 - alpha) for BackgroundTransparency / TextTransparency
function Theme.transparency(self: Theme, name: string): number
	local _, alpha = self:color(name)
	return 1 - alpha
end

-- px helper: accepts number, "14px", "4"
function Theme.px(_self: Theme, value: any): number
	if type(value) == "number" then
		return value
	end
	local n = tonumber(tostring(value):match("[%d%.]+"))
	return n or 0
end

-- radius token: "borderRadiusMedium" or "Medium" -> px
function Theme.radius(self: Theme, name: string): number
	local key = name
	if Tokens.borderRadius[key] == nil then
		key = "borderRadius" .. name
	end
	local v = Tokens.borderRadius[key]
	if v == nil then
		warn("[Fluent2] unknown radius token: " .. tostring(name))
		return 0
	end
	return self:px(v)
end

-- spacing: full token name ("spacingHorizontalM") or short ("hM"/"vM"/"m")
function Theme.spacing(self: Theme, name: string): number
	local t = Tokens.spacing
	local v = t[name]
	if v == nil and #name <= 8 then
		v = t["spacingHorizontal" .. name] or t["spacingVertical" .. name] or t[name]
	end
	if v == nil then
		warn("[Fluent2] unknown spacing token: " .. tostring(name))
		return 0
	end
	return self:px(v)
end

function Theme.fontSize(self: Theme, name: string): number
	local v = Tokens.fontSize[name]
	if not v then
		warn("[Fluent2] unknown fontSize token: " .. tostring(name))
		return 14
	end
	return self:px(v)
end

function Theme.duration(self: Theme, name: string): number
	local v = Tokens.duration[name]
	if not v then
		return 0.15
	end
	-- "150ms" -> seconds
	return self:px(v) / 1000
end

-- typography style -> {fontSize, lineHeight, weight, font}
function Theme.typography(self: Theme, name: string): { fontSize: number, lineHeight: number, weight: number, font: Enum.Font }
	local t = Tokens.typography[name]
	if not t then
		warn("[Fluent2] unknown typography token: " .. tostring(name))
		t = Tokens.typography.body1
	end
	local fontSize = self:px(Tokens.fontSize[t.fontSize] or "14px")
	local lineHeight = self:px(Tokens.lineHeight[t.lineHeight] or "20px")
	local weight = Tokens.fontWeight[t.fontWeight] or 400
	return {
		fontSize = fontSize,
		lineHeight = lineHeight,
		weight = weight,
		font = Theme.fontForWeight(weight),
	}
end

-- shadow spec: "shadow16" -> {ambient, key, blur, offsetY, keyBlur, ambientBlur}
function Theme.shadow(self: Theme, name: string): any
	return self.Shadows[name] or self.Shadows.shadow16
end

return Theme
