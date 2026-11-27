#include "../src/CoinState.hpp"
#include <cassert>
#include <initializer_list>
int main(){
    std::uint32_t v=42;
    for(auto max:{tsum::kCoinMax,tsum::kMedalMax}){
        for(auto s:{"","-1","+1","1.5","1e3","200000001","999999999","2147483647","1 ","abc"}){v=42;assert(!tsum::parse(s,v,max));assert(v==42);}
        assert(tsum::parse("0",v,max)&&v==0);
        assert(tsum::parse("100000000",v,max)&&v==100000000);
        assert(tsum::parse("000000005",v,max)&&v==5);
        for(std::uint32_t n:{0u,1u,100u,100000000u,max}){
            assert(tsum::evaluate(tsum::pack(true,n,max),123)==n);
            assert(tsum::evaluate(tsum::pack(false,n,max),123)==123);
        }
        assert(tsum::pack(true,max+1,max)==0);
    }
    assert(tsum::parse("200000000",v,tsum::kCoinMax)&&v==200000000);
    assert(!tsum::parse("200000000",v,tsum::kMedalMax));
    for(auto n:{1000000u,10000000u,50000000u,100000000u,200000000u})assert(tsum::evaluate(tsum::pack(true,n,tsum::kCoinMax),123)==n);
    for(auto n:{100000u,500000u,1000000u})assert(tsum::evaluate(tsum::pack(true,n,tsum::kMedalMax),123)==n);
    assert(tsum::evaluate(tsum::pack(false,200000000,tsum::kCoinMax),8)==8);
    for(auto n:{10000u,100000u,1000000u,10000000u})assert(tsum::evaluateExp(tsum::packExp(1,n,1000),123)==n);
    for(auto n:{1000u,2500u,5000u,10000u})assert(tsum::evaluateExp(tsum::packExp(2,0,n),500)==500ull*n);
    assert(tsum::evaluateExp(tsum::packExp(0,10000,1000),~0ull)==~0ull);
    assert(tsum::evaluateExp(tsum::packExp(1,0,1000),123)==0);
    assert(tsum::evaluateExp(tsum::packExp(2,0,10000),~0ull)==~0ull);
    assert(tsum::evaluateExp(tsum::packExp(2,0,10000),0x7fffffffffffffffull)==2147483647u);
    assert(tsum::evaluateExp(tsum::packExp(2,0,10000),214749)==2147483647u);
    assert(tsum::packExp(2,0,0)==0&&tsum::packExp(2,0,10001)==0);
    assert(tsum::packExp(1,1000000001,1)==0);
}
