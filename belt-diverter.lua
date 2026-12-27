local through_belt_graphics = require("through-belt-graphics")
local base_name = "qol-logistics-belt-diverter"
local diverter = table.deepcopy(data.raw["loader-1x1"]["loader-1x1"])
diverter.hidden = false
diverter.flags = {"placeable-neutral", "player-creation"}
diverter.filter_count = 2
diverter.belt_length = 1
diverter.belt_animation_set = nil
diverter.structure_render_layer = "transport-belt"
diverter.allow_container_interaction = false
diverter.allow_rail_interaction = false
diverter.icon = "__qol-logistics__/graphics/belt-diverter-icon.png"
diverter.icon_size = 64
diverter.icon_draw_specification = {scale = 0.4}
local housing = {
  filename = "__qol-logistics__/graphics/belt-diverter.png",
  width = 72,
  height = 72,
  scale = 0.5
}
local housing_sprite = table.deepcopy(housing)
housing_sprite.type = "sprite"
housing_sprite.name = "qol-logistics-belt-diverter-housing"
data:extend{housing_sprite}

diverter.fast_replaceable_group = base_name

return function(belt, belt_item, unlocks, tier_label, icons, sorter_name)
  local is_base = belt.name == "transport-belt"
  local name = is_base and base_name or base_name .. "-" .. belt.name
  local entity = table.deepcopy(diverter)
  entity.name = name
  entity.localised_name = is_base and {"entity-name." .. base_name}
    or {"qol-logistics.diverter-tier", tier_label}
  entity.localised_description = {"entity-description." .. base_name}
  entity.minable = {mining_time = 0.1, result = name}
  entity.speed = belt.speed
  entity.structure = through_belt_graphics(belt, {north = housing, east = housing, south = housing, west = housing}, name)
  entity.animation_speed_coefficient = belt.animation_speed_coefficient or 32
  if not is_base then
    entity.icons = icons
    entity.icon = nil
  end

  local item = {
    type = "item",
    name = name,
    localised_name = entity.localised_name,
    localised_description = entity.localised_description,
    icon = entity.icon,
    icons = entity.icons,
    icon_size = entity.icon_size,
    subgroup = belt_item.subgroup or "belt",
    order = (belt_item.order or "") .. "[belt-diverter]",
    place_result = name,
    stack_size = 50
  }
  local recipe = {
    type = "recipe",
    name = name,
    localised_name = entity.localised_name,
    enabled = false,
    energy_required = 1,
    ingredients = {
      {type = "item", name = sorter_name, amount = 1},
      {type = "item", name = belt_item.name, amount = 1}
    },
    results = {{type = "item", name = name, amount = 1}}
  }

  if is_base or not next(unlocks) then
    unlocks = {logistics = data.raw.technology.logistics}
  end
  for _, technology in pairs(unlocks) do
    technology.effects = technology.effects or {}
    technology.effects[#technology.effects + 1] = {type = "unlock-recipe", recipe = name}
  end

  data:extend{entity, item, recipe}
  return entity
end
