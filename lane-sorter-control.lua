local gate = require("lane-input-gate")
local sorter_name = "qol-logistics-lane-sorter"
local blocked_item = "qol-logistics-blocked-lane"
local panel_name = "qol-logistics-lane-block"
local checkbox_name = panel_name .. "-enabled"
local side_name = panel_name .. "-side"
local input_name = panel_name .. "-input"

local function is_sorter(entity)
  return entity and entity.valid and entity.type == "lane-splitter"
    and (entity.name == sorter_name or entity.name:sub(1, #sorter_name + 1) == sorter_name .. "-")
end

local function set_block(entity, side)
  local filter = entity.splitter_filter
  local blocked = filter and filter.name == blocked_item
  if not side and not blocked then return end

  local registration = script.register_on_object_destroyed(entity)
  storage.lane_sorter_previous = storage.lane_sorter_previous or {}
  local previous = storage.lane_sorter_previous
  if side then
    if not blocked then
      previous[registration] = {filter = filter, priority = entity.splitter_output_priority}
    end
    entity.splitter_output_priority = side
    entity.splitter_filter = {name = blocked_item}
  else
    local saved = previous[registration]
    entity.splitter_filter = nil
    entity.splitter_output_priority = saved and saved.priority or "none"
    if saved and saved.filter and prototypes.item[saved.filter.name] then
      entity.splitter_filter = saved.filter
    end
    previous[registration] = nil
  end
end

local function set_input_mode(entity, strict, side)
  storage.lane_gate_settings = storage.lane_gate_settings or {}
  local settings_by_gate = storage.lane_gate_settings
  local registration = script.register_on_object_destroyed(entity)
  local previous = storage.lane_sorter_previous or {}
  local saved = strict and {
    previous = previous[registration],
    input_priority = entity.splitter_input_priority
  } or settings_by_gate[registration]

  local replacement = gate.replace(entity, strict)
  if not replacement then return end
  local replacement_registration = script.register_on_object_destroyed(replacement)
  if strict then
    settings_by_gate[replacement_registration] = saved
    gate.register(replacement)
    gate.set_lane(replacement, side == "right" and 2 or 1)
  else
    set_block(replacement, side)
    if saved then
      storage.lane_sorter_previous[replacement_registration] = saved.previous
      replacement.splitter_input_priority = saved.input_priority
    end
  end
  return replacement
end

local function on_opened(event)
  local player = game.get_player(event.player_index)
  if not player then return end
  local relative = player.gui.relative
  if relative[panel_name] then relative[panel_name].destroy() end
  local entity = event.entity
  local strict = gate.is_entity(entity)
  if (not strict and not is_sorter(entity)) or entity.force ~= player.force then return end

  local filter = not strict and entity.splitter_filter
  local blocked = strict or not not (filter and filter.name == blocked_item)
  local right = strict and gate.blocked_lane(entity) == 2
    or (not strict and entity.splitter_output_priority == "right")
  local panel = relative.add{
    type = "frame", name = panel_name, direction = "vertical",
    anchor = {gui = strict and defines.relative_gui_type.loader_gui or defines.relative_gui_type.splitter_gui,
      position = defines.relative_gui_position.right}
  }
  panel.add{type = "checkbox", name = checkbox_name,
    caption = {"qol-logistics.lane-block-checkbox"}, state = blocked}
  panel.add{type = "drop-down", name = side_name, enabled = blocked,
    items = {{"qol-logistics.lane-block-left"}, {"qol-logistics.lane-block-right"}},
    selected_index = blocked and right and 2 or 1}
  panel.add{type = "checkbox", name = input_name, enabled = blocked, state = strict,
    caption = {"qol-logistics.lane-block-input"}, tooltip = {"qol-logistics.lane-block-input-help"}}
end

local function on_changed(event)
  local element = event.element
  if not element or not element.valid
    or (element.name ~= checkbox_name and element.name ~= side_name and element.name ~= input_name)
    or element.parent.name ~= panel_name then return end

  local player = game.get_player(event.player_index)
  if not player or player.opened_gui_type ~= defines.gui_type.entity then return end
  local entity = player.opened
  local strict = gate.is_entity(entity)
  if (not strict and not is_sorter(entity)) or entity.force ~= player.force then return end

  local panel = element.parent
  local enabled = panel[checkbox_name].state
  local picker = panel[side_name]
  picker.enabled = enabled
  local side = picker.selected_index == 2 and "right" or "left"
  local input = panel[input_name]
  input.enabled = enabled
  if not enabled then input.state = false end

  if input.state ~= strict then
    local replacement = set_input_mode(entity, input.state, side)
    if replacement then
      if not enabled then set_block(replacement, nil) end
      player.opened = replacement
      on_opened{player_index = event.player_index, entity = replacement}
    else
      on_opened{player_index = event.player_index, entity = entity}
    end
  elseif strict then
    gate.set_lane(entity, picker.selected_index)
  else
    set_block(entity, enabled and side or nil)
  end
end

script.on_event(defines.events.on_gui_selection_state_changed, on_changed)

return {on_opened = on_opened, on_changed = on_changed, set_block = set_block, set_input_mode = set_input_mode}
