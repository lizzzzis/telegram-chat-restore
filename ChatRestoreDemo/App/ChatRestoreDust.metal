#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Original reconstruction effect for composited chat layers. A cell's time of
// arrival is stable. Its colour always comes from the approved message itself.
static inline float grain(float2 p) {
    float3 q = fract(float3(p.xyx) * float3(0.1031,0.1030,0.0973));
    q += dot(q,q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}
static inline float arrival(float2 cell, float2 size, float direction) {
    float2 uv = clamp((cell - 25.0) / max(float2(2.0),size - 50.0),0.0,1.0);
    float slope = direction > 0.0 ? 1.0-uv.x : uv.x;
    float wave = 0.037 * sin(uv.x*10.0 + uv.y*3.1) + 0.024 * sin(uv.y*13.0 - uv.x*7.0);
    return 0.295 + 0.25 * (1.-uv.y) + 0.195 * slope + wave + 0.176 * grain(cell + float2(9.3,1.4));
}
[[ stitchable ]] half4 chatRestoreDust(float2 p, SwiftUI::Layer layer, float4 bounds, float time, float direction) {
    if (time <= 0.) return half4(0);
    if (time >= 1.) return layer.sample(p);
    float2 size=bounds.zw;
    float2 cell=floor(p/1.26)*1.26;
    float settled=smoothstep(-0.027,0.083,time-arrival(cell,size,direction));
    half4 src=layer.sample(p);
    if (settled > 0.998) return src;
    half4 dust=half4(0);
    float drift=(1.-time)*(1.-time);
    // Advection in four narrow strata. Inverse mapping keeps every grain
    // locked to its cell as the velocity falls, including the edge of a photo.
    for (int j=0;j<4;j++) {
        float lane=float(j);
        float pitch=2.16+0.29*lane;
        float phase=lane*2.35+direction*3.2;
        float2 flow=float2(41.0*sin(phase)+13.0*sin(p.y*.039+phase+time*5.2),
                           27.+14.*cos(phase)+9.*cos(p.x*.054+phase+time*4.8));
        float2 q=p-drift*flow;
        float2 id=floor(q/pitch);
        float seed=grain(id+phase);
        float2 at=(id+.5)*pitch;
        float2 center=at+(float2(seed,grain(id+17.9))-.5)*pitch*.49;
        float d=distance(q,center);
        float age=time-arrival(at,size,direction);
        float live=smoothstep(-.4,-.17,age)*(1.-smoothstep(-.035,.10,age))*smoothstep(.0,.13,time);
        float radius=(.28+seed*.64)*(.55+.55*live);
        float dotAlpha=(1.-smoothstep(radius-.22,radius+.18,d))*live;
        if (dotAlpha > .005) {
            half4 c=layer.sample(at);
            c.rgb=mix(c.rgb,half3(.09,.55,.96)*c.a,half((1.-smoothstep(-.27,.0,age))*(.21+.53*seed)));
            half4 part=c*half(dotAlpha);
            dust=part+(1.-part.a)*dust;
        }
    }
    return mix(dust,src,half(settled));
}
