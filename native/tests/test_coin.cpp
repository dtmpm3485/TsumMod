#include "../src/CoinState.hpp"
#include <cassert>
#include <initializer_list>
int main(){
    std::uint32_t v=42;
    for(auto s:{"","-1","+1","1.5","1e3","2147483648","4294967295","9999999999","1 ","abc"}){v=42;assert(!tsum::parse(s,v,tsum::kMax));assert(v==42);}
    for(auto s:{"0","0000000005","200000000","1000000000","2147483647"})assert(tsum::parse(s,v,tsum::kMax));
    assert(v==tsum::kMax);
    for(auto input:{"2147483647","2147483648","4294967295","999999999999999999999999999999999999999999999","00000000002147483648"}){
        v=42;assert(tsum::parseClamped(input,v,tsum::kMax));assert(v==tsum::kMax);
    }
    for(auto input:{"","-1","+1","1.5","1e3","99999999999999x"," 1","1,000"}){
        v=42;assert(!tsum::parseClamped(input,v,tsum::kMax));assert(v==42);
    }
    assert(tsum::parseClamped("000000000000000005",v,tsum::kMax)&&v==5);
    assert(tsum::parseClamped("0",v,tsum::kMax)&&v==0);
    assert(tsum::parseClamped("2147483646",v,tsum::kMax)&&v==2147483646u);
    assert(tsum::parseClamped("99",v,5)&&v==5);
    assert(tsum::parseClamped("999",v,0)&&v==0);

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

    tsum::FeatureFlags f;
    assert(tsum::enabledCount(f)==0);
    f.coin=true;f.scoreFactor=true;f.gacha=true;
    assert(tsum::enabledCount(f)==3);
    f.medal=f.expAmount=f.expFactor=f.scoreAmount=f.instant=f.freeze=f.matchSkip=f.myTsum=f.tsumExp=f.speed=f.infiniteFever=f.instantFever=true;
    assert(tsum::enabledCount(f)==tsum::kFeatureCount);
    f.gacha=false;
    assert(tsum::enabledCount(f)==tsum::kFeatureCount-1);
}
