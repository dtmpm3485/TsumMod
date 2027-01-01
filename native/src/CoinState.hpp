#pragma once
#include <cstdint>
#include <string_view>
namespace tsum {
constexpr std::uint32_t kMax=2147483647u,kCoinMax=kMax,kMedalMax=kMax,kExpMax=kMax,kFactorMax=kMax;
constexpr std::uint32_t kEnabled=0x80000000u;
constexpr std::uint64_t kModeEnabled=1ull<<63,kModeFactor=1ull<<62;
inline bool parse(std::string_view s,std::uint32_t &out,std::uint32_t max) noexcept {
    if(s.empty()||s.size()>10)return false;
    std::uint32_t v=0;
    for(char c:s){
        if(c<'0'||c>'9')return false;
        auto n=static_cast<std::uint32_t>(c-'0');
        if(n>max||v>(max-n)/10)return false;
        v=v*10+n;
    }
    out=v;return true;
}
// Saturate decimal input without overflowing or accepting non-digits.
inline bool parseClamped(std::string_view s,std::uint32_t &out,std::uint32_t max) noexcept {
    if(s.empty())return false;
    std::uint32_t v=0;
    for(char c:s){
        if(c<'0'||c>'9')return false;
        const auto n=static_cast<std::uint32_t>(c-'0');
        if(n>max||v>(max-n)/10)v=max;
        else v=v*10+n;
    }
    out=v;return true;
}
inline std::uint32_t pack(bool enabled,std::uint32_t value,std::uint32_t max) noexcept {
    return enabled&&value<=max&&value<=kMax?kEnabled|value:0;
}
inline std::uint32_t evaluate(std::uint32_t state,std::uint32_t normal) noexcept {
    return state&kEnabled?state&~kEnabled:normal;
}
inline std::uint64_t packExp(std::uint32_t mode,std::uint32_t amount,std::uint32_t factor) noexcept {
    if(mode==1&&amount<=kMax)return kModeEnabled|amount;
    if(mode==2&&factor<=kMax)return kModeEnabled|kModeFactor|factor;
    return 0;
}
inline std::uint64_t evaluateExp(std::uint64_t state,std::uint64_t original) noexcept {
    if(!(state&kModeEnabled))return original;
    auto value=state&kMax;
    if(!(state&kModeFactor))return value;
    if(original>>63)return original;
    return value&&original>kMax/value?kMax:original*value;
}
}
