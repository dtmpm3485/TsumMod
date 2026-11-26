#include "../src/CoinSettings.hpp"
#include <cassert>
int main() {
    std::uint32_t v = 0;
    assert(tsum::parseCoin("0",v) && v==0);
    assert(tsum::parseCoin("5",v) && v==5);
    assert(tsum::parseCoin("100000000",v) && v==100000000);
    assert(!tsum::parseCoin("100000001",v));
    assert(!tsum::parseCoin("99999999999999",v));
    assert(!tsum::parseCoin("-5",v));
    assert(!tsum::parseCoin("5.5",v));
    assert(!tsum::parseCoin("",v));
    tsum::Settings s;
    assert(tsum::localResult(s,100)==100);
    s.enabled=true;s.amount=5;assert(tsum::localResult(s,100)==5);
    s.amount=100000000;assert(tsum::localResult(s,100)==100000000);
    s.enabled=false;assert(tsum::localResult(s,100)==100);
}
