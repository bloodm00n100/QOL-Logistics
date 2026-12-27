local through_belt_graphics = require("through-belt-graphics")
-- A hidden item with no recipe lets the native lane filter close one lane.
data:extend{
  {
    type = "item",
    name = "qol-logistics-blocked-lane",
    icon = "__base__/graphics/icons/splitter.png",
    hidden = true,
    stack_size = 1
  }
}

local base_name = "qol-logistics-lane-sorter"
local template = data.raw["lane-splitter"]["lane-splitter"]

return function(belt, belt_item, unlocks, tier_label, tier_icons)
  local is_base = belt.name == "transport-belt"
  local name = is_base and base_name or base_name .. "-" .. belt.name
  local sorter = table.deepcopy(template)
  sorter.name = name
  sorter.hidden = false
  sorter.localised_name = is_base and {"entity-name." .. base_name}
    or {"qol-logistics.lane-sorter-tier", tier_label}
  sorter.localised_description = {"entity-description." .. base_name}
  sorter.minable.result = name
  sorter.speed = belt.speed
  sorter.belt_animation_set = table.deepcopy(belt.belt_animation_set)
  sorter.animation_speed_coefficient = belt.animation_speed_coefficient or 32
  sorter.next_upgrade = nil
  if not is_base then
    for index = 2, #tier_icons do
      sorter.icons[#sorter.icons + 1] = tier_icons[index]
    end
  end

  local gate = table.deepcopy(data.raw["loader-1x1"]["loader-1x1"])
  gate.name = name .. "-input-gate"
  gate.hidden = true
  gate.flags = sorter.flags
  gate.localised_name = sorter.localised_name
  gate.localised_description = sorter.localised_description
  gate.minable = table.deepcopy(sorter.minable)
  gate.placeable_by = {item = name, count = 1}
  gate.icon = nil
  gate.icons = sorter.icons
  gate.filter_count = 2
  gate.speed = sorter.speed
  gate.belt_animation_set = nil
  gate.structure_render_layer = "transport-belt"
  gate.animation_speed_coefficient = sorter.animation_speed_coefficient
  gate.fast_replaceable_group = sorter.fast_replaceable_group
  gate.allow_container_interaction = false
  gate.allow_rail_interaction = false
  gate.collision_box = sorter.collision_box
  gate.selection_box = sorter.selection_box
  gate.max_health = sorter.max_health
  local function first_frame(sprite)
    return {filename = sprite.filename, width = sprite.width, height = sprite.height,
      x = sprite.x, y = sprite.y, scale = sprite.scale, shift = sprite.shift}
  end
  local frames = {}
  for _, direction in ipairs{"north", "east", "south", "west"} do
    local face = first_frame(sorter.structure[direction])
    -- The original sorter uses a separate upper piece on the side views.
    if direction == "east" or direction == "west" then
      frames[direction] = {layers = {face, first_frame(sorter.structure_patch[direction])}}
    else
      frames[direction] = face
    end
  end
  for _, direction in ipairs{"north", "east", "south", "west"} do
    local sprite = table.deepcopy(frames[direction])
    sprite.type = "sprite"
    sprite.name = gate.name .. "-housing-" .. direction
    data:extend{sprite}
  end
  gate.structure = through_belt_graphics(belt, frames, gate.name)

  data:extend{
    gate,
    sorter,
    {
      type = "item",
      name = name,
      localised_name = sorter.localised_name,
      localised_description = sorter.localised_description,
      icons = sorter.icons,
      subgroup = belt_item.subgroup or "belt",
      order = (belt_item.order or "") .. "[lane-sorter]",
      place_result = name,
      stack_size = 50
    },
    {
      type = "recipe",
      name = name,
      localised_name = sorter.localised_name,
      enabled = false,
      energy_required = 1,
      ingredients = {
        {type = "item", name = "splitter", amount = 1},
        {type = "item", name = belt_item.name, amount = 1}
      },
      results = {{type = "item", name = name, amount = 1}}
    }
  }

  if is_base or not next(unlocks) then
    unlocks = {logistics = data.raw.technology.logistics}
  end
  for _, technology in pairs(unlocks) do
    technology.effects = technology.effects or {}
    technology.effects[#technology.effects + 1] = {type = "unlock-recipe", recipe = name}
  end
  return sorter
end
