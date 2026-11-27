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
constexpr std::uint32_t kExpMax=1000000000u,kFactorMax=10000u;
inline std::uint32_t packExp(std::uint32_t mode,std::uint32_t amount,std::uint32_t factor) noexcept {
    if(mode==1&&amount<=kExpMax)return 0x80000000u|amount;
    if(mode==2&&factor>=1&&factor<=kFactorMax)return 0xc0000000u|factor;
    return 0;
}
inline std::uint64_t evaluateExp(std::uint32_t state,std::uint64_t original) noexcept {
    if(!(state&0x80000000u))return original;
    auto value=state&0x3fffffffu;
    if(!(state&0x40000000u))return value;
    if(original>>63)return original;
    constexpr std::uint64_t cap=2147483647u;
    return value&&original>cap/value?cap:original*value;
}
}
