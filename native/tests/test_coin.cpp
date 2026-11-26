#include "../src/CoinState.hpp"
#include <cassert>
int main(){
  std::uint32_t v=42;
  for(auto s:{"","-1","+1","1.5","1e3","100000001","999999999","2147483647","1 ","abc"}) {assert(!tsum::parse(s,v));assert(v==42);}
  assert(tsum::parse("0",v)&&v==0);
  assert(tsum::parse("100000000",v)&&v==100000000);
  assert(tsum::parse("000000005",v)&&v==5);
  for(std::uint32_t n:{0u,1u,100u,100000000u}){
    assert(tsum::evaluate(tsum::pack(true,n),123)==n);
    assert(tsum::evaluate(tsum::pack(false,n),123)==123);
  }
  assert(tsum::pack(true,100000001u)==0);
}
