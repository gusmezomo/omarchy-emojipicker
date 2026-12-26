// The history is a JSON array of emoji strings, most recently used first.
function parse(raw, max) {
  var data
  try { data = JSON.parse(String(raw || "")) } catch (e) { return [] }
  if (!Array.isArray(data)) return []
  var out = []
  for (var i = 0; i < data.length && out.length < max; i++)
    if (typeof data[i] === "string" && data[i] && out.indexOf(data[i]) < 0) out.push(data[i])
  return out
}

function record(history, emoji, max) {
  return [emoji].concat(history.filter(function(e) { return e !== emoji })).slice(0, max)
}

// The history as emoji items, skipping anything the catalog doesn't know.
function resolve(history, emojis, limit) {
  var known = new Map()
  for (var i = 0; i < emojis.length; i++) if (emojis[i] && emojis[i].e) known.set(emojis[i].e, emojis[i])
  return history.filter(function(e) { return known.has(e) }).slice(0, limit)
    .map(function(e) { return known.get(e) })
}

// Moves one row up or down, keeping the column. Indexes run through the
// recents first and then the full grid, which starts on a row of its own.
function moveRow(index, delta, columns, recentCount, total) {
  if (total === 0) return 0
  var lastRecentRow = Math.floor((recentCount - 1) / columns)
  if (index < recentCount) {
    var column = index % columns
    if (delta < 0) return Math.max(0, index - columns)
    if (Math.floor(index / columns) < lastRecentRow) return Math.min(index + columns, recentCount - 1)
    return Math.min(recentCount + column, total - 1)
  }
  if (delta > 0) return Math.min(index + columns, total - 1)
  if (index - columns >= recentCount) return index - columns
  if (recentCount === 0) return 0
  return Math.min(lastRecentRow * columns + (index - recentCount), recentCount - 1)
}

if (typeof module !== "undefined") module.exports = { parse: parse, record: record, resolve: resolve, moveRow: moveRow }
