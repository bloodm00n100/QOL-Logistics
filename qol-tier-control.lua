local qos = {}

local function definitions()
  local metadata = prototypes.mod_data["qol-logistics-graphics"]
  return metadata and metadata.data
end

function qos.track(entity, styles)
  if not (entity and entity.valid and entity.unit_number) then return end
  styles = styles or definitions()
  local style = styles and styles[entity.name]
  if not style then return end
  local marker = storage.qol_tier_markers[entity.unit_number]
  if marker and marker.valid then return end

  local result = rendering.draw_sprite{
    sprite = style.sprite, surface = entity.surface,
    target = {entity = entity, offset = style.wide and {0, -0.56} or {-0.29, -0.32}},
    x_scale = style.wide and 0.33 or 0.28, y_scale = style.wide and 0.33 or 0.28,
    render_layer = "higher-object-above"
  }
  storage.qol_tier_markers[entity.unit_number] = result
  local registration = script.register_on_object_destroyed(entity)
  storage.qol_tier_destroyed[registration] = {unit = entity.unit_number,
    surface = entity.surface, position = entity.position}
end

function qos.destroyed(event)
  local record = storage.qol_tier_destroyed[event.registration_number]
  if not record then return end
  storage.qol_tier_destroyed[event.registration_number] = nil
  local marker = storage.qol_tier_markers[record.unit]
  if marker and marker.valid then marker.destroy() end
  storage.qol_tier_markers[record.unit] = nil
  -- QOL replaces a lane sorter with an input gate in strict mode without raising a build event.
  local styles = definitions()
  if styles and record.surface.valid then
    for _, entity in pairs(record.surface.find_entities_filtered{position = record.position, radius = 0.05}) do
      qos.track(entity, styles)
    end
  end
end

function qos.rescan()
  for _, marker in pairs(storage.qol_tier_markers or {}) do
    if marker.valid then marker.destroy() end
  end
  storage.qol_tier_markers = {}
  storage.qol_tier_destroyed = {}
  local styles = definitions()
  if not styles or not next(styles) then return end
  local names = {}
  for name in pairs(styles) do names[#names + 1] = name end
  for _, surface in pairs(game.surfaces) do
    for _, entity in pairs(surface.find_entities_filtered{name = names}) do qos.track(entity, styles) end
  end
end

return qos
