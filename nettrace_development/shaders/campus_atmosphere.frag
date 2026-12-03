#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uMode;       // 0.0 = outdoor campus, 1.0 = indoor room, 2.0 = white room
uniform float uOnline;     // 0.0 = blackout/offline, 1.0 = repaired/online
uniform vec2 uCamOffset;   // normalized camera scroll for subtle parallax
uniform vec2 uPlayerUv;    // normalized 0..1 screen UV of player feet/center

out vec4 fragColor;

float rayBand(vec2 uv, vec2 origin, float angleOffset, float freq, float phase) {
  vec2 d = uv - origin;
  float ang = atan(d.y, d.x) + angleOffset;
  float wave = 0.5 + 0.5 * sin(ang * freq + phase);
  return pow(wave, 2.4);
}

void main() {
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = clamp(FlutterFragCoord().xy / safeSize, vec2(0.0), vec2(1.0));
  float aspect = safeSize.x / safeSize.y;

  vec2 centered = uv - vec2(0.5);
  float vigDist = length(vec2(centered.x * aspect * 0.72, centered.y));

  // Mode 0: Outdoor Campus (angled morning sun god-rays + warm bloom + vignette)
  if (uMode < 0.5) {
    vec2 sunOrigin = vec2(1.08, -0.14);
    float camShift = (uCamOffset.x * 0.65 - uCamOffset.y * 0.45);
    float drift = uTime * 0.38 + camShift;

    float r1 = rayBand(uv, sunOrigin, 0.0, 14.0, drift);
    float r2 = rayBand(uv, sunOrigin, 0.14, 22.0, -drift * 0.75 + 1.4);
    float r3 = rayBand(uv, sunOrigin, -0.09, 9.0, drift * 0.45 + 3.1);

    float falloff = clamp(1.0 - length(uv - vec2(0.95, 0.04)) * 0.78, 0.0, 1.0);
    float rayMask = (r1 * 0.48 + r2 * 0.30 + r3 * 0.22) * pow(falloff, 1.25);

    // Subtle upper-right sun corner bloom
    float cornerDist = length(vec2((uv.x - 1.02) * aspect * 0.8, uv.y + 0.06));
    float solarBloom = smoothstep(0.95, 0.0, cornerDist) * 0.14;

    // Gentle cool edge vignette for depth
    float vig = smoothstep(0.42, 0.96, vigDist) * 0.22;

    float lightAlpha = clamp(rayMask * 0.16 + solarBloom, 0.0, 0.24);
    vec3 sunRgb = vec3(1.0, 0.91, 0.68);
    vec3 vigRgb = vec3(0.03, 0.06, 0.13);

    float totalAlpha = clamp(lightAlpha + vig * (1.0 - lightAlpha), 0.0, 0.34);
    vec3 outRgb = sunRgb * lightAlpha + vigRgb * (vig * (1.0 - lightAlpha));
    fragColor = vec4(clamp(outRgb, 0.0, 1.0), totalAlpha);
    return;
  }

  // Mode 1: Indoor Room (blackout lantern around player -> crisp shafts when online)
  if (uMode < 1.5) {
    float online = clamp(uOnline, 0.0, 1.0);

    // Angled overhead window / ceiling shafts across upper floor
    float beamProj = (uv.x * 0.76 + uv.y * 0.65) + uCamOffset.x * 0.22;
    float shaftA = pow(0.5 + 0.5 * sin(beamProj * 16.0 + uTime * 0.25), 3.0);
    float shaftB = pow(0.5 + 0.5 * sin(beamProj * 27.0 - uTime * 0.18 + 1.7), 4.0);
    float upperFade = smoothstep(0.92, 0.06, uv.y);
    float shaftMask = (shaftA * 0.65 + shaftB * 0.35) * upperFade;

    // Dynamic radial lantern / focus pool centered on the player
    vec2 pDiff = vec2((uv.x - uPlayerUv.x) * aspect, uv.y - uPlayerUv.y);
    float pDist = length(pDiff);
    float lanternClear = smoothstep(0.14, 0.68, pDist);
    float lanternWarm = smoothstep(0.28, 0.0, pDist) * (1.0 - online) * 0.09;

    // Blackout perimeter darkness clears smoothly once room switches come online
    float darkStrength = mix(0.40, 0.15, online);
    float perimeterDark = mix(lanternClear * 0.75 + 0.25, vigDist * 0.85, online);
    float darkAlpha = clamp(smoothstep(0.15, 0.92, perimeterDark) * darkStrength, 0.0, 0.44);

    float rayStrength = mix(0.06, 0.12, online);
    float lightAlpha = clamp(shaftMask * rayStrength + lanternWarm, 0.0, 0.18);

    vec3 rayRgb = mix(vec3(0.96, 0.58, 0.30), vec3(0.62, 0.90, 1.0), online);
    vec3 darkRgb = vec3(0.02, 0.04, 0.10);

    float totalAlpha = clamp(lightAlpha + darkAlpha * (1.0 - lightAlpha), 0.0, 0.46);
    vec3 outRgb = rayRgb * lightAlpha + darkRgb * (darkAlpha * (1.0 - lightAlpha));
    fragColor = vec4(clamp(outRgb, 0.0, 1.0), totalAlpha);
    return;
  }

  // Mode 2: Tutorial White Room (clean studio sheen + soft perimeter polish)
  float topSheen = smoothstep(0.70, 0.0, uv.y) * 0.07;
  float studioVig = smoothstep(0.48, 0.98, vigDist) * 0.14;
  float wAlpha = clamp(topSheen + studioVig * (1.0 - topSheen), 0.0, 0.18);
  vec3 wRgb = vec3(0.78, 0.95, 1.0) * topSheen +
              vec3(0.05, 0.10, 0.20) * (studioVig * (1.0 - topSheen));
  fragColor = vec4(clamp(wRgb, 0.0, 1.0), wAlpha);
}
