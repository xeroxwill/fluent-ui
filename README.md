# Fluent2 for Roblox

Microsoft's [Fluent 2 design system](https://fluent2.microsoft.design/) ported to **Luau** as a UI component library for Roblox. Every component is built from Roblox GUI primitives (`Frame`, `TextLabel`, `TextButton`, `TextBox`, …) — no image assets required for icons.

## Features

- **Design tokens** — full light + dark palettes (366 color tokens per theme), typography, spacing, radii, durations, curves, and elevation shadows, ported from `@fluentui/react-theme`
- **Theme layer** — resolve any token through `Theme:color("colorBrandBackground")`; components never hardcode hex or px
- **52 components** — buttons, inputs, overlays, navigation, data display, feedback
- **Lazy factories** — `ui:Button{...}`, `ui:Dialog{...}`, … on the provider
- **Icon set** — vector icons drawn as Frame compositions (`Icons.get("check", 16, color)`)

## Install

Copy `src/` into your place (e.g. `ReplicatedStorage.Fluent2`). The folder root must contain `init.luau` so Roblox treats it as a ModuleScript.

```
Fluent2/          ← ModuleScript (init.luau)
├── Tokens.luau
├── Theme.luau
├── Util.luau
├── Icons.luau
└── Components/   ← Folder of ModuleScripts
    ├── Button.luau
    ├── Checkbox.luau
    └── …
```

## Quick start

```lua
local Fluent2 = require(game.ReplicatedStorage.Fluent2)

-- Provider: creates a ScreenGui + shared overlay for popups
local ui = Fluent2.new({
    theme = "light",          -- or "dark"
    parent = playerGui,       -- optional; ScreenGui created when omitted
    scale = 1,                -- optional UIScale
})

-- Build UI with lazy factories
local btn = ui:Button({
    text = "Get started",
    appearance = "primary",   -- primary | secondary | outline | subtle | transparent
    size = "medium",          -- small | medium | large
    icon = "check",
    onClick = function()
        print("clicked")
    end,
})

local input = ui:Input({ placeholder = "Email…", width = 280 })

local dialog = ui:Dialog({
    title = "Delete project?",
    content = "This action cannot be undone.",
    actions = {
        { text = "Cancel", appearance = "secondary" },
        { text = "Delete", appearance = "primary", onClick = function() end },
    },
})
dialog:Open()

-- Switch themes at runtime; all mounted components repaint
ui:SetTheme("dark")

-- Cleanup
btn:Destroy()
ui:Destroy()
```

Direct module access also works:

```lua
local Button = Fluent2.Button
local b = Button.new({ text = "Hi", ctx = someCtx, parent = someFrame })
```

## Component API

Every component follows the same contract:

| Member | Description |
|---|---|
| `Mod.new(props)` | Construct; returns the instance object |
| `obj.Instance` / `obj.Root` | The root Roblox instance |
| `obj:Set(key, value)` | Update a prop (`text`, `value`, `checked`, `visible`, …) |
| `obj:Destroy()` | Disconnect listeners and destroy instances |

Common props accepted by `.new`:

| Prop | Type | Notes |
|---|---|---|
| `ctx` | table | Component context (from provider); auto-created if omitted |
| `parent` | Instance | Where to mount (provider injects its root) |
| `layoutOrder`, `zIndex`, `position`, `visible` | | Standard GuiObject placement |

Popup components (`Menu`, `Select`, `Dropdown`, `Combobox`, `Popover`, `Tooltip`, `Dialog`, `Drawer`) create their surface in a shared **overlay** layer (`ScreenGui` sibling, `ZIndex 100`), so they render above everything.

## Components

**Actions** — Button, IconButton, CompoundButton, SplitButton, MenuButton, Link  
**Inputs** — Checkbox, Radio, RadioGroup, Switch, Slider, Input, Textarea, SpinButton, SearchBox, Select, Dropdown, Combobox, TagPicker, Rating  
**Overlays** — Menu, Dialog, Drawer, Popover, Tooltip, Toast  
**Layout** — Card, Divider, Accordion, List, Breadcrumb, TabList, Toolbar, Nav, Tree, Carousel, Field  
**Display** — Text, Label, InfoLabel, Badge, Tag, Image, Icon, Avatar, AvatarGroup, Persona, ProgressBar, Spinner, Skeleton, MessageBar  
**System** — FluentProvider  

## Design tokens

```lua
local Tokens = Fluent2.Tokens

Tokens.colors.light.colorBrandBackground   -- "#0f6cbd"
Tokens.colors.dark.colorBrandBackground    -- "#115ea3"
Tokens.borderRadius.borderRadiusMedium     -- "4px"
Tokens.duration.durationFaster             -- "100ms"
Tokens.typography.body1                    -- { fontSize, fontWeight, lineHeight refs }
```

Resolved through the theme (returns `Color3` + alpha):

```lua
local theme = Fluent2.Theme.get("dark")
local color, alpha = theme:color("colorNeutralBackground1")
local px = theme:radius("Medium")      -- 4
local ms = theme:duration("durationFaster") -- 0.1 s
local typo = theme:typography("body1") -- { fontSize, lineHeight, weight, font }
```

Never hardcode hex or px in your UI — always go through tokens.

## Icons

```lua
local Icons = Fluent2.Icons
local icon = Icons.get("chevron-down", 16, theme:color("colorNeutralForeground2"))
icon.Parent = someFrame
Icons.setColor(icon, Color3.new(1, 0, 0))  -- re-tint all segments
Icons.has("check")                         -- true
```

~35 thin-line icons on a 24×24 grid: `check`, `close`, `chevron-*`, `arrow-*`, `search`, `info-circle`, `error-circle`, `success-circle`, `warning`, `home`, `folder`, `person`, `star`, …

## Approximations vs. web Fluent

| Web | Roblox port |
|---|---|
| CSS `box-shadow` | Semi-transparent rounded backdrop frame (`Util.surface`) |
| SVG icons | Frame line/arc compositions |
| `<img>` | `ImageLabel` when `imageId` given, else styled placeholder |
| Segoe UI Variable | Gotham / GothamMedium / GothamBold → Roblox `Enum.Font`, fallback SourceSans |
| Popover positioning | `AbsolutePosition` anchor + flip/clamp (`Util.placeNear`) |
| Underline inputs | 1px `Frame` |
| Star rating | `★` / `☆` text glyphs |

## Development

### Layout

```
src/
├── init.luau          -- Fluent2.new() provider + lazy factories
├── Tokens.luau        -- generated token tables
├── Theme.luau         -- token resolution (light/dark)
├── Util.luau          -- instance/layout/motion/popup helpers
├── Icons.luau         -- vector icon builders
└── Components/        -- 52 component modules
tools/
├── mock_env.luau      -- Roblox API mock for the luau CLI
├── bundle.py          -- flattens src + mock + tests into one file
├── test_all.luau      -- smoke tests (240 assertions)
└── build/bundle.luau  -- generated; run with `luau`
```

### Run tests (no Roblox required)

```bash
python3 tools/bundle.py
luau tools/build/bundle.luau
# → Fluent2 smoke tests: 240 passed, 0 failed / ALL OK
```

`bundle.py` rewrites `require(script.Parent.X)` into a flat module registry, prepends `mock_env.luau` (Instance, Enum, Color3, UDim2, game services, task, tween), and appends `test_all.luau`.

### Syntax check

```bash
# each file compiles cleanly with luau-compile
luau-compile src/init.luau
for f in src/Components/*.luau; do luau-compile "$f"; done
```

### Mock harness coverage

- Tokens: presence + counts  
- Theme: color/radius/spacing/fontSize/duration/typography/shadow  
- Icons, Util helpers, provider lifecycle  
- Every component: `.new()` → `Set()` → `Destroy()`  
- Interactive paths: Select open/close, Dialog/Drawer open/close, TagPicker add/remove, Rating/Slider/Checkbox/Switch values, Toaster show, theme switch repaint  

## License

Ported design tokens and visual language belong to Microsoft (Fluent 2 / MIT). This port is provided as-is for Roblox development.
