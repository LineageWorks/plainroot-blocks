#include "board.hpp"

#include <algorithm>
#include <numeric>
#include <ranges>

namespace plainroot::blocks {
namespace {

Shape translated(Shape shape, Cell offset) {
  for (auto& cell : shape) {
    cell.x += offset.x;
    cell.y += offset.y;
  }
  return shape;
}

}  // namespace

Board::Board(std::array<Shape, piece_count> shapes, std::uint32_t seed)
    : shapes_(shapes), random_(seed), next_(draw_piece()) {
  spawn();
}

bool Board::fits(const Shape& cells) const {
  return std::ranges::all_of(cells, [this](Cell cell) {
    return cell.x >= 0 && cell.x < columns && cell.y >= 0 && cell.y < rows &&
           tile(cell).piece < 0;
  });
}

bool Board::move(Cell offset) {
  if (!has_active_piece()) return false;
  const auto candidate = translated(active_, offset);
  if (!fits(candidate)) return false;
  active_ = candidate;
  anchor_.x += offset.x;
  anchor_.y += offset.y;
  return true;
}

bool Board::shift(int offset) {
  return (offset == -1 || offset == 1) && move({offset, 0});
}

bool Board::rotate(int direction) {
  if (!has_active_piece() || (direction != -1 && direction != 1)) return false;
  auto rotated = active_;
  for (auto& cell : rotated) {
    const int x = cell.x - anchor_.x;
    const int y = cell.y - anchor_.y;
    cell = {-y * direction, x * direction};
  }

  const int left = std::ranges::min(rotated, {}, &Cell::x).x;
  const int top = std::ranges::min(rotated, {}, &Cell::y).y;
  // Keep the top-left anchor and allow small adjustments at edges and stacks.
  for (const auto offset : {Cell{0, 0}, Cell{-1, 0}, Cell{1, 0}, Cell{-2, 0}, Cell{2, 0},
                            Cell{-3, 0}, Cell{3, 0}, Cell{0, -1}, Cell{0, -2}, Cell{0, -3}}) {
    const Cell anchor{anchor_.x + offset.x, anchor_.y + offset.y};
    auto candidate = translated(rotated, {anchor.x - left, anchor.y - top});
    if (!fits(candidate)) continue;
    active_ = candidate;
    anchor_ = anchor;
    turns_ = (turns_ + direction + 4) % 4;
    return true;
  }
  return false;
}

bool Board::step(bool manual) {
  if (!has_active_piece()) return false;
  if (move({0, 1})) {
    if (manual) ++score_;
  } else {
    lock();
  }
  return true;
}

int Board::landing_distance() const {
  if (!has_active_piece()) return 0;
  int distance = 0;
  while (fits(translated(active_, {0, distance + 1}))) ++distance;
  return distance;
}

bool Board::drop() {
  if (!has_active_piece()) return false;
  const int distance = landing_distance();
  active_ = translated(active_, {0, distance});
  score_ += distance * 2;
  lock();
  return true;
}

void Board::lock() {
  for (std::size_t index = 0; index < active_.size(); ++index) {
    const auto cell = active_[index];
    grid_[cell.y][cell.x] = {piece_, static_cast<int>(index), turns_};
  }
  for (int row = 0; row < rows; ++row) {
    if (std::ranges::all_of(grid_[row], [](Tile tile) { return tile.piece >= 0; }))
      clearing_rows_.push_back(row);
  }
  if (clearing_rows_.empty()) spawn();
}

bool Board::finish_clear() {
  if (clearing_rows_.empty()) return false;
  const int count = static_cast<int>(clearing_rows_.size());
  cleared_ += count;
  score_ += 100 * count * count;
  int destination = rows - 1;
  for (int source = rows - 1; source >= 0; --source) {
    if (!std::ranges::binary_search(clearing_rows_, source))
      grid_[destination--] = grid_[source];
  }
  while (destination >= 0) grid_[destination--] = Row{};
  clearing_rows_.clear();
  spawn();
  return true;
}

void Board::spawn() {
  piece_ = next_;
  next_ = draw_piece();
  turns_ = 0;
  const auto& shape = shapes_[piece_];
  const int width = std::ranges::max(shape, {}, &Cell::x).x + 1;
  anchor_ = {(columns - width) / 2, 0};
  active_ = translated(shape, anchor_);
  finished_ = !fits(active_);
}

int Board::draw_piece() {
  if (bag_.empty()) {
    bag_.resize(shapes_.size());
    std::iota(bag_.begin(), bag_.end(), 0);
    std::ranges::shuffle(bag_, random_);
  }
  const int result = bag_.back();
  bag_.pop_back();
  return result;
}

}  // namespace plainroot::blocks
