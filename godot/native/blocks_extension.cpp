#include "board.hpp"

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>

#include <optional>

namespace plainroot::blocks {
namespace {

using namespace godot;

class BlocksSimulation final : public RefCounted {
  GDCLASS(BlocksSimulation, RefCounted)

 public:
  bool reset(const Array& definitions, int64_t seed) {
    if (definitions.size() != Board::piece_count) return false;
    std::array<Shape, Board::piece_count> shapes;
    for (int piece = 0; piece < Board::piece_count; ++piece) {
      if (definitions[piece].get_type() != Variant::PACKED_VECTOR2_ARRAY) return false;
      const PackedVector2Array cells = definitions[piece];
      if (cells.size() != 4) return false;
      std::array<bool, 16> occupied{};
      for (int index = 0; index < 4; ++index) {
        const Vector2 cell = cells[index];
        if (!(cell.x >= 0 && cell.x < 4 && cell.y >= 0 && cell.y < 4)) return false;
        const int x = static_cast<int>(cell.x);
        const int y = static_cast<int>(cell.y);
        if (cell.x != x || cell.y != y || occupied[y * 4 + x]) return false;
        occupied[y * 4 + x] = true;
        shapes[piece][index] = {x, y};
      }
    }
    board_.emplace(shapes, static_cast<std::uint32_t>(seed));
    return true;
  }

  bool shift(int direction) { return board_ && board_->shift(direction); }
  bool rotate(int direction) { return board_ && board_->rotate(direction); }
  bool step(bool manual) { return board_ && board_->step(manual); }
  bool drop() { return board_ && board_->drop(); }
  bool finish_clear() { return board_ && board_->finish_clear(); }

  Vector2i board_size() const { return {Board::columns, Board::rows}; }
  int score() const { return board_ ? board_->score() : 0; }
  int cleared() const { return board_ ? board_->cleared() : 0; }
  int piece() const { return board_ && board_->has_active_piece() ? board_->piece() : -1; }
  int next_piece() const { return board_ ? board_->next_piece() : -1; }
  int turns() const { return board_ ? board_->turns() : 0; }
  int landing_distance() const { return board_ ? board_->landing_distance() : 0; }
  bool finished() const { return board_ && board_->finished(); }

  PackedVector2Array active_cells() const {
    PackedVector2Array result;
    if (piece() >= 0) {
      for (const auto cell : board_->active_cells()) result.append({cell.x, cell.y});
    }
    return result;
  }

  PackedInt32Array clearing_rows() const {
    PackedInt32Array result;
    if (board_) {
      for (int row : board_->clearing_rows()) result.append(row);
    }
    return result;
  }

  PackedInt32Array tiles() const {
    PackedInt32Array result;
    if (board_) {
      for (int y = 0; y < Board::rows; ++y) {
        for (int x = 0; x < Board::columns; ++x) {
          const auto& tile = board_->tile({x, y});
          result.append(tile.piece < 0 ? -1 : tile.piece * 16 + tile.index * 4 + tile.turns);
        }
      }
    }
    return result;
  }

 protected:
  static void _bind_methods() {
    ClassDB::bind_method(D_METHOD("reset", "definitions", "seed"), &BlocksSimulation::reset);
    ClassDB::bind_method(D_METHOD("shift", "direction"), &BlocksSimulation::shift);
    ClassDB::bind_method(D_METHOD("rotate", "direction"), &BlocksSimulation::rotate);
    ClassDB::bind_method(D_METHOD("step", "manual"), &BlocksSimulation::step);
    ClassDB::bind_method(D_METHOD("drop"), &BlocksSimulation::drop);
    ClassDB::bind_method(D_METHOD("finish_clear"), &BlocksSimulation::finish_clear);
    ClassDB::bind_method(D_METHOD("board_size"), &BlocksSimulation::board_size);
    ClassDB::bind_method(D_METHOD("score"), &BlocksSimulation::score);
    ClassDB::bind_method(D_METHOD("cleared"), &BlocksSimulation::cleared);
    ClassDB::bind_method(D_METHOD("piece"), &BlocksSimulation::piece);
    ClassDB::bind_method(D_METHOD("next_piece"), &BlocksSimulation::next_piece);
    ClassDB::bind_method(D_METHOD("turns"), &BlocksSimulation::turns);
    ClassDB::bind_method(D_METHOD("landing_distance"), &BlocksSimulation::landing_distance);
    ClassDB::bind_method(D_METHOD("finished"), &BlocksSimulation::finished);
    ClassDB::bind_method(D_METHOD("active_cells"), &BlocksSimulation::active_cells);
    ClassDB::bind_method(D_METHOD("clearing_rows"), &BlocksSimulation::clearing_rows);
    ClassDB::bind_method(D_METHOD("tiles"), &BlocksSimulation::tiles);
  }

 private:
  std::optional<Board> board_;
};

void initialize(ModuleInitializationLevel level) {
  if (level == MODULE_INITIALIZATION_LEVEL_SCENE) GDREGISTER_CLASS(BlocksSimulation);
}

void terminate(ModuleInitializationLevel) {}

}  // namespace
}  // namespace plainroot::blocks

extern "C" GDExtensionBool GDE_EXPORT plainroot_blocks_library_init(
    GDExtensionInterfaceGetProcAddress get_proc_address,
    GDExtensionClassLibraryPtr library,
    GDExtensionInitialization* initialization) {
  godot::GDExtensionBinding::InitObject init(get_proc_address, library, initialization);
  init.register_initializer(plainroot::blocks::initialize);
  init.register_terminator(plainroot::blocks::terminate);
  init.set_minimum_library_initialization_level(godot::MODULE_INITIALIZATION_LEVEL_SCENE);
  return init.init();
}
