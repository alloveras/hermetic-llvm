extern "C" {
#include "meson_shared.h"
}

int main() { return meson_shared_answer() == 42 ? 0 : 1; }
