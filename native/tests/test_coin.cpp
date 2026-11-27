#include "../src/CoinState.hpp"
#include <cassert>
#include <initializer_list>
int main(){
    std::uint32_t v=42;
    for(auto s:{"","-1","+1","1.5","1e3","2147483648","4294967295","9999999999","1 ","abc"}){v=42;assert(!tsum::parse(s,v,tsum::kMax));assert(v==42);}
    for(auto s:{"0","0000000005","200000000","1000000000","2147483647"})assert(tsum::parse(s,v,tsum::kMax));
    assert(v==tsum::kMax);
    for(auto n:{0u,1u,100000u,500000u,1000000u,10000000u,100000000u,200000000u,1000000000u,tsum::kMax}){
        assert(tsum::evaluate(tsum::pack(true,n,tsum::kMax),123)==n);
        assert(tsum::evaluate(tsum::pack(false,n,tsum::kMax),123)==123);
        assert(tsum::evaluateExp(tsum::packExp(1,n,1),123)==n);
    }
    for(auto n:{0u,2u,10u,100u,1000u,2500u,5000u,10000u,100000u,1000000u,tsum::kMax}){
        auto expected=500ull*n>tsum::kMax?tsum::kMax:500ull*n;
        assert(tsum::evaluateExp(tsum::packExp(2,0,n),500)==expected);
        assert(tsum::evaluateExp(tsum::packExp(2,0,n),0)==0);
    }
    assert(tsum::evaluateExp(tsum::packExp(0,1,1),~0ull)==~0ull);
    assert(tsum::evaluateExp(tsum::packExp(2,0,10000),~0ull)==~0ull);
    assert(tsum::evaluateExp(tsum::packExp(2,0,10000),0x7fffffffffffffffull)==tsum::kMax);
    assert(tsum::evaluateExp(tsum::packExp(2,0,0),123)==0);
    assert(tsum::packExp(2,0,0x80000000u)==0);
    assert(tsum::packExp(1,0x80000000u,1)==0);
}
