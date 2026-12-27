local name_prefix = "qol-logistics-lane-sorter"
local suffix = "-input-gate"
local blocked_item = "qol-logistics-blocked-lane"
local directions = require("belt-diverter-control").directions
local gate = {}

function gate.is_entity(entity)
  return entity and entity.valid and entity.type == "loader-1x1"
    and entity.name:sub(1, #name_prefix) == name_prefix
    and entity.name:sub(-#suffix) == suffix
end

function gate.register(entity)
  if not gate.is_entity(entity) then return end
  local direction = entity.direction
  if entity.loader_type ~= "input" then
    entity.loader_type = "input"
    entity.direction = direction
  end
  storage.lane_input_gates = storage.lane_input_gates or {}
  storage.lane_input_gates[entity.unit_number] = entity
end

function gate.adopt()
  for _, surface in pairs(game.surfaces) do
    for _, entity in ipairs(surface.find_entities_filtered{type = "loader-1x1"}) do
      gate.register(entity)
    end
  end
end

function gate.blocked_lane(entity)
  return entity.get_filter(2) and 2 or 1
end

function gate.set_lane(entity, lane)
  entity.loader_filter_mode = "blacklist"
  entity.set_filter(3 - lane, nil)
  entity.set_filter(lane, {name = blocked_item})
end

local function front_stack(line)
  local count = #line
  if count == 0 then return end
  if line.get_item_position(1) <= 0 then return line[1] end
  if line.get_item_position(count) <= 0 then return line[count] end
end

local direction_names = {
  [defines.direction.north] = "north", [defines.direction.east] = "east",
  [defines.direction.south] = "south", [defines.direction.west] = "west"
}

local function update_graphics(entity)
  local direction = direction_names[entity.direction]
  if not direction then return end
  storage.lane_gate_graphics = storage.lane_gate_graphics or {}
  local all = storage.lane_gate_graphics
  local unit = entity.unit_number
  local art = all[unit]
  if not art or not art.tread.valid or not art.housing.valid then
    if art then
      if art.tread.valid then art.tread.destroy() end
      if art.housing.valid then art.housing.destroy() end
    end
    all[unit] = {
      direction = direction,
      tread = rendering.draw_animation{
        animation = entity.name .. "-tread-" .. direction,
        animation_speed = entity.prototype.belt_speed * 32,
        target = entity, surface = entity.surface, render_layer = "floor-mechanics"
      },
      housing = rendering.draw_sprite{
        sprite = entity.name .. "-housing-" .. direction,
        target = entity, surface = entity.surface, render_layer = "lower-object"
      }
    }
  elseif art.direction ~= direction then
    art.tread.animation = entity.name .. "-tread-" .. direction
    art.housing.sprite = entity.name .. "-housing-" .. direction
    art.direction = direction
  end
end

local function transfer(entity)
  if entity.loader_type ~= "input" then gate.register(entity) end
  update_graphics(entity)
  local flow = directions[entity.direction]
  if not flow then return end

  local lane = 3 - gate.blocked_lane(entity)
  local stack = front_stack(entity.get_transport_line(lane))
  if not stack then return end
  local position = entity.position
  local target = entity.surface.find_entities_filtered{
    position = {position.x + flow[1], position.y + flow[2]},
    type = {"transport-belt", "underground-belt"}, force = entity.force, limit = 1
  }[1]
  if not target then return end
  if target.type == "underground-belt" then
    if target.direction ~= entity.direction or target.belt_to_ground_type ~= "input" then return end
  else
    local target_flow = directions[target.direction]
    if not target_flow or target_flow[1] * flow[1] + target_flow[2] * flow[2] < 0 then return end
  end
  local output = target.get_transport_line(lane)
  if not output.can_insert_at_back() then return end
  storage.diverter_transfer_buffer = storage.diverter_transfer_buffer or game.create_inventory(1)
  local copy = storage.diverter_transfer_buffer[1]
  if not copy.set_stack(stack) then return end
  copy.count = 1
  if output.insert_at_back(copy) then stack.count = stack.count - 1 end
  copy.clear()
end

function gate.tick()
  for unit, entity in pairs(storage.lane_input_gates or {}) do
    if entity.valid then
      transfer(entity)
    else
      storage.lane_input_gates[unit] = nil
      if storage.lane_gate_graphics then storage.lane_gate_graphics[unit] = nil end
    end
  end
end

function gate.replace(entity, strict)
  local prototype = strict and entity.name .. suffix or entity.name:sub(1, -#suffix - 1)
  local surface, position = entity.surface, entity.position
  local health = entity.health
  -- Fast replacement would spill the old sorter as an extra item. Save only its cargo.
  local size = 0
  for index = 1, entity.get_max_transport_line_index() do
    size = size + #entity.get_transport_line(index)
  end
  local cargo = size > 0 and game.create_inventory(size)
  if cargo then
    local slot = 1
    for index = 1, entity.get_max_transport_line_index() do
      local line = entity.get_transport_line(index)
      for item = 1, #line do
        if not cargo[slot].set_stack(line[item]) then
          cargo.destroy()
          return
        end
        slot = slot + 1
      end
    end
  end

  local replacement = surface.create_entity{
    name = prototype, position = entity.position, direction = entity.direction,
    force = entity.force, quality = entity.quality, type = "input",
    fast_replace = true, spill = false
  }
  if replacement then
    replacement.health = health
    if cargo then
      for slot = 1, #cargo do
        surface.spill_item_stack{position = position, stack = cargo[slot], allow_belts = false}
      end
    end
  end
  if cargo then cargo.destroy() end
  return replacement
end

return gate
