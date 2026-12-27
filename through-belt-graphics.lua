-- Loaders draw an end cap. Put a straight belt tread under the housing
-- so the open center reads as a continuous belt instead of bare terrain.
return function(belt, housing_frames, animation_name)
  local animation_set = belt.belt_animation_set
  local source = animation_set and animation_set.animation_set
  if not source or not source.filename or (source.line_length and source.line_length ~= 0)
    or not (source.width or source.size) or not (source.height or source.size)
    or math.floor(32 / (source.scale or 1)) > math.min(source.width or source.size, source.height or source.size)
    or (source.direction_count or 1) < 4 or source.x or source.y
    or source.shift or source.hr_version then
    animation_set = data.raw["transport-belt"]["transport-belt"].belt_animation_set
    source = animation_set.animation_set
  end
  local width = source.width or source.size
  local height = source.height or source.size
  local scale = source.scale or 1
  local crop = math.floor(32 / scale)
  local function frame(direction, index)
    local x = math.floor((width - crop) / 2)
    local y = (index - 1) * height + math.floor((height - crop) / 2)
    local tread = {
      filename = source.filename,
      x = x,
      y = y,
      width = crop,
      height = crop,
      scale = scale
    }
    if animation_name then
      local stripes = {}
      local frame_count = source.frame_count or 1
      for number = 1, frame_count do
        stripes[number] = {
          filename = source.filename,
          x = x + (number - 1) * width,
          y = y,
          width_in_frames = 1,
          height_in_frames = 1
        }
      end
      data:extend{{
        type = "animation",
        name = animation_name .. "-tread-" .. direction,
        stripes = stripes,
        width = crop,
        height = crop,
        scale = scale,
        frame_count = frame_count
      }}
    end
    return {layers = {tread, housing_frames[direction]}}
  end
  local frames = {
    north = frame("north", animation_set.north_index or 3),
    east = frame("east", animation_set.east_index or 1),
    south = frame("south", animation_set.south_index or 4),
    west = frame("west", animation_set.west_index or 2)
  }
  -- The cursor preview uses the loader's output structure.
  return {
    direction_in = frames,
    direction_out = {north = frames.south, east = frames.west, south = frames.north, west = frames.east}
  }
end
