#pragma once
#include <cstdint>
#include <string_view>

namespace tsum {
struct Settings {
    bool enabled = false;
    bool keep = true;
    bool privacy = false;
    std::uint32_t amount = 5;
    static constexpr std::uint32_t limit = 100000000;
};
inline bool parseCoin(std::string_view s, std::uint32_t &out) {
    if (s.empty() || s.size() > 9) return false;
    std::uint32_t value = 0;
    for (char c : s) {
        if (c < '0' || c > '9') return false;
        const auto digit = static_cast<std::uint32_t>(c - '0');
        if (value > (Settings::limit - digit) / 10) return false;
        value = value * 10 + digit;
    }
    out = value;
    return true;
}
inline std::uint32_t localResult(const Settings &s, std::uint32_t normal) {
    return s.enabled ? s.amount : normal;
}
}
