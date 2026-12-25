// Shortlist radar stealth fields by map row. The circle test and field order stay the same.
#pragma once
#include <array>
#include <vector>

namespace render {
class StealthRows {
 public:
  struct Field { float x, z, radius; };

  void Build(const std::vector<Field>& fields) {
    indexed_ = fields.size() >= 16;
    if (!indexed_) return;
    float lo = fields.front().z, hi = lo;
    for (const Field& f : fields) {
      // Unusual mod data: retain the original scan, also bounding the work per field.
      if (!(f.radius > 0 && f.radius <= 512 && f.z >= -8192 && f.z <= 8192)) {
        indexed_ = false;
        return;
      }
      if (f.z < lo) lo = f.z;
      if (f.z > hi) hi = f.z;
    }
    // When the fields are clustered, the short linear scan often wins.
    if (Row(hi) - Row(lo) < 8) {
      indexed_ = false;
      return;
    }
    for (auto& row : rows_) row.clear();
    for (const Field& f : fields) {
      // A unit of padding covers float rounding at the ends. Edge rows extend off the map.
      const int last = Row(f.z + f.radius + 1);
      for (int i = Row(f.z - f.radius - 1); i <= last; ++i) rows_[i].push_back(f);
    }
  }

  bool Contains(const std::vector<Field>& fields, float x, float z) const {
    const auto& candidates = indexed_ ? rows_[Row(z)] : fields;
    for (const Field& f : candidates)
      if ((x - f.x) * (x - f.x) + (z - f.z) * (z - f.z) < f.radius * f.radius) return true;
    return false;
  }

 private:
  static int Row(float z) {
    if (!(z > 0)) return 0;
    return z >= 4096 ? 63 : static_cast<int>(z / 64);
  }
  bool indexed_ = false;
  std::array<std::vector<Field>, 64> rows_;
};
}  // namespace render
