local prefix = "qol-logistics-tier-"
local apply_housing = require("qol-housings")
local signal_path = "__base__/graphics/icons/signal/signal_"
local colors = {{1, 0.77, 0.15}, {1, 0.27, 0.23}, {0.25, 0.65, 1}, {0.36, 0.89, 0.35},
  {0.73, 0.47, 1}, {0.27, 0.88, 0.83}}

local function badge_icons(tier)
  local color = colors[(tier - 1) % #colors + 1]
  local icons = {{icon = signal_path .. "white.png", icon_size = 64, scale = 0.5, tint = color}}
  local digits = tostring(tier)
  local digit_scale = #digits == 1 and 0.38 or 0.38 / #digits
  for index = 1, #digits do
    local digit = digits:sub(index, index)
    local x = (index - (#digits + 1) / 2) * 23 / #digits
    icons[#icons + 1] = {icon = signal_path .. digit .. ".png", icon_size = 64, scale = digit_scale, shift = {x, 0}}
  end
  return icons
end

local function add_icon(prototype, badge, new_icon)
  if not prototype then return end
  local icons
  if new_icon then
    icons = {{icon = new_icon, icon_size = 64}}
  elseif prototype.icons or prototype.icon then
    icons = table.deepcopy(prototype.icons or {{icon = prototype.icon, icon_size = prototype.icon_size or 64}})
  else
    return
  end
  for _, layer in ipairs(badge) do
    local badge_layer = table.deepcopy(layer)
    badge_layer.scale = badge_layer.scale * 0.58
    local x = badge_layer.shift and badge_layer.shift[1] or 0
    badge_layer.shift = {-9 + x * 0.58, -9}
    icons[#icons + 1] = badge_layer
  end
  prototype.icons = icons
  prototype.icon = nil
end

local tiers, speeds, belts = {}, {}, {}
local loaders = data.raw["loader-1x1"] or {}
local loader_prefix = "adaptive-belt-loader-"
for belt_name, belt in pairs(data.raw["transport-belt"]) do
  if loaders[loader_prefix .. belt_name] then
    if not tiers[belt.speed] then speeds[#speeds + 1] = belt.speed end
    tiers[belt.speed] = true
    belts[belt_name] = belt.speed
  end
end
table.sort(speeds)

local badges, entities = {}, {}
for index, speed in ipairs(speeds) do
  local signal = prefix .. index
  local icons = badge_icons(index)
  data:extend{{type = "virtual-signal", name = signal, icons = icons, hidden = true,
    subgroup = "virtual-signal-color"}}
  badges[speed] = {sprite = "virtual-signal/" .. signal, icons = icons}
end

local function style(kind, name, badge, family, belt)
  local prototype = (data.raw[kind] or {})[name]
  if not prototype then return end
  local icon, housing = apply_housing(prototype, family, belt)
  entities[name] = {sprite = badge.sprite, wide = family == "train", housing = housing}
  add_icon(prototype, badge.icons, icon)
  return icon
end

for name, speed in pairs(belts) do
  local badge = badges[speed]
  local suffix = name == "transport-belt" and "" or "-" .. name
  local train = "adaptive-train-loader-" .. name
  local lane = "qol-logistics-lane-sorter" .. suffix
  local diverter = "qol-logistics-belt-diverter" .. suffix
  local loader = loader_prefix .. name
  local icons = {}
  icons[loader] = style("loader-1x1", loader, badge, "loader", name)
  icons[diverter] = style("loader-1x1", diverter, badge, "diverter", name)
  icons[lane] = style("lane-splitter", lane, badge, "sorter", name)
  style("loader-1x1", lane .. "-input-gate", badge, "sorter", name)
  icons[train] = style("simple-entity-with-owner", train, badge, "train", name)
  style("container", "adaptive-train-loader-storage-" .. name, badge, "train", name)
  for _, item in ipairs{loader, train, lane, diverter} do
    add_icon(data.raw.item[item], badge.icons, icons[item])
    add_icon(data.raw.recipe[item], badge.icons, icons[item])
  end
end

data:extend{{type = "mod-data", name = "qol-logistics-graphics", data = entities}}
