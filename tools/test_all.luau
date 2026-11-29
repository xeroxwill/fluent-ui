--!strict
--[[
  Fluent2 smoke tests — run inside the bundled mock environment.
  Exercises: tokens, theme, provider, and every component's .new() + Set + Destroy.
]]

local failures: { string } = {}
local passes = 0

local function ok(name: string, fn: () -> any): any
	local success, result = pcall(fn)
	if success then
		passes += 1
		return result
	else
		table.insert(failures, name .. " → " .. tostring(result))
		return nil
	end
end

local function check(name: string, cond: boolean, msg: string?)
	if cond then
		passes += 1
	else
		table.insert(failures, name .. (msg and (" → " .. msg) or " → assertion failed"))
	end
end

---------------------------------------------------------------- tokens --
ok("Tokens.load", function()
	local Tokens = __require("Tokens")
	check("Tokens.colors.light", type(Tokens.colors.light) == "table")
	check("Tokens.colors.dark", type(Tokens.colors.dark) == "table")
	local n = 0
	for _ in pairs(Tokens.colors.light) do
		n += 1
	end
	check("Tokens.colors.count", n >= 300, "got " .. n)
	check("Tokens.borderRadius", Tokens.borderRadius.borderRadiusMedium ~= nil)
	check("Tokens.spacing", Tokens.spacing.m ~= nil)
	check("Tokens.fontSize", Tokens.fontSize.fontSizeBase300 ~= nil)
	check("Tokens.duration", Tokens.duration.durationFaster ~= nil)
	check("Tokens.typography", Tokens.typography.body1 ~= nil)
	check("Tokens.lineHeight", Tokens.lineHeight.lineHeightBase300 ~= nil)
	check("Tokens.fontWeight", Tokens.fontWeight.fontWeightSemibold ~= nil)
	check("Tokens.shadows", Tokens.shadows.light.shadow16 ~= nil)
	return true
end)

---------------------------------------------------------------- theme --
local lightTheme = ok("Theme.get(light)", function()
	local Theme = __require("TokenTheme" == "x" and "x" or "Theme")
	return Theme.get("light")
end)

local darkTheme = ok("Theme.get(dark)", function()
	local Theme = __require("Theme")
	return Theme.get("dark")
end)

if lightTheme then
	ok("Theme.color", function()
		local col, alpha = lightTheme:color("colorBrandBackground")
		check("Theme.color.alpha", alpha > 0 and alpha <= 1, tostring(alpha))
		check("Theme.color.R", col.R >= 0 and col.R <= 1)
		return true
	end)
	ok("Theme.radius", function()
		local r = lightTheme:radius("borderRadiusMedium")
		check("Theme.radius.value", r == 4, tostring(r))
		return true
	end)
	ok("Theme.spacing", function()
		local s = lightTheme:spacing("m")
		check("Theme.spacing.value", s == 12, tostring(s))
		return true
	end)
	ok("Theme.fontSize", function()
		local s = lightTheme:fontSize("fontSizeBase300")
		check("Theme.fontSize.value", s == 14, tostring(s))
		return true
	end)
	ok("Theme.duration", function()
		local d = lightTheme:duration("durationFaster")
		check("Theme.duration.value", math.abs(d - 0.1) < 0.001, tostring(d))
		return true
	end)
	ok("Theme.typography", function()
		local t = lightTheme:typography("body1")
		check("Theme.typography.fontSize", t.fontSize == 14, tostring(t.fontSize))
		check("Theme.typography.lineHeight", t.lineHeight == 20, tostring(t.lineHeight))
		return true
	end)
	ok("Theme.shadow", function()
		local sh = lightTheme:shadow("shadow16")
		check("Theme.shadow.key", sh ~= nil and sh.key ~= nil)
		return true
	end)
end

---------------------------------------------------------------- icons --
ok("Icons.get", function()
	local Icons = __require("Icons")
	local icon = Icons.get("chevron-down", 16, Color3.new(1, 1, 1))
	check("Icons.get.instance", typeof(icon) == "Instance")
	check("Icons.get.name", string.find(icon.Name, "chevron") ~= nil, icon.Name)
	check("Icons.has", Icons.has("check"))
	check("Icons.has.unknown", not Icons.has("no-such-icon"))
	Icons.setColor(icon, Color3.new(0, 0, 1))
	return true
end)

---------------------------------------------------------------- util --
ok("Util.helpers", function()
	local Util = __require("Util")
	local f = Instance.new("Frame")
	local c = Util.corner(f, 4)
	check("Util.corner", c.ClassName == "UICorner")
	local s = Util.stroke(f, { name = "TestStroke", thickness = 2 })
	check("Util.stroke", s.ClassName == "UIStroke" and s.Thickness == 2)
	check("Util.findStroke", Util.findStroke(f, "TestStroke") == s)
	Util.padding(f, 8, 12, 8, 12)
	check("Util.list", Util.vlist(f, 4) ~= nil)
	check("Util.hlist", Util.hlist(f, 4) ~= nil)
	local ctx = Util.makeCtx({})
	check("Util.makeCtx", ctx ~= nil and ctx.theme ~= nil and ctx.subscribe ~= nil)
	local conn = ctx:subscribe(function() end)
	check("Util.subscribe", conn ~= nil and conn.Disconnect ~= nil)
	conn.Disconnect()
	f:Destroy()
	return true
end)

---------------------------------------------------------------- provider --
local ui = ok("Fluent2.new", function()
	local Fluent2 = __require("init")
	check("Fluent2.Version", Fluent2.Version ~= nil)
	local provider = Fluent2.new({ theme = "light" })
	check("Fluent2.gui", provider.Gui ~= nil)
	check("Fluent2.root", provider.Root ~= nil)
	check("Fluent2.overlay", provider.Overlay ~= nil)
	check("Fluent2.ctx", provider.Ctx ~= nil)
	return provider
end)

---------------------------------------------------------- components --
-- Every component: construct, Set a prop, Destroy. Some need special props.
local component_cases: { { name: string, props: (any) -> any?, extra: ((any) -> ())? } } = {
	{ name = "Button", props = function() return { text = "OK", appearance = "primary" } end },
	{ name = "IconButton", props = function() return { icon = "check" } end },
	{ name = "CompoundButton", props = function() return { text = "Title", description = "Desc" } end },
	{ name = "SplitButton", props = function() return { text = "Split" } end },
	{ name = "MenuButton", props = function() return { text = "Menu", menuItems = { { text = "A" } } } end },
	{ name = "Checkbox", props = function() return { label = "Check" } end },
	{ name = "Radio", props = function() return { label = "Radio" } end },
	{ name = "RadioGroup", props = function() return { options = { "A", "B" }, value = "A" } end },
	{ name = "Switch", props = function() return { label = "Switch" } end },
	{ name = "Slider", props = function() return { min = 0, max = 100, value = 50 } end },
	{ name = "Input", props = function() return { placeholder = "Type…" } end },
	{ name = "Textarea", props = function() return { placeholder = "…" } end },
	{ name = "SpinButton", props = function() return { value = 1 } end },
	{ name = "SearchBox", props = function() return { placeholder = "Search" } end },
	{ name = "Select", props = function() return { items = { "One", "Two" } } end },
	{ name = "Dropdown", props = function() return { items = { "One", "Two" } } end },
	{ name = "Combobox", props = function() return { items = { "One", "Two" } } end },
	{ name = "TagPicker", props = function() return { suggestions = { "tag1", "tag2" } } end },
	{ name = "Field", props = function() return { label = "Label", hint = "Hint" } end },
	{ name = "InfoLabel", props = function() return { label = "Label", info = "Info text" } end },
	{
		name = "Menu",
		props = function(ctx: any, parent: any)
			local anchor = Instance.new("TextButton")
			anchor.Name = "Anchor"
			anchor.Parent = parent
			return { anchor = anchor, items = { { text = "Item" }, { divider = true }, { text = "Disabled", disabled = true } } }
		end,
	},
	{
		name = "Dialog",
		props = function()
			return {
				title = "Title",
				content = "Body",
				actions = { { text = "OK", appearance = "primary" }, { text = "Cancel" } },
				footer = "Footer",
			}
		end,
		extra = function(inst: any)
			-- Dialog exposes :Open/:Close on the returned object, not Instance
		end,
	},
	{ name = "Drawer", props = function() return { title = "Drawer", bodyText = "Body", side = "right" } end },
	{
		name = "Popover",
		props = function(_ctx: any, parent: any)
			local anchor = Instance.new("Frame")
			anchor.Name = "Anchor"
			anchor.Parent = parent
			return { anchor = anchor, content = "Popover content" }
		end,
	},
	{
		name = "Tooltip",
		props = function(_ctx: any, parent: any)
			local anchor = Instance.new("Frame")
			anchor.Name = "Anchor"
			anchor.Parent = parent
			return { anchor = anchor, text = "Tooltip" }
		end,
	},
	{ name = "Toast", props = function() return { intent = "success", title = "Saved", description = "All good" } end },
	{ name = "MessageBar", props = function() return { intent = "info", content = "Hello" } end },
	{ name = "Badge", props = function() return { text = "Badge", appearance = "filled", color = "brand" } end },
	{ name = "Tag", props = function() return { text = "Tag" } end },
	{ name = "Label", props = function() return { text = "Label" } end },
	{ name = "Link", props = function() return { text = "Link" } end },
	{ name = "Text", props = function() return { text = "Body text", variant = "body1" } end },
	{ name = "Divider", props = function() return {} end },
	{ name = "Card", props = function() return { appearance = "elevated", size = "medium" } end },
	{ name = "Accordion", props = function() return { items = { { header = "S1", content = "C1" }, { header = "S2", content = "C2" } } } end },
	{ name = "Avatar", props = function() return { name = "Ada Lovelace", size = "medium", status = "available" } end },
	{ name = "AvatarGroup", props = function() return { people = { { name = "A" }, { name = "B" }, { name = "C" } }, max = 2 } end },
	{ name = "Persona", props = function() return { name = "Grace Hopper", secondary = "grace@navy.mil", size = "medium" } end },
	{ name = "Breadcrumb", props = function() return { items = { "Home", "Docs", "Fluent" } } end },
	{
		name = "List",
		props = function()
			return {
				items = {
					{ header = "Group" },
					{ text = "Item 1", subtext = "sub", icon = "check", onClick = function() end },
					{ divider = true },
					{ text = "Item 2", chevron = true },
				},
			}
		end,
	},
	{
		name = "Nav",
		props = function()
			return {
				categories = {
					{ header = "Menu", items = { { icon = "home", text = "Home", selected = true }, { icon = "check", text = "Tasks" } } },
				},
			}
		end,
	},
	{ name = "ProgressBar", props = function() return { value = 0.6 } end },
	{ name = "ProgressBar", props = function() return { indeterminate = true } end },
	{ name = "Rating", props = function() return { value = 3, interactive = true } end },
	{ name = "Skeleton", props = function() return { shape = "text", lines = 2 } end },
	{ name = "Spinner", props = function() return { size = 32 } end },
	{
		name = "TabList",
		props = function()
			return { tabs = { { key = "a", label = "Tab A" }, { key = "b", label = "Tab B" }, { key = "c", label = "Tab C", disabled = true } }, selected = "a" }
		end,
	},
	{
		name = "Toolbar",
		props = function()
			return {
				items = {
					{ icon = "check", onClick = function() end },
					{ icon = "close" },
					{ separator = true },
					{ icon = "home", text = "Home" },
				},
			}
		end,
	},
	{
		name = "Tree",
		props = function()
			return {
				nodes = {
					{ text = "Root", icon = "folder", children = { { text = "Child 1" }, { text = "Child 2", children = { { text = "Grand" } } } } },
				},
			}
		end,
	},
	{ name = "Image", props = function() return { width = 100, height = 100 } end },
	{ name = "Image", props = function() return { imageId = "rbxassetid://123", width = 50, height = 50 } end },
	{ name = "Icon", props = function() return { name = "check", size = 20 } end },
	{
		name = "Carousel",
		props = function(_ctx: any, parent: any)
			local s1 = Instance.new("Frame")
			s1.Name = "S1"
			s1.Parent = parent
			local s2 = Instance.new("Frame")
			s2.Name = "S2"
			s2.Parent = parent
			return { slides = { s1, s2 }, width = 300, height = 200 }
		end,
	},
	{ name = "FluentProvider", props = function() return { theme = "dark" } end },
	{
		name = "ToastToaster",
		props = function(ctx: any)
			-- access Toaster through Toast module directly
			return nil
		end,
		-- handled specially below
	},
}

-- Toast.Toaster special case
ok("Toast.Toaster", function()
	local ToastMod = __require("Toast")
	check("Toast.Toaster.fn", type(ToastMod.Toaster) == "function")
	local toaster = ToastMod.Toaster({})
	check("Toast.Toaster.instance", toaster ~= nil and toaster.Instance ~= nil)
	local t = toaster:Show({ intent = "info", title = "Hi", description = "There" })
	check("Toast.Toaster.show", t ~= nil)
	toaster:Success("Ok", "done")
	toaster:Error("Bad", "failed")
	__flushTasks(2)
	toaster:Destroy()
	return true
end)

-- Menu.List static
ok("Menu.List", function()
	local MenuMod = __require("Menu")
	local list = MenuMod.List.new({ items = { { text = "A" }, { divider = true }, { text = "B" } } })
	check("Menu.List.instance", list.Instance ~= nil)
	list:Add({ text = "C" })
	list:Destroy()
	return true
end)

-- Dialog open/close
ok("Dialog.OpenClose", function()
	local DialogMod = __require("Dialog")
	local dlg = DialogMod.new({ title = "T", content = "C", actions = { { text = "OK" } } })
	dlg:Open()
	check("Dialog.open", dlg.Surface.Visible == true)
	dlg:Close()
	check("Dialog.closed", dlg.Surface.Visible == false)
	dlg:Destroy()
	return true
end)

-- Drawer open/close
ok("Drawer.OpenClose", function()
	local DrawerMod = __require("Drawer")
	local d = DrawerMod.new({ title = "T", bodyText = "B", side = "left" })
	d:Open()
	check("Drawer.open", d.Panel.Visible == true)
	d:Close()
	__flushTasks(2)
	d:Destroy()
	return true
end)

-- Select interactions
ok("Select.Set", function()
	local SelectMod = __require("Select")
	local sel = SelectMod.new({ items = { "A", "B", "C" } })
	sel:Set("value", "B")
	check("Select.value", sel.ValueLabel.Text == "B", sel.ValueLabel.Text)
	sel.SetOpen(true)
	check("Select.open", sel.Flyout.Visible == true, tostring(sel.Flyout.Visible))
	sel.SetOpen(false)
	check("Select.closed", sel.Flyout.Visible == false)
	sel:Destroy()
	return true
end)

-- Checkbox set
ok("Checkbox.Set", function()
	local Checkbox = __require("Checkbox")
	local cb = Checkbox.new({ label = "X" })
	cb:Set("checked", true)
	cb:Set("indeterminate", true)
	cb:Set("checked", false)
	cb:Destroy()
	return true
end)

-- Switch set
ok("Switch.Set", function()
	local Switch = __require("Switch")
	local sw = Switch.new({ label = "X" })
	sw:Set("value", true)
	sw:Set("value", false)
	sw:Destroy()
	return true
end)

-- Slider set
ok("Slider.Set", function()
	local Slider = __require("Slider")
	local sl = Slider.new({ min = 0, max = 10, value = 5 })
	sl:Set("value", 8)
	check("Slider.value", sl:GetValue() == 8, tostring(sl:GetValue()))
	sl:Destroy()
	return true
end)

-- Rating set
ok("Rating.Set", function()
	local Rating = __require("Rating")
	local r = Rating.new({ value = 2, interactive = true, max = 5 })
	r:SetValue(4)
	check("Rating.value", r:GetValue() == 4, tostring(r:GetValue()))
	r:Destroy()
	return true
end)

-- TagPicker add/remove
ok("TagPicker.tags", function()
	local TagPicker = __require("TagPicker")
	local tp = TagPicker.new({ suggestions = { "a", "b", "c" } })
	tp:AddTag("a")
	tp:AddTag("b")
	check("TagPicker.count", #tp:GetTags() == 2, tostring(#tp:GetTags()))
	tp:RemoveTag("a")
	check("TagPicker.afterRemove", #tp:GetTags() == 1)
	tp:Destroy()
	return true
end)

-- Combobox value
ok("Combobox.value", function()
	local Combobox = __require("Combobox")
	local cb = Combobox.new({ items = { "Alpha", "Beta" } })
	cb:Set("value", "Alpha")
	check("Combobox.value", cb:GetValue() == "Alpha")
	cb:Destroy()
	return true
end)

-- Input value / disabled
ok("Input.Set", function()
	local Input = __require("Input")
	local inp = Input.new({ placeholder = "…" })
	inp:Set("value", "hello")
	inp:Set("disabled", true)
	inp:Set("disabled", false)
	inp:Destroy()
	return true
end)

-- Theme switch repaint
ok("Provider.SetTheme", function()
	check("Provider.theme.light", ui.Theme.Mode == "light", tostring(ui.Theme.Mode))
	ui:SetTheme("dark")
	check("Provider.theme.dark", ui.Theme.Mode == "dark", tostring(ui.Theme.Mode))
	ui:SetTheme("light")
	return true
end)

-- Lazy module proxies expose extra exports (Toast.Toaster)
ok("Provider.proxy.Toaster", function()
	local t = Fluent2.Toast
	check("proxy.Toaster", type(t.Toaster) == "function")
	check("proxy.new", type(t.new) == "function")
	return true
end)

-- Provider factories cover all registered names
ok("Provider.factories", function()
	local Fluent2 = __require("init")
	local names = {
		"Button", "IconButton", "CompoundButton", "SplitButton", "MenuButton",
		"Checkbox", "Radio", "RadioGroup", "Switch", "Slider",
		"Input", "Textarea", "SpinButton", "SearchBox", "Select", "Dropdown",
		"Combobox", "TagPicker", "Field", "InfoLabel",
		"Menu", "Dialog", "Drawer", "Popover", "Tooltip", "Toast", "MessageBar",
		"Badge", "Tag", "Label", "Link", "Text", "Divider", "Card",
		"Accordion", "Avatar", "AvatarGroup", "Persona", "Breadcrumb", "List",
		"Nav", "ProgressBar", "Rating", "Skeleton", "Spinner", "TabList",
		"Toolbar", "Tree", "Image", "Icon", "Carousel", "FluentProvider",
	}
	for _, n in ipairs(names) do
		check("factory." .. n, type(Fluent2[n]) == "table" and type(Fluent2[n].new) == "function")
	end
	return true
end)

-- Component instantiation loop (only those with simple props)
if ui then
	for _, case in ipairs(component_cases) do
		if case.name ~= "ToastToaster" then
			ok("new." .. case.name, function()
				local props = case.props(ui.Ctx, ui.Root)
				if props == nil and case.name == "ToastToaster" then
					return true
				end
				props = props or {}
				props.ctx = ui.Ctx
				props.parent = ui.Root
				local obj = __require(case.name).new(props)
				check("inst." .. case.name, obj ~= nil and obj.Instance ~= nil)
				-- exercise Set where available
				if type(obj.Set) == "function" then
					pcall(function()
						obj:Set("visible", false)
						obj:Set("visible", true)
					end)
				end
				if type(obj.Destroy) == "function" then
					obj:Destroy()
				end
				return true
			end)
		end
	end
end

------------------------------------------------------------- summary --
print("")
print("==============================================")
print(string.format("Fluent2 smoke tests: %d passed, %d failed", passes, #failures))
print("==============================================")
if #failures > 0 then
	print("FAILURES:")
	for _, f in ipairs(failures) do
		print("  ✗ " .. f)
	end
	error(string.format("%d test(s) failed", #failures), 0)
else
	print("ALL OK")
end
