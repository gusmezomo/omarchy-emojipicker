const test = require("node:test")
const assert = require("node:assert")
const R = require("../Recents.js")

test("parse survives bad files, duplicates and junk", () => {
  assert.deepEqual(R.parse("", 9), [])
  assert.deepEqual(R.parse("{bad", 9), [])
  assert.deepEqual(R.parse('{"a":1}', 9), [])
  assert.deepEqual(R.parse('["a",1,"a","","b","c"]', 2), ["a", "b"])
})
test("record moves to the front without duplicates and caps", () => {
  assert.deepEqual(R.record(["a", "b", "c"], "c", 3), ["c", "a", "b"])
  assert.deepEqual(R.record(["a", "b", "c"], "d", 3), ["d", "a", "b"])
})
test("resolve skips unknown emojis before limiting", () => {
  assert.deepEqual(R.resolve(["x", "b", "a"], [{ e: "a" }, { e: "b" }], 2), [{ e: "b" }, { e: "a" }])
})
test("moveRow crosses between recents and the grid", () => {
  // 8 columns, 11 recents (rows of 8 and 3), 100 in all
  const m = (i, d) => R.moveRow(i, d, 8, 11, 100)
  assert.equal(m(1, 1), 9)
  assert.equal(m(6, 1), 10)
  assert.equal(m(9, 1), 12)
  assert.equal(m(12, -1), 9)
  assert.equal(m(17, -1), 10)
  assert.equal(m(9, -1), 1)
  assert.equal(m(1, -1), 0)
  assert.equal(m(98, 1), 99)
})
test("moveRow without recents acts like the original grid", () => {
  assert.equal(R.moveRow(3, 1, 8, 0, 100), 11)
  assert.equal(R.moveRow(11, -1, 8, 0, 100), 3)
  assert.equal(R.moveRow(3, -1, 8, 0, 100), 0)
  assert.equal(R.moveRow(0, 1, 8, 0, 0), 0)
})
