#pragma once

#include <array>
#include <cstdint>
#include <random>
#include <vector>

namespace plainroot::blocks {

struct Cell {
  int x = 0;
  int y = 0;
  bool operator==(const Cell&) const = default;
};

using Shape = std::array<Cell, 4>;

struct Tile {
  int piece = -1;
  int index = 0;
  int turns = 0;
};

class Board {
 public:
  static constexpr int columns = 9;
  static constexpr int rows = 14;
  static constexpr int piece_count = 7;

  explicit Board(std::array<Shape, piece_count> shapes, std::uint32_t seed);
  bool shift(int offset);
  bool rotate(int direction);
  bool step(bool manual);
  bool drop();
  bool finish_clear();

  const Tile& tile(Cell cell) const { return grid_[cell.y][cell.x]; }
  const Shape& active_cells() const { return active_; }
  const std::vector<int>& clearing_rows() const { return clearing_rows_; }
  int landing_distance() const;
  int piece() const { return piece_; }
  int next_piece() const { return next_; }
  int turns() const { return turns_; }
  int score() const { return score_; }
  int cleared() const { return cleared_; }
  bool finished() const { return finished_; }
  bool has_active_piece() const { return !finished_ && clearing_rows_.empty(); }

 private:
  using Row = std::array<Tile, columns>;

  bool fits(const Shape& cells) const;
  bool move(Cell offset);
  void lock();
  void spawn();
  int draw_piece();

  std::array<Shape, piece_count> shapes_;
  std::array<Row, rows> grid_{};
  std::mt19937 random_;
  std::vector<int> bag_;
  std::vector<int> clearing_rows_;
  Shape active_{};
  Cell anchor_{};
  int piece_ = 0;
  int next_ = 0;
  int turns_ = 0;
  int score_ = 0;
  int cleared_ = 0;
  bool finished_ = false;
};

}  // namespace plainroot::blocks
