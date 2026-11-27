#pragma once
#include <cstdint>
#include <string_view>
namespace tsum {
constexpr std::uint32_t kCoinMax=200000000u,kMedalMax=100000000u;
constexpr std::uint32_t kEnabled=0x80000000u;
inline bool parse(std::string_view s,std::uint32_t &out,std::uint32_t max) noexcept {
    if(s.empty()||s.size()>9)return false;
    std::uint32_t v=0;
    for(char c:s){
        if(c<'0'||c>'9')return false;
        auto n=static_cast<std::uint32_t>(c-'0');
        if(n>max||v>(max-n)/10)return false;
        v=v*10+n;
    }
    out=v;return true;
}
inline std::uint32_t pack(bool enabled,std::uint32_t value,std::uint32_t max) noexcept {
    return enabled&&value<=max?kEnabled|value:0;
}
inline std::uint32_t evaluate(std::uint32_t state,std::uint32_t normal) noexcept {
    return state&kEnabled?state&~kEnabled:normal;
}
}
